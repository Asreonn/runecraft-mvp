#!/usr/bin/env python3
"""Procedural VFX texture & 1D element-ramp kit generator (NumPy + Pillow).

Generates 100% original, deterministic, seamless noise textures, radial/edge
masks, particle shapes, a 2x2 procedural spark flipbook, and per-element 1D
colour ramps derived directly from `data/vfx_styles_v1.json` palettes.

Outputs under `assets/vfx/textures/`:
  - Noises (256x256 tileable): noise_cellular.png, noise_perlin.png,
    noise_smooth.png, noise_contrasted.png, noise_packed.png
  - Masks (256x256): mask_radial.png, mask_edge.png, mask_ring_soft.png,
    mask_slash_arc.png, mask_trail.png
  - Shapes (128x128 / 256x256): ember_stretched.png, glow_dot.png,
    star_core.png, flipbook_sparks_2x2.png
  - Ramps (256x4 under ramps/): one ramp per element in data/vfx_styles_v1.json
    (13 elements including physical/shield) + rune aliases (stone, meteor,
    volcano, golem, hive, mana) + crit = 20 ramps total.
  - README.md with full generator/seed/SHA-256 receipts.

Licence: 100% original procedural generation written for RuneCraft.
"""
from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
STYLES_PATH = ROOT / "data" / "vfx_styles_v1.json"
OUT_DIR = ROOT / "assets" / "vfx" / "textures"
RAMPS_DIR = OUT_DIR / "ramps"
GENERATOR_VERSION = "runecraft-texture-kit-v1"

# Rune aliases whose IDs map onto canonical elements in data/vfx_styles_v1.json
# so all 14 shipped runes + physical + shield + crit have a dedicated ramp file.
RUNE_ELEMENT_ALIASES: Dict[str, str] = {
    "stone": "physical",
    "meteor": "impact",
    "volcano": "lava",
    "golem": "physical",
    "hive": "physical",
    "mana": "arcane",
}


def _hex_to_rgb(h: str) -> Tuple[float, float, float]:
    h = h.strip().lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def _smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / max(edge1 - edge0, 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _periodic_value_noise(size: int, period: int, rng: np.random.Generator) -> np.ndarray:
    """Seamless 2D value noise with quintic interpolation on a periodic grid."""
    grid = rng.random((period, period), dtype=np.float32)
    coords = np.linspace(0.0, period, size, endpoint=False, dtype=np.float32)
    x0 = np.floor(coords).astype(np.int32) % period
    x1 = (x0 + 1) % period
    fx = coords - np.floor(coords)
    u = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)

    gx0, gy0 = np.meshgrid(x0, x0)
    gx1, gy1 = np.meshgrid(x1, x1)
    ux, uy = np.meshgrid(u, u)

    c00 = grid[gy0, gx0]
    c10 = grid[gy0, gx1]
    c01 = grid[gy1, gx0]
    c11 = grid[gy1, gx1]

    nx0 = c00 * (1.0 - ux) + c10 * ux
    nx1 = c01 * (1.0 - ux) + c11 * ux
    return nx0 * (1.0 - uy) + nx1 * uy


def _periodic_perlin(size: int, period: int, rng: np.random.Generator) -> np.ndarray:
    """Seamless 2D Perlin gradient noise on a periodic grid."""
    angles = rng.random((period, period), dtype=np.float32) * (2.0 * math.pi)
    gx_tbl = np.cos(angles)
    gy_tbl = np.sin(angles)

    coords = np.linspace(0.0, period, size, endpoint=False, dtype=np.float32)
    i0 = np.floor(coords).astype(np.int32) % period
    i1 = (i0 + 1) % period
    f = coords - np.floor(coords)
    u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0)

    ix0, iy0 = np.meshgrid(i0, i0)
    ix1, iy1 = np.meshgrid(i1, i1)
    fx, fy = np.meshgrid(f, f)
    ux, uy = np.meshgrid(u, u)

    def dot(ix: np.ndarray, iy: np.ndarray, dx: np.ndarray, dy: np.ndarray) -> np.ndarray:
        return gx_tbl[iy, ix] * dx + gy_tbl[iy, ix] * dy

    n00 = dot(ix0, iy0, fx, fy)
    n10 = dot(ix1, iy0, fx - 1.0, fy)
    n01 = dot(ix0, iy1, fx, fy - 1.0)
    n11 = dot(ix1, iy1, fx - 1.0, fy - 1.0)

    nx0 = n00 * (1.0 - ux) + n10 * ux
    nx1 = n01 * (1.0 - ux) + n11 * ux
    val = nx0 * (1.0 - uy) + nx1 * uy
    return np.clip(val * 0.72 + 0.5, 0.0, 1.0)


def _periodic_worley(size: int, cells: int, rng: np.random.Generator, invert: bool = True) -> np.ndarray:
    """Seamless 2D Worley/cellular distance noise on a periodic torus."""
    pts_x = (np.arange(cells)[None, :] + rng.random((cells, cells))) / cells
    pts_y = (np.arange(cells)[:, None] + rng.random((cells, cells))) / cells
    px = pts_x.reshape(-1)
    py = pts_y.reshape(-1)

    grid = np.linspace(0.0, 1.0, size, endpoint=False, dtype=np.float32)
    xx, yy = np.meshgrid(grid, grid)

    d1 = np.full((size, size), 1e9, dtype=np.float32)
    for cx, cy in zip(px, py):
        dx = np.abs(xx - cx)
        dx = np.minimum(dx, 1.0 - dx)
        dy = np.abs(yy - cy)
        dy = np.minimum(dy, 1.0 - dy)
        dist = np.sqrt(dx * dx + dy * dy)
        d1 = np.minimum(d1, dist)

    norm = np.clip(d1 * cells * 1.15, 0.0, 1.0)
    return 1.0 - norm if invert else norm


def _normalize(arr: np.ndarray) -> np.ndarray:
    lo, hi = float(arr.min()), float(arr.max())
    if hi - lo < 1e-6:
        return np.zeros_like(arr, dtype=np.float32)
    return (arr - lo) / (hi - lo)


def _save_gray(path: Path, arr: np.ndarray) -> str:
    data = np.clip(np.round(arr * 255.0), 0, 255).astype(np.uint8)
    img = Image.fromarray(data, mode="L")
    img.save(path, format="PNG", optimize=True)
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _save_rgba(path: Path, rgba: np.ndarray) -> str:
    data = np.clip(np.round(rgba * 255.0), 0, 255).astype(np.uint8)
    img = Image.fromarray(data, mode="RGBA")
    img.save(path, format="PNG", optimize=True)
    return hashlib.sha256(path.read_bytes()).hexdigest()


def make_noise_cellular(size: int = 256, seed: int = 101) -> np.ndarray:
    rng = np.random.default_rng(seed)
    c1 = _periodic_worley(size, 6, rng, invert=True)
    c2 = _periodic_worley(size, 12, rng, invert=True)
    return _normalize(0.72 * c1 + 0.28 * c2)


def make_noise_perlin(size: int = 256, seed: int = 102) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.55
    for period in (4, 8, 16, 32):
        acc += amp * _periodic_perlin(size, period, rng)
        amp *= 0.5
    return _normalize(acc)


def make_noise_smooth(size: int = 256, seed: int = 103) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = (
        0.65 * _periodic_value_noise(size, 4, rng)
        + 0.25 * _periodic_value_noise(size, 8, rng)
        + 0.10 * _periodic_value_noise(size, 16, rng)
    )
    return _normalize(acc)


def make_noise_contrasted(size: int = 256, seed: int = 104) -> np.ndarray:
    rng = np.random.default_rng(seed)
    c = _periodic_worley(size, 7, rng, invert=True)
    p = _periodic_perlin(size, 8, rng)
    raw = _normalize(0.6 * c + 0.4 * p)
    return _smoothstep(0.22, 0.82, raw)


def make_mask_radial(size: int = 256) -> np.ndarray:
    g = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    xx, yy = np.meshgrid(g, g)
    r = np.sqrt(xx * xx + yy * yy)
    return np.clip((1.0 - _smoothstep(0.18, 0.96, r)) ** 1.15, 0.0, 1.0)


def make_mask_edge(size: int = 256) -> np.ndarray:
    g = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    xx, yy = np.meshgrid(g, g)
    r = np.sqrt(xx * xx + yy * yy)
    outer = 1.0 - _smoothstep(0.84, 0.98, r)
    inner = _smoothstep(0.54, 0.80, r)
    return np.clip(outer * inner, 0.0, 1.0)


def make_mask_ring_soft(size: int = 256) -> np.ndarray:
    """Horizontal band mask (bright across UV.y mid-band, clean zero at v=0 and v=1)."""
    u = np.linspace(0.0, 1.0, size, dtype=np.float32)
    v = np.linspace(0.0, 1.0, size, dtype=np.float32)
    uu, vv = np.meshgrid(u, v)
    band = _smoothstep(0.02, 0.26, vv) * (1.0 - _smoothstep(0.55, 0.98, vv))
    ripple = 0.88 + 0.12 * np.sin(uu * math.tau * 6.0)
    return np.clip(band * ripple, 0.0, 1.0)


def make_mask_slash_arc(size: int = 256) -> np.ndarray:
    """Curved tapered crescent slash mask inside unit circle."""
    g = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    xx, yy = np.meshgrid(g, g)
    r = np.sqrt(xx * xx + yy * yy)
    ang = np.arctan2(yy, xx)
    ring = _smoothstep(0.42, 0.72, r) * (1.0 - _smoothstep(0.76, 0.96, r))
    arc = 1.0 - _smoothstep(0.35, 2.25, np.abs(ang))
    return np.clip(ring * arc, 0.0, 1.0)


def make_mask_trail(size: int = 256) -> np.ndarray:
    """Longitudinal tapered trail mask: u=0 head -> u=1 tail, sharp bright centerline at v=0.5."""
    u = np.linspace(0.0, 1.0, size, dtype=np.float32)
    v = np.linspace(0.0, 1.0, size, dtype=np.float32)
    uu, vv = np.meshgrid(u, v)
    head_in = _smoothstep(0.0, 0.08, uu)
    tail_out = 1.0 - _smoothstep(0.18, 0.98, uu)
    half_w = 0.44 * (1.0 - 0.65 * uu) + 0.06
    dist_v = np.abs(vv - 0.5) / np.maximum(half_w, 1e-4)
    across = 1.0 - _smoothstep(0.15, 1.0, dist_v)
    return np.clip(head_in * tail_out * across, 0.0, 1.0)


def make_ember_stretched(size: int = 128) -> np.ndarray:
    """Stretched directional ember spark (bright rounded head + long tapered tail along Y)."""
    x = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    y = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    xx, yy = np.meshgrid(x, y)
    # Head at y = -0.35 (top), tail stretching toward y = +0.92
    t = np.clip((yy + 0.85) / 1.75, 0.0, 1.0)
    s_t = np.maximum(0.0, np.sin(np.clip(t, 0.0, 1.0) * math.pi))
    width = 0.34 * np.power(s_t, 0.65) * (1.0 - 0.55 * t) + 0.02
    x_fall = np.exp(-((xx / np.maximum(width, 1e-4)) ** 2) * 2.2)
    y_fall = _smoothstep(0.0, 0.16, t) * (1.0 - _smoothstep(0.45, 0.98, t))
    edge_guard = (1.0 - _smoothstep(0.86, 0.98, np.abs(xx))) * (1.0 - _smoothstep(0.88, 0.99, np.abs(yy)))
    return np.clip(x_fall * y_fall * edge_guard, 0.0, 1.0)


def make_glow_dot(size: int = 128) -> np.ndarray:
    """Crisp hot-core glow dot fading cleanly to zero before the UV border."""
    g = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    xx, yy = np.meshgrid(g, g)
    r = np.sqrt(xx * xx + yy * yy)
    core = np.exp(-(r * r) * 9.0)
    halo = np.exp(-(r * r) * 2.8) * 0.55
    guard = 1.0 - _smoothstep(0.82, 0.98, r)
    return np.clip((core + halo) * guard, 0.0, 1.0)


def make_star_core(size: int = 128) -> np.ndarray:
    """Sharp 4-point crit/impact star core."""
    g = np.linspace(-1.0, 1.0, size, dtype=np.float32)
    xx, yy = np.meshgrid(g, g)
    r = np.sqrt(xx * xx + yy * yy)
    astroid = np.power(np.abs(xx) + 1e-5, 0.52) + np.power(np.abs(yy) + 1e-5, 0.52)
    star = 1.0 - _smoothstep(0.55, 0.92, astroid)
    center = np.exp(-(r * r) * 10.0)
    guard = 1.0 - _smoothstep(0.88, 0.99, r)
    return np.clip(np.maximum(star, center) * guard, 0.0, 1.0)


def make_flipbook_sparks_2x2(size: int = 256, seed: int = 304) -> np.ndarray:
    """2x2 procedural stylized spark/burst atlas (4 distinct radial burst frames)."""
    rng = np.random.default_rng(seed)
    cell = size // 2
    atlas = np.zeros((size, size), dtype=np.float32)
    g = np.linspace(-1.0, 1.0, cell, dtype=np.float32)
    xx, yy = np.meshgrid(g, g)
    r = np.sqrt(xx * xx + yy * yy)
    ang = np.arctan2(yy, xx)
    guard = 1.0 - _smoothstep(0.84, 0.96, r)

    for idx in range(4):
        cx = (idx % 2) * cell
        cy = (idx // 2) * cell
        spikes = 5 + idx * 2
        phase = float(rng.uniform(0.0, math.tau))
        # Expand & shatter across the 4 frames
        t = idx / 3.0
        rays = 0.5 + 0.5 * np.cos(ang * spikes + phase)
        rays = np.power(rays, 2.2)
        inner_r = 0.05 + 0.35 * t
        outer_r = 0.55 + 0.36 * t
        body = _smoothstep(inner_r, inner_r + 0.18, r) * (1.0 - _smoothstep(outer_r - 0.14, outer_r, r))
        core = np.exp(-(r * r) * (8.0 + 10.0 * t)) * (1.0 - 0.75 * t)
        frame = np.clip((body * (0.45 + 0.75 * rays) + core) * guard, 0.0, 1.0)
        atlas[cy : cy + cell, cx : cx + cell] = frame
    return atlas


def _draw_bolt_segment(xx: np.ndarray, yy: np.ndarray, p0: Tuple[float, float], p1: Tuple[float, float], width: float) -> np.ndarray:
    """Signed-distance-based crisp lightning segment with hot core and soft halo."""
    ax, ay = p0
    bx, by = p1
    dx, dy = bx - ax, by - ay
    denom = max(dx * dx + dy * dy, 1e-6)
    t = np.clip(((xx - ax) * dx + (yy - ay) * dy) / denom, 0.0, 1.0)
    px = ax + t * dx
    py = ay + t * dy
    d = np.sqrt((xx - px) ** 2 + (yy - py) ** 2)
    core = np.exp(-((d / width) ** 2) * 2.4)
    halo = np.exp(-((d / (width * 2.8)) ** 2)) * 0.42
    return np.clip(core + halo, 0.0, 1.0)


def make_flipbook_lightning_4x4(size: int = 512, seed: int = 305) -> np.ndarray:
    """4x4 procedural jagged lightning bolt atlas for UBER_FB random-frame flicker."""
    rng = np.random.default_rng(seed)
    cell = size // 4
    atlas = np.zeros((size, size), dtype=np.float32)
    gx = np.linspace(-1.0, 1.0, cell, dtype=np.float32)
    gy = np.linspace(0.0, 1.0, cell, dtype=np.float32)
    xx, yy = np.meshgrid(gx, gy)
    # Clean border fade so atlas cells never bleed into neighbours
    guard_x = (1.0 - _smoothstep(0.76, 0.94, np.abs(xx)))
    guard_y = _smoothstep(0.03, 0.14, yy) * (1.0 - _smoothstep(0.86, 0.97, yy))
    guard = guard_x * guard_y

    for idx in range(16):
        cx = (idx % 4) * cell
        cy = (idx // 4) * cell
        frame = np.zeros((cell, cell), dtype=np.float32)
        # Main jagged vertical trunk with 6-8 sharp vertices
        segs = int(rng.integers(6, 9))
        pts: List[Tuple[float, float]] = [(float(rng.uniform(-0.18, 0.18)), 0.06)]
        for si in range(1, segs):
            fy = 0.06 + (0.88 * si) / segs
            fx = float(rng.uniform(-0.48, 0.48))
            pts.append((fx, fy))
        pts.append((float(rng.uniform(-0.18, 0.18)), 0.94))
        w_main = float(rng.uniform(0.042, 0.062))
        for si in range(len(pts) - 1):
            frame = np.maximum(frame, _draw_bolt_segment(xx, yy, pts[si], pts[si + 1], w_main))
        # 2-3 sharp forked side-branches
        n_branches = int(rng.integers(2, 4))
        for _ in range(n_branches):
            bi = int(rng.integers(1, len(pts) - 1))
            bx0, by0 = pts[bi]
            side = -1.0 if (bx0 > 0.0 and rng.random() < 0.7) or rng.random() < 0.5 else 1.0
            bx1 = float(np.clip(bx0 + side * rng.uniform(0.22, 0.45), -0.82, 0.82))
            by1 = float(np.clip(by0 + rng.uniform(0.08, 0.22), 0.1, 0.92))
            bx2 = float(np.clip(bx1 + side * rng.uniform(0.10, 0.26), -0.86, 0.86))
            by2 = float(np.clip(by1 + rng.uniform(0.05, 0.16), 0.1, 0.94))
            frame = np.maximum(frame, _draw_bolt_segment(xx, yy, (bx0, by0), (bx1, by1), w_main * 0.62) * 0.85)
            frame = np.maximum(frame, _draw_bolt_segment(xx, yy, (bx1, by1), (bx2, by2), w_main * 0.42) * 0.65)
        atlas[cy : cy + cell, cx : cx + cell] = np.clip(frame * guard, 0.0, 1.0)
    return atlas


def make_ramp_from_palette(palette: Dict[str, str], width: int = 256, height: int = 4) -> np.ndarray:
    """Build a smooth 1D colour ramp (256x4 RGBA) from dark -> body -> mid -> core -> hot."""
    stops: List[Tuple[float, Tuple[float, float, float]]] = [
        (0.00, _hex_to_rgb(palette.get("dark", "#1A1A1A"))),
        (0.24, _hex_to_rgb(palette.get("body", palette.get("mid", "#888888")))),
        (0.54, _hex_to_rgb(palette.get("mid", "#BBBBBB"))),
        (0.82, _hex_to_rgb(palette.get("core", "#EEEEEE"))),
        (1.00, _hex_to_rgb(palette.get("hot", "#FFFFFF"))),
    ]
    u = np.linspace(0.0, 1.0, width, dtype=np.float32)
    row = np.zeros((width, 4), dtype=np.float32)
    row[:, 3] = 1.0
    for i in range(len(stops) - 1):
        u0, c0 = stops[i]
        u1, c1 = stops[i + 1]
        mask = (u >= u0) & (u <= u1 if i == len(stops) - 2 else u < u1)
        t = (u[mask] - u0) / max(u1 - u0, 1e-6)
        for ch in range(3):
            row[mask, ch] = c0[ch] * (1.0 - t) + c1[ch] * t
    return np.tile(row[None, :, :], (height, 1, 1))


def generate_all(out_dir: Path = OUT_DIR) -> Dict[str, dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    ramps_dir = out_dir / "ramps"
    ramps_dir.mkdir(parents=True, exist_ok=True)

    receipts: List[dict] = []

    # 1. Tileable noises
    n_cell = make_noise_cellular(256, 101)
    n_perl = make_noise_perlin(256, 102)
    n_smoo = make_noise_smooth(256, 103)
    n_cont = make_noise_contrasted(256, 104)

    for fname, arr, seed, desc in [
        ("noise_cellular.png", n_cell, 101, "Tileable 2-octave inverted Worley cellular noise (256x256)"),
        ("noise_perlin.png", n_perl, 102, "Tileable 4-octave periodic Perlin FBM noise (256x256)"),
        ("noise_smooth.png", n_smoo, 103, "Tileable 3-octave smooth value noise (256x256)"),
        ("noise_contrasted.png", n_cont, 104, "Tileable high-contrast toon dissolve noise (256x256)"),
    ]:
        h = _save_gray(out_dir / fname, arr)
        receipts.append({"file": fname, "seed": seed, "size": "256x256", "desc": desc, "sha256": h})

    packed = np.stack([n_perl, n_cell, n_smoo, n_cont], axis=-1)
    h_pack = _save_rgba(out_dir / "noise_packed.png", packed)
    receipts.append({
        "file": "noise_packed.png",
        "seed": "101-104",
        "size": "256x256",
        "desc": "RGBA channel pack: R=perlin, G=cellular, B=smooth, A=contrasted",
        "sha256": h_pack,
    })

    # 2. Masks & shapes
    for fname, arr, seed, sz, desc in [
        ("mask_radial.png", make_mask_radial(256), 201, "256x256", "Smooth radial disc mask"),
        ("mask_edge.png", make_mask_edge(256), 202, "256x256", "Crisp annular ring/edge mask"),
        ("mask_ring_soft.png", make_mask_ring_soft(256), 203, "256x256", "Horizontal shock-band strip mask"),
        ("mask_slash_arc.png", make_mask_slash_arc(256), 204, "256x256", "Curved tapered crescent slash mask"),
        ("mask_trail.png", make_mask_trail(256), 205, "256x256", "Longitudinal tapered trail strip mask"),
        ("ember_stretched.png", make_ember_stretched(128), 301, "128x128", "Stretched directional ember spark"),
        ("glow_dot.png", make_glow_dot(128), 302, "128x128", "Hot-core radial glow dot"),
        ("star_core.png", make_star_core(128), 303, "128x128", "Crisp 4-point crit/impact star core"),
        ("flipbook_sparks_2x2.png", make_flipbook_sparks_2x2(256, 304), 304, "256x256", "2x2 procedural spark burst flipbook"),
        ("flipbook_lightning_4x4.png", make_flipbook_lightning_4x4(512, 305), 305, "512x512", "4x4 procedural jagged lightning bolt flipbook (UBER_FB)"),
    ]:
        h = _save_gray(out_dir / fname, arr)
        receipts.append({"file": fname, "seed": seed, "size": sz, "desc": desc, "sha256": h})

    # 3. Element 1D colour ramps from data/vfx_styles_v1.json palettes
    styles = json.loads(STYLES_PATH.read_text(encoding="utf-8"))
    elements = styles.get("elements", {})
    ramp_count = 0

    for el_name, el_data in elements.items():
        pal = el_data.get("palette", {})
        ramp = make_ramp_from_palette(pal)
        rel = f"ramps/ramp_{el_name}.png"
        h = _save_rgba(out_dir / rel, ramp)
        receipts.append({
            "file": rel,
            "seed": f"palette:{el_name}",
            "size": "256x4",
            "desc": f"1D element colour ramp from vfx_styles_v1.json elements.{el_name}.palette",
            "sha256": h,
        })
        ramp_count += 1

    for rune_alias, target_el in RUNE_ELEMENT_ALIASES.items():
        if rune_alias in elements:
            continue
        pal = elements.get(target_el, {}).get("palette", {})
        ramp = make_ramp_from_palette(pal)
        rel = f"ramps/ramp_{rune_alias}.png"
        h = _save_rgba(out_dir / rel, ramp)
        receipts.append({
            "file": rel,
            "seed": f"palette:{target_el}",
            "size": "256x4",
            "desc": f"1D rune-family ramp ({rune_alias} -> elements.{target_el}.palette)",
            "sha256": h,
        })
        ramp_count += 1

    # Neutral white-gold crit core ramp
    crit_pal = {"dark": "#4A3214", "body": "#FFB838", "mid": "#FFE080", "core": "#FFF6D6", "hot": "#FFFFFF"}
    h_crit = _save_rgba(out_dir / "ramps/ramp_crit.png", make_ramp_from_palette(crit_pal))
    receipts.append({
        "file": "ramps/ramp_crit.png",
        "seed": "palette:crit",
        "size": "256x4",
        "desc": "1D neutral white-gold critical hit core ramp",
        "sha256": h_crit,
    })
    ramp_count += 1

    # Neutral luminance ramp (for per-instance vertex-coloured GPU ember batches)
    lum_pal = {"dark": "#525252", "body": "#8C8C8C", "mid": "#C8C8C8", "core": "#EFEFEF", "hot": "#FFFFFF"}
    h_lum = _save_rgba(out_dir / "ramps/ramp_luminance.png", make_ramp_from_palette(lum_pal))
    receipts.append({
        "file": "ramps/ramp_luminance.png",
        "seed": "palette:luminance",
        "size": "256x4",
        "desc": "1D neutral luminance ramp for vertex-coloured GPU ember batch",
        "sha256": h_lum,
    })
    ramp_count += 1

    lines = [
        "# VFX Texture & Ramp Kit",
        "",
        f"Generated procedurally by `tools/vfx/texture_kit.py` (`{GENERATOR_VERSION}`).",
        "100% original procedural textures and colour ramps sourced from `data/vfx_styles_v1.json` palettes.",
        "No external or third-party textures were copied or converted.",
        "",
        f"Totals: {len(receipts)} files ({len(receipts) - ramp_count} noises/masks/shapes + {ramp_count} 1D colour ramps).",
        "",
        "| File | Seed / Source | Size | Description | SHA-256 (prefix) |",
        "|---|---|---|---|---|",
    ]
    for r in receipts:
        lines.append(f"| `{r['file']}` | `{r['seed']}` | {r['size']} | {r['desc']} | `{r['sha256'][:16]}` |")
    lines.append("")
    (out_dir / "README.md").write_text("\n".join(lines), encoding="utf-8")
    return {"total": len(receipts), "ramps": ramp_count, "receipts": receipts}


if __name__ == "__main__":
    summary = generate_all()
    print(json.dumps({"total": summary["total"], "ramps": summary["ramps"]}, indent=2))
