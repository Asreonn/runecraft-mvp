extends "res://tools/stress_probe.gd"
## Where does a late-game frame go? Same scene as stress_probe.gd (large world explored, 14 G5 towers with nested
## grafts, wave 14). Per frame: wall frame time, main-loop process time, render CPU and GPU time of the main
## viewport (RenderingServer measurement), draw calls. Phases: 3× speed (twice), 1× speed, simulation paused (render only).
## `--vsync` keeps vsync on (the player's default) to show its 60 / 30 fps quantisation.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/frame_budget_probe.gd -- --out FILE.json
## Without --vsync the probe turns vsync off so the GPU limit is visible.


func _run() -> void:
	var vsync_on := "--vsync" in OS.get_cmdline_user_args()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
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
	var vp0 := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp0, true)
	game.paused = true
	await _wait(1.0)
	var res0 := await _budget(vp0, 6.0)                 # explored world, no towers, no enemies, paused
	game.paused = false
	game.mana = 1e6
	game.stones = 999
	var free: Array = game.wb.buildable.keys().filter(func(c):
		for p in game.map.path:
			if absi(p.x - c.x) <= 1 and absi(p.y - c.y) <= 1:
				return true
		return false)
	free.sort_custom(func(p, q): return p.y < q.y if p.y != q.y else p.x < q.x)
	for i in RUNES.size():
		var c: Vector2i = free[(i * free.size()) / RUNES.size()]
		if game.try_build(c):
			game.towers[game.towers.size() - 1].set_rune(_recipe(RUNES[i]))
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	game.wave = 13
	game.start_wave()
	game.set_speed(3)
	await _wait(4.0)
	var res := {"vsync": vsync_on, "renderer": RenderingServer.get_video_adapter_name(), "towers": game.towers.size(), "empty_paused": res0}
	res["speed3"] = await _budget(vp, 8.0)
	res["speed3_again"] = await _budget(vp, 8.0)      # spikes that vanish here were first-use costs (shader / buffer)
	game.set_speed(1)
	await _wait(1.0)
	res["speed1"] = await _budget(vp, 6.0)
	game.paused = true                        # simulation frozen: what remains is rendering + idle HUD
	await _wait(1.0)
	res["paused"] = await _budget(vp, 5.0)
	print("FRAME_BUDGET " + JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res, " "))
	quit(0)


func _budget(vp: RID, sec: float) -> Dictionary:
	var frame: Array[float] = []
	var proc: Array[float] = []
	var rcpu: Array[float] = []
	var rgpu: Array[float] = []
	var enemies := 0
	var spikes := []                                  # frames over 33 ms: what changed in that frame
	var nodes_prev := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		last = now
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		rgpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		enemies = maxi(enemies, game.enemies.size())
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if frame[-1] > 33.3 and spikes.size() < 12:
			spikes.append({"i": frame.size() - 1, "ms": snappedf(frame[-1], 0.1), "gpu": snappedf(rgpu[-1], 0.1), "nodes_delta": nodes - nodes_prev,
				"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), "fx": game.vfx.fx.size(), "fields": game.vfx.field_nodes.size(),
				"enemies": game.enemies.size(), "vmem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)})
		nodes_prev = nodes
	return {"frames": frame.size(), "fps": snappedf(1000.0 * frame.size() / maxf(1.0, _sum(frame)), 0.1),
		"frame_ms": _stats(frame), "process_ms": _stats(proc), "render_cpu_ms": _stats(rcpu), "render_gpu_ms": _stats(rgpu),
		"spikes_over_33ms": frame.filter(func(x): return x > 33.3).size(), "spikes_over_50ms": frame.filter(func(x): return x > 50.0).size(),
		"spike_frames": spikes, "enemies_max": enemies, "draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}


func _sum(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s


func _stats(a: Array) -> Dictionary:
	if a.is_empty():
		return {}
	var s := a.duplicate()
	s.sort()
	var n := s.size()
	var avg := _sum(a) / n
	var v := 0.0
	for x in a:
		v += (x - avg) * (x - avg)
	return {"avg": snappedf(avg, 0.01), "p50": snappedf(s[n / 2], 0.01), "p95": snappedf(s[mini(n - 1, int(n * 0.95))], 0.01),
		"p99": snappedf(s[mini(n - 1, int(n * 0.99))], 0.01), "max": snappedf(s[n - 1], 0.01), "sd": snappedf(sqrt(v / n), 0.01)}
