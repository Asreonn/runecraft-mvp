"""Minimal binary glTF (GLB) reader/writer for the model performance pipeline.

Reads accessors into numpy arrays and writes a GLB back with replaced mesh primitives, keeping every other part of the
document (nodes, materials, animations, extensions) byte-for-byte. Supports what the game's exports use: one binary
buffer, no sparse accessors, no skins, no embedded images. Anything else raises Unsupported, and the pipeline then
copies that file unchanged.
"""
from __future__ import annotations

import json
import struct

import numpy as np

COMPONENT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
GLB_MAGIC = 0x46546C67


class Unsupported(Exception):
    pass


class Glb:
    def __init__(self, data: bytes):
        magic, version, _length = struct.unpack_from("<III", data, 0)
        if magic != GLB_MAGIC or version != 2:
            raise Unsupported("not a glTF 2 binary")
        json_len, json_type = struct.unpack_from("<II", data, 12)
        if json_type != 0x4E4F534A:
            raise Unsupported("first chunk is not JSON")
        self.json = json.loads(data[20:20 + json_len])
        self.bin = b""
        offset = 20 + json_len
        if offset < len(data):
            bin_len, bin_type = struct.unpack_from("<II", data, offset)
            if bin_type != 0x004E4942:
                raise Unsupported("second chunk is not BIN")
            self.bin = data[offset + 8:offset + 8 + bin_len]
        j = self.json
        if len(j.get("buffers", [])) > 1 or any("uri" in b for b in j.get("buffers", [])):
            raise Unsupported("external or multiple buffers")
        if j.get("skins") or j.get("images"):
            raise Unsupported("skins or images")
        if any("sparse" in a for a in j.get("accessors", [])):
            raise Unsupported("sparse accessor")
        for mesh in j.get("meshes", []):
            for prim in mesh["primitives"]:
                if prim.get("mode", 4) != 4 or prim.get("targets"):
                    raise Unsupported("non-triangle primitive or morph targets")

    @classmethod
    def read(cls, path: str) -> "Glb":
        with open(path, "rb") as f:
            return cls(f.read())

    def accessor(self, index: int) -> np.ndarray:
        a = self.json["accessors"][index]
        dtype = np.dtype(COMPONENT[a["componentType"]])
        width = WIDTH[a["type"]]
        count = a["count"]
        if "bufferView" not in a:
            return np.zeros((count, width), dtype)
        view = self.json["bufferViews"][a["bufferView"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", 0) or dtype.itemsize * width
        raw = np.frombuffer(self.bin, np.uint8, count=(count - 1) * stride + dtype.itemsize * width if count else 0,
                            offset=start)
        if stride == dtype.itemsize * width:
            out = raw.view(dtype).reshape(count, width).copy()
        else:
            rows = np.lib.stride_tricks.as_strided(raw, (count, dtype.itemsize * width), (stride, 1))
            out = rows.copy().view(dtype).reshape(count, width)
        if a.get("normalized") and dtype.kind in "iu":
            out = out.astype(np.float32) / np.float32(np.iinfo(dtype).max)
        return out

    def write(self, path: str, new_primitives: dict) -> None:
        """new_primitives: {(mesh_index, prim_index): {"POSITION": (n,3) f32, "NORMAL": (n,3) f32,
        optional "COLOR_0": (n,3|4) f32, optional "TEXCOORD_0": (n,2) f32,
        "indices": (m,) int}}. Primitives not listed keep their attributes.
        Replaced primitives keep only the attributes supplied by the reducer."""
        j = json.loads(json.dumps(self.json))
        replaced_accessors = set()
        for (mi, pi) in new_primitives:
            prim = self.json["meshes"][mi]["primitives"][pi]
            replaced_accessors.update(prim["attributes"].values())
            if "indices" in prim:
                replaced_accessors.add(prim["indices"])
        keep = [i for i in range(len(self.json.get("accessors", []))) if i not in replaced_accessors
                or self._used_elsewhere(i, new_primitives)]
        out = bytearray()
        views = []
        accessors = []
        remap = {}

        def add_view(data: bytes, target: int | None) -> int:
            while len(out) % 4:
                out.append(0)
            view = {"buffer": 0, "byteOffset": len(out), "byteLength": len(data)}
            if target is not None:
                view["target"] = target
            out.extend(data)
            views.append(view)
            return len(views) - 1

        # Untouched accessors (animation samplers, untouched primitives) are copied tightly packed.
        for i in keep:
            a = dict(self.json["accessors"][i])
            arr = self.accessor(i) if not self.json["accessors"][i].get("normalized") else None
            if arr is None:
                arr = self._raw_accessor(i)
            data = np.ascontiguousarray(arr).tobytes()
            a.pop("byteOffset", None)
            if "bufferView" in a:
                a["bufferView"] = add_view(data, None)
            remap[i] = len(accessors)
            accessors.append(a)

        def add_accessor(arr: np.ndarray, kind: str, target: int, minmax: bool = False) -> int:
            arr = np.ascontiguousarray(arr)
            comp = {np.dtype(np.float32): 5126, np.dtype(np.uint32): 5125, np.dtype(np.uint16): 5123}[arr.dtype]
            a = {"bufferView": add_view(arr.tobytes(), target), "componentType": comp, "count": int(arr.shape[0]),
                 "type": kind}
            if minmax:
                a["min"] = [float(v) for v in arr.min(axis=0)]
                a["max"] = [float(v) for v in arr.max(axis=0)]
            accessors.append(a)
            return len(accessors) - 1

        for mi, mesh in enumerate(j.get("meshes", [])):
            for pi, prim in enumerate(mesh["primitives"]):
                if (mi, pi) in new_primitives:
                    p = new_primitives[(mi, pi)]
                    attrs = {"POSITION": add_accessor(p["POSITION"].astype(np.float32), "VEC3", 34962, True),
                             "NORMAL": add_accessor(p["NORMAL"].astype(np.float32), "VEC3", 34962)}
                    if "COLOR_0" in p:
                        c = p["COLOR_0"].astype(np.float32)
                        attrs["COLOR_0"] = add_accessor(c, "VEC4" if c.shape[1] == 4 else "VEC3", 34962)
                    if "TEXCOORD_0" in p:
                        attrs["TEXCOORD_0"] = add_accessor(p["TEXCOORD_0"].astype(np.float32), "VEC2", 34962)
                    if "TANGENT" in p:
                        attrs["TANGENT"] = add_accessor(p["TANGENT"].astype(np.float32), "VEC4", 34962)
                    prim["attributes"] = attrs
                    idx = np.asarray(p["indices"])
                    idx = idx.astype(np.uint16 if p["POSITION"].shape[0] < 65536 else np.uint32)
                    prim["indices"] = add_accessor(idx.reshape(-1, 1), "SCALAR", 34963)
                else:
                    prim["attributes"] = {k: remap[v] for k, v in prim["attributes"].items()}
                    if "indices" in prim:
                        prim["indices"] = remap[prim["indices"]]
        for anim in j.get("animations", []):
            for s in anim["samplers"]:
                s["input"] = remap[s["input"]]
                s["output"] = remap[s["output"]]
        j["accessors"] = accessors
        j["bufferViews"] = views
        while len(out) % 4:
            out.append(0)
        j["buffers"] = [{"byteLength": len(out)}] if out else []
        blob = json.dumps(j, separators=(",", ":")).encode()
        blob += b" " * ((4 - len(blob) % 4) % 4)
        total = 12 + 8 + len(blob) + (8 + len(out) if out else 0)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", GLB_MAGIC, 2, total))
            f.write(struct.pack("<II", len(blob), 0x4E4F534A))
            f.write(blob)
            if out:
                f.write(struct.pack("<II", len(out), 0x004E4942))
                f.write(bytes(out))

    def _used_elsewhere(self, index: int, new_primitives: dict) -> bool:
        for mi, mesh in enumerate(self.json.get("meshes", [])):
            for pi, prim in enumerate(mesh["primitives"]):
                if (mi, pi) in new_primitives:
                    continue
                if index in prim["attributes"].values() or prim.get("indices") == index:
                    return True
        for anim in self.json.get("animations", []):
            for s in anim["samplers"]:
                if index in (s["input"], s["output"]):
                    return True
        return False

    def _raw_accessor(self, index: int) -> np.ndarray:
        """Normalized integer accessors are copied in their stored form (no float conversion)."""
        a = self.json["accessors"][index]
        dtype = np.dtype(COMPONENT[a["componentType"]])
        width = WIDTH[a["type"]]
        view = self.json["bufferViews"][a["bufferView"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", 0) or dtype.itemsize * width
        raw = np.frombuffer(self.bin, np.uint8, count=(a["count"] - 1) * stride + dtype.itemsize * width,
                            offset=start)
        rows = np.lib.stride_tricks.as_strided(raw, (a["count"], dtype.itemsize * width), (stride, 1))
        return rows.copy().view(dtype).reshape(a["count"], width)
