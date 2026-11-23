#!/usr/bin/env python3
"""RuneCraft tower bodies — CLEAN v3.

Rules:
- ONLY flat solid colors (no textures, no patterns, no noise)
- Each family = ONE distinct architectural skeleton
- G1-G5 = structural growth, not decoration
- Minimal components (3-8 per model)
- Grade progression reflects rune power scaling
"""
from __future__ import annotations

import json
import math
import shutil
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT / "production" / "units" / "designs"
GLB_DIR = PROJECT / "assets" / "units" / "bodies"
META_PATH = GLB_DIR / "bodies_meta.json"

sys.path.insert(0, str(PROJECT / "production" / "units" / "pipeline"))
from model_to_glb import convert  # noqa: E402

# --------------------------------------------------------------------------- FLAT COLOR PALETTE (no textures)
# Base materials
STONE       = (0.60, 0.58, 0.64, 1.0)
STONE_DARK  = (0.42, 0.40, 0.46, 1.0)
STONE_LIGHT = (0.78, 0.76, 0.82, 1.0)
WOOD        = (0.70, 0.48, 0.30, 1.0)
WOOD_DARK   = (0.50, 0.32, 0.18, 1.0)
# --------------------------------------------------------------------------- FLAT COLOR PALETTE (pre-compensated for shader's light_stone tint)
# Shader: final = mix(src, light_stone, 0.42) where light_stone = (0.93, 0.92, 0.95)
# To get desired final color: src = (final - 0.42 * light_stone) / 0.58
LIGHT_STONE = (0.93, 0.92, 0.95)
SHADER_LERP = 0.42
INV_LERP = 1.0 / (1.0 - SHADER_LERP)  # 1/0.58 ≈ 1.724

def _pre_tint(c: tuple[float, float, float]) -> tuple[float, float, float]:
    """Inverse of shader's light_stone lerp."""
    return tuple(max(0.0, min(1.0, (c[i] - SHADER_LERP * LIGHT_STONE[i]) * INV_LERP)) for i in range(3))

# Base materials (pre-tinted so they appear flat in-game)
STONE       = _pre_tint((0.60, 0.58, 0.64)) + (1.0,)
STONE_DARK  = _pre_tint((0.42, 0.40, 0.46)) + (1.0,)
STONE_LIGHT = _pre_tint((0.78, 0.76, 0.82)) + (1.0,)
WOOD        = _pre_tint((0.70, 0.48, 0.30)) + (1.0,)
WOOD_DARK   = _pre_tint((0.50, 0.32, 0.18)) + (1.0,)
METAL       = _pre_tint((0.56, 0.55, 0.75)) + (1.0,)
METAL_DARK  = _pre_tint((0.38, 0.37, 0.63)) + (1.0,)
METAL_LIGHT = _pre_tint((0.70, 0.69, 0.73)) + (1.0,)
GLOW        = (1.00, 0.00, 1.00, 1.0)   # shader glow marker (not pre-tinted)

# Accent colors per family (pre-tinted)
ACCENT = {
    "hunter":      _pre_tint((0.80, 0.55, 0.15)) + (1.0,),  # amber
    "ricochet":    _pre_tint((0.95, 0.90, 0.45)) + (1.0,),  # pale yellow
    "executioner": _pre_tint((0.92, 0.52, 0.40)) + (1.0,),  # coral-orange
    "prism":       _pre_tint((0.96, 0.95, 0.88)) + (1.0,),  # cream
    "bell":        _pre_tint((0.62, 0.48, 0.82)) + (1.0,),  # violet
    "piercer":     _pre_tint((0.93, 0.62, 0.18)) + (1.0,),  # orange-gold
    "marker":      _pre_tint((0.94, 0.86, 0.48)) + (1.0,),  # pale gold
    "resonance":   _pre_tint((0.70, 0.69, 0.71)) + (1.0,),  # neutral
    "harvest":     _pre_tint((0.55, 0.80, 0.48)) + (1.0,),  # pale green
    "trapper":     _pre_tint((0.55, 0.40, 0.28)) + (1.0,),  # earth brown
    "sentinel":    _pre_tint((0.55, 0.72, 0.88)) + (1.0,),  # pale blue
    "rhythm":      _pre_tint((0.80, 0.28, 0.28)) + (1.0,),  # red
    "current":     _pre_tint((0.60, 0.80, 0.92)) + (1.0,),  # ice blue
    "disruptor":   _pre_tint((0.80, 0.48, 0.80)) + (1.0,),  # magenta
}

# Rune power scaling reference (from tower_bodies_v2.json)
# Each grade roughly: G1=1.0x, G2≈1.5x, G3≈2.3x, G4≈3.7x, G5≈5.9x damage
# Visual growth should feel proportional

def mats(base: dict, accent_name: str, grade: int) -> dict:
    m = base.copy()
    m[accent_name] = ACCENT[accent_name] + (1.0,)
    if grade >= 5:
        m["glow"] = GLOW
    return m

# --------------------------------------------------------------------------- .model helpers
def write_model(path: Path, materials: dict, entries: list[dict]) -> None:
    lines = [":materials"]
    for name, rgba in materials.items():
        r, g, b, a = rgba[:4]
        lines.append(f"[name:{name};color:RGBA({r:.3f},{g:.3f},{b:.3f},{a:.3f});scale:(1.00,1.00);shader:Default;mapping:0;valueA:0.35;valueB:0.25;]")
    lines.append(""); lines.append(":models")
    for e in entries:
        mats_list = e.get("materials", ["stone"])
        lines.append(f"[name:;collection:{e['collection']};type:{e['type']};"
                     f"position:({e['position'][0]:.3f},{e['position'][1]:.3f},{e['position'][2]:.3f});"
                     f"rotation:({e.get('rotation',[0,0,0])[0]:.3f},{e.get('rotation',[0,0,0])[1]:.3f},{e.get('rotation',[0,0,0])[2]:.3f});"
                     f"scale:({e.get('scale',[1,1,1])[0]:.3f},{e.get('scale',[1,1,1])[1]:.3f},{e.get('scale',[1,1,1])[2]:.3f});"
                     f"group:;locked:False;hidden:False;materials:{'+'.join(mats_list)};]")
    path.write_text("\n".join(lines) + "\n")

# --------------------------------------------------------------------------- 14 DISTINCT SKELETONS

# 1. HUNTER — Tall narrow spire with focusing lens
def hunter_designs(g: int):
    a = "hunter"
    base_h = 0.25
    spire_h = 1.0 + 0.5 * g      # G1=1.5, G5=3.5
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.9, base_h, 0.9), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h + spire_h/2, 0), "scale": (0.3, spire_h, 0.3), "materials": ["stone_light", "stone"]},
    ]
    # Focusing rings (structural, not decorative) - one per grade
    for r in range(g):
        z = base_h + spire_h - 0.2 - r * 0.25
        entries.append({"collection": "Greebles", "type": "detail_panelBolts", "position": (0, z, 0), "scale": (0.45, 0.06, 0.45), "rotation": (90, 0, 0), "materials": [a]})
    # Top lens assembly
    entries.append({"collection": "Blasters", "type": "largeBlaster_barrelDouble", "position": (0, base_h + spire_h + 0.12, 0), "scale": (0.4, 0.2, 0.4), "materials": ["metal", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, base_h + spire_h + 0.35, 0), "scale": (0.25, 0.25, 0.25), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal": METAL}, a, g), entries

# 2. RICOCHET — Wide shallow dish with angled deflector plates
def ricochet_designs(g: int):
    a = "ricochet"
    base_h = 0.2
    dish_h = 0.15
    post_h = 0.3 + 0.15 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (1.1, base_h, 1.1), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h + dish_h/2, 0), "scale": (1.0, dish_h, 1.0), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + dish_h + post_h/2, 0), "scale": (0.35, post_h, 0.35), "materials": ["stone", "stone_dark"]},
    ]
    # Deflector plates - G1=3, G2=4, G3=5, G4=6, G5=7
    num = g + 2
    for p in range(num):
        ang = p * 360.0 / num
        entries.append({"collection": "Structures", "type": "plate-metal", "position": (0.6 * math.cos(math.radians(ang)), base_h + dish_h + post_h * 0.5, 0.6 * math.sin(math.radians(ang))), "scale": (0.7, 0.22, 0.06), "rotation": (38, ang, 8), "materials": ["metal_light", a]})
    if g >= 3:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, base_h + dish_h + post_h + 0.12, 0), "scale": (0.45, 0.45, 0.45), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + dish_h + post_h + 0.45, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal_light": METAL_LIGHT}, a, g), entries

# 3. EXECUTIONER — Heavy block with descending blade slabs
def executioner_designs(g: int):
    a = "executioner"
    base_h = 0.3
    block_h = 0.6 + 0.2 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (1.05, base_h, 1.05), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + block_h/2, 0), "scale": (0.7, block_h, 0.7), "materials": ["stone", "stone_dark"]},
    ]
    # Blade slabs - G1=1, G2=2, G3=3, G4=4, G5=4 (cardinal)
    num = min(g, 4)
    for b in range(num):
        ang = b * 90.0
        entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": (0.65 * math.cos(math.radians(ang)), base_h + block_h * 0.5, 0.65 * math.sin(math.radians(ang))), "scale": (0.55 + 0.08 * g, 0.1, 0.22), "rotation": (0, ang, 6), "materials": ["metal", a]})
    if g >= 4:
        entries.append({"collection": "Structures", "type": "planks-flat-structural", "position": (0, base_h + block_h + 0.1, 0), "scale": (0.85, 0.08, 0.85), "rotation": (0, 45, 0), "materials": ["wood", "wood_dark", a]})
    if g >= 5:
        entries.append({"collection": "Blasters", "type": "largeBlaster_barrelDouble", "position": (0, base_h + block_h + 0.35, 0), "scale": (0.65, 0.4, 0.65), "materials": [a, "metal_dark", "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "wood": WOOD, "wood_dark": WOOD_DARK, "metal": METAL, "metal_dark": METAL_DARK}, a, g), entries

# 4. PRISM — Four corner pillars with central hub
def prism_designs(g: int):
    a = "prism"
    base_h = 0.18
    hub_h = 0.3 + 0.1 * g
    pillar_h = 0.7 + 0.3 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + hub_h/2, 0), "scale": (0.35, hub_h, 0.35), "materials": ["stone_light", "stone"]},
    ]
    # 4 corner pillars
    for c in range(4):
        ang = c * 90.0 + 45.0
        entries.append({"collection": "Structures", "type": "structure-wood", "position": (0.5 * math.cos(math.radians(ang)), base_h + hub_h + pillar_h/2, 0.5 * math.sin(math.radians(ang))), "scale": (0.25, pillar_h, 0.25), "materials": [a, "stone_light"]})
    if g >= 3:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, base_h + hub_h + pillar_h + 0.1, 0), "scale": (0.35, 0.35, 0.35), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + hub_h + pillar_h + 0.45, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal_light": METAL_LIGHT}, a, g), entries

# 5. BELL — Column with flared bell and nested echo rings
def bell_designs(g: int):
    a = "bell"
    base_h = 0.2
    col_h = 0.8 + 0.25 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h + col_h/2, 0), "scale": (0.38, col_h, 0.38), "materials": ["stone_light", "stone"]},
        {"collection": "Structures", "type": "structure-wood-corner", "position": (0, base_h + col_h, 0), "scale": (0.65, 0.25, 0.65), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "plate-metal", "position": (0, base_h + col_h + 0.15, 0), "scale": (0.75, 0.15, 0.75), "materials": ["metal", a]},
    ]
    # Echo rings - G1=1, G2=2, G3=2, G4=3, G5=3
    for r in range(min(g + 1, 3)):
        entries.append({"collection": "Greebles", "type": "detail_ventRound", "position": (0, base_h + col_h + 0.35 + r * 0.16, 0), "scale": (0.6 - r * 0.07, 0.06, 0.6 - r * 0.07), "materials": [a, "stone_dark"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, base_h + col_h + 0.35 + 0.48, 0), "scale": (0.25, 0.25, 0.25), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal": METAL, "metal_dark": METAL_DARK}, a, g), entries

# 6. PIERCER — Central rail with stabilizing fins
def piercer_designs(g: int):
    a = "piercer"
    base_h = 0.18
    rail_h = 1.0 + 0.3 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + rail_h/2, 0), "scale": (0.3, rail_h, 0.3), "materials": ["metal", "metal_dark"]},
    ]
    # 4 stabilizing fins
    for f in range(4):
        ang = f * 90.0
        entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": (0.48 * math.cos(math.radians(ang)), base_h + rail_h * 0.5, 0.48 * math.sin(math.radians(ang))), "scale": (0.5 + 0.06 * g, 0.08, 0.2), "rotation": (0, ang, 4), "materials": ["metal", a]})
    if g >= 3:
        entries.append({"collection": "Blasters", "type": "largeBlaster_barrelDouble", "position": (0, base_h + rail_h + 0.12, 0), "scale": (0.38, 0.25, 0.38), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + rail_h + 0.4, 0), "scale": (0.32, 0.32, 0.32), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal": METAL, "metal_dark": METAL_DARK, "metal_light": METAL_LIGHT}, a, g), entries

# 7. MARKER — Four posts with open lantern frame
def marker_designs(g: int):
    a = "marker"
    base_h = 0.18
    post_h = 0.9 + 0.2 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.9, base_h, 0.9), "materials": ["stone", "stone_dark"]},
    ]
    for c in range(4):
        ang = c * 90.0 + 45.0
        entries.append({"collection": "Structures", "type": "structure-wood", "position": (0.42 * math.cos(math.radians(ang)), base_h + post_h/2, 0.42 * math.sin(math.radians(ang))), "scale": (0.16, post_h, 0.16), "materials": ["metal_light", "stone"]})
    entries.append({"collection": "Structures", "type": "planks-flat-structural", "position": (0, base_h + post_h + 0.05, 0), "scale": (0.6, 0.08, 0.6), "rotation": (0, 45, 0), "materials": ["metal", a]})
    if g >= 3:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, base_h + post_h + 0.18, 0), "scale": (0.3, 0.3, 0.3), "materials": [a, "glow"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + post_h + 0.45, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal": METAL, "metal_light": METAL_LIGHT}, a, g), entries

# 8. RESONANCE — Tiered monolith with expanding rings
def resonance_designs(g: int):
    a = "resonance"
    base_h = 0.2
    tier_h = 0.28
    tiers = g + 1  # 2..6
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (1.1, base_h, 1.1), "materials": ["stone", "stone_dark"]},
    ]
    for t in range(tiers):
        s = 1.0 - t * 0.1
        entries.append({"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + tier_h * (t + 0.5), 0), "scale": (1.1 * s, tier_h, 1.1 * s), "materials": ["stone", "stone_dark"]})
        entries.append({"collection": "Greebles", "type": "detail_ventRound", "position": (0, base_h + tier_h * (t + 0.5), 0), "scale": (0.48 + t * 0.1, 0.05, 0.48 + t * 0.1), "materials": [a, "stone_dark"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + tier_h * tiers + 0.22, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK}, a, g), entries

# 9. HARVEST — Column with basin and spreading rim plates
def harvest_designs(g: int):
    a = "harvest"
    base_h = 0.18
    col_h = 0.4 + 0.15 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h + col_h/2, 0), "scale": (0.35, col_h, 0.35), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood-corner", "position": (0, base_h + col_h + 0.14, 0), "scale": (0.55 + 0.04 * g, 0.22, 0.55 + 0.04 * g), "materials": ["stone", a]},
    ]
    # Rim plates - one per grade
    for r in range(g):
        entries.append({"collection": "Structures", "type": "plate-metal", "position": (0, base_h + col_h + 0.35 + r * 0.09, 0), "scale": (0.65 + r * 0.08, 0.06, 0.65 + r * 0.08), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + col_h + 0.35 + g * 0.09 + 0.2, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal_light": METAL_LIGHT}, a, g), entries

# 10. TRAPPER — Platform with paired jaw mechanisms
def trapper_designs(g: int):
    a = "trapper"
    base_h = 0.2
    post_h = 0.3 + 0.1 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["wood", "wood_dark"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + post_h/2, 0), "scale": (0.32, post_h, 0.32), "materials": ["stone", "stone_dark"]},
    ]
    # Jaw pairs - one per side per grade (capped)
    for side in range(4):
        ang = side * 90.0
        for j in range(min(g, 2)):  # max 2 per side
            entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": ((0.45 + j * 0.08) * math.cos(math.radians(ang)), base_h + post_h + 0.08, (0.45 + j * 0.08) * math.sin(math.radians(ang))), "scale": (0.26, 0.09, 0.16), "rotation": (0, ang + 180, 8), "materials": ["metal", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + post_h + 0.55, 0), "scale": (0.32, 0.32, 0.32), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "wood": WOOD, "wood_dark": WOOD_DARK, "metal": METAL, "metal_dark": METAL_DARK}, a, g), entries

# 11. SENTINEL — Wall with four corner keeps
def sentinel_designs(g: int):
    a = "sentinel"
    base_h = 0.25
    wall_h = 0.4 + 0.1 * g
    keep_h = 0.6 + 0.15 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (1.1, base_h, 1.1), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + wall_h/2, 0), "scale": (0.7, wall_h, 0.7), "materials": ["stone", "stone_dark"]},
    ]
    for k in range(4):
        ang = k * 90.0 + 45.0
        entries.append({"collection": "Structures", "type": "structure-wood-fortified", "position": (0.5 * math.cos(math.radians(ang)), base_h + wall_h + keep_h/2, 0.5 * math.sin(math.radians(ang))), "scale": (0.3, keep_h, 0.3), "materials": ["stone", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, base_h + wall_h + keep_h + 0.18, 0), "scale": (0.3, 0.3, 0.3), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK}, a, g), entries

# 12. RHYTHM — Alternating wide/narrow drum stack
def rhythm_designs(g: int):
    a = "rhythm"
    base_h = 0.18
    drum_h = 0.3
    drums = g + 1  # 2..6
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone_dark", "stone"]},
    ]
    for d in range(drums):
        wide = d % 2 == 0
        s = 0.7 if wide else 0.45
        entries.append({"collection": "Structures", "type": "structure-wood-fortified" if wide else "structure-wood", "position": (0, base_h + drum_h * (d + 0.5), 0), "scale": (s, drum_h, s), "materials": [a if wide else "stone", "stone_dark" if not wide else "stone"]})
    # Top beater
    entries.append({"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + drum_h * drums + 0.18, 0), "scale": (0.65, 0.3 + 0.06 * g, 0.65), "materials": [a, "stone"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + drum_h * drums + 0.45, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal": METAL}, a, g), entries

# 13. CURRENT — Column with cooling fins
def current_designs(g: int):
    a = "current"
    base_h = 0.18
    col_h = 0.7 + 0.2 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h + col_h/2, 0), "scale": (0.32, col_h, 0.32), "materials": ["stone_light", "stone"]},
    ]
    for f in range(4):
        ang = f * 90.0
        entries.append({"collection": "Structures", "type": "plate-metal", "position": (0.48 * math.cos(math.radians(ang)), base_h + col_h * 0.45, 0.48 * math.sin(math.radians(ang))), "scale": (0.52, 0.4 * g, 0.06), "rotation": (10, ang, 6), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + col_h + 0.22, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal_light": METAL_LIGHT}, a, g), entries

# 14. DISRUPTOR — Fractured spire with orbiting shards
def disruptor_designs(g: int):
    a = "disruptor"
    base_h = 0.2
    spire_h = 0.8 + 0.25 * g
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, base_h/2, 0), "scale": (0.95, base_h, 0.95), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, base_h + spire_h/2, 0), "scale": (0.28, spire_h, 0.28), "materials": ["stone_dark", a]},
    ]
    shards = g + 2  # 3..7
    for s in range(shards):
        ang = s * 360.0 / shards
        entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": (0.42 * math.cos(math.radians(ang)), base_h + spire_h * 0.55, 0.42 * math.sin(math.radians(ang))), "scale": (0.3, 0.07, 0.12), "rotation": (16, ang, 10), "materials": ["metal_dark", a]})
    if g >= 3:
        entries.append({"collection": "Greebles", "type": "detail_ventSquare", "position": (0, base_h + spire_h * 0.5, 0), "scale": (0.16, 0.22, 0.16), "materials": [a, "glow"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, base_h + spire_h + 0.28, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal_dark": METAL_DARK}, a, g), entries

# --------------------------------------------------------------------------- REGISTRY
DESIGNS = {
    "hunter": hunter_designs, "ricochet": ricochet_designs, "executioner": executioner_designs,
    "prism": prism_designs, "bell": bell_designs, "piercer": piercer_designs,
    "marker": marker_designs, "resonance": resonance_designs, "harvest": harvest_designs,
    "trapper": trapper_designs, "sentinel": sentinel_designs, "rhythm": rhythm_designs,
    "current": current_designs, "disruptor": disruptor_designs,
}

def generate_all():
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    GLB_DIR.mkdir(parents=True, exist_ok=True)
    meta = {}
    for fam, fn in DESIGNS.items():
        print(f"\n=== {fam} ===")
        for g in range(1, 6):
            materials, entries = fn(g)
            mp = MODEL_DIR / f"{fam}_g{g}.model"
            write_model(mp, materials, entries)
            gp = GLB_DIR / f"{fam}_g{g}.glb"
            convert(mp, gp)
            shutil.copy2(gp, GLB_DIR / f"{fam}_g{g}_idle.glb")
            meta[f"{fam}_g{g}"] = {"idle_y": 0.45, "rune_y": 2.0}
            print(f"  {fam}_g{g}: {len(entries)} comps")
    existing = {}
    if META_PATH.exists():
        existing = json.loads(META_PATH.read_text()).get("models", {})
    existing.update(meta)
    META_PATH.write_text(json.dumps({"doc": "idle/rune heights", "models": existing}, indent=1))
    print(f"\nDone: {len(meta)} models")

if __name__ == "__main__":
    generate_all()