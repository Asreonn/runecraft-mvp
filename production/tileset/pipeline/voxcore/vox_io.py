"""MagicaVoxel .vox reader/writer for newly generated RuneCraft assets.

Writes the same chunk layout MagicaVoxel 0.99.7 saves (VOX 200: SIZE/XYZI per
model, nTRN/nGRP/nSHP scene graph, LAYR, RGBA, rOBJ render settings, rCAM
camera slots, NOTE), so files open in MagicaVoxel with our camera and lighting
already set and stay fully editable there.

This module only ever writes *new* files. It never rewrites user sources or
approved assets; `write_vox` refuses to overwrite unless explicitly allowed for
files inside the generator's own output tree.
"""
from __future__ import annotations

import struct
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

MAX_DIM = 256


# --------------------------------------------------------------------------- write
def _s(text: str) -> bytes:
    raw = text.encode("utf-8")
    return struct.pack("<i", len(raw)) + raw


def _d(attrs: dict) -> bytes:
    out = struct.pack("<i", len(attrs))
    for k, v in attrs.items():
        out += _s(str(k)) + _s(str(v))
    return out


def _chunk(kind: bytes, content: bytes, children: bytes = b"") -> bytes:
    return kind + struct.pack("<II", len(content), len(children)) + content + children


# 3x3 signed permutation -> MagicaVoxel _r byte
def rotation_byte(matrix) -> int:
    m = np.asarray(matrix, dtype=int)
    idx = [int(np.flatnonzero(m[r])[0]) for r in range(3)]
    if sorted(idx) != [0, 1, 2]:
        raise ValueError("not a permutation matrix")
    b = idx[0] | (idx[1] << 2)
    for r in range(3):
        if m[r, idx[r]] < 0:
            b |= 1 << (4 + r)
    return b


def rot_z_matrix(quarter_turns_ccw: int):
    k = quarter_turns_ccw % 4
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][k]
    return [[c, -s, 0], [s, c, 0], [0, 0, 1]]


@dataclass
class Instance:
    model: int                      # index into models list
    translation: tuple = (0, 0, 0)  # MagicaVoxel _t (model centre, floor(size/2) convention)
    rotation: int | None = None     # _r byte, None = identity
    name: str = ""
    layer: int = 0
    hidden: bool = False


@dataclass
class Scene:
    models: list = field(default_factory=list)      # list of uint8 arrays [X,Y,Z]
    instances: list = field(default_factory=list)   # list[Instance]
    palette: list = field(default_factory=list)     # 255 (r,g,b,a) for indices 1..255
    layers: list = field(default_factory=lambda: [{"_name": "terrain"}])
    render: list = field(default_factory=list)      # rOBJ dicts
    cameras: dict = field(default_factory=dict)     # slot -> rCAM dict
    notes: list = field(default_factory=list)


def bottom_translation(shape, offset=(0, 0, 0)) -> tuple:
    """_t that puts the model's min corner at `offset` (MagicaVoxel centres by floor(size/2))."""
    return tuple(int(offset[i] + shape[i] // 2) for i in range(3))


def encode(scene: Scene) -> bytes:
    if not scene.models:
        raise ValueError("scene has no models")
    body = b""
    for vol in scene.models:
        vol = np.asarray(vol)
        if vol.ndim != 3 or vol.dtype != np.uint8:
            raise ValueError("model must be uint8 [X,Y,Z]")
        sx, sy, sz = vol.shape
        if not all(1 <= n <= MAX_DIM for n in (sx, sy, sz)):
            raise ValueError(f"model size {vol.shape} outside 1..{MAX_DIM}")
        xs, ys, zs = np.nonzero(vol)
        cs = vol[xs, ys, zs]
        recs = np.stack([xs, ys, zs, cs], axis=1).astype(np.uint8)
        body += _chunk(b"SIZE", struct.pack("<iii", sx, sy, sz))
        body += _chunk(b"XYZI", struct.pack("<i", len(recs)) + recs.tobytes())

    # scene graph: 0 root nTRN -> 1 nGRP -> (nTRN, nSHP) pairs
    insts = scene.instances or [Instance(0, bottom_translation(scene.models[0].shape))]
    child_trn = [2 + 2 * i for i in range(len(insts))]
    body += _chunk(b"nTRN", struct.pack("<i", 0) + _d({}) + struct.pack("<iiii", 1, -1, -1, 1) + _d({}))
    body += _chunk(b"nGRP", struct.pack("<i", 1) + _d({}) + struct.pack("<i", len(insts))
                   + b"".join(struct.pack("<i", c) for c in child_trn))
    for i, inst in enumerate(insts):
        attrs = {}
        if inst.name:
            attrs["_name"] = inst.name
        if inst.hidden:
            attrs["_hidden"] = "1"
        frame = {}
        if inst.rotation is not None and inst.rotation != rotation_byte(np.eye(3, dtype=int)):
            frame["_r"] = str(int(inst.rotation))
        t = tuple(int(v) for v in inst.translation)
        if t != (0, 0, 0):
            frame["_t"] = f"{t[0]} {t[1]} {t[2]}"
        nid = child_trn[i]
        body += _chunk(b"nTRN", struct.pack("<i", nid) + _d(attrs)
                       + struct.pack("<iiii", nid + 1, -1, inst.layer, 1) + _d(frame))
        body += _chunk(b"nSHP", struct.pack("<i", nid + 1) + _d({}) + struct.pack("<ii", 1, inst.model) + _d({}))

    for lid in range(16):
        attrs = dict(scene.layers[lid]) if lid < len(scene.layers) else {}
        body += _chunk(b"LAYR", struct.pack("<i", lid) + _d(attrs) + struct.pack("<i", -1))

    pal = list(scene.palette)[:255]
    pal += [(75, 75, 75, 255)] * (255 - len(pal))
    body += _chunk(b"RGBA", b"".join(struct.pack("<BBBB", *c) for c in pal) + struct.pack("<BBBB", 0, 0, 0, 255))

    for robj in scene.render:
        body += _chunk(b"rOBJ", _d(robj))
    for slot in sorted(scene.cameras):
        body += _chunk(b"rCAM", struct.pack("<i", slot) + _d(scene.cameras[slot]))
    if scene.notes:
        body += _chunk(b"NOTE", struct.pack("<i", len(scene.notes)) + b"".join(_s(n) for n in scene.notes))

    return b"VOX " + struct.pack("<i", 200) + _chunk(b"MAIN", b"", body)


def write_vox(path, scene: Scene, overwrite: bool = False) -> Path:
    path = Path(path)
    if path.exists() and not overwrite:
        raise FileExistsError(f"refusing to overwrite {path}")
    path.parent.mkdir(parents=True, exist_ok=True)
    data = encode(scene)
    tmp = path.with_suffix(path.suffix + ".partial")
    tmp.write_bytes(data)
    tmp.replace(path)
    return path


# --------------------------------------------------------------------------- read
class _R:
    def __init__(self, d):
        self.d, self.p = d, 0

    def i(self):
        v = struct.unpack_from("<i", self.d, self.p)[0]
        self.p += 4
        return v

    def s(self):
        n = self.i()
        if n < 0 or self.p + n > len(self.d):
            raise ValueError("bad string")
        v = self.d[self.p:self.p + n].decode("utf-8")
        self.p += n
        return v

    def dic(self):
        n = self.i()
        if n < 0 or n > len(self.d):
            raise ValueError("bad dict")
        return {self.s(): self.s() for _ in range(n)}


def read_vox(path) -> dict:
    """Parse a .vox file. Returns models (uint8 arrays), raw node dicts, palette, render/camera chunks
    and a list of problems found while parsing (duplicates, out-of-bounds, zero indices...)."""
    raw = Path(path).read_bytes()
    problems = []
    if raw[:4] != b"VOX ":
        raise ValueError("not a VOX file")
    version = struct.unpack_from("<i", raw, 4)[0]
    kind, csize, chsize = struct.unpack_from("<4sII", raw, 8)
    if kind != b"MAIN" or csize != 0 or 20 + chsize != len(raw):
        problems.append(f"MAIN chunk sizes inconsistent (content {csize}, children {chsize}, file {len(raw)})")
    out = {"version": version, "models": [], "nodes": {}, "layers": {}, "palette": None,
           "render": [], "cameras": {}, "chunks": [], "problems": problems}
    pos, size = 20, None
    while pos < len(raw):
        if pos + 12 > len(raw):
            problems.append("truncated chunk header")
            break
        kind, cs, ch = struct.unpack_from("<4sII", raw, pos)
        data = raw[pos + 12:pos + 12 + cs]
        out["chunks"].append(kind.decode("latin1"))
        if pos + 12 + cs + ch > len(raw):
            problems.append(f"chunk {kind} overruns file")
            break
        r = _R(data)
        if kind == b"SIZE":
            size = struct.unpack("<iii", data)
            if not all(1 <= n <= MAX_DIM for n in size):
                problems.append(f"SIZE {size} out of range")
        elif kind == b"XYZI":
            n = struct.unpack_from("<i", data, 0)[0]
            if 4 + 4 * n != len(data):
                problems.append("XYZI count/length mismatch")
            rec = np.frombuffer(data, dtype=np.uint8, offset=4, count=4 * n).reshape(-1, 4)
            vol = np.zeros(size, dtype=np.uint8)
            if (rec[:, 0] >= size[0]).any() or (rec[:, 1] >= size[1]).any() or (rec[:, 2] >= size[2]).any():
                problems.append("voxel out of bounds")
                rec = rec[(rec[:, 0] < size[0]) & (rec[:, 1] < size[1]) & (rec[:, 2] < size[2])]
            if (rec[:, 3] == 0).any():
                problems.append("voxel with palette index 0")
            keys = rec[:, 0].astype(np.int64) * 65536 + rec[:, 1].astype(np.int64) * 256 + rec[:, 2]
            if len(np.unique(keys)) != len(keys):
                problems.append("duplicate voxel coordinates")
            vol[rec[:, 0], rec[:, 1], rec[:, 2]] = rec[:, 3]
            out["models"].append(vol)
            size = None
        elif kind == b"nTRN":
            nid, attrs = r.i(), r.dic()
            child, _res, layer, nf = r.i(), r.i(), r.i(), r.i()
            frames = [r.dic() for _ in range(nf)]
            out["nodes"][nid] = {"type": "nTRN", "attrs": attrs, "child": child, "layer": layer, "frames": frames}
        elif kind == b"nGRP":
            nid, attrs = r.i(), r.dic()
            out["nodes"][nid] = {"type": "nGRP", "attrs": attrs, "children": [r.i() for _ in range(r.i())]}
        elif kind == b"nSHP":
            nid, attrs = r.i(), r.dic()
            models = []
            for _ in range(r.i()):
                models.append((r.i(), r.dic()))
            out["nodes"][nid] = {"type": "nSHP", "attrs": attrs, "models": models}
        elif kind == b"LAYR":
            lid, attrs = r.i(), r.dic()
            out["layers"][lid] = attrs
        elif kind == b"RGBA":
            out["palette"] = [tuple(data[i * 4:i * 4 + 4]) for i in range(256)]
        elif kind == b"rOBJ":
            out["render"].append(r.dic())
        elif kind == b"rCAM":
            cid = r.i()
            out["cameras"][cid] = r.dic()
        pos += 12 + cs + ch
    for nid, node in out["nodes"].items():
        if node["type"] == "nSHP":
            for mid, _ in node["models"]:
                if not 0 <= mid < len(out["models"]):
                    problems.append(f"nSHP {nid} references missing model {mid}")
    return out


def palette_rgba(hex_by_index: dict) -> list:
    """Build the 255-entry RGBA list (index 1..255) from {index: '#RRGGBB'}; unused = grey ramp."""
    pal = []
    for idx in range(1, 256):
        if idx in hex_by_index:
            h = hex_by_index[idx].lstrip("#")
            pal.append((int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255))
        else:
            g = 40 + int((idx % 64) * 3.2)
            pal.append((g, g, g, 255))
    return pal
