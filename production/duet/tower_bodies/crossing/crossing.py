"""23. Crossing / Kavsak (rare, overlap): a crossroads shrine. Plus-shaped paved plinth
with a low arch over each arm, the arches meeting at a central block that holds the
rune. Animated: the keystone on each arch lifts. Idle: a ring above the crossing."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Crossing / Kavşak"
RARITY = "rare"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    L = [14, 16, 18, 19, 20][g - 1]
    aw = 6
    plus = ((AX < L) & (AY < aw)) | ((AY < L) & (AX < aw))
    b.put(col(plus | sq(aw + 2), 0, 3), "wgrey")
    b.put(col(plus, 3, 4), "pale")
    if g >= 3:
        b.put(col(plus & ~(((AX < L - 1) & (AY < aw - 1)) | ((AY < L - 1) & (AX < aw - 1))), 3, 5), "wgrey")
    if g >= 5:
        b.put(col(plus & (CHEB > L - 3), 3, 4), "gold")
    deck = 4
    # central block
    b.put(col(sq(6), deck, 44), "wgrey")
    b.put(col(sq(7), deck, deck + 3), "wgrey_dark")
    b.put(col(sq(7) & ~sq(6), 24, 26), A)
    cup(b, 44, 8, "wgrey", "wgrey_dark" if g < 5 else "gold", GL, 51, shape="sq")
    # arches over the arms: two piers at the arm end, beam back to the block
    ax0 = L - 4
    pier = (np.abs(X2 - ax0) < 2) & (AY > aw - 4) & (AY < aw)
    b.put(col(pier, deck, 20), "wgrey")
    b.put(col((X2 > 5) & (X2 < ax0 + 2) & (AY < aw), 20, 24), "wgrey")
    b.put(col((X2 > 5) & (X2 < ax0 + 2) & (AY < aw - 2), 16, 20), "wgrey")
    b.put(col((X2 > 5) & (X2 < ax0 - 2) & (AY < aw - 2), 16, 20), None)       # keep the opening
    b.put(col((np.abs(X2 - ax0) < 2) & (AY < aw), 18, 20), "wgrey")
    ks = anim("keystone", (ax0, 0, 24))
    ks.put(col(sq_at(ax0, 0, 2), 24, 27), "wgrey_light" if g < 4 else "glass_blue")
    ks.put(col(sq_at(ax0, 0, 1), 27, 28), A)
    b.vary("pale", seed=231)
    i = Part("idle")
    i.put(col(annulus(10, 12.5), 30, 32), "wgrey_dark" if g < 5 else "gold")
    i.put(col(annulus(10, 12.5) & (np.abs(XC2 - YC2) < 1.5), 30, 33), A)
    return {"body": b, "idle": i, "anim": [ks]}
