#!/usr/bin/env python3
"""Planarity, overlap, connectivity, region, keystone and cost checker for Run v3 Faith Tree.

Usage:
    python3 tools/tree_layout_check.py data/meta/faith_tree_v1.json

Checks (exits 1 on any problem, 0 when clean):
  - Edge crossings (segment intersection, ignoring shared endpoints; collinear overlaps flagged).
  - Node-disc overlaps (radius 22) and non-incident edges passing through a node disc.
  - Label-box overlaps (120 x 18 under each node): label-label, label-disc, label-non-incident-edge.
  - Disconnected nodes (every node must be reachable from the centre root).
  - Half-plane placement (rune nodes strictly in y < 0; non-rune nodes never in y < 0).
  - At most one keystone per family arm.
  - Costs matching BALANCE.md §7 (small ranks [25,35,45,55,65][:ranks], notable 150, keystone 250, mechanic 300, root 0).
"""

from __future__ import annotations

import json
import math
import sys
from collections import Counter, defaultdict, deque
from pathlib import Path
from typing import Any

NODE_RADIUS = 22.0
LABEL_W = 120.0
LABEL_H = 18.0
LABEL_GAP = 4.0
EPS = 1e-9

SMALL_RANK_COSTS = [30, 45, 60, 80, 100]   # user 14 Dec: keystones far dearer
KIND_COSTS = {
    "root": 0,
    "notable": 400,
    "keystone": 1200,
    "mechanic": 300,
}

RUNE_PREFIXES = {
    "FIRE", "ICE", "WATER", "ELECTRIC",
    "POISON", "BLOOD", "METEOR", "VOLCANO",
    "STONE", "GOLEM", "WIND", "HIVE",
    "LIGHT", "MANA", "AXIS",
}


# ------------------------------------------------------------------ geometry

def label_rect(pos: tuple[float, float]) -> tuple[float, float, float, float]:
    """Return (xmin, ymin, xmax, ymax) of the 120x18 label box beneath a node disc."""
    x, y = pos
    half_w = LABEL_W * 0.5
    top = y + NODE_RADIUS + LABEL_GAP
    return (x - half_w, top, x + half_w, top + LABEL_H)


def _cross(ax: float, ay: float, bx: float, by: float) -> float:
    return ax * by - ay * bx


def _on_segment(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> bool:
    return (
        min(ax, bx) - EPS <= px <= max(ax, bx) + EPS
        and min(ay, by) - EPS <= py <= max(ay, by) + EPS
        and abs(_cross(bx - ax, by - ay, px - ax, py - ay)) <= EPS * max(1.0, math.hypot(bx - ax, by - ay))
    )


def segments_intersect(
    a: tuple[float, float],
    b: tuple[float, float],
    c: tuple[float, float],
    d: tuple[float, float],
) -> bool:
    """Closed segment intersection test for (a,b) and (c,d)."""
    ax, ay = a
    bx, by = b
    cx, cy = c
    dx, dy = d
    # Fast AABB rejection
    if (
        max(ax, bx) < min(cx, dx) - EPS
        or max(cx, dx) < min(ax, bx) - EPS
        or max(ay, by) < min(cy, dy) - EPS
        or max(cy, dy) < min(ay, by) - EPS
    ):
        return False
    d1 = _cross(dx - cx, dy - cy, ax - cx, ay - cy)
    d2 = _cross(dx - cx, dy - cy, bx - cx, by - cy)
    d3 = _cross(bx - ax, by - ay, cx - ax, cy - ay)
    d4 = _cross(bx - ax, by - ay, dx - ax, dy - ay)
    if ((d1 > EPS and d2 < -EPS) or (d1 < -EPS and d2 > EPS)) and (
        (d3 > EPS and d4 < -EPS) or (d3 < -EPS and d4 > EPS)
    ):
        return True
    if abs(d1) <= EPS and _on_segment(ax, ay, cx, cy, dx, dy):
        return True
    if abs(d2) <= EPS and _on_segment(bx, by, cx, cy, dx, dy):
        return True
    if abs(d3) <= EPS and _on_segment(cx, cy, ax, ay, bx, by):
        return True
    if abs(d4) <= EPS and _on_segment(dx, dy, ax, ay, bx, by):
        return True
    return False


def shared_endpoint_overlap(
    shared: tuple[float, float],
    other1: tuple[float, float],
    other2: tuple[float, float],
) -> bool:
    """True when two segments sharing an endpoint are collinear in the same direction."""
    sx, sy = shared
    v1x, v1y = other1[0] - sx, other1[1] - sy
    v2x, v2y = other2[0] - sx, other2[1] - sy
    l1 = math.hypot(v1x, v1y)
    l2 = math.hypot(v2x, v2y)
    if l1 <= EPS or l2 <= EPS:
        return True
    cross = abs(_cross(v1x, v1y, v2x, v2y))
    dot = v1x * v2x + v1y * v2y
    return cross <= EPS * l1 * l2 and dot > EPS


def rect_rect_overlap(
    r1: tuple[float, float, float, float],
    r2: tuple[float, float, float, float],
) -> bool:
    return (
        r1[0] < r2[2] - EPS
        and r1[2] > r2[0] + EPS
        and r1[1] < r2[3] - EPS
        and r1[3] > r2[1] + EPS
    )


def circle_rect_overlap(
    center: tuple[float, float],
    radius: float,
    rect: tuple[float, float, float, float],
) -> bool:
    cx, cy = center
    nx = min(max(cx, rect[0]), rect[2])
    ny = min(max(cy, rect[1]), rect[3])
    return math.hypot(cx - nx, cy - ny) < radius - EPS


def segment_circle_overlap(
    a: tuple[float, float],
    b: tuple[float, float],
    center: tuple[float, float],
    radius: float,
) -> bool:
    ax, ay = a
    bx, by = b
    cx, cy = center
    dx, dy = bx - ax, by - ay
    seg_len_sq = dx * dx + dy * dy
    if seg_len_sq <= EPS:
        return math.hypot(cx - ax, cy - ay) < radius - EPS
    t = ((cx - ax) * dx + (cy - ay) * dy) / seg_len_sq
    t = min(max(t, 0.0), 1.0)
    px = ax + t * dx
    py = ay + t * dy
    return math.hypot(cx - px, cy - py) < radius - EPS


def segment_rect_overlap(
    a: tuple[float, float],
    b: tuple[float, float],
    rect: tuple[float, float, float, float],
) -> bool:
    """Liang-Barsky segment-vs-AABB intersection test."""
    x0, y0 = a
    x1, y1 = b
    xmin, ymin, xmax, ymax = rect
    dx = x1 - x0
    dy = y1 - y0
    t0, t1 = 0.0, 1.0
    for p, q in (
        (-dx, x0 - xmin),
        (dx, xmax - x0),
        (-dy, y0 - ymin),
        (dy, ymax - y0),
    ):
        if abs(p) <= EPS:
            if q < -EPS:
                return False
        else:
            r = q / p
            if p < 0.0:
                if r > t1 + EPS:
                    return False
                if r > t0:
                    t0 = r
            else:
                if r < t0 - EPS:
                    return False
                if r < t1:
                    t1 = r
    return t0 <= t1 + EPS


# ------------------------------------------------------------------ classification

def is_rune_node(node: dict[str, Any]) -> bool:
    region = str(node.get("region", "")).lower()
    if region in {"rune", "runes", "rune_inner", "rune_axis", "rune_outer"}:
        return True
    if region in {"root", "craft", "merchant", "merchants", "tower", "towers", "event", "events", "events_map"}:
        return False
    unlock = node.get("unlock")
    if isinstance(unlock, dict) and unlock.get("type") == "rune_family":
        return True
    prefix = str(node.get("id", "")).split("_", 1)[0].upper()
    return prefix in RUNE_PREFIXES


def family_arm_of(node: dict[str, Any]) -> str:
    arm = node.get("arm") or node.get("family")
    if arm:
        return str(arm)
    nid = str(node.get("id", ""))
    parts = nid.split("_")
    if parts[0] in {"TW", "AXIS", "CRAFT", "MERCH", "EV"} and len(parts) >= 2:
        return f"{parts[0]}_{parts[1]}"
    return parts[0]


def node_total_cost(node: dict[str, Any]) -> int:
    c = node.get("cost", 0)
    if isinstance(c, list):
        return int(sum(c))
    if isinstance(c, (int, float)):
        return int(c)
    return 0


# ------------------------------------------------------------------ main checker

def check_tree(data: dict[str, Any]) -> dict[str, Any]:
    nodes_list = data.get("nodes", [])
    problems: dict[str, list[str]] = {
        "schema": [],
        "edge_crossings": [],
        "disc_overlaps": [],
        "label_overlaps": [],
        "disconnected": [],
        "half_plane": [],
        "keystones": [],
        "costs": [],
    }

    by_id: dict[str, dict[str, Any]] = {}
    positions: dict[str, tuple[float, float]] = {}
    labels: dict[str, tuple[float, float, float, float]] = {}
    kind_counts: Counter[str] = Counter()

    for idx, n in enumerate(nodes_list):
        nid = str(n.get("id", ""))
        if not nid:
            problems["schema"].append(f"node[{idx}] missing id")
            continue
        if nid in by_id:
            problems["schema"].append(f"duplicate node id: {nid}")
            continue
        by_id[nid] = n
        kind = str(n.get("kind", ""))
        kind_counts[kind] += 1
        pos = n.get("pos")
        if not isinstance(pos, list) or len(pos) != 2:
            problems["schema"].append(f"{nid}: invalid pos {pos!r}")
            continue
        positions[nid] = (float(pos[0]), float(pos[1]))
        labels[nid] = label_rect(positions[nid])

    # Build undirected edge list and adjacency
    edges: list[tuple[str, str]] = []
    seen_edges: set[tuple[str, str]] = set()
    adj: dict[str, set[str]] = defaultdict(set)

    for nid, n in by_id.items():
        raw_edges = n.get("edges", [])
        if not isinstance(raw_edges, list):
            problems["schema"].append(f"{nid}: edges must be a list")
            continue
        for target in raw_edges:
            tid = str(target)
            if tid not in by_id:
                problems["schema"].append(f"{nid}: edge target '{tid}' does not exist")
                continue
            if tid == nid:
                problems["schema"].append(f"{nid}: self-loop edge")
                continue
            pair = (nid, tid) if nid < tid else (tid, nid)
            if pair in seen_edges:
                problems["schema"].append(f"duplicate undirected edge: {nid} -- {tid}")
                continue
            seen_edges.add(pair)
            edges.append((nid, tid))
            adj[nid].add(tid)
            adj[tid].add(nid)

    # 1. Edge crossings
    for i in range(len(edges)):
        u1, v1 = edges[i]
        if u1 not in positions or v1 not in positions:
            continue
        p1, p2 = positions[u1], positions[v1]
        for j in range(i + 1, len(edges)):
            u2, v2 = edges[j]
            if u2 not in positions or v2 not in positions:
                continue
            p3, p4 = positions[u2], positions[v2]
            shared = {u1, v1}.intersection({u2, v2})
            if not shared:
                if segments_intersect(p1, p2, p3, p4):
                    problems["edge_crossings"].append(
                        f"edge ({u1}-{v1}) crosses ({u2}-{v2})"
                    )
            elif len(shared) == 1:
                s = next(iter(shared))
                o1 = v1 if u1 == s else u1
                o2 = v2 if u2 == s else u2
                if shared_endpoint_overlap(positions[s], positions[o1], positions[o2]):
                    problems["edge_crossings"].append(
                        f"collinear overlapping edges ({s}-{o1}) and ({s}-{o2})"
                    )

    # 2. Node-disc overlaps (disc-disc + non-incident edge through disc)
    node_ids = list(positions.keys())
    for i in range(len(node_ids)):
        a = node_ids[i]
        pa = positions[a]
        for j in range(i + 1, len(node_ids)):
            b = node_ids[j]
            pb = positions[b]
            d = math.hypot(pa[0] - pb[0], pa[1] - pb[1])
            if d < 2.0 * NODE_RADIUS - EPS:
                problems["disc_overlaps"].append(
                    f"discs {a} and {b} overlap (dist={d:.2f} < {2.0 * NODE_RADIUS:.1f})"
                )

    for u, v in edges:
        if u not in positions or v not in positions:
            continue
        pu, pv = positions[u], positions[v]
        for nid in node_ids:
            if nid == u or nid == v:
                continue
            if segment_circle_overlap(pu, pv, positions[nid], NODE_RADIUS):
                problems["disc_overlaps"].append(
                    f"edge ({u}-{v}) passes through disc of {nid}"
                )

    # 3. Label-box overlaps: label-label, label-disc, label-edge (non-incident)
    for i in range(len(node_ids)):
        a = node_ids[i]
        la = labels[a]
        for j in range(i + 1, len(node_ids)):
            b = node_ids[j]
            lb = labels[b]
            if rect_rect_overlap(la, lb):
                problems["label_overlaps"].append(f"labels {a} and {b} overlap")

    for a in node_ids:
        la = labels[a]
        for b in node_ids:
            if a == b:
                continue
            if circle_rect_overlap(positions[b], NODE_RADIUS, la):
                problems["label_overlaps"].append(f"label of {a} overlaps disc of {b}")

    for a in node_ids:
        la = labels[a]
        for u, v in edges:
            if a == u or a == v:
                continue
            if u not in positions or v not in positions:
                continue
            if segment_rect_overlap(positions[u], positions[v], la):
                problems["label_overlaps"].append(
                    f"label of {a} overlaps edge ({u}-{v})"
                )

    # 4. Disconnected nodes (reachable from centre root)
    root_id = str(data.get("root", "ROOT"))
    if root_id not in by_id:
        roots = [nid for nid, n in by_id.items() if n.get("kind") == "root" and positions.get(nid) == (0.0, 0.0)]
        root_id = roots[0] if roots else ""
    if not root_id or root_id not in by_id:
        problems["disconnected"].append("missing centre root node")
    else:
        if positions.get(root_id) != (0.0, 0.0):
            problems["half_plane"].append(
                f"centre root {root_id} must be at [0, 0], got {positions.get(root_id)}"
            )
        visited: set[str] = {root_id}
        q: deque[str] = deque([root_id])
        while q:
            cur = q.popleft()
            for nxt in adj.get(cur, ()):
                if nxt not in visited:
                    visited.add(nxt)
                    q.append(nxt)
        for nid in by_id:
            if nid not in visited:
                problems["disconnected"].append(f"{nid} is not reachable from {root_id}")

    # 5. Half-plane placement (rune in upper half y < 0; non-rune never in y < 0)
    for nid, n in by_id.items():
        if nid not in positions:
            continue
        x, y = positions[nid]
        if nid == root_id:
            continue
        if is_rune_node(n):
            if y >= -EPS:
                problems["half_plane"].append(
                    f"rune node {nid} must be in upper half (y < 0), got y={y:.1f}"
                )
        else:
            if y < -EPS:
                problems["half_plane"].append(
                    f"non-rune node {nid} must not be in upper half (y < 0), got y={y:.1f}"
                )
            region = str(n.get("region", "")).lower()
            if region in {"merchant", "merchants", "tower", "towers", "event", "events", "events_map"} and y <= EPS:
                problems["half_plane"].append(
                    f"lower-half node {nid} ({region}) must have y > 0, got y={y:.1f}"
                )

    # 6. Two keystones in one family arm
    keystones_by_arm: dict[str, list[str]] = defaultdict(list)
    for nid, n in by_id.items():
        if n.get("kind") == "keystone":
            keystones_by_arm[family_arm_of(n)].append(nid)
    for arm, kids in sorted(keystones_by_arm.items()):
        if len(kids) > 1:
            problems["keystones"].append(
                f"family arm '{arm}' has {len(kids)} keystones: {', '.join(sorted(kids))}"
            )

    # 7. Costs matching BALANCE.md §7
    total_cost = 0
    for nid, n in by_id.items():
        kind = str(n.get("kind", ""))
        ranks = n.get("ranks")
        cost = n.get("cost")
        if not isinstance(ranks, int) or ranks < 1:
            problems["costs"].append(f"{nid}: invalid ranks {ranks!r}")
            continue
        if kind == "small":
            if ranks > len(SMALL_RANK_COSTS):
                problems["costs"].append(
                    f"{nid}: small node ranks={ranks} exceeds max {len(SMALL_RANK_COSTS)}"
                )
            else:
                expected = SMALL_RANK_COSTS[:ranks]
                if cost != expected:
                    problems["costs"].append(
                        f"{nid}: small node cost {cost!r} != expected {expected!r}"
                    )
        elif kind in KIND_COSTS:
            expected_cost = KIND_COSTS[kind]
            if ranks != 1:
                problems["costs"].append(f"{nid}: {kind} node must have ranks=1, got {ranks}")
            if cost != expected_cost:
                problems["costs"].append(
                    f"{nid}: {kind} node cost {cost!r} != expected {expected_cost}"
                )
        else:
            problems["costs"].append(f"{nid}: unknown kind {kind!r}")
        total_cost += node_total_cost(n)

    total_problems = sum(len(v) for v in problems.values())
    return {
        "node_count": len(by_id),
        "edge_count": len(edges),
        "kind_counts": dict(sorted(kind_counts.items())),
        "total_cost": total_cost,
        "problems": problems,
        "problem_counts": {k: len(v) for k, v in problems.items()},
        "total_problems": total_problems,
    }


def format_report(result: dict[str, Any]) -> str:
    lines = [
        f"Nodes: {result['node_count']}  Edges: {result['edge_count']}  Total Faith cost: {result['total_cost']}",
        "By kind: " + ", ".join(f"{k}={v}" for k, v in result["kind_counts"].items()),
        "Problems: "
        + ", ".join(f"{k}={v}" for k, v in result["problem_counts"].items())
        + f" (total={result['total_problems']})",
    ]
    for category, items in result["problems"].items():
        for msg in items:
            lines.append(f"  [{category}] {msg}")
    return "\n".join(lines)


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("Usage: python3 tools/tree_layout_check.py <path/to/faith_tree_v1.json>", file=sys.stderr)
        return 2
    path = Path(argv[1])
    if not path.is_file():
        print(f"File not found: {path}", file=sys.stderr)
        return 2
    with path.open("r", encoding="utf-8") as f:
        data = json.load(f)
    result = check_tree(data)
    print(format_report(result))
    return 0 if result["total_problems"] == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
