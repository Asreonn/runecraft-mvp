"""camp_barricade - cheval-de-frise of crossed sharpened logs on an earth mound. Footprint 32x16 voxels = 4x2 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(32, 16, 20)
P.earth_pad(g, 0, 0, 32, 16, 1)
g.box(1, 3, 1, 31, 13, 3, "earth_dark"); g.box(3, 5, 3, 29, 11, 4, "earth")
g.box(0, 7, 6, 32, 9, 8, "timber_dark")                    # spine log
for x in range(2, 31, 5):
    P.spike(g, x, 7, 3, -1, 1, 7, w=2, mat="timber")
    P.spike(g, x, 7, 3, 1, 1, 7, w=2, mat="timber_b")
    g.box(x - 1, 7, 6, x + 3, 9, 8, "rope")
body = V.grid_to_object(g, "camp_barricade")
V.finish("camp_barricade", [body], HERE)
