extends SceneTree
## FPS research: the same scene measured with one render feature changed at a time, vsync off, so every row shows
## what that feature costs. Large world, everything explored, demo towers, wave running, zoomed out (worst case).
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/perf_ablation.gd -- [--out FILE.json] [--shot DIR]

var game: Node
var sun: DirectionalLight3D
var env: Environment
var out := ""
var shot := ""
var only: PackedStringArray = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
		if a[i] == "--shot" and i + 1 < a.size():
			shot = a[i + 1]
		if a[i] == "--only" and i + 1 < a.size():
			only = a[i + 1].split(",")
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	for c in game.get_children():
		if c is DirectionalLight3D:
			sun = c
		if c is WorldEnvironment:
			env = c.environment
	var vis = game.world_rt.vis
	var cells: Array[Vector2i] = []
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x):
			if vis.explore(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	game.world_rt._on_revealed(cells)
	for _i in 12:
		game.world_rt.process(0.1, 0.0)
		await process_frame
	game.start_wave()
	for _i in 120:                 # let the wave walk in, then freeze the simulation: a static scene to compare
		await process_frame
	game.toggle_pause()
	var rows := []
	for view in (["start"] if OS.get_cmdline_user_args().has("--start-only") else ["start", "far"]):
		if view == "far":
			game.cam_rig.focus(game.wb.castle_pos, game.cam_rig.max_size)
		else:
			game.cam_rig.focus(game.wb.castle_pos, 24.0)
		game.cam_rig.snap_now()
		await _frames(30)
		print("VIEW %s cam.size=%.1f shadow=%s mode=%d dist=%.0f" % [view, game.cam.size, sun.shadow_enabled, sun.directional_shadow_mode, sun.directional_shadow_max_distance])
		if shot != "":
			DirAccess.make_dir_recursive_absolute(shot)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_baseline.png" % [shot, view])
		for v in _variants():
			if v[0] == "baseline" or (not only.is_empty() and not v[0] in only):
				continue
			# A/B interleaved on a frozen scene: baseline, variant, baseline, variant ... median of each
			var base_ms: Array = []
			var var_ms: Array = []
			var r := {}
			for rep in 5:
				var b := await _measure(1.0)
				base_ms.append(b.ms)
				v[1].call(true)
				await _frames(8)
				r = await _measure(1.0)
				var_ms.append(r.ms)
				if rep == 0 and shot != "":
					DirAccess.make_dir_recursive_absolute(shot)
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/%s_%s.png" % [shot, view, v[0]])
				v[1].call(false)
				await _frames(8)
			base_ms.sort()
			var_ms.sort()
			r["view"] = view
			r["variant"] = v[0]
			r["base_ms"] = base_ms[2]
			r["ms"] = var_ms[2]
			r["delta_ms"] = snappedf(var_ms[2] - base_ms[2], 0.01)
			rows.append(r)
			print("ABL %-5s %-24s base %6.2f ms  variant %6.2f ms  delta %+6.2f ms   draws %5d prims %8d" % [view, v[0], base_ms[2], var_ms[2], r.delta_ms, r.draws, r.prims])
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, " "))
	quit(0)


func _variants() -> Array:
	var vp := root
	return [
		["baseline", func(_on): pass],
		["no_shadows", func(on): sun.shadow_enabled = not on],
		["shadow_orthogonal", func(on): sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if on else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS],
		["shadow_2_splits", func(on): sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS],
		["shadow_dist_45", func(on): sun.directional_shadow_max_distance = 45.0 if on else 90.0],
		["shadow_atlas_2048", func(on): RenderingServer.directional_shadow_atlas_set_size(2048 if on else 4096, true)],
		["msaa_off", func(on): vp.msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_2X],
		["glow_off", func(on): env.glow_enabled = not on],
		["post_off", func(on): _post(not on)],
		["fog_hidden", func(on): game.world_rt.fog.visible = not on],
		["props_hidden", func(on): _props(not on)],
		["scale_0.75", func(on): vp.scaling_3d_scale = 0.75 if on else 1.0],
	]


func _post(v: bool) -> void:
	for c in game.get_children():
		if c is CanvasLayer and c.layer == 0:
			c.visible = v


func _props(v: bool) -> void:
	for mmi in game.wb.terrain.find_children("*", "MultiMeshInstance3D", true, false):
		if not mmi.has_meta("tile"):
			mmi.visible = v


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _measure(sec: float) -> Dictionary:
	var n := 0
	var draws := 0.0
	var prims := 0.0
	var t0 := Time.get_ticks_usec()
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		n += 1
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxf(1.0, n)
	return {"ms": snappedf(ms, 0.01), "fps": snappedf(1000.0 / ms, 0.1), "draws": roundi(draws / n), "prims": roundi(prims / n)}
