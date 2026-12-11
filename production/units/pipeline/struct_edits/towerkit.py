"""Shared edit for the two timber watchtowers (both reviewers: closed cabin under a stepped/flat red cap, no ladder,
no fire basket). The legs stay; above them: an open lookout platform with corner posts and a railing, an iron fire
basket in the middle, a ladder up one face."""
from _common import load, finish, cyl

WOOD, WOOD_D, WOOD_L, DARK = "#6f5238", "#5c3c27", "#80593a", "#3e281a"
RED, RED_D, CREAM, IRON = "#a3222b", "#8c1c24", "#dbc9a3", "#2e2a28"
EMBER, FIRE, FIRE_L, YEL = "#8c2a14", "#e2672a", "#f29a3a", "#f7d25a"


def tower(name: str, awning: bool, cloth: bool):
    m = load(name)
    m.carve(0, 39, 56, 87, 0, 39)
    m.box(0, 39, 56, 57, 0, 39, WOOD_D)                     # platform floor
    for x in (0, 36):
        for z in (0, 36):
            m.box(x, x + 3, 58, 72 if awning else 66, z, z + 3, WOOD)
    for y in (62, 63):                                       # railing
        m.box(0, 39, y, y, 0, 0, WOOD_L); m.box(0, 39, y, y, 39, 39, WOOD_L)
        m.box(0, 0, y, y, 0, 39, WOOD_L); m.box(39, 39, y, y, 0, 39, WOOD_L)
    for t in range(8, 36, 7):                                # railing balusters
        for (x0, x1, z0, z1) in ((t, t, 0, 0), (t, t, 39, 39), (0, 0, t, t), (39, 39, t, t)):
            m.box(x0, x1, 58, 61, z0, z1, WOOD_D)
    m.box(14, 25, 58, 59, 14, 25, IRON)                      # fire basket on its stand
    m.box(15, 24, 60, 62, 15, 24, IRON)
    m.carve(16, 23, 61, 62, 16, 23)
    for x in (15, 24):
        for z in (15, 24):
            m.box(x, x, 63, 64, z, z, IRON)
    cyl(m, 19.5, 19.5, 4.0, 61, 62, EMBER)
    cyl(m, 19.5, 19.5, 3.4, 63, 65, FIRE)
    cyl(m, 19.5, 19.5, 2.4, 66, 68, FIRE_L)
    cyl(m, 19.5, 19.5, 1.4, 69, 71, YEL)
    if awning:                                               # red cloth awning over the back half
        m.box(20, 23, 58, 72, 0, 3, WOOD); m.box(20, 23, 58, 72, 36, 39, WOOD)
        m.box(19, 39, 73, 74, 0, 39, RED)
        m.box(19, 19, 71, 72, 0, 39, RED_D)
        for z in range(2, 38, 6):
            m.box(19, 39, 73, 73, z, z + 1, CREAM)
    if cloth:                                                # crimson war-cloth draped over the railing
        for x in (0, 39):
            m.box(x, x, 52, 63, 8, 15, RED); m.box(x, x, 52, 63, 24, 31, RED)
            m.box(x, x, 52, 52, 8, 15, RED_D); m.box(x, x, 52, 52, 24, 31, RED_D)
        for z in (0, 39):
            m.box(12, 27, 50, 63, z, z, RED)
            m.paint(17, 22, 55, 60, z, z, CREAM)
    # ladder up the x = 0 face
    for z in (16, 23):
        m.box(1, 2, 3, 58, z, z + 1, WOOD_D)
    for y in range(6, 56, 4):
        m.box(1, 2, y, y, 18, 22, WOOD_L)
    return finish(m, name)
