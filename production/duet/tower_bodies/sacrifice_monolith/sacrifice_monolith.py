"""26. Sacrifice Monolith / Fedakarlik Monoliti (epic): an altar monolith. Four identical
dark slabs lean on a central pillar, one per side, rising from a stepped altar; blood-red
rune insets; a shallow offering bowl is the cradle. Animated: each slab tips out.
Idle: four floating offering stones."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Sacrifice Monolith / Fedakârlık Monoliti"
RARITY = "epic"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "dark_stone", "slate", "iron", shape="sq")
    b.put(col(sq(5), deck, 45), "dark_stone")
    cup(b, 45, 9, "dark_stone", "slate_dark" if g < 5 else "gold", "blood", 51, shape="disc")
    if g >= 4:
        b.paint(col(disc(6.5), 46, 47), GL)
    sl = anim("slab", (7, 0, deck))
    hw = [4, 4, 5, 5, 6][g - 1]
    zt = [38, 40, 42, 43, 44][g - 1]
    n = (zt - deck) // 3
    for k in range(3):
        x0 = 9 - 2 * k
        z0, z1 = deck + k * n, (deck + (k + 1) * n) if k < 2 else zt
        sl.put(col((X2 > x0 - 4) & (X2 < x0) & (AY < hw), z0, z1), "dark_stone")
    for k, z in enumerate(range(deck + 4, zt - 4, 8)):
        x0 = 9 - 2 * min(2, (z - deck) // n)
        sl.paint(col((X2 > x0 - 1.5) & (X2 < x0) & (AY < 1.5), z, z + 4), "blood" if g < 3 else "red_inlay")
    if g >= 3:
        sl.paint(col((X2 > 1) & (X2 < 6) & (AY < hw), zt - 2, zt), A)
    i = Part("idle")
    d = 12
    i.put(col(sq_at(d, d, 2.5), 22, 26), "slate")
    i.put(col(sq_at(d, d, 1.5), 26, 27), "blood")
    if g >= 4:
        i.put(col(sq_at(d, d, 1.5), 21, 22), GL)
    return {"body": b, "idle": i, "anim": [sl]}
