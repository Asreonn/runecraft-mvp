"""castle5_booth_packer - chest merchant booth in the castle courtyard. Footprint 24x24 = 3x3 m."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import voxlib as V, parts as P

V.reset_scene()
g = V.Grid(24, 24, 28)
P.castle_booth(g, "teal", seed=51)
g.vary("teal", ["teal_dark"], cell=(4, 3, 2), seed=3, prob=0.25, brick=False)
def chest(x, y, z, w, d, h, body, band, lid=None):
    g.box(x, y, z, x + w, y + d, z + h, body)
    g.box(x, y, z + h - 2, x + w, y + d, z + h - 1, band)
    g.box(x + 1, y, z + h, x + w - 1, y + d, z + h + 1, lid or body)
    g.box(x + w // 2 - 1 + (w % 2 == 0) * 0, y - 1, z + h - 3, x + w // 2 + 1, y, z + h - 1, "gold")
# chests of three sizes stacked on the counter: big purple, stone, small wood on top
chest(4, 3, 8, 7, 5, 6, "purple", "gold", lid="purple_dark")
chest(12, 4, 8, 6, 4, 5, "stone", "brass")
chest(5, 4, 15, 5, 3, 3, "walnut", "steel")
chest(13, 11, 1, 6, 5, 5, "walnut", "steel")
chest(5, 11, 1, 6, 4, 4, "stone", "brass")
# rope-tied crates outside on the right
P.crate(g, 18, 9, 1, 5, 5, 5)
g.box(18, 8 + 1, 3, 23, 10, 4, "rope")
P.crate(g, 19, 10, 6, 4, 4, 4, wood="timber_b")
body = V.grid_to_object(g, "castle5_booth_packer")
V.finish("castle5_booth_packer", [body], HERE)
