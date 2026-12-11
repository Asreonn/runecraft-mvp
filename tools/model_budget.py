#!/usr/bin/env python3
"""Measure triangle, vertex, draw-call, material and file-size budgets for RuneCraft GLBs (2026-12-08).

Inspects the four model families relevant to Run v3 maps:
  - castle      (castle5 + plaza + crystal + stall_castle; plus castle4 & castle2 references)
  - v3_props    (assets/props/v3_*.glb)
  - bodies      (assets/units/bodies/*.glb — attacker & supporter tower bodies + animated parts)
  - decor       (assets/props/deco_*.glb — trees, rocks, bushes, flowers, grass, reeds)

Usage:
  python3 tools/model_budget.py [--json tests/artifacts/v3_castle/budget_before.json]
  python3 tools/model_budget.py --compare BEFORE.json [--json AFTER.json]
"""
from __future__ import annotations

import argparse
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

CASTLE4_INSTANCES = {
    "assets/props/v2/castle4.glb": 1,
    "assets/props/v2/castle4_crystal.glb": 1,
    "assets/props/v2/castle4_q_market.glb": 1,
    "assets/props/v2/castle4_q_smithy.glb": 1,
    "assets/props/v2/castle4_q_store.glb": 1,
    "assets/props/v2/castle4_q_watch.glb": 1,
    "assets/props/v2/castle4_gate.glb": 4,
    "assets/props/v2/castle4_wall.glb": 8,
    "assets/props/v2/castle4_corner.glb": 4,
}

CASTLE5_INSTANCES = {
    "assets/props/v2/castle5.glb": 1,
    "assets/props/v2/castle5_crystal.glb": 1,
    "assets/props/v2/castle5_plaza.glb": 1,
}

STALL_CASTLE_INSTANCES = {
    "assets/props/v2/stall_castle.glb": 1,
    "assets/props/v2/stall_castle_flag.glb": 1,
}


def inspect_glb(path: Path) -> dict:
    raw = path.read_bytes()
    jlen = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + jlen])
    tris = 0
    verts = 0
    prims = 0
    has_vcol = False
    has_uv = False
    mn = [1e9, 1e9, 1e9]
    mx = [-1e9, -1e9, -1e9]
    for mesh in doc.get("meshes", []):
        for pr in mesh.get("primitives", []):
            prims += 1
            attrs = pr.get("attributes", {})
            if "COLOR_0" in attrs:
                has_vcol = True
            if "TEXCOORD_0" in attrs:
                has_uv = True
            pos_acc = doc["accessors"][attrs["POSITION"]]
            verts += int(pos_acc["count"])
            if "min" in pos_acc and "max" in pos_acc:
                for k in range(3):
                    mn[k] = min(mn[k], float(pos_acc["min"][k]))
                    mx[k] = max(mx[k], float(pos_acc["max"][k]))
            if "indices" in pr:
                tris += int(doc["accessors"][pr["indices"]]["count"]) // 3
            else:
                tris += int(pos_acc["count"]) // 3
    size = [round(mx[k] - mn[k], 3) for k in range(3)] if mn[0] < 1e8 else [0.0, 0.0, 0.0]
    return {
        "path": str(path.relative_to(ROOT)),
        "tris": tris,
        "verts": verts,
        "draws": prims,
        "materials": len(doc.get("materials", [])),
        "textures": len(doc.get("textures", [])),
        "has_vcol": has_vcol,
        "has_uv": has_uv,
        "bytes": len(raw),
        "size": size,
        "generator": doc.get("asset", {}).get("generator", ""),
    }


def summarize_group(label: str, items: list[dict], counts: dict[str, int] | None = None) -> dict:
    total_tris = 0
    total_verts = 0
    total_draws = 0
    total_mats = 0
    total_bytes = 0
    max_item = None
    for it in items:
        c = counts.get(it["path"], 1) if counts else 1
        total_tris += it["tris"] * c
        total_verts += it["verts"] * c
        total_draws += it["draws"] * c
        total_mats += it["materials"] * c
        total_bytes += it["bytes"]
        if max_item is None or it["tris"] > max_item["tris"]:
            max_item = it
    n = len(items)
    return {
        "group": label,
        "files": n,
        "instances": sum(counts.get(it["path"], 1) for it in items) if counts else n,
        "tris": total_tris,
        "verts": total_verts,
        "draws": total_draws,
        "materials": total_mats,
        "bytes": total_bytes,
        "avg_tris": round(total_tris / max(1, n), 1),
        "max_tris": max_item["tris"] if max_item else 0,
        "max_file": Path(max_item["path"]).name if max_item else "",
    }


def collect() -> dict:
    families = {}
    groups = [
        ("castle4_placed", sorted(ROOT / p for p in CASTLE4_INSTANCES if (ROOT / p).exists()), CASTLE4_INSTANCES),
        ("castle5_placed", sorted(ROOT / p for p in CASTLE5_INSTANCES if (ROOT / p).exists()), CASTLE5_INSTANCES),
        ("stall_castle", sorted(ROOT / p for p in STALL_CASTLE_INSTANCES if (ROOT / p).exists()), STALL_CASTLE_INSTANCES),
        ("v3_props", sorted(ROOT.glob("assets/props/v3_*.glb")), None),
        ("tower_bodies", sorted(ROOT.glob("assets/units/bodies/*.glb")), None),
        ("decor", sorted(ROOT.glob("assets/props/deco_*.glb")), None),
        ("camp4", sorted(ROOT.glob("assets/props/v2/camp4_*.glb")), None),
    ]
    all_files = {}
    summary = {}
    for label, paths, counts in groups:
        items = [inspect_glb(p) for p in paths]
        for it in items:
            all_files[it["path"]] = it
        summary[label] = summarize_group(label, items, counts)
        families[label] = items
    return {"summary": summary, "files": all_files}


def print_table(data: dict) -> None:
    print("| Family | Files | Inst | Tris | Avg Tris | Max Tris (file) | Draws | Size (KB) |")
    print("|---|---:|---:|---:|---:|---|---:|---:|")
    for label, s in data["summary"].items():
        mx = f"{s['max_tris']:,} (`{s['max_file']}`)" if s["max_file"] else "0"
        print(f"| `{label}` | {s['files']} | {s['instances']} | {s['tris']:,} | {s['avg_tris']:.1f} | {mx} | {s['draws']} | {s['bytes'] / 1024:.1f} |")


def print_compare(before: dict, after: dict) -> None:
    print("| Family | Before Tris | After Tris | Delta | Reduction | Before KB | After KB |")
    print("|---|---:|---:|---:|---:|---:|---:|")
    keys = list(dict.fromkeys(list(before["summary"].keys()) + list(after["summary"].keys())))
    for k in keys:
        b = before["summary"].get(k, {"tris": 0, "bytes": 0})
        a = after["summary"].get(k, {"tris": 0, "bytes": 0})
        bt, at = b["tris"], a["tris"]
        delta = at - bt
        pct = (100.0 * delta / bt) if bt > 0 else 0.0
        print(f"| `{k}` | {bt:,} | {at:,} | {delta:+,} | {pct:+.1f}% | {b['bytes']/1024:.1f} | {a['bytes']/1024:.1f} |")


def main() -> None:
    ap = argparse.ArgumentParser(description="RuneCraft GLB model budget inspector")
    ap.add_argument("--json", type=Path, default=None, help="Write JSON snapshot to path")
    ap.add_argument("--compare", type=Path, default=None, help="Compare against a baseline JSON snapshot")
    ap.add_argument("--detail", type=str, default="", help="Print per-file table for a family prefix (e.g. v3_props, decor)")
    args = ap.parse_args()

    data = collect()
    if args.compare:
        before = json.loads(args.compare.read_text())
        print_compare(before, data)
    else:
        print_table(data)

    if args.detail:
        print(f"\n### Detail: {args.detail}")
        print("| File | Tris | Draws | Mats | Tex | VCol | UV | KB | Size |")
        print("|---|---:|---:|---:|---:|---|---|---:|---|")
        for p, it in sorted(data["files"].items()):
            if args.detail in p or (args.detail == "v3_props" and "v3_" in p) or (args.detail == "decor" and "deco_" in p) or (args.detail == "bodies" and "units/bodies/" in p):
                print(f"| `{Path(p).name}` | {it['tris']:,} | {it['draws']} | {it['materials']} | {it['textures']} | {it['has_vcol']} | {it['has_uv']} | {it['bytes']/1024:.1f} | {it['size']} |")

    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(data, indent=1) + "\n")


if __name__ == "__main__":
    main()
