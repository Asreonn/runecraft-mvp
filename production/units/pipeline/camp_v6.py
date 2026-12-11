#!/usr/bin/env python3
"""Enemy camp kit v6 (Claude, 2026-12-04; user playtest: "the camp models look very bad; every model should also have
its destroyed state"). The towers' / enemies' forge language: 4-voxel cells, few big blocks, forge baked light, no
sub-cell detail (no bone tusks, skull sockets, rope hairlines or half-cell spikes). One faction look: dark weathered
timber, crimson war-cloth, cream canvas, black iron, earth berms.

Every piece keeps the installed file name (`assets/props/v2/camp4_<id>.glb`, placed by scripts/camp_dressing.gd) and
roughly its size; front (door) on VOX X = 0, Z up, origin = bottom centre. `_ruin` versions are generated from the
same cells: broken jagged top, charred cloth and timber, a few fallen blocks at the foot.

  python3 production/units/pipeline/camp_v6.py sheet [ids…]   # preview sheet (production/units/pipeline/preview/camp_v6.png)
  python3 production/units/pipeline/camp_v6.py install         # GLBs + ruins + receipt
"""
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
sys.path.insert(0, str(Path(__file__).resolve().parent))
import forge  # noqa: E402

forge.MATERIALS.update({
    "timber": ("#7A5236", "#5C3C27", "#3E281A"),
    "timber_lt": ("#A0744A", "#80593A", "#5A3D27"),
    "crimson": ("#CF3A40", "#A3222B", "#6E141B"),
    "canvas": ("#E6D5B0", "#C9B48C", "#9A8562"),
    "iron": ("#5A5B63", "#3E3F47", "#27282E"),
    "earth": ("#8E6C4A", "#6F5238", "#4E3A28"),
    "dark": ("#2E2622", "#221C19", "#161210"),
    "ember": ("#FFC26B", "#FF8A2A", "#D6541A"),
    "char": ("#4A3E36", "#352C26", "#221C18"),          # burnt timber (ruins)
    "scorch": ("#7A2E2C", "#5A2020", "#3A1414"),        # burnt war-cloth (ruins)
    "ash": ("#9A9088", "#7A7068", "#5A524C"),           # burnt canvas (ruins)
})
forge.CNAMES = list(forge.MATERIALS)
forge.TONES = forge._tone_table()
M = {n: i + 1 for i, n in enumerate(forge.CNAMES)}
TIM, TIL, CRI, CAN, IRO, EAR, DRK, EMB = (M[k] for k in ("timber", "timber_lt", "crimson", "canvas", "iron", "earth", "dark", "ember"))
STD, STO = M["stone_dark"], M["stone"]
CHAR, SCOR, ASH = M["char"], M["scorch"], M["ash"]


def vol(x, y, z):
    return np.zeros((x, y, z), np.uint8)


def box(v, x0, x1, y0, y1, z0, z1, c):
    v[max(x0, 0):x1, max(y0, 0):y1, max(z0, 0):z1] = c


def berm(v):
    box(v, 0, v.shape[0], 0, v.shape[1], 0, 1, EAR)


def log_row(v, x0, x1, y0, y1, z0, heights, c=TIM, along="y"):
    """Palisade: 2-cell logs side by side, uneven heights, every third one lighter."""
    n = (y1 - y0) if along == "y" else (x1 - x0)
    for i, a in enumerate(range(0, n, 2)):
        h = heights[i % len(heights)]
        col = TIL if i % 3 == 1 else c
        if along == "y":
            box(v, x0, x1, y0 + a, y0 + a + 2, z0, z0 + h, col)
        else:
            box(v, x0 + a, x0 + a + 2, y0, y1, z0, z0 + h, col)


def a_frame(v, x0, x1, y0, y1, z0, skin, band=None, band_level=1, ridge=TIM):
    """A-frame tent, ridge along X (front to back): each 2-cell step narrows by one cell on both sides (Y)."""
    i = 0
    while (y1 - i) - (y0 + i) >= 2:
        c = band if band is not None and i == band_level else skin
        box(v, x0, x1, y0 + i, y1 - i, z0 + 2 * i, z0 + 2 * i + 2, c)
        i += 1
    top = z0 + 2 * i
    mid = (y0 + y1) // 2
    box(v, x0, x1, mid - 1 if (y1 - y0) % 2 == 0 else mid, mid + 1, top, top + 1, ridge)
    return top


def pyramid(v, x0, x1, y0, y1, z0, c, band=None):
    i = 0
    while x1 - x0 - 2 * i >= 2 and y1 - y0 - 2 * i >= 2:
        box(v, x0 + i, x1 - i, y0 + i, y1 - i, z0 + i, z0 + i + 1, band if band and i == 1 else c)
        i += 1
    return z0 + i


def octo(v, x0, x1, y0, y1, z0, z1, c, cut=2):
    box(v, x0, x1, y0, y1, z0, z1, c)
    for (cx, cy) in ((x0, y0), (x1 - cut, y0), (x0, y1 - cut), (x1 - cut, y1 - cut)):
        for k in range(cut):
            for j in range(cut - k):
                xx = cx + (k if cx == x0 else cut - 1 - k)
                yy = cy + (j if cy == y0 else cut - 1 - j)
                v[xx, yy, z0:z1] = 0


# ---- pieces -------------------------------------------------------------------------------------------------------
def gate(variant="a"):
    v = vol(6, 18, 17)
    berm(v)
    for y0 in (0, 14):                                   # two log towers
        foot = STD if variant == "c" else TIM
        box(v, 0, 6, y0, y0 + 4, 1, 4, foot)
        box(v, 0, 6, y0, y0 + 4, 4, 14, TIM)
        box(v, 0, 6, y0, y0 + 4, 8, 9, TIL)              # timber band
        box(v, 0, 6, y0, y0 + 4, 14, 15, TIL)
        pyramid(v, 0, 6, y0, y0 + 4, 15, CRI)           # crimson cap
        box(v, 0, 1, y0 + 1, y0 + 3, 9, 13, CRI)         # banner on the tower front
    box(v, 1, 5, 4, 14, 11, 13, TIM)                     # lintel
    box(v, 1, 5, 4, 14, 13, 14, TIL)
    if variant == "b":
        box(v, 0, 1, 7, 11, 7, 11, CRI)                  # a war-cloth hung under the lintel
        box(v, 0, 1, 8, 10, 6, 7, CRI)
    if variant == "c":
        box(v, 1, 5, 4, 14, 14, 15, IRO)                 # iron-capped siege lintel
        box(v, 2, 4, 8, 10, 15, 17, CRI)
    return v


def wall():
    v = vol(6, 12, 13)
    berm(v)
    log_row(v, 2, 4, 0, 12, 1, (11, 12, 10, 12, 11, 10))
    box(v, 1, 2, 0, 12, 4, 5, TIL)                       # cross rails on the outside
    box(v, 1, 2, 0, 12, 8, 9, TIL)
    box(v, 4, 6, 2, 3, 1, 6, TIL)                        # braces inside
    box(v, 4, 6, 9, 10, 1, 6, TIL)
    box(v, 1, 2, 5, 7, 5, 8, CRI)                        # war-cloth
    return v


def tower(variant="a"):
    v = vol(10, 10, 22)
    berm(v)
    if variant == "c":
        octo(v, 1, 9, 1, 9, 1, 11, STD)
        box(v, 0, 10, 0, 10, 11, 12, STD)
        log_row(v, 0, 2, 0, 10, 12, (3, 4, 3, 4, 3))
        log_row(v, 8, 10, 0, 10, 12, (4, 3, 4, 3, 4))
        box(v, 4, 6, 4, 6, 12, 13, IRO)
        box(v, 4, 6, 4, 6, 13, 15, EMB)                 # fire basket on stone
        box(v, 0, 1, 4, 6, 2, 6, DRK)
        return v
    for x0 in (1, 7):
        for y0 in (1, 7):
            box(v, x0, x0 + 2, y0, y0 + 2, 1, 13, TIM)
    for z in (4, 8):
        box(v, 1, 9, 1, 2, z, z + 1, TIL); box(v, 1, 9, 8, 9, z, z + 1, TIL)
        box(v, 1, 2, 1, 9, z, z + 1, TIL); box(v, 8, 9, 1, 9, z, z + 1, TIL)
    box(v, 0, 10, 0, 10, 13, 14, TIL)                    # platform
    log_row(v, 0, 1, 0, 10, 14, (3, 2, 3, 2, 3))         # parapet
    log_row(v, 9, 10, 0, 10, 14, (2, 3, 2, 3, 2))
    log_row(v, 0, 10, 0, 1, 14, (3, 2, 3, 2, 3), along="x")
    log_row(v, 0, 10, 9, 10, 14, (2, 3, 2, 3, 2), along="x")
    if variant == "b":
        a_frame(v, 0, 10, 0, 10, 17, CRI, band=TIM, band_level=1)
    else:
        for x0 in (0, 8):
            for y0 in (0, 8):
                box(v, x0, x0 + 2, y0, y0 + 2, 14, 17, TIM)
        pyramid(v, 0, 10, 0, 10, 17, CRI, band=TIM)
    box(v, 0, 1, 4, 6, 1, 13, TIL)                       # ladder on the front
    return v


def tent_big():
    v = vol(12, 10, 12)
    berm(v)
    top = a_frame(v, 1, 11, 0, 10, 1, CRI, band=DRK, band_level=1)
    box(v, 0, 1, 4, 6, 1, 6, DRK)                        # open door in the front gable
    box(v, 0, 1, 3, 4, 1, 7, CAN)                        # folded flap
    return v


def tent_small():
    v = vol(10, 8, 9)
    berm(v)
    a_frame(v, 1, 9, 0, 8, 1, CAN, band=CRI, band_level=1)
    box(v, 0, 1, 3, 5, 1, 5, DRK)
    return v


def tent_round():
    v = vol(11, 11, 12)
    berm(v)
    octo(v, 0, 11, 0, 11, 1, 6, CAN, cut=3)
    octo(v, 0, 11, 0, 11, 3, 4, CRI, cut=3)
    z = 6
    for k, c in enumerate((CRI, CRI, TIM, CRI, CRI)):
        lo, hi = k, 11 - k
        if hi - lo < 1:
            break
        octo(v, lo, hi, lo, hi, z, z + 1, c, cut=max(0, 3 - k))
        z += 1
    box(v, 5, 6, 5, 6, z, z + 1, TIM)
    box(v, 0, 1, 4, 7, 1, 5, DRK)
    return v


def command_tent():
    v = vol(11, 11, 21)
    berm(v)
    box(v, 1, 10, 1, 10, 1, 2, IRO)
    box(v, 1, 10, 1, 10, 2, 8, CRI)
    for y in (1, 5, 9):
        box(v, 1, 2, y, y + 1, 2, 8, TIM)               # posts on the front
    box(v, 0, 11, 0, 11, 8, 9, TIL)
    pyramid(v, 0, 11, 0, 11, 9, CRI, band=DRK)
    box(v, 1, 2, 4, 7, 2, 6, DRK)                        # door
    box(v, 5, 6, 5, 6, 13, 21, TIM)                      # banner pole
    box(v, 5, 6, 6, 9, 16, 20, CRI)                      # banner
    return v


def fire():
    v = vol(11, 11, 4)
    for x, y in ((3, 4), (3, 6), (7, 4), (7, 6), (4, 3), (6, 3), (4, 7), (6, 7)):
        box(v, x, x + 1, y, y + 1, 0, 1, STD)
    box(v, 4, 7, 5, 6, 0, 1, TIM); box(v, 5, 6, 4, 7, 1, 2, TIL)
    box(v, 0, 2, 2, 9, 0, 1, TIM)                        # log benches
    box(v, 2, 9, 9, 11, 0, 1, TIM)
    box(v, 9, 11, 8, 10, 0, 2, IRO)                      # pot
    return v


def fire_flame():
    v = vol(2, 2, 5)
    box(v, 0, 2, 0, 2, 0, 3, EMB)
    box(v, 0, 1, 1, 2, 3, 5, EMB)
    return v


def barricade(variant="a"):
    v = vol(12, 9, 7)
    berm(v)
    if variant == "b":
        for z, c in ((1, TIM), (2, TIL), (3, TIM)):
            box(v, 0, 12, 3, 6, z, z + 1, c)
        for x in (0, 11):
            box(v, x, x + 1, 2, 7, 1, 5, TIM)
        for x in (2, 6, 10):                             # stakes leaning out
            for k in range(4):
                box(v, x, x + 1, 6 + k // 2, 7 + k // 2, 2 + k, 3 + k, TIM)
        return v
    box(v, 0, 12, 3, 6, 2, 4, TIM)                        # central log
    for x in (1, 5, 9):                                  # X pairs of stakes, end-on
        for k in range(4):
            box(v, x, x + 2, 1 + k, 2 + k, 1 + k, 2 + k, TIL)
            box(v, x, x + 2, 7 - k, 8 - k, 1 + k, 2 + k, TIL)
    return v


def banner():
    v = vol(4, 5, 19)
    box(v, 0, 4, 0, 5, 0, 1, STD)
    box(v, 1, 3, 2, 3, 1, 19, TIM)
    box(v, 1, 3, 0, 5, 17, 18, TIL)
    box(v, 0, 1, 1, 4, 9, 17, CRI)
    box(v, 0, 1, 2, 3, 8, 9, CRI)
    return v


def rack():
    v = vol(9, 11, 10)
    berm(v)
    for y in (1, 9):
        box(v, 3, 5, y, y + 1, 1, 8, TIM)
    box(v, 3, 5, 1, 10, 7, 8, TIL)
    for y in range(2, 9, 2):                             # spears leaning on the bar
        box(v, 2, 3, y, y + 1, 1, 9, TIL)
        box(v, 2, 3, y, y + 1, 9, 10, IRO)
    box(v, 0, 1, 2, 4, 1, 3, CRI)                        # shields in front
    box(v, 0, 1, 6, 8, 1, 3, CRI)
    return v


def supplies():
    v = vol(9, 9, 6)
    berm(v)
    box(v, 1, 4, 1, 4, 1, 4, TIL); box(v, 1, 4, 1, 4, 3, 4, TIM)
    box(v, 1, 3, 1, 3, 4, 6, TIL)
    octo(v, 5, 8, 1, 4, 1, 4, TIM, cut=1); box(v, 5, 8, 1, 4, 2, 3, IRO)
    box(v, 4, 8, 5, 8, 1, 3, CRI)                        # tarp over a pile
    box(v, 1, 3, 5, 7, 1, 2, CAN)
    return v


def cage():
    v = vol(6, 6, 10)
    box(v, 0, 6, 0, 6, 0, 1, TIL)
    for x in (0, 2, 3, 5):
        for y in (0, 5):
            box(v, x, x + 1, y, y + 1, 1, 8, IRO)
    for y in (2, 3):
        for x in (0, 5):
            box(v, x, x + 1, y, y + 1, 1, 8, IRO)
    box(v, 0, 6, 0, 6, 8, 9, TIM)
    box(v, 2, 4, 2, 4, 9, 10, TIM)
    return v


def drum():
    v = vol(6, 7, 7)
    box(v, 0, 6, 0, 7, 0, 1, EAR)
    octo(v, 0, 6, 1, 7, 1, 6, TIM, cut=1)
    octo(v, 0, 6, 1, 7, 3, 4, CRI, cut=1)
    octo(v, 1, 5, 2, 6, 6, 7, CAN, cut=1)
    return v


def siege():
    v = vol(9, 9, 12)
    for x in (1, 6):
        for y in (0, 8):
            box(v, x, x + 2, y, y + 1, 0, 2, IRO)        # wheels
    box(v, 0, 9, 1, 8, 1, 2, TIM)
    box(v, 3, 5, 2, 3, 2, 8, TIM); box(v, 3, 5, 6, 7, 2, 8, TIM)
    box(v, 3, 5, 2, 7, 7, 8, TIL)
    for k in range(6):                                   # throwing arm
        box(v, 4 + k // 2 * 0, 5, 4, 5, 3 + k, 4 + k, TIM)
    box(v, 3, 6, 3, 6, 9, 11, IRO)
    box(v, 4, 5, 4, 5, 11, 12, STD)
    box(v, 8, 9, 4, 5, 2, 9, TIM); box(v, 8, 9, 5, 7, 7, 9, CRI)
    return v


def totem():
    v = vol(8, 7, 19)
    box(v, 1, 7, 1, 6, 0, 1, STD)
    box(v, 3, 5, 2, 5, 1, 17, TIM)
    for z in (4, 9, 14):
        box(v, 2, 6, 1, 6, z, z + 2, TIL)                # carved faces
        box(v, 2, 3, 2, 3, z + 1, z + 2, DRK); box(v, 2, 3, 4, 5, z + 1, z + 2, DRK)
    box(v, 3, 5, 0, 2, 17, 19, STO); box(v, 3, 5, 5, 7, 17, 19, STO)   # horns
    box(v, 2, 3, 3, 4, 10, 13, CRI)                      # cloth strip
    return v


PIECES = {"gate": lambda: gate("a"), "gate_b": lambda: gate("b"), "gate_c": lambda: gate("c"), "wall": wall,
          "tower": lambda: tower("a"), "tower_b": lambda: tower("b"), "tower_c": lambda: tower("c"),
          "tent_big": tent_big, "tent_small": tent_small, "tent_round": tent_round, "command_tent": command_tent,
          "fire": fire, "fire_flame": fire_flame, "barricade": lambda: barricade("a"), "barricade_b": lambda: barricade("b"),
          "banner": banner, "rack": rack, "supplies": supplies, "cage": cage, "drum": drum, "siege": siege, "totem": totem}
NO_RUIN = {"fire_flame"}


# ---- ruins --------------------------------------------------------------------------------------------------------
BURN = {CRI: SCOR, CAN: ASH, TIM: CHAR, TIL: TIM, EMB: 0, EAR: EAR, M["stone"]: STD}


def ruin(cells: np.ndarray, seed: int) -> np.ndarray:
    """Broken jagged top (per 2×2 column, 30–55 % of the height kept, never below 2 cells), cloth/canvas/timber
    charred, fire out, and the knocked-down blocks lying at the foot inside the footprint."""
    X, Y, Z = cells.shape
    out = np.zeros_like(cells)
    rng = np.random.default_rng(seed)
    hmax = max(int(np.nonzero(cells.any(axis=(0, 1)))[0].max()) + 1, 1)
    for x0 in range(0, X, 2):
        for y0 in range(0, Y, 2):
            keep = max(2, int(round(hmax * rng.uniform(0.3, 0.55))))
            out[x0:x0 + 2, y0:y0 + 2, :keep] = cells[x0:x0 + 2, y0:y0 + 2, :keep]
    for src, dst in BURN.items():
        out[out == src] = dst
    fallen = int(min(6, max(2, (X * Y) // 18)))
    for _ in range(fallen):                               # debris: 2-cell logs / blocks on the ground
        x, y = int(rng.integers(0, max(1, X - 2))), int(rng.integers(0, max(1, Y - 1)))
        z = int(np.argmax(out[x, y, :] == 0)) if (out[x, y, :] == 0).any() else Z - 1
        if z < Z - 1:
            out[x:x + 2, y:y + 1, z:z + 1] = CHAR if rng.random() < 0.6 else SCOR
    return out


# ---- bake + install -----------------------------------------------------------------------------------------------
def baked(cells: np.ndarray):
    m, tone, noise = forge.bake(cells)
    keys, pal = {}, [(0, 0, 0, 0)]
    out = np.zeros(m.shape, np.int32)
    for idx in zip(*np.nonzero(m)):
        k = (int(m[idx]), int(tone[idx]), int(noise[idx]))
        if k not in keys:
            keys[k] = len(pal)
            pal.append((*forge.TONES[k], 255))
        out[idx] = keys[k]
    return out, pal


def models():
    out = {}
    for k, fn in PIECES.items():
        c = fn()
        out[k] = c
        if k not in NO_RUIN:
            out[k + "_ruin"] = ruin(c, int(hashlib.md5(k.encode()).hexdigest()[:8], 16))
    return out


def sheet(path: Path, ids=None):
    from vox_preview import render
    from PIL import Image
    ms = models()
    ims = []
    for k in ids or ms:
        g, pal = baked(ms[k])
        ims.append(render(g, pal, s=2))
    rows = [ims[i:i + 8] for i in range(0, len(ims), 8)]
    W = max(sum(i.width + 8 for i in r) for r in rows)
    H = sum(max(i.height for i in r) + 8 for r in rows)
    img = Image.new("RGBA", (W, H), (110, 160, 90, 255))
    y = 0
    for r in rows:
        x = 0
        h = max(i.height for i in r)
        for i in r:
            img.alpha_composite(i, (x, y + h - i.height)); x += i.width + 8
        y += h + 8
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print(path)


def install():
    import vox_opt as VO
    rec = []
    for k, cells in models().items():
        g, pal = baked(cells)
        piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
        v, n, u, i, atlas = VO.mesh_voxel_grid_atlas(g, pal, piv)
        dest = ROOT / f"assets/props/v2/camp4_{k}.glb"
        tris = VO.write_glb_atlas(dest, f"camp4_{k}", v, n, u, i, atlas)
        rec.append({"id": f"camp4_{k}", "cells": list(cells.shape), "tris": tris,
                    "sha256": hashlib.sha256(dest.read_bytes()).hexdigest()})
        print(k, cells.shape, tris)
    out = ROOT / "production/units/generated_camp_v6"
    out.mkdir(parents=True, exist_ok=True)
    (out / "RECEIPT.json").write_text(json.dumps({"generator": "production/units/pipeline/camp_v6.py",
        "note": "Claude 4 Dec 2026: camp kit v6 in the forge language + generated ruins", "files": rec}, indent=1))


if __name__ == "__main__":
    if sys.argv[1:2] == ["install"]:
        install()
    else:
        sheet(ROOT / "production/units/pipeline/preview/camp_v6.png", sys.argv[2:] or None)
