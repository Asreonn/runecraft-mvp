"""17. Lodestone / Yon Tasi (common, cone): a chunky dark magnetic boulder on a square
base with four iron magnet horns set into its sides, curving up and out with red tips;
filings as small block clusters on the base. Animated: the horns flex. Idle: a
compass ring with four needles around the neck."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Lodestone / Yön Taşı"
RARITY = "common"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "wgrey_light", "iron", shape="sq")
    s = [0, 0, 1, 1, 2][g - 1]
    for z0, hh in [(deck, 9), (deck + 4, 11), (deck + 8, 12), (deck + 14, 11), (deck + 20, 9), (deck + 24, 7)]:
        b.put(col(octo(hh + s, 4), z0, z0 + 6), "slate")
    ztop = deck + 30
    b.put(col(octo(5, 2), ztop, 45), "slate_dark")
    cup(b, 45, 8, "slate", "iron" if g < 5 else "gold", GL, 51, shape="octo")
    # filings: small block clusters on the diagonals
    f = BASE[g - 1] - 6
    b.put(col(sq_at(f, f, 2) | sq_at(f - 3, f + 1, 1) | sq_at(f + 1, f - 3, 1), deck, deck + 2), "iron_light")
    b.put(col(sq_at(f, f, 1), deck + 2, deck + 4), "iron_light")
    # horns (animated): iron arcs from the rock's sides, up and out
    hr = anim("horn", (9 + s, 0, deck + 10))
    x1 = [14, 15, 16, 16, 17][g - 1]
    path = lerp_path([deck + 8, deck + 16, deck + 26, deck + 32], [9 + s, x1 - 1, x1, x1 - 1])
    hr.put(tube(path, deck + 8, deck + 32, 2, step=2), "iron")
    hr.put(tube(path, deck + 28, deck + 32, 2.1, step=2), "magnet_red")
    if g >= 4:
        hr.put(tube(path, deck + 26, deck + 28, 2.1, step=2), "silver")
    b.vary("slate", seed=171)
    i = Part("idle")
    i.put(col(annulus(7, 9), 38, 40), "brass")
    i.put(col(sq_at(6.5, 6.5, 1.5), 38, 41), "silver")
    i.put(col(sq_at(9, 9, 1.5), 38, 41), "magnet_red")
    return {"body": b, "idle": i, "anim": [hr]}
