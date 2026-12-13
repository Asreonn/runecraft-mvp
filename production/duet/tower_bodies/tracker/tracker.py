"""24. Tracker / Iz Surucu (rare, follows a target): a four-eyed lantern. Square iron
lantern house on a stepped base with a flat crown; one big round blue-glass eye with a
dark pupil on each face. Animated: each eye turns. Idle: a ring of four small lenses
that turns, as if searching."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Tracker / İz Sürücü"
RARITY = "rare"
HALO = (10, 12.5, 53, 55)


def q2(a):
    return np.floor(a / 2) * 2 + 1


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    K = [8, 8, 9, 9, 10][g - 1]
    b.put(col(sq(K + 2), deck, deck + 3), "iron")
    b.put(col(sq(K), deck + 3, 40), "iron")
    b.put(col(sq(K + 1) & (np.minimum(AX, AY) > K - 2.5), deck + 3, 40), "iron_light")   # corner posts
    b.put(col(sq(K + 2), 40, 43), "iron")
    b.put(col(sq(K + 2) & ~sq(K + 1), 42, 43), "iron_light" if g < 5 else "gold")
    b.put(col(octo(5, 2), 43, 45), "iron")
    cup(b, 45, 8, "iron", "iron_light" if g < 5 else "gold", GL, 51, shape="octo")
    # eyes (animated)
    ro = [5, 5, 6, 6, 7][g - 1]
    zc = 26
    rr = np.sqrt(q2(Y3) ** 2 + (q2(ZC3 - zc)) ** 2)
    slab = (X3 > K - 1) & (X3 < K + 2)
    ey = anim("eye", (K, 0, zc))
    ey.put(slab & (rr < ro + 0.5), "glass_blue")
    ey.put(slab & (rr < ro + 0.5) & (rr > ro - 1.5) & (X3 > K), "iron_light" if g < 4 else "gold")
    ey.put((X3 > K) & (X3 < K + 2) & (rr < 2.2), "pupil")
    if g >= 4:
        ey.put((X3 > K + 1) & (X3 < K + 3) & (rr < 1.2), GL)
    i = Part("idle")
    i.put(col(annulus(K + 4.5, K + 6.5), 46, 48), "iron")
    i.put(col(sq_at((K + 5.5) / 1.414, (K + 5.5) / 1.414, 1.6), 45, 49), "glass_blue")
    return {"body": b, "idle": i, "anim": [ey]}
