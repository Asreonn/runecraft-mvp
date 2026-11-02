#!/usr/bin/env python3
"""Colour-only variant of a VOX file: rewrites RGBA entries, every other byte preserved.

Never touches the source. Refuses to overwrite. Verifies afterwards that all
non-RGBA chunks are byte-identical and voxel data is unchanged.
  python production/tileset/pipeline/tools/recolor_tower.py SRC DST idx=#RRGGBB [idx=#RRGGBB ...]
"""
import hashlib
import struct
import sys
from pathlib import Path


def chunks(raw):
    pos, out = 20, []
    while pos < len(raw):
        k, cs, ch = struct.unpack_from("<4sII", raw, pos)
        out.append((k, pos, pos + 12 + cs + ch))
        pos += 12 + cs + ch
    return out


def main():
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    edits = {int(a.split("=")[0]): a.split("=")[1].lstrip("#") for a in sys.argv[3:]}
    if dst.exists():
        sys.exit(f"refusing to overwrite {dst}")
    raw = bytearray(src.read_bytes())
    rgba = [c for c in chunks(raw) if c[0] == b"RGBA"]
    if len(rgba) != 1:
        sys.exit("expected exactly one RGBA chunk")
    base = rgba[0][1] + 12
    before = {}
    for idx, hx in edits.items():
        if not 1 <= idx <= 255:
            sys.exit(f"bad index {idx}")
        o = base + (idx - 1) * 4
        before[idx] = "#%02X%02X%02X" % tuple(raw[o:o + 3])
        raw[o:o + 3] = bytes(int(hx[i:i + 2], 16) for i in (0, 2, 4))
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(bytes(raw))
    a, b = src.read_bytes(), dst.read_bytes()
    ca, cb = chunks(a), chunks(b)
    assert [c[0] for c in ca] == [c[0] for c in cb] and len(a) == len(b)
    diff = [k.decode() for (k, s, e), (_, s2, e2) in zip(ca, cb) if a[s:e] != b[s2:e2]]
    assert diff == ["RGBA"], diff
    print(f"source {src} sha256 {hashlib.sha256(a).hexdigest()}")
    print(f"output {dst} sha256 {hashlib.sha256(b).hexdigest()}")
    print("changed chunks:", diff, "| all other chunks byte-identical:", len(ca) - 1)
    for idx in edits:
        print(f"  index {idx}: {before[idx]} -> #{edits[idx].upper()}")


if __name__ == "__main__":
    main()
