extends SceneTree
## GPU cost per graphics setting (Claude 2026-11-26, user: "ekran kartım fanları bağırıyor oyun açıldığında").
## Boots the game as the player sees it, then for each configuration measures the main viewport's GPU time
## (RenderingServer measurement, vsync off, no fps cap) as the median of 90 frames, plus draw calls / primitives.
##   gamescope --backend headless -w 2560 -h 1440 -- godot --path . --resolution 2560x1440 --script res://tools/gpu_cost_probe.gd -- --out FILE.json [--play] [--shots DIR]
## --play starts a run's first wave first (boot screen otherwise).
const Graphics := preload("res://scripts/graphics.gd")

var game


func _initialize() -> void:
	_run.call_deferred()


func _gpu(vp: RID, frames := 90) -> Dictionary:
	for _f in 25:
		await process_frame
	var g: Array = []
	var c: Array = []
	for _f in frames:
		await process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
	g.sort()
	c.sort()
	return {"gpu_ms": snappedf(g[g.size() / 2], 0.01), "gpu_p90": snappedf(g[int(g.size() * 0.9)], 0.01),
		"rcpu_ms": snappedf(c[c.size() / 2], 0.01),
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}


func _shot(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := "tests/artifacts/gpu_cost.json"
	if "--out" in a:
		out = a[a.find("--out") + 1]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for _f in 90:
		await process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	if "--play" in a:
		game.start_wave()
		for _f in 240:
			await process_frame
		game.paused = true                 # frozen wave: every configuration renders the same scene
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var env: Environment = game.world_env
	var sun: DirectionalLight3D = game.sun
	var v := root.get_viewport()
	var res := {"size": [v.get_visible_rect().size.x, v.get_visible_rect().size.y]}
	for p in Graphics.PRESETS:
		Graphics.apply(p, env, sun, v)
		res[p] = await _gpu(vp)
	Graphics.apply("high", env, sun, v)
	if "--shots" in a:
		await _shot(a[a.find("--shots") + 1] + "/high.png")
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, true, 0.5, 2, 50.0, 300.0)
	res["high_ssao_half_hq"] = await _gpu(vp)
	if "--shots" in a:
		await _shot(a[a.find("--shots") + 1] + "/high_ssao_half_hq.png")
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
	res["high_ssao_half_med"] = await _gpu(vp)
	if "--shots" in a:
		await _shot(a[a.find("--shots") + 1] + "/high_ssao_half_med.png")
	Graphics.apply("high", env, sun, v)
	for sz in [4096, 2048]:
		RenderingServer.directional_shadow_atlas_set_size(sz, true)
		res["high_shadow%d" % sz] = await _gpu(vp)
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	v.msaa_3d = Viewport.MSAA_DISABLED
	res["high_no_msaa"] = await _gpu(vp)
	Graphics.apply("high", env, sun, v)
	env.ssil_enabled = false
	res["high_no_ssil"] = await _gpu(vp)
	env.ssao_enabled = false
	res["high_no_ssao_ssil"] = await _gpu(vp)
	Graphics.apply("high", env, sun, v)
	env.glow_enabled = false
	res["high_no_glow"] = await _gpu(vp)
	env.glow_enabled = true
	sun.shadow_enabled = false
	res["high_no_sun_shadow"] = await _gpu(vp)
	sun.shadow_enabled = true
	if game.post_mat != null:
		var pr = null
		for n in game.find_children("*", "CanvasItem", true, false):
			if n is CanvasItem and n.material == game.post_mat:
				pr = n
		if pr != null:
			pr.visible = false
			res["high_no_post"] = await _gpu(vp)
			pr.visible = true
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	v.scaling_3d_scale = 0.75
	res["high_fsr075"] = await _gpu(vp)
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 1.0
	Graphics.apply("medium", env, sun, v)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	res["medium_shadow4096"] = await _gpu(vp)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "  "))
	print("GPU_COST " + JSON.stringify(res))
	quit()
