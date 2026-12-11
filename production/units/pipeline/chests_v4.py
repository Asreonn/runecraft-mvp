#!/usr/bin/env python3
"""Chest set v4 (Claude design, 2026-12-09). User: "make several chest types, different chest visuals, 3D, render them and
put them in the shop — tower, rune, artifact, 3 variants each, 9 in total". Same voxel language and export path as
chests_v1/v3 (base + lid + full GLBs, hinge in chests_meta.json); the size steps read at a glance (small < large < mega:
more height, more trim, more light), the family reads by material:

  tower_s/l/m     dark stone + bronze strongbox → crenellated lid + keep → miniature fortress with blue-roofed turrets
  rune_s/l/m      walnut + iron coffer with a carved cyan rune → slate chest, magic seams, floating rune cube →
                  marble-and-slate ark with corner crystals and a big floating rune crystal
  artifact_s/l/m  marble box with a gold hexagon → columned reliquary → domed gold shrine with a light orb

    python3 production/units/pipeline/chests_v4.py [ids…]      # → production/exports/chests_v2 + assets/props/chests
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import chests_v1 as V1  # noqa: E402

B = V1._set_box


def _vol(X, Y, Z):
    return np.zeros((X, Y, Z), np.uint8), np.zeros((X, Y, Z), np.uint8)


def _hex_front(v, g, cx, z0, c_ring, c_core, c_light=None, grp=0, big=False):
    """Hexagon emblem on the front face (y = 0) centred on x = cx..cx+1."""
    rows = ((cx - 1, cx + 2), (cx - 2, cx + 3), (cx - 3, cx + 4), (cx - 3, cx + 4), (cx - 2, cx + 3), (cx - 1, cx + 2))
    if big:
        rows = ((cx - 2, cx + 3), (cx - 3, cx + 4), (cx - 4, cx + 5), (cx - 4, cx + 5), (cx - 4, cx + 5), (cx - 3, cx + 4), (cx - 2, cx + 3))
    for i, (a, b) in enumerate(rows):
        B(v, g, a, b, 0, 0, z0 + i, z0 + i, c_ring, grp)
    k = len(rows)
    B(v, g, cx - 1, cx + 2, 0, 0, z0 + 1, z0 + k - 2, c_core, grp)
    if c_light:
        B(v, g, cx, cx + 1, 0, 0, z0 + k // 2 - 1, z0 + k // 2, c_light, grp)


# ------------------------------------------------------------------ one parametric chest (user 9 Dec 2026: "each
# chest is fine on its own but they do not feel like upgrades of each other") — every family keeps ONE silhouette and
# ONE palette across its three tiers; a tier only adds size and ornament (s: plain; l: corner caps, framed emblem,
# lid trim, small lid ornament; m: gold bands and plinth, glowing emblem with a light core, corner gems, a crown).

FAM = {
    "tower": {"body": "stone_dark", "band": "bronze", "corner": "stone", "emblem": "teal", "lid": "stone_dark", "trim": "stone", "lid_shape": "battlement"},
    "rune": {"body": "wood", "band": "iron", "corner": "iron", "emblem": "magic", "lid": "wood", "trim": "slate", "lid_shape": "arch"},
    "artifact": {"body": "purple", "band": "bronze", "corner": "marble", "emblem": "gold", "lid": "purple", "trim": "marble", "lid_shape": "dome"},
}
TIER = {"s": {"X": 18, "Y": 12, "body": 7, "lid": 3}, "l": {"X": 22, "Y": 15, "body": 9, "lid": 4},
        "m": {"X": 26, "Y": 18, "body": 11, "lid": 5}}


def build(fam: str, tier: str):
    f = FAM[fam]
    t = TIER[tier]
    X, Y, bh, lh = t["X"], t["Y"], t["body"], t["lid"]
    crown = {"s": 1, "l": 3, "m": 8}[tier]
    Z = 1 + bh + lh + crown + 2
    v, g = _vol(X, Y, Z)
    gold = tier == "m"
    band = "gold" if gold else f["band"]
    z0 = 1                                                  # plinth row
    B(v, g, 0, X - 1, 0, Y - 1, 0, 0, "gold" if gold else f["band"], 0)
    B(v, g, 1, X - 2, 1, Y - 2, z0, z0 + bh - 1, f["body"], 0)
    B(v, g, 3, X - 4, 3, Y - 4, z0 + 2, z0 + bh - 1, None, 0)          # hollow
    B(v, g, 4, X - 5, 4, Y - 5, z0 + 2, z0 + 3, f["emblem"], 0)        # the glow inside
    # vertical bands (2 on s, 2 thicker on l/m) across front, top of body and back
    bx = (3, X - 4) if tier == "s" else (3, 4, X - 5, X - 4)
    for x in bx:
        B(v, g, x, x, 0, Y - 1, z0, z0 + bh - 1, band, 0)
    B(v, g, 1, X - 2, 0, 0, z0 + bh - 1, z0 + bh - 1, band, 0)         # top rim band
    if tier != "s":                                         # corner caps
        for cx in (0, X - 2):
            for cy in (0, Y - 2):
                B(v, g, cx, cx + 1, cy, cy + 1, z0, z0 + bh - 1, f["corner"], 0)
                if gold:
                    B(v, g, cx, cx + 1, cy, cy + 1, z0 + bh - 1, z0 + bh - 1, "gold", 0)
    # front emblem: s 2x2, l framed 4x4, m framed 6x6 with a light core
    cx = X // 2 - 1
    ez = z0 + 1
    if tier == "s":
        B(v, g, cx, cx + 1, 0, 0, ez + 1, ez + 2, f["emblem"], 0)
    else:
        r = 2 if tier == "l" else 3
        B(v, g, cx - r + 1, cx + r, 0, 0, ez, ez + 2 * r - 1, "gold" if gold else f["trim"], 0)
        B(v, g, cx - r + 2, cx + r - 1, 0, 0, ez + 1, ez + 2 * r - 2, f["emblem"], 0)
        if gold:
            B(v, g, cx, cx + 1, 0, 0, ez + r - 1, ez + r, "light", 0)
    # lid (group 1) — the family's shape, same at every tier
    h = z0 + bh
    lz = h
    B(v, g, 1, X - 2, 1, Y - 2, lz, lz + lh - 1, f["lid"], 1)
    B(v, g, 3, X - 4, 3, Y - 4, lz, lz, None, 1)
    for x in bx:
        B(v, g, x, x, 0, Y - 1, lz, lz + lh - 1, band, 1)
    if f["lid_shape"] == "arch":                            # stepped barrel top
        B(v, g, 2, X - 3, 2, Y - 3, lz + lh, lz + lh, f["lid"], 1)
        B(v, g, 3, X - 4, 4, Y - 5, lz + lh + 1, lz + lh + 1, f["lid"], 1)
        for x in bx:
            B(v, g, x, x, 2, Y - 3, lz + lh, lz + lh + 1, band, 1)
    elif f["lid_shape"] == "dome":
        B(v, g, 2, X - 3, 2, Y - 3, lz + lh, lz + lh, f["lid"], 1)
        B(v, g, 4, X - 5, 4, Y - 5, lz + lh + 1, lz + lh + 1, f["lid"], 1)
    else:                                                   # battlement rim
        step = 3
        for mx in range(1, X - 2, step):
            B(v, g, mx, mx + 1, 1, 2, lz + lh, lz + lh + 1, f["trim"], 1)
            B(v, g, mx, mx + 1, Y - 3, Y - 2, lz + lh, lz + lh + 1, f["trim"], 1)
    top = lz + lh + (2 if f["lid_shape"] != "battlement" else 1)
    if tier != "s":                                         # lid trim line in the accent colour
        B(v, g, 1, X - 2, 0, 0, lz, lz, "gold" if gold else f["trim"], 1)
    mx0, my0 = X // 2 - 1, Y // 2 - 1
    if tier == "s":                                         # a small knob
        B(v, g, mx0, mx0 + 1, my0, my0 + 1, top, top, f["band"], 1)
    elif tier == "l":                                       # a small ornament
        B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top, top, f["trim"], 1)
        B(v, g, mx0, mx0 + 1, my0, my0 + 1, top + 1, top + 2, f["emblem"], 1)
    else:                                                   # the crown
        B(v, g, mx0 - 2, mx0 + 3, my0 - 2, my0 + 3, top, top, "gold", 1)
        if fam == "tower":
            B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top + 1, top + 4, "stone", 1)
            B(v, g, mx0 - 2, mx0 + 3, my0 - 2, my0 + 3, top + 5, top + 5, "blue", 1)
            B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top + 6, top + 6, "blue", 1)
            B(v, g, mx0, mx0 + 1, my0, my0 + 1, top + 7, top + 7, "gold", 1)
            B(v, g, mx0, mx0 + 1, my0 - 1, my0 - 1, top + 2, top + 3, "teal", 1)
        elif fam == "rune":
            B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top + 1, top + 1, "slate", 1)
            B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top + 3, top + 6, "magic", 1)
            B(v, g, mx0, mx0 + 1, my0, my0 + 1, top + 7, top + 7, "magic", 1)
            B(v, g, mx0, mx0 + 1, my0 - 1, my0 - 1, top + 4, top + 5, "light", 1)
        else:
            B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top + 1, top + 2, "gold", 1)
            B(v, g, mx0 - 1, mx0 + 2, my0 - 1, my0 + 2, top + 3, top + 6, "light", 1)
            B(v, g, mx0, mx0 + 1, my0, my0 + 1, top + 7, top + 7, "light", 1)
        for gx in (1, X - 3):                               # corner gems on the lid
            for gy in (1, Y - 3):
                B(v, g, gx, gx + 1, gy, gy + 1, lz + lh, lz + lh, f["emblem"], 1)
    return v, g, h


NEW = {f"{fam}_{tier}": (lambda fam=fam, tier=tier: build(fam, tier)) for fam in FAM for tier in TIER}


def main():
    dst = V1.PROJECT / "assets/props/chests"
    old_meta = json.loads((dst / "chests_meta.json").read_text())
    old_rec = json.loads((dst / "chests.receipt.json").read_text())
    V1.CHESTS.clear()
    pick = [a for a in sys.argv[1:] if a in NEW] or list(NEW)
    V1.CHESTS.update({k: NEW[k] for k in pick})
    V1.main()
    meta = json.loads((dst / "chests_meta.json").read_text())
    rec = json.loads((dst / "chests.receipt.json").read_text())
    old_meta["chests"].update(meta["chests"])
    old_rec["models"].update(rec["models"])
    old_rec["generator_v4"] = "production/units/pipeline/chests_v4.py (tower/rune/artifact × small/large/mega)"
    (dst / "chests_meta.json").write_text(json.dumps(old_meta, indent=2) + "\n")
    (dst / "chests.receipt.json").write_text(json.dumps(old_rec, indent=2) + "\n")


if __name__ == "__main__":
    main()
