#!/usr/bin/env python3
"""RuneCraft Asset Forge tower design system.

Generates .model files (editable Asset Forge source) and converts them to
Godot-compatible GLBs for the tower-body system.

Designs are specified in Python as lists of component placements:
    {
        "collection": "Structures",
        "type": "wall",
        "position": (x, y, z),
        "rotation": (rx, ry, rz),
        "scale": (sx, sy, sz),
        "materials": ["stone", "stoneDark"],
    }

Each tower family has G1-G5 with meaningful structural evolution.

Run:
    python3 tower_designs.py hunter  # generate all 5 grades for hunter
    python3 tower_designs.py all     # generate all 14 families x 5 grades
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT / "production" / "units" / "designs"
GLB_DIR = PROJECT / "assets" / "units" / "bodies"
META_PATH = GLB_DIR / "bodies_meta.json"

# Import the converter
sys.path.insert(0, str(PROJECT / "production" / "units" / "pipeline"))
from model_to_glb import parse_model, convert, geometry_for_type  # noqa: E402

# --------------------------------------------------------------------------- palette

# Accent colours per family (user-specified). These are the FUNCTION colour.
ACCENT = {
    "hunter": (0.78, 0.54, 0.12),     # warm focused amber/gold
    "ricochet": (0.95, 0.89, 0.49),   # pale yellow / reflective energy
    "prism": (0.96, 0.95, 0.89),      # soft white / cream crystal
    "bell": (0.60, 0.49, 0.80),       # violet / echo pulse
    "piercer": (0.91, 0.61, 0.18),    # orange-gold / directional strike
    "marker": (0.93, 0.85, 0.49),     # pale gold / signal beacon
    "resonance": (0.72, 0.71, 0.72),  # neutral stone with subtle pulse aura
    "harvest": (0.56, 0.79, 0.49),    # pale green / death-burst energy
    "trapper": (0.56, 0.42, 0.29),    # earthy brown + muted glow
    "sentinel": (0.56, 0.70, 0.85),   # cool pale blue / defensive core
    "rhythm": (0.78, 0.30, 0.30),     # red / cadence power
    "current": (0.62, 0.78, 0.89),    # icy light blue / slowing energy
    "disruptor": (0.78, 0.49, 0.78),  # pink-magenta / disruption energy
    "executioner": (0.91, 0.54, 0.43),# coral-orange / finishing strike
}

# Base materials (stone-ish, cohesive across the set)
STONE = (0.62, 0.60, 0.66)
STONE_DARK = (0.44, 0.42, 0.48)
STONE_LIGHT = (0.80, 0.78, 0.84)
WOOD = (0.72, 0.50, 0.32)
WOOD_DARK = (0.52, 0.34, 0.20)
METAL = (0.58, 0.57, 0.77)
METAL_DARK = (0.40, 0.39, 0.65)
METAL_LIGHT = (0.72, 0.71, 0.75)
GLOW_MAGENTA = (1.0, 0.0, 1.0)  # shader glow marker

# material name -> RGBA
PALETTE = {
    "stone": STONE + (1.0,),
    "stone_dark": STONE_DARK + (1.0,),
    "stone_light": STONE_LIGHT + (1.0,),
    "wood": WOOD + (1.0,),
    "wood_dark": WOOD_DARK + (1.0,),
    "metal": METAL + (1.0,),
    "metal_dark": METAL_DARK + (1.0,),
    "metal_light": METAL_LIGHT + (1.0,),
    "glow": GLOW_MAGENTA + (1.0,),
}


def mat(name: str, color: tuple[float, float, float, float]) -> str:
    """Register a material colour and return its name key."""
    PALETTE[name] = color
    return name


# --------------------------------------------------------------------------- .model writing

def model_header(materials: dict[str, tuple[float, float, float, float]]) -> str:
    lines = [":materials"]
    for name, (r, g, b, a) in materials.items():
        lines.append(
            f"[name:{name};color:RGBA({r:.3f},{g:.3f},{b:.3f},{a:.3f});"
            f"scale:(1.00,1.00);shader:Default;mapping:0;valueA:0.35;valueB:0.25;]"
        )
    lines.append("")
    lines.append(":models")
    return "\n".join(lines) + "\n"


def model_entry(collection: str, typ: str, pos: tuple[float, float, float],
                rot: tuple[float, float, float] = (0, 0, 0),
                scale: tuple[float, float, float] = (1, 1, 1),
                materials: list[str] | None = None) -> str:
    mats = materials or ["stone"]
    mats_str = "+".join(mats)
    return (
        f"[name:;collection:{collection};type:{typ};"
        f"position:({pos[0]:.4f},{pos[1]:.4f},{pos[2]:.4f});"
        f"rotation:({rot[0]:.4f},{rot[1]:.4f},{rot[2]:.4f});"
        f"scale:({scale[0]:.4f},{scale[1]:.4f},{scale[2]:.4f});"
        f"group:;locked:False;hidden:False;materials:{mats_str};]"
    )


def write_model(path: Path, materials: dict, entries: list[dict]) -> None:
    lines = [model_header(materials)]
    for e in entries:
        lines.append(model_entry(
            e["collection"], e["type"], e["position"],
            e.get("rotation", (0, 0, 0)), e.get("scale", (1, 1, 1)),
            e.get("materials", ["stone"]),
        ))
    path.write_text("\n".join(lines) + "\n")


# --------------------------------------------------------------------------- tower designs

def hunter_designs(grade: int) -> tuple[dict, list[dict]]:
    """Hunter: focus / repeated single-target hits. Amber accent.

    Architecture: A narrow focusing spire. The core motif is concentric
    focusing rings around a central lens column. G1 is a simple post with
    one ring; G5 is a tall multi-tier spire with a crowned lens assembly.
    Tall and slender — the most vertical of the three Phase C towers.
    """
    a = ACCENT["hunter"]
    mat("hunter_accent", a + (1.0,))

    entries = []

    # Base: wide stone plinth (grounded, readable)
    base_size = 1.0 + 0.1 * (grade - 1)
    base_h = 0.3
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone", "stone_dark"],
    })
    entries.append({
        "collection": "Structures", "type": "structure-wood-corner",
        "position": (0, base_h, 0),
        "scale": (base_size * 0.85, 0.45, base_size * 0.85),
        "materials": ["stone_light", "stone"],
    })

    # Central focusing column — tall and slender
    col_h = 1.2 + 0.3 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h + col_h / 2, 0),
        "scale": (0.4, col_h, 0.4),
        "materials": ["stone_light", "stone"],
    })

    # Focusing rings around the column (the "repeated hit" motif)
    # Each grade adds a ring; rings rotate around the center (idle part)
    num_rings = grade
    ring_spacing = col_h / (num_rings + 1)
    for r in range(1, num_rings + 1):
        z = base_h + col_h - 0.2 - r * ring_spacing
        ring_scale = 0.6 - (r - 1) * 0.07
        entries.append({
            "collection": "Greebles", "type": "detail_panelBolts",
            "position": (0, z, 0), "scale": (ring_scale, 0.1, ring_scale),
            "rotation": (90, 0, 0),
            "materials": ["hunter_accent"],
        })

    # Top: lens assembly
    lens_h = 0.25 + 0.1 * (grade - 1)
    entries.append({
        "collection": "Blasters", "type": "largeBlaster_barrelDouble",
        "position": (0, base_h + col_h + lens_h / 2 + 0.05, 0),
        "scale": (0.5, lens_h, 0.5),
        "materials": ["metal", "metal_dark", "hunter_accent"],
    })

    # G3+: upper focusing ring
    if grade >= 3:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + col_h + lens_h + 0.1, 0),
            "scale": (0.65, 0.12, 0.65),
            "materials": ["hunter_accent", "stone_dark"],
        })

    # G4: crown band
    if grade >= 4:
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (0, base_h + col_h + lens_h + 0.28, 0),
            "scale": (0.72, 0.09, 0.72),
            "rotation": (0, 45, 0),
            "materials": ["hunter_accent", "metal_light"],
        })

    # G5: focal crystal spire (glow marker)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + col_h + lens_h + 0.48, 0),
            "scale": (0.35, 0.35, 0.35),
            "materials": ["hunter_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,),
            "metal": METAL + (1.0,), "metal_dark": METAL_DARK + (1.0,),
            "metal_light": METAL_LIGHT + (1.0,),
            "hunter_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def ricochet_designs(grade: int) -> tuple[dict, list[dict]]:
    """Ricochet: bounce / chained targets. Pale yellow accent.

    Architecture: A wide, low dish-like deflector array. The core motif is
    angled reflective plates that suggest bouncing projectiles. Lower and
    wider than Hunter — broader silhouette with prominent side elements.
    Orbiting plates rotate around the center (idle part).
    """
    a = ACCENT["ricochet"]
    mat("ricochet_accent", a + (1.0,))

    entries = []

    # Base: wide, low stone platform
    base_size = 1.15 + 0.1 * (grade - 1)
    base_h = 0.28
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })
    entries.append({
        "collection": "Structures", "type": "planks-flat-structural",
        "position": (0, base_h, 0),
        "scale": (base_size * 0.9, 0.1, base_size * 0.9),
        "rotation": (0, 45, 0),
        "materials": ["stone_light", "stone"],
    })

    # Central post — short, stout
    col_h = 0.65 + 0.1 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + col_h / 2, 0),
        "scale": (0.45, col_h, 0.45),
        "materials": ["stone", "stone_dark"],
    })

    # Angled deflector plates — the "bounce" motif, radiating outward
    num_plates = grade + 1  # G1=2 ... G5=6
    plate_radius = 0.65 + 0.08 * (grade - 1)
    for p in range(num_plates):
        angle = p * (360.0 / num_plates)
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (plate_radius * math.cos(math.radians(angle)),
                         base_h + col_h * 0.5,
                         plate_radius * math.sin(math.radians(angle))),
            "scale": (0.8, 0.3, 0.1),
            "rotation": (40, angle, 10),
            "materials": ["metal_light", "ricochet_accent"],
        })

    # G2+: inner orbiting ring (smaller plates that rotate)
    if grade >= 2:
        for p in range(num_plates):
            angle = p * (360.0 / num_plates) + 180.0 / num_plates
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (plate_radius * 0.5 * math.cos(math.radians(angle)),
                             base_h + col_h * 0.82,
                             plate_radius * 0.5 * math.sin(math.radians(angle))),
                "scale": (0.55, 0.18, 0.07),
                "rotation": (25, angle + 45, 5),
                "materials": ["ricochet_accent", "metal_dark"],
            })

    # G3+: central reflective dome
    if grade >= 3:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + col_h + 0.26, 0),
            "scale": (0.5, 0.5, 0.5),
            "materials": ["metal_light", "ricochet_accent"],
        })

    # G4: outer reflective crown ring
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + col_h + 0.58, 0),
            "scale": (0.92, 0.12, 0.92),
            "materials": ["ricochet_accent", "metal"],
        })

    # G5: spherical multi-reflector assembly (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + col_h + 0.86, 0),
            "scale": (0.4, 0.4, 0.4),
            "materials": ["ricochet_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal_light": METAL_LIGHT + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "metal": METAL + (1.0,),
            "ricochet_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def executioner_designs(grade: int) -> tuple[dict, list[dict]]:
    """Executioner: execute / low-HP finisher. Coral-orange accent.

    Architecture: A heavy bastion with blade slabs that suggest a
    descending strike. Massive, imposing, with strong downward visual
    weight. Blade slabs rotate around the center (idle part).
    """
    a = ACCENT["executioner"]
    mat("exec_accent", a + (1.0,))

    entries = []

    # Base: heavy stone platform, wider than tall
    base_size = 1.05 + 0.07 * (grade - 1)
    base_h = 0.38
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h, 0),
        "scale": (base_size * 0.88, 0.5, base_size * 0.88),
        "materials": ["stone", "stone_dark"],
    })

    # Bastion column — short, thick, imposing
    col_h = 0.8 + 0.15 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + col_h / 2, 0),
        "scale": (0.55, col_h, 0.55),
        "materials": ["stone", "stone_dark"],
    })

    # Blade slabs — the "execution" motif (rotate around center)
    num_blades = min(1 + (grade - 1), 4)  # G1=1 ... G5=4
    blade_len = 0.55 + 0.1 * (grade - 1)
    blade_h = 0.13
    for b in range(num_blades):
        angle = b * 90.0
        entries.append({
            "collection": "Structures", "type": "plate-metal-damaged",
            "position": (0.68 * math.cos(math.radians(angle)),
                         base_h + col_h * 0.5,
                         0.68 * math.sin(math.radians(angle))),
            "scale": (blade_len, blade_h, 0.28),
            "rotation": (0, angle, 8),
            "materials": ["metal", "exec_accent"],
        })

    # G2+: inner blade ring
    if grade >= 2:
        for b in range(num_blades):
            angle = b * 90.0 + 45.0
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (0.42 * math.cos(math.radians(angle)),
                             base_h + col_h * 0.5,
                             0.42 * math.sin(math.radians(angle))),
                "scale": (0.42, 0.1, 0.2),
                "rotation": (0, angle, 5),
                "materials": ["exec_accent", "metal_dark"],
            })

    # G3+: central channel block
    if grade >= 3:
        entries.append({
            "collection": "Greebles", "type": "detail_ventSquare",
            "position": (0, base_h + col_h * 0.5, 0),
            "scale": (0.32, 0.32, 0.32),
            "materials": ["stone_dark", "exec_accent"],
        })

    # G4: top crossbar
    if grade >= 4:
        entries.append({
            "collection": "Structures", "type": "planks-flat-structural",
            "position": (0, base_h + col_h + 0.16, 0),
            "scale": (0.92, 0.11, 0.92),
            "rotation": (0, 45, 0),
            "materials": ["wood", "wood_dark", "exec_accent"],
        })

    # G5: finishing blade crown (glow)
    if grade >= 5:
        entries.append({
            "collection": "Blasters", "type": "largeBlaster_barrelDouble",
            "position": (0, base_h + col_h + 0.48, 0),
            "scale": (0.72, 0.52, 0.72),
            "materials": ["exec_accent", "metal_dark", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "wood": WOOD + (1.0,),
            "wood_dark": WOOD_DARK + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "exec_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


# ============================================================
# PHASE E — Remaining 11 families
# ============================================================

def prism_designs(grade: int) -> tuple[dict, list[dict]]:
    """Prism: split / shared damage. Soft white/cream crystal accent.

    Architecture: Four corner crystal pillars fed by a central hub.
    The "split" motif is literal — damage divides into multiple beams.
    Crystals grow upward and outward with grade.
    """
    a = ACCENT["prism"]
    mat("prism_accent", a + (1.0,))

    entries = []

    # Base: low square platform
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.25
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone", "stone_dark"],
    })

    # Central hub
    hub_h = 0.4 + 0.1 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + hub_h / 2, 0),
        "scale": (0.4, hub_h, 0.4),
        "materials": ["stone_light", "stone"],
    })

    # Four corner crystal pillars — the "split" motif
    num_pillars = 4
    pillar_h = 0.9 + 0.25 * (grade - 1)
    corner_dist = 0.55 + 0.05 * (grade - 1)
    for c in range(4):
        angle = c * 90.0 + 45.0
        entries.append({
            "collection": "Structures", "type": "structure-wood",
            "position": (corner_dist * math.cos(math.radians(angle)),
                         base_h + hub_h + pillar_h / 2,
                         corner_dist * math.sin(math.radians(angle))),
            "scale": (0.3, pillar_h, 0.3),
            "materials": ["prism_accent", "stone_light"],
        })

    # G2+: connecting beams between pillars
    if grade >= 2:
        for c in range(4):
            angle = c * 90.0 + 45.0
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (corner_dist * 0.6 * math.cos(math.radians(angle)),
                             base_h + hub_h + pillar_h * 0.6,
                             corner_dist * 0.6 * math.sin(math.radians(angle))),
                "scale": (0.35, 0.08, 0.35),
                "rotation": (90, angle, 0),
                "materials": ["prism_accent", "metal"],
            })

    # G3+: central crystal spire
    if grade >= 3:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + hub_h + pillar_h + 0.15, 0),
            "scale": (0.4, 0.4, 0.4),
            "materials": ["prism_accent", "metal_light"],
        })

    # G4: crystal crown ring
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + hub_h + pillar_h + 0.4, 0),
            "scale": (0.75, 0.12, 0.75),
            "materials": ["prism_accent", "metal"],
        })

    # G5: multifaceted crystal assembly (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + hub_h + pillar_h + 0.7, 0),
            "scale": (0.42, 0.42, 0.42),
            "materials": ["prism_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_light": METAL_LIGHT + (1.0,), "prism_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def bell_designs(grade: int) -> tuple[dict, list[dict]]:
    """Bell: echo / delayed repeat. Violet accent.

    Architecture: A bell tower with a flared bell mouth. The "echo" motif
    is nested resonating rings that suggest delayed sound waves.
    """
    a = ACCENT["bell"]
    a_dark = (a[0] * 0.7, a[1] * 0.7, a[2] * 0.7, 1.0)
    mat("bell_accent", a + (1.0,))
    mat("bell_accent_dark", a_dark)

    entries = []

    # Base: square stone base
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.3
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })

    # Tower column
    col_h = 1.1 + 0.25 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h + col_h / 2, 0),
        "scale": (0.42, col_h, 0.42),
        "materials": ["stone_light", "stone"],
    })

    # Bell shoulder (flare)
    entries.append({
        "collection": "Structures", "type": "structure-wood-corner",
        "position": (0, base_h + col_h, 0),
        "scale": (0.75, 0.35, 0.75),
        "materials": ["stone", "stone_dark"],
    })

    # Bell mouth rim (violet)
    entries.append({
        "collection": "Structures", "type": "plate-metal",
        "position": (0, base_h + col_h + 0.3, 0),
        "scale": (0.85, 0.2, 0.85),
        "materials": ["bell_accent", "metal"],
    })

    # G2+: inner echo ring
    if grade >= 2:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + col_h + 0.55, 0),
            "scale": (0.7, 0.12, 0.7),
            "materials": ["bell_accent_dark", "stone"],
        })

    # G3+: second echo ring (higher)
    if grade >= 3:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + col_h + 0.75, 0),
            "scale": (0.65, 0.1, 0.65),
            "materials": ["bell_accent", "metal_dark"],
        })

    # G4: bell crown
    if grade >= 4:
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (0, base_h + col_h + 1.0, 0),
            "scale": (0.8, 0.1, 0.8),
            "rotation": (0, 45, 0),
            "materials": ["bell_accent", "metal_light"],
        })

    # G5: clapper/beacon (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + col_h + 1.25, 0),
            "scale": (0.3, 0.3, 0.3),
            "materials": ["bell_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "metal_light": METAL_LIGHT + (1.0,),
            "bell_accent": a + (1.0,), "bell_accent_dark": a_dark}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def piercer_designs(grade: int) -> tuple[dict, list[dict]]:
    """Piercer: pierce / line hit. Orange-gold accent.

    Architecture: A directional rail/barrel structure. The "pierce" motif
    is a strong central beam with stabilizing fins suggesting a linear attack.
    """
    a = ACCENT["piercer"]
    mat("piercer_accent", a + (1.0,))

    entries = []

    # Base: low platform
    base_size = 1.0 + 0.06 * (grade - 1)
    base_h = 0.25
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })

    # Central rail column
    rail_h = 1.3 + 0.3 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + rail_h / 2, 0),
        "scale": (0.35, rail_h, 0.35),
        "materials": ["metal", "metal_dark"],
    })

    # Stabilizing fins (4 cardinal) — suggest directional focus
    fin_len = 0.45 + 0.1 * (grade - 1)
    for f in range(4):
        angle = f * 90.0
        entries.append({
            "collection": "Structures", "type": "plate-metal-damaged",
            "position": (fin_len * 0.6 * math.cos(math.radians(angle)),
                         base_h + rail_h * 0.5,
                         fin_len * 0.6 * math.sin(math.radians(angle))),
            "scale": (fin_len, 0.1, 0.25),
            "rotation": (0, angle, 5),
            "materials": ["metal", "piercer_accent"],
        })

    # G2+: inner fin ring
    if grade >= 2:
        for f in range(4):
            angle = f * 90.0 + 45.0
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (fin_len * 0.4 * math.cos(math.radians(angle)),
                             base_h + rail_h * 0.75,
                             fin_len * 0.4 * math.sin(math.radians(angle))),
                "scale": (0.35, 0.08, 0.2),
                "rotation": (0, angle, 3),
                "materials": ["piercer_accent", "metal_dark"],
            })

    # G3+: focusing lens at top of rail
    if grade >= 3:
        entries.append({
            "collection": "Blasters", "type": "largeBlaster_barrelDouble",
            "position": (0, base_h + rail_h + 0.18, 0),
            "scale": (0.45, 0.35, 0.45),
            "materials": ["piercer_accent", "metal_light"],
        })

    # G4: targeting ring
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + rail_h + 0.55, 0),
            "scale": (0.72, 0.1, 0.72),
            "materials": ["piercer_accent", "metal"],
        })

    # G5: beam emitter (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + rail_h + 0.85, 0),
            "scale": (0.38, 0.38, 0.38),
            "materials": ["piercer_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "metal_light": METAL_LIGHT + (1.0,),
            "piercer_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def marker_designs(grade: int) -> tuple[dict, list[dict]]:
    """Marker: mark / target takes extra damage. Pale gold accent.

    Architecture: A signal tower with an open lantern frame. The "mark" motif
    is a beacon structure — open framework with a glowing core that pulses.
    """
    a = ACCENT["marker"]
    mat("marker_accent", a + (1.0,))

    entries = []

    # Base: low square
    base_size = 0.95 + 0.08 * (grade - 1)
    base_h = 0.25
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone", "stone_dark"],
    })

    # Four corner posts (open frame)
    post_h = 1.0 + 0.2 * (grade - 1)
    corner_dist = 0.45 + 0.05 * (grade - 1)
    for c in range(4):
        angle = c * 90.0 + 45.0
        entries.append({
            "collection": "Structures", "type": "structure-wood",
            "position": (corner_dist * math.cos(math.radians(angle)),
                         base_h + post_h / 2,
                         corner_dist * math.sin(math.radians(angle))),
            "scale": (0.2, post_h, 0.2),
            "materials": ["metal_light", "stone"],
        })

    # Connecting beams at top (lantern frame)
    beam_h = 0.1
    entries.append({
        "collection": "Structures", "type": "planks-flat-structural",
        "position": (0, base_h + post_h + beam_h / 2, 0),
        "scale": (corner_dist * 1.4, beam_h, corner_dist * 1.4),
        "rotation": (0, 45, 0),
        "materials": ["metal", "marker_accent"],
    })

    # G2+: inner beacon frame
    if grade >= 2:
        for c in range(4):
            angle = c * 90.0 + 45.0
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (corner_dist * 0.6 * math.cos(math.radians(angle)),
                             base_h + post_h * 0.6,
                             corner_dist * 0.6 * math.sin(math.radians(angle))),
                "scale": (0.25, 0.12, 0.25),
                "materials": ["marker_accent", "metal"],
            })

    # G3+: central signal core
    if grade >= 3:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + post_h * 0.7, 0),
            "scale": (0.35, 0.35, 0.35),
            "materials": ["marker_accent", "glow"],
        })

    # G4: outer beacon crown
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + post_h + 0.35, 0),
            "scale": (0.8, 0.12, 0.8),
            "materials": ["marker_accent", "metal_light"],
        })

    # G5: amplified signal (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + post_h + 0.6, 0),
            "scale": (0.4, 0.4, 0.4),
            "materials": ["marker_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "metal_light": METAL_LIGHT + (1.0,),
            "marker_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def resonance_designs(grade: int) -> tuple[dict, list[dict]]:
    """Resonance: aura / attack-speed radius. Neutral stone with subtle pulse.

    Architecture: A tiered monolith with concentric resonance rings.
    The "aura" motif is expanding rings that suggest a radiating field.
    Low and wide, emphasizing horizontal spread over height.
    """
    a = ACCENT["resonance"]
    mat("resonance_accent", a + (1.0,))

    entries = []

    # Base: wide, low platform
    base_size = 1.2 + 0.1 * (grade - 1)
    base_h = 0.3
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone", "stone_dark"],
    })

    # Tiered body (3-5 tiers)
    num_tiers = 2 + (grade - 1)  # G1=2 ... G5=5
    tier_h = 0.3
    for t in range(num_tiers):
        tier_scale = 1.0 - t * 0.15
        entries.append({
            "collection": "Structures", "type": "structure-wood-fortified",
            "position": (0, base_h + tier_h * (t + 0.5), 0),
            "scale": (base_size * tier_scale, tier_h, base_size * tier_scale),
            "materials": ["stone", "stone_dark"] if t % 2 == 0 else ["stone_dark", "stone"],
        })

    # Resonance rings (expand outward)
    for t in range(num_tiers):
        ring_radius = 0.5 + t * 0.15
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + tier_h * (t + 0.5), 0),
            "scale": (ring_radius, 0.08, ring_radius),
            "materials": ["resonance_accent", "stone_dark"],
        })

    # G3+: central pulse core
    if grade >= 3:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + tier_h * num_tiers + 0.15, 0),
            "scale": (0.35, 0.35, 0.35),
            "materials": ["resonance_accent", "glow"],
        })

    # G4: outer resonance ring
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + tier_h * num_tiers + 0.4, 0),
            "scale": (base_size * 0.9, 0.1, base_size * 0.9),
            "materials": ["resonance_accent", "metal"],
        })

    # G5: amplified field (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + tier_h * num_tiers + 0.7, 0),
            "scale": (0.42, 0.42, 0.42),
            "materials": ["resonance_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "resonance_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def harvest_designs(grade: int) -> tuple[dict, list[dict]]:
    """Harvest: death_wave / splash on kill. Pale green accent.

    Architecture: A raised basin structure with spreading rim plates.
    The "death wave" motif is a bowl that releases energy outward.
    """
    a = ACCENT["harvest"]
    mat("harvest_accent", a + (1.0,))

    entries = []

    # Base: stone platform
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.28
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })

    # Central column
    col_h = 0.5 + 0.15 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h + col_h / 2, 0),
        "scale": (0.4, col_h, 0.4),
        "materials": ["stone", "stone_dark"],
    })

    # Basin bowl (the "harvest" motif)
    bowl_radius = 0.6 + 0.05 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-corner",
        "position": (0, base_h + col_h, 0),
        "scale": (bowl_radius, 0.3, bowl_radius),
        "materials": ["stone", "harvest_accent"],
    })

    # Rim plates (spreading outward)
    num_rims = 1 + (grade - 1)
    for r in range(num_rims):
        rim_radius = bowl_radius + r * 0.15
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (0, base_h + col_h + 0.25 + r * 0.12, 0),
            "scale": (rim_radius, 0.08, rim_radius),
            "materials": ["harvest_accent", "metal_light"],
        })

    # G3+: obelisks at corners
    if grade >= 3:
        for c in range(4):
            angle = c * 90.0 + 45.0
            entries.append({
                "collection": "Structures", "type": "structure-wood",
                "position": (bowl_radius * 0.7 * math.cos(math.radians(angle)),
                             base_h + col_h + 0.4,
                             bowl_radius * 0.7 * math.sin(math.radians(angle))),
                "scale": (0.2, 0.6, 0.2),
                "materials": ["stone_light", "harvest_accent"],
            })

    # G4: outer wave plate
    if grade >= 4:
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (0, base_h + col_h + 0.55 + (num_rims - 1) * 0.12, 0),
            "scale": (bowl_radius + 0.3, 0.1, bowl_radius + 0.3),
            "materials": ["harvest_accent", "metal"],
        })

    # G5: energy burst (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + col_h + 0.8 + (num_rims - 1) * 0.12, 0),
            "scale": (0.4, 0.4, 0.4),
            "materials": ["harvest_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_light": METAL_LIGHT + (1.0,), "metal_dark": METAL_DARK + (1.0,),
            "harvest_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def trapper_designs(grade: int) -> tuple[dict, list[dict]]:
    """Trapper: traps / timed ground traps. Earthy brown accent.

    Architecture: A clamp platform with paired jaw mechanisms.
    The "trap" motif is mechanical jaws that snap shut.
    """
    a = ACCENT["trapper"]
    mat("trapper_accent", a + (1.0,))

    entries = []

    # Base: wooden platform
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.3
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["wood", "wood_dark"],
    })

    # Central column
    col_h = 0.4 + 0.1 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + col_h / 2, 0),
        "scale": (0.35, col_h, 0.35),
        "materials": ["stone", "stone_dark"],
    })

    # Jaw pairs (4 sides)
    num_jaws = 1 + (grade - 1)  # G1=1 pair per side ... G5=5
    jaw_reach = 0.5 + 0.08 * (grade - 1)
    for j in range(num_jaws):
        for side in range(4):
            angle = side * 90.0
            offset = 0.3 + j * 0.12
            entries.append({
                "collection": "Structures", "type": "plate-metal-damaged",
                "position": ((jaw_reach + offset) * math.cos(math.radians(angle)),
                             base_h + col_h + 0.15,
                             (jaw_reach + offset) * math.sin(math.radians(angle))),
                "scale": (0.3, 0.12, 0.2),
                "rotation": (0, angle + 180, 12),
                "materials": ["metal", "trapper_accent"],
            })

    # G2+: inner jaw set
    if grade >= 2:
        for j in range(num_jaws):
            for side in range(4):
                angle = side * 90.0
                offset = 0.15 + j * 0.1
                entries.append({
                    "collection": "Greebles", "type": "detail_panelBolts",
                    "position": ((jaw_reach * 0.5 + offset) * math.cos(math.radians(angle)),
                                 base_h + col_h + 0.3,
                                 (jaw_reach * 0.5 + offset) * math.sin(math.radians(angle))),
                    "scale": (0.25, 0.1, 0.15),
                    "rotation": (0, angle, 6),
                    "materials": ["trapper_accent", "metal_dark"],
                })

    # G3+: trap mechanism housing
    if grade >= 3:
        entries.append({
            "collection": "Greebles", "type": "detail_ventSquare",
            "position": (0, base_h + col_h + 0.5, 0),
            "scale": (0.35, 0.35, 0.35),
            "materials": ["stone_dark", "trapper_accent"],
        })

    # G4: trap crown
    if grade >= 4:
        entries.append({
            "collection": "Structures", "type": "planks-flat-structural",
            "position": (0, base_h + col_h + 0.8, 0),
            "scale": (0.85, 0.1, 0.85),
            "rotation": (0, 45, 0),
            "materials": ["wood", "wood_dark", "trapper_accent"],
        })

    # G5: master trap (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + col_h + 1.1, 0),
            "scale": (0.38, 0.38, 0.38),
            "materials": ["trapper_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "wood": WOOD + (1.0,),
            "wood_dark": WOOD_DARK + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "trapper_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def sentinel_designs(grade: int) -> tuple[dict, list[dict]]:
    """Sentinel: proximity / strong near castle. Cool pale blue accent.

    Architecture: A defensive bastion with four corner keeps.
    The "proximity" motif is a protective wall structure with watchtowers.
    """
    a = ACCENT["sentinel"]
    mat("sentinel_accent", a + (1.0,))

    entries = []

    # Base: wide defensive platform
    base_size = 1.15 + 0.08 * (grade - 1)
    base_h = 0.35
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })

    # Wall ring
    wall_h = 0.6 + 0.1 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + wall_h / 2, 0),
        "scale": (base_size * 0.7, wall_h, base_size * 0.7),
        "materials": ["stone", "stone_dark"],
    })

    # Four corner keeps
    keep_h = 0.8 + 0.15 * (grade - 1)
    keep_dist = base_size * 0.5
    for k in range(4):
        angle = k * 90.0 + 45.0
        entries.append({
            "collection": "Structures", "type": "structure-wood-fortified",
            "position": (keep_dist * math.cos(math.radians(angle)),
                         base_h + wall_h + keep_h / 2,
                         keep_dist * math.sin(math.radians(angle))),
            "scale": (0.35, keep_h, 0.35),
            "materials": ["stone", "sentinel_accent"],
        })

    # G2+: merlons on keeps
    if grade >= 2:
        for k in range(4):
            angle = k * 90.0 + 45.0
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (keep_dist * math.cos(math.radians(angle)),
                             base_h + wall_h + keep_h + 0.1,
                             keep_dist * math.sin(math.radians(angle))),
                "scale": (0.25, 0.15, 0.25),
                "materials": ["sentinel_accent", "stone"],
            })

    # G3+: central watch post
    if grade >= 3:
        entries.append({
            "collection": "Structures", "type": "structure-wood",
            "position": (0, base_h + wall_h + keep_h + 0.25, 0),
            "scale": (0.4, 0.5, 0.4),
            "materials": ["stone_light", "sentinel_accent"],
        })

    # G4: defensive crown wall
    if grade >= 4:
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (0, base_h + wall_h + keep_h + 0.55, 0),
            "scale": (base_size * 0.8, 0.1, base_size * 0.8),
            "materials": ["sentinel_accent", "metal"],
        })

    # G5: command beacon (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + wall_h + keep_h + 0.85, 0),
            "scale": (0.35, 0.35, 0.35),
            "materials": ["sentinel_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "sentinel_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def rhythm_designs(grade: int) -> tuple[dict, list[dict]]:
    """Rhythm: every 4th hit is stronger. Red accent.

    Architecture: A drum-stack tower with alternating wide/narrow sections.
    The "rhythm" motif is a beating drum crown.
    """
    a = ACCENT["rhythm"]
    mat("rhythm_accent", a + (1.0,))

    entries = []

    # Base: stone platform
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.28
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })

    # Alternating drum sections
    num_drums = 2 + (grade - 1)  # G1=2 ... G5=5
    drum_h = 0.35
    for d in range(num_drums):
        is_wide = d % 2 == 0
        drum_scale = 0.8 if is_wide else 0.5
        entries.append({
            "collection": "Structures", "type": "structure-wood-fortified" if is_wide else "structure-wood",
            "position": (0, base_h + drum_h * (d + 0.5), 0),
            "scale": (drum_scale, drum_h, drum_scale),
            "materials": ["stone", "rhythm_accent"] if is_wide else ["stone_dark", "stone"],
        })

    # Top beating drum (red)
    top_h = 0.4 + 0.1 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + drum_h * num_drums + top_h / 2, 0),
        "scale": (0.75, top_h, 0.75),
        "materials": ["rhythm_accent", "stone"],
    })

    # G2+: drum hoops
    if grade >= 2:
        for d in range(num_drums):
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (0, base_h + drum_h * (d + 1), 0),
                "scale": (0.85 if d % 2 == 0 else 0.55, 0.06, 0.85 if d % 2 == 0 else 0.55),
                "materials": ["rhythm_accent", "metal"],
            })

    # G3+: inner rhythm core
    if grade >= 3:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + drum_h * num_drums + top_h + 0.15, 0),
            "scale": (0.3, 0.3, 0.3),
            "materials": ["rhythm_accent", "glow"],
        })

    # G4: rhythm crown
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + drum_h * num_drums + top_h + 0.4, 0),
            "scale": (0.85, 0.1, 0.85),
            "materials": ["rhythm_accent", "metal_dark"],
        })

    # G5: amplified beat (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + drum_h * num_drums + top_h + 0.7, 0),
            "scale": (0.42, 0.42, 0.42),
            "materials": ["rhythm_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "rhythm_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def current_designs(grade: int) -> tuple[dict, list[dict]]:
    """Current: slow_tile / capped slow. Icy light blue accent.

    Architecture: A flow tower with side fins and a central column.
    The "slow" motif is cooling fins that suggest chilling energy.
    """
    a = ACCENT["current"]
    mat("current_accent", a + (1.0,))

    entries = []

    # Base: stone with water rim
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.28
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone", "stone_dark"],
    })

    # Water basin ring
    entries.append({
        "collection": "Structures", "type": "structure-wood-corner",
        "position": (0, base_h + 0.15, 0),
        "scale": (base_size * 0.85, 0.2, base_size * 0.85),
        "materials": ["current_accent", "stone"],
    })

    # Central column
    col_h = 0.8 + 0.2 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h + 0.15 + 0.1 + col_h / 2, 0),
        "scale": (0.35, col_h, 0.35),
        "materials": ["stone_light", "stone"],
    })

    # Cooling fins (4 sides)
    fin_h = 0.5 + 0.1 * (grade - 1)
    for f in range(4):
        angle = f * 90.0
        entries.append({
            "collection": "Structures", "type": "plate-metal",
            "position": (0.5 * math.cos(math.radians(angle)),
                         base_h + 0.25 + col_h * 0.4,
                         0.5 * math.sin(math.radians(angle))),
            "scale": (0.6, fin_h, 0.08),
            "rotation": (15, angle, 10),
            "materials": ["metal_light", "current_accent"],
        })

    # G2+: inner fin ring
    if grade >= 2:
        for f in range(4):
            angle = f * 90.0 + 45.0
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (0.3 * math.cos(math.radians(angle)),
                             base_h + 0.25 + col_h * 0.7,
                             0.3 * math.sin(math.radians(angle))),
                "scale": (0.45, 0.3, 0.06),
                "rotation": (10, angle + 45, 5),
                "materials": ["current_accent", "metal_dark"],
            })

    # G3+: flow cap
    if grade >= 3:
        entries.append({
            "collection": "Vehicles", "type": "detail_light",
            "position": (0, base_h + 0.25 + col_h + 0.2, 0),
            "scale": (0.45, 0.45, 0.45),
            "materials": ["current_accent", "glow"],
        })

    # G4: ice crown
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + 0.25 + col_h + 0.5, 0),
            "scale": (0.8, 0.1, 0.8),
            "materials": ["current_accent", "metal"],
        })

    # G5: glacial burst (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + 0.25 + col_h + 0.8, 0),
            "scale": (0.4, 0.4, 0.4),
            "materials": ["current_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_light": METAL_LIGHT + (1.0,), "metal_dark": METAL_DARK + (1.0,),
            "current_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


def disruptor_designs(grade: int) -> tuple[dict, list[dict]]:
    """Disruptor: disrupt / heal-cut + armour-break. Pink-magenta accent.

    Architecture: A fractured spire with floating shard fragments.
    The "disrupt" motif is broken geometry with orbiting shards.
    """
    a = ACCENT["disruptor"]
    mat("disruptor_accent", a + (1.0,))

    entries = []

    # Base: dark stone
    base_size = 1.0 + 0.08 * (grade - 1)
    base_h = 0.3
    entries.append({
        "collection": "Structures", "type": "structure-wood",
        "position": (0, base_h / 2, 0),
        "scale": (base_size, base_h, base_size),
        "materials": ["stone_dark", "stone"],
    })

    # Cracked central spire
    spire_h = 1.0 + 0.25 * (grade - 1)
    entries.append({
        "collection": "Structures", "type": "structure-wood-fortified",
        "position": (0, base_h + spire_h / 2, 0),
        "scale": (0.3, spire_h, 0.3),
        "materials": ["stone_dark", "disruptor_accent"],
    })

    # Orbiting shards (the "disrupt" motif)
    num_shards = 3 + (grade - 1)  # G1=3 ... G5=7
    shard_dist = 0.45 + 0.05 * (grade - 1)
    for s in range(num_shards):
        angle = s * (360.0 / num_shards)
        entries.append({
            "collection": "Structures", "type": "plate-metal-damaged",
            "position": (shard_dist * math.cos(math.radians(angle)),
                         base_h + spire_h * 0.6,
                         shard_dist * math.sin(math.radians(angle))),
            "scale": (0.35, 0.1, 0.15),
            "rotation": (20, angle, 15),
            "materials": ["disruptor_accent", "metal_dark"],
        })

    # G2+: inner shard ring
    if grade >= 2:
        for s in range(num_shards):
            angle = s * (360.0 / num_shards) + 180.0 / num_shards
            entries.append({
                "collection": "Greebles", "type": "detail_panelBolts",
                "position": (shard_dist * 0.6 * math.cos(math.radians(angle)),
                             base_h + spire_h * 0.3,
                             shard_dist * 0.6 * math.sin(math.radians(angle))),
                "scale": (0.25, 0.08, 0.12),
                "rotation": (15, angle + 45, 10),
                "materials": ["disruptor_accent", "metal"],
            })

    # G3+: glowing core in spire
    if grade >= 3:
        entries.append({
            "collection": "Greebles", "type": "detail_ventSquare",
            "position": (0, base_h + spire_h * 0.5, 0),
            "scale": (0.2, 0.3, 0.2),
            "materials": ["disruptor_accent", "glow"],
        })

    # G4: shard crown
    if grade >= 4:
        entries.append({
            "collection": "Greebles", "type": "detail_ventRound",
            "position": (0, base_h + spire_h + 0.2, 0),
            "scale": (0.75, 0.12, 0.75),
            "materials": ["disruptor_accent", "metal_dark"],
        })

    # G5: disruption field (glow)
    if grade >= 5:
        entries.append({
            "collection": "Vehicles", "type": "detail_lightRow%",
            "position": (0, base_h + spire_h + 0.5, 0),
            "scale": (0.4, 0.4, 0.4),
            "materials": ["disruptor_accent", "glow"],
        })

    mats = {"stone": STONE + (1.0,), "stone_dark": STONE_DARK + (1.0,),
            "stone_light": STONE_LIGHT + (1.0,), "metal": METAL + (1.0,),
            "metal_dark": METAL_DARK + (1.0,), "disruptor_accent": a + (1.0,)}
    if grade >= 5:
        mats["glow"] = GLOW_MAGENTA + (1.0,)
    return mats, entries


# Registry: family name -> design function
DESIGNS = {
    "hunter": hunter_designs,
    "ricochet": ricochet_designs,
    "executioner": executioner_designs,
    "prism": prism_designs,
    "bell": bell_designs,
    "piercer": piercer_designs,
    "marker": marker_designs,
    "resonance": resonance_designs,
    "harvest": harvest_designs,
    "trapper": trapper_designs,
    "sentinel": sentinel_designs,
    "rhythm": rhythm_designs,
    "current": current_designs,
    "disruptor": disruptor_designs,
}

# All families (no placeholders - all implemented)
REMAINING = []


def generate_family(family: str, grades: range = range(1, 6)) -> None:
    """Generate .model files and GLBs for one tower family."""
    if family not in DESIGNS:
        print(f"SKIP: {family} - design not yet implemented")
        return

    design_fn = DESIGNS[family]
    meta = {}

    for g in grades:
        materials, entries = design_fn(g)

        # Write .model (editable Asset Forge source)
        model_path = MODEL_DIR / f"{family}_g{g}.model"
        write_model(model_path, materials, entries)

        # Convert to GLB
        glb_path = GLB_DIR / f"{family}_g{g}.glb"
        convert(model_path, glb_path)

        # Also create idle variant (copy of base for now; animation handled in code)
        idle_path = GLB_DIR / f"{family}_g{g}_idle.glb"
        # Idle is the same mesh; body_view.gd loads it separately
        import shutil
        shutil.copy2(glb_path, idle_path)

        # Compute heights for bodies_meta
        # Rough estimate from design
        meta[f"{family}_g{g}"] = {
            "idle_y": 0.45,
            "rune_y": 2.0,
        }

        print(f"  {family}_g{g}: {len(entries)} components -> {glb_path.name}")

    # Update meta file
    existing = {}
    if META_PATH.exists():
        existing = json.loads(META_PATH.read_text()).get("models", {})
    existing.update(meta)
    META_PATH.write_text(json.dumps(
        {"doc": "idle part heights + rune float height (model units)", "models": existing},
        indent=1,
    ))
    print(f"  Updated {META_PATH.name}")


def main() -> None:
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    GLB_DIR.mkdir(parents=True, exist_ok=True)

    if len(sys.argv) < 2:
        print("Usage: python3 tower_designs.py <family|all>")
        print(f"Available families: {', '.join(DESIGNS.keys())}")
        return

    target = sys.argv[1]
    if target == "all":
        for f in list(DESIGNS.keys()) + REMAINING:
            print(f"\n=== {f} ===")
            generate_family(f)
    else:
        print(f"\n=== {target} ===")
        generate_family(target)


if __name__ == "__main__":
    main()
