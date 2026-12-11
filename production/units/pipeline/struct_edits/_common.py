"""Shared helpers for the structure edits after the free-model reviews (Claude, 10 Dec 2026).

Each <module>.py edits the pre-review GLB (production/exports/structures/pre_review_2026-12-10/<module>.glb) with
tools/voxedit.py and writes work/struct_edit/out/<module>.glb + a preview; `install.py` copies approved ones to assets.
Coordinates: voxel indices, x / y (up) / z, inclusive."""
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "tools"))
import voxedit as ve  # noqa: E402

BASE = ROOT / "production/exports/structures/pre_review_2026-12-10"
OUT = ROOT / "work/struct_edit/out"


def load(name: str):
    return ve.load(str(BASE / f"{name}.glb"))


def finish(m, name: str):
    OUT.mkdir(parents=True, exist_ok=True)
    m.save(str(OUT / f"{name}.glb"))
    m.preview(str(OUT / f"{name}.png"))
    comps = m.components(show=0)
    floating = [c for c in comps if not c["grounded"]]
    print(f"{name}: parts {len(comps)}, floating {len(floating)}")
    return m


def a_frame(m, x0, x1, y0, y1, z0, z1, roof, hem=None, shade=None):
    """Solid A-frame tent body: ridge along x, cross-section shrinking from full width (z0..z1) at y0 to the apex at y1.
    `hem` colours the lowest rows, `shade` every 4th row (canvas seams)."""
    zc = (z0 + z1) / 2.0
    half0 = (z1 - z0 + 1) / 2.0
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, (y1 - y0))
        half = max(0.5, half0 * (1.0 - t))
        a = int(round(zc - half + 0.5))
        b = int(round(zc + half - 0.5))
        col = roof
        if hem and y - y0 < 2:
            col = hem
        elif shade and (y - y0) % 5 == 4:
            col = shade
        m.box(x0, x1, y, y, a, b, col)


def cyl(m, cx, cz, r, y0, y1, color, r_in=None):
    """Vertical cylinder / ring (voxel centres within r of (cx, cz)); r_in carves a hollow ring."""
    X, Y, Z = m.size
    for x in range(max(0, int(cx - r - 1)), min(X, int(cx + r + 2))):
        for z in range(max(0, int(cz - r - 1)), min(Z, int(cz + r + 2))):
            d = ((x + 0.5 - cx) ** 2 + (z + 0.5 - cz) ** 2) ** 0.5
            if d <= r and (r_in is None or d > r_in):
                m.box(x, x, y0, y1, z, z, color)


def pyramid(m, x0, x1, y0, y1, z0, z1, color, stripe=None, every=4):
    """Square hip roof (1-voxel steps on all four sides) from the full rectangle at y0 to the apex at y1."""
    w = max(x1 - x0, z1 - z0) / 2.0
    for y in range(y0, y1 + 1):
        t = (y - y0) / max(1, y1 - y0)
        ix = int(round((x1 - x0) / 2.0 * t))
        iz = int(round((z1 - z0) / 2.0 * t))
        if x0 + ix > x1 - ix or z0 + iz > z1 - iz:
            break
        c = stripe if stripe and (y - y0) % every == every - 1 else color
        m.box(x0 + ix, x1 - ix, y, y, z0 + iz, z1 - iz, c)


def face(m, x, y, z0, axis_face, wood, dark, light):
    """A 10-wide x 10-tall fierce carved face on the plane x = x (facing -x if axis_face < 0 else +x), z0 = left edge:
    heavy brow, two big eyes, a mouth with teeth."""
    m.paint(x, x, y + 7, y + 8, z0, z0 + 9, dark)              # brow
    m.paint(x, x, y + 4, y + 6, z0 + 1, z0 + 3, light)         # eyes
    m.paint(x, x, y + 4, y + 6, z0 + 6, z0 + 8, light)
    m.paint(x, x, y + 5, y + 5, z0 + 2, z0 + 2, dark)          # pupils
    m.paint(x, x, y + 5, y + 5, z0 + 7, z0 + 7, dark)
    m.paint(x, x, y + 1, y + 2, z0 + 1, z0 + 8, dark)          # mouth
    for k in (2, 4, 6):
        m.paint(x, x, y + 2, y + 2, z0 + k, z0 + k, light)     # teeth


def recolor(m, x0, x1, y0, y1, z0, z1, src: str, dst: str, tol: float = 0.08):
    """Recolour voxels of about colour `src` inside the box (all their faces) to `dst`."""
    import numpy as np
    import glb_vox
    t = glb_vox._linear_to_srgb(ve._lin(src))
    xs, ys, zs = m._clip(x0, x1, y0, y1, z0, z1)
    for x in range(xs.start, xs.stop):
        for y in range(ys.start, ys.stop):
            for z in range(zs.start, zs.stop):
                if m.vm.solid[x, y, z]:
                    c = glb_vox._linear_to_srgb(m.vm.base(x, y, z))
                    if np.abs(c - t).max() <= tol:
                        m.vm.face[x, y, z] = ve._lin(dst)


def lowest_above(m, x, z, y_from=3):
    import numpy as np
    col = m.vm.solid[x, y_from:, z]
    idx = np.nonzero(col)[0]
    return int(idx.min()) + y_from if len(idx) else None


def drop_floating(m, max_vox=40, ground=0):
    """Delete the small parts that touch nothing (stray moss / litter voxels in the air). `ground` is the model's own
    ground layer (3 for the models whose y 0..2 hold only grass tufts): parts resting on it stay."""
    import numpy as np
    from collections import deque
    import glb_vox
    s = m.vm.solid
    lab = np.zeros(s.shape, np.int32)
    k = 0
    gone = 0
    for start in zip(*np.nonzero(s)):
        if lab[start]:
            continue
        k += 1
        q = deque([start])
        lab[start] = k
        pts = []
        while q:
            p = q.popleft()
            pts.append(p)
            for d in glb_vox.DIRS:
                n = (p[0] + d[0], p[1] + d[1], p[2] + d[2])
                if all(0 <= n[i] < s.shape[i] for i in range(3)) and s[n] and not lab[n]:
                    lab[n] = k
                    q.append(n)
        if len(pts) <= max_vox and min(p[1] for p in pts) > ground:
            for p in pts:
                s[p] = False
            gone += 1
    print("dropped floating parts:", gone)
