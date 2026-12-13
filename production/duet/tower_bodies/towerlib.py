"""RuneCraft tower-body toolkit (Blender 5.x Python, headless via `pip install bpy`).

Grid: one map tile = 50 x 50 voxels; z up; voxel layer k spans [k, k+1).
Coordinates used by the shape helpers are measured from the tile centre in voxel
units (X, Y = voxel centre - 25 -> -24.5 .. 24.5; Z = layer centre k + 0.5).

Every part is forced to four-fold symmetry: `put()` stamps a mask together with
its 90/180/270 degree copies (and, with sym="d4", its diagonal mirrors).
`check_c4()` proves it on the finished grid.

Export scale: 1 tile = 1 m in Godot  ->  VS = 0.02 m per voxel
(the prompt file's 0.04 world units per voxel = 2 units per tile, halved).
Pivot of the body = tile centre on the ground.  Separate parts (idle, halo, gems)
get their own node with the origin at their pivot.
"""
import math
import os
import random

import numpy as np

N = 50              # voxels per tile edge
HMAX = 57           # layers 0..56 (z <= 56)
VS = 0.02           # metres per voxel (50 voxels = 1 m tile)
IDLE_Z = 28         # idle part turns around (0, 0, 28)
GEM_XY = 20         # gem centre at (+-20, +-20); +-21 would push the socket past the 44-voxel footprint
GEM_Z = 7           # gem centre height
RUNE_Z = 61         # rune centre (preview only)

_c = np.arange(N) - 24.5
X2, Y2 = np.meshgrid(_c, _c, indexing="ij")
R2 = np.sqrt(X2 ** 2 + Y2 ** 2)
AX, AY = np.abs(X2), np.abs(Y2)
CHEB = np.maximum(AX, AY)            # square distance
MANH = AX + AY                       # diamond distance
# 2x2 cell centres (cells pair voxels symmetrically about the tile centre) so round
# shapes are built from chunky 2-voxel blocks, never 1-voxel steps
_cc = ((np.arange(N) + 1) // 2) * 2 - 25.0
XC2, YC2 = np.meshgrid(_cc, _cc, indexing="ij")
RC2 = np.sqrt(XC2 ** 2 + YC2 ** 2)

# ------------------------------------------------------------------ palette --
# name: (hex, emission)
PALETTE = {
    "cream": ("E9DCC0", 0), "cream_b": ("E0D0B0", 0), "cream_c": ("F1E6CE", 0),
    "cream_dark": ("CDB994", 0),
    "wgrey": ("A49B8F", 0), "wgrey_b": ("978E82", 0), "wgrey_c": ("B0A89C", 0),
    "wgrey_dark": ("7E766C", 0), "wgrey_light": ("C3BCB0", 0),
    "iron": ("3A3B44", 0), "iron_b": ("44464F", 0), "iron_light": ("5A5D6A", 0),
    "steel": ("8E95A3", 0), "steel_light": ("B6BCC8", 0),
    "oak": ("8C5C34", 0), "oak_b": ("7E5130", 0), "oak_dark": ("664226", 0),
    "oak_light": ("A8763F", 0),
    "gold": ("F2C14E", 0), "gold_dark": ("C9962E", 0),
    "bronze": ("B98A45", 0), "bronze_dark": ("8E6430", 0),
    "slate": ("454B59", 0), "slate_b": ("3C4250", 0), "slate_dark": ("2F3440", 0),
    "night": ("2E3A63", 0), "night_b": ("273257", 0), "night_light": ("3E4D7C", 0),
    "teal": ("3FA39A", 0), "teal_dark": ("2E7F78", 0),
    "leather": ("B88A5A", 0), "leather_dark": ("96683E", 0),
    "redbrown": ("8E3F2C", 0), "rope": ("C9A878", 0),
    "copper": ("C27A48", 0), "copper_dark": ("9B5A32", 0),
    "water": ("4FA3E0", 0), "water_light": ("7CC2F0", 0),
    "glass_blue": ("7FC4F5", 0.25), "glass_blue_dark": ("3F7FC8", 0),
    "blood": ("A8303A", 0),
    "pupil": ("1E2433", 0),
    "magnet_red": ("C8463E", 0), "silver": ("D5D9E0", 0),
    "rose_glow": ("FF7FA6", 1.4), "amber_glow": ("FFB347", 1.8),
    "crack_glow": ("BFE3FF", 1.6), "violet_glow": ("B57BFF", 1.5),
    "ember": ("FF8A3D", 1.6),
    "rune_preview": ("D9D2F0", 0.9),
    # rarity accents (plain + glowing)
    "acc_common": ("8B909C", 0), "glow_common": ("B4B9C6", 0.9),
    "acc_uncommon": ("58C153", 0), "glow_uncommon": ("58C153", 1.4),
    "acc_rare": ("3B95EA", 0), "glow_rare": ("3B95EA", 1.5),
    "acc_epic": ("A35EE9", 0), "glow_epic": ("A35EE9", 1.5),
    "acc_legendary": ("E9A12B", 0), "glow_legendary": ("E9A12B", 1.6),
}

STONE_VARY = {
    "cream": ["cream_b", "cream_c"], "wgrey": ["wgrey_b", "wgrey_c"],
    "iron": ["iron_b"], "oak": ["oak_b"], "slate": ["slate_b"], "night": ["night_b"],
}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgb(h):
    return tuple(srgb_to_linear(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4))


# ------------------------------------------------------------------- grids --
class Part:
    """Voxel grid for one part (body, idle, halo, gem) in tile coordinates."""

    def __init__(self, name, sym="c4", pivot=None, copies=1):
        self.name = name
        self.sym = sym              # default symmetry for put/paint
        self.pivot = pivot          # anim parts: hinge point (voxel units, tile centre)
        self.copies = copies        # anim parts: 4 = this piece plus 3 copies at 90 deg
        self.v = np.zeros((N, N, HMAX), dtype=np.int16)
        self.names = [None]

    def mid(self, mat):
        if mat not in self.names:
            self.names.append(mat)
        return self.names.index(mat)

    def put(self, mask, mat, sym="default"):
        """Paint mask (bool N x N x HMAX) with mat; mat=None clears."""
        m = sym_mask(mask, self.sym if sym == "default" else sym)
        self.v[m] = 0 if mat is None else self.mid(mat)

    def paint(self, mask, mat, sym="default"):
        """Recolour only voxels that are already solid."""
        m = sym_mask(mask, self.sym if sym == "default" else sym) & (self.v != 0)
        self.v[m] = self.mid(mat)

    def vary(self, base, alts=None, cell=(4, 4, 3), seed=1, prob=0.4):
        """Block-sized shade variation that keeps C4 symmetry (cells keyed in a
        rotation-invariant way)."""
        alts = alts or STONE_VARY.get(base)
        if not alts or base not in self.names:
            return
        rnd = random.Random(seed)
        b = self.mid(base)
        ids = [self.mid(a) for a in alts]
        cx, cy, cz = cell
        choice = {}
        xs, ys, zs = np.nonzero(self.v == b)
        for x, y, z in zip(xs, ys, zs):
            # canonical quadrant coordinates -> same choice in all four rotations
            u, w = x - 24.5, y - 24.5
            for _ in range(4):
                if u > 0 and w >= 0:
                    break
                u, w = -w, u
            course = z // cz
            off = cx // 2 if course % 2 else 0
            key = (int((u + off) // cx), int((w + off) // cy), course)
            if key not in choice:
                choice[key] = rnd.choice(ids) if rnd.random() < prob else b
            self.v[x, y, z] = choice[key]

    def solid(self):
        return self.v != 0


def sym_mask(mask, sym):
    if sym is None:
        return mask
    out = mask.copy()
    for k in (1, 2, 3):
        out |= np.rot90(mask, k, axes=(0, 1))
    if sym == "d4":
        t = out.transpose(1, 0, 2)
        out = out | t
    return out


def anim(name, pivot, copies=4, sym=None, parent=None):
    """A separately animated piece: author ONE copy (sym=None); the export adds the
    other three at 90 deg steps around the vertical axis, each its own node with the
    origin at its hinge."""
    p = Part(name, sym=sym, pivot=pivot, copies=copies)
    p.parent = parent           # e.g. "idle": exported as a child of the idle node
    return p


def anim_union(p):
    """Voxels of all copies of an anim part (for checks)."""
    v = p.v.copy()
    if p.copies == 4:
        for k in (1, 2, 3):
            r = np.rot90(p.v, k, axes=(0, 1))
            v = np.where(v != 0, v, r)
    return v


def check_c4(v):
    return all(np.array_equal(v, np.rot90(v, k, axes=(0, 1))) for k in (1, 2, 3))


# ----------------------------------------------------------------- shapes --
def Z3(z0, z1):
    """Bool column mask selector for layers [z0, z1)."""
    m = np.zeros(HMAX, dtype=bool)
    m[max(0, int(z0)):min(HMAX, int(z1))] = True
    return m


def col(mask2d, z0, z1):
    """Extrude a 2-D mask over layers [z0, z1)."""
    return mask2d[:, :, None] & Z3(z0, z1)[None, None, :]


def layers(z0, z1, f):
    """f(zc, t) -> 2-D mask, zc = layer centre, t = 0..1 through the range."""
    m = np.zeros((N, N, HMAX), dtype=bool)
    z0, z1 = int(z0), int(z1)
    for k in range(max(0, z0), min(HMAX, z1)):
        t = (k - z0) / max(1, (z1 - z0 - 1))
        m[:, :, k] = f(k + 0.5, t)
    return m


def sq(h):                       # centred square, 2h voxels wide
    return CHEB < h


def rect(x0, x1, y0, y1):        # voxels whose centre lies in (x0,x1) x (y0,y1)
    return (X2 > x0) & (X2 < x1) & (Y2 > y0) & (Y2 < y1)


def disc(r):
    """Chunky disc (2x2 blocks)."""
    return RC2 <= r


def annulus(r0, r1):
    return (RC2 > r0) & (RC2 <= r1)


def disc_fine(r):
    return R2 <= r


MANHC = np.abs(XC2) + np.abs(YC2)    # diamond distance on 2x2 cells


def octo(h, cut):                # square with chamfered corners; chamfer steps by 2 voxels
    return (CHEB < h) & (MANHC < 2 * h - cut)


def diamond(h):
    return MANH < h


def at(mask2d, dx, dy):
    """Shift a 2-D mask by integer voxels."""
    return np.roll(np.roll(mask2d, int(dx), axis=0), int(dy), axis=1)


def sq_at(cx, cy, h):           # square of half size h centred at (cx, cy)
    return (np.abs(X2 - cx) < h) & (np.abs(Y2 - cy) < h)


def disc_at(cx, cy, r):
    return np.sqrt((XC2 - cx) ** 2 + (YC2 - cy) ** 2) <= r


def box(x0, x1, y0, y1, z0, z1):
    return col(rect(x0, x1, y0, y1), z0, z1)


# ------------------------------------------------- shared grade features --
RARITY = {"common": "common", "uncommon": "uncommon", "rare": "rare",
          "epic": "epic", "legendary": "legendary"}


def acc(r):
    return "acc_" + r


def glow(r):
    return "glow_" + r


def gem_sockets(body, stone="wgrey", trim="iron", rare="common", g=3):
    """Corner pedestals for the gems (G3+). Gem sits at (+-GEM_XY, +-GEM_XY, GEM_Z)."""
    c = GEM_XY
    body.put(col(sq_at(c, c, 2.5), 0, 3), stone)
    body.put(col(sq_at(c, c, 2.5) & ~sq_at(c, c, 1), 3, 4), trim)
    body.put(col(sq_at(c, c, 1), 3, 4), acc(rare) if g >= 5 else "gold_dark")
    # keep the gem space empty
    body.put(col(sq_at(c, c, 2.5), 4, 11), None)


def gem_part(rare, style="octa"):
    p = Part("gem")
    c = GEM_XY
    z = GEM_Z
    if style == "octa":
        # chunky octagonal gem, 4 wide, 6 tall (layers GEM_Z-3 .. GEM_Z+2)
        dx, dy = np.abs(X2 - c), np.abs(Y2 - c)
        small = (dx < 1) & (dy < 1)
        mid = (dx < 2) & (dy < 2) & (dx + dy < 3)
        full = (dx < 2) & (dy < 2)
        for k, m in zip(range(z - 3, z + 3), [small, mid, full, full, mid, small]):
            p.v[:, :, k][m] = p.mid(glow(rare))
    else:  # chunky cube gem
        p.put(box(c - 2, c + 2, c - 2, c + 2, z - 2, z + 2), glow(rare), sym=None)
    # one gem only (in the NE corner); the game places four
    return p


def halo_part(r_in, r_out, z0, z1, rare, g, knobs=True):
    """Crowning ring: gold band with four accent studs on the axes (G5: glowing
    studs plus four on the diagonals)."""
    p = Part("halo")
    ring = annulus(r_in, r_out)
    p.put(col(ring, z0, z1), "gold")
    p.put(col(ring & (np.minimum(AX, AY) < 1.5), z0 - 1, z1 + 1 if g >= 5 else z1), glow(rare) if g >= 5 else acc(rare))
    if g >= 5 and knobs:
        p.put(col(ring & (np.abs(AX - AY) < 1.5), z0, z1), glow(rare))
    return p


def rune_preview():
    p = Part("rune")
    p.v = np.zeros((N, N, 70), dtype=np.int16)
    p.v[21:29, 21:29, RUNE_Z - 4:RUNE_Z + 4] = p.mid("rune_preview")
    return p


# ---------------------------------------------------------------- checks --
def validate(tid, g, parts):
    """Return a list of problems (empty = OK)."""
    errs = []
    body = parts["body"]
    anims = parts.get("anim", [])
    for a in anims:
        u = anim_union(a) != 0
        if not check_c4(u):
            errs.append(f"anim {a.name} not C4")
        if (u & body.solid()).any():
            errs.append(f"anim {a.name} overlaps body ({int((u & body.solid()).sum())} vox)")
        for name in ("idle", "halo"):
            if name == getattr(a, "parent", None):
                continue
            if name in parts and (u & (parts[name].v != 0)).any():
                errs.append(f"anim {a.name} overlaps {name}")
    for name, p in parts.items():
        if name in ("gem", "anim"):
            continue
        if not check_c4(p.v):
            errs.append(f"{name} not C4")
    solid = body.solid()
    for a in anims:
        solid = solid | (anim_union(a) != 0)
    if solid.any():
        xs, ys, zs = np.nonzero(solid)
        if xs.min() < 3 or xs.max() > 46 or ys.min() < 3 or ys.max() > 46:
            errs.append(f"footprint {xs.min()}..{xs.max()} > 44")
        top = zs.max() + 1
        if top > 56:
            errs.append(f"body top {top} > 56")
        cz = np.nonzero(solid[15:35, 15:35, :].any(axis=(0, 1)))[0]
        ctop = cz.max() + 1
        if not (50 <= ctop <= 54):
            errs.append(f"cradle top {ctop} not in 50..54")
    for name, p in parts.items():
        if name in ("body", "gem", "anim"):
            continue
        sol = body.solid()
        for a in anims:
            if getattr(a, "parent", None) != name:
                sol = sol | (anim_union(a) != 0)
        ov = (p.v != 0) & sol
        if ov.any():
            errs.append(f"{name} overlaps body ({int(ov.sum())} vox)")
        if (p.v != 0).any() and np.nonzero(p.v != 0)[2].max() + 1 > 56:
            errs.append(f"{name} above 56")
    if "gem" in parts:
        gm = parts["gem"].v != 0
        for k in range(4):
            if (np.rot90(gm, k, axes=(0, 1)) & solid).any():
                errs.append("gem overlaps body")
                break
    if "halo" in parts and "idle" in parts:
        if ((parts["halo"].v != 0) & (parts["idle"].v != 0)).any():
            errs.append("halo overlaps idle")
    return errs


def footprint(part, parts=None):
    s = part.solid()
    for a in (parts or {}).get("anim", []):
        s = s | (anim_union(a) != 0)
    if not s.any():
        return 0
    xs, ys, _ = np.nonzero(s)
    return int(max(xs.max() - xs.min() + 1, ys.max() - ys.min() + 1))


# --------------------------------------------------------------- meshing --
def greedy_quads(vox):
    quads = []
    S = vox.shape
    for d in range(3):
        u, w = (d + 1) % 3, (d + 2) % 3
        axes = [a for a in range(3) if a != d]
        for sign in (-1, 1):
            for i in range(S[d]):
                sl = [slice(None)] * 3
                sl[d] = i
                cur = vox[tuple(sl)]
                j = i + sign
                if 0 <= j < S[d]:
                    sl[d] = j
                    nb = vox[tuple(sl)]
                else:
                    nb = np.zeros_like(cur)
                vis = np.where((cur != 0) & (nb == 0), cur, 0)
                if not vis.any():
                    continue
                if axes != [u, w]:
                    vis = vis.T
                mask = vis.copy()
                Su, Sw = mask.shape
                for a, b in zip(*np.nonzero(mask)):
                    m = mask[a, b]
                    if m == 0:
                        continue
                    wb = b
                    while wb + 1 < Sw and mask[a, wb + 1] == m:
                        wb += 1
                    ua = a
                    while ua + 1 < Su and np.all(mask[ua + 1, b:wb + 1] == m):
                        ua += 1
                    mask[a:ua + 1, b:wb + 1] = 0
                    plane = i + (1 if sign > 0 else 0)

                    def P(uu, ww):
                        p = [0, 0, 0]
                        p[d], p[u], p[w] = plane, uu, ww
                        return p
                    c = [P(a, b), P(ua + 1, b), P(ua + 1, wb + 1), P(a, wb + 1)]
                    n = np.cross(np.subtract(c[1], c[0]), np.subtract(c[3], c[0]))
                    if (n[d] > 0) != (sign > 0):
                        c = c[::-1]
                    quads.append((int(m), d, sign, c))
    return quads


# baked light: top faces full, sides a little darker, under-sides darker
SHADE = {(2, 1): 1.0, (2, -1): 0.62}
SIDE_SHADE = 0.86


def _bpy():
    import bpy
    import bmesh
    return bpy, bmesh


def make_material(name):
    bpy, _ = _bpy()
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    hexcol, emit = PALETTE[name]
    rgb = hex_rgb(hexcol)
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = 0.85
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.2
    if emit > 0:
        bsdf.inputs["Base Color"].default_value = (*(c * 0.25 for c in rgb), 1)
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    else:
        # baked light lives in the "Color" attribute; multiply it in for renders
        ca = nt.nodes.new("ShaderNodeVertexColor")
        ca.layer_name = "Color"
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[6].default_value = (*rgb, 1)
        nt.links.new(ca.outputs["Color"], mix.inputs[7])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    mat.diffuse_color = (*rgb, 1)
    return mat


def part_to_object(part, name, pivot=(0.0, 0.0, 0.0), vox=None):
    """Mesh a Part; pivot is in voxel units relative to tile centre/ground."""
    bpy, bmesh = _bpy()
    vox = part.v if vox is None else vox
    quads = greedy_quads(vox)
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    used = sorted({q[0] for q in quads})
    slot = {}
    for m in used:
        obj.data.materials.append(make_material(part.names[m]))
        slot[m] = len(obj.data.materials) - 1
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    col_l = bm.loops.layers.color.new("Color")
    px, py, pz = pivot
    vcache = {}

    def vert(p):
        key = tuple(p)
        if key not in vcache:
            vcache[key] = bm.verts.new(((p[0] - 25 - px) * VS, (p[1] - 25 - py) * VS, (p[2] - pz) * VS))
        return vcache[key]
    for m, d, sign, c in quads:
        try:
            f = bm.faces.new([vert(p) for p in c])
        except ValueError:
            continue
        f.material_index = slot[m]
        f.smooth = False
        s = SHADE.get((d, sign), SIDE_SHADE)
        if d == 2 and sign > 0:
            s = 1.0
        u, w = (d + 1) % 3, (d + 2) % 3
        for loop, p in zip(f.loops, c):
            loop[uv].uv = (p[u] * 0.125, p[w] * 0.125)
            loop[col_l] = (s, s, s, 1.0)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj.location = (px * VS, py * VS, pz * VS)
    return obj


def reset_scene():
    bpy, _ = _bpy()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"


def build_objects(parts):
    """Create Blender objects for one grade. Returns dict name -> [objects]."""
    bpy, _ = _bpy()
    objs = {}
    objs["body"] = [part_to_object(parts["body"], "body")]
    for a in parts.get("anim", []):
        o0 = part_to_object(a, f"{a.name}_1", a.pivot)
        lst = [o0]
        if a.copies == 4:
            px, py, pz = a.pivot
            for k in (1, 2, 3):
                ang = k * math.pi / 2
                o = bpy.data.objects.new(f"{a.name}_{k + 1}", o0.data)   # shared mesh
                bpy.context.scene.collection.objects.link(o)
                o.location = ((px * math.cos(ang) - py * math.sin(ang)) * VS,
                              (px * math.sin(ang) + py * math.cos(ang)) * VS, pz * VS)
                o.rotation_euler = (0, 0, ang)
                lst.append(o)
        objs["anim_" + a.name] = lst
    if "idle" in parts:
        objs["idle"] = [part_to_object(parts["idle"], "idle", (0, 0, IDLE_Z))]
    for a in parts.get("anim", []):
        par = getattr(a, "parent", None)
        if par and par in objs:
            po = objs[par][0]
            for o in objs["anim_" + a.name]:
                o.parent = po
                o.location = o.location - po.location
    if "halo" in parts:
        hz = np.nonzero((parts["halo"].v != 0).any(axis=(0, 1)))[0]
        objs["halo"] = [part_to_object(parts["halo"], "halo", (0, 0, (hz.min() + hz.max() + 1) / 2))]
    if "gem" in parts:
        g0 = part_to_object(parts["gem"], "gem_1", (GEM_XY, GEM_XY, GEM_Z))
        gems = [g0]
        for k, (sx, sy) in enumerate([(-1, 1), (-1, -1), (1, -1)], start=2):
            o = bpy.data.objects.new(f"gem_{k}", g0.data)      # shared mesh
            bpy.context.scene.collection.objects.link(o)
            o.location = (sx * GEM_XY * VS, sy * GEM_XY * VS, GEM_Z * VS)
            gems.append(o)
        objs["gem"] = gems
    return objs


def export_glb(path, objects):
    bpy, _ = _bpy()
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True,
                              export_vertex_color="ACTIVE")


def tri_count(objects):
    seen, t = set(), 0
    for o in objects:
        if o.data.name in seen:
            continue
        seen.add(o.data.name)
        t += sum(len(p.vertices) - 2 for p in o.data.polygons)
    return t


# ------------------------------------------------------------- rendering --
def setup_render(res=640, samples=40):
    bpy, _ = _bpy()
    from mathutils import Vector
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.denoiser = "OPENIMAGEDENOISE"
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.cycles.max_bounces = 4
    world = bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    bgn = world.node_tree.nodes["Background"]
    bgn.inputs["Color"].default_value = (0.78, 0.82, 0.90, 1)
    bgn.inputs["Strength"].default_value = 0.6
    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.0
    sun_d.angle = math.radians(12)
    sun_d.color = (1.0, 0.96, 0.9)
    sun = bpy.data.objects.new("Sun", sun_d)
    sc.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=50, location=(0, 0, 0))
    ground = bpy.context.active_object
    ground.name = "ground"
    ground.is_shadow_catcher = True
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 1.78
    cam_d.clip_end = 100
    cam = bpy.data.objects.new("Cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam, sun


def render_view(path, cam, sun, corner=0, bg=(232, 232, 232)):
    """Fixed framing (same scale for every body/grade); camera on diagonal corner
    0..3 at 45 deg elevation (the game camera), sun turns with it."""
    bpy, _ = _bpy()
    from mathutils import Vector, Euler
    sc = bpy.context.scene
    yaw = math.radians(45 + 90 * corner)
    elev = math.radians(45)
    target = Vector((0, 0, 0.58))
    d = Vector((math.sin(yaw) * math.cos(elev), -math.cos(yaw) * math.cos(elev), math.sin(elev)))
    cam.location = target + d * 20
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sun.rotation_euler = Euler((math.radians(40), 0, yaw - math.radians(60)))
    tmp = path + ".rgba.png"
    sc.render.filepath = tmp
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    from PIL import Image
    im = Image.open(tmp).convert("RGBA")
    card = Image.new("RGBA", im.size, (*bg, 255))
    card.alpha_composite(im)
    card.convert("RGB").save(path)
    os.remove(tmp)


def label(img, text, xy=(12, 8), size=26, fill=(60, 60, 70)):
    from PIL import ImageDraw, ImageFont
    dr = ImageDraw.Draw(img)
    try:
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", size)
    except OSError:
        f = ImageFont.load_default()
    dr.text(xy, text, fill=fill, font=f)


# ------------------------------------------------------- design helpers --
BASE = [15, 17, 19, 20, 22]          # plinth half-size per grade (G5 = 44 footprint)
X3 = X2[:, :, None]
Y3 = Y2[:, :, None]
ZC3 = (np.arange(HMAX) + 0.5)[None, None, :]
ALL2 = np.ones((N, N), bool)
PALETTE.update({
    "castle_blue": ("3E6FD8", 0), "straw": ("D9B45C", 0), "straw_dark": ("B8913E", 0),
    "brass": ("C9A04A", 0), "pale": ("E6E2D6", 0), "pale_b": ("D9D4C6", 0),
    "dark_stone": ("4A4550", 0), "dark_stone_b": ("413D47", 0),
    "red_inlay": ("9E2232", 0), "yarn": ("3C6FC4", 0), "yarn_light": ("5A8BDC", 0),
})
STONE_VARY.update({"pale": ["pale_b"], "dark_stone": ["dark_stone_b"]})


def plinth(b, g, stone="wgrey", top="cream", trim="iron", shape="octo", half=None, cut=4):
    """Stepped plinth growing with the grade. Returns the deck height."""
    h = half or BASE[g - 1]
    S = (lambda hh: octo(hh, cut)) if shape == "octo" else (lambda hh: disc(hh)) if shape == "disc" else sq
    b.put(col(S(h), 0, 3), stone)
    z = 3
    if g >= 2:
        b.put(col(S(h) & ~S(h - 1), 2, 3), trim)
        b.put(col(S(h - 2), 3, 5), top)
        z = 5
    if g >= 3:
        b.put(col(S(h - 4), z, z + 2), stone)
        z += 2
    if g >= 5:
        b.put(col(S(h - 2) & ~S(h - 3), 4, 5), "gold")
    return z


def cup(b, z0, r, stone="cream", rim="iron", floor=None, top=51, shape="octo"):
    """Shallow cup cradle: base slab z0..z0+2, rim up to `top`."""
    S = (lambda rr: octo(rr, max(2, rr // 3))) if shape == "octo" else disc
    b.put(col(S(r), z0, z0 + 2), stone)
    b.put(col(S(r) & ~S(r - 2.5), z0 + 2, top), stone)
    if rim:
        b.put(col(S(r) & ~S(r - 2.5), top - 1, top), rim)
    if floor:
        b.put(col(S(r - 2.5), z0 + 1, z0 + 2), floor)


def grow(m, n=1):
    o = m.copy()
    for _ in range(n):
        p = o.copy()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p |= at(o, dx, dy)
        o = p
    return o


def tube(path, z0, z1, half, step=1):
    """Chunky member following path(zc) -> (cx, cy); consecutive layers bridged so
    faces always touch. step quantises the path for blocky steps."""
    def q(v):
        return round(v / step) * step
    m = np.zeros((N, N, HMAX), bool)
    for k in range(max(0, int(z0)), min(HMAX, int(z1))):
        for zz in (k + 0.5, k - 0.5):
            cx, cy = path(min(max(zz, z0 + 0.5), z1 - 0.5))
            m[:, :, k] |= (np.abs(X2 - q(cx)) < half) & (np.abs(Y2 - q(cy)) < half)
    return m


def lerp_path(kz, kx, ky=None):
    def f(zc):
        x = float(np.interp(zc, kz, kx))
        y = x if ky == "diag" else (0.0 if ky is None else float(np.interp(zc, kz, ky)))
        return x, y
    return f


def slab3(c, n, u, hn, hu, hv):
    """Oriented box: centre c, normal n, in-plane axis u (v = n x u); half sizes."""
    n = np.array(n, float); n /= np.linalg.norm(n)
    u = np.array(u, float); u -= n * (u @ n); u /= np.linalg.norm(u)
    v = np.cross(n, u)
    dx, dy, dz = X3 - c[0], Y3 - c[1], ZC3 - c[2]
    dn = dx * n[0] + dy * n[1] + dz * n[2]
    du = dx * u[0] + dy * u[1] + dz * u[2]
    dv = dx * v[0] + dy * v[1] + dz * v[2]
    return (np.abs(dn) < hn) & (np.abs(du) < hu) & (np.abs(dv) < hv)


def ball(cx, cy, cz, r):
    return ((X3 - cx) ** 2 + (Y3 - cy) ** 2 + (ZC3 - cz) ** 2) <= r * r


def zband(z0, z1):
    return col(ALL2, z0, z1)
