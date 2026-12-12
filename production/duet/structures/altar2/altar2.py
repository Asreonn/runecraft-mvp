"""altar2 - ancient sacrifice altar: stepped grey stone platform, carved table with violet sigil, two violet braziers. Footprint 40x40 = 5x5 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(40, 40, 30)
rnd = P.rng(11)
g.box(0, 0, 0, 40, 40, 2, "stone_dark")
g.box(3, 3, 2, 37, 37, 4, "stone")
g.box(6, 6, 4, 34, 34, 6, "stone_light")
g.vary("stone_dark", ["stone_b"], cell=(5, 5, 2), seed=1, prob=0.35)
g.vary("stone", ["stone_c", "stone_b"], cell=(4, 4, 2), seed=2, prob=0.35)
g.vary("stone_light", ["stone_c"], cell=(4, 4, 2), seed=3, prob=0.35)
for x, y, z in ((0, 0, 1), (39, 0, 1), (39, 39, 1), (3, 36, 3), (36, 3, 3), (6, 6, 5)):
    g.set(x, y, z, None)
# carved stone table
g.box(13, 15, 6, 27, 25, 13, "stone_dark")
g.box(14, 15, 7, 26, 16, 12, "stone_b")                      # carved front panel
g.box(26, 16, 7, 27, 24, 12, "stone_b")
g.box(12, 14, 13, 28, 26, 15, "stone_light")
g.vary("stone_dark", ["stone_b"], cell=(3, 3, 2), seed=4, prob=0.3)
SIGIL = [".######.", "#..##..#", "#.#..#.#", "##.##.##", "##.##.##", "#.#..#.#", "#..##..#", ".######."]
for r, line in enumerate(SIGIL):
    for c, ch in enumerate(line):
        if ch == "#":
            g.set(16 + c, 16 + r, 14, "rune_violet")
P.stamp(g, "-y", 18, 11, 14, "#..#\n.##.\n#..#", "rune_violet")
# two short stone braziers with violet flames at the front corners of the top step
for x in (7, 29):
    g.box(x, 7, 6, x + 4, 11, 12, "stone")
    g.box(x - 1, 6, 12, x + 5, 12, 14, "stone_dark")
    g.box(x, 7, 13, x + 4, 11, 14, "fire_violet")
    g.box(x, 7, 14, x + 4, 11, 16, "fire_violet"); g.box(x + 1, 8, 16, x + 3, 10, 19, "fire_violet")
# broken pillar stubs at the back corners
for x, y, h in ((7, 29, 18), (29, 29, 12)):
    g.box(x, y, 6, x + 4, y + 4, h, "stone")
    g.box(x - 1, y - 1, 6, x + 5, y + 5, 7, "stone_dark")
    g.set(x + 3, y, h - 1, None); g.set(x, y + 3, h - 1, None)
g.box(30, 25, 6, 34, 27, 8, "stone") ; g.box(33, 22, 6, 35, 26, 7, "stone_c")   # fallen chunk
# moss on the steps and stones
for x0, y0, w, d, z in ((0, 0, 8, 4, 2), (0, 4, 4, 9, 2), (28, 0, 12, 3, 2), (0, 30, 3, 10, 2), (3, 3, 6, 3, 4), (34, 20, 3, 12, 4)):
    g.box(x0, y0, z - 1, x0 + w, y0 + d, z, "moss")
for x, y in ((7, 29), (8, 30), (29, 29)):
    g.box(x, y - 1 + 1, 6, x + 4, y + 1, 8, "moss_dark")
body = V.grid_to_object(g, "altar2")
V.finish("altar2", [body], HERE)
