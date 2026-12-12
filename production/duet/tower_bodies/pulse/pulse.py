"""18. Pulse / Nabiz (common, bursts): three flat cream discs of decreasing size on a
glowing rose column, like a heartbeat stacked up. Animated: four pads on the bottom
disc pump. Idle: the middle disc."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Pulse / Nabız"
RARITY = "common"
HALO = (10, 12.5, 53, 55)


def ODISC(r):
    return octo(r, max(4, int(r * 0.6)))


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="octo")
    R1 = [12, 13, 14, 15, 16][g - 1]
    b.put(col(ODISC(R1), deck, deck + 5), "cream")
    b.put(col(ODISC(R1) & ~ODISC(R1 - 2), deck + 4, deck + 5), "wgrey" if g < 5 else "gold")
    b.put(col(octo(4, 1), deck + 5, 42), "rose_glow")
    b.put(col(octo(5, 2), deck + 5, deck + 7), "wgrey")
    b.put(col(octo(5, 2), 38, 40), "wgrey")
    b.put(col(ODISC(9), 40, 44), "cream")
    b.put(col(ODISC(9) & ~ODISC(7), 40, 41), "rose_glow")
    cup(b, 44, 8, "cream", "wgrey" if g < 5 else "gold", GL, 51, shape="octo")
    pd = anim("pad", (R1 - 3, 0, deck + 5))
    pd.put(col(sq_at(R1 - 3, 0, 2), deck + 5, deck + 8), "cream")
    pd.put(col(sq_at(R1 - 3, 0, 1), deck + 8, deck + 9), "rose_glow" if g >= 2 else "cream")
    b.vary("cream", seed=181)
    i = Part("idle")
    i.put(col(ODISC(11) & ~octo(6, 2), 23, 28), "cream")
    i.put(col(ODISC(11) & ~ODISC(9), 23, 24), "rose_glow")
    if g >= 3:
        i.put(col(ODISC(11) & ~ODISC(9) & (np.minimum(AX, AY) < 1.5), 27, 28), A)
    return {"body": b, "idle": i, "anim": [pd]}
