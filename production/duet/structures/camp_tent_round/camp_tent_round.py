"""camp_tent_round - round yurt-like war tent. Footprint 32x32 voxels = 4x4 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(32, 32, 34)
P.earth_pad(g, 0, 0, 32, 32, 1)
C = 16
g.disc(C, C, 1, 2, 14, "earth_dark")
g.disc(C, C, 2, 14, 12.5, "canvas")
g.ring_c(C, C, 2, 4, 13, 1, "crimson_dark")                # hem
# stepped round crimson roof
for r, z in ((14.5, 14), (11.5, 16), (8.5, 18), (5.5, 20)):
    g.disc(C, C, z, z + 2, r, "crimson")
g.ring_c(C, C, 13, 14, 14.5, 1.5, "crimson_dark")
# smoke hole ring and a little smoke
g.ring_c(C, C, 22, 23, 3.2, 1.2, "timber_dark")
g.box(15, 15, 21, 17, 17, 23, "cave_dark")
for x, y, z, s in ((15, 15, 26, 2), (16, 17, 28, 3), (14, 16, 31, 2)):
    g.box(x, y, z, x + s, y + s, z + s, "smoke")
# timber door frame on the front
g.box(11, 3, 2, 13, 6, 13, "timber"); g.box(19, 3, 2, 21, 6, 13, "timber")
g.box(10, 3, 12, 22, 6, 14, "timber_dark")
g.box(13, 3, 2, 19, 5, 12, "timber_dark")
g.box(13, 4, 2, 19, 6, 11, "cave_dark")
g.box(13, 2, 2, 19, 3, 3, "hide")                          # door mat
g.box(15, 2, 12, 17, 3, 15, "bone")                        # skull charm over door
body = V.grid_to_object(g, "camp_tent_round")
V.finish("camp_tent_round", [body], HERE)
