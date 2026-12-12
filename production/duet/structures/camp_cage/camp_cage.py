"""camp_cage - empty prisoner cage of timber bars with a flat crimson roof. Footprint 24x24 voxels = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 24)
P.earth_pad(g, 0, 0, 24, 24, 1)
g.box(2, 2, 1, 22, 22, 3, "timber_light")
g.vary("timber_light", ["timber_b"], cell=(3, 64, 64), seed=6, prob=0.35, brick=False)
g.box(2, 2, 1, 22, 22, 2, "timber_dark")
Z1 = 18
for i in range(3, 21, 4):
    for x, y in ((i, 2), (i, 20), (2, i), (20, i)):
        g.box(x, y, 3, x + 2, y + 2, Z1, "timber_dark")
g.ring(2, 2, 3, 22, 22, 4, "timber", t=2); g.ring(2, 2, Z1 - 1, 22, 22, Z1, "timber", t=2)
for x, y in ((2, 2), (19, 2), (2, 19), (19, 19)):
    g.box(x, y, 3, x + 3, y + 3, Z1, "iron")
# door: frame with iron hinge straps and padlock
g.box(9, 2, 3, 15, 4, Z1, None)
g.box(9, 1, 3, 10, 3, Z1, "timber"); g.box(14, 1, 3, 15, 3, Z1, "timber")
for x in (11, 13 - 1 + 1 - 1):
    pass
g.box(11, 1, 3, 12, 2, Z1, "timber_dark"); g.box(9, 1, 7, 15, 2, 8, "iron"); g.box(9, 1, 13, 15, 2, 14, "iron")
g.box(14, 0, 9, 16, 1, 12, "brass"); g.box(14, 0, 12, 16, 1, 13, "iron")
# flat crimson roof with overhang and a timber rim
g.box(1, 1, Z1, 23, 23, Z1 + 1, "timber_dark")
g.box(0, 0, Z1 + 1, 24, 24, Z1 + 3, "crimson")
g.box(3, 3, Z1 + 3, 21, 21, Z1 + 4, "crimson_dark")
for i in range(0, 24, 6):
    g.box(i, 0, Z1 - 1, i + 4, 1, Z1 + 1, "crimson"); g.box(23, i, Z1 - 1, 24, i + 4, Z1 + 1, "crimson")
# chain on the floor inside
g.box(8, 14, 3, 16, 15, 4, "iron"); g.box(15, 12, 3, 17, 15, 4, "iron")
body = V.grid_to_object(g, "camp_cage")
V.finish("camp_cage", [body], HERE)
