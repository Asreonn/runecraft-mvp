"""Catapult: a wheeled timber chassis, two A-frame uprights with a cross axle, a thick throwing arm raised at an angle
with a bucket holding a grey boulder, iron fittings (both reviewers: slab roof, loose wheel cubes, no arm)."""
from _common import load, finish, cyl

m = load("camp4_siege")
WOOD, WOOD_D, WOOD_L, IRON, STONE, STONE_D, RED = ("#6f4a30", "#3e281a", "#80593a", "#2e2a28", "#8a8a8f", "#6d6d72",
                                                   "#a3222b")
X, Y, Z = m.size
m.carve(0, X - 1, 0, Y - 1, 0, Z - 1)
m.box(3, 32, 5, 7, 6, 9, WOOD_D)                            # chassis beams (on axles)
m.box(3, 32, 5, 7, 26, 29, WOOD_D)
m.box(3, 6, 5, 7, 6, 29, WOOD); m.box(29, 32, 5, 7, 6, 29, WOOD)
m.box(6, 7, 3, 4, 2, 33, IRON); m.box(28, 29, 3, 4, 2, 33, IRON)      # axles
for x in (5, 27):                                           # wheels (discs facing z)
    for z0 in (1, 31):
        for y in range(0, 9):
            for x2 in range(x - 3, x + 6):
                if ((y - 4) ** 2 + (x2 - x - 1.5) ** 2) ** 0.5 <= 4.4:
                    m.box(x2, x2, y, y, z0, z0 + 2, WOOD if ((y - 4) ** 2 + (x2 - x - 1.5) ** 2) ** 0.5 < 3.3 else IRON)
for z0 in (8, 25):                                          # A-frame uprights
    for t in range(0, 18):
        m.box(8 + t // 3, 10 + t // 3, 8 + t, 8 + t, z0, z0 + 2, WOOD)
        m.box(25 - t // 3, 27 - t // 3, 8 + t, 8 + t, z0, z0 + 2, WOOD)
m.box(13, 22, 24, 27, z0 := 8, 27, WOOD_L)                  # cross axle on top of the frames
m.box(16, 19, 24, 27, 8, 27, IRON)
for t in range(0, 22):                                      # throwing arm, raised back at an angle
    x = 17 - t
    y = 25 + int(t * 0.9)
    if x < 1:
        break
    m.box(x, x + 1, y, y + 2, 16, 19, WOOD_D)
cyl_x0, cyl_y0 = 2, 43
m.box(0, 5, 41, 42, 13, 22, IRON)                           # bucket
m.box(0, 0, 43, 44, 13, 22, IRON); m.box(5, 5, 43, 44, 13, 22, IRON)
for y in range(42, 48):                                     # boulder in the bucket
    for x in range(0, 6):
        for z in range(13, 23):
            if ((x - 2.5) ** 2 + (y - 44.5) ** 2 * 1.3 + (z - 17.5) ** 2) ** 0.5 <= 3.6:
                m.box(x, x, y, y, z, z, STONE if (x + z) % 3 else STONE_D)
m.box(20, 23, 8, 23, 16, 19, WOOD_D)                        # winch post + rope
m.box(21, 22, 20, 25, 16, 19, WOOD_L)
m.box(30, 31, 8, 14, 16, 19, RED)                           # war-cloth flag on the tail
finish(m, "camp4_siege")
