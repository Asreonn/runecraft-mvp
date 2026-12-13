"""4. Bell / Can (epic, echo): an open bell pavilion. Four stout pillars and four
round arches, a big bronze bell hanging in the middle, three stacked echo collars
above the arches form the cradle. No roof. Idle: the clapper ring around the bell."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Bell / Çan"
RARITY = "epic"
HALO = (10.5, 13, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron")
    P = 11                                  # pillar centre
    ph = [2.5, 3, 3, 3.5, 3.5][g - 1]
    b.put(col(sq_at(P, P, ph), deck, 38), "cream")
    b.put(col(sq_at(P, P, ph + 1), deck, deck + 2), "wgrey")
    # arches on the four faces: wall band x in (P-2, P+2), opening under a round top
    wall = (np.abs(X2 - P) < 2) & (np.abs(Y2) < P)
    b.put(col(wall, 32, 38), "cream")                                       # flat lintel
    b.put(col(wall & (np.abs(Y2) > 6), 28, 32), "cream")                   # one 2-block corbel step
    b.put(col(wall & (np.abs(Y2) < 2), 34, 37), A if g < 5 else "gold")    # keystone
    b.put(col(sq(P + 2) & ~sq(P - 2), 36, 38), "wgrey")                     # top ring beam
    # cross beams carrying the bell
    b.put(col((np.minimum(AX, AY) < 1.5) & (CHEB < P), 36, 38), "oak")
    # bell: mouth r 8 at z 12 -> waist r 5 -> crown r 4 at z 34, hollow
    def bell_r(zc):
        return float(np.interp(zc, [12, 16, 22, 31, 34], [8.5, 7, 5.5, 5, 3.5]))
    zb0 = max(deck + 3, 12)
    bl = anim("bell", (0, 0, 36), copies=1, sym="c4")      # swings from the cross beams
    bl.put(layers(zb0, 36, lambda zc, t: disc(2 * round(bell_r(zc) / 2) + 0.5)), "bronze")
    bl.put(layers(zb0, 30, lambda zc, t: disc(2 * round(bell_r(zc) / 2) - 1.5)), None)
    bl.put(col(disc(bell_r(zb0) + 0.6) & ~disc(bell_r(zb0) - 2), zb0, zb0 + 2), "bronze_dark")
    bl.put(col(sq(1), 18, 30), "iron")                                     # clapper rod
    bl.put(col(sq(2), 17, 20), "bronze_dark")
    # three echo collars (decreasing) forming the cradle
    for (z0, r0, r1), mat in zip([(38, 8, 12.5), (41, 7, 10.5), (44, 6, 8.5)], ["cream", "wgrey", "cream"]):
        b.put(col(annulus(r0, r1), z0, z0 + 3), mat)
    b.put(col(annulus(6, 8.5), 47, 51), "cream")
    b.put(col(disc(6), 47, 48), GL)
    if g >= 2:
        b.put(col(annulus(7, 8.5), 50, 51), A)
    if g >= 4:
        b.paint(col(annulus(10.5, 12.5) & (np.minimum(AX, AY) < 2), 38, 41), GL)
    if g >= 5:
        b.put(col(annulus(9.5, 10.5), 43, 44), "gold")
    b.vary("cream", seed=51)
    i = Part("idle")
    i.put(col(annulus(6.2, 8.4), 25, 27), "bronze")
    i.put(col(annulus(6.2, 8.4) & (np.minimum(AX, AY) < 1.5), 24, 28), A)
    return {"body": b, "idle": i, "anim": [bl]}
