"""cave2 - cave entrance in a rocky hill with timber supports and cyan crystals. Footprint 48x40 = 6x5 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
import math
g = V.Grid(48, 40, 40)
rnd = P.rng(7)
g.box(0, 0, 0, 48, 40, 1, "grass")
g.vary("grass", ["grass_dark"], cell=(5, 5, 1), seed=2, prob=0.35, brick=False)
CX, CY = 24, 25
for x in range(48):
    for y in range(40):
        cx, cy = (x // 4) * 4 + 2, (y // 4) * 4 + 2           # 4x4 voxel cells -> chunky terraces
        dx, dy = (cx - CX) / 25.0, (cy - CY) / 19.0
        t = 1 - dx * dx - dy * dy
        if t <= 0:
            continue
        h = int((34 * t ** 0.55) // 4) * 4 + (2 if ((x // 4) * 7 + (y // 4) * 3) % 5 == 0 else 0)
        if 14 <= x < 34 and y >= 9:
            h = max(h, 26 if y >= 11 else 24)                   # steep rock face around the mouth
        if h < 2:
            continue
        g.box(x, y, 1, x + 1, y + 1, h, "rock")
        if h >= 22:
            g.box(x, y, h - 1, x + 1, y + 1, h, "grass")
        elif h >= 12 and (x // 4 + y // 4) % 3 == 0:
            g.box(x, y, h - 1, x + 1, y + 1, h, "moss")
g.vary("rock", ["rock_dark", "stone", "rock_light"], cell=(4, 4, 3), seed=5, prob=0.5)
g.vary("grass", ["grass_dark", "moss"], cell=(4, 4, 2), seed=6, prob=0.35)
# cave mouth: arched opening, deep dark tunnel
FY = 9
g.box(14, 0, 1, 34, FY, 40, None)
g.box(17, FY, 1, 31, FY + 12, 15, None)
g.box(18, FY, 15, 30, FY + 12, 17, None); g.box(20, FY, 17, 28, FY + 12, 19, None)
g.box(16, FY + 12, 1, 32, FY + 14, 20, "cave_dark")
g.box(17, FY + 2, 1, 31, FY + 12, 2, "cave_dark")
g.box(16, FY, 1, 17, FY + 12, 16, "cave_dark"); g.box(31, FY, 1, 32, FY + 12, 16, "cave_dark")
g.box(17, FY, 19, 31, FY + 12, 20, "cave_dark")
# rock face above the mouth reads as a cliff
g.vary("rock", ["rock_dark"], cell=(3, 3, 3), seed=9, prob=0.3)
# timber supports framing the mouth
for x in (16, 30):
    g.box(x, FY - 2, 1, x + 2, FY + 1, 19, "timber")
g.box(15, FY - 2, 17, 33, FY + 1, 20, "timber_dark")
for x in (18, 28):
    g.box(x, FY - 2, 15, x + 2, FY, 17, "timber")
g.box(14, 0, 0, 34, FY, 1, "earth")                         # trodden ground
g.box(19, 0, 1, 29, FY + 2, 2, "earth_dark")
# cyan crystals at the opening
for x, y, h in ((12, 6, 7), (14, 4, 4), (34, 7, 8), (36, 5, 5), (33, 4, 3), (18, FY + 6, 5)):
    g.box(x, y, 1, x + 2, y + 2, 1 + h, "crystal_cyan")
g.box(11, 5, 1, 13, 8, 4, "crystal_cyan"); g.box(35, 8, 1, 37, 10, 4, "crystal_cyan")
# boulders and grass tufts
for x, y, s in ((5, 3, 4), (40, 2, 3), (8, 1, 3)):
    g.box(x, y, 1, x + s, y + s, 1 + s, "stone"); g.box(x + 1, y + 1, 1 + s, x + s, y + s, 2 + s, "stone_light")
P.grass_tufts(g, [(3, 10), (44, 12), (10, 2), (38, 4)], 1)
body = V.grid_to_object(g, "cave2")
V.finish("cave2", [body], HERE)
