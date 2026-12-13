"""20. Ring Seal / Cember Muhru (uncommon): a wide horizontal stone ring on four squat
legs, gold seal glyph blocks on its top (the same glyph four times), the cradle on a
central column inside the ring. Animated: the glyph blocks lift. Idle: an inner ring."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Ring Seal / Çember Mührü"
RARITY = "uncommon"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron", shape="octo")
    ro = [13, 14, 15, 16, 17][g - 1]
    ri = ro - 6
    leg = sq_at(ro * 0.62, ro * 0.62, 2.5)
    b.put(col(leg, deck, 18), "wgrey")
    b.put(col(sq_at(ro * 0.62, ro * 0.62, 3.5), deck, deck + 2), "wgrey_dark")
    b.put(col(octo(ro, 8) & ~octo(ri, 4), 18, 22), "wgrey")
    b.put(col(octo(ro, 8) & ~octo(ri, 4), 21, 22), "cream" if g < 5 else "gold")    # one plain top
    b.put(col(octo(4, 1), deck, 44), "cream")
    b.put(col(octo(5, 2), deck, deck + 3), "wgrey")
    cup(b, 44, 8, "cream", "wgrey" if g < 5 else "gold", GL, 51, shape="octo")
    gx = (ri + ro) / 2
    gl = anim("glyph", (gx, 0, 22))
    gl.put(col(sq_at(gx, 0, 2), 22, 25), "gold")                        # plain glyph block
    if g >= 3:
        gl.put(col(sq_at(gx, 0, 1), 25, 26), A)
    i = Part("idle")
    i.put(col(octo(8, 4) & ~octo(6, 3), 25, 28), "cream")
    i.put(col(octo(8, 4) & ~octo(6, 3), 27, 28), A)
    return {"body": b, "idle": i, "anim": [gl]}
