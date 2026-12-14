#!/usr/bin/env python3
"""Model performance pipeline (user 13 Dec 2026: "pre-rendered shadows, polygon reduction, delete what is never seen;
when run it does everything automatically in order"). Run everything with `bash tools/model_perf/run.sh`.

Stages (python3 tools/model_perf/pipeline.py STAGE …):
  snapshot  Copy every in-scope runtime GLB that is new or changed since the last run to
            production/model_perf/originals/<rel> (sha256 manifest). The pipeline always reads from there, so a run
            never compounds and a new Duet delivery is picked up automatically.
  reduce    Lossless face reduction (tools/model_perf/faces.py): internal faces between touching voxels, downward faces
            of static parts, greedy merge of equal faces. River and bridge UVs carry flow and survive reduction.
            Writes assets/<rel>. Files the reader does not support, or that would not shrink, keep the original.
  shadows   Pre-rendered sun shadow footprints (tools/model_perf/shadows.py) -> assets/shadows/footprints.png + .json.
  report    Triangle census before/after -> docs/reports/model_perf/MODEL_PERF.md + tests/artifacts/model_perf/*.json.
  all       snapshot, reduce, shadows, report.

The Godot pixel check (tools/model_perf/render_check.gd) runs from run.sh between reduce and report.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sys
import time

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
from glb_io import Glb, Unsupported  # noqa: E402
import faces  # noqa: E402

ASSETS = os.path.join(ROOT, "assets")
ORIG = os.path.join(ROOT, "production", "model_perf", "originals")
MANIFEST = os.path.join(ROOT, "production", "model_perf", "manifest.json")
ART = os.path.join(ROOT, "tests", "artifacts", "model_perf")
REPORT_DIR = os.path.join(ROOT, "docs", "reports", "model_perf")

# Runtime model folders. Everything the game draws as a voxel GLB.
SCOPE = ["units/bodies_duet", "units/enemies", "props/duet", "props/chests", "tiles/duet", "tiles/biomes", "tiles", "props", "units",
         "summons", "runes"]
# Parts that tilt or flip at runtime, so their downward faces can be seen: animated enemy rigs (death tips them over),
# chest lids, and the swinging bell / idle ring of tower bodies (scripts/body_view.gd `swing`).
NO_BOTTOM_DIRS = ("units/enemies/", "props/chests/")
SWING_NODE_PREFIXES = ("bell", "idle")


def sha(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def load_manifest() -> dict:
    if os.path.exists(MANIFEST):
        with open(MANIFEST) as f:
            return json.load(f)
    return {"version": 1, "files": {}}


def save_manifest(m: dict) -> None:
    os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
    tmp = MANIFEST + ".tmp"
    with open(tmp, "w") as f:
        json.dump(m, f, indent=1, sort_keys=True)
    os.replace(tmp, MANIFEST)


def scope_files() -> list[str]:
    seen = set()
    out = []
    for d in SCOPE:
        base = os.path.join(ASSETS, d)
        if not os.path.isdir(base):
            continue
        # top-level legacy folders: only their own files (sub-folders are listed separately or out of scope)
        recursive = d.count("/") >= 1
        for dirpath, dirnames, files in os.walk(base):
            if not recursive and dirpath != base:
                continue
            for f in sorted(files):
                if f.endswith(".glb"):
                    rel = os.path.relpath(os.path.join(dirpath, f), ASSETS)
                    if d == "tiles/biomes" and not f.startswith(("path_", "river_", "bridge_", "camp_ground_")):
                        continue
                    if rel not in seen:
                        seen.add(rel)
                        out.append(rel)
    return sorted(out)


# ------------------------------------------------------------------------------------------------------------ stages
def stage_snapshot(only: str | None = None) -> None:
    m = load_manifest()
    new = changed = same = 0
    for rel in scope_files():
        if only and only not in rel:
            continue
        cur = sha(os.path.join(ASSETS, rel))
        rec = m["files"].get(rel)
        orig_path = os.path.join(ORIG, rel)
        if rec and cur in (rec.get("out_sha"), rec.get("orig_sha")) and os.path.exists(orig_path):
            same += 1
            continue
        os.makedirs(os.path.dirname(orig_path), exist_ok=True)
        shutil.copy2(os.path.join(ASSETS, rel), orig_path)
        if rec:
            changed += 1
        else:
            new += 1
        m["files"][rel] = {"orig_sha": cur, "snapshot": time.strftime("%Y-%m-%d %H:%M:%S")}
    save_manifest(m)
    print(f"snapshot: {new} new, {changed} changed (new delivery), {same} unchanged -> {os.path.relpath(ORIG, ROOT)}")


def _static_meshes(doc: Glb, rel: str) -> set[int]:
    """Mesh indices whose every node is static (never tilted), so their downward faces can go."""
    j = doc.json
    if rel.startswith(NO_BOTTOM_DIRS):
        return set()
    nodes = j.get("nodes", [])
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    rotating = set()
    for anim in j.get("animations", []):
        for ch in anim["channels"]:
            if ch["target"]["path"] in ("rotation", "scale") and "node" in ch["target"]:
                rotating.add(ch["target"]["node"])

    def tilts(i: int) -> bool:
        while i is not None:
            name = str(nodes[i].get("name", "")).lower()
            if i in rotating or (rel.startswith("units/bodies") and name.startswith(SWING_NODE_PREFIXES)):
                return True
            i = parent.get(i)
        return False

    static = set(range(len(j.get("meshes", []))))
    for i, n in enumerate(nodes):
        if "mesh" in n and tilts(i):
            static.discard(n["mesh"])
    return static


def _nkey(n) -> tuple:
    return tuple(int(v) for v in np.round(np.asarray(n, np.float64) * 1000.0))


def _tangent_map(tangents: np.ndarray, normals: np.ndarray) -> dict:
    """Normal -> tangent of an original primitive. Godot shades a mesh differently with and without TANGENT (13 Dec
    2026: two chests rendered their lid top 13/255 brighter with tangents, geometry identical cell for cell), so a
    reduced primitive carries the original's tangent for each normal. Exporters give every face direction one tangent;
    a primitive where one normal has several tangents is not reduced."""
    m = {}
    for n, t in zip(normals, tangents):
        k = _nkey(n)
        tv = tuple(np.round(t, 4))
        if m.setdefault(k, tv) != tv:
            raise Unsupported("several tangents for one normal")
    return m


def _tangents_for(m: dict, normals: np.ndarray) -> np.ndarray:
    out = np.zeros((len(normals), 4), np.float32)
    for i, n in enumerate(normals):
        k = _nkey(n)
        if k not in m:
            if not np.any(n):
                out[i] = (1.0, 0.0, 0.0, 1.0)      # emptied-primitive marker vertex
                continue
            raise Unsupported("reduced normal without an original tangent")
        out[i] = m[k]
    return out


def reduce_file(src: str, dst: str, rel: str) -> dict:
    doc = Glb.read(src)
    static = _static_meshes(doc, rel)
    stats = {}
    new_prims = {}
    before = after = 0
    for mi, mesh in enumerate(doc.json.get("meshes", [])):
        mi_in = faces.MeshInput()
        tangent_maps = []
        # Flow is authored per voxel. Include UV in the merge key so adjacent
        # quads of the same colour but different flow phases stay distinct.
        flow = rel.startswith("tiles/") and os.path.basename(rel).startswith(("river_", "bridge_"))
        flow_prims = set()
        for prim in mesh["primitives"]:
            a = prim["attributes"]
            P = doc.accessor(a["POSITION"])
            N = doc.accessor(a["NORMAL"]) if "NORMAL" in a else None
            if N is None:
                raise Unsupported("primitive without normals")
            C = doc.accessor(a["COLOR_0"]).astype(np.float64) if "COLOR_0" in a else None
            T = doc.accessor(prim["indices"]).reshape(-1, 3) if "indices" in prim else np.arange(len(P)).reshape(-1, 3)
            before += len(T)
            if flow and "TEXCOORD_0" in a and C is not None:
                flow_prims.add(len(mi_in.prims))
                C = np.column_stack((C, doc.accessor(a["TEXCOORD_0"])))
            mi_in.add(P, N, C, T)
            tangent_maps.append(_tangent_map(doc.accessor(a["TANGENT"]), N) if "TANGENT" in a else None)
        res = faces.reduce_mesh(mi_in, mi in static, stats)
        for pi, r in enumerate(res):
            if not r["T"]:
                # every face of this primitive was hidden: keep one degenerate-free empty primitive out of glTF's way
                # by retaining a single original triangle would change pixels; instead drop to zero-area marker.
                r = {"P": [np.zeros(3)] * 3, "N": [np.array([0.0, 1.0, 0.0])] * 3,
                     "C": None if r["C"] is None else [np.ones(len(mi_in.prims[pi]["C"][0]))] * 3, "T": [[0, 0, 0]]}
                stats["emptied_prims"] = stats.get("emptied_prims", 0) + 1
            after += len(r["T"])
            entry = {"POSITION": np.array(r["P"], np.float32), "NORMAL": np.array(r["N"], np.float32),
                     "indices": np.array(r["T"], np.int64).ravel()}
            if r["C"] is not None:
                colors = np.array(r["C"], np.float32)
                if pi in flow_prims:
                    entry["TEXCOORD_0"] = colors[:, -2:]
                    colors = colors[:, :-2]
                entry["COLOR_0"] = colors
            if tangent_maps[pi] is not None:
                entry["TANGENT"] = _tangents_for(tangent_maps[pi], entry["NORMAL"])
            new_prims[(mi, pi)] = entry
    stats["tris_before"] = before
    stats["tris_after"] = after
    if after >= before:
        shutil.copy2(src, dst)
        stats["kept_original"] = "no gain"
        stats["tris_after"] = before
        return stats
    doc.write(dst + ".tmp", new_prims)
    os.replace(dst + ".tmp", dst)
    return stats


def stage_reduce(only: str | None = None) -> None:
    m = load_manifest()
    tb = ta = n = kept = 0
    for rel, rec in sorted(m["files"].items()):
        if only and only not in rel:
            continue
        src = os.path.join(ORIG, rel)
        dst = os.path.join(ASSETS, rel)
        if not os.path.exists(src):
            continue
        try:
            stats = reduce_file(src, dst, rel)
        except Unsupported as e:
            shutil.copy2(src, dst)
            stats = {"kept_original": str(e)}
            kept += 1
        rec["stats"] = stats
        rec["out_sha"] = sha(dst)
        rec["reduced"] = time.strftime("%Y-%m-%d %H:%M:%S")
        tb += stats.get("tris_before", 0)
        ta += stats.get("tris_after", stats.get("tris_before", 0))
        n += 1
    save_manifest(m)
    pct = 100.0 * (1 - ta / tb) if tb else 0.0
    print(f"reduce: {n} files, triangles {tb} -> {ta} (-{pct:.1f}%), {kept} kept unchanged (unsupported)")


def stage_report() -> None:
    m = load_manifest()
    rows = []
    groups = {}
    for rel, rec in sorted(m["files"].items()):
        s = rec.get("stats", {})
        b = s.get("tris_before", 0)
        a = s.get("tris_after", b)
        rows.append({"rel": rel, "before": b, "after": a, **{k: v for k, v in s.items() if k not in ("tris_before", "tris_after")}})
        g = "/".join(rel.split("/")[:2]) if rel.count("/") >= 2 else rel.split("/")[0]
        gb, ga, gn = groups.get(g, (0, 0, 0))
        groups[g] = (gb + b, ga + a, gn + 1)
    os.makedirs(ART, exist_ok=True)
    with open(os.path.join(ART, "census.json"), "w") as f:
        json.dump(rows, f, indent=1)
    os.makedirs(REPORT_DIR, exist_ok=True)
    tb = sum(r["before"] for r in rows)
    ta = sum(r["after"] for r in rows)
    lines = ["# Model performance pipeline — census", "",
             f"Generated {time.strftime('%Y-%m-%d %H:%M')} by `bash tools/model_perf/run.sh`. Originals: "
             "`production/model_perf/originals/`, manifest `production/model_perf/manifest.json`.", "",
             f"**Total:** {len(rows)} GLBs, {tb:,} → {ta:,} triangles (−{100 * (1 - ta / max(tb, 1)):.1f} %).", "",
             "| folder | files | triangles before | after | change |", "|---|---:|---:|---:|---:|"]
    for g, (b, a, n) in sorted(groups.items(), key=lambda kv: -kv[1][0]):
        lines.append(f"| `{g}` | {n} | {b:,} | {a:,} | −{100 * (1 - a / max(b, 1)):.1f} % |")
    sh = os.path.join(ART, "render_check.json")
    if os.path.exists(sh):
        with open(sh) as f:
            rc = json.load(f)
        lines += ["", f"**Pixel check** (game camera, 4 yaws): {rc.get('files', 0)} files, worst differing pixels "
                  f"{rc.get('worst_pct', 0):.3f} % (`{rc.get('worst_file', '')}`), failures {len(rc.get('failures', []))}."]
    fp = os.path.join(ASSETS, "shadows", "footprints.json")
    if os.path.exists(fp):
        with open(fp) as f:
            meta = json.load(f)
        lines += ["", f"**Shadow footprints:** {len(meta.get('models', {}))} models × {len(meta.get('yaws', []))} yaws in "
                  f"`assets/shadows/footprints.png` ({meta.get('atlas', [0, 0])[0]}×{meta.get('atlas', [0, 0])[1]})."]
    with open(os.path.join(REPORT_DIR, "MODEL_PERF.md"), "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"report: {len(rows)} files, {tb} -> {ta} triangles; docs/reports/model_perf/MODEL_PERF.md")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("stage", choices=["snapshot", "reduce", "shadows", "report", "all"])
    ap.add_argument("--only", help="substring filter on asset paths (debugging)")
    args = ap.parse_args()
    if args.stage in ("snapshot", "all"):
        stage_snapshot(args.only)
    if args.stage in ("reduce", "all"):
        stage_reduce(args.only)
    if args.stage in ("shadows", "all"):
        import shadows
        shadows.build(ROOT, load_manifest(), args.only)
    if args.stage in ("report", "all"):
        stage_report()
    return 0


if __name__ == "__main__":
    sys.exit(main())
