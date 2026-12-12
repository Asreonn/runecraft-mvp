"""6. Marker / Isaretci (common, mark): a squat signal obelisk with the same
target sigil on all four faces, topped by a lantern box with four open windows that
holds the rune. Idle: a shutter ring around the obelisk."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Marker / İşaretçi"
RARITY = "common"
HALO = (11, 13.5, 53, 55)


def build(g):
    b = Part("body")
    A, GL = acc(RARITY), glow(RARITY)
    deck = plinth(b, g, "wgrey", "wgrey_light", "iron", shape="sq")
    h0 = [10, 10.5, 11, 11.5, 12][g - 1]
    def ob(zc, t):
        return octo(h0 - t * 3, 3)
    b.put(layers(deck, 36, ob), "wgrey")
    # sigil plate on each face: target mark (square ring + centre block)
    zs, zh = 15, 10
    hp = h0 - 1.5
    plate = (np.abs(Y2) < 5) & (X2 > hp - 1) & (X2 < hp + 1.5)
    sg = anim("sigil", (hp + 0.5, 0, zs + zh / 2))           # flips / pulses when it marks
    sg.put(col(plate, zs, zs + zh), "iron")
    face = plate & (X2 > hp + 0.5)
    sg.put(col(face & (np.abs(Y2) < 4) & ~(np.abs(Y2) < 2), zs + 2, zs + zh - 2), "steel")
    sg.put(col(face & (np.abs(Y2) < 4), zs + 2, zs + 4), "steel")
    sg.put(col(face & (np.abs(Y2) < 4), zs + zh - 4, zs + zh - 2), "steel")
    sg.put(col(face & (np.abs(Y2) < 1), zs + 4, zs + 6), GL if g >= 4 else A)
    if g >= 5:
        sg.put(col(face & (np.abs(Y2) > 4), zs, zs + zh), "gold")
    # lantern box
    b.put(col(sq(8), 36, 38), "iron")
    b.put(col(sq(8) & ~sq(6), 38, 47), "wgrey_light")
    b.put(col(sq(8) & ~sq(6) & (np.minimum(AX, AY) < 4), 40, 46), None)       # windows
    b.put(col(sq(8), 47, 49), "iron")
    b.put(col(sq(8) & ~sq(6), 49, 51), "wgrey_light" if g < 5 else "gold")
    b.put(col(sq(6), 38, 39), GL)
    b.put(col(sq(6), 47, 49), None)
    b.put(col(sq(6), 47, 48), "iron")
    b.put(col(sq(5), 47, 48), GL)
    if g >= 2:
        b.put(col(sq(9) & ~sq(8) & (np.minimum(AX, AY) > 5), 36, 51), "iron")  # corner posts
    b.vary("wgrey", seed=71)
    i = Part("idle")
    i.put(col(annulus(13, 15), 26, 30), "iron")
    i.put(col(sq_at(10.5, 10.5, 2), 25, 31), "steel")
    return {"body": b, "idle": i, "anim": [sg]}
