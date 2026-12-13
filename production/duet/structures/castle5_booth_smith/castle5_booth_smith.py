"""castle5_booth_smith - blacksmith booth in the castle courtyard. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.castle_booth(g, "royal", trim="gold", seed=31)
g.vary("royal", ["royal_b"], cell=(4, 3, 2), seed=3, prob=0.3, brick=False)
# forge oven at the back right, anvil in front of the counter's right end
P.forge(g, 13, 11, 1, w=8, d=6, h=9)
g.box(16, 6, 8, 18, 7, 9, "timber_light"); g.box(15, 5, 8, 19, 8, 8 + 0, "iron")
g.box(15, 3, 1, 21, 9, 7, None); g.box(14, 3, 7, 22, 9, 8, None)   # open the counter's right end
g.box(14, 4, 1, 15, 8, 8, "marble")
P.anvil(g, 15, 4, 1)
# hammers and tongs on the counter
g.box(5, 5, 8, 9, 6, 9, "timber_light"); g.box(8, 4, 8, 10, 7, 10, "iron")
g.box(9, 5, 8, 13, 6, 9, "timber_light"); g.box(12, 4, 8, 14, 7, 10, "iron")
# horseshoe-ish iron bits on the back wall
for x in (6, 10):
    g.box(x, 17, 11, x + 3, 18, 12, "steel"); g.box(x, 17, 12, x + 1, 18, 14, "steel"); g.box(x + 2, 17, 12, x + 3, 18, 14, "steel")
body = V.grid_to_object(g, "castle5_booth_smith")
V.finish("castle5_booth_smith", [body], HERE)
