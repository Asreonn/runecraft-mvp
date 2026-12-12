"""16. Horizon / Ufuk (common, wide area): a wide flat pale dais with four lantern posts
at the rim mid-sides and a stepped central pedestal. Animated: the lantern heads
tilt. Idle: a flat ring just above the dais."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Horizon / Ufuk"
RARITY = "common"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    h = [18, 21, 21, 21, 21][g - 1]
    D = lambda hh: octo(hh, 8)
    b.put(col(D(h), 0, 3), "wgrey")
    b.put(col(D(h - 1), 3, 5), "pale")
    b.put(col(D(h - 1) & ~D(h - 3), 5, 6), "wgrey")
    if g >= 3:
        b.put(col(D(h - 6), 5, 7), "pale")
    if g >= 5:
        b.put(col(D(h - 1) & ~D(h - 2), 4, 5), "gold")
    # central pedestal, stepped
    b.put(col(octo(8, 3), 5, 12), "wgrey")
    b.put(col(octo(6, 2), 12, 44), "pale")
    b.put(col(octo(7, 2), 30, 32), "wgrey")
    cup(b, 44, 9, "pale", "wgrey" if g < 5 else "gold", GL, 51, shape="octo")
    # lantern posts on the axes
    px = h - 3.5
    b.put(col(sq_at(px, 0, 2), 6, 16), "wgrey")
    b.put(col(sq_at(px, 0, 3), 5, 7), "wgrey_dark")
    ln = anim("lantern", (px, 0, 16))
    ln.put(col(sq_at(px, 0, 3), 16, 18), "brass")
    ln.put(col(sq_at(px, 0, 3), 18, 22), "brass")
    ln.put(col(sq_at(px, 0, 3) & ~sq_at(px, 0, 2) & (np.minimum(np.abs(X2 - px), AY) < 1), 18, 22), None)
    ln.put(col(sq_at(px, 0, 2), 18, 22), GL if g >= 2 else "amber_glow")
    ln.put(col(sq_at(px, 0, 3), 22, 24), "brass")
    b.vary("pale", seed=161)
    i = Part("idle")
    i.put(col(annulus(10, px - 2.5), 8, 10), "brass" if g >= 3 else "wgrey")
    i.put(col(annulus(10, px - 2.5) & (np.minimum(AX, AY) < 1.5), 8, 10), A)
    return {"body": b, "idle": i, "anim": [ln]}
