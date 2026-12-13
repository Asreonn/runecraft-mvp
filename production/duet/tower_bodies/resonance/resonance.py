"""7. Resonance / Rezonans (epic, aura): a round pool of three stepped terraces with
glowing grooves; four tuning-fork arches stand on the outer terrace leaning slightly
outward; the cradle disc sits above the pool centre. Idle: a flat ring floating
above the pool."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Resonance / Rezonans"
RARITY = "epic"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    R = [15, 17, 19, 20.5, 22][g - 1]
    O = lambda h: octo(h, 6)
    b.put(col(O(R), 0, 3), "pale")
    b.put(col(O(R - 4), 3, 6), "pale")
    b.put(col(O(R - 8), 6, 8), "pale")
    b.put(col(O(R - 2) & ~O(R - 4) & (np.minimum(AX, AY) < 1.5), 2, 3), GL)   # straight grooves on the axes
    if g >= 2:
        b.put(col(O(R) & ~O(R - 1), 2, 3), "wgrey")
    if g >= 5:
        b.put(col(O(R - 1) & ~O(R - 2), 2, 3), "gold")
    b.put(col(O(R - 10), 7, 8), "violet_glow")              # pool surface
    # central column and cradle disc
    b.put(col(disc(3.2), 7, 47), "pale")
    b.put(col(disc(4.2), 7, 10), "wgrey")
    b.put(col(disc(4.2), 43, 47), "wgrey")
    cup(b, 47, 8, "pale", A if g >= 2 else "wgrey", GL, 51, shape="disc")
    # four tuning forks on the outer terrace (prongs side by side, tangent)
    rf = R - 5
    hand = 3.5 if g < 3 else 4
    fk = anim("fork", (rf, 0, 3))                          # each fork rings (sways) on its foot
    fk.put(col(sq_at(rf, 0, 2), 3, 16), "pale")
    fk.put(col((np.abs(X2 - rf) < 2.5) & (AY < hand + 2), 15, 18), "pale")         # yoke
    prong = (np.abs(X2 - rf) < 2) & (AY > hand - 2) & (AY < hand + 2)
    fk.put(col(prong, 18, 42), "pale")
    fk.put(col(prong, 37, 42), GL if g >= 3 else A)
    b.vary("pale", seed=81)
    i = Part("idle")
    ro = min(11, rf - 3)
    i.put(col(annulus(5, ro), 27, 29), "pale")
    i.put(col(annulus(ro - 2, ro) & (np.minimum(AX, AY) < 2), 27, 29), A)
    return {"body": b, "idle": i, "anim": [fk]}
