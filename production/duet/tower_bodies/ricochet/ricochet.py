"""2. Ricochet / Sekme (rare, bounce): a plain, heavy steel drum with four big
flat deflector panels around it (the lean comes from the animation).
Shots skip from plate to plate. Kept deliberately simple: one band, one collar,
no ribs or thin hoops. Animated: each plate tilts on its foot hinge.
Idle: the ring that carries the plates turns."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Ricochet / Sekme"
RARITY = "rare"
HALO = (10, 13, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="octo")
    R = [7, 7, 8, 8, 9][g - 1]
    b.put(col(octo(R, 4), deck, 45), "steel")
    b.put(col(octo(R + 1, 4), 30, 34), "iron")                      # one wide band
    if g >= 5:
        b.put(col(octo(R + 1, 4) & ~octo(R, 4), 31, 33), "gold")
    cup(b, 45, 9, "steel", "iron" if g < 5 else "gold", GL, 51, shape="octo")
    b.vary("cream", seed=31)
    # ---- idle: carrier ring with four arms --------------------------------
    i = Part("idle")
    i.put(col(octo(R + 4, 5) & ~octo(R + 2, 4), 18, 22), "iron")
    i.put(col((AY < 2) & (X2 > R + 3) & (X2 < R + 6), 18, 20), "iron")
    # ---- deflector plates: big flat panels on the axes (animated, children of idle)
    hw = [5, 6, 6, 7, 8][g - 1]
    zt = [34, 36, 38, 40, 40][g - 1]
    x0 = R + 5
    sh = anim("deflector", (x0 + 1.5, 0, 20), parent="idle")
    panel = (X2 > x0) & (X2 < x0 + 3) & (AY < hw)
    sh.put(col(panel, 18, zt), "steel_light")
    sh.put(col(panel & (AY >= hw - 2), zt - 2, zt), None)                     # chamfered top corners
    sh.put(col(panel & (AY >= hw - 2), 18, 20), None)
    sh.put(col(panel & (AY < hw - 2), zt - 2, zt), A if g < 4 else GL)
    sh.put(col((X2 > x0 + 2) & (X2 < x0 + 4) & (AY < 2), 24, zt - 6), "iron")    # spine
    sh.put(col((X2 > x0 - 2) & (X2 < x0 + 1) & (AY < 2), 18, 22), "iron")        # hinge block
    return {"body": b, "idle": i, "anim": [sh]}
