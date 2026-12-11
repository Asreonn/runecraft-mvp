"""Tribe camp edits after the free-model reviews (both: the fire is not a fire, a barber-pole totem, poles and red bars
sticking out of the white hut into the air). The model's ground is y = 3.
- Fire pit: the wooden ring becomes a ring of grey stones; the open centre gets an ash bed, two crossed logs and
  glowing ember coals (no flames: fire is VFX later).
- Totem: three carved faces (brow, white eyes with pupils, toothed mouth) on all four sides; the blue band becomes dark
  timber so the pole reads as carved wood with one red band.
- The loose pole along the white hut (x 10) and the red bar ends sticking out past its walls are removed."""
import numpy as np
from _common import load, finish, ve
import glb_vox

m = load("tribe3")
s = m.vm.solid
STONE, STONE_L, ASH, LOG, LOG_L, EMBER, EMBER_L, EMBER_D = ("#7c6d5d", "#a7946f", "#3f3632", "#60452c", "#9b6b3c",
                                                           "#ff8a3d", "#ffd27a", "#d9452b")
WOOD, WOOD_D, CREAM, RED = "#9b6b3c", "#60452c", "#ebdec2", "#c21f2a"


def carve_colour(x0, x1, y0, y1, z0, z1, cols, tol=0.05):
    ts = [glb_vox._linear_to_srgb(ve._lin(c)) for c in cols]
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                if s[x, y, z]:
                    c = glb_vox._linear_to_srgb(m.vm.base(x, y, z))
                    if any(np.abs(c - t).max() <= tol for t in ts):
                        s[x, y, z] = False


# loose pole + red bar ends
m.carve(10, 10, 12, 16, 6, 44)                   # the pole lies alone along x = 10 (hut starts at x 11)
m.carve(45, 47, 13, 18, 6, 15)                   # red bar ends past the hut walls (hut spans z 16..34 there)
m.carve(45, 47, 13, 18, 35, 44)

# fire pit (wood ring x64..76 z51..63 at y3..5, open centre)
for x in range(64, 77):
    for z in range(51, 64):
        if s[x, 4, z]:
            m.box(x, x, 3, 5, z, z, STONE if ((x - 64) // 3 + (z - 51) // 3) % 2 else STONE_L)
m.box(65, 75, 3, 3, 52, 62, ASH)
m.box(66, 74, 4, 5, 56, 57, LOG)                 # crossed logs
m.box(69, 70, 6, 7, 52, 61, LOG_L)
for (x, z, c) in ((67, 53, EMBER), (72, 53, EMBER_L), (67, 59, EMBER_D), (72, 59, EMBER), (70, 54, EMBER_L),
                  (68, 61, EMBER), (73, 61, EMBER_D)):
    m.box(x, x + 1, 4, 5, z, z + 1, c)
m.box(69, 70, 8, 8, 56, 57, EMBER_L)             # coal glow on top of the cross

# totem x71..79 z87..95: blue band -> dark timber, then faces on all four sides
for x in range(71, 80):
    for y in range(26, 35):
        for z in range(87, 96):
            if m.color(x, y, z) and m.color(x, y, z).startswith("#3"):
                m.box(x, x, y, y, z, z, WOOD_D)


def face_on(y, dark, light):
    """9-wide carved face, rows y..y+8, painted on the four outer planes of the totem."""
    planes = [("x", 71), ("x", 79), ("z", 87), ("z", 95)]
    for ax, k in planes:
        def p(a0, a1, y0, y1, col):
            if ax == "x":
                m.paint(k, k, y0, y1, 87 + a0, 87 + a1, col)
            else:
                m.paint(71 + a0, 71 + a1, y0, y1, k, k, col)
        p(0, 8, y + 7, y + 8, dark)        # brow
        p(1, 3, y + 4, y + 6, light)       # eyes
        p(5, 7, y + 4, y + 6, light)
        p(2, 2, y + 5, y + 5, dark)        # pupils
        p(6, 6, y + 5, y + 5, dark)
        p(1, 7, y + 1, y + 2, dark)        # mouth
        for a in (2, 4, 6):
            p(a, a, y + 2, y + 2, light)   # teeth


face_on(5, WOOD_D, CREAM)
face_on(16, "#82131c", CREAM)
face_on(26, "#3f3632", "#f9d980")
finish(m, "tribe3")
