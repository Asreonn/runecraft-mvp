extends SceneTree
## GPU captures of the in-world front markers (scripts/world/front_markers.gd) and the boss loot burst
## (scripts/vfx/loot_burst.gd), 3 Dec 2026. Starts a normal new game (road map), stays in prep, frames the next wave's
## marker at zoom 24 and 14, then plays a loot burst on the road and captures it at 0.15 / 0.45 / 0.9 s.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/front_marker_shot.gd -- --out DIR

var out := "res://tests/artifacts/front_marker_shot"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("SHOT ", name)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await _frames(20)
	game.hud._update_live(0.0)
	await _frames(5)
	var markers: Node = game.get_node_or_null("FrontMarkers")
	print("MARKERS ", markers != null, " ", markers._marks.size() if markers != null else -1, " roads_v1=", game.camps.roads_v1)
	if markers == null or markers._marks.is_empty():
		await _shot("no_marker")
		quit(1)
		return
	var at: Vector3 = (markers._marks[0].root as Node3D).global_position
	print("RANK ", markers._marks[0].rank)
	for z in [24.0, 14.0]:
		game.cam_rig.focus(at, z)
		game.cam_rig.snap_now()
		await _frames(30)
		await _shot("front_marker_z%d" % int(z))
	# boss loot burst on the road next to the marker
	game.cam_rig.focus(at, 14.0)
	game.cam_rig.snap_now()
	await _frames(10)
	preload("res://scripts/vfx/loot_burst.gd").play(game, at + Vector3(1.0, 0, 1.0))
	var t0 := Time.get_ticks_msec()
	for when in [150, 450, 900]:
		while Time.get_ticks_msec() - t0 < when:
			await process_frame
		await _shot("loot_burst_%03d" % when)
	# every rank side by side (R0 raid … R4 two champions) on the castle approach
	for m in markers._marks:
		(m.root as Node3D).queue_free()
	markers._marks.clear()
	var c0: Vector2i = game.wb.world_to_cell(game.wb.castle_pos)
	for r in 5:
		markers._marks.append(markers._build(0, c0 + Vector2i(-4 + 2 * r, 8), r))
	markers.set_process(true)
	game.cam_rig.focus(game.cell_world(c0 + Vector2i(0, 8)), 14.0)
	game.cam_rig.snap_now()
	await _frames(30)
	await _shot("ranks_z14")
	# moving things in baked shadow mode (planar shadows) vs the real-time shadow map, same frame
	for m in markers._marks:
		(m.root as Node3D).queue_free()
	markers._marks.clear()
	game.start_wave()
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 7000 and game.enemies.is_empty():
		await process_frame
	await _frames(240)
	if not game.enemies.is_empty():
		var e: Node3D = game.enemies[0]
		game.paused = true
		game.cam_rig.focus(e.global_position, 10.0)
		game.cam_rig.snap_now()
		await _frames(20)
		await _shot("enemy_baked")
		game.sun.shadow_enabled = true
		preload("res://scripts/planar_shadow_node.gd").material().set_shader_parameter("strength", 0.0)
		game.baked_shadows.set_enabled(false)
		await _frames(20)
		await _shot("enemy_realtime")
		preload("res://scripts/planar_shadow_node.gd").material().set_shader_parameter("strength", 0.6)
		await _frames(10)
		await _shot("enemy_both")
	quit(0)
