"""Genshin-like look test of the downloaded CC0 packs (Kenney + KayKit), rendered in Blender (Eevee, headless).

  blender -b --factory-startup --python genshin_scene.py -- <scene> <out.png> [--raw]
  scenes: overview | castle | camp        --raw: original pack colours + plain lighting (before/after comparison)

User 2026-11-25: voxel is dropped; Nature Kit palette disliked -> Genshin Impact-like palette, render a few scenes with
the existing models. Palette: every pack colour goes through grade() (lush yellow-green instead of mint, warm cream
stone instead of lavender grey, softened oranges, warm wood, turquoise water); Nature Kit materials get exact
overrides by name. Shading: toon ramp (Shader to RGB) with blue-violet shadows, warm sun, sky gradient, Freestyle
outline. Source files are only read (images are graded in memory, never saved back).
"""
import bpy, colorsys, json, math, sys
from pathlib import Path
from mathutils import Vector

HERE = Path(__file__).resolve().parent
INV = json.loads((HERE.parent / "inventory.json").read_text())
SRC = Path(INV["source"])
A = {"TD": "Tower Defense Kit", "CA": "Castle Kit", "GY": "Graveyard Kit", "NK": "Nature Kit", "SV": "Survival Kit",
     "MD": "Mini Dungeon", "PI": "Pirate Kit", "FT": "Fantasy Town Kit", "KS": "KayKit_Skeletons_1.1_FREE",
     "KH": "KayKit_Medieval_Hexagon_Pack_1.0_FREE", "KF": "KayKit_Forest_Nature_Pack_1.0_FREE",
     "KR": "KayKit_ResourceBits_1.0_FREE", "MF": "kenney_mini-forest_1.0", "GY5": "kenney_graveyard-kit_5.0"}
argv = sys.argv[sys.argv.index("--") + 1:]
SCENE, OUT, RAW = argv[0], argv[1], "--raw" in argv
TOP = 0.2            # top of a Tower Defense Kit ground tile (Kenney units: 1 cell = 1 unit)


def hexc(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


# ------------------------------------------------------------------ palette (sRGB in, sRGB out)
NK_OVERRIDE = {"grass": "#8cc85a", "leafsGreen": "#6cb64a", "leafsDark": "#3f8a4c", "leafsFall": "#f0ae4c",
               "dirt": "#e2c28f", "dirtDark": "#b88e60", "stone": "#dcd5c6", "stoneDark": "#aaa597",
               "water": "#55cfe0", "wood": "#c98b58", "woodBark": "#9a6a46", "woodBarkDark": "#7a5338",
               "woodDark": "#8a5b3b", "woodInner": "#f0d9b0", "woodBirch": "#f3eee2", "colorRed": "#e0545a",
               "colorYellow": "#ffd35a", "corn": "#f2cf6a"}


def grade(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    d = h * 360
    if s > 0.22 and 85 <= d <= 200:            # mint / teal greens -> lush yellow-green
        d = 96 + (d - 85) * 0.13
        s = min(0.62, max(0.46, s))
        v = min(1.0, v * 0.98)
    elif s > 0.3 and d <= 42:                  # loud oranges: light ones -> warm sand path, dark ones -> warm wood
        if v > 0.82:
            d, s, v = 34, s * 0.55, min(1.0, v * 1.02)
        else:
            d, s = d + 4, s * 0.82
    elif s < 0.32 and 195 <= d <= 260 and v > 0.3:   # lavender-grey stone -> warm cream stone
        d, s, v = 40, s * 0.45, min(1.0, v * 1.07)
    elif s < 0.3 and v <= 0.3:                 # near-black slate -> deep blue-violet
        d, s = 235, max(s, 0.18)
    elif 195 <= d <= 245 and s >= 0.32:        # blues (roofs, water) -> a bit richer
        s, v = min(1.0, s * 1.08), min(1.0, v * 1.04)
    return colorsys.hsv_to_rgb((d % 360) / 360, s, v)


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


GRADED = set()


def grade_image(img):
    if img is None or img.name in GRADED:
        return
    GRADED.add(img.name)
    px = list(img.pixels[:])
    cache = {}
    for i in range(0, len(px), 4):
        k = (round(px[i], 3), round(px[i + 1], 3), round(px[i + 2], 3))
        if k not in cache:
            cache[k] = grade(*k)
        px[i:i + 3] = cache[k]
    img.pixels[:] = px


# ------------------------------------------------------------------ toon material
def toon(mat):
    if mat is None or mat.get("toon"):
        return
    mat["toon"] = 1
    nt = mat.node_tree
    if nt is None:
        return
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        return
    base_in = bsdf.inputs["Base Color"]
    tex = base_in.links[0].from_node if base_in.links else None
    name = mat.name.split(".")[0]
    if tex is not None and tex.type == "TEX_IMAGE":
        grade_image(tex.image)
        color_socket = tex.outputs["Color"]
    else:
        c = base_in.default_value
        if name in NK_OVERRIDE:
            sr = hexc(NK_OVERRIDE[name])
        else:
            sr = grade(*(srgb(c[i]) for i in range(3)))
        rgb = nt.nodes.new("ShaderNodeRGB")
        rgb.outputs[0].default_value = (*(lin(x) for x in sr), 1)
        color_socket = rgb.outputs[0]
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    dif = nt.nodes.new("ShaderNodeBsdfDiffuse")
    s2r = nt.nodes.new("ShaderNodeShaderToRGB")
    bw = nt.nodes.new("ShaderNodeRGBToBW")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.interpolation = "EASE"
    cr.elements[0].position, cr.elements[0].color = 0.0, (0.42, 0.45, 0.72, 1)     # blue-violet shadow
    cr.elements[1].position, cr.elements[1].color = 0.30, (0.80, 0.80, 0.92, 1)
    e = cr.elements.new(0.42)
    e.color = (1.0, 0.97, 0.92, 1)                                               # warm lit
    e2 = cr.elements.new(0.95)
    e2.color = (1.12, 1.08, 1.0, 1)
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    em = nt.nodes.new("ShaderNodeEmission")
    L = nt.links.new
    L(dif.outputs[0], s2r.inputs[0]); L(s2r.outputs[0], bw.inputs[0]); L(bw.outputs[0], ramp.inputs[0])
    oi = nt.nodes.new("ShaderNodeObjectInfo")
    var = nt.nodes.new("ShaderNodeMapRange"); var.inputs[3].default_value = 0.94; var.inputs[4].default_value = 1.05
    vmul = nt.nodes.new("ShaderNodeMix"); vmul.data_type, vmul.blend_type = "RGBA", "MULTIPLY"; vmul.inputs[0].default_value = 1.0
    L(oi.outputs["Random"], var.inputs[0]); L(color_socket, vmul.inputs[6]); L(var.outputs[0], vmul.inputs[7])
    fr = nt.nodes.new("ShaderNodeLayerWeight"); fr.inputs[0].default_value = 0.12
    rim = nt.nodes.new("ShaderNodeMix"); rim.data_type, rim.blend_type = "RGBA", "ADD"
    rim.inputs[7].default_value = (0.35, 0.30, 0.22, 1)
    L(vmul.outputs[2], mul.inputs[6]); L(ramp.outputs[0], mul.inputs[7])
    L(fr.outputs["Facing"], rim.inputs[0]); L(mul.outputs[2], rim.inputs[6]); L(rim.outputs[2], em.inputs[0])
    L(em.outputs[0], out.inputs["Surface"])
    alpha = bsdf.inputs.get("Alpha")
    if alpha is not None and (alpha.links or alpha.default_value < 0.99):   # glass / water: keep see-through
        mix = nt.nodes.new("ShaderNodeMixShader"); tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        if alpha.links:
            L(alpha.links[0].from_socket, mix.inputs[0])
        else:
            mix.inputs[0].default_value = alpha.default_value
        L(tr.outputs[0], mix.inputs[1]); L(em.outputs[0], mix.inputs[2]); L(mix.outputs[0], out.inputs["Surface"])


# ------------------------------------------------------------------ import + placement
ACTIONS = {}


def imp(ref):
    a, m = ref.split(":", 1)
    path = SRC / INV["packs"][A[a]]["models"][m]
    before = set(bpy.data.objects)
    acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(path))
    new = [o for o in bpy.data.objects if o not in before]
    for act in set(bpy.data.actions) - acts:
        ACTIONS.setdefault(act.name.split(".")[0], act)
    root = bpy.data.objects.new(f"G_{m}", None)
    bpy.context.scene.collection.objects.link(root)
    for o in new:
        if o.parent is None:
            o.parent = root
    return root, new


def bbox(objs):
    bpy.context.view_layer.update()
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    return lo, hi


def put(ref, x, y, rot=0, scale=1.0, z=None, top=None, anim=None, frame=0.0, ink=True):
    """Place a model: centre on (x, y) (cell centres are integers + 0.5), bottom at z (default TOP) or top at `top`."""
    root, objs = imp(ref)
    if not ink:
        noink = bpy.data.collections.get("NoInk") or bpy.data.collections.new("NoInk")
        if noink.name not in bpy.context.scene.collection.children:
            bpy.context.scene.collection.children.link(noink)
        for o in objs + [root]:
            noink.objects.link(o)
            for c in list(o.users_collection):
                if c != noink:
                    c.objects.unlink(o)
    root.scale = (scale,) * 3
    root.rotation_euler[2] = math.radians(rot)
    if anim:
        for o in objs:
            if o.type == "ARMATURE":
                act = ACTIONS.get(anim)
                if act is not None:
                    o.animation_data_create()
                    o.animation_data.action = act
                    if hasattr(o.animation_data, "action_slot") and len(act.slots):
                        o.animation_data.action_slot = act.slots[0]
                    bpy.context.scene.frame_set(int(frame))
    lo, hi = bbox(objs)
    dz = (top - hi.z) if top is not None else ((TOP if z is None else z) - lo.z)
    root.location = (x - (lo.x + hi.x) / 2, y - (lo.y + hi.y) / 2, dz)
    lo2, hi2 = bbox(objs)
    return hi2.z


def stack(refs, x, y, z=None, rot=0, scale=1.0):
    h = TOP if z is None else z
    for r in refs:
        h = put(r, x, y, rot=rot, scale=scale, z=h)
    return h


def load_rig_actions():
    for f in ["Rig_Medium_MovementBasic.glb", "Rig_Medium_General.glb"]:
        p = next(SRC.glob(f"KayKit_Skeletons*/*/Animations/gltf/Rig_Medium/{f}"))
        before, acts = set(bpy.data.objects), set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=str(p))
        for act in set(bpy.data.actions) - acts:
            act.use_fake_user = True
            ACTIONS[act.name.split(".")[0]] = act
        for o in set(bpy.data.objects) - before:
            bpy.data.objects.remove(o, do_unlink=True)


# ------------------------------------------------------------------ map: 14 x 10 cells
W, H = 14, 10
PATH = [(x, 7) for x in range(0, 5)] + [(4, y) for y in range(6, 2, -1)] + [(x, 3) for x in range(4, 11)]
RIVER = [(8, y) for y in range(H)]
PLATEAU = [(1, 1), (2, 1), (1, 2), (2, 2), (1, 3), (2, 3)]
CASTLE = (12, 3)


def ground():
    ps, rs = set(PATH), set(RIVER)
    for x in range(W):
        for y in range(H):
            c = (x, y)
            cx, cy = x + 0.5, y + 0.5
            if c in ps and c in rs:
                put("TD:tile-river-bridge", cx, cy, rot=0, top=TOP, ink=False)
            elif c in ps:
                n = {(dx, dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + dx, y + dy) in ps or (x + dx < 0)}
                if n in ({(1, 0), (-1, 0)},):
                    put("TD:tile-straight", cx, cy, rot=90, top=TOP, ink=False)
                elif n in ({(0, 1), (0, -1)},):
                    put("TD:tile-straight", cx, cy, rot=0, top=TOP, ink=False)
                else:   # corner: which pair
                    rot = {frozenset({(0, -1), (1, 0)}): 0, frozenset({(1, 0), (0, 1)}): 90,
                           frozenset({(0, 1), (-1, 0)}): 180, frozenset({(-1, 0), (0, -1)}): 270}.get(frozenset(n), 0)
                    put("TD:tile-corner-round", cx, cy, rot=rot, top=TOP, ink=False)
            elif c in rs:
                put("NK:ground_riverStraight", cx, cy, rot=0, scale=1.0, top=TOP, ink=False)
            elif c in PLATEAU:
                put("TD:tile", cx, cy, top=TOP, ink=False)
            else:
                put("TD:tile", cx, cy, top=TOP, ink=False)


def scatter():
    trees = [("NK:tree_default", 0, 9), ("NK:tree_oak", 1, 9), ("KF:Tree_1_A_Color1", 2, 8.6), ("NK:tree_fat", 0.6, 5),
             ("NK:tree_default", 6.4, 9.2), ("KF:Tree_2_A_Color1", 7.2, 8.4), ("NK:tree_oak", 10, 9), ("NK:tree_detailed", 11.4, 8.8),
             ("KF:Tree_1_B_Color1", 13, 9), ("NK:tree_default", 13.2, 6.6), ("NK:tree_fat", 9.6, 0.5), ("KF:Tree_3_A_Color1", 6.2, 0.6),
             ("NK:tree_oak", 12.8, 0.4), ("NK:tree_default", 3.4, 0.3)]
    for ref, x, y in trees:
        put(ref, x + 0.5, y + 0.5, rot=(x * 37) % 360, scale=0.32 if ref.startswith("KF") else 1.0)
    small = [("NK:plant_bushLarge", 5.6, 8.2), ("NK:plant_bush", 3.2, 5.6), ("NK:flower_yellowA", 2.2, 6.0), ("NK:flower_redA", 6.4, 5.2),
             ("NK:flower_purpleA", 9.6, 6.4), ("NK:grass_large", 10.4, 5.6), ("NK:grass", 6.6, 4.4), ("NK:rock_largeA", 11.2, 7.0),
             ("NK:stone_smallA", 7.4, 2.3), ("NK:mushroom_redGroup", 1.4, 8.0), ("NK:log", 5.5, 1.5), ("NK:plant_flatTall", 7.4, 6.6),
             ("NK:plant_flatTall", 9.4, 2.0), ("NK:lily_large", 8.5, 6.5), ("KF:Bush_1_A_Color1", 11.6, 5.2), ("NK:flower_yellowB", 12.4, 6.0),
             ("NK:grass_leafs", 2.6, 4.6), ("KF:Rock_1_A_Color1", 5.4, 6.4), ("TD:detail-crystal", 3.4, 8.4)]
    for ref, x, y in small:
        z = TOP - 0.02 if ref.startswith("NK:lily") else None
        put(ref, x, y, rot=(x * 53) % 360, scale=0.3 if ref.startswith("KF") else 1.0, z=z)
    for x, y in PLATEAU:   # raised cliff blocks with trees
        put("NK:cliff_block_rock", x + 0.5, y + 0.5, z=TOP - 0.02, ink=False)
    put("NK:tree_oak", 1.5, 2.5, z=TOP + 1.0 - 0.02)
    put("NK:plant_bush", 2.4, 1.4, z=TOP + 1.0 - 0.02)
    put("NK:rock_tallB", 0.5, 0.5); put("NK:rock_tallE", 13.4, 1.6, scale=1.0)


def castle():
    x, y = CASTLE
    put("KH:building_castle_blue", x + 0.6, y + 0.5, rot=180, scale=0.95)
    for dy in (-1.6, 2.4):
        put("CA:flag-banner-long", x - 0.7, y + 0.5 + dy * 0.6)
    put("KH:flag_blue", x - 0.9, y + 2.0, scale=0.6)


def towers():
    stack(["TD:tower-round-bottom-a", "TD:tower-round-middle-a", "TD:tower-round-top-a", "TD:weapon-ballista"], 3.5, 4.5)
    stack(["TD:tower-square-bottom-b", "TD:tower-square-middle-b", "TD:weapon-cannon"], 6.5, 4.5)
    stack(["TD:tower-round-bottom-c", "TD:tower-round-crystals"], 9.5, 4.5)
    stack(["CA:tower-hexagon-base", "CA:tower-hexagon-mid", "CA:tower-hexagon-roof"], 10.5, 1.5)
    stack(["TD:tower-round-base", "TD:detail-crystal-large"], 6.5, 2.5)       # a low supporter
    stack(["TD:tower-square-bottom-a", "TD:tower-square-middle-c", "TD:weapon-catapult"], 2.5, 1.5, z=TOP + 1.0 - 0.02)


def enemies():
    load_rig_actions()
    walkers = [("KS:Skeleton_Minion", 1.2, 7.5, 90, 0), ("KS:Skeleton_Minion", 2.4, 7.4, 90, 8), ("KS:Skeleton_Warrior", 3.6, 7.6, 90, 4),
               ("KS:Skeleton_Rogue", 4.5, 5.8, 180, 12), ("KS:Skeleton_Mage", 4.4, 4.4, 180, 6), ("KS:Skeleton_Minion", 5.6, 3.5, 90, 10)]
    for ref, x, y, rot, f in walkers:
        put(ref, x, y, rot=rot, scale=0.26, anim="Walking_A", frame=f)
    put("GY:character-ghost", 7.0, 3.4, rot=90, scale=0.65, anim="walk", frame=3)


def camp():
    put("KH:building_barracks_red", 0.9, 9.0, rot=200, scale=0.5)
    put("KH:tent", 2.5, 9.2, rot=160, scale=0.5)
    put("SV:campfire-pit", 1.6, 8.3)
    put("PI:flag-pirate-high", 3.4, 8.6)
    put("KH:weaponrack", 0.4, 7.9, rot=90, scale=0.5)
    put("CA:siege-catapult", 5.7, 9.3, rot=150)


# ------------------------------------------------------------------ look
def look(cam_target, cam_dist, ortho_scale=None, yaw=45):
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x, s.render.resolution_y = 1600, 900
    s.eevee.taa_render_samples = 32
    s.view_settings.view_transform = "Standard"
    s.view_settings.look = "None"
    s.view_settings.exposure = 0.0
    w = bpy.data.worlds.new("sky"); s.world = w; w.use_nodes = True
    nt = w.node_tree; bg = nt.nodes["Background"]
    if RAW:
        bg.inputs[0].default_value = (0.35, 0.37, 0.42, 1); bg.inputs[1].default_value = 0.8
    else:
        tc = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = (0.62, 0.82, 1.0, 1)
        ramp.color_ramp.elements[1].color = (0.20, 0.45, 0.95, 1)
        nt.links.new(tc.outputs["Window"], sep.inputs[0]); nt.links.new(sep.outputs[1], ramp.inputs[0])
        nt.links.new(ramp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 0.55
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.2 if not RAW else 3.0
    sun.color = (1.0, 0.93, 0.82) if not RAW else (1, 1, 1)
    sun.angle = math.radians(2)
    so = bpy.data.objects.new("sun", sun); s.collection.objects.link(so)
    so.rotation_euler = (math.radians(48), 0, math.radians(yaw + 140))
    cam = bpy.data.cameras.new("cam")
    if ortho_scale:
        cam.type, cam.ortho_scale = "ORTHO", ortho_scale
    else:
        cam.lens = 50
    co = bpy.data.objects.new("cam", cam); s.collection.objects.link(co); s.camera = co
    t = Vector(cam_target)
    pitch, yw = math.radians(45), math.radians(yaw)
    d = Vector((-math.sin(yw) * math.cos(pitch), -math.cos(yw) * math.cos(pitch), math.sin(pitch)))
    co.location = t + d * cam_dist
    co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.clip_end = 500
    if not RAW:
        s.render.use_freestyle = True
        s.render.line_thickness_mode = "ABSOLUTE"; s.render.line_thickness = 1.3
        fs = s.view_layers[0].freestyle_settings
        ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("ink")
        if ls.linestyle is None:
            ls.linestyle = bpy.data.linestyles.new("ink")
        ls.select_by_visibility = True; ls.select_crease = True; ls.select_border = False; ls.select_silhouette = True
        ls.linestyle.color = (0.16, 0.12, 0.22); ls.linestyle.alpha = 0.75
        if bpy.data.collections.get("NoInk"):
            ls.select_by_collection = True; ls.collection = bpy.data.collections["NoInk"]; ls.collection_negation = "EXCLUSIVE"
        for m in bpy.data.materials:
            toon(m)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ground(); scatter(); castle(); towers(); enemies(); camp()
    if SCENE == "overview":
        look((7.0, 5.0, 0.0), 24.0)
    elif SCENE == "castle":
        look((10.6, 3.6, 0.6), 9.0, yaw=225)
    elif SCENE == "camp":
        look((3.0, 7.3, 0.4), 8.5, yaw=45)
    s = bpy.context.scene
    s.render.filepath = OUT
    bpy.ops.render.render(write_still=True)
    print("RENDERED", OUT)


main()
