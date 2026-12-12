"""stall_priest - wayside shrine-stall of a travelling priest: white canopy, healing font, candles, bell. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 30)
P.stall(g, "white_cloth", trim="gold", frame="walnut", top="marble", body="cream", floor="cream_c", seed=71)
g.box(1, 1, 0, 23, 23, 1, "cream_c")
# healing font: stone basin of glowing water in front of the counter's left
g.box(4, 9, 1, 11, 16, 3, "stone_light"); g.box(5, 10, 3, 10, 15, 7, "marble")
g.box(4, 9, 7, 11, 16, 9, "marble"); g.box(5, 10, 8, 10, 15, 9, "water_glow")
# candles on the counter and shelf
for x, h in ((4, 3), (6, 4), (15, 3), (17, 5), (19, 3)):
    g.box(x, 5, 8, x + 1, 6, 8 + h, "white_cloth"); g.set(x, 5, 8 + h, "fire_yellow")
for x in (6, 10, 14, 18):
    g.box(x, 17, 7, x + 1, 18, 10, "white_cloth"); g.set(x, 17, 10, "fire_yellow")
# holy book on a lectern
g.box(10, 4, 8, 14, 7, 9, "gold"); g.box(10, 4, 9, 14, 7, 10, "white_cloth")
# small gold bell hanging from the canopy
g.box(12, 9, 18, 13, 10, 21, "iron"); g.box(11, 8, 15, 14, 11, 18, "gold"); g.box(12, 9, 14, 13, 10, 15, "gold")
# sun emblem on the back shelf
P.stamp(g, "-y", 9, 16, 17, P.SUN, "gold")
body = V.grid_to_object(g, "stall_priest")
V.finish("stall_priest", [body], HERE)
