"""Palisade wall: every stake gets a sharpened stepped point, black-iron bands wrap both faces, the stray red block
becomes timber (both reviewers: flat plank tops, light rails on one face only, red patch)."""
import numpy as np
from _common import load, finish, recolor

m = load("camp4_wall")
WOOD, WOOD_L, DARK, IRON, RED = "#6f5238", "#80593a", "#3e281a", "#2e2a28", "#a3222b"
s = m.vm.solid
X, Y, Z = m.size
recolor(m, 0, X - 1, 0, Y - 1, 0, Z - 1, RED, WOOD)
for z0 in range(0, Z, 4):                                  # one stake = 4 voxels along z
    zc = z0 + 1
    ys = np.nonzero(s[:, :, zc].any(axis=0))[0]
    if len(ys) == 0:
        continue
    top = int(ys.max())
    xs = [x for x in range(X) if s[x, top - 6, zc]]
    if not xs:
        continue
    x0, x1 = min(xs), max(xs)
    m.carve(x0, x1, top - 3, top, z0, z0 + 3)
    m.box(x0 + 1, x1 - 1, top - 3, top - 2, z0, z0 + 3, WOOD_L)       # stepped point
    m.box(x0 + 2, x1 - 2, top - 1, top, z0 + 1, z0 + 2, WOOD_L)
    m.paint(x0, x1, 3, top - 4, z0 + 3, z0 + 3, DARK) if z0 + 3 < Z else None   # seam between stakes
xs_all = np.nonzero(s[:, 10, :].any(axis=1))[0]
fx0, fx1 = int(xs_all.min()), int(xs_all.max())
for yb in (12, 30):                                        # iron bands on both faces
    m.paint(fx0, fx0, yb, yb + 1, 0, Z - 1, IRON)
    m.paint(fx1, fx1, yb, yb + 1, 0, Z - 1, IRON)
    recolor(m, 0, X - 1, yb - 1, yb + 2, 0, Z - 1, WOOD_L, IRON)       # the old light rails become iron
finish(m, "camp4_wall")
