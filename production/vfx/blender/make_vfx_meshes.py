"""RuneCraft VFX mesh kit, built with the Blender CLI (no GUI, no add-ons).

  blender --background --factory-startup --python production/vfx/blender/make_vfx_meshes.py

Every mesh is generated from code (deterministic seed), UV-mapped for scrolling shaders, and exported as
one GLB per mesh to assets/vfx/meshes/. Godot Y is up; glTF export converts Blender Z-up. A receipt with
the Blender version and sha256 of every output is written to production/vfx/receipts/vfx_meshes.json.

UV convention (read by shaders/vfx/*.gdshader):
  crystal / spike / rock : u around, v from base (0) to tip (1)
  dome                   : u around, v from rim (0) to pole (1)
  band                   : u around, v from bottom (0) to top (1)
  swirl                  : u along the ribbon (0 start .. 1 end), v across (0 inner .. 1 outer)
  crescent               : u along the arc, v across (0 inner .. 1 outer)
  slash                  : u along the cut (0 start .. 1 end), v across (0 inner .. 1 outer); flat in Godot XZ (Blender XY), tapered tips
  impact                 : u around, v from centre (0) to ray tips (1); flat 8-ray star in Godot XZ
  funnel                 : u around, v from ground (0) to top (1); tornado cone, 2 units tall, twisted (wind rune)
  crown                  : u around, v from ground (0) to flare tips (1); 9 uneven flares leaning out (anime ground
                           splash crown for area / burst hits; designed live in Blender through the MCP, 2026-11-22)
  (slash / impact are camera-facing anime "impact frame" cards: vfx_kit.gd orients them to the camera)
"""
import bpy, bmesh, hashlib, json, math, os, random

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
OUT = os.path.join(ROOT, "assets", "vfx", "meshes")
random.seed(1108)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = name in ("dome", "band", "swirl")
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def uv_layer(bm):
    return bm.loops.layers.uv.new("UVMap")


def ring_surface(name, rings, segs, pos_fn):
    """Grid surface: pos_fn(u, v) -> (x, y, z) Blender coords; u in [0,1] around/along, v in [0,1]."""
    bm = bmesh.new(); uv = uv_layer(bm)
    verts = [[bm.verts.new(pos_fn(i / segs, j / rings)) for i in range(segs + 1)] for j in range(rings + 1)]
    for j in range(rings):
        for i in range(segs):
            f = bm.faces.new((verts[j][i], verts[j][i + 1], verts[j + 1][i + 1], verts[j + 1][i]))
            for loop, (a, b) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                loop[uv].uv = (a / segs, b / rings)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6) if False else None
    return finish(name, bm)


def pointed(name, sides, length, radius, base_tip, jitter=0.0):
    """Faceted crystal: base point (if base_tip) - ring - tip, along Blender +Z."""
    bm = bmesh.new(); uv = uv_layer(bm)
    ring_z = length * (0.28 if base_tip else 0.0)
    ring = []
    for i in range(sides):
        a = math.tau * i / sides
        r = radius * (1.0 + random.uniform(-jitter, jitter))
        ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, ring_z)))
    tip = bm.verts.new((0, 0, length))
    base = bm.verts.new((0, 0, 0 if base_tip else -0.0001))
    for i in range(sides):
        a, b = ring[i], ring[(i + 1) % sides]
        f = bm.faces.new((a, b, tip))
        for loop, uvv in zip(f.loops, ((i / sides, 0.3), ((i + 1) / sides, 0.3), ((i + 0.5) / sides, 1.0))):
            loop[uv].uv = uvv
        f2 = bm.faces.new((b, a, base))
        for loop, uvv in zip(f2.loops, (((i + 1) / sides, 0.3), (i / sides, 0.3), ((i + 0.5) / sides, 0.0))):
            loop[uv].uv = uvv
    return finish(name, bm)


def rock():
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.5)
    for v in bm.verts:
        v.co *= random.uniform(0.78, 1.12)
        v.co.z *= 0.8
    uv = uv_layer(bm)
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            loop[uv].uv = ((math.atan2(co.y, co.x) / math.tau) % 1.0, co.z + 0.5)
    return finish("rock", bm)


def slash_pos(u, v):
    """Anime cut: a 150° arc whose middle passes through the origin, fat in the middle, sharp at both tips."""
    a = (u - 0.5) * math.pi * 0.84
    w = math.sin(math.pi * u) ** 0.9 * (0.85 + 0.15 * math.sin(math.pi * u * 0.5 + 0.3))
    r = 0.78 + (v - 0.5) * 0.30 * w
    return (math.cos(a) * r - 0.78, math.sin(a) * r, 0.0)    # Blender XY = Godot XZ (normal +Y)


STAR_RAYS = [1.0, 0.62, 0.88, 0.55, 1.0, 0.66, 0.84, 0.58]


def impact_pos(u, v):
    """Impact star: 8 uneven rays (tips at even samples, valleys at odd ones) - u around, v centre -> tip."""
    i = int(round(u * 16)) % 16
    r = STAR_RAYS[i // 2] if i % 2 == 0 else 0.2
    a = u * math.tau
    return (math.cos(a) * r * v, math.sin(a) * r * v, 0.0)


CROWN_SPIKES = 9
CROWN_JAG = [1.0, 0.72, 0.9, 0.62, 1.0, 0.8, 0.68, 0.95, 0.75]


def crown_pos(u, v):
    """Ground splash crown: radius-1 ring, uneven pointed flares (v = height share), leaning outward as they rise."""
    k = (u * CROWN_SPIKES) % 1.0
    spike = (1.0 - abs(2.0 * k - 1.0)) ** 1.6
    h = v * (0.25 + 0.75 * spike * CROWN_JAG[int(u * CROWN_SPIKES) % CROWN_SPIKES])
    r = 1.0 + 0.45 * h
    a = u * math.tau
    return (math.cos(a) * r, math.sin(a) * r, h)


def funnel_pos(u, v):
    """Tornado funnel: narrow at the ground, wide at the top, the wall twisted 1.25 turns (u around, v up)."""
    r = 0.18 + 0.82 * v ** 1.35
    a = u * math.tau + v * math.tau * 1.25
    return (math.cos(a) * r, math.sin(a) * r, v * 2.0)


def main():
    reset()
    os.makedirs(OUT, exist_ok=True)
    meshes = {
        # ice / crystal projectile, long axis +Z (Godot -Z after export = forward of look_at)
        "crystal": lambda: pointed("crystal", 6, 1.0, 0.22, True, 0.12),
        # ground spike (ice nova, rock slam): base at origin, tip up
        "spike": lambda: pointed("spike", 5, 1.0, 0.28, False, 0.18),
        "rock": rock,
        "dome": lambda: ring_surface("dome", 8, 24, lambda u, v: (math.cos(u * math.tau) * math.cos(v * math.pi / 2),
                                                                     math.sin(u * math.tau) * math.cos(v * math.pi / 2),
                                                                     math.sin(v * math.pi / 2))),
        "band": lambda: ring_surface("band", 2, 32, lambda u, v: (math.cos(u * math.tau) * (1.0 - 0.12 * v),
                                                                     math.sin(u * math.tau) * (1.0 - 0.12 * v), v)),
        "swirl": lambda: ring_surface("swirl", 2, 64, lambda u, v: (math.cos(u * math.tau * 1.75) * (0.55 + 0.45 * v) * (1.0 - 0.35 * u),
                                                                       math.sin(u * math.tau * 1.75) * (0.55 + 0.45 * v) * (1.0 - 0.35 * u),
                                                                       u * 1.0 + 0.08 * v)),
        "crescent": lambda: ring_surface("crescent", 2, 24, lambda u, v: (math.cos((u - 0.5) * math.pi * 0.9) * (0.62 + 0.38 * v),
                                                                             math.sin((u - 0.5) * math.pi * 0.9) * (0.62 + 0.38 * v), 0.0)),
        "slash": lambda: ring_surface("slash", 3, 32, slash_pos),
        "impact": lambda: ring_surface("impact", 2, 16, impact_pos),
        "crown": lambda: ring_surface("crown", 3, CROWN_SPIKES * 4, crown_pos),
        "funnel": lambda: ring_surface("funnel", 10, 28, funnel_pos),
    }
    # VFX_MESHES_ONLY=slash,impact rebuilds just those (the others keep their bytes); the receipt is merged.
    only = [n for n in os.environ.get("VFX_MESHES_ONLY", "").split(",") if n]
    rec = os.path.join(ROOT, "production", "vfx", "receipts", "vfx_meshes.json")
    receipt = {"blender": bpy.app.version_string, "generator": "production/vfx/blender/make_vfx_meshes.py", "seed": 1108, "outputs": {}}
    if only and os.path.exists(rec):
        receipt["outputs"] = json.load(open(rec)).get("outputs", {})
    for name, build in meshes.items():
        if only and name not in only:
            continue
        reset()
        ob = build()
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        path = os.path.join(OUT, name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                                  export_materials="NONE", export_yup=True)
        receipt["outputs"]["assets/vfx/meshes/%s.glb" % name] = {
            "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest(), "verts": len(ob.data.vertices), "faces": len(ob.data.polygons)}
    os.makedirs(os.path.dirname(rec), exist_ok=True)
    with open(rec, "w") as f:
        json.dump(receipt, f, indent=2)
    print("VFX_MESHES", json.dumps(receipt))


main()
