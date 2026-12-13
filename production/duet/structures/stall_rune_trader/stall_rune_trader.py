"""stall_rune_trader - rune trader stall, purple canopy, shelves of glowing rune cubes. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.stall(g, "purple", trim="purple_dark", seed=21)
g.vary("purple", ["purple_dark"], cell=(4, 3, 2), seed=3, prob=0.2, brick=False)
R = ["rune_orange", "rune_cyan", "rune_green", "rune_violet"]
for z in (7, 12):
    for i, x in enumerate(range(5, 19, 3)):
        P.cube(g, x, 16, z, 2, R[(i + z) % 4])
for i, x in enumerate((5, 9, 13, 17)):
    P.cube(g, x, 4, 8, 3, R[i])
P.lantern_hang(g, 11, 9, 21, glow="crystal_cyan", cap="iron")
# rune-carved stone sign on the right post
g.box(22, 2, 9, 23, 7, 17, "stone"); g.box(22, 3, 11, 23, 6, 15, "stone_dark")
P.stamp(g, "+x", 3, 14, 23, "#..\n##.\n#.#\n#..", "rune_violet")
body = V.grid_to_object(g, "stall_rune_trader")
V.finish("stall_rune_trader", [body], HERE)
