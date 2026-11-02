"""Vectorised voxel occupancy operations (numpy uint8 [X,Y,Z], 0 = empty).

Convention (shared with production/specs/voxel_scale.json): VOX +X = east, +Y = north,
+Z = up. Godot conversion (X,Y,Z)->(X,Z,-Y), so +Y north becomes Godot -Z.
Rotations are counter-clockwise seen from above, identical in both spaces.
"""
from __future__ import annotations

import numpy as np

# Cardinal bitmask: N=1 E=2 S=4 W=8
N, E, S, W = 1, 2, 4, 8
DIRS = {"north": N, "east": E, "south": S, "west": W}


def rotate_mask(mask: int, quarter_turns_ccw: int) -> int:
    """CCW rotation maps E->N, N->W, W->S, S->E."""
    order = [E, N, W, S]          # successive CCW positions
    out = 0
    for i, bit in enumerate(order):
        if mask & bit:
            out |= order[(i + quarter_turns_ccw) % 4]
    return out


def mask_dict(mask: int) -> dict:
    return {name: bool(mask & bit) for name, bit in DIRS.items()}


class Volume:
    def __init__(self, sx, sy, sz):
        self.v = np.zeros((sx, sy, sz), dtype=np.uint8)

    @classmethod
    def wrap(cls, arr):
        vol = cls.__new__(cls)
        vol.v = np.ascontiguousarray(arr, dtype=np.uint8)
        return vol

    @property
    def shape(self):
        return self.v.shape

    def copy(self):
        return Volume.wrap(self.v.copy())

    # ---- primitive fills ---------------------------------------------------
    def fill_box(self, x0, y0, z0, x1, y1, z1, color):
        """Half-open box [x0,x1) x [y0,y1) x [z0,z1), clipped to the volume."""
        sx, sy, sz = self.shape
        self.v[max(x0, 0):min(x1, sx), max(y0, 0):min(y1, sy), max(z0, 0):min(z1, sz)] = color
        return self

    def carve_box(self, x0, y0, z0, x1, y1, z1):
        return self.fill_box(x0, y0, z0, x1, y1, z1, 0)

    def extrude_mask(self, mask2d, z0, z1, color, only_empty=False):
        """Fill columns where mask2d is true between z0 (incl) and z1 (excl). color may be a 2D array."""
        m = np.asarray(mask2d, bool)
        z0, z1 = max(z0, 0), min(z1, self.shape[2])
        if z1 <= z0:
            return self
        col = np.broadcast_to(np.asarray(color, np.uint8), m.shape)
        block = self.v[:, :, z0:z1]
        val = np.where(m, col, 0)[:, :, None]
        sel = m[:, :, None] & (block == 0 if only_empty else True)
        self.v[:, :, z0:z1] = np.where(sel, val, block)
        return self

    def carve_mask(self, mask2d, z0, z1):
        m = np.asarray(mask2d, bool)
        z0, z1 = max(z0, 0), min(z1, self.shape[2])
        self.v[:, :, z0:z1][m] = 0
        return self

    def set_heightfield(self, height2d, top_color2d, body_color, top_depth=1):
        """Columns filled from z=0 up to height (excl). Top `top_depth` voxels get top_color2d."""
        h = np.asarray(height2d, int)
        z = np.arange(self.shape[2])[None, None, :]
        solid = z < h[:, :, None]
        top = solid & (z >= (h[:, :, None] - top_depth))
        tc = np.broadcast_to(np.asarray(top_color2d, np.uint8), h.shape)[:, :, None]
        self.v[...] = np.where(top, tc, np.where(solid, np.uint8(body_color), 0))
        return self

    def paint_surface(self, mask2d, color, depth=1):
        """Recolour the top `depth` solid voxels of each masked column (no geometry change)."""
        m = np.asarray(mask2d, bool)
        solid = self.v > 0
        sz = self.shape[2]
        # index of topmost solid voxel per column, -1 if empty
        top = np.where(solid.any(2), sz - 1 - np.argmax(solid[:, :, ::-1], axis=2), -1)
        z = np.arange(sz)[None, None, :]
        sel = m[:, :, None] & solid & (z > top[:, :, None] - depth) & (top[:, :, None] >= 0)
        col = np.broadcast_to(np.asarray(color, np.uint8), m.shape)[:, :, None]
        self.v = np.where(sel, np.broadcast_to(col, self.v.shape), self.v).astype(np.uint8)
        return self

    def paste(self, other, offset, overwrite=True):
        o = other.v if isinstance(other, Volume) else np.asarray(other, np.uint8)
        ox, oy, oz = offset
        sx, sy, sz = self.shape
        x0, y0, z0 = max(ox, 0), max(oy, 0), max(oz, 0)
        x1, y1, z1 = min(ox + o.shape[0], sx), min(oy + o.shape[1], sy), min(oz + o.shape[2], sz)
        if x1 <= x0 or y1 <= y0 or z1 <= z0:
            return self
        src = o[x0 - ox:x1 - ox, y0 - oy:y1 - oy, z0 - oz:z1 - oz]
        dst = self.v[x0:x1, y0:y1, z0:z1]
        self.v[x0:x1, y0:y1, z0:z1] = np.where(src > 0, src, dst) if overwrite else np.where(dst > 0, dst, src)
        return self

    # ---- transforms ----------------------------------------------------------
    def rotate90(self, quarter_turns_ccw=1):
        """Exact CCW rotation about the vertical axis (seen from +Z)."""
        return Volume.wrap(np.rot90(self.v, k=quarter_turns_ccw, axes=(0, 1)))

    def mirror(self, axis):
        return Volume.wrap(np.flip(self.v, axis={"x": 0, "y": 1, "z": 2}[axis]))

    def cropped(self):
        nz = np.argwhere(self.v)
        lo, hi = nz.min(0), nz.max(0) + 1
        return Volume.wrap(self.v[lo[0]:hi[0], lo[1]:hi[1], lo[2]:hi[2]]), lo

    # ---- queries ---------------------------------------------------------------
    def heightmap(self):
        solid = self.v > 0
        sz = self.shape[2]
        return np.where(solid.any(2), sz - np.argmax(solid[:, :, ::-1], axis=2), 0)

    def top_colors(self):
        h = self.heightmap()
        idx = np.clip(h - 1, 0, None)
        c = np.take_along_axis(self.v, idx[:, :, None], axis=2)[:, :, 0]
        return np.where(h > 0, c, 0)

    def count(self):
        return int(np.count_nonzero(self.v))


def components(occ: np.ndarray):
    """6-connected component labelling without scipy (iterative min-label propagation)."""
    occ = np.asarray(occ, bool)
    lab = np.where(occ, np.arange(occ.size, dtype=np.int64).reshape(occ.shape) + 1, 0)
    big = np.int64(occ.size + 10)
    while True:
        cur = np.where(occ, lab, big)
        m = cur.copy()
        for ax in range(3):
            for sh in (1, -1):
                r = np.roll(cur, sh, axis=ax)
                # cancel wrap-around
                idx = [slice(None)] * 3
                idx[ax] = 0 if sh == 1 else -1
                r[tuple(idx)] = big
                m = np.minimum(m, r)
        new = np.where(occ, m, 0)
        if np.array_equal(new, lab):
            break
        lab = new
    uniq = np.unique(lab[lab > 0])
    remap = {u: i + 1 for i, u in enumerate(uniq)}
    out = np.zeros(occ.shape, np.int32)
    for u, i in remap.items():
        out[lab == u] = i
    return out, len(uniq)


def grounded(occ: np.ndarray) -> np.ndarray:
    """Voxels 6-connected to the z=0 floor (flood fill by iterative dilation inside occ)."""
    occ = np.asarray(occ, bool)
    g = np.zeros_like(occ)
    g[:, :, 0] = occ[:, :, 0]
    while True:
        d = g.copy()
        d[1:] |= g[:-1]; d[:-1] |= g[1:]
        d[:, 1:] |= g[:, :-1]; d[:, :-1] |= g[:, 1:]
        d[:, :, 1:] |= g[:, :, :-1]; d[:, :, :-1] |= g[:, :, 1:]
        d &= occ
        if np.array_equal(d, g):
            return g
        g = d
