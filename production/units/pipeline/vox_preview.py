#!/usr/bin/env python3
"""Tiny CPU preview of voxel grids (painter's algorithm, 3/4 view from +X+Y, 45°): enough to judge silhouette and
palette without Godot.  python3 vox_preview.py OUT.png a.vox [b.vox ...] (or used as a module: render(grid, pal))."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'work/models_cleanup'))


def render(grid, pal, s=6):
    X, Y, Z = grid.shape
    W = (X + Y) * s + 4 * s
    H = (X + Y) * s // 2 + Z * s + 4 * s
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = np.argwhere(grid > 0)
    order = sorted(pts.tolist(), key=lambda p: (p[0] + p[1], p[2]))
    # viewer above +X+Y (3 Dec fix: the old version put far voxels lower on screen and drew them last — a view from
    # below/behind): larger x+y = nearer = lower on screen and drawn later
    ox, oy = Y * s + 2 * s, Z * s + 3 * s
    for x, y, z in order:
        c = pal[grid[x, y, z]][:3]
        cx = ox + (x - y) * s
        cy = oy + (x + y) * s // 2 - z * s
        d.polygon([(cx, cy - s), (cx + s, cy - 1.5 * s), (cx, cy - 2 * s), (cx - s, cy - 1.5 * s)], fill=tuple(int(v) for v in c))
        d.polygon([(cx - s, cy - 1.5 * s), (cx, cy - s), (cx, cy), (cx - s, cy - 0.5 * s)], fill=tuple(int(v * 0.78) for v in c))   # +Y face
        d.polygon([(cx + s, cy - 1.5 * s), (cx, cy - s), (cx, cy), (cx + s, cy - 0.5 * s)], fill=tuple(int(v * 0.62) for v in c))   # +X face
    return img


if __name__ == '__main__':
    import vox_opt as VO
    ims = []
    for f in sys.argv[2:]:
        g, pal, _ = VO.load_vox_grid(Path(f), kind='prop', rot_y_deg=0)
        ims.append(render(g, pal))
    W = sum(i.width for i in ims) + 10 * len(ims)
    H = max(i.height for i in ims)
    out = Image.new('RGBA', (W, H), (110, 160, 90, 255))
    x = 0
    for i in ims:
        out.alpha_composite(i, (x, H - i.height)); x += i.width + 10
    out.save(sys.argv[1])
