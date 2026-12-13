"""stall_tower_architect - tower architect stall, slate canopy, model towers and blueprints. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.stall(g, "slate", trim="slate_dark", seed=31)
# small model towers on the counter
g.box(5, 4, 8, 8, 7, 14, "cream"); g.box(4, 3, 14, 9, 8, 15, "royal"); g.box(5, 4, 15, 8, 7, 16, "royal_dark"); g.box(6, 5, 16, 7, 6, 17, "gold")
g.box(10, 4, 8, 13, 7, 12, "stone"); g.box(10, 4, 12, 13, 7, 13, "stone_dark"); g.set(10, 4, 13, "stone_dark"); g.set(12, 4, 13, "stone_dark"); g.box(11, 5, 13, 12, 6, 14, "rune_cyan")
g.box(15, 5, 8, 17, 7, 13, "timber"); g.box(14, 4, 13, 18, 8, 14, "crimson")
# rolled blueprints on the back shelf and one unrolled on the counter
g.box(5, 16, 7, 17, 17, 9, "royal_b"); g.box(5, 17, 7, 17, 18, 8, "parchment")
# compass sign on the front
P.sign_board(g, 15, 8, 21, w=7, h=6)
P.stamp(g, "-y", 16, 17, 7, ".#...#.\n..#.#..\n...#...", "gold")
g.box(18, 7, 17, 19, 8, 19, "gold")
# stone block and hammer on the floor
g.box(20, 10, 1, 24, 14, 5, "stone_light"); g.box(21, 11, 5, 23, 12, 6, "timber_light"); g.box(22, 10, 5, 24, 13, 7, "iron")
body = V.grid_to_object(g, "stall_tower_architect")
V.finish("stall_tower_architect", [body], HERE)
