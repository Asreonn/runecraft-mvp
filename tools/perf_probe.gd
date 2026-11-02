extends SceneTree
## Old (classic 22×14) vs new (large 64×64 + fog) world: CPU frame time, GPU-side counters, memory, nodes.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/perf_probe.gd -- --world classic|large --out FILE.json
## The game's own --demo set-up (towers + runes) runs a real wave while samples are taken in two camera views:
## close (start view) and fully zoomed out. Frame time = real process delta; the renderer is GL Compatibility.

var out := ""
var world := "large"
var game: Node
var shot := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
		if a[i] == "--world" and i + 1 < a.size():
			world = a[i + 1]
		if a[i] == "--shot" and i + 1 < a.size():
			shot = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_usec()
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var build_ms := (Time.get_ticks_usec() - t0) / 1000.0
	for c in root.get_children():
		if c.get_script() != null and c.get_script().resource_path == "res://scripts/game.gd":
			game = c
	if OS.get_cmdline_user_args().has("--explore-all") and game.world_rt != null:
		var cells: Array[Vector2i] = []
		var r: Rect2i = game.world_rt.vis.rect
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if game.world_rt.vis.explore(Vector2i(x, y)):
					cells.append(Vector2i(x, y))
		game.world_rt._on_revealed(cells)
		for _i in 12:
			game.world_rt.process(0.1, 0.0)
			await process_frame
		world += "+explored"
	game.start_wave()
	await _wait(2.0)
	var close := await _sample(6.0)
	await _shot("close")
	game.cam_rig.focus(game.wb.castle_pos, game.cam_rig.max_size)
	game.cam_rig.snap_now()
	await _wait(0.5)
	var far := await _sample(6.0)
	await _shot("far")
	var res := {"world": world, "adapter": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(), "map": [game.map.size.x, game.map.size.y], "build_ms": snappedf(build_ms, 0.1),
		"close": close, "zoomed_out": far,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"static_mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"fog_instances": game.world_rt.fog.instance_count if game.world_rt != null else 0,
		"terrain_multimeshes": game.wb.terrain.draw_calls if game.wb.terrain != null else 0,
		"enemies": game.enemies.size()}
	print("PERF " + JSON.stringify(res))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(res, " "))
		f.close()
	quit(0)


## --shot DIR: one capture per view, for before / after comparisons of the same scene.
func _shot(view: String) -> void:
	if shot == "":
		return
	DirAccess.make_dir_recursive_absolute(shot)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [shot, world, view])


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _sample(seconds: float) -> Dictionary:
	var frames: Array[float] = []
	var draws := 0.0
	var objs := 0.0
	var prims := 0.0
	var proc := 0.0
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var n := maxf(1.0, frames.size())
	var sorted := frames.duplicate()
	sorted.sort()
	var avg := 0.0
	for f in frames:
		avg += f
	avg /= n
	return {"frames": frames.size(), "frame_ms_avg": snappedf(avg, 0.01), "frame_ms_p95": snappedf(sorted[int(n * 0.95) - 1], 0.01),
		"fps": snappedf(1000.0 / avg, 0.1), "cpu_process_ms": snappedf(proc / n, 0.01),
		"draw_calls": roundi(draws / n), "objects": roundi(objs / n), "primitives": roundi(prims / n)}
