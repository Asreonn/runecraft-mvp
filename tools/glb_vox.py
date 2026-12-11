"""GLB <-> voxel grid for the installed structure models (Claude, 10 Dec 2026).

Several structure GLBs have no surviving .vox source (TODO: altar2, caravan3, cave2, tribe3, runestone2, the stalls), so
edits start from the installed model itself: every model is a single mesh of axis-aligned faces on the 0.04 lattice,
coloured either per vertex (COLOR_0) or through an atlas texture (TEXCOORD_0). `load()` rebuilds the solid voxels and
keeps the colour of EACH visible face (so untouched parts stay exactly as they were, baked light included); `save()`
meshes the grid back (greedy per plane and colour) into a vertex-coloured GLB like the existing ones.

Grid axes: x (east), y (UP), z; index = (coord - origin) / 0.04. Colours are linear RGB floats in [0, 1].

    m = load("assets/props/v2/altar2.glb"); m.save("out/altar2.glb")      # round trip
    python3 tools/glb_vox.py roundtrip IN.glb OUT.glb
"""
from __future__ import annotations

import io
import json
import struct
import sys
from collections import deque

import numpy as np

STEP = 0.04
DIRS = [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]   # face index -> outward normal


def _srgb_to_linear(c: np.ndarray) -> np.ndarray:
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _read_glb(path: str):
    b = open(path, "rb").read()
    assert b[:4] == b"glTF", path
    jl = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    off = 20 + jl
    bl = struct.unpack("<I", b[off:off + 4])[0]
    binc = b[off + 8:off + 8 + bl]

    def acc(i):
        a = j["accessors"][i]
        bv = j["bufferViews"][a["bufferView"]]
        comp = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        start = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        arr = np.frombuffer(binc, comp, a["count"] * n, start).reshape(a["count"], n) if n > 1 else \
            np.frombuffer(binc, comp, a["count"], start)
        if a.get("normalized") and comp != np.float32:
            arr = arr.astype(np.float32) / np.iinfo(comp).max
        return arr.astype(np.float32) if comp == np.float32 or a.get("normalized") else arr

    img = None
    if j.get("images"):
        from PIL import Image
        bv = j["bufferViews"][j["images"][0]["bufferView"]]
        data = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        img = np.asarray(Image.open(io.BytesIO(data)).convert("RGB"), np.float32) / 255.0
    return j, acc, img


class VoxModel:
    def __init__(self, solid: np.ndarray, face: np.ndarray, origin: np.ndarray):
        self.solid = solid            # (X, Y, Z) bool
        self.face = face              # (X, Y, Z, 6, 3) float32 linear colour per face (nan = never seen)
        self.origin = origin          # world coords of voxel (0,0,0)'s min corner

    # -- colours
    def base(self, x, y, z) -> np.ndarray:
        f = self.face[x, y, z]
        for k in (2, 0, 4, 1, 5, 3):
            if not np.isnan(f[k, 0]):
                return f[k]
        return np.array([0.5, 0.5, 0.5], np.float32)

    def save(self, path: str, name: str = "model") -> int:
        return write_glb(self, path, name)


def load(path: str) -> VoxModel:
    j, acc, img = _read_glb(path)
    prim = j["meshes"][0]["primitives"][0]
    pos = acc(prim["attributes"]["POSITION"])
    nrm = acc(prim["attributes"]["NORMAL"]) if "NORMAL" in prim["attributes"] else None
    col = acc(prim["attributes"]["COLOR_0"])[:, :3] if "COLOR_0" in prim["attributes"] else None
    if col is not None:                     # the game reads vertex colours as sRGB (scripts/glb.gd)
        col = _srgb_to_linear(np.clip(col, 0.0, 1.0)).astype(np.float32)
    uv = acc(prim["attributes"]["TEXCOORD_0"]) if "TEXCOORD_0" in prim["attributes"] else None
    idx = acc(prim["indices"]).astype(np.int64) if "indices" in prim else np.arange(len(pos))
    lo = np.floor(pos.min(0) / STEP + 1e-4) * STEP
    hi = np.ceil(pos.max(0) / STEP - 1e-4) * STEP
    size = np.round((hi - lo) / STEP).astype(int)
    X, Y, Z = (int(s) for s in size)
    solid = np.zeros((X, Y, Z), bool)
    face = np.full((X, Y, Z, 6, 3), np.nan, np.float32)
    tris = idx.reshape(-1, 3)
    for t in tris:
        p = pos[t]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(n) < 1e-12:
            continue
        if nrm is not None:
            nn = nrm[t].mean(0)
            if np.dot(nn, n) < 0:
                n = -n
        ax = int(np.argmax(np.abs(n)))
        sgn = 1 if n[ax] > 0 else -1
        fi = ax * 2 + (0 if sgn > 0 else 1)
        plane = int(round((p[0, ax] - lo[ax]) / STEP))
        vi = plane - 1 if sgn > 0 else plane
        a1, a2 = [a for a in range(3) if a != ax]
        u = (p[:, a1] - lo[a1]) / STEP
        v = (p[:, a2] - lo[a2]) / STEP
        u0, u1 = int(np.floor(u.min() + 1e-4)), int(np.ceil(u.max() - 1e-4))
        v0, v1 = int(np.floor(v.min() + 1e-4)), int(np.ceil(v.max() - 1e-4))
        # barycentric setup in the (u, v) plane
        d = (v[1] - v[2]) * (u[0] - u[2]) + (u[2] - u[1]) * (v[0] - v[2])
        if abs(d) < 1e-12:
            continue
        for cu in range(u0, u1):
            for cv in range(v0, v1):
                pu, pv = cu + 0.5, cv + 0.5
                l0 = ((v[1] - v[2]) * (pu - u[2]) + (u[2] - u[1]) * (pv - v[2])) / d
                l1 = ((v[2] - v[0]) * (pu - u[2]) + (u[0] - u[2]) * (pv - v[2])) / d
                l2 = 1 - l0 - l1
                if min(l0, l1, l2) < -1e-6:
                    continue
                if col is not None:
                    c = col[t[0]] * l0 + col[t[1]] * l1 + col[t[2]] * l2
                elif uv is not None and img is not None:
                    tu, tv = uv[t[0]] * l0 + uv[t[1]] * l1 + uv[t[2]] * l2
                    h, w = img.shape[:2]
                    c = _srgb_to_linear(img[min(h - 1, max(0, int(tv * h))), min(w - 1, max(0, int(tu * w)))])
                else:
                    c = np.array([0.6, 0.6, 0.6])
                cell = [0, 0, 0]
                cell[ax] = vi
                cell[a1] = cu
                cell[a2] = cv
                x, y, z = cell
                if 0 <= x < X and 0 <= y < Y and 0 <= z < Z:
                    solid[x, y, z] = True
                    face[x, y, z, fi] = c
    _fill_interior(solid)
    _colour_interior(solid, face)
    return VoxModel(solid, face, lo.astype(np.float32))


def _colour_interior(solid: np.ndarray, face: np.ndarray) -> None:
    """Voxels with no visible face (filled interiors) take the colour of the nearest surface voxel, so carving into a
    block exposes its own material instead of grey."""
    X, Y, Z = solid.shape
    seen = ~np.isnan(face[..., 0])                   # (X, Y, Z, 6)
    has = seen.any(-1)
    base = np.zeros((X, Y, Z, 3), np.float32)
    order = (2, 0, 4, 1, 5, 3)
    for k in reversed(order):                        # top face colour wins
        m = seen[..., k]
        base[m] = face[..., k, :][m]
    q = deque(zip(*np.nonzero(has & solid)))
    done = has & solid
    while q:
        x, y, z = q.popleft()
        for dx, dy, dz in DIRS:
            a, b, c = x + dx, y + dy, z + dz
            if 0 <= a < X and 0 <= b < Y and 0 <= c < Z and solid[a, b, c] and not done[a, b, c]:
                done[a, b, c] = True
                base[a, b, c] = base[x, y, z]
                q.append((a, b, c))
    fill = solid & ~has
    for k in range(6):
        face[..., k, :][fill] = base[fill]


def _fill_interior(solid: np.ndarray) -> None:
    """Empty cells not reachable from outside the box become solid (closed shells -> solid voxels)."""
    X, Y, Z = solid.shape
    outside = np.zeros((X + 2, Y + 2, Z + 2), bool)
    pad = np.zeros((X + 2, Y + 2, Z + 2), bool)
    pad[1:-1, 1:-1, 1:-1] = solid
    q = deque([(0, 0, 0)])
    outside[0, 0, 0] = True
    while q:
        x, y, z = q.popleft()
        for dx, dy, dz in DIRS:
            a, b, c = x + dx, y + dy, z + dz
            if 0 <= a < X + 2 and 0 <= b < Y + 2 and 0 <= c < Z + 2 and not outside[a, b, c] and not pad[a, b, c]:
                outside[a, b, c] = True
                q.append((a, b, c))
    solid |= ~outside[1:-1, 1:-1, 1:-1]


def _linear_to_srgb(c: np.ndarray) -> np.ndarray:
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def write_glb(m: VoxModel, path: str, name: str = "model") -> int:
    """Greedy rectangles per face plane (colour-independent, like the original atlas exports); each rectangle gets a
    tile of per-voxel face colours in one PNG atlas (nearest filtering, 1 px edge padding). Returns the triangle count."""
    s = m.solid
    quads = []          # (corner points[4], normal, tile (h, w, 3) linear)
    for fi, (dx, dy, dz) in enumerate(DIRS):
        ax = fi // 2
        a1, a2 = [a for a in range(3) if a != ax]
        n = np.array([dx, dy, dz], np.float32)
        sgn = dx + dy + dz
        shp = s.shape
        for layer in range(shp[ax]):
            cur = np.take(s, layer, axis=ax)
            nbi = layer + sgn
            nb = np.take(s, nbi, axis=ax) if 0 <= nbi < shp[ax] else np.zeros_like(cur)
            vis = cur & ~nb
            if not vis.any():
                continue
            fc = np.take(m.face[..., fi, :], layer, axis=ax)           # (U, V, 3)
            used = np.zeros(vis.shape, bool)
            U, V = vis.shape
            for i in range(U):
                row = vis[i]
                if not row.any():
                    continue
                for k in range(V):
                    if not vis[i, k] or used[i, k]:
                        continue
                    w = 1
                    while k + w < V and vis[i, k + w] and not used[i, k + w]:
                        w += 1
                    h = 1
                    while i + h < U and vis[i + h, k:k + w].all() and not used[i + h, k:k + w].any():
                        h += 1
                    used[i:i + h, k:k + w] = True
                    tile = fc[i:i + h, k:k + w].copy()
                    bad = np.isnan(tile[..., 0])
                    if bad.any():
                        for (ti, tk) in zip(*np.nonzero(bad)):
                            cell = [0, 0, 0]
                            cell[ax] = layer
                            cell[a1] = i + ti
                            cell[a2] = k + tk
                            tile[ti, tk] = m.base(*cell)
                    plane = layer + (1 if sgn > 0 else 0)
                    pts = []
                    for (du, dv) in ((0, 0), (h, 0), (h, w), (0, w)):
                        q = [0.0, 0.0, 0.0]
                        q[ax] = plane
                        q[a1] = i + du
                        q[a2] = k + dv
                        pts.append(np.array(q, np.float32) * STEP + m.origin)
                    quads.append((pts, n, tile))
    # shelf-pack tiles (+1 px padding each side)
    order = sorted(range(len(quads)), key=lambda q: -quads[q][2].shape[0])
    area = sum((t[2].shape[0] + 2) * (t[2].shape[1] + 2) for t in quads)
    W = 64
    while W * W < area * 1.3:
        W *= 2
    place, x, y, rowh = {}, 0, 0, 0
    for q in order:
        h, w = quads[q][2].shape[:2]
        if w + 2 > W:
            W = 1 << int(np.ceil(np.log2(w + 2)))
        if x + w + 2 > W:
            x, y, rowh = 0, y + rowh, 0
        place[q] = (x + 1, y + 1)
        x += w + 2
        rowh = max(rowh, h + 2)
    H = 1 << int(np.ceil(np.log2(max(1, y + rowh))))
    atlas = np.zeros((H, W, 3), np.float32)
    verts, norms, uvs, inds = [], [], [], []
    for q, (pts, n, tile) in enumerate(quads):
        h, w = tile.shape[:2]
        px, py = place[q]
        t = np.pad(tile, ((1, 1), (1, 1), (0, 0)), mode="edge")
        atlas[py - 1:py + h + 1, px - 1:px + w + 1] = t
        # tile row = a1 (du), column = a2 (dv)
        uv = [((px) / W, (py) / H), ((px) / W, (py + h) / H), ((px + w) / W, (py + h) / H), ((px + w) / W, (py) / H)]
        tri_order = [0, 1, 2, 0, 2, 3]
        if np.dot(np.cross(pts[1] - pts[0], pts[2] - pts[0]), n) < 0:
            tri_order = [0, 2, 1, 0, 3, 2]
        b0 = len(verts)
        verts += pts
        norms += [n] * 4
        uvs += uv
        inds += [b0 + o for o in tri_order]
    img = (np.round(_linear_to_srgb(atlas) * 255)).astype(np.uint8)
    _write(path, name, np.array(verts, np.float32), np.array(norms, np.float32), np.array(uvs, np.float32),
           np.array(inds, np.uint32), img)
    return len(inds) // 3


def _write(path, name, v, n, uv, idx, img):
    from PIL import Image
    buf = io.BytesIO()
    Image.fromarray(img).save(buf, "PNG")
    png = buf.getvalue()
    blobs = [v.tobytes(), n.tobytes(), uv.tobytes(), idx.tobytes(), png]
    specs = [("VEC3", 5126, len(v), 34962), ("VEC3", 5126, len(n), 34962), ("VEC2", 5126, len(uv), 34962),
             ("SCALAR", 5125, len(idx), 34963), None]
    views, accs, off, binb = [], [], 0, b""
    for i, blob in enumerate(blobs):
        pad = (4 - off % 4) % 4
        binb += b"\0" * pad
        off += pad
        view = {"buffer": 0, "byteOffset": off, "byteLength": len(blob)}
        if specs[i] is not None:
            view["target"] = specs[i][3]
            typ, comp, cnt, _ = specs[i]
            a = {"bufferView": i, "componentType": comp, "count": cnt, "type": typ}
            if i == 0:
                a["min"] = v.min(0).tolist()
                a["max"] = v.max(0).tolist()
            accs.append(a)
        views.append(view)
        binb += blob
        off += len(blob)
    js = {"asset": {"version": "2.0", "generator": "RuneCraft glb_vox.py"}, "scene": 0,
          "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
          "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                                                     "indices": 3, "material": 0}]}],
          "materials": [{"name": "atlas_matte", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0},
                                                                          "metallicFactor": 0.0, "roughnessFactor": 0.9}}],
          "samplers": [{"magFilter": 9728, "minFilter": 9986, "wrapS": 33071, "wrapT": 33071}],
          "textures": [{"sampler": 0, "source": 0}], "images": [{"bufferView": 4, "mimeType": "image/png"}],
          "buffers": [{"byteLength": len(binb)}], "bufferViews": views, "accessors": accs}
    jb = json.dumps(js, separators=(",", ":")).encode()
    jb += b" " * ((4 - len(jb) % 4) % 4)
    binb += b"\0" * ((4 - len(binb) % 4) % 4)
    total = 12 + 8 + len(jb) + 8 + len(binb)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A) + jb)
        f.write(struct.pack("<II", len(binb), 0x004E4942) + binb)


if __name__ == "__main__":
    if sys.argv[1] == "roundtrip":
        m = load(sys.argv[2])
        tri = m.save(sys.argv[3])
        print("roundtrip", sys.argv[2], "voxels", int(m.solid.sum()), "size", m.solid.shape, "tris", tri)
