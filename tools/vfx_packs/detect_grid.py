"""Guess a flipbook's frame grid (cols x rows) from empty gutters: score each candidate by the mask energy on its
cell borders (low = good) while every column/row band holds content."""
import sys
from PIL import Image
import numpy as np
def mask(path):
    im = Image.open(path); im.load()
    a = np.asarray(im.convert("RGBA")).astype(float) / 255.0
    m = a[..., 3] if im.mode == "RGBA" else a[..., :3].max(2)
    return m
def guess(m, name=""):
    import re
    mm = re.search(r"_(\d)x(\d)_", name)
    if mm: return int(mm.group(1)), int(mm.group(2)), "name"
    h, w = m.shape
    best = None
    for c in range(1, 9):
        for r in range(1, 9):
            if c * r < 2: continue
            cw, rh = w / c, h / r
            if abs(cw / rh - 1.0) > 0.35: continue     # frames are about square
            band = []
            for i in range(1, c): band.append(m[:, int(i * cw) - 2:int(i * cw) + 2].mean())
            for j in range(1, r): band.append(m[int(j * rh) - 2:int(j * rh) + 2, :].mean())
            s = (max(band) if band else 1.0) - 0.0001 * c * r
            if best is None or s < best[0]: best = (s, c, r)
    return best[1], best[2], "%.4f" % best[0]
for p in sys.argv[1:]:
    c, r, why = guess(mask(p), p.split("/")[-1])
    print(p.split("/")[-1], c, r, why)
