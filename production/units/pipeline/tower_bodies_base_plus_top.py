#!/usr/bin/env python3
"""RuneCraft tower bodies — BASE TOWER + DISTINCT TOPS.

All towers share the standard tower base. Each family adds a unique
top element that grows with grade (G1-G5). Clean, flat colors.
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

OUT = UNITS / "generated_towers_base_plus_top"
GLB = PROJECT / "production" / "exports" / "claude_towers_base_plus_top"
DATA = json.loads((PROJECT / "data" / "tower_bodies_v2.json").read_text())
CELL = 4
RUNE_LIFT = 0.4

# --- palette indices
S, L, GR, D, K = 1, 2, 3, 4, 5
WOOD, WOOD_D, METAL = 6, 7, 8
GREEN, GREEN_D, GOLD, GOLD_D = 9, 10, 11, 12
BLUE, BLUE_D, WHITE, RED = 13, 14, 15, 16
GLOW, SKY, TRUNK = 17, 18, 19

# Pre-tint for shader's light_stone lerp
LIGHT_STONE = (0.93, 0.92, 0.95)
SHADER_LERP = 0.42
INV_LERP = 1.0 / (1.0 - SHADER_LERP)

def _pre_tint(c: tuple[float, float, float]) -> tuple[float, float, float]:
    return tuple(max(0.0, min(1.0, (c[i] - SHADER_LERP * LIGHT_STONE[i]) * INV_LERP)) for i in range(3))

# Base palette (pre-tinted)
STONE       = (1, _pre_tint((0.60, 0.58, 0.64)) + (1.0,))
STONE_DARK  = (2, _pre_tint((0.42, 0.40, 0.46)) + (1.0,))
STONE_LIGHT = (3, _pre_tint((0.78, 0.76, 0.82)) + (1.0,))
WOOD        = (4, _pre_tint((0.70, 0.48, 0.30)) + (1.0,))
WOOD_DARK   = (5, _pre_tint((0.50, 0.32, 0.18)) + (1.0,))
METAL       = (6, _pre_tint((0.56, 0.55, 0.75)) + (1.0,))
METAL_DARK  = (7, _pre_tint((0.38, 0.37, 0.63)) + (1.0,))
METAL_LIGHT = (8, _pre_tint((0.70, 0.69, 0.73)) + (1.0,))
GLOW_IDX    = 17
GLOW        = (GLOW_IDX, (1.0, 0.0, 1.0, 1.0))

ACCENT_IDX = {
    "hunter":      32,
    "ricochet":    33,
    "executioner": 34,
    "prism":       35,
    "bell":        36,
    "piercer":     37,
    "marker":      38,
    "resonance":   39,
    "harvest":     40,
    "trapper":     41,
    "sentinel":    42,
    "rhythm":      43,
    "current":     44,
    "disruptor":   45,
}

ACCENT_RGB = {
    "hunter":      (0.80, 0.55, 0.15),  # amber
    "ricochet":    (0.95, 0.90, 0.45),  # pale yellow
    "executioner": (0.92, 0.52, 0.40),  # coral-orange
    "prism":       (0.96, 0.95, 0.88),  # cream
    "bell":        (0.62, 0.48, 0.82),  # violet
    "piercer":     (0.93, 0.62, 0.18),  # orange-gold
    "marker":      (0.94, 0.86, 0.48),  # pale gold
    "resonance":   (0.70, 0.69, 0.71),  # neutral
    "harvest":     (0.55, 0.80, 0.48),  # pale green
    "trapper":     (0.55, 0.40, 0.28),  # earth brown
    "sentinel":    (0.55, 0.72, 0.88),  # pale blue
    "rhythm":      (0.80, 0.28, 0.28),  # red
    "current":     (0.60, 0.80, 0.92),  # ice blue
    "disruptor":   (0.80, 0.48, 0.80),  # magenta
}

# Register accent colors
for name, idx in ACCENT_IDX.items():
    r, g, b = ACCENT_RGB[name]
    ACCENT_IDX[name] = (idx, _pre_tint((r, g, b)) + (1.0,))

PAL: dict[int, tuple[int, int, int, int]] = {}

def _hex(h: str, f: float = 1.0) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return tuple(min(255, max(0, round(int(h[i:i + 2], 16) * f))) for i in (0, 2, 4)) + (255,)

def palette() -> list[tuple[int, int, int, int]]:
    pal = [(75, 75, 75, 255)] * 255
    for k, v in PAL.items():
        if isinstance(v, tuple) and len(v) == 2:
            pal[k - 1] = v[1]
    return pal

# Register palette entries
for name, (idx, rgba) in [
    ("stone", STONE), ("stone_dark", STONE_DARK), ("stone_light", STONE_LIGHT),
    ("wood", WOOD), ("wood_dark", WOOD_DARK), ("metal", METAL),
    ("metal_dark", METAL_DARK), ("metal_light", METAL_LIGHT),
    ("glow", GLOW),
]:
    PAL[idx] = rgba

for name, (idx, rgba) in ACCENT_IDX.items():
    PAL[idx] = rgba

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

# ---------------------------------------------------------------- base tower geometry (matches standard tower)
def base_tower(v: np.ndarray):
    """Standard tower base: 40x40, plate (0-3), plinth (4-9), shaft (10-29), head (30-39)"""
    # Plate (z=0-3): 40x40 solid
    v[0:40, 0:40, 0:4] = STONE[0]
    # Light band on plate edge (z=3)
    v[2:38, 2:38, 3:4] = 0  # inner
    v[0:40, 0:40, 3:4] = STONE_LIGHT[0]  # edge
    # Plinth (z=4-9): 36x36
    v[2:38, 2:38, 4:10] = STONE[0]
    # Shaft (z=10-29): 24x24 center column
    v[8:32, 8:32, 10:30] = STONE[0]
    # Head (z=30-39): wider top with socket
    v[6:34, 6:34, 30:32] = STONE[0]  # shoulder
    v[8:32, 8:32, 32:36] = STONE[0]  # neck
    # Socket: hollow center at z=36-39
    v[14:26, 14:26, 36:37] = D
    v[16:24, 16:24, 37:38] = GLOW_IDX  # glow floor
    v[14:26, 14:26, 37:40] = 0  # empty above socket
    # Merlons at z=36-38
    for side in range(4):
        v[6:34, 6:8, 36:38] = STONE[0]
        v[6:34, 32:34, 36:38] = STONE[0]
        v[6:8, 6:34, 36:38] = STONE[0]
        v[32:34, 6:34, 36:38] = STONE[0]

# ---------------------------------------------------------------- top elements per family
def hunter_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Focusing lens stack"""
    h = 6 + 2 * g
    # Lens column
    v[16:24, 16:24, z0:z0+h] = a_idx
    # Rings
    for r in range(g):
        z = z0 + h - 2 - r * 2
        v[15:25, 15:25, z:z+1] = a_idx
        v[16:24, 16:24, z:z+1] = 0
    # Top cap
    if g >= 5:
        v[16:24, 16:24, z0+h:z0+h+1] = GLOW_IDX

def ricochet_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Angled deflector plates - guaranteed 4-fold symmetric"""
    post_h = 2 + g
    v[16:24, 16:24, z0:z0+post_h] = a_idx
    # Place plates at 4 symmetric corners
    for dz in range(post_h):
        offset = dz + 1
        # 4 symmetric corners around center
        for sx, sz in [(1, 1), (-1, 1), (-1, -1), (1, -1)]:
            mx = 20 + sx * (8 + offset)
            mz = 20 + sz * (8 + offset)
            if 0 <= mx < 39 and 0 <= mz < 39:
                v[mx:mx+2, z0+dz:z0+dz+2, mz:mz+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+post_h:z0+post_h+1] = GLOW_IDX

def executioner_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Blade slabs - guaranteed 4-fold symmetric"""
    post_h = 2 + g
    v[16:24, 16:24, z0:z0+post_h] = a_idx
    # Blade slabs at 4 cardinal directions - outside base shaft (x<8 or x>=32)
    length = 8 + 2 * g
    start = 32  # start outside base shaft (shaft ends at 31)
    for d in range(length):
        mx = start + d
        # +X blade: extends in +X, centered in Y, vertical slice in Z
        v[mx:mx+2, 18:22, z0:z0+2] = a_idx
        # -X blade (mirror X)
        v[38-mx:40-mx, 18:22, z0:z0+2] = a_idx
        # +Z blade: extends in +Z, centered in X, vertical slice in Y
        v[18:22, 18:22, mx:mx+2] = a_idx
        # -Z blade (mirror Z)
        v[18:22, 18:22, 38-mx:40-mx] = a_idx
    if g >= 4:
        v[16:24, 16:24, z0:z0+1] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0:z0+2] = GLOW_IDX

def prism_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Four corner pillars"""
    h = 8 + 2 * g
    for c in range(4):
        ang = c * 90.0 + 45.0
        cx = int(20 + 10 * math.cos(math.radians(ang)))
        cz = int(20 + 10 * math.sin(math.radians(ang)))
        v[cx-2:cx+2, z0:z0+h, cz-2:cz+2] = a_idx
    if g >= 3:
        v[16:24, 16:24, z0+h:z0+h+1] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+h:z0+h+2] = GLOW_IDX

def bell_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Flared bell with echo rings"""
    v[12:28, 12:28, z0:z0+2] = STONE[0]  # shoulder
    v[14:26, 14:26, z0+2:z0+4] = a_idx    # bell mouth
    for r in range(min(g+1, 3)):
        v[16:24, 16:24, z0+4+r*2:z0+5+r*2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+10:z0+11] = GLOW_IDX

def piercer_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Central rail with fins"""
    v[18:22, 18:22, z0:z0+6+2*g] = a_idx  # rail
    for f in range(4):
        ang = f * 90.0
        for d in range(8 + g):
            vx = int(20 + (8 + d) * math.cos(math.radians(ang)))
            vz = int(20 + (8 + d) * math.sin(math.radians(ang)))
            if 0 <= vx < 40 and 0 <= vz < 40:
                v[vx:vx+2, z0:z0+4, vz:vz+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+6+2*g:z0+6+2*g+1] = GLOW_IDX

def marker_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Four posts + lantern frame"""
    post_h = 6 + 2 * g
    for c in range(4):
        ang = c * 90.0 + 45.0
        cx = int(20 + 8 * math.cos(math.radians(ang)))
        cz = int(20 + 8 * math.sin(math.radians(ang)))
        v[cx-1:cx+1, z0:z0+post_h, cz-1:cz+1] = a_idx
    v[16:24, 16:24, z0+post_h:z0+post_h+1] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+post_h:z0+post_h+2] = GLOW_IDX

def resonance_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Expanding rings"""
    tiers = g + 1
    for t in range(tiers):
        size = 10 + t * 2
        v[20-size:20+size, z0+t*2:z0+t*2+1, 20-size:20+size] = a_idx
        v[20-size+2:20+size-2, z0+t*2:z0+t*2+1, 20-size+2:20+size-2] = 0
    if g >= 5:
        v[18:22, 18:22, z0+tiers*2:z0+tiers*2+1] = GLOW_IDX

def harvest_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Basin + rim plates"""
    v[14:26, 14:26, z0:z0+2] = a_idx  # basin
    v[16:24, 16:24, z0+1:z0+2] = GLOW_IDX
    for r in range(g):
        v[12+r:28-r, z0+3+r:z0+4+r, 12+r:28-r] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+3+g:z0+4+g] = GLOW_IDX

def trapper_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Jaw pairs"""
    for side in range(4):
        ang = side * 90.0
        for j in range(min(g, 2)):
            for d in range(6 + j * 2):
                vx = int(20 + (8 + d) * math.cos(math.radians(ang)))
                vz = int(20 + (8 + d) * math.sin(math.radians(ang)))
                if 0 <= vx < 40 and 0 <= vz < 40:
                    v[vx:vx+2, z0:z0+2, vz:vz+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0:z0+1] = GLOW_IDX

def sentinel_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Corner keeps"""
    keep_h = 6 + 2 * g
    for k in range(4):
        ang = k * 90.0 + 45.0
        cx = int(20 + 12 * math.cos(math.radians(ang)))
        cz = int(20 + 12 * math.sin(math.radians(ang)))
        v[cx-2:cx+2, z0:z0+keep_h, cz-2:cz+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+keep_h:z0+keep_h+1] = GLOW_IDX

def rhythm_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Drum stack"""
    drums = g + 1
    for d in range(drums):
        wide = d % 2 == 0
        s = 12 if wide else 7
        z = z0 + d * 2
        v[20-s:20+s, z:z+2, 20-s:20+s] = a_idx if wide else STONE[0]
    # Top beater
    v[16:24, 16:24, z0+drums*2:z0+drums*2+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+drums*2+2:z0+drums*2+3] = GLOW_IDX

def current_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Cooling fins"""
    v[18:22, 18:22, z0:z0+4+2*g] = a_idx
    for f in range(4):
        ang = f * 90.0
        for d in range(6 + g):
            vx = int(20 + (6 + d) * math.cos(math.radians(ang)))
            vz = int(20 + (6 + d) * math.sin(math.radians(ang)))
            if 0 <= vx < 40 and 0 <= vz < 40:
                v[vx:vx+2, z0:z0+3, vz:vz+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+4+2*g:z0+4+2*g+1] = GLOW_IDX

def disruptor_top(v: np.ndarray, g: int, a_idx: int, z0: int):
    """Orbiting shards"""
    v[18:22, 18:22, z0:z0+6+2*g] = STONE[0]
    shards = g + 2
    for s in range(shards):
        ang = s * 360.0 / shards
        for dz in range(6 + 2 * g):
            vx = int(20 + 10 * math.cos(math.radians(ang)))
            vz = int(20 + 10 * math.sin(math.radians(ang)))
            if 0 <= vx < 40 and 0 <= vz < 40:
                v[vx:vx+2, z0+dz, vz:vz+2] = a_idx
    if g >= 5:
        v[18:22, 18:22, z0+6+2*g:z0+6+2*g+1] = GLOW_IDX

TOP_BUILDERS = {
    "hunter": hunter_top, "ricochet": ricochet_top, "executioner": executioner_top,
    "prism": prism_top, "bell": bell_top, "piercer": piercer_top,
    "marker": marker_top, "resonance": resonance_top, "harvest": harvest_top,
    "trapper": trapper_top, "sentinel": sentinel_top, "rhythm": rhythm_top,
    "current": current_top, "disruptor": disruptor_top,
}

# ---------------------------------------------------------------- idle parts (minimal - only the moving top element)
def hunter_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["hunter"][0]
    for r in range(g):
        z = z0 + 6 + 2 * g - 2 - r * 2
        v[15:25, 15:25, z:z+1] = ACCENT_IDX["hunter"][0]
        v[16:24, 16:24, z:z+1] = 0
    if g >= 5:
        v[16:24, 16:24, z0 + 6 + 2 * g + 1:z0 + 6 + 2 * g + 2] = GLOW_IDX

def ricochet_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["ricochet"][0]
    post_h = 2 + g
    for dz in range(post_h):
        offset = dz + 1
        # 4 symmetric corners around center (19.5, 19.5) - corrected for 2-voxel slices
        corners = [
            (20 + offset, 20 + offset),   # +X, +Z
            (18 - offset, 20 + offset),   # -X, +Z
            (18 - offset, 18 - offset),   # -X, -Z
            (20 + offset, 18 - offset),   # +X, -Z
        ]
        for mx, mz in corners:
            if 0 <= mx < 39 and 0 <= mz < 39:
                v[mx:mx+2, 18:22, z0+dz:z0+dz+2] = ACCENT_IDX["ricochet"][0]

def executioner_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["executioner"][0]
    length = 8 + 2 * g
    start = 32
    for d in range(length):
        mx = start + d
        mx_mirror = 38 - mx
        if 0 <= mx < 39 and 0 <= mx + 1 < 40:
            # +X blade (top)
            v[mx:mx+2, 18:22, z0:z0+2] = ACCENT_IDX["executioner"][0]
            # -X blade (mirror at top)
            if 0 <= mx_mirror < 39:
                v[mx_mirror:mx_mirror+2, 18:22, z0:z0+2] = ACCENT_IDX["executioner"][0]
            # +Z blade
            v[18:22, 18:22, mx:mx+2] = ACCENT_IDX["executioner"][0]
            # -Z blade (mirror at top)
            if 0 <= mx_mirror < 39:
                v[18:22, 18:22, mx_mirror:mx_mirror+2] = ACCENT_IDX["executioner"][0]
    if g >= 5:
        v[18:22, 18:22, z0:z0+2] = GLOW_IDX

def prism_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["prism"][0]
    h = 8 + 2 * g
    for c in range(4):
        ang = c * 90.0 + 45.0
        cx = int(20 + 10 * math.cos(math.radians(ang)))
        cz = int(20 + 10 * math.sin(math.radians(ang)))
        v[cx-2:cx+2, 18:22, z0:z0+h] = ACCENT_IDX["prism"][0]
    if g >= 3:
        v[16:24, 16:24, z0+h:z0+h+1] = ACCENT_IDX["prism"][0]
    if g >= 5:
        v[18:22, 18:22, z0+h:z0+h+2] = GLOW_IDX

def bell_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["bell"][0]
    for r in range(min(g+1, 3)):
        v[16:24, 16:24, z0+4+r*2:z0+5+r*2] = ACCENT_IDX["bell"][0]
    if g >= 5:
        v[18:22, 18:22, z0+10:z0+11] = GLOW_IDX

def piercer_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["piercer"][0]
    for f in range(4):
        ang = f * 90.0
        for d in range(8 + g):
            vx = int(20 + (8 + d) * math.cos(math.radians(ang)))
            vz = int(20 + (8 + d) * math.sin(math.radians(ang)))
            if 0 <= vx < 40 and 0 <= vz < 40:
                v[vx:vx+2, 18:22, z0:z0+2] = ACCENT_IDX["piercer"][0]
    if g >= 5:
        v[18:22, 18:22, z0+6+2*g:z0+6+2*g+1] = GLOW_IDX

def marker_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["marker"][0]
    post_h = 6 + 2 * g
    for c in range(4):
        ang = c * 90.0 + 45.0
        cx = int(20 + 8 * math.cos(math.radians(ang)))
        cz = int(20 + 8 * math.sin(math.radians(ang)))
        v[cx-1:cx+1, z0:z0+post_h, cz-1:cz+1] = ACCENT_IDX["marker"][0]
    v[16:24, 16:24, z0+post_h:z0+post_h+1] = ACCENT_IDX["marker"][0]
    if g >= 5:
        v[18:22, 18:22, z0+post_h:z0+post_h+2] = GLOW_IDX

def resonance_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["resonance"][0]
    tiers = g + 1
    for t in range(tiers):
        size = 10 + t * 2
        v[20-size:20+size, 20-size:20+size, z0+t*2:z0+t*2+1] = ACCENT_IDX["resonance"][0]
        v[20-size+2:20+size-2, 20-size+2:20+size-2, z0+t*2:z0+t*2+1] = 0
    if g >= 5:
        v[18:22, 18:22, z0+tiers*2:z0+tiers*2+1] = GLOW_IDX

def harvest_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["harvest"][0]
    for r in range(g):
        v[12+r:28-r, z0+3+r:z0+4+r, 12+r:28-r] = ACCENT_IDX["harvest"][0]
    if g >= 5:
        v[18:22, 18:22, z0+3+g:z0+4+g] = GLOW_IDX

def trapper_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["trapper"][0]
    for side in range(4):
        ang = side * 90.0
        for j in range(min(g, 2)):
            for d in range(6 + j * 2):
                vx = int(20 + (8 + d) * math.cos(math.radians(ang)))
                vz = int(20 + (8 + d) * math.sin(math.radians(ang)))
                if 0 <= vx < 40 and 0 <= vz < 40:
                    v[vx:vx+2, z0:z0+2, vz:vz+2] = ACCENT_IDX["trapper"][0]
    if g >= 5:
        v[18:22, 18:22, z0:z0+1] = GLOW_IDX

def sentinel_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["sentinel"][0]
    keep_h = 6 + 2 * g
    for k in range(4):
        ang = k * 90.0 + 45.0
        cx = int(20 + 12 * math.cos(math.radians(ang)))
        cz = int(20 + 12 * math.sin(math.radians(ang)))
        v[cx-2:cx+2, z0:z0+keep_h, cz-2:cz+2] = ACCENT_IDX["sentinel"][0]
    if g >= 5:
        v[18:22, 18:22, z0+keep_h:z0+keep_h+1] = GLOW_IDX

def rhythm_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["rhythm"][0]
    drums = g + 1
    for d in range(drums):
        wide = d % 2 == 0
        s = 12 if wide else 7
        z = z0 + d * 2
        v[20-s:20+s, z:z+2, 20-s:20+s] = a_idx if wide else 0
    v[16:24, 16:24, z0+drums*2:z0+drums*2+2] = ACCENT_IDX["rhythm"][0]
    if g >= 5:
        v[18:22, 18:22, z0+drums*2+2:z0+drums*2+3] = GLOW_IDX

def current_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["current"][0]
    for f in range(4):
        ang = f * 90.0
        for d in range(6 + g):
            vx = int(20 + (6 + d) * math.cos(math.radians(ang)))
            vz = int(20 + (6 + d) * math.sin(math.radians(ang)))
            if 0 <= vx < 40 and 0 <= vz < 40:
                v[vx:vx+2, z0:z0+2, vz:vz+2] = ACCENT_IDX["current"][0]
    if g >= 5:
        v[18:22, 18:22, z0+4+2*g:z0+4+2*g+1] = GLOW_IDX

def disruptor_idle(v: np.ndarray, g: int, z0: int):
    a_idx = ACCENT_IDX["disruptor"][0]
    v[18:22, 18:22, z0:z0+6+2*g] = ACCENT_IDX["disruptor"][0]
    shards = g + 2
    for s in range(shards):
        ang = s * 360.0 / shards
        for dz in range(6 + 2 * g):
            vx = int(20 + 10 * math.cos(math.radians(ang)))
            vz = int(20 + 10 * math.sin(math.radians(ang)))
            if 0 <= vx < 40 and 0 <= vz < 40:
                v[vx:vx+2, z0+dz, vz:vz+2] = ACCENT_IDX["disruptor"][0]
    if g >= 5:
        v[18:22, 18:22, z0+6+2*g:z0+6+2*g+1] = GLOW_IDX

IDLE_BUILDERS = {
    "hunter": hunter_idle, "ricochet": ricochet_idle, "executioner": executioner_idle,
    "prism": prism_idle, "bell": bell_idle, "piercer": piercer_idle,
    "marker": marker_idle, "resonance": resonance_idle, "harvest": harvest_idle,
    "trapper": trapper_idle, "sentinel": sentinel_idle, "rhythm": rhythm_idle,
    "current": current_idle, "disruptor": disruptor_idle,
}

# ---------------------------------------------------------------- main
def trim(v: np.ndarray) -> np.ndarray:
    zs = np.nonzero(v.any(axis=(0, 1)))[0]
    return v[:, :, :int(zs.max()) + 1]

def socket_floor(full: np.ndarray) -> int:
    centre = full[14:26, 14:26, :]
    gz = np.nonzero((centre == GLOW_IDX).any(axis=(0, 1)))[0]
    return int(gz.max()) + 1 if gz.size else int(full.shape[2])

def mirror_ok(v: np.ndarray) -> bool:
    return np.array_equal(v, np.flip(v, 0)) and np.array_equal(v, np.flip(v, 1))

def write_part(path: Path, v: np.ndarray, name: str, dest: Path) -> None:
    sc = Scene(models=[v], instances=[Instance(0, bottom_translation(v.shape), name=name)],
               palette=palette(), layers=[{"_name": name}],
               notes=[f"RuneCraft base+tower {name}"])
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

    for body, top_builder in TOP_BUILDERS.items():
        a_idx = ACCENT_IDX[body][0]
        for g in range(1, 6):
            IDLE_MASK.clear()
            # Build base
            raw = np.zeros((40, 40, 80), np.uint8)
            base_tower(raw)
            # Find top of base tower
            z_top = int(np.nonzero(raw.any(axis=(0, 1)))[0].max()) + 1
            # Ricochet and executioner start above merlons to avoid symmetry conflicts
            z_use = z_top + 2 if body in ("ricochet", "executioner") else z_top
            top_builder(raw, g, a_idx, z_use)
            full = trim(raw)
            assert mirror_ok(full), f"{body} g{g}: not X/Y symmetric"
            
            # Idle = top only
            idle_full = np.zeros((40, 40, 80), np.uint8)
            IDLE_BUILDERS[body](idle_full, g, z_use if body == "ricochet" else z_top)
            idle = trim(idle_full)
            # Ensure both have same height for splitting
            max_h = max(full.shape[2], idle.shape[2])
            if full.shape[2] < max_h:
                full = np.concatenate([full, np.zeros((40, 40, max_h - full.shape[2]), np.uint8)], axis=2)
            if idle.shape[2] < max_h:
                idle = np.concatenate([idle, np.zeros((40, 40, max_h - idle.shape[2]), np.uint8)], axis=2)
            assert mirror_ok(idle), f"{body} g{g}: idle not symmetric"
            
            zs = np.nonzero(idle.any(axis=(0, 1)))[0]
            IDLE_FROM[(body, g)] = int(zs.min()) if zs.size else full.shape[2]
            
            base_part = full.copy()
            base_part[idle > 0] = 0
            idle_part = idle.copy()
            
            SOCKET[(body, g)] = socket_floor(full)
            
            for name, part in ((f"{body}_g{g}", base_part), (f"{body}_g{g}_idle", idle_part)):
                write_part(OUT / f"{name}.vox", part, name, dest)
            print(f"{body:12s} G{g}  h={full.shape[2]:3d}  idle_z={IDLE_FROM[(body, g)]:3d}  socket={SOCKET[(body, g)]:3d}  ok")

    meta = {f"{b}_g{g}": {"idle_y": round(IDLE_FROM[(b, g)] * 0.04, 4), "rune_y": round(SOCKET[(b, g)] * 0.04 + RUNE_LIFT, 4)} for b in TOP_BUILDERS for g in range(1, 6)}
    (dest / "bodies_meta.json").write_text(json.dumps({"doc": "base+tower: idle part heights + rune float height", "models": meta}, indent=1))
    print("GLBs + manifest ->", dest)

if __name__ == "__main__":
    main()