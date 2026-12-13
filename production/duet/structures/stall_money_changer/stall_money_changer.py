"""stall_money_changer - money changer stall, teal canopy, brass scale, mana crystals and stones. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.stall(g, "teal", trim="brass", seed=61)
g.vary("teal", ["teal_dark"], cell=(4, 3, 2), seed=3, prob=0.2, brick=False)
# brass balance scale in the middle of the counter
g.box(11, 5, 8, 13, 7, 9, "brass"); g.box(11, 5, 9, 13, 6, 16, "brass")
g.box(5, 5, 16, 19, 6, 17, "brass")
for x in (5, 17):
    g.box(x + 1, 5, 12, x + 2, 6, 16, "brass")
    g.box(x - 1, 4, 11, x + 4, 7, 12, "brass")
g.box(5, 4, 12, 8, 7, 14, "crystal_cyan"); g.box(17, 4, 12, 20, 7, 13, "stone_light")
# stacks of mana crystals and grey stones
g.box(4, 4, 8, 7, 7, 10, "crystal_cyan"); g.box(5, 5, 10, 6, 6, 11, "crystal_cyan")
g.box(15, 4, 8, 19, 7, 10, "stone"); g.box(16, 5, 10, 18, 7, 12, "stone_light")
for x in (5, 9, 13):
    g.box(x, 17, 7, x + 3, 19, 11, "crystal_cyan" if x != 9 else "stone")
    g.box(x, 17, 12, x + 3, 19, 14, "gold" if x != 13 else "stone_light")
# coin-exchange sign: two coins
P.sign_board(g, 14, 8, 21, w=8, h=6)
g.wheel("y", 7, 8, 16.5, 16.5, 2.2, "gold")
g.wheel("y", 7, 8, 19.5, 14.5, 2.2, "crystal_cyan")
body = V.grid_to_object(g, "stall_money_changer")
V.finish("stall_money_changer", [body], HERE)
