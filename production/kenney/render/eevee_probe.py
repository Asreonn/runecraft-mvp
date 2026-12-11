import bpy, sys
s = bpy.context.scene
print("engines:", [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items])
s.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
s.render.resolution_x, s.render.resolution_y = 160, 90
s.render.filepath = sys.argv[-1]
bpy.ops.render.render(write_still=True)
print("ENGINE_OK", s.render.engine)
