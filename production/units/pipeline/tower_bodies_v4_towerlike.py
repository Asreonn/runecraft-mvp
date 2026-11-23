#!/usr/bin/env python3
"""RuneCraft tower bodies v4 — tower-like silhouettes from the original archetype.

    python3 production/units/pipeline/tower_bodies_v4_towerlike.py

DESIGN RULE (user, 2026-11-21): do NOT use the current v3 tower visuals as a
reference. Each silhouette is derived ONLY from the tower's mechanic function,
rebuilt on the ORIGINAL standard tower's archetype:

    solid stone base plate  ->  stepped plinth  ->  central column body  ->  clear head/focal element

Every tower reads as a proper tower-defense tower: vertical (40–56 voxels), a
recognisable central body, a distinct head, bottom-centre pivot, 4-fold X/Y
mirror symmetry, and a compact footprint inside one 50×50-voxel tile. Grades
evolve by adding visible mass (taller column, wider head, bigger crown), never
tiny detail.

Outputs (versioned; never overwrites approved assets):
  production/units/generated_towers_v4_towerlike/*.vox
  production/exports/claude_towers_v4_towerlike/r<N>/*.glb + bodies_meta.json
  production/exports/claude_towers_v4_towerlike/r<N>/design_manifest.json
"""
from __future__ import annotations

import hashlib
import json
import math
import subprocess
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
UNITS = HERE.parent
PROJECT = UNITS.parents[1]
sys.path.insert(0, str(PROJECT / "production" / "tileset" / "pipeline"))
from voxcore.vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

OUT = UNITS / "generated_towers_v4_towerlike"
GLB = PROJECT / "production" / "exports" / "claude_towers_v4_towerlike"
DATA = json.loads((PROJECT / "data" / "tower_bodies_v2.json").read_text())
CELL = 4
RUNE_LIFT = 0.4

# --- palette indices. 1-31 reused from v3 (stone greys, wood, metal, accents).
S, L, GR, D, K = 1, 2, 3, 4, 5
WOOD, WOOD_D, METAL = 6, 7, 8
GREEN, GREEN_D, GOLD, GOLD_D = 9, 10, 11, 12
BLUE, BLUE_D, WHITE, RED = 13, 14, 15, 16
GLOW, SKY, TRUNK = 17, 18, 19

# Function-accent indices (user-specified, accent-only).
HUNTER_AMBER = 32      # warm focused amber/gold
RICOCHET_YEL = 33      # pale yellow / reflective energy
PRISM_WHT = 34         # soft white / cream crystal
BELL_VIO = 35          # violet / echo pulse
PIERCER_ORG = 36       # orange-gold / directional strike
MARKER_GOLD = 37       # pale gold / signal beacon
RESONANCE_PULSE = 38   # neutral stone with subtle pulse aura
HARVEST_GRN = 39       # pale green / death-burst energy
TRAPPER_BRN = 40       # earthy brown + muted glow
SENTINEL_BLU = 41      # cool pale blue / defensive core
RHYTHM_RED = 42        # red / cadence power
CURRENT_ICE = 43       # icy light blue / slowing energy
DISRUPTOR_MAG = 44     # pink-magenta / disruption energy
EXECUTIONER_COR = 45   # coral-orange / finishing strike

PAL = {
    S: "#807E8A", L: "#8F8C97", GR: "#777483", D: "#5E5B6C", K: "#222222",
    WOOD: "#6E4A28", WOOD_D: "#4E3218", METAL: "#E3DACB",
    GREEN: "#2D7E3A", GREEN_D: "#1F5E2A", GOLD: "#E0A21E", GOLD_D: "#C2801C",
    BLUE: "#2D5E9E", BLUE_D: "#1F4478", WHITE: "#F4F1E8", RED: "#C21F2A",
    GLOW: "#FF00FF", SKY: "#5C9BE0", TRUNK: "#8E5634",
    HUNTER_AMBER: "#C98A1E", RICOCHET_YEL: "#F2E37E", PRISM_WHT: "#F5F1E2",
    BELL_VIO: "#9A7ECC", PIERCER_ORG: "#E89C2E", MARKER_GOLD: "#ECD97E",
    RESONANCE_PULSE: "#B9B6B8", HARVEST_GRN: "#8FC97E", TRAPPER_BRN: "#8E6B4A",
    SENTINEL_BLU: "#8FB3D9", RHYTHM_RED: "#C94E4E", CURRENT_ICE: "#9EC7E3",
    DISRUPTOR_MAG: "#C97EC9", EXECUTIONER_COR: "#E88A6E",
}
VAR_D, VAR_L, AO = 32, 64, 96

IDLE_MASK: dict[tuple[str, int], np.ndarray] = {}
IDLE_FROM: dict[tuple[str, int], int] = {}
SOCKET: dict[tuple[str, int], int] = {}
SIGNATURES: dict[tuple[str, int], dict] = {}

ROLE = {
    "hunter": "focus / repeated single-target hits",
    "ricochet": "bounce / chained targets",
    "prism": "split / shared damage",
    "bell": "echo / delayed repeat",
    "piercer": "pierce / line hit",
    "marker": "mark / target takes extra damage",
    "resonance": "aura / attack-speed radius",
    "harvest": "death_wave / splash on kill",
    "trapper": "traps / timed ground traps",
    "sentinel": "proximity / strong near castle",
    "rhythm": "every 4th hit is stronger",
    "current": "slow_tile / capped slow",
    "disruptor": "disrupt / heal-cut + armour-break",
    "executioner": "execute / low-HP finisher",
}


# ---------------------------------------------------------------- palette / cleanup
def _hex(h: str, f: float = 1.0) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return tuple(min(255, max(0, round(int(h[i:i + 2], 16) * f))) for i in (0, 2, 4)) + (255,)


def palette() -> list[tuple[int, int, int, int]]:
    pal = [(75, 75, 75, 255)] * 255
    for k, h in PAL.items():
        pal[k - 1] = _hex(h)
        if k != GLOW:
            pal[k + VAR_D - 1] = _hex(h, 0.95)
            pal[k + VAR_L - 1] = _hex(h, 1.05)
            pal[k + AO - 1] = _hex(h, 0.84)
    return pal


def surface_life(v: np.ndarray) -> np.ndarray:
    """Small deterministic tone patches + corner/underside shade.

    X/Y mirror symmetric (hash uses distance from centre). GLOW never varies.
    """
    occ = v > 0
    X, Y, Z = np.meshgrid(np.arange(v.shape[0]), np.arange(v.shape[1]), np.arange(v.shape[2]), indexing="ij")
    mx = np.minimum(X, v.shape[0] - 1 - X)
    my = np.minimum(Y, v.shape[1] - 1 - Y)
    h = ((mx // 2) * 73856093 ^ (my // 2) * 19349663 ^ (Z // 2) * 83492791) % 7
    out = v.copy()
    base = (v > 0) & (v != GLOW) & (v < 32)
    out[base & (h <= 1)] = v[base & (h <= 1)] + VAR_D
    out[base & (h >= 5)] = v[base & (h >= 5)] + VAR_L
    pad = np.pad(occ, 1)
    n = np.zeros(v.shape, int)
    for dx, dy, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
        n += pad[1 + dx:1 + dx + v.shape[0], 1 + dy:1 + dy + v.shape[1], 1 + dz:1 + dz + v.shape[2]]
    above_free = ~pad[1:-1, 1:-1, 2:]
    side_cover = np.zeros(v.shape[:2] + (v.shape[2],), int)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        side_cover += pad[1 + dx:1 + dx + v.shape[0], 1 + dy:1 + dy + v.shape[1], 2:]
    corner = base & (n == 5) & above_free & (side_cover >= 1)
    under = base & ~pad[1:-1, 1:-1, :-2] & (Z > 0)
    out[corner | under] = v[corner | under] + AO
    return out


# ---------------------------------------------------------------- coarse voxel primitives
def box(v: np.ndarray, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, c: int) -> None:
    v[max(0, x0):x1, max(0, y0):y1, max(0, z0):z1] = c


def cells(v: np.ndarray, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, c: int) -> None:
    """Fill 4x4x4 grid cells [x0,x1) x [y0,y1) x [z0,z1). Model is 10x10 cells."""
    box(v, x0 * CELL, x1 * CELL, y0 * CELL, y1 * CELL, z0 * CELL, z1 * CELL, c)


def ccells(v: np.ndarray, half: int, z0: int, z1: int, c: int) -> None:
    cells(v, 5 - half, 5 + half, 5 - half, 5 + half, z0, z1, c)


def cring(v: np.ndarray, half: int, inner: int, z0: int, z1: int, c: int) -> None:
    ccells(v, half, z0, z1, c)
    if inner > 0:
        cells(v, 5 - inner, 5 + inner, 5 - inner, 5 + inner, z0, z1, 0)


def ccorners(v: np.ndarray, half: int, size: int, z0: int, z1: int, c: int) -> None:
    for x0 in (5 - half, 5 + half - size):
        for y0 in (5 - half, 5 + half - size):
            cells(v, x0, x0 + size, y0, y0 + size, z0, z1, c)


def csides(v: np.ndarray, half: int, width: int, depth: int, z0: int, z1: int, c: int) -> None:
    w0, w1 = 5 - width // 2, 5 + (width + 1) // 2
    cells(v, 5 - half, 5 - half + depth, w0, w1, z0, z1, c)
    cells(v, 5 + half - depth, 5 + half, w0, w1, z0, z1, c)
    cells(v, w0, w1, 5 - half, 5 - half + depth, z0, z1, c)
    cells(v, w0, w1, 5 + half - depth, 5 + half, z0, z1, c)


def side_pairs(v: np.ndarray, half: int, off: int, width: int, depth: int,
               z0: int, z1: int, c: int) -> None:
    a0, a1 = 5 - off - width, 5 - off
    b0, b1 = 5 + off, 5 + off + width
    d0, d1 = 5 - half, 5 - half + depth
    e0, e1 = 5 + half - depth, 5 + half
    cells(v, d0, d1, a0, a1, z0, z1, c)
    cells(v, d0, d1, b0, b1, z0, z1, c)
    cells(v, e0, e1, a0, a1, z0, z1, c)
    cells(v, e0, e1, b0, b1, z0, z1, c)
    cells(v, a0, a1, d0, d1, z0, z1, c)
    cells(v, b0, b1, d0, d1, z0, z1, c)
    cells(v, a0, a1, e0, e1, z0, z1, c)
    cells(v, b0, b1, e0, e1, z0, z1, c)


def top_band(v: np.ndarray, stones: tuple[int, ...] = (S,), band: int = L) -> None:
    occ = v > 0
    above = np.zeros_like(occ)
    above[:, :, :-1] = occ[:, :, 1:]
    for c in stones:
        v[(v == c) & ~above] = band


def rune_bowl(v: np.ndarray, half_cells: int, z_cell: int) -> None:
    cells(v, 5 - half_cells, 5 + half_cells, 5 - half_cells, 5 + half_cells, z_cell - 1, z_cell, D)
    lo = (5 - half_cells) * CELL + 2
    hi = (5 + half_cells) * CELL - 2
    box(v, lo, hi, lo, hi, z_cell * CELL - 1, z_cell * CELL, GLOW)
    v[lo - 2:hi + 2, lo - 2:hi + 2, z_cell * CELL:] = 0


def trim(v: np.ndarray) -> np.ndarray:
    zs = np.nonzero(v.any(axis=(0, 1)))[0]
    return v[:, :, :int(zs.max()) + 1]


def socket_floor(full: np.ndarray) -> int:
    centre = full[14:26, 14:26, :]
    gz = np.nonzero((centre == GLOW).any(axis=(0, 1)))[0]
    return int(gz.max()) + 1 if gz.size else int(full.shape[2])


def mirror_ok(v: np.ndarray) -> bool:
    return np.array_equal(v, np.flip(v, 0)) and np.array_equal(v, np.flip(v, 1))


def base_plate_and_plinth(v: np.ndarray, g: int, stone: int = S) -> None:
    """Original standard tower language: thick stone plate + light band edge +
    stepped plinth. Returns the top z of the plinth (where the column starts)."""
    ccells(v, 5, 0, 1, stone)                        # thick stone base plate
    ring(v, 20, 18, 3, 4, L)                          # light band on plate edge (matches original)
    plinth = 4 + (1 if g >= 3 else 0)                # plinth height in cells
    ccells(v, 4, 1, plinth, stone)                   # stepped plinth
    return plinth


def ring(v: np.ndarray, half_out: int, half_in: int, z0: int, z1: int, c: int, cx: int = 20, cy: int = 20) -> None:
    sl = v[cx - half_out:cx + half_out, cy - half_out:cy + half_out, z0:z1]
    inner = np.zeros(sl.shape[:2], bool)
    o = half_out - half_in
    inner[o:2 * half_out - o, o:2 * half_out - o] = True
    for z in range(sl.shape[2]):
        sl[:, :, z][~inner] = c


def idle_from(v: np.ndarray, fn) -> np.ndarray:
    w = np.zeros_like(v)
    fn(w)
    v[w > 0] = w[w > 0]
    return w > 0


def finish(v: np.ndarray, body: str, g: int, mask: np.ndarray) -> np.ndarray:
    top_band(v)
    IDLE_MASK[(body, g)] = mask
    return surface_life(v)


# ---------------------------------------------------------------- 14 tower-like bodies
def hunter(g: int) -> np.ndarray:
    """focus: narrowing observation spire with stacked focus rings and an amber crown frame."""
    v = np.zeros((40, 40, 72), np.uint8)
    plinth_top = base_plate_and_plinth(v, g)
    col_h = 6 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)     # column cells
    ccells(v, 3, plinth_top, plinth_top + col_h, S)             # central column body
    head = plinth_top + col_h
    ccells(v, 2, head, head + 1, S)                              # narrower neck
    ccells(v, 2, head + 1, head + 2, HUNTER_AMBER)               # amber focus ring

    def moving(w):
        ccorners(w, 3, 1, head + 2, head + 4, HUNTER_AMBER)      # crown frame corners
        cring(w, 3, 2, head + 4, head + 5, HUNTER_AMBER)         # crown ring
        if g >= 4:
            ccorners(w, 3, 1, head + 5, head + 6, HUNTER_AMBER)
        if g >= 5:
            cring(w, 2, 1, head + 6, head + 7, GLOW)

    rune_bowl(v, 2, head)
    return finish(v, "hunter", g, idle_from(v, moving))


def ricochet(g: int) -> np.ndarray:
    """bounce: column with four diagonal prong arms and a pale-yellow reflective crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    plinth_top = base_plate_and_plinth(v, g)
    col_h = 5 + (1 if g >= 3 else 0)
    ccells(v, 2, plinth_top, plinth_top + col_h, S)              # central column body
    head = plinth_top + col_h
    ccells(v, 2, head, head + 1, RICOCHET_YEL)                   # crown base

    def moving(w):
        side_pairs(w, 5, 1, 2, 1, head, head + 3, RICOCHET_YEL)  # four diagonal prong pairs
        if g >= 3:
            side_pairs(w, 5, 2, 2, 1, head + 3, head + 5, RICOCHET_YEL)
        if g >= 5:
            cring(w, 5, 4, head + 5, head + 6, GLOW)

    rune_bowl(v, 2, head)
    return finish(v, "ricochet", g, idle_from(v, moving))


def prism(g: int) -> np.ndarray:
    """split: column with four tall corner crystal pillars and a soft-white crystal cap."""
    v = np.zeros((40, 40, 72), np.uint8)
    plinth_top = base_plate_and_plinth(v, g)
    ccells(v, 2, plinth_top, plinth_top + 3, S)                  # short central column body
    h = 6 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccorners(v, 4, 2, plinth_top + 3, plinth_top + 3 + h, PRISM_WHT)  # four corner pillars

    def moving(w):
        ccorners(w, 4, 2, plinth_top + 3, plinth_top + 3 + h, PRISM_WHT)
        if g >= 3:
            cring(w, 5, 4, plinth_top + 3 + h, plinth_top + 3 + h + 1, PRISM_WHT)
        if g >= 5:
            cring(w, 5, 3, plinth_top + 3 + h + 1, plinth_top + 3 + h + 2, GLOW)

    socket_z = plinth_top + 3 + h + 1
    rune_bowl(v, 2, socket_z)
    return finish(v, "prism", g, idle_from(v, moving))


def bell(g: int) -> np.ndarray:
    """echo: column with flared bell mouth and violet echo rings."""
    v = np.zeros((40, 40, 72), np.uint8)
    plinth_top = base_plate_and_plinth(v, g)
    col_h = 5 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccells(v, 3, plinth_top, plinth_top + col_h, S)              # central column body
    head = plinth_top + col_h
    ccells(v, 4, head, head + 1, S)                              # bell shoulder
    ccells(v, 4, head + 1, head + 2, BELL_VIO)                   # bell mouth rim

    def moving(w):
        cring(w, 4, 3, head, head + 1, BELL_VIO)                 # inner echo ring
        if g >= 3:
            cring(w, 5, 4, head + 1, head + 2, BELL_VIO)         # wider outer ring
        if g >= 5:
            cring(w, 5, 3, head + 2, head + 3, GLOW)

    rune_bowl(v, 3, head + 1)
    return finish(v, "bell", g, idle_from(v, moving))


def piercer(g: int) -> np.ndarray:
    """pierce: tall column with four directional blade slabs and an orange crossbar crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    plinth_top = base_plate_and_plinth(v, g)
    col_h = 7 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccells(v, 2, plinth_top, plinth_top + col_h, S)              # central column body
    head = plinth_top + col_h
    ccells(v, 2, head, head + 1, PIERCER_ORG)                    # crown base

    def moving(w):
        side_pairs(w, 5, 1, 2, 3, head, head + 2, PIERCER_ORG)   # four blade slabs
        if g >= 3:
            side_pairs(w, 5, 2, 3, 1, head + 2, head + 4, PIERCER_ORG)
        if g >= 5:
            cring(w, 5, 4, head + 4, head + 5, GLOW)

    rune_bowl(v, 2, head)
    return finish(v, "piercer", g, idle_from(v, moving))


def marker(g: int) -> np.ndarray:
    """mark: column with an open signal lantern frame and pale-gold beacon crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    plinth_top = base_plate_and_plinth(v, g)
    col_h = 6 + (1 if g >= 3 else 0)
    ccells(v, 3, plinth_top, plinth_top + col_h, S)              # central column body
    head = plinth_top + col_h
    ccorners(v, 3, 1, head, head + 3, S)                         # lantern corner posts
    ccells(v, 2, head + 3, head + 4, MARKER_GOLD)                # beacon top

    def moving(w):
        ccorners(w, 3, 1, head, head + 3, MARKER_GOLD)           # lantern frame turns
        cring(w, 3, 2, head + 3, head + 4, MARKER_GOLD)          # beacon ring
        if g >= 4:
            cring(w, 4, 3, head + 4, head + 5, GLOW)
        if g >= 5:
            ccells(w, 2, head + 5, head + 6, GOLD)

    rune_bowl(v, 2, head)
    return finish(v, "marker", g, idle_from(v, moving))


def resonance(g: int) -> np.ndarray:
    """aura: wide solid column with tiered sections and a neutral stone pulse crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    levels = 3 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    z = 1
    for k in range(levels):
        half = 5 - k
        ccells(v, half, z, z + 1, S if k % 2 == 0 else D)        # tiered stone body
        z += 1
    ccells(v, 2, z, z + 1, D)
    socket_z = z + 1
    rune_bowl(v, 2, socket_z)

    def moving(w):
        ccells(w, 3, z, z + 1, RESONANCE_PULSE)                  # top tier pulses
        cring(w, 4, 3, z, z + 1, RESONANCE_PULSE)
        if g >= 5:
            cring(w, 5, 4, z + 1, z + 2, GLOW)

    return finish(v, "resonance", g, idle_from(v, moving))


def harvest(g: int) -> np.ndarray:
    """death_wave: column with a raised basin bowl and pale-green burst crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    ccells(v, 4, 1, 2, S)
    col_h = 3
    ccells(v, 3, 2, 2 + col_h, S)                                # central column body
    head = 2 + col_h
    cring(v, 4, 3, head, head + 1, HARVEST_GRN)                  # basin rim
    ccells(v, 3, head + 1, head + 2, HARVEST_GRN)                # basin bowl

    def moving(w):
        csides(w, 5, 2, 1, head + 2, head + 3, HARVEST_GRN)      # spreading rim plates
        if g >= 3:
            ccorners(w, 5, 2, head + 2, head + 3, HARVEST_GRN)
        if g >= 5:
            csides(w, 5, 4, 1, head + 3, head + 4, GLOW)

    rune_bowl(v, 3, head + 1)
    return finish(v, "harvest", g, idle_from(v, moving))


def trapper(g: int) -> np.ndarray:
    """traps: column with paired jaw blocks and an earthy brown trap crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, WOOD_D)
    ccells(v, 3, 1, 3, WOOD)
    col_h = 2
    ccells(v, 2, 3, 3 + col_h, S)                                # central column body
    head = 3 + col_h
    side_pairs(v, 5, 1, 2, 1, head, head + 2, TRAPPER_BRN)       # jaw blocks

    def moving(w):
        side_pairs(w, 5, 2, 3, 1, head + 2, head + 4, TRAPPER_BRN)  # jaws snap
        if g >= 4:
            side_pairs(w, 5, 1, 2, 1, head + 4, head + 5, GOLD)
        if g >= 5:
            side_pairs(w, 5, 2, 3, 1, head + 4, head + 5, GLOW)

    rune_bowl(v, 2, head)
    return finish(v, "trapper", g, idle_from(v, moving))


def sentinel(g: int) -> np.ndarray:
    """proximity: bastion column with four corner keeps and a cool-blue defensive core."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    wall = 3 + (1 if g >= 2 else 0)
    cring(v, 5, 3, 1, wall, S)
    keep = wall + 1 + (2 if g >= 4 else 0)
    ccorners(v, 5, 3, 1, keep, S)                                # corner keeps
    ccells(v, 2, 1, wall + 1, S)                                 # central column body
    head = wall + 1
    ccorners(v, 3, 2, head, head + 2, SENTINEL_BLU)              # keep crowns

    def moving(w):
        ccorners(w, 5, 3, head, head + 2, SENTINEL_BLU)          # keeps rise/fall
        cring(w, 5, 4, head + 2, head + 3, SENTINEL_BLU)         # defensive core ring
        if g >= 5:
            cring(w, 4, 3, head + 3, head + 4, GLOW)

    rune_bowl(v, 2, head + 1)
    return finish(v, "sentinel", g, idle_from(v, moving))


def rhythm(g: int) -> np.ndarray:
    """rhythm: column with alternating drum stack and a red beating top crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    if g >= 2:
        ccorners(v, 5, 2, 1, 2, S)
    layers = 3 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    z = 1
    for i in range(layers):
        ccells(v, 5 if i % 2 == 0 else 3, z, z + 1, RED if i % 2 == 0 else S)
        z += 1
    head = z
    ccells(v, 4, head, head + 1, RHYTHM_RED)                     # top drum crown

    def moving(w):
        ccells(w, 4, head, head + 2, RHYTHM_RED)                 # top drum beats
        cring(w, 5, 4, head + 2, head + 3, RHYTHM_RED)
        if g >= 5:
            cring(w, 4, 3, head + 3, head + 4, GLOW)

    rune_bowl(v, 2, head + 1)
    return finish(v, "rhythm", g, idle_from(v, moving))


def current(g: int) -> np.ndarray:
    """slow_tile: column with side flow fins and an icy light-blue cap crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    cring(v, 5, 4, 1, 2, S)
    ccells(v, 4, 1, 2, SKY)
    col_h = 3
    ccells(v, 2, 2, 2 + col_h, S)                                # central column body
    head = 2 + col_h
    csides(v, 5, 2, 2, head, head + 1, CURRENT_ICE)              # flow fins

    def moving(w):
        csides(w, 5, 2, 2, head + 1, head + 3, CURRENT_ICE)      # fins flow
        if g >= 3:
            cring(w, 5, 4, head + 3, head + 4, CURRENT_ICE)
        if g >= 5:
            cring(w, 4, 3, head + 4, head + 5, GLOW)

    rune_bowl(v, 2, head)
    return finish(v, "current", g, idle_from(v, moving))


def disruptor(g: int) -> np.ndarray:
    """disrupt: column with cracked top and floating pink-magenta shard crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, D)
    ccells(v, 4, 1, 2, D)
    col_h = 5 + (1 if g >= 3 else 0)
    ccells(v, 2, 2, 2 + col_h, D)                                # central column body
    head = 2 + col_h
    cring(v, 3, 2, head, head + 1, DISRUPTOR_MAG)                # cracked top ring

    def moving(w):
        ccorners(w, 5, 2, head + 1, head + 3, DISRUPTOR_MAG)     # floating shards
        cring(w, 4, 3, head + 1, head + 2, GLOW)
        if g >= 5:
            ccorners(w, 5, 1, head + 2, head + 4, GOLD)

    rune_bowl(v, 2, head + 1)
    return finish(v, "disruptor", g, idle_from(v, moving))


def executioner(g: int) -> np.ndarray:
    """execute: column with blade slabs and a coral-orange finishing crown."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, D)
    ccells(v, 4, 1, 2, D)
    col_h = 6 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccells(v, 2, 2, 2 + col_h, D)                                # central column body
    head = 2 + col_h
    ccorners(v, 3, 2, head, head + 2, EXECUTIONER_COR)           # blade slabs

    def moving(w):
        ccorners(w, 5, 2, head, head + 3, EXECUTIONER_COR)       # blades rise/fall
        cring(w, 5, 3, head + 3, head + 4, EXECUTIONER_COR)      # crown crossbar
        if g >= 5:
            cring(w, 4, 2, head + 4, head + 5, GLOW)

    rune_bowl(v, 2, head + 2)
    return finish(v, "executioner", g, idle_from(v, moving))


MODELS = {
    "hunter": hunter, "ricochet": ricochet, "prism": prism, "bell": bell,
    "piercer": piercer, "marker": marker, "resonance": resonance, "harvest": harvest,
    "trapper": trapper, "sentinel": sentinel, "rhythm": rhythm, "current": current,
    "disruptor": disruptor, "executioner": executioner,
}


# ---------------------------------------------------------------- validation / export
def signature(v: np.ndarray) -> dict:
    occ = v > 0
    zmax = int(np.nonzero(occ.any(axis=(0, 1)))[0].max()) + 1
    profile = [int(np.count_nonzero(occ[:, :, z:z + CELL])) for z in range(0, zmax, CELL)]
    return {
        "height_cells": math.ceil(zmax / CELL),
        "footprint_cells": int(np.count_nonzero(occ.any(axis=2))),
        "volume_cells": round(int(np.count_nonzero(occ)) / (CELL ** 3), 1),
        "layer_profile_voxels": profile,
    }


def write_part(path: Path, v: np.ndarray, name: str, dest: Path) -> None:
    sc = Scene(models=[v], instances=[Instance(0, bottom_translation(v.shape), name=name)],
               palette=palette(), layers=[{"_name": name}],
               notes=[f"RuneCraft tower body v4 {name} (tower archetype, function-derived)"])
    write_vox(path, sc, overwrite=True)
    subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"),
                    str(path), str(dest / f"{name}.glb"), "--kind", "tower"],
                   check=True, capture_output=True, text=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rev = 1
    while (GLB / f"r{rev}").exists():
        rev += 1
    dest = GLB / f"r{rev}"
    dest.mkdir(parents=True)

    for body, fn in MODELS.items():
        for g in range(1, 6):
            IDLE_MASK.clear()
            raw = fn(g)
            full = trim(raw)
            assert mirror_ok(full), f"{body} g{g}: full model is not X/Y symmetric"
            mask = IDLE_MASK[(body, g)][:, :, :full.shape[2]]
            assert mirror_ok(mask), f"{body} g{g}: idle mask is not X/Y symmetric"
            zs = np.nonzero(mask.any(axis=(0, 1)))[0]
            IDLE_FROM[(body, g)] = int(zs.min()) if zs.size else full.shape[2]
            base_part = full.copy()
            base_part[mask] = 0
            idle_part = full.copy()
            idle_part[~mask] = 0
            assert np.count_nonzero(base_part) > 0, f"{body} g{g}: empty base"
            assert np.count_nonzero(idle_part) > 0, f"{body} g{g}: empty idle part"
            assert mirror_ok(base_part) and mirror_ok(idle_part), f"{body} g{g}: split part not symmetric"
            SOCKET[(body, g)] = socket_floor(full)
            SIGNATURES[(body, g)] = signature(full)

            for name, part in ((f"{body}_g{g}", base_part), (f"{body}_g{g}_idle", idle_part)):
                write_part(OUT / f"{name}.vox", part, name, dest)
            print(f"{body:12s} G{g}  h={full.shape[2]:3d}  idle_z={IDLE_FROM[(body, g)]:3d}  "
                  f"socket={SOCKET[(body, g)]:3d}  ok")

    meta = {
        f"{b}_g{g}": {
            "idle_y": round(IDLE_FROM[(b, g)] * 0.04, 4),
            "rune_y": round(SOCKET[(b, g)] * 0.04 + RUNE_LIFT, 4),
        }
        for b in MODELS for g in range(1, 6)
    }
    (dest / "bodies_meta.json").write_text(json.dumps({
        "doc": "functional v4 tower-like: idle part heights + rune float height (model units)",
        "models": meta,
    }, indent=1))

    manifest = {
        "version": 4,
        "source_rule": "silhouette derived ONLY from the tower mechanic, rebuilt on the original "
                       "standard tower archetype (base plate -> plinth -> column -> head). "
                       "No visual reference to previous tower models.",
        "source_sha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        "data_sha256": hashlib.sha256((PROJECT / "data/tower_bodies_v2.json").read_bytes()).hexdigest(),
        "grid": {"cells": 10, "cell_voxels": CELL, "unit_per_voxel": 0.04, "symmetry": "mirror X and Y"},
        "bodies": {
            b: {
                "en": DATA["bodies"][b]["en"], "tr": DATA["bodies"][b]["tr"],
                "mechanic": DATA["bodies"][b]["mechanic"], "function": ROLE[b],
                "g1": SIGNATURES[(b, 1)], "g5": SIGNATURES[(b, 5)],
            }
            for b in MODELS
        },
    }
    (dest / "design_manifest.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False))

    keys = [(SIGNATURES[(b, 5)]["height_cells"], SIGNATURES[(b, 5)]["footprint_cells"],
             SIGNATURES[(b, 5)]["volume_cells"]) for b in MODELS]
    dupes = {k for k in keys if keys.count(k) > 1}
    if dupes:
        print("WARNING duplicate coarse silhouette signatures:", dupes)
    else:
        print("All 14 G5 coarse silhouette signatures are distinct.")
    print("GLBs + manifest ->", dest)


if __name__ == "__main__":
    main()
