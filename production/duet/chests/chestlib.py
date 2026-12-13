"""RuneCraft loot chests: shared builder (Blender 5.x Python, headless via `pip install bpy`).

Every chest is four objects, all exported in one GLB:
  <id>            body   (root, pivot = centre of the footprint on the ground)
  <id>_lid        lid    (child of body, pivot ON THE HINGE AXIS = back top edge;
                          rotate about local X: negative = open)
  <id>_loot       loot   (child of body: coin heap, gems, rune cubes inside)
  <id>_ornament   floating ornament on mega chests / gambler (child of body), optional

glTF animations (30 fps, each one keys every object so they never leave stale poses):
  closed  static closed pose          opened  static open pose (lid at -110 deg)
  open    anticipation shake -> lid swings back with overshoot/bounce, loot pops up
  close   lid slams shut with a small bounce, body squashes on impact
  idle    looping wobble for an unopened chest (lid rattles, ornament bobs/spins)

Voxel 0.125 m (8 per tile), front faces Blender -Y (= glTF/Godot +Z).
"""
import math
import os
import random
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import voxlib as V  # noqa: E402  (local copy, chests/voxlib.py)
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

FPS = 30
OPEN_DEG = -110.0

# ------------------------------------------------------------- palette ---
V.PALETTE.update({
    # rune family (walnut + steel + violet)
    "lining_rune":   ("40275E", 0),
    "seam_violet":   ("8A3FF0", 1.4),
    # tower family (dark stone strongbox + bronze + teal)
    "vault":         ("525767", 0),
    "vault_b":       ("4A4E5D", 0),
    "vault_c":       ("5C6172", 0),
    "vault_dark":    ("3D404D", 0),
    "bronze":        ("C98B45", 0),
    "bronze_dark":   ("9C6630", 0),
    "rune_teal":     ("2FE8C8", 1.8),
    "lining_teal":   ("1C4A46", 0),
    "seam_teal":     ("22D8B8", 1.4),
    # artifact family (purple + marble + gold)
    "amethyst":      ("7B4CC2", 0),
    "amethyst_b":    ("8659CB", 0),
    "amethyst_dark": ("5D3795", 0),
    "marble_dark":   ("DCD5C6", 0),
    "glow_gold":     ("FFD25A", 1.8),
    "lining_gold":   ("6E2236", 0),
    "seam_gold":     ("FFB838", 1.4),
    "orb_light":     ("FFD86A", 0.9),
    "amethyst_deep": ("33204F", 0),
    # shared metal / loot
    "gold_dark":     ("C9962E", 0),
    "plate_inner":   ("2E2A36", 0),
    "coin":          ("F5C842", 0),
    "coin_b":        ("E2AE2C", 0),
    "coin_c":        ("FFDC6A", 0),
    "gem_red":       ("EE3A58", 0.5),
    "gem_green":     ("36DB86", 0.5),
    "gem_blue":      ("3D9BFF", 0.5),
    "gem_white":     ("C8F6FF", 0.6),
    # gambler
    "glow_white":    ("FFF2D8", 1.6),
    "glow_red":      ("FF4D5E", 1.8),
    "glow_orange":   ("FF9A3C", 1.8),
    "glow_yellow":   ("FFE14D", 1.8),
    "glow_green":    ("5BEA7A", 1.8),
    "glow_cyan":     ("3FE6EE", 1.4),
    "glow_violet":   ("B061FF", 1.8),
    "die_white":     ("F4F0E6", 0),
})
RAINBOW = ["glow_red", "glow_orange", "glow_yellow", "glow_green", "glow_cyan", "glow_violet"]

# --------------------------------------------------------- emblem glyphs ---
GLYPHS = {
    "rune": {6: """
..##..
.####.
##..##
##..##
.####.
..##..""", 8: """
...##...
..#..#..
.#.##.#.
#.#..#.#
#.#..#.#
.#.##.#.
..#..#..
...##..."""},
    "tower": {6: """
#.##.#
######
.####.
.#..#.
.#..#.
.####.""", 8: """
#.#..#.#
########
.######.
.##..##.
.#....#.
.#.##.#.
.#.##.#.
.######."""},
    "artifact": {6: """
.####.
#....#
#.##.#
#.##.#
#....#
.####.""", 8: """
#..##..#
.#....#.
..####..
#.#..#.#
#.#..#.#
..####..
.#....#.
#..##..#"""},
    "gambler": {8: """
.######.
##....##
......##
....###.
...##...
...##...
........
...##..."""},
}

# ------------------------------------------------------------- families ---
FAMILIES = {
    "rune": dict(
        body="walnut", body_alts=["walnut_b", "walnut_dark"], vary=dict(cell=(64, 64, 2), brick=False, prob=0.5),
        trim="walnut_dark", band="steel", rivet="iron", corner="steel", corner_full=False,
        lid="barrel", lining="lining_rune", glow="rune_violet", seam="seam_violet", cube="rune_violet",
        plate="steel", light=(0.62, 0.32, 1.0)),
    "tower": dict(
        body="vault", body_alts=["vault_b", "vault_c"], vary=dict(cell=(4, 4, 2), brick=True, prob=0.55),
        trim="vault_dark", band="bronze", rivet="bronze_dark", corner="bronze", corner_full=False,
        lid="crenel", lining="lining_teal", glow="rune_teal", seam="seam_teal", cube="rune_teal",
        plate="bronze", light=(0.2, 1.0, 0.85)),
    "artifact": dict(
        body="amethyst", body_alts=["amethyst_b"], vary=dict(cell=(64, 64, 3), brick=False, prob=0.35),
        trim="amethyst_dark", band="marble_dark", rivet="marble", corner="marble", corner_full=True, lid_extra=1, cap="gold",
        plate_inner="amethyst_deep",
        lid="dome", lining="lining_gold", glow="glow_gold", seam="seam_gold", cube="glow_gold",
        plate="marble", light=(1.0, 0.8, 0.35)),
}

TIERS = {
    #     body W x D x H (incl. feet), lid height, bands (x offset, width), plate size
    "s": dict(W=12, D=10, BH=7, LH=5, bands=[(2, 1), (9, 1)], plate=4, caps=False, mega=False,
              cubes=1, gems=3, handles=False),
    "l": dict(W=16, D=12, BH=9, LH=7, bands=[(2, 2), (12, 2)], plate=8, caps=True, mega=False,
              cubes=2, gems=6, handles=True),
    "m": dict(W=20, D=14, BH=10, LH=8, bands=[(2, 2), (16, 2)], plate=10, caps=True, mega=True,
              cubes=3, gems=10, handles=True),
}

M = 3        # margin voxels around the footprint (bands, plate, handles stick out)
T = 2        # wall thickness
F = 1        # feet height
ZO = 6       # lid grid: z index of the lid's bottom (room for the plate hanging below)
HD = 2       # lid hollow depth (room for the loot heap)


# ---------------------------------------------------------- lid shapes ---
def h_barrel(xi, yi, W, D, LH):
    t = ((yi + 0.5) - D / 2) / (D / 2)
    return int(round(LH * (0.5 + 0.5 * math.sqrt(max(0.0, 1 - t * t)))))


def h_dome(xi, yi, W, D, LH):
    tx = ((xi + 0.5) - W / 2) / (W / 2)
    ty = ((yi + 0.5) - D / 2) / (D / 2)
    r2 = (tx * tx + ty * ty) / 2
    return int(round(LH * (0.35 + 0.65 * math.sqrt(max(0.0, 1 - r2)))))


def h_crenel(xi, yi, W, D, LH, merlon_x=True):
    edge = min(xi, W - 1 - xi, yi, D - 1 - yi)
    if edge >= 2:
        return LH - 3
    if edge == 1:
        return LH - 2
    # outer ring: merlons every other pair of voxels, corners always up
    if xi in (0, W - 1) and yi in (0, D - 1):
        return LH
    k = xi if yi in (0, D - 1) else yi
    return LH if (k // 2) % 2 == 0 else LH - 2


SHAPES = {"barrel": h_barrel, "dome": h_dome, "crenel": h_crenel}


# ------------------------------------------------------------- helpers ---
def shift(mask, dx=0, dy=0, dz=0):
    out = np.zeros_like(mask)
    sx, sy, sz = mask.shape
    xs = slice(max(0, dx), sx + min(0, dx))
    ys = slice(max(0, dy), sy + min(0, dy))
    zs = slice(max(0, dz), sz + min(0, dz))
    xs0 = slice(max(0, -dx), sx + min(0, -dx))
    ys0 = slice(max(0, -dy), sy + min(0, -dy))
    zs0 = slice(max(0, -dz), sz + min(0, -dz))
    out[xs, ys, zs] = mask[xs0, ys0, zs0]
    return out


def grow(mask, axes="xyz"):
    out = mask.copy()
    for a in axes:
        if a == "x":
            out |= shift(mask, dx=1) | shift(mask, dx=-1)
        elif a == "y":
            out |= shift(mask, dy=1) | shift(mask, dy=-1)
        elif a == "z":
            out |= shift(mask, dz=1) | shift(mask, dz=-1)
        elif a == "Z":           # up only
            out |= shift(mask, dz=1)
        elif a == "z-":          # down only
            out |= shift(mask, dz=-1)
    return out


def paint_mask(g, mask, mat):
    g.v[mask] = g.mid(mat)


def glyph_rows(text):
    return [r for r in text.strip("\n").split("\n")]


# ------------------------------------------------------------- builder ---
class Chest:
    def __init__(self, cid, family, tier, gambler=False, seed=1):
        self.id = cid
        self.fam = family
        self.tier = tier
        self.gambler = gambler
        self.rnd = random.Random(seed)
        t = dict(TIERS[tier])
        if gambler:
            t = dict(W=18, D=13, BH=9, LH=8, bands=[(3, 1), (14, 1)], plate=10, caps=True, mega=False,
                     cubes=3, gems=8, handles=True)
        self.t = t
        self.W, self.D, self.BH, self.LH = t["W"], t["D"], t["BH"], t["LH"]
        if not gambler:
            self.LH += FAMILIES[family].get("lid_extra", 0)
        self.X0 = self.Y0 = M
        self.X1, self.Y1 = self.X0 + self.W, self.Y0 + self.D
        self.F = FAMILIES[family] if not gambler else FAMILIES["rune"]

    # --- per-column family (gambler is three chests glued together) ---
    def fam_at(self, xi):
        if not self.gambler:
            return self.fam
        third = self.W / 3
        return ["tower", "rune", "artifact"][min(2, int(xi // third))]

    def lid_h(self, xi, yi):
        W, D, LH = self.W, self.D, self.LH
        if not self.gambler:
            return SHAPES[FAMILIES[self.fam]["lid"]](xi, yi, W, D, LH)
        f = self.fam_at(xi)
        third = W // 3
        if f == "tower":
            return h_crenel(xi, yi, third, D, LH - 1)
        if f == "rune":
            return h_barrel(xi, yi, W, D, LH)
        # dome over its own third
        return h_dome(xi - 2 * third, yi, W - 2 * third, D, LH + 1)

    def band_mat(self):
        return "gold" if self.t["mega"] else self.F["band"]

    def rivet_mat(self):
        return "gold_dark" if self.t["mega"] else self.F["rivet"]

    # ------------------------------------------------------------ body
    def build_body(self):
        W, D, BH = self.W, self.D, self.BH
        X0, Y0, X1, Y1 = self.X0, self.Y0, self.X1, self.Y1
        g = V.Grid(W + 2 * M, D + 2 * M, BH)
        for xi in range(W):
            f = FAMILIES[self.fam_at(xi)]
            g.box(X0 + xi, Y0, F, X0 + xi + 1, Y1, BH, f["body"])
        for fname in ({self.fam} if not self.gambler else {"tower", "rune", "artifact"}):
            f = FAMILIES[fname]
            g.vary(f["body"], f["body_alts"], seed=3, **f["vary"])
        # trims: plinth course and the course under the seam
        for xi in range(W):
            f = FAMILIES[self.fam_at(xi)]
            for z in (F, BH - 2):
                g.box(X0 + xi, Y0, z, X0 + xi + 1, Y0 + 1, z + 1, f["trim"])
                g.box(X0 + xi, Y1 - 1, z, X0 + xi + 1, Y1, z + 1, f["trim"])
            if xi in (0, W - 1):
                for z in (F, BH - 2):
                    g.box(X0 + xi, Y0, z, X0 + xi + 1, Y1, z + 1, f["trim"])
        # marble corner pillars (artifact)
        for xi in (0, W - 2):
            f = FAMILIES[self.fam_at(xi)]
            if f["corner_full"]:
                for y in (Y0, Y1 - 2):
                    g.box(X0 + xi, y, F, X0 + xi + 2, y + 2, BH, f["corner"])
        # feet
        foot = self.band_mat() if self.t["mega"] else FAMILIES[self.fam_at(0)]["trim"]
        for x in (X0, X1 - 2):
            for y in (Y0, Y1 - 2):
                g.box(x, y, 0, x + 2, y + 2, F, foot)
        # cavity + lining
        cav = np.zeros(g.v.shape, bool)
        cav[X0 + T:X1 - T, Y0 + T:Y1 - T, F + 2:BH] = True
        g.v[cav] = 0
        near = grow(grow(cav, "xy"), "z-") & (g.v != 0)
        lin = FAMILIES[self.fam_at(W // 2)]["lining"] if not self.gambler else "lining_rune"
        paint_mask(g, near, lin)
        # seam: the top course loses its outer skin, the inner skin glows (light leaking out)
        z = BH - 1
        g.ring(X0, Y0, z, X1, Y1, z + 1, None)
        if not self.gambler:
            g.ring(X0 + 1, Y0 + 1, z, X1 - 1, Y1 - 1, z + 1, self.F["seam"])
        else:
            ring = np.zeros(g.v.shape, bool)
            ring[X0 + 1:X1 - 1, Y0 + 1:Y1 - 1, z] = True
            ring[X0 + 2:X1 - 2, Y0 + 2:Y1 - 2, z] = False
            for x, y in zip(*np.nonzero(ring[:, :, z])):
                k = (x - X0) + (y - Y0)
                g.set(x, y, z, RAINBOW[(k // 3) % len(RAINBOW)])
        bm = self.band_mat()
        # bands front/back with rivets
        for bx, bw in self.t["bands"]:
            g.box(X0 + bx, Y0 - 1, F, X0 + bx + bw, Y0, BH - 1, bm)
            g.box(X0 + bx, Y1, F, X0 + bx + bw, Y1 + 1, BH - 1, bm)
            if bw > 1:
                for zr in (F + 1, BH - 3):
                    g.set(X0 + bx + bw // 2, Y0 - 1, zr, self.rivet_mat())
        # corner caps (wrap the corner, proud by one)
        if self.t["caps"]:
            cm = "gold" if self.t["mega"] else FAMILIES[self.fam_at(0)].get("cap", FAMILIES[self.fam_at(0)]["corner"])
            for x in (X0 - 1, X1 - 1):
                for y in (Y0 - 1, Y1 - 1):
                    for z0, z1 in ((F, F + 2), (BH - 3, BH - 1)):
                        g.box(x, y, z0, x + 2, y + 2, z1, cm)
            # hollow the caps' inner corner so the wood still shows between them
        # side handles
        if self.t["handles"]:
            cy = Y0 + D // 2
            zc = (F + BH) // 2
            for side, xs in ((-1, X0 - 1), (1, X1)):
                g.box(xs, cy - 2, zc, xs + 1, cy - 1, zc + 2, bm)
                g.box(xs, cy + 1, zc, xs + 1, cy + 2, zc + 2, bm)
                xo = xs - 1 if side < 0 else xs + 1
                g.box(xo, cy - 2, zc - 1, xo + 1, cy + 2, zc, bm)
                g.box(xo, cy - 2, zc - 1, xo + 1, cy - 1, zc + 1, bm)
                g.box(xo, cy + 1, zc - 1, xo + 1, cy + 2, zc + 1, bm)
        # lock catch under the lid plate
        P = self.t["plate"]
        down = getattr(self, "plate_down", P // 2)
        cx = X0 + W // 2
        catch_z = BH - down - 1
        g.box(cx - 1, Y0 - 1, catch_z - 1, cx + 1, Y0, catch_z, self.plate_frame())
        self.body_grid = g
        self.cavity = cav
        return g

    def plate_frame(self):
        if self.t["mega"] or self.gambler or self.t["plate"] >= 8:
            return "gold"
        return self.F["plate"]

    # ------------------------------------------------------------ lid
    def build_lid(self):
        W, D, LH = self.W, self.D, self.LH
        X0, Y0, X1, Y1 = self.X0, self.Y0, self.X1, self.Y1
        top_extra = 14
        g = V.Grid(W + 2 * M, D + 2 * M, ZO + LH + top_extra)
        hmap = np.zeros((W, D), int)
        for xi in range(W):
            f = FAMILIES[self.fam_at(xi)]
            for yi in range(D):
                h = self.lid_h(xi, yi)
                hmap[xi, yi] = h
                g.box(X0 + xi, Y0 + yi, ZO, X0 + xi + 1, Y0 + yi + 1, ZO + h, f["body"])
        self.hmap = hmap
        for fname in ({self.fam} if not self.gambler else {"tower", "rune", "artifact"}):
            f = FAMILIES[fname]
            vv = dict(f["vary"])
            if f["lid"] == "barrel":       # staves run front-to-back over the curve
                vv["cell"] = (2, 64, 64)
            g.vary(f["body"], f["body_alts"], seed=9, **vv)
        # rim course
        for xi in range(W):
            f = FAMILIES[self.fam_at(xi)]
            g.box(X0 + xi, Y0, ZO, X0 + xi + 1, Y0 + 1, ZO + 1, f["trim"])
            g.box(X0 + xi, Y1 - 1, ZO, X0 + xi + 1, Y1, ZO + 1, f["trim"])
        for x in (X0, X1 - 1):
            g.box(x, Y0, ZO, x + 1, Y1, ZO + 1, FAMILIES[self.fam_at(x - X0)]["trim"])
        # marble corner pillars continue on the lid (artifact)
        for xi in (0, W - 2):
            f = FAMILIES[self.fam_at(xi)]
            if f["corner_full"]:
                for yi in (0, D - 2):
                    hc = int(hmap[xi:xi + 2, yi:yi + 2].min())
                    g.box(X0 + xi, Y0 + yi, ZO, X0 + xi + 2, Y0 + yi + 2, ZO + hc, f["corner"])
        solid = g.v != 0
        # hollow underside for the loot heap, lined
        hol = np.zeros(g.v.shape, bool)
        for xi in range(T, W - T):
            for yi in range(T, D - T):
                d = min(HD, int(hmap[xi, yi]) - 2)
                if d > 0:
                    hol[X0 + xi, Y0 + yi, ZO:ZO + d] = True
        self.lid_hollow = hol
        g.v[hol] = 0
        lin = "lining_rune" if self.gambler else self.F["lining"]
        near = grow(grow(hol, "xy"), "Z") & (g.v != 0)
        paint_mask(g, near, lin)
        # bands: one voxel proud all over the lid's profile
        bm = self.band_mat()
        for bx, bw in self.t["bands"]:
            xs = slice(X0 + bx, X0 + bx + bw)
            s = solid[xs]
            grown = s | shift(s, dy=1) | shift(s, dy=-1) | shift(s, dz=1)
            ring = grown & ~s
            ring[:, :, :ZO] = False
            if FAMILIES[self.fam_at(bx)]["lid"] == "crenel":     # stop at the parapet, merlons stay stone
                ring[:, :, ZO + self.LH - 1:] = False
            sub = g.v[xs]
            sub[ring] = g.mid(bm)
            g.v[xs] = sub
            # rivets on the front of the lid band
            if bw == 2:
                g.set(X0 + bx + 1, Y0 - 1, ZO + 1, self.rivet_mat())
        # lid corner caps
        if self.t["caps"]:
            cm = "gold" if self.t["mega"] else FAMILIES[self.fam_at(0)].get("cap", FAMILIES[self.fam_at(0)]["corner"])
            for x, xi in ((X0 - 1, 0), (X1 - 1, W - 1)):
                for y, yi in ((Y0 - 1, 0), (Y1 - 1, D - 1)):
                    hc = min(2, int(hmap[xi, yi]))
                    g.box(x, y, ZO, x + 2, y + 2, ZO + hc, cm)
        # emblem plate: hangs from the lid over the seam (it is the lock hasp)
        self.build_plate(g)
        # mega crown / tower ornament on top
        if self.t["mega"]:
            if self.fam == "tower":
                self.build_tower_top(g)
            else:
                self.build_crown(g)
        self.lid_grid = g
        return g

    def build_plate(self, g):
        P = self.t["plate"]
        X0, Y0 = self.X0, self.Y0
        cx = X0 + self.W // 2
        # how far up the lid front the plate can go (front face height at plate columns)
        front = int(min(self.hmap[self.W // 2 - P // 2:self.W // 2 + P // 2, 0]))
        up = min(P // 2, front)
        down = P - up                      # the rest hangs down over the body
        self.plate_down = down
        x0, x1 = cx - P // 2, cx + P // 2
        z0, z1 = ZO - down, ZO + up
        frame = self.plate_frame()
        fam = "gambler" if self.gambler else self.fam
        glow = "glow_white" if self.gambler else self.F["glow"]
        if P == 4:          # small: plain plate with a glowing keyhole
            g.box(x0, Y0 - 1, z0, x1, Y0, z1, frame)
            g.box(cx - 1, Y0 - 1, z0 + 1, cx + 1, Y0, z0 + 3, glow)
            g.box(cx - 1, Y0 - 2, z1 - 1, cx + 1, Y0 - 1, z1, self.rivet_mat())
            return
        # framed emblem: one plate at Y0-1, frame flush with it (a raised frame hid the glyph's
        # top row and right column from the iso camera), glyph glows
        inner = "plate_inner" if self.gambler else self.F.get("plate_inner", "plate_inner")
        g.box(x0, Y0 - 1, z0, x1, Y0, z1, inner)
        for z in range(z0, z1):
            for x in range(x0, x1):
                if x in (x0, x1 - 1) or z in (z0, z1 - 1):
                    g.box(x, Y0 - 1, z, x + 1, Y0, z + 1, frame)
        n = P - 2
        rows = glyph_rows(GLYPHS[fam][n])
        ztop = z1 - 2
        for r, line in enumerate(rows):
            for c, ch in enumerate(line):
                if ch == "#":
                    g.set(x0 + 1 + c, Y0 - 1, ztop - r, glow)
        if self.t["mega"] or self.gambler:
            # gem studs on the frame corners and a keyhole tab below
            for x in (x0, x1 - 1):
                for z in (z0, z1 - 1):
                    g.set(x, Y0 - 2, z, "gem_red" if not self.gambler else "gem_blue")
        g.box(cx - 1, Y0 - 2, z0 - 1, cx + 1, Y0 - 1, z0 + 1, frame)
        g.box(cx - 1, Y0 - 2, z0 - 1, cx + 1, Y0 - 1, z0, "iron")

    def top_z(self, xi, yi):
        return ZO + int(self.hmap[xi, yi])

    def build_crown(self, g):
        W, D = self.W, self.D
        X0, Y0 = self.X0, self.Y0
        size = 8 if self.fam == "artifact" else 6
        cxi, cyi = W // 2, D // 2
        xs = range(cxi - size // 2, cxi + size // 2)
        ys = range(cyi - size // 2, cyi + size // 2)
        zc = max(self.top_z(x, y) for x in xs for y in ys)
        for xi in xs:
            for yi in ys:
                edge = xi in (xs[0], xs[-1]) or yi in (ys[0], ys[-1])
                base = self.top_z(xi, yi)
                if edge:
                    g.box(X0 + xi, Y0 + yi, base, X0 + xi + 1, Y0 + yi + 1, zc + 2, "gold")
                else:
                    g.box(X0 + xi, Y0 + yi, base, X0 + xi + 1, Y0 + yi + 1, zc, "gold_dark")
        # crown points: corners and middles, 2 voxels up
        pts = [(xs[0], ys[0]), (xs[-1], ys[0]), (xs[0], ys[-1]), (xs[-1], ys[-1])]
        mid = size // 2
        pts += [(xs[0] + mid - 1, ys[0]), (xs[0] + mid, ys[0]), (xs[0] + mid - 1, ys[-1]), (xs[0] + mid, ys[-1]),
                (xs[0], ys[0] + mid - 1), (xs[0], ys[0] + mid), (xs[-1], ys[0] + mid - 1), (xs[-1], ys[0] + mid)]
        for xi, yi in pts:
            g.box(X0 + xi, Y0 + yi, zc + 2, X0 + xi + 1, Y0 + yi + 1, zc + 4, "gold")
        # gems in the crown band
        g.set(X0 + xs[0] + mid - 1, Y0 + ys[0] - 0, zc + 1, "gem_red")
        g.set(X0 + xs[0] + mid, Y0 + ys[0] - 0, zc + 1, "gem_red")
        g.set(X0 + xs[0], Y0 + ys[0] + mid, zc + 1, "gem_blue")
        g.set(X0 + xs[-1], Y0 + ys[0] + mid - 1, zc + 1, "gem_green")
        self.crown_top = zc + 4
        self.crown_centre = (X0 + cxi, Y0 + cyi)

    def build_tower_top(self, g):
        """Tiny blue-roofed castle tower on the mega strongbox lid."""
        X0, Y0 = self.X0, self.Y0
        cxi, cyi = self.W // 2, self.D // 2
        x0, y0 = X0 + cxi - 3, Y0 + cyi - 3
        base = max(self.top_z(x, y) for x in range(cxi - 3, cxi + 3) for y in range(cyi - 3, cyi + 3))
        # bronze plinth
        g.box(x0, y0, base - 1, x0 + 6, y0 + 6, base, "bronze")
        for x in range(cxi - 3, cxi + 3):
            for y in range(cyi - 3, cyi + 3):
                g.box(X0 + x, Y0 + y, self.top_z(x, y), X0 + x + 1, Y0 + y + 1, base, "bronze")
        # tower body 4x4
        tx0, ty0 = x0 + 1, y0 + 1
        g.box(tx0, ty0, base, tx0 + 4, ty0 + 4, base + 6, "cream")
        g.vary("cream", ["cream_b", "cream_c"], cell=(2, 2, 1), seed=4, prob=0.5, brick=True)
        g.box(tx0 + 1, ty0, base + 2, tx0 + 3, ty0 + 1, base + 4, "window_warm")   # glowing window
        g.box(tx0 + 1, ty0 - 1, base + 1, tx0 + 3, ty0, base + 2, "marble")       # sill
        # parapet with merlons, then blue roof
        g.box(tx0 - 1, ty0 - 1, base + 6, tx0 + 5, ty0 + 5, base + 7, "cream_dark")
        for x in range(6):
            for y in range(6):
                if (x in (0, 5) or y in (0, 5)) and (x + y) % 2 == 0:
                    g.set(tx0 - 1 + x, ty0 - 1 + y, base + 7, "cream_dark")
        g.box(tx0, ty0, base + 7, tx0 + 4, ty0 + 4, base + 9, "royal")
        g.box(tx0 + 1, ty0 + 1, base + 9, tx0 + 3, ty0 + 3, base + 11, "royal_dark")
        g.set(tx0 + 1, ty0 + 1, base + 11, "gold")
        g.box(tx0 + 2, ty0 + 2, base + 11, tx0 + 3, ty0 + 3, base + 12, "rune_teal")

    # ------------------------------------------------------------ loot
    def build_loot(self):
        W, D, BH = self.W, self.D, self.BH
        iw, idp = W - 2 * T, D - 2 * T
        CD = BH - (F + 2)            # cavity depth in voxels
        g = V.Grid(iw, idp, CD + HD + 2)
        rnd = self.rnd
        allowed = np.zeros((iw, idp), int)
        tops = np.zeros((iw, idp), int)
        for x in range(iw):
            for y in range(idp):
                hd = int(self.lid_hollow[self.X0 + T + x, self.Y0 + T + y, ZO:ZO + HD].sum())
                allowed[x, y] = CD - 1 + hd
                rx = ((x + 0.5) - iw / 2) / (iw / 2)
                ry = ((y + 0.5) - idp / 2) / (idp / 2)
                r = min(1.0, math.sqrt(0.5 * (rx * rx + ry * ry)) * 1.15)
                h = (CD - 3) + 3.2 * (1 - r * r) + rnd.uniform(-0.4, 0.4)
                top = int(min(round(h), allowed[x, y] - 1, CD))
                tops[x, y] = top
                for z in range(top + 1):
                    g.set(x, y, z, rnd.choice(["coin", "coin_b", "coin_c", "coin"]))
        # rune cubes (2x2x2) half sunk into the heap near the middle
        cube = "glow_white" if self.gambler else self.F["cube"]
        spots = [(iw // 2 - 3, idp // 2 - 1), (iw // 2 + 1, idp // 2), (iw // 2 - 1, idp // 2 - 3),
                 (iw // 2 + 2, idp // 2 - 3)]
        placed = 0
        for (x, y) in spots:
            if placed >= self.t["cubes"]:
                break
            x = max(0, min(iw - 2, x)); y = max(0, min(idp - 2, y))
            zt = int(tops[x:x + 2, y:y + 2].max())
            z0 = zt
            if z0 + 1 <= int(allowed[x:x + 2, y:y + 2].min()):
                c = RAINBOW[placed * 2 % 6] if self.gambler else cube
                g.box(x, y, z0, x + 2, y + 2, z0 + 2, c)
                g.box(x, y, 0, x + 2, y + 2, z0, "coin_b")
                tops[x:x + 2, y:y + 2] = z0 + 1
                placed += 1
        # gems sitting on the heap
        gems = ["gem_red", "gem_green", "gem_blue", "gem_white"]
        n = 0
        tries = 0
        while n < self.t["gems"] and tries < 400:
            tries += 1
            x, y = rnd.randrange(iw), rnd.randrange(idp)
            z = int(tops[x, y]) + 1
            if z > allowed[x, y] or g.v[x, y, z] != 0:
                continue
            if g.names[g.v[x, y, z - 1]] not in ("coin", "coin_b", "coin_c"):
                continue
            g.set(x, y, z, gems[n % 4])
            tops[x, y] = z
            n += 1
        if self.t["mega"] or self.gambler:   # one big white gem in the middle
            x, y = iw // 2 - 1, idp // 2 + 1
            z = int(tops[x:x + 2, y:y + 2].max())
            if z + 1 <= int(allowed[x:x + 2, y:y + 2].min()):
                g.box(x, y, z, x + 2, y + 2, z + 2, "gem_white")
        self.loot_grid = g
        self.CD = CD
        return g

    # -------------------------------------------------------- ornament
    def build_ornament(self):
        if self.fam == "rune" and self.t["mega"] and not self.gambler:
            g = V.Grid(5, 5, 9)
            layers = [(1, "c"), (3, "+"), (3, "#"), (5, "+"), (3, "#"), (3, "#"), (3, "+"), (1, "c")]
            for z, (s, kind) in enumerate(layers):
                o = (5 - s) // 2
                for x in range(s):
                    for y in range(s):
                        if kind == "+" and s > 1 and (x in (0, s - 1) and y in (0, s - 1)):
                            continue
                        g.set(o + x, o + y, z, "crystal_violet")
            g.box(2, 2, 2, 3, 3, 6, "rune_violet")
            g.box(2, 1, 3, 3, 2, 5, "rune_violet")      # glowing seam on the front facet
            return g, 0
        if self.fam == "artifact" and self.t["mega"]:
            g = V.Grid(5, 5, 5)
            for x in range(5):
                for y in range(5):
                    for z in range(5):
                        if (x - 2) ** 2 + (y - 2) ** 2 + (z - 2) ** 2 <= 5:
                            g.set(x, y, z, "orb_light")
            return g, 0
        if self.gambler:
            g = V.Grid(5, 5, 5)
            g.box(0, 0, 0, 5, 5, 5, "die_white")
            for (x, z) in ((1, 3), (2, 2), (3, 1)):       # front: 3
                g.set(x, 0, z, "iron")
            for (y, z) in ((1, 1), (3, 3)):                # side: 2
                g.set(4, y, z, "iron")
            for (x, y) in ((1, 1), (2, 2), (3, 3)):        # top: 3
                g.set(x, y, 4, "glow_red")
            return g, 2
        return None, 0

    # --------------------------------------------------------- objects
    def build(self):
        self.build_lid()       # first: it decides how far the emblem plate hangs down
        self.build_body()
        self.build_loot()
        self.check_overlap()
        cid = self.id
        X0, Y0, X1, Y1 = self.X0, self.Y0, self.X1, self.Y1
        W, D = self.W, self.D
        body = V.grid_to_object(self.body_grid, cid, pivot_xy=(X0 + W / 2, Y0 + D / 2, 0))
        lid = V.grid_to_object(self.lid_grid, cid + "_lid", pivot_xy=(X0 + W / 2, Y1, ZO))
        lid.parent = body
        lid.location = (0, (D / 2) * V.VOXEL, self.BH * V.VOXEL)
        iw, idp = W - 2 * T, D - 2 * T
        loot = V.grid_to_object(self.loot_grid, cid + "_loot", pivot_xy=(iw / 2, idp / 2, 0))
        loot.parent = body
        loot.location = (0, 0, (F + 2) * V.VOXEL)
        objs = [body, lid, loot]
        og, raise_ = self.build_ornament()
        orn = None
        if og is not None:
            orn = V.grid_to_object(og, cid + "_ornament", pivot_xy=(2.5, 2.5, 0))
            orn.parent = body
            top = getattr(self, "crown_top", ZO + int(self.hmap.max()))
            gap = 1
            zl = (top - ZO) + gap + raise_ if self.fam != "artifact" else (top - ZO) - 3
            orn.location = (0, 0, (self.BH + zl) * V.VOXEL)
            objs.append(orn)
        self.objs = dict(body=body, lid=lid, loot=loot, orn=orn)
        self.rest = {k: (o.location.copy(), o.rotation_euler.copy(), o.scale.copy()) for k, o in self.objs.items() if o}
        return objs

    def check_overlap(self):
        """Closed pose: body, lid and loot voxels must never share a cell."""
        b = self.body_grid.v != 0
        lid = self.lid_grid.v != 0
        loot = self.loot_grid.v != 0
        sx, sy, _ = b.shape
        H = self.BH + lid.shape[2] - ZO + 2
        occ = np.zeros((sx, sy, H + ZO), np.int8)
        off = ZO   # world z index offset so the hanging plate (negative z) fits
        occ[:, :, off:off + self.BH] += b
        occ[:, :, off + self.BH - ZO: off + self.BH - ZO + lid.shape[2]] += lid
        lx, ly, lz = loot.shape
        z0 = off + F + 2
        occ[self.X0 + T:self.X0 + T + lx, self.Y0 + T:self.Y0 + T + ly, z0:z0 + lz] += loot
        bad = int((occ > 1).sum())
        if bad:
            raise RuntimeError(f"{self.id}: {bad} overlapping voxels in the closed pose")

    # ------------------------------------------------------- poses/anim
    def pose(self, lid_deg=0.0, loot_up=0.0, orn_up=0.0, orn_rot=0.0, body_rot=0.0, body_scale=(1, 1, 1)):
        o = self.objs
        loc, rot, sc = self.rest["body"]
        o["body"].rotation_euler = (0, 0, math.radians(body_rot))
        o["body"].scale = body_scale
        o["lid"].rotation_euler = (math.radians(lid_deg), 0, 0)
        l0 = self.rest["loot"][0]
        o["loot"].location = (l0.x, l0.y, l0.z + loot_up * V.VOXEL)
        o["loot"].scale = (1, 1, 1)
        if o["orn"]:
            r0 = self.rest["orn"][0]
            o["orn"].location = (r0.x, r0.y, r0.z + orn_up * V.VOXEL)
            o["orn"].rotation_euler = (0, 0, math.radians(orn_rot))

    def make_animations(self):
        o = self.objs
        sc = bpy.context.scene
        sc.render.fps = FPS
        V0 = V.VOXEL
        lz = self.rest["loot"][0].z
        oz = self.rest["orn"][0].z if o["orn"] else 0
        # (object key, data path, [(frame, value), ...])
        def rot_x(frames):
            return [(f, (math.radians(d), 0, 0)) for f, d in frames]

        def rot_z(frames):
            return [(f, (0, 0, math.radians(d))) for f, d in frames]

        def up(z0, frames):
            return [(f, (0, 0, z0 + v * V0)) for f, v in frames]

        def sc3(frames):
            return [(f, v) for f, v in frames]

        S = (1, 1, 1)
        anims = {
            "closed": dict(
                body_rot=rot_z([(0, 0), (1, 0)]), body_scale=sc3([(0, S), (1, S)]),
                lid=rot_x([(0, 0), (1, 0)]), loot=up(lz, [(0, 0), (1, 0)]), loot_scale=sc3([(0, S), (1, S)]),
                orn=up(oz, [(0, 0), (1, 0)]), orn_rot=rot_z([(0, 0), (1, 0)])),
            "opened": dict(
                body_rot=rot_z([(0, 0), (1, 0)]), body_scale=sc3([(0, S), (1, S)]),
                lid=rot_x([(0, OPEN_DEG), (1, OPEN_DEG)]), loot=up(lz, [(0, 1.5), (1, 1.5)]),
                loot_scale=sc3([(0, S), (1, S)]),
                orn=up(oz, [(0, 3), (1, 3)]), orn_rot=rot_z([(0, 0), (1, 0)])),
            "open": dict(
                # anticipation: the chest rattles, the lid strains against the lock
                body_rot=rot_z([(0, 0), (2, 2.5), (4, -2.5), (6, 2), (8, -1.5), (10, 0), (36, 0)]),
                body_scale=sc3([(0, S), (9, S), (11, (1.05, 1.05, 0.93)), (15, (0.98, 0.98, 1.04)),
                                (19, S), (36, S)]),
                lid=rot_x([(0, 0), (2, -4), (4, -1), (6, -5), (8, -1), (10, -2),
                           (12, -8), (18, OPEN_DEG - 10), (22, OPEN_DEG + 7), (26, OPEN_DEG - 3),
                           (30, OPEN_DEG), (36, OPEN_DEG)]),
                loot=up(lz, [(0, 0), (12, 0), (19, 3), (25, 1), (29, 1.5), (36, 1.5)]),
                loot_scale=sc3([(0, S), (12, S), (19, (1.06, 1.06, 1.1)), (25, (0.99, 0.99, 0.97)),
                                (29, S), (36, S)]),
                orn=up(oz, [(0, 0), (12, 0), (21, 4.5), (28, 2.6), (32, 3), (36, 3)]),
                orn_rot=rot_z([(0, 0), (12, 0), (36, 360)])),
            "close": dict(
                body_rot=rot_z([(0, 0), (24, 0)]),
                body_scale=sc3([(0, S), (13, S), (14, (1.05, 1.05, 0.92)), (18, (0.98, 0.98, 1.03)),
                                (22, S), (24, S)]),
                lid=rot_x([(0, OPEN_DEG), (4, OPEN_DEG - 6), (13, 0), (16, -6), (19, 0), (24, 0)]),
                loot=up(lz, [(0, 1.5), (10, 0), (24, 0)]), loot_scale=sc3([(0, S), (24, S)]),
                orn=up(oz, [(0, 3), (14, 0), (17, 0.5), (20, 0), (24, 0)]), orn_rot=rot_z([(0, 0), (24, 0)])),
            "idle": dict(
                # 2 s loop: a breath, then the lid rattles once as if something inside wants out
                body_rot=rot_z([(0, 0), (34, 0), (36, 1.2), (38, -1.2), (40, 0.8), (42, 0), (60, 0)]),
                body_scale=sc3([(0, S), (15, (1.01, 1.01, 1.015)), (30, S), (60, S)]),
                lid=rot_x([(0, 0), (34, 0), (36, -3), (38, 0), (40, -2), (42, 0), (60, 0)]),
                loot=up(lz, [(0, 0), (60, 0)]), loot_scale=sc3([(0, S), (60, S)]),
                orn=up(oz, [(0, 0), (15, 0.8), (30, 0), (45, 0.8), (60, 0)]),
                orn_rot=rot_z([(0, 0), (60, 180 if self.fam == "artifact" else 360)])),
        }
        chans = [("body", "rotation_euler", "body_rot"), ("body", "scale", "body_scale"),
                 ("lid", "rotation_euler", "lid"), ("loot", "location", "loot"), ("loot", "scale", "loot_scale"),
                 ("orn", "location", "orn"), ("orn", "rotation_euler", "orn_rot")]
        for name, spec in anims.items():
            act = bpy.data.actions.new(name)
            used = []
            for ok, path, key in chans:
                ob = o[ok]
                if ob is None:
                    continue
                ad = ob.animation_data or ob.animation_data_create()
                if ad.action is not act:
                    ad.action = act
                for f, val in spec[key]:
                    setattr(ob, path, val)
                    ob.keyframe_insert(path, frame=f)
                if ob not in used:
                    used.append(ob)
            for ob in used:
                ad = ob.animation_data
                slot = ad.action_slot
                tr = ad.nla_tracks.new()
                tr.name = name
                st = tr.strips.new(name, 0, act)
                st.action_slot = slot
                ad.action = None
        # idle and open: smooth loop / clean ease on the lid
        self.pose()

    # --------------------------------------------------------- output
    def export(self, out_dir):
        objs = [o for o in self.objs.values() if o]
        path = os.path.join(out_dir, f"{self.id}.glb")
        bpy.ops.object.select_all(action="DESELECT")
        for ob in objs:
            ob.select_set(True)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                                  export_apply=True, export_animations=True, export_animation_mode="ACTIONS",
                                  export_force_sampling=True, export_optimize_animation_size=False,
                                  export_optimize_animation_keep_anim_object=True)
        return path


# ------------------------------------------------------------- render ---
def _cleanup_render_objects():
    for ob in list(bpy.data.objects):
        if ob.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(ob)


def render(chest, path, opened, res=None, samples=None):
    res = res or int(os.environ.get("CHEST_RES", 1024))
    samples = samples or int(os.environ.get("CHEST_SPP", 80))
    objs = [o for o in chest.objs.values() if o]
    extra = None
    if opened:
        # a warm light inside the chest so the loot glows when it opens (render only, not exported)
        ld = bpy.data.lights.new("Inner", "POINT")
        ld.energy = 6 + 4 * ["s", "l", "m"].index(chest.tier if not chest.gambler else "l")
        ld.color = (1.0, 0.85, 0.45) if not chest.gambler else (1, 0.9, 0.7)
        ld.shadow_soft_size = 0.3
        extra = bpy.data.objects.new("Inner", ld)
        bpy.context.scene.collection.objects.link(extra)
        extra.location = (0, 0, (chest.BH + 2.5) * V.VOXEL)
    V.render_iso(path, objs, res=res, samples=samples)
    _cleanup_render_objects()


def make_chest(cid, family, tier, out_dir, gambler=False, seed=1, do_render=True):
    V.reset_scene()
    ch = Chest(cid, family, tier, gambler=gambler, seed=seed)
    objs = ch.build()
    q, t = V.stats(objs)
    print(f"[{cid}] faces={q} tris={t}")
    os.makedirs(out_dir, exist_ok=True)
    if do_render:
        ch.pose()
        render(ch, os.path.join(out_dir, f"{cid}_closed.png"), opened=False)
        ch.pose(lid_deg=OPEN_DEG, loot_up=1.5, orn_up=3)
        render(ch, os.path.join(out_dir, f"{cid}_open.png"), opened=True)
        ch.pose()
    ch.make_animations()
    ch.export(out_dir)
    return ch, t
