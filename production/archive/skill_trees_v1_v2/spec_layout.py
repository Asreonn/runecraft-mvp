#!/usr/bin/env python3
"""Deterministic PoE2-style layout for the Specialization web (Uzmanlık Ağı) + a connection audit.

    python3 tools/meta/spec_layout.py [--png tests/artifacts/meta_layout/spec_web.png]

Input  data/meta/specialization_v1.json (graph only: neighbors_any / requires_active_all, section = sector).
Output data/meta/specialization_layout_v1.json (positions, sector wedges, sector order) — the single layout source for
       the game screen and the Penpot design; docs/research/meta_layout/SPEC_LAYOUT_AUDIT.md (crossings, long links);
       an optional preview PNG.
Method (user 2026-11-20: "not random links like now — tidy like PoE2"):
  1. sector order around the hub minimises Σ links × ring distance (hybrids and direct cross links; the five rune
     sectors stay together because the rune oath U01 opens all of them) — exhaustive over cyclic orders;
  2. each sector owns a wedge sized by its node count; nodes sit on rings by graph distance from the sector's entry;
  3. inside a ring nodes are ordered by the mean angle of their already placed neighbours (barycentre sweeps), then
     spread evenly across the wedge — branches fan outwards instead of crossing;
  4. hybrid bridges (4.12) sit on the outer ring at the circular mean of the sectors they join;
  5. the audit counts edge crossings and lists links that still span non-adjacent sectors (candidates for rewiring).
"""
import itertools
import json
import math
import sys
from collections import defaultdict, deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "data/meta/specialization_v1.json"
OUT = ROOT / "data/meta/specialization_layout_v1.json"
AUDIT = ROOT / "docs/research/meta_layout/SPEC_LAYOUT_AUDIT.md"

CENTER, HYBRID = "4.1", "4.12"
R_ORIGIN, R_FIRST, R_STEP = 150.0, 300.0, 95.0
PAD = math.radians(3.0)


def sec(n):
    return n["section"].split(".")[0] + "." + n["section"].split(".")[1].strip() if "." in n["section"] else n["section"]


def load():
    d = json.loads(SRC.read_text())
    nodes = {n["id"]: n for n in d["nodes"]}
    adj = defaultdict(set)
    for n in d["nodes"]:
        for m in n["neighbors_any"] + n["requires_active_all"]:
            adj[n["id"]].add(m)
            adj[m].add(n["id"])
    for k in nodes:
        nodes[k]["_sec"] = ".".join(nodes[k]["section"].split(".")[:2]).strip(". ")
    return d, nodes, adj


def edges_of(adj):
    return sorted({tuple(sorted((a, b))) for a in adj for b in adj[a]})


def sector_order(nodes, adj, sectors):
    w = defaultdict(float)
    for a, b in edges_of(adj):
        sa, sb = nodes[a]["_sec"], nodes[b]["_sec"]
        if sa != sb and sa in sectors and sb in sectors:
            w[tuple(sorted((sa, sb)))] += 1.0
    for x in sectors:                                   # hybrids count once per pair of sectors they join
        pass
    hyb = [k for k in nodes if nodes[k]["_sec"] == HYBRID]
    for h in hyb:
        joined = sorted({nodes[m]["_sec"] for m in adj[h] if nodes[m]["_sec"] in sectors})
        for a, b in itertools.combinations(joined, 2):
            w[(a, b)] += 2.0
    runes = [s for s in sectors if nodes[next(k for k in nodes if nodes[k]["_sec"] == s)]["section"].split("—")[0].strip().endswith("Rün")]
    for a, b in itertools.combinations(sorted(runes), 2):
        w[(a, b)] += 1.5                                # U01 opens every rune sector: keep them contiguous
    first, rest = sectors[0], sectors[1:]
    best, best_cost = None, 1e18
    n = len(sectors)
    for perm in itertools.permutations(rest):
        if perm[0] > perm[-1]:
            continue                                    # mirror image of an order already tried
        order = (first,) + perm
        pos = {s: i for i, s in enumerate(order)}
        cost = 0.0
        for (a, b), v in w.items():
            dd = abs(pos[a] - pos[b])
            cost += v * min(dd, n - dd)
        if cost < best_cost:
            best, best_cost = order, cost
    return list(best), best_cost, w


def circ_mean(angles):
    if not angles:
        return None
    x = sum(math.cos(a) for a in angles)
    y = sum(math.sin(a) for a in angles)
    return math.atan2(y, x)


def ang_dist(a, b):
    d = (a - b) % (2 * math.pi)
    return min(d, 2 * math.pi - d)


def layout(d, nodes, adj):
    sectors = sorted({nodes[k]["_sec"] for k in nodes} - {CENTER, HYBRID}, key=lambda s: [int(x) for x in s.split(".")])
    order, cost, weights = sector_order(nodes, adj, sectors)
    sizes = {s: sum(1 for k in nodes if nodes[k]["_sec"] == s) for s in order}
    total = sum(sizes.values())
    wedges, a0 = {}, -math.pi / 2                      # start at the top, clockwise in screen space
    for s in order:
        span = 2 * math.pi * sizes[s] / total
        wedges[s] = (a0, a0 + span)
        a0 += span
    pos, ang, rad = {}, {}, {}
    hub = d["hub"]
    pos[hub] = (0.0, 0.0)
    # origins: at the circular mean of the sectors they open
    for oath, oid in d["origins"].items():
        opened = {nodes[m]["_sec"] for m in adj[oid] if nodes[m]["_sec"] in wedges}
        a = circ_mean([sum(wedges[s]) / 2 for s in opened]) if opened else 0.0
        ang[oid], rad[oid] = a, R_ORIGIN
    # sector rings
    for s in order:
        members = [k for k in nodes if nodes[k]["_sec"] == s]
        entry = [k for k in members if any(nodes[m]["_sec"] == CENTER for m in adj[k])] or members[:1]
        depth = {k: 0 for k in entry}
        q = deque(entry)
        while q:
            k = q.popleft()
            for m in adj[k]:
                if m in members and m not in depth:
                    depth[m] = depth[k] + 1
                    q.append(m)
        for k in members:
            depth.setdefault(k, max(depth.values()) + 1)
        lo, hi = wedges[s]
        rings = defaultdict(list)
        for k in members:
            rings[depth[k]].append(k)
        mid = (lo + hi) / 2
        for dpt in sorted(rings):
            ring = rings[dpt]
            def key(k):
                placed = [ang[m] for m in adj[k] if m in ang and (nodes[m]["_sec"] == s or nodes[m]["_sec"] == CENTER)]
                a = circ_mean(placed)
                return (((a - lo) % (2 * math.pi)) if a is not None else (mid - lo)), k
            ring.sort(key=key)
            n = len(ring)
            for i, k in enumerate(ring):
                t = (i + 0.5) / n
                ang[k] = lo + PAD + (hi - lo - 2 * PAD) * t
                rad[k] = R_FIRST + R_STEP * dpt
        # two barycentre refinement sweeps (outer rings follow the inner ones)
        for _ in range(2):
            for dpt in sorted(rings)[1:]:
                ring = rings[dpt]
                ring.sort(key=lambda k: (((circ_mean([ang[m] for m in adj[k] if m in ang and nodes[m]["_sec"] == s and m not in ring]) or mid) - lo) % (2 * math.pi), k))
                for i, k in enumerate(ring):
                    ang[k] = lo + PAD + (hi - lo - 2 * PAD) * (i + 0.5) / len(ring)
    # remaining centre nodes (targeting / profile nodes of 4.1): between the hub and the origins they hang on
    for k in nodes:
        if nodes[k]["_sec"] == CENTER and k not in ang and k != hub:
            nb = [ang[m] for m in adj[k] if m in ang]
            ang[k] = circ_mean(nb) if nb else 0.0
            rad[k] = R_ORIGIN * 0.62 if any(m == hub for m in adj[k]) else R_ORIGIN * 1.45
    # hybrids: the outer BRIDGE RING, at the circular mean of the nodes they join; their links (and every other
    # cross-sector link) are routed radially out to the ring and along it, never across the web (see `routes`)
    r_out = max(rad.values()) + R_STEP * 1.3
    hyb = [k for k in nodes if nodes[k]["_sec"] == HYBRID]
    for k in hyb:
        ang[k] = circ_mean([ang[m] for m in adj[k] if m in ang]) or 0.0
        rad[k] = r_out
    hs = sorted(hyb, key=lambda k: ang[k] % (2 * math.pi))
    for _ in range(60):                                 # at least 4° apart on the ring
        moved = False
        for a, b in zip(hs, hs[1:] + hs[:1]):
            if (ang[b] - ang[a]) % (2 * math.pi) < math.radians(4.0):
                ang[a] -= math.radians(0.5)
                ang[b] += math.radians(0.5)
                moved = True
        if not moved:
            break
    # same-angle collisions on one ring (centre nodes): nudge apart
    for k in ang:
        if k not in pos:
            pos[k] = (rad[k] * math.cos(ang[k]), rad[k] * math.sin(ang[k]))
    return order, cost, weights, wedges, pos, ang


def seg_cross(p1, p2, p3, p4):
    def o(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    d1, d2, d3, d4 = o(p3, p4, p1), o(p3, p4, p2), o(p1, p2, p3), o(p1, p2, p4)
    return (d1 * d2 < 0) and (d3 * d4 < 0)


def crossings(edges, pos):
    n = 0
    for (a, b), (c, e) in itertools.combinations(edges, 2):
        if len({a, b, c, e}) < 4:
            continue
        if seg_cross(pos[a], pos[b], pos[c], pos[e]):
            n += 1
    return n


def main():
    png = None
    if "--png" in sys.argv:
        png = Path(sys.argv[sys.argv.index("--png") + 1])
    d, nodes, adj = load()
    order, cost, weights, wedges, pos, ang = layout(d, nodes, adj)
    edges = edges_of(adj)
    straight = [(a, b) for a, b in edges if not (nodes[a]["_sec"] != nodes[b]["_sec"] and CENTER not in (nodes[a]["_sec"], nodes[b]["_sec"]))]
    cr = crossings(straight, pos)
    pos_index = {s: i for i, s in enumerate(order)}
    n = len(order)
    far = []
    for h in sorted(k for k in nodes if nodes[k]["_sec"] == HYBRID):
        joined = sorted({nodes[m]["_sec"] for m in adj[h] if nodes[m]["_sec"] in pos_index})
        for a, b in itertools.combinations(joined, 2):
            dd = abs(pos_index[a] - pos_index[b])
            if min(dd, n - dd) > 1:
                far.append((h, a, b, min(dd, n - dd)))
    lengths = sorted(((math.dist(pos[a], pos[b]), a, b) for a, b in edges), reverse=True)
    names = {s: next(nodes[k]["section"] for k in nodes if nodes[k]["_sec"] == s) for s in order}
    bridge_r = max(math.hypot(*pos[k]) for k in pos)
    routes = {}
    for a, b in edges:
        if nodes[a]["_sec"] != nodes[b]["_sec"] and CENTER not in (nodes[a]["_sec"], nodes[b]["_sec"]):
            routes[f"{a}|{b}"] = "ring"                  # draw radially out to the bridge ring, then along its arc
    out = {"version": 1, "source": "tools/meta/spec_layout.py", "units": "web units; hub at (0,0), y down",
           "bridge_ring_r": round(bridge_r, 1), "routes": routes,
           "sector_order": order, "sector_names": names,
           "wedges": {s: [round(math.degrees(a), 2), round(math.degrees(b), 2)] for s, (a, b) in wedges.items()},
           "nodes": {k: [round(x, 1), round(y, 1)] for k, (x, y) in sorted(pos.items())}}
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n")
    AUDIT.parent.mkdir(parents=True, exist_ok=True)
    lines = ["# Uzmanlık Ağı — yerleşim ve bağlantı denetimi", "",
             "`python3 tools/meta/spec_layout.py` (deterministik). Kaynak graf: `data/meta/specialization_v1.json`; çıktı "
             "`data/meta/specialization_layout_v1.json`.", "",
             f"- Düğüm {len(nodes)}, bağlantı {len(edges)}; sektörler arası {len(edges) - len(straight)} bağ köprü halkası "
             f"üzerinden (radyal çıkış + yay), düz çizilen {len(straight)} bağ arasında kesişen çift **{cr}**.",
             f"- Sektör sırası (saat yönü, tepeden): " + " → ".join(f"{s} {names[s].split(' ', 1)[1]}" for s in order),
             f"- Sıra maliyeti (Σ bağ × halka uzaklığı): {cost:.1f}", "",
             "## Komşu olmayan sektörleri birleştiren hibritler (yeniden bağlanma adayı)", ""]
    lines += [f"- `{h}` ({nodes[h].get('name_tr', '')}): {a} ↔ {b}, {dd} sektör uzak" for h, a, b, dd in far] or ["- yok"]
    lines += ["", "## En uzun 12 bağlantı", ""]
    lines += [f"- `{a}`–`{b}` {L:.0f}" for L, a, b in lengths[:12]]
    AUDIT.write_text("\n".join(lines) + "\n")
    print(f"nodes {len(nodes)} edges {len(edges)} crossings {cr} order-cost {cost:.1f} far-hybrids {len(far)}")
    print("order:", " ".join(order))
    if png:
        draw(png, nodes, adj, edges, pos, wedges, order, names, bridge_r)


def draw(path, nodes, adj, edges, pos, wedges, order, names, bridge_r):
    from PIL import Image, ImageDraw
    S = 1600
    img = Image.new("RGB", (S, S), (20, 24, 32))
    g = ImageDraw.Draw(img)
    R = bridge_r + 150
    tf = lambda p: (S / 2 + p[0] / R * S / 2 * 0.95, S / 2 + p[1] / R * S / 2 * 0.95)
    inner = max(math.hypot(*pos[k]) for k in pos if nodes[k]["_sec"] != HYBRID)
    for s, (a, b) in wedges.items():
        g.line([tf((0, 0)), tf((inner * 1.05 * math.cos(a), inner * 1.05 * math.sin(a)))], fill=(45, 52, 66))
        m = (a + b) / 2
        g.text(tf(((R - 70) * math.cos(m), (R - 70) * math.sin(m))), names[s].split(" ", 1)[1][:18], fill=(200, 190, 160))
    g.ellipse([tf((-bridge_r, -bridge_r)), tf((bridge_r, bridge_r))], outline=(40, 60, 85))

    def arc(a0, a1, r):
        d = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
        n = max(2, int(abs(d) / 0.03))
        return [tf((r * math.cos(a0 + d * i / n), r * math.sin(a0 + d * i / n))) for i in range(n + 1)]
    for a, b in edges:
        ring = nodes[a]["_sec"] != nodes[b]["_sec"] and CENTER not in (nodes[a]["_sec"], nodes[b]["_sec"])
        if not ring:
            g.line([tf(pos[a]), tf(pos[b])], fill=(150, 150, 150))
            continue
        pa, pb = math.atan2(pos[a][1], pos[a][0]), math.atan2(pos[b][1], pos[b][0])
        pts = [tf(pos[a]), tf((bridge_r * math.cos(pa), bridge_r * math.sin(pa)))] + arc(pa, pb, bridge_r) + [tf(pos[b])]
        g.line(pts, fill=(90, 140, 190))
    for k, p in pos.items():
        c = {"keystone": (240, 190, 60), "notable": (120, 200, 240)}.get(nodes[k].get("type", ""), (210, 210, 210))
        r = 7 if nodes[k].get("type") == "keystone" else 5 if nodes[k].get("type") == "notable" else 3
        x, y = tf(p)
        g.ellipse([x - r, y - r, x + r, y + r], fill=c)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("png", path)


if __name__ == "__main__":
    main()
