import bpy, sys, math, os
out_dir, game, biome, png = sys.argv[sys.argv.index("--") + 1:]
N_, E_, S_, W_ = 1, 2, 4, 8
CANON = {"path_straight": 5, "path_corner": 3, "path_t": 7, "path_cross": 15, "path_end": 4}
RCANON = {"river_straight": 10, "river_corner": 3, "river_t": 11, "river_cross": 15, "river_end": 4}
def rot_mask(m, r):
    for _ in range(r):
        n = 0
        if m & N_: n |= W_
        if m & E_: n |= N_
        if m & S_: n |= E_
        if m & W_: n |= S_
        m = n
    return m
def pick(mask, canon):
    for t, m in canon.items():
        for r in range(4):
            if rot_mask(m, r) == mask: return t, r
    raise ValueError(mask)
GW, GH = 7, 5
path = {(1, 0), (1, 1), (1, 2), (1, 3), (2, 3), (3, 3), (3, 4), (2, 1), (3, 1), (4, 1), (4, 0), (0, 1)}
river = {(x, 2) for x in range(GW)} | {(5, 3), (5, 4)}
river.discard((6, 2))
camp = {(4, 3), (5, 3) if False else (6, 3), (4, 4), (6, 4)} - set()
camp = {(4, 4), (5, 4) if False else (4, 4)}
camp = {(4, 3), (4, 4), (3, 4) if False else (4, 4)}
camp = set()
camp_cells = {(5, 0), (6, 0), (6, 1), (5, 1) if False else (6, 1)}
dirs = {N_: (0, 1), E_: (1, 0), S_: (0, -1), W_: (-1, 0)}
def mask_of(c, s):
    m = 0
    for b, (dx, dy) in dirs.items():
        nb = (c[0] + dx, c[1] + dy)
        if nb in s or not (0 <= nb[0] < GW and 0 <= nb[1] < GH) and c in s and (b in (N_, S_) and s is path and c[0] == 1 or b == W_ and s is river): m |= b
    return m
bpy.ops.wm.read_factory_settings(use_empty=True)
mat = bpy.data.materials.new("vc"); mat.use_nodes = True
nt = mat.node_tree; bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.92
ca = nt.nodes.new("ShaderNodeVertexColor"); gm = nt.nodes.new("ShaderNodeGamma"); gm.inputs[1].default_value = 2.2
nt.links.new(ca.outputs[0], gm.inputs[0]); nt.links.new(gm.outputs[0], bs.inputs["Base Color"])
def place(path_glb, x, y, r):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path_glb)
    for o in set(bpy.data.objects) - before:
        if o.type != 'MESH': continue
        print('PLACE', os.path.basename(path_glb), x, y, r)
        o.location = (x * 2.0, y * 2.0, 0); o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, r * math.pi / 2)
        o.data.materials.clear(); o.data.materials.append(mat)
        if o.data.color_attributes: o.data.color_attributes.active_color_index = 0
grass = os.path.join(game, "assets/tiles" if biome == "meadow" else f"assets/tiles/biomes/{biome}", "grass.glb")
for x in range(GW):
    for y in range(GH):
        c = (x, y)
        if c in path and c in river:
            place(f"{out_dir}/{biome}/bridge_crossing.glb", x, y, 1 if False else 0); continue
        if c in path:
            t, r = pick(mask_of(c, path), CANON); place(f"{out_dir}/{biome}/{t}.glb", x, y, r); continue
        if c in river:
            t, r = pick(mask_of(c, river), RCANON); place(f"{out_dir}/{biome}/{t}.glb", x, y, r); continue
        if c in camp_cells:
            def inside(dx, dy):
                q = (x + dx, y + dy)
                return q in camp_cells or not (0 <= q[0] < GW and 0 <= q[1] < GH)
            out = [bb for bb, (dx, dy) in dirs.items() if not inside(dx, dy)]
            def rot_vec(v, r):
                for _ in range(r): v = (-v[1], v[0])
                return v
            if len(out) == 1:
                t = "camp_ground_edge"; r = [k for k in range(4) if rot_vec((0, -1), k) == dirs[out[0]]][0]
            elif len(out) == 2:
                t = "camp_ground_corner"
                want = {dirs[o] for o in out}
                r = [k for k in range(4) if {rot_vec((0, -1), k), rot_vec((-1, 0), k)} == want][0]
            else:
                diag = [d for d in ((1, 1), (1, -1), (-1, 1), (-1, -1)) if not inside(*d)]
                if diag:
                    t = "camp_ground_inner_corner"; r = [k for k in range(4) if rot_vec((-1, -1), k) == diag[0]][0]
                else:
                    t, r = "camp_ground_inner", 0
            place(f"{out_dir}/{biome}/{t}.glb", x, y, r); continue
        place(grass, x, y, 0)
sc = bpy.context.scene
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 15.5
cx, cy = (GW - 1), (GH - 1)
TOP = os.environ.get('TOP')
cam.rotation_euler = (math.radians(55), 0, math.radians(35)) if not TOP else (0, 0, 0)
d = 30
cam.location = (cx + d * math.sin(math.radians(35)) * math.sin(math.radians(55)), cy - d * math.cos(math.radians(35)) * math.sin(math.radians(55)), d * math.cos(math.radians(55)))
if TOP: cam.location = (cx, cy, 30)
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN')); sc.collection.objects.link(sun)
sun.data.energy = 3.2; sun.rotation_euler = (math.radians(42), math.radians(8), math.radians(-30)); sun.data.angle = math.radians(3)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.75, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = 1200, 720
sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = False
sc.render.filepath = png
bpy.ops.render.render(write_still=True)
