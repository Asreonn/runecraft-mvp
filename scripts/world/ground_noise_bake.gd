extends Node
## Ground noise bake (user 3 Dec: "apply 1" — static work done once). The lawn's per-cell grain, sparkle, bands, region
## tone and hue drift depend only on world position, yet shaders/ground_tiles.gdshader evaluated ~33 hash/noise calls per
## pixel every frame (measured upper bound 0.16–0.34 ms, docs/research/static_world_perf_2026-12-03.md). This renders
## them ONCE per map into an image (one texel per 2-voxel cell, shaders/ground_noise_bake.gdshader), reads it back so it
## has the same orientation on every renderer, and hands it to the ground shader (`ground_noise`, `noise_origin_cell`).
## Headless (dummy renderer) gets no image and the shader keeps computing — identical behaviour, just slower.

const CELL := 0.08
var game
var ready_texture: ImageTexture


func setup(g) -> void:
	game = g
	name = "GroundNoiseBake"


func bake() -> void:
	if DisplayServer.get_name() == "headless" or game == null or game.wb == null:
		return
	var b: Rect2 = game.wb.bounds
	var origin := Vector2(floorf(b.position.x / CELL) - 2.0, floorf(b.position.y / CELL) - 2.0)
	var size := Vector2i(ceili(b.size.x / CELL) + 4, ceili(b.size.y / CELL) + 4)
	if size.x > 8192 or size.y > 8192:
		return
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect := ColorRect.new()
	rect.size = Vector2(size)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground_noise_bake.gdshader")
	mat.set_shader_parameter("origin_cell", origin)
	rect.material = mat
	vp.add_child(rect)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image() if is_instance_valid(vp) else null
	if is_instance_valid(vp):
		vp.queue_free()
	if img == null or img.is_empty():
		return
	ready_texture = ImageTexture.create_from_image(img)
	var gm: ShaderMaterial = preload("res://scripts/world/terrain_view.gd").GROUND_MAT
	if gm == null:
		return
	gm.set_shader_parameter("ground_noise", ready_texture)
	gm.set_shader_parameter("noise_origin_cell", origin)
	gm.set_shader_parameter("noise_size", Vector2(size))
	gm.set_shader_parameter("noise_baked", true)
