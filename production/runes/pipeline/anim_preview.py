#!/usr/bin/env python3
"""Animated GIF previews of rune grades with their moving parts (spec/rune_motion_v4.json).

  python3 production/runes/pipeline/anim_preview.py [rune ...]      # default: ates elektrik volkan

Frames are voxel composites rendered by iso_preview at the play camera (grammar
preview_camera). Crystal positions snap to whole voxels here; Godot moves them smoothly.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RUNES = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RUNES / "pipeline"))
import template_kit as K  # noqa: E402
from iso_preview import render  # noqa: E402

MOTION = json.loads((RUNES / "spec" / "rune_motion_v4.json").read_text())
CAM = json.loads((RUNES / "spec" / "rune_visual_grammar.json").read_text())["preview_camera"]
FRAMES = 20
W = 51


def crystal_offsets(grade, t):
    out = []
    for ring in MOTION["grades"].get(str(grade), []):
        tilt = math.radians(ring["tilt_deg"])
        for i in range(ring["count"]):
            a = math.radians(ring["phase_deg"]) + 2 * math.pi * (i / ring["count"] + ring["direction"] * t / ring["period_s"])
            x, y = ring["radius"] * math.cos(a), ring["radius"] * math.sin(a)
            z = ring["height"] + ring["bob_voxels"] * math.sin(2 * math.pi * t / MOTION["loop_s"] + i)
            out.append((x, y * math.cos(tilt) - z * math.sin(tilt), y * math.sin(tilt) + z * math.cos(tilt)))
    return out


def frame(shape, grade, t):
    w = np.zeros((W, W, W), np.uint8)
    o = (W - shape.shape[0]) // 2
    w[o:o + shape.shape[0], o:o + shape.shape[1], o:o + shape.shape[2]] = shape
    c = o + K.PAD + K.MID + 0.5
    cr = K.orbit_crystal()
    for dx, dy, dz in crystal_offsets(grade, t):
        lo = [int(round(c + d - 2)) for d in (dx, dy, dz)]
        sub = w[lo[0]:lo[0] + 4, lo[1]:lo[1] + 4, lo[2]:lo[2] + 4]
        sub[cr > 0] = cr[cr > 0]
    return w


def main():
    rids = sys.argv[1:] or ["ates", "elektrik", "volkan"]
    shapes = K.build()
    out = RUNES / "previews" / "anim"
    out.mkdir(parents=True, exist_ok=True)
    for rid in rids:
        frames = []
        for f in range(FRAMES):
            t = MOTION["loop_s"] * f / FRAMES
            tiles = []
            for g in range(1, 6):
                im = render(frame(shapes[g], g, t), K.palette(rid, g), 9, CAM["pitch_deg"], CAM["yaw_deg"])
                cx, cy, h = im.width // 2, im.height // 2, 300
                tiles.append(im.crop((cx - h, cy - h, cx + h, cy + h)))
            strip = Image.new("RGB", (sum(i.width for i in tiles), tiles[0].height), (40, 44, 50))
            x = 0
            for i in tiles:
                strip.paste(i, (x, 0))
                x += i.width
            frames.append(strip)
        path = out / f"ladder_{rid}_G1-G5.gif"
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=int(1000 * MOTION["loop_s"] / FRAMES), loop=0)
        frames[0].save(out / f"ladder_{rid}_G1-G5_frame0.png")
        print(path)


if __name__ == "__main__":
    main()
