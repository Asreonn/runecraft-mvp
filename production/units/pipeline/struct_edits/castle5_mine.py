"""Castle treasury mine, built from scratch by Claude (10 Dec 2026; the old mine and Muse Ember's attempt were
rejected). Same footprint as the old wing (x 84, up 52, z 80; the mouth faces -x, toward the castle court road).

Read in one second as a MINE of the castle family:
- a cream-stone apron with a darker stone rim (castle plinth language), cobbles in front of the mouth;
- a chunky stepped rock outcrop at the back (warm grey-brown blocks, dark seams, moss on the terraces);
- the hero: a big dark mine mouth cut into the rock, framed by heavy 4-voxel timber posts and lintel inside a cream
  stone arch with a marble keystone and a gold rune mark;
- rails running out of the mouth to a mine cart heaped with glowing cyan crystals and gold nuggets;
- a timber headframe on the rock with a pulley wheel and a small royal-blue roof with a gold finial;
- cyan crystal clusters growing from the rock and a lantern post by the entrance.
Nothing floats; blocks are at least 2 voxels thick."""
import math
import random
from _common import ve, finish

m = ve.empty(84, 52, 80)
X, Y, Z = m.size
rnd = random.Random(11)

CREAM, CREAM_L, CREAM_D, MARBLE = "#d2c5a8", "#e4dac3", "#cabea2", "#f5f1e9"
RIM, RIM_D = "#7c6e5b", "#665949"
ROCK, ROCK_L, ROCK_D, ROCK_S = "#8a7c66", "#958773", "#6e604f", "#5a4e40"
MOSS, MOSS_L = "#6fa84e", "#8acb62"
WOOD, WOOD_D, WOOD_L = "#9a6a3c", "#60452c", "#b27c4a"
IRON, IRON_D = "#6e737d", "#4b4f57"
BLACK, DARK = "#15141b", "#2a2933"
CY, CY_L, CY_D = "#6ee0ed", "#99eef6", "#3fb8c9"
GOLD, GOLD_L, GOLD_D = "#e9b949", "#ffe083", "#b9811a"
BLUE, BLUE_D = "#3e7cc9", "#2f63a6"
GLOW = "#ffd27a"


def mottle(x0, x1, y0, y1, z0, z1, cols, cell=3):
    """Box filled with blocky colour variation (cells of `cell` voxels), never single-voxel noise."""
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                k = (x // cell * 7 + y // cell * 3 + z // cell * 11) % len(cols)
                m.box(x, x, y, y, z, z, cols[k])


# ---------------------------------------------------------------- apron (castle plinth language)
m.box(0, 83, 0, 1, 0, 79, RIM_D)
m.box(1, 82, 2, 2, 1, 78, RIM)
mottle(2, 81, 3, 3, 2, 77, [CREAM, CREAM, CREAM_L, CREAM_D], cell=4)
for x in range(2, 26, 4):                      # cobbles in front of the mouth
    for z in range(24, 57, 4):
        if (x // 4 + z // 4) % 2:
            m.box(x, x + 2, 3, 3, z, z + 2, CREAM_D)

# ---------------------------------------------------------------- rock outcrop (stepped, chunky)
ROCKS = [ROCK, ROCK, ROCK_L, ROCK_D]
mottle(30, 81, 4, 22, 4, 75, ROCKS, cell=5)          # base tier
mottle(38, 80, 23, 30, 8, 71, ROCKS, cell=5)         # middle tier
mottle(48, 78, 31, 33, 14, 66, ROCKS, cell=5)        # top tier (low, the headframe stands on it)
mottle(30, 37, 4, 30, 14, 66, ROCKS, cell=5)         # front shoulder above the mouth
for (x0, x1, z0, z1, y) in ((30, 37, 14, 66, 30), (38, 47, 8, 71, 30), (48, 78, 14, 66, 33), (30, 81, 4, 13, 22),
                            (30, 81, 72, 75, 22), (79, 81, 4, 75, 22)):
    m.box(x0, x1, y, y, z0, z1, ROCK_L)               # light terrace lips
# dark vertical seams on the faces (2 voxels wide)
for z in (10, 22, 58, 69):
    m.paint(30, 30, 5, 21, z, z + 1, ROCK_S)
for x in (44, 58, 70):
    m.paint(x, x + 1, 5, 21, 4, 4, ROCK_S)
    m.paint(x, x + 1, 5, 21, 75, 75, ROCK_S)
# moss on the terraces
for (x0, x1, z0, z1, y) in ((38, 45, 10, 22, 30), (38, 45, 58, 69, 30), (50, 62, 16, 26, 33), (66, 77, 52, 64, 33),
                            (31, 36, 16, 24, 30), (31, 36, 56, 64, 30), (40, 60, 4, 7, 22), (62, 80, 72, 75, 22)):
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            if (x // 2 + z // 2) % 3:
                m.box(x, x, y, y, z, z, MOSS if (x // 3 + z // 3) % 2 else MOSS_L)

# ---------------------------------------------------------------- the mouth
m.carve(26, 52, 4, 26, 31, 49)                       # tunnel
m.box(53, 53, 4, 26, 31, 49, BLACK)                  # deep back
m.paint(30, 52, 4, 26, 30, 30, DARK)                 # tunnel sides and ceiling
m.paint(30, 52, 4, 26, 50, 50, DARK)
m.paint(30, 52, 27, 27, 31, 49, DARK)
m.box(30, 52, 3, 3, 31, 49, DARK)                    # tunnel floor
# cream stone arch around the opening (castle language)
for z in range(25, 56):
    for y in range(4, 36):
        inside = 31 <= z <= 49 and y <= 26
        if inside:
            continue
        d = max(abs(z - 40) - 9, y - 26)
        if d <= 9:
            col = CREAM_L if ((z // 3 + y // 3) % 2) else CREAM
            m.box(26, 29, y, y, z, z, col)
m.box(26, 29, 33, 35, 37, 43, MARBLE)                # keystone
m.paint(26, 26, 33, 35, 39, 41, GOLD)                # gold rune mark on it
m.paint(26, 26, 34, 34, 38, 42, GOLD)
# heavy timber frame inside the arch
m.box(25, 29, 4, 28, 27, 30, WOOD)                   # posts (4 thick)
m.box(25, 29, 4, 28, 50, 53, WOOD)
m.paint(25, 25, 4, 28, 30, 30, WOOD_D)
m.paint(25, 25, 4, 28, 50, 50, WOOD_D)
m.box(24, 29, 27, 31, 25, 55, WOOD_L)                # lintel
m.paint(24, 24, 27, 27, 25, 55, WOOD_D)
for z in (27, 52):                                    # iron straps
    m.box(24, 29, 27, 31, z, z + 1, IRON)
m.box(26, 29, 4, 6, 26, 31, IRON_D)                  # iron shoes on the post feet
m.box(26, 29, 4, 6, 49, 54, IRON_D)
# ---------------------------------------------------------------- rails + sleepers out of the mouth
for x in range(1, 52, 4):
    m.box(x, x + 1, 4, 4, 33, 47, WOOD_D)
m.box(1, 52, 5, 6, 35, 36, IRON)
m.box(1, 52, 5, 6, 44, 45, IRON)
m.box(1, 52, 4, 4, 35, 36, IRON_D)                   # rails rest on the sleepers and the apron
m.box(1, 52, 4, 4, 44, 45, IRON_D)

# ---------------------------------------------------------------- mine cart full of crystals and gold
CX0, CX1, CZ0, CZ1 = 6, 19, 33, 47
for (wx, wz) in ((8, 33), (16, 33), (8, 46), (16, 46)):     # wheels on the rails
    m.box(wx - 2, wx + 1, 5, 9, wz, wz + 1, IRON_D)
m.box(CX0, CX1, 9, 10, CZ0 + 1, CZ1 - 1, IRON)              # floor
m.box(CX0, CX1, 11, 16, CZ0 + 1, CZ0 + 2, WOOD)             # sides
m.box(CX0, CX1, 11, 16, CZ1 - 2, CZ1 - 1, WOOD)
m.box(CX0, CX0 + 1, 11, 16, CZ0 + 1, CZ1 - 1, WOOD)
m.box(CX1 - 1, CX1, 11, 16, CZ0 + 1, CZ1 - 1, WOOD)
for x in (CX0, CX1):                                        # iron corner bands
    m.box(x, x, 11, 16, CZ0 + 1, CZ0 + 2, IRON)
    m.box(x, x, 11, 16, CZ1 - 2, CZ1 - 1, IRON)
m.box(CX0 + 2, CX1 - 2, 11, 16, CZ0 + 3, CZ1 - 3, GOLD_D)   # load (heap fill)
m.box(CX0 + 3, CX1 - 3, 17, 18, CZ0 + 4, CZ1 - 4, GOLD)
for (x, z, h, c, cl) in ((9, 37, 6, CY, CY_L), (14, 42, 5, CY, CY_L), (11, 42, 3, CY_D, CY), (15, 37, 3, CY_D, CY)):
    m.box(x, x + 2, 17, 17 + h, z, z + 2, c)                # crystals standing in the load
    m.box(x + 1, x + 1, 18 + h, 19 + h, z + 1, z + 1, cl) if h > 4 else None
for (x, z) in ((9, 41), (13, 36), (16, 40), (12, 39)):
    m.box(x, x + 1, 19, 20, z, z + 1, GOLD_L)               # gold nuggets
# tow bar to the rails
m.box(1, 5, 8, 9, 39, 41, WOOD_D)

# ---------------------------------------------------------------- headframe (timber derrick) on the rock
# two leaning A-frames (z 34..35 and z 46..47) from the top tier (y 33) to a crown beam, pulley wheel on the
# front (-x) side where both corners see it, rope down to the middle terrace, small royal-blue roof.
for z in (34, 46):
    for y in range(34, 48):
        k = (y - 34) // 4                        # legs step inward every 3 voxels
        m.box(52 + k, 53 + k, y, y, z, z + 1, WOOD)
        m.box(64 - k, 65 - k, y, y, z, z + 1, WOOD)
    m.box(52, 65, 38, 39, z, z + 1, WOOD_D)      # cross braces
    m.box(53, 64, 43, 44, z, z + 1, WOOD_D)
m.box(54, 63, 47, 48, 34, 47, WOOD_L)            # crown frame
m.box(55, 62, 46, 46, 36, 45, WOOD_D)
# pulley wheel in the plane x 50..51, hung from an arm off the crown
m.box(50, 55, 47, 48, 40, 41, WOOD_D)            # arm
for y in range(36, 47):
    for z in range(35, 47):
        d = math.hypot(y + 0.5 - 42.0, z + 0.5 - 41.0)
        if 2.6 <= d <= 4.2:
            m.box(50, 51, y, y, z, z, IRON)
m.box(50, 51, 41, 46, 40, 41, IRON_D)            # hub + spoke to the arm
m.box(50, 51, 31, 38, 38, 39, WOOD_D)            # rope from the wheel down to the middle terrace (y 30)
# small royal-blue hipped roof with a gold finial
m.box(53, 64, 49, 49, 33, 48, BLUE_D)
m.box(54, 63, 50, 50, 35, 46, BLUE)
m.box(57, 60, 51, 51, 39, 42, GOLD)

# ---------------------------------------------------------------- crystal clusters growing from the rock
def crystal(x0, z0, y0, h, w=3):
    m.box(x0, x0 + w, y0, y0 + h, z0, z0 + w, CY_D)
    m.box(x0 + 1, x0 + w - 1, y0 + h + 1, y0 + h + 4, z0 + 1, z0 + w - 1, CY)
    m.box(x0 + 1, x0 + 1, y0 + h + 5, y0 + h + 6, z0 + 1, z0 + 1, CY_L)


crystal(31, 25, 31, 3, 4)          # on the shoulder beside the arch
crystal(31, 52, 31, 2, 3)
crystal(39, 61, 31, 4, 4)          # on the middle terrace
crystal(70, 18, 34, 4, 3)          # top
crystal(26, 64, 4, 5, 4)           # at the foot of the rock, front right
crystal(33, 8, 4, 3, 3)

# ---------------------------------------------------------------- lantern post by the entrance
m.box(18, 19, 4, 22, 22, 23, WOOD_D)
m.box(17, 20, 23, 23, 21, 24, GOLD)
m.box(17, 20, 24, 27, 21, 24, GLOW)
m.box(18, 19, 25, 26, 22, 23, GOLD_L)
m.box(17, 20, 28, 28, 21, 24, GOLD)
m.box(18, 19, 29, 30, 22, 23, BLUE)

finish(m, "castle5_mine")
