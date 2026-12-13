"""14. Executioner / Cellat (legendary, execute): an execution gate. Four massive axe
blades stand on their hafts, one per face, and lean inward to form a heavy crown
over a square black-iron block; the cradle is a gold-rimmed socket where the blades
meet. Red inlay from G4. Animated: each axe head swings out on the haft.
Idle: a heavy ring of four short blades over the block."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Executioner / Cellat"
RARITY = "legendary"
HALO = (10.5, 13, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "dark_stone", "iron", "gold" if g >= 3 else "iron", shape="sq")
    K = [6, 6, 7, 7, 8][g - 1]
    b.put(col(sq(K), deck, 28), "iron")
    b.put(col(sq(K + 1), deck, deck + 3), "dark_stone")
    b.put(col(sq(K + 1) & ~sq(K), 25, 28), "dark_stone")
    if g >= 4:
        b.paint(col(sq(K) & ~sq(K - 1) & (np.minimum(AX, AY) < 2), 12, 22), "red_inlay")
    # hafts on the faces: from the plinth edge leaning in to the crown (2-voxel steps)
    f = BASE[g - 1] - 4
    haft = tube(lerp_path([deck, 44], [f, 8]), deck, 44, 1.6, step=2)
    b.put(haft, "oak_dark")
    b.put(col(sq_at(f, 0, 3), deck, deck + 3), "iron")             # haft shoe
    b.put(col(sq_at(f, 0, 3), deck + 3, deck + 4), "gold" if g >= 3 else "iron")
    # crown socket where the blades meet
    b.put(col(octo(7, 2), 44, 46), "iron")
    cup(b, 46, 8, "iron", "gold", GL, 51, shape="octo")
    if g >= 4:
        b.paint(col(octo(8, 2) & ~octo(7, 2), 47, 49), "red_inlay")
    # ---- axe heads (animated): flat rectangular blades facing out, flaring upward
    hb = [5, 6, 6, 7, 8][g - 1]
    ax = anim("axe", (12, 0, 30))
    for k, z in enumerate(range(28, 44, 4)):
        x0 = 13 - 2 * (k // 2)                                     # leans inward with height
        w = min(hb, 3 + 2 * k)
        ax.put(col((X2 > x0) & (X2 < x0 + 3) & (AY < w), z, z + 4), "iron")
        ax.put(col((X2 > x0 + 1) & (X2 < x0 + 3) & (AY < w) & (AY >= w - 2), z, z + 4), "steel_light")
    ax.put(col((X2 > 11) & (X2 < 16) & (AY < hb), 44, 46), "steel_light")
    if g >= 5:
        ax.put(col((X2 > 13) & (X2 < 15) & (AY < 1.5), 32, 40), "gold")
    # ---- idle: heavy ring of four short blades ------------------------------
    i = Part("idle")
    i.put(col(annulus(3, 6), 30, 33), "iron")
    i.put(col((np.abs(XC2 - YC2) < 1) & (XC2 > 3) & (XC2 < 8), 30, 34), "steel_light")
    i.put(col((np.abs(XC2 - YC2) < 1) & (XC2 > 3) & (XC2 < 5), 30, 34), A)
    return {"body": b, "idle": i, "anim": [ax]}
