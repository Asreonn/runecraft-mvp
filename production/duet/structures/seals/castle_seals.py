"""Castle seal looks on the approved castle5 grid (56x56x66, front = -y, x-mirror symmetric).

castle5_damaged(+biomes)  castle15: bitten tower tops, cracks, torn banners, roof holes, missing merlons,
                          rubble and a timber scaffold, all mirrored left/right.
castle5_night_lights      night: glowing slit panes, cornice braziers and two gate braziers (overlay).
castle5_damaged_night_lights  the same overlay checked against the damaged castle.
castle5_breach_gate       two_entries: free-standing broken castle wall gate (cream/royal), open and symmetric.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from seallib import V, P, capture, clone, Overlay, mbox, mset, paint_solid, scorch_edges, finish

W = 56
BASE = {   # same plinth colours as castle5.py
    "mountain": ("9A988F", "8C8A82", "B2B0A8"),
    "glacier": ("A6B6C6", "98A8B9", "C0CDD9"),
    "canyon": ("BE8C5E", "B07F53", "D4A479"),
    "volcanic": ("56525B", "4B4850", "6E6A73"),
}


def mir_pts(pts):
    return list(pts) + [(W - 1 - x, y, z) for x, y, z in pts]


def damaged(intact):
    g = clone(intact)
    before = g.v != 0
    # 1) bite out of each front tower's front roof edge (cornice, band and the first roof steps)
    for tx in (7, 35):
        ty = 7
        g.box(tx + 5, ty - 2, 28, tx + 9, ty + 1, 30, None)          # cornice notch
        g.box(tx + 6, ty - 1, 26, tx + 8, ty + 1, 28, None)          # upper band notch
        g.box(tx + 4, ty, 30, tx + 10, ty + 3, 34, None)             # roof steps
        g.box(tx + 5, ty + 3, 32, tx + 9, ty + 5, 34, None)
        g.box(tx + 5, ty + 5, 38, tx + 9, ty + 9, 42, None)          # gold finial knocked off
        g.box(tx + 6, ty + 6, 38, tx + 8, ty + 8, 39, "gold")         # stub
    # 2) two roof holes on the keep, mirrored, with charred rafters
    for x0 in (17, 35):
        g.box(x0, 15, 34, x0 + 4, 20, 40, None)
        g.box(x0, 15, 33, x0 + 4, 20, 34, "cave_dark")
        g.box(x0 - 1, 17, 34, x0 + 5, 18, 35, "timber_dark")
    # 3) missing merlons and notches on the front rim (corners), rubble below
    for x in (4, 8, 12):
        mbox(g, x, 0, 3, x + 2, 1, 5, None)
    mbox(g, 0, 4, 4, 1, 6, 5, None); mbox(g, 0, 8, 3, 1, 10, 5, None)
    removed = before & (g.v == 0)
    scorch_edges(g, removed, "soot", only=["cream", "cream_b", "cream_c", "marble", "royal", "royal_b", "royal_dark"])
    # 4) torn front banners on the front towers (ragged hem), and on the side faces
    for tx in (7,):
        y = 6
        for x, z in [(12, 15), (13, 15), (14, 15), (15, 15), (12, 16), (13, 16), (15, 16), (12, 17), (12, 18), (15, 17)]:
            pass
    tear = [(12, 6, z) for z in range(15, 19)] + [(13, 6, z) for z in range(15, 17)] + [(14, 6, 15)] + \
           [(15, 6, z) for z in range(15, 18)]
    for x, y, z in mir_pts(tear):
        g.set(x, y, z, None)
    side_tear = [(6, 12, z) for z in range(15, 18)] + [(6, 13, 15), (6, 15, 15), (6, 15, 16)]
    for x, y, z in mir_pts(side_tear):
        g.set(x, y, z, None)
    # 5) cracks (repaint only): front tower faces, gatehouse front, tower side faces, keep front
    crack_front = [(9, 7, 25), (9, 7, 24), (10, 7, 23), (10, 7, 22), (9, 7, 21), (9, 7, 20), (10, 7, 19),
                   (11, 7, 18), (11, 7, 17), (10, 7, 16), (10, 7, 15), (9, 7, 14), (9, 7, 13), (10, 7, 12),
                   (10, 7, 11), (11, 7, 10)]
    crack_gate = [(20, 5, 23), (21, 5, 22), (21, 5, 21), (20, 5, 20), (20, 5, 19), (21, 5, 18), (21, 5, 17)]
    crack_side = [(7, 18, 24), (7, 17, 23), (7, 17, 22), (7, 18, 21), (7, 19, 20), (7, 19, 19), (7, 18, 18),
                  (7, 18, 17), (7, 17, 16)]
    crack_keep = [(17, 14, 30), (17, 14, 29), (18, 14, 28), (18, 14, 27), (17, 14, 26)]
    paint_solid(g, mir_pts(crack_front + crack_gate + crack_keep), "crack")
    # the -x face of the left tower is x=7 (the side crack sits one voxel in: repaint the face voxel x=7)
    paint_solid(g, mir_pts(crack_side), "crack")
    # 6) rubble on the base step in front of the towers and below the rim gaps (z4, single layer + a few stacked)
    rubble = [(4, 3, 1, 2, 1, "cream_b"), (7, 4, 2, 2, 1, "cream_dark"), (11, 3, 2, 1, 1, "cream_b"),
              (13, 4, 1, 1, 2, "cream_dark"), (2, 6, 2, 2, 1, "cream_b"), (9, 5, 1, 1, 1, "marble"),
              (15, 3, 2, 2, 1, "cream_c"), (5, 3, 1, 1, 2, "royal")]
    for x, y, sx, sy, sz, m in rubble:
        if not g.v[x:x + sx, y:y + sy, 4:4 + sz].any():
            mbox(g, x, y, 4, x + sx, y + sy, 4 + sz, m)
    # 7) timber scaffold in front of each front tower's outer half (poles, planks, braces), reaching the bite
    for (px0, px1) in ((7, 12),):
        for x in (px0, px1 - 1):
            mbox(g, x, 3, 4, x + 1, 4, 32, "timber_light")
            mbox(g, x, 5, 4, x + 1, 6, 30, "timber_light")
        for z in (12, 20, 28):
            mbox(g, px0 - 1, 3, z, px1 + 1, 6, z + 1, "timber")
            mbox(g, px0, 4, z, px1, 6, z + 1, "timber_b")
        for k in range(7):                      # one diagonal brace per bay, on the outer plane
            mset(g, px0 + 1 + (k * 3) // 7, 3, 13 + k, "timber_dark")
            mset(g, px1 - 2 - (k * 3) // 7, 3, 21 + k, "timber_dark")
        mbox(g, px0, 3, 30, px0 + 1, 4, 32, "rope"); mbox(g, px1 - 1, 3, 30, px1, 4, 32, "rope")
        mbox(g, px0 + 1, 4, 13, px0 + 3, 6, 15, "sack")     # mortar sacks on the planks
        mbox(g, px1 - 3, 4, 21, px1 - 1, 6, 22, "cream_b")  # spare blocks
    return g


def biome(g, bid, base_names):
    """Repaint base and rim (z < 5) like castle5.py does for castle5_<biome>."""
    h = clone(g)
    base, base_b, step = BASE[bid]
    names = {"cream_dark": f"plinth_{bid}", "cream_b": f"plinth_b_{bid}", "cream_c": f"plinth_step_{bid}"}
    V.PALETTE[names["cream_dark"]] = (base, 0)
    V.PALETTE[names["cream_b"]] = (base_b, 0)
    V.PALETTE[names["cream_c"]] = (step, 0)
    low = np.zeros(h.v.shape, bool)
    low[:, :, :5] = True
    v0 = h.v.copy()
    for old, new in names.items():
        if old not in h.names:
            continue
        mask = (v0 == h.names.index(old)) & (low | (old == "cream_dark"))
        h.v[mask] = h.mid(new)
    return h


def night_lights(base):
    o = Overlay(base)
    bv = base.v
    glass = base.names.index("glass_dark") if "glass_dark" in base.names else -1
    # glowing panes over every exposed dark slit face (one voxel proud, same size as the slit)
    if glass > 0:
        for x, y, z in zip(*np.nonzero(bv == glass)):
            for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < bv.shape[0] and 0 <= ny < bv.shape[1] and bv[nx, ny, z] == 0:
                    o.set(nx, ny, z, "window_warm")
    # cornice braziers on each tower's outer corner (iron bowl, flame, bright tip)
    for x0, y0 in ((5, 5), (49, 5), (5, 49), (49, 49)):
        if o.free(x0, y0, 30, x0 + 2, y0 + 2, 34):
            o.box(x0, y0, 30, x0 + 2, y0 + 2, 31, "iron")
            o.box(x0, y0, 31, x0 + 2, y0 + 2, 33, "fire")
            o.box(x0, y0, 33, x0 + 1, y0 + 1, 34, "fire_yellow") if x0 < 28 else o.box(x0 + 1, y0, 33, x0 + 2, y0 + 1, 34, "fire_yellow")
    # two standing braziers flanking the gate steps
    for x0 in (16,):
        for xa in (x0, W - x0 - 3):
            if o.free(xa, 2, 4, xa + 3, 5, 15):
                o.box(xa, 2, 4, xa + 3, 5, 5, "stone_dark")
                o.box(xa + 1, 3, 5, xa + 2, 4, 11, "iron")
                o.box(xa, 2, 11, xa + 3, 5, 12, "iron")
                o.box(xa, 2, 12, xa + 3, 5, 14, "fire")
                o.box(xa + 1, 3, 14, xa + 2, 4, 15, "fire_yellow")
    return o


def breach_gate():
    """Free-standing broken castle wall gate, 40x16x40 (5x2 m), front -y, mirrored left/right."""
    g = V.Grid(40, 16, 40)
    g.box(0, 2, 0, 40, 14, 2, "cream_dark")
    g.vary("cream_dark", ["cream_b"], cell=(4, 4, 2), seed=4, prob=0.3)
    # wall stubs x1..14 / x26..39, 8 deep (y4..12)
    mbox(g, 1, 4, 2, 14, 12, 26, "cream")
    g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=9, prob=0.4)
    mbox(g, 1, 4, 2, 14, 12, 4, "marble")                       # foot band
    mbox(g, 0, 3, 24, 14, 13, 26, "marble")                     # walkway cornice
    for x in (1, 5, 9):                                         # merlons, front and back rows
        for y in (3, 11):
            mbox(g, x, y, 26, x + 2, y + 2, 29, "cream")
    mbox(g, 6, 3, 11, 8, 4, 18, "glass_dark")                   # arrow slit on the front
    mbox(g, 6, 12, 11, 8, 13, 18, "glass_dark")
    # royal jambs on the front face only, gold edge; the arch broke off above the springers
    mbox(g, 12, 3, 2, 14, 4, 21, "royal")
    mbox(g, 13, 2, 2, 14, 3, 19, "gold")
    mbox(g, 14, 3, 19, 16, 4, 21, "royal")                      # springer stub
    mbox(g, 14, 3, 18, 15, 4, 19, "royal_dark")
    # broken top corners of the stubs, charred
    mbox(g, 12, 3, 22, 14, 13, 29, None)
    mbox(g, 11, 3, 25, 12, 13, 29, None)
    mbox(g, 12, 4, 21, 14, 12, 22, "soot")
    mbox(g, 11, 4, 24, 12, 12, 25, "soot")
    # gate leaves swung wide and hanging off one hinge: flat against the inner jambs
    mbox(g, 14, 5, 2, 15, 12, 17, "door_wood")
    g.vary("door_wood", ["frame_wood"], cell=(64, 2, 64), seed=2, prob=0.5, brick=False)
    mbox(g, 14, 5, 6, 15, 12, 7, "iron"); mbox(g, 14, 5, 13, 15, 12, 14, "iron")
    mbox(g, 14, 9, 17, 15, 12, 19, None)                        # splintered top
    # fallen arch blocks and rubble, mirrored
    for x, y, sx, sy, sz, m in ((16, 1, 2, 2, 2, "royal"), (15, 13, 2, 2, 1, "cream_b"), (3, 0, 2, 2, 1, "cream_b"),
                                (7, 13, 2, 2, 1, "cream_c"), (10, 1, 1, 1, 1, "marble"), (17, 13, 1, 1, 1, "royal_dark")):
        mbox(g, x, y, 2, x + sx, y + sy, 2 + sz, m)
    g.box(19, 1, 2, 21, 3, 3, "gold")                           # the keystone, on the threshold
    return g


if __name__ == "__main__":
    which = set(sys.argv[1:]) or {"damaged", "night", "breach"}
    intact = capture("castle5")
    dmg = damaged(intact)
    if "damaged" in which:
        finish("castle5_damaged", dmg)
        for bid in BASE:
            os.environ["DUET_NO_RENDER_ONE"] = "1"
            finish(f"castle5_damaged_{bid}", biome(dmg, bid, None))
    if "night" in which:
        o = night_lights(intact)
        finish("castle5_night_lights", o.g, preview_grid=o.combined())
        o2 = night_lights(dmg)
        finish("castle5_damaged_night_lights", o2.g, preview_grid=o2.combined())
    if "breach" in which:
        finish("castle5_breach_gate", breach_gate())
