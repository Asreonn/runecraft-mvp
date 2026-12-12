"""tribe3 - small neutral tribal village: two round hide huts, central fire, carved totem, low fence. Footprint 56x56 = 7x7 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
import math
g = V.Grid(56, 56, 34)
g.box(0, 0, 0, 56, 56, 1, "grass")
g.vary("grass", ["grass_dark"], cell=(5, 5, 1), seed=3, prob=0.35, brick=False)
g.disc(28, 26, 0, 1, 20, "earth")                             # packed earth yard
g.vary("earth", ["earth_dark"], cell=(4, 4, 1), seed=4, prob=0.3, brick=False)
g.box(24, 0, 0, 32, 10, 1, "earth")

def hut(cx, cy, r, door_dir):
    g.disc(cx, cy, 1, 2, r + 1, "hide_dark")
    g.disc(cx, cy, 2, 11, r, "hide")
    g.ring_c(cx, cy, 6, 8, r + 0.3, 1, "ochre")                 # painted band
    for i, (rr, z) in enumerate(((r + 2.5, 11), (r, 13), (r - 2.5, 15), (r - 5, 17), (r - 7.5, 19))):
        if rr < 1: break
        g.disc(cx, cy, z, z + 2, rr, "thatch" if i % 2 == 0 else "thatch_dark")
    g.box(cx - 1, cy - 1, 21, cx + 1, cy + 1, 24, "timber_dark")
    # door facing door_dir (dx, dy)
    dx, dy = door_dir
    px, py = int(cx + dx * (r - 0.5)), int(cy + dy * (r - 0.5))
    if dy:
        g.box(px - 3, py - 1, 2, px + 3, py + 2, 10, "timber")
        g.box(px - 2, py - 1 + (0 if dy < 0 else 1), 2, px + 2, py + 2, 9, "cave_dark")
        g.box(px - 2, py - 1, 2, px + 2, py, 9, "cave_dark")
    else:
        g.box(px - 1, py - 3, 2, px + 2, py + 3, 10, "timber")
        g.box(px - 1 + (1 if dx < 0 else 0), py - 2, 2, px + (1 if dx < 0 else 2), py + 2, 9, "cave_dark")
hut(15, 36, 9, (0, -1))
hut(41, 38, 8, (-1, 0))
# central fire with stone ring
g.ring_c(28, 22, 1, 3, 4.5, 1.5, "stone")
g.disc(28, 22, 1, 2, 3, "iron")
g.box(26, 21, 2, 31, 23, 3, "timber"); g.box(27, 20, 2, 29, 25, 3, "timber_b")
g.box(26, 20, 3, 30, 24, 6, "fire"); g.box(27, 21, 6, 29, 23, 9, "fire_yellow")
for x, y in ((19, 19), (35, 23)):                                 # log seats
    g.box(x, y, 1, x + 3, y + 6, 4, "timber")
# carved wooden totem
TX, TY = 40, 16
g.box(TX - 1, TY - 1, 1, TX + 5, TY + 5, 3, "stone")
g.box(TX, TY, 3, TX + 4, TY + 4, 26, "timber_light")
for z0, m in ((5, "timber"), (13, "timber_light"), (19, "timber")):
    g.box(TX, TY, z0, TX + 4, TY + 4, z0 + 6, m)
    g.box(TX, TY - 1, z0 + 4, TX + 1, TY, z0 + 5, "ochre"); g.box(TX + 3, TY - 1, z0 + 4, TX + 4, TY, z0 + 5, "ochre")
    g.box(TX + 1, TY - 1, z0 + 1, TX + 3, TY, z0 + 2, "timber_dark")
g.box(TX - 3, TY + 1, 22, TX + 7, TY + 3, 24, "ochre")          # wings
g.box(TX - 4, TY + 1, 23, TX - 2, TY + 3, 26, "green_cloth"); g.box(TX + 6, TY + 1, 23, TX + 8, TY + 3, 26, "green_cloth")
g.box(TX + 1, TY + 1, 26, TX + 3, TY + 3, 28, "ochre")
# drying rack with hides
for x in (6, 16):
    g.box(x, 12, 1, x + 1, 13, 12, "timber_dark")
g.box(6, 12, 11, 17, 13, 12, "timber_dark")
g.box(8, 11, 4, 15, 12, 11, "hide"); g.box(10, 11, 7, 13, 12, 9, "ochre")
# low wooden fence around the village with a gap at the front
for i in range(1, 55, 4):
    for x, y in ((i, 1), (i, 53), (1, i), (53, i)):
        if y == 1 and 22 <= x <= 33:
            continue
        g.box(x, y, 1, x + 2, y + 2, 7, "timber")
for z in (3, 6):
    g.box(1, 1, z, 22, 3, z + 1, "timber_dark"); g.box(34, 1, z, 55, 3, z + 1, "timber_dark")
    g.box(1, 53, z, 55, 55, z + 1, "timber_dark")
    g.box(1, 1, z, 3, 55, z + 1, "timber_dark"); g.box(53, 1, z, 55, 55, z + 1, "timber_dark")
for x in (20, 34):
    g.box(x, 0, 1, x + 2, 2, 11, "timber"); g.box(x, 0, 11, x + 2, 2, 13, "ochre")
# pots and a basket
for x, y, m in ((26, 34, "ochre"), (30, 35, "rock_light"), (46, 26, "ochre")):
    g.box(x, y, 1, x + 3, y + 3, 4, m); g.box(x + 1, y + 1, 4, x + 2, y + 2, 5, "rock_dark")
body = V.grid_to_object(g, "tribe3")
V.finish("tribe3", [body], HERE)
