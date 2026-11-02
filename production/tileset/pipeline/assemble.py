#!/usr/bin/env python3
"""Assemble connected terrain maps from the generated tiles.

  python production/tileset/pipeline/assemble.py            # all presets

For each preset: route polylines -> per-cell land/water masks -> (tile, rotation),
sparse decoration placement, a seam check on the *actual rotated voxels* of every
neighbour pair, a MagicaVoxel scene (.vox, one object per tile) and a layout JSON
consumed by the Godot preview runner.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import cli  # noqa: E402
from validators import checks  # noqa: E402
from voxcore.vox_io import Scene, Instance, write_vox, read_vox, palette_rgba  # noqa: E402
from voxcore.volume import rotate_mask, N, E, S, W  # noqa: E402

ROOT = cli.ROOT
OUT = ROOT / "generated" / "assemblies"
EXPORT = cli.PROJECT / "production" / "exports" / "claude_terrain_v13"
TOWER_GLB = EXPORT / "standartTower_light_32_v1.glb"   # lighter + structure-preserving 32^3 variant; original untouched
STEP = {N: (0, 1), E: (1, 0), S: (0, -1), W: (-1, 0)}
OPP = {N: S, S: N, E: W, W: E}

# canonical tile per (land, water) mask family
LAND_TILES = {N | S: ["path_straight", "path_straight", "path_straight_specks"],
              N | E: ["path_corner"], N | E | S: ["path_t"], N | E | S | W: ["path_cross"], S: ["path_end"]}
WATER_TILES = {E | W: ["river_straight"], N | E: ["river_corner"], N | E | W: ["river_t"],
               N | E | S | W: ["river_cross"], S: ["river_end"]}
BRIDGE = ("bridge_crossing", N | S, E | W)
GRASS = [("grass", 100)]


def toned(tid, x, y):
    """Checkerboard: odd cells use the '_b' tone twin -> the grid reads without drawn lines."""
    return tid + "_b" if (x + y) % 2 else tid


def _vol(tid, cache={}):
    if tid not in cache:
        e = next(x for x in cli.all_entries() if x["id"] == tid)
        cache[tid] = read_vox(cli.path_for(e))["models"][0]
    return cache[tid]


def pick_rotation(table, mask):
    for canon, ids in table.items():
        for k in range(4):
            if rotate_mask(canon, k) == mask:
                return ids, k
    raise ValueError(f"no tile for mask {mask}")


def route_masks(cells):
    """Polyline of grid cells (4-adjacent) -> {cell: mask}."""
    m = {}
    for a, b in zip(cells, cells[1:]):
        d = (b[0] - a[0], b[1] - a[1])
        bit = next(k for k, v in STEP.items() if v == d)
        m[a] = m.get(a, 0) | bit
        m[b] = m.get(b, 0) | OPP[bit]
    return m


def manhattan(points, horizontal_first=True):
    cells = [tuple(points[0])]
    for (x1, y1) in points[1:]:
        x0, y0 = cells[-1]
        legs = [("x", x1), ("y", y1)] if horizontal_first else [("y", y1), ("x", x1)]
        for axis, target in legs:
            while (cells[-1][0] if axis == "x" else cells[-1][1]) != target:
                x, y = cells[-1]
                s = 1 if target > (x if axis == "x" else y) else -1
                cells.append((x + s, y) if axis == "x" else (x, y + s))
    return cells


def open_edges(cells, mask_map, size):
    """Routes leaving the map keep their edge bit so the tile stays a through-piece."""
    w, h = size
    for c in (cells[0], cells[-1]):
        x, y = c
        if x == 0:
            mask_map[c] |= W
        elif x == w - 1:
            mask_map[c] |= E
        elif y == 0:
            mask_map[c] |= S
        elif y == h - 1:
            mask_map[c] |= N


LEVEL_OF = {"plateau_grass_l1": 1, "plateau_earth_l1": 1, "plateau_stone_l1": 1, "plateau_stone_l2": 2, "mountain_l2": 2}


def build_layout(name, size, path_pts=None, river_pts=None, towers=(), deco_rate=0.28, seed=7,
                 river_hfirst=False, grass_only_clean=False, regions=(), mountains=()):
    rng = np.random.default_rng(seed)
    w, h = size
    land, water = {}, {}
    if path_pts:
        pc = manhattan(path_pts, True)
        land = route_masks(pc)
        open_edges(pc, land, size)
    if river_pts:
        rc = manhattan(river_pts, river_hfirst)
        water = route_masks(rc)
        open_edges(rc, water, size)
    cells = []
    for y in range(h):
        for x in range(w):
            lm, wm = land.get((x, y), 0), water.get((x, y), 0)
            if lm and wm:
                for k in range(4):
                    if (rotate_mask(BRIDGE[1], k), rotate_mask(BRIDGE[2], k)) == (lm, wm):
                        tid, rot = BRIDGE[0], k
                        break
                else:
                    raise ValueError(f"{name}: path/river overlap at {(x, y)} is not a straight crossing")
            elif lm:
                ids, rot = pick_rotation(LAND_TILES, lm)
                tid = ids[rng.integers(len(ids))]
            elif wm:
                ids, rot = pick_rotation(WATER_TILES, wm)
                tid = ids[rng.integers(len(ids))]
            else:
                if grass_only_clean:
                    tid = "grass_clean"
                else:
                    names, wts = zip(*GRASS)
                    tid = names[rng.choice(len(names), p=np.array(wts) / sum(wts))]
                rot = int(rng.integers(4))
            cells.append({"x": x, "y": y, "tile": toned(tid, x, y), "rot": int(rot), "land_mask": lm, "water_mask": wm})
    # elevation / ground-material regions, applied in order, never on route cells
    for (x0, y0, x1, y1, tid) in regions:
        for c in cells:
            if x0 <= c["x"] <= x1 and y0 <= c["y"] <= y1 and not (c["land_mask"] or c["water_mask"]):
                c["tile"], c["rot"] = toned(tid, c["x"], c["y"]), int(rng.integers(4)) if tid != "stairs_stone" else 0
    for c in cells:
        c["level"] = LEVEL_OF.get(c["tile"].removesuffix("_b"), 0)
    tower_cells = set(map(tuple, towers))
    for c in cells:
        if (c["x"], c["y"]) in tower_cells:
            base = {0: "grass", 1: "plateau_grass_l1"}.get(c["level"], "plateau_stone_l2")
            c["tile"], c["rot"], c["tower"] = toned(base, c["x"], c["y"]), 0, True
    props = place_props(cells, rng, deco_rate, mountains)
    lv = {(c["x"], c["y"]): c["level"] for c in cells}
    return {"name": name, "size": [w, h], "cells": cells, "props": props,
            "towers": [{"x": x, "y": y, "level": lv[(x, y)]} for x, y in towers]}


PROP_SIZES = {}


def _prop_vol(pid):
    if pid not in PROP_SIZES:
        PROP_SIZES[pid] = _vol(pid)
    return PROP_SIZES[pid]


def _fit(allowed, pw, ph, margin, rng, centre_bias=False):
    """Random anchor whose whole footprint (eroded by `margin`) is allowed; prop stays inside the tile."""
    a = allowed.copy()
    for _ in range(margin):
        a = a & np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1)
    if pw > 50 or ph > 50:
        return None
    ok = np.zeros_like(a)
    for ax in range(0, 50 - pw + 1):
        for ay in range(0, 50 - ph + 1):
            ok[ax, ay] = a[ax:ax + pw, ay:ay + ph].all()
    cand = np.argwhere(ok)
    if not len(cand):
        return None
    if centre_bias:
        c = np.array([25 - pw // 2, 25 - ph // 2])
        near = cand[np.abs(cand - c).max(1) <= 4]
        cand = near if len(near) else cand
    return cand[rng.integers(len(cand))]


FOREST = [("deco_tree_cubes_a", 18), ("deco_tree_cubes_b", 18), ("deco_tree_cubes_c", 14), ("deco_tree_box_big", 12),
          ("deco_tree_box_side", 10), ("deco_tree_box_tall", 10), ("deco_tree_round", 8), ("deco_tree_box_small", 10)]
SMALL = [("deco_bush_block_a", 10), ("deco_bush_block_b", 8), ("deco_bush_block_c", 6), ("deco_flower_clover_white", 6),
         ("deco_flower_clover_red", 4), ("deco_flower_clover_blue", 4), ("deco_rock_outcrop", 6), ("deco_rock_block_c", 4),
         ("deco_tree_box_small", 6), ("deco_tree_cubes_c", 4)]
TINY = [("deco_grass_tiny", 70), ("deco_flower_tiny_white", 18), ("deco_flower_tiny_yellow", 12)]


def _pick(rng, table):
    names, w = zip(*table)
    return names[rng.choice(len(names), p=np.array(w) / sum(w))]


def place_props(cells, rng, rate, mountains=()):
    """Dense clustered forests (3-5 touching trees per forest cell, value-noise clusters), mountain rock
    masses on chosen cells, sparse small props and tiny grass/flower scatter on open grass."""
    grid = {(c["x"], c["y"]): c for c in cells}
    routes = [k for k, c in grid.items() if c["land_mask"] or c["water_mask"]]
    towers = [k for k, c in grid.items() if c.get("tower")]
    w = max(k[0] for k in grid) + 1
    h = max(k[1] for k in grid) + 1
    lat = rng.uniform(0, 1, (w // 3 + 3, h // 3 + 3))

    def noise(x, y):          # bilinear value noise, 3-cell lattice -> contiguous forest clusters
        gx, gy = x / 3.0, y / 3.0
        i, j = int(gx), int(gy)
        fx, fy = gx - i, gy - j
        return (lat[i, j] * (1 - fx) * (1 - fy) + lat[i + 1, j] * fx * (1 - fy)
                + lat[i, j + 1] * (1 - fx) * fy + lat[i + 1, j + 1] * fx * fy)

    def dist(k, pts):
        return min((max(abs(k[0] - p[0]), abs(k[1] - p[1])) for p in pts), default=99)

    mountain_cells = set(map(tuple, mountains))
    props = []
    for k, c in grid.items():
        if c.get("tower"):
            continue
        vol = np.rot90(_vol(c["tile"]), c["rot"], axes=(0, 1))
        hh = (vol > 0).shape[2] - np.argmax((vol > 0)[:, :, ::-1], axis=2)
        top = np.take_along_axis(vol, (hh - 1)[:, :, None], axis=2)[:, :, 0]
        flat = hh == np.bincount(hh.ravel()).argmax()
        grass = np.isin(top, [cli.PAL["grass"], cli.PAL["grass_b"]]) & flat
        sand = (top == cli.PAL["sand"])
        base_id = c["tile"].removesuffix("_b")
        if base_id == "stairs_stone" or c["land_mask"]:      # never decorate walk routes or bridges
            continue
        want = []                     # (prop, allowed, margin, centred, block_core_only)
        if c["water_mask"] and not c["land_mask"]:
            if rng.random() < 0.3:
                want.append(("deco_reeds", sand, 0, False, False))
        elif k in mountain_cells:
            want.append((["deco_rock_mountain_a", "deco_rock_mountain_b"][rng.integers(2)], grass, 0, True, False))
            if rng.random() < 0.5:
                want.append(("deco_rock_outcrop", grass, 0, False, False))
        else:
            d_route, d_tower = dist(k, routes), dist(k, towers)
            border = min(k[0], k[1], w - 1 - k[0], h - 1 - k[1])
            score = noise(k[0], k[1]) + (0.25 if border == 0 else 0.12 if border == 1 else 0) + (0.15 if c["level"] else 0)
            forest_ok = d_tower >= 2 and (d_route >= 2 or (c["level"] and d_route >= 1))
            if forest_ok and score > 0.62 - (rate - 0.45):
                for _ in range(int(rng.integers(3, 6))):
                    tree = _pick(rng, FOREST)
                    want.append((tree + rng.choice(["", "", "_warm", "_cool"]), grass, 0, False, True))
            else:
                if rng.random() < rate * 0.5:
                    want.append((_pick(rng, SMALL), grass, 2, False, False))
                for _ in range(int(rng.integers(0, 3))):
                    want.append((_pick(rng, TINY), grass, 1, False, False))
        for pid, allowed, margin, centred, core in want:
            pv = _prop_vol(pid)
            k4 = int(rng.integers(4))
            pw, ph = (pv.shape[1], pv.shape[0]) if k4 % 2 else pv.shape[:2]
            spot = _fit(allowed, pw, ph, margin, rng, centred)
            if spot is None:
                continue
            ax, ay = spot
            props.append({"prop": pid, "cell": [c["x"], c["y"]], "anchor_voxel": [int(ax), int(ay)],
                          "footprint": [int(pw), int(ph)], "rot": k4, "surface_height": int(hh[ax, ay])})
            allowed = allowed.copy()
            if core:   # forest: canopies may touch/overlap, only the trunk core is reserved
                cx, cy = ax + pw // 2, ay + ph // 2
                allowed[max(cx - 8, 0):cx + 8, max(cy - 8, 0):cy + 8] = False
            else:
                allowed[max(ax - 2, 0):ax + pw + 2, max(ay - 2, 0):ay + ph + 2] = False
    return props


def seam_check(layout):
    """Compare the two outermost voxel rows of every neighbour pair (actual rotated geometry)."""
    grid = {(c["x"], c["y"]): np.rot90(_vol(c["tile"]), c["rot"], axes=(0, 1)) for c in layout["cells"]}
    def solid_top(a):   # same-level seams: compare surface height + material class of the outer row
        occ = a > 0
        hs = occ.shape[2] - np.argmax(occ[..., ::-1], axis=-1)
        top = np.take_along_axis(a, (hs - 1)[..., None], axis=-1)[..., 0]
        return np.stack([hs, checks.classed(top)])
    bad, pairs = [], 0
    for (x, y), v in grid.items():
        for dx, dy in ((1, 0), (0, 1)):
            o = grid.get((x + dx, y + dy))
            if o is None:
                continue
            pairs += 1
            ca = next(c for c in layout["cells"] if (c["x"], c["y"]) == (x, y))
            cb = next(c for c in layout["cells"] if (c["x"], c["y"]) == (x + dx, y + dy))
            if ca["level"] != cb["level"] or "stairs" in ca["tile"] or "stairs" in cb["tile"]:
                continue           # cliff faces / stair sides: intended level change, checked per tile
            a = v[48:50] if dx else v[:, 48:50]
            b = o[0:2] if dx else o[:, 0:2]
            # profile is constant across the seam: rows 48,49 of A == rows 0,1 of B as material columns
            ea = solid_top(a[-1:] if dx else a[:, -1:]).squeeze()
            eb = solid_top(b[:1] if dx else b[:, :1]).squeeze()
            routes = (ca["land_mask"] | ca["water_mask"]) and (cb["land_mask"] | cb["water_mask"])
            if routes and not np.array_equal(ea, eb) or (not np.array_equal(ea[0], eb[0])):
                bad.append([x, y, "east" if dx else "north"])
    return {"pairs_checked": pairs, "mismatched_pairs": bad}


def route_check(layout):
    """Graph connectivity on metadata masks agrees across every neighbour (both networks)."""
    cells = {(c["x"], c["y"]): c for c in layout["cells"]}
    errs = []
    for (x, y), c in cells.items():
        for key, layer in (("land_mask", "land"), ("water_mask", "water")):
            m = rotate_mask(cli.tile_masks(c["tile"])[layer], c["rot"])
            for bit, (dx, dy) in STEP.items():
                o = cells.get((x + dx, y + dy))
                if o is None:
                    continue
                om = rotate_mask(cli.tile_masks(o["tile"])[layer], o["rot"])
                if bool(m & bit) != bool(om & OPP[bit]):
                    errs.append([x, y, layer, bit])
    return {"mask_mismatches": errs}


def write_assembly_vox(layout, path, single_model_limit=256):
    w, h = layout["size"]
    pal = palette_rgba(cli.PAL_HEX)
    models, keymap, insts = [], {}, []
    zmax = max(_vol(c["tile"]).shape[2] for c in layout["cells"])
    if w * 50 <= single_model_limit and h * 50 <= single_model_limit:
        ptop = max([p["surface_height"] + _prop_vol(p["prop"]).shape[2] for p in layout["props"]] + [0])
        big = np.zeros((w * 50, h * 50, max(zmax, ptop) + 1), np.uint8)
        for c in layout["cells"]:
            v = np.rot90(_vol(c["tile"]), c["rot"], axes=(0, 1))
            big[c["x"] * 50:(c["x"] + 1) * 50, c["y"] * 50:(c["y"] + 1) * 50, :v.shape[2]] = v
        for p in layout["props"]:
            pv = np.rot90(_prop_vol(p["prop"]), p["rot"], axes=(0, 1))
            x0 = p["cell"][0] * 50 + p["anchor_voxel"][0]
            y0 = p["cell"][1] * 50 + p["anchor_voxel"][1]
            z0 = p["surface_height"]
            sub = big[x0:x0 + pv.shape[0], y0:y0 + pv.shape[1], z0:z0 + pv.shape[2]]
            big[x0:x0 + pv.shape[0], y0:y0 + pv.shape[1], z0:z0 + pv.shape[2]] = np.where(pv > 0, pv, sub)
        nz = np.argwhere(big.any(axis=(0, 1)))
        big = big[:, :, :int(nz.max()) + 1]
        sc = Scene(models=[big], instances=[Instance(0, (0, 0, big.shape[2] // 2), name=layout["name"])],
                   palette=pal, render=cli.RENDER, notes=[layout["name"]])
        mode = f"single model {big.shape}"
    else:
        for c in layout["cells"]:
            key = (c["tile"], c["rot"])
            if key not in keymap:
                keymap[key] = len(models)
                models.append(np.ascontiguousarray(np.rot90(_vol(c["tile"]), c["rot"], axes=(0, 1))))
            v = models[keymap[key]]
            t = ((c["x"] - w // 2) * 50 + 25, (c["y"] - h // 2) * 50 + 25, v.shape[2] // 2)
            insts.append(Instance(keymap[key], t, name=f"{c['tile']}_r{c['rot'] * 90}_{c['x']}_{c['y']}"))
        for p in layout["props"]:
            key = ("prop", p["prop"], p["rot"])
            if key not in keymap:
                keymap[key] = len(models)
                models.append(np.ascontiguousarray(np.rot90(_prop_vol(p["prop"]), p["rot"], axes=(0, 1))))
            v = models[keymap[key]]
            cx = (p["cell"][0] - w // 2) * 50 + p["anchor_voxel"][0]
            cy = (p["cell"][1] - h // 2) * 50 + p["anchor_voxel"][1]
            insts.append(Instance(keymap[key], (cx + v.shape[0] // 2, cy + v.shape[1] // 2, p["surface_height"] + v.shape[2] // 2),
                                  name=p["prop"], layer=1))
        sc = Scene(models=models, instances=insts, palette=pal, render=cli.RENDER,
                   layers=[{"_name": "terrain"}, {"_name": "decorations"}], notes=[layout["name"]])
        mode = f"{len(insts)} objects / {len(models)} unique models"
    write_vox(path, sc, overwrite=True)
    back = read_vox(path)
    return {"file": str(path.relative_to(ROOT)), "mode": mode, "parse_problems": back["problems"],
            "models": len(back["models"])}


def godot_layout(layout):
    unit, tile = cli.VOX_UNIT, 2.0
    out = {"name": layout["name"], "size": layout["size"], "tile_world_units": tile, "voxel_world_units": unit,
           "tiles": [], "props": [], "towers": []}
    for c in layout["cells"]:
        out["tiles"].append({"glb": str(EXPORT / f"{c['tile']}.glb"), "x": c["x"] * tile, "z": -c["y"] * tile,
                             "rot_y_deg": c["rot"] * 90, "id": c["tile"]})
    for p in layout["props"]:
        cx = p["cell"][0] * tile + (p["anchor_voxel"][0] + p["footprint"][0] / 2 - 25) * unit
        cy = p["cell"][1] * tile + (p["anchor_voxel"][1] + p["footprint"][1] / 2 - 25) * unit
        out["props"].append({"glb": str(EXPORT / f"{p['prop']}.glb"), "x": cx, "z": -cy,
                             "y": (p["surface_height"] - 4) * unit, "rot_y_deg": p["rot"] * 90, "id": p["prop"]})
    for t in layout["towers"]:
        out["towers"].append({"glb": str(TOWER_GLB), "x": t["x"] * tile, "z": -t["y"] * tile,
                              "y": cli.cat.tl.LEVEL_STEP * t.get("level", 0) * unit})
    return out


PRESETS = {
    "grass_3x3": dict(size=(3, 3), seed=11, deco_rate=0.45),
    "path_3x3": dict(size=(3, 3), path_pts=[(0, 0), (1, 0), (1, 2), (2, 2)], seed=12, deco_rate=0.3),
    "river_3x3": dict(size=(3, 3), river_pts=[(0, 2), (1, 2), (1, 0), (2, 0)], river_hfirst=True, seed=13, deco_rate=0.2),
    "bridge_3x3": dict(size=(3, 3), path_pts=[(1, 0), (1, 2)], river_pts=[(0, 1), (2, 1)], river_hfirst=True,
                       seed=14, deco_rate=0.3),
    "sample_8x8": dict(size=(8, 8), path_pts=[(0, 2), (2, 2), (2, 5), (5, 5), (5, 1), (7, 1)],
                       river_pts=[(4, 7), (4, 4), (6, 4), (6, 0)], river_hfirst=False, towers=[(3, 3), (1, 4), (6, 6)],
                       seed=15, deco_rate=0.45, regions=[(0, 6, 3, 7, "plateau_grass_l1"),
                                                         (7, 5, 7, 7, "plateau_grass_l1")],
                       mountains=[(0, 7), (7, 7)]),
    "gameplay_24x16": dict(size=(24, 16),
                           path_pts=[(0, 4), (4, 4), (4, 10), (9, 10), (9, 5), (15, 5), (15, 11), (20, 11), (20, 7), (23, 7)],
                           river_pts=[(12, 15), (12, 12), (17, 12), (17, 8), (18, 8), (18, 0)], river_hfirst=False,
                           towers=[(5, 7), (8, 8), (11, 7), (14, 9), (16, 4), (19, 9), (2, 8)], seed=21, deco_rate=0.45,
                           regions=[(0, 6, 3, 15, "plateau_grass_l1"),                                     (5, 12, 10, 15, "plateau_grass_l1"),
                                    (20, 0, 23, 5, "plateau_grass_l1"),
                                    (1, 5, 1, 5, "stairs_stone")],
                           mountains=[(0, 14), (1, 14), (0, 15), (1, 15), (8, 14), (9, 14), (8, 15), (9, 15),
                                      (22, 0), (23, 0), (22, 1), (23, 1), (15, 0), (16, 0)]),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    checks.init_classes(cli.PAL)
    report = {}
    for name, kw in PRESETS.items():
        lay = build_layout(name, **kw)
        seams = seam_check(lay)
        routes = route_check(lay)
        vox = write_assembly_vox(lay, OUT / f"{name}.vox")
        (OUT / f"{name}.layout.json").write_text(json.dumps(lay, indent=1))
        (OUT / f"{name}.godot.json").write_text(json.dumps(godot_layout(lay), indent=1))
        counts = {}
        for c in lay["cells"]:
            counts[c["tile"]] = counts.get(c["tile"], 0) + 1
        undecorated = sum(1 for c in lay["cells"] if not any(p["cell"] == [c["x"], c["y"]] for p in lay["props"]))
        report[name] = {"size": lay["size"], "seams": seams, "routes": routes, "vox": vox, "tile_counts": counts,
                        "props": len(lay["props"]), "undecorated_cells_pct": round(100 * undecorated / len(lay["cells"]), 1)}
        ok = not seams["mismatched_pairs"] and not routes["mask_mismatches"] and not vox["parse_problems"]
        print(f"{'PASS' if ok else 'FAIL'} {name:16s} {lay['size']} seams {seams['pairs_checked']} pairs, "
              f"{len(seams['mismatched_pairs'])} bad; masks {len(routes['mask_mismatches'])} bad; "
              f"props {len(lay['props'])}; undecorated {report[name]['undecorated_cells_pct']}%; vox {vox['mode']}")
    (cli.PROJECT / "docs" / "reports" / "tileset" / "assembly_report.json").write_text(json.dumps(report, indent=1))


if __name__ == "__main__":
    main()
