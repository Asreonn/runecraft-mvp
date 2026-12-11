#!/usr/bin/env python3
"""Assemble the pack-opening frames of tools/pack_gif.gd into GIFs (15 fps, cropped to the pack panel, palette
optimised). python3 tools/pack_gif.py [DIR]"""
import sys
from pathlib import Path
from PIL import Image

root = Path(sys.argv[1] if len(sys.argv) > 1 else "tests/artifacts/pack_gif")
for sub in sorted(p for p in root.iterdir() if p.is_dir()):
    frames = sorted(sub.glob("f*.png"))[::3]
    if not frames:
        continue
    ims = [Image.open(f).convert("RGB").crop((560, 250, 1360, 830)).resize((520, 377), Image.LANCZOS) for f in frames]
    pal = [im.quantize(colors=192, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG) for im in ims]
    out = root / f"pack_{sub.name}.gif"
    pal[0].save(out, save_all=True, append_images=pal[1:], duration=100, loop=0, optimize=True, disposal=1)
    print(out, len(pal), "frames", round(out.stat().st_size / 1e6, 2), "MB")
