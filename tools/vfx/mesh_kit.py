#!/usr/bin/env python3
"""Procedural VFX mesh-particle kit generator (pure Python -> glTF 2.0 .glb).

Generates seven clean, unit-bounded, UV-mapped VFX meshes from scratch for
RuneCraft's uber dissolve/ramp particle shader and screen-distortion ring:
  - shock_ring_band.glb  flared shockwave band (horizontal r <= 1.0, y in [0, 0.48])
  - thin_ring.glb        flat horizontal annular ring (r in [0.76, 1.0], y = 0)
  - ico_sphere.glb       subdivided icosphere with seam-safe spherical UVs (r = 1.0)
  - cone.glb             tapered burst/muzzle cone (y in [0, 1.0], r <= 0.72)
  - ground_disc.glb      optimized radial ground disc / opti-circle (r = 1.0, y = 0)
  - twisted_curve.glb    three helical energy ribbons rising along +Y (r <= 0.88, y in [0, 1.0])
  - fake_trail_strip.glb crossed 2-plane tapered trail strip along +Z (z in [0, 1.0], half-w <= 0.45)

Licence: 100% original procedural geometry written for RuneCraft. No external assets.
"""
from __future__ import annotations

import hashlib
import json
import math
import struct
from pathlib import Path
from typing import Dict, List, Sequence, Tuple

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "vfx" / "mesh_kit"
SEED_TAG = "runecraft-mesh-kit-v1"

Vec3 = Tuple[float, float, float]
Vec2 = Tuple[float, float]


def _v_sub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _v_cross(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def _v_norm(v: Vec3) -> Vec3:
    l = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if l < 1e-8:
        return (0.0, 1.0, 0.0)
    return (v[0] / l, v[1] / l, v[2] / l)


def _build_glb(
    name: str,
    positions: Sequence[Vec3],
    normals: Sequence[Vec3],
    uvs: Sequence[Vec2],
    indices: Sequence[int],
) -> bytes:
    """Pack a single-primitive triangle mesh into a valid binary glTF 2.0 (.glb)."""
    assert len(positions) == len(normals) == len(uvs)
    assert len(indices) % 3 == 0 and len(indices) > 0
    assert len(positions) < 65535

    pos_bytes = bytearray()
    nrm_bytes = bytearray()
    uv_bytes = bytearray()
    idx_bytes = bytearray()

    min_p = [float("inf"), float("inf"), float("inf")]
    max_p = [float("-inf"), float("-inf"), float("-inf")]

    for p in positions:
        for i in range(3):
            if p[i] < min_p[i]:
                min_p[i] = p[i]
            if p[i] > max_p[i]:
                max_p[i] = p[i]
        pos_bytes += struct.pack("<3f", p[0], p[1], p[2])

    for n in normals:
        nn = _v_norm(n)
        nrm_bytes += struct.pack("<3f", nn[0], nn[1], nn[2])

    for uv in uvs:
        uv_bytes += struct.pack("<2f", uv[0], uv[1])

    for idx in indices:
        idx_bytes += struct.pack("<H", idx)
    while len(idx_bytes) % 4 != 0:
        idx_bytes += b"\x00"

    off_pos = 0
    off_nrm = off_pos + len(pos_bytes)
    off_uv = off_nrm + len(nrm_bytes)
    off_idx = off_uv + len(uv_bytes)
    bin_blob = bytes(pos_bytes + nrm_bytes + uv_bytes + idx_bytes)
    bin_pad = (4 - (len(bin_blob) % 4)) % 4
    bin_blob += b"\x00" * bin_pad

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": f"RuneCraft tools/vfx/mesh_kit.py ({SEED_TAG})",
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": name, "mesh": 0}],
        "meshes": [
            {
                "name": name,
                "primitives": [
                    {
                        "attributes": {
                            "POSITION": 0,
                            "NORMAL": 1,
                            "TEXCOORD_0": 2,
                        },
                        "indices": 3,
                        "mode": 4,
                    }
                ],
            }
        ],
        "buffers": [{"byteLength": len(bin_blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": off_pos, "byteLength": len(pos_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_nrm, "byteLength": len(nrm_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_uv, "byteLength": len(uv_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_idx, "byteLength": len(indices) * 2, "target": 34963},
        ],
        "accessors": [
            {
                "bufferView": 0,
                "componentType": 5126,
                "count": len(positions),
                "type": "VEC3",
                "min": [round(x, 6) for x in min_p],
                "max": [round(x, 6) for x in max_p],
            },
            {
                "bufferView": 1,
                "componentType": 5126,
                "count": len(normals),
                "type": "VEC3",
            },
            {
                "bufferView": 2,
                "componentType": 5126,
                "count": len(uvs),
                "type": "VEC2",
            },
            {
                "bufferView": 3,
                "componentType": 5123,
                "count": len(indices),
                "type": "SCALAR",
                "min": [0],
                "max": [len(positions) - 1],
            },
        ],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_pad = (4 - (len(json_bytes) % 4)) % 4
    json_bytes += b" " * json_pad

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_blob)
    header = struct.pack("<3I", 0x46546C67, 2, total_len)
    chunk0 = struct.pack("<2I", len(json_bytes), 0x4E4F534A) + json_bytes
    chunk1 = struct.pack("<2I", len(bin_blob), 0x004E4942) + bin_blob
    return header + chunk0 + chunk1


def make_shock_ring_band(segments: int = 32, rings: int = 4) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Flared cylindrical shockwave wall. Outer radius strictly <= 1.0."""
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []
    # Profile from ground rim (v=0) rising and curving slightly inward (v=1)
    height = 0.48
    for r in range(rings + 1):
        v = r / rings
        # Gentle outward bulge near bottom, tapered shoulder at top; strictly <= 1.0
        radius = 0.78 + 0.22 * math.sin(v * math.pi * 0.65) - 0.14 * (v * v)
        radius = min(radius, 1.0)
        y = v * height
        for s in range(segments + 1):
            u = s / segments
            ang = u * math.tau
            ca, sa = math.cos(ang), math.sin(ang)
            positions.append((ca * radius, y, sa * radius))
            normals.append(_v_norm((ca, 0.32 * v, sa)))
            uvs.append((u, v))
    stride = segments + 1
    for r in range(rings):
        for s in range(segments):
            a = r * stride + s
            b = a + 1
            c = a + stride
            d = c + 1
            indices.extend([a, c, b, b, c, d])
    return positions, normals, uvs, indices


def make_thin_ring(segments: int = 36, inner_r: float = 0.76, outer_r: float = 1.0) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Flat horizontal annular ring in XZ plane. Strictly <= 1.0."""
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []
    for row, rad in enumerate((inner_r, outer_r)):
        v = float(row)
        for s in range(segments + 1):
            u = s / segments
            ang = u * math.tau
            positions.append((math.cos(ang) * rad, 0.0, math.sin(ang) * rad))
            normals.append((0.0, 1.0, 0.0))
            uvs.append((u, v))
    stride = segments + 1
    for s in range(segments):
        a = s
        b = s + 1
        c = stride + s
        d = stride + s + 1
        indices.extend([a, b, c, b, d, c])
    return positions, normals, uvs, indices


def make_ico_sphere(subdivisions: int = 2) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Unit-radius subdivided icosahedron with seam-clean spherical UVs."""
    phi = (1.0 + math.sqrt(5.0)) * 0.5
    raw_verts: List[Vec3] = [
        _v_norm((-1, phi, 0)), _v_norm((1, phi, 0)), _v_norm((-1, -phi, 0)), _v_norm((1, -phi, 0)),
        _v_norm((0, -1, phi)), _v_norm((0, 1, phi)), _v_norm((0, -1, -phi)), _v_norm((0, 1, -phi)),
        _v_norm((phi, 0, -1)), _v_norm((phi, 0, 1)), _v_norm((-phi, 0, -1)), _v_norm((-phi, 0, 1)),
    ]
    tris: List[Tuple[int, int, int]] = [
        (0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11),
        (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
        (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9),
        (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1),
    ]

    for _ in range(subdivisions):
        mid_cache: Dict[Tuple[int, int], int] = {}
        next_tris: List[Tuple[int, int, int]] = []

        def midpoint(i0: int, i1: int) -> int:
            key = (i0, i1) if i0 < i1 else (i1, i0)
            if key in mid_cache:
                return mid_cache[key]
            a, b = raw_verts[i0], raw_verts[i1]
            m = _v_norm(((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5, (a[2] + b[2]) * 0.5))
            idx = len(raw_verts)
            raw_verts.append(m)
            mid_cache[key] = idx
            return idx

        for a, b, c in tris:
            ab = midpoint(a, b)
            bc = midpoint(b, c)
            ca = midpoint(c, a)
            next_tris.extend([(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)])
        tris = next_tris

    # Duplicate vertices per seam-crossing triangle to prevent UV wrap stretch
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []

    def sph_uv(v: Vec3) -> Vec2:
        u = math.atan2(v[2], v[0]) / math.tau + 0.5
        vv = math.asin(max(-1.0, min(1.0, v[1]))) / math.pi + 0.5
        return (u, vv)

    for a, b, c in tris:
        va, vb, vc = raw_verts[a], raw_verts[b], raw_verts[c]
        ua, ub, uc = sph_uv(va), sph_uv(vb), sph_uv(vc)
        us = [ua[0], ub[0], uc[0]]
        if max(us) - min(us) > 0.5:
            ua = (ua[0] + 1.0 if ua[0] < 0.5 else ua[0], ua[1])
            ub = (ub[0] + 1.0 if ub[0] < 0.5 else ub[0], ub[1])
            uc = (uc[0] + 1.0 if uc[0] < 0.5 else uc[0], uc[1])
        base = len(positions)
        positions.extend([va, vb, vc])
        normals.extend([va, vb, vc])
        uvs.extend([ua, ub, uc])
        indices.extend([base, base + 1, base + 2])
    return positions, normals, uvs, indices


def make_cone(segments: int = 24, rings: int = 4) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Open tapered burst/muzzle cone rising along +Y (tip at y=0, open rim at y=1.0)."""
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []
    r_base = 0.08
    r_top = 0.72
    for r in range(rings + 1):
        v = r / rings
        rad = r_base + (r_top - r_base) * (v ** 0.85)
        y = v
        for s in range(segments + 1):
            u = s / segments
            ang = u * math.tau
            ca, sa = math.cos(ang), math.sin(ang)
            positions.append((ca * rad, y, sa * rad))
            normals.append(_v_norm((ca, -0.55, sa)))
            uvs.append((u, v))
    stride = segments + 1
    for r in range(rings):
        for s in range(segments):
            a = r * stride + s
            b = a + 1
            c = a + stride
            d = c + 1
            indices.extend([a, c, b, b, c, d])
    return positions, normals, uvs, indices


def make_ground_disc(segments: int = 24) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Optimized circular ground disc (opti-circle) with planar UV [0..1]x[0..1], r = 1.0."""
    positions: List[Vec3] = [(0.0, 0.0, 0.0)]
    normals: List[Vec3] = [(0.0, 1.0, 0.0)]
    uvs: List[Vec2] = [(0.5, 0.5)]
    indices: List[int] = []
    # Two rings (0.52 and 1.0) give smooth radial falloff with minimal vertices
    ring_radii = (0.52, 1.0)
    for rad in ring_radii:
        for s in range(segments):
            ang = (s / segments) * math.tau
            x = math.cos(ang) * rad
            z = math.sin(ang) * rad
            positions.append((x, 0.0, z))
            normals.append((0.0, 1.0, 0.0))
            uvs.append((0.5 + 0.5 * x, 0.5 + 0.5 * z))
    # Inner fan
    for s in range(segments):
        nxt = (s + 1) % segments
        indices.extend([0, 1 + nxt, 1 + s])
    # Outer ring
    r0 = 1
    r1 = 1 + segments
    for s in range(segments):
        nxt = (s + 1) % segments
        indices.extend([r0 + s, r0 + nxt, r1 + s, r0 + nxt, r1 + nxt, r1 + s])
    return positions, normals, uvs, indices


def make_twisted_curve(strands: int = 3, steps: int = 18) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Three helical energy ribbons twisting upward around +Y (r <= 0.88, y in [0, 1.0])."""
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []
    for k in range(strands):
        phase = (k / strands) * math.tau
        base = len(positions)
        for i in range(steps + 1):
            t = i / steps
            ang = phase + t * math.pi * 1.45
            rad = 0.24 + 0.56 * math.sin(t * math.pi * 0.82)
            y = t
            width = 0.15 * math.sin(t * math.pi) + 0.025
            ca, sa = math.cos(ang), math.sin(ang)
            # Tilt ribbon slightly outward so it reads cleanly at 45 deg pitch
            cx, cy, cz = ca * rad, y, sa * rad
            # Cross-ribbon offset in radial + vertical plane
            rx, ry, rz = ca * width * 0.55, width * 0.82, sa * width * 0.55
            p0 = (cx - rx, max(0.0, cy - ry * 0.5), cz - rz)
            p1 = (cx + rx, min(1.0, cy + ry * 0.5), cz + rz)
            # Clamp horizontal radius strictly <= 0.88
            for p in (p0, p1):
                hr = math.hypot(p[0], p[2])
                if hr > 0.88:
                    sc = 0.88 / hr
                    p = (p[0] * sc, p[1], p[2] * sc)
                positions.append(p)
                normals.append(_v_norm((ca, 0.35, sa)))
            uvs.append((t, 0.0))
            uvs.append((t, 1.0))
        for i in range(steps):
            a = base + i * 2
            b = a + 1
            c = a + 2
            d = a + 3
            indices.extend([a, b, c, b, d, c])
    return positions, normals, uvs, indices


def make_fake_trail_strip(steps: int = 8) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    """Crossed 2-plane tapered trail strip along +Z (z in [0, 1.0], half-width <= 0.45)."""
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []
    for plane in range(2):
        base = len(positions)
        for i in range(steps + 1):
            t = i / steps
            z = t
            hw = 0.42 * (1.0 - 0.82 * (t ** 1.25))
            if plane == 0:
                p0, p1 = (-hw, 0.0, z), (hw, 0.0, z)
                nrm = (0.0, 1.0, 0.0)
            else:
                p0, p1 = (0.0, -hw, z), (0.0, hw, z)
                nrm = (1.0, 0.0, 0.0)
            positions.extend([p0, p1])
            normals.extend([nrm, nrm])
            uvs.extend([(t, 0.0), (t, 1.0)])
        for i in range(steps):
            a = base + i * 2
            b = a + 1
            c = a + 2
            d = a + 3
            indices.extend([a, b, c, b, d, c])
    return positions, normals, uvs, indices


GENERATORS = {
    "shock_ring_band": make_shock_ring_band,
    "thin_ring": make_thin_ring,
    "ico_sphere": make_ico_sphere,
    "cone": make_cone,
    "ground_disc": make_ground_disc,
    "twisted_curve": make_twisted_curve,
    "fake_trail_strip": make_fake_trail_strip,
}


def generate_all(out_dir: Path = OUT_DIR) -> Dict[str, dict]:
    out_dir.mkdir(parents=True, exist_ok=True)
    receipts: Dict[str, dict] = {}
    for name, fn in GENERATORS.items():
        positions, normals, uvs, indices = fn()
        blob = _build_glb(name, positions, normals, uvs, indices)
        out_path = out_dir / f"{name}.glb"
        out_path.write_bytes(blob)
        max_xz = max(math.hypot(p[0], p[2]) for p in positions)
        min_y = min(p[1] for p in positions)
        max_y = max(p[1] for p in positions)
        receipts[name] = {
            "file": f"{name}.glb",
            "vertices": len(positions),
            "triangles": len(indices) // 3,
            "bytes": len(blob),
            "max_xz_radius": round(max_xz, 4),
            "y_range": [round(min_y, 4), round(max_y, 4)],
            "sha256": hashlib.sha256(blob).hexdigest(),
        }

    lines = [
        "# VFX Mesh-Particle Kit",
        "",
        f"Generated procedurally by `tools/vfx/mesh_kit.py` (`{SEED_TAG}`).",
        "100% original procedural geometry — no external or third-party assets.",
        "",
        "| Mesh | Vertices | Triangles | Max XZ Radius | Y Range | Bytes | SHA-256 (prefix) |",
        "|---|---:|---:|---:|---|---:|---|",
    ]
    for name, r in receipts.items():
        lines.append(
            f"| `{r['file']}` | {r['vertices']} | {r['triangles']} | "
            f"{r['max_xz_radius']:.4f} | [{r['y_range'][0]:.2f}, {r['y_range'][1]:.2f}] | "
            f"{r['bytes']} | `{r['sha256'][:16]}` |"
        )
    lines.append("")
    (out_dir / "README.md").write_text("\n".join(lines), encoding="utf-8")
    return receipts


if __name__ == "__main__":
    info = generate_all()
    print(json.dumps(info, indent=2))
