"""War totem: a solid carved column of four stacked fierce faces (brow, eyes, teeth) on every side, a horned head on
top (both reviewers: blank stacked tables, dice horns)."""
from _common import load, finish

m = load("camp4_totem")
WOOD, WOOD_D, WOOD_L, DARK, CREAM, RED, IRON = "#6f5238", "#5c442f", "#8a6a48", "#1c1714", "#dbc9a3", "#a3222b", "#3a3533"
m.carve(0, 23, 3, 75, 0, 27)
m.box(5, 18, 3, 5, 7, 20, IRON)                      # iron-shod foot
heads = [(6, WOOD_D), (19, WOOD), (32, WOOD_D), (45, WOOD)]
for y0, c in heads:
    m.box(6, 17, y0, y0 + 12, 8, 19, c)
    m.box(5, 18, y0 + 12, y0 + 12, 7, 20, WOOD_L)    # carved lip between heads
    for plane in ("x0", "x1", "z0", "z1"):
        def P(a0, a1, b0, b1, col, y=y0):
            if plane == "x0": m.paint(6, 6, y + b0, y + b1, 9 + a0, 9 + a1, col)
            if plane == "x1": m.paint(17, 17, y + b0, y + b1, 9 + a0, 9 + a1, col)
            if plane == "z0": m.paint(7 + a0, 7 + a1, y + b0, y + b1, 8, 8, col)
            if plane == "z1": m.paint(7 + a0, 7 + a1, y + b0, y + b1, 19, 19, col)
        P(0, 9, 9, 10, DARK)                         # brow
        P(1, 3, 6, 8, CREAM); P(6, 8, 6, 8, CREAM)   # eyes
        P(2, 2, 7, 7, RED); P(7, 7, 7, 7, RED)       # war-painted pupils
        P(1, 8, 2, 4, DARK)                          # mouth
        P(2, 2, 3, 4, CREAM); P(4, 4, 3, 4, CREAM); P(6, 6, 3, 4, CREAM)   # teeth
# horned head on top
m.box(6, 17, 58, 64, 8, 19, WOOD_D)
for side in (0, 1):
    z0 = 3 if side == 0 else 20
    zs = 1 if side == 0 else -1
    m.box(9, 14, 60, 63, z0, z0 + 4, CREAM)          # horn root
    m.box(9, 14, 64, 67, z0 + (0 if side == 0 else 1) - zs, z0 + (3 if side == 0 else 4) - zs, CREAM)
    m.box(10, 13, 68, 71, z0 + (0 if side == 0 else 2) - 2 * zs, z0 + (2 if side == 0 else 4) - 2 * zs, CREAM)
for x in (6, 17):
    m.paint(x, x, 61, 62, 10, 12, RED); m.paint(x, x, 61, 62, 15, 17, RED)  # glowing war-paint eyes
finish(m, "camp4_totem")
