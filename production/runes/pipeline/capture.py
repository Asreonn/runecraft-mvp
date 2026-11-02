#!/usr/bin/env python3
"""Godot 4.7 captures of composed runes (real engine, orthographic, headless gamescope).

  python3 production/runes/pipeline/capture.py --glb-version v2 [plan ...]
  plans: kit grades grafts gameplay   (default: all)

GLB parts are exported (once per version, never overwritten) to
production/exports/claude_runes_<version>/ with production/tools/export/vox_to_glb.py.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageOps

RUNES = Path(__file__).resolve().parents[1]
PROJECT = RUNES.parents[1]
RUNNER = PROJECT
PREV = RUNES / "previews"
REP = PROJECT / "docs" / "reports" / "godot"
GRAMMAR = RUNES / "spec" / "rune_visual_grammar.json"
RECIPES = json.loads((RUNES / "recipes" / "test_recipes.json").read_text())
TOWER = PROJECT / "production" / "approved_models" / "standartTower.glb"
LAYOUT = RUNES.parent / "tileset" / "generated" / "assemblies" / "gameplay_24x16.godot.json"
ORDER = ["ates", "buz", "elektrik", "zehir", "su", "tas", "isik", "kan", "meteor", "volkan", "golem", "kovan"]
NAMES = {k: v["name"] for k, v in json.loads(GRAMMAR.read_text())["runes"].items()}


def export_parts(version):
    out = PROJECT / "production" / "exports" / f"claude_runes_{version}"
    if out.exists():
        return out
    for vox in sorted((RUNES / "generated").glob("*/*.vox")):
        dst = out / vox.parent.name / (vox.stem + ".glb")
        subprocess.run([sys.executable, str(PROJECT / "production/tools/export/vox_to_glb.py"), str(vox), str(dst), "--kind", "prop"],
                       check=True, capture_output=True)
    print(f"exported parts -> {out}")
    return out


def shot(name, res, pitch, yaw, view_h, center, t=1.0):
    out = PREV / f"{name}.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    return {"name": Path(name).name, "out": str(out), "res": list(res), "pitch": pitch, "yaw": yaw,
            "view_height": view_h, "center": list(center), "t": t}


def plan_kit():
    items = []
    for i, rid in enumerate(ORDER):
        x, z = (i % 6) * 1.1, (i // 6) * 1.5
        items.append({"recipe": {"rune": rid, "grade": 1}, "x": x, "z": z, "y": 0.6, "label": NAMES[rid], "label_y": 0.05})
    c = (2.75, 0.45, 0.75)
    shots = [shot("kit/cores_G1_65deg_close", (1800, 900), 65, 45, 3.6, c),
             shot("kit/cores_G1_20deg_side", (1800, 700), 20, 45, 2.9, c)]
    return {"items": items, "shots": shots, "label_pixel_size": 0.0032}, ["kit/cores_G1_65deg_close"]


def plan_grades():
    items = []
    for row, rid in enumerate(["ates", "buz", "volkan", "golem"]):
        for g in range(1, 6):
            items.append({"recipe": {"rune": rid, "grade": g}, "x": (g - 1) * 2.0, "z": row * 2.0, "tower": True,
                          "label": f"{NAMES[rid]} G{g}", "label_y": 0.0, "label_dz": 1.05})
    shots = [shot("grades/grade_ladder_65deg_close", (1800, 1300), 65, 45, 9.5, (4.0, 1.4, 3.0)),
             shot("grades/grade_ladder_65deg_gameplay_80px", (1920, 1080), 65, 45, 27.0, (4.0, 1.4, 3.0))]
    return {"items": items, "shots": shots, "label_pixel_size": 0.006}, []


def plan_grafts():
    names = ["low_graft", "high_graft", "multi_feature_siblings", "nested_fire_burn", "volcano_complex",
             "volcano_deep_chain", "stress_24", "ice_shards_bounce", "water_blood", "blood_water", "meteor_poison",
             "golem_fire", "hive_blood", "light_poison", "locked_feature_rejected"]
    items = []
    for i, n in enumerate(names):
        x, z = (i % 5) * 2.6, (i // 5) * 2.6
        items.append({"recipe": RECIPES[n], "x": x, "z": z, "tower": True, "label": n, "label_y": 0.0, "label_dz": 1.25})
    # inspect-mode copies of the headline cases (no tower, wide orbits)
    for i, n in enumerate(["nested_fire_burn", "volcano_complex", "volcano_deep_chain", "stress_24"]):
        items.append({"recipe": RECIPES[n], "mode": "inspect", "x": 20.0 + i * 3.2, "z": 0.0, "y": 1.2,
                      "label": n + " (inspect)", "label_y": 0.05, "label_dz": 1.4})
    shots = [shot("grafts/tower_view_65deg_close", (1920, 1300), 65, 45, 9.6, (5.2, 1.6, 2.6)),
             shot("grafts/tower_view_65deg_gameplay_80px", (1920, 1080), 65, 45, 27.0, (5.2, 1.6, 2.6)),
             shot("grafts/inspect_view_45deg", (1920, 700), 45, 45, 4.4, (24.8, 1.2, 0.0))]
    for t in (0.0, 1.7, 3.4):
        shots.append(shot(f"grafts/stress_24_tower_t{t:.1f}", (900, 900), 65, 45, 3.4, (10.4, 2.0, 2.6), t))
    for t in (0.0, 1.7):
        shots.append(shot(f"grafts/nested_fire_burn_tower_t{t:.1f}", (900, 900), 65, 45, 3.0, (7.8, 2.0, 0.0), t))
        shots.append(shot(f"grafts/volcano_complex_tower_t{t:.1f}", (900, 900), 65, 45, 3.0, (10.4, 2.0, 0.0), t))
    return {"items": items, "shots": shots, "label_pixel_size": 0.0055}, []


def plan_gameplay():
    layout = json.loads(LAYOUT.read_text())
    picks = ["stress_24", "nested_fire_burn", "golem_fire", "volcano_complex", "water_blood", "hive_blood", "low_graft"]
    items = []
    for i, tw in enumerate(layout["towers"]):
        items.append({"recipe": RECIPES[picks[i % len(picks)]], "x": tw["x"], "z": tw["z"], "tower": True})
    # tile (11.5, 7.5) centre in this layout's grid = world (23, 0, -15)
    c = (23.0, 0.0, -15.0)
    shots = [shot("gameplay/runes_on_map_65deg_medium_80px", (1920, 1080), 65, 45, 27.0, c),
             shot("gameplay/runes_on_map_65deg_far_48px", (1920, 1080), 65, 45, 45.0, c),
             shot("gameplay/runes_on_map_65deg_close_120px", (1920, 1080), 65, 45, 18.0, c)]
    return {"items": items, "shots": shots, "layout": str(LAYOUT), "background": "sky"}, []


PLANS = {"kit": plan_kit, "grades": plan_grades, "grafts": plan_grafts, "gameplay": plan_gameplay}


def run(name, parts):
    plan, grey = PLANS[name]()
    plan.update({"grammar": str(GRAMMAR), "parts_dir": str(parts), "tower_glb": str(TOWER),
                 "log": str(REP / f"{name}.capture.log")})
    REP.mkdir(parents=True, exist_ok=True)
    pp = REP / f"{name}.plan.json"
    pp.write_text(json.dumps(plan, indent=1, ensure_ascii=False))
    cmd = ["gamescope", "--backend", "headless", "-w", "640", "-h", "360", "--",
           "godot", "--path", str(RUNNER), "--", "--plan", str(pp)]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=900)
    (REP / f"{name}.stdout.txt").write_text(p.stdout[-30000:] + "\n--- stderr ---\n" + p.stderr[-30000:])
    ok = Path(plan["log"]).exists() and all(Path(s["out"]).exists() for s in plan["shots"])
    for g in grey:   # brief test 1: identities with colour removed
        src = PREV / f"{g}.png"
        if src.exists():
            ImageOps.grayscale(Image.open(src)).save(PREV / f"{g}_GREYSCALE.png")
    print(f"{'ok ' if ok else 'FAIL'} {name}: {len(plan['shots'])} shots" + ("" if ok else f" (see {REP / (name + '.stdout.txt')})"))
    return ok


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--glb-version", required=True)
    ap.add_argument("plans", nargs="*")
    a = ap.parse_args()
    parts = export_parts(a.glb_version)
    sys.exit(0 if all(run(n, parts) for n in (a.plans or list(PLANS))) else 1)
