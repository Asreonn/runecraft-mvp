#!/usr/bin/env python3
"""RuneCraft enemies v2: one chunky voxel model per kind, readable silhouettes, vivid colours, little detail.

  python3 production/units/pipeline/enemies_v2.py

Writes production/units/generated_v2/enemy_*.vox, exports GLBs (+ receipts) to production/exports/claude_units_v2/r<N>/
and copies them to assets/units/ (the runtime path). +X is forward, Z up, 0.04 unit/voxel (game scales them).
Sizes stay close to v1 so gameplay scale, bars and selection are unchanged; mage/shielded/support stop being
tinted copies of the grunt and get their own body (hat + staff, tower shield, totem).
"""
from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np

UNITS = Path(__file__).resolve().parents[1]
PROJECT = UNITS.parents[1]
sys.path.insert(0, str(PROJECT / "production" / "tileset" / "pipeline"))
from voxcore.vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

OUT = UNITS / "generated_v2"
GLB = PROJECT / "production" / "exports" / "claude_units_v2"
RUNTIME = PROJECT / "assets" / "units"

PAL = {
    1: "#FFFFFF", 2: "#1E1A26", 3: "#F2E6C9", 4: "#F2C14E", 5: "#8A5A32", 6: "#FF8A3D",   # eye, pupil, bone, gold, wood, ember
    10: "#E5484D", 11: "#F57A7C", 12: "#A3263A",                                          # grunt red
    13: "#F5922B", 14: "#FFB75E", 15: "#C25E14", 16: "#FFF3DD",                           # runner orange + tail tip
    17: "#7DA45A", 18: "#5A7A3E", 19: "#6C7A99", 20: "#9BA9C7", 21: "#46506A",            # brute skin / armour
    22: "#8B4FD8", 23: "#AE7DF2", 24: "#5B2C9E", 25: "#C8263F", 26: "#FFE45C",            # champion violet, cape, eye
    27: "#6E3FC4", 28: "#9468E6", 29: "#3A2370", 30: "#5FE3FF", 31: "#2A1D3A",            # mage robe, hat, crystal, face
    32: "#3D7FD6", 33: "#6FA8F0", 34: "#275A9E", 35: "#D3D9E6", 36: "#8D96AB",            # shield knight
    37: "#2FB59A", 38: "#66D8BD", 39: "#1E7F6B", 40: "#8CFF6B",                           # support teal, leaf glow
}


def palette():
    pal = [(75, 75, 75, 255)] * 255
    for k, h in PAL.items():
        h = h.lstrip("#")
        pal[k - 1] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
    return pal


def vol(x, y, z):
    return np.zeros((x, y, z), np.uint8)


def box(v, x0, x1, y0, y1, z0, z1, s):
    v[max(x0, 0):x1, max(y0, 0):y1, max(z0, 0):z1] = s


def rbox(v, x0, x1, y0, y1, z0, z1, s):
    """Box with its 12 edges chamfered by one voxel: soft, still blocky."""
    xs, ys, zs = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1), np.arange(z0, z1), indexing="ij")
    edge = ((xs == x0) | (xs == x1 - 1)).astype(int) + ((ys == y0) | (ys == y1 - 1)).astype(int) + ((zs == z0) | (zs == z1 - 1)).astype(int)
    keep = edge < 2
    v[xs[keep], ys[keep], zs[keep]] = s


def shade(v, body, top, bottom=None):
    occ = v > 0
    above = np.zeros_like(occ); above[:, :, :-1] = occ[:, :, 1:]
    below = np.zeros_like(occ); below[:, :, 1:] = occ[:, :, :-1]
    is_body = v == body
    v[is_body & ~above] = top
    if bottom:
        v[is_body & ~below] = bottom
    return v


def eyes(v, x, ys, z, size=3, white=1, pupil=2):
    """Front-facing eyes on the +X face: white square with a pupil in its lower-front corner."""
    for y in ys:
        box(v, x, x + 1, y, y + size, z, z + size, white)
        box(v, x, x + 1, y + size - 2 if size > 2 else y, y + size - 1 if size > 2 else y + 1, z, z + max(1, size - 1), pupil)


def grunt():
    """Asker: a red horned blob with stubby feet — the baseline every other kind reads against."""
    v = vol(18, 17, 23)
    rbox(v, 1, 17, 1, 15, 3, 17, 10)
    box(v, 3, 15, 3, 13, 17, 18, 10)
    for y, o in ((2, -1), (12, 1)):                              # horns, curling outward
        box(v, 7, 10, y, y + 2, 17, 20, 3)
        box(v, 8, 10, y + o, y + 2 + o, 20, 23, 3)
    box(v, 9, 13, 15, 17, 6, 10, 12)                             # arm + club
    box(v, 12, 14, 15, 17, 9, 17, 5)
    for fy in (3, 10):                                           # feet
        rbox(v, 4, 9, fy, fy + 3, 0, 4, 12); rbox(v, 10, 15, fy, fy + 3, 0, 4, 12)
    eyes(v, 17, (4, 9), 10)
    box(v, 17, 18, 5, 11, 6, 7, 12)                              # mouth
    box(v, 17, 18, 6, 7, 5, 6, 3); box(v, 17, 18, 9, 10, 5, 6, 3)  # teeth
    shade(v, 10, 11, 12)
    return v


def runner():
    """Koşucu: a lean orange fox-lizard leaning forward, long ears and a white-tipped tail."""
    v = vol(19, 10, 15)
    rbox(v, 3, 14, 2, 8, 4, 10, 13)
    rbox(v, 11, 18, 2, 8, 6, 13, 13)                             # head
    box(v, 12, 14, 2, 3, 13, 15, 15); box(v, 12, 14, 7, 8, 13, 15, 15)  # ears
    for fx in (4, 11):
        box(v, fx, fx + 2, 2, 4, 0, 5, 15); box(v, fx, fx + 2, 6, 8, 0, 5, 15)
    box(v, 0, 4, 4, 6, 8, 11, 13); box(v, 0, 2, 4, 6, 10, 13, 16)  # tail
    eyes(v, 18, (2, 6), 9, size=2)
    box(v, 18, 19, 4, 6, 7, 8, 2)                                # nose
    shade(v, 13, 14, 15)
    return v


def brute():
    """İri birlik: an olive ogre in slate plate — big shoulders, fists at the sides, ember eyes in the helm."""
    v = vol(26, 24, 27)
    rbox(v, 4, 22, 4, 20, 5, 21, 19)                             # armoured torso
    box(v, 5, 21, 5, 19, 3, 5, 21)
    for y0 in (1, 18):                                           # pauldrons
        rbox(v, 6, 20, y0, y0 + 5, 15, 22, 20)
        rbox(v, 9, 16, y0, y0 + 5, 6, 12, 17)                    # fists
    rbox(v, 13, 23, 7, 17, 17, 26, 17)                           # ogre head
    box(v, 14, 22, 6, 18, 24, 26, 21)                            # iron cap
    box(v, 23, 24, 8, 11, 20, 22, 6); box(v, 23, 24, 13, 16, 20, 22, 6)  # ember eyes
    box(v, 23, 24, 8, 16, 18, 19, 18)                            # brow shadow line
    box(v, 23, 24, 9, 10, 15, 18, 3); box(v, 23, 24, 14, 15, 15, 18, 3)  # tusks
    box(v, 22, 23, 7, 17, 8, 15, 20)                             # chest plate
    for fy in (6, 13):
        rbox(v, 7, 13, fy, fy + 5, 0, 5, 18); rbox(v, 14, 20, fy, fy + 5, 0, 5, 18)
    shade(v, 19, 20, 21)
    shade(v, 17, 17, 18)
    return v


def champion():
    """Şampiyon: a violet horned king — gold crown, bone horns out to the sides, red cape behind."""
    v = vol(32, 32, 37)
    rbox(v, 4, 29, 4, 28, 5, 29, 22)
    box(v, 1, 4, 6, 26, 6, 28, 25)                               # cape
    box(v, 5, 28, 5, 27, 13, 15, 4)                              # gold belt
    for x in range(8, 26, 5):                                    # crown
        box(v, x, x + 3, 9, 23, 29, 34, 4)
    box(v, 7, 27, 8, 24, 29, 31, 4)
    for y0, y1 in ((0, 4), (28, 32)):                            # horns
        box(v, 12, 18, y0, y1, 21, 26, 3)
        box(v, 13, 17, y0 if y0 == 0 else y1 - 3, y0 + 3 if y0 == 0 else y1, 26, 33, 3)
        box(v, 14, 16, y0 if y0 == 0 else y1 - 2, y0 + 2 if y0 == 0 else y1, 33, 37, 3)
    eyes(v, 29, (9, 19), 18, size=4, white=26)
    box(v, 29, 30, 11, 21, 10, 12, 2)                            # mouth
    for fy in (7, 18):
        rbox(v, 8, 15, fy, fy + 7, 0, 5, 24); rbox(v, 18, 25, fy, fy + 7, 0, 5, 24)
    shade(v, 22, 23, 24)
    return v


def mage():
    """Büyücü: a violet robe under a tall pointed hat, glowing eyes in the shade, staff with a cyan crystal."""
    v = vol(19, 18, 28)
    rbox(v, 2, 15, 2, 15, 0, 6, 27)                              # robe hem
    rbox(v, 3, 14, 3, 14, 6, 12, 27)
    rbox(v, 4, 13, 4, 13, 12, 17, 31)                            # hooded face
    rbox(v, 2, 15, 2, 15, 16, 18, 29)                            # hat brim
    for i, (a, z0) in enumerate(((4, 18), (5, 21), (6, 23), (7, 25))):
        box(v, a - (1 if i == 3 else 0), 17 - a - (1 if i == 3 else 0), a, 17 - a, z0, z0 + (3 if i == 0 else 2), 29)
    box(v, 4, 7, 7, 10, 27, 28, 29)                              # bent tip
    box(v, 13, 14, 6, 8, 13, 15, 30); box(v, 13, 14, 9, 11, 13, 15, 30)  # glowing eyes
    box(v, 15, 17, 15, 17, 0, 22, 5)                             # staff
    rbox(v, 14, 18, 14, 18, 21, 25, 30)                          # crystal
    shade(v, 27, 28)
    return v


def knight():
    """Kalkanlı: a blue knight behind a tall steel tower shield with a gold boss; plumed helm above it."""
    v = vol(21, 18, 22)
    rbox(v, 2, 16, 2, 16, 3, 16, 32)
    rbox(v, 4, 15, 4, 14, 15, 21, 34)                            # helm
    box(v, 15, 16, 6, 12, 17, 18, 2)                             # visor
    box(v, 6, 11, 8, 10, 21, 22, 25)                             # plume
    rbox(v, 17, 20, 1, 17, 1, 16, 35)                            # tower shield
    box(v, 20, 21, 7, 11, 6, 11, 4)                              # gold boss
    box(v, 20, 21, 8, 10, 2, 15, 36)                             # shield ridge
    for fy in (4, 10):
        rbox(v, 5, 10, fy, fy + 4, 0, 4, 34); rbox(v, 11, 16, fy, fy + 4, 0, 4, 34)
    shade(v, 32, 33, 34)
    shade(v, 35, 35, 36)
    return v


def shaman():
    """Destek: a teal shaman carrying a totem staff with a leaf-green glow and a small gold pennant."""
    v = vol(18, 18, 26)
    rbox(v, 3, 16, 3, 15, 3, 15, 37)
    rbox(v, 4, 15, 4, 14, 15, 19, 37)                            # hood
    box(v, 6, 13, 5, 13, 19, 20, 38)
    eyes(v, 16, (5, 10), 9, size=3)
    box(v, 0, 2, 8, 10, 2, 22, 5)                                # totem pole behind
    rbox(v, 0, 4, 6, 12, 21, 25, 40)                             # glow crystal
    box(v, 1, 2, 10, 15, 16, 19, 4)                              # pennant
    for fy in (5, 10):
        rbox(v, 5, 10, fy, fy + 3, 0, 4, 39); rbox(v, 10, 15, fy, fy + 3, 0, 4, 39)
    shade(v, 37, 38, 39)
    return v


MODELS = {"enemy_normal": grunt, "enemy_fast": runner, "enemy_brute": brute, "enemy_boss": champion,
          "enemy_mage": mage, "enemy_shielded": knight, "enemy_support": shaman}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # exports are never overwritten: every regeneration is a new revision folder r1, r2, ...
    rev = 1
    while (GLB / f"r{rev}").exists():
        rev += 1
    dest = GLB / f"r{rev}"
    dest.mkdir(parents=True)
    for name, fn in MODELS.items():
        v = fn()
        sc = Scene(models=[v], instances=[Instance(0, bottom_translation(v.shape), name=name)],
                   palette=palette(), layers=[{"_name": name}], notes=[f"RuneCraft enemies v2 {name} (Claude, procedural)"])
        path = OUT / f"{name}.vox"
        write_vox(path, sc, overwrite=True)
        subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(path), str(dest / f"{name}.glb"),
                        "--kind", "prop"], check=True, capture_output=True)
        shutil.copy2(dest / f"{name}.glb", RUNTIME / f"{name}.glb")
        print(name, v.shape, int(np.count_nonzero(v)))
    print("GLBs ->", dest, "and", RUNTIME)


if __name__ == "__main__":
    main()
