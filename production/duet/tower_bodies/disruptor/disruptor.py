"""13. Disruptor / Bozucu (rare, disrupt): a broken rune ring. Dark slate monolith on a
cracked plinth, four big segments of a shattered ring around it, each leaning outward in
2-voxel steps as if blown apart; glowing blue-white cracks. Animated: each segment
rocks outward (children of the idle). Idle: the segment carrier turns, so the
segments orbit."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Disruptor / Bozucu"
RARITY = "rare"
HALO = (10, 13, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "slate_dark", "slate", "iron", shape="octo")
    # cracks on the plinth top (diagonal chunky lines)
    b.paint(col((AY < 1) & (AX > 7) & (AX < BASE[g - 1] - 3), deck - 1, deck), GL)
    # monolith
    M = [4, 4, 5, 5, 6][g - 1]
    b.put(col(sq(M), deck, 45), "slate")
    b.put(col(sq(M + 1), deck, deck + 4), "slate_dark")
    b.paint(col(sq(M) & ~sq(M - 1) & (AY < 1), deck + 8, 40), GL)        # one straight crack per face
    cup(b, 45, 8, "slate_dark", "slate" if g < 5 else "gold", GL, 51, shape="octo")
    if g >= 4:
        b.put(col(sq(M + 1) & ~sq(M), 30, 32), "iron")
    if g >= 5:
        b.put(col(sq(M + 1) & ~sq(M), 30, 32), "gold")
    # ---- idle carrier: low ring with four short arms -----------------------
    i = Part("idle")
    i.put(col(annulus(M + 3, M + 5), 14, 16), "iron")
    ri = [10, 10, 11, 11, 12][g - 1]
    i.put(col((np.abs(Y2) < 2) & (X2 > M + 4) & (X2 < ri + 2), 14, 16), "iron")
    # ---- segments (animated) ----------------------------------------------
    nb = [3, 3, 4, 4, 5][g - 1]
    sg = anim("segment", (ri + 2, 0, 16), parent="idle")
    hw = [6, 6, 7, 7, 8][g - 1]
    for k in range(nb):
        o = 2 * (k // 2)                                            # lean outward every 2 blocks
        w = hw if k < nb - 2 else (hw - 2 if k == nb - 2 else hw - 4)   # chunky broken top
        wall = (X2 > ri + o) & (X2 < ri + 4 + o) & (AY < w)
        sg.put(col(wall, 16 + 4 * k, 20 + 4 * k), "slate")
        if k == nb - 1:
            sg.put(col(wall & (Y2 > 0) & (AY >= w - 2), 16 + 4 * k, 20 + 4 * k), None)
    ztop = 16 + 4 * nb
    sg.paint(col((X2 > ri - 1) & (X2 < ri + 9) & (AY < 1), 16, ztop - 4), GL)
    if g >= 3:
        sg.paint(col((X2 > ri + 1) & (X2 < ri + 4) & (AY < 3), 22, 24), A)
    b.vary("slate", seed=131)
    return {"body": b, "idle": i, "anim": [sg]}
