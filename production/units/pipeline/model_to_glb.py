#!/usr/bin/env python3
"""Asset Forge .model -> Godot GLB converter for RuneCraft tower bodies.

Parses Asset Forge .model text files and emits glTF 2.0 / GLB with vertex
colours. Procedural geometry is generated per component type, approximating
the Asset Forge block library using positions/rotations/scales from the .model.

Usage:
    python3 model_to_glb.py <input.model> <output.glb>

The .model format:
    :materials
    [name:stone;color:RGBA(r,g,b,a);...;]
    :models
    [name:;collection:Structures;type:wall;position:(x,y,z);rotation:(rx,ry,rz);scale:(sx,sy,sz);materials:mat1+mat2;]

Output GLB nodes are named <collection>_<type>_<index>. Materials map to the
tower_body.gdshader expectations: vertex colours carry the albedo; magenta
(1,0,1) vertices are detected as the rune-glow marker by the shader.
"""
from __future__ import annotations

import math
import re
import struct
import sys
from pathlib import Path
from typing import Any


# --------------------------------------------------------------------------- geometry primitives

def _cube(size: float = 1.0) -> tuple[list[float], list[float], list[int]]:
    """Unit cube centred at origin, returns (positions, normals, indices)."""
    s = size / 2.0
    verts = [
        (-s, -s, -s), (s, -s, -s), (s, s, -s), (-s, s, -s),
        (-s, -s, s), (s, -s, s), (s, s, s), (-s, s, s),
    ]
    norms = [
        (0, 0, -1), (0, 0, -1), (0, 0, -1), (0, 0, -1),   # back
        (0, 0, 1), (0, 0, 1), (0, 0, 1), (0, 0, 1),       # front
        (0, -1, 0), (0, -1, 0), (0, -1, 0), (0, -1, 0),   # bottom
        (0, 1, 0), (0, 1, 0), (0, 1, 0), (0, 1, 0),       # top
        (-1, 0, 0), (-1, 0, 0), (-1, 0, 0), (-1, 0, 0),   # left
        (1, 0, 0), (1, 0, 0), (1, 0, 0), (1, 0, 0),       # right
    ]
    # per-face vertex positions (24 unique)
    pos = []
    nrm = []
    faces = [
        (0, 1, 2, 3), (4, 5, 6, 7),   # back, front
        (0, 4, 5, 1), (2, 3, 7, 6),   # bottom, top
        (0, 4, 7, 3), (1, 5, 6, 2),   # left, right
    ]
    for fi, face in enumerate(faces):
        for vi in face:
            pos.extend(verts[vi])
            nrm.extend(norms[fi * 4:fi * 4 + 4][vi % 4] if False else norms[face.index(vi) // 4 * 4 + vi % 4])
    # fix normals: each face uses the same normal for all 4 verts
    pos = []
    nrm = []
    face_normals = [(0, 0, -1), (0, 0, 1), (0, -1, 0), (0, 1, 0), (-1, 0, 0), (1, 0, 0)]
    for fi, face in enumerate(faces):
        fn = face_normals[fi]
        for vi in face:
            pos.extend(verts[vi])
            nrm.extend(fn)
    # indices (two triangles per face)
    idx = []
    for fi in range(6):
        base = fi * 4
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])
    return pos, nrm, idx


def _cylinder(radius: float = 0.5, height: float = 1.0, segments: int = 12) -> tuple[list[float], list[float], list[int]]:
    pos = []
    nrm = []
    idx = []
    # side quads
    for i in range(segments):
        a0 = 2 * math.pi * i / segments
        a1 = 2 * math.pi * (i + 1) / segments
        x0, y0 = math.cos(a0) * radius, math.sin(a0) * radius
        x1, y1 = math.cos(a1) * radius, math.sin(a1) * radius
        # bottom & top ring
        nx0, ny0 = math.cos(a0), math.sin(a0)
        nx1, ny1 = math.cos(a1), math.sin(a1)
        # side: 4 verts per segment
        pos.extend([x0, y0, -height / 2, x1, y1, -height / 2, x1, y1, height / 2, x0, y0, height / 2])
        nrm.extend([nx0, ny0, 0] * 4)
    # top & bottom caps
    cap_base = len(pos) // 3
    pos.extend([0, 0, height / 2])
    nrm.extend([0, 0, 1])
    pos.extend([0, 0, -height / 2])
    nrm.extend([0, 0, -1])
    for i in range(segments):
        a = 2 * math.pi * i / segments
        x, y = math.cos(a) * radius, math.sin(a) * radius
        pos.extend([x, y, height / 2])
        nrm.extend([0, 0, 1])
        pos.extend([x, y, -height / 2])
        nrm.extend([0, 0, -1])
    # indices
    for i in range(segments):
        base = i * 4
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])
    # top cap triangles
    top_center = cap_base
    for i in range(segments):
        v1 = top_center + 1 + i
        v2 = top_center + 1 + (i + 1) % segments
        idx.extend([top_center, v1, v2])
    # bottom cap triangles
    bot_center = cap_base + 1 + segments
    for i in range(segments):
        v1 = bot_center + 1 + i
        v2 = bot_center + 1 + (i + 1) % segments
        idx.extend([bot_center, v2, v1])
    return pos, nrm, idx


def _cone(radius: float = 0.5, height: float = 1.0, segments: int = 12) -> tuple[list[float], list[float], list[int]]:
    pos = [0, 0, height]
    nrm = [0, 0, 1]
    base_center = len(pos) // 3
    pos.extend([0, 0, 0])
    nrm.extend([0, 0, -1])
    ring_start = len(pos) // 3
    for i in range(segments + 1):
        a = 2 * math.pi * i / segments
        x, y = math.cos(a) * radius, math.sin(a) * radius
        pos.extend([x, y, 0])
        # normal: tilted outward
        nrm.extend([math.cos(a), math.sin(a), 0.3])
    idx = []
    # side triangles
    for i in range(segments):
        idx.extend([0, ring_start + i, ring_start + i + 1])
    # base triangles
    for i in range(segments):
        idx.extend([base_center, ring_start + 1 + i, ring_start + i])
    return pos, nrm, idx


def _sphere(radius: float = 0.5, segments: int = 16) -> tuple[list[float], list[float], list[int]]:
    pos = []
    nrm = []
    idx = []
    for i in range(segments + 1):
        lat = math.pi * i / segments
        for j in range(segments + 1):
            lon = 2 * math.pi * j / segments
            x = math.sin(lat) * math.cos(lon) * radius
            y = math.cos(lat) * radius
            z = math.sin(lat) * math.sin(lon) * radius
            pos.extend([x, y, z])
            nrm.extend([x / radius, y / radius, z / radius])
    for i in range(segments):
        for j in range(segments):
            v0 = i * (segments + 1) + j
            v1 = v0 + 1
            v2 = v0 + (segments + 1)
            v3 = v2 + 1
            idx.extend([v0, v1, v2, v1, v3, v2])
    return pos, nrm, idx


def _torus(major_radius: float = 0.8, minor_radius: float = 0.2, segments: int = 16) -> tuple[list[float], list[float], list[int]]:
    pos = []
    nrm = []
    idx = []
    for i in range(segments + 1):
        a = 2 * math.pi * i / segments
        for j in range(segments + 1):
            b = 2 * math.pi * j / segments
            x = (major_radius + minor_radius * math.cos(b)) * math.cos(a)
            y = (major_radius + minor_radius * math.cos(b)) * math.sin(a)
            z = minor_radius * math.sin(b)
            nx = math.cos(b) * math.cos(a)
            ny = math.cos(b) * math.sin(a)
            nz = math.sin(b)
            pos.extend([x, y, z])
            nrm.extend([nx, ny, nz])
    for i in range(segments):
        for j in range(segments):
            v0 = i * (segments + 1) + j
            v1 = v0 + 1
            v2 = v0 + (segments + 1)
            v3 = v2 + 1
            idx.extend([v0, v2, v1, v1, v2, v3])
    return pos, nrm, idx


PRIMITIVES = {
    "cube": _cube,
    "box": _cube,
    "cylinder": _cylinder,
    "cone": _cone,
    "sphere": _sphere,
    "torus": _torus,
}


def geometry_for_type(type_name: str) -> tuple[list[float], list[float], list[int]]:
    """Choose a primitive based on the Asset Forge component type name."""
    t = type_name.lower()

    # Cylindrical / round components
    if any(k in t for k in ("wheel", "chimney", "pipe", "barrel", "cylinder", "piston", "coupling")):
        return _cylinder()
    # Conical / pointed components
    if any(k in t for k in ("roof", "spire", "cone", "point", "turret")):
        if "turret" in t:
            return _cylinder(0.6, 1.0, 10)
        return _cone()
    # Spheres / round bodies
    if any(k in t for k in ("body_round", "sphere", "orb", "ball", "round")):
        return _sphere()
    # Torus / ring components
    if any(k in t for k in ("ring", "torus", "bend", "end_round")):
        return _torus()
    # Flat / thin plates
    if any(k in t for k in ("plate", "plank", "flat", "floor", "deck")):
        return _cube(1.0)  # scaled thin by caller
    # Default: cube
    return _cube()


# --------------------------------------------------------------------------- .model parsing

def parse_colour(s: str) -> tuple[float, float, float, float]:
    m = re.match(r"RGBA\(([\d.]+),([\d.]+),([\d.]+),([\d.]+)\)", s)
    if not m:
        return (1.0, 1.0, 1.0, 1.0)
    return tuple(float(m.group(i)) for i in range(1, 5))


def parse_vec3(s: str) -> tuple[float, float, float]:
    m = re.match(r"\(([\d.\-eE]+),([\d.\-eE]+),([\d.\-eE]+)\)", s)
    if not m:
        return (0.0, 0.0, 0.0)
    return tuple(float(m.group(i)) for i in range(1, 4))


def parse_model(path: Path) -> dict[str, Any]:
    text = path.read_text()
    materials: dict[str, dict] = {}
    models: list[dict] = []

    section = None
    for line in text.splitlines():
        line = line.strip()
        if line == ":materials":
            section = "materials"
            continue
        if line == ":models":
            section = "models"
            continue
        if not line or line.startswith("#"):
            continue

        if section == "materials" and line.startswith("[name:"):
            # [name:stone;color:RGBA(...);scale:(1,1);shader:Default;mapping:0;valueA:0.35;valueB:0;]
            name_m = re.search(r"name:([^;]+)", line)
            col_m = re.search(r"color:(RGBA\([^;]*\))", line)
            mat = {}
            if name_m:
                mat["name"] = name_m.group(1).strip()
            if col_m:
                mat["color"] = parse_colour(col_m.group(1))
            else:
                mat["color"] = (1.0, 1.0, 1.0, 1.0)
            materials[mat.get("name", "_defaultMat")] = mat

        elif section == "models" and line.startswith("["):
            entry: dict[str, Any] = {}
            # name:
            nm = re.search(r"name:([^;]*)", line)
            entry["name"] = nm.group(1).strip() if nm else ""
            # collection:
            cm = re.search(r"collection:([^;]+)", line)
            entry["collection"] = cm.group(1).strip() if cm else ""
            # type:
            tm = re.search(r"type:([^;]+)", line)
            entry["type"] = tm.group(1).strip() if tm else ""
            # position:
            pm = re.search(r"position:\(([^)]*)\)", line)
            entry["position"] = parse_vec3(pm.group(1)) if pm else (0, 0, 0)
            # rotation:
            rm = re.search(r"rotation:\(([^)]*)\)", line)
            entry["rotation"] = parse_vec3(rm.group(1)) if rm else (0, 0, 0)
            # scale:
            sm = re.search(r"scale:\(([^)]*)\)", line)
            entry["scale"] = parse_vec3(sm.group(1)) if sm else (1, 1, 1)
            # materials:
            mm = re.search(r"materials:([^;]+)", line)
            entry["materials"] = [m.strip() for m in mm.group(1).split("+")] if mm else ["_defaultMat"]
            models.append(entry)

    return {"materials": materials, "models": models}


# --------------------------------------------------------------------------- transforms

def _euler_matrix(rx: float, ry: float, rz: float) -> list[list[float]]:
    """4x4 rotation matrix from Euler angles (degrees, XYZ order)."""
    rx, ry, rz = map(math.radians, (rx, ry, rz))
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    return [
        [cy * cz, sx * sy * cz - cx * sz, cx * sy * cz + sx * sz, 0],
        [cy * sz, sx * sy * sz + cx * cz, cx * sy * sz - sx * cz, 0],
        [-sy, sx * cy, cx * cy, 0],
        [0, 0, 0, 1],
    ]


def _transform_point(m: list[list[float]], p: tuple[float, float, float]) -> tuple[float, float, float]:
    x = m[0][0] * p[0] + m[0][1] * p[1] + m[0][2] * p[2] + m[0][3]
    y = m[1][0] * p[0] + m[1][1] * p[1] + m[1][2] * p[2] + m[1][3]
    z = m[2][0] * p[0] + m[2][1] * p[1] + m[2][2] * p[2] + m[2][3]
    return (x, y, z)


def _transform_normal(m: list[list[float]], n: tuple[float, float, float]) -> tuple[float, float, float]:
    x = m[0][0] * n[0] + m[0][1] * n[1] + m[0][2] * n[2]
    y = m[1][0] * n[0] + m[1][1] * n[1] + m[1][2] * n[2]
    z = m[2][0] * n[0] + m[2][1] * n[1] + m[2][2] * n[2]
    return (x, y, z)


# --------------------------------------------------------------------------- GLB writer

def _accessor(buffer_views: list[dict], buffer: bytearray, component_type: int,
              component_count: int, data: list[float]) -> dict:
    byte_offset = len(buffer)
    for v in data:
        buffer.extend(struct.pack("<f", v))
    buffer_views.append({
        "buffer": 0,
        "byteOffset": byte_offset,
        "byteLength": len(buffer) - byte_offset,
        "byteStride": 4,
    })
    bv_index = len(buffer_views) - 1
    return {
        "bufferView": bv_index,
        "byteOffset": 0,
        "componentType": component_type,
        "count": component_count,
        "type": "VEC3",
        "max": [max(data[i::3]) for i in range(3)],
        "min": [min(data[i::3]) for i in range(3)],
    }


def _write_glb(path: Path, nodes: list[dict], meshes: list[dict],
               materials: list[dict], scene_nodes: list[int]) -> None:
    """Write a minimal glTF 2.0 GLB file."""
    # Build JSON
    def accessor_for(data, count, ctype=5126):  # 5126 = FLOAT
        return _accessor([], bytearray(), ctype, count, data)

    gltf = {
        "asset": {"version": "2.0", "generator": "RuneCraft model-to-glb"},
        "scene": 0,
        "scenes": [{"nodes": scene_nodes}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": materials,
        "buffers": [{"byteLength": 0}],
        "bufferViews": [],
        "accessors": [],
    }

    # We'll build buffers in one pass: positions, normals, colors, indices
    buffer = bytearray()
    buffer_views = []
    accessors = []

    for mesh in meshes:
        # positions
        pv = mesh["_positions"]
        nv = mesh["_normals"]
        cv = mesh["_colors"]
        iv = mesh["_indices"]

        pos_acc = _accessor(buffer_views, buffer, 5126, len(pv) // 3, pv)
        nrm_acc = _accessor(buffer_views, buffer, 5126, len(nv) // 3, nv)
        col_acc = _accessor(buffer_views, buffer, 5126, len(cv) // 3, cv)

        # indices as uint16 or uint32
        max_idx = max(iv) if iv else 0
        ctype = 5123 if max_idx < 65535 else 5125  # UNSIGNED_SHORT or UNSIGNED_INT
        itype = "SCALAR"
        ibyte = len(buffer)
        for v in iv:
            if ctype == 5123:
                buffer.extend(struct.pack("<H", v))
            else:
                buffer.extend(struct.pack("<I", v))
        buffer_views.append({
            "buffer": 0,
            "byteOffset": ibyte,
            "byteLength": len(buffer) - ibyte,
        })
        idx_acc = {
            "bufferView": len(buffer_views) - 1,
            "byteOffset": 0,
            "componentType": ctype,
            "count": len(iv),
            "type": itype,
        }

        # store accessor refs on mesh (remove private data later)
        mesh["_acc"] = {
            "POSITION": pos_acc, "NORMAL": nrm_acc, "COLOR_0": col_acc,
            "INDICES": idx_acc,
        }

    gltf["bufferViews"] = buffer_views
    gltf["accessors"] = []
    for mesh in meshes:
        acc = mesh.pop("_acc")
        gltf["accessors"].extend([acc["POSITION"], acc["NORMAL"], acc["COLOR_0"], acc["INDICES"]])
        # rewrite mesh to reference accessors by index
        base = len(gltf["accessors"]) - 4
        mesh["primitives"] = [{
            "attributes": {
                "POSITION": base,
                "NORMAL": base + 1,
                "COLOR_0": base + 2,
            },
            "indices": base + 3,
            "material": mesh.pop("_mat_index"),
            "mode": 4,  # TRIANGLES
        }]
        mesh.pop("_positions", None)
        mesh.pop("_normals", None)
        mesh.pop("_colors", None)
        mesh.pop("_indices", None)

    gltf["buffers"][0]["byteLength"] = len(buffer)

    # JSON chunk
    json_bytes = json_minify(gltf).encode("utf-8")
    # pad to 4-byte alignment
    json_padded = json_bytes + b" " * ((4 - len(json_bytes) % 4) % 4)

    # BIN chunk
    bin_prefix = b"bin\x00"
    total = len(json_padded) + len(bin_prefix) + len(buffer)

    # GLB header
    out = bytearray()
    out.extend(b"glTF")
    out.extend(struct.pack("<I", 2))  # version
    out.extend(struct.pack("<I", total))  # length
    # chunk 1: JSON
    out.extend(struct.pack("<I", len(json_padded)))
    out.extend(b"JSON")
    out.extend(json_padded)
    # chunk 2: BIN
    out.extend(struct.pack("<I", len(buffer)))
    out.extend(bin_prefix)
    out.extend(buffer)

    path.write_bytes(out)


def json_minify(obj: Any) -> str:
    import json
    return json.dumps(obj, separators=(",", ":"))


# --------------------------------------------------------------------------- main conversion

def convert(model_path: Path, glb_path: Path) -> None:
    data = parse_model(model_path)
    materials = data["materials"]
    model_entries = data["models"]

    # Build material list (dedupe by name)
    mat_list: list[dict] = []
    mat_index: dict[str, int] = {}
    for mname, mdata in materials.items():
        if mname in mat_index:
            continue
        col = mdata.get("color", (1, 1, 1, 1))
        mat_list.append({
            "name": mname,
            "pbrMetallicRoughness": {
                "baseColorFactor": list(col),
                "metallicFactor": 0.0,
                "roughnessFactor": 0.9,
            },
        })
        mat_index[mname] = len(mat_list) - 1

    # Build meshes: one mesh per material per entry (materials apply per-face)
    # To keep it simple, we create one mesh per entry, with per-vertex colours
    # taken from the entry's materials list. If multiple materials, we cycle.
    meshes: list[dict] = []
    nodes: list[dict] = []

    for i, entry in enumerate(model_entries):
        coll = entry.get("collection", "unknown")
        typ = entry.get("type", "block")
        pos = entry["position"]
        rot = entry["rotation"]
        sca = entry["scale"]
        mats = entry.get("materials", ["_defaultMat"])

        # generate primitive
        p_pos, p_nrm, p_idx = geometry_for_type(typ)

        # apply scale to positions
        sx, sy, sz = sca
        scaled = []
        for pi in range(0, len(p_pos), 3):
            scaled.extend([p_pos[pi] * sx, p_pos[pi + 1] * sy, p_pos[pi + 2] * sz])
        p_pos = scaled

        # build rotation matrix
        rm = _euler_matrix(rot[0], rot[1], rot[2])

        # transform positions and normals
        t_pos = []
        for pi in range(0, len(p_pos), 3):
            tp = _transform_point(rm, (p_pos[pi], p_pos[pi + 1], p_pos[pi + 2]))
            t_pos.extend([tp[0] + pos[0], tp[1] + pos[1], tp[2] + pos[2]])
        # FLAT SHADING: all normals point up (0,1,0) so lighting is uniform across faces
        t_nrm = [0.0, 1.0, 0.0] * (len(t_pos) // 3)

        # vertex colours: use first material colour; magenta = glow marker
        col = materials.get(mats[0], {}).get("color", (1, 1, 1, 1))
        # if material name contains 'glow' or color is magenta, mark as glow
        is_glow_mat = any("glow" in m.lower() for m in mats)
        glow_color = (1.0, 0.0, 1.0, 1.0) if is_glow_mat else col
        t_col = []
        for _ in range(len(t_pos) // 3):
            t_col.extend(glow_color)

        # indices offset
        base_vertex = sum(
            m["_positions"].__len__() // 3 for m in meshes
        ) if meshes else 0
        # we need to track vertex offset across all meshes; but each entry is its own mesh
        # so base is always 0 per mesh. We'll handle node-level transform instead.
        idx_offset = base_vertex

        mesh = {
            "name": f"{coll}_{typ}_{i}",
            "_positions": t_pos,
            "_normals": t_nrm,
            "_colors": t_col,
            "_indices": [v + idx_offset for v in p_idx],
            "_mat_index": mat_index.get(mats[0], 0),
        }
        meshes.append(mesh)

        # node
        nodes.append({
            "name": f"{coll}_{typ}_{i}",
            "mesh": len(meshes) - 1,
            "translation": [pos[0], pos[1], pos[2]],
            "rotation": _quat_from_euler(rot[0], rot[1], rot[2]),
            "scale": [sx, sy, sz],
        })

    # finalize meshes (remove private data handled in _write_glb)
    _write_glb(glb_path, nodes, meshes, mat_list, list(range(len(nodes))))


def _quat_from_euler(rx: float, ry: float, rz: float) -> list[float]:
    """XYZ Euler (degrees) -> quaternion (x,y,z,w)."""
    rx, ry, rz = map(math.radians, (rx, ry, rz))
    cx, sx = math.cos(rx / 2), math.sin(rx / 2)
    cy, sy = math.cos(ry / 2), math.sin(ry / 2)
    cz, sz = math.cos(rz / 2), math.sin(rz / 2)
    qx = sx * cy * cz - cx * sy * sz
    qy = cx * sy * cz + sx * cy * sz
    qz = cx * cy * sz - sx * sy * cz
    qw = cx * cy * cz + sx * sy * sz
    return [qx, qy, qz, qw]


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python3 model_to_glb.py <input.model> <output.glb>")
        sys.exit(1)
    convert(Path(sys.argv[1]), Path(sys.argv[2]))
    print(f"Wrote {sys.argv[2]}")
