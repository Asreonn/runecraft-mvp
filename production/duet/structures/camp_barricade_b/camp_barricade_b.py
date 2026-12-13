"""camp_barricade_b - wall of stacked crates and sandbags with stakes. Footprint 32x16 voxels = 4x2 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(32, 16, 22)
P.earth_pad(g, 0, 0, 32, 16, 1)
# two staggered courses of sandbags at the front
for x in range(0, 32, 5):
    g.box(x, 2, 1, x + 5, 7, 4, "sandbag"); g.box(x + 1, 2, 1, x + 4, 7, 4, "sack")
for x in range(2, 30, 5):
    g.box(x, 3, 4, x + 5, 7, 7, "sack"); g.box(x + 1, 3, 4, x + 4, 7, 7, "sandbag")
# crates behind, stacked unevenly
P.crate(g, 0, 7, 1, 7, 7, 7); P.crate(g, 7, 8, 1, 6, 6, 6); P.crate(g, 13, 7, 1, 7, 7, 8)
P.crate(g, 20, 8, 1, 6, 6, 6, wood="timber_b"); P.crate(g, 26, 7, 1, 6, 7, 7)
P.crate(g, 2, 8, 8, 5, 5, 5, wood="timber_b"); P.crate(g, 15, 8, 9, 5, 5, 5); P.crate(g, 27, 8, 8, 4, 5, 4, wood="timber_b")
P.barrel(g, 9, 9, 7, wood="walnut", band="iron", h=5)
# sharpened stakes poking out the front
for x in range(1, 31, 6):
    P.spike(g, x, 6, 4, -1, 1, 6, w=2, mat="timber")
# crimson rag on a stake
g.box(19, 1, 10, 22, 2, 14, "crimson")
body = V.grid_to_object(g, "camp_barricade_b")
V.finish("camp_barricade_b", [body], HERE)
