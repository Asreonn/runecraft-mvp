"""War banner: thick pole on a heavy timber-and-iron plinth, a crossbar, a big two-sided red cloth with a cream skull and
a swallowtail, readable from both corners (both reviewers: thin T-post, small flag, grey slab)."""
from _common import load, finish

m = load("camp4_banner")
RED, RED_D, CREAM, WOOD, WOOD_D, IRON, DARK = "#a3222b", "#8c1c24", "#dbc9a3", "#6f5238", "#5c442f", "#3a3533", "#1c1714"
m.carve(0, 15, 0, 75, 0, 19)
m.box(2, 13, 0, 3, 2, 17, WOOD_D)                    # plinth
m.box(1, 14, 0, 0, 1, 18, IRON)
m.box(3, 12, 4, 5, 3, 16, WOOD)
m.box(6, 9, 6, 66, 8, 11, WOOD_D)                    # 4x4 pole
for y in (20, 44):
    m.box(5, 10, y, y + 1, 7, 12, IRON)              # iron bands
m.box(5, 10, 62, 64, 1, 18, WOOD)                    # crossbar
m.box(7, 8, 67, 72, 9, 10, IRON)                     # spike finial
m.box(3, 5, 30, 61, 2, 17, RED)                      # cloth, hanging in front (-x) of the pole
m.carve(3, 5, 30, 33, 8, 11)                         # swallowtail notch
m.box(3, 5, 30, 30, 2, 17, RED_D)
for x in (3, 5):                                     # skull on both faces
    m.paint(x, x, 46, 53, 6, 13, CREAM)
    m.paint(x, x, 49, 50, 7, 8, DARK); m.paint(x, x, 49, 50, 11, 12, DARK)
    m.paint(x, x, 46, 46, 8, 11, DARK)
    m.paint(x, x, 41, 44, 8, 11, CREAM)
    m.paint(x, x, 42, 42, 9, 9, DARK); m.paint(x, x, 42, 42, 10, 10, CREAM)
finish(m, "camp4_banner")
