"""Shared helpers for the seal looks (TODO_DUET 18 Dec, "mühür görünümleri").

capture(id) runs an existing model script with grid export patched out and returns its voxel grid, so seal
variants and overlays are built on the exact approved geometry. Overlay grids share the base grid's frame
(same size, same pivot), so the game can add them as children of the base piece with the same scale/turn.
"""
import os, sys, runpy, shutil
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
STRUCT = os.path.dirname(HERE)
REPO = os.path.abspath(os.path.join(STRUCT, "..", "..", ".."))
sys.path.insert(0, STRUCT)
import voxlib as V, parts as P  # noqa: E402

OUT = os.path.join(HERE, "out")
ASSETS = os.path.join(REPO, "assets", "props", "duet", "structures")   # flat: the camp crop matches camp_* names
RENDER = os.environ.get("DUET_NO_RENDER") != "1"

V.PALETTE.update({
    "crack":      ("5E5248", 0),
    "trodden":    ("4F3A2A", 0),
    "trodden_b":  ("634A34", 0),
    "soot":       ("4A4440", 0),
    "seal_glow":  ("FFD27A", 1.6),
    "ember":      ("FF7A2A", 1.8),
    "pavise":     ("C23A40", 0),
    "pavise_b":   ("E8DCC0", 0),
})


def capture(model_id, script=None):
    """Voxel grid of the first object an existing model script exports."""
    rec = []
    og, of = V.grid_to_object, V.finish
    V.grid_to_object = lambda g, name, *a, **k: rec.append((g.v.copy(), list(g.names)))
    V.finish = lambda *a, **k: (0, 0)
    try:
        runpy.run_path(script or os.path.join(STRUCT, model_id, model_id + ".py"), run_name="__capture__")
    finally:
        V.grid_to_object, V.finish = og, of
    v, names = rec[0]
    g = V.Grid(*v.shape)
    g.v = v
    g.names = names
    return g


def clone(g):
    h = V.Grid(*g.v.shape)
    h.v = g.v.copy()
    h.names = list(g.names)
    return h


def mat_at(g, x, y, z):
    if not (0 <= x < g.v.shape[0] and 0 <= y < g.v.shape[1] and 0 <= z < g.v.shape[2]):
        return None
    i = int(g.v[x, y, z])
    return g.names[i] if i else None


class Overlay:
    """Grid in a base grid's frame. Writes only into cells the base leaves empty."""

    def __init__(self, base):
        self.base = base
        self.g = V.Grid(*base.v.shape)
        self.sx = base.v.shape[0]

    def free(self, x0, y0, z0, x1, y1, z1):
        s = self.base.v.shape
        if x0 < 0 or y0 < 0 or z0 < 0 or x1 > s[0] or y1 > s[1] or z1 > s[2]:
            return False
        return not self.base.v[x0:x1, y0:y1, z0:z1].any()

    def box(self, x0, y0, z0, x1, y1, z1, mat):
        s = self.base.v.shape
        x0, y0, z0 = max(x0, 0), max(y0, 0), max(z0, 0)
        x1, y1, z1 = min(x1, s[0]), min(y1, s[1]), min(z1, s[2])
        if x1 <= x0 or y1 <= y0 or z1 <= z0:
            return
        m = self.g.mid(mat) if mat else 0
        empty = self.base.v[x0:x1, y0:y1, z0:z1] == 0
        sub = self.g.v[x0:x1, y0:y1, z0:z1]
        sub[empty] = m

    def set(self, x, y, z, mat):
        self.box(x, y, z, x + 1, y + 1, z + 1, mat)

    def mbox(self, x0, y0, z0, x1, y1, z1, mat):
        """Box plus its mirror across the grid's x centre."""
        self.box(x0, y0, z0, x1, y1, z1, mat)
        self.box(self.sx - x1, y0, z0, self.sx - x0, y1, z1, mat)

    def combined(self):
        h = clone(self.base)
        for i, n in enumerate(self.g.names):
            if i == 0:
                continue
            h.v[self.g.v == i] = h.mid(n)
        return h

    def empty(self):
        return not self.g.v.any()


def mbox(g, x0, y0, z0, x1, y1, z1, mat):
    sx = g.v.shape[0]
    g.box(x0, y0, z0, x1, y1, z1, mat)
    g.box(sx - x1, y0, z0, sx - x0, y1, z1, mat)


def mset(g, x, y, z, mat):
    mbox(g, x, y, z, x + 1, y + 1, z + 1, mat)


def paint_solid(g, pts, mat):
    """Repaint only voxels that are solid (cracks, scorch) - never adds geometry."""
    m = g.mid(mat)
    for x, y, z in pts:
        if 0 <= x < g.v.shape[0] and 0 <= y < g.v.shape[1] and 0 <= z < g.v.shape[2] and g.v[x, y, z]:
            g.v[x, y, z] = m


def scorch_edges(g, removed_mask, mat="soot", only=None):
    """Paint solid voxels that touch a removed region (broken edges read as charred)."""
    m = g.mid(mat)
    near = np.zeros_like(removed_mask)
    for ax in range(3):
        for d in (-1, 1):
            near |= np.roll(removed_mask, d, axis=ax)
    sel = near & (g.v != 0) & ~removed_mask
    if only:
        ids = [g.names.index(n) for n in only if n in g.names]
        sel &= np.isin(g.v, ids)
    g.v[sel] = m


def finish(model_id, g, preview_grid=None):
    """Export GLB (+ iso preview) to seals/out/ and copy the GLB into assets."""
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(ASSETS, exist_ok=True)
    V.reset_scene()
    obj = V.grid_to_object(g, model_id)
    V.finish(model_id, [obj], OUT, render=RENDER and preview_grid is None)
    shutil.copy(os.path.join(OUT, model_id + ".glb"), os.path.join(ASSETS, model_id + ".glb"))
    if RENDER and preview_grid is not None:
        V.reset_scene()
        o2 = V.grid_to_object(preview_grid, model_id + "_preview")
        V.render_iso(os.path.join(OUT, model_id + ".png"), [o2])
