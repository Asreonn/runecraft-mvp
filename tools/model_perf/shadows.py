"""Model performance pipeline, stage `shadows`: pre-rendered sun shadow footprints.

The sun, the light and every model are fixed (DECISIONS, baked shadow mode), so each caster's shadow on its own base
plane is computed once here instead of re-drawing its mesh every bake / every frame:

* input: tests/artifacts/model_perf/dump/{index.json,dump.bin} from tools/model_perf/dump_meshes.gd (exact runtime
  geometry and the game's sun direction);
* every triangle is flattened along the sun onto the base plane exactly like shaders/shadow_bake.gdshader and
  shaders/planar_shadow.gdshader do (height above the base, clamped at 0) and filled into a mask;
* static models get 4 masks (quarter turns), tower bodies 4, enemies 16 yaw buckets (they turn freely);
* all masks are shelf-packed into one 8-bit atlas: assets/shadows/footprints.png + footprints.json.

scripts/world/footprints.gd reads the atlas at runtime.
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

PX = 25.0            # pixels per model unit: one pixel per 0.04 voxel
PAD = 1
ATLAS_W = 4096
YAWS = {"static": 4, "body": 4, "enemy": 16}


def _rot_y(v: np.ndarray, theta: float) -> np.ndarray:
    """Godot Basis(Vector3.UP, theta) * v."""
    c, s = math.cos(theta), math.sin(theta)
    return np.array([c * v[0] + s * v[2], v[1], -s * v[0] + c * v[2]])


def footprint(tris: np.ndarray, sun_local: np.ndarray):
    """tris (n,3,3) in model space. Returns (mask uint8 HxW, x0, z0) or None. Image x = +X, image y = +Z."""
    h = np.maximum(tris[:, :, 1], 0.0)
    k = h / max(-sun_local[1], 0.05)
    px = tris[:, :, 0] + sun_local[0] * k
    pz = tris[:, :, 2] + sun_local[2] * k
    if not len(px):
        return None
    x0, x1 = float(px.min()), float(px.max())
    z0, z1 = float(pz.min()), float(pz.max())
    w = max(1, int(math.ceil((x1 - x0) * PX)) + 2 * PAD)
    hgt = max(1, int(math.ceil((z1 - z0) * PX)) + 2 * PAD)
    ox = x0 - PAD / PX
    oz = z0 - PAD / PX
    img = Image.new("L", (w, hgt), 0)
    draw = ImageDraw.Draw(img)
    X = (px - ox) * PX
    Z = (pz - oz) * PX
    area = (X[:, 1] - X[:, 0]) * (Z[:, 2] - Z[:, 0]) - (X[:, 2] - X[:, 0]) * (Z[:, 1] - Z[:, 0])
    for i in np.nonzero(np.abs(area) > 1e-6)[0]:
        draw.polygon([(X[i, 0], Z[i, 0]), (X[i, 1], Z[i, 1]), (X[i, 2], Z[i, 2])], fill=255)
    return np.asarray(img), ox, oz


def build(root: str, manifest: dict | None = None, only: str | None = None) -> None:
    dump = os.path.join(root, "tests", "artifacts", "model_perf", "dump")
    with open(os.path.join(dump, "index.json")) as f:
        index = json.load(f)
    data = np.fromfile(os.path.join(dump, "dump.bin"), dtype=np.float32)
    sun = np.array(index["sun_dir"], dtype=np.float64)
    masks = []   # (key, yaw, mask, ox, oz)
    for key, rec in sorted(index["keys"].items()):
        if only and only not in key:
            continue
        tris = data[rec["offset"]:rec["offset"] + rec["tris"] * 9].astype(np.float64).reshape(-1, 3, 3)
        n = YAWS[rec["kind"]]
        for yi in range(n):
            theta = yi * 2.0 * math.pi / n
            fp = footprint(tris, _rot_y(sun, -theta))        # sun direction seen from a model turned by theta
            if fp is None:
                break
            masks.append((key, yi, *fp))
    # shelf packing, tallest first
    order = sorted(range(len(masks)), key=lambda i: (-masks[i][2].shape[0], -masks[i][2].shape[1]))
    x = y = shelf = 0
    place = {}
    for i in order:
        m = masks[i][2]
        hh, ww = m.shape
        if ww > ATLAS_W:
            raise SystemExit(f"footprint wider than the atlas: {masks[i][0]}")
        if x + ww > ATLAS_W:
            x = 0
            y += shelf
            shelf = 0
        place[i] = (x, y)
        x += ww
        shelf = max(shelf, hh)
    height = 1
    while height < y + shelf:
        height *= 2
    atlas = np.zeros((height, ATLAS_W), np.uint8)
    keys = {}
    for i, (key, yi, m, ox, oz) in enumerate(masks):
        ax, ay = place[i]
        hh, ww = m.shape
        atlas[ay:ay + hh, ax:ax + ww] = m
        rec = keys.setdefault(key, {"kind": index["keys"][key]["kind"], "r": []})
        rec["r"].append([ax, ay, ww, hh, round(ox, 6), round(oz, 6), round(ww / PX, 6), round(hh / PX, 6)])
    for key, rec in keys.items():
        rec["yaws"] = len(rec["r"])
    out_dir = os.path.join(root, "assets", "shadows")
    os.makedirs(out_dir, exist_ok=True)
    Image.fromarray(atlas, "L").save(os.path.join(out_dir, "footprints.png"), optimize=True)
    with open(os.path.join(out_dir, "footprints.json"), "w") as f:
        json.dump({"version": 1, "sun_dir": [round(float(v), 6) for v in sun], "px_per_unit": PX,
                   "atlas": [ATLAS_W, height], "yaws": sorted(set(YAWS.values())), "models": keys}, f,
                  separators=(",", ":"))
    print(f"shadows: {len(keys)} casters, {len(masks)} footprints, atlas {ATLAS_W}x{height} -> assets/shadows/")
