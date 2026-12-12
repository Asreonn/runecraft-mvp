"""28. Constellation / Takimyildiz (legendary): a star dais. Round stepped night-blue
platform with gold star blocks, four star pillars at the rim each topped by a chunky
star stone, and a central column with the cradle. Animated: the star stones turn.
Idle: the astrolabe, two flat rings joined by posts."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Constellation / Takımyıldız"
RARITY = "legendary"
HALO = (10.5, 13, 53, 55)


def O(r):
    return octo(r, max(4, int(r * 0.6)))


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    R = [17, 18, 19, 20, 21][g - 1]
    b.put(col(O(R), 0, 3), "night")
    b.put(col(O(R - 2), 3, 5), "night_light")
    deck = 5
    if g >= 3:
        b.put(col(O(R - 6), 5, 7), "night")
        deck = 7
    if g >= 5:
        b.put(col(O(R) & ~O(R - 1), 2, 3), "gold")
    # gold star blocks set in the platform, on the diagonals
    sd = (R - 4) * 0.62
    b.paint(col(sq_at(sd, sd, 1.5), 4, 5), "gold")
    b.vary("night", seed=281)
    # central column + cradle
    b.put(col(sq(4), deck, 44), "night")
    b.put(col(sq(5), deck, deck + 3), "night_light")
    b.put(col(sq(5) & ~sq(4), 36, 38), "gold")
    cup(b, 44, 8, "night", "gold", GL, 51, shape="octo")
    # star pillars on the axes
    px = R - 4
    b.put(col(sq_at(px, 0, 2), 5, 22), "night_light")
    b.put(col(sq_at(px, 0, 3), 5, 7), "night")
    st = anim("star", (px, 0, 25))
    st.put(col(sq_at(px, 0, 3), 22, 28), "gold")                     # chunky star stone
    st.put(col(sq_at(px, 0, 1.5), 28, 30), GL if g >= 4 else "gold_dark")
    # astrolabe (idle): two flat octagon rings joined by four square posts
    i = Part("idle")
    ring = O(10.5) & ~O(8.5)
    i.put(col(ring, 28, 30), "gold_dark" if g < 5 else "gold")
    i.put(col(ring, 34, 36), "gold")
    i.put(col(sq_at(6.5, 6.5, 1.5), 30, 34), "night_light")
    return {"body": b, "idle": i, "anim": [st]}
