#!/usr/bin/env python3
"""RuneCraft terrain factory CLI (no Blender; numpy + MagicaVoxel-format writer).

  python production/tileset/pipeline/cli.py generate [--ids a,b] [--family grass|paths|rivers|bridges|decorations] [--all]
  python production/tileset/pipeline/cli.py validate [--ids ...]          # re-reads files from disk
  python production/tileset/pipeline/cli.py export-glb [--ids ...]        # via project production/tools/export/vox_to_glb.py
  python production/tileset/pipeline/cli.py catalog                        # writes design/tile_catalog.json
"""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent                                   # production/tileset
PROJECT = ROOT.parents[1]
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(PROJECT / "production" / "tools" / "voxel"))

import numpy as np  # noqa: E402

from voxcore.vox_io import Scene, Instance, write_vox, read_vox, palette_rgba, bottom_translation  # noqa: E402
from voxcore.volume import rotate_mask, mask_dict  # noqa: E402
from generator import catalog as cat  # noqa: E402
from generator import decorations as deco  # noqa: E402
from validators import checks  # noqa: E402

PAL_DOC = json.loads((ROOT / "design" / "palette.json").read_text())
PAL = {k: v["index"] for k, v in PAL_DOC["colors"].items()}
PAL_HEX = {v["index"]: v["hex"] for v in PAL_DOC["colors"].values()}
SCALE = json.loads((PROJECT / "production" / "specs" / "voxel_scale.json").read_text())
GEN = ROOT / "generated"
VOX_UNIT = SCALE["voxel_world_units"]

# MagicaVoxel render settings embedded in every file (keys as written by MV 0.99.7)
RENDER = [
    {"_type": "_inf", "_i": "0.85", "_k": "255 246 230", "_angle": "55 35", "_area": "0.07", "_disk": "0"},
    {"_type": "_uni", "_i": "0.6", "_k": "220 232 255"},
    {"_type": "_film", "_expo": "1", "_vig": "0", "_aces": "0", "_gam": "2.2"},
    {"_type": "_bg", "_color": "52 58 64"},
    {"_type": "_ground", "_color": "52 58 64", "_hor": "0.1"},
    {"_type": "_setting", "_ground": "0", "_grid": "0", "_edge": "0", "_bg_c": "1", "_bg_a": "0",
     "_scale": "1 1 1", "_cell": "1"},
]


def all_entries():
    out = []
    for t in cat.TILES:
        out.append(dict(t, kind="tile", tone="a", base_id=t["id"]))
        if t.get("tones"):
            out.append(dict(t, id=t["id"] + "_b", kind="tile", tone="b", base_id=t["id"]))
    return out + [dict(d, kind="prop", tone=None, base_id=d["id"]) for d in deco.PROPS]


def tone_swap(vol):
    lut = np.arange(256, dtype=np.uint8)
    for a, b in cat.TONE_SWAP:
        lut[PAL[a]], lut[PAL[b]] = PAL[b], PAL[a]
    return lut[vol]


def tile_masks(tid):
    e = next(x for x in all_entries() if x["id"] == tid)
    return {"land": e.get("land", 0), "water": e.get("water", 0)}


def select(args):
    items = all_entries()
    if args.ids:
        want = set(args.ids.split(","))
        items = [i for i in items if i["id"] in want]
        missing = want - {i["id"] for i in items}
        if missing:
            sys.exit(f"unknown ids: {sorted(missing)}")
    elif args.family:
        items = [i for i in items if i["family"] == args.family]
    elif not args.all:
        sys.exit("give --ids, --family or --all")
    return items


def build_volume(entry):
    if entry["kind"] == "tile":
        tb = entry["fn"](PAL, **entry["kw"])
        v = (tb.build_layered() if tb.layered else tb.build()).v
        return tone_swap(v) if entry["tone"] == "b" else v
    return entry["fn"](PAL, **entry["kw"])


def path_for(entry):
    return GEN / entry["family"] / f"{entry['id']}.vox"


def metadata(entry, vol, file):
    sha = hashlib.sha256(file.read_bytes()).hexdigest()
    m = {
        "id": entry["id"], "family": entry["family"], "kind": entry["kind"],
        "file": str(file.relative_to(ROOT)), "sha256": sha,
        "dimensions_voxels": list(vol.shape), "occupied_voxels": int(np.count_nonzero(vol)),
        "palette": cat.PALETTE_ID, "palette_indices": sorted(np.unique(vol[vol > 0]).tolist()),
        "voxel_world_units": VOX_UNIT, "scale_contract_revision": SCALE["contract_revision"],
        "coordinate_convention": "VOX +X east, +Y north, +Z up; Godot (X,Y,Z)->(X,Z,-Y)*0.04",
        "rotation_degrees": 0, "seed": entry.get("seed", 0),
        "checker_tone": entry.get("tone"), "tone_of": entry.get("base_id"),
        "generator": f"production/tileset/pipeline/generator/{'catalog.py' if entry['kind']=='tile' else 'decorations.py'}:{entry['fn'].__name__}",
        "generator_params": {k: (v if isinstance(v, (int, float, str, bool, type(None))) else str(v)) for k, v in entry["kw"].items()},
        "source": "AI-generated (Claude, procedural)", "approval_status": "candidate", "notes": entry.get("notes", ""),
    }
    if entry["kind"] == "tile":
        land, water = entry["land"], entry["water"]
        m.update({
            "footprint_cells": [1, 1], "pivot": "horizontal centre, source Z=4 (ground surface = world y 0)",
            "land_mask": land, "water_mask": water,
            "path_connections": mask_dict(land), "water_connections": mask_dict(water),
            "path_width_voxels": 20 if land else 0, "water_width_voxels": 20 if water else 0,
            "ground_height_voxels": 4, "level": entry.get("level", 0),
            "surface_height_voxels": cat.tl.level_height(entry.get("level", 0)), "level_step_voxels": cat.tl.LEVEL_STEP,
            "edge_levels": {k: (entry["edge_levels"] or {}).get(b, entry.get("level", 0)) for k, b in (("north", 1), ("east", 2), ("south", 4), ("west", 8))} if entry.get("edge_levels") else None, "path_surface_height_voxels": 3 if land else None,
            "water_surface_height_voxels": 2 if water else None,
            "bridge_deck_height_voxels": 6 if entry["family"] == "bridges" and land and water else None,
            "ground_walkable": bool(land), "water_traversable": bool(water),
            "buildable": not land and not water and not entry.get("uneven"),
            "decoration_clearance": "path/water channel and 2 voxels around it stay free",
        })
        rots = []
        seen = {(land, water)}
        for k in (1, 2, 3):
            key = (rotate_mask(land, k), rotate_mask(water, k))
            if key in seen and (land or water):
                continue
            seen.add(key)
            rots.append({"rotation_degrees": k * 90, "land_mask": key[0], "water_mask": key[1],
                         "path_connections": mask_dict(key[0]), "water_connections": mask_dict(key[1])})
        m["derived_rotations"] = rots if (land or water) else [
            {"rotation_degrees": k * 90, "note": "visual variety only"} for k in (1, 2, 3)]
    else:
        m.update({"pivot": "bottom centre", "footprint_voxels": list(vol.shape[:2]),
                  "placement": entry.get("placement", "")})
    return m


def cmd_generate(args):
    out = []
    for e in select(args):
        vol = build_volume(e)
        f = path_for(e)
        sc = Scene(models=[vol], instances=[Instance(0, bottom_translation(vol.shape), name=e["id"])],
                   palette=palette_rgba(PAL_HEX), render=RENDER,
                   layers=[{"_name": "terrain" if e["kind"] == "tile" else "props"}],
                   notes=[e["id"]])
        write_vox(f, sc, overwrite=True)        # staging only; publication never overwrites
        meta = metadata(e, vol, f)
        f.with_suffix(".json").write_text(json.dumps(meta, indent=2))
        out.append((e["id"], str(f.relative_to(ROOT)), list(vol.shape), meta["occupied_voxels"]))
        print(f"wrote {f.relative_to(ROOT)}  {vol.shape}  {meta['occupied_voxels']} voxels")
    return 0


def canon():
    def load(tid):
        return read_vox(path_for(cat.tile_by_id(tid) | {"kind": "tile"}))["models"][0]
    return checks.canonical_strips({"grass": load("grass"), "path": load("path_straight"),
                                    "river": load("river_straight")})


def cmd_validate(args):
    import vox_scene  # project's independent read-only parser (production/tools/voxel/vox_scene.py)
    checks.init_classes(PAL)
    cn = canon()
    pal_idx = set(PAL.values())
    results, fails = [], 0
    for e in select(args):
        f = path_for(e)
        r = {"id": e["id"], "file": str(f.relative_to(ROOT)), "exists": f.exists(), "errors": [], "checks": {}}
        if not f.exists():
            r["errors"].append("file missing")
        else:
            parsed = read_vox(f)
            vol = parsed["models"][0]
            # independent parser cross-check
            try:
                ind = vox_scene.read_scene(f)
                im = ind["models"][0]
                r["checks"]["independent_parser"] = {
                    "parser": "production/tools/voxel/vox_scene.py", "version_ok": True,
                    "dims_match": tuple(im["dimensions"]) == vol.shape,
                    "voxels_match": len(im["voxels"]) == int(np.count_nonzero(vol)),
                    "colors_match": all(int(vol[k]) == c for k, c in im["voxels"].items())}
                if not all(r["checks"]["independent_parser"][k] for k in ("dims_match", "voxels_match", "colors_match")):
                    r["errors"].append("independent parser disagrees with generator parser")
            except Exception as ex:  # noqa: BLE001
                r["errors"].append(f"independent parser rejected file: {ex}")
            r["checks"]["vox_version"] = parsed["version"]
            r["checks"]["chunks"] = sorted(set(parsed["chunks"]))
            if e["kind"] == "tile":
                meta = {"id": e["id"], "land_mask": e["land"], "water_mask": e["water"], "level": e.get("level", 0),
                        "edge_levels": e.get("edge_levels"), "uneven": e.get("uneven", False)}
                v = checks.validate_tile(vol, meta, cn, pal_idx, parsed["problems"])
                r["errors"] += v["errors"]
                r["checks"].update(v["checks"])
            else:
                r["checks"].update(deco.validate_prop(vol, pal_idx, parsed["problems"], r["errors"]))
        r["status"] = "PASS" if not r["errors"] else "FAIL"
        fails += bool(r["errors"])
        results.append(r)
        print(f"{r['status']}  {e['id']:28s} {r['checks'].get('dimensions', '')} {'; '.join(r['errors'])}")
    rep = ROOT.parents[1] / "docs" / "reports" / "tileset" / "validation_report.json"
    old = json.loads(rep.read_text()) if rep.exists() else {"results": {}}
    for r in results:
        old["results"][r["id"]] = r
    old["summary"] = {"total": len(old["results"]),
                      "pass": sum(1 for r in old["results"].values() if r["status"] == "PASS"),
                      "fail": sum(1 for r in old["results"].values() if r["status"] != "PASS")}
    rep.write_text(json.dumps(old, indent=2, default=str))
    print(f"\n{len(results)-fails}/{len(results)} passed -> {rep.relative_to(PROJECT)}")
    return 1 if fails else 0


def cmd_rotations(args):
    checks.init_classes(PAL)
    ok = True
    for fam, fn in (("path", lambda l, w: cat.b_path(PAL, l).build().v),
                    ("river", lambda l, w: cat.b_river(PAL, w).build().v)):
        for m in (1 | 4, 1 | 2, 1 | 2 | 4, 15, 4):
            res = checks.rotation_consistency(fn, m if fam == "path" else 0, m if fam == "river" else 0)
            ok &= all(res.values())
            print(f"{fam} mask {m:2d}: rotate(gen(m)) == gen(rotate(m)) -> {res}")
    return 0 if ok else 1


def cmd_export_glb(args):
    # Project converter refuses Claude staging as a destination; unapproved export checks
    # live in production/exports/ (AGENTS.md). Versioned folder, never overwritten.
    outdir = PROJECT / "production" / "exports" / f"claude_terrain_{args.version}"
    outdir.mkdir(parents=True, exist_ok=True)
    tool = PROJECT / "production" / "tools" / "export" / "vox_to_glb.py"
    for e in select(args):
        f = path_for(e)
        out = outdir / f"{e['id']}.glb"
        if out.exists():
            print(f"skip {e['id']} (exists in {outdir.name}; bump --version)")
            continue
        kind = "terrain" if e["kind"] == "tile" else "prop"
        p = subprocess.run([sys.executable, str(tool), str(f), str(out), "--kind", kind], capture_output=True, text=True)
        print(("ok   " if p.returncode == 0 else "FAIL ") + e["id"], "" if p.returncode == 0 else p.stderr[-300:])


def cmd_catalog(args):
    items = []
    for e in all_entries():
        j = path_for(e).with_suffix(".json")
        if j.exists():
            items.append(json.loads(j.read_text()))
    doc = {"palette": cat.PALETTE_ID, "tile_footprint_voxels": [50, 50], "voxel_world_units": VOX_UNIT,
           "connection_bits": {"north": 1, "east": 2, "south": 4, "west": 8},
           "assets": items, "counts": {}}
    for i in items:
        doc["counts"][i["family"]] = doc["counts"].get(i["family"], 0) + 1
    (ROOT / "design" / "tile_catalog.json").write_text(json.dumps(doc, indent=2))
    print(f"catalog: {len(items)} assets {doc['counts']}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["generate", "validate", "rotations", "export-glb", "catalog"])
    ap.add_argument("--ids")
    ap.add_argument("--family")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--version", default="v13", help="export-check folder version (never overwritten)")
    a = ap.parse_args()
    fn = {"generate": cmd_generate, "validate": cmd_validate, "rotations": cmd_rotations,
          "export-glb": cmd_export_glb, "catalog": cmd_catalog}[a.cmd]
    sys.exit(fn(a) or 0)


if __name__ == "__main__":
    main()
