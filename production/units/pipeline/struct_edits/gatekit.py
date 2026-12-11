"""Shared edit for the three camp gates (both reviewers on all three: empty goalpost frame, red 'tray' caps, a slab
across the road, no logs or cloth from one side). Enemies walk through the gate, so the leaves stand OPEN against the
posts and the passage stays clear."""
from _common import load, finish, recolor, lowest_above

WOOD, WOOD_D, WOOD_L, DARK = "#6f5238", "#5c3c27", "#80593a", "#3e281a"
RED, RED_D, CREAM, IRON, IRON_L = "#a3222b", "#8c1c24", "#dbc9a3", "#2e2a28", "#55504c"
POSTS = ((0, 15), (56, 71))


def gate(name: str, iron: bool = False, drape: bool = True, banner: bool = False):
    m = load(name)
    lintel_bottom = lowest_above(m, 12, 36, y_from=6)          # 44 (the slab is y 0..3)
    m.carve(0, 23, 0, 3, 16, 55)                                # no slab across the road
    m.carve(0, 23, 4, lintel_bottom - 1, 16, 55)                 # old hanging bits in the opening
    xs = [x for x in range(24) if m.vm.solid[x, lintel_bottom + 2, 36]]
    lx0, lx1 = min(xs), max(xs)                                   # the lintel's two faces (cloth hangs from them)
    for z0, z1 in POSTS:
        recolor(m, 0, 23, 3, 55, z0, z1, RED, WOOD)            # flush red patches -> timber
        m.carve(0, 23, 50, 67, z0, z1)                          # red tray caps
        for i, zl in enumerate(range(z0, z1 + 1, 4)):           # clustered logs with sharpened tips
            for j, xl in enumerate(range(0, 24, 6)):
                h = 54 + (0, 3, 1, 4, 2)[(i + j) % 5]
                c = WOOD_D if (i + j) % 2 == 0 else WOOD
                m.box(xl, xl + 5, 50, h, zl, zl + 3, c)
                m.box(xl + 1, xl + 4, h + 1, h + 2, zl, zl + 3, WOOD_L)
                m.box(xl + 2, xl + 3, h + 3, h + 4, zl + 1, zl + 2, WOOD_L)
        for zz in range(z0 + 4, z1 + 1, 4):                     # log seams down the post faces
            m.paint(0, 0, 3, 53, zz, zz, DARK); m.paint(23, 23, 3, 53, zz, zz, DARK)
        for xx in (6, 12, 18):
            m.paint(xx, xx, 3, 53, z0, z0, DARK); m.paint(xx, xx, 3, 53, z1, z1, DARK)
        for yb in ((12, 14), (36, 38)) if not iron else ((8, 11), (24, 27), (40, 43)):
            m.box(0, 23, yb[0], yb[1], z0, z0, IRON); m.box(0, 23, yb[0], yb[1], z1, z1, IRON)
            m.box(0, 0, yb[0], yb[1], z0, z1, IRON); m.box(23, 23, yb[0], yb[1], z0, z1, IRON)
        m.box(0, 23, 44, 49, z0, z0, RED); m.box(0, 23, 44, 49, z1, z1, RED)    # war cloth wrapped high on the post
        m.box(0, 0, 44, 49, z0, z1, RED); m.box(23, 23, 44, 49, z0, z1, RED)
    # open leaves: heavy log doors swung back against the posts (passage stays clear)
    for z0, z1 in ((16, 19), (52, 55)):
        m.box(0, 23, 3, lintel_bottom - 3, z0, z1, WOOD_D)
        for xx in range(4, 24, 5):
            m.paint(xx, xx, 3, lintel_bottom - 3, z0, z1, DARK)
        for yy in (8, lintel_bottom - 9):
            m.box(0, 23, yy, yy + 1, z0, z1, IRON)
    if drape:                                                    # crimson cloth hanging from the lintel, both faces
        for x in (lx0, lx1):
            for z0, z1 in ((22, 33), (38, 49)):
                m.box(x, x, lintel_bottom - 9, lintel_bottom - 1, z0, z1, RED)
                m.box(x, x, lintel_bottom - 9, lintel_bottom - 9, z0, z1, RED_D)
                m.paint(x, x, lintel_bottom - 6, lintel_bottom - 3, z0 + 4, z1 - 4, CREAM)
                m.paint(x, x, lintel_bottom - 5, lintel_bottom - 5, z0 + 5, z0 + 5, DARK)
                m.paint(x, x, lintel_bottom - 5, lintel_bottom - 5, z1 - 5, z1 - 5, DARK)
    if banner:                                                   # variant b: one big skull banner in the middle
        for x in (lx0, lx1):
            m.box(x, x, lintel_bottom - 16, lintel_bottom - 1, 29, 42, RED)
            m.carve(x, x, lintel_bottom - 16, lintel_bottom - 15, 34, 37)
            m.paint(x, x, lintel_bottom - 9, lintel_bottom - 3, 32, 39, CREAM)
            m.paint(x, x, lintel_bottom - 6, lintel_bottom - 5, 33, 34, DARK)
            m.paint(x, x, lintel_bottom - 6, lintel_bottom - 5, 37, 38, DARK)
            m.paint(x, x, lintel_bottom - 12, lintel_bottom - 10, 34, 37, CREAM)
    if iron:
        m.carve(0, 23, 56, 67, 16, 55)                           # odd red cube on the lintel
        for z in range(18, 54, 4):                               # iron spike row along the lintel top
            m.box(9, 14, 56, 57, z, z + 1, IRON)
            m.box(11, 12, 58, 60, z, z + 1, IRON_L)
        for z in range(18, 54, 6):                               # rivets on both lintel faces
            m.paint(0, 0, lintel_bottom + 3, lintel_bottom + 3, z, z, IRON_L)
            m.paint(23, 23, lintel_bottom + 3, lintel_bottom + 3, z, z, IRON_L)
    return finish(m, name)
