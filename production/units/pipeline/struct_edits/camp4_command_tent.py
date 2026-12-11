"""Command pavilion: the closed red pagoda becomes an open pavilion — timber corner posts, a sloped red canopy with
cream trim, cream back wall, the war-map table under it, two skull banners at the entrance (both reviewers)."""
from _common import load, finish, pyramid

m = load("camp4_command_tent")
CREAM, CREAM_L, RED, RED_D, RED_L = "#c9b48c", "#dbc9a3", "#a3222b", "#8c1c24", "#bf3138"
WOOD, WOOD_D, DARK, IRON, MAP_B = "#6f5238", "#5c442f", "#1c1714", "#3a3533", "#7c5a3a"
m.carve(0, 43, 3, 83, 0, 43)
for x in (2, 38):                                    # four corner posts
    for z in (2, 38):
        m.box(x, x + 3, 3, 33, z, z + 3, WOOD_D)
m.box(1, 42, 34, 35, 1, 42, RED_D)                   # canopy frame / valance
for x in range(2, 42, 4):                            # scalloped valance edge
    m.box(x, x + 1, 32, 33, 1, 1, RED_D); m.box(x, x + 1, 32, 33, 42, 42, RED_D)
for z in range(2, 42, 4):
    m.box(1, 1, 32, 33, z, z + 1, RED_D); m.box(42, 42, 32, 33, z, z + 1, RED_D)
pyramid(m, 1, 42, 36, 56, 1, 42, RED, stripe=RED_L, every=4)
m.box(20, 23, 54, 66, 20, 23, WOOD_D)                # top pole + pennant
m.box(24, 31, 60, 65, 21, 22, RED)
m.box(6, 37, 3, 31, 37, 39, CREAM)                   # cream canvas back wall
m.box(6, 37, 3, 5, 37, 39, RED)
# war-map table
for x in (14, 28):
    for z in (14, 28):
        m.box(x, x + 1, 3, 10, z, z + 1, WOOD_D)
m.box(12, 31, 11, 12, 12, 31, WOOD)
m.box(13, 30, 13, 13, 13, 30, CREAM_L)               # the map
m.box(15, 21, 13, 13, 16, 18, MAP_B); m.box(23, 27, 13, 13, 24, 27, MAP_B); m.box(18, 19, 13, 13, 22, 28, RED)
m.box(25, 26, 14, 15, 15, 16, RED)                   # war markers
m.box(16, 17, 14, 15, 26, 27, IRON)
# skull banners at the entrance (front x = 0)
for z in (6, 35):
    m.box(0, 1, 3, 40, z, z + 1, WOOD_D)
    m.box(0, 1, 38, 39, z - 2, z + 3, WOOD_D)
    m.box(0, 0, 24, 37, z - 2, z + 3, RED)
    m.box(0, 0, 31, 34, z - 1, z + 2, CREAM_L)        # skull
    m.box(0, 0, 32, 32, z - 1, z - 1, DARK); m.box(0, 0, 32, 32, z + 2, z + 2, DARK)
    m.box(0, 0, 29, 30, z, z + 1, CREAM_L)
finish(m, "camp4_command_tent")
