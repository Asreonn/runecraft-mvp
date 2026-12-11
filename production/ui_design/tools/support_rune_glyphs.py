"""Support-tower rune glyphs (final polish 2026-11-27): the 14 supporter bodies had no icon of their own (they borrowed
attacker icons; icon_tw_support_* missing). Same Rune Language as tower_rune_glyphs.json — straight 2.2 px staves on a
28 x 42 box — plus one family mark every supporter shares: a short base bar under the stave (supporters never attack).
The shape says the mechanic (data/supporter_bodies_v1.json coverage / clock / target policy).
    python3 production/ui_design/tools/support_rune_glyphs.py   # merges support_* into tower_rune_glyphs.json
"""
import json, os
HERE = os.path.dirname(__file__)
BASE = [(7, 42), (21, 42)]
STAVE = lambda y0=4, y1=42: [(14, y0), (14, y1)]
D = {
    # tight aura: a small diamond on the stave
    "support_core": [STAVE(), [(14, 9), (20, 15), (14, 21), (8, 15), (14, 9)]],
    # wide circle: a broad horizon roof over the stave
    "support_horizon": [STAVE(10), [(0, 22), (14, 8), (28, 22)], [(4, 30), (24, 30)]],
    # cone (lodestone): a wedge opening to one side
    "support_director": [STAVE(), [(14, 24), (27, 8)], [(14, 24), (27, 24)], [(27, 8), (27, 24)]],
    # pulse window: the stave breaks into one sharp beat
    "support_pulse": [[(14, 4), (14, 14), (5, 19), (23, 27), (14, 32), (14, 42)]],
    # attacker-area link: two staves joined by a bond
    "support_resonator": [[(7, 4), (7, 36)], [(21, 4), (21, 36)], [(7, 12), (21, 26)], [(7, 26), (21, 12)]],
    # ring seal: a hollow ring, the stave never enters its centre
    "support_annulus": [[(14, 2), (26, 14), (14, 26), (2, 14), (14, 2)], [(14, 8), (20, 14), (14, 20), (8, 14), (14, 8)], STAVE(26)],
    # two targets at once: twin staves, twin heads
    "support_twins": [[(8, 6), (8, 42)], [(20, 6), (20, 42)], [(3, 12), (8, 6), (13, 12)], [(15, 12), (20, 6), (25, 12)]],
    # dwell ramp: branches grow the longer it holds
    "support_accumulator": [STAVE(), [(14, 32), (18, 28)], [(14, 24), (22, 16)], [(14, 16), (26, 4)]],
    # overlap of two fields: two rings crossing over the stave
    "support_crossing": [[(9, 4), (16, 11), (9, 18), (2, 11), (9, 4)], [(19, 4), (26, 11), (19, 18), (12, 11), (19, 4)], STAVE(18)],
    # one target by threat: a locked frame on the stave's head
    "support_tracker": [[(8, 2), (20, 2), (20, 14), (8, 14), (8, 2)], [(4, 8), (8, 8)], [(20, 8), (24, 8)], STAVE(14)],
    # link graph: a lace woven between two staves
    "support_weaver": [[(6, 6), (6, 36)], [(22, 6), (22, 36)], [(6, 8), (22, 16), (6, 24), (22, 32)]],
    # sacrifice monolith: a standing slab with its mark
    "support_sacrifice": [[(8, 4), (20, 4), (20, 30), (8, 30), (8, 4)], [(11, 12), (17, 12)], [(14, 12), (14, 22)], STAVE(30)],
    # below 40 % health: the cut line and a fall under it
    "support_threshold": [STAVE(4, 24), [(1, 24), (27, 24)], [(7, 30), (14, 37), (21, 30)], [(14, 37), (14, 42)]],
    # three partners: a triangle constellation over the stave
    "support_constellation": [[(14, 3), (26, 25), (2, 25), (14, 3)], [(14, 13), (14, 25)], STAVE(25)],
}


def glyph(lines):
    parts = []
    for pts in lines + [BASE]:
        d = "M%s,%s" % pts[0] + "".join("L%s,%s" % p for p in pts[1:])
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
        parts.append({"type": "path", "x": min(xs), "y": min(ys), "w": max(xs) - min(xs), "h": max(ys) - min(ys), "d": d,
                      "stroke": {"c": "#ece6d6", "w": 2.2, "cap": "square", "join": None}, "fill": None})
    return {"box": [0, 0, 28, 42], "parts": parts}


if __name__ == "__main__":
    p = os.path.join(HERE, "tower_rune_glyphs.json")
    G = json.load(open(p))
    for k, v in D.items():
        G[k] = glyph(v)
    json.dump(G, open(p, "w"), indent=1)
    print("support glyphs:", len(D))
