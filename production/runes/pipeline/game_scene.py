#!/usr/bin/env python3
"""In-game capture of the v4.1 rune kit on the 24x16 gameplay map (Godot 4.7, headless gamescope).

  python3 production/runes/pipeline/game_scene.py --glb-version v4 [--t 1.0]

Exports every production/runes/generated/*/*.vox once per version to production/exports/
claude_runes_<version>/ (never overwritten), builds a plan (towers + crafted runes with orbiting
graft cubes frozen at time t, projectiles, meteor, summons, sparks) and renders it with
tools/production_preview/runes/scene_runner.gd at the play camera (grammar preview_camera).
"""
from __future__ import annotations

import argparse
import json
import math
import subprocess
import sys
from pathlib import Path

RUNES = Path(__file__).resolve().parents[1]
PROJECT = RUNES.parents[1]
GEN = RUNES / "generated"
GRAMMAR = json.loads((RUNES / "spec" / "rune_visual_grammar.json").read_text())
RECIPES = json.loads((RUNES / "recipes" / "test_recipes.json").read_text())
LAYOUT = RUNES.parent / "tileset" / "generated" / "assemblies" / "gameplay_24x16.godot.json"
TOWER = PROJECT / "production" / "approved_models" / "standartTower.glb"
CAM = GRAMMAR["preview_camera"]
VOX = 0.04
GLOW = [7, 8, 9, 10, 11, 13, 14]
COLORS = json.loads((PROJECT / "data" / "rune_colors_v4.json").read_text())["runes"]
RUNE_Y = 2.38                      # rune centre: floats ~0.3 above the 1.6-unit tower top
RUNE_SCALE = 0.75                  # rune cube reads at ~60% of the tower width
LANES = [(0.0, 0.72), (0.4, 0.78), (-0.4, 0.78)]      # (height, radius) per grafted feature
MAX_DONORS, MAX_MICRO = 6, 3


def export(version):
    out = PROJECT / "production" / "exports" / f"claude_runes_{version}"
    todo = [v for v in sorted(GEN.glob("*/*.vox")) if not (out / v.parent.name / (v.stem + ".glb")).exists()]
    for vox in todo:
        dst = out / vox.parent.name / (vox.stem + ".glb")
        subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(vox), str(dst), "--kind", "prop"],
                       check=True, capture_output=True)
    print(f"GLBs: {out} ({len(todo)} new)")
    return out


def count(d):
    return 1 + sum(count(c) for v in d.get("grafts", {}).values() for c in v)


def descendants(d):
    out, frontier = [], [d]
    while frontier:
        nxt = []
        for n in frontier:
            for k in sorted(n.get("grafts", {})):
                for c in n["grafts"][k]:
                    out.append(c)
                    nxt.append(c)
        frontier = nxt
    return out


def rune_items(glb, recipe, x, z, t):
    """Main rune + graft cubes on feature lanes, positions frozen at time t."""
    rid, g = recipe["rune"], recipe["grade"]
    col = COLORS[rid]["glow"]
    items = [{"glb": str(glb / "runes" / f"{rid}_g{g}.glb"), "pos": [x, RUNE_Y, z], "anchor": "center",
              "scale": RUNE_SCALE, "emit_slots": GLOW if g >= 3 else [], "emit_energy": 1.3}]
    if g >= 3:   # Godot-native magic: light + rising cube embers, stronger with grade
        items.append({"type": "light", "pos": [x, RUNE_Y, z], "color": col, "energy": 0.6 + 0.3 * (g - 3), "range": 2.2})
        items.append({"type": "particles", "pos": [x, RUNE_Y - 0.2, z], "color": col, "amount": 8 + 8 * (g - 3),
                      "radius": 0.45, "velocity": 0.35, "lifetime": 1.6, "size": 0.05, "seed": int(x * 7 - z)})
    lanes = []
    for f, _, unlock in GRAMMAR["runes"][rid]["features"]:
        if f in recipe.get("grafts", {}) and unlock <= g:
            ds = sorted(recipe["grafts"][f], key=lambda d: -count(d))
            if len(lanes) < len(LANES):
                lanes.append(ds)
            else:
                lanes[-1] += ds
    ranked = sorted(((count(d), li, i) for li, ln in enumerate(lanes) for i, d in enumerate(ln)), reverse=True)
    keep = {(li, i) for _, li, i in ranked[:MAX_DONORS]}
    for li, ln in enumerate(lanes):
        h, r = LANES[li]
        shown = [d for i, d in enumerate(ln) if (li, i) in keep]
        overflow = [d for i, d in enumerate(ln) if (li, i) not in keep]
        k = len(shown) + (1 if overflow else 0)
        spin = (1 if li % 2 == 0 else -1) * 2 * math.pi * t / (6.0 + 1.5 * li)
        for i, d in enumerate(shown):
            a = 0.6 + li * 1.1 + 2 * math.pi * i / k + spin
            px, pz = x + r * math.cos(a), z + r * math.sin(a)
            dg = d.get("grade", 1)
            items.append({"glb": str(glb / "graft" / f"donor_{d['rune']}_g{4 if dg >= 4 else 1}.glb"),
                          "pos": [px, RUNE_Y + h, pz], "anchor": "center", "scale": 0.62,
                          "rot": [0, math.degrees(a) * 0.5, 0],
                          "emit_slots": GLOW if dg >= 3 else [], "emit_energy": 1.2})
            for j, m in enumerate(descendants(d)[:MAX_MICRO]):
                b = a * 3 + 2 * math.pi * j / 3
                items.append({"glb": str(glb / "graft" / f"micro_{m['rune']}.glb"), "anchor": "center",
                              "pos": [px + 0.28 * math.cos(b), RUNE_Y + h + 0.12 * math.sin(b * 0.7), pz + 0.28 * math.sin(b)], "scale": 0.8,
                              "emit_slots": [14], "emit_energy": 1.4})
        for j, d in enumerate(overflow[:4]):   # overflow donors: a small stack of micro cubes
            a = 0.6 + li * 1.1 + 2 * math.pi * len(shown) / k + spin
            items.append({"glb": str(glb / "graft" / f"micro_{d['rune']}.glb"), "anchor": "center",
                          "pos": [x + r * math.cos(a), RUNE_Y + h - 0.2 + 0.22 * j, z + r * math.sin(a)],
                          "emit_slots": [14], "emit_energy": 1.4})
    return items


def vfx(glb, name, pos, rot=(0, 0, 0), scale=1.0, sub="vfx"):
    return {"glb": str(glb / sub / f"{name}.glb"), "pos": list(pos), "rot": list(rot), "anchor": "center",
            "scale": scale, "emit_slots": GLOW, "emit_energy": 1.6}


def heading(a, b):
    """Y rotation (deg) that points +X of a projectile from a to b on the ground plane."""
    return math.degrees(math.atan2(-(b[2] - a[2]), b[0] - a[0]))


def plan(glb, t):
    layout = json.loads(LAYOUT.read_text())
    picks = ["nested_fire_burn", "volcano_complex", "ice_shards_bounce", "golem_fire", "hive_blood", "stress_24",
             {"rune": "elektrik", "grade": 2}]
    items = []
    towers = [(tw["x"], tw["z"]) for tw in layout["towers"]]
    for (x, z), p in zip(towers, picks):
        items.append({"glb": str(TOWER), "pos": [x, 0, z], "anchor": "bottom"})
        items += rune_items(glb, RECIPES[p] if isinstance(p, str) else p, x, z, t)
    # projectiles in flight from towers towards the path
    shots = [((10, -14), (8, -18), "ates"), ((16, -16), (18, -19), "volkan"), ((22, -14), (22, -10), "buz"),
             ((4, -16), (6, -8), "elektrik"), ((28, -18), (30, -14), "tas"), ((32, -8), (28, -10), "kan")]
    for (sx, sz), (ex, ez), rid in shots:
        for k, f in enumerate((0.45, 0.7)):
            px, pz = sx + (ex - sx) * f, sz + (ez - sz) * f
            py = RUNE_Y - (RUNE_Y - 0.5) * f + 0.35 * math.sin(math.pi * f)
            items.append(vfx(glb, f"proj_{rid}", (px, py, pz), (0, heading((sx, 0, sz), (ex, 0, ez)), -20 * f), 1.0))
        items.append(vfx(glb, f"spark_{rid}", (ex + 0.2, 0.3, ez - 0.1)))
        items.append(vfx(glb, f"spark_{rid}", (ex - 0.25, 0.45, ez + 0.15)))
    items.append(vfx(glb, "proj_isik", (13.0, 1.0, -19.6), (0, 0, -8), 1.6))
    # summons and big effects
    items.append({"glb": str(glb / "summons" / "volcano.glb"), "pos": [12.4, 0, -17.6], "anchor": "bottom",
                  "emit_slots": GLOW, "emit_energy": 1.5})
    for k, (dx, dy, dz) in enumerate(((0.3, 1.5, -0.6), (-0.5, 1.1, -0.9), (0.6, 0.8, -1.3))):
        items.append(vfx(glb, "lava_blob", (12.4 + dx, dy, -17.6 + dz)))
    items.append({"glb": str(glb / "summons" / "golem.glb"), "pos": [8.0, 0, -12.6], "rot": [0, 30, 0], "anchor": "bottom",
                  "scale": 1.0, "emit_slots": GLOW, "emit_energy": 1.4})
    items.append({"glb": str(glb / "summons" / "hive.glb"), "pos": [33.6, 0, -11.6], "anchor": "bottom",
                  "emit_slots": GLOW, "emit_energy": 1.4})
    for k in range(5):
        a = 2 * math.pi * k / 5 + t
        items.append(vfx(glb, "bug", (32.0 + 1.1 * math.cos(a), 0.8 + 0.25 * k, -10.6 + 0.9 * math.sin(a)), (0, -math.degrees(a) - 90, 0), 1.0, "summons"))
    items.append(vfx(glb, "meteor_rock", (24.5, 3.2, -10.4), (0, 35, 0), 1.0))
    items.append({"type": "light", "pos": [24.5, 3.0, -10.4], "color": COLORS["meteor"]["glow"], "energy": 2.5, "range": 4.0})
    items.append({"type": "particles", "pos": [24.9, 3.6, -10.6], "color": COLORS["meteor"]["glow"], "amount": 40, "radius": 0.35,
                  "velocity": 0.6, "spread": 25, "gravity": [0.6, 0.5, -0.2], "lifetime": 1.2, "size": 0.07, "seed": 11})
    items.append({"type": "light", "pos": [12.4, 1.0, -17.6], "color": COLORS["volkan"]["glow"], "energy": 1.6, "range": 3.5})
    items.append({"type": "particles", "pos": [12.4, 0.85, -17.6], "color": COLORS["volkan"]["glow"], "amount": 30, "radius": 0.2,
                  "velocity": 1.2, "spread": 20, "gravity": [0, -1.5, 0], "lifetime": 1.4, "size": 0.07, "seed": 5})
    items.append({"type": "lightning", "from": [4.0, RUNE_Y, -16.0], "to": [6.2, 0.4, -8.6], "color": COLORS["elektrik"]["glow"],
                  "segments": 10, "jitter": 0.25, "seed": 4})
    items.append({"type": "lightning", "from": [6.2, 0.4, -8.6], "to": [8.0, 0.5, -11.4], "color": COLORS["elektrik"]["glow"],
                  "segments": 6, "jitter": 0.2, "seed": 9, "width": 0.05})
    items.append({"type": "particles", "pos": [6.2, 0.4, -8.6], "color": COLORS["elektrik"]["glow"], "amount": 20, "radius": 0.2,
                  "velocity": 0.8, "spread": 80, "gravity": [0, -0.5, 0], "lifetime": 0.8, "size": 0.05, "seed": 2})
    for k in range(4):
        items.append(vfx(glb, "spark_meteor", (24.0 + 0.4 * math.cos(k * 1.7), 0.3 + 0.1 * k, -10.0 + 0.4 * math.sin(k * 1.7))))
    return items


def run(version, t):
    glb = export(version)
    out = RUNES / "previews" / "game"
    out.mkdir(parents=True, exist_ok=True)
    rep = PROJECT / "docs" / "reports" / "godot"
    rep.mkdir(parents=True, exist_ok=True)
    p, y = CAM["pitch_deg"], CAM["yaw_deg"]

    def shot(name, res, vh, c):
        return {"name": name, "out": str(out / f"{name}.png"), "res": list(res), "pitch": p, "yaw": y, "view_height": vh, "center": list(c)}

    shots = [shot("map_45deg_overview", (1920, 1080), 22.0, (21.0, 0.6, -14.0)),
             shot("map_45deg_cluster", (1920, 1080), 12.0, (14.0, 0.8, -15.5)),
             shot("electric_lightning_chain", (1600, 1000), 7.0, (6.0, 1.0, -12.0)),
             shot("tower_ates_nested_close", (1200, 1200), 4.2, (10.0, 1.9, -14.0)),
             shot("tower_volkan_complex_close", (1200, 1200), 4.2, (16.0, 1.9, -16.0)),
             shot("tower_volkan_stress24_close", (1200, 1200), 4.6, (38.0, 1.9, -18.0)),
             shot("summons_volcano_golem", (1600, 1000), 6.5, (11.0, 0.6, -15.4)),
             shot("summons_hive_meteor", (1600, 1000), 7.5, (29.0, 1.0, -10.6))]
    plan_d = {"layout": str(LAYOUT), "items": plan(glb, t), "shots": shots, "log": str(rep / "game_scene.capture.log")}
    pp = rep / "game_scene.plan.json"
    pp.write_text(json.dumps(plan_d, indent=1))
    cmd = ["gamescope", "--backend", "headless", "-w", "640", "-h", "360", "--",
           "godot", "--path", str(PROJECT), "res://tools/production_preview/runes/scene.tscn", "--", "--plan", str(pp)]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=900)
    (rep / "game_scene.stdout.txt").write_text(r.stdout[-30000:] + "\n--- stderr ---\n" + r.stderr[-30000:])
    ok = all(Path(s["out"]).exists() for s in shots)
    print(("ok " if ok else "FAIL ") + f"{len(plan_d['items'])} items, {len(shots)} shots -> {out}")
    return ok


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--glb-version", required=True)
    ap.add_argument("--t", type=float, default=1.0)
    a = ap.parse_args()
    sys.exit(0 if run(a.glb_version, a.t) else 1)
