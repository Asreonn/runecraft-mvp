"""castle5_booth_runesmith - rune merchant booth in the castle courtyard. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.castle_booth(g, "purple", trim="gold", seed=41)
g.vary("purple", ["purple_dark"], cell=(4, 3, 2), seed=3, prob=0.25, brick=False)
RUNES = ["rune_orange", "rune_cyan", "rune_green", "rune_violet"]
# two shelves on the back wall with rune cubes
for z in (6, 11):
    g.box(4, 15, z, 20, 18, z + 1, "frame_wood")
    for i, x in enumerate(range(5, 19, 4)):
        P.cube(g, x, 16, z + 1, 2, RUNES[(i + z) % 4])
# counter display: cubes on little plinths
for i, x in enumerate((5, 9, 13, 17)):
    g.box(x, 5, 8, x + 3, 7, 9, "gold")
    P.cube(g, x, 5, 9, 2, RUNES[i])
# crystal lantern hanging from the awning
P.lantern_hang(g, 11, 9, 20, glow="crystal_cyan", cap="gold")
body = V.grid_to_object(g, "castle5_booth_runesmith")
V.finish("castle5_booth_runesmith", [body], HERE)
