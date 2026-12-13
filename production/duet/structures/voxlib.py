"""RuneCraft voxel toolkit (Blender 5.x Python, runs headless with `pip install bpy`).

Models are built as integer voxel grids (numpy, axes x, y, z; z up; 0 = empty).
Each material id becomes one material slot. Meshing keeps only exposed faces and
greedily merges coplanar faces of the same material into large quads, so the
exported meshes are low-poly with no interior faces.

Conventions shared by every RuneCraft asset:
  * VOXEL = 0.125 m  (8 voxels = 1 m = one footprint tile)   [v2: finer grid]
  * footprints are multiples of 8 voxels (whole tiles)
  * pivot = centre of the footprint, on the ground (z = 0)
  * front of the model faces Blender -Y (glTF / Godot +Z)
"""
import math
import os

import numpy as np
import bpy
import bmesh
from mathutils import Vector

VOXEL = 0.125
TILE = 8

# ---------------------------------------------------------------- palette ---
# name: (sRGB hex, emission strength)  -- emission > 0 makes a glowing material
PALETTE = {
    # castle family
    "cream":       ("EBD9B4", 0),
    "cream_dark":  ("D2B98C", 0),
    "cream_b":     ("E2CDA4", 0),     # stone block variation
    "cream_c":     ("F0E2C2", 0),
    "royal_b":     ("4A7BE0", 0),
    "frame_wood":  ("6E4626", 0),
    "glass_dark":  ("3A4660", 0),
    "lantern":     ("FFC76E", 1.0),
    "rope":        ("C9A878", 0),
    "fire":        ("FF9A3C", 2.0),
    "marble":      ("F7F4EC", 0),
    "royal":       ("3E6FD8", 0),
    "royal_dark":  ("2C54B0", 0),
    "gold":        ("F2C14E", 0),
    "door_wood":   ("8A5A30", 0),
    "slit":        ("4A4A5C", 0),
    "rune_cyan":   ("3FE6EE", 1.8),
    "crystal_cyan":("52E8F0", 0.8),     # lit crystal body: keeps face shading
    "crystal_violet":("A86BFF", 0.45),
    "window_warm": ("FFC76E", 1.3),
    "leaf":        ("6EBE58", 0),
    "flower":      ("F2789E", 0),
    "chimney_top": ("6B6258", 0),
    # enemy camp family
    "timber":      ("5A3D2A", 0),
    "timber_dark": ("3E2A1C", 0),
    "timber_light":("8E6A46", 0),
    "timber_b":    ("664631", 0),
    "timber_c":    ("513624", 0),
    "crimson":     ("B9333C", 0),
    "crimson_dark":("8E2430", 0),
    "canvas":      ("E8DCC0", 0),
    "iron":        ("303036", 0),
    "earth":       ("B0946A", 0),
    "earth_dark":  ("9A7C55", 0),
    # wild / runestone
    "stone":       ("6A7080", 0),
    "stone_dark":  ("555A68", 0),
    "stone_light": ("8790A0", 0),
    "stone_b":     ("626877", 0),
    "stone_c":     ("727889", 0),
    "moss_dark":   ("5C9440", 0),
    "moss":        ("6FAA48", 0),
    # chests
    "walnut":      ("7C4F2E", 0),
    "walnut_dark": ("613C21", 0),
    "walnut_b":    ("86573A", 0),
    "steel":       ("6C707C", 0),
    "rune_violet": ("9B4DFF", 1.6),
    # ---- structures pass (Dec 11) ----
    "purple":      ("6A3FB0", 0),
    "purple_dark": ("4F2C88", 0),
    "teal":        ("2FA59A", 0),
    "teal_dark":   ("23807A", 0),
    "green_cloth": ("3C7A4A", 0),
    "green_dark":  ("2E5E39", 0),
    "slate":       ("6E7A88", 0),
    "slate_dark":  ("56606C", 0),
    "red_deep":    ("A8202C", 0),
    "white_cloth": ("F4F1EA", 0),
    "brass":       ("C9A040", 0),
    "leather":     ("7A4E2E", 0),
    "leather_dark":("5E3A20", 0),
    "thatch":      ("C9A050", 0),
    "thatch_dark": ("AD8640", 0),
    "ochre":       ("D49A3A", 0),
    "hide":        ("C8A87A", 0),
    "hide_dark":   ("AE8E62", 0),
    "bone":        ("EDE6D0", 0),
    "grass":       ("7DBE50", 0),
    "grass_dark":  ("68A842", 0),
    "rock":        ("8A7A6A", 0),
    "rock_dark":   ("6E6052", 0),
    "rock_light":  ("A3937F", 0),
    "smoke":       ("D4D4DA", 0),
    "parchment":   ("E8D8A8", 0),
    "sandbag":     ("C8B48A", 0),
    "sack":        ("D8C49A", 0),
    "grain":       ("E8C860", 0),
    "cave_dark":   ("1E1A22", 0),
    "rail":        ("4A4A52", 0),
    "red_paint":   ("C0383C", 0),
    "rune_orange": ("FF8A3C", 1.6),
    "rune_green":  ("6FE06A", 1.6),
    "orb_purple":  ("B86BFF", 1.4),
    "fire_violet": ("B070FF", 2.2),
    "holy_glow":   ("FFE7A0", 1.2),
    "water_glow":  ("7FD8FF", 1.3),
    "forge_glow":  ("FF6A20", 2.2),
    "fire_yellow": ("FFD050", 2.4),
}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgb(h):
    return tuple(srgb_to_linear(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4))


class Grid:
    """Integer voxel grid with named materials and simple box helpers."""

    def __init__(self, sx, sy, sz):
        self.v = np.zeros((sx, sy, sz), dtype=np.int16)
        self.names = [None]          # index 0 = empty

    def mid(self, name):
        if name not in self.names:
            self.names.append(name)
        return self.names.index(name)

    def box(self, x0, y0, z0, x1, y1, z1, mat):
        """Fill [x0,x1) x [y0,y1) x [z0,z1). mat=None clears."""
        val = 0 if mat is None else self.mid(mat)
        sx, sy, sz = self.v.shape
        x0, x1 = max(0, x0), min(sx, x1)
        y0, y1 = max(0, y0), min(sy, y1)
        z0, z1 = max(0, z0), min(sz, z1)
        if x0 < x1 and y0 < y1 and z0 < z1:
            self.v[x0:x1, y0:y1, z0:z1] = val

    def set(self, x, y, z, mat):
        self.box(x, y, z, x + 1, y + 1, z + 1, mat)

    def ring(self, x0, y0, z0, x1, y1, z1, mat, t=1):
        """Hollow rectangular ring of thickness t."""
        self.box(x0, y0, z0, x1, y0 + t, z1, mat)
        self.box(x0, y1 - t, z0, x1, y1, z1, mat)
        self.box(x0, y0, z0, x0 + t, y1, z1, mat)
        self.box(x1 - t, y0, z0, x1, y1, z1, mat)

    def paint_face(self, face, origin, pattern, mat, depth=1):
        """Stamp a text pattern ('#' = paint) onto a face of the grid.

        face: '-y', '+y', '-x', '+x'.  origin = (u0, z_top, plane) where u runs
        left->right as seen from outside the face, z_top is the top row's z and
        plane is the outer coordinate of the face (e.g. y of the front wall).
        Only voxels that are already solid are repainted (depth voxels deep).
        """
        u0, ztop, plane = origin
        rows = [r for r in pattern.strip("\n").split("\n")]
        m = self.mid(mat)
        for r, line in enumerate(rows):
            z = ztop - r
            for c, ch in enumerate(line):
                if ch != "#":
                    continue
                for d in range(depth):
                    if face == "-y":
                        x, y = u0 + c, plane + d
                    elif face == "+y":
                        x, y = u0 - c, plane - d
                    elif face == "+x":
                        x, y = plane - d, u0 + c
                    else:  # -x
                        x, y = plane + d, u0 - c
                    if self.v[x, y, z] != 0:
                        self.v[x, y, z] = m


    def vary(self, mat, alts, cell=(4, 4, 2), seed=1, prob=0.35, brick=True):
        """Recolour voxels of `mat` in block-sized cells to alternate shades.

        Cells are `cell` voxels; with brick=True every other course is offset by
        half a block so the pattern reads as laid stone / planks, not noise.
        """
        import random
        rnd = random.Random(seed)
        m = self.mid(mat)
        ids = [self.mid(a) for a in alts]
        cx, cy, cz = cell
        sx, sy, sz = self.v.shape
        choice = {}
        xs, ys, zs = np.nonzero(self.v == m)
        for x, y, z in zip(xs, ys, zs):
            course = z // cz
            off = (cx // 2) if (brick and course % 2) else 0
            key = ((x + off) // cx, (y + off) // cy, course)
            if key not in choice:
                choice[key] = rnd.choice(ids) if rnd.random() < prob else m
            self.v[x, y, z] = choice[key]


    # ---- round shapes (structures pass) ----
    def disc(self, cx, cy, z0, z1, r, mat):
        """Filled circle in the xy plane centred on (cx, cy) (voxel-corner coords)."""
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            for y in range(int(cy - r) - 1, int(cy + r) + 2):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.box(x, y, z0, x + 1, y + 1, z1, mat)

    def ring_c(self, cx, cy, z0, z1, r, t, mat):
        """Circular wall of thickness t."""
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            for y in range(int(cy - r) - 1, int(cy + r) + 2):
                d = (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2
                if (r - t) ** 2 < d <= r * r:
                    self.box(x, y, z0, x + 1, y + 1, z1, mat)

    def wheel(self, axis, a0, a1, cu, cz, r, mat, hub=None, hole=0):
        """Disc standing upright. axis 'x' or 'y' is the axle direction; cu is the
        centre along the other horizontal axis, cz the centre height."""
        for u in range(int(cu - r) - 1, int(cu + r) + 2):
            for z in range(max(0, int(cz - r) - 1), int(cz + r) + 2):
                d = (u + 0.5 - cu) ** 2 + (z + 0.5 - cz) ** 2
                if d <= r * r and d >= hole * hole:
                    if axis == "y":
                        self.box(u, a0, z, u + 1, a1, z + 1, mat)
                    else:
                        self.box(a0, u, z, a1, u + 1, z + 1, mat)
        if hub:
            if axis == "y":
                self.box(int(cu) - 1, a0 - 1, int(cz) - 1, int(cu) + 1, a1 + 1, int(cz) + 1, hub)
            else:
                self.box(a0 - 1, int(cu) - 1, int(cz) - 1, a1 + 1, int(cu) + 1, int(cz) + 1, hub)

    def replace(self, old, new, region=None):
        a, b = self.mid(old), self.mid(new)
        if region is None:
            self.v[self.v == a] = b
        else:
            x0, y0, z0, x1, y1, z1 = region
            sub = self.v[x0:x1, y0:y1, z0:z1]
            sub[sub == a] = b


# ---------------------------------------------------------------- meshing ---
def greedy_quads(vox):
    """Return list of (material_id, normal_axis, sign, corner verts[4]) quads."""
    quads = []
    S = vox.shape
    for d in range(3):
        u, w = (d + 1) % 3, (d + 2) % 3
        for sign in (-1, 1):
            for i in range(S[d]):
                mask = np.zeros((S[u], S[w]), dtype=np.int16)
                # slice of this layer and its neighbour in the face direction
                sl = [slice(None)] * 3
                sl[d] = i
                cur = vox[tuple(sl)]
                j = i + sign
                if 0 <= j < S[d]:
                    sl[d] = j
                    nb = vox[tuple(sl)]
                else:
                    nb = np.zeros_like(cur)
                # cur/nb are 2D with axes ordered as remaining axes (sorted)
                axes = [a for a in range(3) if a != d]
                vis = np.where((cur != 0) & (nb == 0), cur, 0)
                if axes != [u, w]:
                    vis = vis.T
                mask[:, :] = vis
                used = np.zeros_like(mask, dtype=bool)
                for a in range(S[u]):
                    for b in range(S[w]):
                        m = mask[a, b]
                        if m == 0 or used[a, b]:
                            continue
                        # grow along w
                        wb = b
                        while wb + 1 < S[w] and mask[a, wb + 1] == m and not used[a, wb + 1]:
                            wb += 1
                        # grow along u
                        ua = a
                        while ua + 1 < S[u]:
                            rowok = all(mask[ua + 1, k] == m and not used[ua + 1, k]
                                        for k in range(b, wb + 1))
                            if not rowok:
                                break
                            ua += 1
                        used[a:ua + 1, b:wb + 1] = True
                        plane = i + (1 if sign > 0 else 0)
                        def P(uu, ww):
                            p = [0, 0, 0]
                            p[d], p[u], p[w] = plane, uu, ww
                            return p
                        c = [P(a, b), P(ua + 1, b), P(ua + 1, wb + 1), P(a, wb + 1)]
                        # winding so the normal points along sign*d
                        n = np.cross(np.subtract(c[1], c[0]), np.subtract(c[3], c[0]))
                        if (n[d] > 0) != (sign > 0):
                            c = c[::-1]
                        quads.append((int(m), d, sign, c))
    return quads


def make_material(name):
    hexcol, emit = PALETTE[name]
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    rgb = hex_rgb(hexcol)
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = 0.85
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.2
    if emit > 0:
        # mostly self-lit: dark base so sunlight does not wash the glow out to white
        bsdf.inputs["Base Color"].default_value = (*(c * 0.25 for c in rgb), 1)
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = emit
    mat.diffuse_color = (*rgb, 1)
    return mat


def grid_to_object(grid, name, pivot_xy=None, origin_world=None):
    """Mesh a Grid into one Blender object (one material slot per material).

    pivot_xy: voxel coords placed at the object origin (default: footprint centre).
    origin_world: where to put the object origin (default (0,0,0)).
    """
    vox = grid.v
    sx, sy, _ = vox.shape
    px, py, pz = pivot_xy if pivot_xy else (sx / 2, sy / 2, 0)
    quads = greedy_quads(vox)
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    used = sorted({q[0] for q in quads})
    slot = {}
    for m in used:
        obj.data.materials.append(make_material(grid.names[m]))
        slot[m] = len(obj.data.materials) - 1
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    vcache = {}
    def vert(p):
        key = tuple(p)
        if key not in vcache:
            vcache[key] = bm.verts.new(((p[0] - px) * VOXEL, (p[1] - py) * VOXEL, (p[2] - pz) * VOXEL))
        return vcache[key]
    for m, d, sign, c in quads:
        f = bm.faces.new([vert(p) for p in c])
        f.material_index = slot[m]
        f.smooth = False
        u, w = (d + 1) % 3, (d + 2) % 3
        for loop, p in zip(f.loops, c):       # planar UV, 1 unit per voxel
            loop[uv].uv = (p[u], p[w])
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    if origin_world:
        obj.location = origin_world
    return obj


# ---------------------------------------------------------------- scene -----
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    return sc


def export_glb(path, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True)


def stats(objects):
    tris = quads = 0
    for o in objects:
        for p in o.data.polygons:
            quads += 1
            tris += len(p.vertices) - 2
    return quads, tris


def render_iso(path, objects, res=1024, samples=96, bg=(232, 232, 232)):
    """Orthographic isometric render (yaw 45, pitch 35.26) on a light-grey card.
    Set env PREVIEW=1 for a quick low-sample check render."""
    if os.environ.get("PREVIEW"):
        res, samples = 512, 12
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
    sc.view_settings.exposure = 0.0
    sc.cycles.max_bounces = 6

    # world: soft neutral sky for fill + AO-like contact darkening
    world = bpy.data.worlds.new("World")
    sc.world = world
    world.use_nodes = True
    bgn = world.node_tree.nodes["Background"]
    bgn.inputs["Color"].default_value = (0.78, 0.82, 0.90, 1)
    bgn.inputs["Strength"].default_value = 0.55

    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.2
    sun_d.angle = math.radians(12)
    sun_d.color = (1.0, 0.96, 0.9)
    sun = bpy.data.objects.new("Sun", sun_d)
    sc.collection.objects.link(sun)
    # light from upper-left of the camera so both visible faces read differently
    sun.rotation_euler = (math.radians(42), 0, math.radians(-15))

    # bounds of everything
    pts = []
    for o in objects:
        for c in o.bound_box:
            pts.append(o.matrix_world @ Vector(c))
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    centre = (lo + hi) / 2

    # shadow catcher ground
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
    ground = bpy.context.active_object
    ground.is_shadow_catcher = True

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("Cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    elev = math.atan(1 / math.sqrt(2))        # 35.264 deg, true isometric
    yaw = math.radians(45)
    direction = Vector((math.sin(yaw) * math.cos(elev), -math.cos(yaw) * math.cos(elev), math.sin(elev)))
    cam.location = centre + direction * 100
    cam.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    bpy.context.view_layer.update()
    # fit: project bbox corners into camera space
    inv = cam.matrix_world.inverted()
    # fit to the real vertices (bbox corners would leave empty space above)
    cs = [inv @ (o.matrix_world @ v.co) for o in objects for v in o.data.vertices]
    w = max(c.x for c in cs) - min(c.x for c in cs)
    h = max(c.y for c in cs) - min(c.y for c in cs)
    cx = (max(c.x for c in cs) + min(c.x for c in cs)) / 2
    cy = (max(c.y for c in cs) + min(c.y for c in cs)) / 2
    cam_d.ortho_scale = max(w, h) * 1.12
    cam.location = cam.matrix_world @ Vector((cx, cy, 0))
    cam_d.clip_end = 1000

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
    bpy.data.objects.remove(ground)


def finish(model_id, objects, out_dir, render=True):
    os.makedirs(out_dir, exist_ok=True)
    export_glb(os.path.join(out_dir, f"{model_id}.glb"), objects)
    q, t = stats(objects)
    print(f"[{model_id}] faces={q} tris={t}")
    if render:
        render_iso(os.path.join(out_dir, f"{model_id}.png"), objects)
    return q, t
