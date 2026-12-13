"""1. Hunter / Avci (uncommon, focus): a converging cage.
Four thick curved iron ribs rise from the plinth corners, bow out and close in under
the cradle like a hunting trap; four lens housings look outward between them.
Idle: a lens ring turning on the axle inside the cage."""
import math

import numpy as np
from towerlib import *  # noqa: F401,F403

NAME = "Hunter / Avcı"
RARITY = "uncommon"
HALO = (10, 13, 53, 55)


def build(g):
    b = Part("body")
    A = acc(RARITY)
    GL = glow(RARITY)
    # ---- stepped plinth -------------------------------------------------
    base = [15, 17, 19, 20, 22][g - 1]
    b.put(col(octo(base, 4), 0, 3), "wgrey")
    if g >= 2:
        b.put(col(octo(base - 2, 4), 3, 5), "cream")
    top_h = base - (2 if g == 1 else 4)
    z = 3 if g == 1 else 5
    b.put(col(octo(top_h, 4), z, z + 3), "cream")
    b.put(col(octo(top_h - 3, 4), z + 3, z + 5), "wgrey")
    deck = z + 5
    if g >= 2:   # dark iron trim around the first step
        b.put(col(octo(base, 4) & ~octo(base - 1, 4), 2, 3), "iron")
    if g >= 5:   # gold inlay band on the plinth
        b.put(col(octo(top_h, 4) & ~octo(top_h - 1, 4), z + 1, z + 2), "gold")
    # ---- axle --------------------------------------------------------------
    b.put(col(disc(3.6), deck, 46), "iron")
    b.put(col(disc(4.6), deck, deck + 3), "iron_light")
    # clear axle shell around the idle ring
    # ---- ribs: square section on the diagonal, bowing out then closing in -----
    th = [2.5, 2.5, 2.5, 3.0, 3.0][g - 1]
    r0 = [10.5, 11.5, 12.5, 13.5, 14.5][g - 1]     # foot (diagonal coordinate)
    bulge = [1.0, 2.0, 2.0, 2.0, 2.0][g - 1]
    z0, z1 = deck + 1, 51
    kz = [z0, deck + 5, 22, 32, 41, 46, 51]
    kp = [r0, r0, r0 + bulge, r0 + bulge - 1, 10.5, 8.5, 8.5]

    def rib_p(zc):
        raw = float(np.interp(zc, kz, kp))
        return r0 + round((raw - r0) / 2) * 2      # chunky 2-voxel steps

    def rib(zc, t=0):
        m = np.zeros((N, N), bool)
        for p in {rib_p(zc), rib_p(zc - 1)}:        # bridge steps so faces always touch
            m |= (np.abs(X2 - p) < th) & (np.abs(Y2 - p) < th)
        return m
    # each rib is its own animated piece, hinged at its foot (claws open/close)
    rb = anim("rib", (r0, r0, z0))
    ribs = layers(z0, z1, rib)
    rb.put(ribs, "iron")
    if g >= 2:   # lighter iron cuffs on the bow of each rib
        rb.put(layers(24, 27, lambda zc, t: _grow(rib(zc))), "iron_light")
        if g >= 5:
            rb.put(layers(25, 26, lambda zc, t: _grow(rib(zc))), "gold")
    # rib tips (the closing fingers): uncommon green
    rb.paint(ribs & col(np.ones((N, N), bool), 45, 51), A)
    if g >= 4:
        rb.paint(ribs & col(np.ones((N, N), bool), 49, 51), GL)
    # rib feet: chunky claw pads on the deck
    foot = sq_at(r0 + 0.5, r0 + 0.5, th + 1.5)
    b.put(col(foot, deck - 2, deck + 1), "iron_light" if g < 5 else "gold_dark")
    # ---- collar and cradle -------------------------------------------------
    b.put(col(octo(7, 3), 44, 47), "iron")
    b.put(col(octo(8, 3), 47, 49), "cream")
    b.put(col(octo(8, 3) & ~octo(5, 2), 49, 52), "cream")
    b.put(col(octo(5, 2), 49, 50), GL)                      # glowing cup floor
    if g >= 2:
        b.put(col(octo(8, 3) & ~octo(7, 3), 51, 52), "iron" if g < 5 else "gold")
    # ---- four outward lens housings between the ribs (on the axes) ----------
    lr = [9, 10, 11, 12, 13][g - 1]
    lz = deck + 1
    hous = (np.abs(Y2) < 3) & (X2 > lr - 4) & (X2 < lr + 1)
    b.put(col(hous, lz, lz + 6), "iron")
    lens = (np.abs(Y2) < 2) & (X2 > lr) & (X2 < lr + 2)
    b.put(col(lens, lz + 1, lz + 5), A)
    b.put(col((np.abs(Y2) < 1) & (X2 > lr) & (X2 < lr + 2), lz + 2, lz + 4), GL)
    if g >= 3:   # hood over each lens
        b.put(col((np.abs(Y2) < 3.5) & (X2 > lr - 4) & (X2 < lr + 2), lz + 6, lz + 7), "wgrey")
    b.vary("cream", seed=11)
    b.vary("wgrey", seed=12)
    # ---- idle: lens ring around the axle at z 25..31 ------------------------
    i = Part("idle")
    i.put(col(annulus(4.2, 6.6), 26, 30), "iron_light")
    pad = (np.abs(Y2) < 2.5) & (X2 > 5) & (X2 < 8)
    i.put(col(pad, 25, 31), "iron")
    i.put(col((np.abs(Y2) < 1.5) & (X2 > 7) & (X2 < 9), 26, 30), GL)
    return {"body": b, "idle": i, "anim": [rb]}


def _grow(m):
    o = m.copy()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        o |= at(m, dx, dy)
    return o
