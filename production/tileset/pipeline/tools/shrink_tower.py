#!/usr/bin/env python3
"""Structure-preserving voxel reduction of a hand-made VOX model (new file only).

Per axis, the coordinates where the shape changes ("feature planes") are kept; only the runs of
identical slices between them are shortened, so every step, ledge, slot and colour band survives
with >= 1 voxel, in the same order. Mirror symmetry is preserved by solving half an axis and
mirroring. All non-geometry chunks (RGBA, MATL, rOBJ, rCAM, LAYR, NOTE, META, empty models) are
copied byte-for-byte; only model 0's SIZE/XYZI and its nTRN translation are rewritten.

  python production/tileset/pipeline/tools/shrink_tower.py SRC DST --size 32
"""
import argparse
import hashlib
import struct
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from voxcore.vox_io import read_vox  # noqa: E402


def runs(vol, axis):
    """Split an axis into runs of identical consecutive slices -> list of (start, length)."""
    n = vol.shape[axis]
    out, start = [], 0
    for i in range(1, n + 1):
        if i == n or not np.array_equal(np.take(vol, i, axis), np.take(vol, i - 1, axis)):
            out.append((start, i - start))
            start = i
    return out


def allocate(lengths, target):
    """Shrink run lengths to sum to target; every run keeps >= 1; largest-remainder rounding."""
    total = sum(lengths)
    if target < len(lengths):
        raise ValueError(f"cannot fit {len(lengths)} feature runs into {target} voxels")
    raw = [max(1.0, l * target / total) for l in lengths]
    new = [max(1, int(np.floor(r))) for r in raw]
    order = sorted(range(len(raw)), key=lambda i: -(raw[i] - np.floor(raw[i])))
    k = 0
    while sum(new) < target:
        new[order[k % len(order)]] += 1
        k += 1
    order = sorted(range(len(new)), key=lambda i: -new[i])
    k = 0
    while sum(new) > target:
        i = order[k % len(order)]
        if new[i] > 1:
            new[i] -= 1
        k += 1
    return new


def axis_map(vol, axis, target, symmetric):
    """Return source index for each destination index along `axis`."""
    n = vol.shape[axis]
    if symmetric and n % 2 == 0 and target % 2 == 0:
        half = np.take(vol, range(n // 2), axis)
        m = axis_map(half, axis, target // 2, False)
        return m + [n - 1 - i for i in reversed(m)]
    rs = runs(vol, axis)
    new = allocate([l for _, l in rs], target)
    src = []
    for (s, l), nl in zip(rs, new):
        src += [s + min(int(j * l / nl), l - 1) for j in range(nl)]
    return src


def chunks(raw):
    pos, out = 20, []
    while pos < len(raw):
        k, cs, ch = struct.unpack_from("<4sII", raw, pos)
        out.append((k, raw[pos:pos + 12 + cs + ch]))
        pos += 12 + cs + ch
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src", type=Path)
    ap.add_argument("dst", type=Path)
    ap.add_argument("--size", type=int, default=32)
    a = ap.parse_args()
    if a.dst.exists():
        sys.exit(f"refusing to overwrite {a.dst}")
    parsed = read_vox(a.src)
    vol = parsed["models"][0]
    sym = {ax: np.array_equal(vol, np.flip(vol, ax)) for ax in (0, 1)}
    maps = [axis_map(vol, ax, a.size, sym.get(ax, False)) for ax in range(3)]
    small = vol[np.ix_(maps[0], maps[1], maps[2])]
    # feature check: same number of distinct runs on every axis => no feature merged or lost
    kept = {ax: (len(runs(vol, ax)), len(runs(small, ax))) for ax in range(3)}
    raw = a.src.read_bytes()
    out, model = b"", 0
    for kind, data in chunks(raw):
        if kind == b"SIZE" and model == 0:
            data = b"SIZE" + struct.pack("<II", 12, 0) + struct.pack("<iii", *small.shape)
        elif kind == b"XYZI":
            if model == 0:
                xs, ys, zs = np.nonzero(small)
                rec = np.stack([xs, ys, zs, small[xs, ys, zs]], 1).astype(np.uint8).tobytes()
                body = struct.pack("<i", len(xs)) + rec
                data = b"XYZI" + struct.pack("<II", len(body), 0) + body
            model += 1
        elif kind == b"nTRN":   # keep the model's bottom on z=0: _t z = size/2 instead of 20
            old_t = f"0 0 {vol.shape[2] // 2}".encode()
            new_t = f"0 0 {a.size // 2}".encode()
            needle = struct.pack("<i", len(old_t)) + old_t
            if needle in data:
                content = data[12:].replace(needle, struct.pack("<i", len(new_t)) + new_t)
                data = b"nTRN" + struct.pack("<II", len(content), 0) + content
        out += data
    full = b"VOX " + raw[4:8] + b"MAIN" + struct.pack("<II", 0, len(out)) + out
    a.dst.parent.mkdir(parents=True, exist_ok=True)
    a.dst.write_bytes(full)
    back = read_vox(a.dst)
    same = sum(1 for (k1, d1), (k2, d2) in zip(chunks(raw), chunks(full)) if d1 == d2)
    print(f"source {a.src} {vol.shape} {int(np.count_nonzero(vol))} vox sha256 {hashlib.sha256(raw).hexdigest()[:16]}")
    print(f"output {a.dst} {small.shape} {int(np.count_nonzero(small))} vox sha256 {hashlib.sha256(full).hexdigest()[:16]}")
    print(f"symmetry x/y kept: {sym}; feature runs per axis (src, dst): {kept}")
    print(f"chunks byte-identical: {same}/{len(chunks(raw))}; parse problems: {back['problems']}")
    print(f"colour counts equal set: {sorted(np.unique(vol[vol>0]).tolist()) == sorted(np.unique(small[small>0]).tolist())}")


if __name__ == "__main__":
    main()
