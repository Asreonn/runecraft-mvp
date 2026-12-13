"""RuneCraft loading-screen diorama (Duet, 13 Dec 2026, TODO_DUET 'Yükleme ekranı'). Builds the scene from the game's
own tiles (the new Duet roads + grass, 2 m tiles) and Duet's models (castle5, camp kit, tower bodies, enemies, meadow
trees), saves loading_diorama.blend and renders a 1920x1080 still. The camera has a slow 8 s dolly keyed on frames
1-240 so a seamless ping-pong video loop can be rendered from the same .blend (see README)."""
import bpy, sys, math, os, random
argv = sys.argv[sys.argv.index("--") + 1:]
ROOT, GAME, OUT = argv[0], argv[1], argv[2]          # /mnt/project-files/runecraft, repo root, output dir
SAMPLES = int(argv[3]) if len(argv) > 3 else 64
RES = int(argv[4]) if len(argv) > 4 else 100
TILES = os.path.join(GAME, "assets/tiles")
rng = random.Random(1213)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
mat = bpy.data.materials.new("vcol_srgb")
nt = mat.node_tree if mat.node_tree else None
mat.use_nodes = True
nt = mat.node_tree
bs = nt.nodes["Principled BSDF"]; bs.inputs["Roughness"].default_value = 0.9
vc = nt.nodes.new("ShaderNodeVertexColor"); gm = nt.nodes.new("ShaderNodeGamma"); gm.inputs[1].default_value = 2.2
nt.links.new(vc.outputs[0], gm.inputs[0]); nt.links.new(gm.outputs[0], bs.inputs["Base Color"])

USED_ACTIONS = set()

def imp(path, loc, rot=0.0, scale=1.0, srgb=True):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in set(bpy.data.objects) - before]
    roots = [o for o in new if o.parent is None]
    for o in new:
        if o.type == 'MESH' and srgb and o.data.color_attributes:
            ca = o.data.color_attributes[0]
            vals = [tuple(ca.data[k].color[:3]) for k in range(0, len(ca.data), max(1, len(ca.data) // 50))]
            if all(min(v) > 0.99 for v in vals):
                continue                                  # colour lives in the model's own materials
            o.data.materials.clear(); o.data.materials.append(mat)
    walk = bpy.data.actions.get("walk")
    for o in new:
        if o.animation_data:
            # enemies: hold a walk pose (the active action on import can be spawn, which starts at scale 0)
            names = [a.name for a in bpy.data.actions]
            act = next((bpy.data.actions[n] for n in names if n.startswith("walk") and n not in USED_ACTIONS), None)
            o.animation_data.action = act if act else None
    for n in [a.name for a in bpy.data.actions]: USED_ACTIONS.add(n)
    holder = bpy.data.objects.new("place", None); bpy.context.scene.collection.objects.link(holder)
    holder.location = loc; holder.rotation_euler = (0, 0, rot); holder.scale = (scale,) * 3
    for o in roots:
        o.parent = holder
    return roots

# --- ground: 12 x 8 game tiles ----------------------------------------------------------------------------------
GW, GH = 12, 8
N_, E_, S_, W_ = 1, 2, 4, 8
DIRS = {N_: (0, 1), E_: (1, 0), S_: (0, -1), W_: (-1, 0)}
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
route = [(1, 5), (1, 4), (2, 4), (3, 4), (3, 3), (3, 2), (4, 2), (5, 2), (5, 3), (5, 4), (6, 4), (7, 4), (8, 4)]
path = set(route)
extra_open = {(1, 5): N_, (8, 4): E_}
river = {(6, y) for y in range(GH)}
camp = {(x, y) for x in range(0, 3) for y in range(6, 8)}
castle_cells = {(x, y) for x in range(9, 12) for y in range(3, 7)}
def pmask(c, s):
    m = 0
    for b, (dx, dy) in DIRS.items():
        if (c[0] + dx, c[1] + dy) in s: m |= b
    return m
def rot_vec(v, r):
    for _ in range(r): v = (-v[1], v[0])
    return v
for x in range(GW):
    for y in range(GH):
        c = (x, y); loc = (x * 2.0, y * 2.0, 0)
        if c in path and c in river:
            imp(f"{TILES}/bridge_crossing.glb", loc, math.pi / 2); continue
        if c in path:
            t, r = pick(pmask(c, path) | extra_open.get(c, 0), CANON); imp(f"{TILES}/{t}.glb", loc, r * math.pi / 2); continue
        if c in river:
            t, r = pick(pmask(c, river) | (N_ if y == GH - 1 else 0) | (S_ if y == 0 else 0), RCANON)
            imp(f"{TILES}/{t}.glb", loc, r * math.pi / 2); continue
        if c in camp:
            def inside(dx, dy):
                q = (x + dx, y + dy); return q in camp or not (0 <= q[0] < GW and 0 <= q[1] < GH)
            out = [DIRS[b] for b in DIRS if not inside(*DIRS[b])]
            if len(out) == 1: t = "camp_ground_edge"; r = [k for k in range(4) if rot_vec((0, -1), k) == out[0]][0]
            elif len(out) == 2: t = "camp_ground_corner"; r = [k for k in range(4) if {rot_vec((0, -1), k), rot_vec((-1, 0), k)} == set(out)][0]
            else: t, r = "camp_ground_inner", 0
            imp(f"{TILES}/{t}.glb", loc, r * math.pi / 2); continue
        imp(f"{TILES}/grass.glb", loc)
# outer skirt so the frame never shows the map edge
m2 = bpy.data.materials.new("skirt"); m2.use_nodes = True
m2.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.235, 0.577, 0.112, 1)
m2.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
x0, x1, y0, y1 = -1.0, GW * 2.0 - 1.0, -1.0, GH * 2.0 - 1.0
for cx, cy, sx, sy in (((x0 - 60) / 2 + x0 / 2, (y0 + y1) / 2, 60, 200), ((x1 + x1 + 60) / 2, (y0 + y1) / 2, 60, 200),
                       ((x0 + x1) / 2, y0 - 30, x1 - x0, 60), ((x0 + x1) / 2, y1 + 30, x1 - x0, 60)):
    bpy.ops.mesh.primitive_plane_add(size=1, location=(cx, cy, -0.002)); sk = bpy.context.object
    sk.scale = (sx, sy, 1); sk.data.materials.append(m2)

S = f"{ROOT}/structures"; T = f"{ROOT}/tower_bodies"; E = f"{ROOT}/enemies"; M = f"{ROOT}/tiles/meadow"
# castle at the road's end, gate facing west (models face -Y)
imp(f"{S}/castle5/castle5.glb", (20.4, 9.0, 0), -math.pi / 2, 1.15)
# camp kit on the camp ground
imp(f"{S}/camp_tent_big/camp_tent_big.glb", (1.6, 13.6, 0), 0.3, 0.55)
imp(f"{S}/camp_tent_small/camp_tent_small.glb", (4.5, 14.2, 0), -0.4, 0.6)
imp(f"{S}/camp_totem/camp_totem.glb", (3.9, 12.0, 0), 0.0, 0.7)
imp(f"{S}/camp_fire/camp_fire.glb", (0.6, 11.9, 0), 0.0, 0.7)
imp(f"{S}/camp_banner/camp_banner.glb", (2.9, 11.3, 0), 0.0, 0.7)
# towers along the road (one per tile, centred)
for body, cell, g in (("hunter", (2, 3), 3), ("bell", (4, 3), 4), ("prism", (4, 1), 3), ("sentinel", (7, 5), 5),
                      ("ricochet", (7, 3), 2), ("pulse", (2, 5), 3)):
    f = f"{T}/{body}/{body}_g{g}.glb"
    if os.path.exists(f): imp(f, (cell[0] * 2.0, cell[1] * 2.0, 0), rng.uniform(-0.3, 0.3), 1.9)
# enemies walking the road toward the castle (models face -Y -> rotate to +X / along the bends)
# walkers spaced along the route centre line, facing the next cell
def along(t):
    k = int(t); f = t - k
    (x0, y0), (x1, y1) = route[k], route[min(k + 1, len(route) - 1)]
    return (x0 + (x1 - x0) * f) * 2.0, (y0 + (y1 - y0) * f) * 2.0, math.atan2(y1 - y0, x1 - x0)
walkers = [("gruk/gruk_p1", 0.6, 0.6), ("agnes/agnes_a", 1.5, 0.7), ("bob/bob_a", 2.3, 0.7), ("pip/pip_a", 3.2, 0.7),
           ("otto/otto_a", 4.6, 0.7), ("rollo/rollo_a", 6.4, 0.7), ("hilda/hilda_a", 8.3, 0.72), ("ollie/ollie_a", 9.6, 0.7)]
for rel, t, s_ in walkers:
    name = rel.split("/")[1]
    f = f"{E}/{rel}/{name}.glb"
    x, y, a = along(t)
    side = rng.uniform(-0.35, 0.35)
    if os.path.exists(f): imp(f, (x - math.sin(a) * side, y + math.cos(a) * side, -0.04), a + math.pi / 2, s_)
# trees and rocks on free grass, kept off the road / river / castle / camp and their neighbours
used = path | river | camp | castle_cells
trees = ["meadow_tree_big", "meadow_tree_round", "meadow_tree_tall", "meadow_tree_small", "meadow_tree_lean",
         "meadow_tree_round_autumn", "meadow_tree_tall_cool", "meadow_tree_big_autumn"]
rocks = ["meadow_rock_outcrop", "meadow_rock_small_a", "meadow_stone_pair", "meadow_bush_cluster", "meadow_bush"]
for x in range(-3, GW + 3):
    for y in range(-2, GH + 3):
        if (x, y) in used or any((x + dx, y + dy) in path for dx in (-1, 0, 1) for dy in (-1, 0, 1) if abs(dx) + abs(dy) == 1):
            continue
        edge = x < 0 or y < 0 or x >= GW or y >= GH
        p = 0.75 if edge else (0.32 if y >= 5 or y <= 0 else 0.18)
        if rng.random() < p:
            f = f"{M}/{rng.choice(trees)}.glb"
            imp(f, (x * 2.0 + rng.uniform(-0.5, 0.5), y * 2.0 + rng.uniform(-0.5, 0.5), 0), rng.uniform(0, 6.28), rng.uniform(0.55, 0.8))
        elif rng.random() < 0.25:
            f = f"{M}/{rng.choice(rocks)}.glb"
            imp(f, (x * 2.0 + rng.uniform(-0.6, 0.6), y * 2.0 + rng.uniform(-0.6, 0.6), 0), rng.uniform(0, 6.28), rng.uniform(0.5, 0.7))

# --- light, sky, camera -----------------------------------------------------------------------------------------
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN')); sc.collection.objects.link(sun)
sun.data.energy = 3.6; sun.data.color = (1.0, 0.86, 0.68); sun.data.angle = math.radians(4)
sun.rotation_euler = (math.radians(58), 0, math.radians(-128))
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
wn = w.node_tree; bg = wn.nodes["Background"]
grad = wn.nodes.new("ShaderNodeTexGradient"); grad.gradient_type = 'LINEAR'
tc = wn.nodes.new("ShaderNodeTexCoord"); mp = wn.nodes.new("ShaderNodeMapping")
mp.inputs["Rotation"].default_value = (0, -math.pi / 2, 0)
ramp = wn.nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].color = (0.98, 0.78, 0.55, 1); ramp.color_ramp.elements[1].color = (0.30, 0.45, 0.78, 1)
ramp.color_ramp.elements[0].position = 0.48; ramp.color_ramp.elements[1].position = 0.62
wn.links.new(tc.outputs["Generated"], mp.inputs[0]); wn.links.new(mp.outputs[0], grad.inputs[0])
wn.links.new(grad.outputs["Fac"], ramp.inputs[0]); wn.links.new(ramp.outputs[0], bg.inputs[0])
bg.inputs[1].default_value = 0.85
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 34; cam.data.dof.use_dof = True; cam.data.dof.aperture_fstop = 5.6
target = bpy.data.objects.new("target", None); sc.collection.objects.link(target); target.location = (11.0, 7.0, 0.8)
cam.data.dof.focus_object = target
tr = cam.constraints.new('TRACK_TO'); tr.target = target; tr.track_axis = 'TRACK_NEGATIVE_Z'; tr.up_axis = 'UP_Y'
sc.frame_start, sc.frame_end = 1, 240
for f, loc in ((1, (-3.0, -10.5, 12.5)), (240, (-1.2, -11.4, 12.1))):
    cam.location = loc; cam.keyframe_insert("location", frame=f)
sc.frame_set(1)
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SAMPLES; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = 1920, 1080, RES
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'
sc.render.fps = 30
os.makedirs(OUT, exist_ok=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "loading_diorama.blend"), compress=True)
sc.render.filepath = os.path.join(OUT, "loading_bg_1920x1080.png")
bpy.ops.render.render(write_still=True)
