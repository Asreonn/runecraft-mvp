"""Shared edit for the four castle-town booths (both reviewers on all four: the goods are invisible under a big low
roof, a lone prop on the roof reads as a chimney). The roof is raised 2 voxels and stepped back, keeps the booth's own
colour (it tells the trade apart) with cream and gold trim; the roof prop goes; the goods fill the booth, big; a cream
counter stands at the front (-x, the road side)."""
from _common import load, finish, cyl

CREAM, CREAM_D, GOLD, WOOD, WOOD_D, STONE_D, DARK = ("#e4dac3", "#d2c5a8", "#e9b949", "#9a6a3c", "#6b4a2a", "#4a4e57",
                                                     "#1c1d22")
CYAN, CYAN_L, PURPLE, EMBER, FIRE, YEL = "#4be8f5", "#b8fbff", "#9e76df", "#8c2a14", "#e2672a", "#f7d25a"


def booth(name: str, roof: str, roof_d: str, goods, counter: bool = True):
    m = load(name)
    X, Y, Z = m.size
    if Y < 48:
        m.grow_up(48 - Y)
    m.carve(0, X - 1, 28, m.size[1] - 1, 0, Z - 1)               # old roof and its prop
    m.carve(12, 35, 4, 27, 12, 35)                                # old contents between the posts
    m.carve(4, 11, 4, 27, 12, 35); m.carve(36, 43, 4, 27, 12, 35)
    m.carve(12, 35, 4, 27, 4, 11); m.carve(12, 35, 4, 27, 36, 43)
    m.box(8, 39, 3, 3, 8, 39, CREAM_D)                            # close the floor (the old contents filled a hole)
    for x in (8, 36):                                             # posts up to the raised roof
        for z in (8, 36):
            m.box(x, x + 3, 4, 31, z, z + 3, WOOD)
    m.box(5, 42, 32, 33, 5, 42, roof_d)                           # stepped roof, raised and stepped back
    m.box(5, 42, 32, 32, 5, 5, GOLD); m.box(5, 42, 32, 32, 42, 42, GOLD)
    m.box(5, 5, 32, 32, 5, 42, GOLD); m.box(42, 42, 32, 32, 5, 42, GOLD)
    m.box(9, 38, 34, 36, 9, 38, roof)
    m.box(14, 33, 37, 38, 14, 33, roof_d)
    m.box(19, 28, 39, 40, 19, 28, roof)
    m.box(22, 25, 41, 43, 22, 25, GOLD)                           # finial
    m.box(9, 38, 34, 34, 9, 9, CREAM); m.box(9, 38, 34, 34, 38, 38, CREAM)
    m.box(9, 9, 34, 34, 9, 38, CREAM); m.box(38, 38, 34, 34, 9, 38, CREAM)
    if counter:                                                   # front counter between the posts (road side)
        m.box(10, 13, 4, 11, 13, 34, CREAM_D)
        m.box(9, 14, 12, 12, 12, 35, CREAM)
        m.box(9, 9, 12, 12, 12, 35, GOLD)
    goods(m)
    return finish(m, name)


def smith(m):
    m.box(26, 35, 4, 15, 14, 33, STONE_D)                         # forge
    m.box(26, 26, 6, 11, 19, 28, EMBER)                           # glowing mouth
    m.box(26, 26, 7, 10, 21, 26, FIRE)
    m.box(29, 32, 16, 31, 18, 22, STONE_D)                        # chimney up to the roof
    m.box(14, 19, 4, 7, 20, 27, DARK)                             # anvil: foot...
    m.box(15, 18, 8, 9, 21, 26, DARK)                             # ...waist...
    m.box(13, 20, 10, 12, 18, 29, "#3a3d44")                      # ...face with a horn
    m.box(13, 14, 10, 11, 16, 17, "#3a3d44")
    m.box(15, 18, 13, 13, 22, 25, FIRE)                           # red-hot ingot
    m.box(36, 39, 14, 15, 14, 33, WOOD_D)                         # tool rail with hammers on the back posts
    for z in (18, 24, 30):
        m.box(37, 38, 8, 13, z, z, WOOD); m.box(37, 38, 8, 9, z - 1, z + 1, DARK)


def runesmith(m):
    for y in (8, 15, 22):                                         # three shelves of glowing rune cubes
        m.box(30, 35, y, y, 12, 35, WOOD)
        for k, c in enumerate((CYAN, PURPLE, "#f29a3a", "#6fd36a", CYAN)):
            z = 13 + k * 4 + (y % 2)
            m.box(31, 33, y + 1, y + 3, z, z + 2, c)
            m.box(32, 32, y + 2, y + 2, z + 1, z + 1, CYAN_L)
    m.box(34, 35, 4, 25, 12, 13, WOOD_D); m.box(34, 35, 4, 25, 34, 35, WOOD_D)
    m.box(10, 12, 13, 15, 16, 18, CYAN); m.box(10, 12, 13, 15, 26, 28, PURPLE)   # samples on the counter


def packer(m):
    def chest(x, y, z, open_=False):
        m.box(x, x + 6, y, y + 4, z, z + 7, WOOD)
        m.box(x, x + 6, y + 4, y + 4, z, z + 7, WOOD_D)
        m.box(x, x + 6, y + 1, y + 1, z, z + 7, GOLD); m.box(x + 3, x + 3, y, y + 4, z, z + 7, GOLD)
        if open_:
            m.carve(x + 1, x + 5, y + 4, y + 4, z + 1, z + 6)
            m.box(x + 1, x + 5, y + 3, y + 3, z + 1, z + 6, YEL)
            m.box(x + 6, x + 7, y + 5, y + 10, z, z + 7, WOOD_D)   # lid thrown back
    chest(18, 4, 13); chest(18, 4, 27); chest(26, 4, 20)
    chest(22, 9, 16); chest(22, 9, 25)
    chest(21, 14, 20, open_=True)
    for (x, z) in ((15, 14), (16, 31), (14, 23)):                 # spilled coins
        m.box(x, x + 1, 4, 4, z, z + 1, GOLD)


def keeper(m):
    m.box(21, 26, 4, 5, 21, 26, CREAM)                            # pedestal
    m.box(22, 25, 6, 14, 22, 25, CREAM_D)
    m.box(21, 26, 15, 15, 21, 26, GOLD)
    for y in range(16, 24):                                       # glowing orb
        for x in range(19, 29):
            for z in range(19, 29):
                if ((x - 23.5) ** 2 + (y - 19.5) ** 2 + (z - 23.5) ** 2) ** 0.5 <= 3.9:
                    m.box(x, x, y, y, z, z, CYAN_L if ((x - 22.5) ** 2 + (y - 21) ** 2 + (z - 22.5) ** 2) < 3 else CYAN)
    m.box(30, 33, 4, 8, 14, 17, GOLD); m.box(31, 32, 9, 10, 15, 16, GOLD)          # chalice
    m.box(30, 34, 4, 6, 29, 33, "#7e4fc9"); m.box(30, 34, 7, 7, 29, 33, CREAM)    # tome
    m.box(10, 12, 13, 14, 20, 22, PURPLE); m.box(10, 12, 13, 16, 26, 27, GOLD)    # small relics on the counter
