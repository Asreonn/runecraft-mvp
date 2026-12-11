#!/usr/bin/env python3
"""Convert Unity YAML Mesh .asset files (AssetRipper / Unity text serialization) to Wavefront OBJ.

Supports Unity 2018+ m_VertexData (14-channel layout, multi-stream buffers, all
VertexAttributeFormat encodings), m_IndexBuffer (16-bit and 32-bit), multiple
m_SubMeshes (triangle lists, triangle strips, quads), UV0, and normals.

By default (--flip-x), converts Unity left-handed Y-up coordinates into
right-handed Y-up OBJ/Godot coordinates by negating X on positions/normals and
reversing triangle winding, keeping outward CCW normals and visual chirality.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import struct
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple


# Unity VertexAttributeFormat (Unity 2018.1+ / serializedVersion 3)
# Tuple: (byte_size_per_component, struct_code, scale_divisor_or_None)
VERTEX_FORMAT_SPEC: Dict[int, Tuple[int, str, Optional[float]]] = {
    0: (4, "f", None),       # Float32
    1: (2, "e", None),       # Float16
    2: (1, "B", 255.0),      # UNorm8
    3: (1, "b", 127.0),      # SNorm8
    4: (2, "H", 65535.0),    # UNorm16
    5: (2, "h", 32767.0),    # SNorm16
    6: (1, "B", None),       # UInt8
    7: (1, "b", None),       # SInt8
    8: (2, "H", None),       # UInt16
    9: (2, "h", None),       # SInt16
    10: (4, "I", None),      # UInt32
    11: (4, "i", None),      # SInt32
}

# Standard Unity 2018+ (14-channel) VertexAttribute indices
CH_POSITION = 0
CH_NORMAL = 1
CH_TANGENT = 2
CH_COLOR = 3
CH_UV0 = 4

# Legacy Unity 5.x (8-channel) fallback: 0=Pos, 1=Normal, 2=Color, 3=UV0
LEGACY_8CH_UV0 = 3

TOPOLOGY_TRIANGLES = 0
TOPOLOGY_TRIANGLE_STRIP = 2
TOPOLOGY_QUADS = 3


@dataclass
class ChannelInfo:
    index: int
    stream: int
    offset: int
    fmt: int
    dimension: int

    @property
    def active(self) -> bool:
        return self.dimension > 0

    @property
    def byte_size(self) -> int:
        if not self.active:
            return 0
        comp_size, _, _ = VERTEX_FORMAT_SPEC[self.fmt]
        return comp_size * self.dimension


@dataclass
class SubMesh:
    index: int
    first_byte: int
    index_count: int
    topology: int
    base_vertex: int
    first_vertex: int
    vertex_count: int
    triangles: List[Tuple[int, int, int]] = field(default_factory=list)


@dataclass
class UnityMesh:
    name: str
    mesh_compression: int
    index_format: int
    vertex_count: int
    positions: List[Tuple[float, float, float]]
    normals: Optional[List[Tuple[float, float, float]]]
    uv0: Optional[List[Tuple[float, float]]]
    submeshes: List[SubMesh]
    channels: List[ChannelInfo]
    local_aabb_center: Optional[Tuple[float, float, float]] = None
    local_aabb_extent: Optional[Tuple[float, float, float]] = None

    @property
    def triangle_count(self) -> int:
        return sum(len(sm.triangles) for sm in self.submeshes)


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def _extract_scalar(text: str, key: str, default: Optional[str] = None) -> Optional[str]:
    m = re.search(rf"^\s*{re.escape(key)}:\s*(.*?)\s*$", text, re.MULTILINE)
    if not m:
        return default
    return m.group(1)


def _extract_hex_field(text: str, key: str) -> bytes:
    """Extract a single-line or wrapped hex string field from Unity YAML."""
    pattern = re.compile(rf"^(?P<indent>[ \t]*){re.escape(key)}:[ \t]*(?P<first>.*)$", re.MULTILINE)
    m = pattern.search(text)
    if not m:
        return b""
    base_indent = len(m.group("indent"))
    parts = [m.group("first").strip()]
    pos = m.end()
    while pos < len(text):
        nl = text.find("\n", pos)
        if nl == -1:
            line = text[pos:]
            next_pos = len(text)
        else:
            line = text[pos:nl]
            next_pos = nl + 1
        stripped = line.strip()
        if not stripped:
            pos = next_pos
            continue
        indent = len(line) - len(line.lstrip(" \t"))
        if indent <= base_indent or ":" in stripped:
            break
        parts.append(stripped)
        pos = next_pos
    hex_str = "".join(parts)
    if not hex_str:
        return b""
    return bytes.fromhex(hex_str)


def _parse_submeshes(text: str) -> List[SubMesh]:
    """Parse m_SubMeshes list from Unity Mesh YAML."""
    m_start = re.search(r"^[ \t]*m_SubMeshes:\s*$", text, re.MULTILINE)
    if not m_start:
        return []
    # Find end of m_SubMeshes block (next key at same or smaller indent as m_SubMeshes)
    base_indent = len(m_start.group(0)) - len(m_start.group(0).lstrip(" \t"))
    block_lines: List[str] = []
    for line in text[m_start.end() + 1 :].splitlines():
        if not line.strip():
            continue
        indent = len(line) - len(line.lstrip(" \t"))
        if indent <= base_indent and not line.lstrip().startswith("-"):
            break
        block_lines.append(line)
    block = "\n".join(block_lines)

    # Split entries by "- serializedVersion:" or "- firstByte:"
    entry_starts = [m.start() for m in re.finditer(r"^[ \t]*-\s+", block, re.MULTILINE)]
    submeshes: List[SubMesh] = []
    for idx, start in enumerate(entry_starts):
        end = entry_starts[idx + 1] if idx + 1 < len(entry_starts) else len(block)
        chunk = block[start:end]
        first_byte = int(_extract_scalar(chunk, "firstByte", "0") or 0)
        index_count = int(_extract_scalar(chunk, "indexCount", "0") or 0)
        topology = int(_extract_scalar(chunk, "topology", "0") or 0)
        base_vertex = int(_extract_scalar(chunk, "baseVertex", "0") or 0)
        first_vertex = int(_extract_scalar(chunk, "firstVertex", "0") or 0)
        vertex_count = int(_extract_scalar(chunk, "vertexCount", "0") or 0)
        submeshes.append(
            SubMesh(
                index=idx,
                first_byte=first_byte,
                index_count=index_count,
                topology=topology,
                base_vertex=base_vertex,
                first_vertex=first_vertex,
                vertex_count=vertex_count,
            )
        )
    return submeshes


def _parse_channels(text: str) -> List[ChannelInfo]:
    """Parse m_VertexData.m_Channels entries."""
    m_vd = re.search(r"^[ \t]*m_VertexData:\s*$", text, re.MULTILINE)
    if not m_vd:
        raise ValueError("Missing m_VertexData block in Unity mesh asset")
    vd_text = text[m_vd.end() :]
    m_ch = re.search(r"^[ \t]*m_Channels:\s*$", vd_text, re.MULTILINE)
    if not m_ch:
        raise ValueError("Missing m_Channels inside m_VertexData")
    m_ds = re.search(r"^[ \t]*m_DataSize:", vd_text[m_ch.end() :], re.MULTILINE)
    ch_block = vd_text[m_ch.end() : m_ch.end() + m_ds.start()] if m_ds else vd_text[m_ch.end() :]

    pattern = re.compile(
        r"stream:\s*(\d+)\s+offset:\s*(\d+)\s+format:\s*(\d+)\s+dimension:\s*(\d+)",
        re.MULTILINE,
    )
    channels: List[ChannelInfo] = []
    for idx, m in enumerate(pattern.finditer(ch_block)):
        stream = int(m.group(1))
        offset = int(m.group(2))
        fmt = int(m.group(3))
        raw_dim = int(m.group(4))
        dim = raw_dim & 0x0F
        channels.append(ChannelInfo(index=idx, stream=stream, offset=offset, fmt=fmt, dimension=dim))
    return channels


def _compute_stream_layouts(
    channels: Sequence[ChannelInfo], vertex_count: int, data_size: int
) -> Dict[int, Tuple[int, int]]:
    """Compute (stream_base_offset, stream_stride) for each active stream."""
    active_streams = sorted({ch.stream for ch in channels if ch.active})
    if not active_streams:
        return {}
    strides: Dict[int, int] = {}
    for s in active_streams:
        max_end = max(ch.offset + ch.byte_size for ch in channels if ch.active and ch.stream == s)
        strides[s] = max_end

    # Single stream fast path: allow exact stride verification against data_size
    if len(active_streams) == 1:
        s = active_streams[0]
        if vertex_count > 0 and data_size % vertex_count == 0:
            exact_stride = data_size // vertex_count
            if exact_stride >= strides[s]:
                strides[s] = exact_stride
        return {s: (0, strides[s])}

    # Multi-stream: Unity aligns subsequent streams to 16-byte boundaries
    layouts: Dict[int, Tuple[int, int]] = {}
    cursor = 0
    for i, s in enumerate(active_streams):
        if i > 0 and cursor % 16 != 0:
            cursor += 16 - (cursor % 16)
        layouts[s] = (cursor, strides[s])
        cursor += strides[s] * vertex_count
    return layouts


def _read_channel(
    vb: bytes,
    vertex_count: int,
    ch: ChannelInfo,
    stream_base: int,
    stream_stride: int,
) -> List[Tuple[float, ...]]:
    if ch.fmt not in VERTEX_FORMAT_SPEC:
        raise ValueError(f"Unsupported Unity VertexAttributeFormat {ch.fmt} on channel {ch.index}")
    comp_size, code, norm_div = VERTEX_FORMAT_SPEC[ch.fmt]
    unpacker = struct.Struct(f"<{ch.dimension}{code}")
    out: List[Tuple[float, ...]] = []
    for vi in range(vertex_count):
        off = stream_base + vi * stream_stride + ch.offset
        vals = unpacker.unpack_from(vb, off)
        if norm_div is not None:
            if code == "b" or code == "h":
                out.append(tuple(max(-1.0, v / norm_div) for v in vals))
            else:
                out.append(tuple(v / norm_div for v in vals))
        else:
            out.append(tuple(float(v) for v in vals))
    return out


def _decode_indices(
    ib: bytes,
    index_format: int,
    submesh: SubMesh,
    vertex_count: int,
) -> List[Tuple[int, int, int]]:
    if index_format == 0:
        idx_size = 2
        idx_code = "H"
    elif index_format == 1:
        idx_size = 4
        idx_code = "I"
    else:
        raise ValueError(f"Unsupported m_IndexFormat: {index_format}")

    end_byte = submesh.first_byte + submesh.index_count * idx_size
    if end_byte > len(ib):
        raise ValueError(
            f"SubMesh {submesh.index} index slice [{submesh.first_byte}:{end_byte}] exceeds m_IndexBuffer length {len(ib)}"
        )
    raw = struct.unpack_from(f"<{submesh.index_count}{idx_code}", ib, submesh.first_byte)
    indices = [i + submesh.base_vertex for i in raw]

    tris: List[Tuple[int, int, int]] = []
    if submesh.topology == TOPOLOGY_TRIANGLES:
        for t in range(0, len(indices) - 2, 3):
            a, b, c = indices[t], indices[t + 1], indices[t + 2]
            if not (0 <= a < vertex_count and 0 <= b < vertex_count and 0 <= c < vertex_count):
                raise ValueError(f"Triangle index out of bounds ({a}, {b}, {c}) for vertex_count={vertex_count}")
            tris.append((a, b, c))
    elif submesh.topology == TOPOLOGY_TRIANGLE_STRIP:
        for t in range(len(indices) - 2):
            a, b, c = indices[t], indices[t + 1], indices[t + 2]
            if a == b or b == c or a == c:
                continue
            tri = (a, b, c) if (t % 2 == 0) else (b, a, c)
            if not all(0 <= idx < vertex_count for idx in tri):
                raise ValueError(f"Strip index out of bounds {tri} for vertex_count={vertex_count}")
            tris.append(tri)
    elif submesh.topology == TOPOLOGY_QUADS:
        for q in range(0, len(indices) - 3, 4):
            a, b, c, d = indices[q], indices[q + 1], indices[q + 2], indices[q + 3]
            if not all(0 <= idx < vertex_count for idx in (a, b, c, d)):
                raise ValueError(f"Quad index out of bounds ({a}, {b}, {c}, {d}) for vertex_count={vertex_count}")
            tris.append((a, b, c))
            tris.append((a, c, d))
    else:
        raise ValueError(f"Unsupported submesh topology {submesh.topology} in submesh {submesh.index}")
    return tris


def parse_unity_mesh(path: Path) -> UnityMesh:
    """Parse a Unity YAML Mesh .asset file into a UnityMesh object."""
    text = path.read_text(encoding="utf-8", errors="replace")
    if "Mesh:" not in text:
        raise ValueError(f"{path}: does not appear to be a Unity YAML Mesh .asset")

    name = (_extract_scalar(text, "m_Name", path.stem) or path.stem).strip().strip('"').strip("'")
    mesh_compression = int(_extract_scalar(text, "m_MeshCompression", "0") or 0)
    index_format = int(_extract_scalar(text, "m_IndexFormat", "0") or 0)
    vertex_count = int(_extract_scalar(text, "m_VertexCount", "0") or 0)
    data_size = int(_extract_scalar(text, "m_DataSize", "0") or 0)

    if mesh_compression != 0 and vertex_count == 0:
        raise ValueError(
            f"{path}: mesh uses Unity m_MeshCompression={mesh_compression} with empty m_VertexData (compressed mesh not supported)"
        )
    if vertex_count <= 0:
        raise ValueError(f"{path}: m_VertexCount is {vertex_count}")

    channels = _parse_channels(text)
    vb = _extract_hex_field(text, "_typelessdata")
    ib = _extract_hex_field(text, "m_IndexBuffer")

    if len(vb) < data_size:
        raise ValueError(f"{path}: _typelessdata has {len(vb)} bytes, expected at least m_DataSize={data_size}")

    layouts = _compute_stream_layouts(channels, vertex_count, data_size or len(vb))
    if CH_POSITION >= len(channels) or not channels[CH_POSITION].active:
        raise ValueError(f"{path}: Position channel (0) is missing or inactive")

    pos_ch = channels[CH_POSITION]
    pos_base, pos_stride = layouts[pos_ch.stream]
    raw_pos = _read_channel(vb, vertex_count, pos_ch, pos_base, pos_stride)
    positions = [(p[0], p[1], p[2]) for p in raw_pos]

    normals: Optional[List[Tuple[float, float, float]]] = None
    if CH_NORMAL < len(channels) and channels[CH_NORMAL].active:
        n_ch = channels[CH_NORMAL]
        n_base, n_stride = layouts[n_ch.stream]
        raw_n = _read_channel(vb, vertex_count, n_ch, n_base, n_stride)
        normals = [(n[0], n[1], n[2]) for n in raw_n]

    uv_idx = LEGACY_8CH_UV0 if len(channels) == 8 else CH_UV0
    uv0: Optional[List[Tuple[float, float]]] = None
    if uv_idx < len(channels) and channels[uv_idx].active:
        uv_ch = channels[uv_idx]
        uv_base, uv_stride = layouts[uv_ch.stream]
        raw_uv = _read_channel(vb, vertex_count, uv_ch, uv_base, uv_stride)
        uv0 = [(uv[0], uv[1]) for uv in raw_uv]

    submeshes = _parse_submeshes(text)
    if not submeshes:
        # Fallback single submesh across entire index buffer
        idx_size = 2 if index_format == 0 else 4
        submeshes = [
            SubMesh(
                index=0,
                first_byte=0,
                index_count=len(ib) // idx_size,
                topology=TOPOLOGY_TRIANGLES,
                base_vertex=0,
                first_vertex=0,
                vertex_count=vertex_count,
            )
        ]

    for sm in submeshes:
        sm.triangles = _decode_indices(ib, index_format, sm, vertex_count)

    # Optional AABB parse from m_LocalAABB
    aabb_center = None
    aabb_extent = None
    m_aabb = re.search(
        r"m_LocalAABB:\s*\n\s*m_Center:\s*\{x:\s*([^,]+),\s*y:\s*([^,]+),\s*z:\s*([^}]+)\}\s*\n\s*m_Extent:\s*\{x:\s*([^,]+),\s*y:\s*([^,]+),\s*z:\s*([^}]+)\}",
        text,
    )
    if m_aabb:
        aabb_center = (float(m_aabb.group(1)), float(m_aabb.group(2)), float(m_aabb.group(3)))
        aabb_extent = (float(m_aabb.group(4)), float(m_aabb.group(5)), float(m_aabb.group(6)))

    return UnityMesh(
        name=name,
        mesh_compression=mesh_compression,
        index_format=index_format,
        vertex_count=vertex_count,
        positions=positions,
        normals=normals,
        uv0=uv0,
        submeshes=submeshes,
        channels=channels,
        local_aabb_center=aabb_center,
        local_aabb_extent=aabb_extent,
    )


def _fmt_float(val: float) -> str:
    if abs(val) < 1e-12:
        val = 0.0
    return f"{val:.6f}"


def mesh_to_obj_text(
    mesh: UnityMesh,
    *,
    flip_x: bool = True,
    source_label: str = "",
) -> str:
    """Serialize a parsed UnityMesh into Wavefront OBJ text."""
    lines: List[str] = [
        "# Exported by tools/vfx/unity_mesh_to_obj.py",
        f"# Mesh: {mesh.name}",
    ]
    if source_label:
        lines.append(f"# Source: {source_label}")
    lines.append(
        f"# Vertices: {mesh.vertex_count}, Triangles: {mesh.triangle_count}, SubMeshes: {len(mesh.submeshes)}"
    )
    lines.append(
        "# Handedness: right-handed Y-up (X flipped + winding reversed from Unity LH)"
        if flip_x
        else "# Handedness: raw Unity left-handed Y-up"
    )

    safe_name = re.sub(r"\s+", "_", mesh.name)
    lines.append(f"o {safe_name}")

    for x, y, z in mesh.positions:
        px = -x if flip_x else x
        lines.append(f"v {_fmt_float(px)} {_fmt_float(y)} {_fmt_float(z)}")

    has_uv = mesh.uv0 is not None
    if mesh.uv0 is not None:
        for u, v in mesh.uv0:
            lines.append(f"vt {_fmt_float(u)} {_fmt_float(v)}")

    has_n = mesh.normals is not None
    if mesh.normals is not None:
        for nx, ny, nz in mesh.normals:
            fnx = -nx if flip_x else nx
            lines.append(f"vn {_fmt_float(fnx)} {_fmt_float(ny)} {_fmt_float(nz)}")

    for sm in mesh.submeshes:
        lines.append(f"g {safe_name}_submesh_{sm.index}")
        for a, b, c in sm.triangles:
            i0, i1, i2 = (a + 1, c + 1, b + 1) if flip_x else (a + 1, b + 1, c + 1)
            if has_uv and has_n:
                lines.append(f"f {i0}/{i0}/{i0} {i1}/{i1}/{i1} {i2}/{i2}/{i2}")
            elif has_uv:
                lines.append(f"f {i0}/{i0} {i1}/{i1} {i2}/{i2}")
            elif has_n:
                lines.append(f"f {i0}//{i0} {i1}//{i1} {i2}//{i2}")
            else:
                lines.append(f"f {i0} {i1} {i2}")

    return "\n".join(lines) + "\n"


def mesh_metrics(mesh: UnityMesh, *, flip_x: bool = True) -> dict:
    """Compute geometry and UV metrics for receipts and verification."""
    xs = [(-p[0] if flip_x else p[0]) for p in mesh.positions]
    ys = [p[1] for p in mesh.positions]
    zs = [p[2] for p in mesh.positions]

    uv_range = None
    if mesh.uv0:
        us = [u for u, _ in mesh.uv0]
        vs = [v for _, v in mesh.uv0]
        uv_range = {
            "u_min": round(min(us), 6),
            "u_max": round(max(us), 6),
            "v_min": round(min(vs), 6),
            "v_max": round(max(vs), 6),
        }

    # Check normal consistency against triangle geometric normals
    consistent = 0
    inverted = 0
    degenerate = 0
    if mesh.normals is not None:
        for sm in mesh.submeshes:
            for a, b, c in sm.triangles:
                i0, i1, i2 = (a, c, b) if flip_x else (a, b, c)
                p0 = (-mesh.positions[i0][0], mesh.positions[i0][1], mesh.positions[i0][2]) if flip_x else mesh.positions[i0]
                p1 = (-mesh.positions[i1][0], mesh.positions[i1][1], mesh.positions[i1][2]) if flip_x else mesh.positions[i1]
                p2 = (-mesh.positions[i2][0], mesh.positions[i2][1], mesh.positions[i2][2]) if flip_x else mesh.positions[i2]
                e1 = (p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2])
                e2 = (p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2])
                cr = (
                    e1[1] * e2[2] - e1[2] * e2[1],
                    e1[2] * e2[0] - e1[0] * e2[2],
                    e1[0] * e2[1] - e1[1] * e2[0],
                )
                n0, n1, n2 = mesh.normals[i0], mesh.normals[i1], mesh.normals[i2]
                an = (
                    (-(n0[0] + n1[0] + n2[0]) if flip_x else (n0[0] + n1[0] + n2[0])),
                    n0[1] + n1[1] + n2[1],
                    n0[2] + n1[2] + n2[2],
                )
                dot = cr[0] * an[0] + cr[1] * an[1] + cr[2] * an[2]
                if dot > 1e-10:
                    consistent += 1
                elif dot < -1e-10:
                    inverted += 1
                else:
                    degenerate += 1

    return {
        "mesh_name": mesh.name,
        "vertex_count": mesh.vertex_count,
        "triangle_count": mesh.triangle_count,
        "submesh_count": len(mesh.submeshes),
        "has_normals": mesh.normals is not None,
        "has_uv0": mesh.uv0 is not None,
        "uv0_range": uv_range,
        "bbox_min": [round(min(xs), 6), round(min(ys), 6), round(min(zs), 6)],
        "bbox_max": [round(max(xs), 6), round(max(ys), 6), round(max(zs), 6)],
        "handedness": "right_handed_y_up" if flip_x else "unity_left_handed_y_up",
        "normal_winding_check": {
            "consistent": consistent,
            "inverted": inverted,
            "degenerate": degenerate,
        },
    }


def convert_file(
    src: Path,
    dst: Path,
    *,
    flip_x: bool = True,
    source_label: str = "",
) -> dict:
    """Convert a Unity YAML Mesh .asset file to OBJ and return conversion receipt metadata."""
    mesh = parse_unity_mesh(src)
    obj_text = mesh_to_obj_text(mesh, flip_x=flip_x, source_label=source_label or str(src))
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(obj_text, encoding="utf-8")

    info = mesh_metrics(mesh, flip_x=flip_x)
    info.update(
        {
            "source_path": source_label or str(src),
            "source_sha256": sha256_file(src),
            "dest_path": str(dst),
            "sha256": sha256_file(dst),
            "size_bytes": dst.stat().st_size,
        }
    )
    return info


def parse_obj_stats(path: Path) -> dict:
    """Parse an exported Wavefront OBJ file and return vertex/normal/UV/triangle counts and UV range."""
    verts: List[Tuple[float, float, float]] = []
    uvs: List[Tuple[float, float]] = []
    normals: List[Tuple[float, float, float]] = []
    faces: List[Tuple[int, int, int]] = []
    groups: List[str] = []

    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        tag = parts[0]
        if tag == "v" and len(parts) >= 4:
            verts.append((float(parts[1]), float(parts[2]), float(parts[3])))
        elif tag == "vt" and len(parts) >= 3:
            uvs.append((float(parts[1]), float(parts[2])))
        elif tag == "vn" and len(parts) >= 4:
            normals.append((float(parts[1]), float(parts[2]), float(parts[3])))
        elif tag == "g" and len(parts) >= 2:
            groups.append(parts[1])
        elif tag == "f" and len(parts) >= 4:
            idxs = [int(tok.split("/")[0]) - 1 for tok in parts[1:]]
            for i in range(1, len(idxs) - 1):
                faces.append((idxs[0], idxs[i], idxs[i + 1]))

    uv_range = None
    if uvs:
        us = [u for u, _ in uvs]
        vs = [v for _, v in uvs]
        uv_range = {
            "u_min": min(us),
            "u_max": max(us),
            "v_min": min(vs),
            "v_max": max(vs),
        }

    # Check finite numbers and valid face indices
    all_finite = all(
        math.isfinite(c)
        for seq in (verts, uvs, normals)
        for tup in seq
        for c in tup
    )
    indices_valid = all(0 <= i < len(verts) for tri in faces for i in tri)

    return {
        "vertex_count": len(verts),
        "uv_count": len(uvs),
        "normal_count": len(normals),
        "triangle_count": len(faces),
        "group_count": len(groups),
        "uv0_range": uv_range,
        "all_finite": all_finite,
        "indices_valid": indices_valid,
    }


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(
        description="Convert Unity YAML Mesh .asset files to Wavefront OBJ."
    )
    parser.add_argument("inputs", nargs="+", help="Input .asset file (or multiple with --out-dir)")
    parser.add_argument("-o", "--output", help="Output .obj path (single-file mode)")
    parser.add_argument("--out-dir", help="Output directory (batch mode)")
    parser.add_argument("--receipts", help="Optional JSON path to write conversion receipts")
    parser.add_argument(
        "--no-flip-x",
        action="store_true",
        help="Keep raw Unity left-handed coordinates instead of converting to right-handed Y-up",
    )
    args = parser.parse_args(argv)
    flip_x = not args.no_flip_x

    receipts: List[dict] = []
    if args.out_dir:
        out_dir = Path(args.out_dir)
        out_dir.mkdir(parents=True, exist_ok=True)
        for inp in args.inputs:
            src = Path(inp)
            dst = out_dir / f"{src.stem}.obj"
            receipts.append(convert_file(src, dst, flip_x=flip_x))
    else:
        if len(args.inputs) != 1 or not args.output:
            parser.error("Provide exactly one input and -o OUTPUT, or use --out-dir for batch mode.")
        src = Path(args.inputs[0])
        dst = Path(args.output)
        receipts.append(convert_file(src, dst, flip_x=flip_x))

    if args.receipts:
        rpath = Path(args.receipts)
        rpath.parent.mkdir(parents=True, exist_ok=True)
        rpath.write_text(json.dumps(receipts, indent=2) + "\n", encoding="utf-8")

    for rec in receipts:
        print(
            f"Converted {rec['mesh_name']}: "
            f"{rec['vertex_count']} verts, {rec['triangle_count']} tris, "
            f"submeshes={rec['submesh_count']} -> {rec['dest_path']}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
