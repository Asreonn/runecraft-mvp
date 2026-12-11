"""Altar plaza edits after the free-model reviews (both: runes unreadable, altar a plain box with a brown lump, stray
moss specks).
- The brown basin on top gets a glowing cyan rune pool and a chunky cyan crystal standing in it.
- A broken rune ring (2 voxels wide, cyan, dashed) is inlaid in the plaza floor around the altar.
- Cyan rune marks on the four faces of the white altar block.
- Floating moss / litter specks are removed."""
import math
import numpy as np
from _common import load, finish, drop_floating

m = load("altar2")
CY, CY_L, CY_D = "#6ee0ed", "#99eef6", "#3fb8c9"
s = m.vm.solid

m.box(48, 60, 28, 28, 51, 63, CY_D)                     # rune pool
m.box(50, 58, 28, 28, 53, 61, CY)
m.box(52, 56, 29, 33, 55, 59, CY)                       # crystal
m.box(53, 55, 34, 37, 56, 58, CY_L)
m.box(54, 54, 38, 39, 57, 57, CY_L)

cx, cz = 55.5, 57.5
for x in range(0, m.size[0]):
    for z in range(0, m.size[2]):
        d = math.hypot(x + 0.5 - cx, z + 0.5 - cz)
        if 27.0 <= d <= 29.0 and s[x, 5, z] and not s[x, 6, z]:
            ang = math.degrees(math.atan2(z + 0.5 - cz, x + 0.5 - cx)) % 30
            if ang < 22:                                  # dashes: rune strokes with gaps
                m.box(x, x, 5, 5, z, z, CY)

# rune marks on the white block faces (block x 42..66, z 44..71 region, y 10..21): find the faces at z = 57 / x = 55
def face_x(z, y, step):
    for x in (range(0, m.size[0]) if step > 0 else range(m.size[0] - 1, -1, -1)):
        if s[x, y, z]:
            return x
for (y0, y1) in ((13, 18),):
    for step in (1, -1):
        x = face_x(57, 15, step)
        m.paint(x, x, y0, y1, 56, 59, CY)
        m.paint(x, x, y0 + 2, y0 + 3, 54, 61, CY)
    for zs in (1, -1):
        col = s[55, 15, :]
        z = int(np.nonzero(col)[0].min()) if zs > 0 else int(np.nonzero(col)[0].max())
        m.paint(54, 57, y0, y1, z, z, CY)
        m.paint(52, 59, y0 + 2, y0 + 3, z, z, CY)
drop_floating(m, 40)
finish(m, "altar2")
