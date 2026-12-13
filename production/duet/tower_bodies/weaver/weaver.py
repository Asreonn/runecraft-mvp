"""25. Weaver / Bag Dokuyucu (rare, chains): a loom frame. Four chunky oak posts at the
corners joined by thick beams into a lattice cube, a central shuttle block holding the
rune, and four big blue-yarn spools. Animated: the spools spin (children of the idle).
Idle: the spool ring on top of the frame."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Weaver / Bağ Dokuyucu"
RARITY = "rare"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    P = [12, 13, 14, 15, 15][g - 1]
    b.put(col(sq_at(P, P, 2), deck, 40), "oak")
    b.put(col(sq_at(P, P, 3), deck, deck + 2), "iron")
    for z0 in (20, 36):
        b.put(col((np.abs(X2 - P) < 2) & (AY < P), z0, z0 + 4), "oak")
    if g >= 3:
        b.put(col((np.abs(X2 - P) < 2) & (AY < P), deck + 4, deck + 7), "oak_dark")
    if g >= 5:
        b.put(col((np.abs(X2 - P) < 2.2) & (AY < P) & (AY > P - 3), 36, 40), "gold")
    # central shuttle
    b.put(col(octo(4, 1), deck, 44), "oak_dark")
    b.put(col(sq(6), 24, 34), "oak")
    b.put(col(sq(6) & ~sq(5), 27, 31), "yarn")
    cup(b, 44, 8, "oak", "oak_dark" if g < 5 else "gold", GL, 51, shape="octo")
    b.vary("oak", seed=251)
    i = Part("idle")
    i.put(col(annulus(P - 3, P), 40, 42), "oak_dark")
    sp = anim("spool", (P - 1.5, 0, 45), parent="idle")
    sp.put(col((np.abs(X2 - (P - 1.5)) < 2.5) & (AY < 4), 42, 48), "yarn")
    sp.put(col((np.abs(X2 - (P - 1.5)) < 2.5) & (AY < 4) & (AY > 2), 43, 47), "yarn_light")
    sp.put(col((np.abs(X2 - (P - 1.5)) < 3) & (AY >= 4) & (AY < 5.5), 42, 48), "oak")
    return {"body": b, "idle": i, "anim": [sp]}
