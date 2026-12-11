"""Runestone edits after the free-model reviews (both: the glyph is only on one face, so from the other corner it is
an anonymous dark pillar; the moss slabs are flat saturated green rectangles).
- The cyan glyph standing out of the +x face (x 29) is repeated on the -x face (x 13, painted into x 14 as well).
- The bright green slab tops at the monolith foot become mottled mossy stone (muted moss + stone)."""
import random
import numpy as np
from _common import load, finish, ve
import glb_vox

m = load("runestone2")
s = m.vm.solid
CY = "#9beff7"
rnd = random.Random(7)
t = glb_vox._linear_to_srgb(ve._lin(CY))
for y in range(0, m.size[1]):
    for z in range(0, m.size[2]):
        if s[29, y, z] and np.abs(glb_vox._linear_to_srgb(m.vm.base(29, y, z)) - t).max() < 0.05:
            m.box(13, 13, y, y, z, z, CY)
            m.paint(14, 14, y, y, z, z, CY)

g = glb_vox._linear_to_srgb(ve._lin("#3f9c45"))
MOSS = ["#6f8f55", "#6f8f55", "#7f9a5e", "#958773", "#7c6e5b"]
for (x0, x1, z0, z1) in ((11, 35, 11, 39), (14, 31, 44, 60)):
    for x in range(x0, x1 + 1):
        for y in range(7, 14):
            for z in range(z0, z1 + 1):
                if s[x, y, z] and np.abs(glb_vox._linear_to_srgb(m.vm.base(x, y, z)) - g).max() < 0.06:
                    k = ((x // 3) * 7 + (z // 3) * 13 + rnd.randint(0, 1)) % len(MOSS)
                    m.vm.face[x, y, z] = ve._lin(MOSS[k])
finish(m, "runestone2")
