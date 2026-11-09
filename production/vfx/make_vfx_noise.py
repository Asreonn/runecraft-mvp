#!/usr/bin/env python3
"""Deterministic, seamlessly tiling VFX noise atlas for the RuneCraft VFX shaders.

  python3 production/vfx/make_vfx_noise.py      (from the project root)

Writes assets/vfx/vfx_noise.png (256x256 RGBA8, every channel tiles on both axes) and
production/vfx/receipts/vfx_noise.json (seed, parameters, sha256). numpy + Pillow only.
Channels (the shaders read them by name in shaders/vfx/vfx_common.gdshaderinc):
  R  fbm        soft billowy noise (smoke, poison clouds, dissolve/erosion masks)
  G  cells      inverted Worley F1 (ice facets, bubbles, lava crust cells)
  B  streaks    anisotropic fbm stretched 1:4 (flame tongues, water streaks, energy flow)
  A  grain      high-frequency fbm (sparkle / fine breakup)
"""
import hashlib, json, os
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SIZE = 256
SEED = 20261108


def periodic_value_noise(rng, size, fx, fy):
    """Bicubic-smoothed lattice noise with fx x fy cells; periodic over the image."""
    lat = rng.random((fy, fx))
    ys = np.arange(size) / size * fy
    xs = np.arange(size) / size * fx
    y0 = np.floor(ys).astype(int); x0 = np.floor(xs).astype(int)
    ty = ys - y0; tx = xs - x0
    ty = ty * ty * (3 - 2 * ty); tx = tx * tx * (3 - 2 * tx)
    y1 = (y0 + 1) % fy; x1 = (x0 + 1) % fx
    a = lat[np.ix_(y0, x0)]; b = lat[np.ix_(y0, x1)]
    c = lat[np.ix_(y1, x0)]; d = lat[np.ix_(y1, x1)]
    top = a + (b - a) * tx[None, :]
    bot = c + (d - c) * tx[None, :]
    return top + (bot - top) * ty[:, None]


def fbm(rng, size, fx, fy, octaves=5, gain=0.5):
    out = np.zeros((size, size)); amp = 1.0; norm = 0.0
    for o in range(octaves):
        out += amp * periodic_value_noise(rng, size, fx * 2 ** o, fy * 2 ** o)
        norm += amp; amp *= gain
    out /= norm
    return (out - out.min()) / (out.max() - out.min())


def worley(rng, size, cells):
    pts = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells)), -1) + rng.random((cells, cells, 2))) / cells
    pts = pts.reshape(-1, 2)
    g = (np.stack(np.meshgrid(np.arange(size), np.arange(size)), -1) + 0.5) / size
    best = np.full((size, size), 9.0)
    for p in pts:
        d = np.abs(g - p); d = np.minimum(d, 1.0 - d)            # torus distance: tiles seamlessly
        best = np.minimum(best, np.sqrt((d ** 2).sum(-1)))
    best = best / best.max()
    return 1.0 - best


def main():
    rng = np.random.default_rng(SEED)
    r = fbm(rng, SIZE, 4, 4, 5)
    g = worley(rng, SIZE, 8)
    b = fbm(rng, SIZE, 2, 8, 4)
    a = fbm(rng, SIZE, 16, 16, 3)
    img = (np.stack([r, g, b, a], -1) * 255.0 + 0.5).clip(0, 255).astype(np.uint8)
    out = os.path.join(ROOT, "assets", "vfx", "vfx_noise.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    Image.fromarray(img, "RGBA").save(out, optimize=True)
    digest = hashlib.sha256(open(out, "rb").read()).hexdigest()
    rec_dir = os.path.join(ROOT, "production", "vfx", "receipts")
    os.makedirs(rec_dir, exist_ok=True)
    with open(os.path.join(rec_dir, "vfx_noise.json"), "w") as f:
        json.dump({"output": "assets/vfx/vfx_noise.png", "size": SIZE, "seed": SEED, "generator": "production/vfx/make_vfx_noise.py",
                   "channels": {"r": "fbm 4x4 5 oct", "g": "worley 8x8 inverted", "b": "fbm 2x8 4 oct", "a": "fbm 16x16 3 oct"},
                   "sha256": digest}, f, indent=2)
    print(out, digest)


if __name__ == "__main__":
    main()
