"""Shared builder for camp_tower_b (taller, signal drum) and camp_tower_c (crossbow).
Same construction as the approved camp_tower v2, with the deck height as a parameter."""
import voxlib as V, parts as P


def build(variant):
    V.reset_scene()
    DECK = 40 if variant == "b" else 28
    TOP = DECK + 18                      # canopy underside
    g = V.Grid(32, 32, TOP + 8)
    LEGS = [(5, 5), (23, 5), (5, 23), (23, 23)]
    g.box(0, 0, 0, 32, 32, 2, "earth")
    g.vary("earth", ["earth_dark"], cell=(5, 5, 2), seed=2, prob=0.35, brick=False)
    for x, y in ((1, 14), (28, 2), (14, 28)):
        g.box(x, y, 2, x + 3, y + 2, 3, "stone")
    for x, y in LEGS:
        g.box(x - 1, y - 1, 2, x + 5, y + 5, 4, "stone_dark")
        g.box(x, y, 2, x + 4, y + 4, TOP, "timber")
    g.vary("timber", ["timber_b", "timber_c"], cell=(1, 1, 6), seed=4, prob=0.4, brick=True)
    levels = [12, DECK - 2] if variant != "b" else [12, 26, DECK - 2]
    for x, y in LEGS:
        for z in levels:
            g.box(x - 1, y - 1, z, x + 5, y + 5, z + 1, "iron")
        g.box(x, y, TOP, x + 4, y + 4, TOP + 1, "timber_dark")
    for z in levels:
        g.box(9, 6, z, 23, 8, z + 2, "timber_dark"); g.box(9, 24, z, 23, 26, z + 2, "timber_dark")
        g.box(6, 9, z, 8, 23, z + 2, "timber_dark"); g.box(24, 9, z, 26, 23, z + 2, "timber_dark")
    for z0, z1 in zip(levels[:-1], levels[1:]):
        n = z1 - z0 - 2
        for k in range(n):
            z = z0 + 2 + k
            a = 9 + round(k * 13 / max(1, n - 1)); b = 22 - round(k * 13 / max(1, n - 1))
            for u in (a, b):
                g.box(u, 6, z, u + 1, 8, z + 1, "timber_dark")
                g.box(24, u, z, 26, u + 1, z + 1, "timber_dark")
    g.box(2, 2, DECK, 30, 30, DECK + 2, "timber_light")
    g.vary("timber_light", ["timber_b"], cell=(3, 64, 64), seed=6, prob=0.35, brick=False)
    g.box(2, 2, DECK, 30, 30, DECK + 1, "timber_dark")
    for i in range(2, 30, 4):
        for x, y in ((i, 2), (i, 28), (2, i), (28, i)):
            g.box(x, y, DECK + 2, x + 2, y + 2, DECK + 7, "timber_dark")
    g.ring(2, 2, DECK + 6, 30, 30, DECK + 8, "timber", t=2)
    g.box(12, 2, DECK + 2, 18, 4, DECK + 8, None)
    # canopy
    g.box(1, 1, TOP, 31, 31, TOP + 2, "crimson")
    g.box(5, 5, TOP + 2, 27, 27, TOP + 4, "crimson")
    g.box(10, 10, TOP + 4, 22, 22, TOP + 5, "crimson_dark")
    for i in range(1, 31, 6):
        for (x0, y0, x1, y1) in ((i, 1, i + 4, 2), (i, 30, i + 4, 31), (1, i, 2, i + 4), (30, i, 31, i + 4)):
            g.box(x0, y0, TOP - 2, x1, y1, TOP, "crimson")
    # ladder
    g.box(12, 0, 2, 13, 2, DECK + 6, "timber_light")
    g.box(17, 0, 2, 18, 2, DECK + 6, "timber_light")
    for z in range(5, DECK + 2, 4):
        g.box(13, 0, z, 17, 1, z + 1, "timber_light")
    # war cloth with iron emblem
    g.box(20, 1, DECK - 6, 28, 2, DECK + 7, "crimson")
    g.box(20, 1, DECK - 6, 28, 2, DECK - 5, "crimson_dark")
    g.box(23, 0, DECK + 1, 25, 1, DECK + 4, "iron")
    for y in (8, 19):
        g.box(30, y + 1, DECK + 1, 31, y + 5, DECK + 7, "crimson")
        g.box(30, y, DECK + 2, 31, y + 6, DECK + 6, "crimson")
        g.box(31, y + 2, DECK + 3, 32, y + 4, DECK + 5, "steel")
    D = DECK + 2
    if variant == "b":
        # big signal drum hung on the right side of the deck, facing out
        for y in (8, 19):
            g.box(30, y, DECK - 4, 32, y + 7, DECK + 8, None)
        g.wheel("x", 28, 31, 16, DECK - 1, 6.5, "crimson")
        g.wheel("x", 31, 32, 16, DECK - 1, 5.5, "hide")
        g.wheel("x", 29, 30, 16, DECK - 1, 7, "iron", hole=6.3)
        g.box(28, 15, DECK + 5, 31, 17, DECK + 8, "iron")                 # hanger
        g.box(31, 11, DECK - 2, 32, 13, DECK + 5, "timber_light")         # drumstick
        # horn and fire basket on the deck
        g.box(5, 2, D + 6, 9, 3, D + 7, "bone"); g.box(3, 2, D + 6, 5, 3, D + 9, "bone")
        g.box(22, 7, D, 26, 11, D + 2, "iron"); g.box(23, 8, D + 2, 25, 10, D + 5, "fire")
    else:
        # mounted crossbow (ballista) aiming forward over the front railing
        E = D + 8
        g.box(14, 9, D, 18, 13, E, "timber_dark")                       # pivot post
        g.box(13, 8, E, 19, 14, E + 1, "iron")
        g.box(15, 1, E + 1, 17, 18, E + 3, "timber")                    # stock
        g.box(14, 14, E + 1, 18, 19, E + 4, "timber_dark")              # winch block
        g.wheel("x", 13, 19, 16.5, E + 2.5, 2, "iron")
        g.box(5, 1, E + 1, 27, 3, E + 3, "iron")                         # bow arms
        g.box(3, 2, E + 1, 5, 4, E + 3, "iron"); g.box(27, 2, E + 1, 29, 4, E + 3, "iron")
        g.box(2, 3, E + 1, 3, 6, E + 3, "iron"); g.box(29, 3, E + 1, 30, 6, E + 3, "iron")
        g.box(13, 0, E + 1, 19, 1, E + 4, "crimson")
        for k in range(12):
            g.set(3 + k, 6 + k // 2, E + 3, "rope"); g.set(28 - k, 6 + k // 2, E + 3, "rope")
        g.box(15, 0, E + 3, 17, 15, E + 4, "timber_light")              # bolt
        g.box(14, 0, E + 3, 18, 1, E + 5, "steel")
        g.box(22, 20, D, 27, 25, D + 4, "timber_light")
        for x in (23, 25):
            g.box(x, 20, D + 4, x + 1, 25, D + 5, "steel")
    return g
