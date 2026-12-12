"""castle5_lamp - short castle-town street lantern. Footprint 8x8 voxels = 1x1 m, about 2.9 m tall."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(8, 8, 24)
g.box(1, 1, 0, 7, 7, 1, "cream_dark")
g.box(2, 2, 1, 6, 6, 4, "cream")
g.vary("cream", ["cream_b"], cell=(2, 2, 1), seed=2, prob=0.4)
g.box(1, 1, 4, 7, 7, 5, "marble")
g.box(3, 3, 5, 5, 5, 15, "iron")
g.box(2, 2, 14, 6, 6, 15, "iron")
g.box(2, 2, 15, 6, 6, 19, "lantern")
for x, y in ((2, 2), (5, 2), (2, 5), (5, 5)):
    g.box(x, y, 15, x + 1, y + 1, 19, "iron")
g.box(1, 1, 19, 7, 7, 20, "royal")
g.box(2, 2, 20, 6, 6, 21, "royal_dark")
g.box(3, 3, 21, 5, 5, 23, "gold")
body = V.grid_to_object(g, "castle5_lamp")
V.finish("castle5_lamp", [body], HERE)
