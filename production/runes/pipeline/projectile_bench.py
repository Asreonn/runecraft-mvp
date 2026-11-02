#!/usr/bin/env python3
"""Projectile VFX bench: 10 towers fire Godot-native projectiles at dummies on a path.

  python3 production/runes/pipeline/projectile_bench.py [--frames 60]

Styles (spec/projectile_vfx_v1.json, regenerated here from the rune colours) drive
tools/production_preview/runes/projectile_bench.gd. Frames are captured with --fixed-fps 30 (deterministic) into
previews/projectiles/frames/ and assembled into GIFs + a still contact frame.
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RUNES = Path(__file__).resolve().parents[1]
PROJECT = RUNES.parents[1]
COLORS = json.loads((PROJECT / "data" / "rune_colors_v4.json").read_text())["runes"]
CAM = json.loads((RUNES / "spec" / "rune_visual_grammar.json").read_text())["preview_camera"]
TERRAIN = PROJECT / "production" / "exports" / "claude_terrain_v13"
GLB = PROJECT / "production" / "exports" / "claude_runes_v4"
TOWER = PROJECT / "production" / "approved_models" / "standartTower.glb"
RUNE_SCALE, RUNE_Y = 0.5, 2.05
GLOW = [7, 8, 9, 10, 11, 13, 14]
POST = "runecraft"


def hexmix(a, b, t):
    a = np.array([int(a[i:i + 2], 16) for i in (1, 3, 5)], float)
    b = np.array([int(b[i:i + 2], 16) for i in (1, 3, 5)], float)
    return "#" + "".join(f"{int(round(x)):02X}" for x in a + (b - a) * t)


def style(rid, **kw):
    c = COLORS[rid]
    hot = hexmix(c["glow"], "#FFFFFF", 0.45)
    s = {"kind": "orb", "core": hot, "mid": c["glow"], "size": 0.12, "speed": 8.0, "arc": 0.3,
         "trail_width": 0.09, "trail_len": 12, "trail_colors": [hot, c["glow"], c["core"]],
         "light": 0.35, "light_range": 0.9,
         "particles": {"amount": 30, "lifetime": 0.5, "size": 0.045, "velocity": 0.3, "gravity": [0, -1.0, 0],
                       "colors": [hot, c["glow"], c["core"]]},
         "impact": {"amount": 22, "lifetime": 0.55, "size": 0.055, "velocity": 1.6, "gravity": [0, -4.0, 0],
                    "colors": [hot, c["glow"], c["frame"]], "flash": 0.8, "flash_range": 1.2}}
    for k, v in kw.items():
        s[k] = {**s[k], **v} if isinstance(v, dict) and isinstance(s.get(k), dict) else v
    return s


def styles():
    c = COLORS
    violet, lilac = c["elektrik"]["core"], hexmix(c["elektrik"]["core"], "#FFFFFF", 0.75)
    smoke = ["#5A5254", "#3C3638", "#2A2627"]
    spark = lambda col, n=14, v=3.0: {"amount": n, "stretch": 4.0, "size": 0.022, "velocity": v, "gravity": [0, -5.0, 0],
                                     "lifetime": 0.35, "spread": 80, "hdr": 2.0, "colors": ["#FFFFFF", col, col]}
    return {
        # fireball: flame ribbon fading to smoke, embers + soft smoke puffs, scorch mark
        "ates": style("ates", size=0.14, speed=7.5, arc=0.35, trail_width=0.14, trail_len=16, halo=4.5,
                      trail_colors=[hexmix(c["ates"]["glow"], "#FFFFFF", 0.5), c["ates"]["core"], "#3A2A26"],
                      particles={"amount": 45, "lifetime": 0.7, "gravity": [0, 1.2, 0], "velocity": 0.25,
                                 "colors": ["#FFF2A0", c["ates"]["core"], "#2A2020"]},
                      puffs={"amount": 14, "lifetime": 0.8, "size": 0.22, "grow": 2.2, "alpha": 0.5, "colors": smoke},
                      impact={"amount": 30, "gravity": [0, 1.5, 0], "velocity": 1.2, "sparks": spark(c["ates"]["glow"]),
                              "smoke": {"amount": 8, "size": 0.35, "velocity": 0.6, "lifetime": 1.1, "alpha": 0.55, "colors": smoke},
                              "scorch": "#2A1A14", "ring_size": 1.1}),
        # ice shard: aligned crystal, crisp trail, frost flakes + cold mist; shatters into needles
        "buz": style("buz", kind="shard", size=0.09, speed=12.0, arc=0.1, trail_width=0.045, trail_len=14, halo=3.0,
                     particles={"amount": 24, "lifetime": 0.9, "gravity": [0, -0.4, 0], "velocity": 0.1, "size": 0.03},
                     puffs={"amount": 8, "lifetime": 0.6, "size": 0.18, "grow": 1.6, "alpha": 0.35, "gravity": [0, -0.2, 0],
                            "colors": ["#FFFFFF", c["buz"]["core"], c["buz"]["frame"]]},
                     impact={"amount": 26, "stretch": 3.0, "size": 0.03, "velocity": 2.2, "gravity": [0, -6.0, 0],
                             "spread": 70, "colors": ["#FFFFFF", c["buz"]["core"], c["buz"]["frame"]],
                             "smoke": {"amount": 6, "size": 0.4, "velocity": 0.3, "lifetime": 0.9, "alpha": 0.4,
                                       "colors": ["#FFFFFF", c["buz"]["core"], c["buz"]["core"]]}, "ring_size": 1.0}),
        # chain lightning (sekme): forks, 18 Hz reshape, afterimage, charge arcs; contact sparks
        "elektrik": style("elektrik", kind="chain", hops=3, hop_delay=0.05, bolt_life=0.3, jag=0.11, forks=2,
                          core=lilac, mid=violet, core_width=0.026, glow_width=0.15, charge_radius=0.2, muzzle=False,
                          trail_colors=["#FFFFFF", lilac, violet],
                          impact={"amount": 16, "size": 0.03, "velocity": 2.4, "gravity": [0, -3.0, 0], "lifetime": 0.35,
                                  "colors": ["#FFFFFF", lilac, violet], "flash": 1.0, "sparks": spark(lilac, 18, 3.5),
                                  "ring_size": 0.8, "flash_size": 0.8}),
        # poison glob: lobbed, wobbling, dripping, toxic haze; bubbling puddle
        "zehir": style("zehir", kind="lob", size=0.15, speed=5.5, arc=0.9, trail_width=0.07, trail_len=10,
                       particles={"amount": 26, "lifetime": 0.8, "gravity": [0, -3.0, 0], "velocity": 0.15, "size": 0.05},
                       puffs={"amount": 10, "lifetime": 0.7, "size": 0.2, "grow": 1.8, "alpha": 0.35,
                              "colors": [c["zehir"]["glow"], c["zehir"]["core"], c["zehir"]["frame"]]},
                       impact={"type": "puddle", "amount": 18, "velocity": 1.0, "spread": 60, "flash": 0.4, "ring": False,
                               "smoke": {"amount": 8, "size": 0.45, "velocity": 0.3, "lifetime": 1.4, "alpha": 0.4,
                                         "colors": [c["zehir"]["glow"], c["zehir"]["core"], c["zehir"]["frame"]]},
                               "bubbles": {"amount": 10, "lifetime": 0.9, "velocity": 0.35, "gravity": [0, 0.3, 0],
                                           "size": 0.04, "spread": 10}}),
        # water orb: soft trail, droplets + mist; splash ring
        "su": style("su", size=0.14, speed=7.0, arc=0.5, trail_width=0.1, trail_len=12,
                    particles={"amount": 30, "lifetime": 0.6, "gravity": [0, -4.0, 0], "velocity": 0.35},
                    puffs={"amount": 8, "lifetime": 0.5, "size": 0.18, "grow": 1.6, "alpha": 0.35,
                           "colors": ["#FFFFFF", c["su"]["glow"], c["su"]["core"]]},
                    impact={"amount": 34, "velocity": 2.2, "spread": 55, "gravity": [0, -7.0, 0], "flash": 0.3, "ring_size": 1.4,
                            "smoke": {"amount": 6, "size": 0.4, "velocity": 0.5, "lifetime": 0.7, "alpha": 0.4,
                                      "colors": ["#FFFFFF", c["su"]["glow"], c["su"]["core"]]}}),
        # rock: lit, spinning, dust puffs, debris + dust cloud
        "tas": style("tas", kind="rock", size=0.17, speed=6.5, arc=0.7, trail_width=0.08, trail_len=8, trail_core=False,
                     light=0.0, muzzle=False, trail_colors=[c["tas"]["core"], "#8A8078", "#6A6058"],
                     particles={"amount": 16, "lifetime": 0.7, "gravity": [0, 0.2, 0], "velocity": 0.15, "lit": True,
                                "colors": ["#A89C8C", "#8A8078", "#6A6058"]},
                     puffs={"amount": 8, "lifetime": 0.7, "size": 0.2, "grow": 2.0, "alpha": 0.4, "colors": ["#B8AC9C", "#9A8E80", "#7A7068"]},
                     impact={"amount": 20, "lit": True, "size": 0.07, "velocity": 2.0, "gravity": [0, -7.0, 0], "pop": False,
                             "colors": [c["tas"]["core"], c["tas"]["frame"], "#504840"], "flash": 0.0, "ring_size": 0.9,
                             "smoke": {"amount": 10, "size": 0.5, "velocity": 0.6, "lifetime": 1.0, "alpha": 0.5,
                                       "colors": ["#C8BCAC", "#9A8E80", "#7A7068"]}}),
        # light lance: instant piercing beam
        "isik": style("isik", kind="beam", jag=0.0, forks=0, bolt_life=0.25, pierce_len=1.2,
                      core="#FFFFFF", mid=c["isik"]["core"], core_width=0.05, glow_width=0.2,
                      impact={"amount": 16, "velocity": 1.2, "size": 0.04, "flash": 0.7, "sparks": spark(c["isik"]["core"], 12, 2.5)}),
        # blood bolt: dark red trail, drops, splatter
        "kan": style("kan", size=0.12, speed=8.5, arc=0.25, trail_width=0.08, trail_len=12,
                     trail_colors=["#FFB0B0", c["kan"]["core"], "#300810"],
                     particles={"amount": 26, "lifetime": 0.6, "gravity": [0, -3.5, 0], "velocity": 0.1},
                     impact={"amount": 30, "spread": 60, "velocity": 1.8, "gravity": [0, -8.0, 0], "flash": 0.4,
                             "scorch": "#4A0A14", "scorch_size": 0.5, "ring_size": 0.8}),
        # meteor: from the sky, thick trail + smoke column, big impact with scorch and dust
        "meteor": style("meteor", size=0.26, speed=7.0, arc=0.0, trail_width=0.2, trail_len=16, light=0.8, light_range=1.8, halo=4.0,
                        trail_colors=["#FFE0F6", c["meteor"]["glow"], "#2C2838"],
                        particles={"amount": 60, "lifetime": 0.8, "gravity": [0, 1.0, 0], "velocity": 0.4, "size": 0.07},
                        puffs={"amount": 24, "lifetime": 1.0, "size": 0.35, "grow": 2.4, "alpha": 0.5, "colors": ["#6A5A70", "#3C3448", "#24202C"]},
                        impact={"amount": 55, "velocity": 3.0, "size": 0.08, "flash": 2.0, "flash_range": 2.6, "flash_size": 2.0,
                                "sparks": spark(c["meteor"]["glow"], 24, 4.5), "ring_size": 2.6, "scorch": "#201820", "scorch_size": 1.4,
                                "smoke": {"amount": 14, "size": 0.7, "velocity": 0.9, "lifetime": 1.4, "alpha": 0.55,
                                          "colors": ["#7A6A80", "#4A4058", "#2A2430"]}}),
        # lava blob: high lob, molten drips, heat haze; lava puddle + scorch
        "volkan": style("volkan", kind="lob", size=0.17, speed=5.0, arc=1.4, trail_width=0.1, trail_len=12,
                        trail_colors=["#FFE0A0", c["volkan"]["glow"], "#2C2628"],
                        particles={"amount": 30, "lifetime": 0.7, "gravity": [0, -2.5, 0], "velocity": 0.2},
                        puffs={"amount": 10, "lifetime": 0.8, "size": 0.22, "grow": 2.0, "alpha": 0.45, "colors": smoke},
                        impact={"type": "puddle", "amount": 20, "velocity": 1.4, "flash": 0.9, "scorch": "#1E1414",
                                "sparks": spark(c["volkan"]["glow"], 12, 2.5), "ring_size": 1.0,
                                "bubbles": {"amount": 8, "lifetime": 0.7, "velocity": 0.6, "gravity": [0, -0.5, 0], "size": 0.04}}),
    }


GRADES = {"elektrik": 5, "isik": 3}


def build_plan(frames, out_dir):
    order = ["ates", "buz", "elektrik", "zehir", "su", "tas", "isik", "kan", "meteor", "volkan"]
    tiles, statics, targets, emitters = [], [], [], []
    for gx in range(-4, 14):
        for gz in range(-6, 4):
            name = "path_straight" if gz == -2 else ("grass_b" if (gx + gz) % 2 else "grass")
            tiles.append({"glb": str(TERRAIN / f"{name}.glb"), "x": gx * 2.0, "z": gz * 2.0, "rot": 90 if gz == -2 else 0})
    for i, rid in enumerate(order):
        x = i * 2.0
        tgt = [x + 0.4, 0.0, -4.0]
        tg = [tgt]
        if rid == "elektrik":     # a little crowd to bounce between
            tg += [[x + 1.3, 0.0, -4.7], [x - 0.5, 0.0, -4.9], [x + 2.1, 0.0, -3.5]]
        if rid == "isik":         # second target behind the first, on the beam line
            tg += [[x + 0.6, 0.0, -5.2]]
        targets += tg
        if rid == "meteor":
            emitters.append({"style": rid, "from": [x - 1.6, 7.0, -5.6], "to": tgt, "period": 1.6, "offset": 0.2})
            continue
        g = GRADES.get(rid, 3)
        statics.append({"glb": str(TOWER), "pos": [x, 0, 0], "anchor": "bottom"})
        statics.append({"glb": str(GLB / "runes" / f"{rid}_g{g}.glb"), "pos": [x, RUNE_Y, 0], "anchor": "center",
                        "scale": RUNE_SCALE, "emit_slots": GLOW, "emit_energy": 1.2})
        emitters.append({"style": rid, "from": [x, RUNE_Y, 0], "to": tgt, "targets": tg, "period": 0.9 + 0.1 * (i % 3),
                         "offset": 0.13 * i, "charge": rid == "elektrik"})
    cam = lambda name, c, vh, res: {"name": name, "pitch": CAM["pitch_deg"], "yaw": CAM["yaw_deg"], "center": c,
                                    "view_height": vh, "res": res}
    return {"tiles": tiles, "statics": statics, "targets": targets, "emitters": emitters, "styles": styles(),
            "cameras": [cam("overview", [9.0, 0.9, -2.0], 9.5, [1280, 720]),
                        cam("close_fire_ice_electric", [2.4, 1.0, -2.2], 4.6, [960, 720]),
                        cam("close_poison_water_rock_light", [9.0, 1.0, -2.2], 5.2, [960, 720]),
                        cam("close_blood_meteor_lava", [16.0, 1.6, -2.6], 5.6, [960, 720])],
            "glow": {"threshold": 1.25, "intensity": 0.5},
            "post": POST, "post_shader": str(RUNES / "post_fx" / "runecraft_post.gdshader"),
            "save_env": str(RUNES / "post_fx" / "runecraft_environment.tres"),
            "fps": 30, "warmup_s": 1.6, "frames": frames, "out_dir": str(out_dir),
            "log": str(PROJECT / "docs" / "reports" / "godot" / "projectile_bench.log")}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--frames", type=int, default=60)
    ap.add_argument("--post", default="runecraft", choices=["runecraft", "none"])
    a = ap.parse_args()
    global POST
    POST = a.post
    out = RUNES / "previews" / "projectiles"
    frames_dir = out / "frames"
    if frames_dir.exists():
        shutil.rmtree(frames_dir)          # regenerated capture frames (own staging tree)
    frames_dir.mkdir(parents=True)
    plan = build_plan(a.frames, frames_dir)
    (RUNES / "spec" / "projectile_vfx_v1.json").write_text(json.dumps(plan["styles"], indent=1, ensure_ascii=False) + "\n")
    rep = PROJECT / "docs" / "reports" / "godot"
    rep.mkdir(parents=True, exist_ok=True)
    pp = rep / "projectile_bench.plan.json"
    pp.write_text(json.dumps(plan, indent=1))
    cmd = ["gamescope", "--backend", "headless", "-w", "640", "-h", "360", "--",
           "godot", "--path", str(PROJECT), "--fixed-fps", "30", "res://tools/production_preview/runes/projectile_bench.tscn", "--", "--plan", str(pp)]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=900)
    keep = lambda txt: "\n".join(l for l in txt.splitlines() if "leak" not in l and "Utilities" not in l and "PagedAllocator" not in l)
    (rep / "projectile_bench.stdout.txt").write_text(keep(r.stdout)[-30000:] + "\n--- stderr ---\n" + keep(r.stderr)[-30000:])
    env_src = PROJECT / "tools" / "production_preview" / "runes" / "runecraft_environment.tres"
    if env_src.exists():
        shutil.copyfile(env_src, RUNES / "post_fx" / "runecraft_environment.tres")
    names = [c["name"] for c in plan["cameras"]]
    for name in names:
        frames = sorted(frames_dir.glob(f"{name}_*.png"))
        if len(frames) != a.frames:
            print(f"FAIL: {name} {len(frames)} frames (see {rep / 'projectile_bench.stdout.txt'})")
            return 1
        ims = [Image.open(f).convert("RGB") for f in frames]
        ims[0].save(out / f"{name}.gif", save_all=True, append_images=ims[1:], duration=33, loop=0)
        for k in (10, 25, 40):
            ims[min(k, len(ims) - 1)].save(out / f"{name}_still_{k:02d}.png")
    print(f"ok {len(names)} cameras x {a.frames} frames -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
