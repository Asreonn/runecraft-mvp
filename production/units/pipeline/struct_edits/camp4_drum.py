"""War drum: a round red drum with timber hoops and lacing, a cream skin on top, two drumsticks, raised on a braced
timber stand (both reviewers: square box with a 'first-aid cross', no stand)."""
from _common import load, finish, cyl

m = load("camp4_drum")
RED, RED_D, CREAM, WOOD, WOOD_D, IRON = "#a3222b", "#8c1c24", "#dbc9a3", "#6f5238", "#5c442f", "#3a3533"
m.carve(0, 23, 3, 27, 0, 27)
for x in (3, 18):
    for z in (4, 21):
        m.box(x, x + 2, 3, 9, z, z + 2, WOOD_D)
m.box(3, 20, 6, 6, 5, 22, WOOD)                      # stand rails
cyl(m, 12, 14, 10.5, 10, 21, RED)
cyl(m, 12, 14, 10.8, 10, 11, WOOD_D)
cyl(m, 12, 14, 10.8, 20, 21, WOOD_D)
import math
for k in range(10):                                  # rope lacing zig-zag
    a = k * math.pi / 5
    x = int(round(12 + 10.6 * math.cos(a) - 0.5)); z = int(round(14 + 10.6 * math.sin(a) - 0.5))
    m.box(x, x, 12, 19, z, z, CREAM if k % 2 == 0 else RED_D)
cyl(m, 12, 14, 9.6, 22, 22, CREAM)                   # skin
m.box(5, 16, 23, 23, 9, 10, WOOD)                    # drumsticks
m.box(7, 8, 23, 24, 8, 11, IRON)
m.box(9, 20, 23, 23, 17, 18, WOOD)
finish(m, "camp4_drum")
