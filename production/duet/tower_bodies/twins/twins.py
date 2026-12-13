"""21. Twins / Ikiz (uncommon, pair): an hourglass of two identical stepped blocks, one
standing and one inverted on top of it, meeting at an 8-wide waist. Cream below, teal
above. Animated: four paired cube orbs at the waist bob (children of the idle).
Idle: the waist ring."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Twins / İkiz"
RARITY = "uncommon"
HALO = (10.5, 13, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    w = [10, 11, 12, 12, 13][g - 1]
    H = (47 - deck) // 2
    n1 = H - 2 * (H // 3)
    steps = [(w, n1), (w - 3, H // 3), (w - 6, H // 3)]
    z = deck
    for hh, n in steps:                           # standing twin
        b.put(col(sq(hh), z, z + n), "cream")
        b.put(col(sq(hh) & ~sq(hh - 1), z + n - 2, z + n), "wgrey")
        z += n
    zw = z
    b.put(col(sq(4), zw, zw + 4), "teal_dark")     # waist
    z = zw + 4
    for hh, n in reversed(steps):                 # inverted twin
        if z + n > 51:
            n = 51 - z
        b.put(col(sq(hh), z, z + n), "teal")
        b.put(col(sq(hh) & ~sq(hh - 1), z, z + 2), "teal_dark")
        z += n
    if z < 51:
        b.put(col(sq(steps[0][0]), z, 51), "teal")
    top = 51
    hh = steps[0][0]
    b.put(col(sq(min(hh - 3, 8)), top - 3, top), None)
    b.put(col(sq(min(hh - 3, 8)), top - 4, top - 3), GL)
    if g >= 5:
        b.put(col(sq(hh) & ~sq(hh - 1), top - 1, top), "gold")
    b.vary("cream", seed=211)
    i = Part("idle")
    i.put(col(annulus(6, 8), zw + 1, zw + 3), "teal_dark" if g < 5 else "gold")
    ob = anim("orb", (9, 0, zw + 2), parent="idle")
    for s in (1, -1):
        ob.put(col(sq_at(10, s * 3, 2), zw - 1, zw + 4), "cream" if g < 3 else GL)
    return {"body": b, "idle": i, "anim": [ob]}
