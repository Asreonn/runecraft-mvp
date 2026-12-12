"""Modular neutral tribe village kit for RuneCraft (earthy browns, greens, ochre; no camp crimson).

Same grid as the rest of the set: voxel 0.125 m, 8 voxels = 1 m cell, pivot at the base
centre, front = Blender -Y. Props stand on a 1-voxel ground pad like the war-camp modules.
Fence pieces have no pad: the fence line runs through the cell centre (y 3..4), posts on a
4-voxel period, so straight, corner, end and gate pieces join on cell edges.
tribe3 stays as the ready-made combined village.
"""
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import voxlib as V  # noqa: E402


def grass_pad(g, sx, sy, seed=3, yard_r=None):
    g.box(0, 0, 0, sx, sy, 1, "grass")
    g.vary("grass", ["grass_dark"], cell=(4, 4, 1), seed=seed, prob=0.35, brick=False)
    if yard_r:
        g.disc(sx / 2, sy / 2, 0, 1, yard_r, "earth")
        g.vary("earth", ["earth_dark"], cell=(3, 3, 1), seed=seed + 1, prob=0.3, brick=False)


def earth_pad(g, sx, sy, seed=2):
    g.box(0, 0, 0, sx, sy, 1, "earth")
    g.vary("earth", ["earth_dark"], cell=(4, 4, 1), seed=seed, prob=0.35, brick=False)


def hut(g, cx, cy, r, wall_h=9, eave=1.5, door=True, band="ochre"):
    """Round hide hut with stepped thatch roof; door on the front (-y)."""
    g.disc(cx, cy, 1, 2, r + 1, "hide_dark")
    g.disc(cx, cy, 2, 2 + wall_h, r, "hide")
    g.ring_c(cx, cy, 2 + wall_h // 2, 4 + wall_h // 2, r + 0.3, 1, band)
    z = 2 + wall_h
    rr = r + eave
    i = 0
    while rr >= 1:
        g.disc(cx, cy, z, z + 2, rr, "thatch" if i % 2 == 0 else "thatch_dark")
        z += 2
        rr -= 2.5
        i += 1
    ix, iy = int(cx), int(cy)
    g.box(ix - 1, iy - 1, z, ix + 1, iy + 1, z + 3, "timber_dark")        # smoke pole
    if door:
        py = int(cy - r)
        g.box(ix - 3, py - 1, 2, ix + 3, py + 2, 2 + wall_h - 1, "timber")
        g.box(ix - 2, py - 1, 2, ix + 2, py + 3, 2 + wall_h - 2, "cave_dark")
        g.box(ix - 2, py - 1, 2 + wall_h - 1, ix + 2, py, 2 + wall_h, "timber_dark")  # lintel
    return z + 3


def pot(g, x, y, m="ochre", h=3, w=3):
    g.box(x, y, 1, x + w, y + w, 1 + h, m)
    g.box(x + 1, y + 1, 1 + h, x + w - 1, y + w - 1, 2 + h, "rock_dark")


def basket(g, x, y, w=4, h=3, fill="grain"):
    g.box(x, y, 1, x + w, y + w, 1 + h, "thatch")
    g.vary("thatch", ["thatch_dark"], cell=(1, 1, 1), seed=x * 7 + y, prob=0.5, brick=True)
    g.box(x + 1, y + 1, h, x + w - 1, y + w - 1, 1 + h, fill)


# ---- pieces -----------------------------------------------------------------

def p_hut():
    g = V.Grid(24, 24, 30)
    grass_pad(g, 24, 24, seed=5, yard_r=11.5)
    hut(g, 12, 13, 8)
    g.box(4, 3, 1, 7, 6, 3, "timber")                     # chopping block
    g.box(5, 4, 3, 6, 5, 5, "iron")                       # axe handle stub
    pot(g, 17, 3)
    return g


def p_hut_small():
    g = V.Grid(16, 16, 24)
    grass_pad(g, 16, 16, seed=6, yard_r=7.5)
    hut(g, 8, 8.5, 5.5, wall_h=7, eave=1)
    return g


def p_hut_chief():
    g = V.Grid(32, 32, 40)
    grass_pad(g, 32, 32, seed=7, yard_r=15.5)
    top = hut(g, 16, 17, 11, wall_h=12, eave=2, band="green_cloth")
    # second painted band and door posts with ochre faces
    g.ring_c(16, 17, 4, 5, 11.3, 1, "ochre")
    for x in (10, 21):
        g.box(x, 3, 1, x + 2, 5, 17, "timber_light")
        g.box(x, 2, 13, x + 2, 3, 14, "ochre")
        g.box(x, 2, 10, x + 2, 3, 11, "timber_dark")
        g.box(x - 1, 3, 17, x + 3, 5, 18, "ochre")
        g.box(x, 3, 18, x + 2, 5, 20, "green_cloth")
    g.box(13, 5, 12, 19, 6, 14, "green_cloth")            # cloth over the door
    g.box(14, 5, 11, 18, 6, 12, "green_cloth")
    g.box(15, 15, top, 17, 19, top + 2, "bone")           # horns on the pole
    return g


def p_fire():
    g = V.Grid(24, 24, 16)
    grass_pad(g, 24, 24, seed=8, yard_r=11)
    g.ring_c(12, 12, 1, 3, 4.5, 1.5, "stone")
    g.disc(12, 12, 1, 2, 3, "iron")
    g.box(10, 11, 2, 15, 13, 3, "timber"); g.box(11, 10, 2, 13, 15, 3, "timber_b")
    g.box(10, 10, 3, 14, 14, 6, "fire"); g.box(11, 11, 6, 13, 13, 9, "fire_yellow")
    # spit with a pot
    for x in (5, 18):
        g.box(x, 11, 1, x + 1, 13, 12, "timber_dark")
    g.box(5, 11, 11, 19, 12, 12, "timber_dark")
    g.box(14, 11, 8, 17, 13, 11, "iron")
    for x, y, w, d in ((3, 2, 6, 3), (16, 18, 6, 3), (2, 15, 3, 6)):   # log seats
        g.box(x, y, 1, x + w, y + d, 4, "timber")
        g.box(x, y, 3, x + w, y + d, 4, "timber_light")
    return g


def p_totem():
    g = V.Grid(16, 16, 32)
    earth_pad(g, 16, 16, seed=9)
    TX, TY = 6, 6
    g.box(TX - 2, TY - 2, 1, TX + 6, TY + 6, 3, "stone")
    g.vary("stone", ["stone_b"], cell=(2, 2, 1), seed=2, prob=0.4, brick=False)
    g.box(TX, TY, 3, TX + 4, TY + 4, 26, "timber_light")
    for z0, m in ((5, "timber"), (13, "timber_light"), (19, "timber")):
        g.box(TX, TY, z0, TX + 4, TY + 4, z0 + 6, m)
        g.box(TX, TY - 1, z0 + 4, TX + 1, TY, z0 + 5, "ochre"); g.box(TX + 3, TY - 1, z0 + 4, TX + 4, TY, z0 + 5, "ochre")
        g.box(TX + 1, TY - 1, z0 + 1, TX + 3, TY, z0 + 2, "timber_dark")
    g.box(TX - 5, TY + 1, 22, TX + 9, TY + 3, 24, "ochre")         # wings
    g.box(TX - 6, TY + 1, 23, TX - 4, TY + 3, 27, "green_cloth")
    g.box(TX + 8, TY + 1, 23, TX + 10, TY + 3, 27, "green_cloth")
    g.box(TX + 1, TY + 1, 26, TX + 3, TY + 3, 29, "ochre")
    g.box(TX + 1, TY - 1, 26, TX + 3, TY, 27, "leaf")               # feather tuft
    for x, y in ((2, 12), (12, 3)):
        pot(g, x, y, "ochre", 2, 2)
    return g


def p_rack():
    g = V.Grid(16, 8, 16)
    earth_pad(g, 16, 8, seed=10)
    for x in (1, 14):
        g.box(x, 3, 1, x + 1, 5, 13, "timber_dark")
    g.box(1, 3, 12, 15, 5, 13, "timber_dark")
    g.box(3, 3, 6, 6, 4, 12, "hide"); g.box(4, 3, 8, 5, 4, 10, "ochre")
    g.box(7, 3, 8, 9, 4, 12, "hide_dark")
    for x in (10, 12):
        g.box(x, 3, 8, x + 1, 4, 12, "leaf")                         # herb bundles
        g.set(x, 3, 12, "rope")
    basket(g, 11, 5, 3, 2)
    return g


def p_storage():
    g = V.Grid(16, 16, 12)
    earth_pad(g, 16, 16, seed=11)
    basket(g, 1, 9, 5, 4)
    basket(g, 7, 11, 4, 3, fill="leaf")
    pot(g, 2, 2, "ochre", 4, 4)
    pot(g, 7, 3, "rock_light", 3, 3)
    pot(g, 11, 2, "ochre", 3, 3)
    pot(g, 11, 6, "hide_dark", 2, 3)
    g.box(12, 11, 1, 15, 15, 4, "sack")                               # grain sack
    g.box(13, 12, 4, 14, 13, 5, "rope")
    return g


def p_garden():
    g = V.Grid(16, 16, 8)
    grass_pad(g, 16, 16, seed=12)
    g.box(1, 1, 0, 15, 15, 1, "earth_dark")
    for y in (2, 6, 10):
        g.box(2, y, 1, 14, y + 3, 2, "earth")
        for x in range(3, 14, 3):
            m = "leaf" if (x + y) % 2 else "grass_dark"
            g.box(x, y + 1, 2, x + 1, y + 2, 4, m)
            g.box(x - 1, y + 1, 3, x + 2, y + 2, 4, m)
    for x, y in ((4, 13), (10, 13)):
        g.box(x, y, 1, x + 2, y + 2, 3, "ochre")                    # gourds
        g.set(x, y, 3, "leaf")
    for x in (0, 15):
        g.box(x, 0, 1, x + 1, 1, 5, "timber_dark")                   # corner stakes
        g.box(x, 15, 1, x + 1, 16, 5, "timber_dark")
    return g


def fence(arms, sx=8, gate=False):
    g = V.Grid(sx, 8, 14 if gate else 9)
    m = np.zeros((sx, 8), bool)                                      # fence line mask
    if sx > 8:
        m[:, 3:5] = True
    else:
        m[3:5, 3:5] = True
        if "E" in arms: m[3:8, 3:5] = True
        if "W" in arms: m[0:5, 3:5] = True
        if "N" in arms: m[3:5, 3:8] = True
        if "S" in arms: m[3:5, 0:5] = True
    for x, y in zip(*np.nonzero(m)):
        for z in (2, 5):
            g.set(x, y, z, "timber_dark")                            # rails
        post = (x % 4 == 1 and y in (3, 4) and m[x, 3] and not m[x, 2]) or \
               (y % 4 == 1 and x in (3, 4) and m[3, y] and not m[2, y])
        if post and not (gate and 4 <= x < 20):
            g.box(x, y, 0, x + 1, y + 1, 7, "timber")
            if (x + y) % 2 == 0:
                g.set(x, y, 7, "timber_light")                       # sharpened tips
    if sx <= 8 and arms != "WE":
        g.box(3, 3, 0, 5, 5, 8, "timber")                            # junction post
        g.box(3, 3, 8, 5, 5, 9, "ochre")
    g.vary("timber", ["timber_b"], cell=(2, 2, 64), seed=sx, prob=0.4, brick=False)
    if gate:
        g.box(4, 3, 0, 20, 5, 14, None)                              # 2 m opening for the 2 m tile path
        for x in (2, 20):
            g.box(x, 3, 0, x + 2, 5, 12, "timber")
            g.box(x, 3, 12, x + 2, 5, 14, "ochre")
            g.box(x, 2, 9, x + 2, 3, 10, "ochre")
        g.box(2, 3, 11, 22, 5, 12, "timber_dark")                   # lintel
        g.box(10, 2, 9, 14, 3, 11, "green_cloth")                     # hanging cloth
        g.box(11, 2, 7, 13, 3, 9, "green_cloth")
        # gate leaf swung open towards the back on the left post
        g.box(4, 5, 1, 5, 8, 6, "timber_b"); g.box(19, 5, 1, 20, 8, 6, "timber_b")
    return g


PIECES = {
    "tribe_hut": p_hut,
    "tribe_hut_small": p_hut_small,
    "tribe_hut_chief": p_hut_chief,
    "tribe_fire": p_fire,
    "tribe_totem": p_totem,
    "tribe_rack": p_rack,
    "tribe_storage": p_storage,
    "tribe_garden": p_garden,
    "tribe_fence": lambda: fence("WE"),
    "tribe_fence_corner": lambda: fence("EN"),
    "tribe_fence_end": lambda: fence("E"),
    "tribe_fence_gate": lambda: fence("WE", sx=24, gate=True),
}


def make(pid, here):
    V.reset_scene()
    g = PIECES[pid]()
    body = V.grid_to_object(g, pid)
    V.finish(pid, [body], here)
