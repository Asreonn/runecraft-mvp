import bpy, sys, math
sys.argv += []
exec(open(__file__.replace("tile_orient_probe.py", "genshin_scene.py")).read().split("# ------------------------------------------------------------------ map")[0].replace("argv = sys.argv[sys.argv.index(\"--\") + 1:]", "argv = ['x', 'y']"))
bpy.ops.wm.read_factory_settings(use_empty=True)
put("TD:tile-corner-round", 0.5, 0.5); put("TD:tile-straight", 2.5, 0.5); put("NK:ground_riverStraight", 4.5, 0.5); put("TD:tile-river-bridge", 6.5, 0.5)
for name, loc, col in [("px", (1.3, 0.5, 0.4), (1, 0, 0, 1)), ("py", (0.5, 1.3, 0.4), (0, 0, 1, 1))]:
    bpy.ops.mesh.primitive_cube_add(size=0.2, location=loc); o = bpy.context.object
    m = bpy.data.materials.new(name); m.diffuse_color = col; m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col; o.data.materials.append(m)
s = bpy.context.scene; s.render.engine = "BLENDER_EEVEE"; s.render.resolution_x, s.render.resolution_y = 900, 200
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 8; co = bpy.data.objects.new("c", cam); s.collection.objects.link(co); s.camera = co
co.location = (3.5, 0.5, 10); co.rotation_euler = (0, 0, 0)
sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3; so = bpy.data.objects.new("s", sun); s.collection.objects.link(so)
w = bpy.data.worlds.new("w"); s.world = w
s.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
