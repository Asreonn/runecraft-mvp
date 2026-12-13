"""19. Field Resonator / Alan Rezonatoru (uncommon, road links): a shallow round stone
dish on a square plinth, four chunky green crystal pylons at the corners leaning
outward, the cradle on a short stem over the dish. Animated: the pylons sway.
Idle: a ring linking the pylon tips."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Field Resonator / Alan Rezonatörü"
RARITY = "uncommon"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    R = [12, 13, 14, 15, 15][g - 1]
    b.put(col(disc(R), deck, deck + 2), "wgrey")
    b.put(col(disc(R) & ~disc(R - 2), deck + 2, deck + 4), "cream")
    b.put(col(disc(R - 2), deck + 1, deck + 2), "water" if g < 4 else GL)
    b.put(col(octo(4, 1), deck + 2, 44), "cream")
    b.put(col(octo(5, 2), 30, 32), "wgrey")
    cup(b, 44, 8, "cream", "wgrey" if g < 5 else "gold", GL, 51, shape="octo")
    py = anim("pylon", (9, 9, deck + 2))
    top = [34, 36, 38, 40, 40][g - 1]
    py.put(col(sq_at(9, 9, 2.5), deck + 2, top - 4), A)
    py.put(col(sq_at(9, 9, 2.5), top - 4, top), GL)
    py.put(col(sq_at(9, 9, 1.5), top, top + 2), GL)
    py.put(col(sq_at(8, 8, 3), deck + 2, deck + 4), "wgrey_dark")
    b.vary("cream", seed=191)
    i = Part("idle")
    rr = 9 * 1.414 + 3
    i.put(col(annulus(rr - 2, rr + 1), top + 3, top + 5), "wgrey" if g < 5 else "gold")
    i.put(col(annulus(rr - 2, rr + 1) & (np.abs(XC2 - YC2) < 2), top + 3, top + 5), A)
    return {"body": b, "idle": i, "anim": [py]}
