#!/usr/bin/env python3
"""Castle v5 — compact single-gate keep for Run v3 strip maps (2026-12-08).

User (8 Dec): "kaleyi de yeniden yap, bu kadar büyük olmasına gerek yok, tek kapılı eski kale gibi."
Run v3 strip maps have ONE road entering the castle, so castle4's 4-gate walled town (~18 world units across,
22 draw calls) is far too big. castle5 is a compact single-gate keep in the spirit of castle2 using castle4's
exact structure language (sforge cell=4, 0.04 u/voxel lattice, chunky blocks, quarter turns, game palette,
Y-symmetric across the gate axis, no cone roofs, no thin shafts, no stripes, no one-sided props):

  castle5          44 x 44 cells (176 x 176 voxels = 7.04 x 7.04 u; walled keep 5.44 x 5.44 u + flagstone
                   forecourt & apron): single gatehouse on -X with flanking towers, portcullis, marble lintel,
                   cyan rune, lanterns and stone approach ramp; crenellated curtain walls with 4 blue-roofed
                   corner towers; central keep with windows and royal blue banners on all four sides and a
                   golden crystal cradle; turning floating cyan crystal (`castle5_crystal`).
  castle5_plaza    18 x 18 cells (72 x 72 voxels = 2.88 x 2.88 u): low stone market plaza pad placed under the
                   castle merchant stall on the adjacent compound corner cell, tying stall + keep into one
                   ~4x4 tile (8x8 world unit) compound.

  python3 production/units/pipeline/castle5.py sheet      # review sheet -> production/exports/structures/castle5_sheet.png
  python3 production/units/pipeline/castle5.py install    # versioned export + receipts + atlas GLBs in assets/props/v2/
"""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "work/structure_forge"))
sys.path.insert(0, str(ROOT / "work/models_cleanup"))
import sforge  # noqa: E402
from kit import barrel, box, crate, cut, door, fbox, lantern, octo  # noqa: E402

D: dict = {}


def _flat(xs):
    for x in xs:
        if isinstance(x, list):
            yield from _flat(x)
        else:
            yield x


def ysym(parts, d_cells: int):
    """Mirror every part across the Y midplane (y -> d_cells - 1 - y) so the castle is strictly symmetric
    left-to-right across the -X gate axis."""
    out = []
    for p in _flat(parts):
        out.append(p)
        q = dict(p)
        scale = 2 if p.get("fine") else 1
        span = d_cells * scale
        y0, y1 = sorted(p["y"])
        my0, my1 = span - 1 - y1, span - 1 - y0
        if (my0, my1) != (y0, y1):
            q["y"] = [my0, my1]
            out.append(q)
    return out


def S(id, w, d, idea, anims, *parts, sym="none", ground="natural"):
    D[id] = {"id": id, "w": w, "d": d, "sym": sym, "cell": 4, "idea": idea, "anims": anims,
             "parts": list(_flat(parts)), "ground": ground}


def merlons_rect(x0, x1, y0, y1, z, c="marble"):
    out = []
    for x in range(x0, x1 + 1, 2):
        out += [box(x, x, y0, y0, z, z, c), box(x, x, y1, y1, z, z, c)]
    for y in range(y0, y1 + 1, 2):
        out += [box(x0, x0, y, y, z, z, c), box(x1, x1, y, y, z, z, c)]
    return out


def blue_tower(x0, x1, y0, y1, h):
    """Chunky stone corner tower with a marble cornice ring and castle4's stepped royal-blue roof (no cones)."""
    return [
        octo(x0, x1, y0, y1, 1, h, "stone", 2),
        octo(x0, x1, y0, y1, h + 1, h + 1, "marble", 2),
        octo(x0 + 1, x1 - 1, y0 + 1, y1 - 1, h + 2, h + 3, "blue", 1),
        box(x0 + 2, x1 - 2, y0 + 2, y1 - 2, h + 4, h + 4, "blue"),
    ]


def wall_window(x, y, z, face="x+", glass="light", frame="wood"):
    """Symmetric recessed glowing window with wood sill on any of the 4 cardinal faces."""
    X, Y, Z = 2 * x, 2 * y, 2 * z
    if face == "y+":
        return [box(x, x, y, y, z, z + 1, glass), fbox(X - 1, X + 2, Y + 2, Y + 2, Z - 1, Z - 1, frame)]
    if face == "y-":
        return [box(x, x, y, y, z, z + 1, glass), fbox(X - 1, X + 2, Y - 1, Y - 1, Z - 1, Z - 1, frame)]
    if face == "x+":
        return [box(x, x, y, y, z, z + 1, glass), fbox(X + 2, X + 2, Y - 1, Y + 2, Z - 1, Z - 1, frame)]
    return [box(x, x, y, y, z, z + 1, glass), fbox(X - 1, X - 1, Y - 1, Y + 2, Z - 1, Z - 1, frame)]


# ------------------------------------------------------------------ castle5 core (44 x 44 cells = 176 x 176 vox = 7.04 x 7.04 u)
# Single gate on -X (turned by world_builder.gd to face the incoming strip road).
# Walled perimeter spans x,y in 5..38 (34 x 34 cells = 5.44 x 5.44 u), gatehouse & ramp reach x=0 (-3.52 u),
# stone plaza apron spans 2..41 (6.40 x 6.40 u) with naturalised grass edges.
W5 = 44

_castle5_half = [
    # Flagstone apron & courtyard floor (chunky architectural stone apron + corner moss accents, no 1-vox speckles)
    octo(2, 41, 2, 41, 0, 0, "stone_dark", 5),
    box(3, 40, 3, 40, 0, 0, "stone"),
    cut(2, 6, 2, 6, 0, 0), cut(37, 41, 2, 6, 0, 0),
    box(3, 5, 7, 8, 0, 0, "grass"),                                # symmetric chunky moss corners
    box(7, 8, 3, 5, 0, 0, "grass"),
    box(38, 40, 7, 8, 0, 0, "grass"),
    box(35, 36, 3, 5, 0, 0, "grass"),
    box(0, 8, 17, 21, 0, 0, "stone"),                              # road-meeting forecourt apron (-X)
    box(11, 32, 11, 21, 1, 1, "stone"),                            # inner courtyard flagstones

    # Curtain walls (south, east back, west flanking gatehouse) + marble parapet + merlons
    box(9, 34, 8, 10, 1, 7, "stone"),
    box(9, 34, 8, 10, 8, 8, "marble"),
    box(33, 35, 9, 21, 1, 7, "stone"),
    box(33, 35, 9, 21, 8, 8, "marble"),
    box(8, 10, 9, 15, 1, 7, "stone"),
    box(8, 10, 9, 15, 8, 8, "marble"),
    # Wall merlons (chunky 1-cell alternating battlements on outer parapet rim)
    [box(x, x, 8, 8, 9, 9, "stone") for x in range(13, 31, 2)],
    [box(35, 35, y, y, 9, 9, "stone") for y in range(13, 22, 2)],
    # Back (+X) outer buttress & royal blue banner so rear camera yaws read cleanly
    box(36, 36, 17, 18, 1, 6, "stone_dark"),
    box(36, 36, 19, 20, 3, 7, "blue"),
    fbox(72, 72, 38, 41, 10, 11, "gold"),
    # Side (-Y / +Y) wall buttresses & blue tapestry banners
    box(19, 20, 7, 7, 1, 6, "stone_dark"),
    box(23, 24, 7, 7, 1, 6, "stone_dark"),
    box(21, 22, 7, 7, 3, 7, "blue"),
    fbox(42, 45, 14, 14, 10, 11, "gold"),

    # Corner towers (NW/SW + NE/SE via ysym) — 8 x 8 cells each, stepped blue roof
    blue_tower(5, 12, 5, 12, 11),
    blue_tower(31, 38, 5, 12, 11),
    wall_window(8, 5, 6, "y-"),
    wall_window(8, 5, 9, "y-"),
    wall_window(35, 5, 6, "y-"),
    wall_window(35, 5, 9, "y-"),
    wall_window(38, 8, 6, "x+"),
    wall_window(38, 8, 9, "x+"),

    # Single gatehouse on -X: flanking bastion towers, arched portal, portcullis, lintel rune, lanterns, ramp
    blue_tower(3, 8, 13, 18, 10),                                  # south gate flanking tower (mirrored to north)
    box(4, 10, 17, 21, 1, 10, "stone"),                            # gatehouse upper bridge
    box(3, 10, 17, 21, 11, 11, "marble"),                          # gatehouse cornice rim
    box(4, 9, 18, 21, 11, 11, "stone"),                            # recessed stone walk on gatehouse roof
    [box(3, 3, y, y, 12, 12, "marble") for y in (18, 20)],
    [box(10, 10, y, y, 12, 12, "marble") for y in (18, 20)],
    cut(2, 11, 19, 21, 1, 6),                                      # deep gate arch tunnel
    box(11, 11, 19, 21, 1, 6, "slate"),                            # dark portal backing
    # Raised iron portcullis bars + crossbeam
    [fbox(8, 9, yy, yy, 5, 12, "iron") for yy in (38, 40, 42)],
    fbox(8, 9, 38, 43, 10, 11, "iron"),
    # Marble lintel + glowing cyan rune keystone
    box(3, 4, 18, 21, 7, 8, "marble"),
    box(3, 3, 20, 21, 9, 10, "magic"),
    # Warm lanterns flanking the gatehouse + low forecourt bollards
    lantern(2, 16, 4),
    box(1, 2, 17, 17, 1, 2, "stone_dark"),
    # Stone approach ramp on -X
    box(1, 3, 19, 21, 1, 1, "stone"),

    # Central keep (x=17..28, y=16..27 -> 12x12 cells, shifted +1 cell back behind courtyard)
    box(17, 28, 16, 21, 1, 16, "stone"),
    box(16, 29, 15, 21, 17, 17, "marble"),                         # wide marble cornice
    box(17, 28, 16, 21, 17, 17, "stone"),                          # stone roof deck
    [box(x, x, 15, 15, 18, 18, "marble") for x in range(16, 30, 2)],
    [box(16, 16, y, y, 18, 18, "marble") for y in range(15, 22, 2)],
    [box(29, 29, y, y, 18, 18, "marble") for y in range(15, 22, 2)],
    # Keep windows on all 4 cardinal faces
    wall_window(20, 16, 7, "y-"), wall_window(25, 16, 7, "y-"),
    wall_window(20, 16, 12, "y-"), wall_window(25, 16, 12, "y-"),
    wall_window(28, 19, 7, "x+"), wall_window(28, 19, 12, "x+"),
    wall_window(17, 19, 11, "x-"),
    # Keep banners on north/south and front/back
    box(22, 23, 15, 15, 9, 15, "blue"), fbox(44, 47, 30, 30, 24, 25, "gold"),
    box(16, 16, 17, 18, 9, 14, "blue"), fbox(32, 32, 34, 37, 22, 23, "gold"),
    box(29, 29, 17, 18, 9, 14, "blue"), fbox(58, 58, 34, 37, 22, 23, "gold"),
    # Keep courtyard door facing -X
    box(17, 17, 20, 21, 1, 4, "slate"),
    fbox(33, 33, 39, 39, 2, 9, "wood"),
    fbox(33, 33, 39, 43, 10, 11, "wood"),

    # Golden crystal cradle pillars on keep crown (4 sleek 1x1 symmetric corners)
    box(19, 19, 18, 18, 18, 19, "gold"),
    box(26, 26, 18, 18, 18, 19, "gold"),

    # Floating turning cyan rune crystal (idle moving part, hovering cleanly over keep at x=22..23, y=21..22)
    box(22, 23, 21, 21, 21, 24, "magic", "crystal"),
    box(21, 24, 21, 21, 22, 23, "magic", "crystal"),
    box(22, 23, 20, 21, 22, 23, "magic", "crystal"),

    # Courtyard life (symmetric crates & barrels tucked against walls)
    crate(13, 12, 2),
    barrel(29, 12, 2),
]

S("castle5", W5, W5,
  "Compact single-gate player keep for Run v3: crenellated walls, 4 blue-roofed corner towers, a single -X gatehouse "
  "with flanking towers, portcullis, cyan rune and lanterns, a tall central keep with banners on all sides and a "
  "floating turning cyan crystal.",
  {"crystal": {"spin": 0.6, "bob": [0.08, 1.0]}},
  ysym(_castle5_half, W5),
  ground="none")


# ------------------------------------------------------------------ castle5_plaza (18 x 18 cells = 72 x 72 vox = 2.88 x 2.88 u)
# Low stone plaza pad (2 voxels = 0.08 u thick, half of stall_castle's 0.16 u plinth so zero z-fighting)
# placed under the castle merchant stall on the compound corner cell.
S("castle5_plaza", 18, 18,
  "Compact flagstone market plaza pad under the castle merchant stall: low stone paving with dark stone curb.",
  {},
  fbox(2, 33, 2, 33, 0, 0, "stone_dark"),
  fbox(4, 31, 4, 31, 0, 0, "stone"),
  # Trim corners (octagonal silhouette matching castle5)
  cut(2, 5, 2, 5, 0, 0, fine=True),
  cut(30, 33, 2, 5, 0, 0, fine=True),
  cut(2, 5, 30, 33, 0, 0, fine=True),
  cut(30, 33, 30, 33, 0, 0, fine=True),
  ground="none")


def _sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def _greedy_2d_best(mask: np.ndarray):
    import vox_opt as VO  # noqa: E402
    r1 = VO.greedy_2d(mask)
    r2 = VO.greedy_2d(mask.T)
    if len(r2) < len(r1):
        return [(v0, u0, h, w, c) for (u0, v0, w, h, c) in r2]
    return r1


def _mesh_atlas_no_ground_bottom(grid: np.ndarray, palette, pivot, drop_bottom: bool = True, atlas_width: int = 1024):
    """Atlas greedy mesher with best-cover 2D greedy and optional removal of all downward (-Z) faces
    (strictly back-face culled from RuneCraft's fixed 45-degree overhead camera)."""
    import vox_opt as VO  # noqa: E402
    X, Y, Z = grid.shape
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
        if drop_bottom and axis == 2 and sign == -1:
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
            for u0, v0, w, h, _ in _greedy_2d_best(mask):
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


def sheet():
    out = ROOT / "production/exports/structures/castle5_sheet.png"
    for i in D:
        errs = [e for e in sforge.check(D[i]) if "thin" not in e]
        print(f"{i:18s} {'OK' if not errs else errs}")
    sforge.sheet([D[i] for i in D], out, px=2, cols=2)
    print(out)


def install():
    import vox_opt as VO  # noqa: E402
    from install_all import resample_even  # noqa: E402

    rev = 1
    while (ROOT / f"production/exports/structures/castle5_v{rev}").exists():
        rev += 1
    src = ROOT / f"production/exports/structures/castle5_v{rev}"
    sforge.export([D[i] for i in D], src)
    meta_src = json.loads((src / "meta.json").read_text())["models"]
    meta_path = ROOT / "assets/props/v2/structures_meta.json"
    meta = json.loads(meta_path.read_text())

    receipt_items = []
    for name in D:
        vox_file = src / f"{name}.vox"
        g, pal, _ = VO.load_vox_grid(vox_file, kind="prop", rot_y_deg=0)
        g, eff = resample_even(g, 1.0)
        piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
        # Atlas greedy mesh (merges coplanar faces regardless of colour; preserves exact baked voxel tones)
        verts, norms, uvs, idx, atlas = _mesh_atlas_no_ground_bottom(g, pal, piv, drop_bottom=True)
        out_glb = ROOT / f"assets/props/v2/{name}.glb"
        tris = VO.write_glb_atlas(out_glb, name, verts, norms, uvs, idx, atlas)
        receipt_items.append({
            "id": name,
            "source_vox": str(vox_file.relative_to(ROOT)),
            "source_vox_sha256": _sha256(vox_file),
            "output_glb": str(out_glb.relative_to(ROOT)),
            "output_glb_sha256": _sha256(out_glb),
            "dimensions_voxels": [int(s) for s in g.shape],
            "size_world_units": [round(float(s) * VO.UNIT, 3) for s in g.shape],
            "triangles": int(tris),
            "atlas_size": [int(atlas.shape[1]), int(atlas.shape[0])],
            "mesher": "vox_opt atlas greedy (drop_bottom_z0=True)",
        })

        parts = []
        for pt in meta_src[name].get("parts", []):
            if pt["name"] == "static":
                continue
            pvox = src / f"{pt['file']}.vox"
            pg, ppal, _ = VO.load_vox_grid(pvox, kind="prop", rot_y_deg=0)
            pg, _ = resample_even(pg, eff)
            pqg, pqpal = VO.quantize_palette(pg, ppal, 40.0)
            pv, pn, pc, pi = VO.mesh_voxel_grid(pqg, pqpal, (pg.shape[0] / 2.0, pg.shape[1] / 2.0, 0.0))
            pfile = f"{name}_{pt['name']}"
            pglb = ROOT / f"assets/props/v2/{pfile}.glb"
            ptris = VO.write_glb(pglb, pfile, pv, pn, pc, pi)
            entry = {
                "name": pt["name"],
                "file": pfile,
                "x": round(pt["x"] / 0.04) * 0.04,
                "y": round(pt["y"] / 0.04) * 0.04,
                "z": round(pt["z"] / 0.04) * 0.04,
            }
            for k in ("spin", "bob", "beat", "slam", "swing", "sweep", "phase"):
                if k in pt:
                    entry[k] = pt[k]
            parts.append(entry)
            receipt_items.append({
                "id": pfile,
                "source_vox": str(pvox.relative_to(ROOT)),
                "source_vox_sha256": _sha256(pvox),
                "output_glb": str(pglb.relative_to(ROOT)),
                "output_glb_sha256": _sha256(pglb),
                "dimensions_voxels": [int(s) for s in pg.shape],
                "size_world_units": [round(float(s) * VO.UNIT, 3) for s in pg.shape],
                "triangles": int(ptris),
                "mesher": "vox_opt greedy vcol (floating part)",
            })
        if parts:
            meta["models"][name] = {"parts": parts}
        else:
            meta["models"].pop(name, None)       # a redrawn model without moving parts drops its old ones
        print(f"{name:18s} tris={tris:5d} vox={list(g.shape)} size_u={[round(s * 0.04, 2) for s in g.shape]} parts={len(parts)}")

    meta_path.write_text(json.dumps(meta, indent=1) + "\n")
    receipt = {
        "schema": "runecraft.castle5.receipt.v1",
        "generator": "production/units/pipeline/castle5.py",
        "revision": rev,
        "export_dir": str(src.relative_to(ROOT)),
        "items": receipt_items,
    }
    (src / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    (src / "INSTALL.txt").write_text(
        f"installed castle5 v{rev} to assets/props/v2/ by production/units/pipeline/castle5.py (2026-12-08)\n"
    )
    print(f"Wrote receipt -> {src / 'receipt.json'}")


def _hex_ramp(hex_col: str) -> tuple[str, str, str]:
    """Derive a 3-tone (light, mid, dark) sforge ramp from a single biome accent hex colour."""
    h = hex_col.strip().lstrip("#")
    r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
    lt = (int(r + (255 - r) * 0.28), int(g + (255 - g) * 0.28), int(b + (255 - b) * 0.28))
    dk = (int(r * 0.72), int(g * 0.72), int(b * 0.72))
    return (f"#{lt[0]:02X}{lt[1]:02X}{lt[2]:02X}", f"#{r:02X}{g:02X}{b:02X}", f"#{dk[0]:02X}{dk[1]:02X}{dk[2]:02X}")


def install_biomes():
    """Export per-biome castle5 apron variants driven by data/biomes_v3.json `castle_moss` (meadow stays castle5.glb)."""
    import vox_opt as VO  # noqa: E402
    from install_all import resample_even  # noqa: E402
    from vox_io import Instance, Scene, bottom_translation, write_vox  # noqa: E402
    import forge  # noqa: E402

    biomes_cfg = json.loads((ROOT / "data/biomes_v3.json").read_text())
    default_biome = str(biomes_cfg.get("default", "meadow"))
    order = [b for b in biomes_cfg.get("order", []) if b != default_biome]

    rev = 1
    while (ROOT / f"production/exports/structures/castle5_biomes_v{rev}").exists():
        rev += 1
    src = ROOT / f"production/exports/structures/castle5_biomes_v{rev}"
    src.mkdir(parents=True)

    orig_grass = sforge.MATERIALS["grass"]
    receipt_items = []
    try:
        for bid in order:
            bdef = biomes_cfg["biomes"][bid]
            moss = bdef.get("castle_moss", None)
            variant_id = f"castle5_{bid}"
            design = dict(D["castle5"])
            design["id"] = variant_id
            if not moss:
                # Biome has no moss: drop the 4 apron moss corner blocks so clean stone/stone_dark flagstones show.
                design["parts"] = [p for p in D["castle5"]["parts"] if p.get("c") != "grass"]
                sforge.MATERIALS["grass"] = orig_grass
            else:
                design["parts"] = list(D["castle5"]["parts"])
                sforge.MATERIALS["grass"] = _hex_ramp(str(moss))
            sforge.TONES = sforge._tones()

            errs = [e for e in sforge.check(design) if "thin" not in e]
            if errs:
                raise SystemExit(f"sforge.check failed for {variant_id}: {errs}")

            m, gv, names = sforge.build(design)
            _, tone, noise = forge.bake_vox(m)
            index, rgba = {}, []
            keys = sorted({(int(a), int(b), int(c)) for a, b, c in zip(m[m > 0], tone[m > 0], noise[m > 0])})
            if len(keys) > 255:
                noise = np.ones_like(noise)
                keys = sorted({(int(a), int(b), 1) for a, b in zip(m[m > 0], tone[m > 0])})
            for key in keys:
                rgba.append((*sforge.TONES[key], 255))
                index[key] = len(rgba)

            static_mask = (gv == 0) & (m > 0)
            v = np.zeros(m.shape, np.uint8)
            for x, y, z in zip(*np.nonzero(static_mask)):
                v[x, y, z] = index[(int(m[x, y, z]), int(tone[x, y, z]), int(noise[x, y, z]))]
            nz = np.nonzero(v)
            lo = [int(a.min()) for a in nz]
            hi = [int(a.max()) + 1 for a in nz]
            cv = v[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]
            vox_file = src / f"{variant_id}.vox"
            write_vox(vox_file, Scene(models=[cv], instances=[Instance(0, bottom_translation(cv.shape))],
                                      palette=rgba, layers=[{"_name": "static"}],
                                      notes=[f"{variant_id} castle_moss={moss}"]))

            g, pal, _ = VO.load_vox_grid(vox_file, kind="prop", rot_y_deg=0)
            g, _ = resample_even(g, 1.0)
            piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
            verts, norms, uvs, idx, atlas = _mesh_atlas_no_ground_bottom(g, pal, piv, drop_bottom=True)
            out_glb = ROOT / f"assets/props/v2/{variant_id}.glb"
            tris = VO.write_glb_atlas(out_glb, variant_id, verts, norms, uvs, idx, atlas)
            receipt_items.append({
                "id": variant_id,
                "biome": bid,
                "castle_moss": moss,
                "source_vox": str(vox_file.relative_to(ROOT)),
                "source_vox_sha256": _sha256(vox_file),
                "output_glb": str(out_glb.relative_to(ROOT)),
                "output_glb_sha256": _sha256(out_glb),
                "dimensions_voxels": [int(s) for s in g.shape],
                "size_world_units": [round(float(s) * VO.UNIT, 3) for s in g.shape],
                "triangles": int(tris),
                "atlas_size": [int(atlas.shape[1]), int(atlas.shape[0])],
                "mesher": "vox_opt atlas greedy (drop_bottom_z0=True)",
            })
            print(f"{variant_id:20s} moss={str(moss):8s} tris={tris:5d} vox={list(g.shape)} atlas={[int(atlas.shape[1]), int(atlas.shape[0])]}")
    finally:
        sforge.MATERIALS["grass"] = orig_grass
        sforge.TONES = sforge._tones()

    receipt = {
        "schema": "runecraft.castle5_biomes.receipt.v1",
        "generator": "production/units/pipeline/castle5.py install_biomes",
        "revision": rev,
        "export_dir": str(src.relative_to(ROOT)),
        "items": receipt_items,
    }
    (src / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    (src / "INSTALL.txt").write_text(
        f"installed castle5 biome variants v{rev} to assets/props/v2/ by production/units/pipeline/castle5.py (2026-12-08)\n"
    )
    print(f"Wrote receipt -> {src / 'receipt.json'}")


if __name__ == "__main__":
    {"sheet": sheet, "install": install, "install_biomes": install_biomes}[sys.argv[1] if len(sys.argv) > 1 else "sheet"]()
