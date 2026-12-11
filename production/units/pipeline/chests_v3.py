#!/usr/bin/env python3
"""Chest variants v3 (Claude design, 2026-11-29). User: "create more chest variants, 3D-render them, for different
packs, rewards, etc."

Adds six chests to the three existing ones (chests_v1.py: supply = rare pack, merchant = epic pack, sealed =
legendary pack). Same voxel language and export path; the existing three re-export unchanged.
  satchel   common pack      small hide satchel-chest, cloth strap, bronze buckle
  crate     uncommon pack    nailed plank crate, iron corner nails, green cloth tag
  tower     tower packs      dark-stone + bronze strongbox, crenellated (castle) lid, teal window slit
  relic     artifacts        marble + gold reliquary, gold hexagon emblem, purple velvet, small gold dome
  warchest  boss loot        red-lacquered iron war chest, iron bands, skull-white clasp, gold trim
  mystery   gambles          magic-purple coffer, slate frame, glowing rune seal and magic light seams

    python3 production/units/pipeline/chests_v3.py      # → production/exports/chests_v2 + assets/props/chests
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import chests_v1 as V1  # noqa: E402

B = V1._set_box


def _vol(X, Y, Z):
    return np.zeros((X, Y, Z), np.uint8), np.zeros((X, Y, Z), np.uint8)


def build_satchel():
    X, Y, Z = 18, 12, 13
    v, g = _vol(X, Y, Z)
    h = 8
    B(v, g, 1, 16, 1, 10, 0, 7, "hide", 0)
    B(v, g, 3, 14, 3, 8, 4, 7, None, 0)
    B(v, g, 4, 13, 4, 7, 4, 5, "cloth", 0)
    B(v, g, 1, 16, 1, 10, 0, 0, "wood", 0)                 # stitched sole
    for sx in (5, 12):                                      # carry straps down the front
        B(v, g, sx, sx, 0, 11, 1, 7, "cloth", 0)
    B(v, g, 8, 9, 0, 0, 3, 5, "bronze", 0)                 # buckle
    # rounded hide lid (flap)
    B(v, g, 1, 16, 1, 10, 8, 10, "hide", 1)
    B(v, g, 2, 15, 2, 9, 11, 12, "hide", 1)
    B(v, g, 3, 14, 3, 8, 8, 9, None, 1)
    for sx in (5, 12):
        B(v, g, sx, sx, 0, 11, 8, 11, "cloth", 1)
        B(v, g, sx, sx, 1, 10, 12, 12, "cloth", 1)
    B(v, g, 7, 10, 0, 0, 6, 9, "hide", 1)                  # flap tongue
    B(v, g, 8, 9, 0, 0, 7, 8, "bronze", 1)
    return v, g, h


def build_crate():
    X, Y, Z = 22, 16, 15
    v, g = _vol(X, Y, Z)
    h = 11
    B(v, g, 1, 20, 1, 14, 0, 10, "wood", 0)
    B(v, g, 3, 18, 3, 12, 3, 10, None, 0)
    B(v, g, 4, 17, 4, 11, 3, 4, "cloth", 0)
    for z in (3, 7):                                        # plank seams
        B(v, g, 1, 20, 0, 0, z, z, "stone_dark", 0)
        B(v, g, 21, 21, 1, 14, z, z, "stone_dark", 0)
    for cx0, cx1 in ((0, 1), (20, 21)):                     # corner posts
        for cy0, cy1 in ((0, 1), (14, 15)):
            B(v, g, cx0, cx1, cy0, cy1, 0, 10, "wood", 0)
            B(v, g, cx0, cx1, cy0, cy1, 1, 1, "iron", 0)
            B(v, g, cx0, cx1, cy0, cy1, 9, 9, "iron", 0)
    B(v, g, 14, 18, 0, 0, 5, 8, "green", 0)                # green cloth tag
    B(v, g, 15, 15, 0, 0, 6, 6, "light", 0)
    # flat plank lid
    B(v, g, 0, 21, 0, 15, 11, 12, "wood", 1)
    B(v, g, 1, 20, 1, 14, 13, 13, "wood", 1)
    B(v, g, 3, 18, 3, 12, 11, 11, None, 1)
    for x in (6, 15):
        B(v, g, x, x, 0, 15, 11, 13, "stone_dark", 1)
    B(v, g, 1, 20, 7, 8, 14, 14, "iron", 1)                # cross batten
    return v, g, h


def build_tower():
    X, Y, Z = 24, 18, 19
    v, g = _vol(X, Y, Z)
    h = 11
    B(v, g, 1, 22, 1, 16, 0, 1, "bronze", 0)
    B(v, g, 1, 22, 1, 16, 2, 10, "stone_dark", 0)
    B(v, g, 3, 20, 3, 14, 4, 10, None, 0)
    B(v, g, 4, 19, 4, 13, 4, 6, "slate", 0)
    B(v, g, 7, 16, 6, 11, 7, 8, "teal", 0)                 # stored tower cores
    for cx0, cx1 in ((0, 2), (21, 23)):                     # buttress corners
        for cy0, cy1 in ((0, 2), (15, 17)):
            B(v, g, cx0, cx1, cy0, cy1, 0, 10, "stone", 0)
    B(v, g, 1, 22, 0, 0, 9, 10, "bronze", 0)
    B(v, g, 10, 13, 0, 0, 3, 7, "slate", 0)                # front gate
    B(v, g, 11, 12, 0, 0, 4, 6, "teal", 0)                 # window slit glow
    # crenellated lid: slab + merlons
    B(v, g, 1, 22, 1, 16, 11, 13, "stone_dark", 1)
    B(v, g, 3, 20, 3, 14, 11, 11, None, 1)
    B(v, g, 1, 22, 1, 16, 13, 13, "bronze", 1)
    for mx in range(1, 23, 4):
        B(v, g, mx, mx + 1, 1, 2, 14, 16, "stone", 1)
        B(v, g, mx, mx + 1, 15, 16, 14, 16, "stone", 1)
    for my in range(5, 13, 4):
        B(v, g, 1, 2, my, my + 1, 14, 16, "stone", 1)
        B(v, g, 21, 22, my, my + 1, 14, 16, "stone", 1)
    B(v, g, 9, 14, 6, 11, 14, 17, "stone", 1)              # little keep on top
    B(v, g, 10, 13, 7, 10, 18, 18, "bronze", 1)
    B(v, g, 11, 12, 6, 6, 15, 16, "teal", 1)
    return v, g, h


def build_relic():
    X, Y, Z = 22, 16, 20
    v, g = _vol(X, Y, Z)
    h = 10
    B(v, g, 0, 21, 0, 15, 0, 1, "gold", 0)                 # gold plinth
    B(v, g, 1, 20, 1, 14, 2, 9, "marble", 0)
    B(v, g, 3, 18, 3, 12, 4, 9, None, 0)
    B(v, g, 4, 17, 4, 11, 4, 6, "purple", 0)               # velvet bed
    B(v, g, 9, 12, 6, 9, 7, 8, "gold", 0)
    for cx0, cx1 in ((1, 2), (19, 20)):                     # gold columns
        for cy0, cy1 in ((1, 2), (13, 14)):
            B(v, g, cx0, cx1, cy0, cy1, 2, 9, "gold", 0)
    # front hexagon emblem (gold ring, purple core)
    for z, (a, b) in zip(range(3, 9), ((9, 12), (8, 13), (7, 14), (7, 14), (8, 13), (9, 12))):
        B(v, g, a, b, 0, 0, z, z, "gold", 0)
    B(v, g, 9, 12, 0, 0, 5, 6, "purple", 0)
    B(v, g, 10, 11, 0, 0, 5, 6, "light", 0)
    # stepped lid + small gold dome
    B(v, g, 1, 20, 1, 14, 10, 11, "marble", 1)
    B(v, g, 3, 18, 3, 12, 10, 10, None, 1)
    B(v, g, 0, 21, 0, 15, 11, 11, "gold", 1)
    B(v, g, 3, 18, 3, 12, 12, 13, "marble", 1)
    B(v, g, 6, 15, 5, 10, 14, 15, "gold", 1)
    B(v, g, 8, 13, 6, 9, 16, 17, "gold", 1)
    B(v, g, 10, 11, 7, 8, 18, 19, "light", 1)
    return v, g, h


def build_warchest():
    X, Y, Z = 26, 18, 17
    v, g = _vol(X, Y, Z)
    h = 10
    B(v, g, 1, 24, 1, 16, 0, 1, "iron", 0)
    B(v, g, 1, 24, 1, 16, 2, 9, "red", 0)
    B(v, g, 3, 22, 3, 14, 4, 9, None, 0)
    B(v, g, 4, 21, 4, 13, 4, 6, "gold", 0)                 # plunder
    B(v, g, 6, 10, 6, 10, 7, 7, "ember", 0)
    for sx in (3, 4, 21, 22):                               # heavy iron bands
        B(v, g, sx, sx, 0, 17, 1, 9, "iron", 0)
    B(v, g, 1, 24, 0, 0, 2, 2, "gold", 0)                  # gold trim line
    B(v, g, 1, 24, 0, 0, 9, 9, "iron", 0)
    for cx0, cx1 in ((0, 1), (24, 25)):                     # spiked corners
        for cy0, cy1 in ((0, 1), (16, 17)):
            B(v, g, cx0, cx1, cy0, cy1, 0, 10, "iron", 0)
    # skull clasp (marble skull on iron plate)
    B(v, g, 10, 15, 0, 0, 3, 9, "iron", 0)
    B(v, g, 11, 14, 0, 0, 5, 8, "marble", 0)
    B(v, g, 11, 11, 0, 0, 6, 6, "stone_dark", 0)
    B(v, g, 14, 14, 0, 0, 6, 6, "stone_dark", 0)
    B(v, g, 12, 13, 0, 0, 4, 4, "marble", 0)
    # arched lid
    B(v, g, 1, 24, 1, 16, 10, 12, "red", 1)
    B(v, g, 3, 22, 3, 14, 10, 10, None, 1)
    B(v, g, 2, 23, 3, 14, 13, 14, "red", 1)
    B(v, g, 4, 21, 5, 12, 15, 15, "red", 1)
    for sx in (3, 4, 21, 22):
        B(v, g, sx, sx, 0, 17, 10, 12, "iron", 1)
        B(v, g, sx, sx, 2, 15, 13, 15, "iron", 1)
    B(v, g, 1, 24, 0, 0, 12, 12, "gold", 1)
    B(v, g, 11, 14, 0, 0, 10, 12, "iron", 1)
    return v, g, h


def build_mystery():
    X, Y, Z = 22, 16, 18
    v, g = _vol(X, Y, Z)
    h = 10
    B(v, g, 1, 20, 1, 14, 0, 1, "slate", 0)
    B(v, g, 1, 20, 1, 14, 2, 9, "purple", 0)
    B(v, g, 3, 18, 3, 12, 4, 9, None, 0)
    B(v, g, 4, 17, 4, 11, 4, 5, "magic", 0)                # swirling interior
    B(v, g, 7, 14, 6, 9, 6, 7, "light", 0)
    for cx0, cx1 in ((0, 2), (19, 21)):                     # slate frame
        for cy0, cy1 in ((0, 2), (13, 15)):
            B(v, g, cx0, cx1, cy0, cy1, 0, 9, "slate", 0)
    B(v, g, 1, 20, 0, 0, 5, 5, "magic", 0)                 # glowing seam
    # rune seal: magic ring with a light core on the front
    for z, (a, b) in zip(range(3, 9), ((9, 12), (8, 13), (8, 13), (8, 13), (8, 13), (9, 12))):
        B(v, g, a, b, 0, 0, z, z, "slate", 0)
    B(v, g, 9, 12, 0, 0, 4, 7, "magic", 0)
    B(v, g, 10, 11, 0, 0, 5, 6, "light", 0)
    # pyramid lid with a floating light gem
    B(v, g, 1, 20, 1, 14, 10, 11, "purple", 1)
    B(v, g, 3, 18, 3, 12, 10, 10, None, 1)
    B(v, g, 0, 21, 0, 15, 11, 11, "slate", 1)
    B(v, g, 3, 18, 3, 12, 12, 12, "purple", 1)
    B(v, g, 5, 16, 5, 10, 13, 13, "purple", 1)
    B(v, g, 1, 20, 7, 7, 12, 12, "magic", 1)
    B(v, g, 9, 12, 6, 9, 14, 14, "slate", 1)
    B(v, g, 10, 11, 7, 8, 16, 17, "magic", 1)
    return v, g, h


NEW = {"satchel": build_satchel, "crate": build_crate, "tower": build_tower, "relic": build_relic,
       "warchest": build_warchest, "mystery": build_mystery}


def main():
    """Build only the new chests (vox_io refuses to overwrite the existing exports), then merge chests_meta.json and
    chests.receipt.json with the entries that were already there."""
    import json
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
    old_rec["generator_v3"] = "production/units/pipeline/chests_v3.py (satchel, crate, tower, relic, warchest, mystery)"
    (dst / "chests_meta.json").write_text(json.dumps(old_meta, indent=2) + "\n")
    (dst / "chests.receipt.json").write_text(json.dumps(old_rec, indent=2) + "\n")


if __name__ == "__main__":
    main()
