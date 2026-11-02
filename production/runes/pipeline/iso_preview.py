#!/usr/bin/env python3
"""Fast orthographic contact sheets of rune kit VOX parts (design iteration aid, not the gameplay check).

  python3 production/runes/pipeline/iso_preview.py [--pitch P] [--yaw Y] [--grey]   (default: grammar preview_camera)

Paints exposed voxel faces back-to-front with simple Lambert shading. The real gameplay
verification is the Godot capture (production/runes/pipeline/capture.py).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RUNES = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RUNES.parent / "tileset" / "pipeline"))
from voxcore.vox_io import read_vox  # noqa: E402

FACES = [((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
         ((-1, 0, 0), [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)]),
         ((0, 1, 0), [(0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)]),
         ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
         ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
         ((0, 0, -1), [(0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)])]
LIGHT = np.array([-0.45, -0.35, 0.82])
LIGHT /= np.linalg.norm(LIGHT)


def render(vol, palette, px=10, pitch=65, yaw=45, grey=False, glow_slot=4):
    occ = vol > 0
    p, y = np.radians(pitch), np.radians(yaw)
    # camera looks from direction (sin(yaw)cos(p), -cos(yaw)cos(p), sin(p)) in VOX space (south-east, above)
    view = np.array([np.sin(y) * np.cos(p), -np.cos(y) * np.cos(p), np.sin(p)])
    right = np.array([np.cos(y), np.sin(y), 0.0])
    up = np.cross(view, right)
    up /= np.linalg.norm(up)
    sx, sy, sz = vol.shape
    c = np.array([sx / 2, sy / 2, sz / 2])
    polys = []
    for (n, quad) in FACES:
        nv = np.array(n, float)
        if nv @ view <= 0:
            continue
        shifted = np.zeros_like(occ)
        dx, dy, dz = n
        src = occ[max(dx, 0):sx + min(dx, 0), max(dy, 0):sy + min(dy, 0), max(dz, 0):sz + min(dz, 0)]
        shifted[max(-dx, 0):sx + min(-dx, 0), max(-dy, 0):sy + min(-dy, 0), max(-dz, 0):sz + min(-dz, 0)] = src
        exposed = occ & ~shifted
        lam = 0.55 + 0.45 * max(0.0, float(nv @ LIGHT))
        for (x, yv, z) in np.argwhere(exposed):
            col = palette[vol[x, yv, z] - 1][:3]
            k = 1.0 if vol[x, yv, z] == glow_slot else lam
            rgb = np.array(col, float) * k
            if grey:
                rgb[:] = rgb @ np.array([0.299, 0.587, 0.114])
            pts = []
            for q in quad:
                w = np.array([x + q[0], yv + q[1], z + q[2]], float) - c
                pts.append((w @ right, -(w @ up)))
            centre = np.array([x + 0.5, yv + 0.5, z + 0.5]) - c + nv * 0.5
            polys.append((centre @ view, pts, tuple(int(min(255, v)) for v in rgb)))
    polys.sort(key=lambda t: t[0])
    span = np.linalg.norm(vol.shape) * 0.55
    size = int(2 * span * px) + 8
    im = Image.new("RGB", (size, size), (40, 44, 50))
    d = ImageDraw.Draw(im)
    for _, pts, rgb in polys:
        d.polygon([(size / 2 + a * px, size / 2 + b * px) for a, b in pts], fill=rgb)
    return im


def sheet(entries, cols, label_h=18):
    w = max(im.width for _, im in entries)
    h = max(im.height for _, im in entries)
    rows = (len(entries) + cols - 1) // cols
    out = Image.new("RGB", (cols * w, rows * (h + label_h)), (28, 30, 34))
    d = ImageDraw.Draw(out)
    try:
        font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans.ttf", 13)
    except OSError:
        font = ImageFont.load_default()
    for i, (name, im) in enumerate(entries):
        x, y = (i % cols) * w, (i // cols) * (h + label_h)
        out.paste(im, (x + (w - im.width) // 2, y + (h - im.height) // 2))
        d.text((x + 6, y + h + 2), name, fill=(220, 220, 220), font=font)
    return out


def main():
    ap = argparse.ArgumentParser()
    cam = json.loads((RUNES / "spec" / "rune_visual_grammar.json").read_text())["preview_camera"]
    ap.add_argument("--pitch", type=float, default=cam["pitch_deg"])   # low play camera (grammar)
    ap.add_argument("--yaw", type=float, default=cam["yaw_deg"])
    ap.add_argument("--grey", action="store_true")
    a = ap.parse_args()
    gen = RUNES / "generated"
    out = RUNES / "previews" / "kit"
    out.mkdir(parents=True, exist_ok=True)
    tag = f"p{int(a.pitch)}_y{int(a.yaw)}" + ("_grey" if a.grey else "")
    order = ["ates", "buz", "elektrik", "zehir", "su", "tas", "isik", "kan", "meteor", "volkan", "golem", "kovan"]
    groups = {
        "v4_ladder_ates": ([gen / "runes" / f"ates_g{g}.vox" for g in range(1, 6)], 5, 9),
        "v4_ladder_volkan": ([gen / "runes" / f"volkan_g{g}.vox" for g in range(1, 6)], 5, 9),
        "v4_ladder_buz": ([gen / "runes" / f"buz_g{g}.vox" for g in range(1, 6)], 5, 9),
        "v4_all_G4": ([gen / "runes" / f"{r}_g4.vox" for r in order], 6, 7),
        "v4_all_G5": ([gen / "runes" / f"{r}_g5.vox" for r in order], 6, 7),
    }
    for name, (files, cols, px) in groups.items():
        entries = []
        for f in files:
            d = read_vox(f)
            entries.append((f.stem, render(d["models"][0], d["palette"], px, a.pitch, a.yaw, a.grey)))
        path = out / f"{name}_{tag}.png"
        sheet(entries, cols).save(path)
        print(path)


if __name__ == "__main__":
    main()
