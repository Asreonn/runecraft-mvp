"""stall_castle - merchant market stall, royal-blue canopy, gold coin sign. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.stall(g, "royal", trim="gold", seed=11)
g.vary("royal", ["royal_b"], cell=(4, 3, 2), seed=3, prob=0.25, brick=False)
P.crate(g, 4, 4, 8, 4, 4, 4); P.crate(g, 8, 5, 8, 3, 3, 3, wood="timber_b")
g.box(12, 4, 8, 15, 7, 11, "leather"); g.box(13, 5, 11, 14, 6, 12, "rope"); g.box(12, 3, 9, 15, 4, 10, "gold")   # coin pouch
g.box(16, 5, 8, 20, 6, 9, "parchment"); g.box(16, 4, 8, 17, 7, 9, "crimson_dark"); g.box(19, 4, 8, 20, 7, 9, "crimson_dark")  # scroll
for x, m in ((5, "sack"), (10, "walnut"), (15, "crimson")):
    g.box(x, 17, 7, x + 3, 19, 10, m); g.box(x, 17, 12, x + 3, 19, 15, "royal_b" if m == "sack" else "parchment")
# hanging sign board with a gold coin
P.sign_board(g, 15, 8, 21, w=7, h=6)
g.wheel("y", 7, 8, 18.5, 16, 2.6, "gold")
g.set(18, 7, 16, "brass")
body = V.grid_to_object(g, "stall_castle")
V.finish("stall_castle", [body], HERE)
