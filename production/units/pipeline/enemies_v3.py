#!/usr/bin/env python3
"""RuneCraft enemies v3 (Claude, 2026-12-03, docs/design/ENEMIES_V3.md) in the game's voxel language — the tower /
structure forge (work/tower_forge/forge.py): 4×4×4-voxel CELLS, the forge MATERIALS (3 tones each), the forge's baked
light (top / rim / corner / underside / ground AO + per-cell noise). User 3 Dec: "big blocks, no small details, like
everything else" — every part is at least one cell (eyes included), no sub-cell detail.

  python3 production/units/pipeline/enemies_v3.py install   # -> production/units/generated_v3/*.npy, assets/units/enemy_<kind>.glb
Review in the real game: tools/enemy_model_shot.gd (game camera, game light, every corner).

Cell grids hold material indices (forge.CNAMES position + 1). +X is the front (walking direction), Z is up, origin =
bottom centre of the footprint."""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "work/models_cleanup"))
sys.path.insert(0, str(ROOT / "work/tower_forge"))
sys.path.insert(0, str(ROOT / "production/tileset/pipeline/voxcore"))
import forge  # noqa: E402

M = {name: i + 1 for i, name in enumerate(forge.CNAMES)}     # material -> index
STONE, MARBLE, DARK, SLATE, GOLD, BRONZE, WOOD = (M[k] for k in ("stone", "marble", "stone_dark", "slate", "gold", "bronze", "wood"))
BLUE, SKY, TEAL, GREEN, PURPLE, RED = (M[k] for k in ("blue", "sky", "teal", "green", "purple", "red"))


def vol(x, y, z):
    return np.zeros((x, y, z), np.uint8)


def box(v, x0, x1, y0, y1, z0, z1, c):
    v[max(x0, 0):x1, max(y0, 0):y1, max(z0, 0):z1] = c


# ---- new kinds (cells) ---------------------------------------------------------------------------------------------
def mudlark():                       # a mud lump, green reed tuft, two white eyes
    v = vol(5, 5, 6)
    box(v, 0, 5, 0, 5, 0, 4, WOOD)
    box(v, 1, 4, 1, 4, 4, 5, DARK)
    box(v, 2, 3, 2, 3, 5, 6, GREEN)
    box(v, 4, 5, 1, 2, 2, 3, MARBLE); box(v, 4, 5, 3, 4, 2, 3, MARBLE)
    return v


def mudling():
    v = vol(4, 4, 4)
    box(v, 0, 4, 0, 4, 0, 3, WOOD)
    box(v, 1, 3, 1, 3, 3, 4, GREEN)
    box(v, 3, 4, 0, 1, 1, 2, MARBLE); box(v, 3, 4, 3, 4, 1, 2, MARBLE)
    return v


def mudlet():
    v = vol(3, 3, 3)
    box(v, 0, 3, 0, 3, 0, 2, WOOD)
    box(v, 1, 2, 1, 2, 2, 3, GREEN)
    box(v, 2, 3, 0, 1, 1, 2, MARBLE); box(v, 2, 3, 2, 3, 1, 2, MARBLE)
    return v


def mortimer():                      # necromancer: violet robe, slate hood with teal eyes, staff with a skull
    v = vol(5, 5, 9)
    box(v, 1, 4, 0, 4, 0, 5, PURPLE)
    box(v, 1, 4, 0, 4, 5, 7, SLATE)
    box(v, 2, 3, 1, 3, 7, 8, SLATE)
    box(v, 3, 4, 1, 2, 5, 6, TEAL); box(v, 3, 4, 2, 3, 5, 6, TEAL)
    box(v, 4, 5, 4, 5, 0, 8, WOOD)
    box(v, 4, 5, 4, 5, 8, 9, MARBLE)
    return v


def rattle():                        # tiny skeleton: big skull with dark eye holes
    v = vol(3, 3, 5)
    box(v, 1, 2, 0, 1, 0, 2, MARBLE); box(v, 1, 2, 2, 3, 0, 2, MARBLE)
    box(v, 1, 2, 0, 3, 2, 3, STONE)
    box(v, 0, 3, 0, 3, 3, 5, MARBLE)
    box(v, 2, 3, 0, 1, 3, 4, SLATE); box(v, 2, 3, 2, 3, 3, 4, SLATE)
    return v


def wanda():                         # pilgrim: blue cloak and wide hat, a wooden door frame on the back, sky doorway
    v = vol(5, 5, 8)
    box(v, 1, 4, 1, 4, 0, 5, BLUE)
    box(v, 2, 4, 1, 4, 5, 6, STONE)
    box(v, 1, 4, 0, 5, 6, 7, BLUE); box(v, 2, 3, 1, 4, 7, 8, BLUE)
    box(v, 0, 1, 0, 5, 0, 7, WOOD)
    box(v, 0, 1, 1, 4, 1, 6, SKY)
    box(v, 4, 5, 4, 5, 2, 7, GOLD)
    return v


def otto():                          # clockwright gnome: red hat, bronze engine with a sky hourglass on the back
    v = vol(5, 5, 6)
    box(v, 2, 4, 1, 4, 0, 3, WOOD)
    box(v, 2, 4, 1, 4, 3, 4, STONE)
    box(v, 2, 4, 1, 4, 4, 5, RED); box(v, 2, 3, 2, 3, 5, 6, RED)
    box(v, 0, 2, 0, 5, 1, 5, BRONZE)
    box(v, 0, 1, 2, 3, 2, 4, SKY)
    return v


def fergus():                        # bagpiper: green kilt and coat, red tam, a teal bag with a wooden drone
    v = vol(5, 6, 8)
    box(v, 2, 3, 2, 4, 0, 1, STONE)
    box(v, 1, 4, 1, 5, 1, 3, GREEN)
    box(v, 1, 4, 2, 4, 3, 5, GREEN)
    box(v, 1, 4, 2, 4, 5, 7, STONE)
    box(v, 1, 4, 2, 4, 7, 8, RED)
    box(v, 2, 4, 4, 6, 3, 5, TEAL)
    box(v, 2, 3, 5, 6, 5, 7, WOOD)
    return v


def rollo():                         # armadillo: banded bronze shell, red saddle, stone head
    v = vol(8, 5, 5)
    box(v, 1, 7, 0, 5, 1, 3, BRONZE)
    box(v, 2, 6, 1, 4, 3, 4, BRONZE)                 # domed shell
    box(v, 3, 4, 0, 5, 1, 3, WOOD); box(v, 5, 6, 0, 5, 1, 3, WOOD); box(v, 3, 4, 1, 4, 3, 4, WOOD); box(v, 5, 6, 1, 4, 3, 4, WOOD)
    box(v, 7, 8, 1, 4, 1, 3, STONE)
    box(v, 1, 3, 0, 1, 0, 1, DARK); box(v, 1, 3, 4, 5, 0, 1, DARK); box(v, 5, 7, 0, 1, 0, 1, DARK); box(v, 5, 7, 4, 5, 0, 1, DARK)
    box(v, 3, 5, 2, 3, 4, 5, RED)                    # small saddle on the dome
    return v


def ollie():                         # oiler: small fellow under a big slate keg
    v = vol(4, 4, 7)
    box(v, 1, 3, 1, 3, 0, 3, WOOD)
    box(v, 2, 3, 1, 3, 3, 4, STONE)
    box(v, 0, 3, 0, 4, 4, 7, SLATE)
    box(v, 0, 3, 0, 4, 5, 6, DARK)
    return v


# ---- the existing kinds, remade in the same language (ids stay for saves; names from ENEMIES_V3 §2) ----------------
def bob():                           # levy: bronze tunic, slate pot helmet, pitchfork
    v = vol(5, 5, 9)
    box(v, 1, 4, 1, 4, 0, 2, DARK)
    box(v, 1, 4, 1, 4, 2, 5, BRONZE)
    box(v, 1, 4, 1, 4, 5, 7, STONE)
    box(v, 1, 4, 1, 4, 7, 8, SLATE)                  # pot helmet: same width as the head, a brim in front
    box(v, 4, 5, 1, 4, 7, 8, SLATE)
    box(v, 3, 4, 1, 2, 5, 6, SLATE); box(v, 3, 4, 3, 4, 5, 6, SLATE)    # eyes
    box(v, 2, 3, 4, 5, 0, 8, WOOD); box(v, 2, 3, 4, 5, 8, 9, MARBLE)          # pitchfork held at the side
    return v


def pip():                           # scout: green tunic, big red hood, satchel
    v = vol(4, 4, 7)
    box(v, 1, 3, 1, 3, 0, 2, WOOD)
    box(v, 1, 3, 1, 3, 2, 4, GREEN)
    box(v, 0, 3, 0, 4, 4, 7, RED)
    box(v, 3, 4, 1, 3, 4, 6, STONE)                  # face in the hood
    box(v, 0, 1, 3, 4, 2, 4, WOOD)                   # satchel
    return v


def gorm():                          # miller: huge bronze body, stone arms, marble flour sack on the back
    v = vol(8, 9, 11)
    box(v, 3, 6, 2, 4, 0, 2, DARK); box(v, 3, 6, 5, 7, 0, 2, DARK)
    box(v, 2, 7, 1, 8, 2, 8, BRONZE)
    box(v, 3, 7, 0, 1, 3, 7, STONE); box(v, 3, 7, 8, 9, 3, 7, STONE)   # arms
    box(v, 3, 6, 3, 6, 8, 10, STONE)
    box(v, 3, 6, 3, 6, 10, 11, WOOD)                 # cap
    box(v, 0, 2, 2, 7, 4, 11, MARBLE)                # flour sack
    box(v, 0, 2, 3, 6, 10, 11, WOOD)                 # tie
    return v


def hilda():                         # shield-maiden: a blue tower shield taller than her, gold stripe
    v = vol(5, 6, 8)
    box(v, 1, 3, 1, 5, 0, 5, SLATE)
    box(v, 1, 3, 2, 4, 5, 7, STONE)
    box(v, 1, 3, 1, 5, 7, 8, GOLD)                   # braid crown
    box(v, 3, 5, 0, 6, 0, 7, BLUE)
    box(v, 4, 5, 2, 4, 1, 6, GOLD)
    return v


def agnes():                         # field nurse: blue habit, marble wimple, gold lantern on a staff
    v = vol(5, 5, 9)
    box(v, 1, 4, 1, 4, 0, 6, BLUE)
    box(v, 1, 4, 1, 4, 3, 4, MARBLE)                 # apron band
    box(v, 1, 4, 1, 4, 6, 8, MARBLE)
    box(v, 3, 4, 2, 3, 6, 7, STONE)                  # face
    box(v, 2, 3, 2, 3, 8, 9, MARBLE)
    box(v, 4, 5, 4, 5, 0, 7, WOOD); box(v, 4, 5, 4, 5, 7, 9, GOLD)
    return v


def tobias():                        # war drummer: red coat, big marble drum with red rims in front, slate shako
    v = vol(6, 6, 9)
    box(v, 1, 3, 1, 5, 0, 2, DARK)
    box(v, 1, 3, 1, 5, 2, 6, RED)
    box(v, 1, 3, 2, 4, 6, 8, STONE)
    box(v, 1, 3, 2, 4, 8, 9, SLATE)
    box(v, 3, 6, 1, 5, 2, 5, MARBLE)                 # drum
    box(v, 3, 6, 1, 5, 2, 3, RED); box(v, 3, 6, 1, 5, 4, 5, RED)
    return v


# ---- commanders (camp champions; visual rework only) ---------------------------------------------------------------
def fenwick():                       # outpost: bandit captain, wood coat, marble beard, banner pole with a red flag
    v = vol(7, 7, 11)
    box(v, 2, 5, 2, 5, 0, 2, DARK)
    box(v, 1, 6, 1, 6, 2, 6, WOOD)
    box(v, 2, 5, 2, 5, 6, 8, STONE)
    box(v, 4, 5, 2, 5, 6, 7, MARBLE)
    box(v, 2, 5, 2, 5, 8, 9, DARK)
    box(v, 0, 1, 6, 7, 0, 11, WOOD)
    box(v, 0, 1, 3, 6, 8, 11, RED)
    return v


def morwen():                        # camp: knight-captain, slate armour, purple cape, blue shield with a gold stripe
    v = vol(7, 7, 11)
    box(v, 2, 5, 2, 5, 0, 2, SLATE)
    box(v, 1, 6, 1, 6, 2, 6, SLATE)
    box(v, 0, 1, 1, 6, 1, 7, PURPLE)
    box(v, 2, 5, 2, 5, 6, 9, SLATE)
    box(v, 4, 5, 2, 5, 7, 8, DARK)
    box(v, 3, 4, 3, 4, 9, 10, RED)
    box(v, 6, 7, 0, 2, 1, 6, BLUE); box(v, 6, 7, 1, 2, 2, 5, GOLD)
    return v


def grimbald():                      # town: marble plate, gold trim and crown band, red tabard, planted greatsword
    v = vol(8, 8, 12)
    box(v, 2, 6, 2, 6, 0, 2, MARBLE)
    box(v, 1, 7, 1, 7, 2, 7, MARBLE)
    box(v, 1, 7, 1, 7, 4, 5, GOLD)
    box(v, 0, 1, 2, 6, 2, 7, RED)
    box(v, 2, 6, 2, 6, 7, 10, MARBLE)
    box(v, 5, 6, 3, 5, 8, 9, SLATE)
    box(v, 2, 6, 2, 6, 10, 11, GOLD)
    box(v, 7, 8, 3, 4, 0, 9, MARBLE); box(v, 7, 8, 2, 5, 6, 7, GOLD)
    return v


def gruk():                          # fortress: ogre warlord, green skin, dark fur mantle, slate horned helm, wood club
    v = vol(9, 9, 13)
    box(v, 2, 7, 2, 7, 0, 3, GREEN)
    box(v, 1, 8, 1, 8, 3, 8, GREEN)
    box(v, 0, 9, 0, 9, 7, 9, DARK)
    box(v, 2, 7, 2, 7, 9, 11, GREEN)
    box(v, 6, 7, 3, 4, 9, 10, MARBLE); box(v, 6, 7, 5, 6, 9, 10, MARBLE)
    box(v, 2, 7, 2, 7, 11, 12, SLATE)
    box(v, 3, 4, 1, 2, 11, 13, MARBLE); box(v, 3, 4, 7, 8, 11, 13, MARBLE)
    box(v, 7, 9, 0, 1, 0, 8, WOOD)
    return v


def blackthorn():                    # classic boss: Baron Blackthorn — dark iron, crimson cape, gold crown, a great mace
    v = vol(9, 9, 13)
    box(v, 3, 6, 2, 4, 0, 3, SLATE); box(v, 3, 6, 5, 7, 0, 3, SLATE)
    box(v, 2, 7, 1, 8, 3, 8, SLATE)
    box(v, 2, 7, 1, 8, 6, 7, DARK)                   # belt
    box(v, 0, 2, 1, 8, 2, 9, RED)                    # crimson cape
    box(v, 3, 6, 2, 7, 8, 11, DARK)                  # helm
    box(v, 6, 7, 3, 6, 9, 10, RED)                   # red visor glow
    box(v, 3, 6, 2, 7, 11, 12, GOLD)
    box(v, 3, 4, 2, 3, 12, 13, GOLD); box(v, 3, 4, 6, 7, 12, 13, GOLD); box(v, 5, 6, 4, 5, 12, 13, GOLD)   # crown points
    box(v, 7, 8, 7, 8, 0, 9, WOOD); box(v, 6, 9, 6, 9, 9, 11, DARK)     # great mace
    return v


KINDS = {"normal": bob, "fast": pip, "brute": gorm, "shielded": hilda, "support": agnes, "mage": tobias,
         "splitter": mudlark, "mudling": mudling, "mudlet": mudlet, "necromancer": mortimer, "rattle": rattle,
         "portal": wanda, "clockwright": otto, "piper": fergus, "armadillo": rollo, "oiler": ollie,
         "boss_light": fenwick, "boss_normal": morwen, "boss_escorted": grimbald, "boss_warlord": gruk,
         "boss": blackthorn}
BIG = {"boss", "boss_light", "boss_normal", "boss_escorted", "boss_warlord"}     # 6-voxel cells, like the structures


def cell(kind: str) -> int:
    return 6 if kind in BIG else forge.V


def baked(cells: np.ndarray, c: int = 4):
    """The forge's baked light on the cell grid (c voxels per cell) -> (voxel index grid, palette) in forge tones."""
    m, tone, noise = forge.bake_vox(cells.repeat(c, 0).repeat(c, 1).repeat(c, 2))
    keys = {}
    pal = [(0, 0, 0, 0)]
    out = np.zeros(m.shape, np.int32)
    for idx in zip(*np.nonzero(m)):
        k = (int(m[idx]), int(tone[idx]), int(noise[idx]))
        if k not in keys:
            keys[k] = len(pal)
            pal.append((*forge.TONES[k], 255))
        out[idx] = keys[k]
    return out, pal


def install():
    import vox_opt as VO
    out_dir = ROOT / "production/units/generated_v3"
    out_dir.mkdir(parents=True, exist_ok=True)
    rec = []
    for k, fn in KINDS.items():
        cells = fn()
        np.save(out_dir / f"enemy_{k}_cells.npy", cells)
        g, pal = baked(cells, cell(k))
        piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
        v, n, u, i, atlas = VO.mesh_voxel_grid_atlas(g, pal, piv)
        dest = ROOT / f"assets/units/enemy_{k}.glb"
        tris = VO.write_glb_atlas(dest, f"enemy_{k}", v, n, u, i, atlas)
        rec.append({"kind": k, "cells": list(cells.shape), "file": str(dest.relative_to(ROOT)), "tris": tris,
                    "sha256": hashlib.sha256(dest.read_bytes()).hexdigest()})
        print(k, cells.shape, g.shape, tris)
    (out_dir / "RECEIPT.json").write_text(json.dumps({"generator": "production/units/pipeline/enemies_v3.py",
        "language": "tower forge cells (4 voxels), forge MATERIALS, forge.bake light", "files": rec}, indent=1))


def sheet(out: Path, kinds=None):
    from vox_preview import render
    from PIL import Image
    ims = []
    for k in kinds or KINDS:
        g, pal = baked(KINDS[k](), cell(k))
        ims.append(render(g, pal, s=4))
    W = sum(i.width for i in ims) + 10 * len(ims)
    H = max(i.height for i in ims)
    img = Image.new("RGBA", (W, H), (110, 160, 90, 255))
    x = 0
    for i in ims:
        img.alpha_composite(i, (x, H - i.height)); x += i.width + 10
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(out)


if __name__ == "__main__":
    if sys.argv[1:2] == ["sheet"]:
        sheet(ROOT / "production/units/pipeline/preview/enemies_v3.png", sys.argv[2:] or None)
    else:
        install()
