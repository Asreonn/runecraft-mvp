"""8. Harvest / Hasat (uncommon, death_wave): a harvest crown. A thick oak-and-iron
drum over a ring of bundled sheaves; four big sickle blades circle it (the idle
crown) and the cradle is a cup of four short blade tips."""
import math

import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Harvest / Hasat"
RARITY = "uncommon"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="octo")
    R = [7, 7.5, 8, 8.5, 9][g - 1]
    b.put(col(disc(R), deck, 46), "oak")
    for z in (deck + 1, 22, 34, 43):
        b.put(col(disc(R + 0.8) & ~disc(R - 1), z, z + 2), "iron")
    b.put(col(disc(R + 0.8) & (np.minimum(AX, AY) < 1), 22, 36), "iron")       # straps
    if g >= 5:
        b.put(col(disc(R + 0.8) & ~disc(R - 1), 22, 23), "gold")
    # sheaves: bundles around the drum foot (8 bundles, C4 x 2 by mirror)
    nb = 8
    rs = R + 3.5
    for k in range(2):
        ang = math.radians(22.5 + 45 * k)
        cx, cy = rs * math.cos(ang), rs * math.sin(ang)
        m = disc_at(cx, cy, 2.6 if g < 3 else 3)
        b.put(col(m, deck, deck + 9), "straw")
        b.put(col(m, deck + 3, deck + 5), "straw_dark")      # tie
        b.put(col(disc_at(cx, cy, 2), deck + 9, deck + 11), "straw")
    # cradle: four short curved blade tips leaning in
    b.put(col(disc(8), 46, 48), "iron")
    b.put(col(disc(6), 47, 48), GL)
    tp = anim("blade_tip", (6, 6, 48))
    tp.put(col(sq_at(6, 6, 2), 48, 52), "steel_light")
    tp.put(col(sq_at(6, 6, 2), 50, 52), A)
    b.vary("cream", seed=91)
    b.vary("oak", seed=92)
    # ---- idle: four sickles on a hub ring (pinwheel) --------------------------
    i = Part("idle")
    i.put(col(annulus(R + 1.5, R + 3.5), 26, 30), "iron")
    b0 = R + 5
    blade = (X2 > b0) & (X2 < b0 + 3) & (Y2 > -2) & (Y2 < 9)
    hook = (X2 >= b0 + 3) & (X2 < b0 + 5) & (Y2 > 5) & (Y2 < 9)
    i.put(col(blade, 27, 29), "steel_light")
    i.put(col(hook, 27, 29), "steel")
    i.put(col((AY < 1.5) & (X2 > R + 3) & (X2 <= b0), 27, 29), "iron")
    if g >= 4:
        i.put(col(hook, 27, 29), A)
    return {"body": b, "idle": i, "anim": [tp]}
