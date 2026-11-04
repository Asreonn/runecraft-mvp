#!/usr/bin/env python3
"""Castle + enemy voxel models for the RuneCraft MVP (cubic, chunky, tileset palette family).

  python3 production/units/pipeline/mvp_kit.py

Writes production/units/generated/{castle,enemy_*}.vox and exports GLBs to
production/exports/claude_mvp_v1/ with production/tools/export/vox_to_glb.py.
+X is forward (enemies walk along +X before the game rotates them). 0.04 unit/voxel.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

import numpy as np

MVP = Path(__file__).resolve().parents[1]
WS = MVP.parent / "tileset"                       # production/tileset
PROJECT = MVP.parents[1]
sys.path.insert(0, str(WS / "pipeline"))
from voxcore.vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

OUT = MVP / "generated"
GLB = PROJECT / "production" / "exports" / "claude_mvp_v1"

PAL = {
    # castle (warm stone + blue roofs, cozy)
    1: "#E3DACB", 2: "#C9BEAA", 3: "#A39782", 4: "#7E735F",       # stone top / body / dark / base
    5: "#9A6A3C", 6: "#6E4A28",                                   # wood / wood dark
    7: "#5C9BE0", 8: "#3E7CC9", 9: "#2D5E9E",                     # roof light / roof / roof dark
    10: "#F2C14E", 11: "#E8604C", 12: "#3B3346",                  # gold / banner red / window
    13: "#FFE9A8",                                                # window glow
    # enemies
    20: "#E05A5A", 21: "#B83E4A", 22: "#8A2A3A",                  # normal: red body / mid / dark
    23: "#F39A3C", 24: "#C9702A",                                 # fast: orange / dark
    25: "#6B6F86", 26: "#4A4D63", 27: "#9FA3B8",                  # brute: slate / dark / plate light
    28: "#7E4FC9", 29: "#5A3596",                                 # boss: violet / dark
    30: "#FFFFFF", 31: "#1E1A26", 32: "#F2C14E",                  # eye white / pupil / crown gold
}


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def palette():
    pal = [(75, 75, 75, 255)] * 255
    for k, h in PAL.items():
        pal[k - 1] = hexrgb(h) + (255,)
    return pal


def vol(x, y, z):
    return np.zeros((x, y, z), np.uint8)


def box(v, x0, x1, y0, y1, z0, z1, s):
    v[max(x0, 0):x1, max(y0, 0):y1, max(z0, 0):z1] = s


def shade(v, body, top, bottom=None):
    occ = v > 0
    above = np.zeros_like(occ); above[:, :, :-1] = occ[:, :, 1:]
    v[(v == body) & ~above] = top
    if bottom:
        below = np.zeros_like(occ); below[:, :, 1:] = occ[:, :, :-1]
        v[(v == body) & ~below] = bottom
    return v


def crenel(v, x0, x1, y0, y1, z, s, step=4):
    """Merlons along the rim of a rectangle at height z (2 voxels tall, every other block)."""
    def segments(lo, hi):
        span = hi - lo
        # A partial last merlon needs a symmetric corner treatment. Corner
        # posts are complete 2x2 squares; the middle merlon keeps its 4x2 size.
        # Exact-multiple wall/keep rims retain their established pattern.
        if span % step:
            mid = lo + (span - step) // 2
            return [(lo, lo + 2), (mid, mid + step), (hi - 2, hi)]
        return [(p, p + step) for p in range(lo, hi, step)
                if ((p - lo) // step) % 2 == 0]

    for a, b in segments(x0, x1):
        for y in (y0, y1 - 2):
            box(v, a, b, y, y + 2, z, z + 3, s)
    for a, b in segments(y0, y1):
        for x in (x0, x1 - 2):
            box(v, x, x + 2, a, b, z, z + 3, s)


def castle():
    """~76x76 footprint (1.5 tiles), keep + 4 corner towers, gate on -X (faces the path)."""
    n = 76
    v = vol(n, n, 72)
    box(v, 0, n, 0, n, 0, 3, 4)                                   # plinth
    box(v, 6, n - 6, 6, n - 6, 3, 26, 2)                          # curtain wall block
    crenel(v, 6, n - 6, 6, n - 6, 26, 2)
    for cx in (0, n - 20):                                         # corner towers 20x20
        for cy in (0, n - 20):
            box(v, cx + 1, cx + 19, cy + 1, cy + 19, 3, 38, 2)
            crenel(v, cx + 1, cx + 19, cy + 1, cy + 19, 38, 2)
            box(v, cx + 4, cx + 16, cy + 4, cy + 16, 38, 42, 8)    # little roof steps
            box(v, cx + 6, cx + 14, cy + 6, cy + 14, 42, 46, 7)
            box(v, cx + 8, cx + 12, cy + 8, cy + 12, 46, 49, 9)
            box(v, cx + 8, cx + 12, cy, cy + 1, 22, 28, 12)        # arrow slits
    box(v, 24, 52, 24, 52, 26, 50, 2)                              # keep
    crenel(v, 24, 52, 24, 52, 50, 2)
    box(v, 28, 48, 28, 48, 50, 56, 8)                              # keep roof (stepped)
    box(v, 31, 45, 31, 45, 56, 61, 7)
    box(v, 34, 42, 34, 42, 61, 65, 9)
    box(v, 37, 39, 37, 39, 65, 71, 6)                              # flag pole
    box(v, 39, 46, 37, 39, 66, 71, 11)                             # banner
    box(v, 37, 39, 37, 39, 71, 72, 10)
    for wx in (30, 42):                                            # keep windows (glowing)
        box(v, 24, 25, wx, wx + 4, 36, 42, 13)
    box(v, 5, 7, 30, 46, 3, 20, 6)                                 # gate (wood) on -X
    box(v, 5, 7, 32, 44, 3, 18, 5)
    box(v, 4, 7, 29, 47, 20, 22, 10)                               # gold lintel
    shade(v, 2, 1, 3)
    return v


def eyes(v, x, y0, y1, z, size=2):
    for y in (y0, y1):
        box(v, x, x + 1, y, y + size, z, z + size, 30)
        box(v, x, x + 1, y + size // 2, y + size, z, z + size // 2 + 0, 31) if size > 2 else box(v, x, x + 1, y, y + 1, z, z + 1, 31)


def enemy_normal():
    v = vol(18, 16, 18)
    box(v, 1, 17, 1, 15, 3, 16, 21)                                # body cube
    box(v, 2, 16, 2, 14, 16, 17, 20)
    for fy in (3, 10):                                             # feet
        box(v, 4, 8, fy, fy + 3, 0, 3, 22); box(v, 11, 15, fy, fy + 3, 0, 3, 22)
    box(v, 17, 18, 4, 7, 9, 12, 30); box(v, 17, 18, 9, 12, 9, 12, 30)   # eyes on +X
    box(v, 17, 18, 5, 6, 9, 10, 31); box(v, 17, 18, 10, 11, 9, 10, 31)
    box(v, 17, 18, 6, 10, 6, 7, 22)                                # mouth
    box(v, 6, 12, 5, 11, 17, 18, 20)                               # top bump
    shade(v, 21, 20)
    return v


def enemy_fast():
    v = vol(16, 10, 12)
    box(v, 2, 14, 2, 8, 3, 9, 23)                                  # lean body
    box(v, 10, 16, 2, 8, 4, 10, 23)                                # head forward
    for fx in (3, 7, 11):                                          # legs
        box(v, fx, fx + 2, 0, 2, 0, 4, 24); box(v, fx, fx + 2, 8, 10, 0, 4, 24)
    box(v, 15, 16, 2, 4, 7, 9, 30); box(v, 15, 16, 6, 8, 7, 9, 30)
    box(v, 15, 16, 3, 4, 7, 8, 31); box(v, 15, 16, 6, 7, 7, 8, 31)
    box(v, 0, 3, 4, 6, 7, 10, 24)                                  # tail
    shade(v, 23, 23)
    return v


def enemy_brute():
    v = vol(24, 22, 26)
    box(v, 2, 22, 2, 20, 4, 22, 25)                                # big block
    box(v, 3, 21, 3, 19, 22, 25, 26)                               # shoulders/helmet
    box(v, 22, 23, 3, 19, 6, 20, 27)                               # front armour plate
    for fy in (3, 13):
        box(v, 5, 11, fy, fy + 6, 0, 4, 26); box(v, 14, 20, fy, fy + 6, 0, 4, 26)
    box(v, 23, 24, 6, 9, 15, 18, 30); box(v, 23, 24, 13, 16, 15, 18, 30)
    box(v, 23, 24, 7, 8, 15, 16, 31); box(v, 23, 24, 14, 15, 15, 16, 31)
    box(v, 4, 20, 0, 2, 10, 18, 27); box(v, 4, 20, 20, 22, 10, 18, 27)  # side plates
    shade(v, 25, 27)
    return v


def enemy_boss():
    v = vol(32, 30, 34)
    box(v, 2, 30, 2, 28, 4, 28, 28)
    box(v, 4, 28, 4, 26, 28, 30, 29)
    for x in range(6, 27, 5):                                      # crown
        box(v, x, x + 3, 6, 24, 30, 34, 32)
    box(v, 4, 28, 4, 26, 28, 30, 32)
    for fy in (4, 18):
        box(v, 6, 13, fy, fy + 8, 0, 4, 29); box(v, 19, 26, fy, fy + 8, 0, 4, 29)
    box(v, 30, 31, 7, 11, 18, 22, 30); box(v, 30, 31, 19, 23, 18, 22, 30)
    box(v, 30, 31, 8, 10, 18, 20, 31); box(v, 30, 31, 20, 22, 18, 20, 31)
    box(v, 30, 31, 10, 20, 11, 13, 31)
    shade(v, 28, 28, 29)
    return v


MODELS = {"castle": castle, "enemy_normal": enemy_normal, "enemy_fast": enemy_fast,
          "enemy_brute": enemy_brute, "enemy_boss": enemy_boss}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    GLB.mkdir(parents=True, exist_ok=True)
    for name, fn in MODELS.items():
        v = fn()
        sc = Scene(models=[v], instances=[Instance(0, bottom_translation(v.shape), name=name)],
                   palette=palette(), layers=[{"_name": name}], notes=[f"RuneCraft MVP {name} (Claude, procedural)"])
        path = OUT / f"{name}.vox"
        write_vox(path, sc, overwrite=True)
        subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(path), str(GLB / f"{name}.glb"),
                        "--kind", "prop"], check=True, capture_output=True)
        print(name, v.shape, int(np.count_nonzero(v)))
    print("GLBs ->", GLB)


if __name__ == "__main__":
    main()
