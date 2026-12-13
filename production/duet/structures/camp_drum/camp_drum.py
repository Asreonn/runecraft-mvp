"""camp_drum - big crimson war drum on a timber stand. Footprint 24x24 voxels = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 24)
P.earth_pad(g, 0, 0, 24, 24, 1)
C = 12
for x, y in ((3, 3), (19, 3), (3, 19), (19, 19)):           # stand legs
    g.box(x, y, 1, x + 2, y + 2, 8, "timber_dark")
g.ring(3, 3, 4, 21, 21, 5, "timber", t=2)
g.disc(C, C, 6, 8, 9, "timber_dark")
g.disc(C, C, 8, 18, 9, "crimson")
g.disc(C, C, 18, 19, 9, "hide")
for z in (9, 16):
    g.ring_c(C, C, z, z + 1, 9.5, 1.5, "iron")
for a in range(0, 360, 60):                                   # hide lacing pegs
    import math
    x = C + 9 * math.cos(math.radians(a)); y = C + 9 * math.sin(math.radians(a))
    g.box(int(x), int(y), 12, int(x) + 1, int(y) + 1, 14, "bone")
g.box(10, 10, 19, 14, 14, 20, "crimson_dark")                # painted mark on the hide
# two heavy drumsticks resting across the top
g.box(5, 9, 19, 17, 10, 20, "timber_light"); g.box(4, 8, 19, 7, 11, 21, "hide_dark")
g.box(9, 15, 19, 21, 16, 20, "timber_light"); g.box(18, 14, 19, 21, 17, 21, "hide_dark")
body = V.grid_to_object(g, "camp_drum")
V.finish("camp_drum", [body], HERE)
