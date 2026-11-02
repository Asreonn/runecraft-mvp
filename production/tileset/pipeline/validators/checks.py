"""Geometry + connectivity validation operating on voxels re-read from disk."""
from __future__ import annotations

from collections import deque

import numpy as np

from voxcore.volume import Volume, grounded, rotate_mask, N, E, S, W
from generator.tiles import level_height, H_WATER

T = 50
CLASS = {}  # palette index -> material class, filled by init_classes


def init_classes(pal):
    groups = {"grass": ["grass", "grass_b", "grass_light", "grass_dark"], "dirt": ["dirt", "dirt_b", "dirt_edge"],
              "water": ["water", "water_light", "water_deep", "water_glint"], "sand": ["sand", "sand_shadow"],
              "wood": ["wood", "wood_light", "plank_seam"], "beam": ["wood_dark"],
              "earth": ["earth", "earth_b"], "rock": ["rock", "rock_b"], "soil": ["soil", "riverbed"]}
    for cls, names in groups.items():
        for n in names:
            CLASS[pal[n]] = cls


def edge_strip(v: np.ndarray, side: int, depth: int = 2) -> np.ndarray:
    """Columns of the outermost `depth` rows on one side, oriented so index 0 is the outer row
    and the along-edge axis runs counter-clockwise (so rotations compare directly)."""
    if side == N:
        s = v[:, T - depth:, :][:, ::-1, :].transpose(1, 0, 2)[:, ::-1]
    elif side == S:
        s = v[:, :depth, :].transpose(1, 0, 2)
    elif side == E:
        s = v[T - depth:, :, :][::-1]
    else:
        s = v[:depth, :, :][:, ::-1]
    return s


CLASS_IDS = {}


def class_lut():
    """palette index -> small int material class (tone twins share a class)."""
    lut = np.zeros(256, np.uint8)
    names = sorted(set(CLASS.values()))
    for idx, cls in CLASS.items():
        lut[idx] = 1 + names.index(cls)
        CLASS_ID[cls] = 1 + names.index(cls)
    lut[0] = 0
    return lut


CLASS_ID = {}


def classed(a):
    lut = class_lut()
    out = lut[a]
    out[(a > 0) & (out == 0)] = 255
    return out


def canonical_strips(ref: dict):
    """ref: {'grass': vol, 'path': vol (N|S), 'river': vol (E|W)} -> class strips (seen on S side).
    Seams compare geometry + material class, so checkerboard tone twins still match."""
    return {"grass": classed(edge_strip(ref["grass"], S)[:, :, :4]),
            "path": classed(edge_strip(ref["path"], S)[:, :, :4]),
            "river": classed(edge_strip(ref["river"], W)[:, :, :4])}


def _flood(walk: np.ndarray, h: np.ndarray, seeds, max_step=1):
    seen = np.zeros_like(walk)
    q = deque()
    for s in seeds:
        if walk[s] and not seen[s]:
            seen[s] = True
            q.append(s)
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = x + dx, y + dy
            if 0 <= a < T and 0 <= b < T and walk[a, b] and not seen[a, b] and abs(int(h[a, b]) - int(h[x, y])) <= max_step:
                seen[a, b] = True
                q.append((a, b))
    return seen


def _edge_cells(side):
    if side == N:
        return [(i, T - 1) for i in range(T)]
    if side == S:
        return [(i, 0) for i in range(T)]
    if side == E:
        return [(T - 1, j) for j in range(T)]
    return [(0, j) for j in range(T)]


def validate_tile(vol: np.ndarray, meta: dict, canon: dict, palette_indices: set, parse_problems=()):
    res = {"id": meta["id"], "errors": [], "warnings": [], "checks": {}}
    err = res["errors"].append
    ck = res["checks"]
    for p in parse_problems:
        err(f"parse: {p}")
    sx, sy, sz = vol.shape
    ck["dimensions"] = [sx, sy, sz]
    if (sx, sy) != (T, T):
        err(f"footprint {sx}x{sy} != 50x50")
    used = set(np.unique(vol[vol > 0]).tolist())
    ck["palette_indices"] = sorted(used)
    if used - palette_indices:
        err(f"palette indices outside design palette: {sorted(used - palette_indices)}")
    occ = vol > 0
    floating = occ & ~grounded(occ)
    ck["floating_voxels"] = int(floating.sum())
    if floating.any():
        err(f"{int(floating.sum())} voxels not connected to the ground")
    ck["full_base_layer"] = bool(occ[:, :, 0].all())
    if not occ[:, :, 0].all():
        err("ground layer z=0 has holes")
    v = Volume.wrap(vol)
    h = v.heightmap()
    topc = v.top_colors()
    cls = np.vectorize(lambda c: CLASS.get(int(c), "other"))(topc)
    # ---- terrain surface heights
    heights = {}
    for c in ("grass", "dirt", "sand", "water"):
        hs = sorted(set(h[cls == c].tolist()))
        if hs:
            heights[c] = hs
    ck["surface_heights"] = heights
    level = meta.get("level", 0)
    lh = level_height(level)
    for c in ("earth", "rock"):
        hs = sorted(set(h[cls == c].tolist()))
        if hs:
            heights[c] = hs
    if not meta.get("uneven"):
        expect = {"grass": [lh], "earth": [lh], "rock": [lh], "dirt": [3], "sand": [4], "water": [H_WATER]}
        for c, hs in heights.items():
            if hs != expect[c]:
                err(f"{c} surface heights {hs} != {expect[c]}")
    # ---- boundary profiles
    land, water = meta["land_mask"], meta["water_mask"]
    solid_cls = {CLASS_ID[c] for c in ("grass", "earth", "rock") if c in CLASS_ID}
    edge_levels = meta.get("edge_levels") or {}
    for side, name in ((N, "north"), (E, "east"), (S, "south"), (W, "west")):
        kind = "path" if land & side else "river" if water & side else "solid"
        raw = edge_strip(vol, side)
        if kind != "solid":
            strip = classed(raw[:, :, :4])
            ok = np.array_equal(strip, canon[kind]) and not raw[:, :, 4:].any()
        else:
            el = edge_levels.get(side, level)
            if el is None:                      # stepped side of a ramp: no seam contract
                ck[f"edge_{name}"] = "stepped (no contract)"
                continue
            occ_e = raw > 0
            hs = np.where(occ_e.any(2), occ_e.shape[2] - np.argmax(occ_e[:, :, ::-1], axis=2), 0)
            tops = classed(np.take_along_axis(raw, np.clip(hs - 1, 0, None)[:, :, None], axis=2)[:, :, 0])
            ok = bool((hs == level_height(el)).all()) and set(np.unique(tops).tolist()) <= solid_cls \
                and bool(occ_e[:, :, :level_height(el)].all())
            kind = f"solid L{el}"
        ck[f"edge_{name}"] = kind if ok else f"MISMATCH(expected {kind})"
        if not ok:
            err(f"{name} edge does not match canonical '{kind}' profile")
        if (land & side) and (water & side):
            err(f"{name} edge marked both land and water")
    # ---- topological connectivity on the actual surface
    walk = np.isin(cls, ["dirt", "wood"])
    wet = cls == "water"
    # land: walkable top surface (dirt/wood, steps <= 1 voxel). water: physical water layer (z0),
    # which keeps flowing under bridges/jetties regardless of what covers it.
    wet = np.isin(np.vectorize(lambda c: CLASS.get(int(c), ""))(vol[:, :, H_WATER - 1]), ["water"])
    for label, mask, region, step in (("land", land, walk, 1), ("water", water, wet, 0)):
        sides = [s for s in (N, E, S, W) if mask & s]
        if not sides:
            continue
        seeds = [c for c in _edge_cells(sides[0]) if region[c]]
        reach = _flood(region, h if label == "land" else np.zeros_like(h), seeds, step)
        for s in sides[1:]:
            if not any(reach[c] for c in _edge_cells(s)):
                err(f"{label} route from side {sides[0]} cannot reach side {s}")
        ck[f"{label}_route_connected"] = True if len(sides) > 1 else "dead-end"
    # ---- water clearance under any structure
    wl = H_WATER - 1
    water_cols = (vol[:, :, wl] > 0) & np.isin(np.vectorize(lambda c: CLASS.get(int(c), ""))(vol[:, :, wl]), ["water"])
    if water_cols.any() and sz > H_WATER:
        above = vol[:, :, H_WATER:min(H_WATER + 3, sz)][water_cols]   # 3 voxels free above the water
        blocked = int((above > 0).any(axis=1).sum())
        ck["water_columns"] = int(water_cols.sum())
        ck["water_columns_blocked_below_z5"] = blocked
        if blocked:
            err(f"{blocked} water columns obstructed below deck clearance (z{H_WATER}..z{H_WATER + 2})")
        # continuity of the physical water layer itself (independent of surface colours)
        if water:
            sides = [s for s in (N, E, S, W) if water & s]
            reach = _flood(water_cols, np.zeros_like(h), [c for c in _edge_cells(sides[0]) if water_cols[c]], 0)
            ck["water_layer_continuous"] = all(any(reach[c] for c in _edge_cells(s)) for s in sides)
            if not ck["water_layer_continuous"]:
                err("physical water layer discontinuous")
    return res


def rotation_consistency(builder, mask_land, mask_water):
    """Generated(rotated mask) must equal rotate(Generated(mask)) for symmetric generators."""
    out = {}
    base = builder(mask_land, mask_water)
    for k in (1, 2, 3):
        a = np.rot90(base, k, axes=(0, 1))
        b = builder(rotate_mask(mask_land, k), rotate_mask(mask_water, k))
        out[k * 90] = bool(np.array_equal(a, b))
    return out
