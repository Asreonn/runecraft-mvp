"""12. Current / Akinti (common, slow_tile): a tiered fountain. Wide square basin,
a smaller round basin on a pedestal with four wave-shaped spouts pouring into the
lower basin, and a top basin that holds the rune. Animated: the four spout heads
tip. Idle: a water-wheel ring under the top basin."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Current / Akıntı"
RARITY = "common"
HALO = (10.5, 13, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    h = [15, 17, 19, 20.5, 22][g - 1]
    b.put(col(sq(h), 0, 6), "wgrey")
    b.put(col(sq(h - 2.5), 2, 6), None)
    b.put(col(sq(h - 2.5), 2, 4), "water")
    b.put(col(sq(h) & ~sq(h - 1), 5, 6), "cream")
    if g >= 2:
        b.put(col(sq(h + 0) & ~sq(h - 1) & (np.minimum(AX, AY) > h - 4), 5, 8), "cream")   # corner caps
    if g >= 5:
        b.put(col(sq(h - 1) & ~sq(h - 2), 4, 5), "gold")
    # pedestal + round mid basin
    b.put(col(octo(5, 2), 2, 44), "wgrey")
    b.put(col(disc(11), 16, 20), "cream")
    b.put(col(disc(9), 18, 20), "water")
    b.put(col(disc(11) & ~disc(9), 20, 21), "cream")
    # falling water from the spouts into the basin
    b.put(col((np.abs(Y2) < 1.5) & (X2 > 12) & (X2 < 15), 4, 17), "water_light")
    # spout heads (animated): wave blocks on the mid-basin rim
    sp = anim("spout", (10, 0, 20))
    sp.put(col((np.abs(Y2) < 2.5) & (X2 > 8) & (X2 < 13), 20, 24), "wgrey")
    sp.put(col((np.abs(Y2) < 2.5) & (X2 > 10) & (X2 < 15), 18, 21), "wgrey")
    sp.put(col((np.abs(Y2) < 1.5) & (X2 > 12) & (X2 < 15), 17, 18), "water_light")
    sp.put(col((np.abs(Y2) < 2.5) & (X2 > 8) & (X2 < 11), 24, 26), A if g < 4 else GL)
    # top basin
    b.put(col(octo(6, 2), 40, 44), "cream")
    b.put(col(disc(9), 44, 46), "cream")
    b.put(col(disc(9) & ~disc(7), 46, 50), "cream")
    b.put(col(disc(7), 46, 48), "water")
    b.put(col(disc(9) & ~disc(7), 49, 50), "wgrey" if g < 5 else "gold")
    b.vary("cream", seed=121)
    b.vary("wgrey", seed=122)
    i = Part("idle")
    i.put(col(annulus(7, 9), 30, 32), "oak")
    i.put(col((np.minimum(AX, AY) < 1.5) & (CHEB > 7) & (CHEB < 12), 28, 34), "oak_light")
    return {"body": b, "idle": i, "anim": [sp]}
