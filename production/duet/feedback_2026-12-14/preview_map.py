"""Before/after preview of one small map patch per biome, from the game's camera angle.

Duet ground tiles go through the same fit the game applies in scripts/duet_models.gd (24 source columns ->
50 game voxels on a 2 m tile, heights x0.96 above / x0.32 below ground, 0.04 snap). Road tiles are the game's
own format (production/duet/roads). Props use their data/duet_models.json scale. The game's ground shader
(grain, light bands, water animation) is not reproduced: these show the models' own colours.

Run:  python3 preview_map.py ASSET_ROOT OUT_DIR [biome ...] [--close]
      ASSET_ROOT is a folder laid out like assets/ (the repo's assets/ for 'after', a git-exported copy for 'before').
"""
import json, math, os, sys
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
DUET = json.load(open(os.path.join(ROOT, "data", "duet_models.json")))

# 7 x 5 tiles. g = grass, b = grass_b, P = plateau, H = plateau_high, o = pond,
# s = path straight (E-W), c = camp edge. Second char = quarter turns.
LAYOUT = [
    "g0 b1 g2 g3 b0 g1 g0",
    "b2 g1 P0 P1 P2 o0 b3",
    "g3 b0 P3 H0 P0 g2 b1",
    "g1 b2 P1 P2 P3 b1 g0",
    "s1 s1 s1 s1 s1 s1 s1",
]
# props: (biome-relative key, tile i, tile j, dx, dy, turn)
PROPS = {
    "meadow": [("tree_round", 0, 1, 0.3, 0.2), ("flower_pair", 1, 3, 0.1, 0.0), ("clover_white", 4, 3, 0.4, -0.3),
               ("tree_small_autumn", 6, 0, -0.2, 0.3), ("bush_cluster", 4, 0, 0.0, 0.2), ("rock_small_a", 2, 0, 0.2, 0.2),
               ("flower", 5, 3, 0.0, 0.3), ("tiny_flowers", 1, 0, -0.3, -0.2), ("clover_blue", 3, 0, -0.4, 0.4)],
    "mountain": [("pine_big_a", 0, 0, 0.3, 0.2), ("heather", 1, 3, 0.1, 0.0), ("heather", 4, 3, 0.4, -0.3),
                 ("pine_small_a", 6, 0, -0.2, 0.3), ("juniper_a", 4, 0, 0.0, 0.2), ("boulder_b", 2, 0, 0.2, 0.2),
                 ("grass_tuft", 5, 3, 0.0, 0.3), ("cairn", 1, 0, -0.3, -0.2)],
    "canyon": [("cactus_arms", 0, 0, 0.3, 0.2), ("desert_flowers", 1, 3, 0.1, 0.0), ("cactus_single", 4, 3, 0.4, -0.3),
               ("hoodoo_small", 6, 0, -0.2, 0.3), ("cactus_cluster", 4, 0, 0.0, 0.2), ("dry_tuft", 2, 0, 0.2, 0.2),
               ("desert_flowers", 5, 3, 0.0, 0.3), ("scrub_a", 1, 0, -0.3, -0.2)],
    "glacier": [("snow_pine_big", 0, 0, 0.3, 0.2), ("frost_flowers", 1, 3, 0.1, 0.0), ("ice_shard_pair", 4, 3, 0.4, -0.3),
                ("snow_pine_small", 6, 0, -0.2, 0.3), ("frosted_rock", 4, 0, 0.0, 0.2), ("frosted_tuft", 2, 0, 0.2, 0.2)],
    "volcanic": [("obsidian_spire", 0, 0, 0.3, 0.2), ("ember_flowers", 1, 3, 0.1, 0.0), ("basalt_small", 4, 3, 0.4, -0.3),
                 ("snag_medium", 6, 0, -0.2, 0.3), ("ember_cluster", 4, 0, 0.0, 0.2), ("ash_tuft", 2, 0, 0.2, 0.2)],
}
TILE_KEY = {"g": "grass", "b": "grass_b", "P": "plateau_grass_l1", "H": "plateau_grass_l2", "o": "pond"}


def tile_path(asset_root, biome, kind):
    pre = "tiles/" if biome == "meadow" else f"tiles/biomes/{biome}/"
    return asset_root, pre + kind + ".glb"


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in objs if o.type == "MESH"]
    for o in objs:
        if o.type != "MESH":
            pass
    # bake world transforms into a single joined mesh
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    for o in objs:
        if o.name in bpy.data.objects and o.type != "MESH":
            bpy.data.objects.remove(o)
    ob = bpy.context.view_layer.objects.active
    ob.rotation_mode = "XYZ"
    return ob


def vcol_material():
    m = bpy.data.materials.get("pv_vcol")
    if m:
        return m
    m = bpy.data.materials.new("pv_vcol")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.9
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Color"
    gam = nt.nodes.new("ShaderNodeGamma")
    gam.inputs["Gamma"].default_value = 2.2       # COLOR_0 holds sRGB values (the ground shader converts)
    nt.links.new(attr.outputs["Color"], gam.inputs["Color"])
    nt.links.new(gam.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def fit_duet_tile(obj):
    """scripts/duet_models.gd _palette_mesh, mode 'tile' (Blender Z up: game y = Blender z)."""
    for v in obj.data.vertices:
        x, y, z = v.co
        x = round(round(x * 8.0) * 25.0 / 12.0) * 0.04
        y = round(round(y * 8.0) * 25.0 / 12.0) * 0.04
        z = round(z * (0.32 if z < 0 else 0.96) / 0.04) * 0.04
        v.co = (x, y, z)


def load_tile(asset_root, biome, kind):
    root, rel = tile_path(asset_root, biome, kind)
    spec = DUET.get(rel)
    if spec:
        obj = import_glb(os.path.join(root, spec["file"]))
        fit_duet_tile(obj)
    else:
        obj = import_glb(os.path.join(root, rel))
        if obj.data.color_attributes:
            obj.data.color_attributes.active_color = obj.data.color_attributes[0]
            obj.data.materials.clear()
            obj.data.materials.append(vcol_material())
    return obj


def load_prop(asset_root, biome, name):
    pre = {"meadow": "meadow", "mountain": "mountain", "canyon": "canyon", "glacier": "glacier", "volcanic": "volcanic"}[biome]
    file = f"tiles/duet/{biome}/{pre}_{name}.glb"
    scale = 1.0
    for k, v in DUET.items():
        if v["file"] == file and v["mode"] == "prop":
            scale = v["scale"]
            break
    obj = import_glb(os.path.join(asset_root, file))
    obj.scale = (scale, scale, scale)
    return obj


def setup(samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("W")
    sc.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.75, 0.80, 0.90, 1)
    bg.inputs["Strength"].default_value = 0.6
    sd = bpy.data.lights.new("Sun", "SUN")
    sd.energy = 3.0
    sd.angle = math.radians(8)
    sd.color = (1.0, 0.96, 0.9)
    sun = bpy.data.objects.new("Sun", sd)
    sc.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(40), 0, math.radians(-30))
    return sc


def render(asset_root, biome, out, close=False, samples=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = setup(samples)
    rows = [r.split() for r in LAYOUT]
    H, Wd = len(rows), len(rows[0])
    cache = {}
    for j, row in enumerate(rows):
        for i, cell in enumerate(row):
            k, turn = cell[0], int(cell[1])
            if k == "s":
                kind = "path_straight"
            else:
                kind = TILE_KEY[k]
            src = cache.get(kind)
            if src is None:
                src = load_tile(asset_root, biome, kind)
                src.location = (1000, 1000, 0)
                cache[kind] = src
            o = src.copy()
            o.data = src.data
            sc.collection.objects.link(o)
            o.location = (i * 2.0, -j * 2.0, 0.96 if k == "H" else 0.0)
            o.rotation_euler = (0, 0, turn * math.pi / 2)
    for o in cache.values():
        bpy.data.objects.remove(o)
    plateau_cells = {(i, j) for j, r in enumerate(rows) for i, c in enumerate(r) if c[0] in "PH"}
    for name, i, j, dx, dy in PROPS.get(biome, []):
        try:
            o = load_prop(asset_root, biome, name)
        except Exception as e:  # noqa: BLE001
            print("missing prop", name, e)
            continue
        z = (1.92 if rows[j][i][0] == "H" else 0.96) if (i, j) in plateau_cells else 0.0
        o.location = (i * 2.0 + dx, -j * 2.0 + dy, z)
        o.rotation_euler = (0, 0, ((i + j) % 4) * math.pi / 2)
    # camera: pitch 45 deg, yaw 45 deg (the game's), orthographic
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("Cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    centre = Vector(((Wd - 1) * 1.0, -(H - 1) * 1.0, 0.3))
    if close:
        centre = Vector((3.6, -6.2, 0.5))
    pitch = math.radians(45)
    yaw = math.radians(45)
    d = Vector((math.sin(yaw) * math.cos(pitch), -math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
    cam.location = centre + d * 60
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    cam_d.clip_end = 500
    cam_d.ortho_scale = 7.5 if close else 17.5
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 1000
    sc.render.film_transparent = False
    sc.render.filepath = out
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    close = "--close" in sys.argv
    asset_root, out_dir = args[0], args[1]
    biomes = args[2:] or ["meadow", "mountain", "canyon", "glacier", "volcanic"]
    os.makedirs(out_dir, exist_ok=True)
    for b in biomes:
        render(asset_root, b, os.path.join(out_dir, f"{b}{'_close' if close else ''}.png"), close)
