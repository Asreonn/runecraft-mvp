"""15. Core / Cekirdek (common, supporter): a hearth heart.
A chunky octagonal kiln of stepped terraces on a wide plinth; a glowing core shows
through four stepped arches, ember channels run outward across the plinth and four
corner buttresses spread the silhouette (it radiates to its cluster).
Animated: four iron fire-shutters over the arches, hinged at their top edge.
Idle: a ring of four ember stones circling above the core inside the chamber."""
import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Core / Çekirdek"
RARITY = "common"
HALO = (10, 12.5, 53, 55)


def build(g):
    b = Part("body")
    GL = glow(RARITY)
    deck = plinth(b, g, "wgrey", "cream", "iron")
    base = BASE[g - 1]
    H = [12, 13, 14, 15, 16][g - 1]                       # kiln half size
    # corner buttresses (diagonals): stepped blocks spreading outward
    for k, (p, z1) in enumerate([(H - 2, deck + 10), (H + 1, deck + 4)]):
        if p + 3 > base - 1:
            continue
        b.put(col(sq_at(p, p, 3), deck, z1), "wgrey" if k == 0 else "cream_dark")
    # kiln: terraces, each 2 voxels in and 4-6 layers tall
    terr = [(deck, 26, H), (26, 38, H - 4)]
    for z0, z1, h in terr:
        b.put(col(octo(h, 4), z0, z1), "cream")
    b.put(col(octo(H, 4) & ~octo(H - 1, 4), 24, 26), "wgrey")             # one terrace lip
    b.put(col(octo(H - 4, 4) & ~octo(H - 5, 4), 36, 38), "wgrey")
    if g >= 5:
        b.put(col(octo(H, 4) & ~octo(H - 1, 4), 19, 20), "gold")
    ztop = 38
    # hollow hearth chamber, lined warm
    b.paint(col(octo(H - 4, 4), deck + 1, 33), "redbrown")
    b.put(col(octo(H - 5, 4), deck + 1, 32), None)
    b.put(col(octo(H - 5, 4), deck, deck + 1), "wgrey_dark")
    # four stepped (corbelled) arches on the axes
    w = 4 if g < 3 else 5
    za = deck + 9
    arch = col((np.abs(Y2) < w) & (X2 > 2), deck + 1, za) | \
        col((np.abs(Y2) < w - 2) & (X2 > 2), za, za + 2) | \
        col((np.abs(Y2) < max(1, w - 4)) & (X2 > 2), za + 2, za + 4)
    # stone frame proud of the wall
    frame = col((np.abs(Y2) < w + 2) & (X2 > H - 2) & (X2 < H + 1.5), deck, za + 6)
    b.put(frame, "wgrey")
    b.put(arch, None)
    if g >= 4:
        b.put(col((np.abs(Y2) < 2) & (X2 > H - 2) & (X2 < H + 2), za + 4, za + 7), "gold" if g >= 5 else "wgrey_dark")
    # ember channels from the arches outward across the plinth
    ch = (np.abs(Y2) < 1) & (X2 > H - 4) & (X2 < base - 2)
    b.put(col(ch, deck - 1, deck), "amber_glow")
    # glowing core: stacked octagons on an iron pedestal
    b.put(col(octo(3, 1), deck + 1, deck + 3), "iron")
    zc = deck + 3
    for hh, n in [(2, 2), (4, 2), (5, 4), (4, 2), (2, 2)]:
        b.put(col(octo(hh, 1 if hh < 3 else 2), zc, zc + n), "amber_glow")
        zc += n
    # neck and flat cup cradle
    b.put(col(octo(5, 2), ztop, 45), "wgrey")
    b.put(col(octo(6, 2), ztop, ztop + 2), "wgrey_dark")
    b.put(col(octo(9, 3), 45, 47), "cream")
    b.put(col(octo(9, 3) & ~octo(6.5, 2), 47, 50), "cream")
    b.put(col(octo(6.5, 2), 46, 47), GL)
    if g >= 2:
        b.put(col(octo(9, 3) & ~octo(6.5, 2), 49, 50), "wgrey_dark" if g < 5 else "gold")
    b.vary("wgrey", seed=22)
    # ---- animated fire-shutters: iron visor over each arch, hinge at its top -----
    sh = anim("shutter", (H + 2, 0, za + 4))
    sh.put(col((np.abs(Y2) < w + 1) & (X2 > H + 1) & (X2 < H + 3), za - 2, za + 4), "iron")
    sh.put(col((np.abs(Y2) < w) & (X2 > H + 2) & (X2 < H + 3.5), za - 1, za + 1), "iron_light")
    # ---- idle: ember ring above the core ------------------------------------
    i = Part("idle")
    i.put(col(annulus(3, 5), 27, 29), "iron")
    i.put(col(sq_at(4.5, 0, 2), 25, 31), "ember")
    return {"body": b, "idle": i, "anim": [sh]}
