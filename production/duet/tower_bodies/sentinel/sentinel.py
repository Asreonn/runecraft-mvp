"""10. Sentinel / Nobetci (common, proximity): the closest to a guard tower, but
chunky and roofless: a square keep with a thick shield on each face (animated: the
shields brace forward), flat crenel blocks on the corners and a round open top.
Idle: a ring of four small shields."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Sentinel / Nöbetçi"
RARITY = "common"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    K = 9
    b.put(col(sq(K), deck, 46), "cream")
    b.put(col(sq(K + 1), deck, deck + 3), "wgrey")
    b.put(col(sq(K + 1) & ~sq(K), 42, 46), "wgrey")
    if g >= 2:
        b.put(col(sq(K + 1) & ~sq(K), 24, 26), "wgrey")
    if g >= 5:
        b.put(col(sq(K + 1) & ~sq(K), 25, 26), "gold")
    # crenels on the four corners (flat blocks) and a round open top
    b.put(col(sq(K + 1) & (np.minimum(AX, AY) > K - 4), 46, 51), "cream")
    b.put(col(disc(7), 44, 46), None)
    b.put(col(disc(7), 44, 45), GL)
    b.put(col(annulus(6, 8) & (np.minimum(AX, AY) < K - 4), 46, 49), "wgrey")
    # face shields (animated)
    sh = anim("shield", (K + 1, 0, 24))
    face = (np.abs(Y2) < 5) & (X2 > K) & (X2 < K + 2.5)
    for z0, z1, w in [(14, 30, 5), (12, 14, 3), (30, 32, 3)]:
        sh.put(col((np.abs(Y2) < w) & (X2 > K) & (X2 < K + 2.5), z0, z1), "iron")
    sh.put(col((np.abs(Y2) < 2) & (X2 > K + 2) & (X2 < K + 4), 20, 25), "castle_blue")    # boss
    if g >= 3:
        sh.put(col((np.abs(Y2) < 5) & (X2 > K + 1.5) & (X2 < K + 3), 14, 16), "steel")
        sh.put(col((np.abs(Y2) < 5) & (X2 > K + 1.5) & (X2 < K + 3), 28, 30), "steel")
    if g >= 4:
        sh.put(col((np.abs(Y2) < 1) & (X2 > K + 3) & (X2 < K + 5), 21, 24), GL)
    b.vary("cream", seed=111)
    i = Part("idle")
    i.put(col(annulus(15.5, 17), 27, 29), "iron")
    i.put(col(sq_at(13.5, 13.5, 2), 25, 31), "iron")
    i.put(col(sq_at(14.5, 14.5, 1.5), 26, 30), "castle_blue")
    return {"body": b, "idle": i, "anim": [sh]}
