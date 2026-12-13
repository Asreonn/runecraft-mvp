"""camp_supplies - pile of crates, barrels and grain sacks under a crimson tarp. Footprint 24x24 voxels = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 22)
P.earth_pad(g, 0, 0, 24, 24, 1)
P.crate(g, 10, 10, 1, 8, 8, 8); P.crate(g, 2, 12, 1, 7, 7, 7, wood="timber_b")
P.crate(g, 11, 11, 9, 6, 6, 6, wood="timber_b")
P.barrel(g, 18, 3, 1, wood="walnut", band="iron", h=7); P.barrel(g, 18, 9, 1, wood="walnut_b", band="iron", h=7)
P.barrel(g, 3, 5, 1, wood="walnut", band="iron", h=6)
for x, y, z in ((9, 3, 1), (13, 3, 1), (11, 4, 5), (4, 19, 1)):
    P.sack(g, x, y, z, w=5, d=4, h=5)
g.box(12, 3, 1, 16, 5, 2, "grain")                           # spilled grain
# crimson tarp over the back crate stack, hanging down the right side
g.box(9, 9, 15, 19, 19, 16, "crimson")
g.box(18, 9, 6, 19, 19, 15, "crimson")
g.box(18, 9, 6, 19, 19, 7, "crimson_dark")
g.box(9, 18, 8, 19, 19, 15, "crimson")
g.box(8, 10, 15, 20, 11, 16, "rope"); g.box(8, 16, 15, 20, 17, 16, "rope")
g.box(8, 10, 9, 9, 11, 15, "rope"); g.box(8, 16, 9, 9, 17, 15, "rope")
body = V.grid_to_object(g, "camp_supplies")
V.finish("camp_supplies", [body], HERE)
