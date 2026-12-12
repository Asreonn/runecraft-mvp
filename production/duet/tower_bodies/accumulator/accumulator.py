"""22. Accumulator / Biriktirici (uncommon, grows over time): a fat round tank on a square
base, ringed by stacked copper coil rings (one per grade, lower rings glowing brighter),
the tank lid is the cradle. Animated: four copper terminals on the base pump.
Idle: the top coil."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Accumulator / Biriktirici"
RARITY = "uncommon"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    R = [9, 9, 10, 10, 11][g - 1]
    b.put(col(octo(R, 2), deck, 45), "steel")
    b.put(col(octo(R + 1, 2), deck, deck + 3), "iron")
    zc = deck + 4
    for k in range(g):                                  # coil rings, bottom up
        b.put(col(octo(R + 2, 2) & ~octo(R - 1, 2), zc, zc + 3), GL if (k == 0 and g >= 3) else "copper")
        zc += 5
    zi = zc
    cup(b, 45, 9, "steel", "copper" if g < 5 else "gold", GL, 51, shape="octo")
    tm = anim("terminal", (R + 4, 0, deck))
    tm.put(col(sq_at(R + 4, 0, 2), deck, deck + 6), "copper_dark")
    tm.put(col(sq_at(R + 4, 0, 2), deck + 6, deck + 8), "copper")
    i = Part("idle")
    i.put(col(octo(R + 3, 2) & ~octo(R + 1, 2), zi, zi + 3), "copper")
    i.put(col((octo(R + 3, 2) & ~octo(R + 1, 2)) & (np.minimum(AX, AY) < 2), zi + 3, zi + 5), A)
    return {"body": b, "idle": i, "anim": [tm]}
