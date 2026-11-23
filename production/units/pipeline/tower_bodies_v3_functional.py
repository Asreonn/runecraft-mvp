#!/usr/bin/env python3
"""RuneCraft tower bodies v3 — functional silhouettes, generated from scratch.

    python3 production/units/pipeline/tower_bodies_v3_functional.py

DESIGN RULE (user, 2026-11-21): do NOT use the current tower visuals as a reference.
Each silhouette is derived ONLY from what the tower DOES (its mechanic in
data/tower_bodies_v2.json). The current files are used only for the technical
contract: 14 IDs, 5 grades, 40x40xN voxel body, empty glowing rune socket,
base + `_idle` GLB pair, bottom-centre pivot and X/Y mirror symmetry.

One mapping function -> one readable massing idea:
  focus      -> tall narrowing spire with stacked focus rings and a tight top frame
  bounce     -> stepped radial arms, one bounce step per outward block
  split      -> four separate corner pillars fed by a low shared hub
  echo       -> nested open frames, like repeated delayed ripples
  pierce     -> straight horizontal cross-bar passing on both axes
  mark       -> open legs + wide flat targeting halo
  aura       -> low solid concentric terraces (area, no vertical drama)
  death_wave -> ground-hugging basin with four outward wave plates
  traps      -> low clamp platform with paired jaws and a deliberate centre gap
  proximity  -> compact bastion with four heavy corner keeps
  rhythm     -> alternating wide/narrow drum stack with a beating top slab
  slow_tile  -> low flow channels radiating from a short central column
  disrupt    -> tall broken spire with a glowing cut and detached corner shards
  execute    -> tall open guillotine gate with four blade slabs and a top crossbar

Every body is 4-fold symmetric in X and Y. Every grade adds visible MASS (taller
shaft, wider layer, extra ring/arm/jaw), never tiny detail. No particles, no
cones, no round shapes, no directional "front". Z up, +X front, 0.04 unit/voxel.

Outputs (versioned; never overwrites approved assets):
  production/units/generated_towers_v3_functional/*.vox
  production/exports/claude_towers_v3_functional/r<N>/*.glb + bodies_meta.json
  production/exports/claude_towers_v3_functional/r<N>/design_manifest.json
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

OUT = UNITS / "generated_towers_v3_functional"
GLB = PROJECT / "production" / "exports" / "claude_towers_v3_functional"
DATA = json.loads((PROJECT / "data" / "tower_bodies_v2.json").read_text())
CELL = 4
RUNE_LIFT = 0.4

# Game palette only (castle stone / wood / metal / rune accents). These are colour
# roles, not copied shapes. 17 is the shader's "paint with socketed rune colour" marker.
S, L, GR, D, K = 1, 2, 3, 4, 5
WOOD, WOOD_D, METAL = 6, 7, 8
GREEN, GREEN_D, GOLD, GOLD_D = 9, 10, 11, 12
BLUE, BLUE_D, WHITE, RED = 13, 14, 15, 16
GLOW, SKY, TRUNK = 17, 18, 19
PAL = {
    S: "#807E8A", L: "#8F8C97", GR: "#777483", D: "#5E5B6C", K: "#222222",
    WOOD: "#6E4A28", WOOD_D: "#4E3218", METAL: "#E3DACB",
    GREEN: "#2D7E3A", GREEN_D: "#1F5E2A", GOLD: "#E0A21E", GOLD_D: "#C2801C",
    BLUE: "#2D5E9E", BLUE_D: "#1F4478", WHITE: "#F4F1E8", RED: "#C21F2A",
    GLOW: "#FF00FF", SKY: "#5C9BE0", TRUNK: "#8E5634",
}
VAR_D, VAR_L, AO = 32, 64, 96
IDLE_MASK: dict[tuple[str, int], np.ndarray] = {}
IDLE_FROM: dict[tuple[str, int], int] = {}
SOCKET: dict[tuple[str, int], int] = {}
SIGNATURES: dict[tuple[str, int], dict] = {}

ROLE = {
    "hunter": "single-target repeated-hit stacking",
    "ricochet": "multi-target chaining with falloff",
    "prism": "shared damage split across several targets",
    "bell": "delayed partial follow-up every N attacks",
    "piercer": "line hit through multiple targets",
    "marker": "support: target takes extra damage",
    "resonance": "support: attack-speed aura around the tower",
    "harvest": "death-triggered splash wave",
    "trapper": "places timed traps on path cells",
    "sentinel": "bonus damage near the castle",
    "rhythm": "periodic stronger hit every 4 attacks",
    "current": "slow debuff on the tile with a cap",
    "disruptor": "heal-cut and armour-break support",
    "executioner": "low-HP execute with a boss soft cap",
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

    The hash uses distance from the centre, so the result is X/Y mirror-symmetric.
    GLOW is never varied: the gameplay shader owns that colour.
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
    """Square ring: `half` outer cells, `inner` cleared cells at the centre."""
    ccells(v, half, z0, z1, c)
    if inner > 0:
        cells(v, 5 - inner, 5 + inner, 5 - inner, 5 + inner, z0, z1, 0)


def ccorners(v: np.ndarray, half: int, size: int, z0: int, z1: int, c: int) -> None:
    for x0 in (5 - half, 5 + half - size):
        for y0 in (5 - half, 5 + half - size):
            cells(v, x0, x0 + size, y0, y0 + size, z0, z1, c)


def csides(v: np.ndarray, half: int, width: int, depth: int, z0: int, z1: int, c: int) -> None:
    """One centred block on each of the four sides. Use even widths for symmetry."""
    w0, w1 = 5 - width // 2, 5 + (width + 1) // 2
    cells(v, 5 - half, 5 - half + depth, w0, w1, z0, z1, c)
    cells(v, 5 + half - depth, 5 + half, w0, w1, z0, z1, c)
    cells(v, w0, w1, 5 - half, 5 - half + depth, z0, z1, c)
    cells(v, w0, w1, 5 + half - depth, 5 + half, z0, z1, c)


def side_pairs(v: np.ndarray, half: int, off: int, width: int, depth: int,
               z0: int, z1: int, c: int) -> None:
    """Two blocks per side, mirrored around the centre: a deliberate gap for jaws."""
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
    """Open dark socket with a glowing floor; nothing above the floor at the centre."""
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


def base(v: np.ndarray, g: int, stone: int = S) -> None:
    """Common 40x40 plate. Grade 2+ adds four corner feet; nothing else is shared."""
    ccells(v, 5, 0, 1, stone)
    if g >= 2:
        ccorners(v, 5, 2, 1, 2, stone)


def idle_from(v: np.ndarray, fn) -> np.ndarray:
    w = np.zeros_like(v)
    fn(w)
    v[w > 0] = w[w > 0]
    return w > 0


def finish(v: np.ndarray, body: str, g: int, mask: np.ndarray) -> np.ndarray:
    top_band(v)
    IDLE_MASK[(body, g)] = mask
    return surface_life(v)


# ---------------------------------------------------------------- 14 function-driven bodies
def hunter(g: int) -> np.ndarray:
    """focus: one target, hit again and again -> narrowing spire with stacked focus rings."""
    v = np.zeros((40, 40, 72), np.uint8)
    base(v, g)
    h = 7 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccells(v, 2, 1, h, S)
    for i in range(1, g + 1):
        z = h - i * 2
        if z > 1:
            ccells(v, 2, z, z + 1, BLUE if i < g else GOLD)
    ccells(v, 3, h, h + 1, S)
    rune_bowl(v, 2, h + 1)
    post, top = h + 1, h + 4 + (1 if g >= 4 else 0)

    def moving(w):
        ccorners(w, 3, 1, post, top, METAL if g < 5 else GOLD)
        cring(w, 3, 2, top, top + 1, BLUE if g < 5 else GOLD)
        if g >= 3:
            ccorners(w, 3, 1, post, post + 1, GLOW)

    return finish(v, "hunter", g, idle_from(v, moving))


def ricochet(g: int) -> np.ndarray:
    """bounce: each jump is one more outward step -> four stepped radial arms."""
    v = np.zeros((40, 40, 72), np.uint8)
    base(v, g)
    t = 4 + (1 if g >= 3 else 0)
    ccells(v, 2, 1, t, S)
    ccells(v, 3, t - 1, t, BLUE)
    rune_bowl(v, 2, t)

    def moving(w):
        csides(w, 3, 2, 1, t, t + 1, BLUE)
        csides(w, 4, 2, 1, t + 1, t + 2, BLUE)
        width = 4 + (2 if g >= 4 else 0)
        csides(w, 5, width, 1, t + 2, t + 3, GOLD if g >= 5 else BLUE)
        if g >= 3:
            csides(w, 5, 2, 1, t + 3, t + 4, GLOW)
        if g >= 5:
            csides(w, 5, 4, 1, t + 3, t + 4, GOLD)

    return finish(v, "ricochet", g, idle_from(v, moving))


def prism(g: int) -> np.ndarray:
    """split: one shot becomes several -> four detached pillars fed by one low hub."""
    v = np.zeros((40, 40, 72), np.uint8)
    base(v, g)
    ccells(v, 2, 1, 3, S)
    rune_bowl(v, 2, 3)
    h = 8 + (1 if g >= 3 else 0) + (1 if g >= 4 else 0)

    def moving(w):
        ccorners(w, 4, 2, 2, h, SKY)
        if g >= 3:
            ccorners(w, 4, 2, h - 1, h, GLOW)
        if g >= 5:
            ccorners(w, 4, 2, 2, 3, GOLD)

    return finish(v, "prism", g, idle_from(v, moving))


def bell(g: int) -> np.ndarray:
    """echo: a delayed repeat -> nested open frames, one per echo ripple."""
    v = np.zeros((40, 40, 72), np.uint8)
    base(v, g)
    t = 3 + (1 if g >= 3 else 0)
    ccells(v, 2, 1, t, S)
    ccorners(v, 5, 2, t, t + 4, S)
    ccells(v, 2, t + 4, t + 5, D)
    rune_bowl(v, 2, t + 5)

    def moving(w):
        cring(w, 5, 4, t, t + 1, GOLD)
        cring(w, 5, 4, t + 2, t + 3, BLUE if g < 5 else GOLD)
        if g >= 3:
            cring(w, 4, 3, t + 4, t + 5, GLOW)
        if g >= 5:
            cring(w, 5, 4, t + 6, t + 7, GOLD)

    return finish(v, "bell", g, idle_from(v, moving))


def piercer(g: int) -> np.ndarray:
    """pierce: a straight line through targets -> one cross-bar on BOTH axes."""
    v = np.zeros((40, 40, 72), np.uint8)
    base(v, g)
    t = 5 + (1 if g >= 3 else 0)
    ccells(v, 2, 1, t, S)
    ccells(v, 3, t - 1, t, S)
    rune_bowl(v, 2, t)

    def moving(w):
        csides(w, 5, 2, 4, t + 1, t + 2, METAL)
        csides(w, 5, 4, 1, t + 1, t + 3, GOLD if g >= 5 else METAL)
        if g >= 3:
            csides(w, 5, 2, 4, t + 2, t + 3, GLOW)
        if g >= 4:
            csides(w, 5, 4, 1, t + 3, t + 4, METAL)

    return finish(v, "piercer", g, idle_from(v, moving))


def marker(g: int) -> np.ndarray:
    """mark: illuminate a target -> open legs and a wide, flat targeting halo."""
    v = np.zeros((40, 40, 72), np.uint8)
    base(v, g)
    ccells(v, 4, 1, 2, S)
    t = 6 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccorners(v, 4, 1, 2, t, S)
    ccells(v, 2, 2, t, S)
    ccells(v, 2, t, t + 1, D)
    rune_bowl(v, 2, t + 1)

    def moving(w):
        cring(w, 5, 4, t, t + 1, GOLD if g >= 5 else METAL)
        ccorners(w, 5, 1, t + 1, t + 2, GLOW if g >= 3 else RED)
        if g >= 4:
            cring(w, 5, 3, t + 1, t + 2, GOLD)

    return finish(v, "marker", g, idle_from(v, moving))


def resonance(g: int) -> np.ndarray:
    """aura: area effect around the tower -> low, solid concentric terraces."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    levels = 3 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    z = 1
    for k in range(levels):
        ccells(v, 5 - k, z, z + 1, S if k % 2 == 0 else D)
        z += 1
    ccells(v, 2, z, z + 1, D)
    rune_bowl(v, 2, z + 1)

    def moving(w):
        # Ring first, solid terrace second: clearing the inner cells must not erase the slab.
        if g >= 3:
            cring(w, 4, 3, z, z + 1, GLOW)
        ccells(w, 3, z, z + 1, BLUE if g < 5 else GOLD)

    return finish(v, "resonance", g, idle_from(v, moving))


def harvest(g: int) -> np.ndarray:
    """death_wave: a pulse on death -> ground-hugging basin and outward wave plates."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    ccells(v, 4, 1, 2, D)
    cring(v, 5, 4, 1, 2, GREEN if g < 5 else GOLD)
    ccells(v, 3, 1, 2, D)
    rune_bowl(v, 3, 2)

    def moving(w):
        csides(w, 5, 2, 1, 2, 3, GREEN if g < 5 else GOLD)
        if g >= 3:
            ccorners(w, 5, 2, 1, 3, GREEN if g < 4 else GOLD)
        if g >= 5:
            csides(w, 5, 4, 1, 3, 4, GOLD)

    return finish(v, "harvest", g, idle_from(v, moving))


def trapper(g: int) -> np.ndarray:
    """traps: place timed traps -> low clamp platform with paired jaws and a centre gap."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, WOOD_D)
    ccells(v, 3, 1, 3, WOOD)
    ccells(v, 2, 3, 4, S)
    rune_bowl(v, 2, 4)

    def moving(w):
        side_pairs(w, 5, 1, 2, 1, 1, 3, METAL if g < 5 else GOLD)
        if g >= 2:
            side_pairs(w, 5, 2, 2, 1, 2, 4 + (1 if g >= 4 else 0), METAL)
        if g >= 4:
            side_pairs(w, 5, 1, 2, 1, 4, 5, GOLD)
        if g >= 5:
            side_pairs(w, 5, 2, 2, 1, 4, 5, GLOW)

    return finish(v, "trapper", g, idle_from(v, moving))


def sentinel(g: int) -> np.ndarray:
    """proximity: stronger near the castle -> compact bastion with four heavy keeps."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    wall = 3 + (1 if g >= 2 else 0)
    cring(v, 5, 3, 1, wall, S)
    keep = wall + 1 + (2 if g >= 4 else 0)
    ccorners(v, 5, 3, 1, keep, S)
    ccells(v, 2, 1, wall + 1, S)
    rune_bowl(v, 2, wall + 1)

    def moving(w):
        ccorners(w, 5, 3, keep, keep + 1, BLUE if g < 5 else GOLD)
        if g >= 3:
            ccorners(w, 5, 2, keep + 1, keep + 2, S)
        if g >= 5:
            ccorners(w, 5, 1, keep + 2, keep + 3, GOLD)

    return finish(v, "sentinel", g, idle_from(v, moving))


def rhythm(g: int) -> np.ndarray:
    """rhythm: a stronger hit every 4 attacks -> alternating drum stack, beating top."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    if g >= 2:
        ccorners(v, 5, 2, 1, 2, S)
    layers = 3 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    z = 1
    for i in range(layers):
        ccells(v, 5 if i % 2 == 0 else 3, z, z + 1, RED if i % 2 == 0 else S)
        z += 1

    def moving(w):
        ccells(w, 4, z, z + 2, RED if g < 5 else GOLD)
        cring(w, 5, 4, z + 2, z + 3, GOLD)
        if g >= 5:
            cring(w, 4, 3, z + 3, z + 4, GLOW)

    rune_bowl(v, 2, z + 2)
    return finish(v, "rhythm", g, idle_from(v, moving))


def current(g: int) -> np.ndarray:
    """slow_tile: slow on the tile -> low flow channels radiating from a short column."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, S)
    cring(v, 5, 4, 1, 2, S)
    ccells(v, 4, 1, 2, SKY)
    t = 4 + (1 if g >= 3 else 0)
    ccells(v, 2, 1, t, S)
    ccells(v, 3, t, t + 1, S)
    rune_bowl(v, 2, t + 1)

    def moving(w):
        csides(w, 5, 2, 4, 2, 3, SKY if g < 5 else GOLD)
        if g >= 3:
            csides(w, 5, 2, 4, 3, 4, SKY)
        if g >= 4:
            csides(w, 4, 2, 2, t, t + 1, SKY)
        if g >= 5:
            csides(w, 5, 4, 1, 3, 4, GOLD)

    return finish(v, "current", g, idle_from(v, moving))


def disruptor(g: int) -> np.ndarray:
    """disrupt: heal-cut / armour-break -> tall broken spire with a glowing cut."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, D)
    ccells(v, 4, 1, 2, D)
    t = 7 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccells(v, 2, 2, t, D)
    ccells(v, 3, t, t + 1, D)
    rune_bowl(v, 2, t + 1)
    for z in ((4, 6) if g >= 4 else (4,)):
        if z < t:
            cring(v, 3, 2, z, z + 1, GLOW)

    def moving(w):
        ccorners(w, 5, 2, 2, 5 + (1 if g >= 4 else 0), D)
        if g >= 3:
            ccorners(w, 5, 2, 4, 5, GLOW)
        if g >= 5:
            ccorners(w, 5, 2, 2, 3, GOLD)

    return finish(v, "disruptor", g, idle_from(v, moving))


def executioner(g: int) -> np.ndarray:
    """execute: finish a low-HP target -> tall open guillotine gate with blade slabs."""
    v = np.zeros((40, 40, 72), np.uint8)
    ccells(v, 5, 0, 1, D)
    ccells(v, 4, 1, 2, D)
    t = 7 + (1 if g >= 3 else 0) + (1 if g >= 5 else 0)
    ccells(v, 2, 2, t, D)
    ccells(v, 3, t, t + 1, D)
    rune_bowl(v, 2, t + 1)
    ccorners(v, 5, 2, 2, t - 3, D)

    def moving(w):
        ccorners(w, 5, 2, t - 2, t + 2, METAL if g < 5 else GOLD)
        cring(w, 5, 3, t + 2, t + 3, D if g < 5 else GOLD)
        if g >= 3:
            ccorners(w, 5, 1, t + 2, t + 3, GLOW)
        if g >= 5:
            cring(w, 5, 4, t + 3, t + 4, GOLD)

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
               notes=[f"RuneCraft functional tower body v3 {name} (function-derived, no visual reference)"])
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
        spec = DATA["bodies"][body]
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
        "doc": "functional v3: idle part heights + rune float height (model units)",
        "models": meta,
    }, indent=1))

    manifest = {
        "version": 3,
        "source_rule": "silhouette derived ONLY from the tower mechanic; no visual reference to previous tower models",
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
