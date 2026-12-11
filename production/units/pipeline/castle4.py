#!/usr/bin/env python3
"""Castle v4 — four gates for the four roads (Claude, 2026-12-03).

User (3 Dec): "the castle model will be redone, fitting the 4 roads; the castle merchant's placement adjusted to it."
Roads (roads_rev >= 3) reach the castle on its four axes (data/world_v1.json roads.gates), but castle v3b had one -X
gate and its smithy/storehouse/watchtower/stable modules sat on the two flanks, i.e. on top of two of the roads.

v4 = the same structure language (scripts: work/structure_forge kit + sforge; light stone, marble trim, royal blue roofs,
cyan rune magic, the turning crystal), split into:
  castle4          4-fold symmetric core (sym "8"): curtain walls, four corner towers, one gatehouse with portcullis,
                   lintel rune and lanterns on EVERY side, central keep, crystal idle part. 46 x 46 cells (7.36 u),
                   installed at scale 1.0, so a gate's ramp lands on the road's first tile (depth 2).
  castle4_smithy / castle4_store / castle4_watch / castle4_market
                   modules for the four diagonal quadrants between the roads (scripts/world_builder.gd places them);
                   the market is a small plaza the castle merchant's stall stands on (scripts/merchants.gd).

  python3 production/units/pipeline/castle4.py sheet      # review sheet -> production/exports/structures/castle4_sheet.png
  python3 production/units/pipeline/castle4.py install    # export vox -> optimized GLBs in assets/props/v2/ + meta
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / "work/structure_forge"))
sys.path.insert(0, str(ROOT / "work/models_cleanup"))
import sforge  # noqa: E402
from kit import anvil, banner, barrel, box, crate, cut, door, fbox, gable, lantern, octo, window  # noqa: E402

D: dict = {}


def _flat(xs):
    for x in xs:
        if isinstance(x, list):
            yield from _flat(x)
        else:
            yield x


def S(id, w, d, idea, anims, *parts, sym="none", ground="natural"):
    D[id] = {"id": id, "w": w, "d": d, "sym": sym, "cell": 4, "idea": idea, "anims": anims, "parts": list(_flat(parts)),
             "ground": ground}


def merlons(x0, x1, y0, y1, z, c="marble"):
    out = []
    for x in range(x0, x1 + 1, 2):
        out += [box(x, x, y0, y0, z, z, c), box(x, x, y1, y1, z, z, c)]
    for y in range(y0, y1 + 1, 2):
        out += [box(x0, x0, y, y, z, z, c), box(x1, x1, y, y, z, z, c)]
    return out


def blue_tower(x0, x1, y0, y1, h):
    """Stone tower with a marble ring and the castle's stepped blue roof (no cones)."""
    return [octo(x0, x1, y0, y1, 1, h, "stone", 2), octo(x0, x1, y0, y1, h + 1, h + 1, "marble", 2),
            octo(x0 + 1, x1 - 1, y0 + 1, y1 - 1, h + 2, h + 3, "blue", 1),
            box(x0 + 3, x1 - 3, y0 + 3, y1 - 3, h + 4, h + 4, "blue")]


# ------------------------------------------------------------------ core: four gates (sym "8": every part is mirrored
# in x, in y and across the diagonal, so the -X gatehouse below appears on all four sides)
S("castle4", 46, 46, "The player's castle with four gates, one for each road: crenellated curtain walls, four blue-roofed "
  "corner towers, a gatehouse with an iron portcullis, a marble lintel with a cyan rune and two lanterns on every side, "
  "a tall windowed keep with blue banners and a turning magic crystal.",
  {"crystal": {"spin": 0.6, "bob": [0.08, 1.0]}},
  octo(1, 44, 1, 44, 0, 0, "stone_dark", 4),
  box(8, 37, 8, 37, 1, 1, "stone"),                                            # courtyard flagstones
  # curtain wall (west; mirrored to all sides) + wall walk + merlons
  box(6, 8, 8, 37, 1, 8, "stone"), box(6, 8, 8, 37, 9, 9, "marble"), merlons(6, 39, 6, 39, 10, "stone"),
  # corner tower
  blue_tower(3, 11, 3, 11, 13),
  window(7, 11, 8, "y+"),
  # gatehouse (west): two flank towers, gate block, tunnel, portcullis, lintel, rune, lanterns, ramp
  blue_tower(1, 6, 14, 19, 11),
  box(1, 9, 17, 28, 1, 11, "stone"), merlons(1, 8, 18, 27, 12, "marble"),
  cut(0, 9, 20, 25, 1, 6), box(9, 9, 20, 25, 1, 6, "slate"),
  [fbox(3, 3, yy, yy, 2, 12, "iron") for yy in range(40, 52, 2)], fbox(3, 3, 40, 51, 10, 10, "iron"),
  box(0, 1, 19, 26, 7, 8, "marble"), box(0, 0, 21, 24, 9, 10, "magic"),
  lantern(0, 18, 5),
  box(0, 0, 19, 26, 0, 0, "stone"),
  # keep
  box(15, 30, 15, 30, 1, 17, "stone"), box(14, 31, 14, 31, 18, 18, "marble"), merlons(14, 31, 14, 31, 19, "marble"),
  box(16, 29, 16, 29, 18, 19, "stone"),
  [window(x, 30, z, "y+") for x in (18,) for z in (6, 11, 15)],
  door(22, 30, 1, 2, 4, "y+"),
  box(15, 15, 18, 19, 9, 16, "blue"), fbox(30, 30, 37, 38, 24, 26, "gold"),
  # crystal cradle + crystal (idle part)
  [box(x, x, y, y, 20, 21, "gold") for x, y in ((19, 19),)],
  box(22, 23, 22, 23, 21, 24, "magic", "crystal"), box(21, 24, 22, 23, 22, 23, "magic", "crystal"),
  box(22, 23, 21, 24, 22, 23, "magic", "crystal"),
  # courtyard life: a crate pair by each wall
  crate(10, 13, 2), barrel(12, 10, 2),
  sym="8")

# ------------------------------------------------------------------ castle town (user 3 Dec: "the buildings around the castle
# look bad and disconnected; draw an outer wall around the castle and small houses between that wall and the castle, so
# it gives the image of a castle people really live in"). Outer curtain wall at 8.8 u from the centre with corner towers
# and a gate over every road; four town quarters (L-shaped: a row of houses facing each road + an outer yard) between
# the keep's walls and the curtain wall. scripts/world_builder.gd places and turns the pieces.

def house(x0, x1, y0, y1, h, roof, wall="cloth", face="y-", chimney=False):
    """A small town house: plastered walls on a stone foot, timber corners, a gable roof along its long side, a door
    and windows on the street face (face = the side toward its road), optional chimney."""
    along = "x" if (x1 - x0) >= (y1 - y0) else "y"
    p = [box(x0, x1, y0, y1, 1, 1, "stone"), box(x0, x1, y0, y1, 2, h, wall)]
    for (x, y) in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        p.append(box(x, x, y, y, 1, h, "wood"))
    p += gable(x0, x1, y0, y1, h + 1, roof, along=along, overhang=1, ridge="wood")
    mx, my = (x0 + x1) // 2, (y0 + y1) // 2
    if face == "y-":
        p += [box(mx, mx + 1, y0, y0, 1, 3, "wood"), box(x0 + 1, x0 + 1, y0, y0, 3, 3, "light"), box(x1 - 1, x1 - 1, y0, y0, 3, 3, "light")]
    elif face == "x-":
        p += [box(x0, x0, my, my + 1, 1, 3, "wood"), box(x0, x0, y0 + 1, y0 + 1, 3, 3, "light"), box(x0, x0, y1 - 1, y1 - 1, 3, 3, "light")]
    elif face == "y+":
        p += [box(mx, mx + 1, y1, y1, 1, 3, "wood"), box(x0 + 1, x0 + 1, y1, y1, 3, 3, "light")]
    else:
        p += [box(x1, x1, my, my + 1, 1, 3, "wood"), box(x1, x1, y0 + 1, y0 + 1, 3, 3, "light")]
    if chimney:
        p.append(box(x1 - 2, x1 - 1, y1 - 2, y1 - 1, h + 1, h + 4, "stone_dark"))
    return p


ROOFS = ["red", "blue", "bronze", "teal"]


def street_rows(seed):
    """The two arms of a quarter: houses facing the road along x (y small) and along y (x small); the canvas corner
    (0..15, 0..15) is left empty for the keep's corner. Lanes between the houses are flagstones."""
    p = [box(16, 44, 0, 1, 0, 0, "stone_dark"), box(0, 1, 16, 44, 0, 0, "stone_dark")]           # street edge
    xs = [(17, 24), (27, 33), (36, 43)]
    ys = [(17, 23), (26, 33), (36, 43)]
    for i, (a0, a1) in enumerate(xs):
        h = 4 + (i + seed) % 2
        p += house(a0, a1, 2, 9 + (i + seed) % 2, h, ROOFS[(i + seed) % 4], "cloth" if (i + seed) % 3 else "stone",
                   "y-", chimney=(i + seed) % 2 == 0)
    for i, (b0, b1) in enumerate(ys):
        h = 4 + (i + seed + 1) % 2
        p += house(2, 9 + (i + seed) % 2, b0, b1, h, ROOFS[(i + seed + 2) % 4], "cloth" if (i + seed + 1) % 3 else "stone",
                   "x-", chimney=(i + seed) % 2 == 1)
    p += [box(25, 26, 2, 10, 0, 0, "stone"), box(34, 35, 2, 10, 0, 0, "stone"), box(2, 10, 24, 25, 0, 0, "stone"),
          box(2, 10, 34, 35, 0, 0, "stone")]
    return p


Q = 45                                                                   # quarter canvas (7.2 u): 1.3 .. 8.5 u out


S("castle4_q_market", Q, Q, "Town quarter with the market square: two rows of plastered houses facing the roads and a "
  "flagstone square with lantern posts where the castle merchant's stall stands.", {},
  street_rows(0),
  octo(18, 42, 18, 42, 0, 0, "stone", 3),
  box(18, 18, 18, 18, 1, 6, "wood"), lantern(18, 18, 7), box(42, 42, 42, 42, 1, 6, "wood"), lantern(42, 42, 7),
  crate(39, 19, 1), crate(41, 20, 1, s=1), barrel(19, 39, 1))

S("castle4_q_smithy", Q, Q, "Town quarter with the smithy: houses facing the roads and a blue-roofed forge with a glowing "
  "hearth, chimney and anvil in the yard.", {},
  street_rows(1),
  octo(18, 42, 18, 42, 0, 0, "stone_dark", 3),
  box(24, 37, 26, 35, 1, 5, "stone"), box(24, 37, 26, 35, 5, 5, "marble"),
  gable(24, 37, 26, 35, 6, "blue", along="x", overhang=0, ridge="marble"),
  box(35, 36, 28, 29, 6, 12, "stone_dark"), cut(27, 31, 26, 26, 1, 3), box(27, 31, 27, 27, 1, 3, "ember"),
  anvil(30, 21, 1), crate(20, 20, 1), barrel(22, 38, 1))

S("castle4_q_store", Q, Q, "Town quarter with the storehouse and the well: houses facing the roads, a long blue-roofed "
  "store, a stone well and two trees.", {},
  street_rows(2),
  octo(18, 42, 18, 42, 0, 0, "stone", 3),
  box(20, 36, 33, 41, 1, 5, "stone"), box(20, 36, 33, 41, 5, 5, "marble"),
  gable(20, 36, 33, 41, 6, "blue", along="x", overhang=0, ridge="marble"),
  octo(27, 31, 22, 26, 1, 2, "stone", 1), cut(28, 30, 23, 25, 2, 2), box(28, 30, 23, 25, 1, 1, "sky"),
  box(27, 27, 24, 24, 3, 6, "wood"), box(31, 31, 24, 24, 3, 6, "wood"), box(27, 31, 24, 24, 7, 7, "wood"),
  box(38, 39, 20, 21, 1, 3, "wood"), octo(36, 41, 18, 23, 4, 7, "green", 1),
  crate(21, 29, 1), crate(23, 29, 1), barrel(21, 26, 1))

S("castle4_q_watch", Q, Q, "Town quarter with the watchtower and stable: houses facing the roads, a tall blue-roofed stone "
  "watchtower and a stable with hay.", {},
  street_rows(3),
  octo(18, 42, 18, 42, 0, 0, "stone_dark", 3),
  blue_tower(32, 40, 32, 40, 17), window(36, 40, 8, "y+"), window(36, 40, 12, "y+"),
  box(20, 29, 33, 41, 1, 4, "wood"), gable(20, 29, 33, 41, 5, "red", along="y", overhang=0, ridge="wood"),
  box(21, 24, 22, 25, 1, 2, "flower_y"), box(22, 23, 23, 24, 3, 3, "flower_y"), barrel(38, 22, 1))

# outer curtain wall pieces (front = +y, the outside)
S("castle4_wall", 42, 4, "Outer curtain wall segment: a stone wall with a wall walk, merlons on the outside and buttresses.", {},
  box(0, 41, 0, 3, 0, 0, "stone_dark"), box(0, 41, 0, 2, 1, 7, "stone"), box(0, 41, 0, 2, 8, 8, "marble"),
  [box(x, x, 2, 2, 9, 9, "stone") for x in range(0, 42, 2)],
  [box(x, x + 1, 3, 3, 1, 5, "stone_dark") for x in (6, 20, 34)],
  [box(x, x, 2, 2, 4, 5, "slate") for x in (13, 27)],
  box(0, 41, 0, 2, 1, 1, "green"), ground="none")

S("castle4_corner", 11, 11, "Outer wall corner tower with the castle's blue roof.", {},
  blue_tower(1, 9, 1, 9, 11), window(5, 9, 6, "y+"), ground="none")

S("castle4_gate", 30, 8, "Outer town gate over the road: two blue-roofed towers, a stone arch with a marble lintel, a "
  "cyan rune and a raised portcullis, banners on both towers.", {},
  blue_tower(0, 6, 0, 7, 12), blue_tower(23, 29, 0, 7, 12),
  box(7, 22, 1, 6, 9, 11, "stone"), box(7, 22, 0, 7, 12, 12, "marble"), merlons(7, 22, 1, 6, 13, "marble"),
  [fbox(x, x, 14, 14, 15, 21, "iron") for x in range(15, 45, 3)], fbox(14, 45, 14, 14, 18, 18, "iron"),
  box(14, 15, 7, 7, 10, 10, "magic"), box(7, 22, 0, 0, 9, 9, "marble"),
  banner(2, 7, 5, 5, "blue"), banner(25, 7, 5, 5, "blue"), ground="none")

QUARTERS = {"market": "castle4_q_market", "smithy": "castle4_q_smithy", "store": "castle4_q_store", "watch": "castle4_q_watch"}


def sheet():
    out = ROOT / "production/exports/structures/castle4_sheet.png"
    for i in D:
        errs = [e for e in sforge.check(D[i]) if "thin" not in e]
        print(f"{i:18s} {'OK' if not errs else errs}")
    sforge.sheet([D[i] for i in D], out, px=2, cols=3)
    print(out)


def install():
    import vox_opt as VO  # noqa: E402
    from install_all import resample_even  # noqa: E402
    rev = 1
    while (ROOT / f"production/exports/structures/castle4_v{rev}").exists():
        rev += 1
    src = ROOT / f"production/exports/structures/castle4_v{rev}"
    sforge.export([D[i] for i in D], src)
    meta_src = json.loads((src / "meta.json").read_text())["models"]
    meta_path = ROOT / "assets/props/v2/structures_meta.json"
    meta = json.loads(meta_path.read_text())
    for name in D:
        g, pal, _ = VO.load_vox_grid(src / f"{name}.vox", kind="prop", rot_y_deg=0)
        g, eff = resample_even(g, 1.0)
        piv = (g.shape[0] / 2.0, g.shape[1] / 2.0, 0.0)
        t = 28.0
        for _ in range(8):
            qg, qpal = VO.quantize_palette(g, pal, t)
            verts, norms, cols, idx = VO.mesh_voxel_grid(qg, qpal, piv)
            if len(idx) // 3 <= (16000 if name == "castle4" else 9000):
                break
            t = t * 1.45 + 8.0
        VO.write_glb(ROOT / f"assets/props/v2/{name}.glb", name, verts, norms, cols, idx)
        parts = []
        for pt in meta_src[name].get("parts", []):
            if pt["name"] == "static":
                continue
            pg, ppal, _ = VO.load_vox_grid(src / f"{pt['file']}.vox", kind="prop", rot_y_deg=0)
            pg, _ = resample_even(pg, eff)
            pq, pp = VO.quantize_palette(pg, ppal, t)
            pv, pn, pc, pi = VO.mesh_voxel_grid(pq, pp, (pg.shape[0] / 2.0, pg.shape[1] / 2.0, 0.0))
            pfile = f"{name}_{pt['name']}"
            VO.write_glb(ROOT / f"assets/props/v2/{pfile}.glb", pfile, pv, pn, pc, pi)
            entry = {"name": pt["name"], "file": pfile, "x": round(pt["x"] / 0.04) * 0.04,
                     "y": round(pt["y"] / 0.04) * 0.04, "z": round(pt["z"] / 0.04) * 0.04}
            for k in ("spin", "bob", "beat", "slam", "swing", "sweep", "phase"):
                if k in pt:
                    entry[k] = pt[k]
            parts.append(entry)
        if parts:
            meta["models"][name] = {"parts": parts}
        print(f"{name:18s} tris={len(idx) // 3:5d} size_u={[round(s * 0.04, 2) for s in g.shape]} parts={len(parts)}")
    meta_path.write_text(json.dumps(meta, indent=1) + "\n")
    (src / "INSTALL.txt").write_text("installed to assets/props/v2/ by production/units/pipeline/castle4.py (Claude, 2026-12-03)\n")


if __name__ == "__main__":
    {"sheet": sheet, "install": install}[sys.argv[1] if len(sys.argv) > 1 else "sheet"]()
