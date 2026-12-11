"""Plank barricade: the three floating stakes are planted down into the planks and sharpened, the plank ends darkened,
black-iron straps added (both reviewers: stakes float over the wall, flat brown everywhere)."""
from _common import load, finish

m = load("camp4_barricade_b")
WOOD, WOOD_L, WOOD_D, DARK, IRON = "#6f5238", "#b38f6e", "#5c3c27", "#3e281a", "#2e2a28"
s = m.vm.solid
for c in m.components(show=0):
    if c["grounded"]:
        continue
    x0, x1, y0, y1, z0, z1 = c["bbox"]
    y = y0 - 1
    while y > 0 and not s[(x0 + x1) // 2, y, (z0 + z1) // 2]:
        y -= 1
    m.box(x0, x1, y, y0, z0, z1, WOOD_D)                   # plant the stake down to the planks
    m.carve(x0, x1, y1 - 1, y1, z0, z1)
    m.box(x0 + 1, x1 - 1, y1 - 1, y1, z0, z1, WOOD_L)       # sharpened tip
    m.box(x0, x1, y1 - 4, y1 - 3, z0, z1, IRON)
X, Y, Z = m.size
m.paint(0, 3, 3, Y - 1, 0, Z - 1, WOOD_D)                  # dark plank ends
m.paint(X - 4, X - 1, 3, Y - 1, 0, Z - 1, WOOD_D)
for x in (12, 24, 36):                                      # iron straps over the planks
    m.paint(x, x + 1, 3, 15, 0, Z - 1, IRON)
finish(m, "camp4_barricade_b")
