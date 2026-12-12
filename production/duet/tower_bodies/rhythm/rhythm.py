"""11. Rhythm / Ritim (common, rhythm): three stacked war drums of decreasing size
with rope bands; four big beaters lean on the top drum (animated: they strike); the
top drum skin is the cradle. Idle: the middle drum turns."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Rhythm / Ritim"
RARITY = "common"
HALO = (10, 12.5, 53, 55)


def O(r):
    return octo(r, max(4, int(r * 0.6)))


def drum(p, r, z0, z1, wood, skin, band):
    p.put(col(O(r), z0, z1), wood)
    p.put(col(O(r + 1), z0, z0 + 2), band)
    p.put(col(O(r + 1), z1 - 2, z1), band)
    p.put(col(O(r - 2), z1 - 1, z1), skin)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="octo")
    R1 = [12, 12.5, 13, 13.5, 14][g - 1]
    drum(b, R1, deck, 20, "redbrown", "leather", "rope")
    b.put(col(O(3), 19, 37), "oak_dark")                                # axle
    drum(b, 7.5, 37, 50, "redbrown", "leather", "rope")
    b.put(col(O(5.5), 49, 50), "leather")
    b.put(col(O(8.5) & ~O(6.5), 50, 51), "rope" if g < 5 else "gold")
    b.put(col(O(3), 49, 50), GL)
    if g >= 3:
        b.put(col(O(R1 + 1) & (np.minimum(AX, AY) < 1.5), deck + 2, 18), "rope")   # lacing ribs
    if g >= 5:
        b.put(col(O(R1 + 1) & ~O(R1), deck + 2, deck + 3), "gold")
    # beaters (animated): oak shafts leaning on the top drum, leather heads
    bx = R1 + 2.5
    bt = anim("beater", (bx, 0, deck))
    bt.put(col(sq_at(bx, 0, 1.6), deck, 40), "oak")
    bt.put(col(sq_at(bx, 0, 2.5), 40, 46), "leather_dark")
    bt.put(col(sq_at(bx, 0, 2.5), deck, deck + 2), "oak_dark")
    # idle: the middle drum
    i = Part("idle")
    drum(i, 10, 22, 35, "oak", "leather", "rope")
    i.put(col(O(4), 22, 35), None)
    return {"body": b, "idle": i, "anim": [bt]}
