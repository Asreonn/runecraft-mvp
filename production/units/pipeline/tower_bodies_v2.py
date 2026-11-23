#!/usr/bin/env python3
"""RuneCraft tower bodies v2 (VN3-6a, Claude, 2026-11-18): Hunter and Sentinel, G1-G5 each.

  python3 production/units/pipeline/tower_bodies_v2.py

Built from the approved standard tower's own language (production/vox/final/standartTower.vox, read only): 40x40
base plate with a light top band, stepped plinth, a shaft with dark corner grooves, a wider head whose centre is an
open dark bowl (the floating rune's spot stays EMPTY), chunky merlons; the same four stone greys. Each body has its
own silhouette (Hunter: tall slender lookout + crossbow; Sentinel: low wide bastion + big shield) and every grade adds
a visible mass (G2 bands/buttresses, G3 wider head, G4 corner frame, G5 a distinct crown), never particles.
Writes production/units/generated_towers_v2/<body>_g<N>.vox and GLBs + receipts to production/exports/claude_towers_v2/r<N>/.
Nothing is copied to assets/ (that needs the user's approval). Z up, +X front, 0.04 unit/voxel.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

import numpy as np

UNITS = Path(__file__).resolve().parents[1]
PROJECT = UNITS.parents[1]
sys.path.insert(0, str(PROJECT / "production" / "tileset" / "pipeline"))
from voxcore.vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

OUT = UNITS / "generated_towers_v2"
GLB = PROJECT / "production" / "exports" / "claude_towers_v2"

# palette index -> colour. 1-5 are the standard tower's stone greys (same meaning).
S, L, GR, D, K = 1, 2, 3, 4, 5            # stone, light band, groove, dark bowl, near black
WOOD, WOOD_D, METAL = 6, 7, 8
GLOW = 17
SKY, TRUNK = 18, 19
IDLE_MASK: dict = {}          # (body, grade) -> bool mask of the idle part (overrides IDLE_FROM)
GREEN, GREEN_D, GOLD, GOLD_D = 9, 10, 11, 12
BLUE, BLUE_D, WHITE, RED = 13, 14, 15, 16
PAL = {
    # v5: only the game's own palette (castle.vox stone / blue / wood / gold, tree greens); towers are lightened 42%
    # v7: the standard tower's own stone greys; accents from the game palette, deep (towers are tinted 42% light)
    S: "#807E8A", L: "#8F8C97", GR: "#777483", D: "#5E5B6C", K: "#222222",
    WOOD: "#6E4A28", WOOD_D: "#4E3218", METAL: "#E3DACB",
    GREEN: "#2D7E3A", GREEN_D: "#1F5E2A", GOLD: "#E0A21E", GOLD_D: "#C2801C",
    BLUE: "#2D5E9E", BLUE_D: "#1F4478", WHITE: "#F4F1E8", RED: "#C21F2A",
    GLOW: "#FF00FF",
    18: "#5C9BE0", 19: "#8E5634",   # castle light blue (crystal / water), tree trunk
    # structure reference set (user, 2026-11-19): light lavender-grey stone, moss, warm wood, purple, cyan rune glow
    20: "#8F8A99", 21: "#B4AEBB", 22: "#6E6878", 23: "#6B9A3A", 24: "#4E7A2C", 25: "#7A4E30", 26: "#5A3820",
    27: "#7E4FC9", 28: "#A57BE8", 29: "#5FE3F0", 30: "#C0443A", 31: "#F2C14E",   # reserved marker: the game's tower shader paints it in the socketed rune's colour (emissive)
}


# v8 surface life (user: "they look empty"): every base colour k gets tone variants inside the same block —
# k (base), k+32 (-5%), k+64 (+5%) — and an occlusion shade k+96 (-16%) for voxels in inner corners / undersides.
# The variation is per voxel but small, so big blocks stay big; GLOW never varies.
VAR_D, VAR_L, AO = 32, 64, 96


def _hex(h, f=1.0):
    h = h.lstrip("#")
    return tuple(min(255, max(0, round(int(h[i:i + 2], 16) * f))) for i in (0, 2, 4)) + (255,)


def palette():
    pal = [(75, 75, 75, 255)] * 255
    for k, h in PAL.items():
        pal[k - 1] = _hex(h)
        if k != GLOW:
            pal[k + VAR_D - 1] = _hex(h, 0.95)
            pal[k + VAR_L - 1] = _hex(h, 1.05)
            pal[k + AO - 1] = _hex(h, 0.84)
    return pal


def surface_life(v):
    """Tone variation (deterministic hash of the voxel position) + baked occlusion on exposed voxels."""
    occ = v > 0
    X, Y, Z = np.meshgrid(np.arange(v.shape[0]), np.arange(v.shape[1]), np.arange(v.shape[2]), indexing="ij")
    h = ((X // 2) * 73856093 ^ (Y // 2) * 19349663 ^ (Z // 2) * 83492791) % 7     # 2-voxel tone patches
    out = v.copy()
    base = (v > 0) & (v != GLOW) & (v < 32)
    out[base & (h <= 1)] = v[base & (h <= 1)] + VAR_D
    out[base & (h >= 5)] = v[base & (h >= 5)] + VAR_L
    # occlusion: count the 6 axis neighbours + the voxel diagonally above; inner corners and the row under an
    # overhang get the dark shade (symmetric operator, so the 4-fold symmetry survives)
    pad = np.pad(occ, 1)
    n = np.zeros(v.shape, int)
    for dx, dy, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
        n += pad[1 + dx:1 + dx + v.shape[0], 1 + dy:1 + dy + v.shape[1], 1 + dz:1 + dz + v.shape[2]]
    above_free = ~pad[1:-1, 1:-1, 2:]
    side_cover = 0
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        side_cover = side_cover + pad[1 + dx:1 + dx + v.shape[0], 1 + dy:1 + dy + v.shape[1], 2:]
    corner = base & (n == 5) & above_free & (side_cover >= 1)          # exposed top voxel next to a taller wall
    under = base & ~pad[1:-1, 1:-1, :-2] & (Z > 0)                    # underside of an overhang
    out[corner | under] = v[corner | under] + AO
    return out


def box(v, x0, x1, y0, y1, z0, z1, c):
    v[max(x0, 0):x1, max(y0, 0):y1, max(z0, 0):z1] = c


def cbox(v, cx, cy, half_x, half_y, z0, z1, c):
    """Box centred on (cx, cy) in voxel-edge coordinates (cx = 20 is the model centre)."""
    box(v, cx - half_x, cx + half_x, cy - half_y, cy + half_y, z0, z1, c)


def ring(v, half_out, half_in, z0, z1, c, cx=20, cy=20):
    """Square ring (walls) around the centre: outer half-size, inner half-size."""
    sl = v[cx - half_out:cx + half_out, cy - half_out:cy + half_out, z0:z1]
    inner = np.zeros(sl.shape[:2], bool)
    o = half_out - half_in
    inner[o:2 * half_out - o, o:2 * half_out - o] = True
    for z in range(sl.shape[2]):
        layer = sl[:, :, z]
        layer[~inner] = c


def merlons(v, half, z0, h, width, c, cx=20, cy=20, gap=None):
    """Chunky merlons on the outer edge of a square of half-size `half` (2 voxels thick)."""
    gap = width if gap is None else gap
    lo, hi = -half, half
    step = width + gap
    for side in range(4):
        p = lo
        while p + width <= hi:
            if side == 0: box(v, cx + lo, cx + lo + 2, cy + p, cy + p + width, z0, z0 + h, c)
            if side == 1: box(v, cx + hi - 2, cx + hi, cy + p, cy + p + width, z0, z0 + h, c)
            if side == 2: box(v, cx + p, cx + p + width, cy + lo, cy + lo + 2, z0, z0 + h, c)
            if side == 3: box(v, cx + p, cx + p + width, cy + hi - 2, cy + hi, z0, z0 + h, c)
            p += step


def corner_posts(v, half, size, z0, z1, c, cx=20, cy=20):
    for sx in (-1, 1):
        for sy in (-1, 1):
            x0 = cx + half - size if sx > 0 else cx - half
            y0 = cy + half - size if sy > 0 else cy - half
            box(v, x0, x0 + size, y0, y0 + size, z0, z1, c)


def pyramid(v, x0, y0, size, z0, c, tip=None):
    """Stepped pyramid cap (2-voxel steps): chunky, never a thin spike."""
    z = z0
    s = size
    while s >= 2:
        o = (size - s) // 2
        box(v, x0 + o, x0 + o + s, y0 + o, y0 + o + s, z, z + 2, c)
        s -= 2
        z += 2
    if tip:
        o = size // 2 - 1
        box(v, x0 + o, x0 + o + 2, y0 + o, y0 + o + 2, z, z + 2, tip)


def grooves(v, half, z0, z1, cx=20, cy=20):
    """The standard tower's dark corner grooves on a square shaft (1 voxel in from each corner)."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            x = cx + half - 2 if sx > 0 else cx - half + 1
            y = cy + half - 2 if sy > 0 else cy - half + 1
            box(v, x, x + 1, y, y + 1, z0, z1, GR)


def base_plate(v):
    box(v, 0, 40, 0, 40, 0, 4, S)
    ring(v, 20, 18, 3, 4, L)                 # light band on the plate's edge, like the standard tower


def bowl(v, half, z_top, depth=2):
    """Open dark bowl at the head's centre: the rune floats above it (nothing above the opening)."""
    cbox(v, 20, 20, half, half, z_top - depth, z_top, D)
    v[20 - half:20 + half, 20 - half:20 + half, z_top:] = 0


# v3 (2026-11-18, user: "middle too thin; towers must be fully symmetric in X and Y; G1 must already look cool;
# big lines, few small details like my tower"): every feature below is placed on all four sides / corners.

def shaft_grooves(v, half, z0, z1):
    """The standard tower's look: on every face two dark vertical grooves set in from the corners."""
    for off in (half - 3, -half + 2):
        box(v, 20 + off, 20 + off + 1, 20 - half, 20 + half, z0, z1, GR)
        box(v, 20 - half, 20 + half, 20 + off, 20 + off + 1, z0, z1, GR)
    cbox(v, 20, 20, half - 1, half - 1, z0, z1, S)          # keep the inside solid (grooves only on the skin)


def corner_blocks(v, half, size, z0, z1, c):
    corner_posts(v, half, size, z0, z1, c)


def side_blocks(v, half, width, z0, z1, c, depth=2):
    """One block centred on each of the four sides (depth from the outer edge)."""
    w = width // 2
    box(v, 20 + half - depth, 20 + half, 20 - w, 20 + w, z0, z1, c)
    box(v, 20 - half, 20 - half + depth, 20 - w, 20 + w, z0, z1, c)
    box(v, 20 - w, 20 + w, 20 + half - depth, 20 + half, z0, z1, c)
    box(v, 20 - w, 20 + w, 20 - half, 20 - half + depth, z0, z1, c)


def roofs(v, half, size, z0, c, tip):
    for sx in (-1, 1):
        for sy in (-1, 1):
            x0 = 20 + half - size if sx > 0 else 20 - half
            y0 = 20 + half - size if sy > 0 else 20 - half
            pyramid(v, x0, y0, size, z0, c, tip=tip)


# v4 (2026-11-18, user: "v3 looks like an ugly copy of my tower; add colour for character"): each body has its own
# material identity from G1. The rune floats at ~51 voxels above the plate: the centre stays <= 44, corners may rise
# around it and frame it.

def planks(v, half, z0, z1, c, dark):
    """Wooden body: solid block with dark horizontal plank seams every 3 voxels on the skin (all four sides)."""
    cbox(v, 20, 20, half, half, z0, z1, c)
    for z in range(z0 + 2, z1, 3):
        ring(v, half, half - 1, z, z + 1, dark)


def castle_roof(v, x0, y0, size, z0, c):
    """The castle's turret head: big 4-voxel-tall steps, 4 narrower each step (12 → 8 → 4), no tip."""
    z = z0
    s_ = size
    while s_ >= 4:
        o = (size - s_) // 2
        box(v, x0 + o, x0 + o + s_, y0 + o, y0 + o + s_, z, z + 4, c)
        s_ -= 4
        z += 4


# v7 (2026-11-19, user: "no round shapes, this is a voxel game; 'no detail' means BIGGER blocks, not no blocks; adopt
# my standard tower's decisions"). Every body is built on a coarse 4x4x4-voxel grid (10x10 cells), so no feature is
# smaller than 4 voxels; the standard tower's language stays: stone plate, grey stone, a lighter band on every
# top face, a dark rune bowl, big merlons. Each body is its own object; accents are big colour blocks.

CELL = 4
IDLE_FROM: dict = {}          # (body, grade) -> first voxel z of the idle-animated part (exported as <name>_idle)


def cells(v, x0, x1, y0, y1, z0, z1, c):
    """Fill grid cells [x0,x1) x [y0,y1) x [z0,z1) (cell = 4 voxels; the model is 10x10 cells)."""
    box(v, x0 * CELL, x1 * CELL, y0 * CELL, y1 * CELL, z0 * CELL, z1 * CELL, c)


def ccells(v, half, z0, z1, c):
    """Centred square of half-size `half` cells."""
    cells(v, 5 - half, 5 + half, 5 - half, 5 + half, z0, z1, c)


def cring(v, half, inner, z0, z1, c):
    ccells(v, half, z0, z1, c)
    if inner > 0:
        cells(v, 5 - inner, 5 + inner, 5 - inner, 5 + inner, z0, z1, 0)


def ccorners(v, half, size, z0, z1, c):
    for x0 in (5 - half, 5 + half - size):
        for y0 in (5 - half, 5 + half - size):
            cells(v, x0, x0 + size, y0, y0 + size, z0, z1, c)


def csides(v, half, width, depth, z0, z1, c):
    """A block in the middle of each side: `width` cells along the side, `depth` cells deep from the edge."""
    w0, w1 = 5 - width // 2, 5 + (width + 1) // 2
    cells(v, 5 - half, 5 - half + depth, w0, w1, z0, z1, c)
    cells(v, 5 + half - depth, 5 + half, w0, w1, z0, z1, c)
    cells(v, w0, w1, 5 - half, 5 - half + depth, z0, z1, c)
    cells(v, w0, w1, 5 + half - depth, 5 + half, z0, z1, c)


def top_band(v, stone=(S,), band=L):
    """The standard tower's lighter top surfaces: every stone voxel with nothing above it."""
    occ = v > 0
    above = np.zeros_like(occ)
    above[:, :, :-1] = occ[:, :, 1:]
    for c in stone:
        v[(v == c) & ~above] = band


def rune_bowl(v, half_cells, z_cell):
    """Bowl one cell deep at the top centre; nothing above it (the rune floats there). Its floor glows in the rune's
    colour (GLOW marker, 1 voxel thick on a dark bed)."""
    cells(v, 5 - half_cells, 5 + half_cells, 5 - half_cells, 5 + half_cells, z_cell - 1, z_cell, D)
    box(v, (5 - half_cells) * CELL + 2, (5 + half_cells) * CELL - 2, (5 - half_cells) * CELL + 2, (5 + half_cells) * CELL - 2,
        z_cell * CELL - 1, z_cell * CELL, GLOW)
    v[(5 - half_cells) * CELL:(5 + half_cells) * CELL, (5 - half_cells) * CELL:(5 + half_cells) * CELL, z_cell * CELL:] = 0


# ---------------------------------------------------------------- Hunter: the Watch Frame
# A square shaft carrying a wide wooden deck; four thick corner posts and a green lintel ring frame the floating rune.

def hunter(g: int):
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)                                      # stone plate (like the standard tower)
    ccells(v, 4, 1, 2, S)                                      # plinth step
    if g >= 2:
        ccorners(v, 5, 2, 1, 3, S)                             # G2: heavy corner feet
    top = 8 + (1 if g >= 3 else 0)                             # deck height in cells
    ccells(v, 3, 2, top - 1, WOOD)                             # wooden shaft, 24 wide
    ccells(v, 4, top - 2, top - 1, GREEN)                      # green collar block under the deck
    ccells(v, 5, top - 1, top, WOOD_D)                         # wide deck
    post = 3 + (1 if g >= 4 else 0)
    ccorners(v, 5, 2, top, top + post, WOOD)                   # four thick posts (8x8 voxels)
    cring(v, 5, 3, top + post, top + post + 1, GREEN if g < 5 else GOLD)   # lintel ring frames the rune
    if g >= 3:
        csides(v, 4, 2, 1, 3, top - 2, GREEN)                  # G3: green banner blocks on every side of the shaft
    if g >= 4:
        ccorners(v, 5, 2, top + post + 1, top + post + 2, S)   # G4: stone blocks crown the four corners
    rune_bowl(v, 3, top)
    top_band(v)
    IDLE_FROM[("hunter", g)] = (top + post) * CELL             # the lintel ring (+ G4 crown blocks) floats and turns
    if g >= 3:                                                 # G3+: the lintel ring's inner face glows in rune colour
        z0, z1 = (top + post) * CELL, (top + post + 1) * CELL
        ring(v, 12, 11, z0 + 1, z1 - 1, GLOW)
    if g >= 5:                                                 # G5: the collar glows too
        ring(v, 17, 16, (top - 2) * CELL + 1, (top - 1) * CELL - 1, GLOW)
    return surface_life(v)


# ---------------------------------------------------------------- Sentinel: the Bulwark
# A low square fort with an open gate in the middle of every side, four corner keeps and a raised rune plinth.

def sentinel(g: int):
    v = np.zeros((40, 40, 56), np.uint8)
    ccells(v, 5, 0, 1, S)                                      # stone plate
    wall = 3 + (1 if g >= 2 else 0)
    cring(v, 5, 3, 1, wall, S)                                 # walls 2 cells thick
    cells(v, 4, 6, 0, 10, 1, wall - 1, 0)                      # open gates through the middle of every side
    cells(v, 0, 10, 4, 6, 1, wall - 1, 0)
    cring(v, 5, 3, wall - 1, wall, BLUE if g < 5 else GOLD)    # blue band block on top of the walls
    if g >= 3:
        cells(v, 4, 6, 0, 10, wall - 1, wall, BLUE if g < 5 else GOLD)   # G3: the gates get lintels
        cells(v, 0, 10, 4, 6, wall - 1, wall, BLUE if g < 5 else GOLD)
    keep = wall + 1 + (2 if g >= 4 else 0)
    ccorners(v, 5, 3, 1, keep, S)                              # four corner keeps, 12x12 voxels
    ccorners(v, 5, 3, keep - 1, keep, BLUE if g < 5 else GOLD)
    for x0 in (0, 7):                                          # big merlons on the keeps (4x4x4 each corner)
        for y0 in (0, 7):
            for dx in (0, 2):
                for dy in (0, 2):
                    cells(v, x0 + dx, x0 + dx + 1, y0 + dy, y0 + dy + 1, keep, keep + 1, S)
    ped = 3 + (1 if g >= 2 else 0)
    ccells(v, 2, 1, ped, S)                                    # raised rune plinth in the courtyard
    rune_bowl(v, 2, ped)                                       # v8: big glowing floor (user: G1/G2 glow too small)
    top_band(v)
    IDLE_FROM[("sentinel", g)] = keep * CELL                   # the keeps' merlons rise and fall
    if g >= 3:                                                 # G3+: a glowing band around the rune plinth
        ring(v, 8, 7, 1 * CELL + 1, ped * CELL - 2, GLOW)
    if g >= 4:                                                 # G4+: the keeps' colour blocks get a glowing seam
        for x0 in (0, 28):
            for y0 in (0, 28):
                box(v, x0 + 1, x0 + 11, y0 + 1, y0 + 11, (keep - 1) * CELL + 1, (keep - 1) * CELL + 3, GLOW)
                box(v, x0 + 2, x0 + 10, y0 + 2, y0 + 10, (keep - 1) * CELL + 1, (keep - 1) * CELL + 3, BLUE if g < 5 else GOLD)
    return surface_life(v)


# ---------------------------------------------------------------- the other twelve bodies (2026-11-19, user approved
# the v7–v9 language: "onayladım"). Same rules: coarse 4x4x4 grid, 4-fold symmetric, standard-tower stone language,
# glowing rune socket, one idle part (mask), no cones / round shapes / stripes / hats.

def _base(v, g, plinth=4):
    ccells(v, 5, 0, 1, S)                                      # stone plate
    ccells(v, plinth, 1, 2, S)                                 # plinth
    if g >= 2:
        ccorners(v, 5, 2, 1, 2 + (1 if g >= 4 else 0), S)      # G2 corner feet (G4 taller)


def _finish(v, body, g, idle):
    top_band(v)
    IDLE_MASK[(body, g)] = idle
    return surface_life(v)


def _idle_from(v, fn):
    """Build the idle part on an empty copy so its voxels are known exactly."""
    w = np.zeros_like(v)
    fn(w)
    v[w > 0] = w[w > 0]
    return w > 0


def ricochet(g):                                               # Sekme: column + four big paddle arms that orbit
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    top = 7 + (1 if g >= 3 else 0)
    ccells(v, 2, 2, top, S)
    ccells(v, 3, top, top + 1, S)
    rune_bowl(v, 2, top + 1)
    acol = GOLD if g >= 5 else BLUE

    def arms(w):
        csides(w, 5, 2, 3, 3, 5, acol)                        # arms reach the model edge (8 wide, 8 tall)
        csides(w, 5, 4 + (2 if g >= 4 else 0), 1, 2, 6, acol) # big paddle at every arm tip (16-24 wide, 16 tall)
        if g >= 3:
            csides(w, 5, 2, 1, 5, 6, GLOW)                    # glowing paddle tops
    m = _idle_from(v, arms)
    return _finish(v, "ricochet", g, m)


def prism(g):                                                  # Prizma: four tall crystal pillars around the socket
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    ccells(v, 3, 2, 3, S)
    rune_bowl(v, 2, 3)
    h = 8 + (1 if g >= 3 else 0) + (1 if g >= 4 else 0)

    def pillars(w):
        ccorners(w, 4, 2, 2, h, SKY)
        if g >= 3:
            ccorners(w, 4, 2, h - 1, h, GLOW)                  # glowing crystal tips (a full cell, not a hat)
        if g >= 5:
            ccorners(w, 4, 2, 4, 5, GOLD)
    m = _idle_from(v, pillars)
    return _finish(v, "prism", g, m)


def bell(g):                                                   # Çan: wide open belfry, big gold bell, rune on the roof
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    t = 4 + (1 if g >= 3 else 0)
    ccells(v, 3, 2, t, S)                                      # tower
    ccells(v, 5, t - 1, t, S)                                  # wide belfry floor
    ccorners(v, 5, 2, t, t + 4, S)                             # four corner posts, whole width
    ccells(v, 5, t + 4, t + 5, WOOD_D)                         # wide flat roof
    rune_bowl(v, 3, t + 5)
    if g >= 4:
        ccells(v, 5, t - 1, t, GOLD if g >= 5 else BLUE)

    def bellblock(w):
        ccells(w, 3, t, t + 1, GOLD)                           # bell mouth, 24 wide
        ccells(w, 2, t + 1, t + 3, GOLD)                       # bell body
        ccells(w, 1, t + 3, t + 4, GLOW if g >= 3 else WOOD_D) # hanger
    m = _idle_from(v, bellblock)
    return _finish(v, "bell", g, m)


def piercer(g):                                                # Delici: a cross of four big lances above the head
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    t = 6 + (1 if g >= 3 else 0)
    ccells(v, 3, 2, t, WOOD)
    ccells(v, 4, t - 1, t, S)
    ccells(v, 3, t, t + 1, S)
    rune_bowl(v, 2, t + 1)

    def lances(w):
        csides(w, 5, 2, 3, t + 1, t + 2, METAL)                # lances from the socket rim to the edge, 8x4
        csides(w, 5, 4, 1, t + 1, t + 2 + (1 if g >= 4 else 0), GOLD if g >= 5 else METAL)   # 16-wide lance heads
    m = _idle_from(v, lances)
    return _finish(v, "piercer", g, m)


def marker(g):                                                 # İşaretçi: lighthouse with a glowing lantern room
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    t = 5 + (1 if g >= 3 else 0)
    ccells(v, 3, 2, t, S)
    ccells(v, 3, 3, 4, RED)                                    # one thick red band
    if g >= 4:
        ccells(v, 3, t - 1, t, RED)
    ccells(v, 3, t, t + 2, GLOW)                               # the lantern room glows in the rune colour
    ccorners(v, 3, 1, t, t + 2, S)                             # lantern corner posts

    def cap(w):
        ccells(w, 4, t + 2, t + 3, GOLD if g >= 5 else S)      # the cap slab turns slowly
    m = _idle_from(v, cap)
    rune_bowl(v, 2, t + 3)
    m[:, :, (t + 2) * CELL:] &= v[:, :, (t + 2) * CELL:] > 0
    return _finish(v, "marker", g, m)


def resonance(g):                                              # Rezonans: central pillar, three floating rings
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    t = 9 + (1 if g >= 3 else 0)
    ccells(v, 2, 2, t, S)
    ccells(v, 3, t, t + 1, S)
    rune_bowl(v, 2, t + 1)

    def rings(w):
        for z in (3, 5, 7) if g < 4 else (3, 5, 7, 9):
            if z < t:
                cring(w, 4, 3, z, z + 1, BLUE if g < 5 else GOLD)
        if g >= 3:
            cring(w, 4, 3, 5, 6, GLOW)
    m = _idle_from(v, rings)
    return _finish(v, "resonance", g, m)


def harvest(g):                                                # Hasat: wide glowing pool, four obelisks, floating stones
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    ccells(v, 4, 1, 3, S)
    cring(v, 5, 3, 3, 4, GREEN if g < 5 else GOLD)             # basin rim
    ccells(v, 3, 2, 3, GLOW)                                   # the pool glows (24x24 voxels)
    v[8:32, 8:32, 12:] = 0
    oh = 6 + (1 if g >= 3 else 0)
    ccorners(v, 5, 2, 1, oh, S)                                # obelisks

    def stones(w):
        ccorners(w, 5, 2, oh + 1, oh + 2, GREEN if g < 4 else GOLD)
    m = _idle_from(v, stones)
    return _finish(v, "harvest", g, m)


def trapper(g):                                                # Tuzakçı: low platform, four big jaw blocks
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, WOOD_D)
    t = 4 + (1 if g >= 3 else 0)
    ccells(v, 3, 1, t, WOOD)
    ccells(v, 2, t, t + 1, S)
    rune_bowl(v, 2, t + 1)
    if g >= 2:
        ccorners(v, 5, 2, 1, 2, S)

    def jaws(w):
        csides(w, 5, 4, 1, 1, 3 + (1 if g >= 4 else 0), METAL if g < 5 else GOLD)
    m = _idle_from(v, jaws)
    return _finish(v, "trapper", g, m)


def rhythm(g):                                                 # Ritim: a stack of wide / narrow drums, the top one beats
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    if g >= 2:
        ccorners(v, 5, 2, 1, 2, S)
    n = 3 + (1 if g >= 3 else 0)
    z = 1
    for k in range(n):
        if k % 2 == 0:
            ccells(v, 5, z, z + 1, RED)                        # wide red drum (40 wide)
        else:
            ccells(v, 3, z, z + 1, S)                          # narrow stone waist (24 wide)
        z += 1

    def drum(w):
        ccells(w, 4, z, z + 2, RED if g < 5 else GOLD)         # the beating top drum, 32 wide, 8 tall
    m = _idle_from(v, drum)
    rune_bowl(v, 3, z + 2)
    m &= v > 0
    return _finish(v, "rhythm", g, m)


def current(g):                                                # Akıntı: fountain with four waterfalls
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    cring(v, 5, 4, 1, 2, S)                                    # lower basin rim
    ccells(v, 4, 1, 2, SKY)                                    # water
    cring(v, 5, 4, 1, 2, S)
    t = 6 + (1 if g >= 3 else 0)
    ccells(v, 2, 1, t, S)                                      # column
    ccells(v, 4, t, t + 1, S)                                  # upper bowl
    rune_bowl(v, 3, t + 1)

    def falls(w):
        csides(w, 4, 2, 1, 2, t, SKY if g < 5 else GOLD)       # four waterfalls
    m = _idle_from(v, falls)
    return _finish(v, "current", g, m)


def disruptor(g):                                              # Bozucu: dark obelisk, four orbiting shards
    v = np.zeros((40, 40, 72), np.uint8)
    _base(v, g)
    t = 8 + (1 if g >= 3 else 0)
    ccells(v, 2, 2, t, D)
    ccells(v, 2, 4, 5, GLOW)                                   # a glowing core block in the obelisk
    ccells(v, 3, t, t + 1, D)
    rune_bowl(v, 2, t + 1)

    def shards(w):
        ccorners(w, 5, 2, 4, 6 + (1 if g >= 4 else 0), D)
        if g >= 3:
            ccorners(w, 5, 2, 5, 6, GLOW)
        if g >= 5:
            ccorners(w, 5, 2, 4, 5, GOLD)
    m = _idle_from(v, shards)
    return _finish(v, "disruptor", g, m)


def executioner(g):                                            # Cellat: tall dark tower, four upright blade slabs
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, D)
    ccells(v, 4, 1, 2, D)
    t = 8 + (1 if g >= 3 else 0)
    ccells(v, 3, 2, t, D)
    ccells(v, 3, 4, 5, RED)
    ccells(v, 4, t, t + 1, D)
    rune_bowl(v, 2, t + 1)

    def blades(w):
        bh = 3 + (1 if g >= 4 else 0)
        csides(w, 4, 2, 1, t + 1, t + 1 + bh, METAL if g < 5 else GOLD)   # 8-wide, 4-thick blade slabs
    m = _idle_from(v, blades)
    return _finish(v, "executioner", g, m)


MODELS = {"hunter": hunter, "sentinel": sentinel, "ricochet": ricochet, "prism": prism, "bell": bell, "piercer": piercer,
          "marker": marker, "resonance": resonance, "harvest": harvest, "trapper": trapper, "rhythm": rhythm,
          "current": current, "disruptor": disruptor, "executioner": executioner}


def socket_floor(full) -> int:
    """Top of the glowing socket floor (voxels) in the centre columns: the rune floats just above it in the game."""
    c = full[14:26, 14:26, :]
    gz = np.nonzero((c == GLOW).any(axis=(0, 1)))[0]
    return int(gz.max()) + 1 if gz.size else int(full.shape[2])


RUNE_LIFT = 0.4          # rune centre above the socket floor (model units; the rune is ~0.4 tall at RUNE_SCALE)


def trim(v):
    """Drop empty Z layers above the model (keeps X/Y 40x40 so every body sits on the same footprint)."""
    zs = np.nonzero(v.any(axis=(0, 1)))[0]
    return v[:, :, : int(zs.max()) + 1]


SOCKET: dict = {}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rev = 1
    while (GLB / f"r{rev}").exists():
        rev += 1
    dest = GLB / f"r{rev}"
    dest.mkdir(parents=True)
    for body, fn in MODELS.items():
        for g in range(1, 6):
            raw = fn(g)
            full = trim(raw)
            SOCKET[(body, g)] = socket_floor(full)
            if (body, g) in IDLE_MASK:
                mask = IDLE_MASK[(body, g)][:, :, :full.shape[2]]
                zs = np.nonzero(mask.any(axis=(0, 1)))[0]
                cut = int(zs.min()) if zs.size else full.shape[2]
                IDLE_FROM[(body, g)] = cut
            else:
                cut = IDLE_FROM[(body, g)]
                mask = np.zeros(full.shape, bool)
                mask[:, :, cut:] = True
            base = full.copy()
            base[mask] = 0
            idle = full.copy()
            idle[~mask] = 0
            # both parts keep the full model's frame (same origin), so the game stacks them without offsets
            for name, v in ((f"{body}_g{g}", base), (f"{body}_g{g}_idle", idle)):
                sc = Scene(models=[v], instances=[Instance(0, bottom_translation(full.shape), name=name)],
                           palette=palette(), layers=[{"_name": name}], notes=[f"RuneCraft tower body v2 {name} (Claude)"])
                path = OUT / f"{name}.vox"
                write_vox(path, sc, overwrite=True)
                subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(path), str(dest / f"{name}.glb"),
                                "--kind", "tower"], check=True, capture_output=True)
            print(body, g, full.shape, int(np.count_nonzero(base)), "+ idle", int(np.count_nonzero(idle)), "from z", cut)
    meta = {f"{b}_g{g}": {"idle_y": round(IDLE_FROM[(b, g)] * 0.04, 4), "rune_y": round(SOCKET[(b, g)] * 0.04 + RUNE_LIFT, 4)}
            for b in MODELS for g in range(1, 6)}
    (dest / "bodies_meta.json").write_text(json.dumps({"doc": "idle part heights + rune float height (model units); copy next to the GLBs in assets/units/bodies/", "models": meta}, indent=1))
    print("GLBs ->", dest)


if __name__ == "__main__":
    main()
