#!/usr/bin/env python3
"""Static voxel prototypes of crafted runes (graft layout rules, frozen at t=0).

  python3 production/runes/pipeline/proto_graft.py

Composes baked parts into one VOX per recipe (generated/proto/) and renders a contact sheet.
Layout rules (same as the Godot composer):
  * each grafted feature of the main rune = one horizontal ring of donor cubes at its own
    height (lane 0 mid, lane 1 above, lane 2 below); a 4th+ feature joins lane 2
  * donor cube = baked mini of the donor rune (capped from G4, glowing from G3)
  * nested donors (depth >= 2) = 3x3x3 spark cubes in their own colour beside their donor
  * tower budget: <= 6 donor cubes, <= 3 sparks each; donors beyond 6 become sparks too
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np

RUNES = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RUNES / "pipeline"))
import rune_kit as K  # noqa: E402
from iso_preview import render, sheet  # noqa: E402

G = K.GRAMMAR
ORDER = sorted(G["runes"], key=lambda r: G["runes"][r]["order"])
RECIPES = json.loads((RUNES / "recipes" / "test_recipes.json").read_text())
LANE_DZ = [0, 9, -9]
LANE_R = [18.0, 19.5, 19.5]
MAX_DONORS, MAX_SPARKS = 6, 3


def base(rid):
    return ORDER.index(rid) * 5


def remap(vol, rid):
    return np.where(vol > 0, vol + base(rid), 0).astype(np.uint8)


def paste(world, vol, centre):
    sx, sy, sz = vol.shape
    x0, y0, z0 = (int(round(centre[i] - vol.shape[i] / 2)) for i in range(3))
    sub = world[x0:x0 + sx, y0:y0 + sy, z0:z0 + sz]
    world[x0:x0 + sx, y0:y0 + sy, z0:z0 + sz] = np.where(vol > 0, vol, sub)


def count(d):
    return 1 + sum(count(c) for v in d.get("grafts", {}).values() for c in v)


def descendants(d):
    out, frontier = [], [d]
    while frontier:
        nxt = []
        for n in frontier:
            for k in sorted(n.get("grafts", {})):
                for c in sorted(n["grafts"][k], key=lambda c: (G["runes"][c["rune"]]["order"], -c.get("grade", 1))):
                    out.append(c)
                    nxt.append(c)
        frontier = nxt
    return out


def compose(recipe):
    n = 64
    world = np.zeros((n, n, 56), np.uint8)
    c = np.array([n / 2, n / 2, 26.0])
    core = remap(K.baked(recipe["rune"], recipe["grade"]), recipe["rune"])
    paste(world, core, c)
    spec = G["runes"][recipe["rune"]]
    lanes = []
    for f, _, unlock in spec["features"]:
        if f in recipe.get("grafts", {}) and unlock <= recipe["grade"]:
            donors = sorted(recipe["grafts"][f], key=lambda d: (-count(d), G["runes"][d["rune"]]["order"]))
            if len(lanes) < 3:
                lanes.append(donors)
            else:
                lanes[2] = lanes[2] + donors
    # budget: keep the heaviest donors as cubes, the rest become sparks on their lane
    flat = sorted(((count(d), li, i) for li, ln in enumerate(lanes) for i, d in enumerate(ln)), reverse=True)
    keep = {(li, i) for _, li, i in flat[:MAX_DONORS]}
    for li, ln in enumerate(lanes):
        cubes = [d for i, d in enumerate(ln) if (li, i) in keep]
        extra = [d for i, d in enumerate(ln) if (li, i) not in keep]
        k = len(cubes) + (1 if extra else 0)
        phase = 0.35 + li * 0.9
        for i, d in enumerate(cubes):
            a = phase + 2 * math.pi * i / k
            pos = c + np.array([math.cos(a) * LANE_R[li], math.sin(a) * LANE_R[li], LANE_DZ[li]])
            paste(world, remap(K.baked_mini(d["rune"], d.get("grade", 1)), d["rune"]), pos)
            for j, s in enumerate(descendants(d)[:MAX_SPARKS]):
                b = a + 0.5 * (j - 1)
                sp = pos + np.array([math.cos(b) * 7.5, math.sin(b) * 7.5, 5 - 3 * j])
                paste(world, remap(K.spark(), s["rune"]), sp)
        if extra:   # overflow donors as a small stack of sparks in their colours
            a = phase + 2 * math.pi * len(cubes) / k
            pos = c + np.array([math.cos(a) * LANE_R[li], math.sin(a) * LANE_R[li], LANE_DZ[li]])
            for j, d in enumerate(extra[:4]):
                paste(world, remap(K.spark(), d["rune"]), pos + np.array([0, 0, -4.5 + 3.5 * j]))
    nz = np.argwhere(world)
    lo, hi = nz.min(0), nz.max(0) + 1
    return world[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]


def palette():
    pal = [(75, 75, 75, 255)] * 255
    for rid in ORDER:
        for k, h in G["runes"][rid]["palette"].items():
            pal[base(rid) + int(k) - 1] = K.hex_rgba(h)
    return pal


def main():
    names = ["low_graft", "high_graft", "nested_fire_burn", "multi_feature_siblings",
             "volcano_complex", "volcano_deep_chain", "golem_fire", "stress_24"]
    pal = palette()
    entries = []
    for nm in names:
        vol = compose(RECIPES[nm])
        K.write_vox(K.OUT / "proto" / f"{nm}.vox", K.Scene(models=[vol], instances=[K.Instance(0, K.bottom_translation(vol.shape), name=nm)],
                                                         palette=pal, layers=[{"_name": "rune"}], notes=[f"static graft prototype {nm}"]), overwrite=True)
        entries.append((nm, render(vol, pal, 7, 65, 45)))
    out = RUNES / "previews" / "kit" / "proto_grafts_p65_y45.png"
    sheet(entries, 4).save(out)
    print(out)


if __name__ == "__main__":
    main()
