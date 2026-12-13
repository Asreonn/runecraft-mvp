"""seraph_standard - holy standard: marble pedestal, white banner with gold winged emblem, gold wings on top. Footprint 16x16 = 2x2 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(16, 16, 52)
g.box(0, 0, 0, 16, 16, 1, "holy_glow")                        # soft glow pool around the base
g.box(1, 1, 0, 15, 15, 1, "cream_c")
g.box(2, 2, 0, 14, 14, 3, "marble"); g.box(3, 3, 3, 13, 13, 5, "marble"); g.box(4, 4, 5, 12, 12, 9, "white_cloth")
g.box(3, 3, 9, 13, 13, 10, "gold"); g.box(4, 4, 10, 12, 12, 11, "marble")
g.box(7, 7, 11, 9, 9, 44, "marble")
for z in (11, 24, 36):
    g.box(6, 6, z, 10, 10, z + 1, "gold")
g.box(2, 6, 40, 14, 7, 42, "gold")                            # crossbar
g.box(3, 5, 17, 13, 6, 40, "white_cloth")                     # banner
g.box(3, 5, 17, 13, 6, 18, "gold"); g.box(3, 5, 17, 4, 6, 40, "gold"); g.box(12, 5, 17, 13, 6, 40, "gold")
g.box(7, 5, 17, 9, 6, 19, None)
P.stamp(g, "-y", 4, 34, 4, P.WINGS, "gold")
# two small gold wings on top with a glowing orb
P.stamp(g, "-y", 3, 50, 7, "###.....###\n.###...###.\n..###.###..\n...#####...\n....###....", "gold", depth=2)
g.box(7, 7, 44, 9, 9, 46, "holy_glow")
body = V.grid_to_object(g, "seraph_standard")
V.finish("seraph_standard", [body], HERE)
