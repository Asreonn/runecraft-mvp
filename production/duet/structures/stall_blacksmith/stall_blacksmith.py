"""stall_blacksmith - blacksmith stall: dark iron frame, leather cover, anvil, forge, tongs, tower part. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.stall(g, "leather", trim="leather_dark", frame="iron", post_mat="iron", seed=81)
g.vary("leather", ["leather_dark"], cell=(4, 3, 2), seed=3, prob=0.2, brick=False)
# forge at the back right, anvil in front of it
g.box(13, 16, 1, 20, 20, 13, None)
P.forge(g, 13, 12, 1, w=8, d=7, h=9)
g.box(14, 4, 1, 21, 9, 8, None); g.box(13, 3, 7, 22, 9, 8, None)
g.box(13, 4, 1, 14, 8, 8, "timber")
P.anvil(g, 14, 5, 1)
# dismantled tower part on the counter: cream wall chunk with a blue roof piece
g.box(4, 4, 8, 9, 7, 12, "cream"); g.box(4, 4, 11, 9, 7, 12, "marble")
g.box(9, 4, 8, 12, 7, 10, "royal"); g.box(10, 5, 10, 12, 7, 11, "royal_dark")
# tongs and hammer
g.box(5, 7, 8, 11, 8, 9, "iron"); g.box(10, 6, 8, 11, 8, 9, "iron")
for x in (6, 10):
    g.box(x, 16, 9, x + 1, 17, 14, "iron"); g.box(x - 1, 16, 13, x + 2, 17, 14, "iron")
P.barrel(g, 1, 10, 1, wood="walnut", band="iron", h=6)
g.box(2, 11, 7, 5, 14, 8, "water_glow")
body = V.grid_to_object(g, "stall_blacksmith")
V.finish("stall_blacksmith", [body], HERE)
