#!/usr/bin/env python3
"""Optimize RuneCraft v3 models with versioned exports + SHA-256 receipts (2026-12-08).

Optimizes four families while preserving every runtime contract (0.04 voxel lattice, single surface,
sRGB vertex colors where shaders require COLOR_0, #FF00FF tower GLOW marker, exact footprints):
  1. stall_castle.glb       — atlas greedy mesher (drop_down + 2-axis best-cover greedy) from v11 .vox
  2. assets/props/v3_*.glb  — 1-surface sRGB vcol, drop downward (-Y) faces + 2-axis best-cover greedy
  3. assets/props/deco_*.glb— 1-surface sRGB vcol, plane-exact drop downward (-Y) + 2-axis best-cover greedy
  4. assets/units/bodies/*  — 1-surface sRGB vcol, forge.MATERIALS clean directional tones (+Z lit, sides mid,
                              #FF00FF GLOW exact), 2-axis best-cover greedy, drop downward (-Y) on static bases

Never overwrites user sources (production/vox/user/) or approved sources (production/vox/final/,
production/approved_models/, production/exports/structures/v11/, tower_forge/claude_v3/, world/v12/).

Usage:
  python3 tools/opt_v3_models.py --install
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import struct
import sys
import time
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "work/models_cleanup"))
sys.path.insert(0, str(ROOT / "work/tower_forge"))
sys.path.insert(0, str(ROOT / "production/units/pipeline"))

import forge  # noqa: E402
import vox_opt as VO  # noqa: E402
from install_all import resample_even  # noqa: E402

STATIC_BODY_RE = re.compile(r"^[a-z0-9_]+_g[1-5]$")


def sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def greedy_2d_best(mask: np.ndarray) -> list[tuple[int, int, int, int, int]]:
    r1 = VO.greedy_2d(mask)
    r2 = VO.greedy_2d(mask.T)
    if len(r2) < len(r1):
        return [(v0, u0, h, w, c) for (u0, v0, w, h, c) in r2]
    return r1


def mesh_vcol_best(grid: np.ndarray, palette_side: list[tuple[int, int, int, int]],
                   pivot: tuple[float, float, float], drop_down: bool = True,
                   palette_top: list[tuple[int, int, int, int]] | None = None):
    """Single-surface sRGB vertex-colored greedy mesher with 2-axis best cover, optional downward (-Z)
    face removal (strictly back-face culled at RuneCraft's fixed 45-deg overhead camera), and optional
    per-material directional top-face lighting (zero extra triangles)."""
    solid = grid > 0
    px, py, pz = pivot
    verts, norms, cols, indices = [], [], [], []

    def to_godot(vx, vy, vz):
        return ((vx - px) * VO.UNIT, (vz - pz) * VO.UNIT, -(vy - py) * VO.UNIT)

    face_defs = [
        (0, +1, (1.0, 0.0, 0.0)), (0, -1, (-1.0, 0.0, 0.0)),
        (1, +1, (0.0, 0.0, -1.0)), (1, -1, (0.0, 0.0, 1.0)),
        (2, +1, (0.0, 1.0, 0.0)), (2, -1, (0.0, -1.0, 0.0)),
    ]
    for axis, sign, gnrm in face_defs:
        if drop_down and axis == 2 and sign == -1:
            continue
        pal = palette_top if (palette_top is not None and axis == 2 and sign == +1) else palette_side
        dim = grid.shape[axis]
        other = [a for a in range(3) if a != axis]
        for s in range(dim):
            idx_cur = [slice(None)] * 3
            idx_cur[axis] = s
            cur = grid[tuple(idx_cur)]
            if not cur.any():
                continue
            ns = s + sign
            if 0 <= ns < dim:
                idx_nb = [slice(None)] * 3
                idx_nb[axis] = ns
                exposed = np.where(solid[tuple(idx_nb)], 0, cur)
            else:
                exposed = cur
            if not exposed.any():
                continue
            plane_coord = s + (1 if sign > 0 else 0)
            for u0, v0, w, h, cid in greedy_2d_best(exposed):
                rgba = pal[cid]
                col = (rgba[0] / 255.0, rgba[1] / 255.0, rgba[2] / 255.0, rgba[3] / 255.0)
                c4 = []
                for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                    p = [0, 0, 0]
                    p[axis] = plane_coord
                    p[other[0]] = u0 + du
                    p[other[1]] = v0 + dv
                    c4.append(to_godot(*p))
                e1 = (c4[1][0] - c4[0][0], c4[1][1] - c4[0][1], c4[1][2] - c4[0][2])
                e2 = (c4[2][0] - c4[0][0], c4[2][1] - c4[0][1], c4[2][2] - c4[0][2])
                cr = (e1[1] * e2[2] - e1[2] * e2[1],
                      e1[2] * e2[0] - e1[0] * e2[2],
                      e1[0] * e2[1] - e1[1] * e2[0])
                if cr[0] * gnrm[0] + cr[1] * gnrm[1] + cr[2] * gnrm[2] < 0.0:
                    c4 = [c4[0], c4[3], c4[2], c4[1]]
                base = len(verts)
                for pt in c4:
                    verts.append(pt)
                    norms.append(gnrm)
                    cols.append(col)
                indices.extend((base, base + 1, base + 2, base, base + 2, base + 3))
    return verts, norms, cols, indices


def mesh_atlas_best(grid: np.ndarray, palette, pivot, drop_down: bool = True, atlas_width: int = 1024):
    """Atlas greedy mesher with 2-axis best-cover greedy and downward-face culling."""
    solid = grid > 0
    px, py, pz = pivot

    def to_godot(vx, vy, vz):
        return ((vx - px) * VO.UNIT, (vz - pz) * VO.UNIT, -(vy - py) * VO.UNIT)

    face_defs = [
        (0, +1, (1.0, 0.0, 0.0)), (0, -1, (-1.0, 0.0, 0.0)),
        (1, +1, (0.0, 0.0, -1.0)), (1, -1, (0.0, 0.0, 1.0)),
        (2, +1, (0.0, 1.0, 0.0)), (2, -1, (0.0, -1.0, 0.0)),
    ]
    pal = np.asarray([p[:4] for p in palette], dtype=np.uint8)
    quads = []
    for axis, sign, gnrm in face_defs:
        if drop_down and axis == 2 and sign == -1:
            continue
        dim = grid.shape[axis]
        other = [a for a in range(3) if a != axis]
        for s in range(dim):
            idx_cur = [slice(None)] * 3
            idx_cur[axis] = s
            cur = grid[tuple(idx_cur)]
            if not cur.any():
                continue
            ns = s + sign
            if 0 <= ns < dim:
                idx_nb = [slice(None)] * 3
                idx_nb[axis] = ns
                exposed = np.where(solid[tuple(idx_nb)], 0, cur)
            else:
                exposed = cur
            if not exposed.any():
                continue
            mask = (exposed > 0).astype(np.int32)
            plane_coord = s + (1 if sign > 0 else 0)
            for u0, v0, w, h, _ in greedy_2d_best(mask):
                region = pal[exposed[u0:u0 + w, v0:v0 + h]]
                c4 = []
                for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                    p = [0, 0, 0]
                    p[axis] = plane_coord
                    p[other[0]] = u0 + du
                    p[other[1]] = v0 + dv
                    c4.append(to_godot(*p))
                uvc = [(0, 0), (w, 0), (w, h), (0, h)]
                e1 = np.subtract(c4[1], c4[0])
                e2 = np.subtract(c4[2], c4[0])
                if np.dot(np.cross(e1, e2), gnrm) < 0.0:
                    c4 = [c4[0], c4[3], c4[2], c4[1]]
                    uvc = [uvc[0], uvc[3], uvc[2], uvc[1]]
                quads.append((c4, uvc, gnrm, region))
    order = sorted(range(len(quads)), key=lambda i: -(quads[i][3].shape[1]))
    placed = {}
    x = y = shelf = 0
    for i in order:
        w = quads[i][3].shape[0] + 2 * VO.ATLAS_PAD
        h = quads[i][3].shape[1] + 2 * VO.ATLAS_PAD
        if x + w > atlas_width:
            x = 0
            y += shelf
            shelf = 0
        placed[i] = (x, y)
        x += w
        shelf = max(shelf, h)
    height = 1 << max(4, int(np.ceil(np.log2(max(y + shelf, 1)))))
    atlas = np.zeros((height, atlas_width, 4), dtype=np.uint8)
    verts, norms, uvs, indices = [], [], [], []
    for i, (c4, uvc, gnrm, region) in enumerate(quads):
        ax, ay = placed[i]
        w, h = region.shape[0], region.shape[1]
        img = np.transpose(region, (1, 0, 2))
        img = np.pad(img, ((VO.ATLAS_PAD, VO.ATLAS_PAD), (VO.ATLAS_PAD, VO.ATLAS_PAD), (0, 0)), mode="edge")
        atlas[ay:ay + h + 2 * VO.ATLAS_PAD, ax:ax + w + 2 * VO.ATLAS_PAD] = img
        base = len(verts)
        for pt, (du, dv) in zip(c4, uvc):
            verts.append(pt)
            norms.append(gnrm)
            uvs.append(((ax + VO.ATLAS_PAD + du) / atlas_width, (ay + VO.ATLAS_PAD + dv) / height))
        indices.extend((base, base + 1, base + 2, base, base + 2, base + 3))
    return verts, norms, uvs, indices, atlas


def remerge_installed_vcol_glb(glb_path: Path, drop_down: bool = True):
    """Losslessly re-mesh a voxel-aligned single-surface vertex-colored GLB on the 0.04 grid,
    dropping downward (0,-1,0) faces and applying 2-axis best-cover greedy per coplanar plane."""
    b = glb_path.read_bytes()
    jlen = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + jlen])
    bn = b[20 + jlen + 8:]
    pr = j["meshes"][0]["primitives"][0]

    def acc(idx, n):
        a = j["accessors"][idx]
        bv = j["bufferViews"][a["bufferView"]]
        dt = {5126: np.float32, 5121: np.uint8, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]
        arr = np.frombuffer(bn, dtype=dt, count=a["count"] * n, offset=bv.get("byteOffset", 0) + a.get("byteOffset", 0))
        return arr.reshape(-1, n) if n > 1 else arr

    P = acc(pr["attributes"]["POSITION"], 3)
    N = acc(pr["attributes"]["NORMAL"], 3)
    ca = j["accessors"][pr["attributes"]["COLOR_0"]]
    nc = 4 if ca["type"] == "VEC4" else 3
    C = acc(pr["attributes"]["COLOR_0"], nc).astype(np.float64)
    if ca["componentType"] == 5121:
        C = C / 255.0
    elif ca["componentType"] == 5123:
        C = C / 65535.0
    I = acc(pr["indices"], 1).reshape(-1, 3)

    # Detect exact half-voxel lattice offset per axis (handles odd voxel dimensions cleanly!)
    U = VO.UNIT
    rem = []
    for ax in range(3):
        vals = P[:, ax] / U
        frac = np.abs(vals - np.round(vals)).max()
        rem.append(0.5 if frac > 0.25 else 0.0)

    planes = {}
    colors = {}
    pal = [(0.0, 0.0, 0.0, 0.0)]
    for tri in I:
        n = tuple(int(round(v)) for v in N[tri[0]])
        if drop_down and n == (0, -1, 0):
            continue
        ax = int(np.argmax(np.abs(n)))
        other = [k for k in range(3) if k != ax]
        pts = P[tri]
        pc = int(round(float(pts[0, ax]) / U - rem[ax]))
        rgba = tuple(round(float(v), 5) for v in (C[tri[0], :4] if nc == 4 else (*C[tri[0], :3], 1.0)))
        if rgba not in colors:
            colors[rgba] = len(pal)
            pal.append(rgba)
        cid = colors[rgba]
        u0 = int(round(float(pts[:, other[0]].min()) / U - rem[other[0]]))
        u1 = int(round(float(pts[:, other[0]].max()) / U - rem[other[0]]))
        v0 = int(round(float(pts[:, other[1]].min()) / U - rem[other[1]]))
        v1 = int(round(float(pts[:, other[1]].max()) / U - rem[other[1]]))
        if u1 > u0 and v1 > v0:
            planes.setdefault((n, pc), []).append((u0, u1, v0, v1, cid))

    verts, norms, cols, indices = [], [], [], []
    for (n, pc), rects in planes.items():
        ax = int(np.argmax(np.abs(n)))
        other = [k for k in range(3) if k != ax]
        umin = min(r[0] for r in rects)
        umax = max(r[1] for r in rects)
        vmin = min(r[2] for r in rects)
        vmax = max(r[3] for r in rects)
        grid = np.zeros((umax - umin, vmax - vmin), dtype=np.uint8)
        for u0, u1, v0, v1, cid in rects:
            grid[u0 - umin:u1 - umin, v0 - vmin:v1 - vmin] = cid
        gnrm = (float(n[0]), float(n[1]), float(n[2]))
        for u0, v0, w, h, cid in greedy_2d_best(grid):
            col = pal[cid]
            c4 = []
            for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                p = [0.0, 0.0, 0.0]
                p[ax] = (pc + rem[ax]) * U
                p[other[0]] = (umin + u0 + du + rem[other[0]]) * U
                p[other[1]] = (vmin + v0 + dv + rem[other[1]]) * U
                c4.append(tuple(p))
            e1 = (c4[1][0] - c4[0][0], c4[1][1] - c4[0][1], c4[1][2] - c4[0][2])
            e2 = (c4[2][0] - c4[0][0], c4[2][1] - c4[0][1], c4[2][2] - c4[0][2])
            cr = (e1[1] * e2[2] - e1[2] * e2[1],
                  e1[2] * e2[0] - e1[0] * e2[2],
                  e1[0] * e2[1] - e1[1] * e2[0])
            if cr[0] * gnrm[0] + cr[1] * gnrm[1] + cr[2] * gnrm[2] < 0.0:
                c4 = [c4[0], c4[3], c4[2], c4[1]]
            base = len(verts)
            for pt in c4:
                verts.append(pt)
                norms.append(gnrm)
                cols.append(col)
            indices.extend((base, base + 1, base + 2, base, base + 2, base + 3))
    return len(I), verts, norms, cols, indices


def _build_forge_material_lookup():
    def rgb(h):
        return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)

    mat_list = list(forge.MATERIALS.keys())
    pal_side = [(0, 0, 0, 0)]
    pal_top = [(0, 0, 0, 0)]
    tone_arrs = []
    tone_idx = []
    for mi, name in enumerate(mat_list, 1):
        lt_h, md_h, dk_h = forge.MATERIALS[name]
        lt, md, dk = rgb(lt_h), rgb(md_h), rgb(dk_h)
        if name == "glow":
            pal_side.append((255, 0, 255, 255))
            pal_top.append((255, 0, 255, 255))
            tone_arrs.append(np.array([255.0, 0.0, 255.0]))
            tone_idx.append(mi)
            continue
        side_c = tuple(int(round(v)) for v in md)
        top_c = tuple(int(round(v)) for v in np.clip(lt * 0.55 + md * 0.45, 0, 255))
        pal_side.append((*side_c, 255))
        pal_top.append((*top_c, 255))
        base = {
            0: md,
            1: lt * 0.65 + md * 0.35,
            2: lt * 0.8 + 255.0 * 0.2,
            3: lt * 0.35 + md * 0.65,
            4: dk,
            5: dk * 0.55 + md * 0.45,
        }
        for c in base.values():
            for f in (0.965, 1.0, 1.035):
                tone_arrs.append(np.clip(c * f, 0, 255))
                tone_idx.append(mi)
    return mat_list, pal_side, pal_top, np.asarray(tone_arrs), np.asarray(tone_idx)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--install", action="store_true", help="Write optimized GLBs and versioned receipts")
    args = ap.parse_args()
    t0 = time.time()

    rev = 1
    while (ROOT / f"production/exports/opt_v3_v{rev}").exists():
        rev += 1
    exp_dir = ROOT / f"production/exports/opt_v3_v{rev}"
    if args.install:
        exp_dir.mkdir(parents=True)

    receipt = {
        "schema": "runecraft.opt_v3.receipt.v1",
        "tool": "tools/opt_v3_models.py",
        "revision": rev,
        "export_dir": str(exp_dir.relative_to(ROOT)),
        "families": {},
    }

    # 1. stall_castle.glb (atlas greedy mesher from v11 .vox, rot_y_deg=-90, scale=0.9)
    print("=== 1. stall_castle (atlas greedy + drop_down) ===")
    sc_vox = ROOT / "production/exports/structures/v11/stall_castle.vox"
    sc_glb = ROOT / "assets/props/v2/stall_castle.glb"
    g, pal, _ = VO.load_vox_grid(sc_vox, kind="prop", rot_y_deg=-90)
    g, _ = resample_even(g, 0.9)
    piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
    v, n, u, idx, atl = mesh_atlas_best(g, pal, piv, drop_down=True)
    sc_tris = len(idx) // 3
    if args.install:
        vcopy = exp_dir / "props_v2/stall_castle.glb"
        VO.write_glb_atlas(vcopy, "stall_castle", v, n, u, idx, atl)
        VO.write_glb_atlas(sc_glb, "stall_castle", v, n, u, idx, atl)
        receipt["families"]["stall_castle"] = {
            "source_vox": str(sc_vox.relative_to(ROOT)),
            "source_vox_sha256": sha256(sc_vox),
            "versioned_glb": str(vcopy.relative_to(ROOT)),
            "output_glb": str(sc_glb.relative_to(ROOT)),
            "output_glb_sha256": sha256(sc_glb),
            "tris": sc_tris,
            "atlas_size": [int(atl.shape[1]), int(atl.shape[0])],
        }
    print(f"  stall_castle.glb -> {sc_tris} tris (atlas {atl.shape[1]}x{atl.shape[0]})")

    # 2. v3 element props (13 files, 1-surface sRGB vcol, drop_down + best-cover greedy)
    print("=== 2. v3 element props (13 files, vcol + drop_down + best-cover greedy) ===")
    v3_items = []
    v3_tot = 0
    for rec_p in sorted((ROOT / "assets/props").glob("v3_*.export.json")):
        rec = json.loads(rec_p.read_text())
        vox_p = ROOT / rec["source_vox"]
        out_p = ROOT / rec["output"]
        g, pal, piv = VO.load_vox_grid(vox_p, kind="prop", rot_y_deg=0)
        v, n, c, idx = mesh_vcol_best(g, pal, piv, drop_down=True)
        tris = len(idx) // 3
        v3_tot += tris
        if args.install:
            vcopy = exp_dir / "v3_props" / out_p.name
            VO.write_glb(vcopy, out_p.stem, v, n, c, idx)
            VO.write_glb(out_p, out_p.stem, v, n, c, idx)
            rec["sha256"] = sha256(out_p)
            rec["versioned_export"] = str(vcopy.relative_to(ROOT))
            rec["optimizer"] = "tools/opt_v3_models.py (1-surface sRGB vcol, best-cover greedy, drop_down)"
            rec_p.write_text(json.dumps(rec, indent=2) + "\n")
            v3_items.append({
                "id": rec["id"],
                "source_vox": rec["source_vox"],
                "source_vox_sha256": rec.get("source_vox_sha256", sha256(vox_p)),
                "output_glb": rec["output"],
                "output_glb_sha256": rec["sha256"],
                "tris": tris,
            })
    receipt["families"]["v3_props"] = {"count": len(v3_items), "tris": v3_tot, "items": v3_items}
    print(f"  v3_props total: {v3_tot} tris across 13 files")

    # 3. decor (53 files, plane-exact drop_down + best-cover greedy, 1-surface sRGB vcol)
    print("=== 3. decor (53 files, plane-exact drop_down + best-cover greedy) ===")
    dec_items = []
    dec_before = dec_after = 0
    for glb_p in sorted((ROOT / "assets/props").glob("deco_*.glb")):
        old_t, v, n, c, idx = remerge_installed_vcol_glb(glb_p, drop_down=True)
        new_t = len(idx) // 3
        dec_before += old_t
        dec_after += new_t
        if args.install:
            vcopy = exp_dir / "decor" / glb_p.name
            VO.write_glb(vcopy, glb_p.stem, v, n, c, idx)
            VO.write_glb(glb_p, glb_p.stem, v, n, c, idx)
            dec_items.append({
                "file": str(glb_p.relative_to(ROOT)),
                "before_tris": old_t,
                "after_tris": new_t,
                "sha256": sha256(glb_p),
            })
    receipt["families"]["decor"] = {"count": len(dec_items), "before_tris": dec_before, "after_tris": dec_after, "items": dec_items}
    print(f"  decor total: {dec_before} -> {dec_after} tris ({100*(dec_after-dec_before)/max(1,dec_before):+.1f}%)")

    # 4. tower bodies (700 files from claude_v3, clean directional forge.MATERIALS + GLOW + drop_down on static bases)
    print("=== 4. tower bodies (700 files, clean directional materials + GLOW + drop_down on static bases) ===")
    mat_list, pal_side, pal_top, tone_arr, tone_idx = _build_forge_material_lookup()
    glow_id = mat_list.index("glow") + 1
    tf_dir = ROOT / "production/exports/tower_forge/claude_v3"
    bodies_dst = ROOT / "assets/units/bodies"
    body_items = []
    body_tot = 0
    for vox_p in sorted(tf_dir.glob("*.vox")):
        g, pal, piv = VO.load_vox_grid(vox_p, kind="prop", rot_y_deg=0)
        remap = np.zeros(256, np.uint8)
        for ci in np.unique(g[g > 0]):
            rgba = pal[int(ci)]
            if VO.is_glow_rgb(rgba[:3]):
                remap[ci] = glow_id
            else:
                d = np.linalg.norm(tone_arr - np.array(rgba[:3], float), axis=1)
                remap[ci] = int(tone_idx[int(np.argmin(d))])
        cg = remap[g]
        is_static_base = STATIC_BODY_RE.match(vox_p.stem) is not None
        v, n, c, idx = mesh_vcol_best(cg, pal_side, piv, drop_down=is_static_base, palette_top=pal_top)
        tris = len(idx) // 3
        body_tot += tris
        out_p = bodies_dst / f"{vox_p.stem}.glb"
        if args.install:
            VO.write_glb(out_p, vox_p.stem, v, n, c, idx)
            body_items.append({
                "id": vox_p.stem,
                "source_vox_sha256": sha256(vox_p),
                "output_glb_sha256": sha256(out_p),
                "static_drop_down": is_static_base,
                "tris": tris,
            })
    receipt["families"]["tower_bodies"] = {"count": len(body_items), "tris": body_tot, "items": body_items}
    print(f"  tower_bodies total: {body_tot} tris across {len(list(tf_dir.glob('*.vox')))} files")

    if args.install:
        (exp_dir / "receipt.json").write_text(json.dumps(receipt, indent=1) + "\n")
        (exp_dir / "INSTALL.txt").write_text(
            f"installed opt_v3 v{rev} (stall_castle, v3_props, decor, tower_bodies) by tools/opt_v3_models.py (2026-12-08)\n"
        )
        print(f"Wrote receipt -> {exp_dir / 'receipt.json'} ({time.time() - t0:.1f}s)")


if __name__ == "__main__":
    main()
