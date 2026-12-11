#!/usr/bin/env python3
"""Model inventory of the downloaded CC0 packs -> production/kenney/inventory.json.

  python3 tools/kenney_inventory.py /home/asreonn/Downloads/assets
Packs: every folder under "<root>/OpenGameAsset.net - Kenney Game Assets All-in-1/.../3D assets" plus every other
extracted pack folder directly under <root> (standalone Kenney kits, KayKit packs). Reads file names only (no model
content). Per model the first format found: GLB, glTF, OBJ, FBX; animation-only and Unity-variant folders skipped.
"""
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
out = Path(__file__).resolve().parents[1] / "production/kenney/inventory.json"
SKIP = ("animation", "fbx(unity)", "__macosx")
packs = []
for allin1 in root.glob("*All-in-1*/*/*/3D assets"):
    packs += [(p.name, p) for p in sorted(allin1.iterdir()) if p.is_dir()]
for p in sorted(root.iterdir()):
    if p.is_dir() and "All-in-1" not in p.name:
        packs.append((p.name, p))
inv = {}
for name, pack in packs:
    stems, fmts = {}, set()
    for ext in ("glb", "gltf", "obj", "fbx"):   # per model: the first format that exists
        for f in sorted(pack.rglob(f"*.{ext}")):
            if any(s in str(f.relative_to(pack)).lower() for s in SKIP) or f.stem in stems:
                continue
            stems[f.stem] = str(f.relative_to(root))
            fmts.add(ext)
    fmt = ",".join(sorted(fmts)) or None
    stems = dict(sorted(stems.items()))
    inv[name] = {"root": str(pack.relative_to(root)), "format": fmt, "count": len(stems), "models": stems}
out.write_text(json.dumps({"source": str(root), "packs": inv}, indent=1))
print(sum(v["count"] for v in inv.values()), "models in", len(inv), "packs ->", out)
