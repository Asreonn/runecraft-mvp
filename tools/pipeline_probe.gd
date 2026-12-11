extends SceneTree
## Does a NEW material copy (same variant) trigger a render-pipeline compile, or only a new variant? (6 Dec hitch hunt)
##   gamescope --backend headless -w 1280 -h 720 -- godot --audio-driver Dummy --path . --script res://tools/pipeline_probe.gd

const GLB := preload("res://scripts/glb.gd")
const E := preload("res://scripts/enemy.gd")
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _pc() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _add(variant: String, rel: String, x: float) -> int:
	var n: Node3D = GLB.instance(rel, true)
	E.prime_model(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null: continue
		for si in m.mesh.get_surface_count():
			var src := m.get_active_material(si)
			if src is BaseMaterial3D and variant != "same":
				var mat := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				if variant == "fade":
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					mat.albedo_color.a = 0.5
				m.set_surface_override_material(si, mat)
	root.add_child(n)
	n.position = Vector3(x, 0, 0)
	var before := _pc()
	var t := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	await _frames(2)
	return _pc() - before


func _run() -> void:
	cam = Camera3D.new()
	cam.position = Vector3(0, 4, 8)
	root.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	await _frames(5)
	for rel in ["res://assets/units/enemy_normal.glb", "res://assets/units/enemy_shielded.glb"]:
		for variant in ["same", "same", "dup", "dup", "fade", "fade", "fade"]:
			var c := await _add(variant, rel, randf_range(-2, 2))
			print("%s %-5s compiles %d" % [rel.get_file(), variant, c])
	quit(0)
