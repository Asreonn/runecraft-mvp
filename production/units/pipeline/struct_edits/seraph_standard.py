"""Seraph standard edits after the free-model reviews (both: no pole/crossbar/banner, so it reads as tombstones; loose
grey/gold slabs and specks on the plinth).
- The loose panels inside the plinth (x15, y3..7) and the specks at the plinth's far edge are removed.
- A real standard rises from the plinth centre between the two white wing slabs: a 2x2 gold-capped pole, a crossbar
  with gold knobs and a 2-thick white banner with a gold border, a gold winged sun and a swallowtail hem.
The model grows 4 voxels so the finial clears the wing slabs."""
import math
from _common import load, finish

m = load("seraph_standard")
m.grow_up(4)
WHITE, CREAM, GOLD, GOLD_L, POLE, POLE_D = "#fcfaf4", "#e9e3d5", "#f1c151", "#ffe083", "#7c6e5b", "#675a49"

m.carve(13, 17, 3, 8, 4, 19)          # loose panels on the plinth
m.carve(18, 20, 3, 6, 0, 23)          # specks past the plinth edge

# pole + finial
m.box(9, 10, 3, 22, 11, 12, POLE)
m.box(9, 10, 3, 4, 11, 12, POLE_D)
m.box(8, 11, 23, 23, 10, 13, GOLD)
m.box(9, 10, 24, 24, 11, 12, GOLD_L)
# crossbar
m.box(9, 10, 20, 21, 5, 18, POLE)
m.box(9, 10, 20, 21, 4, 4, GOLD)
m.box(9, 10, 20, 21, 19, 19, GOLD)
# banner (plane x 9..10, hangs from the crossbar)
for y in range(9, 20):
    for z in range(6, 18):
        col = WHITE
        if z in (6, 17) or y == 19:
            col = GOLD
        m.box(9, 10, y, y, z, z, col)
m.carve(9, 10, 9, 10, 9, 14)          # swallowtail hem either side of the pole
m.box(9, 10, 9, 10, 11, 12, POLE)
cy, cz = 15.0, 11.5
for y in range(11, 19):
    for z in range(7, 17):
        d = math.hypot(y + 0.5 - cy - 0.5, z + 0.5 - cz - 0.5 + 0.5)
        if d <= 1.8:
            m.box(9, 10, y, y, z, z, GOLD_L)
        elif d <= 2.6:
            m.box(9, 10, y, y, z, z, GOLD)
for k, (y, z0, z1) in enumerate(((16, 7, 9), (15, 8, 9), (14, 8, 9))):  # stepped wings
    m.box(9, 10, y, y, z0, z1, GOLD)
    m.box(9, 10, y, y, 23 - z1, 23 - z0, GOLD)
finish(m, "seraph_standard")
