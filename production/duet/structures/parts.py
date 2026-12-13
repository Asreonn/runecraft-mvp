"""Shared props and building blocks for the RuneCraft structures (voxel 0.125 m).

Coordinates: x right, y back, z up; the front of every model is the -y side
(y = 0 is the front edge of the footprint). The iso camera sees -y and +x faces.
"""
import random


def barrel(g, x, y, z=0, wood="walnut", band="steel", h=6):
    """5x5 footprint barrel with two hoops."""
    g.box(x + 1, y, z, x + 4, y + 5, z + h, wood)
    g.box(x, y + 1, z, x + 5, y + 4, z + h, wood)
    for zz in (z + 1, z + h - 2):
        g.box(x, y + 1, zz, x + 5, y + 4, zz + 1, band)
        g.box(x + 1, y, zz, x + 4, y + 5, zz + 1, band)
    g.box(x + 1, y + 1, z + h - 1, x + 4, y + 4, z + h, "walnut_dark")


def crate(g, x, y, z=0, sx=5, sy=5, sz=5, wood="timber_light", frame="frame_wood"):
    g.box(x, y, z, x + sx, y + sy, z + sz, wood)
    g.ring(x, y, z, x + sx, y + sy, z + 1, frame)
    g.ring(x, y, z + sz - 1, x + sx, y + sy, z + sz, frame)
    for cx, cy in ((x, y), (x + sx - 1, y), (x, y + sy - 1), (x + sx - 1, y + sy - 1)):
        g.box(cx, cy, z, cx + 1, cy + 1, z + sz, frame)


def sack(g, x, y, z=0, mat="sack", tie="rope", w=4, d=3, h=4):
    g.box(x, y, z, x + w, y + d, z + h - 1, mat)
    g.box(x + 1, y, z + h - 1, x + w - 1, y + d, z + h, mat)
    g.box(x + w // 2 - 1, y + d // 2, z + h, x + w // 2 + 1, y + d // 2 + 1, z + h + 1, tie)


def posts(g, pts, z0, z1, mat, s=2):
    for x, y in pts:
        g.box(x, y, z0, x + s, y + s, z1, mat)


def slope_canopy(g, x0, x1, y0, y1, z_front, z_back, mat, alt=None, valance=True,
                 trim=None, thick=1, scallop=4):
    """Cloth canopy sloping down to the front (y0). Stepped like voxel shingles."""
    depth = y1 - y0
    for y in range(y0, y1):
        t = (y - y0) / max(1, depth - 1)
        z = round(z_front + (z_back - z_front) * t)
        g.box(x0, y, z, x1, y + 1, z + thick, mat)
        # fill the step below so the slope reads as a solid sheet
        if y > y0:
            zp = round(z_front + (z_back - z_front) * (y - 1 - y0) / max(1, depth - 1))
            if z > zp + thick:
                g.box(x0, y, zp + thick, x1, y + 1, z, mat)
    if alt:   # broad colour bands running front to back (not stripes: 2 wide panels)
        pass
    if trim:
        g.box(x0, y0, z_front, x1, y0 + 1, z_front + thick, trim)
    if valance:
        for i in range(x0, x1, scallop + 2):
            g.box(i, y0, z_front - 2, min(x1, i + scallop), y0 + 1, z_front, trim or mat)
        g.box(x0, y0, z_front - 1, x1, y0 + 1, z_front, trim or mat)


def counter(g, x0, y0, x1, y1, h, body, top, top_over=1):
    g.box(x0, y0, 0, x1, y1, h - 1, body)
    g.box(x0 - top_over, y0 - top_over, h - 1, x1 + top_over, y1, h, top)


def lantern_hang(g, x, y, z_top, glow="lantern", cap="iron", chain=2):
    """Hanging lantern: chain down from z_top, then a 2x2x3 lantern."""
    g.box(x, y, z_top - chain, x + 1, y + 1, z_top, cap)
    g.box(x - 1, y - 1, z_top - chain - 1, x + 2, y + 2, z_top - chain, cap)
    g.box(x - 1, y - 1, z_top - chain - 4, x + 2, y + 2, z_top - chain - 1, glow)
    g.box(x - 1, y - 1, z_top - chain - 5, x + 2, y + 2, z_top - chain - 4, cap)


def anvil(g, x, y, z=0, iron="iron", block="timber_dark"):
    """Anvil on a log block, horn pointing +x. Footprint 7x3."""
    g.box(x + 1, y, z, x + 5, y + 3, z + 3, block)
    g.box(x + 2, y, z + 3, x + 4, y + 3, z + 5, iron)
    g.box(x, y, z + 5, x + 6, y + 3, z + 7, iron)
    g.box(x + 6, y + 1, z + 6, x + 7, y + 2, z + 7, iron)


def forge(g, x, y, z=0, w=8, d=6, h=8, brick="stone_dark", brick2="stone", glow="forge_glow"):
    """Brick forge oven with a glowing mouth on the front (-y) and a stubby chimney."""
    g.box(x, y, z, x + w, y + d, z + h, brick)
    g.vary(brick, [brick2], cell=(2, 2, 1), seed=x * 7 + y, prob=0.35)
    g.box(x + 2, y, z + 2, x + w - 2, y + 2, z + 5, glow)
    g.box(x + 2, y, z + 5, x + w - 2, y + 1, z + 6, "iron")
    g.box(x + w // 2 - 2, y + d // 2 - 1, z + h, x + w // 2 + 2, y + d // 2 + 3, z + h + 4, brick)
    g.box(x + w // 2 - 1, y + d // 2, z + h + 3, x + w // 2 + 1, y + d // 2 + 2, z + h + 4, "forge_glow")


def coin_stack(g, x, y, z, h, mat="gold"):
    g.box(x, y, z, x + 2, y + 2, z + h, mat)


def cube(g, x, y, z, s, mat):
    g.box(x, y, z, x + s, y + s, z + s, mat)


def stamp(g, face, u0, ztop, plane, pattern, mat, depth=1):
    """Set voxels from a text pattern ('#' = solid) on a vertical plane.
    face '-y': u = x, plane = y.  '+x': u = y, plane = x."""
    rows = pattern.strip("\n").split("\n")
    for r, line in enumerate(rows):
        z = ztop - r
        for c, ch in enumerate(line):
            if ch != "#":
                continue
            for d in range(depth):
                if face == "-y":
                    g.set(u0 + c, plane + d, z, mat)
                elif face == "+y":
                    g.set(u0 - c, plane + d, z, mat)
                elif face == "+x":
                    g.set(plane + d, u0 + c, z, mat)
                else:
                    g.set(plane + d, u0 - c, z, mat)


SKULL = """
.######.
########
##..##.#
#...#...
########
.##.##..
.######.
.#.#.#..
"""
SKULL = """
.####.
######
#..#..
######
.####.
.#.#..
"""
SKULL6 = """
.####.
######
#..#.#
######
.####.
.#.#..
"""

SUN = """
...#...
.#.#.#.
..###..
#######
..###..
.#.#.#.
...#...
"""

WINGS = """
#.......#
##.....##
###.#.###
.###.###.
..#####..
...###...
....#....
"""


def ridge_tent(g, x0, x1, y0, y1, z0, h, canvas, ridge=None, axis="y"):
    """A-frame ridge tent. axis='y': ridge runs front-back, gables face front.
    Builds a solid stepped prism (interior is never seen)."""
    if axis == "y":
        w = x1 - x0
        for i in range(h):
            inset = round(i * (w / 2) / h)
            a, b = x0 + inset, x1 - inset
            if b - a < 2:
                a, b = (x0 + x1) // 2 - 1, (x0 + x1) // 2 + 1
            g.box(a, y0, z0 + i, b, y1, z0 + i + 1, canvas)
        if ridge:
            c = (x0 + x1) // 2
            g.box(c - 1, y0, z0 + h - 1, c + 1, y1, z0 + h + 1, ridge)
    else:
        d = y1 - y0
        for i in range(h):
            inset = round(i * (d / 2) / h)
            a, b = y0 + inset, y1 - inset
            if b - a < 2:
                a, b = (y0 + y1) // 2 - 1, (y0 + y1) // 2 + 1
            g.box(x0, a, z0 + i, x1, b, z0 + i + 1, canvas)
        if ridge:
            c = (y0 + y1) // 2
            g.box(x0, c - 1, z0 + h - 1, x1, c + 1, z0 + h + 1, ridge)


def log_post(g, x, y, z0, h, mat="timber", w=3, sharp=True, band=None, band_z=None):
    """Vertical log w x w with a sharpened 2-step tip."""
    g.box(x, y, z0, x + w, y + w, z0 + h, mat)
    if sharp:
        g.box(x, y, z0 + h - 2, x + w, y + w, z0 + h, None)
        if w >= 3:
            g.box(x + 1, y, z0 + h - 2, x + w - 1, y + w, z0 + h - 1, mat)
            g.box(x + 1, y + 1, z0 + h - 2, x + w - 1, y + w - 1, z0 + h, mat)
        else:
            g.box(x, y, z0 + h - 2, x + 1, y + 1, z0 + h, mat)
    if band:
        g.box(x - 1 + 1, y - 1 + 1, band_z, x + w, y + w, band_z + 1, band)


def round_shield(g, face, cu, cz, plane, r=3, mat="crimson", rim="iron", boss="steel"):
    """Round shield on a vertical plane. face '-y' (u = x) or '+x' (u = y)."""
    for u in range(int(cu - r) - 1, int(cu + r) + 2):
        for z in range(int(cz - r) - 1, int(cz + r) + 2):
            d = (u + 0.5 - cu) ** 2 + (z + 0.5 - cz) ** 2
            if d <= r * r:
                m = rim if d > (r - 1) ** 2 else mat
                if face == "-y":
                    g.set(u, plane, z, m)
                else:
                    g.set(plane, u, z, m)
    if face == "-y":
        g.box(int(cu) - 1, plane - 1, int(cz) - 1, int(cu) + 1, plane, int(cz) + 1, boss)
    else:
        g.box(plane + 1, int(cu) - 1, int(cz) - 1, plane + 2, int(cu) + 1, int(cz) + 1, boss)


def grass_tufts(g, pts, z, mat="grass_dark"):
    for x, y in pts:
        g.box(x, y, z, x + 1, y + 1, z + 2, mat)
        g.set(x + 1, y, z, mat)


def rng(seed):
    return random.Random(seed)


# ------------------------------------------------------------------ castle booth
def castle_booth(g, awning, trim=None, seed=1):
    """3x3 m (24x24) castle-town market booth: cream paving, cream stone back wall
    and counter with marble top, chunky wood posts, sloped cloth awning.
    Returns dict of useful coordinates."""
    g.box(0, 0, 0, 24, 24, 1, "cream_dark")
    g.vary("cream_dark", ["cream_b"], cell=(4, 4, 1), seed=seed, prob=0.35)
    # back wall
    g.box(2, 18, 1, 22, 21, 17, "cream")
    g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=seed + 1, prob=0.4)
    g.box(1, 17, 16, 23, 22, 17, "marble")
    # side wall stub on the left
    g.box(2, 8, 1, 4, 18, 8, "cream")
    g.box(1, 8, 8, 5, 18, 9, "marble")
    # counter
    g.box(4, 4, 1, 20, 8, 7, "cream")
    g.vary("cream", ["cream_b", "cream_c"], cell=(4, 4, 2), seed=seed + 2, prob=0.4)
    g.box(3, 3, 7, 21, 8, 8, "marble")
    g.box(4, 4, 1, 20, 5, 2, "cream_dark")
    # posts
    for x, y in ((2, 8), (20, 8)):
        g.box(x, y, 1, x + 2, y + 2, 21, "frame_wood")
        g.box(x - 1, y - 1, 1, x + 3, y + 3, 2, "cream_dark")
    for x in (2, 20):
        g.box(x, 18, 17, x + 2, 20, 21, "frame_wood")
    # awning: front low, back high
    slope_canopy(g, 0, 24, 8, 22, 20, 23, awning, trim=trim, valance=True)
    return {"counter_top": 8, "wall_y": 18}


# ------------------------------------------------------------------ camp pieces
def earth_pad(g, x0, y0, x1, y1, h=2, seed=2):
    g.box(x0, y0, 0, x1, y1, h, "earth")
    g.vary("earth", ["earth_dark"], cell=(5, 5, 2), seed=seed, prob=0.35, brick=False)


def spike(g, x, y, z, dy, dz, n, w=2, mat="timber", tip="timber_light"):
    """Diagonal sharpened stake in the y-z plane: n steps of (dy, dz), w wide in x."""
    for k in range(n):
        yy, zz = y + k * dy, z + k * dz
        g.box(x, yy, zz, x + w, yy + 2, zz + 2, mat)
    yy, zz = y + n * dy, z + n * dz
    g.box(x, yy, zz, x + 1, yy + 1, zz + 1, tip)


def skull_emblem(g, face, u0, ztop, plane, mat="iron"):
    stamp(g, face, u0, ztop, plane, SKULL6, mat)
    # eye holes show the cloth: re-stamp eyes with nothing -> keep cloth colour


def hanging_banner(g, x0, x1, y, z0, z1, mat="crimson", rod="timber_dark", emblem=True,
                   emblem_mat="iron", depth=1):
    """Flat banner on the -y side of a rod, swallow-tail bottom, skull emblem."""
    g.box(x0, y, z0, x1, y + depth, z1, mat)
    mid = (x0 + x1) // 2
    w = x1 - x0
    g.box(mid - max(1, w // 6), y, z0, mid + max(1, w // 6), y + depth, z0 + 2, None)
    g.box(x0 - 1, y, z1 - 1, x1 + 1, y + depth + 1, z1 + 1, rod)
    if emblem:
        stamp(g, "-y", mid - 3, z1 - 4, y - 1, SKULL6, emblem_mat)
        # punch the eyes back to cloth so they read as holes
        g.set(mid - 2, y - 1, z1 - 6, None); g.set(mid, y - 1, z1 - 6, None)


# ------------------------------------------------------------------ merchant stall
def stall(g, canopy, trim=None, frame="timber", top="timber_light", body="timber_b",
          floor="timber_light", seed=1, post_mat=None):
    """3x3 m (24x24) travelling merchant stall: plank floor, timber posts, front
    counter, low back shelf, sloped cloth canopy. Front faces -y."""
    pm = post_mat or frame
    g.box(1, 1, 0, 23, 23, 1, floor)
    g.vary(floor, ["timber_b"], cell=(3, 64, 64), seed=seed, prob=0.35, brick=False)
    for x, y, h in ((2, 8, 21), (20, 8, 21), (2, 19, 24), (20, 19, 24)):
        g.box(x, y, 1, x + 2, y + 2, h, pm)
    # counter: plank body with a framed top
    g.box(4, 4, 1, 20, 8, 7, body)
    g.vary(body, [frame], cell=(2, 64, 64), seed=seed + 1, prob=0.4, brick=False)
    g.box(3, 3, 7, 21, 8, 8, top)
    g.box(4, 3, 1, 5, 4, 7, frame); g.box(19, 3, 1, 20, 4, 7, frame)
    # back shelf
    g.box(4, 18, 1, 20, 20, 13, frame)
    g.box(4, 16, 6, 20, 19, 7, top); g.box(4, 16, 11, 20, 19, 12, top)
    slope_canopy(g, 0, 24, 8, 22, 21, 24, canopy, trim=trim, valance=True)
    return {"counter_top": 8}


def sign_board(g, x, y, z_top, w=6, h=5, board="timber_light", frame="frame_wood"):
    """Board hanging below the canopy on the front (-y) side; returns face plane."""
    g.box(x + 1, y, z_top - 2, x + 2, y + 1, z_top, "iron"); g.box(x + w - 2, y, z_top - 2, x + w - 1, y + 1, z_top, "iron")
    g.box(x, y, z_top - 2 - h, x + w, y + 1, z_top - 2, board)
    return y
