"""RuneCraft loading-screen diorama v2 (Duet, 13 Dec 2026). asrin: the first version "looked unrelated to the game".
This one is built only from the game's own assets and its own view: the game's tiles (grass + the new roads,
camp ground), castle5, camp4 kit, deco trees/rocks, tower bodies and enemy models at the game's view scales
(tower 0.72, enemy 0.28*1.6), the game's orthographic camera (45 deg pitch, diagonal yaw index 0), its sun
(rotation -49/64/0), sky-blue ambient #A8CCF0 and the light mist-grey fog slab (top 1.35) with bubbling border
cubes around the explored island. Camera pans slowly on frames 1-240 and comes back (ping-pong loop)."""
import bpy, bmesh, sys, math, os, random
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
GAME, OUT = argv[0], argv[1]
SAMPLES = int(argv[2]) if len(argv) > 2 else 64
RES = int(argv[3]) if len(argv) > 3 else 100
A = os.path.join(GAME, "assets")
rng = random.Random(1213)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

def vcol_mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.92
    vc = nt.nodes.new("ShaderNodeVertexColor"); gm = nt.nodes.new("ShaderNodeGamma"); gm.inputs[1].default_value = 2.2
    nt.links.new(vc.outputs[0], gm.inputs[0]); nt.links.new(gm.outputs[0], bs.inputs["Base Color"])
    return m
VCOL = vcol_mat("vcol_srgb")

def imp(rel, loc, rot=0.0, scale=1.0):
    path = os.path.join(A, rel)
    if not os.path.exists(path):
        print("MISSING", rel); return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = list(set(bpy.data.objects) - before)
    for o in new:
        if o.type == 'MESH' and o.data.color_attributes:
            ca = o.data.color_attributes[0]
            vals = [tuple(ca.data[k].color[:3]) for k in range(0, len(ca.data), max(1, len(ca.data) // 50))]
            if not all(min(v) > 0.99 for v in vals):
                o.data.materials.clear(); o.data.materials.append(VCOL)
        if o.animation_data: o.animation_data.action = None
    holder = bpy.data.objects.new("place", None); sc.collection.objects.link(holder)
    holder.location = loc; holder.rotation_euler = (0, 0, rot); holder.scale = (scale,) * 3
    for o in new:
        if o.parent is None: o.parent = holder
    return new

# ---------------------------------------------------------------- layout (cells, 2 m tiles; cell (x,y) -> (2x, 2y))
GW, GH = 16, 11
N_, E_, S_, W_ = 1, 2, 4, 8
DIRS = {N_: (0, 1), E_: (1, 0), S_: (0, -1), W_: (-1, 0)}
CANON = {"path_straight": 5, "path_corner": 3, "path_t": 7, "path_cross": 15, "path_end": 4}
RCANON = {"river_straight": 10, "river_corner": 3, "river_t": 11, "river_cross": 15, "river_end": 4}
def rot_mask(m, r):
    for _ in range(r):
        n = 0
        if m & N_: n |= W_
        if m & W_: n |= S_
        if m & S_: n |= E_
        if m & E_: n |= N_
        m = n
    return m
def pick(mask, canon):
    for name, c in canon.items():
        for r in range(4):
            if rot_mask(c, r) == mask: return name, r
    raise ValueError(mask)
def nmask(c, cells):
    m = 0
    for d, (dx, dy) in DIRS.items():
        if (c[0] + dx, c[1] + dy) in cells: m |= d
    return m

castle_c = (12, 8)
castle_cells = {(castle_c[0] + dx, castle_c[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
camp_cells = {(x, y) for x in (1, 2, 3) for y in (1, 2, 3)}
route = [(4, 2), (5, 2), (5, 3), (5, 4), (6, 4), (7, 4), (7, 5), (7, 6), (8, 6), (9, 6), (9, 7), (9, 8), (10, 8)]
route2 = []
path = set(route) | set(route2)
river = {(x, 5) for x in range(-8, 26)}
bridge = path & river
open_cells = set()
for x in range(0, GW):
    for y in range(0, GH):
        # an irregular explored island: rounded rectangle with a wobbly rim
        dx = max(0, abs(x - 7.5) - 6.0); dy = max(0, abs(y - 5.0) - 3.6)
        if math.hypot(dx, dy) + 0.6 * math.sin(x * 1.7 + y * 0.9) < 1.1:
            open_cells.add((x, y))
open_cells |= path | castle_cells | camp_cells
fog_cells = {(x, y) for x in range(-12, GW + 12) for y in range(-10, GH + 12)} - open_cells

for (x, y) in sorted(open_cells):
    loc = (x * 2.0, y * 2.0, 0.0)
    c = (x, y)
    if c in bridge:
        imp("tiles/bridge_crossing.glb", loc, 0.0); continue               # canonical: river E-W, path N-S
    if c in path:
        t, r = pick(nmask(c, path | castle_cells | camp_cells) & ~nmask(c, river - path), CANON)
        imp(f"tiles/{t}.glb", loc, r * math.pi / 2); continue
    if c in river:
        t, r = pick(nmask(c, river | fog_cells & river), RCANON); imp(f"tiles/{t}.glb", loc, r * math.pi / 2); continue
    if c in camp_cells:
        out = 0
        for dmask, (dx, dy) in DIRS.items():
            if (x + dx, y + dy) not in camp_cells and (x + dx, y + dy) not in path: out |= dmask
        if out == 0: imp("tiles/camp_ground_inner.glb", loc); continue
        canon = ("camp_ground_edge", S_) if out in (N_, E_, S_, W_) else ("camp_ground_corner", S_ | W_)
        r = next(r for r in range(4) if rot_mask(canon[1], r) == out)
        imp(f"tiles/{canon[0]}.glb", loc, r * math.pi / 2); continue
    imp("tiles/grass.glb", loc)

# ---------------------------------------------------------------- fog slab + bubbling border cubes
def fog_mesh(name, boxes):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    col = bm.loops.layers.color.new("Col")
    for (x0, y0, z0, x1, y1, z1, rgb) in boxes:
        vs = [bm.verts.new(v) for v in ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                                        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))]
        for f, shade in (((4, 5, 6, 7), 1.0), ((0, 1, 5, 4), 0.94), ((1, 2, 6, 5), 0.94), ((2, 3, 7, 6), 0.94),
                         ((3, 0, 4, 7), 0.94), ((3, 2, 1, 0), 0.8)):
            face = bm.faces.new([vs[i] for i in f])
            for l in face.loops: l[col] = (rgb[0] * shade, rgb[1] * shade, rgb[2] * shade, 1)
    bm.to_mesh(me); bm.free()
    me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); me.materials.append(VCOL)
TONE = (0.86, 0.86, 0.89); BORDER = (0.66, 0.80, 0.68)
def dist_open(c):
    return min(max(abs(c[0] - o[0]), abs(c[1] - o[1])) for o in open_cells)
boxes = []; bubbles = []
for c in fog_cells:
    d = dist_open(c)
    t = min(1.0, (d - 1) / 2.0)
    rgb = tuple(BORDER[i] * 0.5 * (1 - t) + TONE[i] * (0.5 + 0.5 * t) for i in range(3))
    j = 0.985 + 0.03 * rng.random(); rgb = tuple(v * j for v in rgb)
    x0, y0 = c[0] * 2 - 1, c[1] * 2 - 1
    boxes.append((x0, y0, -0.3, x0 + 2, y0 + 2, 1.35, rgb))
    if d <= 2:                                     # border rings heave: small cubes bubbling on the slab
        n = (5, 2, 1)[d - 1] if d >= 1 else 0
        for _ in range(n):
            s = rng.uniform(0.25, 0.75) * (1.0 if d == 1 else 0.7)
            px, py = x0 + rng.uniform(0, 2 - s), y0 + rng.uniform(0, 2 - s)
            h = rng.uniform(-s * 0.5, s * 0.6)
            bubbles.append((px, py, 1.35 + h - s, px + s, py + s, 1.35 + h, tuple(min(1, v * 1.04) for v in rgb)))
fog_mesh("fog_slab", boxes); fog_mesh("fog_bubbles", bubbles)

# ---------------------------------------------------------------- castle, camp, towers, enemies, decor
cx, cy = castle_c[0] * 2.0, castle_c[1] * 2.0
imp("props/v2/castle5.glb", (cx, cy, 0), 0.0)                 # gate on model -X faces the road from the west
camp = [("camp4_command_tent", (2.2, 5.6), 0.0), ("camp4_tent_big", (5.4, 6.0), 0.0), ("camp4_totem", (6.4, 3.0), 0),
        ("camp4_fire", (4.0, 3.8), 0), ("camp4_banner", (6.6, 1.4), 0), ("camp4_tower", (1.6, 2.0), 0),
        ("camp4_supplies", (3.4, 1.4), math.pi / 2), ("camp4_tent_small", (2.0, 3.8), math.pi / 2)]
for name, (x, y), r in camp:
    imp(f"props/v2/{name}.glb", (x, y, 0), r)
towers = [("hunter", (4, 3), 3), ("bell", (6, 3), 4), ("prism", (8, 7), 3), ("sentinel", (10, 7), 5), ("ricochet", (6, 6), 2)]
for body, (x, y), g in towers:
    imp(f"units/bodies/{body}_g{g}.glb", (x * 2.0, y * 2.0, 0), rng.choice((0, 1, 2, 3)) * math.pi / 2, 0.72)
def along(t):
    k = int(t); f = t - k
    (x0, y0), (x1, y1) = route[k], route[min(k + 1, len(route) - 1)]
    return (x0 + (x1 - x0) * f) * 2.0, (y0 + (y1 - y0) * f) * 2.0, math.atan2(y1 - y0, x1 - x0)
ES = 0.28 * 1.6
walkers = [("normal", 0.2, 1.0), ("fast", 0.8, 1.0), ("normal", 1.5, 1.0), ("shielded", 2.4, 1.05), ("brute", 3.4, 1.0),
           ("mage", 4.6, 1.0), ("normal", 5.6, 1.0), ("fast", 6.3, 1.0), ("splitter", 7.6, 1.0), ("boss", 9.2, 1.15)]
for kind, t, s_ in walkers:
    x, y, a = along(t); side = rng.uniform(-0.3, 0.3)
    imp(f"units/enemy_{kind}.glb", (x - math.sin(a) * side, y + math.cos(a) * side, -0.04), a + math.pi / 2, ES * s_)
used = path | river | camp_cells | castle_cells | {c for _, c, _ in towers}
trees = ["deco_tree_box_big", "deco_tree_box_small", "deco_tree_box_tall", "deco_tree_box_side", "deco_tree_cubes_a",
         "deco_tree_cubes_b", "deco_tree_cubes_c", "deco_tree_round"]
smalls = ["deco_rock_block_a", "deco_rock_block_b", "deco_bush_cluster", "deco_bush_single", "deco_stone_pair",
          "deco_flower_pair", "deco_grass_tiny", "deco_flower_clover_red"]
for c in sorted(open_cells - used):
    near_path = any((c[0] + dx, c[1] + dy) in path for dx in (-1, 0, 1) for dy in (-1, 0, 1))
    edge = dist_open(c) if False else min(abs(c[0] - f[0]) + abs(c[1] - f[1]) for f in fog_cells if abs(c[0] - f[0]) + abs(c[1] - f[1]) <= 2) if any(abs(c[0] - f[0]) + abs(c[1] - f[1]) <= 2 for f in fog_cells) else 9
    p_tree = 0.0 if near_path else (0.55 if edge <= 2 else 0.22)
    if rng.random() < p_tree:
        tint = rng.choice(("", "", "_cool", "_warm"))
        imp(f"props/{rng.choice(trees)}{tint}.glb", (c[0] * 2 + rng.uniform(-0.4, 0.4), c[1] * 2 + rng.uniform(-0.4, 0.4), 0),
            rng.choice((0, 1, 2, 3)) * math.pi / 2, rng.uniform(0.86, 1.08))
    for _ in range(rng.choice((0, 1, 1, 2))):
        imp(f"props/{rng.choice(smalls)}.glb", (c[0] * 2 + rng.uniform(-0.8, 0.8), c[1] * 2 + rng.uniform(-0.8, 0.8), 0),
            rng.choice((0, 1, 2, 3)) * math.pi / 2, rng.uniform(0.9, 1.1))

# ---------------------------------------------------------------- the game's light and view
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN')); sc.collection.objects.link(sun)
d = Vector((-0.5897, 0.2876, -0.7547))                      # game sun (-49, 64, 0) converted to Blender axes
sun.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
sun.data.energy = 3.4; sun.data.color = (1.0, 0.94, 0.83); sun.data.angle = math.radians(2.5)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; wn = w.node_tree
bg = wn.nodes["Background"]; bg.inputs[0].default_value = (0.392, 0.604, 0.871, 1); bg.inputs[1].default_value = 0.62
dark = wn.nodes.new("ShaderNodeBackground"); dark.inputs[0].default_value = (0.0044, 0.0070, 0.0050, 1)
lp = wn.nodes.new("ShaderNodeLightPath"); mix = wn.nodes.new("ShaderNodeMixShader")
wn.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wn.links.new(bg.outputs[0], mix.inputs[1])
wn.links.new(dark.outputs[0], mix.inputs[2]); wn.links.new(mix.outputs[0], wn.nodes["World Output"].inputs[0])
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 34.0; cam.data.clip_end = 400
# yaw index 0 (45 deg): camera on the +X/-Y side, looking across the corner; pitch 45 deg
off = Vector((0.5, -0.5, 0.7071)) * 80.0
cam.rotation_euler = (-off).to_track_quat('-Z', 'Y').to_euler()
centre = Vector((13.4, 8.4, 0.6))
right = Vector((0.7071, 0.7071, 0))
sc.frame_start, sc.frame_end = 1, 240
for f, s in ((1, -1.2), (240, 1.2)):
    cam.location = centre + right * s + off; cam.keyframe_insert("location", frame=f)
for fc in cam.animation_data.action.fcurves if hasattr(cam.animation_data.action, "fcurves") else []:
    for kp in fc.keyframe_points: kp.interpolation = 'SINE'
sc.frame_set(120)
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SAMPLES; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1920, 1080, RES
sc.view_settings.view_transform = 'Filmic' if 'Filmic' in [i.identifier for i in sc.view_settings.bl_rna.properties['view_transform'].enum_items] else 'AgX'
sc.view_settings.look = 'None'
sc.render.fps = 30
os.makedirs(OUT, exist_ok=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "loading_diorama.blend"), compress=True)
sc.render.filepath = os.path.join(OUT, "loading_bg_1920x1080.png")
bpy.ops.render.render(write_still=True)
