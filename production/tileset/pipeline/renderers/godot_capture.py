#!/usr/bin/env python3
"""Batch Godot 4.7 captures of assembled terrain (real engine, orthographic).

  python production/tileset/pipeline/renderers/godot_capture.py [preset ...]

Runs the root-project tool scene in tools/production_preview/tileset/ inside a headless gamescope session
(nothing appears on the user's desktop); frames come from an offscreen SubViewport.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASM = ROOT / "generated" / "assemblies"
PREV = ROOT / "previews"
RUNNER = ROOT.parents[1]

# yaw 45 matches the shared world_stage camera rig; pitch = degrees below horizontal
PLANS = {
    "grass_3x3": [("assemblies/grass_3x3_65deg", (1600, 1000), 65, 45, 300, (1, 1))],
    "path_3x3": [("assemblies/path_3x3_65deg", (1600, 1000), 65, 45, 300, (1, 1)),
                 ("assemblies/path_3x3_top90", (1200, 1200), 89.9, 0, 360, (1, 1))],
    "river_3x3": [("assemblies/river_3x3_65deg", (1600, 1000), 65, 45, 300, (1, 1)),
                  ("assemblies/river_3x3_top90", (1200, 1200), 89.9, 0, 360, (1, 1))],
    "bridge_3x3": [("assemblies/bridge_3x3_65deg", (1600, 1000), 65, 45, 300, (1, 1)),
                   ("assemblies/bridge_3x3_45deg_close", (1600, 1000), 45, 45, 520, (1, 1)),
                   ("assemblies/bridge_3x3_side", (1600, 700), 8, 90, 360, (1, 1)),
                   ("assemblies/bridge_3x3_top90", (1200, 1200), 89.9, 0, 360, (1, 1))],
    "sample_8x8": [("assemblies/sample_8x8_65deg", (1920, 1080), 65, 45, 110, (3.5, 3.5)),
                   ("assemblies/sample_8x8_50deg", (1920, 1080), 50, 45, 110, (3.5, 3.5))],
    "gameplay_24x16": [
        (f"gameplay/gameplay_{p}deg_{z}_1920x1080", (1920, 1080), p, 45, px, (11.5, 7.5))
        for p in (45, 55, 65, 80) for z, px in (("far", 48), ("medium", 80), ("close", 120))
    ] + [("gameplay/gameplay_full_65deg_1536x864", (1536, 864), 65, 45, 64, (11.5, 7.5)),
         ("gameplay/gameplay_full_80deg_1536x864", (1536, 864), 80, 45, 64, (11.5, 7.5)),
         ("gameplay/gameplay_80deg_yaw0_medium_1920x1080", (1920, 1080), 80, 0, 80, (11.5, 7.5))],
}


LIGHT_COMPARE = {"bridge_3x3", "gameplay_24x16"}


def run(preset):
    shots = []
    plan = list(PLANS[preset])
    if preset in LIGHT_COMPARE:   # same framing under the shared stage lighting, for comparison
        plan += [("comparisons/" + Path(n).name + "_SHARED_STAGE_LIGHT_comparison", r, p, y, px, c)
                 for n, r, p, y, px, c in plan[:1]]
    for name, res, pitch, yaw, px, center in plan:
        out = PREV / f"{name}.png"
        out.parent.mkdir(parents=True, exist_ok=True)
        shots.append({"name": Path(name).name, "out": str(out), "res": list(res), "pitch": pitch,
                      "yaw": yaw, "px_per_tile": px, "center": list(center),
                      "lighting": "stage" if "SHARED_STAGE_LIGHT" in name else "balanced"})
    sp = ROOT.parents[1] / "docs" / "reports" / "tileset" / "godot" / f"{preset}.shots.json"
    sp.parent.mkdir(parents=True, exist_ok=True)
    sp.write_text(json.dumps(shots, indent=1))
    log = ROOT.parents[1] / "docs" / "reports" / "tileset" / "godot" / f"{preset}.capture.log"
    cmd = ["gamescope", "--backend", "headless", "-w", "640", "-h", "360", "--",
           "godot", "--path", str(RUNNER), "res://tools/production_preview/tileset/preview.tscn", "--",
           "--layout", str(ASM / f"{preset}.godot.json"), "--shots", str(sp), "--log", str(log)]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
    (ROOT.parents[1] / "docs" / "reports" / "tileset" / "godot" / f"{preset}.stdout.txt").write_text(p.stdout[-20000:] + "\n--- stderr ---\n" + p.stderr[-20000:])
    ok = log.exists() and all(Path(s["out"]).exists() for s in shots)
    print(f"{'ok ' if ok else 'FAIL'} {preset}: {len(shots)} shots" + ("" if ok else f" (see reports/godot/{preset}.stdout.txt)"))
    return ok


if __name__ == "__main__":
    names = sys.argv[1:] or list(PLANS)
    sys.exit(0 if all(run(n) for n in names) else 1)
