"""camp_fire - stone fire pit with spit, iron pot and log benches. Footprint 24x24 voxels = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 22)
P.earth_pad(g, 0, 0, 24, 24, 1)
C = 12
g.disc(C, C, 1, 2, 7, "earth_dark")
g.ring_c(C, C, 1, 3, 6.5, 2, "stone")
import math
for a in range(0, 360, 45):                                 # stone ring, chunky alternation
    x = C + 5.5 * math.cos(math.radians(a)); y = C + 5.5 * math.sin(math.radians(a))
    g.box(int(x) - 1, int(y) - 1, 1, int(x) + 1, int(y) + 1, 4, "stone_dark" if a % 90 else "stone_light")
g.disc(C, C, 1, 2, 4, "iron")                               # ash bed
# crossed logs and fire
g.box(8, 11, 2, 16, 13, 4, "timber"); g.box(11, 8, 2, 13, 16, 4, "timber_b")
g.box(9, 9, 3, 15, 15, 6, "fire"); g.box(10, 10, 6, 14, 14, 9, "fire")
g.box(8, 12, 4, 10, 15, 8, "fire_yellow"); g.box(14, 9, 4, 16, 12, 8, "fire_yellow")
# spit: two forked posts and a bar with a black iron pot
for x in (3, 20):
    g.box(x, 11, 1, x + 1 + 0, 13, 17, "timber_dark")
    g.box(x, 10, 16, x + 1, 11, 18, "timber_dark"); g.box(x, 13, 16, x + 1, 14, 18, "timber_dark")
g.box(3, 11, 16, 21, 12, 17, "iron")
g.box(11, 11, 14, 13, 12, 16, "iron")
g.box(9, 9, 10, 15, 15, 14, "iron"); g.box(9, 9, 13, 15, 15, 14, "steel"); g.box(10, 10, 13, 14, 14, 14, "walnut")
# benches: logs on the left and back
g.box(1, 5, 1, 4, 19, 4, "timber"); g.box(1, 5, 1, 4, 19, 2, "timber_dark")
g.box(5, 20, 1, 19, 23, 4, "timber"); g.box(5, 20, 1, 19, 23, 2, "timber_dark")
# a few spare logs and a bucket
g.box(18, 2, 1, 23, 4, 3, "timber_b"); g.box(19, 4, 1, 23, 6, 3, "timber")
g.box(2, 1, 1, 5, 4, 4, "timber_light"); g.box(2, 1, 3, 5, 4, 4, "iron")
body = V.grid_to_object(g, "camp_fire")
V.finish("camp_fire", [body], HERE)
