"""Weapon rack: an open two-rail rack holding two spears with iron heads and an axe, a round red shield with an iron
rim and boss leaning against it (both reviewers: four capped posts, no weapons, red crates)."""
from _common import load, finish, cyl

m = load("camp4_rack")
WOOD, WOOD_D, WOOD_L, IRON, IRON_L, RED, RED_D = "#6f5238", "#5c3c27", "#8b623f", "#2e2a28", "#6d6a66", "#a3222b", "#8c1c24"
X, Y, Z = m.size
m.carve(0, X - 1, 3, Y - 1, 0, Z - 1)
for z in (4, 38):                                          # two uprights with feet
    m.box(16, 19, 3, 26, z, z + 2, WOOD_D)
    m.box(12, 23, 3, 4, z, z + 2, WOOD_D)
m.box(16, 19, 24, 25, 4, 40, WOOD)                          # top rail (holds the weapons)
m.box(16, 19, 10, 11, 4, 40, WOOD)                          # bottom rail
for z, kind in ((10, "spear"), (16, "spear"), (24, "axe"), (31, "spear")):
    m.box(17, 18, 5, 30, z, z + 1, WOOD_L)                  # shaft through both rails
    if kind == "spear":
        m.box(17, 18, 31, 33, z - 1, z + 2, IRON_L)          # leaf-shaped head
        m.box(17, 18, 34, 36, z, z + 1, IRON_L)
    else:
        m.box(17, 18, 26, 31, z + 2, z + 5, IRON_L)          # axe blade
        m.box(17, 18, 27, 30, z + 6, z + 6, IRON)
# round shield leaning on the front of the rack
for y in range(3, 18):
    for zz in range(14, 30):
        d = ((y - 10.0) ** 2 + (zz - 21.5) ** 2) ** 0.5
        if d <= 7.5:
            col = IRON if d > 6.4 else (IRON_L if d < 1.6 else (RED if int(zz) % 6 < 3 else RED_D))
            m.box(13, 15, y, y, zz, zz, col)        # leans on the rack (touches it and the plank)
finish(m, "camp4_rack")
