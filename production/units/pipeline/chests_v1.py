#!/usr/bin/env python3
"""Voxel treasure chests for Abandoned Caravan (structure_ui_v3).

Builds three distinct, readable voxel chests in the project's own voxel palette and baked-light
language (work/structure_forge/sforge.py + work/tower_forge/forge.py):
  - chest_supply   : sturdy timber campaign trunk with iron bands, corner brackets & cloth strap
  - chest_merchant : ornate mahogany & gold-trimmed domed guild coffer with royal blue lacquer inlay
  - chest_sealed   : carved dark-slate & marble arcane vault chest with glowing cyan rune seal

Front faces VOX y=0 (Godot +Z, toward the 45-deg game camera); lid hinge sits at VOX y=D-1 (Godot -Z).
Exports editable .vox + unmerged .glb into production/exports/chests_v1/, then greedy-meshes them
into assets/props/chests/ via tools/optimize_meshes.gd and writes a SHA-256 provenance receipt.
"""
from __future__ import annotations

import hashlib
import json
import struct
import subprocess
import sys
from pathlib import Path

import numpy as np

PROJECT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(PROJECT / "work/tower_forge"))
sys.path.insert(0, str(PROJECT / "work/structure_forge"))
sys.path.insert(0, str(PROJECT / "production/tileset/pipeline/voxcore"))

import forge  # noqa: E402
import sforge  # noqa: E402
from vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402

UNIT = 0.04


def _set_box(vol: np.ndarray, grp: np.ndarray, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int,
             mat: str | None, g: int = 0) -> None:
    X, Y, Z = vol.shape
    sl = (
        slice(max(0, x0), min(X, x1 + 1)),
        slice(max(0, y0), min(Y, y1 + 1)),
        slice(max(0, z0), min(Z, z1 + 1)),
    )
    if mat is None:
        vol[sl] = 0
        grp[sl] = 0
    else:
        vol[sl] = sforge.CNAMES.index(mat) + 1
        grp[sl] = g


def build_supply() -> tuple[np.ndarray, np.ndarray, int]:
    """Supply Chest: rugged timber trunk, dark iron straps, corner braces, warm cloth bundle inside."""
    X, Y, Z = 24, 16, 16
    vol = np.zeros((X, Y, Z), np.uint8)
    grp = np.zeros((X, Y, Z), np.uint8)  # 0 = base, 1 = lid
    hinge_z = 10

    # --- BASE (z = 0..9) ---
    # Feet skids on bottom
    _set_box(vol, grp, 1, 4, 1, 14, 0, 1, "iron", 0)
    _set_box(vol, grp, 19, 22, 1, 14, 0, 1, "iron", 0)
    # Main timber body
    _set_box(vol, grp, 1, 22, 1, 14, 1, 9, "wood", 0)
    # Hollow recessed interior (visible when lid opens!)
    _set_box(vol, grp, 3, 20, 3, 12, 4, 9, None, 0)
    # Warm cloth & crate supply stuffing inside bottom of chest
    _set_box(vol, grp, 4, 11, 4, 11, 4, 6, "cloth", 0)
    _set_box(vol, grp, 12, 19, 4, 11, 4, 5, "bronze", 0)
    _set_box(vol, grp, 14, 18, 5, 10, 6, 7, "light", 0)
    # Dark iron vertical straps (left/right of center) & bottom rim
    for sx in (4, 5, 18, 19):
        _set_box(vol, grp, sx, sx, 0, 15, 1, 9, "iron", 0)
    # Corner iron brackets
    for cx0, cx1 in ((0, 2), (21, 23)):
        for cy0, cy1 in ((0, 2), (13, 15)):
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 1, 3, "iron", 0)
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 8, 9, "iron", 0)
    # Side rope/cloth carry handles
    _set_box(vol, grp, 0, 0, 5, 10, 5, 6, "cloth", 0)
    _set_box(vol, grp, 23, 23, 5, 10, 5, 6, "cloth", 0)
    # Front iron lockplate (lower half)
    _set_box(vol, grp, 10, 13, 0, 0, 6, 9, "iron", 0)
    _set_box(vol, grp, 11, 12, 0, 0, 7, 8, "bronze", 0)

    # --- LID (z = 10..15) ---
    # Flat-stepped sturdy campaign lid
    _set_box(vol, grp, 1, 22, 1, 14, 10, 13, "wood", 1)
    _set_box(vol, grp, 2, 21, 2, 13, 14, 15, "wood", 1)
    # Hollow underside of lid
    _set_box(vol, grp, 3, 20, 3, 12, 10, 11, None, 1)
    # Matching iron straps arching over lid
    for sx in (4, 5, 18, 19):
        _set_box(vol, grp, sx, sx, 0, 15, 10, 13, "iron", 1)
        _set_box(vol, grp, sx, sx, 1, 14, 14, 15, "iron", 1)
    # Corner lid caps
    for cx0, cx1 in ((0, 2), (21, 23)):
        for cy0, cy1 in ((0, 2), (13, 15)):
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 10, 11, "iron", 1)
    # Front clasp tongue
    _set_box(vol, grp, 10, 13, 0, 0, 9, 12, "iron", 1)
    _set_box(vol, grp, 11, 12, 0, 0, 10, 11, "gold", 1)
    # Back hinges
    for hx in (4, 5, 18, 19):
        _set_box(vol, grp, hx, hx, 15, 15, 10, 11, "iron", 1)

    return vol, grp, hinge_z


def build_merchant() -> tuple[np.ndarray, np.ndarray, int]:
    """Merchant Coffer: ornate domed coffer with dark wood, gleaming gold bands, royal blue velvet inlay."""
    X, Y, Z = 26, 18, 18
    vol = np.zeros((X, Y, Z), np.uint8)
    grp = np.zeros((X, Y, Z), np.uint8)
    hinge_z = 10

    # --- BASE (z = 0..9) ---
    # Ornate bronze/gold base plinth with corner feet
    _set_box(vol, grp, 1, 24, 1, 16, 0, 1, "bronze", 0)
    for cx0, cx1 in ((0, 3), (22, 25)):
        for cy0, cy1 in ((0, 3), (14, 17)):
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 0, 2, "gold", 0)
    # Main polished timber frame
    _set_box(vol, grp, 1, 24, 1, 16, 2, 9, "wood", 0)
    # Royal blue lacquer/velvet recessed side panels
    _set_box(vol, grp, 4, 21, 1, 1, 3, 8, "blue", 0)
    _set_box(vol, grp, 4, 21, 16, 16, 3, 8, "blue", 0)
    _set_box(vol, grp, 1, 1, 4, 13, 3, 8, "blue", 0)
    _set_box(vol, grp, 24, 24, 4, 13, 3, 8, "blue", 0)
    # Hollow interior packed with gold coins & warm treasure glow
    _set_box(vol, grp, 3, 22, 3, 14, 4, 9, None, 0)
    _set_box(vol, grp, 4, 21, 4, 13, 4, 6, "gold", 0)
    _set_box(vol, grp, 6, 19, 5, 12, 7, 7, "gold", 0)
    _set_box(vol, grp, 9, 16, 6, 11, 8, 8, "light", 0)
    # Gold corner pillars & center bands
    for cx0, cx1 in ((1, 2), (23, 24)):
        for cy0, cy1 in ((1, 2), (15, 16)):
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 2, 9, "gold", 0)
    _set_box(vol, grp, 1, 24, 1, 16, 9, 9, "gold", 0)
    _set_box(vol, grp, 3, 22, 3, 14, 9, 9, None, 0)
    # Ornate side gold handles
    _set_box(vol, grp, 0, 0, 6, 11, 5, 7, "gold", 0)
    _set_box(vol, grp, 25, 25, 6, 11, 5, 7, "gold", 0)
    # Ornate front gold lock escutcheon
    _set_box(vol, grp, 10, 15, 0, 0, 5, 9, "gold", 0)
    _set_box(vol, grp, 12, 13, 0, 0, 6, 7, "stone_dark", 0)

    # --- LID (z = 10..17) ---
    # Domed vaulted arch lid
    _set_box(vol, grp, 1, 24, 1, 16, 10, 12, "wood", 1)
    _set_box(vol, grp, 1, 24, 2, 15, 13, 14, "wood", 1)
    _set_box(vol, grp, 1, 24, 4, 13, 15, 16, "wood", 1)
    _set_box(vol, grp, 2, 23, 6, 11, 17, 17, "wood", 1)
    # Royal blue top dome inlay panels
    _set_box(vol, grp, 5, 20, 3, 14, 14, 14, "blue", 1)
    _set_box(vol, grp, 5, 20, 5, 12, 16, 16, "blue", 1)
    _set_box(vol, grp, 5, 20, 7, 10, 17, 17, "blue", 1)
    # Hollow underside of domed lid
    _set_box(vol, grp, 3, 22, 3, 14, 10, 12, None, 1)
    # Gleaming gold arch ribs (left, center, right) & lower rim
    for rx0, rx1 in ((1, 3), (12, 13), (22, 24)):
        _set_box(vol, grp, rx0, rx1, 1, 16, 10, 12, "gold", 1)
        _set_box(vol, grp, rx0, rx1, 2, 15, 13, 14, "gold", 1)
        _set_box(vol, grp, rx0, rx1, 4, 13, 15, 16, "gold", 1)
        _set_box(vol, grp, rx0, rx1, 6, 11, 17, 17, "gold", 1)
    # Front upper gold lock clasp & ruby-red jewel center
    _set_box(vol, grp, 10, 15, 0, 0, 10, 12, "gold", 1)
    _set_box(vol, grp, 12, 13, 0, 0, 10, 11, "red", 1)
    # Back gold hinges
    for hx in (4, 5, 20, 21):
        _set_box(vol, grp, hx, hx, 17, 17, 10, 11, "gold", 1)

    return vol, grp, hinge_z


def build_sealed() -> tuple[np.ndarray, np.ndarray, int]:
    """Sealed Chest: carved dark slate & marble arcane reliquary vault with glowing cyan rune seal."""
    X, Y, Z = 24, 18, 18
    vol = np.zeros((X, Y, Z), np.uint8)
    grp = np.zeros((X, Y, Z), np.uint8)
    hinge_z = 11

    # --- BASE (z = 0..10) ---
    # Heavy carved stone plinth
    _set_box(vol, grp, 0, 23, 0, 17, 0, 1, "stone_dark", 0)
    # Main dark-slate body
    _set_box(vol, grp, 1, 22, 1, 16, 2, 10, "slate", 0)
    # Hollow mystical cyan interior
    _set_box(vol, grp, 4, 19, 4, 13, 4, 10, None, 0)
    _set_box(vol, grp, 5, 18, 5, 12, 4, 6, "magic", 0)
    _set_box(vol, grp, 8, 15, 7, 10, 7, 8, "light", 0)
    # Carved pale marble corner pilasters (octagonal architectural feel)
    for cx0, cx1 in ((1, 3), (20, 22)):
        for cy0, cy1 in ((1, 3), (14, 16)):
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 1, 10, "marble", 0)
    # Side iron sigil clamps
    _set_box(vol, grp, 0, 0, 7, 10, 4, 8, "iron", 0)
    _set_box(vol, grp, 23, 23, 7, 10, 4, 8, "iron", 0)
    _set_box(vol, grp, 0, 0, 8, 9, 5, 7, "magic", 0)
    _set_box(vol, grp, 23, 23, 8, 9, 5, 7, "magic", 0)
    # Horizontal cyan rune groove across front & back
    _set_box(vol, grp, 5, 18, 1, 1, 5, 6, "magic", 0)
    _set_box(vol, grp, 5, 18, 16, 16, 5, 6, "magic", 0)
    # Front iron-framed glowing rune lock (lower half)
    _set_box(vol, grp, 9, 14, 0, 0, 4, 10, "iron", 0)
    _set_box(vol, grp, 10, 13, 0, 0, 5, 9, "magic", 0)
    _set_box(vol, grp, 11, 12, 0, 0, 6, 8, "light", 0)

    # --- LID (z = 11..17) ---
    # Beveled trapezoidal stone reliquary lid
    _set_box(vol, grp, 1, 22, 1, 16, 11, 13, "slate", 1)
    _set_box(vol, grp, 2, 21, 2, 15, 14, 15, "marble", 1)
    _set_box(vol, grp, 4, 19, 4, 13, 16, 17, "slate", 1)
    # Hollow underside of lid
    _set_box(vol, grp, 4, 19, 4, 13, 11, 12, None, 1)
    # Marble corner caps on lid
    for cx0, cx1 in ((1, 3), (20, 22)):
        for cy0, cy1 in ((1, 3), (14, 16)):
            _set_box(vol, grp, cx0, cx1, cy0, cy1, 11, 13, "marble", 1)
    # Glowing cyan rune seal arching over top center of lid
    _set_box(vol, grp, 10, 13, 1, 16, 11, 13, "iron", 1)
    _set_box(vol, grp, 11, 12, 1, 16, 12, 13, "magic", 1)
    _set_box(vol, grp, 10, 13, 2, 15, 14, 15, "iron", 1)
    _set_box(vol, grp, 11, 12, 2, 15, 14, 15, "magic", 1)
    _set_box(vol, grp, 10, 13, 4, 13, 16, 17, "iron", 1)
    _set_box(vol, grp, 11, 12, 4, 13, 16, 17, "magic", 1)
    # Raised glowing diamond rune seal centerpiece on lid crown
    _set_box(vol, grp, 9, 14, 7, 10, 17, 17, "magic", 1)
    _set_box(vol, grp, 11, 12, 8, 9, 17, 17, "light", 1)
    # Front upper seal latch
    _set_box(vol, grp, 9, 14, 0, 0, 11, 13, "iron", 1)
    _set_box(vol, grp, 10, 13, 0, 0, 11, 12, "magic", 1)
    # Back iron hinges
    for hx in (5, 6, 17, 18):
        _set_box(vol, grp, hx, hx, 17, 17, 11, 12, "iron", 1)

    return vol, grp, hinge_z


CHESTS = {
    "supply": build_supply,
    "merchant": build_merchant,
    "sealed": build_sealed,
}


def _glb_tris(p: Path) -> int:
    b = p.read_bytes()
    jlen = struct.unpack("<I", b[12:16])[0]
    doc = json.loads(b[20:20 + jlen])
    tris = 0
    for m in doc.get("meshes", []):
        for prim in m.get("primitives", []):
            idx = prim.get("indices")
            if idx is not None:
                tris += doc["accessors"][idx]["count"] // 3
    return tris


def _sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def main() -> None:
    src_out = PROJECT / "production/exports/chests_v2"
    raw_props = src_out / "props/chests"
    dst_root = PROJECT / "assets"
    dst_chests = dst_root / "props/chests"

    # Versioned clean rebuild of raw staging folder (never touches user/approved sources)
    raw_props.mkdir(parents=True, exist_ok=True)
    dst_chests.mkdir(parents=True, exist_ok=True)

    meta: dict = {}
    receipt_models: dict = {}

    for kind, fn in CHESTS.items():
        m, gv, hinge_z = fn()
        _, tone, noise = forge.bake_vox(m)
        # Clean stylized planes without per-voxel speckle: cuts triangle count ~60% and reads sharper at card scale.
        noise = np.ones_like(noise)
        index, rgba = {}, []
        keys = sorted({(int(a), int(b), 1) for a, b in zip(m[m > 0], tone[m > 0])})
        for key in keys:
            rgba.append((*sforge.TONES[key], 255))
            index[key] = len(rgba)
        assert len(rgba) <= 255

        X, Y, Z = m.shape
        entry = {
            "kind": kind,
            "size_voxels": [X, Y, Z],
            "voxel_unit": UNIT,
            "parts": {},
        }

        def export_part(part_name: str, mask: np.ndarray) -> dict:
            v = np.zeros(m.shape, np.uint8)
            for x, y, z in zip(*np.nonzero(mask)):
                v[x, y, z] = index[(int(m[x, y, z]), int(tone[x, y, z]), int(noise[x, y, z]))]
            nz = np.nonzero(v)
            lo = [int(a.min()) for a in nz]
            hi = [int(a.max()) + 1 for a in nz]
            cv = v[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]
            fname = f"chest_{kind}_{part_name}"
            vox_p = raw_props / f"{fname}.vox"
            glb_p = raw_props / f"{fname}.glb"
            exp_p = raw_props / f"{fname}.export.json"
            for old in (glb_p, exp_p):
                if old.exists():
                    old.unlink()
            write_vox(vox_p, Scene(models=[cv], instances=[Instance(0, bottom_translation(cv.shape))],
                                   palette=rgba, layers=[{"_name": part_name}],
                                   notes=[f"RuneCraft caravan chest {kind} ({part_name})"]))
            subprocess.run(
                [sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(vox_p), str(glb_p), "--kind", "prop"],
                check=True, cwd=PROJECT, capture_output=True,
            )
            # Bottom-center of cropped part relative to whole chest's bottom-center in Godot coords (x, z, -y)
            cx = ((lo[0] + hi[0]) * 0.5 - X * 0.5) * UNIT
            cy_vox = ((lo[1] + hi[1]) * 0.5 - Y * 0.5) * UNIT
            cz = lo[2] * UNIT
            return {
                "file": f"props/chests/{fname}.glb",
                "vox": str(vox_p.relative_to(PROJECT)),
                "offset": [round(cx, 4), round(cz, 4), round(-cy_vox, 4)],
                "lo": lo,
                "hi": hi,
                "raw_tris": _glb_tris(glb_p),
                "vox_sha256": _sha256(vox_p),
            }

        base_info = export_part("base", (gv == 0) & (m > 0))
        lid_info = export_part("lid", (gv == 1) & (m > 0))
        full_info = export_part("full", m > 0)

        # Back-top hinge position in Godot coords relative to whole chest bottom-center:
        # VOX y = Y - 1 (back edge) -> Godot z = -( (Y - 1) - Y/2 ) * UNIT = -(Y/2 - 1) * UNIT
        hinge_y_godot = round(hinge_z * UNIT, 4)
        hinge_z_godot = round(-((Y - 1.0) - Y * 0.5) * UNIT, 4)
        # Lid's bottom-center relative to the Hinge pivot
        lid_rel = [
            round(lid_info["offset"][0], 4),
            round(lid_info["offset"][1] - hinge_y_godot, 4),
            round(lid_info["offset"][2] - hinge_z_godot, 4),
        ]

        entry["hinge"] = [0.0, hinge_y_godot, hinge_z_godot]
        entry["lid_rel_hinge"] = lid_rel
        entry["parts"] = {"base": base_info, "lid": lid_info, "full": full_info}
        meta[kind] = entry

    # Greedy-mesh via project's tools/optimize_meshes.gd using flock
    # optimize_meshes.gd iterates DIRS = ["props", ...] top-level files; let's run on props/chests by staging directly under props/
    # Wait: optimize_meshes.gd scans src_root/props/*.glb (non-recursive). Let's pass --source-root and --out-root with props/!
    stage_src = src_out / "stage_in"
    stage_out = src_out / "stage_out"
    (stage_src / "props").mkdir(parents=True, exist_ok=True)
    (stage_out / "props").mkdir(parents=True, exist_ok=True)
    for g in raw_props.glob("*.glb"):
        (stage_src / "props" / g.name).write_bytes(g.read_bytes())

    cmd = [
        "flock", str(PROJECT / "work/locks/godot.lock"),
        "timeout", "180", "nice", "-n", "10",
        "godot", "--headless", "--path", str(PROJECT),
        "--script", "res://tools/optimize_meshes.gd", "--",
        "--source-root", str(stage_src),
        "--out-root", str(stage_out),
        "--best-cover",
    ]
    res = subprocess.run(cmd, cwd=PROJECT, capture_output=True, text=True, check=True)
    print(res.stdout)

    # Copy greedy-meshed GLBs into assets/props/chests/ and record final triangle counts & hashes
    for kind, entry in meta.items():
        receipt_models[kind] = {"size_voxels": entry["size_voxels"], "parts": {}}
        for pname, pinfo in entry["parts"].items():
            fname = Path(pinfo["file"]).name
            opt_p = stage_out / "props" / fname
            dst_p = dst_chests / fname
            dst_p.write_bytes(opt_p.read_bytes())
            opt_tris = _glb_tris(dst_p)
            pinfo["tris"] = opt_tris
            pinfo["sha256"] = _sha256(dst_p)
            receipt_models[kind]["parts"][pname] = {
                "file": pinfo["file"],
                "vox": pinfo["vox"],
                "vox_sha256": pinfo["vox_sha256"],
                "raw_tris": pinfo["raw_tris"],
                "greedy_tris": opt_tris,
                "sha256": pinfo["sha256"],
                "bytes": dst_p.stat().st_size,
            }
            print(f"  {pinfo['file']:44s} {pinfo['raw_tris']:5d} -> {opt_tris:4d} tris  ({dst_p.stat().st_size} B)")

    (dst_chests / "chests_meta.json").write_text(json.dumps({"version": 1, "chests": meta}, indent=2) + "\n")
    (dst_chests / "chests.receipt.json").write_text(json.dumps({
        "generator": "production/units/pipeline/chests_v1.py",
        "mesher": "tools/optimize_meshes.gd --best-cover",
        "voxel_world_units": UNIT,
        "models": receipt_models,
    }, indent=2) + "\n")
    print("CHESTS_V1_OK")


if __name__ == "__main__":
    main()
