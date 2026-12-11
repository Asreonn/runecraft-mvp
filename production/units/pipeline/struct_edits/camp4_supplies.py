"""Camp supplies: stacked crates with dark battens, a hooped barrel, cream grain sacks, all partly under a sloped red
tarp on four poles (both reviewers: red slab beside the pile, a 'cross' slab, a chimney-like stack)."""
from _common import load, finish, cyl

m = load("camp4_supplies")
m.grow_up(10)
WOOD, WOOD_L, WOOD_D, IRON, RED, RED_D, CREAM, CREAM_D = ("#6f5238", "#8b623f", "#5c3c27", "#2e2a28", "#a3222b",
                                                         "#8c1c24", "#dbc9a3", "#c9b48c")
X, Y, Z = m.size
m.carve(0, X - 1, 3, Y - 1, 0, Z - 1)


def crate(x, y, z, s=8):
    m.box(x, x + s - 1, y, y + s - 1, z, z + s - 1, WOOD_L)
    for a in (0, s - 1):                                    # dark battens on the edges
        m.box(x, x + s - 1, y + a, y + a, z, z, WOOD_D); m.box(x, x + s - 1, y + a, y + a, z + s - 1, z + s - 1, WOOD_D)
        m.box(x + a, x + a, y, y + s - 1, z, z, WOOD_D); m.box(x + a, x + a, y, y + s - 1, z + s - 1, z + s - 1, WOOD_D)
    m.box(x, x + s - 1, y + s - 1, y + s - 1, z, z + s - 1, WOOD)


crate(4, 3, 4); crate(13, 3, 4); crate(8, 11, 6)
cyl(m, 26.5, 9.5, 4.2, 3, 13, WOOD)                         # barrel
for y in (5, 11):
    cyl(m, 26.5, 9.5, 4.5, y, y, IRON)
cyl(m, 26.5, 9.5, 3.4, 14, 14, WOOD_D)
for (x, z) in ((6, 22), (13, 24), (9, 28)):                 # grain sacks
    cyl(m, x + 2.5, z + 2.5, 3.2, 3, 6, CREAM)
    cyl(m, x + 2.5, z + 2.5, 2.0, 7, 8, CREAM_D)
    m.box(x + 2, x + 3, 9, 9, z + 2, z + 3, RED_D)
cyl(m, 26.5, 26.5, 4.0, 3, 9, WOOD)                         # second barrel, on its side would be nice; standing is fine
cyl(m, 26.5, 26.5, 4.3, 5, 5, IRON); cyl(m, 26.5, 26.5, 4.3, 8, 8, IRON)
for x in (1, 33):                                           # tarp poles
    for z in (1, 33):
        m.box(x, x + 1, 3, 22 if x == 1 else 18, z, z + 1, WOOD_D)
for x in range(1, 35):                                      # sloped tarp, high at the front edge
    y = 23 - int((x - 1) * 5 / 33)
    m.box(x, x, y, y, 1, 34, RED)
    if x % 6 == 0:
        m.box(x, x, y, y, 1, 34, RED_D)
m.box(1, 34, 19, 22, 1, 1, RED_D)                           # hanging tarp edge on the near side
finish(m, "camp4_supplies")
