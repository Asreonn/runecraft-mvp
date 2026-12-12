"""27. Threshold / Esik (epic, low-health targets): a tetrapylon. Four doorway arches
facing the four directions joined into one square gatehouse with an open centre; a
step before every door; gold keystones; violet inlay; the rune sits on the open top.
Animated: the keystones lift. Idle: a ring turning inside the gatehouse."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Threshold / Eşik"
RARITY = "epic"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    W = [11, 12, 13, 13, 14][g - 1]
    b.put(col(sq(W) & ~sq(6), deck, 46), "cream")
    b.put(col(sq(W + 1) & ~sq(W), deck, deck + 3), "wgrey")
    b.put(col(sq(W + 1) & ~sq(W), 42, 46), "wgrey")
    zd = deck + 16
    for wy, z1 in [(4, zd - 4), (3, zd - 2), (2, zd)]:            # corbelled doorways
        b.put(col((AY < wy) & (AX < W + 1), deck, z1), None)
    b.put(col((AY < 5) & (AX > W) & (AX < W + 3), deck - 2, deck), "cream")   # steps
    b.put(col(sq(W) & ~sq(W - 1) & (np.minimum(AX, AY) > 3), 30, 32), "violet_glow" if g >= 4 else A)
    # open top, rune seat over the court
    b.put(col(sq(W), 46, 48), "cream")
    b.put(col(sq(W - 3), 47, 48), GL)
    b.put(col(sq(W) & ~sq(min(W - 2.5, 9)), 48, 51), "cream")
    b.put(col(sq(W) & ~sq(min(W - 2.5, 9)), 50, 51), "wgrey" if g < 5 else "gold")
    ks = anim("keystone", (W, 0, zd + 1))
    ks.put(col((AY < 2) & (X2 > W - 1) & (X2 < W + 2), zd, zd + 4), "gold")
    b.vary("cream", seed=271)
    i = Part("idle")
    i.put(col(annulus(3, 5.5), 26, 29), "gold" if g >= 3 else "wgrey")
    i.put(col(annulus(3, 5.5) & (np.minimum(AX, AY) < 1.5), 29, 30), A)
    return {"body": b, "idle": i, "anim": [ks]}
