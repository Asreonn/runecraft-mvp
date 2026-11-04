"""Separate decoration props, v2 chunky-cube style (bottom-centre pivot).

Matches the target reference: stacked green cube bushes, white plus-shaped
flowers, grey stone cubes. Features are >= 3 voxels so they survive the far
camera (48 px per tile ~= 1 px per voxel). At most 4 colours per prop.
"""
from __future__ import annotations

import numpy as np

from voxcore.volume import Volume, grounded


def _cube(v, x, y, z, s, side, top):
    v.fill_box(x, y, z, x + s, y + s, z + s, side)
    v.fill_box(x, y, z + s - 1, x + s, y + s, z + s, top)


def p_bush_single(pal):
    v = Volume(11, 11, 11)
    _cube(v, 0, 0, 0, 11, pal["leaf"], pal["bush_top"])
    return v.v


def p_bush_stack(pal):
    v = Volume(17, 15, 19)
    _cube(v, 0, 0, 0, 11, pal["leaf"], pal["bush_top"])
    _cube(v, 8, 6, 0, 9, pal["leaf"], pal["bush_top"])
    _cube(v, 2, 2, 11, 8, pal["leaf"], pal["bush_top"])
    return v.v


def p_bush_cluster(pal):
    v = Volume(22, 20, 21)
    _cube(v, 0, 5, 0, 11, pal["leaf"], pal["bush_top"])
    _cube(v, 10, 0, 0, 11, pal["leaf"], pal["bush_top"])
    _cube(v, 12, 11, 0, 9, pal["leaf"], pal["bush_top"])
    _cube(v, 4, 6, 11, 10, pal["leaf"], pal["bush_top"])
    return v.v


def _flower(v, x, y, pal, stem=2):
    """7x7 plus-shaped white bloom (3-voxel arms) with a yellow centre, on a short stem."""
    v.fill_box(x + 3, y + 3, 0, x + 4, y + 4, stem, pal["leaf"])
    v.fill_box(x, y + 2, stem, x + 7, y + 5, stem + 1, pal["petal_white"])
    v.fill_box(x + 2, y, stem, x + 5, y + 7, stem + 1, pal["petal_white"])
    v.fill_box(x + 3, y + 3, stem, x + 4, y + 4, stem + 1, pal["petal_yellow"])


def p_flower_single(pal):
    v = Volume(7, 7, 3)
    _flower(v, 0, 0, pal)
    return v.v


def p_flower_pair(pal):
    v = Volume(16, 13, 4)
    _flower(v, 0, 0, pal)
    _flower(v, 9, 6, pal, stem=3)
    return v.v


def p_stone_cube(pal):
    v = Volume(8, 8, 8)
    v.fill_box(0, 0, 0, 8, 8, 8, pal["stone"])
    v.fill_box(0, 0, 0, 8, 8, 1, pal["stone_dark"])
    return v.v


def p_stone_pair(pal):
    v = Volume(13, 12, 8)
    v.fill_box(0, 0, 0, 8, 8, 8, pal["stone"])
    v.fill_box(0, 0, 0, 8, 8, 1, pal["stone_dark"])
    v.fill_box(8, 7, 0, 13, 12, 5, pal["stone"])
    v.fill_box(8, 7, 0, 13, 12, 1, pal["stone_dark"])
    return v.v


def p_grass_cube(pal):
    v = Volume(6, 6, 6)
    v.fill_box(0, 0, 0, 6, 6, 6, pal["grass_light"])
    return v.v


def p_reeds(pal):
    v = Volume(7, 5, 12)
    v.fill_box(0, 0, 0, 7, 5, 1, pal["leaf"])
    for (x, y, h, tip) in ((1, 1, 9, True), (3, 3, 11, True), (5, 1, 7, False), (5, 3, 10, True)):
        v.fill_box(x, y, 1, x + 1, y + 1, h, pal["leaf"])
        if tip:
            v.fill_box(x, y, h - 3, x + 1, y + 1, h, pal["reed_tip"])
    return v.v


def p_wood_marker(pal):
    v = Volume(6, 3, 14)
    v.fill_box(2, 1, 0, 4, 2, 10, pal["wood_dark"])
    v.fill_box(0, 0, 8, 6, 3, 13, pal["wood"])
    v.fill_box(2, 0, 9, 4, 1, 12, pal["marker_rune"])
    return v.v


def p_log_short(pal):
    v = Volume(14, 5, 5)
    v.fill_box(0, 0, 0, 14, 5, 5, pal["wood"])
    for (y, z) in ((0, 0), (4, 0), (0, 4), (4, 4)):
        v.carve_box(0, y, z, 14, y + 1, z + 1)
    v.fill_box(0, 1, 1, 1, 4, 4, pal["wood_light"])
    v.fill_box(13, 1, 1, 14, 4, 4, pal["wood_light"])
    return v.v


def _p(id_, fn, placement=""):
    return dict(id=id_, family="decorations", fn=fn, kw={}, placement=placement, seed=0, land=0, water=0)


PROPS = [
    _p("deco_bush_single", p_bush_single, "grass"),
    _p("deco_bush_stack", p_bush_stack, "grass"),
    _p("deco_bush_cluster", p_bush_cluster, "grass, open areas only"),
    _p("deco_flower_single", p_flower_single, "grass"),
    _p("deco_flower_pair", p_flower_pair, "grass"),
    _p("deco_stone_cube", p_stone_cube, "grass"),
    _p("deco_stone_pair", p_stone_pair, "grass"),
    _p("deco_grass_cube", p_grass_cube, "grass"),
    _p("deco_reeds", p_reeds, "sand bank only, never in water"),
    _p("deco_wood_marker", p_wood_marker, "beside paths"),
    _p("deco_log_short", p_log_short, "grass"),
]


# ---- large props (v3: "fewer but bigger", cubic trees per the user's style reference)
def _tier(v, cx, cy, z, half, height, pal, side="leaf", top="canopy_light"):
    v.fill_box(cx - half, cy - half, z, cx + half, cy + half, z + height, pal[side])
    v.fill_box(cx - half, cy - half, z + height - 1, cx + half, cy + half, z + height, pal[top])


def p_tree_pine(pal):
    """Stepped cubic pine: trunk + 4 shrinking square tiers (~0.6 tile wide, ~tower height)."""
    v = Volume(30, 30, 44)
    c = 15
    v.fill_box(c - 3, c - 3, 0, c + 3, c + 3, 7, pal["wood_dark"])
    for i, (half, h) in enumerate(((15, 9), (11, 9), (8, 9), (4, 9))):
        _tier(v, c, c, 6 + i * 9, half, h, pal, side="pine" if i % 2 == 0 else "leaf")
    return v.v


def p_tree_pine_small(pal):
    v = Volume(22, 22, 31)
    c = 11
    v.fill_box(c - 2, c - 2, 0, c + 2, c + 2, 6, pal["wood_dark"])
    for i, (half, h) in enumerate(((11, 8), (8, 8), (4, 8))):
        _tier(v, c, c, 5 + i * 8, half, h, pal, side="pine" if i % 2 == 0 else "leaf")
    return v.v


def p_tree_round(pal):
    """Boxy broadleaf tree: trunk + chunky stepped canopy."""
    v = Volume(32, 32, 38)
    c = 16
    v.fill_box(c - 3, c - 3, 0, c + 3, c + 3, 13, pal["wood_dark"])
    for (hx, hy) in ((16, 13), (13, 16)):
        v.fill_box(c - hx, c - hy, 12, c + hx, c + hy, 28, pal["leaf"])
        v.fill_box(c - hx, c - hy, 27, c + hx, c + hy, 28, pal["canopy_light"])
    v.fill_box(c - 10, c - 10, 28, c + 10, c + 10, 37, pal["leaf"])
    v.fill_box(c - 10, c - 10, 36, c + 10, c + 10, 37, pal["canopy_light"])
    return v.v


def p_boulder_large(pal):
    v = Volume(18, 15, 13)
    v.fill_box(0, 0, 0, 13, 15, 10, pal["stone"])
    v.fill_box(0, 0, 9, 13, 15, 10, pal["stone_light"])
    v.fill_box(2, 3, 10, 10, 12, 13, pal["stone"])
    v.fill_box(2, 3, 12, 10, 12, 13, pal["stone_light"])
    v.fill_box(12, 2, 0, 18, 9, 6, pal["stone"])
    v.fill_box(12, 2, 5, 18, 9, 6, pal["stone_light"])
    v.fill_box(0, 0, 0, 18, 15, 1, 0)
    v.fill_box(0, 0, 0, 13, 15, 1, pal["stone_dark"])
    v.fill_box(12, 2, 0, 18, 9, 1, pal["stone_dark"])
    return v.v


def p_fence(pal):
    """Straight 3-post fence segment, 30 voxels long (for path sides)."""
    v = Volume(30, 3, 10)
    for x in (0, 13, 27):
        v.fill_box(x, 0, 0, x + 3, 3, 10, pal["wood_dark"])
    for z in (4, 7):
        v.fill_box(0, 1, z, 30, 2, z + 2, pal["wood"])
    return v.v


def p_crate(pal):
    v = Volume(10, 10, 10)
    v.fill_box(0, 0, 0, 10, 10, 10, pal["wood"])
    v.fill_box(0, 0, 9, 10, 10, 10, pal["wood_light"])
    for a in (0, 9):
        v.fill_box(a, 0, 0, a + 1, 10, 10, pal["wood_dark"])
        v.fill_box(0, a, 0, 10, a + 1, 10, pal["wood_dark"])
    return v.v


PROPS += [
    _p("deco_tree_round", p_tree_round, "forest cells; 1 per cell"),
    _p("deco_boulder_large", p_boulder_large, "open grass, map edges"),
    _p("deco_fence", p_fence, "grass beside paths"),
    _p("deco_crate", p_crate, "grass beside paths"),
]


# ---- v5 variants from the user's second reference: box trees, block rocks/bushes, clover flowers
def _canopy(v, x0, y0, z0, x1, y1, z1, pal, specks=(), band=2):
    """Box canopy: lime sides, lighter top layer, darker bottom band, a few 1-voxel dark specks."""
    v.fill_box(x0, y0, z0, x1, y1, z1, pal["lime"])
    v.fill_box(x0, y0, z0, x1, y1, z0 + band, pal["lime_dark"])
    v.fill_box(x0, y0, z1 - 1, x1, y1, z1, pal["lime_light"])
    for (sx, sy, sz) in specks:
        v.v[sx, sy, sz] = pal["lime_dark"]


def _trunk(v, cx, cy, half, z1, pal):
    v.fill_box(cx - half, cy - half, 0, cx + half, cy + half, z1, pal["trunk"])


def p_tree_box_tall(pal):
    v = Volume(16, 16, 46)
    _trunk(v, 8, 8, 2, 16, pal)
    _canopy(v, 0, 0, 14, 16, 16, 46, pal, specks=[(0, 4, 30), (0, 11, 22), (15, 6, 36), (5, 0, 26), (11, 15, 33), (9, 0, 40)])
    return v.v


def p_tree_box_side(pal):
    v = Volume(24, 18, 40)
    _trunk(v, 13, 9, 2, 18, pal)
    v.fill_box(7, 8, 14, 13, 10, 16, pal["trunk"])               # branch to the side cube
    _canopy(v, 7, 0, 16, 24, 18, 40, pal, specks=[(7, 5, 30), (23, 12, 26), (12, 0, 34)])
    _canopy(v, 0, 3, 18, 8, 14, 30, pal, specks=[(0, 6, 24)])
    return v.v


def p_tree_box_big(pal):
    v = Volume(34, 30, 42)
    _trunk(v, 17, 15, 3, 20, pal)
    v.fill_box(9, 13, 16, 26, 17, 19, pal["trunk"])              # forked branches
    _canopy(v, 8, 6, 22, 28, 26, 42, pal, specks=[(8, 12, 32), (20, 6, 36), (27, 18, 28)])
    _canopy(v, 0, 2, 18, 12, 14, 32, pal, specks=[(0, 8, 24)])
    _canopy(v, 22, 14, 16, 34, 28, 30, pal, specks=[(33, 20, 22)])
    _canopy(v, 12, 16, 14, 24, 30, 26, pal, specks=[(16, 29, 20)])
    return v.v


def p_tree_box_small(pal):
    v = Volume(10, 10, 26)
    _trunk(v, 5, 5, 1, 12, pal)
    _canopy(v, 0, 0, 11, 10, 10, 26, pal, specks=[(0, 3, 18), (9, 6, 21)])
    v.fill_box(5, 3, 0, 7, 5, 2, pal["lime_dark"])              # tiny sprout at the foot
    return v.v


def _rock(v, boxes, pal):
    """Neutral grey blocks (rock ramp, darker than the tower stone) with a lighter top layer."""
    for (x0, y0, z0, x1, y1, z1) in boxes:
        v.fill_box(x0, y0, z0, x1, y1, z1, pal["rock_dark"])
        v.fill_box(x0, y0, z1 - 1, x1, y1, z1, pal["rock"])
    occ = v.v > 0
    v.v[:, :, 0][occ[:, :, 0]] = pal["stone_dark"]


def p_rock_block_a(pal):
    v = Volume(26, 24, 18)
    _rock(v, [(6, 4, 0, 18, 18, 18), (0, 8, 0, 9, 18, 8), (15, 10, 0, 26, 20, 11), (3, 16, 0, 12, 24, 6),
              (16, 0, 0, 24, 8, 6), (10, 12, 0, 20, 22, 13)], pal)
    return v.v


def p_rock_block_b(pal):
    v = Volume(22, 22, 24)
    _rock(v, [(4, 4, 0, 18, 18, 13), (7, 7, 0, 15, 15, 24), (11, 2, 0, 16, 8, 17), (0, 12, 0, 7, 19, 6),
              (15, 15, 0, 22, 22, 7), (2, 2, 0, 7, 7, 4)], pal)
    return v.v


def p_rock_block_c(pal):
    v = Volume(36, 28, 16)
    _rock(v, [(5, 4, 0, 30, 24, 11), (12, 7, 0, 24, 18, 16), (0, 10, 0, 8, 20, 6), (28, 6, 0, 36, 16, 8),
              (8, 20, 0, 18, 28, 5), (22, 0, 0, 30, 6, 6)], pal)
    return v.v


def _bush(v, boxes, pal):
    for (x0, y0, z0, x1, y1, z1) in boxes:
        v.fill_box(x0, y0, z0, x1, y1, z1, pal["bush_bright"])
        v.fill_box(x0, y0, z0, x1, y1, z0 + 1, pal["bush_bright_dark"])


def p_bush_block_a(pal):
    v = Volume(19, 16, 14)
    _bush(v, [(0, 0, 0, 14, 14, 14), (12, 8, 0, 19, 16, 7)], pal)
    return v.v


def p_bush_block_b(pal):
    v = Volume(24, 15, 10)
    _bush(v, [(0, 0, 0, 18, 13, 10), (17, 6, 0, 24, 15, 6)], pal)
    v.carve_box(2, 0, 3, 12, 2, 6)                             # shallow notch like the reference
    return v.v


def p_bush_block_c(pal):
    v = Volume(14, 14, 20)
    _bush(v, [(0, 0, 0, 10, 10, 20), (8, 6, 0, 14, 14, 9)], pal)
    return v.v


def _clover_flower(pal, petal, centre):
    """Clover of 3 leaf cubes with a 2x2-petal block on top (reference style)."""
    v = Volume(8, 8, 9)
    for (x, y) in ((0, 4), (4, 4), (2, 0)):
        v.fill_box(x, y, 0, x + 4, y + 4, 3, pal["bush_bright_dark"])
    v.fill_box(3, 3, 3, 5, 5, 5, pal["bush_bright_dark"])      # stem
    v.fill_box(1, 1, 5, 7, 7, 9, pal[petal])
    v.fill_box(3, 3, 8, 5, 5, 9, pal[centre])
    return v.v


def p_flower_clover_white(pal):
    return _clover_flower(pal, "petal_white", "petal_yellow")


def p_flower_clover_blue(pal):
    return _clover_flower(pal, "petal_blue", "petal_white")


def p_flower_clover_red(pal):
    return _clover_flower(pal, "petal_red", "petal_yellow")


PROPS += [
    _p("deco_tree_box_tall", p_tree_box_tall, "grass/earth; forest cells"),
    _p("deco_tree_box_side", p_tree_box_side, "grass/earth; forest cells"),
    _p("deco_tree_box_big", p_tree_box_big, "grass; open forest cells, 1 per cell"),
    _p("deco_tree_box_small", p_tree_box_small, "grass/earth"),
    _p("deco_rock_block_a", p_rock_block_a, "stone/earth ground, plateaus, mountains"),
    _p("deco_rock_block_b", p_rock_block_b, "stone ground, mountains"),
    _p("deco_rock_block_c", p_rock_block_c, "stone/earth ground, plateaus"),
    _p("deco_bush_block_a", p_bush_block_a, "grass"),
    _p("deco_bush_block_b", p_bush_block_b, "grass"),
    _p("deco_bush_block_c", p_bush_block_c, "grass"),
    _p("deco_flower_clover_white", p_flower_clover_white, "grass"),
    _p("deco_flower_clover_blue", p_flower_clover_blue, "grass"),
    _p("deco_flower_clover_red", p_flower_clover_red, "grass"),
]



# ---- v9: bigger trees, cube-cluster trees, mountain rock masses, tiny ground decor
def _upscale(fn, s):
    """Nearest-neighbour upscale for box-built props (boxes stay boxes; used only on trees)."""
    def build(pal):
        v = fn(pal)
        idx = [np.minimum((np.arange(int(round(n * s))) / s).astype(int), n - 1) for n in v.shape]
        return v[np.ix_(*idx)]
    build.__name__ = fn.__name__ + f"_x{s}"
    return build


def _cube_cluster_tree(pal, seed, size=40, height=52, trunk_h=12):
    """Reference-style tree: canopy built from 5-7 overlapping cubes around a short trunk."""
    rng = np.random.default_rng(seed)
    v = Volume(size, size, height)
    c = size // 2
    v.fill_box(c - 3, c - 3, 0, c + 3, c + 3, trunk_h + 4, pal["trunk"])
    cubes = [(c, c, trunk_h + 10, 11)]
    for _ in range(int(rng.integers(5, 8))):
        r = int(rng.integers(6, 10))
        cx = int(np.clip(c + rng.integers(-9, 10), r, size - r))
        cy = int(np.clip(c + rng.integers(-9, 10), r, size - r))
        cz = int(rng.integers(trunk_h + 4, trunk_h + 20))
        cubes.append((cx, cy, cz, r))
    top = 0
    for (cx, cy, cz, r) in sorted(cubes, key=lambda q: q[2]):
        z0 = max(trunk_h, cz - r)
        z1 = min(height, cz + r)
        v.fill_box(cx - r, cy - r, z0, cx + r, cy + r, z1, pal["lime"])
        v.fill_box(cx - r, cy - r, z0, cx + r, cy + r, z0 + 2, pal["lime_dark"])
        top = max(top, z1)
    # lighter top layer on every exposed canopy column
    vol = v.v
    canopy = np.isin(vol, [pal["lime"], pal["lime_dark"]])
    occ = vol > 0
    hz = np.where(occ.any(2), occ.shape[2] - 1 - np.argmax(occ[:, :, ::-1], axis=2), -1)
    xs, ys = np.nonzero(hz >= 0)
    for x, y in zip(xs, ys):
        if canopy[x, y, hz[x, y]]:
            vol[x, y, hz[x, y]] = pal["lime_light"]
    nz = np.argwhere(vol.any(axis=(0, 1)))
    return vol[:, :, :int(nz.max()) + 1]


def p_tree_cubes_a(pal):
    return _cube_cluster_tree(pal, 901)


def p_tree_cubes_b(pal):
    return _cube_cluster_tree(pal, 902, size=36, height=46, trunk_h=10)


def p_tree_cubes_c(pal):
    return _cube_cluster_tree(pal, 903, size=30, height=40, trunk_h=8)


def _rock_mass(pal, seed, size=48, peak=56, moss=3):
    """Mountain-like rock mass from a few LARGE stacked blocks (reference rock style): a broad base,
    2-3 offset upper blocks rising to a peak, small boulders around the foot, moss on some tops."""
    rng = np.random.default_rng(seed)
    v = Volume(size, size, peak + 4)
    boxes = []
    b0 = size - 4                                           # broad, near full-tile base
    ox, oy = 2, 2
    boxes.append((ox, oy, 0, ox + b0, oy + b0, int(peak * 0.32)))
    cx, cy, z, w = ox, oy, int(peak * 0.32), b0
    for f in (0.78, 0.7, 0.6):
        nw = max(8, int(w * f))
        cx = int(np.clip(cx + rng.integers(0, w - nw + 1), 1, size - nw - 1))
        cy = int(np.clip(cy + rng.integers(0, w - nw + 1), 1, size - nw - 1))
        top = min(peak, z + int(rng.integers(8, 14)))
        boxes.append((cx, cy, 0, cx + nw, cy + nw, top))
        z, w = top, nw
    for _ in range(int(rng.integers(4, 7))):              # foot boulders
        s = int(rng.integers(5, 10))
        bx, by = (int(x) for x in rng.integers(0, size - s, 2))
        boxes.append((bx, by, 0, bx + s, by + s, int(rng.integers(4, 12))))
    for (x0, y0, z0, x1, y1, z1) in boxes:
        v.fill_box(x0, y0, z0, x1, y1, z1, pal["rock_dark"])
    occ = v.v > 0
    hz = np.where(occ.any(2), occ.shape[2] - 1 - np.argmax(occ[:, :, ::-1], axis=2), -1)
    xs, ys = np.nonzero(hz >= 0)
    v.v[xs, ys, hz[xs, ys]] = pal["rock"]                    # lit top faces
    v.v[:, :, 0] = np.where(v.v[:, :, 0] > 0, pal["stone_dark"], 0)
    tops = [(b, b[5]) for b in boxes[1:4]]
    for k in rng.permutation(len(tops))[:moss]:
        (x0, y0, _, x1, y1, z1), _h = tops[k]
        mw = max(3, (x1 - x0) // 3)
        mx, my = x0 + int(rng.integers(0, max(1, x1 - x0 - mw))), y0 + int(rng.integers(0, max(1, y1 - y0 - mw)))
        if (hz[mx:mx + mw, my:my + mw] == z1 - 1).all():
            v.fill_box(mx, my, z1, mx + mw, my + mw, z1 + 3, pal["moss"])
    nz = np.argwhere(v.v.any(axis=(0, 1)))
    return v.v[:, :, :int(nz.max()) + 1]


def p_rock_mountain_a(pal):
    return _rock_mass(pal, 911)


def p_rock_mountain_b(pal):
    return _rock_mass(pal, 912, size=46, peak=48)


def p_rock_outcrop(pal):
    return _rock_mass(pal, 913, size=26, peak=20, moss=1)


def p_grass_tiny(pal):
    """Minimal 3-blade grass tuft (fine ground texture at game zoom)."""
    v = Volume(5, 4, 4)
    for (x, y, h) in ((0, 1, 2), (2, 0, 4), (4, 2, 3), (2, 3, 2)):
        v.fill_box(x, y, 0, x + 1, y + 1, h, pal["grass_tiny"])
    return v.v


def p_flower_tiny_white(pal):
    v = Volume(3, 3, 4)
    v.fill_box(1, 1, 0, 2, 2, 3, pal["leaf"])
    v.fill_box(0, 1, 3, 3, 2, 4, pal["petal_white"])
    v.fill_box(1, 0, 3, 2, 3, 4, pal["petal_white"])
    v.v[1, 1, 3] = pal["petal_yellow"]
    return v.v


def p_flower_tiny_yellow(pal):
    v = Volume(3, 3, 3)
    v.fill_box(1, 1, 0, 2, 2, 2, pal["leaf"])
    v.fill_box(0, 1, 2, 3, 2, 3, pal["petal_yellow"])
    v.fill_box(1, 0, 2, 2, 3, 3, pal["petal_yellow"])
    return v.v


# trees ~1.3x bigger (user request): replace the box/round tree builders in place, ids unchanged
for _p_ in PROPS:
    if _p_["id"] in ("deco_tree_box_tall", "deco_tree_box_side", "deco_tree_box_big", "deco_tree_box_small",
                     "deco_tree_round"):
        _p_["fn"] = _upscale(_p_["fn"], 1.3)

PROPS += [
    _p("deco_tree_cubes_a", p_tree_cubes_a, "grass; dense forest cells"),
    _p("deco_tree_cubes_b", p_tree_cubes_b, "grass; dense forest cells"),
    _p("deco_tree_cubes_c", p_tree_cubes_c, "grass; dense forest cells"),
    _p("deco_rock_mountain_a", p_rock_mountain_a, "plateau tops / map edges; 1 per cell; replaces stone tiles"),
    _p("deco_rock_mountain_b", p_rock_mountain_b, "plateau tops / map edges; 1 per cell"),
    _p("deco_rock_outcrop", p_rock_outcrop, "grass or plateau; open areas"),
    _p("deco_grass_tiny", p_grass_tiny, "open grass, scattered"),
    _p("deco_flower_tiny_white", p_flower_tiny_white, "open grass, scattered"),
    _p("deco_flower_tiny_yellow", p_flower_tiny_yellow, "open grass, scattered"),
]


# ---- tree colour variants: same shapes, canopy remapped to a warm or cool green (user request)
CANOPY_SETS = {"warm": {"lime": "leafw", "lime_light": "leafw_light", "lime_dark": "leafw_dark",
                        "leaf": "leafw", "canopy_light": "leafw_light"},
               "cool": {"lime": "leafc", "lime_light": "leafc_light", "lime_dark": "leafc_dark",
                        "leaf": "leafc", "canopy_light": "leafc_light"}}


def _recolour(fn, mapping):
    def build(pal):
        v = fn(pal)
        lut = np.arange(256, dtype=np.uint8)
        for a, b in mapping.items():
            lut[pal[a]] = pal[b]
        return lut[v]
    build.__name__ = fn.__name__ + "_recolour"
    return build


for _base in ("deco_tree_box_tall", "deco_tree_box_side", "deco_tree_box_big", "deco_tree_box_small", "deco_tree_round",
              "deco_tree_cubes_a", "deco_tree_cubes_b", "deco_tree_cubes_c"):
    _src = next(p for p in PROPS if p["id"] == _base)
    for _name, _map in CANOPY_SETS.items():
        PROPS.append(dict(_src, id=f"{_base}_{_name}", fn=_recolour(_src["fn"], _map),
                          placement=_src["placement"] + f"; {_name} green variant"))


# ---- enemy camp (AQ10, user 2026-11-04: "a simple camp area, a few tiles: a gate on the path, tents around it")
# Props stay separate (<= 4 colours each) and scripts/camp_dressing.gd lays them out along the path:
# the gate straddles the path cell, tents / fire / crates sit on the neighbouring cells. VOX X = along the path,
# Y = across it (the gate's opening), Z up.
def p_camp_gate(pal):
    """Palisade gate across the path: two log towers, a lintel with spikes, a hanging red banner.
    66 across (opening 50 = one full tile, so every lane walks through), 14 deep, 46 high."""
    W, D, H, POST, TOP = 66, 14, 46, 8, 36
    v = Volume(D, W, H)
    for y0 in (0, W - POST):
        for k, y in enumerate(range(y0, y0 + POST, 4)):          # vertical logs, alternating tones
            col = pal["wood"] if k % 2 == 0 else pal["wood_light"]
            v.fill_box(0, y, 0, D, y + 4, H - 4, col)
            v.fill_box(2, y + 1, H - 4, D - 2, y + 3, H, col)        # pointed log tips
        v.fill_box(0, y0, 10, D, y0 + POST, 13, pal["wood_dark"])    # lashing bands
        v.fill_box(0, y0, 26, D, y0 + POST, 29, pal["wood_dark"])
    v.fill_box(2, POST, TOP, D - 2, W - POST, TOP + 6, pal["wood"])   # lintel
    v.fill_box(2, POST, TOP, D - 2, W - POST, TOP + 1, pal["wood_dark"])
    for y in range(POST + 2, W - POST - 2, 6):                       # spikes along the lintel
        v.fill_box(5, y, TOP + 6, D - 5, y + 3, TOP + 9, pal["wood_light"])
    cy = W // 2
    for x in (2, D - 3):                                             # banner on both faces
        v.fill_box(x, cy - 7, 20, x + 1, cy + 7, TOP, pal["tent_red"])
        v.carve_box(x, cy - 2, 20, x + 1, cy + 2, 23)                # swallow-tail notch
        v.fill_box(x, cy - 7, TOP - 3, x + 1, cy + 7, TOP, pal["wood_dark"])
    return v.v


def _ridge_tent(pal, L, W, H, stripe):
    """A-frame tent: stepped triangle across Y, ridge along X, dark door at the front (X = 0)."""
    v = Volume(L, W, H + 2)
    half = W // 2
    for z in range(H):
        w = max(1, round(half * (1 - z / H)))
        v.fill_box(1, half - w, z, L - 1, half + w, z + 1, pal["tent_red"])
    v.fill_box(1, 0, 0, L - 1, W, 2, pal["tent_red_dark"])           # skirt shadow
    for x in stripe:                                                  # cloth seams across the roof
        for z in range(2, H):
            w = max(1, round(half * (1 - z / H)))
            v.fill_box(x, half - w, z, x + 2, half + w, z + 1, pal["tent_cream"])
    for z in range(0, H * 2 // 3):                                    # door: dark triangle on the front face
        w = max(0, round(half * 0.55 * (1 - z / (H * 2 / 3))))
        if w:
            v.fill_box(1, half - w, z, 2, half + w, z + 1, pal["tent_red_dark"])
    v.fill_box(0, half - 1, H - 2, L, half + 1, H + 1, pal["wood_dark"])   # ridge pole, sticking out
    v.fill_box(0, half - 1, 0, 2, half + 1, H - 2, pal["wood_dark"])       # front pole
    v.fill_box(L - 2, half - 1, 0, L, half + 1, H - 2, pal["wood_dark"])   # back pole
    return v.v


def p_camp_tent_a(pal):
    return _ridge_tent(pal, 28, 24, 18, stripe=(9, 17))


def p_camp_tent_b(pal):
    """Chief's tent: stepped square pyramid in red / cream panels, a pole with a small pennant."""
    S, H = 34, 26
    v = Volume(S, S, H + 12)
    c = S // 2
    for z in range(H):
        h = max(2, round(c * (1 - z / (H + 4))))
        v.fill_box(c - h, c - h, z, c + h, c + h, z + 1, pal["tent_red"])
        for t in range(c - h, c + h):                                 # cream bands on all four faces
            if (t // 4) % 3 == 0:
                v.fill_box(c - h, t, z, c - h + 1, t + 1, z + 1, pal["tent_cream"])
                v.fill_box(c + h - 1, t, z, c + h, t + 1, z + 1, pal["tent_cream"])
                v.fill_box(t, c - h, z, t + 1, c - h + 1, z + 1, pal["tent_cream"])
                v.fill_box(t, c + h - 1, z, t + 1, c + h, z + 1, pal["tent_cream"])
    for z in range(12):                                               # door: dark opening on the front face (X low)
        h = max(2, round(c * (1 - z / (H + 4))))
        w = 5 if z < 9 else 5 - (z - 8) * 2
        v.fill_box(c - h, c - w, z, c - h + 1, c + w, z + 1, pal["tent_red_dark"])
    v.fill_box(c - 1, c - 1, H - 2, c + 1, c + 1, H + 12, pal["wood_dark"])   # pole
    v.fill_box(c - 1, c + 1, H + 7, c + 1, c + 8, H + 11, pal["tent_red"])  # pennant
    return v.v


def p_camp_fire(pal):
    """Ring of stones, crossed logs, a chunky flame."""
    v = Volume(16, 16, 12)
    for (x, y) in ((0, 5), (0, 9), (13, 5), (13, 9), (5, 0), (9, 0), (5, 13), (9, 13), (2, 2), (11, 2), (2, 11), (11, 11)):
        v.fill_box(x, y, 0, x + 3, y + 3, 3, pal["stone_dark"])
    v.fill_box(3, 7, 0, 13, 9, 2, pal["wood_dark"])
    v.fill_box(7, 3, 1, 9, 13, 3, pal["wood_dark"])
    v.fill_box(5, 5, 2, 11, 11, 5, pal["fire_orange"])
    v.fill_box(6, 6, 5, 10, 10, 8, pal["fire_orange"])
    v.fill_box(7, 7, 4, 9, 9, 11, pal["petal_yellow"])
    v.fill_box(6, 7, 8, 8, 9, 10, pal["petal_yellow"])
    return v.v


PROPS += [
    _p("camp_gate", p_camp_gate, "enemy camp: across the camp's path cell (code orients it to the path)"),
    _p("camp_tent_a", p_camp_tent_a, "enemy camp: neighbouring cells of the camp's path cell"),
    _p("camp_tent_b", p_camp_tent_b, "enemy camp: neighbouring cells of the camp's path cell"),
    _p("camp_fire", p_camp_fire, "enemy camp: between the tents"),
]


def validate_prop(vol, pal_idx, problems, errors):
    for p in problems:
        errors.append(f"parse: {p}")
    used = set(np.unique(vol[vol > 0]).tolist())
    if used - pal_idx:
        errors.append(f"palette indices outside design palette: {sorted(used - pal_idx)}")
    occ = vol > 0
    fl = occ & ~grounded(occ)
    if fl.any():
        errors.append(f"{int(fl.sum())} floating voxels")
    if not occ[:, :, 0].any():
        errors.append("nothing touches z=0")
    if len(used) > 4:
        errors.append(f"{len(used)} colours (>4) - too detailed")
    return {"dimensions": list(vol.shape), "palette_indices": sorted(used), "floating_voxels": int(fl.sum()),
            "colours": len(used)}
