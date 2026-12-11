"""Caravan edits after the free-model reviews (both: no wheels, the wagon body sits on nothing, a detached brown
'rug' frame on the grass, stray litter specks). The ground of this model is y = 3 (y 0..2 are only grass tufts).
- Four big spoked wheels (14 voxels across: dark rim, wood spokes, iron hub) standing clear of the hood flare (x 11..13 / 60..62), resting on y = 3,
  with an axle beam under the bed for each pair.
- The detached brown frame on the grass is removed; floating specks dropped."""
import math
from _common import load, finish, drop_floating

m = load("caravan3")
RIM, SPOKE, HUB, AXLE = "#674525", "#9a6a3c", "#6c707c", "#4b4a4b"

m.carve(56, 68, 3, 5, 22, 34)                 # the detached rug frame


def wheel(x0, x1, cz, cy=10.0, r=7.2):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for z in range(int(cz - r) - 1, int(cz + r) + 2):
            dy, dz = y + 0.5 - cy, z + 0.5 - cz
            d = math.hypot(dy, dz)
            if d > r or y < 3:
                continue
            if d >= r - 1.6:
                col = RIM
            elif d <= 1.6:
                col = HUB
            elif abs(dy) < 0.9 or abs(dz) < 0.9 or abs(abs(dy) - abs(dz)) < 1.3:
                col = SPOKE
            else:
                continue
            m.box(x0, x1, y, y, z, z, col)


for cz in (24.0, 56.0):           # rear pair clear of the barrel at z 64..76
    m.box(11, 62, 9, 11, int(cz) - 1, int(cz) + 1, AXLE)
    wheel(11, 13, cz)
    wheel(60, 62, cz)
drop_floating(m, 60, ground=3)
finish(m, "caravan3")
