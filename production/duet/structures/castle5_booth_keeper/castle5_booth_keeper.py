"""castle5_booth_keeper - curiosity / relic booth in the castle courtyard. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.castle_booth(g, "green_cloth", trim="gold", seed=61)
g.vary("green_cloth", ["green_dark"], cell=(4, 3, 2), seed=3, prob=0.25, brick=False)
# golden chalice
g.box(5, 5, 8, 8, 7, 9, "gold"); g.box(6, 5, 9, 7, 7, 11, "gold")
g.box(5, 4, 11, 8, 7, 14, "gold"); g.box(6, 5, 13, 7, 6, 14, "crimson_dark")
# skull lamp: bone skull with glowing eyes
g.box(10, 4, 8, 14, 7, 12, "bone"); g.box(11, 4, 12, 13, 7, 13, "bone")
g.set(11, 4, 10, "lantern"); g.set(13 - 0, 4, 10, "lantern")
g.box(11, 4, 8, 13, 5, 9, "walnut_dark")
# amulet on a little stand
g.box(15, 5, 8, 18, 7, 9, "walnut")
g.box(16, 5, 9, 17, 6, 14, "gold")
g.box(15, 4, 10, 18, 5, 13, "gold"); g.box(16, 4 - 1, 11, 17, 4, 12, "teal")
# purple orb on a pedestal (front right, on the floor)
g.box(18, 1, 1, 22, 5, 3, "marble"); g.box(19, 2, 3, 21, 4, 9, "marble")
g.box(18, 1, 9, 22, 5, 10, "gold")
g.box(19, 1, 10, 21, 5, 14, "orb_purple"); g.box(18, 2, 11, 22, 4, 13, "orb_purple")
# relic shelf on the back wall: old mask and books
g.box(5, 15, 11, 19, 18, 12, "frame_wood")
g.box(6, 15, 12, 10, 18, 16, "gold")                      # ancient mask
g.set(7, 15, 14, "slit"); g.set(9, 15, 14, "slit"); g.box(7, 15, 12, 9, 16, 13, "slit")
for i, m in enumerate(("crimson", "royal", "green_cloth", "purple")):
    g.box(12 + i * 2, 16, 12, 14 + i * 2, 18, 16 - (i % 2), m)
body = V.grid_to_object(g, "castle5_booth_keeper")
V.finish("castle5_booth_keeper", [body], HERE)
