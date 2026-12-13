"""stall_relic_dealer - relic dealer stall, dark wood, green canopy with gold trim. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.stall(g, "green_cloth", trim="gold", frame="walnut_dark", top="walnut", body="walnut_dark", seed=41)
g.vary("green_cloth", ["green_dark"], cell=(4, 3, 2), seed=3, prob=0.2, brick=False)
g.box(5, 5, 8, 8, 7, 9, "gold"); g.box(6, 5, 9, 7, 7, 11, "gold"); g.box(5, 4, 11, 8, 7, 14, "gold")          # chalice
g.box(10, 5, 8, 13, 7, 9, "walnut"); g.box(11, 5, 9, 12, 6, 14, "gold"); g.box(10, 4, 10, 13, 5, 13, "gold"); g.set(11, 3, 11, "teal")  # amulet
g.box(14, 4, 8, 18, 6, 14, "bone"); g.set(15, 3, 11, "iron"); g.set(16, 3, 11, "iron"); g.box(15, 3, 9, 17, 4, 10, "iron")          # ancient mask
g.box(14, 3, 13, 18, 4, 14, "gold")
# purple orb on a pedestal on the right
g.box(20, 10, 1, 24, 14, 3, "stone"); g.box(21, 11, 3, 23, 13, 10, "stone_light"); g.box(20, 10, 10, 24, 14, 11, "gold")
g.box(21, 10, 11, 23, 14, 15, "orb_purple"); g.box(20, 11, 12, 24, 13, 14, "orb_purple")
for x, m in ((5, "gold"), (10, "bone"), (15, "teal")):
    g.box(x, 17, 7, x + 3, 19, 10, m)
body = V.grid_to_object(g, "stall_relic_dealer")
V.finish("stall_relic_dealer", [body], HERE)
