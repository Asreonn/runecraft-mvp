extends "res://tests/run_all.gd"
## Serial, real rendered W25 replay. Samples wall frame interval and CPU separately; never a dummy FPS claim.
const World := preload("res://tests/fixtures/visual_world.gd")
var out := "res://tests/artifacts/visual_v1/render-perf.json"
var verify_only := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	verify_only = args.has("--verify-only")
	if verify_only: out = "res://tests/artifacts/visual_v1/perf-replay-verification.json"
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size(): out = args[at + 1]
	_benchmark.call_deferred()

func _stats(samples: Array) -> Dictionary:
	var sorted := samples.duplicate()
	sorted.sort()
	return {"p50": sorted[sorted.size() / 2], "p95": sorted[int(sorted.size() * 0.95)], "p99": sorted[int(sorted.size() * 0.99)], "max": sorted.back()}

func _benchmark() -> void:
	if DisplayServer.get_name() == "headless" and not verify_only:
		print("HOST_GATE: a real renderer is required for frame-time measurements")
		quit(77)
		return
	if not verify_only: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if verify_only: root.size = Vector2i(1920, 1080)
	Engine.max_fps = 0
	var rows := []
	# Compile the historical implementation before either scene can tick.
	var baseline := World.vfx_source(self, true)
	if baseline == null:
		quit(1)
		return
	for before: bool in [true, false]:
		seed(3)
		var g = await fresh_game(true)
		World.freeze_tree(g)
		check(g.now == 0.0 and g.aura_timer == 0.0, "replay starts before any simulation tick")
		g.sandbox = true
		g.wave = 24
		g.start_wave()
		var center: Vector3 = g.cell_world(g.camps.camps[g.camps.active].cell)
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 18.0))
		for i in 8:
			var cells: Array = g.wb.buildable.keys()
			cells.sort_custom(func(a, b): return g.cell_world(a).distance_squared_to(center) < g.cell_world(b).distance_squared_to(center))
			if not check(not cells.is_empty() and g.try_build(cells[0]), "render performance tower fixture"): break
			g.towers.back().set_rune(node(["fire", "ice", "electric", "poison"][i % 4], 3))
		g.cam_rig.focus(center, 24.0)
		g.cam_rig.snap_now()
		World.swap_vfx(g, self, before, baseline if before else World.VFX)
		World.freeze_tree(g)
		g.cam_rig.impulse.enabled = not before
		g.paused = false
		var frame_ms := []
		var cpu_ms := []
		var peak := 0
		var visible_peak := 0
		var trace := HashingContext.new()
		trace.start(HashingContext.HASH_SHA256)
		var last: int = Time.get_ticks_usec()
		for frame in 900:
			var begin := Time.get_ticks_usec()
			g._process(1.0 / 60.0)
			g.vfx._process(1.0 / 60.0)
			if not g.enemies.is_empty():
				g.cam_rig.focus(g.enemies[g.enemies.size() / 2].global_position, 24.0)
			g.cam_rig._process(1.0 / 60.0)
			World.set_look(g, before)
			g.hud._process(1.0 / 60.0)
			World.freeze_tree(g)
			var cpu := (Time.get_ticks_usec() - begin) / 1000.0
			var state := []
			for e in g.enemies: state.append([e.eid, e.s, e.hp, e.alive, e.st])
			trace.update(JSON.stringify([state, g.combat.stats, g.combat.damage_real]).to_utf8_buffer())
			peak = maxi(peak, g.enemies.size())
			var visible_count := 0
			for e in g.enemies:
				if e.visible and root.get_visible_rect().has_point(g.cam.unproject_position(e.global_position)): visible_count += 1
			visible_peak = maxi(visible_peak, visible_count)
			if verify_only:
				await process_frame
			else:
				await RenderingServer.frame_post_draw
			var now_us := Time.get_ticks_usec()
			if frame >= 120 and not verify_only:
				frame_ms.append((now_us - last) / 1000.0)
				cpu_ms.append(cpu)
			last = now_us
		var total_ms := 0.0
		for ms: float in frame_ms: total_ms += ms
		var row := {"variant": "before" if before else "after", "seed": 3, "wave": 25, "simulation_steps": 900, "alive_peak": peak, "visible_peak": visible_peak, "trace_sha256": trace.finish().hex_encode()}
		if not verify_only:
			row.merge({"samples": frame_ms.size(), "warmup_frames": 120, "frame_ms": _stats(frame_ms), "cpu_ms": _stats(cpu_ms), "fps": frame_ms.size() * 1000.0 / total_ms})
		rows.append(row)
	check(rows[0].trace_sha256 == rows[1].trace_sha256, "before/after rendered replay outcomes identical")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"mode": "simulation_verification" if verify_only else "rendered_timing", "renderer": RenderingServer.get_video_adapter_name(), "viewport": str(root.size), "rows": rows, "checks": checks, "passed": passed}, "\t"))
	f.close()
	print("RENDER_PERF ", JSON.stringify(rows))
	quit(0 if checks == passed else 1)
