#!/usr/bin/env python3
"""Skill-tree path untangler (user 30 Nov: "paths must not run over each other; adjust positions").

Moves `ui.pos` of nodes in data/meta/{spec,grace}_v3.json as little as possible so that, in the view's own geometry
(straight edges, x drawn ×1.35), no two edges cross, no edge passes within CLEAR px of a node it does not join, and
nodes keep MIN_GAP apart. Local search with shrinking steps; cost = crossings, pass-throughs, crowding, then
displacement. Display data only — rules and prerequisites are untouched.

    python3 tools/tree_layout_fix.py            # report only
    python3 tools/tree_layout_fix.py --write    # apply
"""
import json
import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
XS = 1.35          # ui/meta_trees_view.gd XS
CLEAR = 44.0       # node radius (~30) + line half-width + air, in screen px
MIN_GAP = 96.0


def load(tree):
    path = ROOT / f"data/meta/{tree}_v3.json"
    doc = json.loads(path.read_text())
    nodes = doc["nodes"] if "nodes" in doc else doc
    if isinstance(nodes, dict):
        nodes = list(nodes.values())
    return path, doc, nodes


def edges_of(nodes, ids):
    out = []
    for n in nodes:
        pr = n.get("prerequisites", [])
        req = pr.get("all", []) + pr.get("any", []) if isinstance(pr, dict) else [x if isinstance(x, str) else x.get("id") for x in pr]
        out += [(p, n["id"]) for p in req if p in ids]
    return out


def scr(p):
    return (p[0] * XS, p[1])


def _cross(a, b, c, d):
    def cr(o, p, q):
        return (p[0] - o[0]) * (q[1] - o[1]) - (p[1] - o[1]) * (q[0] - o[0])
    return cr(c, d, a) * cr(c, d, b) < 0 and cr(a, b, c) * cr(a, b, d) < 0


def _pt_seg(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    l2 = dx * dx + dy * dy
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2)) if l2 else 0.0
    return math.hypot(p[0] - (a[0] + t * dx), p[1] - (a[1] + t * dy)), t


def problems(pos, edges):
    s = {k: scr(v) for k, v in pos.items()}
    cross = sum(1 for i, e in enumerate(edges) for g in edges[i + 1:]
                if len({*e, *g}) == 4 and _cross(s[e[0]], s[e[1]], s[g[0]], s[g[1]]))
    thru = 0
    for e in edges:
        for k, p in s.items():
            if k in e:
                continue
            d, t = _pt_seg(p, s[e[0]], s[e[1]])
            if d < CLEAR and 0.0 < t < 1.0:
                thru += 1
    keys = list(s)
    crowd = sum(1 for i, a in enumerate(keys) for b in keys[i + 1:] if math.dist(s[a], s[b]) < MIN_GAP)
    return cross, thru, crowd


def cost(pos, orig, edges):
    c, t, w = problems(pos, edges)
    move = sum(math.dist(pos[k], orig[k]) for k in pos)
    return 10000 * c + 8000 * t + 3000 * w + move


def fix(pos, edges, seed=7):
    rng = random.Random(seed)
    orig = dict(pos)
    best = cost(pos, orig, edges)
    for step in (240.0, 160.0, 120.0, 80.0, 50.0, 30.0, 16.0):
        for _round in range(6):
            improved = False
            keys = list(pos)
            rng.shuffle(keys)
            for k in keys:
                x, y = pos[k]
                for dx, dy in ((step, 0), (-step, 0), (0, step), (0, -step), (step, step), (-step, step), (step, -step), (-step, -step)):
                    pos[k] = (x + dx, y + dy)
                    c = cost(pos, orig, edges)
                    if c < best - 0.5:
                        best, x, y, improved = c, x + dx, y + dy, True
                    else:
                        pos[k] = (x, y)
            if not improved:
                break
    return pos


def main(argv):
    write = "--write" in argv
    for tree in ("spec", "grace"):
        path, doc, nodes = load(tree)
        pos = {n["id"]: tuple(n["ui"]["pos"]) for n in nodes}
        edges = edges_of(nodes, set(pos))
        before = problems(pos, edges)
        fixed, best = None, None
        for seed in range(6):          # a few restarts; keep the cleanest, then the smallest move
            cand = fix(dict(pos), edges, seed)
            key = (sum(problems(cand, edges)[:2]), cost(cand, pos, edges))
            if best is None or key < best:
                fixed, best = cand, key
        after = problems(fixed, edges)
        moved = sum(1 for k in pos if math.dist(pos[k], fixed[k]) > 0.5)
        print(f"{tree}: crossings/through/crowded {before} -> {after}; moved {moved} of {len(pos)} nodes, "
              f"max shift {max(math.dist(pos[k], fixed[k]) for k in pos):.0f}")
        if write:
            for n in nodes:
                n["ui"]["pos"] = [round(fixed[n["id"]][0], 1), round(fixed[n["id"]][1], 1)]
            path.write_text(json.dumps(doc, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main(sys.argv[1:])
