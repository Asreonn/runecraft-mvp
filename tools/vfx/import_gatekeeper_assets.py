#!/usr/bin/env python3
"""Import Gravity Lagoon's original Gatekeeper VFX textures and convert OBJ meshes to GLB.

Source: production/vfx_sources/gatekeeper/{textures,meshes}/ (friend's original assets only;
zero Unity Asset Store files).
Destination: assets/vfx/gatekeeper/{textures,meshes}/ + RECEIPTS.json + RECEIPTS.tsv.

Each OBJ mesh is converted to binary glTF 2.0 (.glb) preserving exact aspect ratio,
normals, and UV0, uniformly normalized so its horizontal XZ radius (or max radial half-extent
for flat-Z strips like FakeTrail_02) is 1.0 unit — matching RuneCraft's unit-radius VFX kit.
"""
from __future__ import annotations

import hashlib
import json
import math
import shutil
import struct
from pathlib import Path
from typing import Dict, List, Sequence, Tuple

ROOT = Path(__file__).resolve().parents[2]
SRC_ROOT = ROOT / "production" / "vfx_sources" / "gatekeeper"
DST_ROOT = ROOT / "assets" / "vfx" / "gatekeeper"

LICENCE_NOTE = "Gatekeeper — friend's permission via the user, 2026-12-03"
TEXTURE_GROUPS = [
    "FlamesMV",
    "Embers",
    "Flares",
    "Dots",
    "Noises",
    "HPNoises",
    "Masks",
    "Ramps",
    "RampsVFX",
    "RampsGenerated",
]

Vec3 = Tuple[float, float, float]
Vec2 = Tuple[float, float]


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def _norm3(v: Vec3) -> Vec3:
    l = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if l < 1e-8:
        return (0.0, 1.0, 0.0)
    return (v[0] / l, v[1] / l, v[2] / l)


def _sub3(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _cross3(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def parse_obj(path: Path) -> Tuple[List[Vec3], List[Vec3], List[Vec2], List[int]]:
    raw_v: List[Vec3] = []
    raw_vn: List[Vec3] = []
    raw_vt: List[Vec2] = []
    faces: List[List[Tuple[int, int, int]]] = []

    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        tag = parts[0]
        if tag == "v" and len(parts) >= 4:
            raw_v.append((float(parts[1]), float(parts[2]), float(parts[3])))
        elif tag == "vn" and len(parts) >= 4:
            raw_vn.append(_norm3((float(parts[1]), float(parts[2]), float(parts[3]))))
        elif tag == "vt" and len(parts) >= 3:
            # Flip V from OBJ (bottom-left origin) to glTF (top-left origin) so UV matches PNG orientation.
            raw_vt.append((float(parts[1]), 1.0 - float(parts[2])))
        elif tag == "f" and len(parts) >= 4:
            poly: List[Tuple[int, int, int]] = []
            for tok in parts[1:]:
                bits = tok.split("/")
                vi = int(bits[0]) - 1 if bits[0] else -1
                ti = int(bits[1]) - 1 if len(bits) > 1 and bits[1] else -1
                ni = int(bits[2]) - 1 if len(bits) > 2 and bits[2] else -1
                if vi < 0:
                    vi += len(raw_v)
                if len(bits) > 1 and bits[1] and ti < 0:
                    ti += len(raw_vt)
                if len(bits) > 2 and bits[2] and ni < 0:
                    ni += len(raw_vn)
                poly.append((vi, ti, ni))
            faces.append(poly)

    # Deduplicate (vi, ti, ni) corners into indexed vertex buffer
    vmap: Dict[Tuple[int, int, int], int] = {}
    positions: List[Vec3] = []
    normals: List[Vec3] = []
    uvs: List[Vec2] = []
    indices: List[int] = []
    needs_normals = False

    for poly in faces:
        # Fan-triangulate polygons
        for i in range(1, len(poly) - 1):
            tri = (poly[0], poly[i], poly[i + 1])
            for key in tri:
                if key not in vmap:
                    vi, ti, ni = key
                    vmap[key] = len(positions)
                    positions.append(raw_v[vi])
                    if 0 <= ti < len(raw_vt):
                        uvs.append(raw_vt[ti])
                    else:
                        uvs.append((0.0, 0.0))
                    if 0 <= ni < len(raw_vn):
                        normals.append(raw_vn[ni])
                    else:
                        normals.append((0.0, 0.0, 0.0))
                        needs_normals = True
                indices.append(vmap[key])

    if needs_normals:
        acc = [[0.0, 0.0, 0.0] for _ in positions]
        for i in range(0, len(indices), 3):
            ia, ib, ic = indices[i], indices[i + 1], indices[i + 2]
            fn = _cross3(_sub3(positions[ib], positions[ia]), _sub3(positions[ic], positions[ia]))
            for idx in (ia, ib, ic):
                acc[idx][0] += fn[0]
                acc[idx][1] += fn[1]
                acc[idx][2] += fn[2]
        normals = [_norm3((a[0], a[1], a[2])) for a in acc]

    return positions, normals, uvs, indices


def normalize_mesh(name: str, positions: List[Vec3]) -> Tuple[List[Vec3], float]:
    """Uniformly normalize mesh so max horizontal XZ radius is 1.0 (preserving exact aspect ratio)."""
    max_r_xz = max((math.hypot(p[0], p[2]) for p in positions), default=1.0)
    if max_r_xz < 1e-5:
        max_r_xz = max((math.sqrt(p[0] ** 2 + p[1] ** 2 + p[2] ** 2) for p in positions), default=1.0)
    # FakeTrail_02 is a vertical strip along Y (X in [-0.47, 0.47], Y in [0.12, 1.86]): normalize by max abs Y/2
    if name == "FakeTrail_02":
        ys = [p[1] for p in positions]
        span = max(max(abs(y) for y in ys), max_r_xz, 1e-5)
        scale = 1.0 / span
    else:
        scale = 1.0 / max_r_xz
    out = [(p[0] * scale, p[1] * scale, p[2] * scale) for p in positions]
    return out, scale


def build_glb(
    name: str,
    positions: Sequence[Vec3],
    normals: Sequence[Vec3],
    uvs: Sequence[Vec2],
    indices: Sequence[int],
) -> bytes:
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
        nn = _norm3(n)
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
    bin_blob += b"\x00" * ((4 - (len(bin_blob) % 4)) % 4)

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "RuneCraft tools/vfx/import_gatekeeper_assets.py",
            "copyright": LICENCE_NOTE,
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
    json_bytes += b" " * ((4 - (len(json_bytes) % 4)) % 4)

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_blob)
    header = struct.pack("<3I", 0x46546C67, 2, total_len)
    chunk_json = struct.pack("<2I", len(json_bytes), 0x4E4F534A) + json_bytes
    chunk_bin = struct.pack("<2I", len(bin_blob), 0x004E4942) + bin_blob
    return header + chunk_json + chunk_bin


def main() -> None:
    receipts: List[Dict[str, object]] = []

    # 1. Copy friend's textures (excluding MatCaps for now if unused, keeping clean group layout)
    tex_src_root = SRC_ROOT / "textures"
    tex_dst_root = DST_ROOT / "textures"
    tex_count = 0
    for group in TEXTURE_GROUPS:
        g_src = tex_src_root / group
        if not g_src.is_dir():
            continue
        g_dst = tex_dst_root / group
        g_dst.mkdir(parents=True, exist_ok=True)
        for src in sorted(g_src.glob("*.png")):
            dst = g_dst / src.name
            shutil.copy2(src, dst)
            tex_count += 1
            receipts.append({
                "kind": "texture",
                "group": group,
                "source": str(src.relative_to(ROOT)),
                "dest": str(dst.relative_to(ROOT)),
                "sha256": sha256_file(dst),
                "bytes": dst.stat().st_size,
                "licence": LICENCE_NOTE,
            })

    # 2. Convert all 20 Gatekeeper OBJ meshes to GLB
    mesh_src_root = SRC_ROOT / "meshes"
    mesh_dst_root = DST_ROOT / "meshes"
    mesh_dst_root.mkdir(parents=True, exist_ok=True)
    mesh_count = 0
    for src in sorted(mesh_src_root.glob("*.obj")):
        name = src.stem
        pos, nrm, uvs, idx = parse_obj(src)
        pos_norm, norm_scale = normalize_mesh(name, pos)
        glb_bytes = build_glb(name, pos_norm, nrm, uvs, idx)
        dst = mesh_dst_root / f"{name}.glb"
        dst.write_bytes(glb_bytes)
        mesh_count += 1
        max_r_xz = max(math.hypot(p[0], p[2]) for p in pos_norm)
        ys = [p[1] for p in pos_norm]
        receipts.append({
            "kind": "mesh",
            "name": name,
            "source": str(src.relative_to(ROOT)),
            "dest": str(dst.relative_to(ROOT)),
            "source_sha256": sha256_file(src),
            "sha256": sha256_file(dst),
            "bytes": dst.stat().st_size,
            "vertices": len(pos_norm),
            "triangles": len(idx) // 3,
            "norm_scale": round(norm_scale, 6),
            "max_r_xz": round(max_r_xz, 4),
            "y_bounds": [round(min(ys), 4), round(max(ys), 4)],
            "licence": LICENCE_NOTE,
        })

    # 3. Write provenance receipts (JSON + one-line-per-asset TSV)
    receipt_json = DST_ROOT / "RECEIPTS.json"
    receipt_json.write_text(
        json.dumps(
            {
                "schema": "runecraft.gatekeeper_vfx_receipts.v1",
                "licence": LICENCE_NOTE,
                "textures": tex_count,
                "meshes": mesh_count,
                "assets": receipts,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    lines = ["source\tdest\tsha256\tlicence"]
    for r in receipts:
        lines.append(f"{r['source']}\t{r['dest']}\t{r['sha256']}\t{r['licence']}")
    (DST_ROOT / "RECEIPTS.tsv").write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(f"Imported {tex_count} textures and converted {mesh_count} meshes into {DST_ROOT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
