"""3. Prism / Prizma (rare, split): a big square crystal block with darker corner
edges, held in a square stone collar; on top it splits into four square crystal
columns, one per side, around the cradle. Only straight, axis-aligned blocks - no
diamond or triangle shapes. Animated: the four crystal columns lean out.
Idle: four floating crystal shards."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Prism / Prizma"
RARITY = "rare"
HALO = (11, 13.5, 53, 55)
PALETTE.update({"crystal": ("8FD0FF", 0.35), "crystal_dark": ("3F86D6", 0.15)})


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="sq")
    W = [8, 9, 10, 10, 11][g - 1]
    # main crystal block with darker corner edges, stepped cap
    b.put(col(sq(W), deck, 30), "crystal")
    b.put(col(sq(W) & (np.minimum(AX, AY) > W - 3), deck, 30), "crystal_dark")
    b.put(col(sq(W - 2), 30, 34), "crystal_dark")
    b.put(col(sq(W - 4), 34, 46), "crystal_dark")
    # square stone collar
    b.put(col(sq(W + 2) & ~sq(W), 14, 20), "cream")
    b.put(col(sq(W + 2) & ~sq(W), 14, 16), "iron")
    if g >= 2:
        b.put(col(sq(W + 3) & (np.minimum(AX, AY) < 2), 13, 21), "wgrey")      # clamps on the faces
    if g >= 5:
        b.put(col(sq(W + 2) & ~sq(W + 1), 19, 20), "gold")
    # cradle
    b.put(col(sq(5), 46, 48), "cream")
    b.put(col(sq(5) & ~sq(3), 48, 51), "cream")
    b.put(col(sq(3), 47, 48), GL)
    if g >= 5:
        b.put(col(sq(5) & ~sq(4), 50, 51), "gold")
    b.vary("cream", seed=41)
    # four crystal columns on top (animated, hinge at their foot)
    pt = anim("point", (8, 0, 34))
    pt.put(col((np.abs(X2 - 8.5) < 2.5) & (AY < 2.5), 34, 44), "crystal")
    pt.put(col((np.abs(X2 - 9.5) < 1.5) & (AY < 1.5), 44, 50), "crystal")
    pt.put(col((np.abs(X2 - 8.5) < 2.5) & (AY < 2.5), 34, 36), "crystal_dark")
    if g >= 4:
        pt.put(col((np.abs(X2 - 9.5) < 1.5) & (AY < 1.5), 48, 50), GL)
    # ---- idle: four floating shards (square blocks) on the diagonals ----------
    i = Part("idle")
    d = W + 3
    i.put(col(sq_at(d, d, 2), 24, 32), "crystal")
    i.put(col(sq_at(d, d, 1), 32, 34), "crystal_dark")
    i.put(col(sq_at(d, d, 1), 22, 24), "crystal_dark")
    return {"body": b, "idle": i, "anim": [pt]}
