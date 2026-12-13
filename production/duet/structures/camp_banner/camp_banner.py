"""camp_banner - war banner standard with black skull. Footprint 16x16 voxels = 2x2 m, about 5.9 m tall."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(16, 16, 48)
g.box(0, 0, 0, 16, 16, 2, "earth")
g.vary("earth", ["earth_dark"], cell=(4, 4, 2), seed=2, prob=0.35, brick=False)
g.box(3, 3, 2, 13, 13, 4, "stone_dark"); g.box(4, 4, 4, 12, 12, 6, "stone")
g.box(5, 5, 6, 11, 11, 7, "earth_dark")
for x, y in ((2, 4), (12, 9), (8, 12)):
    g.box(x, y, 2, x + 2, y + 2, 4, "stone_light")
g.box(7, 7, 6, 9, 9, 44, "timber")
g.box(6, 6, 18, 10, 10, 19, "iron"); g.box(6, 6, 32, 10, 10, 33, "iron")
g.box(7, 7, 44, 9, 9, 45, "steel"); g.box(7, 7, 45, 8, 8, 47, "steel")
g.box(2, 6, 40, 14, 7, 42, "timber_dark")
P.hanging_banner(g, 3, 13, 5, 16, 40, "crimson", rod="timber_dark")
g.box(3, 5, 16, 13, 6, 17, "crimson_dark")
body = V.grid_to_object(g, "camp_banner")
V.finish("camp_banner", [body], HERE)
