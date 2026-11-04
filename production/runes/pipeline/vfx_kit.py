#!/usr/bin/env python3
"""Graft cubes, projectiles, summons and particle cubes in the v4.1 rune theme.

  python3 production/runes/pipeline/vfx_kit.py

Everything reuses the rune palettes from template_kit (frame / core / glow ramp / gem slots),
so a model of rune X always matches rune X's cube. Chunky only: minimum feature = 2 voxels.
+X is "forward" for projectiles; summons face -Y (towards the default camera side).

Outputs (production/runes/generated/):
  graft/donor_<rune>_g<1|4>.vox   mini rune cube for a graft (G1-G3 / G4-G5 look)
  graft/micro_<rune>.vox          5^3 cube for nested (depth >= 2) grafts
  vfx/proj_<rune>.vox             projectile per rune
  vfx/spark_<rune>.vox            3^3 particle cube per rune
  vfx/meteor_rock.vox, vfx/lava_blob.vox
  summons/volcano.vox, summons/golem.vox, summons/hive.vox, summons/bug.vox
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

RUNES = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RUNES / "pipeline"))
import template_kit as K  # noqa: E402
from voxcore.vox_io import write_vox  # noqa: E402

FT, FB, FD, CT, CB, CD = K.FT, K.FB, K.FD, K.CT, K.CB, K.CD
R0, R1, R2, R3, HOT = K.RAMP
RIM, GEM, GH = K.RIM, K.GEM, K.GEM_HOT
OUT = K.OUT


def vol(x, y, z):
    return np.zeros((x, y, z), np.uint8)


def box(v, x0, x1, y0, y1, z0, z1, s):
    v[max(x0, 0):x1, max(y0, 0):y1, max(z0, 0):z1] = s


def shade_tb(v, body, top, bottom):
    occ = v > 0
    above = np.zeros_like(occ); above[:, :, :-1] = occ[:, :, 1:]
    below = np.zeros_like(occ); below[:, :, 1:] = occ[:, :, :-1]
    v[(v == body) & ~above] = top
    v[(v == body) & ~below] = bottom
    return v


def round_cube(n, slot):
    """n^3 cube with its 8 corner voxels removed."""
    v = np.full((n, n, n), slot, np.uint8)
    for x in (0, n - 1):
        for y in (0, n - 1):
            for z in (0, n - 1):
                v[x, y, z] = 0
    return v


# ------------------------------------------------------------------ graft cubes (mini template)
def donor(big):
    """Mini rune cube: 9^3 core, frame-coloured edges, 3^3 corner blocks; big = 4^3 corners + gem tips."""
    n = 13
    v = vol(n, n, n)
    box(v, 2, 11, 2, 11, 2, 11, CB)
    idx = np.indices(v.shape)
    edge = sum(((a == 2) | (a == 10)).astype(int) for a in idx) >= 2
    v[edge & (v > 0)] = FB
    for x0 in (1, 9):
        for y0 in (1, 9):
            for z0 in (1, 9):
                box(v, x0, x0 + 3, y0, y0 + 3, z0, z0 + 3, FB)
    if big:
        for x0 in (0, 9):
            for y0 in (0, 9):
                for z0 in (0, 9):
                    box(v, x0, x0 + 4, y0, y0 + 4, z0, z0 + 4, FB)
                    gx, gy, gz = (x0 if x0 == 0 else x0 + 2), (y0 if y0 == 0 else y0 + 2), (z0 if z0 == 0 else z0 + 2)
                    box(v, gx, gx + 2, gy, gy + 2, gz, gz + 2, GEM)
    v = shade_tb(shade_tb(v, CB, CT, CD), FB, FT, FD)
    for ax in range(3):   # 3x3 glowing plug on each face centre, one voxel proud
        for lvl in (1, 11):
            sl = [slice(5, 8)] * 3
            sl[ax] = slice(lvl, lvl + 1)
            v[tuple(sl)] = GEM
            sl = [slice(6, 7)] * 3
            sl[ax] = slice(lvl, lvl + 1)
            v[tuple(sl)] = GH
    return v


def micro():
    v = vol(5, 5, 5)
    v[:] = CB
    idx = np.indices(v.shape)
    v[(sum(((a == 0) | (a == 4)).astype(int) for a in idx) >= 2)] = FB
    for ax in range(3):
        for lvl in (0, 4):
            sl = [slice(2, 3)] * 3
            sl[ax] = slice(lvl, lvl + 1)
            v[tuple(sl)] = GH
    return v


# ------------------------------------------------------------------ projectiles (+X forward)
def trail(v, cubes):
    """cubes: list of (x, y, z, size, slot) placed by minimum corner."""
    for x, y, z, s, slot in cubes:
        box(v, x, x + s, y, y + s, z, z + s, slot)
    return v


def proj_ates():
    v = vol(16, 7, 8)
    trail(v, [(0, 3, 4, 2, CD), (2, 2, 3, 3, R0), (4, 2, 2, 4, R1), (7, 2, 2, 4, R2)])
    v[10:15, 1:6, 1:6] = round_cube(5, R3)
    v[11:14, 2:5, 2:5] = HOT
    v[14, 2:5, 2:5] = HOT
    return v


def proj_buz():
    v = vol(13, 5, 5)
    for x in range(13):                    # diamond prism tapering to a point at both ends
        r = min(x, 12 - x, 6) / 6 * 2.4
        for y in range(5):
            for z in range(5):
                if abs(y - 2) + abs(z - 2) <= r:
                    v[x, y, z] = CB
    v = shade_tb(v, CB, CT, CD)
    v[8:12, 2, 2] = HOT
    v[4:8, 2, 2] = R3
    return v


def proj_elektrik():
    v = vol(16, 4, 10)
    path = [(0, 4), (4, 7), (8, 2), (12, 6), (15, 5)]
    for (x0, z0), (x1, z1) in zip(path, path[1:]):
        for t in np.linspace(0, 1, 24):
            x, z = round(x0 + (x1 - x0) * t), round(z0 + (z1 - z0) * t)
            box(v, x, x + 2, 1, 3, z, z + 2, R2)
    v[12:16, 0:4, 3:7][round_cube(4, 1)[:, :, :] > 0] = HOT
    return v


def proj_zehir():
    v = vol(9, 7, 9)
    v[2:8, 0:6, 2:8] = round_cube(6, CB)
    v[3:7, 1:5, 3:7][round_cube(4, 1) > 0] = R2
    box(v, 0, 2, 2, 4, 3, 5, R0)                       # trailing drips
    box(v, 3, 5, 2, 4, 0, 2, CD)
    v[4:6, 2:4, 7:8] = HOT
    return shade_tb(v, CB, CT, CD)


def proj_su():
    v = vol(11, 7, 7)
    v[4:11, 0:7, 0:7] = round_cube(7, CB)
    v[5:10, 1:6, 1:6][round_cube(5, 1) > 0] = R1
    box(v, 0, 2, 3, 5, 3, 5, R0)
    box(v, 2, 4, 2, 4, 4, 6, CT)
    v[8:10, 2:4, 5:6] = HOT
    return shade_tb(v, CB, CT, CD)


def proj_tas():
    v = vol(7, 7, 6)
    v[:] = CB
    for (x, y, z) in ((0, 0, 0), (6, 0, 5), (0, 6, 5), (6, 6, 0), (0, 0, 5), (6, 6, 5)):
        box(v, x - 1 if x else 0, x + 1, y - 1 if y else 0, y + 1, z - 1 if z else 0, z + 1, 0)
    v = shade_tb(v, CB, CT, CD)
    box(v, 3, 5, 0, 1, 2, 4, GEM)                       # glowing crack
    return v


def proj_isik():
    v = vol(16, 7, 7)
    box(v, 0, 16, 2, 5, 2, 5, R2)
    box(v, 0, 16, 3, 4, 3, 4, HOT)
    box(v, 13, 15, 0, 7, 3, 4, R3)                      # cross flare at the tip
    box(v, 13, 15, 3, 4, 0, 7, R3)
    box(v, 13, 16, 2, 5, 2, 5, HOT)
    return v


def proj_kan():
    v = vol(10, 6, 7)
    box(v, 4, 10, 0, 6, 0, 4, CB)
    box(v, 5, 9, 1, 5, 4, 6, CB)
    box(v, 6, 8, 2, 4, 6, 7, CB)
    trail(v, [(0, 2, 1, 2, CD), (2, 2, 2, 2, CB)])
    v = shade_tb(v, CB, CT, CD)
    v[8:10, 2:4, 1:3] = R2
    return v


def spark():
    v = round_cube(3, R3)
    v[1, 1, 1] = HOT
    v[1, 1, 2] = HOT
    return v


def meteor_rock():
    """Falls along -Z, flaming trail rises behind it (+Z, +X)."""
    v = vol(22, 14, 26)
    rock = np.full((12, 12, 12), CB, np.uint8)
    # The old (9,9,9,2) cut was sealed inside the 12-cube. Omit that
    # invisible pocket; retain the established exterior silhouette.
    for (x, y, z, s) in ((0, 0, 0, 3), (9, 0, 9, 3), (0, 9, 9, 3), (9, 9, 0, 3), (0, 0, 9, 2), (4, 0, 4, 2), (0, 5, 0, 2)):
        rock[x:x + s, y:y + s, z:z + s] = 0
    v[1:13, 1:13, 0:12] = rock
    v = shade_tb(v, CB, CT, CD)
    for (x, y, z) in ((4, 1, 3), (8, 1, 6), (1, 6, 5), (6, 12, 4)):   # glowing cracks (2x2 patches on faces)
        v[x:x + 2, y:y + 1, z:z + 2] = GEM
    trail(v, [(8, 4, 9, 5, R3), (11, 5, 13, 4, R2), (13, 5, 16, 3, R1), (15, 6, 18, 2, R0), (16, 6, 19, 2, CD)])
    return v


def lava_blob():
    v = round_cube(5, R2)
    v[1:4, 1:4, 1:4] = HOT
    v[0, 2, 2] = 0
    return v


# ------------------------------------------------------------------ summons (stand on the ground, face -Y)
def volcano():
    v = vol(30, 30, 20)
    for (lo, hi, z0, z1) in ((0, 30, 0, 4), (3, 27, 4, 8), (6, 24, 8, 12), (9, 21, 12, 16), (10, 20, 16, 19)):
        box(v, lo, hi, lo, hi, z0, z1, FB)
    v = shade_tb(v, FB, FT, FD)
    box(v, 12, 18, 12, 18, 11, 19, 0)                   # crater
    box(v, 12, 18, 12, 18, 11, 12, HOT)
    box(v, 13, 17, 13, 17, 12, 13, R3)
    for (x0, x1, y0, y1) in ((14, 16, 0, 12), (14, 16, 18, 30), (0, 12, 14, 16), (18, 30, 14, 16)):
        for z in range(0, 19):                          # lava streams down the steps on four sides
            sub = v[x0:x1, y0:y1, z]
            col = (sub > 0) & (sub != HOT) & (sub != R3)
            top = np.zeros_like(col)
            if z + 1 < v.shape[2]:
                top = col & (v[x0:x1, y0:y1, z + 1] == 0)
            sub[top] = R2 if z > 8 else R1
    for x0 in (0, 26):                                 # rune-cube corner blocks on the base
        for y0 in (0, 26):
            box(v, x0, x0 + 4, y0, y0 + 4, 0, 6, FT)
            box(v, x0 + 1, x0 + 3, y0 + 1, y0 + 3, 6, 7, GEM)
    return v


def golem():
    v = vol(22, 12, 30)
    for x0 in (5, 13):                                  # legs
        box(v, x0, x0 + 4, 3, 8, 0, 9, FB)
    box(v, 3, 19, 2, 10, 9, 21, CB)                     # torso
    box(v, 0, 4, 3, 9, 8, 20, FB)                       # arms
    box(v, 18, 22, 3, 9, 8, 20, FB)
    box(v, 0, 5, 2, 10, 4, 9, FD)                       # fists
    box(v, 17, 22, 2, 10, 4, 9, FD)
    box(v, 6, 16, 3, 10, 21, 28, CB)                    # head
    box(v, 5, 17, 2, 6, 26, 28, FB)                     # brow
    v = shade_tb(shade_tb(v, CB, CT, CD), FB, FT, FD)
    box(v, 7, 10, 2, 3, 23, 25, HOT)                    # eyes
    box(v, 12, 15, 2, 3, 23, 25, HOT)
    box(v, 10, 12, 1, 2, 12, 18, R2)                    # chest rune cross (the template motif)
    box(v, 8, 14, 1, 2, 14, 16, R2)
    box(v, 10, 12, 1, 2, 14, 16, HOT)
    for x0 in (3, 15):                                  # shoulder blocks
        box(v, x0 - 1, x0 + 5, 1, 11, 19, 23, FT)
        box(v, x0 + 1, x0 + 3, 0, 1, 20, 22, GEM)
    # Shoulders are broad light frame plates. Use the existing top tone for
    # each whole plate: a one-voxel highlight band adds needless small faces.
    return v


def hive():
    v = vol(20, 20, 22)
    for (lo, hi, z0, z1) in ((1, 19, 0, 3), (0, 20, 3, 8), (1, 19, 8, 13), (3, 17, 13, 17), (6, 14, 17, 20), (8, 12, 20, 22)):
        box(v, lo, hi, lo, hi, z0, z1, CB)
    for z in (7, 12, 16):                               # dark groove bands between the layers
        sub = v[:, :, z]
        sub[sub > 0] = CD
    v = shade_tb(v, CB, CT, CD)
    box(v, 8, 12, 0, 3, 3, 7, 0)                        # entrance, glowing inside
    box(v, 8, 12, 3, 4, 3, 7, HOT)
    box(v, 0, 20, 0, 20, 0, 1, 0)
    for x0, y0 in ((1, 1), (15, 1), (1, 15), (15, 15)):  # rune-cube corner feet
        box(v, x0, x0 + 4, y0, y0 + 4, 0, 4, FB)
        box(v, x0 + 1, x0 + 3, y0 + 1, y0 + 3, 4, 5, GEM)
    for x0, y0, z0 in ((3, 1, 9), (14, 1, 10), (5, 3, 14)):   # honey drips on the layer faces
        box(v, x0, x0 + 2, y0, y0 + 1, z0, z0 + 3, R2)
    return v


def bug():
    v = vol(8, 6, 6)
    box(v, 1, 7, 1, 5, 1, 4, CB)                        # body
    for x in (2, 4):
        box(v, x, x + 1, 1, 5, 1, 4, CD)                # stripes
    box(v, 6, 8, 2, 4, 2, 4, FB)                        # head
    box(v, 7, 8, 1, 2, 3, 4, HOT); box(v, 7, 8, 4, 5, 3, 4, HOT)   # eyes
    box(v, 2, 5, 0, 1, 3, 6, R0); box(v, 2, 5, 5, 6, 3, 6, R0)     # wings
    return v


# ------------------------------------------------------------------ writing
def save(rel, v, rid, grade, note):
    write_vox(OUT / rel, K.scene(K.crop(v), Path(rel).stem, K.palette(rid, grade), note), overwrite=True)


PROJ = {"ates": proj_ates, "buz": proj_buz, "elektrik": proj_elektrik, "zehir": proj_zehir, "su": proj_su,
        "tas": proj_tas, "isik": proj_isik, "kan": proj_kan, "meteor": meteor_rock, "volkan": lava_blob,
        "golem": proj_tas, "kovan": bug}


def main():
    n = 0
    for rid in K.COLORS["runes"]:
        save(f"graft/donor_{rid}_g1.vox", donor(False), rid, 3, f"graft donor cube {rid}, G1-G3")
        save(f"graft/donor_{rid}_g4.vox", donor(True), rid, 5, f"graft donor cube {rid}, G4-G5")
        save(f"graft/micro_{rid}.vox", micro(), rid, 5, f"nested graft micro cube {rid}")
        save(f"vfx/proj_{rid}.vox", PROJ[rid](), rid, 5, f"projectile {rid} (+X forward)")
        save(f"vfx/spark_{rid}.vox", spark(), rid, 5, f"particle cube {rid}")
        n += 5
    save("vfx/meteor_rock.vox", meteor_rock(), "meteor", 5, "meteor falling along -Z")
    save("vfx/lava_blob.vox", lava_blob(), "volkan", 5, "volcano lava projectile")
    save("summons/volcano.vox", volcano(), "volkan", 5, "volcano summon structure")
    save("summons/golem.vox", golem(), "golem", 5, "golem summon")
    save("summons/hive.vox", hive(), "kovan", 5, "hive summon")
    save("summons/bug.vox", bug(), "kovan", 5, "hive bug")
    print(f"wrote {n + 6} files under {OUT}")


if __name__ == "__main__":
    main()
