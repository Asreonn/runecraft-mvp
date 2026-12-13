"""9. Trapper / Tuzakci (uncommon, traps): a low, wide trap fort. Square platform
with a raised centre, four open trap jaws on the sides (animated: they snap shut),
coiled spring drums on the corners and a crank-wheel cradle on top.
Idle: the crank wheel around the centre column."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Trapper / Tuzakçı"
RARITY = "uncommon"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    h = [16, 18, 20, 21, 22][g - 1]
    b.put(col(sq(h), 0, 4), "oak")
    b.put(col(sq(h) & ~sq(h - 2), 0, 2), "iron")
    b.put(col(sq(h - 1), 4, 6), "wgrey")
    if g >= 5:
        b.put(col(sq(h - 1) & ~sq(h - 2), 5, 6), "gold")
    deck = 6
    # raised centre and column
    b.put(col(sq(10), deck, 16), "wgrey")
    b.put(col(sq(11) & ~sq(9), deck, deck + 2), "iron")
    b.put(col(sq(10) & ~sq(8), 14, 16), "oak")
    b.put(col(sq(5), 16, 46), "oak")
    b.put(col(sq(6) & ~sq(4), 34, 36), "iron")
    # spring drums on the corners: chunky coils (iron discs with light bands)
    sc = h - 5
    b.put(col(sq_at(sc, sc, 3.5), deck, deck + 10), "iron")
    b.put(col(sq_at(sc, sc, 4), deck + 4, deck + 6), "iron_light")
    b.put(col(sq_at(sc, sc, 2.5), deck + 10, deck + 12), A)
    # jaws (animated): two toothed iron plates per side, hinged on a green hinge bar
    jx0, jx1 = 11, h - 3
    b.put(col((X2 > jx0) & (X2 < jx1) & (np.abs(Y2) < 1.5), deck, deck + 2), A)       # hinge bar
    jw = anim("jaw", ((jx0 + jx1) / 2, 0, deck + 1))
    for s in (1, -1):
        plate = (X2 > jx0) & (X2 < jx1) & (np.abs(Y2 - s * 5) < 2)
        jw.put(col(plate, deck, deck + 6), "iron")
        jw.put(col(plate, deck + 6, deck + 8), "steel_light")          # one straight steel edge
    # crank-wheel cradle on top
    b.put(col(octo(8, 3), 46, 48), "oak")
    b.put(col(octo(8, 3) & ~octo(6, 2), 48, 51), "iron")
    b.put(col(octo(6, 2), 47, 48), GL)
    b.vary("oak", seed=101)
    b.vary("wgrey", seed=102)
    i = Part("idle")
    i.put(col(annulus(8, 10.5), 27, 29), "iron")
    i.put(col((np.minimum(AX, AY) < 1.5) & (CHEB > 5) & (CHEB < 9), 27, 29), "oak")
    i.put(col(sq_at(9.5, 0, 1.6), 29, 33), "oak_light")               # crank handles
    return {"body": b, "idle": i, "anim": [jw]}
