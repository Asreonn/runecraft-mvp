"""5. Piercer / Delici (uncommon, pierce): a spear star. A heavy cube on a low
plinth throws four broad, flat lance heads out of its faces; a fifth lance points up
as the cradle stem. Idle: a ring of four short blades between the lances."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Piercer / Delici"
RARITY = "uncommon"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", half=[13, 15, 17, 18, 19][g - 1])
    C = [7, 7.5, 8, 8.5, 9][g - 1]
    zc1 = deck + 15
    b.put(col(sq(C), deck, zc1), "cream")
    b.put(col(sq(C + 1) & ~sq(C - 1), deck, deck + 2), "iron")
    b.put(col(sq(C + 1) & ~sq(C - 1), zc1 - 2, zc1), "iron")
    if g >= 5:
        b.put(col(sq(C + 1) & ~sq(C), zc1 - 3, zc1 - 2), "gold")
    # four horizontal lance heads: wide flat blades, tapering to a chunky point
    L = [18, 19, 20, 21, 22][g - 1]
    zl = deck + 6
    w0 = [4.5, 5, 5.5, 6, 6.5][g - 1]
    # blade in three straight steps: broad, narrower, then a square tip
    seg = (L - C - 3) / 3
    x1, x2 = C + 3 + seg, C + 3 + 2 * seg
    ww = 2 * round(w0 / 2)
    blade = ((X2 > C + 3) & (X2 < x1) & (AY < ww)) | ((X2 >= x1) & (X2 < x2) & (AY < ww - 2)) | \
        ((X2 >= x2) & (X2 < L) & (AY < 2))
    ln = anim("lance", (C + 3, 0, zl + 2))                 # thrusts out along its axis
    ln.put(col(blade, zl, zl + 4), "iron")
    ln.put(col(blade & (X2 >= x2), zl, zl + 4), A)
    ln.put(col(blade & (X2 < x1) & (AY >= ww - 2), zl + 1, zl + 3), "iron_light")
    b.put(col((X2 > C - 1) & (X2 < C + 3) & (np.abs(Y2) < w0 + 1), zl - 1, zl + 5), "iron_light")  # socket
    # upward lance: a plain square stem with one collar
    b.put(col(sq(3), zc1, 46), "iron")
    b.put(col(sq(4), zc1, zc1 + 3), "iron_light")
    b.put(col(sq(4), 38, 41), A)
    # fork cradle: four short prongs at the axes
    b.put(col(octo(7, 3), 46, 48), "iron")
    b.put(col(octo(7, 3) & ~octo(5, 2) & (np.minimum(AX, AY) < 2.5), 48, 51), "iron")
    b.put(col(octo(5, 2), 47, 48), GL)
    if g >= 4:
        b.put(col(octo(7, 3) & ~octo(5, 2) & (np.minimum(AX, AY) < 2.5), 50, 51), GL)
    b.vary("cream", seed=61)
    i = Part("idle")
    i.put(col(annulus(5.6, 7.6), 26, 29), "iron_light")
    i.put(col(sq_at(7, 7, 2), 26, 29), "iron")
    i.put(col(sq_at(7.5, 7.5, 1.5), 29, 30), A)
    return {"body": b, "idle": i, "anim": [ln]}
