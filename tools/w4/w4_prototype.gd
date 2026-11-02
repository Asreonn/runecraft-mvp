extends SceneTree
## TODO W4 prototype runner. Same large world, fully explored, simulation paused, vsync off. Mode "base" uses the
## game's terrain_view.gd; mode "culled" swaps in tools/w4/terrain_view_culled.gd (game code untouched). Per view
## (near, far, and over a bridge / river / plateau / stairs if the map has one): frame / GPU / render-CPU times,
## draw calls, primitives and a screenshot; plus the time of a full rebuild of every chunk.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/w4/w4_prototype.gd -- --mode base|culled --out FILE.json --shot DIR

var game
var mode := "base"
var out := ""
var shot := ""
var partial := false          # keep the start exploration: the fog border must look the same


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size():
			continue
		match a[i]:
			"--mode": mode = a[i + 1]
			"--out": out = a[i + 1]
			"--shot": shot = a[i + 1]
	partial = "--partial" in a
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	game.paused = true
	var vis = game.world_rt.vis
	var cells: Array[Vector2i] = []
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x):
			if not partial and vis.explore(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	game.world_rt._on_revealed(cells)
	for _i in 12:
		game.world_rt.process(0.1, 0.0)
		await process_frame
	var terrain = game.wb.terrain
	if mode == "culled":
		var t2 = load("res://tools/w4/terrain_view_culled.gd").new()
		t2.name = "TerrainCulled"
		terrain.get_parent().add_child(t2)
		terrain.get_parent().remove_child(terrain)
		terrain.queue_free()
		t2.setup(game.map, vis)
		game.wb.terrain = t2
		terrain = t2
	await process_frame
	# full rebuild cost of every chunk (CPU), three times
	var rb := []
	for r in 3:
		if mode == "culled":
			terrain.interior_tiles = 0
			terrain.edge_tiles = 0
			terrain.culled_tris = 0
		var t0 := Time.get_ticks_usec()
		for k in vis.chunks():
			terrain._rebuild(k)
		rb.append((Time.get_ticks_usec() - t0) / 1000.0)
	var res := {"mode": mode, "renderer": RenderingServer.get_video_adapter_name(), "full_rebuild_ms": rb,
		"terrain_draw_calls": terrain.draw_calls, "terrain_instances": terrain.instances}
	if mode == "culled":
		res["interior_tiles"] = terrain.interior_tiles
		res["edge_tiles"] = terrain.edge_tiles
		res["culled_tris"] = terrain.culled_tris
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var views := {"near": [game.wb.castle_pos, 9.0], "far": [game.wb.castle_pos, 40.0]}
	if partial:
		views = {"fog_border": [game.wb.castle_pos, 16.0], "fog_border_far": [game.wb.castle_pos, 30.0]}
	for want in ["bridge", "river", "plateau", "stairs"]:
		for t in (game.map.tiles if not partial else []):
			if str(t.id).begins_with(want):
				views[want] = [game.wb.cell_to_world(t.cell), 8.0]
				break
	for name in views:
		game.cam_rig.focus(views[name][0], views[name][1])
		game.cam_rig.snap_now()
		for _i in 20:
			await process_frame
		res[name] = await _sample(vp, 4.0)
		if shot != "":
			DirAccess.make_dir_recursive_absolute(shot)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [shot, mode, name])
	print("W4 " + JSON.stringify(res))
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	quit(0)


func _sample(vp: RID, sec: float) -> Dictionary:
	var fr: Array = []
	var gpu: Array = []
	var cpu: Array = []
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		fr.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
	return {"frames": fr.size(), "frame_p50": _p(fr, 0.5), "frame_p95": _p(fr, 0.95), "gpu_p50": _p(gpu, 0.5), "gpu_p95": _p(gpu, 0.95),
		"render_cpu_p50": _p(cpu, 0.5), "draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}


func _p(a: Array, q: float) -> float:
	var s := a.duplicate()
	s.sort()
	return snappedf(s[mini(s.size() - 1, int(s.size() * q))], 0.01) if not s.is_empty() else 0.0
