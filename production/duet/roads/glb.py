"""Minimal GLB read/write for the game's voxel tiles (POSITION, NORMAL, COLOR_0 float vec4, optional TEXCOORD_0)."""
import json, struct, numpy as np

def read(path):
    b = open(path, 'rb').read()
    jl = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    off = 20 + jl
    bl = struct.unpack('<I', b[off:off + 4])[0]
    bin_ = b[off + 8: off + 8 + bl]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
        dt = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8, 5120: np.int8, 5122: np.int16}[a['componentType']]
        n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        start = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        stride = v.get('byteStride')
        isz = np.dtype(dt).itemsize
        if stride and stride != n * isz:
            raw = np.frombuffer(bin_, np.uint8, a['count'] * stride, start).reshape(a['count'], stride)[:, :n * isz]
            arr = np.frombuffer(raw.tobytes(), dt)
        else:
            arr = np.frombuffer(bin_, dt, a['count'] * n, start)
        if a.get('normalized'):
            arr = arr.astype(float) / np.iinfo(dt).max
        return arr.reshape(a['count'], n) if n > 1 else arr
    # collect all primitives, apply node transforms (translation/scale only, plus matrices)
    P, C, I = [], [], []
    def node_mat(n):
        M = np.eye(4)
        if 'matrix' in n: M = np.array(n['matrix']).reshape(4, 4).T
        else:
            T = np.eye(4); T[:3, 3] = n.get('translation', [0, 0, 0])
            S = np.diag(n.get('scale', [1, 1, 1]) + [1])
            q = n.get('rotation', [0, 0, 0, 1]); x, y, z, w = q
            R = np.eye(4); R[:3, :3] = [[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]
            M = T @ R @ S
        return M
    def walk(ni, M):
        n = j['nodes'][ni]; M = M @ node_mat(n)
        if 'mesh' in n:
            for pr in j['meshes'][n['mesh']]['primitives']:
                p = acc(pr['attributes']['POSITION']).astype(float)
                p = (np.c_[p, np.ones(len(p))] @ M.T)[:, :3]
                c = acc(pr['attributes']['COLOR_0']).astype(float)[:, :3] if 'COLOR_0' in pr['attributes'] else np.ones((len(p), 3))
                idx = acc(pr['indices']).astype(int)
                I.append(idx + sum(len(x) for x in P)); P.append(p); C.append(c)
        for ch in n.get('children', []): walk(ch, M)
    for ni in j['scenes'][j.get('scene', 0)]['nodes']: walk(ni, np.eye(4))
    return np.vstack(P), np.vstack(C), np.concatenate(I).reshape(-1, 3), j

def raster(path, n=50):
    """Top surface per voxel: H (in voxels, 0 = grass), colour. Index [row k, col i]: col i -> x, row k -> z (k=0 at z=-1 = north)."""
    P, C, T, _ = read(path)
    H = np.full((n, n), -99.0); Col = np.zeros((n, n, 3))
    vox = 2.0 / n
    for t in T:
        a, b, c = P[t]
        nrm = np.cross(b - a, c - a)
        if np.linalg.norm(nrm) == 0 or nrm[1] / np.linalg.norm(nrm) < 0.9: continue
        xs, zs = P[t][:, 0], P[t][:, 2]
        i0, i1 = int(np.floor((xs.min() + 1) / vox + 1e-6)), int(np.ceil((xs.max() + 1) / vox - 1e-6))
        k0, k1 = int(np.floor((zs.min() + 1) / vox + 1e-6)), int(np.ceil((zs.max() + 1) / vox - 1e-6))
        y = a[1]
        for i in range(max(0, i0), min(n, i1)):
            for k in range(max(0, k0), min(n, k1)):
                px, pz = -1 + (i + .5) * vox, -1 + (k + .5) * vox
                # barycentric inside test in xz
                v0, v1, v2 = np.array([c[0]-a[0], c[2]-a[2]]), np.array([b[0]-a[0], b[2]-a[2]]), np.array([px-a[0], pz-a[2]])
                d00, d01, d11, d20, d21 = v0@v0, v0@v1, v1@v1, v2@v0, v2@v1
                den = d00 * d11 - d01 * d01
                if den == 0: continue
                u = (d11 * d20 - d01 * d21) / den; w = (d00 * d21 - d01 * d20) / den
                if u >= -1e-6 and w >= -1e-6 and u + w <= 1 + 1e-6 and y > H[k, i]:
                    H[k, i] = y; Col[k, i] = C[t].mean(0)
    return np.round(H / vox).astype(int), Col

def write(path, name, pos, nrm, col, idx, uv=None):
    pos = np.asarray(pos, np.float32); nrm = np.asarray(nrm, np.float32); col = np.asarray(col, np.float32)
    idx = np.asarray(idx, np.uint32 if len(pos) > 65535 else np.uint16).ravel()
    blobs = [pos.tobytes(), nrm.tobytes(), col.tobytes()]
    attrs = {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}
    accs = [{"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": pos.min(0).tolist(), "max": pos.max(0).tolist()},
            {"bufferView": 1, "componentType": 5126, "count": len(pos), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(pos), "type": "VEC4"}]
    if uv is not None:
        uv = np.asarray(uv, np.float32); blobs.append(uv.tobytes()); attrs["TEXCOORD_0"] = 3
        accs.append({"bufferView": 3, "componentType": 5126, "count": len(pos), "type": "VEC2"})
    blobs.append(idx.tobytes())
    accs.append({"bufferView": len(blobs) - 1, "componentType": 5125 if idx.dtype == np.uint32 else 5123, "count": len(idx), "type": "SCALAR"})
    views, data = [], b""
    for bl in blobs:
        while len(data) % 4: data += b"\0"
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(bl)}); data += bl
    while len(data) % 4: data += b"\0"
    j = {"asset": {"version": "2.0", "generator": "Duet road tiles (13 Dec 2026)"}, "scene": 0, "scenes": [{"nodes": [0]}],
         "nodes": [{"name": name, "mesh": 0}],
         "materials": [{"name": "vcol_matte", "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.9}}],
         "meshes": [{"name": name, "primitives": [{"attributes": attrs, "indices": len(accs) - 1, "material": 0, "mode": 4}]}],
         "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4: js += b" "
    out = b"glTF" + struct.pack("<II", 2, 12 + 8 + len(js) + 8 + len(data))
    out += struct.pack("<I", len(js)) + b"JSON" + js + struct.pack("<I", len(data)) + b"BIN\0" + data
    open(path, "wb").write(out)
