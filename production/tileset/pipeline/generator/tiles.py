"""RuneCraft terrain tile generator, v2 "strict grid" direction (50x50 voxels, contract rev 2).

Channels (path / river) are rectilinear: the L-infinity distance to a centre-line
network (edge midpoints -> tile centre) gives straight edges and square 90-degree
corners automatically; dead ends are square. Every open edge therefore has the
same cross-section, so matching connection bits always produce identical seams.

Cross-sections (distance d from the centre line, voxel centres are k+0.5):
  path : d <= 15 dirt (30 wide), 13 < d <= 15 dirt_edge band          height 3
  river: d <= 13 water (26 wide; deep centre d<=4, light rim d>10, glint streaks), 13 < d <= 16 sand lip
         at grass height with bank-wall body -> 3-voxel visible wall down to water at height 1
Vertical (Z up): grass z0..z2 soil + z3 top -> height 4 (world y 0); path/sand 3; water 2.
"""
from __future__ import annotations

import numpy as np

from voxcore.volume import Volume, N, E, S, W

T = 50
C = T / 2.0
PATH_HALF, PATH_EDGE = 15, 2          # 30-voxel path, 2-voxel darker border band
WATER_HALF, RIM, SAND = 13, 3, 3       # 26-voxel water, 3-voxel light rim, 3-voxel sand lip
H_GRASS, H_PATH, H_WATER = 4, 3, 1   # water surface 3 voxels below grass (visible channel depth)
LEVEL_STEP = 24                        # one terrain level = 24 voxels = 0.96 units (~ one 32-voxel tower)
def level_height(level):               # surface height (voxels) of a flat tile at `level`
    return H_GRASS + LEVEL_STEP * level

_xs = np.arange(T) + 0.5
X, Y = np.meshgrid(_xs, _xs, indexing="ij")      # X = east, Y = north (voxel centres)


def _seg_linf(side):
    """L-infinity distance to the segment from the tile centre to the midpoint of `side`."""
    if side in (N, S):
        lo, hi = (C, T) if side == N else (0.0, C)
        along = np.maximum(np.maximum(lo - Y, Y - hi), 0.0)
        return np.maximum(np.abs(X - C), along)
    lo, hi = (C, T) if side == E else (0.0, C)
    along = np.maximum(np.maximum(lo - X, X - hi), 0.0)
    return np.maximum(np.abs(Y - C), along)


def channel_distance(mask: int) -> np.ndarray:
    bits = [b for b in (N, E, S, W) if mask & b]
    if not bits:
        return np.full((T, T), 1e9)
    return np.min(np.stack([_seg_linf(b) for b in bits]), axis=0)


def edge_fade(width: float = 9.0) -> np.ndarray:
    e = np.minimum(np.minimum(X, T - X), np.minimum(Y, T - Y))
    return np.clip((e - 2.0) / (width - 2.0), 0.0, 1.0)


class TileBuilder:
    """Height + top-colour maps, voxelised at the end; structures added as callables."""

    def __init__(self, pal: dict, height: int = 4):
        self.p = pal
        self.h = np.full((T, T), H_GRASS, int)
        self.top = np.full((T, T), pal["grass"], np.uint8)
        self.zsize = height
        self.extra = []
        self.water = np.zeros((T, T), bool)
        self.layered = False
        self.body = np.full((T, T), pal["soil"], np.uint8)       # per-column body colour under the top voxel

    def set_region(self, region, height, color):
        self.h = np.where(region, height, self.h)
        self.top = np.where(region, self.p[color] if isinstance(color, str) else color, self.top).astype(np.uint8)

    def path(self, mask, specks_seed=None):
        d = channel_distance(mask)
        region = (d <= PATH_HALF) & ~self.water
        self.set_region(region, H_PATH, "dirt")
        self.set_region(region & (d > PATH_HALF - PATH_EDGE), H_PATH, "dirt_edge")
        if specks_seed is not None:     # a few grid-aligned 3x3 lighter squares, never near edges
            rng = np.random.default_rng(specks_seed)
            inner = region & (d <= PATH_HALF - PATH_EDGE - 2) & (edge_fade(8) >= 1)
            for _ in range(5):
                cx, cy = (rng.integers(3, 14, 2) * 3)
                sq = (X >= cx) & (X < cx + 3) & (Y >= cy) & (Y < cy + 3)
                if sq.any() and not (sq & ~inner).any():
                    self.set_region(sq, H_PATH, "dirt_b")
        return d

    def river(self, mask, glint_seed=7):
        d = channel_distance(mask)
        water = d <= WATER_HALF
        bank = (d <= WATER_HALF + SAND) & ~water
        self.set_region(bank, H_GRASS, "sand")
        self.body = np.where(bank, self.p["bank_wall"], self.body).astype(np.uint8)
        self.set_region(water, H_WATER, "water")
        self.set_region(water & (d <= 4), H_WATER, "water_deep")
        self.set_region(water & (d > WATER_HALF - RIM), H_WATER, "water_light")
        # glints: 2-3 soft flow streaks per tile at random spots (not a lattice), never near tile edges
        rng = np.random.default_rng(glint_seed + mask)
        inner = water & (d > 4) & (d <= WATER_HALF - RIM) & (edge_fade(10) >= 1)
        along_y = bool(mask & (N | S)) and not bool(mask & (E | W))
        placed = 0
        for _ in range(40):
            if placed >= int(rng.integers(2, 4)):
                break
            gx, gy = (int(v) for v in rng.integers(8, 42, 2))
            ln = int(rng.integers(3, 7))
            vert = along_y or (bool(mask & (N | S)) and abs(gx + 0.5 - C) <= WATER_HALF and abs(gy + 0.5 - C) > WATER_HALF)
            streak = ((X >= gx) & (X < gx + 1) & (Y >= gy) & (Y < gy + ln)) if vert else \
                     ((X >= gx) & (X < gx + ln) & (Y >= gy) & (Y < gy + 1))
            if streak.any() and not (streak & ~inner).any():
                self.set_region(streak, H_WATER, "water_glint")
                placed += 1
        self.water |= water
        return d

    def build_layered(self, top_depth=2) -> Volume:
        """Raised blocks: top material `top_depth` deep (green lip like the reference cubes),
        then 3 voxels of earth, then grid-aligned stone strata (alternating every 3 voxels)."""
        v = Volume(T, T, self.zsize)
        p = self.p
        z = np.arange(self.zsize)[None, None, :]
        h = self.h[:, :, None]
        depth = h - 1 - z
        strata = np.where(((z // 3) % 2) == 0, p["rock_dark"], p["stone_dark"])
        body = np.where(depth < top_depth + 3, p["earth_dark"], strata)
        body = np.where(z < 2, p["soil"], body)
        col = np.where(depth < top_depth, self.top[:, :, None], body)
        v.v[...] = np.where(z < h, col, 0).astype(np.uint8)
        for fn in self.extra:
            fn(v)
        return v

    def build(self) -> Volume:
        v = Volume(T, T, self.zsize)
        p = self.p
        z = np.arange(self.zsize)[None, None, :]
        h = self.h[:, :, None]
        solid = z < h
        top = z == h - 1
        body = np.broadcast_to(self.body[:, :, None], (T, T, self.zsize))
        v.v[...] = np.where(top, self.top[:, :, None], np.where(solid, body, 0)).astype(np.uint8)
        for fn in self.extra:
            fn(v)
        return v


def add_bridge(tb: TileBuilder, rails: bool = True):
    """Simple reference-style bridge: flat plank deck (walk height 5) over the E-W water, resting on
    stone piers on the banks; `rails` = short stone corner pillars. One step up from the path."""
    p = tb.p

    def build(v: Volume):
        x0, x1 = 10, 40                 # = path width
        y0, y1 = 7, 43                  # deck spans water (12..37) + sand lips + 3-4 voxels of land
        dz = 4                          # board layer -> walking surface at height 5; water free z1..z3
        for ya, yb in ((y0, 12), (38, y1)):                      # stone piers / abutments on banks + land
            v.fill_box(x0, ya, 2, x1, yb, dz, p["stone"])
            v.fill_box(x0, ya, 2, x1, yb, 3, p["stone_dark"])
        for y in range(y0, y1):                                  # boards across travel, seam every 4th row
            col = p["plank_seam"] if (y - y0) % 4 == 3 else (p["wood"] if ((y - y0) // 4) % 2 == 0 else p["wood_light"])
            v.fill_box(x0, y, dz, x1, y + 1, dz + 1, col)
        if rails:                                                # four short stone corner pillars
            for px in (x0, x1 - 3):
                for py in (y0, y1 - 3):
                    v.fill_box(px, py, dz + 1, px + 3, py + 3, dz + 4, p["stone"])
                    v.fill_box(px, py, dz + 3, px + 3, py + 3, dz + 4, p["stone_light"])
        for ya, yb in ((y1, y1 + 2), (y0 - 2, y0)):              # single step from path (3) to deck (5)
            v.fill_box(x0 + 2, ya, 3, x1 - 2, yb, 4, p["wood"])
    tb.extra.append(build)
