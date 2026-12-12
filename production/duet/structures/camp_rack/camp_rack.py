"""camp_rack - open A-frame weapon rack with spears, axes and round shields. Footprint 24x16 voxels = 3x2 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 16, 26)
P.earth_pad(g, 0, 0, 24, 16, 1)
# A-frame ends
for x in (2, 20):
    for k in range(10):
        g.box(x, 3 + k // 2, 1 + 2 * k, x + 2, 4 + k // 2, 3 + 2 * k, "timber_dark")
        g.box(x, 12 - k // 2, 1 + 2 * k, x + 2, 13 - k // 2, 3 + 2 * k, "timber_dark")
g.box(1, 7, 20, 23, 9, 22, "timber")                          # top bar
g.box(2, 4, 6, 22, 6, 7, "timber"); g.box(2, 10, 6, 22, 12, 7, "timber")   # lower rails
# spears leaning on the front of the top bar
for x in (5, 8, 15):
    for k in range(10):
        g.set(x, 3 + k // 4, 1 + 2 * k + 0, "timber_light"); g.set(x, 3 + k // 4, 2 + 2 * k, "timber_light")
    g.box(x, 6, 21, x + 1, 7, 25, "steel")
    g.box(x - 1, 6, 21, x + 2, 7, 22, "steel")
# axes: handle + iron head
for x in (11, 18):
    g.box(x, 5, 1, x + 1, 7, 20, "timber_light")
    g.box(x - 3, 5, 15, x, 6, 20, "steel"); g.box(x - 4, 5, 16, x - 3, 6, 19, "steel")
# round shields leaning at the front
P.round_shield(g, "-y", 7.5, 6, 2, r=4.5, mat="crimson")
P.round_shield(g, "-y", 17, 6, 2, r=4.5, mat="crimson_dark")
g.box(4, 3, 1, 21, 4, 2, "timber_dark")
body = V.grid_to_object(g, "camp_rack")
V.finish("camp_rack", [body], HERE)
