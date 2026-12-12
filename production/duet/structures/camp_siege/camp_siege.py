"""camp_siege - chunky timber catapult with boulder, wheels and counterweight. Footprint 32x40 voxels = 4x5 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(32, 40, 40)
P.earth_pad(g, 0, 0, 32, 40, 1)
# base frame
for x in (6, 22):
    g.box(x, 4, 6, x + 4, 36, 10, "timber")
    for y in (8, 30):
        g.box(x - 1, y, 5, x + 5, y + 2, 11, "iron")
for y in (5, 18, 33):
    g.box(10, y, 7, 22, y + 3, 10, "timber_dark")
# wheels, axis x
for y in (10, 30):
    g.wheel("x", 2, 6, y, 6, 5.5, "timber_dark", hole=0)
    g.wheel("x", 2, 3, y, 6, 6, "iron", hole=5)
    g.wheel("x", 26, 30, y, 6, 5.5, "timber_dark")
    g.wheel("x", 29, 30, y, 6, 6, "iron", hole=5)
    g.box(1, y - 1, 5, 31, y + 1, 7, "iron")
# A-frame uprights and axle
for x in (7, 22):
    for k in range(8):
        g.box(x, 14 + k // 2, 10 + 2 * k, x + 3, 16 + k // 2, 12 + 2 * k, "timber")
        g.box(x, 27 - k // 2, 10 + 2 * k, x + 3, 29 - k // 2, 12 + 2 * k, "timber")
g.box(5, 20, 25, 27, 23, 28, "iron")
# throwing arm: short end forward and up (counterweight), long end back and down (bucket)
for k in range(14):
    y = 22 + k; z = 26 - (k * 12) // 13
    g.box(14, y, z, 18, y + 1, z + 3, "timber_b")
for k in range(7):
    y = 21 - k; z = 27 + k
    g.box(14, y, z, 18, y + 1, z + 3, "timber_b")
# counterweight box hanging from the short end
g.box(15, 13, 24, 17, 15, 33, "iron")
g.box(11, 10, 16, 21, 17, 24, "timber_dark")
g.ring(11, 10, 17, 21, 17, 18, "iron"); g.ring(11, 10, 22, 21, 17, 23, "iron")
g.box(12, 11, 24, 20, 16, 25, "stone")
# bucket with boulder at the long end
g.box(12, 33, 12, 20, 39, 15, "timber_dark")
g.box(13, 34, 15, 19, 38, 16, "timber_dark")
g.box(13, 34, 15, 19, 38, 21, "stone"); g.box(14, 33, 16, 18, 39, 20, "stone_light"); g.box(12, 35, 16, 20, 37, 20, "stone")
# crimson cloth on the A-frame
g.box(6, 17, 12, 7, 27, 22, "crimson"); g.box(25, 17, 12, 26, 27, 22, "crimson")
g.box(25, 17, 12, 26, 27, 13, "crimson_dark")
body = V.grid_to_object(g, "camp_siege")
V.finish("camp_siege", [body], HERE)
