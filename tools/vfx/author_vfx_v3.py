#!/usr/bin/env python3
"""Author all 14 rune families (70 abilities) for RuneCraft VFX v3 into data/vfx_styles_v1.json.

Follows:
  - docs/design/vfx/VFX_V3_3D.md (3D volume first, Gatekeeper prefabs & shaders, MV/FB/depth/vertex-offset)
  - docs/design/archive/VFX_PER_ABILITY_V1.md §0 & §1 (70 distinct abilities, G5 >= 2x G1 mass, floors/bounds)
  - work/vfx_v3/REVIEW_FIRE.md rules 1-3 applied to Fire and all 13 remaining families:
      1. No layer ends its life as a flat bright crescent/ring on the grass (fade_start <= 0.55 on shells/decals).
         Fire/Volcano/Meteor ground marks = dark charcoal scorch + brief fading orange glow; bright red = Blood only.
      2. Keep enemies clearly readable inside trails/auras/statuses (moderate body alpha, gaps between tongues).
      3. True 3D volume from the 45-degree diagonal camera (3D meshes + crossed 90-deg upright cards, no flat sheets).
"""
from __future__ import annotations

import copy
import json
import pathlib
from typing import Any, Dict, List

REPO = pathlib.Path(__file__).resolve().parents[2]
STYLES_PATH = REPO / "data/vfx_styles_v1.json"
MECH_PATH = REPO / "data/rune_mechanics_v1.json"


def L_mesh(mesh: str, **kw: Any) -> Dict[str, Any]:
    # Compensate for thin/compact base GLB native radii (crystal/spike ~0.24, rock ~0.38 vs Gatekeeper ~1.0)
    # when authored with compact sizes so 3D crystals, spikes and boulders read crisply at zoom 24!
    if mesh in ("crystal", "spike") and "size" in kw and float(kw["size"]) < 0.40:
        kw = dict(kw)
        kw["size"] = round(float(kw["size"]) * 2.2, 3)
    elif mesh == "rock" and "size" in kw and float(kw["size"]) < 0.36:
        kw = dict(kw)
        kw["size"] = round(float(kw["size"]) * 1.9, 3)
    d: Dict[str, Any] = {"layer": "uber_mesh", "v2_pass": True, "mesh": mesh}
    d.update(kw)
    return d


def L_mv(**kw: Any) -> Dict[str, Any]:
    d: Dict[str, Any] = {
        "layer": "uber_mesh",
        "v2_pass": True,
        "shader": "mv",
        "mesh": "quad",
        "mask": "gk:FlamesMV/Flame12_Mask",
        "mv_vel": "gk:FlamesMV/Flame12_Vel",
        "mv_distort": 0.25,
        "flipbook": [8, 8],
        "flipbook_fps": 26.0,
        "mask_gain": 1.48,
        "noise": "gk:Noises/NoiseCell01_inverted_nomip",
        "noise_weight": 0.42,
        "dissolve_exp": 1.65,
    }
    d.update(kw)
    return d


def L_fb(**kw: Any) -> Dict[str, Any]:
    d: Dict[str, Any] = {
        "layer": "uber_mesh",
        "v2_pass": True,
        "shader": "fb",
        "mesh": "quad",
        "mask": "flipbook_lightning_4x4",
        "flipbook": [4, 4],
        "flipbook_fps": 32.0,
        "random_frame": True,
        "noise": "gk:Noises/NoiseCell02",
        "noise_weight": 0.35,
        "dissolve_exp": 1.6,
        "mask_gain": 1.4,
    }
    d.update(kw)
    return d


def L_embers(**kw: Any) -> Dict[str, Any]:
    d: Dict[str, Any] = {
        "layer": "uber_embers",
        "v2_pass": True,
        "n": 8,
        "speed": 1.5,
        "up": 0.9,
        "gravity": -2.2,
        "drag": 2.0,
        "stretch": 1.8,
        "life": 0.44,
        "size": 0.14,
        "spread": 0.9,
        "color": "core",
        "hdr": 2.5,
    }
    d.update(kw)
    return d


def L_distort(**kw: Any) -> Dict[str, Any]:
    d: Dict[str, Any] = {
        "layer": "distort_ring",
        "v2_pass": True,
        "min_grade": 5,
        "size": 1.0,
        "life": 0.4,
        "strength": 0.030,
        "ring_width": 0.26,
        "rim_glow": 0.35,
        "ground": True,
    }
    d.update(kw)
    return d


def std_crit(apb_col: str, ramp: str, mode: str = "target", core_mesh: str = "gk:VFXSphereICO_02",
             spike_n: int = 5, ring_mesh: str = "gk:VFXRing_01", extra: List[Dict[str, Any]] | None = None) -> List[Dict[str, Any]]:
    is_area = mode == "area"
    layers: List[Dict[str, Any]] = [
        L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
               ramp=ramp, blend="apb", color=apb_col, ground=True, size=0.95 if is_area else 1.05,
               start_scale=0.45, end_scale=1.0, height=0.68, end_height=0.52, life=0.34,
               power=1.05, alpha=0.84, depth_fade=0.2, dissolve_exp=1.6, fade_start=0.50),
        L_mesh(core_mesh, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
               offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp="crit", ramp_offset=0.36,
               color="#FFFFFF", rim_exp=1.5, rim_power=0.45, size=0.62 if is_area else 0.78, start_scale=0.46, end_scale=1.06,
               height=1.18, life=0.34, power=4.0, spin=3.2, dissolve_exp=1.8, dissolve_amount=0.88, edge_glow=0.85),
        L_mesh("gk:VFXCurveCenter02", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
               ramp=ramp, ramp_offset=0.14, n=spike_n, tilt_deg=48.0, size=0.72 if is_area else 0.88,
               start_scale=0.42, end_scale=1.06, height=0.64, end_height=0.90, life=0.32,
               power=3.8, spin=1.8, dissolve_exp=1.65, edge_glow=0.65, fade_start=0.52),
        L_mesh(ring_mesh, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
               ramp=ramp, ramp_offset=0.16, ground=True, size=0.98 if is_area else 1.04, start_scale=0.28, end_scale=1.0,
               height=1.25 if is_area else 1.10, end_height=1.45, life=0.36, power=3.7, spin=-2.6,
               depth_fade=0.2, dissolve_exp=1.65, edge_glow=0.60, fade_start=0.55),
        L_embers(n=16, speed=2.0, up=1.1, gravity=-2.1, drag=1.85, stretch=2.25, life=0.46, size=0.17, spread=1.0, color="hot", hdr=3.3),
    ]
    if extra:
        layers.extend(extra)
    return layers


# =====================================================================
# 1. FIRE (with REVIEW_FIRE.md fixes 1-3!)
# =====================================================================
def build_fire() -> Dict[str, Any]:
    R = "gk:Ramps/Ramp14"
    return {
        "fire_hit": {
            "element": "fire",
            "mode": "target",
            "prefabs": ["(Elite) VFX - Searing_Fireball_Hit", "Vice_Fireball_Explosion_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#8C2408", ground=True, depth_fade=0.2, size=0.82, scale_grade=[0.85, 1.25],
                       start_scale=0.45, end_scale=1.0, height=0.62, end_height=0.48, life=0.36, power=1.05, alpha=0.84,
                       dissolve_exp=1.65, fade_start=0.52, noise_scale=[2.2, 1.5], noise_scroll=[0.15, -0.45]),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.20, offset_scroll=[0.12, -0.45],
                       ramp=R, blend="apb", color="#B8340C", size=0.62, scale_grade=[0.82, 1.30],
                       start_scale=0.42, end_scale=1.0, height=1.12, life=0.35, power=1.14, alpha=0.88, spin=1.8,
                       dissolve_exp=1.75, dissolve_amount=0.92, dissolve_softness=0.1),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, offset_scroll=[0.18, -0.55],
                       ramp=R, color="#FF7E22", rim_exp=1.6, rim_power=0.4, size=0.60, scale_grade=[0.82, 1.30],
                       start_scale=0.40, end_scale=1.02, height=1.14, life=0.35, power=3.0, spin=2.4, ramp_offset=-0.15,
                       dissolve_exp=1.8, dissolve_amount=0.9, dissolve_softness=0.1, edge_glow=0.75),
                L_mesh("gk:VFXMesh_05", accent=True, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FF7E22", ground=True, depth_fade=0.2, size=0.80, scale_grade=[0.82, 1.22],
                       start_scale=0.34, end_scale=1.0, height=1.0, end_height=1.45, life=0.32, dissolve_exp=1.55,
                       fade_start=0.46, power=2.6, spin=-1.6, ramp_offset=-0.15, noise_scale=[2.6, 1.3], noise_scroll=[0.25, -0.75], uv_distort=0.06),
                L_mv(accent=True, crossed=True, ramp=R, color="#F88424", size=0.58, scale_grade=[0.85, 1.32],
                     start_scale=0.65, end_scale=1.12, height=1.75, end_height=2.05, lift=0.36, rise=0.65, life=0.40,
                     power=2.4, depth_fade=0.16, flipbook_fps=32.0, ramp_offset=-0.12),
                L_embers(accent=True, n=8, speed=1.5, up=1.05, gravity=-2.0, drag=2.0, stretch=1.85, life=0.44, size=0.15, spread=0.88, color="core", hdr=2.6),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.28, offset_scroll=[-0.2, -0.45],
                       ramp=R, blend="apb", color="#962408", depth_fade=0.24, size=0.88, start_scale=0.48, end_scale=1.05,
                       height=1.2, life=0.42, power=1.05, alpha=0.84, spin=-1.5, dissolve_exp=1.7),
                L_mesh("gk:VFXMesh_07v2", accent=True, min_grade=3, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF7E22", ground=True, size=1.06, start_scale=0.28, end_scale=1.0, life=0.34,
                       power=2.9, spin=2.6, dissolve_exp=1.55, fade_start=0.48, ramp_offset=-0.14, noise_scale=[3.2, 1.2], noise_scroll=[0.3, -0.7]),
                L_mesh("gk:VFXRing_01", accent=True, min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FF7E22", ground=True, depth_fade=0.22, size=0.96, start_scale=0.34, end_scale=1.0,
                       height=1.4, end_height=1.85, life=0.42, dissolve_exp=1.65, fade_start=0.55, power=2.9, spin=-3.0, uv_distort=0.08, ramp_offset=-0.14),
                L_mv(accent=True, min_grade=4, crossed=True, ramp=R, color="#FF962E", n=3, ring_r=0.30, size=0.56,
                     start_scale=0.68, end_scale=1.16, height=1.9, end_height=2.3, lift=0.42, rise=0.92, delay_step=0.025,
                     life=0.44, power=2.6, depth_fade=0.16, flipbook_fps=34.0, ramp_offset=-0.12),
                L_embers(accent=True, min_grade=5, n=14, speed=1.9, up=1.4, gravity=-1.8, drag=1.8, stretch=2.15, life=0.52, size=0.18, spread=0.95, color="hot", hdr=3.1),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.36, strength=0.028, ring_width=0.25),
            ],
            "crit": std_crit("#8C2408", R, "target"),
        },
        # REVIEW_FIRE point 3: burn — crossed 90-deg upright MV cards + darker red-orange apb base + open 3D flame cylinder, less pure yellow at top!
        "burn": {
            "element": "fire",
            "mode": "target",
            "prefabs": ["FG_torches & Capmfires"],
            "layers": [
                # Dark burnt-vermilion 3D base shell anchoring the flames on the enemy
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#7A1D06", ground=True, depth_fade=0.16, size=0.56, scale_grade=[0.85, 1.25],
                       start_scale=0.72, end_scale=1.0, height=0.82, end_height=0.68, life=0.50, power=0.95, alpha=0.84,
                       dissolve_exp=1.6, fade_start=0.58, ramp_offset=-0.38),
                # Crossed 90-deg upright APB red-orange MV flame volume (true 3D cross-section, never a flat sheet!)
                L_mv(crossed=True, blend="apb", ramp=R, color="#982408", size=0.54, scale_grade=[0.84, 1.26],
                     start_scale=0.86, end_scale=1.06, height=1.78, end_height=2.05, lift=0.36, rise=0.38,
                     life=0.50, power=1.02, alpha=0.84, depth_fade=0.14, flipbook_fps=22.0, ramp_offset=-0.34, mask_gain=1.45),
                # Crossed 90-deg upright deeper tangerine-orange MV flame tongues (less pure yellow at top!)
                L_mv(crossed=True, ramp=R, color="#EE5E16", n=2, ring_r=0.14, size=0.46, scale_grade=[0.84, 1.26],
                     start_scale=0.84, end_scale=1.08, height=1.88, end_height=2.20, lift=0.40, rise=0.52,
                     delay_step=0.03, life=0.48, power=2.15, alpha=0.88, depth_fade=0.14, flipbook_fps=26.0, ramp_offset=-0.26, mask_gain=1.42),
                # Open upright 3D flame cylinder collar at G1 so silhouette has unmistakable 3D curvature
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#E85814", ground=True, depth_fade=0.16, size=0.48, scale_grade=[0.85, 1.22],
                       start_scale=0.72, end_scale=1.0, height=1.45, end_height=1.75, life=0.48, power=2.0, alpha=0.80,
                       spin=2.8, ramp_offset=-0.28, dissolve_exp=1.6, fade_start=0.55, uv_distort=0.08),
                L_embers(n=7, speed=0.55, up=1.35, gravity=0.25, drag=1.3, stretch=1.7, life=0.56, size=0.13, spread=0.35, color="core", hdr=2.5),
                # G3-G5 Evo3 swirling 3D inferno mantle
                L_mesh("gk:VFXCurveSpecial_02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#8A2008", ground=True, depth_fade=0.18, size=0.78, start_scale=0.68, end_scale=1.04,
                       height=1.75, end_height=2.2, life=0.52, power=1.05, alpha=0.80, spin=3.8, dissolve_exp=1.65, fade_start=0.58,
                       ramp_offset=-0.34, uv_distort=0.08),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#F06418", ground=True, depth_fade=0.18, size=0.76, start_scale=0.68, end_scale=1.05,
                       height=1.82, end_height=2.3, life=0.52, power=2.35, alpha=0.85, spin=4.4, dissolve_exp=1.7, fade_start=0.58,
                       ramp_offset=-0.24, uv_distort=0.08),
                L_mesh("gk:VFXCurveCenter02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#F67E20", ground=True, n=4, ring_r=0.24, size=0.50, start_scale=0.72, end_scale=1.08,
                       height=0.80, end_height=1.08, life=0.50, power=2.4, spin=3.4, dissolve_exp=1.65, fade_start=0.55, ramp_offset=-0.20),
                L_mv(min_grade=4, crossed=True, ramp=R, color="#F4741C", n=3, ring_r=0.24, size=0.48,
                     start_scale=0.84, end_scale=1.15, height=2.0, end_height=2.45, lift=0.44, rise=0.80,
                     delay_step=0.025, life=0.54, power=2.35, alpha=0.85, flipbook_fps=30.0, ramp_offset=-0.22),
                L_embers(min_grade=5, n=14, speed=0.8, up=1.95, gravity=0.35, drag=1.1, stretch=1.95, life=0.62, size=0.16, spread=0.42, color="hot", hdr=3.0),
            ],
        },
        # REVIEW_FIRE point 2: fire_trail — G1 kept great; G5 ~25% smaller footprint, lower additive alpha, clear gaps so enemy stays readable!
        "fire_trail": {
            "element": "fire",
            "mode": "world",
            "prefabs": ["FirePuddle (PS)", "VFX - Enemy_FirePuddle"],
            "layers": [
                # Dark soot scorch strip under the road flames (never red blood!)
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#2B150C", ground=True, ground_offset=0.024, n=3, strip_len=1.50,
                       size=0.58, scale_grade=[0.85, 1.08], start_scale=0.68, end_scale=1.0, life=0.80, dissolve_exp=1.65,
                       fade_start=0.55, power=0.75, alpha=0.72, ramp_offset=-0.52, noise_scale=[2.0, 2.0], noise_scroll=[0.1, -0.35]),
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01simple",
                       ramp=R, color="#F47218", ground=True, ground_offset=0.032, depth_fade=0.12, n=2, strip_len=1.20,
                       size=0.48, scale_grade=[0.85, 1.08], start_scale=0.62, end_scale=0.96, life=0.68, dissolve_exp=1.55,
                       fade_start=0.48, power=2.0, alpha=0.72, ramp_offset=-0.20, noise_scale=[2.2, 2.2], noise_scroll=[0.15, -0.45]),
                L_mesh("gk:VFXMesh_05", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#F47218", ground=True, depth_fade=0.18, size=0.66, scale_grade=[0.82, 1.05],
                       start_scale=0.58, end_scale=0.96, height=0.52, end_height=0.68, life=0.66, dissolve_exp=1.55,
                       fade_start=0.46, power=2.05, alpha=0.72, spin=1.1, uv_distort=0.06, ramp_offset=-0.18),
                # G1 discrete crossed flame tongues along the road
                L_mv(crossed=True, ramp=R, color="#FF8E28", ground=True, n=3, strip_len=1.48, size=0.44,
                     scale_grade=[0.85, 1.06], start_scale=0.78, end_scale=1.06, height=1.58, end_height=1.88,
                     lift=0.54, rise=0.22, delay_step=0.03, life=0.72, power=2.1, alpha=0.74, depth_fade=0.15,
                     flipbook_fps=24.0, ramp_offset=-0.16),
                L_embers(n=8, speed=0.8, up=1.15, gravity=-0.5, drag=1.7, stretch=1.55, life=0.64, size=0.13, spread=0.65, color="core", hdr=2.5),
                # G3-G5 Evo3: ~25% smaller footprint than Phase A, lower alpha over body, clear gaps between tongues!
                L_mv(min_grade=3, crossed=True, blend="apb", ramp=R, color="#982A0A", ground=True, n=3, strip_len=1.85,
                     size=0.44, start_scale=0.80, end_scale=1.05, height=1.65, end_height=1.95, lift=0.52, life=0.76,
                     power=0.98, alpha=0.62, flipbook_fps=20.0, ramp_offset=-0.30, mask_gain=1.35),
                L_mesh("gk:VFXMesh_05", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#F27218", ground=True, depth_fade=0.2, n=2, strip_len=1.52, size=0.64,
                       start_scale=0.58, end_scale=0.98, height=0.68, end_height=0.88, life=0.68, dissolve_exp=1.55,
                       fade_start=0.46, power=2.05, alpha=0.68, spin=-1.4, ramp_offset=-0.18),
                L_mv(min_grade=4, crossed=True, ramp=R, color="#FF962E", ground=True, n=4, strip_len=1.95, size=0.42,
                     start_scale=0.80, end_scale=1.08, height=1.75, end_height=2.1, lift=0.56, rise=0.30, delay_step=0.025,
                     life=0.74, power=2.0, alpha=0.66, depth_fade=0.16, flipbook_fps=28.0, ramp_offset=-0.16, mask_gain=1.38),
                L_mesh("gk:VFXCurveCenter02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FF8424", ground=True, n=4, strip_len=1.85, size=0.42, start_scale=0.62, end_scale=1.02,
                       height=0.72, end_height=1.0, life=0.66, power=2.1, alpha=0.70, spin=2.4, dissolve_exp=1.6, fade_start=0.48),
                L_embers(min_grade=5, n=18, speed=1.2, up=1.55, gravity=-0.4, drag=1.4, stretch=1.85, life=0.74, size=0.16, spread=0.78, color="hot", hdr=3.0),
            ],
        },
        # REVIEW_FIRE point 1: ember_splash — NO flat bright C-crescents on grass, NO bright red blood-like splats!
        # Dark charcoal scorch + short fading orange ember glow + upright crossed MV flame puffs & 3D ICO droplets!
        "ember_splash": {
            "element": "fire",
            "mode": "world",
            "prefabs": ["Caldeon_FireballProjectile", "VFX - Caldeon_Projectile_Hit"],
            "layers": [
                # Launch dark charcoal-warm pop (dissolves cleanly early)
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#3A1A0E", ground=True, size=0.58, scale_grade=[0.85, 1.25],
                       start_scale=0.42, end_scale=0.95, height=0.52, life=0.26, power=0.85, alpha=0.78,
                       dissolve_exp=1.35, fade_start=0.42, ramp_offset=-0.45),
                # Launch fiery 3D core burst (replaces flat-ending VFXMesh_04 crescents!)
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=R, color="#FF7E22",
                       size=0.48, scale_grade=[0.85, 1.25], start_scale=0.45, end_scale=1.0, height=1.1,
                       life=0.24, power=3.0, spin=3.2, dissolve_exp=1.35, fade_start=0.40, ramp_offset=-0.14),
                # 6x parabolic arcing 3D molten droplets (paired dark volcanic apb + bright orange core, shrink cleanly on landing!)
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.16, ramp="fire", blend="apb", color="#52200C",
                       n=6, arc_r=1.45, arc_h=0.92, size=0.23, scale_grade=[0.88, 1.20], start_scale=1.05, end_scale=0.38,
                       height=1.0, delay_step=0.012, life=0.38, power=0.95, alpha=0.88, spin=6.5, dissolve_exp=1.5, fade_start=0.55),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.16, ramp=R, color="#FF9224",
                       n=6, arc_r=1.45, arc_h=0.92, size=0.21, scale_grade=[0.88, 1.20], start_scale=1.05, end_scale=0.35,
                       height=1.0, delay_step=0.012, life=0.38, power=3.2, spin=6.5, edge_glow=0.8, dissolve_exp=1.55, fade_start=0.55),
                # 4x delayed upright crossed MV landing flame puffs (dissolve upright, never flatten!)
                L_mv(crossed=True, ramp=R, color="#FF7A1C", ground=True, n=4, ring_r=1.25, size=0.42,
                     scale_grade=[0.85, 1.22], start_scale=0.52, end_scale=1.08, height=1.55, end_height=1.85,
                     lift=0.46, rise=0.45, delay=0.15, delay_step=0.018, life=0.30, power=2.6, dissolve_exp=1.4, fade_start=0.44, ramp_offset=-0.16),
                L_embers(n=12, speed=2.4, up=1.5, gravity=-4.2, drag=1.5, stretch=1.95, life=0.46, size=0.15, spread=0.95, color="core", hdr=2.8),
                # G3-G5 Evo3: outer comet droplets + dark charcoal landing scorches + brief orange ember glow + upright MV puffs
                L_mesh("gk:VFXMesh_Meteor_01v2", min_grade=3, mask="gk:Masks/VertMask_12", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF7E22", n=6, arc_r=1.95, arc_h=1.28, tilt_deg=26.0, size=0.24,
                       start_scale=1.08, end_scale=0.34, height=1.0, dissolve_exp=1.45, fade_start=0.52,
                       delay=0.015, delay_step=0.012, life=0.38, power=3.2, spin=8.0),
                # Dark charcoal soot scorch (NEVER bright red blood blob!)
                L_mesh("gk:VFXOptiCircle_05", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#22120A", ground=True, ground_offset=0.025, n=6, ring_r=1.68,
                       size=0.46, start_scale=0.45, end_scale=0.95, delay=0.16, delay_step=0.015, life=0.34,
                       power=0.65, alpha=0.68, ramp_offset=-0.62, dissolve_exp=1.30, fade_start=0.48),
                # Brief orange ember glow on landing scorch that fades out fast
                L_mesh("gk:VFXOptiCircle_06", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01simple",
                       ramp=R, color="#FF7E18", ground=True, ground_offset=0.032, n=6, ring_r=1.68,
                       size=0.36, start_scale=0.55, end_scale=0.88, delay=0.16, delay_step=0.015, life=0.22,
                       power=2.2, alpha=0.80, ramp_offset=-0.22, dissolve_exp=1.15, fade_start=0.34),
                # Upright 3D crossed MV landing puffs (replaces yellow C-crescent VFXMesh_05!)
                L_mv(min_grade=4, crossed=True, ramp=R, color="#FF8A22", ground=True, n=6, ring_r=1.68, size=0.44,
                     start_scale=0.52, end_scale=1.08, height=1.65, end_height=2.0, lift=0.48, rise=0.55,
                     delay=0.16, delay_step=0.015, life=0.30, power=2.6, depth_fade=0.16, dissolve_exp=1.35, fade_start=0.42, ramp_offset=-0.16),
                L_embers(min_grade=5, n=20, speed=3.0, up=1.85, gravity=-4.0, drag=1.3, stretch=2.2, life=0.50, size=0.18, spread=1.0, color="hot", hdr=3.2),
            ],
            "crit": [
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp="crit", ramp_offset=0.36,
                       color="#FFFFFF", size=0.72,
                       start_scale=0.45, end_scale=1.05, life=0.30, power=4.0, dissolve_exp=1.65, fade_start=0.50),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, ramp_offset=0.14, n=6, arc_r=1.78, arc_h=1.20, size=0.23, start_scale=1.05, end_scale=0.35,
                       life=0.38, power=4.0, spin=7.5, dissolve_exp=1.55, fade_start=0.52),
                L_mesh("gk:VFXCurveCenter02", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, ramp_offset=0.14, n=5, tilt_deg=48.0, size=0.84, height=0.60, end_height=0.85, life=0.30,
                       power=3.7, dissolve_exp=1.55, edge_glow=0.65, fade_start=0.48),
                L_embers(n=16, speed=2.9, up=1.65, gravity=-3.6, drag=1.4, stretch=2.3, life=0.46, size=0.18, spread=1.0, color="hot", hdr=3.4),
            ],
        },
        "heat_wave": {
            "element": "fire",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Echo_Pulse (PS)", "Echo_Pulse_Evo3 (PS)"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#8C2408", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.28, end_scale=1.0, life=0.46, dissolve_exp=1.6, fade_start=0.52, power=1.05, alpha=0.86,
                       noise_scale=[3.0, 1.2], noise_scroll=[0.3, -0.5]),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF7E22", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.3, end_height=0.95, life=0.46, dissolve_exp=1.65, fade_start=0.54, power=2.9, spin=1.2,
                       uv_distort=0.08, ramp_offset=-0.15, noise_scale=[3.5, 1.2], noise_scroll=[0.25, -0.6]),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask06", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FFA438", ground=True, size=1.0, start_scale=0.24, end_scale=1.0, life=0.42,
                       power=3.0, spin=-1.8, dissolve_exp=1.55, fade_start=0.50, ramp_offset=-0.14, noise_scale=[4.0, 1.0], noise_scroll=[0.4, -0.7]),
                L_embers(n=10, speed=1.45, up=0.35, gravity=-1.6, drag=2.0, stretch=1.85, life=0.46, size=0.15, spread=0.92, color="core", hdr=2.6),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#9C2B0A", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.35, end_height=1.7, life=0.52, dissolve_exp=1.65, fade_start=0.54, power=1.1, alpha=0.84, spin=-2.0,
                       uv_distort=0.09, noise_scale=[3.2, 1.3], noise_scroll=[-0.3, -0.75]),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FF7E22", ground=True, depth_fade=0.24, size=0.96, start_scale=0.26, end_scale=1.0,
                       height=1.38, end_height=1.75, life=0.52, dissolve_exp=1.65, fade_start=0.54, power=3.0, spin=-2.4,
                       uv_distort=0.10, ramp_offset=-0.14, noise_scale=[3.2, 1.3], noise_scroll=[-0.3, -0.75]),
                L_mesh("gk:VFXSphere_04add3", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, offset_scale=[1.5, 1.5], offset_scroll=[0.2, -0.5],
                       ramp=R, color="#FF7E22", ground=True, depth_fade=0.22, size=0.88, start_scale=0.3, end_scale=0.96,
                       dissolve_exp=1.65, fade_start=0.52, height=1.3, life=0.50, power=2.8, spin=2.6, ramp_offset=-0.15),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#FFA438", ground=True, size=1.0, start_scale=0.22, end_scale=1.0, delay=0.08,
                       life=0.44, power=3.1, spin=2.4, dissolve_exp=1.55, fade_start=0.50, noise_scale=[3.6, 1.2], noise_scroll=[0.35, -0.8]),
                L_mv(min_grade=4, crossed=True, ramp=R, color="#FF962E", ground=True, n=6, ring_r=0.72, size=0.22,
                     start_scale=0.58, end_scale=1.10, height=1.7, end_height=2.0, lift=0.50, rise=0.40,
                     delay_step=0.015, life=0.48, power=2.6, depth_fade=0.18, flipbook_fps=30.0, fade_start=0.50, ramp_offset=-0.14),
                L_embers(min_grade=5, n=20, speed=1.85, up=0.6, gravity=-1.6, drag=1.8, stretch=2.15, life=0.54, size=0.18, spread=0.95, color="hot", hdr=3.2),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.032, ring_width=0.28, rim_glow=0.45),
            ],
            "crit": std_crit("#8C2408", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
    }


# =====================================================================
# 2. ICE
# =====================================================================
def build_ice() -> Dict[str, Any]:
    R = "gk:Ramps/Ramp02"
    return {
        "ice_hit": {
            "element": "ice",
            "mode": "target",
            "prefabs": ["CrystalGuardian_FarHit_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#143D74", ground=True, depth_fade=0.18, size=1.08, scale_grade=[0.95, 1.25],
                       start_scale=0.52, end_scale=1.02, height=0.82, life=0.40, power=1.10, alpha=0.86, dissolve_exp=1.60, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.16, ramp=R, blend="apb", color="#12468C",
                       size=0.86, scale_grade=[0.94, 1.28], start_scale=0.52, end_scale=1.06,
                       height=1.22, life=0.38, power=1.18, alpha=0.88, spin=2.2, dissolve_exp=1.75, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=R, color="#8CEEFF",
                       rim_exp=1.5, rim_power=0.72, size=0.88, scale_grade=[0.94, 1.28], start_scale=0.52, end_scale=1.08,
                       height=1.25, life=0.38, power=3.4, spin=3.2, dissolve_exp=1.75, edge_glow=0.90, fade_start=0.60),
                L_mesh("crystal", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#1A589C", n=5, arc_r=0.88, arc_h=0.55, tilt_deg=44.0, size=0.78,
                       scale_grade=[0.95, 1.25], start_scale=1.12, end_scale=0.52, height=1.32, life=0.42, power=1.22, alpha=0.92, spin=5.5, fade_start=0.62),
                L_mesh("crystal", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#D4FAFF", n=5, arc_r=0.88, arc_h=0.55, tilt_deg=44.0, size=0.74,
                       scale_grade=[0.95, 1.25], start_scale=1.10, end_scale=0.50, height=1.35, life=0.42, power=3.5, spin=5.5, fade_start=0.62),
                L_mesh("cone", accent=True, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="ice", color="#A8F4FF", ground=True, size=0.96, scale_grade=[0.95, 1.22], start_scale=0.48, end_scale=1.05,
                       height=1.45, life=0.36, power=3.1, spin=-2.4, dissolve_exp=1.55, fade_start=0.56),
                L_embers(accent=True, n=10, speed=1.8, up=1.05, gravity=-2.3, drag=1.85, stretch=2.05, life=0.44, size=0.16, spread=0.95, color="hot", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=R, blend="apb", color="#12386E",
                       size=1.06, start_scale=0.50, end_scale=1.08, height=1.26, life=0.42, power=1.12, alpha=0.84, spin=-2.0, dissolve_exp=1.68),
                L_mesh("gk:VFXMesh_07v2", accent=True, min_grade=3, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#7EE8FF", ground=True, size=1.18, start_scale=0.32, end_scale=1.04, life=0.38,
                       power=3.2, spin=2.8, dissolve_exp=1.58, fade_start=0.54),
                L_mesh("spike", accent=True, min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="ice", color="#D8FAFF", n=8, arc_r=0.92, arc_h=0.66, tilt_deg=38.0, size=0.86,
                       start_scale=1.12, end_scale=0.52, height=1.42, life=0.44, power=3.5, spin=6.0, fade_start=0.60),
                L_mesh("gk:VFXRing_01", accent=True, min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#6AE0FF", ground=True, depth_fade=0.20, size=1.12, start_scale=0.36, end_scale=1.04,
                       height=1.55, end_height=1.88, life=0.42, power=3.1, spin=-3.2, dissolve_exp=1.62, fade_start=0.56),
                L_mesh("gk:VFXCurveCenter02", accent=True, min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="ice", color="#C8F8FF", n=6, tilt_deg=46.0, size=0.96, start_scale=0.45, end_scale=1.06,
                       height=0.72, end_height=1.02, life=0.38, power=3.4, spin=2.4, dissolve_exp=1.65, fade_start=0.56),
                L_mesh("crystal", accent=True, min_grade=5, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#98F2FF", n=8, ring_r=0.58, tilt_deg=32.0, size=0.84,
                       start_scale=0.75, end_scale=1.15, height=1.45, life=0.44, power=3.4, spin=-4.5, fade_start=0.60),
                L_embers(accent=True, min_grade=5, n=18, speed=2.2, up=1.35, gravity=-2.2, drag=1.7, stretch=2.3, life=0.50, size=0.18, spread=1.0, color="hot", hdr=3.3),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.36, strength=0.026),
            ],
            "crit": std_crit("#143D74", R, "target"),
        },
        "chill": {
            "element": "ice",
            "mode": "target",
            "prefabs": ["Vice_Spawn_PS"],
            "layers": [
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/PerlinNoise_8",
                       ramp=R, blend="apb", color="#154B94", ground=True, depth_fade=0.16, size=0.74, scale_grade=[0.86, 1.24],
                       start_scale=0.82, end_scale=1.04, height=1.25, end_height=1.45, life=0.54, power=1.08, alpha=0.76,
                       spin=1.8, dissolve_exp=1.65, fade_start=0.58, uv_distort=0.06),
                L_mesh("gk:VFXSphere_04add3", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseSmooth01nomip_Bright",
                       ramp="ice", color="#84ECFF", ground=True, depth_fade=0.18, size=0.74, scale_grade=[0.86, 1.24],
                       start_scale=0.80, end_scale=1.06, height=1.18, life=0.52, power=2.6, alpha=0.82, spin=-2.4,
                       rim_power=0.70, dissolve_exp=1.65, fade_start=0.56),
                # 6x readable falling frost crystal motes drifting down around enemy
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#144C96", n=6, ring_r=0.42, fall_h=1.25, size=0.46, scale_grade=[0.86, 1.25],
                       start_scale=1.0, end_scale=0.65, height=1.15, delay_step=0.03, life=0.52, power=1.15, alpha=0.90, spin=4.2, fade_start=0.60),
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#D0FAFF", n=6, ring_r=0.42, fall_h=1.25, size=0.42, scale_grade=[0.86, 1.25],
                       start_scale=1.0, end_scale=0.62, height=1.18, delay_step=0.03, life=0.52, power=3.2, spin=4.2, fade_start=0.60),
                L_embers(n=10, speed=0.55, up=-0.25, gravity=-0.9, drag=1.4, stretch=1.2, life=0.56, size=0.14, spread=0.68, color="hot", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXCurveSpecial_02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/PerlinNoise_11",
                       ramp=R, blend="apb", color="#144A90", ground=True, depth_fade=0.18, size=0.86, start_scale=0.72, end_scale=1.06,
                       height=1.70, end_height=2.10, life=0.56, power=1.1, alpha=0.74, spin=3.2, uv_distort=0.08, fade_start=0.58),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/PerlinNoise_11",
                       ramp="ice", color="#A8F4FF", ground=True, depth_fade=0.18, size=0.84, start_scale=0.72, end_scale=1.08,
                       height=1.75, end_height=2.18, life=0.56, power=2.8, alpha=0.82, spin=3.8, uv_distort=0.08, fade_start=0.58),
                L_mesh("crystal", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#DCFAFF", n=8, orbit_r=0.54, orbit_speed=3.6, lift=0.62, size=0.54,
                       start_scale=0.95, end_scale=0.75, height=1.25, life=0.56, power=3.3, spin=5.5, fade_start=0.60),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#88ECFF", ground=True, size=0.96, start_scale=0.35, end_scale=1.0, life=0.46,
                       power=2.7, spin=-2.4, fade_start=0.52),
                L_embers(min_grade=5, n=18, speed=0.75, up=-0.35, gravity=-1.0, drag=1.2, stretch=1.45, life=0.62, size=0.16, spread=0.80, color="hot", hdr=3.1),
            ],
        },
        "freeze": {
            "element": "ice",
            "mode": "target",
            "prefabs": ["Echo_HarmonicExplosion_Sphere"],
            "layers": [
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#123C76", ground=True, ground_offset=0.025, size=0.80, scale_grade=[0.85, 1.24],
                       start_scale=0.35, end_scale=1.0, life=0.50, power=1.0, alpha=0.78, dissolve_exp=1.55, fade_start=0.52),
                # Faceted 3D ice-block shell growing from ground around enemy
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=R, blend="apb", color="#16529E",
                       ground=True, lift=0.38, size=0.64, scale_grade=[0.84, 1.26], start_scale=0.22, end_scale=1.0,
                       height=1.38, life=0.52, power=1.18, alpha=0.80, dissolve_exp=1.75, fade_start=0.60),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp="ice", color="#B8F6FF",
                       ground=True, lift=0.38, rim_exp=1.7, rim_power=0.85, size=0.66, scale_grade=[0.84, 1.26],
                       start_scale=0.22, end_scale=1.02, height=1.40, life=0.52, power=3.2, edge_glow=0.9, dissolve_exp=1.8, fade_start=0.60),
                L_mesh("crystal", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#CCF8FF", ground=True, n=4, ring_r=0.32, tilt_deg=20.0, size=0.68,
                       scale_grade=[0.85, 1.25], start_scale=0.22, end_scale=1.05, height=1.30, life=0.50, power=3.0, fade_start=0.56),
                L_embers(n=9, speed=1.2, up=0.9, gravity=-2.0, drag=1.8, stretch=1.8, life=0.48, size=0.14, spread=0.85, color="hot", hdr=2.7),
                # G3-G5 Evo3 crystalline prism prison
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#7CE8FF", ground=True, depth_fade=0.20, size=0.86, start_scale=0.28, end_scale=1.0,
                       height=1.65, end_height=1.9, life=0.54, power=3.0, spin=2.2, rim_power=0.6, fade_start=0.56),
                L_mesh("spike", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#E0FCFF", ground=True, n=6, ring_r=0.42, tilt_deg=24.0, size=0.80,
                       start_scale=0.20, end_scale=1.1, height=1.45, life=0.54, power=3.3, fade_start=0.56),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#9EF2FF", ground=True, size=0.90, start_scale=0.30, end_scale=1.0,
                       height=1.2, life=0.42, power=3.1, spin=-2.6, fade_start=0.50),
                L_embers(min_grade=5, n=18, speed=1.8, up=1.2, gravity=-2.0, drag=1.6, stretch=2.1, life=0.54, size=0.17, spread=0.95, color="hot", hdr=3.2),
                L_distort(min_grade=5, size=0.95, life=0.40, strength=0.028),
            ],
        },
        "ice_shards": {
            "element": "ice",
            "mode": "world",
            "prefabs": ["CrystalGuard_MissleProjectile"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#123C76", ground=True, size=0.62, scale_grade=[0.85, 1.25],
                       start_scale=0.44, end_scale=0.96, height=0.58, life=0.26, power=1.05, alpha=0.82, fade_start=0.44),
                # 5x readable low-skimming 3D crystal shards fanning along road/targets!
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#15529C", orient_dir=True, fan_deg=58.0, n=5,
                       arc_r=1.68, arc_h=0.24, tilt_deg=72.0, scale_z=1.35, size=0.68, scale_grade=[0.88, 1.22],
                       start_scale=1.08, end_scale=0.55, height=1.25, delay_step=0.014, life=0.38, power=1.2, alpha=0.92, fade_start=0.54),
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#CCF8FF", orient_dir=True, fan_deg=58.0, n=5,
                       arc_r=1.68, arc_h=0.24, tilt_deg=72.0, scale_z=1.35, size=0.64, scale_grade=[0.88, 1.22],
                       start_scale=1.06, end_scale=0.52, height=1.30, delay_step=0.014, life=0.38, power=3.4, edge_glow=0.9, fade_start=0.54),
                # Crisp pale frost impact rings where shards land (NO dark blobs!)
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask06", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#9CF0FF", ground=True, ground_offset=0.028, n=4, ring_r=1.35,
                       size=0.46, scale_grade=[0.85, 1.2], start_scale=0.38, end_scale=0.96, delay=0.15, delay_step=0.018,
                       life=0.28, power=2.8, fade_start=0.42),
                L_embers(n=12, speed=2.6, up=0.75, gravity=-2.4, drag=1.6, stretch=2.2, life=0.44, size=0.14, spread=0.85, color="hot", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("spike", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="ice", color="#DCFAFF", orient_dir=True, fan_deg=76.0, n=7, arc_r=2.15, arc_h=0.30,
                       tilt_deg=74.0, scale_z=1.45, size=0.76, start_scale=1.1, end_scale=0.52, height=1.35,
                       delay=0.015, delay_step=0.012, life=0.40, power=3.5, fade_start=0.54),
                L_mesh("crystal", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#B8F6FF", ground=True, n=6, ring_r=1.72, tilt_deg=22.0, size=0.68,
                       start_scale=0.30, end_scale=1.08, height=1.35, delay=0.16, delay_step=0.016, life=0.34, power=3.2, fade_start=0.46),
                L_embers(min_grade=5, n=20, speed=3.2, up=0.95, gravity=-2.2, drag=1.4, stretch=2.4, life=0.48, size=0.17, spread=0.95, color="hot", hdr=3.3),
            ],
            "crit": std_crit("#143D74", R, "world"),
        },
        "frost_nova": {
            "element": "ice",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Echo_HarmonicExplosion_Explosion (PS)"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#123C78", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.28, end_scale=1.0, life=0.48, dissolve_exp=1.6, fade_start=0.52, power=1.05, alpha=0.86),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#68DEFF", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.28, end_height=0.96, life=0.48, dissolve_exp=1.65, fade_start=0.54, power=2.9, spin=1.4, uv_distort=0.08),
                # Jagged ice spikes rising around the frost rim!
                L_mesh("spike", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#B8F6FF", ground=True, n=8, ring_r=0.76, tilt_deg=22.0, size=0.24,
                       start_scale=0.20, end_scale=1.05, height=1.65, delay=0.05, delay_step=0.012, life=0.44, power=2.9, fade_start=0.52),
                L_embers(n=12, speed=1.6, up=0.55, gravity=-1.8, drag=1.9, stretch=1.9, life=0.48, size=0.15, spread=0.95, color="hot", hdr=2.8),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#144486", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.38, end_height=1.75, life=0.52, power=1.1, alpha=0.82, spin=-2.0, uv_distort=0.08, fade_start=0.54),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp="ice", color="#88EAFF", ground=True, depth_fade=0.22, size=0.96, start_scale=0.26, end_scale=1.0,
                       height=1.42, end_height=1.8, life=0.52, power=3.0, spin=-2.4, uv_distort=0.09, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp="ice", color="#A0F2FF",
                       ground=True, lift=0.22, size=0.52, start_scale=0.35, end_scale=0.95, life=0.40, power=2.9, rim_power=0.75, fade_start=0.50),
                L_mesh("crystal", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="ice", color="#D8FAFF", ground=True, n=12, ring_r=0.86, tilt_deg=26.0, size=0.26,
                       start_scale=0.22, end_scale=1.08, height=1.95, delay=0.07, delay_step=0.010, life=0.48, power=3.2, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="ice", color="#B8F6FF", ground=True, size=1.0, start_scale=0.24, end_scale=1.0, delay=0.09,
                       life=0.44, power=3.1, spin=2.4, fade_start=0.50),
                L_embers(min_grade=5, n=22, speed=2.0, up=0.8, gravity=-1.7, drag=1.7, stretch=2.2, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.2),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.032),
            ],
            "crit": std_crit("#123C78", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
    }


# =====================================================================
# 3. ELECTRIC (UBER_FB random-frame 4x4 jagged lightning @ 30-36 Hz!)
# =====================================================================
def build_electric() -> Dict[str, Any]:
    R = "gk:Ramps/Ramp10"
    R2 = "gk:Ramps/Ramp15"
    return {
        "electric_hit": {
            "element": "electric",
            "mode": "target",
            "prefabs": ["(Elite) VFX - Celenic_Chain_Hit"],
            "layers": [
                # Deep indigo apb backing
                L_mesh("gk:VFXRing_01", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R2, blend="apb", color="#280C64", ground=True, depth_fade=0.18, size=1.06, scale_grade=[0.95, 1.24],
                       start_scale=0.48, end_scale=1.04, height=1.05, life=0.40, power=1.18, alpha=0.88, fade_start=0.58),
                # G1 electric shock ring for unmistakable zoom-8/24 footprint
                L_mesh("gk:VFXMesh_07v2", accent=True, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#BA88FF", ground=True, size=1.04, scale_grade=[0.95, 1.22],
                       start_scale=0.38, end_scale=1.04, life=0.36, power=3.2, spin=3.2, fade_start=0.56),
                # Jagged vertical bolt from above (paired indigo apb + bright violet-white UBER_FB!)
                L_fb(accent=True, crossed=True, blend="apb", ramp=R2, color="#3A1288", size=0.82, scale_grade=[0.95, 1.28],
                     start_scale=0.94, end_scale=1.08, height=2.95, lift=0.88, fall_h=0.60, life=0.38, power=1.22, alpha=0.90,
                     flipbook_fps=34.0, fade_start=0.60),
                L_fb(accent=True, crossed=True, ramp=R, color="#ECE0FF", size=0.80, scale_grade=[0.95, 1.28],
                     start_scale=0.94, end_scale=1.10, height=3.05, lift=0.88, fall_h=0.60, life=0.38, power=4.0,
                     flipbook_fps=36.0, edge_glow=0.95, fade_start=0.60),
                # 3D electric flash core (paired apb + bright violet-white)
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=R2, blend="apb", color="#320E7E",
                       size=0.84, scale_grade=[0.94, 1.28], start_scale=0.50, end_scale=1.06, height=1.20, life=0.36,
                       power=1.18, alpha=0.88, spin=3.4, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp=R, color="#D4B4FF",
                       rim_power=0.80, size=0.82, scale_grade=[0.94, 1.28], start_scale=0.50, end_scale=1.08, height=1.22, life=0.36,
                       power=3.6, spin=4.5, edge_glow=0.90, fade_start=0.58),
                L_embers(accent=True, n=10, speed=2.2, up=1.1, gravity=-1.6, drag=1.8, stretch=2.45, life=0.42, size=0.16, spread=1.0, color="hot", hdr=3.2),
                # G3-G5 Evo3
                L_fb(accent=True, min_grade=3, crossed=True, ramp=R, color="#E8D8FF", n=4, ring_r=0.38, size=0.62,
                     start_scale=0.90, end_scale=1.12, height=2.85, lift=0.92, fall_h=0.85, delay_step=0.025, life=0.40,
                     power=3.8, flipbook_fps=36.0, fade_start=0.56),
                L_mesh("gk:VFXMesh_07v2", accent=True, min_grade=3, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#A874FF", ground=True, size=1.20, start_scale=0.30, end_scale=1.04, life=0.38,
                       power=3.4, spin=3.6, fade_start=0.54),
                L_mesh("gk:VFXCurveCenter02", accent=True, min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#E4CCFF", n=6, tilt_deg=44.0, size=0.98, start_scale=0.45, end_scale=1.08,
                       height=0.72, end_height=1.05, life=0.38, power=3.6, spin=3.2, fade_start=0.56),
                L_mesh("gk:VFXSphere_04add3", accent=True, min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#C89EFF", ground=True, size=1.08, start_scale=0.38, end_scale=1.04, height=1.45,
                       life=0.40, power=3.4, spin=-4.0, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:VFXRing_01", accent=True, min_grade=5, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#D8B8FF", ground=True, depth_fade=0.20, size=1.16, start_scale=0.35, end_scale=1.04,
                       height=1.55, end_height=1.90, life=0.42, power=3.4, spin=-3.6, fade_start=0.56),
                L_embers(accent=True, min_grade=5, n=20, speed=2.6, up=1.4, gravity=-1.4, drag=1.6, stretch=2.6, life=0.48, size=0.18, spread=1.0, color="hot", hdr=3.5),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.34, strength=0.028),
            ],
            "crit": std_crit("#280C64", R, "target", extra=[
                L_fb(crossed=True, ramp=R, ramp_offset=0.16, color="#F2DCFF", size=0.76, height=3.0, lift=0.92, life=0.36, power=4.2, flipbook_fps=38.0, fade_start=0.54),
            ]),
        },
        "chain": {
            "element": "electric",
            "mode": "world",
            "prefabs": ["(Elite) LineRenderer - Celenic_Chain_Lightning", "Swerve_Flux_Lightning_Line"],
            "layers": [
                # Hopping horizontal jagged UBER_FB lightning ribbon segments along strip_dir
                L_fb(crossed=True, blend="apb", ramp=R2, color="#300E78", orient_dir=True, n=3, strip_len=1.85,
                     tilt_deg=82.0, size=0.36, scale_z=1.7, scale_grade=[0.86, 1.22], start_scale=0.92, end_scale=1.08,
                     height=1.7, lift=0.45, delay_step=0.045, life=0.32, power=1.15, alpha=0.86, flipbook_fps=36.0, fade_start=0.52),
                L_fb(crossed=True, ramp=R, color="#E4D2FF", orient_dir=True, n=3, strip_len=1.85,
                     tilt_deg=82.0, size=0.34, scale_z=1.7, scale_grade=[0.86, 1.22], start_scale=0.92, end_scale=1.08,
                     height=1.75, lift=0.45, delay_step=0.045, life=0.32, power=3.7, flipbook_fps=38.0, edge_glow=0.95, fade_start=0.52),
                # Contact hop nodes along the chain
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#C89EFF", n=3, strip_len=1.85, size=0.28, scale_grade=[0.85, 1.25],
                       start_scale=0.45, end_scale=1.05, lift=0.45, delay_step=0.045, life=0.28, power=3.3, spin=6.0, fade_start=0.48),
                L_embers(n=10, speed=2.2, up=0.9, gravity=-1.4, drag=1.8, stretch=2.4, life=0.42, size=0.14, spread=0.95, color="hot", hdr=3.0),
                # G3-G5 Evo3 longer multi-hop high-voltage chain
                L_fb(min_grade=3, crossed=True, ramp=R, color="#F0E2FF", orient_dir=True, n=5, strip_len=2.55,
                     tilt_deg=82.0, size=0.38, scale_z=1.85, start_scale=0.92, end_scale=1.12, height=1.85,
                     lift=0.48, delay_step=0.032, life=0.38, power=3.8, flipbook_fps=40.0, fade_start=0.54),
                L_fb(min_grade=4, crossed=True, ramp=R, color="#D4B4FF", n=4, strip_len=2.45, size=0.36,
                     start_scale=0.80, end_scale=1.1, height=2.1, lift=0.65, delay_step=0.035, life=0.34,
                     power=3.5, flipbook_fps=36.0, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#B882FF", ground=True, n=2, strip_len=2.3, size=0.58, start_scale=0.30, end_scale=1.0,
                       delay=0.08, life=0.32, power=3.1, fade_start=0.46),
                L_embers(min_grade=5, n=20, speed=2.8, up=1.2, gravity=-1.2, drag=1.5, stretch=2.6, life=0.48, size=0.17, spread=1.0, color="hot", hdr=3.4),
            ],
            "crit": std_crit("#280C64", R, "world", extra=[
                L_fb(crossed=True, ramp=R, ramp_offset=0.16, color="#F2DCFF", orient_dir=True, n=3, strip_len=2.3, tilt_deg=82.0,
                     size=0.42, scale_z=1.8, height=1.9, lift=0.48, life=0.32, power=4.2, flipbook_fps=40.0, fade_start=0.50),
            ]),
        },
        "conductive": {
            "element": "electric",
            "mode": "target",
            "prefabs": ["Buzz_Drone"],
            "layers": [
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R2, blend="apb", color="#2E1072", ground=True, depth_fade=0.14, size=0.66, scale_grade=[0.86, 1.24],
                       start_scale=0.82, end_scale=1.04, height=1.25, life=0.50, power=1.12, alpha=0.72, spin=4.2, fade_start=0.58),
                # 4x orbiting crackling UBER_FB arcs around enemy (readable at zoom 24, enemy stays clear!)
                L_fb(crossed=True, blend="apb", ramp=R2, color="#341284", n=4, orbit_r=0.46, orbit_speed=6.5, size=0.40,
                     scale_grade=[0.88, 1.24], start_scale=0.92, end_scale=1.06, height=1.90, lift=0.48,
                     life=0.50, power=1.15, alpha=0.78, flipbook_fps=34.0, fade_start=0.60),
                L_fb(crossed=True, ramp=R, color="#E4D2FF", n=4, orbit_r=0.46, orbit_speed=6.5, size=0.38,
                     scale_grade=[0.88, 1.24], start_scale=0.92, end_scale=1.06, height=1.95, lift=0.48,
                     life=0.50, power=3.6, flipbook_fps=36.0, edge_glow=0.9, fade_start=0.60),
                L_embers(n=10, speed=1.45, up=0.80, gravity=-0.6, drag=2.1, stretch=2.2, life=0.46, size=0.14, spread=0.95, color="hot", hdr=2.9),
                # G3-G5 Evo3
                L_fb(min_grade=3, crossed=True, blend="apb", ramp=R2, color="#3A1492", n=6, orbit_r=0.60, orbit_speed=-7.5,
                     size=0.44, start_scale=0.92, end_scale=1.10, height=2.2, lift=0.56, life=0.54, power=1.18, alpha=0.82, flipbook_fps=36.0, fade_start=0.60),
                L_fb(min_grade=3, crossed=True, ramp=R, color="#F0E4FF", n=6, orbit_r=0.60, orbit_speed=-7.5,
                     size=0.42, start_scale=0.92, end_scale=1.10, height=2.25, lift=0.56, life=0.54, power=3.8, flipbook_fps=38.0, fade_start=0.60),
                L_mesh("gk:VFXSphere_04add3", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#C294FF", ground=True, size=0.82, start_scale=0.80, end_scale=1.06, height=1.45,
                       life=0.52, power=2.9, rim_power=0.80, spin=5.0, fade_start=0.58),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#B27EFF", ground=True, size=0.96, start_scale=0.40, end_scale=1.0, life=0.46,
                       power=3.0, spin=-3.6, fade_start=0.52),
                L_embers(min_grade=5, n=18, speed=1.9, up=1.05, gravity=-0.5, drag=1.8, stretch=2.45, life=0.52, size=0.16, spread=1.0, color="hot", hdr=3.3),
            ],
        },
        "overload": {
            "element": "electric",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Pandora Lightning Conductor Big Projectile"],
            "layers": [
                # Phase 1: ground shadow indicator + sparks converging inward!
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R2, blend="apb", color="#240A5A", ground=True, ground_offset=0.025, size=0.88,
                       start_scale=0.96, end_scale=0.38, life=0.20, power=0.95, alpha=0.76, fade_start=0.55),
                L_fb(crossed=True, ramp=R, color="#D8BCFF", n=6, converge_r=0.85, converge_h=0.38, size=0.22,
                     start_scale=0.9, end_scale=0.5, height=1.6, ease="in", life=0.17, power=3.3, flipbook_fps=36.0, fade_start=0.65),
                # Phase 2 (0.12s): white-violet burst + violet ring + lightning strikes!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp="crit", color="#F4E8FF",
                       ground=True, lift=0.30, delay=0.11, size=0.52, start_scale=0.35, end_scale=1.0, life=0.34,
                       power=3.9, spin=3.5, rim_power=0.6, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#A86CFF", ground=True, delay=0.11, size=0.98, start_scale=0.25, end_scale=1.0,
                       life=0.40, power=3.3, spin=2.6, fade_start=0.50),
                L_fb(crossed=True, ramp=R, color="#E8D8FF", ground=True, n=4, ring_r=0.52, delay=0.12, size=0.26,
                     start_scale=0.85, end_scale=1.08, height=2.2, lift=0.65, life=0.34, power=3.6, flipbook_fps=38.0, fade_start=0.52),
                L_embers(n=12, speed=2.0, up=0.9, gravity=-1.5, drag=1.8, stretch=2.3, life=0.48, size=0.15, spread=1.0, color="hot", hdr=3.1),
                # G3-G5 Evo3 Pandora Big Conductor full stack
                L_mesh("gk:VFXSphere_04add3", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R2, blend="apb", color="#260A62", ground=True, delay=0.11, size=0.92, start_scale=0.32, end_scale=0.98,
                       height=1.35, life=0.42, power=1.1, alpha=0.84, spin=-2.4, fade_start=0.54),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#C290FF", ground=True, depth_fade=0.22, delay=0.12, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.5, end_height=1.85, life=0.44, power=3.3, spin=3.2, uv_distort=0.10, fade_start=0.54),
                L_fb(min_grade=4, crossed=True, ramp=R, color="#F2E4FF", ground=True, n=8, ring_r=0.78, delay=0.13,
                     delay_step=0.012, size=0.24, start_scale=0.88, end_scale=1.12, height=2.5, lift=0.72, life=0.38,
                     power=3.8, flipbook_fps=40.0, fade_start=0.52),
                L_mesh("gk:VFXCircle_03", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#DFC4FF", ground=True, delay=0.15, size=1.0, start_scale=0.25, end_scale=1.0,
                       life=0.36, power=3.4, spin=-3.0, fade_start=0.48),
                L_embers(min_grade=5, n=24, speed=2.6, up=1.2, gravity=-1.4, drag=1.6, stretch=2.6, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.4),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.44, strength=0.034),
            ],
            "crit": std_crit("#240A5A", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "fork_arc": {
            "element": "electric",
            "mode": "world",
            "prefabs": ["Pandora Lightning Conductor Small Projectile"],
            "layers": [
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#D8BEFF", size=0.42, scale_grade=[0.85, 1.25], start_scale=0.48, end_scale=1.0,
                       lift=0.45, life=0.28, power=3.4, spin=5.0, fade_start=0.46),
                # 3x forked jagged UBER_FB branches fanning out from fork point!
                L_fb(crossed=True, blend="apb", ramp=R2, color="#2E0C74", orient_dir=True, fan_deg=82.0, n=3,
                     travel_len=1.35, tilt_deg=78.0, size=0.32, scale_z=1.75, scale_grade=[0.86, 1.22],
                     start_scale=0.92, end_scale=1.06, height=1.65, lift=0.45, life=0.34, power=1.15, alpha=0.86, flipbook_fps=36.0, fade_start=0.52),
                L_fb(crossed=True, ramp=R, color="#EAE0FF", orient_dir=True, fan_deg=82.0, n=3,
                     travel_len=1.35, tilt_deg=78.0, size=0.30, scale_z=1.75, scale_grade=[0.86, 1.22],
                     start_scale=0.92, end_scale=1.08, height=1.70, lift=0.45, life=0.34, power=3.7, flipbook_fps=38.0, edge_glow=0.95, fade_start=0.52),
                L_embers(n=10, speed=2.4, up=0.85, gravity=-1.4, drag=1.8, stretch=2.4, life=0.42, size=0.14, spread=0.95, color="hot", hdr=3.0),
                # G3-G5 Evo3: 5x wide-fan branches + branch-tip discharges
                L_fb(min_grade=3, crossed=True, ramp=R, color="#F2E6FF", orient_dir=True, fan_deg=114.0, n=5,
                     travel_len=1.95, tilt_deg=78.0, size=0.34, scale_z=1.9, start_scale=0.92, end_scale=1.12,
                     height=1.8, lift=0.48, delay_step=0.016, life=0.38, power=3.8, flipbook_fps=40.0, fade_start=0.54),
                L_fb(min_grade=4, crossed=True, ramp=R, color="#E6D4FF", orient_dir=True, fan_deg=114.0, n=5,
                     travel_len=1.85, size=0.34, start_scale=0.80, end_scale=1.08, height=1.95, lift=0.52,
                     delay=0.09, delay_step=0.014, life=0.28, power=3.6, flipbook_fps=38.0, fade_start=0.44),
                L_embers(min_grade=5, n=20, speed=3.0, up=1.15, gravity=-1.3, drag=1.5, stretch=2.6, life=0.48, size=0.17, spread=1.0, color="hot", hdr=3.4),
            ],
            "crit": std_crit("#280C64", R, "world", extra=[
                L_fb(crossed=True, ramp=R, ramp_offset=0.16, color="#F2DCFF", orient_dir=True, fan_deg=92.0, n=3, travel_len=1.8,
                     tilt_deg=78.0, size=0.36, scale_z=1.85, height=1.85, lift=0.48, life=0.32, power=4.2, flipbook_fps=40.0, fade_start=0.50),
            ]),
        },
    }


# =====================================================================
# 4. POISON (dark violet-pine APB + neon acid-lime core for crisp contrast on green grass!)
# =====================================================================
def build_poison() -> Dict[str, Any]:
    out = _build_poison_base()
    out["corrosion"] = _corrosion_from(out["heal_suppression"])
    return out


def _build_poison_base() -> Dict[str, Any]:
    R = "gk:RampsVFX/Ramp23"
    RP = "gk:Ramps/Ramp15"
    return {
        "poison_tick": {
            "element": "poison",
            "mode": "target",
            "prefabs": ["Doomed_Spit_Hit_PS"],
            "layers": [
                # Dark plum-pine apb pop for strong contrast on green lawn
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=RP, blend="apb", color="#32124A", ground=True, depth_fade=0.16, size=0.76, scale_grade=[0.85, 1.24],
                       start_scale=0.45, end_scale=0.98, height=0.62, life=0.36, power=1.05, alpha=0.86, fade_start=0.50),
                # 5x swelling & popping 3D acid bubbles rising off the enemy
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.15, ramp=R, blend="apb", color="#2B4E16",
                       n=5, ring_r=0.32, rise=0.98, size=0.30, scale_grade=[0.88, 1.26], start_scale=0.52, end_scale=1.22,
                       delay_step=0.024, life=0.38, power=1.15, alpha=0.92, rim_power=0.55, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.15, ramp=R, color="#D4FF4E",
                       n=5, ring_r=0.32, rise=0.98, size=0.27, scale_grade=[0.88, 1.26], start_scale=0.50, end_scale=1.18,
                       delay_step=0.024, life=0.38, power=3.4, rim_power=0.75, edge_glow=0.9, fade_start=0.52),
                L_mesh("cone", accent=True, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RP, color="#A842FF", ground=True, size=0.58, scale_grade=[0.84, 1.22], start_scale=0.40, end_scale=0.96,
                       height=1.1, life=0.30, power=2.6, spin=-2.2, fade_start=0.44),
                L_embers(accent=True, n=9, speed=1.3, up=1.1, gravity=-2.2, drag=1.8, stretch=1.6, life=0.44, size=0.14, spread=0.85, color="hot", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=RP, blend="apb", color="#3A1456",
                       size=0.80, start_scale=0.46, end_scale=1.02, height=1.15, life=0.42, power=1.05, alpha=0.82, spin=1.8, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=R, color="#DEFF5E",
                       n=8, ring_r=0.48, rise=1.28, size=0.32, start_scale=0.48, end_scale=1.25, delay_step=0.018,
                       life=0.44, power=3.4, rim_power=0.78, fade_start=0.52),
                L_mv(accent=True, min_grade=4, crossed=True, blend="apb", ramp=RP, color="#4A186E", size=0.58,
                     start_scale=0.65, end_scale=1.1, height=1.65, lift=0.40, rise=0.65, life=0.44, power=1.05, alpha=0.72, fade_start=0.52),
                L_embers(accent=True, min_grade=5, n=16, speed=1.7, up=1.45, gravity=-2.0, drag=1.6, stretch=1.9, life=0.50, size=0.17, spread=0.95, color="hot", hdr=3.1),
            ],
            "crit": std_crit("#32124A", R, "target"),
        },
        "toxic_stack": {
            "element": "poison",
            "mode": "target",
            "prefabs": ["Deadrunner_DeathPoisonArea"],
            "layers": [
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=RP, blend="apb", color="#34144E", ground=True, ground_offset=0.03, size=0.72, scale_grade=[0.88, 1.24],
                       start_scale=0.88, end_scale=1.02, height=0.52, life=0.54, power=1.08, alpha=0.84, spin=2.4, fade_start=0.60),
                # Readable orbiting 3D toxic pips around enemy feet!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=RP, blend="apb", color="#38105C", ground=True, lift=0.26, n=4, orbit_r=0.60, orbit_speed=4.2,
                       size=0.28, scale_grade=[0.90, 1.22], start_scale=0.94, end_scale=1.02, life=0.56, power=1.2, alpha=0.95, fade_start=0.62),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#D6FF4A", ground=True, lift=0.26, n=4, orbit_r=0.60, orbit_speed=4.2,
                       size=0.25, scale_grade=[0.90, 1.22], start_scale=0.94, end_scale=1.02, life=0.56, power=3.5, rim_power=0.7, fade_start=0.62),
                L_embers(n=8, speed=0.72, up=1.0, gravity=-0.4, drag=1.7, stretch=1.5, life=0.52, size=0.14, spread=0.58, color="hot", hdr=2.7),
                # G3-G5 Evo3: 7x orbiting toxic pips + rising dark-purple miasma swirl
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=RP, blend="apb", color="#3A1060", ground=True, lift=0.38, n=7, orbit_r=0.72, orbit_speed=-5.4,
                       size=0.29, start_scale=0.92, end_scale=1.04, life=0.58, power=1.2, alpha=0.94, fade_start=0.62),
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#E0FF5C", ground=True, lift=0.38, n=7, orbit_r=0.72, orbit_speed=-5.4,
                       size=0.27, start_scale=0.92, end_scale=1.04, life=0.58, power=3.6, rim_power=0.75, fade_start=0.62),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RP, blend="apb", color="#3A145C", ground=True, size=0.76, start_scale=0.74, end_scale=1.02,
                       height=1.25, life=0.56, power=1.05, alpha=0.68, spin=3.6, fade_start=0.58),
                L_embers(min_grade=5, n=15, speed=0.95, up=1.35, gravity=-0.3, drag=1.5, stretch=1.65, life=0.58, size=0.15, spread=0.68, color="hot", hdr=3.0),
            ],
        },
        "heal_suppression": {
            "element": "poison",
            "mode": "target",
            "prefabs": ["VFX - Gnash_Spit_Hit"],
            "layers": [
                # Dark-purple suppression shroud + crossed broken-heal sigil over the enemy!
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=RP, blend="apb", color="#2E0A4E", ground=True, lift=0.45, size=0.64, scale_grade=[0.85, 1.24],
                       start_scale=0.78, end_scale=1.0, height=1.25, life=0.52, power=1.1, alpha=0.76, spin=-3.2, fade_start=0.58),
                # Crossed X-broken-glyph beams above enemy
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/NoiseCell02",
                       ramp=RP, blend="apb", color="#3A0C68", crossed=True, tilt_deg=44.0, size=0.76, scale_grade=[0.90, 1.28],
                       start_scale=0.84, end_scale=1.08, height=1.65, lift=0.78, life=0.50, power=1.2, alpha=0.92, spin=1.8, fade_start=0.56),
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/NoiseCell02",
                       ramp="gk:Ramps/Ramp10", color="#DC6EFF", crossed=True, tilt_deg=44.0, size=0.72, scale_grade=[0.90, 1.28],
                       start_scale=0.84, end_scale=1.08, height=1.70, lift=0.78, life=0.50, power=3.8, spin=1.8, edge_glow=0.9, fade_start=0.56),
                L_embers(n=9, speed=0.85, up=-0.55, gravity=-1.6, drag=1.8, stretch=1.7, life=0.48, size=0.13, spread=0.65, color="#C864FF", hdr=2.8),
                # G3-G5 Evo3
                L_mesh("gk:VFXCurveCenter02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="gk:Ramps/Ramp10", color="#D874FF", ground=True, n=4, ring_r=0.34, tilt_deg=36.0, size=0.48,
                       start_scale=0.65, end_scale=1.05, height=1.0, life=0.52, power=3.2, spin=-3.6, fade_start=0.56),
                L_mesh("gk:VFXSphere_04add3", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=RP, color="#B244FF", ground=True, lift=0.45, size=0.78, start_scale=0.75, end_scale=1.04,
                       height=1.4, life=0.54, power=2.8, rim_power=0.8, spin=4.0, fade_start=0.56),
                L_embers(min_grade=5, n=18, speed=1.2, up=-0.8, gravity=-1.8, drag=1.5, stretch=2.0, life=0.54, size=0.16, spread=0.8, color="#E094FF", hdr=3.2),
            ],
        },
        "contagion": {
            "element": "poison",
            "mode": "world",
            "prefabs": ["Doomed_SpitProjectile"],
            "layers": [
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=RP, blend="apb", color="#361252", size=0.48, scale_grade=[0.85, 1.24],
                       start_scale=0.45, end_scale=0.95, life=0.28, power=1.05, alpha=0.84, fade_start=0.46),
                # 5x parabolic arcing 3D venom spore globules (dark violet apb + acid-lime core!)
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=RP, blend="apb", color="#3A145A",
                       n=5, arc_r=1.52, arc_h=0.92, size=0.24, scale_grade=[0.88, 1.20], start_scale=1.05, end_scale=0.48,
                       delay_step=0.014, life=0.40, power=1.12, alpha=0.90, spin=5.5, fade_start=0.56),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=R, color="#C8FF44",
                       n=5, arc_r=1.52, arc_h=0.92, size=0.21, scale_grade=[0.88, 1.20], start_scale=1.04, end_scale=0.44,
                       delay_step=0.014, life=0.40, power=3.1, spin=5.5, edge_glow=0.85, fade_start=0.56),
                # 4x delayed toxic spore puffs where spores land
                L_mv(crossed=True, ramp=R, color="#9CF030", ground=True, n=4, ring_r=1.32, size=0.40,
                     scale_grade=[0.85, 1.22], start_scale=0.52, end_scale=1.06, height=1.45, lift=0.42, rise=0.45,
                     delay=0.16, delay_step=0.018, life=0.32, power=2.5, fade_start=0.46),
                L_embers(n=12, speed=2.2, up=1.4, gravity=-3.2, drag=1.6, stretch=1.8, life=0.46, size=0.14, spread=0.95, color="hot", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.20, ramp=R, color="#D8FF58",
                       n=7, arc_r=2.0, arc_h=1.22, size=0.24, start_scale=1.08, end_scale=0.45, delay=0.015,
                       delay_step=0.014, life=0.42, power=3.2, spin=7.0, fade_start=0.56),
                L_mesh("gk:VFXOptiCircle_05", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=RP, blend="apb", color="#2E1048", ground=True, ground_offset=0.026, n=6, ring_r=1.72,
                       size=0.46, start_scale=0.45, end_scale=0.95, delay=0.17, delay_step=0.016, life=0.34,
                       power=0.95, alpha=0.76, fade_start=0.48),
                L_mv(min_grade=4, crossed=True, blend="apb", ramp=RP, color="#481870", ground=True, n=6, ring_r=1.72,
                     size=0.44, start_scale=0.52, end_scale=1.08, height=1.55, lift=0.44, rise=0.52, delay=0.17,
                     delay_step=0.016, life=0.32, power=1.1, alpha=0.74, fade_start=0.46),
                L_embers(min_grade=5, n=20, speed=2.8, up=1.75, gravity=-3.0, drag=1.4, stretch=2.1, life=0.52, size=0.17, spread=1.0, color="hot", hdr=3.2),
            ],
            "crit": std_crit("#32124A", R, "world"),
        },
        "resistant_toxin": {
            "element": "poison",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Deadrunner_DeathPoisonArea"],
            "layers": [
                # Dark plum-pine ground pool + translucent 3D miasma dome + rising vapor columns
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=RP, blend="apb", color="#260E3E", ground=True, ground_offset=0.025, size=0.96,
                       start_scale=0.35, end_scale=0.98, life=0.52, power=0.95, alpha=0.76, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=RP, blend="apb", color="#2C1246",
                       ground=True, lift=0.12, size=0.72, start_scale=0.36, end_scale=0.96, height=0.92, life=0.50,
                       power=1.0, alpha=0.58, rim_power=0.75, spin=1.8, fade_start=0.56),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#AEFF38", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.22, life=0.50, power=2.8, spin=-1.6, uv_distort=0.10, fade_start=0.52),
                L_mv(crossed=True, ramp=R, color="#98F032", ground=True, n=4, ring_r=0.56, size=0.24,
                     start_scale=0.62, end_scale=1.08, height=1.6, lift=0.45, rise=0.45, delay_step=0.02,
                     life=0.48, power=2.4, alpha=0.78, depth_fade=0.16, fade_start=0.50),
                L_embers(n=12, speed=1.4, up=0.95, gravity=-0.6, drag=1.8, stretch=1.6, life=0.50, size=0.15, spread=0.92, color="hot", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RP, blend="apb", color="#321252", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.42, end_height=1.78, life=0.54, power=1.08, alpha=0.78, spin=2.2, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#C2FF48", ground=True, depth_fade=0.22, size=0.96, start_scale=0.26, end_scale=1.0,
                       height=1.45, end_height=1.82, life=0.54, power=2.9, spin=2.6, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#D8FF58", ground=True, n=8, ring_r=0.76, rise=0.75, size=0.14,
                       start_scale=0.48, end_scale=1.18, delay_step=0.02, life=0.48, power=3.1, rim_power=0.75, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#B8FF44", ground=True, delay=0.08, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.44, power=3.0, spin=-2.4, fade_start=0.50),
                L_embers(min_grade=5, n=22, speed=1.8, up=1.25, gravity=-0.5, drag=1.6, stretch=1.9, life=0.56, size=0.18, spread=0.98, color="hot", hdr=3.1),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.028),
            ],
            "crit": std_crit("#260E3E", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
    }


# =====================================================================
# 5. WATER
# =====================================================================
def _corrosion_from(heal_suppression: Dict[str, Any]) -> Dict[str, Any]:
    """Poison G3 Corrosion (acid that eats armour, 9 Dec 2026): the suppression shroud re-hued to acid yellow-green."""
    import colorsys
    import copy
    import re

    def shift(h: str) -> str:
        r, g, b = (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
        _, l, s = colorsys.rgb_to_hls(r, g, b)
        r, g, b = colorsys.hls_to_rgb(75 / 360, l, min(1.0, s * 1.05))
        return "#%02X%02X%02X" % tuple(int(round(v * 255)) for v in (r, g, b))

    def recol(o: Any) -> Any:
        if isinstance(o, dict):
            return {k: recol(v) for k, v in o.items()}
        if isinstance(o, list):
            return [recol(v) for v in o]
        if isinstance(o, str) and re.fullmatch(r"#[0-9A-Fa-f]{6}", o):
            return shift(o)
        return o
    return recol(copy.deepcopy(heal_suppression))


def build_water() -> Dict[str, Any]:
    R = "water"
    R2 = "gk:RampsGenerated/GeneratedRamp_8284"
    return {
        "water_hit": {
            "element": "water",
            "mode": "target",
            "prefabs": ["Essence_HitWave"],
            "layers": [
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R2, blend="apb", color="#103A76", ground=True, depth_fade=0.18, size=0.80, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.98, height=0.65, life=0.34, power=1.08, alpha=0.84, fade_start=0.48),
                # Splash crown rising upward
                L_mesh("gk:VFXMesh_05", accent=True, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#48B2FF", ground=True, depth_fade=0.18, size=0.78, scale_grade=[0.84, 1.24],
                       start_scale=0.36, end_scale=0.98, height=1.05, end_height=1.45, life=0.34, power=2.8, spin=2.0,
                       uv_distort=0.08, fade_start=0.46),
                # 6x glossy 3D water droplets arcing up then falling!
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R2, blend="apb", color="#144C96", n=6, arc_r=0.76, arc_h=0.86, size=0.26,
                       scale_grade=[0.88, 1.22], start_scale=1.05, end_scale=0.48, delay_step=0.012, life=0.40,
                       power=1.18, alpha=0.92, spin=5.0, fade_start=0.55),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#CEF8FF", n=6, arc_r=0.76, arc_h=0.86, size=0.23, scale_grade=[0.88, 1.22],
                       start_scale=1.05, end_scale=0.45, delay_step=0.012, life=0.40, power=3.3, rim_power=0.8, spin=5.0, fade_start=0.55),
                L_mesh("gk:VFXMesh_07v2", accent=True, mask="gk:RampsVFX/RampMask06", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#D4FAFF", ground=True, size=0.90, scale_grade=[0.84, 1.22], start_scale=0.28, end_scale=0.98,
                       life=0.32, power=2.8, fade_start=0.46),
                L_embers(accent=True, n=10, speed=1.7, up=1.35, gravity=-4.6, drag=1.5, stretch=1.9, life=0.44, size=0.14, spread=0.88, color="hot", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", accent=True, min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, blend="apb", color="#124286", ground=True, depth_fade=0.20, size=0.92, start_scale=0.34, end_scale=1.0,
                       height=1.45, end_height=1.85, life=0.42, power=1.12, alpha=0.82, spin=-2.6, uv_distort=0.08, fade_start=0.52),
                L_mesh("gk:VFXRing_01", accent=True, min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#A8F2FF", ground=True, depth_fade=0.20, size=0.92, start_scale=0.32, end_scale=1.0,
                       height=1.48, end_height=1.90, life=0.42, power=3.0, spin=-3.0, uv_distort=0.09, fade_start=0.52),
                L_mesh("gk:VFXCurveSpecial_01", accent=True, min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#D8FCFF", ground=True, size=0.62, start_scale=0.42, end_scale=1.0, height=1.5, end_height=1.9,
                       life=0.38, power=2.9, spin=3.2, fade_start=0.48),
                L_embers(accent=True, min_grade=5, n=18, speed=2.2, up=1.75, gravity=-4.4, drag=1.3, stretch=2.2, life=0.50, size=0.17, spread=0.96, color="hot", hdr=3.2),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.36, strength=0.028),
            ],
            "crit": std_crit("#103A76", R, "target"),
        },
        "wet": {
            "element": "water",
            "mode": "target",
            "prefabs": ["Essence_Wave_Full"],
            "layers": [
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseSmooth01nomip_Bright",
                       ramp=R2, blend="apb", color="#10448E", ground=True, depth_fade=0.14, size=0.72, scale_grade=[0.88, 1.24],
                       start_scale=0.84, end_scale=1.04, height=1.28, life=0.52, power=1.15, alpha=0.78, spin=2.2, fade_start=0.58),
                L_mesh("gk:VFXSphere_04add3", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/PerlinNoise_8",
                       ramp=R, color="#9EEEFF", ground=True, size=0.72, scale_grade=[0.88, 1.24], start_scale=0.82, end_scale=1.06,
                       height=1.30, life=0.52, power=2.9, alpha=0.86, rim_power=0.88, spin=-2.6, fade_start=0.58),
                # Dripping glossy water beads falling down around the enemy (paired ocean apb + cyan highlight)
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R2, blend="apb", color="#104694", n=5, ring_r=0.42, fall_h=1.05, size=0.24, scale_grade=[0.88, 1.24],
                       start_scale=1.02, end_scale=0.62, delay_step=0.04, life=0.48, power=1.18, alpha=0.92, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#C8F8FF", n=5, ring_r=0.42, fall_h=1.05, size=0.22, scale_grade=[0.88, 1.24],
                       start_scale=1.02, end_scale=0.60, delay_step=0.04, life=0.48, power=3.3, rim_power=0.75, fade_start=0.58),
                L_embers(n=9, speed=0.55, up=0.20, gravity=-3.4, drag=1.4, stretch=1.7, life=0.50, size=0.14, spread=0.62, color="hot", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXOptiCircle_06", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01simple",
                       ramp=R2, blend="apb", color="#103A76", ground=True, ground_offset=0.025, size=0.88,
                       start_scale=0.55, end_scale=1.02, life=0.54, power=1.05, alpha=0.76, fade_start=0.52),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#8CE6FF", ground=True, size=0.86, start_scale=0.78, end_scale=1.08,
                       height=1.55, life=0.54, power=3.0, spin=-3.4, rim_power=0.78, fade_start=0.56),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R2, blend="apb", color="#124A9C", n=8, ring_r=0.54, fall_h=1.30, size=0.26, start_scale=1.05, end_scale=0.60,
                       delay_step=0.028, life=0.52, power=1.2, alpha=0.92, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#E4FCFF", n=8, ring_r=0.54, fall_h=1.30, size=0.24, start_scale=1.05, end_scale=0.58,
                       delay_step=0.028, life=0.52, power=3.4, fade_start=0.58),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#A8F2FF", ground=True, size=0.96, start_scale=0.36, end_scale=1.0, life=0.46,
                       power=2.9, spin=2.4, fade_start=0.52),
                L_embers(min_grade=5, n=18, speed=0.85, up=0.30, gravity=-3.6, drag=1.2, stretch=1.95, life=0.54, size=0.16, spread=0.76, color="hot", hdr=3.1),
            ],
        },
        "hydrostatic_head": {
            "element": "water",
            "mode": "target",
            "prefabs": ["Totem"],
            "layers": [
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R2, blend="apb", color="#103872", ground=True, ground_offset=0.025, size=0.72, scale_grade=[0.85, 1.24],
                       start_scale=0.45, end_scale=1.0, life=0.52, power=1.0, alpha=0.80, fade_start=0.54),
                # Pressurized vertical water-column gauge rising around the enemy!
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R2, blend="apb", color="#144890", ground=True, depth_fade=0.16, size=0.52, scale_grade=[0.85, 1.22],
                       start_scale=0.82, end_scale=1.0, height=1.65, end_height=2.35, life=0.54, power=1.1, alpha=0.74,
                       spin=2.8, uv_distort=0.08, fade_start=0.58),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#48B8FF", ground=True, depth_fade=0.16, size=0.50, scale_grade=[0.85, 1.22],
                       start_scale=0.82, end_scale=1.02, height=1.70, end_height=2.45, life=0.54, power=2.7,
                       spin=3.2, uv_distort=0.08, fade_start=0.58),
                # 3x rising pressure gauge level rings!
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#D0FAFF", ground=True, n=3, size=0.54, scale_grade=[0.86, 1.22],
                       start_scale=0.88, end_scale=1.02, height=0.85, rise=1.45, delay_step=0.06, life=0.48,
                       power=3.0, spin=-2.4, fade_start=0.54),
                L_embers(n=9, speed=0.55, up=1.75, gravity=0.2, drag=1.4, stretch=1.8, life=0.54, size=0.13, spread=0.4, color="hot", hdr=2.7),
                # G3-G5 Evo3 high-pressure water spire
                L_mesh("gk:VFXCurveSpecial_01", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#7CE4FF", ground=True, depth_fade=0.18, size=0.72, start_scale=0.74, end_scale=1.04,
                       height=2.1, end_height=2.85, life=0.56, power=2.8, spin=4.2, uv_distort=0.10, fade_start=0.56),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask06", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#E4FCFF", ground=True, n=5, size=0.62, start_scale=0.86, end_scale=1.04,
                       rise=1.95, delay_step=0.04, life=0.50, power=3.2, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.20, ramp=R, color="#E4FCFF",
                       ground=True, lift=1.55, size=0.42, start_scale=0.55, end_scale=1.08, life=0.50, power=3.1, spin=4.0, fade_start=0.54),
                L_embers(min_grade=5, n=18, speed=0.85, up=2.3, gravity=0.25, drag=1.2, stretch=2.1, life=0.60, size=0.16, spread=0.48, color="hot", hdr=3.2),
                L_distort(min_grade=5, size=0.95, life=0.42, strength=0.028),
            ],
        },
        "decompression": {
            "element": "water",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["LE_Hand_Explosion_Wave"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R2, blend="apb", color="#103A76", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.28, end_scale=1.0, life=0.48, power=1.08, alpha=0.86, fade_start=0.52),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#48B2FF", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.32, end_height=0.96, life=0.48, power=2.9, spin=1.5, uv_distort=0.09, fade_start=0.52),
                # Central erupting geyser column!
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, blend="apb", color="#124892", ground=True, depth_fade=0.18, size=0.46,
                       start_scale=0.52, end_scale=0.92, height=1.55, end_height=2.3, life=0.44, power=1.12, alpha=0.84, spin=2.8, fade_start=0.50),
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#C8F8FF", ground=True, depth_fade=0.18, size=0.44, start_scale=0.52, end_scale=0.94,
                       height=1.60, end_height=2.4, life=0.44, power=3.1, spin=3.4, fade_start=0.50),
                # 8x radial splashing droplets reaching true radius
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#B8F6FF", n=8, arc_r=0.82, arc_h=0.55, radius=True, size=0.12,
                       start_scale=1.05, end_scale=0.45, life=0.44, power=3.0, rim_power=0.75, fade_start=0.54),
                L_embers(n=12, speed=1.8, up=1.1, gravity=-4.2, drag=1.5, stretch=2.0, life=0.48, size=0.15, spread=0.95, color="hot", hdr=2.8),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, blend="apb", color="#12448C", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.42, end_height=1.85, life=0.52, power=1.12, alpha=0.82, spin=-2.2, uv_distort=0.09, fade_start=0.54),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#C0F6FF", ground=True, depth_fade=0.22, size=0.96, start_scale=0.26, end_scale=1.0,
                       height=1.45, end_height=1.90, life=0.52, power=3.1, spin=-2.6, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:VFXCurveCenter02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#DCFCFF", ground=True, n=10, ring_r=0.72, tilt_deg=24.0, size=0.26,
                       start_scale=0.35, end_scale=1.05, height=1.3, end_height=1.65, delay=0.06, life=0.44, power=3.1, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#E4FCFF", ground=True, delay=0.08, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.44, power=3.2, spin=2.4, fade_start=0.50),
                L_embers(min_grade=5, n=24, speed=2.2, up=1.45, gravity=-4.0, drag=1.3, stretch=2.25, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.3),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.032),
            ],
            "crit": std_crit("#103A76", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "pressure_wave": {
            "element": "water",
            "mode": "world",
            "prefabs": ["Essence_Wave_Full"],
            "layers": [
                # Wet wake along road
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01simple",
                       ramp=R2, blend="apb", color="#103A76", ground=True, ground_offset=0.025, n=3, strip_len=1.75,
                       size=0.54, scale_grade=[0.85, 1.18], start_scale=0.58, end_scale=0.98, delay_step=0.04,
                       life=0.52, power=0.95, alpha=0.72, fade_start=0.48),
                # Rolling 3D wave wall travelling along road!
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, blend="apb", color="#144C9A", ground=True, orient_dir=True, travel_len=2.15,
                       size=0.78, scale_grade=[0.88, 1.24], start_scale=0.84, end_scale=1.08, height=1.25, end_height=1.45,
                       life=0.46, power=1.18, alpha=0.88, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:VFXSphere_04add3", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#C8F8FF", ground=True, orient_dir=True, travel_len=2.20, size=0.80,
                       scale_grade=[0.88, 1.24], start_scale=0.84, end_scale=1.08, height=1.42, end_height=1.62,
                       life=0.46, power=3.2, rim_power=0.75, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.20, ramp=R, color="#ECFCFF",
                       ground=True, lift=0.48, orient_dir=True, n=3, fan_deg=26.0, travel_len=2.25, size=0.42,
                       scale_grade=[0.88, 1.22], start_scale=0.85, end_scale=1.1, life=0.44, power=3.3, spin=5.5, fade_start=0.52),
                L_embers(n=10, speed=2.2, up=1.05, gravity=-3.8, drag=1.5, stretch=2.0, life=0.46, size=0.14, spread=0.75, color="hot", hdr=2.8),
                # G3-G5 Evo3 taller foaming tidal wall
                L_mesh("gk:VFXCurveSpecial_02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#7CE4FF", ground=True, orient_dir=True, travel_len=2.70, size=0.84,
                       start_scale=0.82, end_scale=1.12, height=1.65, end_height=1.95, life=0.52, power=2.9, spin=3.5, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=R, color="#EEFCFF",
                       ground=True, lift=0.58, orient_dir=True, n=5, fan_deg=38.0, travel_len=2.75, size=0.38,
                       start_scale=0.85, end_scale=1.15, life=0.50, power=3.2, spin=6.5, fade_start=0.54),
                L_embers(min_grade=5, n=20, speed=2.8, up=1.4, gravity=-3.6, drag=1.3, stretch=2.3, life=0.52, size=0.17, spread=0.85, color="hot", hdr=3.2),
                L_distort(min_grade=5, size=1.25, life=0.42, strength=0.030),
            ],
            "crit": std_crit("#103A76", R, "world"),
        },
    }


# =====================================================================
# 6. STONE
# =====================================================================
def build_stone() -> Dict[str, Any]:
    R = "stone"
    RG = "gk:RampsGenerated/GeneratedRamp_28781"
    return {
        "stone_hit": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["Landslide_Hit_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#3A2B1E", ground=True, depth_fade=0.18, size=0.80, scale_grade=[0.85, 1.24],
                       start_scale=0.45, end_scale=0.98, height=0.64, life=0.36, power=0.95, alpha=0.86, fade_start=0.50),
                # 5x tumbling 3D rock chunks bursting out (rock mesh radius ~0.40 -> size 0.56)
                L_mesh("rock", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#3A342E", n=5, arc_r=0.78, arc_h=0.68, size=0.56,
                       scale_grade=[0.88, 1.24], start_scale=1.1, end_scale=0.54, delay_step=0.012, life=0.42,
                       power=1.15, alpha=0.96, spin=8.5, fade_start=0.56),
                L_mesh("rock", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#ECE2CE", n=5, arc_r=0.78, arc_h=0.68, size=0.50, scale_grade=[0.88, 1.24],
                       start_scale=1.08, end_scale=0.50, delay_step=0.012, life=0.42, power=2.8, rim_power=0.78, spin=8.5, fade_start=0.56),
                # Crossed MV dust puff
                L_mv(accent=True, crossed=True, blend="apb", ramp=RG, color="#6A5C4C", size=0.68, scale_grade=[0.86, 1.26],
                     start_scale=0.65, end_scale=1.14, height=1.45, lift=0.38, rise=0.52, life=0.40, power=1.0, alpha=0.82, fade_start=0.50),
                L_embers(accent=True, n=9, speed=1.7, up=1.0, gravity=-3.8, drag=1.7, stretch=1.8, life=0.42, size=0.14, spread=0.95, color="core", hdr=2.5),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.25, ramp=R, blend="apb", color="#483A2C",
                       size=0.86, start_scale=0.46, end_scale=1.04, height=1.15, life=0.42, power=1.02, alpha=0.86, spin=-1.8, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", accent=True, min_grade=3, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#E4D6BC", ground=True, size=1.08, start_scale=0.28, end_scale=1.0, life=0.34,
                       power=2.8, spin=2.2, fade_start=0.48),
                L_mesh("rock", accent=True, min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#4E4032", n=8, arc_r=0.90, arc_h=0.88, size=0.64,
                       start_scale=1.12, end_scale=0.54, life=0.46, power=1.18, alpha=0.96, spin=10.0, fade_start=0.56),
                L_embers(accent=True, min_grade=5, n=18, speed=2.2, up=1.35, gravity=-3.6, drag=1.5, stretch=2.1, life=0.48, size=0.17, spread=1.0, color="hot", hdr=3.0),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.36, strength=0.028),
            ],
            "crit": std_crit("#3A2B1E", R, "target"),
        },
        "armor_shred": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["Mine_Hit_Sparks_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, blend="apb", color="#363E48", ground=True, size=0.76, scale_grade=[0.88, 1.24],
                       start_scale=0.45, end_scale=0.98, height=0.64, life=0.34, power=1.05, alpha=0.88, fade_start=0.48),
                # 6x grey metallic/stone armour plates flaking off and tumbling down (crystal mesh radius ~0.24 -> size 0.68)!
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, blend="apb", color="#3A424E", n=6, arc_r=0.82, arc_h=0.52, tilt_deg=50.0, size=0.68,
                       scale_grade=[0.88, 1.24], start_scale=1.10, end_scale=0.54, height=0.82, delay_step=0.015,
                       life=0.44, power=1.18, alpha=0.96, spin=10.5, fade_start=0.56),
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#EEF4FF", n=6, arc_r=0.82, arc_h=0.52, tilt_deg=50.0, size=0.62,
                       scale_grade=[0.88, 1.24], start_scale=1.08, end_scale=0.50, height=0.86, delay_step=0.015,
                       life=0.44, power=3.2, rim_power=0.85, spin=10.5, fade_start=0.56),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask06", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#DCE4F0", ground=True, size=0.78, scale_grade=[0.86, 1.22], start_scale=0.34, end_scale=1.0,
                       life=0.30, power=2.8, fade_start=0.44),
                L_embers(n=12, speed=2.2, up=1.05, gravity=-3.2, drag=1.6, stretch=2.3, life=0.42, size=0.14, spread=1.0, color="#EEF4FF", hdr=3.0),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=RG, color="#E4ECF8", ground=True, size=0.94, start_scale=0.38, end_scale=1.04,
                       height=1.35, life=0.40, power=3.0, spin=-3.8, fade_start=0.48),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, blend="apb", color="#444E5A", n=10, arc_r=0.92, arc_h=0.74, size=0.60,
                       start_scale=1.12, end_scale=0.52, life=0.48, power=1.18, alpha=0.96, spin=12.0, fade_start=0.56),
                L_mesh("crystal", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#FFFFFF", n=8, arc_r=0.96, arc_h=0.66, tilt_deg=54.0, size=0.74,
                       start_scale=1.12, end_scale=0.52, height=0.90, life=0.46, power=3.3, spin=12.0, fade_start=0.56),
                L_embers(min_grade=5, n=20, speed=2.8, up=1.4, gravity=-3.0, drag=1.4, stretch=2.5, life=0.48, size=0.17, spread=1.0, color="#FFFFFF", hdr=3.3),
            ],
        },
        "fragments": {
            "element": "physical",
            "mode": "world",
            "prefabs": ["Earthshatter_SecondHit_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#3A2A1C", ground=True, size=0.62, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.96, height=0.55, life=0.28, power=0.95, alpha=0.84, fade_start=0.46),
                # 7x rock fragments scattering outward to nearby enemies
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#4A3A2A", n=7, arc_r=1.62, arc_h=1.02, size=0.52,
                       scale_grade=[0.88, 1.22], start_scale=1.08, end_scale=0.55, delay_step=0.012, life=0.42,
                       power=1.18, alpha=0.96, spin=9.0, fade_start=0.56),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#E6D2AE", n=7, arc_r=1.62, arc_h=1.02, size=0.46, scale_grade=[0.88, 1.22],
                       start_scale=1.05, end_scale=0.50, delay_step=0.012, life=0.42, power=2.6, rim_power=0.75, spin=9.0, fade_start=0.56),
                # 4x landing MV dust puffs
                L_mv(crossed=True, blend="apb", ramp=RG, color="#8C7B66", ground=True, n=4, ring_r=1.38, size=0.44,
                     scale_grade=[0.85, 1.22], start_scale=0.55, end_scale=1.08, height=1.25, lift=0.38, rise=0.38,
                     delay=0.16, delay_step=0.018, life=0.34, power=0.95, alpha=0.72, fade_start=0.48),
                L_embers(n=12, speed=2.5, up=1.55, gravity=-4.8, drag=1.4, stretch=1.9, life=0.46, size=0.14, spread=0.98, color="core", hdr=2.6),
                # G3-G5 Evo3
                L_mesh("rock", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#544230", n=10, arc_r=2.12, arc_h=1.35, size=0.60,
                       start_scale=1.12, end_scale=0.55, delay=0.015, delay_step=0.012, life=0.46, power=1.20, alpha=0.96, spin=11.0, fade_start=0.56),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#D8C29E", ground=True, size=1.45, start_scale=0.28, end_scale=1.0, life=0.36,
                       power=2.6, fade_start=0.48),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=RG, blend="apb", color="#7A6A58",
                       ground=True, n=6, ring_r=1.82, size=0.36, start_scale=0.48, end_scale=1.05, delay=0.17,
                       delay_step=0.016, life=0.34, power=0.95, alpha=0.76, fade_start=0.48),
                L_embers(min_grade=5, n=22, speed=3.1, up=1.95, gravity=-4.6, drag=1.2, stretch=2.2, life=0.52, size=0.17, spread=1.0, color="hot", hdr=3.1),
            ],
            "crit": std_crit("#3A2A1C", R, "world"),
        },
        "fracture_line": {
            "element": "physical",
            "mode": "world",
            "prefabs": ["Quake_AttackRun (PS)"],
            "layers": [
                # Dark earth fissure ripping along the road!
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#2A1E14", ground=True, ground_offset=0.025, n=4, strip_len=1.85,
                       size=0.48, scale_grade=[0.86, 1.20], start_scale=0.45, end_scale=0.98, delay_step=0.035,
                       life=0.54, power=0.82, alpha=0.86, fade_start=0.54),
                # 5x erupting 3D stone spikes popping up along the fracture line!
                L_mesh("spike", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#6A543E", ground=True, n=5, strip_len=1.80, tilt_deg=14.0,
                       size=0.26, scale_grade=[0.86, 1.24], start_scale=0.22, end_scale=1.05, height=1.55,
                       delay_step=0.035, life=0.48, power=1.15, alpha=0.95, fade_start=0.54),
                L_mesh("spike", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#DFC9A6", ground=True, n=5, strip_len=1.80, tilt_deg=14.0,
                       size=0.24, scale_grade=[0.86, 1.24], start_scale=0.22, end_scale=1.02, height=1.58,
                       delay_step=0.035, life=0.48, power=2.3, rim_power=0.7, fade_start=0.54),
                # Dust plumes bursting up along the crack
                L_mv(crossed=True, blend="apb", ramp=RG, color="#8E7E6A", ground=True, n=3, strip_len=1.65, size=0.46,
                     scale_grade=[0.85, 1.20], start_scale=0.55, end_scale=1.06, height=1.35, lift=0.38, rise=0.42,
                     delay_step=0.04, life=0.48, power=0.95, alpha=0.72, fade_start=0.50),
                L_embers(n=10, speed=1.8, up=1.4, gravity=-4.2, drag=1.5, stretch=1.8, life=0.48, size=0.14, spread=0.85, color="core", hdr=2.6),
                # G3-G5 Evo3
                L_mesh("spike", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#7A6046", ground=True, n=8, strip_len=2.45, tilt_deg=18.0,
                       size=0.32, start_scale=0.20, end_scale=1.12, height=1.85, delay_step=0.025, life=0.52,
                       power=1.18, alpha=0.96, fade_start=0.54),
                L_mv(min_grade=4, crossed=True, blend="apb", ramp=RG, color="#9A8A76", ground=True, n=5, strip_len=2.35,
                     size=0.52, start_scale=0.58, end_scale=1.12, height=1.5, lift=0.42, rise=0.52, delay_step=0.028,
                     life=0.52, power=0.98, alpha=0.72, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#E4D2B2", ground=True, delay=0.12, size=1.15, start_scale=0.30, end_scale=1.0,
                       life=0.36, power=2.6, fade_start=0.48),
                L_embers(min_grade=5, n=20, speed=2.4, up=1.85, gravity=-4.0, drag=1.3, stretch=2.1, life=0.54, size=0.17, spread=0.95, color="hot", hdr=3.0),
            ],
            "crit": std_crit("#2A1E14", R, "world"),
        },
        "concussion": {
            "element": "physical",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Quake_FrontAttack_Explosion (PS)"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#443426", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.28, end_scale=1.0, life=0.48, power=0.98, alpha=0.86, fade_start=0.52),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RG, blend="apb", color="#9C8870", ground=True, depth_fade=0.18, size=0.98,
                       start_scale=0.28, end_scale=1.0, height=1.22, life=0.48, power=1.05, alpha=0.80, spin=1.4, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask06", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#EAD4AE", ground=True, size=1.0, start_scale=0.24, end_scale=1.0, life=0.44,
                       power=2.6, spin=-1.8, fade_start=0.48),
                # 8x bouncing 3D pebbles inside R!
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#544230", n=8, arc_r=0.80, arc_h=0.54, radius=True, size=0.24,
                       start_scale=1.05, end_scale=0.52, life=0.46, power=1.18, alpha=0.95, spin=9.0, fade_start=0.56),
                L_embers(n=12, speed=1.8, up=0.9, gravity=-4.2, drag=1.6, stretch=1.8, life=0.48, size=0.15, spread=0.95, color="core", hdr=2.6),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RG, blend="apb", color="#685848", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.35, end_height=1.7, life=0.52, power=1.05, alpha=0.82, spin=-2.0, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp=R, blend="apb", color="#584634",
                       ground=True, lift=0.20, size=0.56, start_scale=0.36, end_scale=0.96, life=0.42, power=1.0, alpha=0.78, fade_start=0.50),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#644E38", n=12, arc_r=0.86, arc_h=0.72, radius=True, size=0.28,
                       start_scale=1.1, end_scale=0.55, life=0.50, power=1.20, alpha=0.96, spin=11.0, fade_start=0.56),
                L_embers(min_grade=5, n=22, speed=2.3, up=1.2, gravity=-4.0, drag=1.4, stretch=2.1, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.1),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.032),
            ],
            "crit": std_crit("#443426", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
    }


# =====================================================================
# 7. LIGHT (warm bronze-amber APB + brilliant white-gold beams/prisms/pillars)
# =====================================================================
def build_light() -> Dict[str, Any]:
    R = "light"
    return {
        "light_beam": {
            "element": "light",
            "mode": "world",
            "prefabs": ["Vanguard Beam", "Glyphon_Laser"],
            "layers": [
                # Straight golden beam shaft along strip_dir (paired warm bronze apb + blinding white-gold core)
                L_mesh("gk:FakeTrail_02", accent=True, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#7A4C0A", orient_dir=True, crossed=True, tilt_deg=90.0,
                       size=0.38, scale_z=2.7, scale_grade=[0.86, 1.24], start_scale=0.92, end_scale=1.04,
                       height=1.6, lift=0.48, life=0.34, power=1.1, alpha=0.82, fade_start=0.52),
                L_mesh("gk:FakeTrail_02", accent=True, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp="crit", color="#FFF4C8", orient_dir=True, crossed=True, tilt_deg=90.0,
                       size=0.32, scale_z=2.7, scale_grade=[0.86, 1.24], start_scale=0.92, end_scale=1.06,
                       height=1.6, lift=0.48, life=0.34, power=3.7, edge_glow=0.95, fade_start=0.52),
                # Endpoint impact orb & muzzle funnel
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFE890", size=0.52, scale_grade=[0.85, 1.26], start_scale=0.45, end_scale=1.04,
                       lift=0.48, life=0.32, power=3.4, rim_power=0.75, spin=4.2, fade_start=0.48),
                L_mesh("gk:VFXCurveSpecial_01", accent=True, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFD858", ground=True, size=0.58, scale_grade=[0.85, 1.25], start_scale=0.42, end_scale=1.0,
                       height=1.2, life=0.30, power=2.9, spin=5.0, fade_start=0.46),
                L_embers(accent=True, n=10, speed=1.9, up=1.0, gravity=-1.2, drag=1.8, stretch=2.2, life=0.44, size=0.14, spread=0.9, color="hot", hdr=3.0),
                # G3-G5 Evo3 Vanguard full laser stack
                L_mesh("gk:VFXRing_01", accent=True, min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FFE068", orient_dir=True, tilt_deg=90.0, size=0.56, scale_z=2.2,
                       start_scale=0.80, end_scale=1.08, height=1.2, lift=0.48, life=0.38, power=3.2, spin=6.0, fade_start=0.52),
                L_mesh("gk:VFXCurveSpecial_02", accent=True, min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp="crit", color="#FFF4C8", orient_dir=True, n=2, strip_len=1.8, tilt_deg=90.0, size=0.48,
                       start_scale=0.75, end_scale=1.1, life=0.38, power=3.4, spin=-7.0, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", accent=True, min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFE688", ground=True, size=1.15, start_scale=0.28, end_scale=1.0, life=0.34,
                       power=3.1, fade_start=0.48),
                L_embers(accent=True, min_grade=5, n=18, speed=2.4, up=1.35, gravity=-1.0, drag=1.6, stretch=2.5, life=0.50, size=0.17, spread=1.0, color="hot", hdr=3.4),
                L_distort(accent=True, min_grade=5, size=1.1, life=0.36, strength=0.028),
            ],
            "crit": std_crit("#7A4C0A", R, "world"),
        },
        "dazzle": {
            "element": "light",
            "mode": "target",
            "prefabs": ["Prism_Get_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#7A4C08", ground=True, size=0.72, scale_grade=[0.85, 1.24],
                       start_scale=0.45, end_scale=0.98, height=0.62, life=0.34, power=1.05, alpha=0.80, fade_start=0.48),
                # 3D faceted starburst needles (NO flat 2D star card!)
                L_mesh("gk:VFXCurveCenter02", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FFF0A8", n=6, tilt_deg=56.0, size=0.68, scale_grade=[0.85, 1.25],
                       start_scale=0.38, end_scale=1.04, height=0.72, end_height=0.95, lift=0.35, life=0.36,
                       power=3.3, spin=4.5, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="crit", color="#FFF8D8", size=0.48, scale_grade=[0.84, 1.26], start_scale=0.46, end_scale=1.0,
                       lift=0.35, life=0.32, power=3.6, rim_power=0.85, spin=-4.0, fade_start=0.48),
                L_embers(n=12, speed=1.8, up=1.0, gravity=-0.8, drag=1.9, stretch=2.1, life=0.46, size=0.14, spread=1.0, color="hot", hdr=3.1),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFD858", ground=True, lift=0.35, size=0.88, start_scale=0.36, end_scale=1.02,
                       height=1.25, life=0.40, power=3.1, spin=-5.0, fade_start=0.52),
                L_mesh("crystal", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="crit", color="#FFF8D4", n=8, tilt_deg=64.0, size=0.62, start_scale=0.45, end_scale=1.1,
                       height=2.2, lift=0.38, life=0.38, power=3.5, spin=-5.5, fade_start=0.50),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFE888", ground=True, size=0.92, start_scale=0.30, end_scale=1.0,
                       height=1.1, life=0.38, power=3.2, fade_start=0.48),
                L_embers(min_grade=5, n=20, speed=2.3, up=1.35, gravity=-0.6, drag=1.7, stretch=2.4, life=0.52, size=0.17, spread=1.0, color="hot", hdr=3.4),
            ],
        },
        "pierce": {
            "element": "light",
            "mode": "world",
            "prefabs": ["Chaos Phase Laser EndPoint"],
            "layers": [
                # Continuous piercing beam lance through multiple targets
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#7A4C0A", orient_dir=True, crossed=True, tilt_deg=90.0,
                       size=0.34, scale_z=3.0, scale_grade=[0.86, 1.24], start_scale=0.94, end_scale=1.04,
                       height=1.6, lift=0.48, life=0.34, power=1.1, alpha=0.82, fade_start=0.52),
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp="crit", color="#FFF8D8", orient_dir=True, crossed=True, tilt_deg=90.0,
                       size=0.28, scale_z=3.0, scale_grade=[0.86, 1.24], start_scale=0.94, end_scale=1.06,
                       height=1.6, lift=0.48, life=0.34, power=3.8, edge_glow=0.95, fade_start=0.52),
                # 3x staggered 3D puncture flares along the pierce path!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFE888", n=3, strip_len=2.05, size=0.34, scale_grade=[0.86, 1.24],
                       start_scale=0.42, end_scale=1.05, lift=0.48, delay_step=0.04, life=0.30, power=3.4, spin=4.5, fade_start=0.48),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFD654", orient_dir=True, n=3, strip_len=2.05, tilt_deg=90.0, size=0.46,
                       scale_grade=[0.86, 1.24], start_scale=0.32, end_scale=1.02, lift=0.48, delay_step=0.04,
                       life=0.30, power=3.1, fade_start=0.46),
                L_embers(n=11, speed=2.3, up=0.85, gravity=-1.0, drag=1.7, stretch=2.4, life=0.42, size=0.14, spread=0.85, color="hot", hdr=3.1),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="crit", color="#FFF6D0", orient_dir=True, n=5, strip_len=2.75, tilt_deg=90.0, size=0.54,
                       start_scale=0.30, end_scale=1.08, lift=0.48, delay_step=0.03, life=0.36, power=3.5, fade_start=0.48),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFE47C", ground=True, delay=0.10, size=1.18, start_scale=0.28, end_scale=1.0,
                       life=0.34, power=3.2, fade_start=0.48),
                L_embers(min_grade=5, n=20, speed=2.9, up=1.15, gravity=-0.9, drag=1.5, stretch=2.6, life=0.48, size=0.17, spread=0.95, color="hot", hdr=3.4),
                L_distort(min_grade=5, size=1.1, life=0.36, strength=0.028),
            ],
            "crit": std_crit("#7A4C0A", R, "world"),
        },
        "prism": {
            "element": "light",
            "mode": "world",
            "prefabs": ["Prism_Projectile_Parent_LVL1", "Prism_Projectile_Parent_LVL5"],
            "layers": [
                # Floating rotating 3D faceted crystal prism core
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#8A580E", lift=0.68, size=0.88, scale_grade=[0.88, 1.28],
                       start_scale=0.62, end_scale=1.05, height=1.55, life=0.44, power=1.18, alpha=0.90, spin=5.5, fade_start=0.56),
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="crit", color="#FFF8DC", lift=0.68, size=0.82, scale_grade=[0.88, 1.28],
                       start_scale=0.62, end_scale=1.05, height=1.58, life=0.44, power=3.6, rim_power=0.85, spin=5.5, fade_start=0.56),
                # 3x fanned spectral sub-beams (gold + cyan-prism + magenta-prism!)
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FFE470", orient_dir=True, crossed=True, fan_deg=70.0, n=3, tilt_deg=84.0,
                       size=0.28, scale_z=1.95, scale_grade=[0.86, 1.22], start_scale=0.88, end_scale=1.08,
                       height=1.55, lift=0.62, life=0.38, power=3.2, fade_start=0.52),
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/NoiseCell02",
                       ramp="gk:RampsVFX/Ramp12", color="#7CEEFF", orient_dir=True, crossed=True, fan_deg=54.0, n=2, tilt_deg=84.0,
                       size=0.24, scale_z=1.85, scale_grade=[0.86, 1.22], start_scale=0.88, end_scale=1.06,
                       height=1.5, lift=0.62, life=0.36, power=3.0, fade_start=0.50),
                L_embers(n=12, speed=2.0, up=0.9, gravity=-0.8, drag=1.8, stretch=2.1, life=0.46, size=0.14, spread=0.95, color="hot", hdr=3.0),
                # G3-G5 Evo3 LVL5 prismatic refraction fan
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="gk:Ramps/Ramp17", color="#FFB4EC", lift=0.68, size=0.58, start_scale=0.52, end_scale=1.06,
                       life=0.44, power=3.1, rim_power=0.85, spin=-5.0, fade_start=0.54),
                L_mesh("gk:FakeTrail_02", min_grade=4, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp="gk:Ramps/Ramp17", color="#FF9CE8", orient_dir=True, crossed=True, fan_deg=106.0, n=5,
                       tilt_deg=84.0, size=0.30, scale_z=2.35, start_scale=0.88, end_scale=1.12, height=1.65,
                       lift=0.62, delay_step=0.014, life=0.40, power=3.4, fade_start=0.52),
                L_mesh("crystal", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="gk:RampsVFX/Ramp12", color="#B8F6FF", n=5, ring_r=1.55, delay=0.10, size=0.56,
                       start_scale=0.45, end_scale=1.05, height=1.4, lift=0.45, life=0.32, power=3.2, spin=7.0, fade_start=0.48),
                L_embers(min_grade=5, n=22, speed=2.6, up=1.2, gravity=-0.7, drag=1.6, stretch=2.4, life=0.52, size=0.17, spread=1.0, color="hot", hdr=3.4),
            ],
            "crit": std_crit("#7A4C0A", R, "world"),
        },
        "illuminate": {
            "element": "light",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["VFX - Tarra_ShiningHail_Hit"],
            "layers": [
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#784A0A", ground=True, ground_offset=0.025, size=0.96,
                       start_scale=0.35, end_scale=0.98, life=0.52, power=1.0, alpha=0.72, fade_start=0.54),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFE066", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.18, life=0.50, power=2.9, spin=1.6, fade_start=0.54),
                # Tall descending pillar of golden light from above (enemy readable inside!)
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#8A5810", ground=True, depth_fade=0.20, fall_h=1.35, size=0.48,
                       start_scale=0.85, end_scale=1.0, height=2.2, end_height=2.6, life=0.52, power=1.05, alpha=0.60,
                       spin=2.0, fade_start=0.56),
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="crit", color="#FFF4C4", ground=True, depth_fade=0.20, fall_h=1.35, size=0.46,
                       start_scale=0.85, end_scale=1.02, height=2.3, end_height=2.7, life=0.52, power=2.8, alpha=0.78,
                       spin=-2.4, rim_power=0.7, fade_start=0.56),
                L_embers(n=12, speed=1.1, up=1.65, gravity=0.2, drag=1.4, stretch=1.9, life=0.52, size=0.15, spread=0.68, color="hot", hdr=2.9),
                # G3-G5 Evo3 cathedral pillar of light
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FFE888", ground=True, depth_fade=0.24, size=0.78, start_scale=0.65, end_scale=1.0,
                       height=2.6, end_height=3.2, life=0.56, power=2.8, alpha=0.76, spin=-2.8, rim_power=0.72, fade_start=0.56),
                L_mesh("gk:VFXCurveCenter02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="crit", color="#FFF6CC", ground=True, n=6, ring_r=0.68, size=0.28, start_scale=0.45, end_scale=1.05,
                       height=1.65, end_height=2.0, life=0.50, power=3.1, spin=3.2, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#FFF0A8", ground=True, delay=0.08, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.44, power=3.1, spin=2.2, fade_start=0.50),
                L_embers(min_grade=5, n=22, speed=1.5, up=2.2, gravity=0.25, drag=1.2, stretch=2.2, life=0.58, size=0.18, spread=0.78, color="hot", hdr=3.3),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.030),
            ],
            "crit": std_crit("#784A0A", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
    }


# =====================================================================
# 8. BLOOD (deep claret-ink APB + vivid crimson — bright crimson splats belong HERE!)
# =====================================================================
def build_blood() -> Dict[str, Any]:
    R = "gk:Ramps/Ramp19"
    return {
        "bleed": {
            "element": "blood",
            "mode": "target",
            "prefabs": ["VFX - VoidModel_Claws_Hit"],
            "layers": [
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#480814", ground=True, depth_fade=0.14, size=0.58, scale_grade=[0.85, 1.24],
                       start_scale=0.80, end_scale=1.02, height=0.95, life=0.50, power=1.0, alpha=0.68, spin=2.2, fade_start=0.56),
                # 5x falling stylized crimson 3D droplets!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#520816", n=5, ring_r=0.34, fall_h=0.80, size=0.15,
                       scale_grade=[0.86, 1.24], start_scale=1.05, end_scale=0.55, delay_step=0.04, life=0.46,
                       power=1.15, alpha=0.92, fade_start=0.56),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF3B52", n=5, ring_r=0.34, fall_h=0.80, size=0.13, scale_grade=[0.86, 1.24],
                       start_scale=1.02, end_scale=0.50, delay_step=0.04, life=0.46, power=3.0, rim_power=0.65, fade_start=0.56),
                L_embers(n=8, speed=0.55, up=0.25, gravity=-4.2, drag=1.4, stretch=1.8, life=0.46, size=0.13, spread=0.58, color="core", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXOptiCircle_05", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#7A0C1E", ground=True, ground_offset=0.026, size=0.76,
                       start_scale=0.48, end_scale=0.98, life=0.52, power=1.05, alpha=0.80, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF4C64", n=8, ring_r=0.46, fall_h=1.10, size=0.16,
                       start_scale=1.08, end_scale=0.55, delay_step=0.028, life=0.50, power=3.2, fade_start=0.56),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#E8243E", ground=True, size=0.72, start_scale=0.72, end_scale=1.04, height=1.35,
                       life=0.52, power=2.6, spin=3.4, fade_start=0.54),
                L_embers(min_grade=5, n=16, speed=0.85, up=0.4, gravity=-4.4, drag=1.2, stretch=2.1, life=0.52, size=0.16, spread=0.72, color="hot", hdr=3.1),
            ],
        },
        "intensity": {
            "element": "blood",
            "mode": "target",
            "prefabs": ["Child_Of_Palium_Death_PS"],
            "layers": [
                # Double-beat pulsing crimson heartbeat rings!
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#4A0816", ground=True, size=0.86, scale_grade=[0.85, 1.24],
                       start_scale=0.35, end_scale=1.04, life=0.24, power=1.1, alpha=0.86, fade_start=0.50),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="blood", color="#FF304A", ground=True, size=0.84, scale_grade=[0.85, 1.24],
                       start_scale=0.35, end_scale=1.04, height=1.15, life=0.24, power=3.2, spin=2.2, fade_start=0.50),
                # Beat 2 (0.16s later — unmistakable heartbeat double-throb!)
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp="blood", color="#FF4862", ground=True, delay=0.15, size=0.92, scale_grade=[0.86, 1.24],
                       start_scale=0.32, end_scale=1.08, height=1.35, life=0.28, power=3.4, spin=-3.0, fade_start=0.52),
                L_embers(n=9, speed=1.45, up=0.85, gravity=-2.2, drag=1.8, stretch=1.9, life=0.44, size=0.14, spread=0.9, color="core", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#580A1A", ground=True, depth_fade=0.20, size=0.96, start_scale=0.40, end_scale=1.06,
                       height=1.55, life=0.46, power=1.12, alpha=0.80, spin=2.8, fade_start=0.54),
                L_mesh("gk:VFXSphere_04add3", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF546C", ground=True, delay=0.16, size=0.90, start_scale=0.38, end_scale=1.06,
                       height=1.45, life=0.34, power=3.3, rim_power=0.75, fade_start=0.52),
                L_mesh("gk:VFXCurveCenter02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="blood", color="#FF3B54", ground=True, n=4, ring_r=0.38, delay=0.15, size=0.50,
                       start_scale=0.55, end_scale=1.08, height=1.15, life=0.34, power=3.2, spin=3.8, fade_start=0.50),
                L_embers(min_grade=5, n=18, speed=2.0, up=1.2, gravity=-2.0, drag=1.6, stretch=2.2, life=0.50, size=0.17, spread=0.96, color="hot", hdr=3.3),
                L_distort(min_grade=5, size=0.98, life=0.36, strength=0.028),
            ],
        },
        "open_wound": {
            "element": "blood",
            "mode": "target",
            "prefabs": ["VFX - VoidModel_Claws_Hit"],
            "layers": [
                # VoidModel Claws signature: sharp black-wine APB slash backing + blazing crimson rend (dissolves fast in mid-air!)
                L_mesh("gk:VFXMesh_04", accent=True, mask="mask_slash_arc", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#26040C", n=2, tilt_deg=56.0, size=0.72, scale_grade=[0.86, 1.24],
                       start_scale=0.65, end_scale=1.06, height=1.2, lift=0.35, delay_step=0.03, life=0.24,
                       power=1.05, alpha=0.92, spin=5.5, dissolve_exp=1.35, fade_start=0.40),
                L_mesh("gk:VFXMesh_04", accent=True, mask="mask_slash_arc", noise="gk:Noises/HPNoiseStrings03",
                       ramp="blood", color="#FF344E", n=2, tilt_deg=56.0, size=0.70, scale_grade=[0.86, 1.24],
                       start_scale=0.65, end_scale=1.08, height=1.22, lift=0.35, delay_step=0.03, life=0.24,
                       power=3.5, spin=5.5, edge_glow=0.95, dissolve_exp=1.35, fade_start=0.40),
                L_mesh("gk:FakeTrail_02", accent=True, mask="mask_slash_arc", noise="gk:Noises/NoiseCell02",
                       ramp="blood", color="#FF687A", crossed=True, tilt_deg=38.0, size=0.58, scale_grade=[0.85, 1.24],
                       start_scale=0.68, end_scale=1.08, height=1.55, lift=0.42, life=0.26, power=3.3, dissolve_exp=1.4, fade_start=0.42),
                L_embers(accent=True, n=10, speed=2.1, up=0.95, gravity=-3.4, drag=1.6, stretch=2.2, life=0.40, size=0.14, spread=0.92, color="core", hdr=3.0),
                # G3-G5 Evo3 triple-claw crimson rend
                L_mesh("gk:VFXMesh_04", accent=True, min_grade=3, mask="mask_slash_arc", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#2A040E", n=3, tilt_deg=52.0, size=0.86, start_scale=0.68, end_scale=1.10,
                       height=1.35, lift=0.38, delay=0.04, delay_step=0.025, life=0.26, power=1.08, alpha=0.92, spin=-6.0, dissolve_exp=1.35, fade_start=0.40),
                L_mesh("gk:VFXMesh_04", accent=True, min_grade=3, mask="mask_slash_arc", noise="gk:Noises/HPNoiseStrings03",
                       ramp="blood", color="#FF4862", n=3, tilt_deg=52.0, size=0.84, start_scale=0.68, end_scale=1.12,
                       height=1.38, lift=0.38, delay=0.04, delay_step=0.025, life=0.26, power=3.6, spin=-6.0, dissolve_exp=1.35, fade_start=0.40),
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF5C72", size=0.56, start_scale=0.45, end_scale=1.02, lift=0.38, life=0.26,
                       power=3.4, rim_power=0.7, fade_start=0.44),
                L_embers(accent=True, min_grade=5, n=18, speed=2.7, up=1.3, gravity=-3.2, drag=1.4, stretch=2.5, life=0.46, size=0.17, spread=1.0, color="hot", hdr=3.4),
            ],
            "crit": std_crit("#2A040E", R, "target"),
        },
        "rupture": {
            "element": "blood",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Child_Of_Palium_Death_PS"],
            "layers": [
                # Stylized crimson splatter decal (belongs to Blood!)
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#680A1C", ground=True, ground_offset=0.025, size=0.94,
                       start_scale=0.34, end_scale=0.98, life=0.50, power=1.08, alpha=0.84, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp="blood", color="#FF304C",
                       ground=True, lift=0.25, size=0.52, start_scale=0.38, end_scale=0.98, life=0.38,
                       power=3.3, spin=3.0, rim_power=0.7, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp="blood", color="#FF3C56", ground=True, size=0.98, start_scale=0.26, end_scale=1.0,
                       life=0.46, power=3.1, spin=2.0, fade_start=0.50),
                # 8x arcing crimson droplets
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#580818", n=8, arc_r=0.82, arc_h=0.60, radius=True, size=0.12,
                       start_scale=1.05, end_scale=0.45, life=0.44, power=1.15, alpha=0.92, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF4862", n=8, arc_r=0.82, arc_h=0.60, radius=True, size=0.10,
                       start_scale=1.05, end_scale=0.42, life=0.44, power=3.2, fade_start=0.54),
                L_embers(n=14, speed=2.0, up=1.1, gravity=-4.0, drag=1.5, stretch=2.1, life=0.48, size=0.15, spread=0.98, color="core", hdr=3.0),
                # G3-G5 Evo3 Child_Of_Palium dual waves + crimson wall
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="blood", color="#FF445E", ground=True, depth_fade=0.20, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.35, life=0.50, power=3.2, spin=-2.2, fade_start=0.52),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#580818", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.45, end_height=1.8, life=0.52, power=1.12, alpha=0.84, spin=2.4, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="blood", color="#FF687E", ground=True, delay=0.08, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.44, power=3.3, spin=-2.6, fade_start=0.50),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF526A", n=12, arc_r=0.88, arc_h=0.82, radius=True, size=0.12,
                       start_scale=1.1, end_scale=0.45, life=0.48, power=3.3, fade_start=0.54),
                L_embers(min_grade=5, n=24, speed=2.6, up=1.5, gravity=-3.8, drag=1.3, stretch=2.4, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.4),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.032),
            ],
            "crit": std_crit("#480814", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "arterial_link": {
            "element": "blood",
            "mode": "world",
            "prefabs": ["Swerve_Flux_Lightning_Line"],
            "layers": [
                # Crimson tether cord linking enemies along strip_dir + travelling pulse orbs!
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#440612", orient_dir=True, crossed=True, tilt_deg=90.0,
                       size=0.30, scale_z=2.5, scale_grade=[0.86, 1.24], start_scale=0.92, end_scale=1.04,
                       height=1.5, lift=0.46, life=0.46, power=1.12, alpha=0.88, uv_distort=0.08, fade_start=0.56),
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp="blood", color="#FF3854", orient_dir=True, crossed=True, tilt_deg=90.0,
                       size=0.26, scale_z=2.5, scale_grade=[0.86, 1.24], start_scale=0.92, end_scale=1.06,
                       height=1.5, lift=0.46, life=0.46, power=3.3, uv_distort=0.08, edge_glow=0.9, fade_start=0.56),
                # 2x crimson pulse nodes travelling along the tether!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF687E", orient_dir=True, n=2, travel_len=2.1, size=0.28,
                       scale_grade=[0.86, 1.24], start_scale=0.95, end_scale=1.05, lift=0.46, delay_step=0.11,
                       life=0.36, power=3.5, spin=5.5, fade_start=0.56),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="blood", color="#E8243E", ground=True, n=2, strip_len=2.05, size=0.44,
                       scale_grade=[0.86, 1.22], start_scale=0.62, end_scale=1.0, height=0.85, life=0.44, power=2.8, fade_start=0.52),
                L_embers(n=10, speed=1.5, up=0.75, gravity=-2.2, drag=1.8, stretch=2.0, life=0.44, size=0.13, spread=0.82, color="core", hdr=2.9),
                # G3-G5 Evo3 braided twin crimson tethers + 4 rapid pulse orbs
                L_mesh("gk:FakeTrail_02", min_grade=3, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp="blood", color="#FF4E68", orient_dir=True, crossed=True, n=2, fan_deg=12.0, tilt_deg=90.0,
                       size=0.30, scale_z=2.9, start_scale=0.92, end_scale=1.08, height=1.6, lift=0.48, life=0.50,
                       power=3.5, uv_distort=0.10, fade_start=0.56),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="blood", color="#FF8496", orient_dir=True, n=4, travel_len=2.6, size=0.32,
                       start_scale=0.95, end_scale=1.1, lift=0.48, delay_step=0.06, life=0.40, power=3.6, spin=7.0, fade_start=0.56),
                L_mesh("gk:VFXSphere_04add3", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF3B56", ground=True, n=2, strip_len=2.5, size=0.54, start_scale=0.55, end_scale=1.05,
                       height=1.2, life=0.48, power=3.1, fade_start=0.52),
                L_embers(min_grade=5, n=18, speed=2.1, up=1.1, gravity=-2.0, drag=1.6, stretch=2.3, life=0.50, size=0.16, spread=0.92, color="hot", hdr=3.3),
            ],
            "crit": std_crit("#440612", R, "world"),
        },
    }


# =====================================================================
# 9. METEOR (cosmic burning rock: telegraph -> sky plunge -> crater & shockwave!)
# =====================================================================
def build_meteor() -> Dict[str, Any]:
    R = "gk:Ramps/Ramp17"
    RF = "gk:Ramps/Ramp14"
    return {
        "meteor_strike": {
            "element": "impact",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["WardEffect - Meteorium", "Pandora Lightning Conductor Big Projectile"],
            "layers": [
                # Landing telegraph ring first!
                L_mesh("gk:VFXOptiCircle_02", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF66B8", ground=True, ground_offset=0.028, size=0.96, start_scale=0.85, end_scale=1.0,
                       life=0.24, power=2.8, fade_start=0.52),
                # Falling 3D meteor rock + blazing comet shell plunging diagonally from sky!
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="lava", blend="apb", color="#3A2218", orient_dir=True, fall_h=3.2, fall_offset=1.35,
                       ease="in", size=0.78, start_scale=0.95, end_scale=1.15, life=0.19, power=1.1, alpha=0.96, spin=6.0, fade_start=0.78),
                L_mesh("gk:VFXMesh_Meteor_01v2", mask="gk:Masks/VertMask_12", noise="gk:Noises/NoiseCell02",
                       ramp=RF, color="#FF7824", orient_dir=True, tilt_deg=56.0, fall_h=3.2, fall_offset=1.35,
                       ease="in", size=0.38, start_scale=0.92, end_scale=1.12, life=0.19, power=3.6, spin=5.0, fade_start=0.78),
                # Impact crater scorch + fiery impact dome + shockwave (0.16s)
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#22120E", ground=True, ground_offset=0.025, delay=0.16,
                       size=0.92, start_scale=0.45, end_scale=0.98, life=0.42, power=0.68, alpha=0.76, ramp_offset=-0.58, fade_start=0.50),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.25, ramp=R, color="#FF6A38",
                       ground=True, lift=0.26, delay=0.16, size=0.56, start_scale=0.38, end_scale=1.0, life=0.36,
                       power=3.4, spin=2.8, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF68A8", ground=True, delay=0.16, size=0.98, start_scale=0.26, end_scale=1.0,
                       life=0.40, power=3.2, spin=2.2, fade_start=0.48),
                L_embers(n=14, speed=2.2, up=1.35, gravity=-3.6, drag=1.5, stretch=2.1, life=0.50, size=0.15, spread=0.98, color="core", hdr=3.0),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#561438", ground=True, depth_fade=0.22, delay=0.16, size=0.96,
                       start_scale=0.28, end_scale=1.0, height=1.45, end_height=1.85, life=0.46, power=1.12, alpha=0.84, spin=-2.4, fade_start=0.52),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RF, color="#FF8628", ground=True, depth_fade=0.22, delay=0.16, size=0.96,
                       start_scale=0.26, end_scale=1.0, height=1.48, end_height=1.90, life=0.46, power=3.2, spin=-2.8, fade_start=0.52),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RF, blend="apb", color="#4A2418", n=6, arc_r=0.85, arc_h=0.72, radius=True, delay=0.16,
                       size=0.26, start_scale=1.1, end_scale=0.48, life=0.44, power=1.15, alpha=0.95, spin=9.5, fade_start=0.54),
                L_mv(min_grade=4, crossed=True, ramp=RF, color="#FF8A28", ground=True, n=4, ring_r=0.55, delay=0.17,
                     size=0.26, start_scale=0.60, end_scale=1.1, height=1.75, lift=0.48, rise=0.52, life=0.42, power=2.8, fade_start=0.48),
                L_embers(min_grade=5, n=24, speed=2.8, up=1.75, gravity=-3.4, drag=1.3, stretch=2.4, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.4),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.44, strength=0.036),
            ],
            "crit": std_crit("#4A1232", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "meteor_area": {
            "element": "impact",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Cannonade_Explosion_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="lava", blend="apb", color="#3A2226", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.28, end_scale=1.0, life=0.48, power=1.0, alpha=0.86, fade_start=0.52),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF5E9C", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.32, life=0.48, power=3.1, spin=1.6, uv_distort=0.08, fade_start=0.52),
                L_mv(crossed=True, blend="apb", ramp="lava", color="#4A2E2E", ground=True, n=4, ring_r=0.58, size=0.26,
                     start_scale=0.62, end_scale=1.1, height=1.55, lift=0.42, rise=0.45, life=0.48, power=0.98, alpha=0.76, fade_start=0.50),
                L_embers(n=12, speed=1.9, up=0.95, gravity=-2.8, drag=1.6, stretch=2.0, life=0.48, size=0.15, spread=0.96, color="core", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FF7C58", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.45, end_height=1.85, life=0.52, power=3.2, spin=-2.4, uv_distort=0.09, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.26, ramp=RF, color="#FF7E28",
                       ground=True, lift=0.30, size=0.62, start_scale=0.38, end_scale=1.0, life=0.44, power=3.2, spin=2.8, fade_start=0.52),
                L_mv(min_grade=4, crossed=True, ramp=R, color="#FF7888", ground=True, n=6, ring_r=0.76, size=0.24,
                     start_scale=0.58, end_scale=1.12, height=1.8, lift=0.48, rise=0.55, delay_step=0.015, life=0.48,
                     power=2.9, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#FF96C4", ground=True, delay=0.08, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.44, power=3.2, spin=2.4, fade_start=0.50),
                L_embers(min_grade=5, n=24, speed=2.5, up=1.3, gravity=-2.6, drag=1.4, stretch=2.3, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.3),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.034),
            ],
            "crit": std_crit("#3A2226", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "meteor_fragments": {
            "element": "impact",
            "mode": "world",
            "prefabs": ["Earthshatter_SecondHit_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#321818", ground=True, size=0.60, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.95, height=0.54, life=0.28, power=0.90, alpha=0.82, fade_start=0.46),
                # 7x burning meteor rock bits spraying out
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#481830", n=7, arc_r=1.68, arc_h=1.12, size=0.52,
                       scale_grade=[0.88, 1.22], start_scale=1.08, end_scale=0.45, delay_step=0.012, life=0.40,
                       power=1.15, alpha=0.96, spin=9.5, fade_start=0.54),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RF, color="#FF7A28", n=7, arc_r=1.68, arc_h=1.12, size=0.46, scale_grade=[0.88, 1.22],
                       start_scale=1.06, end_scale=0.42, delay_step=0.012, life=0.40, power=3.2, rim_power=0.75, spin=9.5, fade_start=0.54),
                L_mv(crossed=True, ramp=R, color="#FF7496", ground=True, n=4, ring_r=1.42, size=0.42,
                     scale_grade=[0.85, 1.22], start_scale=0.52, end_scale=1.06, height=1.55, lift=0.44, rise=0.45,
                     delay=0.16, delay_step=0.018, life=0.30, power=2.8, fade_start=0.46),
                L_embers(n=14, speed=2.6, up=1.6, gravity=-4.2, drag=1.4, stretch=2.1, life=0.46, size=0.15, spread=0.98, color="core", hdr=3.0),
                # G3-G5 Evo3
                L_mesh("gk:VFXMesh_Meteor_01v2", min_grade=3, mask="gk:Masks/VertMask_12", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF68A4", n=10, arc_r=2.18, arc_h=1.42, tilt_deg=26.0, size=0.24,
                       start_scale=1.08, end_scale=0.38, delay=0.015, delay_step=0.012, life=0.40, power=3.4, spin=9.0, fade_start=0.54),
                L_mesh("gk:VFXOptiCircle_05", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#22120E", ground=True, ground_offset=0.025, n=6, ring_r=1.78,
                       size=0.46, start_scale=0.45, end_scale=0.94, delay=0.17, delay_step=0.015, life=0.32,
                       power=0.65, alpha=0.70, ramp_offset=-0.58, fade_start=0.46),
                L_mv(min_grade=4, crossed=True, ramp=RF, color="#FF8828", ground=True, n=6, ring_r=1.78, size=0.44,
                     start_scale=0.52, end_scale=1.08, height=1.65, lift=0.46, rise=0.52, delay=0.17, delay_step=0.015,
                     life=0.30, power=2.9, fade_start=0.44),
                L_embers(min_grade=5, n=22, speed=3.2, up=2.0, gravity=-4.0, drag=1.2, stretch=2.4, life=0.52, size=0.18, spread=1.0, color="hot", hdr=3.4),
            ],
            "crit": std_crit("#321818", R, "world"),
        },
        "aftershock": {
            "element": "impact",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Earthshatter_OriginalHit_PS"],
            "layers": [
                # Initial ground crack rumble -> delayed second seismic shock ring!
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#261418", ground=True, ground_offset=0.025, size=0.88,
                       start_scale=0.45, end_scale=0.96, life=0.38, power=0.78, alpha=0.80, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF54A4", ground=True, delay=0.10, size=0.98, start_scale=0.26, end_scale=1.0,
                       life=0.42, power=3.2, spin=2.2, fade_start=0.50),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FF78B8", ground=True, delay=0.10, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.25, life=0.42, power=3.0, spin=-2.0, fade_start=0.50),
                L_mesh("spike", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#541838", ground=True, n=6, ring_r=0.66, tilt_deg=20.0, delay=0.11,
                       size=0.22, start_scale=0.20, end_scale=1.05, height=1.55, life=0.40, power=1.15, alpha=0.92, fade_start=0.52),
                L_embers(n=10, speed=1.8, up=1.1, gravity=-3.8, drag=1.6, stretch=1.9, life=0.48, size=0.15, spread=0.95, color="core", hdr=2.9),
                # G3-G5 Evo3 double seismic aftershocks + erupting boulders
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#481434", ground=True, depth_fade=0.22, delay=0.10, size=0.96,
                       start_scale=0.28, end_scale=1.0, height=1.42, end_height=1.78, life=0.46, power=1.1, alpha=0.82, spin=2.4, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=RF, color="#FF8E34", ground=True, delay=0.18, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.38, power=3.3, spin=-2.6, fade_start=0.48),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#4E1C34", n=10, arc_r=0.85, arc_h=0.60, radius=True, delay=0.11,
                       size=0.26, start_scale=1.08, end_scale=0.50, life=0.44, power=1.15, alpha=0.95, spin=10.0, fade_start=0.54),
                L_mesh("spike", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF78B8", ground=True, n=8, ring_r=0.84, tilt_deg=24.0, delay=0.15,
                       size=0.26, start_scale=0.22, end_scale=1.10, height=1.65, life=0.42, power=3.1, fade_start=0.52),
                L_embers(min_grade=5, n=22, speed=2.4, up=1.45, gravity=-3.6, drag=1.4, stretch=2.2, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.3),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.44, strength=0.032),
            ],
            "crit": std_crit("#261418", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "meteor_shower": {
            "element": "impact",
            "mode": "world",
            "prefabs": ["ShiningHail_Projectile"],
            "layers": [
                # 4x staggered falling mini-meteors raining from the sky!
                L_mesh("gk:VFXMesh_Meteor_01v2", mask="gk:Masks/VertMask_12", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF68B0", orient_dir=True, n=4, ring_r=1.05, tilt_deg=56.0, fall_h=2.6,
                       fall_offset=1.0, ease="in", size=0.28, scale_grade=[0.88, 1.20], start_scale=0.92, end_scale=1.08,
                       delay_step=0.055, life=0.20, power=3.5, spin=6.0, fade_start=0.76),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="lava", blend="apb", color="#3A1E1A", orient_dir=True, n=4, ring_r=1.05, fall_h=2.6,
                       fall_offset=1.0, ease="in", size=0.52, scale_grade=[0.88, 1.20], start_scale=0.95, end_scale=1.05,
                       delay_step=0.055, life=0.20, power=1.1, alpha=0.95, spin=8.0, fade_start=0.76),
                # Staggered ground impacts (charcoal scorch + fiery impact spheres)
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#22120E", ground=True, ground_offset=0.025, n=4, ring_r=1.05,
                       size=0.48, scale_grade=[0.86, 1.20], start_scale=0.45, end_scale=0.96, delay=0.14, delay_step=0.055,
                       life=0.34, power=0.68, alpha=0.74, ramp_offset=-0.56, fade_start=0.48),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=RF, color="#FF7A28",
                       ground=True, lift=0.22, n=4, ring_r=1.05, size=0.38, scale_grade=[0.86, 1.20],
                       start_scale=0.42, end_scale=1.02, delay=0.14, delay_step=0.055, life=0.28, power=3.3, fade_start=0.46),
                L_embers(n=14, speed=2.4, up=1.45, gravity=-3.8, drag=1.4, stretch=2.1, life=0.50, size=0.15, spread=0.98, color="core", hdr=3.0),
                # G3-G5 Evo3: 8x staggered meteors + MV flame puffs + shock ring
                L_mesh("gk:VFXMesh_Meteor_01v2", min_grade=3, mask="gk:Masks/VertMask_12", noise="gk:Noises/NoiseCell02",
                       ramp=RF, color="#FF8628", orient_dir=True, n=8, ring_r=1.55, tilt_deg=56.0, fall_h=3.1,
                       fall_offset=1.25, ease="in", size=0.30, start_scale=0.94, end_scale=1.12, delay_step=0.036,
                       life=0.20, power=3.6, spin=7.0, fade_start=0.76),
                L_mv(min_grade=4, crossed=True, ramp=R, color="#FF74A8", ground=True, n=6, ring_r=1.50, size=0.44,
                     start_scale=0.52, end_scale=1.08, height=1.65, lift=0.46, rise=0.52, delay=0.15, delay_step=0.038,
                     life=0.32, power=2.9, fade_start=0.46),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FF78B8", ground=True, delay=0.16, size=1.65, start_scale=0.28, end_scale=1.0,
                       life=0.36, power=3.1, fade_start=0.48),
                L_embers(min_grade=5, n=24, speed=3.0, up=1.85, gravity=-3.6, drag=1.2, stretch=2.4, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.4),
                L_distort(min_grade=5, size=1.5, life=0.42, strength=0.030),
            ],
            "crit": std_crit("#321818", R, "world"),
        },
    }


# =====================================================================
# 10. VOLCANO (black obsidian crust + thick glowing magma + MV lava/ash smoke!)
# =====================================================================
def build_volcano() -> Dict[str, Any]:
    R = "gk:Ramps/Ramp24"
    RL = "lava"
    return {
        "lava_blob": {
            "element": "lava",
            "mode": "target",
            "prefabs": ["HailfireDisk_Projectile"],
            "layers": [
                # Lobbed crusted obsidian-magma globule plunging and splatting!
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp=R, blend="apb", color="#241410",
                       fall_h=1.15, fall_offset=0.48, ease="in", size=0.54, scale_grade=[0.86, 1.24],
                       start_scale=0.92, end_scale=1.08, life=0.22, power=0.92, alpha=0.94, spin=4.0, fade_start=0.62),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.22, ramp=RL, color="#FF7214",
                       fall_h=1.15, fall_offset=0.48, ease="in", size=0.50, scale_grade=[0.86, 1.24],
                       start_scale=0.88, end_scale=1.05, life=0.22, power=3.1, rim_power=0.65, spin=4.0, fade_start=0.62),
                # Dark obsidian basalt splat on landing (never bright red blood!)
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#221410", ground=True, delay=0.11, size=0.78, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.98, height=0.58, life=0.34, power=0.80, alpha=0.86, fade_start=0.48),
                L_mv(accent=True, crossed=True, ramp=RL, color="#FF7A1A", ground=True, delay=0.10, size=0.52,
                     scale_grade=[0.85, 1.26], start_scale=0.62, end_scale=1.08, height=1.65, lift=0.42, rise=0.52,
                     life=0.38, power=2.5, fade_start=0.48),
                L_embers(accent=True, n=10, speed=1.6, up=1.15, gravity=-3.4, drag=1.7, stretch=1.9, life=0.46, size=0.15, spread=0.9, color="core", hdr=2.8),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.20, ramp=RL, color="#FF861E",
                       n=5, arc_r=0.84, arc_h=0.56, delay=0.11, size=0.22, start_scale=1.05, end_scale=0.42,
                       life=0.38, power=3.2, spin=7.0, fade_start=0.52),
                L_mv(accent=True, min_grade=4, crossed=True, blend="apb", ramp=R, color="#2E2220", ground=True, delay=0.12,
                     size=0.66, start_scale=0.65, end_scale=1.16, height=1.85, lift=0.48, rise=0.72, life=0.44,
                     power=0.85, alpha=0.78, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", accent=True, min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=RL, color="#FF7A18", ground=True, delay=0.12, size=1.02, start_scale=0.28, end_scale=1.0,
                       life=0.34, power=3.0, fade_start=0.48),
                L_embers(accent=True, min_grade=5, n=18, speed=2.2, up=1.55, gravity=-3.2, drag=1.5, stretch=2.2, life=0.52, size=0.18, spread=0.98, color="hot", hdr=3.2),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.36, strength=0.030),
            ],
            "crit": std_crit("#241410", RL, "target"),
        },
        "splash": {
            "element": "lava",
            "mode": "world",
            "prefabs": ["VFX - HailfireDisk_Disk_Hit"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#221410", ground=True, size=0.60, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.95, height=0.54, life=0.28, power=0.80, alpha=0.84, fade_start=0.46),
                # 6x molten basalt-crusted lava droplets splashing radially
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=R, blend="apb", color="#281610",
                       n=6, arc_r=1.45, arc_h=0.86, size=0.24, scale_grade=[0.88, 1.20], start_scale=1.05, end_scale=0.40,
                       delay_step=0.012, life=0.38, power=0.90, alpha=0.94, spin=6.0, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=RL, color="#FF7814",
                       n=6, arc_r=1.45, arc_h=0.86, size=0.21, scale_grade=[0.88, 1.20], start_scale=1.04, end_scale=0.38,
                       delay_step=0.012, life=0.38, power=3.2, rim_power=0.7, spin=6.0, fade_start=0.54),
                # Dark basalt scorch + brief glowing magma puffs on landing
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp="fire", blend="apb", color="#20120C", ground=True, ground_offset=0.025, n=4, ring_r=1.30,
                       size=0.44, scale_grade=[0.85, 1.20], start_scale=0.45, end_scale=0.94, delay=0.16, delay_step=0.016,
                       life=0.32, power=0.65, alpha=0.74, ramp_offset=-0.60, fade_start=0.48),
                L_mv(crossed=True, ramp=RL, color="#FF841E", ground=True, n=4, ring_r=1.30, size=0.40,
                     scale_grade=[0.85, 1.20], start_scale=0.52, end_scale=1.06, height=1.50, lift=0.44, rise=0.42,
                     delay=0.16, delay_step=0.016, life=0.28, power=2.6, fade_start=0.44),
                L_embers(n=12, speed=2.4, up=1.5, gravity=-4.6, drag=1.4, stretch=2.0, life=0.46, size=0.15, spread=0.96, color="core", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.20, ramp=RL, color="#FF9224",
                       n=10, arc_r=1.95, arc_h=1.20, size=0.25, start_scale=1.08, end_scale=0.40, delay=0.014,
                       delay_step=0.012, life=0.40, power=3.3, spin=7.5, fade_start=0.54),
                L_mesh("gk:VFXMesh_06", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#26140E", ground=True, n=6, ring_r=1.70, delay=0.17, delay_step=0.015,
                       size=0.42, start_scale=0.45, end_scale=0.95, height=0.55, life=0.30, power=0.82, alpha=0.84, fade_start=0.46),
                L_mv(min_grade=4, crossed=True, blend="apb", ramp=R, color="#322422", ground=True, n=6, ring_r=1.70,
                     size=0.44, start_scale=0.52, end_scale=1.08, height=1.55, lift=0.44, rise=0.50, delay=0.17,
                     delay_step=0.015, life=0.32, power=0.88, alpha=0.76, fade_start=0.46),
                L_embers(min_grade=5, n=22, speed=3.0, up=1.9, gravity=-4.4, drag=1.2, stretch=2.3, life=0.52, size=0.18, spread=1.0, color="hot", hdr=3.3),
            ],
            "crit": std_crit("#221410", RL, "world"),
        },
        "wide_eruption": {
            "element": "lava",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Bastion_Appear_PS"],
            "layers": [
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#20120E", ground=True, ground_offset=0.025, size=0.96,
                       start_scale=0.35, end_scale=0.98, life=0.52, power=0.78, alpha=0.86, fade_start=0.54),
                # Towering volcanic magma column blasting straight up!
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#2E160E", ground=True, depth_fade=0.20, size=0.48,
                       start_scale=0.48, end_scale=0.94, height=1.65, end_height=2.55, life=0.50, power=0.95, alpha=0.88, spin=2.4, fade_start=0.52),
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RL, color="#FF7214", ground=True, depth_fade=0.20, size=0.46, start_scale=0.48, end_scale=0.96,
                       height=1.70, end_height=2.65, life=0.50, power=3.2, spin=3.0, uv_distort=0.10, fade_start=0.52),
                L_mv(crossed=True, ramp=RL, color="#FF8A24", ground=True, n=3, ring_r=0.38, size=0.30,
                     start_scale=0.62, end_scale=1.12, height=2.1, end_height=2.5, lift=0.55, rise=0.88,
                     life=0.48, power=2.8, fade_start=0.50),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#3A221A", n=6, arc_r=0.78, arc_h=0.92, radius=True, size=0.26,
                       start_scale=1.08, end_scale=0.48, life=0.48, power=1.0, alpha=0.96, spin=9.0, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=RL, color="#FF7818", ground=True, size=0.98, start_scale=0.28, end_scale=1.0, life=0.46,
                       power=3.0, spin=1.8, fade_start=0.50),
                L_embers(n=14, speed=1.9, up=2.1, gravity=-3.6, drag=1.4, stretch=2.1, life=0.52, size=0.16, spread=0.85, color="core", hdr=3.0),
                # G3-G5 Evo3 Bastion volcano full caldera
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#2A140E", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.5, end_height=1.9, life=0.54, power=0.95, alpha=0.84, spin=-2.2, fade_start=0.54),
                L_mv(min_grade=3, crossed=True, blend="apb", ramp=R, color="#302422", ground=True, n=4, ring_r=0.62,
                     size=0.34, start_scale=0.65, end_scale=1.18, height=2.1, lift=0.65, rise=1.15, life=0.54,
                     power=0.85, alpha=0.78, fade_start=0.52),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=RL, color="#FF8A22", ground=True, size=1.0, start_scale=0.26, end_scale=1.0, height=1.35,
                       life=0.48, power=3.2, fade_start=0.50),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#42261C", n=10, arc_r=0.86, arc_h=1.1, radius=True, size=0.28,
                       start_scale=1.12, end_scale=0.50, life=0.52, power=1.05, alpha=0.96, spin=11.0, fade_start=0.54),
                L_embers(min_grade=5, n=26, speed=2.4, up=2.6, gravity=-3.4, drag=1.2, stretch=2.4, life=0.58, size=0.18, spread=0.92, color="hot", hdr=3.4),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.036),
            ],
            "crit": std_crit("#20120E", RL, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "lava_pool": {
            "element": "lava",
            "mode": "world",
            "prefabs": ["Chaos Fire Puddle"],
            "layers": [
                # Cracked black basalt crust over glowing molten pool (enemies readable on top!)
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#1E120E", ground=True, ground_offset=0.024, size=1.22,
                       scale_grade=[0.88, 1.24], start_scale=0.62, end_scale=1.0, life=0.72, power=0.78, alpha=0.86, fade_start=0.56),
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01simple",
                       ramp=RL, color="#FF6810", ground=True, ground_offset=0.030, size=1.12, scale_grade=[0.88, 1.24],
                       start_scale=0.58, end_scale=0.96, life=0.66, power=2.1, alpha=0.74, ramp_offset=-0.22, fade_start=0.52),
                # 5x popping 3D lava bubbles rising from the pool!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.16, ramp=RL, color="#FF8E24",
                       ground=True, n=5, ring_r=0.64, rise=0.36, size=0.22, scale_grade=[0.86, 1.24],
                       start_scale=0.35, end_scale=1.15, delay_step=0.05, life=0.42, power=3.0, rim_power=0.65, fade_start=0.50),
                L_embers(n=10, speed=0.85, up=1.25, gravity=-1.2, drag=1.6, stretch=1.6, life=0.58, size=0.14, spread=0.65, color="core", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.18, ramp=RL, color="#FFA434",
                       ground=True, n=9, ring_r=0.95, rise=0.48, size=0.24, start_scale=0.32, end_scale=1.2,
                       delay_step=0.035, life=0.48, power=3.1, fade_start=0.50),
                L_mv(min_grade=4, crossed=True, blend="apb", ramp=R, color="#342624", ground=True, n=4, ring_r=0.76,
                     size=0.46, start_scale=0.65, end_scale=1.12, height=1.55, lift=0.42, rise=0.58, life=0.62,
                     power=0.82, alpha=0.68, fade_start=0.52),
                L_embers(min_grade=5, n=20, speed=1.2, up=1.65, gravity=-1.0, drag=1.4, stretch=1.9, life=0.66, size=0.17, spread=0.78, color="hot", hdr=3.1),
                L_distort(min_grade=5, size=1.35, life=0.50, strength=0.028),
            ],
        },
        "heating_crater": {
            "element": "lava",
            "mode": "world",
            "prefabs": ["Caldeon_FirePuddle", "FG_torches & Capmfires"],
            "layers": [
                # Smouldering dark volcanic crater rim + glowing inner vent + rising MV ash smoke & dense ember vent!
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#1C100C", ground=True, size=1.08, scale_grade=[0.88, 1.24],
                       start_scale=0.70, end_scale=1.0, height=0.48, life=0.72, power=0.75, alpha=0.88, fade_start=0.58),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RL, color="#FF6412", ground=True, depth_fade=0.16, size=0.84, scale_grade=[0.88, 1.24],
                       start_scale=0.65, end_scale=1.0, height=0.58, life=0.68, power=2.6, spin=1.8, uv_distort=0.12, fade_start=0.54),
                L_mv(crossed=True, blend="apb", ramp=R, color="#342826", ground=True, n=3, ring_r=0.35, size=0.48,
                     scale_grade=[0.86, 1.24], start_scale=0.70, end_scale=1.18, height=1.75, end_height=2.2, lift=0.48,
                     rise=0.82, delay_step=0.04, life=0.66, power=0.82, alpha=0.66, fade_start=0.54),
                L_embers(n=14, speed=0.85, up=1.85, gravity=0.25, drag=1.2, stretch=1.9, life=0.64, size=0.15, spread=0.55, color="core", hdr=2.9),
                # G3-G5 Evo3 roaring steaming caldera + shimmer
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#22120E", ground=True, size=1.35, start_scale=0.68, end_scale=1.02,
                       height=0.72, life=0.72, power=0.82, alpha=0.84, spin=-1.6, fade_start=0.56),
                L_mv(min_grade=4, crossed=True, ramp=RL, color="#FF8822", ground=True, n=4, ring_r=0.55, size=0.44,
                     start_scale=0.72, end_scale=1.16, height=1.9, end_height=2.4, lift=0.52, rise=1.05, delay_step=0.03,
                     life=0.64, power=2.6, alpha=0.78, fade_start=0.52),
                L_embers(min_grade=5, n=26, speed=1.15, up=2.45, gravity=0.35, drag=1.0, stretch=2.2, life=0.70, size=0.18, spread=0.65, color="hot", hdr=3.3),
                L_distort(min_grade=5, size=1.40, life=0.52, strength=0.032),
            ],
        },
    }


# =====================================================================
# 11. GOLEM (mossy granite + heavy earth dust + stone plating)
# =====================================================================
def build_golem() -> Dict[str, Any]:
    R = "golem"
    RG = "gk:RampsGenerated/GeneratedRamp_28781"
    return {
        "golem_punch": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["Rattle_MaceAttack_Hit (PS)"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#342C20", ground=True, depth_fade=0.18, size=0.82, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=1.0, height=0.66, life=0.36, power=0.95, alpha=0.86, fade_start=0.50),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.24, ramp=RG, blend="apb", color="#6C624E",
                       size=0.60, scale_grade=[0.84, 1.26], start_scale=0.46, end_scale=1.04, height=1.08, life=0.36,
                       power=0.98, alpha=0.80, spin=2.2, fade_start=0.52),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#5C523E", n=4, arc_r=0.74, arc_h=0.54, size=0.56,
                       scale_grade=[0.88, 1.24], start_scale=1.1, end_scale=0.54, life=0.40, power=1.15, alpha=0.96, spin=8.0, fade_start=0.56),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#A8BA74", ground=True, size=0.90, scale_grade=[0.85, 1.24], start_scale=0.28, end_scale=1.0,
                       life=0.32, power=2.5, fade_start=0.46),
                L_embers(n=9, speed=1.7, up=0.95, gravity=-3.6, drag=1.7, stretch=1.8, life=0.42, size=0.14, spread=0.92, color="#E4CF9A", hdr=2.6),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#4C4834", ground=True, depth_fade=0.20, size=0.94, start_scale=0.34, end_scale=1.02,
                       height=1.38, end_height=1.72, life=0.42, power=1.02, alpha=0.82, spin=-2.2, fade_start=0.52),
                L_mv(min_grade=4, crossed=True, blend="apb", ramp=RG, color="#827864", ground=True, size=0.66,
                     start_scale=0.60, end_scale=1.14, height=1.55, lift=0.40, rise=0.55, life=0.42, power=0.95, alpha=0.76, fade_start=0.50),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#58543C", n=7, arc_r=0.88, arc_h=0.76, size=0.62,
                       start_scale=1.12, end_scale=0.55, life=0.46, power=1.18, alpha=0.96, spin=9.5, fade_start=0.56),
                L_embers(min_grade=5, n=18, speed=2.3, up=1.35, gravity=-3.4, drag=1.5, stretch=2.1, life=0.48, size=0.17, spread=1.0, color="#F4E4B4", hdr=3.1),
                L_distort(min_grade=5, size=1.0, life=0.36, strength=0.030),
            ],
            "crit": std_crit("#342C20", R, "target"),
        },
        "stone_skin": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["Pandora Healing Shield Projectile"],
            "layers": [
                # Faceted mossy-granite armour shell + orbiting stone shield plates!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.14, ramp=R, blend="apb", color="#4C4836",
                       ground=True, lift=0.40, size=0.64, scale_grade=[0.86, 1.24], start_scale=0.72, end_scale=1.02,
                       height=1.22, life=0.52, power=1.0, alpha=0.60, rim_power=0.75, spin=1.8, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#C8DA8E", ground=True, lift=0.40, size=0.66, scale_grade=[0.86, 1.24],
                       start_scale=0.72, end_scale=1.04, height=1.25, life=0.52, power=2.3, rim_power=0.90, spin=1.8, fade_start=0.58),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#544E3A", ground=True, lift=0.46, n=4, orbit_r=0.58, orbit_speed=3.0,
                       size=0.48, scale_grade=[0.88, 1.22], start_scale=0.92, end_scale=1.0, life=0.54, power=1.18, alpha=0.96, fade_start=0.60),
                L_embers(n=8, speed=0.75, up=0.9, gravity=-0.8, drag=1.8, stretch=1.5, life=0.50, size=0.13, spread=0.65, color="#D8E89A", hdr=2.5),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#B8CE7C", ground=True, lift=0.35, size=0.80, start_scale=0.76, end_scale=1.04,
                       height=1.35, life=0.54, power=2.5, spin=-3.2, fade_start=0.58),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#4C5038", ground=True, lift=0.58, n=6, orbit_r=0.70, orbit_speed=-3.8,
                       size=0.54, start_scale=0.94, end_scale=1.04, life=0.56, power=1.20, alpha=0.96, fade_start=0.60),
                L_mesh("gk:VFXSphere_04add3", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#DCE8A2", ground=True, lift=0.40, size=0.84, start_scale=0.75, end_scale=1.05,
                       height=1.4, life=0.54, power=2.6, rim_power=0.8, fade_start=0.58),
                L_embers(min_grade=5, n=16, speed=1.1, up=1.25, gravity=-0.6, drag=1.6, stretch=1.8, life=0.56, size=0.16, spread=0.78, color="#EEF6C0", hdr=2.9),
            ],
        },
        "ground_slam": {
            "element": "physical",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Earthshatter_OriginalHit_PS"],
            "layers": [
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#2B241A", ground=True, ground_offset=0.025, size=0.96,
                       start_scale=0.34, end_scale=0.98, life=0.50, power=0.82, alpha=0.86, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=RG, color="#C8B696", ground=True, size=0.98, start_scale=0.26, end_scale=1.0, life=0.46,
                       power=2.6, spin=1.6, fade_start=0.50),
                # 8x rocks popping straight up & out + 6x earth wedges!
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#5E523E", n=8, arc_r=0.76, arc_h=0.78, radius=True, size=0.26,
                       start_scale=1.08, end_scale=0.52, life=0.46, power=1.15, alpha=0.95, spin=8.5, fade_start=0.56),
                L_mesh("spike", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#6C624A", ground=True, n=6, ring_r=0.64, tilt_deg=20.0, size=0.24,
                       start_scale=0.22, end_scale=1.05, height=1.55, life=0.44, power=1.15, alpha=0.94, fade_start=0.52),
                L_embers(n=12, speed=1.9, up=1.25, gravity=-4.4, drag=1.5, stretch=1.9, life=0.48, size=0.15, spread=0.95, color="#E4CF9A", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#B2C478", ground=True, depth_fade=0.20, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.32, life=0.50, power=2.8, spin=-1.8, fade_start=0.52),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=RG, blend="apb", color="#645A48", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.42, end_height=1.80, life=0.52, power=1.02, alpha=0.82, spin=2.0, fade_start=0.54),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#685E46", n=12, arc_r=0.86, arc_h=0.96, radius=True, size=0.30,
                       start_scale=1.12, end_scale=0.54, life=0.50, power=1.18, alpha=0.96, spin=10.5, fade_start=0.56),
                L_mesh("spike", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#766E50", ground=True, n=10, ring_r=0.84, tilt_deg=26.0, size=0.28,
                       start_scale=0.22, end_scale=1.12, height=1.80, delay=0.05, life=0.46, power=1.18, alpha=0.95, fade_start=0.52),
                L_embers(min_grade=5, n=24, speed=2.5, up=1.65, gravity=-4.2, drag=1.3, stretch=2.2, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.2),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.035),
            ],
            "crit": std_crit("#2B241A", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "intercept": {
            "element": "physical",
            "mode": "world",
            "prefabs": ["Quake_AttackRun (PS)"],
            "layers": [
                # Heavy dash dust trail along road + golden-granite guardian block flash!
                L_mv(crossed=True, blend="apb", ramp=RG, color="#7C705C", ground=True, n=4, strip_len=1.70, size=0.46,
                     scale_grade=[0.86, 1.22], start_scale=0.58, end_scale=1.08, height=1.35, lift=0.38, rise=0.42,
                     delay_step=0.03, life=0.46, power=0.95, alpha=0.74, fade_start=0.50),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp="light", color="#F2DC88", lift=0.48, size=0.56, scale_grade=[0.86, 1.24],
                       start_scale=0.46, end_scale=1.04, life=0.34, power=3.1, rim_power=0.85, spin=3.2, fade_start=0.50),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#D8CC88", orient_dir=True, tilt_deg=90.0, lift=0.48, size=0.68,
                       scale_grade=[0.86, 1.24], start_scale=0.42, end_scale=1.04, height=1.25, life=0.36, power=2.9, fade_start=0.50),
                L_embers(n=10, speed=2.0, up=1.05, gravity=-3.6, drag=1.6, stretch=1.9, life=0.46, size=0.14, spread=0.88, color="#F2DC88", hdr=2.8),
                # G3-G5 Evo3
                L_mv(min_grade=3, crossed=True, blend="apb", ramp=RG, color="#8C806C", ground=True, n=6, strip_len=2.30,
                     size=0.54, start_scale=0.60, end_scale=1.14, height=1.55, lift=0.42, rise=0.54, delay_step=0.025,
                     life=0.50, power=0.98, alpha=0.74, fade_start=0.52),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#5E5642", n=5, strip_len=2.1, arc_r=0.75, arc_h=0.55, size=0.54,
                       start_scale=1.05, end_scale=0.50, life=0.44, power=1.15, alpha=0.95, spin=9.0, fade_start=0.54),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp="light", color="#FFE89C", ground=True, size=1.15, start_scale=0.32, end_scale=1.0,
                       height=1.25, life=0.38, power=3.1, fade_start=0.48),
                L_embers(min_grade=5, n=20, speed=2.6, up=1.4, gravity=-3.4, drag=1.4, stretch=2.2, life=0.52, size=0.17, spread=0.96, color="hot", hdr=3.2),
                L_distort(min_grade=5, size=1.15, life=0.38, strength=0.030),
            ],
        },
        "quake_step": {
            "element": "physical",
            "mode": "area",
            "default_R": 1.6,
            "prefabs": ["Landslide_Disk_PS"],
            "layers": [
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#32281E", ground=True, ground_offset=0.025, size=0.72,
                       start_scale=0.48, end_scale=0.98, life=0.46, power=0.85, alpha=0.84, fade_start=0.52),
                # Concentric footstep tremor rings (staggered!)
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#C8B288", ground=True, size=0.96, start_scale=0.26, end_scale=1.0, life=0.38,
                       power=2.6, fade_start=0.48),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#B2C07A", ground=True, delay=0.09, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=0.85, life=0.40, power=2.7, fade_start=0.48),
                L_mesh("rock", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#665A46", n=4, arc_r=0.64, arc_h=0.38, radius=True, size=0.24,
                       start_scale=1.05, end_scale=0.50, life=0.42, power=1.15, alpha=0.95, spin=8.0, fade_start=0.54),
                L_embers(n=9, speed=1.6, up=0.85, gravity=-4.0, drag=1.6, stretch=1.7, life=0.44, size=0.14, spread=0.92, color="#DFC896", hdr=2.5),
                # G3-G5 Evo3 triple tremor ripple + dust collar
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#D8C89E", ground=True, delay=0.08, size=0.98, start_scale=0.26, end_scale=1.0,
                       height=1.18, life=0.44, power=2.9, fade_start=0.50),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#C8D88A", ground=True, delay=0.16, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.40, power=3.0, fade_start=0.48),
                L_mesh("rock", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#5E5642", n=8, arc_r=0.82, arc_h=0.54, radius=True, size=0.28,
                       start_scale=1.08, end_scale=0.52, life=0.46, power=1.18, alpha=0.96, spin=9.5, fade_start=0.54),
                L_mv(min_grade=4, crossed=True, blend="apb", ramp=RG, color="#827866", ground=True, n=4, ring_r=0.64,
                     size=0.26, start_scale=0.58, end_scale=1.08, height=1.35, lift=0.36, rise=0.38, life=0.44,
                     power=0.95, alpha=0.72, fade_start=0.48),
                L_embers(min_grade=5, n=18, speed=2.2, up=1.15, gravity=-3.8, drag=1.4, stretch=2.0, life=0.50, size=0.17, spread=0.98, color="hot", hdr=3.0),
                L_distort(min_grade=5, big_radius=1.8, size=1.0, life=0.42, strength=0.028),
            ],
        },
    }


# =====================================================================
# 12. HIVE (obsidian-chitin black APB + honey-amber gold buzzing beetles)
# =====================================================================
def build_hive() -> Dict[str, Any]:
    R = "light"
    RF = "gk:Ramps/Ramp14"
    return {
        "beetle_bite": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["Mine_Hit_Sparks_PS"],
            "layers": [
                # Paired obsidian-chitin APB + bright amber biting mandible pincers (compact chomp on target!)
                L_mesh("slash", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#221406", n=2, tilt_deg=24.0, size=0.58, scale_grade=[0.86, 1.24],
                       start_scale=0.68, end_scale=1.04, height=0.62, lift=0.36, life=0.24, power=1.08, alpha=0.92,
                       spin=5.5, dissolve_exp=1.35, fade_start=0.42),
                L_mesh("slash", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFB820", n=2, tilt_deg=24.0, size=0.56, scale_grade=[0.86, 1.24],
                       start_scale=0.68, end_scale=1.06, height=0.64, lift=0.36, life=0.24, power=3.2,
                       spin=5.5, dissolve_exp=1.35, fade_start=0.42),
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#2A1806", ground=True, size=0.68, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.98, height=0.58, life=0.26, power=1.05, alpha=0.84, fade_start=0.46),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=RF, color="#FF9E18", size=0.46, scale_grade=[0.85, 1.25], start_scale=0.45, end_scale=0.98,
                       lift=0.35, life=0.26, power=3.0, spin=4.2, fade_start=0.46),
                L_embers(n=10, speed=2.0, up=1.0, gravity=-2.6, drag=1.7, stretch=2.1, life=0.40, size=0.14, spread=0.95, color="#FFD448", hdr=2.9),
                # G3-G5 Evo3 double-bite + buzzing chitin beetles
                L_mesh("slash", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#241406", n=4, tilt_deg=28.0, delay=0.05, size=0.72, start_scale=0.68, end_scale=1.08,
                       height=0.72, lift=0.38, life=0.26, power=1.12, alpha=0.92, spin=-6.5, dissolve_exp=1.35, fade_start=0.42),
                L_mesh("slash", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFD038", n=4, tilt_deg=28.0, delay=0.05, size=0.70, start_scale=0.68, end_scale=1.08,
                       height=0.74, lift=0.38, life=0.26, power=3.4, spin=-6.5, dissolve_exp=1.35, fade_start=0.42),
                L_mesh("gk:VFXMesh_07v2", min_grade=3, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFAA1C", ground=True, size=0.96, start_scale=0.30, end_scale=1.0, life=0.30,
                       power=2.9, fade_start=0.46),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#241606", n=4, orbit_r=0.48, orbit_speed=9.0, lift=0.42, size=0.17,
                       start_scale=0.95, end_scale=0.85, life=0.42, power=1.1, alpha=0.95, fade_start=0.56),
                L_embers(min_grade=5, n=18, speed=2.6, up=1.35, gravity=-2.4, drag=1.5, stretch=2.4, life=0.48, size=0.17, spread=1.0, color="#FFE878", hdr=3.3),
            ],
            "crit": std_crit("#221406", R, "target"),
        },
        "brood": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["Duo_Drone_Appear"],
            "layers": [
                # Amber-chitin egg pod splitting open + skittering baby beetle pods!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.16, ramp=R, blend="apb", color="#2C1A08",
                       ground=True, lift=0.30, size=0.54, scale_grade=[0.85, 1.24], start_scale=0.82, end_scale=0.25,
                       life=0.24, power=0.98, alpha=0.92, fade_start=0.55),
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#FFA618", ground=True, delay=0.07, size=0.76, scale_grade=[0.85, 1.24],
                       start_scale=0.38, end_scale=1.0, height=0.68, life=0.34, power=2.8, fade_start=0.48),
                # 5x emerging dark-chitin + amber glowing beetle pods
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#221406", n=5, arc_r=0.78, arc_h=0.44, delay=0.07, size=0.17,
                       scale_grade=[0.86, 1.22], start_scale=0.95, end_scale=0.72, life=0.42, power=1.1, alpha=0.96, spin=8.0, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFC838", n=5, arc_r=0.78, arc_h=0.44, delay=0.07, size=0.14,
                       scale_grade=[0.86, 1.22], start_scale=0.95, end_scale=0.68, life=0.42, power=3.0, rim_power=0.75, spin=8.0, fade_start=0.58),
                L_embers(n=10, speed=1.6, up=0.95, gravity=-2.2, drag=1.8, stretch=1.7, life=0.46, size=0.13, spread=0.92, color="#FFD448", hdr=2.7),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FFB420", ground=True, delay=0.07, size=0.90, start_scale=0.34, end_scale=1.02,
                       height=1.25, life=0.42, power=2.9, spin=3.2, fade_start=0.50),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#241406", n=8, arc_r=0.88, arc_h=0.64, delay=0.08, size=0.19,
                       start_scale=1.0, end_scale=0.72, life=0.46, power=1.12, alpha=0.96, spin=9.5, fade_start=0.58),
                L_mv(min_grade=4, crossed=True, ramp=R, color="#FFB220", ground=True, delay=0.08, size=0.54,
                     start_scale=0.60, end_scale=1.10, height=1.55, lift=0.42, rise=0.55, life=0.40, power=2.5, fade_start=0.48),
                L_embers(min_grade=5, n=18, speed=2.2, up=1.35, gravity=-2.0, drag=1.6, stretch=2.0, life=0.52, size=0.16, spread=0.98, color="#FFE878", hdr=3.2),
            ],
        },
        "swarm_focus": {
            "element": "physical",
            "mode": "target",
            "prefabs": ["SwarmPendant_Resectoid", "Buzz_Drone"],
            "layers": [
                # Target amber lock ring + stream of dark-amber beetles converging inward onto target!
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#FFA418", ground=True, size=0.76, scale_grade=[0.85, 1.24],
                       start_scale=1.04, end_scale=0.52, height=0.85, life=0.42, power=2.8, spin=4.2, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#221406", n=6, converge_r=0.86, converge_h=0.44, size=0.17,
                       scale_grade=[0.88, 1.22], start_scale=1.0, end_scale=0.78, delay_step=0.025, life=0.42,
                       power=1.1, alpha=0.96, spin=9.0, fade_start=0.62),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFC42C", n=6, converge_r=0.86, converge_h=0.44, size=0.14,
                       scale_grade=[0.88, 1.22], start_scale=1.0, end_scale=0.75, delay_step=0.025, life=0.42,
                       power=3.1, rim_power=0.75, spin=9.0, fade_start=0.62),
                L_embers(n=11, speed=1.4, up=0.85, gravity=-1.2, drag=2.0, stretch=1.8, life=0.44, size=0.13, spread=0.9, color="#FFD448", hdr=2.8),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#241406", n=10, converge_r=0.90, converge_h=0.62, size=0.19,
                       start_scale=1.04, end_scale=0.78, delay_step=0.018, life=0.46, power=1.12, alpha=0.96, spin=11.0, fade_start=0.62),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FFB624", ground=True, size=0.84, start_scale=0.96, end_scale=0.58, height=1.55,
                       life=0.46, power=2.9, spin=6.0, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFD64C", ground=True, delay=0.12, size=0.94, start_scale=0.35, end_scale=1.0,
                       life=0.34, power=3.0, fade_start=0.48),
                L_embers(min_grade=5, n=20, speed=1.9, up=1.2, gravity=-1.0, drag=1.8, stretch=2.1, life=0.50, size=0.16, spread=0.98, color="#FFE878", hdr=3.2),
            ],
            "crit": std_crit("#221406", R, "target"),
        },
        "swarm_relay": {
            "element": "physical",
            "mode": "world",
            "prefabs": ["Buzz_Drone"],
            "layers": [
                # Dotted amber pheromone trail along road + hopping dark-amber beetles!
                L_mesh("gk:VFXOptiCircle_05", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#2C1A08", ground=True, ground_offset=0.026, n=5, strip_len=1.90,
                       size=0.28, scale_grade=[0.88, 1.22], start_scale=0.55, end_scale=0.96, delay_step=0.035,
                       life=0.48, power=0.95, alpha=0.84, fade_start=0.52),
                L_mesh("gk:VFXOptiCircle_06", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01simple",
                       ramp=R, color="#FFA818", ground=True, ground_offset=0.032, n=5, strip_len=1.90, size=0.22,
                       scale_grade=[0.88, 1.22], start_scale=0.52, end_scale=0.92, delay_step=0.035, life=0.40,
                       power=2.6, fade_start=0.46),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#221406", orient_dir=True, n=4, travel_len=1.95, size=0.19,
                       scale_grade=[0.88, 1.22], start_scale=1.0, end_scale=0.85, lift=0.45, delay_step=0.045,
                       life=0.42, power=1.1, alpha=0.96, spin=9.0, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFC830", orient_dir=True, n=4, travel_len=1.95, size=0.16,
                       scale_grade=[0.88, 1.22], start_scale=1.0, end_scale=0.82, lift=0.45, delay_step=0.045,
                       life=0.42, power=3.1, rim_power=0.75, spin=9.0, fade_start=0.58),
                L_embers(n=10, speed=1.8, up=0.85, gravity=-1.8, drag=1.8, stretch=1.9, life=0.46, size=0.13, spread=0.85, color="#FFD448", hdr=2.8),
                # G3-G5 Evo3
                L_mesh("gk:VFXOptiCircle_05", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#2E1C08", ground=True, ground_offset=0.026, n=7, strip_len=2.55,
                       size=0.32, start_scale=0.55, end_scale=0.98, delay_step=0.025, life=0.52, power=0.98, alpha=0.86, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFD848", orient_dir=True, n=7, travel_len=2.60, size=0.20,
                       start_scale=1.04, end_scale=0.86, lift=0.52, delay_step=0.03, life=0.46, power=3.3, spin=10.5, fade_start=0.58),
                L_mesh("gk:VFXRing_01", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFB220", ground=True, delay=0.14, size=0.72, start_scale=0.35, end_scale=1.02,
                       height=1.1, life=0.34, power=3.0, fade_start=0.48),
                L_embers(min_grade=5, n=20, speed=2.4, up=1.2, gravity=-1.6, drag=1.6, stretch=2.2, life=0.52, size=0.16, spread=0.95, color="#FFE878", hdr=3.3),
            ],
            "crit": std_crit("#221406", R, "world"),
        },
        "mother_hive": {
            "element": "physical",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["SwarmPendant_Resectoid"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#2E1B08", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.30, end_scale=1.0, life=0.50, power=0.98, alpha=0.86, fade_start=0.54),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#FFAA18", ground=True, depth_fade=0.18, size=0.98, start_scale=0.28, end_scale=1.0,
                       height=1.25, life=0.50, power=2.9, spin=2.0, fade_start=0.54),
                # 8x orbiting buzzing chitin-amber beetle bodies!
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#221406", ground=True, lift=0.42, n=8, orbit_r=0.72, orbit_speed=4.6,
                       radius=True, size=0.10, start_scale=0.95, end_scale=0.90, life=0.54, power=1.1, alpha=0.96, fade_start=0.60),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#FFC830", ground=True, lift=0.42, n=8, orbit_r=0.72, orbit_speed=4.6,
                       radius=True, size=0.08, start_scale=0.95, end_scale=0.88, life=0.54, power=3.1, fade_start=0.60),
                L_embers(n=14, speed=1.4, up=1.05, gravity=-0.6, drag=1.8, stretch=1.7, life=0.52, size=0.14, spread=0.92, color="#FFD448", hdr=2.8),
                # G3-G5 Evo3 dual counter-rotating beetle swarm + hive crown
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#3A2208", ground=True, depth_fade=0.22, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.38, end_height=1.75, life=0.54, power=1.05, alpha=0.82, spin=-2.4, fade_start=0.54),
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#FFC228", ground=True, depth_fade=0.22, size=0.96, start_scale=0.26, end_scale=1.0,
                       height=1.42, end_height=1.80, life=0.54, power=3.0, spin=-2.8, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#241406", ground=True, lift=0.62, n=12, orbit_r=0.84, orbit_speed=-6.2,
                       radius=True, size=0.11, start_scale=0.98, end_scale=0.92, life=0.56, power=1.12, alpha=0.96, fade_start=0.60),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask11", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, color="#FFD854", ground=True, delay=0.09, size=1.0, start_scale=0.24, end_scale=1.0,
                       life=0.44, power=3.1, spin=2.4, fade_start=0.50),
                L_embers(min_grade=5, n=24, speed=1.9, up=1.45, gravity=-0.5, drag=1.6, stretch=2.0, life=0.56, size=0.17, spread=0.98, color="#FFE878", hdr=3.2),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.030),
            ],
        },
    }


# =====================================================================
# 13. MANA (deep teal-indigo APB + radiant arcane cyan-turquoise + violet shimmer)
# =====================================================================
def build_mana() -> Dict[str, Any]:
    R = "arcane"
    R2 = "gk:Ramps/Ramp13"
    return {
        "mana_siphon": {
            "element": "arcane",
            "mode": "world",
            "prefabs": ["Mediator Harvest Projectile"],
            "layers": [
                # Arcane cyan motes streaming backward along -strip_dir toward the tower!
                L_mesh("gk:VFXRing_01", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#0C3848", ground=True, size=0.66, scale_grade=[0.85, 1.24],
                       start_scale=0.95, end_scale=0.55, height=0.95, life=0.46, power=1.05, alpha=0.78, spin=4.2, fade_start=0.54),
                L_mesh("gk:FakeTrail_02", accent=True, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#48FFF4", orient_dir=True, crossed=True, tilt_deg=90.0, size=0.24, scale_z=2.2,
                       scale_grade=[0.86, 1.22], start_scale=0.90, end_scale=1.04, height=1.4, lift=0.48, life=0.44,
                       power=2.6, alpha=0.72, uv_distort=0.08, fade_start=0.54),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, blend="apb", color="#0E4254", orient_dir=True, n=6, travel_len=-1.90, size=0.18,
                       scale_grade=[0.88, 1.22], start_scale=1.0, end_scale=0.72, lift=0.48, delay_step=0.032,
                       life=0.44, power=1.12, alpha=0.90, spin=6.0, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", accent=True, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#68FFF8", orient_dir=True, n=6, travel_len=-1.90, size=0.15,
                       scale_grade=[0.88, 1.22], start_scale=1.0, end_scale=0.68, lift=0.48, delay_step=0.032,
                       life=0.44, power=3.3, rim_power=0.75, spin=6.0, fade_start=0.58),
                L_embers(accent=True, n=12, speed=1.8, up=0.95, gravity=0.15, drag=1.6, stretch=2.1, life=0.48, size=0.14, spread=0.75, color="core", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXSphereICO_02", accent=True, min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R2, color="#82EAFF", orient_dir=True, n=10, travel_len=-2.50, size=0.19,
                       start_scale=1.04, end_scale=0.72, lift=0.52, delay_step=0.022, life=0.48, power=3.4, spin=7.5, fade_start=0.58),
                L_mesh("gk:VFXCurveSpecial_02", accent=True, min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, color="#6CFFF8", ground=True, size=0.84, start_scale=0.96, end_scale=0.56, height=1.55,
                       life=0.48, power=3.0, spin=6.0, fade_start=0.54),
                L_embers(accent=True, min_grade=5, n=22, speed=2.4, up=1.35, gravity=0.2, drag=1.4, stretch=2.4, life=0.54, size=0.17, spread=0.85, color="hot", hdr=3.3),
            ],
            "crit": std_crit("#0C3848", R, "world"),
        },
        "harvest": {
            "element": "arcane",
            "mode": "target",
            "prefabs": ["Harvest_Projectile_collect (PS)"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#0C3B4C", ground=True, size=0.76, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.98, height=0.62, life=0.34, power=1.05, alpha=0.84, fade_start=0.48),
                # 4x shattering arcane cyan crystals + rising rotating mana glyph halo!
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#68FFF8", n=4, arc_r=0.68, arc_h=0.56, tilt_deg=42.0, size=0.58,
                       scale_grade=[0.88, 1.24], start_scale=1.08, end_scale=0.48, life=0.38, power=3.2, rim_power=0.8, spin=6.0, fade_start=0.54),
                L_mesh("gk:VFXRing_01", mask="gk:RampsVFX/RampMask07", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#98FFFA", ground=True, size=0.56, scale_grade=[0.86, 1.24], start_scale=0.72, end_scale=1.06,
                       height=0.68, rise=1.42, life=0.48, power=3.2, spin=4.2, fade_start=0.56),
                L_mesh("gk:VFXOptiCircle_03", mask="gk:RampsVFX/RampMask07", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#62F4FF", ground=True, size=0.62, scale_grade=[0.86, 1.24], start_scale=0.72, end_scale=1.06,
                       rise=1.45, life=0.48, power=3.1, spin=-4.2, fade_start=0.56),
                L_embers(n=10, speed=1.1, up=1.85, gravity=0.2, drag=1.4, stretch=2.0, life=0.50, size=0.14, spread=0.65, color="core", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("crystal", min_grade=3, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#96D4FF", n=7, arc_r=0.84, arc_h=0.76, tilt_deg=44.0, size=0.66,
                       start_scale=1.1, end_scale=0.48, life=0.42, power=3.4, spin=7.5, fade_start=0.54),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#AEFFFC", ground=True, size=0.78, start_scale=0.65, end_scale=1.08,
                       height=0.95, rise=1.80, life=0.50, power=3.3, spin=5.5, fade_start=0.54),
                L_mesh("gk:VFXCurveSpecial_01", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, color="#6CFFF8", ground=True, size=0.66, start_scale=0.52, end_scale=1.04,
                       height=1.75, end_height=2.2, life=0.46, power=3.0, spin=-4.5, fade_start=0.52),
                L_embers(min_grade=5, n=20, speed=1.5, up=2.35, gravity=0.25, drag=1.2, stretch=2.3, life=0.56, size=0.17, spread=0.75, color="hot", hdr=3.4),
                L_distort(min_grade=5, size=0.96, life=0.38, strength=0.028),
            ],
            "crit": std_crit("#0C3B4C", R, "target"),
        },
        "mana_mark": {
            "element": "arcane",
            "mode": "target",
            "prefabs": ["Mediator_Harvest_Cast (PS)"],
            "layers": [
                # Crisp floating rotating arcane cyan rune sigil ABOVE the enemy!
                L_mesh("gk:VFXOptiCircle_03v4", mask="gk:RampsVFX/RampMask07", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#0C384A", ground=True, lift=1.25, size=0.66, scale_grade=[0.88, 1.24],
                       start_scale=0.80, end_scale=1.04, life=0.54, power=1.1, alpha=0.86, spin=3.6, fade_start=0.60),
                L_mesh("gk:VFXOptiCircle_03v4", mask="gk:RampsVFX/RampMask07", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#68FFF8", ground=True, lift=1.28, size=0.64, scale_grade=[0.88, 1.24],
                       start_scale=0.80, end_scale=1.04, life=0.54, power=3.3, spin=3.6, edge_glow=0.9, fade_start=0.60),
                L_mesh("crystal", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#A8F8FF", ground=True, lift=1.28, n=3, orbit_r=0.42, orbit_speed=-4.8,
                       size=0.42, scale_grade=[0.88, 1.24], start_scale=0.95, end_scale=1.0, height=1.45,
                       life=0.54, power=3.2, fade_start=0.60),
                L_embers(n=8, speed=0.65, up=1.15, gravity=0.1, drag=1.6, stretch=1.6, life=0.50, size=0.12, spread=0.55, color="core", hdr=2.7),
                # G3-G5 Evo3 double-tier floating arcane halo
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#82E8FF", ground=True, lift=1.35, size=0.82, start_scale=0.78, end_scale=1.06,
                       height=0.85, life=0.56, power=3.1, spin=-4.5, fade_start=0.58),
                L_mesh("crystal", min_grade=4, mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#C8E4FF", ground=True, lift=1.40, n=5, orbit_r=0.56, orbit_speed=5.8,
                       size=0.48, start_scale=0.95, end_scale=1.04, height=1.55, life=0.56, power=3.4, fade_start=0.60),
                L_mesh("gk:VFXCurveSpecial_01", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#4CFFF4", ground=True, size=0.42, start_scale=0.72, end_scale=1.0, height=1.85,
                       life=0.54, power=2.2, alpha=0.55, spin=3.0, fade_start=0.56),
                L_embers(min_grade=5, n=16, speed=0.95, up=1.55, gravity=0.15, drag=1.4, stretch=1.9, life=0.56, size=0.15, spread=0.68, color="hot", hdr=3.2),
            ],
        },
        "mana_echo": {
            "element": "arcane",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Echo_ConsonancePulse_Simple (PS)"],
            "layers": [
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#0C384A", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.28, end_scale=1.0, life=0.46, power=1.05, alpha=0.82, fade_start=0.52),
                # Primary pulse + translucent delayed ghost copy echoing outward!
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#3CEEE8", ground=True, depth_fade=0.18, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.22, life=0.42, power=2.6, alpha=0.76, spin=1.8, fade_start=0.50),
                L_mesh("gk:Echo_Pulse_Mesh", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#90C8FF", ground=True, depth_fade=0.18, delay=0.12, size=0.98,
                       start_scale=0.28, end_scale=1.0, height=1.35, life=0.44, power=3.1, rim_power=0.85, spin=-2.2, fade_start=0.52),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R2, color="#82E8FF", ground=True, lift=0.35, delay=0.12, size=0.48, start_scale=0.42, end_scale=0.96,
                       life=0.38, power=2.8, rim_power=0.88, fade_start=0.50),
                L_embers(n=11, speed=1.6, up=0.85, gravity=-0.6, drag=1.8, stretch=2.0, life=0.48, size=0.15, spread=0.95, color="core", hdr=2.9),
                # G3-G5 Evo3 triple staggered ghost echoes
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, color="#78F0FF", ground=True, depth_fade=0.22, delay=0.09, size=0.96, start_scale=0.28, end_scale=1.0,
                       height=1.42, end_height=1.8, life=0.48, power=3.1, spin=2.8, rim_power=0.8, fade_start=0.52),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R2, color="#B8A4FF", ground=True, delay=0.18, size=1.0, start_scale=0.26, end_scale=1.0,
                       height=1.45, life=0.42, power=3.3, spin=-3.0, fade_start=0.50),
                L_mesh("gk:VFXSphere_04add3", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#7CFFF8", ground=True, delay=0.12, size=0.88, start_scale=0.34, end_scale=0.98,
                       height=1.35, life=0.46, power=3.0, rim_power=0.85, fade_start=0.52),
                L_embers(min_grade=5, n=22, speed=2.2, up=1.2, gravity=-0.5, drag=1.6, stretch=2.3, life=0.54, size=0.18, spread=1.0, color="hot", hdr=3.3),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.46, strength=0.032),
            ],
            "crit": std_crit("#0C384A", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "crystallize": {
            "element": "arcane",
            "mode": "target",
            "prefabs": ["CrystalGuardian_FarHit_PS"],
            "layers": [
                L_mesh("gk:VFXMesh_06", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#0C384A", ground=True, size=0.72, scale_grade=[0.85, 1.24],
                       start_scale=0.42, end_scale=0.98, height=0.60, life=0.46, power=1.05, alpha=0.84, fade_start=0.54),
                # 5x angular arcane cyan crystals growing out of the enemy!
                L_mesh("crystal", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, blend="apb", color="#0E485E", ground=True, n=5, ring_r=0.28, tilt_deg=28.0, size=0.72,
                       scale_grade=[0.88, 1.25], start_scale=0.18, end_scale=1.06, height=1.45, life=0.50,
                       power=1.18, alpha=0.92, fade_start=0.58),
                L_mesh("crystal", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#6CFFF8", ground=True, n=5, ring_r=0.28, tilt_deg=28.0, size=0.68,
                       scale_grade=[0.88, 1.25], start_scale=0.18, end_scale=1.08, height=1.50, life=0.50,
                       power=3.3, rim_power=0.82, edge_glow=0.9, fade_start=0.58),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       offset_noise="gk:Noises/NoiseICO2_02", offset_power=0.16, ramp=R2, color="#86E8FF",
                       ground=True, lift=0.35, size=0.46, scale_grade=[0.86, 1.24], start_scale=0.24, end_scale=1.0,
                       life=0.48, power=2.9, rim_power=0.8, fade_start=0.56),
                L_embers(n=9, speed=1.3, up=1.05, gravity=-1.2, drag=1.8, stretch=1.9, life=0.48, size=0.14, spread=0.85, color="core", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("spike", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#A8D4FF", ground=True, n=8, ring_r=0.40, tilt_deg=32.0, size=0.76,
                       start_scale=0.18, end_scale=1.12, height=1.80, life=0.52, power=3.3, fade_start=0.58),
                L_mesh("gk:VFXRing_01", min_grade=4, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#84FFFA", ground=True, size=0.86, start_scale=0.32, end_scale=1.02,
                       height=1.5, life=0.50, power=3.1, spin=-3.2, rim_power=0.75, fade_start=0.54),
                L_embers(min_grade=5, n=18, speed=1.8, up=1.45, gravity=-1.0, drag=1.6, stretch=2.2, life=0.54, size=0.17, spread=0.95, color="hot", hdr=3.3),
                L_distort(min_grade=5, size=0.96, life=0.38, strength=0.028),
            ],
            "crit": std_crit("#0C384A", R, "target"),
        },
    }


# =====================================================================
# 14. WIND (deep slate-jade APB + pale mint-white swirls/funnels so Wind pops on green grass!)
# =====================================================================
def build_wind() -> Dict[str, Any]:
    R = "wind"
    R2 = "gk:Ramps/Ramp21"
    return {
        "wind_hit": {
            "element": "wind",
            "mode": "target",
            "prefabs": ["Windsherald_Appear_PS"],
            "layers": [
                # Deep jade-slate apb backing so pale wind swirls pop clearly against green grass!
                L_mesh("gk:VFXMesh_06", accent=True, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#1A3B34", ground=True, depth_fade=0.18, size=0.80, scale_grade=[0.85, 1.24],
                       start_scale=0.44, end_scale=0.98, height=0.64, life=0.36, power=1.02, alpha=0.78, fade_start=0.50),
                L_mesh("gk:VFXCurveSpecial_02", accent=True, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#DCFFF2", ground=True, depth_fade=0.18, size=0.78, scale_grade=[0.85, 1.26],
                       start_scale=0.45, end_scale=1.06, height=1.25, end_height=1.6, life=0.38, power=3.0, spin=7.5,
                       uv_distort=0.10, rim_power=0.65, fade_start=0.52),
                L_mesh("gk:VFXMesh_07v2", accent=True, mask="gk:RampsVFX/RampMask06", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#EEFFF8", ground=True, size=0.92, scale_grade=[0.85, 1.24], start_scale=0.30, end_scale=1.0,
                       life=0.34, power=2.9, spin=-5.5, fade_start=0.48),
                L_embers(accent=True, n=10, speed=2.2, up=1.1, gravity=0.1, drag=1.8, stretch=2.3, life=0.44, size=0.14, spread=0.92, color="hot", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXCurveSpecial_01", accent=True, min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#1E463E", ground=True, depth_fade=0.20, size=0.88, start_scale=0.48, end_scale=1.06,
                       height=1.65, end_height=2.1, life=0.44, power=1.08, alpha=0.76, spin=-7.0, fade_start=0.54),
                L_mesh("gk:VFXRing_01", accent=True, min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#E4FFF6", ground=True, depth_fade=0.20, size=0.94, start_scale=0.36, end_scale=1.04,
                       height=1.45, end_height=1.85, life=0.42, power=3.1, spin=8.0, uv_distort=0.10, fade_start=0.52),
                L_mesh("gk:VFXCurveCenter02", accent=True, min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#EEFFF8", ground=True, n=4, ring_r=0.34, size=0.56, start_scale=0.55, end_scale=1.08,
                       height=1.15, life=0.42, power=3.2, spin=7.5, fade_start=0.50),
                L_embers(accent=True, min_grade=5, n=18, speed=2.8, up=1.5, gravity=0.15, drag=1.6, stretch=2.6, life=0.50, size=0.17, spread=1.0, color="hot", hdr=3.3),
                L_distort(accent=True, min_grade=5, size=1.0, life=0.36, strength=0.028),
            ],
            "crit": std_crit("#1A3B34", R, "target"),
        },
        "confluence": {
            "element": "wind",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Cyclone (PS)"],
            "layers": [
                # Outer intake ring collapsing INWARD + 6 converging wind stream ribbons!
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#1A3C36", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=1.0, end_scale=0.32, life=0.44, power=1.05, alpha=0.80, spin=3.5, fade_start=0.54),
                L_mesh("gk:VFXCurveCenter02", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#DCFFF2", n=6, converge_r=0.88, converge_h=0.36, tilt_deg=56.0, size=0.34,
                       start_scale=0.95, end_scale=0.55, height=1.1, life=0.42, power=3.1, spin=5.5, fade_start=0.56),
                L_mesh("gk:VFXSphereICO_02", mask="gk:Dots/Dot01Clamp", noise="gk:Noises/NoiseICO2_01",
                       ramp=R, color="#EEFFF8", ground=True, lift=0.35, delay=0.13, size=0.46, start_scale=0.35, end_scale=1.0,
                       life=0.34, power=3.2, rim_power=0.8, spin=6.0, fade_start=0.50),
                L_embers(n=12, speed=1.8, up=0.9, gravity=0.1, drag=1.8, stretch=2.2, life=0.48, size=0.14, spread=0.95, color="hot", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXCurveCenter02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#1E463E", n=10, converge_r=0.92, converge_h=0.52, tilt_deg=54.0,
                       size=0.38, start_scale=1.0, end_scale=0.58, height=1.25, life=0.46, power=1.1, alpha=0.80, spin=-7.5, fade_start=0.56),
                L_mesh("gk:VFXCurveCenter02", min_grade=3, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R2, color="#EAFFF8", n=10, converge_r=0.92, converge_h=0.52, tilt_deg=54.0,
                       size=0.36, start_scale=1.0, end_scale=0.56, height=1.28, life=0.46, power=3.3, spin=-7.5, fade_start=0.56),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#E4FFF6", ground=True, delay=0.10, size=0.86, start_scale=0.95, end_scale=0.48,
                       height=1.7, life=0.44, power=3.1, spin=8.0, fade_start=0.52),
                L_embers(min_grade=5, n=22, speed=2.4, up=1.3, gravity=0.15, drag=1.6, stretch=2.5, life=0.54, size=0.17, spread=1.0, color="hot", hdr=3.3),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.44, strength=0.032),
            ],
            "crit": std_crit("#1A3C36", R, "area", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
        "countercurrent": {
            "element": "wind",
            "mode": "world",
            "prefabs": ["Cyclone (PS)"],
            "layers": [
                # Sharp reverse gale streaks pushing BACKWARD along the road (travel_len < 0)!
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#1A3D36", orient_dir=True, crossed=True, n=4, fan_deg=24.0,
                       travel_len=-2.0, tilt_deg=76.0, size=0.32, scale_z=1.8, scale_grade=[0.86, 1.22],
                       start_scale=0.88, end_scale=1.06, height=1.55, lift=0.46, delay_step=0.03, life=0.40,
                       power=1.08, alpha=0.82, fade_start=0.54),
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#E4FFF6", orient_dir=True, crossed=True, n=4, fan_deg=24.0,
                       travel_len=-2.0, tilt_deg=76.0, size=0.28, scale_z=1.8, scale_grade=[0.86, 1.22],
                       start_scale=0.88, end_scale=1.08, height=1.60, lift=0.46, delay_step=0.03, life=0.40,
                       power=3.2, edge_glow=0.9, fade_start=0.54),
                # Sweeping reverse air pressure fronts
                L_mesh("gk:VFXSphere_04add3", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#D4FFEC", ground=True, orient_dir=True, n=2, travel_len=-1.85, delay_step=0.07,
                       size=0.62, scale_grade=[0.86, 1.22], start_scale=0.75, end_scale=1.06, height=1.15,
                       life=0.40, power=2.9, spin=-5.0, fade_start=0.50),
                L_embers(n=12, speed=2.5, up=0.75, gravity=0.0, drag=1.7, stretch=2.4, life=0.44, size=0.14, spread=0.75, color="hot", hdr=3.0),
                # G3-G5 Evo3
                L_mesh("gk:FakeTrail_02", min_grade=3, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R2, color="#F2FFFA", orient_dir=True, crossed=True, n=7, fan_deg=38.0, travel_len=-2.60,
                       tilt_deg=76.0, size=0.34, scale_z=2.0, start_scale=0.88, end_scale=1.12, height=1.7,
                       lift=0.50, delay_step=0.022, life=0.44, power=3.4, fade_start=0.54),
                L_mesh("gk:VFXCurveSpecial_02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#DCFFF2", ground=True, orient_dir=True, n=3, travel_len=-2.40, delay_step=0.05,
                       size=0.74, start_scale=0.78, end_scale=1.1, height=1.55, life=0.44, power=3.1, spin=-7.0, fade_start=0.52),
                L_embers(min_grade=5, n=22, speed=3.1, up=1.1, gravity=0.05, drag=1.5, stretch=2.7, life=0.50, size=0.17, spread=0.85, color="hot", hdr=3.4),
                L_distort(min_grade=5, size=1.25, life=0.40, strength=0.030),
            ],
            "crit": std_crit("#1A3D36", R, "world"),
        },
        "wind_tunnel": {
            "element": "wind",
            "mode": "world",
            "prefabs": ["Cyclone (PS)"],
            "layers": [
                # Spiralling wind corridor rings aligned along the road (enemies stay clearly readable!)
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#1A3E36", orient_dir=True, n=3, strip_len=1.85, tilt_deg=84.0,
                       size=0.62, scale_grade=[0.86, 1.20], start_scale=0.82, end_scale=1.06, height=1.1,
                       lift=0.52, delay_step=0.035, life=0.50, power=1.02, alpha=0.68, spin=7.0, fade_start=0.54),
                L_mesh("gk:VFXRing_01", mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#D8FFF0", orient_dir=True, n=3, strip_len=1.85, tilt_deg=84.0,
                       size=0.60, scale_grade=[0.86, 1.20], start_scale=0.82, end_scale=1.06, height=1.12,
                       lift=0.52, delay_step=0.035, life=0.50, power=2.8, spin=7.5, uv_distort=0.09, fade_start=0.54),
                # 4x spiralling wind streaks racing through the tunnel!
                L_mesh("gk:FakeTrail_02", mask="mask_trail", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#EEFFF8", orient_dir=True, crossed=True, n=4, travel_len=2.10, tilt_deg=82.0,
                       size=0.26, scale_z=1.75, scale_grade=[0.86, 1.22], start_scale=0.88, end_scale=1.06,
                       height=1.5, lift=0.50, delay_step=0.04, life=0.46, power=3.0, fade_start=0.54),
                L_embers(n=12, speed=2.4, up=0.6, gravity=0.0, drag=1.6, stretch=2.4, life=0.48, size=0.14, spread=0.68, color="hot", hdr=2.9),
                # G3-G5 Evo3
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R2, color="#E8FFF8", orient_dir=True, n=5, strip_len=2.45, tilt_deg=84.0, size=0.72,
                       start_scale=0.82, end_scale=1.10, height=1.22, lift=0.55, delay_step=0.025, life=0.54,
                       power=3.0, spin=9.0, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:FakeTrail_02", min_grade=4, mask="mask_trail", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#F4FFFB", orient_dir=True, crossed=True, n=7, travel_len=2.65, tilt_deg=82.0,
                       size=0.30, scale_z=1.95, start_scale=0.88, end_scale=1.10, height=1.65, lift=0.54,
                       delay_step=0.026, life=0.50, power=3.3, fade_start=0.54),
                L_mesh("gk:VFXMesh_07v2", min_grade=4, mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#E4FFF6", ground=True, delay=0.10, size=1.18, start_scale=0.30, end_scale=1.0,
                       life=0.38, power=2.9, fade_start=0.48),
                L_embers(min_grade=5, n=22, speed=3.0, up=0.9, gravity=0.05, drag=1.4, stretch=2.7, life=0.54, size=0.17, spread=0.78, color="hot", hdr=3.3),
                L_distort(min_grade=5, size=1.30, life=0.44, strength=0.030),
            ],
        },
        "vortex": {
            "element": "wind",
            "mode": "area",
            "default_R": 2.0,
            "prefabs": ["Cyclone (PS)"],
            "layers": [
                # True 3D towering spinning tornado funnel (VFXCurveSpecial_01/02 + Fresnel rim + orbiting debris!)
                L_mesh("gk:VFXMesh_07v2", mask="gk:RampsVFX/RampMask08", noise="gk:Noises/NoiseCell01_inverted_nomip",
                       ramp=R, blend="apb", color="#1A3D36", ground=True, ground_offset=0.025, size=0.98,
                       start_scale=0.34, end_scale=1.0, life=0.52, power=1.05, alpha=0.82, spin=4.0, fade_start=0.54),
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, blend="apb", color="#1E463E", ground=True, depth_fade=0.20, size=0.68,
                       start_scale=0.55, end_scale=0.96, height=1.75, end_height=2.35, life=0.54, power=1.08, alpha=0.80,
                       spin=8.5, rim_power=0.82, rim_exp=1.7, uv_distort=0.10, fade_start=0.56),
                L_mesh("gk:VFXCurveSpecial_01", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseStrings03",
                       ramp=R, color="#E4FFF6", ground=True, depth_fade=0.20, size=0.66, start_scale=0.55, end_scale=0.98,
                       height=1.80, end_height=2.45, life=0.54, power=3.1, spin=9.2, rim_power=0.88, rim_exp=1.6,
                       uv_distort=0.10, fade_start=0.56),
                L_mesh("gk:VFXCurveSpecial_02", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, color="#CCFFEC", ground=True, size=0.90, start_scale=0.45, end_scale=1.0, height=1.25,
                       life=0.52, power=2.7, spin=-6.5, uv_distort=0.09, fade_start=0.54),
                # 5x orbiting wind-swept spiral ribbons around the tornado!
                L_mesh("gk:VFXCurveCenter02", mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#EEFFF8", ground=True, lift=0.35, n=5, orbit_r=0.66, orbit_speed=6.8,
                       radius=True, size=0.22, start_scale=0.85, end_scale=1.05, height=1.2, life=0.52, power=3.1, fade_start=0.56),
                L_embers(n=14, speed=1.8, up=2.1, gravity=0.2, drag=1.4, stretch=2.2, life=0.54, size=0.15, spread=0.78, color="hot", hdr=3.0),
                # G3-G5 Evo3 super-cyclone twin funnel
                L_mesh("gk:VFXRing_01", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/HPNoiseArt02",
                       ramp=R, blend="apb", color="#1E463E", ground=True, depth_fade=0.22, size=0.96, start_scale=0.36, end_scale=1.0,
                       height=1.55, end_height=2.0, life=0.56, power=1.08, alpha=0.78, spin=-7.0, uv_distort=0.10, fade_start=0.54),
                L_mesh("gk:Echo_Pulse_Mesh", min_grade=3, mask="gk:Masks/VertMask_13Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R, color="#E4FFF6", ground=True, size=0.98, start_scale=0.32, end_scale=1.0, height=1.35,
                       life=0.52, power=3.1, spin=6.0, fade_start=0.52),
                L_mesh("gk:VFXCurveCenter02", min_grade=4, mask="gk:Masks/VertMask_05Clamp", noise="gk:Noises/NoiseCell02",
                       ramp=R2, color="#F2FFFA", ground=True, lift=0.62, n=8, orbit_r=0.82, orbit_speed=-8.5,
                       radius=True, size=0.26, start_scale=0.90, end_scale=1.10, height=1.45, life=0.56, power=3.3, fade_start=0.56),
                L_embers(min_grade=5, n=26, speed=2.4, up=2.6, gravity=0.25, drag=1.2, stretch=2.5, life=0.60, size=0.18, spread=0.88, color="hot", hdr=3.4),
                L_distort(min_grade=5, big_radius=2.2, size=1.0, life=0.48, strength=0.036),
            ],
            "crit": std_crit("#1A3D36", R, "area", core_mesh="gk:VFXCurveSpecial_01", ring_mesh="gk:Echo_Pulse_Mesh"),
        },
    }


def recipe_mass(layers: List[Dict[str, Any]], grade: int) -> float:
    total = 0.0
    for L in layers:
        if int(L.get("min_grade", 1)) > grade or grade > int(L.get("max_grade", 5)):
            continue
        n = float(max(1, int(L.get("n", 1))))
        sz = float(L.get("size", 0.5))
        sg = L.get("scale_grade")
        if isinstance(sg, list) and len(sg) >= 2:
            sz *= sg[0] + (sg[1] - sg[0]) * ((grade - 1) / 4.0)
        w = 0.25 if L.get("layer") == "uber_embers" else 1.0
        total += n * sz * w
    return total


def validate_assets(abilities: Dict[str, Any]) -> None:
    gk_meshes = {p.stem for p in (REPO / "assets/vfx/gatekeeper/meshes").glob("*.glb")}
    kit_meshes = {p.stem for p in (REPO / "assets/vfx/mesh_kit").glob("*.glb")}
    base_meshes = {"crystal", "spike", "rock", "dome", "band", "swirl", "crescent", "slash", "impact", "crown", "funnel", "sphere", "box", "quad", "plane"}
    gk_tex = {str(p.relative_to(REPO / "assets/vfx/gatekeeper/textures").with_suffix("")) for p in (REPO / "assets/vfx/gatekeeper/textures").rglob("*.png")}
    proc_tex = {p.stem for p in (REPO / "assets/vfx/textures").glob("*.png")}
    ramps = {p.stem.removeprefix("ramp_") for p in (REPO / "assets/vfx/textures/ramps").glob("ramp_*.png")}

    errors = []
    for ab_id, ab in abilities.items():
        for bucket in ("layers", "crit"):
            for i, L in enumerate(ab.get(bucket, [])):
                if L.get("layer") != "uber_mesh":
                    continue
                m = L.get("mesh", "")
                if m.startswith("gk:"):
                    if m[3:] not in gk_meshes:
                        errors.append(f"{ab_id}.{bucket}[{i}] missing gk mesh: {m}")
                elif m not in kit_meshes and m not in base_meshes:
                    errors.append(f"{ab_id}.{bucket}[{i}] unknown mesh: {m}")
                for tk in ("mask", "noise", "offset_noise", "secondary_mask", "mv_vel"):
                    tv = L.get(tk)
                    if not tv:
                        continue
                    if tv.startswith("gk:"):
                        if tv[3:] not in gk_tex:
                            errors.append(f"{ab_id}.{bucket}[{i}] missing gk tex {tk}={tv}")
                    elif tv not in proc_tex:
                        errors.append(f"{ab_id}.{bucket}[{i}] missing proc tex {tk}={tv}")
                rv = L.get("ramp")
                if rv:
                    if rv.startswith("gk:"):
                        if rv[3:] not in gk_tex:
                            errors.append(f"{ab_id}.{bucket}[{i}] missing gk ramp={rv}")
                    elif rv not in ramps:
                        errors.append(f"{ab_id}.{bucket}[{i}] missing ramp={rv}")
    if errors:
        raise SystemExit("Asset validation FAILED:\n" + "\n".join(errors))


def sync_element_templates(styles: Dict[str, Any], abilities: Dict[str, Any]) -> None:
    """Keep elements.<el>.{impact, area, crit_impact} v2_pass layers synced with v3 primary abilities,
    preserving all legacy (!v2_pass) layers for hit_before / area_before compatibility."""
    el_map = {
        "fire": ("fire_hit", "heat_wave"),
        "ice": ("ice_hit", "frost_nova"),
        "electric": ("electric_hit", "overload"),
        "poison": ("poison_tick", "resistant_toxin"),
        "water": ("water_hit", "decompression"),
        "physical": ("stone_hit", "concussion"),
        "light": ("light_beam", "illuminate"),
        "blood": ("open_wound", "rupture"),
        "impact": ("meteor_fragments", "meteor_strike"),
        "lava": ("lava_blob", "wide_eruption"),
        "arcane": ("harvest", "mana_echo"),
        "wind": ("wind_hit", "vortex"),
    }
    for el, (hit_ab, area_ab) in el_map.items():
        if el not in styles["elements"]:
            continue
        el_row = styles["elements"][el]
        # Preserve legacy (!v2_pass) layers on impact & area; keep native pack[0] as accent
        # and cap fallback accent emits (pack + 1 hero G1 uber_mesh + <=6 G1 embers <= 8).
        legacy_impact = [copy.deepcopy(L) for L in el_row.get("impact", []) if not L.get("v2_pass", False)]
        for i, L in enumerate(legacy_impact):
            if i == 0 and L.get("layer") == "pack":
                L["accent"] = True
            else:
                L.pop("accent", None)
        new_impact = []
        picked_mesh_accent = False
        for L in copy.deepcopy(abilities[hit_ab]["layers"]):
            L["v2_pass"] = True
            L.pop("accent", None)
            if (not picked_mesh_accent and L.get("layer") == "uber_mesh"
                    and int(L.get("min_grade", 1)) <= 1 and int(L.get("n", 1)) == 1):
                L["accent"] = True
                picked_mesh_accent = True
            elif L.get("layer") == "uber_embers" and int(L.get("min_grade", 1)) <= 1:
                L["n"] = min(int(L.get("n", 6)), 6)
            new_impact.append(L)
        el_row["impact"] = legacy_impact + new_impact

        legacy_area = [L for L in el_row.get("area", []) if not L.get("v2_pass", False)]
        new_area = []
        for L in copy.deepcopy(abilities[area_ab]["layers"]):
            L["v2_pass"] = True
            new_area.append(L)
        # Ensure continuous G1..G5 stepping on element area templates (G1 and G5 stay identical).
        present_grades = {int(L.get("min_grade", 1)) for L in new_area}
        if 2 not in present_grades:
            g3_layers = [L for L in new_area if int(L.get("min_grade", 1)) == 3]
            if len(g3_layers) >= 2:
                g3_layers[0]["min_grade"] = 2
            elif g3_layers:
                g2 = copy.deepcopy(g3_layers[0])
                g2["min_grade"] = 2
                g2["max_grade"] = 2
                new_area.append(g2)
        el_row["area"] = legacy_area + new_area

        if "crit" in abilities[hit_ab]:
            el_row["crit_impact"] = copy.deepcopy(abilities[hit_ab]["crit"])


def main() -> None:
    abilities: Dict[str, Any] = {}
    builders = [
        build_fire, build_ice, build_electric, build_poison, build_water,
        build_stone, build_light, build_blood, build_meteor, build_volcano,
        build_golem, build_hive, build_mana, build_wind,
    ]
    for b in builders:
        abilities.update(b())

    # 1. Verify exact 70-ability parity with rune_mechanics_v1.json
    mech = json.loads(MECH_PATH.read_text(encoding="utf-8"))
    expected = []
    for r in mech["runes"].values():
        abs_list = r.get("abilities", [])
        expected.extend(list(abs_list.keys()) if isinstance(abs_list, dict) else [a["id"] if isinstance(a, dict) else a for a in abs_list])
    missing = [a for a in expected if a not in abilities]
    extra = [a for a in abilities if a not in expected]
    if missing or extra:
        raise SystemExit(f"Ability ID mismatch! missing={missing} extra={extra}")

    # 2. Validate every asset exists
    validate_assets(abilities)

    # 3. Validate distinctness & G5 >= 2.0x G1 visual mass
    seen = {}
    bad_ratio = []
    for ab_id, ab in abilities.items():
        sig = json.dumps(ab["layers"], sort_keys=True)
        if sig in seen:
            raise SystemExit(f"Duplicate layers: {ab_id} == {seen[sig]}")
        seen[sig] = ab_id
        m1 = recipe_mass(ab["layers"], 1)
        m5 = recipe_mass(ab["layers"], 5)
        ratio = m5 / max(m1, 1e-6)
        if ratio < 2.05:
            bad_ratio.append((ab_id, m1, m5, ratio))
    if bad_ratio:
        raise SystemExit("G5/G1 mass ratio < 2.05:\n" + "\n".join(f"  {a}: G1={m1:.2f} G5={m5:.2f} ({r:.2f}x)" for a, m1, m5, r in bad_ratio))

    styles = json.loads(STYLES_PATH.read_text(encoding="utf-8"))
    # Keep generic events.crit_hit white-core on crit ramp, spikes/collar on the element's own ramp.
    for L in styles.get("events", {}).get("crit_hit", []):
        if isinstance(L, dict) and L.get("layer") == "uber_mesh":
            if L.get("mesh") == "gk:VFXSphereICO_02":
                L["ramp"] = "crit"
                L["ramp_offset"] = 0.36
                L["color"] = "#FFFFFF"
            elif L.get("ramp") == "crit":
                L.pop("ramp", None)
                L["ramp_offset"] = 0.15
    styles["abilities"] = abilities
    sync_element_templates(styles, abilities)
    STYLES_PATH.write_text(json.dumps(styles, indent=2) + "\n", encoding="utf-8")

    # Print summary
    ratios = [recipe_mass(ab["layers"], 5) / recipe_mass(ab["layers"], 1) for ab in abilities.values()]
    print(f"Authored {len(abilities)} / {len(expected)} abilities cleanly!")
    print(f"G5/G1 recipe mass ratios: min={min(ratios):.2f}x  median={sorted(ratios)[len(ratios)//2]:.2f}x  max={max(ratios):.2f}x")


if __name__ == "__main__":
    main()
