"""Cheval-de-frise: crossed sharpened stakes through a central log, on a low earth mound, iron bindings at the
crossings (both reviewers: flat blocks, stair-like steps, no points, no mound)."""
from _common import load, finish

m = load("camp4_barricade")
m.grow_up(6)
EARTH, EARTH_D, WOOD, WOOD_D, WOOD_L, IRON = "#6b543c", "#57442f", "#6f5238", "#5c442f", "#b38f6e", "#2e2a28"
X, Y, Z = m.size
m.carve(0, X - 1, 3, Y - 1, 0, Z - 1)
for k in range(3):                                         # tapered mound
    m.box(2 + 3 * k, X - 3 - 3 * k, 3 + k, 3 + k, 4 + 3 * k, Z - 5 - 3 * k, EARTH if k % 2 == 0 else EARTH_D)
m.box(1, X - 2, 7, 10, 16, 19, WOOD_D)                     # central log
for x0 in (5, 17, 29, 41):                                 # X-crossed stakes through the log
    for sgn in (1, -1):
        for t in range(0, 30):
            z = 3 + t if sgn > 0 else Z - 4 - t
            y = 3 + int(round(t * 0.62))
            if z < 0 or z >= Z:
                continue
            col = WOOD_L if t >= 25 else WOOD
            m.box(x0, x0 + 2, y, y + 3, z, z, col)
    m.box(x0 - 1, x0 + 3, 7, 10, 16, 19, IRON)            # iron binding at the crossing
finish(m, "camp4_barricade")
