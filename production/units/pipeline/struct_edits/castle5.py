"""Castle keep edits after the free-model reviews (both: fake doors on every wall so no single gate reads, scattered
gold cubes on the keep roof, purple door slab, empty courtyard).

- The three wall 'door' units (dark leaves + lintel around a banner) become solid stone buttresses carrying the same
  banners, so the gatehouse on the -x side is the only gate.
- The four gold pinnacles on the keep roof go; a stepped royal-blue dais with a gold rim sits under the floating
  crystal (crystal part bottom at y=82 with bob, centred x 88 z 80: the dais stays below y=78).
- The slate gatehouse inner door and the keep door turn royal blue with a gold band, the keep door frame gold.
- A marble path with gold kerbs runs through the courtyard from the gatehouse door to the keep door."""
import random
import numpy as np
from _common import load, finish, ve

m = load("castle5")
X, Y, Z = m.size
rnd = random.Random(5)
WALL = ["#d2c5a8"] * 6 + ["#d9cbad"] * 2 + ["#cabea2"] * 2
BLUE, BLUE_D, GOLD, MARBLE, MARBLE_D = "#3e7cc9", "#2f63a6", "#e9b949", "#f5f1e9", "#e9e3d5"


def keep_colour(c):
    """Banner blues and gold are kept when a door unit is rebuilt."""
    if c is None:
        return False
    r, g, b = (int(c[i:i + 2], 16) for i in (1, 3, 5))
    return (b > r + 40) or (r > 200 and g > 150 and b < 120)


def buttress(x0, x1, y0, y1, z0, z1):
    kept = {}
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                c = m.color(x, y, z)
                if keep_colour(c):
                    kept[(x, y, z)] = c
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                m.box(x, x, y, y, z, z, kept.get((x, y, z)) or rnd.choice(WALL))
    m.box(x0, x1, y1, y1, z0, z1, "#cabea2")                   # cap course


buttress(76, 99, 4, 27, 20, 23)     # front wall (z = 20 face)
buttress(76, 99, 4, 27, 136, 139)   # back wall
buttress(144, 147, 4, 27, 60, 99)   # right wall: two banners on one buttress

# keep roof: gold pinnacles off, stepped blue dais under the crystal
for x0 in (76, 104):
    for z0 in (64, 92):
        m.carve(x0, x0 + 3, 72, 79, z0, z0 + 3)
        m.box(x0, x0 + 3, 71, 71, z0, z0 + 3, "#e4dac3")   # close the roof under them
m.box(78, 99, 72, 73, 69, 91, BLUE_D)
m.box(81, 96, 74, 75, 72, 88, BLUE)
m.box(84, 93, 76, 77, 75, 85, GOLD)

# gatehouse inner door + keep door: royal blue with a gold band; keep door frame gold
for (x0, x1, y0, y1, z0, z1) in ((44, 47, 4, 26, 68, 91), (68, 68, 8, 19, 72, 87)):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                if m.color(x, y, z) is not None:
                    col = BLUE_D if y < y0 + 3 else BLUE
                    if (y - y0) in ((y1 - y0) // 2, (y1 - y0) // 2 + 1):
                        col = GOLD
                    m.box(x, x, y, y, z, z, col)
for x in range(66, 68):
    for y in range(8, 23):
        for z in range(70, 90):
            if m.color(x, y, z) is not None:
                m.box(x, x, y, y, z, z, GOLD)

# courtyard path: marble with gold kerbs on the top layer between the gatehouse and the keep
s = m.vm.solid
for x in range(48, 66):
    for z in range(72, 88):
        col = s[x, :, z]
        if not col.any():
            continue
        y = int(np.nonzero(col)[0].max())
        if y > 9:
            continue
        m.box(x, x, y, y, z, z, GOLD if z in (72, 87) else (MARBLE if (x // 4 + z // 4) % 2 else MARBLE_D))
finish(m, "castle5")
