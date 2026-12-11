extends RefCounted
## Keeps one copy of every runtime StandardMaterial3D variant alive (6 Dec perf, tools/hitch_probe.gd + --verbose:
## Godot frees a BaseMaterial3D's generated shader when the LAST material with that feature set goes away, and the next
## material with the same flags rebuilds the shader and its render pipelines — "Loading cache for shader
## SceneForwardClusteredShaderRD" ~250×/min in waves and a 60–160 ms frame each time). Example: an enemy's death fade
## turns its materials transparent; when the last fading enemy is gone the transparent variant was freed, so every
## next death rebuilt it. One kept copy per flag set costs nothing and is never drawn.

static var _kept := {}


static func keep(m: Material) -> void:
	if not m is BaseMaterial3D:
		return
	var b := m as BaseMaterial3D
	var key := "%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [b.transparency, b.shading_mode, b.billboard_mode, int(b.no_depth_test),
		int(b.emission_enabled), int(b.vertex_color_use_as_albedo), int(b.albedo_texture != null), b.texture_filter, b.cull_mode,
		b.depth_draw_mode, b.blend_mode, int(b.fixed_size)]
	if not _kept.has(key):
		_kept[key] = b.duplicate()


static func count() -> int:
	return _kept.size()
