#!/usr/bin/env python3
"""RuneCraft Asset Forge tower design system — SIMPLIFIED v2.

Design rules:
- MINIMAL components per tower (3-6 max)
- NO water/liquid textures
- Each family has a DISTINCT skeleton/architecture
- Center rotating/orbiting piece = the identity marker
- 5 grades = visible structural steps, not just decorations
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

# --------------------------------------------------------------------------- palette
STONE = (0.60, 0.58, 0.64, 1.0)
STONE_DARK = (0.42, 0.40, 0.46, 1.0)
STONE_LIGHT = (0.78, 0.76, 0.82, 1.0)
WOOD = (0.70, 0.48, 0.30, 1.0)
WOOD_DARK = (0.50, 0.32, 0.18, 1.0)
METAL = (0.56, 0.55, 0.75, 1.0)
METAL_DARK = (0.38, 0.37, 0.63, 1.0)
METAL_LIGHT = (0.70, 0.69, 0.73, 1.0)
GLOW = (1.0, 0.0, 1.0, 1.0)

ACCENT = {
    "hunter": (0.80, 0.55, 0.15),      # amber
    "ricochet": (0.95, 0.90, 0.45),    # pale yellow
    "executioner": (0.92, 0.52, 0.40), # coral-orange
    "prism": (0.96, 0.95, 0.88),       # cream
    "bell": (0.62, 0.48, 0.82),        # violet
    "piercer": (0.93, 0.62, 0.18),     # orange-gold
    "marker": (0.94, 0.86, 0.48),      # pale gold
    "resonance": (0.70, 0.69, 0.71),   # neutral
    "harvest": (0.55, 0.80, 0.48),     # pale green
    "trapper": (0.55, 0.40, 0.28),     # earth brown
    "sentinel": (0.55, 0.72, 0.88),    # pale blue
    "rhythm": (0.80, 0.28, 0.28),      # red
    "current": (0.60, 0.80, 0.92),     # ice blue
    "disruptor": (0.80, 0.48, 0.80),   # magenta
}

def mats(base: dict, accent_name: str, grade: int) -> dict:
    m = base.copy()
    m[accent_name] = ACCENT[accent_name] + (1.0,)
    if grade >= 5:
        m["glow"] = GLOW
    return m

# --------------------------------------------------------------------------- .model helpers
def write_model(path: Path, materials: dict, entries: list[dict]) -> None:
    lines = [":materials"]
    for name, (r, g, b, a) in materials.items():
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

# --------------------------------------------------------------------------- 14 distinct skeletons

def hunter_designs(g: int):
    """Tall spire + rotating focus rings around center."""
    a = "hunter"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.15, 0), "scale": (1.0, 0.3, 1.0), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.3 + 0.55 * g, 0), "scale": (0.35, 1.1 * g, 0.35), "materials": ["stone_light", "stone"]},
    ]
    for r in range(g):
        z = 0.3 + 1.1 * g - 0.25 - r * 0.22
        entries.append({"collection": "Greebles", "type": "detail_panelBolts", "position": (0, z, 0), "scale": (0.55, 0.08, 0.55), "rotation": (90, 0, 0), "materials": [a]})
    entries.append({"collection": "Blasters", "type": "largeBlaster_barrelDouble", "position": (0, 0.3 + 1.1 * g + 0.15, 0), "scale": (0.45, 0.25, 0.45), "materials": ["metal", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, 0.3 + 1.1 * g + 0.45, 0), "scale": (0.3, 0.3, 0.3), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal": METAL}, a, g), entries

def ricochet_designs(g: int):
    """Wide dish + orbiting deflector plates."""
    a = "ricochet"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.14, 0), "scale": (1.15, 0.28, 1.15), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.14 + 0.25 * g, 0), "scale": (0.4, 0.5 * g, 0.4), "materials": ["stone", "stone_dark"]},
    ]
    num = g + 1
    for p in range(num):
        ang = p * 360.0 / num
        entries.append({"collection": "Structures", "type": "plate-metal", "position": (0.65 * math.cos(math.radians(ang)), 0.14 + 0.25 * g, 0.65 * math.sin(math.radians(ang))), "scale": (0.75, 0.28, 0.08), "rotation": (40, ang, 10), "materials": ["metal_light", a]})
    if g >= 3:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, 0.14 + 0.25 * g + 0.2, 0), "scale": (0.5, 0.5, 0.5), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.14 + 0.25 * g + 0.6, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal_light": METAL_LIGHT}, a, g), entries

def executioner_designs(g: int):
    """Heavy block + blade slabs (rotating)."""
    a = "executioner"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.19, 0), "scale": (1.05, 0.38, 1.05), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.19 + 0.4 * g, 0), "scale": (0.55, 0.8 * g, 0.55), "materials": ["stone", "stone_dark"]},
    ]
    num = min(g, 4)
    for b in range(num):
        ang = b * 90.0
        entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": (0.68 * math.cos(math.radians(ang)), 0.19 + 0.4 * g, 0.68 * math.sin(math.radians(ang))), "scale": (0.5 + 0.1 * g, 0.12, 0.25), "rotation": (0, ang, 8), "materials": ["metal", a]})
    if g >= 4:
        entries.append({"collection": "Structures", "type": "planks-flat-structural", "position": (0, 0.19 + 0.4 * g + 0.15, 0), "scale": (0.9, 0.1, 0.9), "rotation": (0, 45, 0), "materials": ["wood", "wood_dark", a]})
    if g >= 5:
        entries.append({"collection": "Blasters", "type": "largeBlaster_barrelDouble", "position": (0, 0.19 + 0.4 * g + 0.4, 0), "scale": (0.7, 0.45, 0.7), "materials": [a, "metal_dark", "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "wood": WOOD, "wood_dark": WOOD_DARK, "metal": METAL, "metal_dark": METAL_DARK}, a, g), entries

def prism_designs(g: int):
    """4 corner pillars + central hub."""
    a = "prism"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.125, 0), "scale": (1.0, 0.25, 1.0), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.125 + 0.2 * g, 0), "scale": (0.38, 0.4 * g, 0.38), "materials": ["stone_light", "stone"]},
    ]
    for c in range(4):
        ang = c * 90.0 + 45.0
        entries.append({"collection": "Structures", "type": "structure-wood", "position": (0.55 * math.cos(math.radians(ang)), 0.125 + 0.2 * g + 0.5 * g, 0.55 * math.sin(math.radians(ang))), "scale": (0.28, 0.8 * g, 0.28), "materials": [a, "stone_light"]})
    if g >= 3:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, 0.125 + 0.2 * g + 0.8 * g + 0.15, 0), "scale": (0.38, 0.38, 0.38), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.125 + 0.2 * g + 0.8 * g + 0.5, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal_light": METAL_LIGHT}, a, g), entries

def bell_designs(g: int):
    """Column + flared bell + echo rings."""
    a = "bell"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.15, 0), "scale": (1.0, 0.3, 1.0), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.15 + 0.5 * g, 0), "scale": (0.4, 1.0 * g, 0.4), "materials": ["stone_light", "stone"]},
        {"collection": "Structures", "type": "structure-wood-corner", "position": (0, 0.15 + 1.0 * g, 0), "scale": (0.7, 0.3, 0.7), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "plate-metal", "position": (0, 0.15 + 1.0 * g + 0.18, 0), "scale": (0.8, 0.18, 0.8), "materials": ["metal", a]},
    ]
    for r in range(min(g + 1, 3)):
        entries.append({"collection": "Greebles", "type": "detail_ventRound", "position": (0, 0.15 + 1.0 * g + 0.4 + r * 0.18, 0), "scale": (0.65 - r * 0.08, 0.08, 0.65 - r * 0.08), "materials": [a, "stone_dark"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, 0.15 + 1.0 * g + 0.4 + 0.54, 0), "scale": (0.28, 0.28, 0.28), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal": METAL, "metal_dark": METAL_DARK}, a, g), entries

def piercer_designs(g: int):
    """Central rail + stabilizing fins."""
    a = "piercer"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.125, 0), "scale": (1.0, 0.25, 1.0), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.125 + 0.6 * g, 0), "scale": (0.32, 1.2 * g, 0.32), "materials": ["metal", "metal_dark"]},
    ]
    for f in range(4):
        ang = f * 90.0
        entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": (0.5 * math.cos(math.radians(ang)), 0.125 + 0.6 * g, 0.5 * math.sin(math.radians(ang))), "scale": (0.5 + 0.08 * g, 0.1, 0.22), "rotation": (0, ang, 5), "materials": ["metal", a]})
    if g >= 3:
        entries.append({"collection": "Blasters", "type": "largeBlaster_barrelDouble", "position": (0, 0.125 + 1.2 * g + 0.15, 0), "scale": (0.42, 0.3, 0.42), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.125 + 1.2 * g + 0.5, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal": METAL, "metal_dark": METAL_DARK, "metal_light": METAL_LIGHT}, a, g), entries

def marker_designs(g: int):
    """4 posts + open lantern frame + beacon."""
    a = "marker"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.125, 0), "scale": (0.95, 0.25, 0.95), "materials": ["stone", "stone_dark"]},
    ]
    for c in range(4):
        ang = c * 90.0 + 45.0
        entries.append({"collection": "Structures", "type": "structure-wood", "position": (0.45 * math.cos(math.radians(ang)), 0.125 + 0.5 * g, 0.45 * math.sin(math.radians(ang))), "scale": (0.18, 1.0 * g, 0.18), "materials": ["metal_light", "stone"]})
    entries.append({"collection": "Structures", "type": "planks-flat-structural", "position": (0, 0.125 + 1.0 * g + 0.05, 0), "scale": (0.65, 0.1, 0.65), "rotation": (0, 45, 0), "materials": ["metal", a]})
    if g >= 3:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, 0.125 + 1.0 * g + 0.2, 0), "scale": (0.32, 0.32, 0.32), "materials": [a, "glow"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.125 + 1.0 * g + 0.5, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal": METAL, "metal_light": METAL_LIGHT}, a, g), entries

def resonance_designs(g: int):
    """Tiered monolith + expanding rings."""
    a = "resonance"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.15, 0), "scale": (1.15, 0.3, 1.15), "materials": ["stone", "stone_dark"]},
    ]
    tiers = g + 1
    for t in range(tiers):
        s = 1.0 - t * 0.12
        entries.append({"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.15 + 0.3 * (t + 0.5), 0), "scale": (1.15 * s, 0.3, 1.15 * s), "materials": ["stone", "stone_dark"]})
        entries.append({"collection": "Greebles", "type": "detail_ventRound", "position": (0, 0.15 + 0.3 * (t + 0.5), 0), "scale": (0.5 + t * 0.12, 0.06, 0.5 + t * 0.12), "materials": [a, "stone_dark"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.15 + 0.3 * tiers + 0.25, 0), "scale": (0.4, 0.4, 0.4), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK}, a, g), entries

def harvest_designs(g: int):
    """Column + basin bowl + rim plates."""
    a = "harvest"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.14, 0), "scale": (1.0, 0.28, 1.0), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.14 + 0.25 * g, 0), "scale": (0.38, 0.5 * g, 0.38), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood-corner", "position": (0, 0.14 + 0.25 * g + 0.18, 0), "scale": (0.6 + 0.05 * g, 0.28, 0.6 + 0.05 * g), "materials": ["stone", a]},
    ]
    for r in range(g):
        entries.append({"collection": "Structures", "type": "plate-metal", "position": (0, 0.14 + 0.25 * g + 0.4 + r * 0.1, 0), "scale": (0.7 + 0.1 * r, 0.07, 0.7 + 0.1 * r), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.14 + 0.25 * g + 0.4 + g * 0.1 + 0.2, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal_light": METAL_LIGHT}, a, g), entries

def trapper_designs(g: int):
    """Platform + jaw pairs (simpler)."""
    a = "trapper"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.15, 0), "scale": (1.0, 0.3, 1.0), "materials": ["wood", "wood_dark"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.15 + 0.2 * g, 0), "scale": (0.35, 0.4 * g, 0.35), "materials": ["stone", "stone_dark"]},
    ]
    for side in range(4):
        ang = side * 90.0
        for j in range(min(g, 3)):
            entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": ((0.5 + j * 0.1) * math.cos(math.radians(ang)), 0.15 + 0.2 * g + 0.1, (0.5 + j * 0.1) * math.sin(math.radians(ang))), "scale": (0.28, 0.1, 0.18), "rotation": (0, ang + 180, 10), "materials": ["metal", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.15 + 0.2 * g + 0.7, 0), "scale": (0.35, 0.35, 0.35), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "wood": WOOD, "wood_dark": WOOD_DARK, "metal": METAL, "metal_dark": METAL_DARK}, a, g), entries

def sentinel_designs(g: int):
    """Wall + 4 corner keeps."""
    a = "sentinel"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.175, 0), "scale": (1.15, 0.35, 1.15), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.175 + 0.3 * g, 0), "scale": (0.75, 0.6 * g, 0.75), "materials": ["stone", "stone_dark"]},
    ]
    for k in range(4):
        ang = k * 90.0 + 45.0
        entries.append({"collection": "Structures", "type": "structure-wood-fortified", "position": (0.55 * math.cos(math.radians(ang)), 0.175 + 0.3 * g + 0.4 * g, 0.55 * math.sin(math.radians(ang))), "scale": (0.32, 0.8 * g, 0.32), "materials": ["stone", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_light", "position": (0, 0.175 + 0.7 * g + 0.2, 0), "scale": (0.32, 0.32, 0.32), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK}, a, g), entries

def rhythm_designs(g: int):
    """Alternating drums + top beater."""
    a = "rhythm"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.14, 0), "scale": (1.0, 0.28, 1.0), "materials": ["stone_dark", "stone"]},
    ]
    drums = g + 1
    for d in range(drums):
        wide = d % 2 == 0
        s = 0.75 if wide else 0.48
        entries.append({"collection": "Structures", "type": "structure-wood-fortified" if wide else "structure-wood", "position": (0, 0.14 + 0.35 * (d + 0.5), 0), "scale": (s, 0.35, s), "materials": [a if wide else "stone", "stone_dark" if not wide else "stone"]})
    entries.append({"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.14 + 0.35 * drums + 0.2, 0), "scale": (0.7, 0.35 + 0.08 * g, 0.7), "materials": [a, "stone"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.14 + 0.35 * drums + 0.5, 0), "scale": (0.4, 0.4, 0.4), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal": METAL}, a, g), entries

def current_designs(g: int):
    """Column + cooling fins."""
    a = "current"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.14, 0), "scale": (1.0, 0.28, 1.0), "materials": ["stone", "stone_dark"]},
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.14 + 0.4 * g, 0), "scale": (0.35, 0.8 * g, 0.35), "materials": ["stone_light", "stone"]},
    ]
    for f in range(4):
        ang = f * 90.0
        entries.append({"collection": "Structures", "type": "plate-metal", "position": (0.5 * math.cos(math.radians(ang)), 0.14 + 0.4 * g, 0.5 * math.sin(math.radians(ang))), "scale": (0.55, 0.45 * g, 0.07), "rotation": (12, ang, 8), "materials": ["metal_light", a]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.14 + 0.8 * g + 0.25, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "stone_light": STONE_LIGHT, "metal_light": METAL_LIGHT}, a, g), entries

def disruptor_designs(g: int):
    """Spire + orbiting shards."""
    a = "disruptor"
    entries = [
        {"collection": "Structures", "type": "structure-wood", "position": (0, 0.15, 0), "scale": (1.0, 0.3, 1.0), "materials": ["stone_dark", "stone"]},
        {"collection": "Structures", "type": "structure-wood-fortified", "position": (0, 0.15 + 0.5 * g, 0), "scale": (0.3, 1.0 * g, 0.3), "materials": ["stone_dark", a]},
    ]
    shards = g + 2
    for s in range(shards):
        ang = s * 360.0 / shards
        entries.append({"collection": "Structures", "type": "plate-metal-damaged", "position": (0.45 * math.cos(math.radians(ang)), 0.15 + 0.5 * g, 0.45 * math.sin(math.radians(ang))), "scale": (0.32, 0.08, 0.14), "rotation": (18, ang, 12), "materials": ["metal_dark", a]})
    if g >= 3:
        entries.append({"collection": "Greebles", "type": "detail_ventSquare", "position": (0, 0.15 + 0.5 * g, 0), "scale": (0.18, 0.25, 0.18), "materials": [a, "glow"]})
    if g >= 5:
        entries.append({"collection": "Vehicles", "type": "detail_lightRow%", "position": (0, 0.15 + 1.0 * g + 0.3, 0), "scale": (0.38, 0.38, 0.38), "materials": [a, "glow"]})
    return mats({"stone": STONE, "stone_dark": STONE_DARK, "metal_dark": METAL_DARK}, a, g), entries

# --------------------------------------------------------------------------- registry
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