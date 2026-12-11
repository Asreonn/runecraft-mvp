"""Round yurt: the square stepped box becomes a low round canvas wall under a low round stepped red roof, with a framed
door on the front (both reviewers: square pyramid, cake stripes, unframed door)."""
from _common import load, finish, cyl

m = load("camp4_tent_round")
CREAM, CREAM_L, RED, RED_D = "#c9b48c", "#dbc9a3", "#a3222b", "#8c1c24"
WOOD, WOOD_D, DARK = "#6f5238", "#5c442f", "#1c1714"
m.carve(0, 43, 3, 47, 0, 43)
C = 21.5
cyl(m, C, C, 18.5, 3, 18, CREAM)
cyl(m, C, C, 18.5, 3, 5, RED)                       # crimson base band
for k in range(8):                                  # lattice ribs showing through the felt
    import math
    a = k * math.pi / 4 + math.pi / 8
    x = int(round(C + 18.0 * math.cos(a) - 0.5)); z = int(round(C + 18.0 * math.sin(a) - 0.5))
    m.box(x, x, 6, 18, z, z, CREAM_L)
cyl(m, C, C, 20.5, 19, 20, RED_D)                   # eave ring (overhang)
cyl(m, C, C, 16.5, 21, 23, RED)
cyl(m, C, C, 12.0, 24, 26, RED)
cyl(m, C, C, 7.5, 27, 28, RED_D)
cyl(m, C, C, 4.0, 29, 30, WOOD_D)                   # smoke-ring crown
cyl(m, C, C, 2.0, 29, 30, DARK)                     # smoke hole
# framed door, front (x = 3 side)
m.carve(3, 6, 3, 13, 18, 25)
m.box(7, 7, 3, 13, 18, 25, DARK)
m.box(2, 3, 3, 14, 17, 17, WOOD)
m.box(2, 3, 3, 14, 26, 26, WOOD)
m.box(2, 3, 14, 15, 17, 26, RED_D)                  # lintel
m.box(1, 3, 3, 3, 18, 25, WOOD_D)                   # threshold
finish(m, "camp4_tent_round")
