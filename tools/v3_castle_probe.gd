extends SceneTree
## GPU frame-time + primitive/draw-call benchmark and screenshot probe for a Run v3 strip map with castle5 (2026-12-08).
## Usage:
##   gamescope --backend headless -w 1920 -h 1080 -- godot --audio-driver Dummy --path . --resolution 1920x1080 \
##     --script res://tools/v3_castle_probe.gd -- --seed 7 --out tests/artifacts/v3_castle/perf_before.json [--shots DIR] [--frames 180]

var seed_value := 7
var out_json := ""
var shots_dir := ""
var sample_frames := 180
var place_towers := 10


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size():
			break
		match a[i]:
			"--seed": seed_value = int(a[i + 1])
			"--out": out_json = a[i + 1]
			"--shots": shots_dir = a[i + 1]
			"--frames": sample_frames = int(a[i + 1])
			"--towers": place_towers = int(a[i + 1])
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await process_frame

	g.campaign.run.seed = seed_value
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run.modifiers.erase("roads_v1")
	g.campaign.run.modifiers.erase("layout_v5")
	g.campaign.run.map_index = 1
	g.campaign.run.modifiers["v3_map"] = {"kind": "normal", "index": 1}
	g.seed_value = g.campaign.map_seed()
	g.rebuild_map()
	g.paused = true
	if g.intros != null:
		g.intros.normal_enabled = false
		g.intros.cancel_all()
	if g.telemetry != null:
		g.telemetry.set_process(false)
	for _i in 30:
		await process_frame

	# Place representative tower bodies (attackers + supporters, G1-G5) near the road for realistic GPU load.
	g.mana = 100000.0
	g.stones = 999
	var body_ids := ["standard", "sentinel", "prism", "mortar", "current", "spire", "conduit", "bell", "beacon", "anvil"]
	var road_cells := {}
	for c: Vector2i in g.map.path:
		road_cells[c] = true
	var cands: Array = g.wb.buildable.keys().filter(func(c: Vector2i):
		if g.cell_level(c) < 0: return false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if road_cells.has(c + d): return true
		return false)
	cands.sort_custom(func(a: Vector2i, b: Vector2i): return a.x < b.x if a.x != b.x else a.y < b.y)
	var built := 0
	var Bodies := preload("res://scripts/bodies.gd")
	for i in mini(place_towers, cands.size()):
		var c: Vector2i = cands[(i * cands.size()) / maxi(1, place_towers)]
		var bid: String = body_ids[i % body_ids.size()]
		var grade := 1 + (i % 5)
		if g.try_build(c):
			var tw = g.towers.back()
			if Bodies.has(bid):
				tw.configure_body(bid, grade)
			built += 1
	for _i in 20:
		await process_frame

	# Verify merchant stall clickable at screen projection of stall center.
	var stall_cell := Vector2i(-1, -1)
	var stall_hit := ""
	var stall_node: Node3D = g.merchants.stalls.get("castle")
	if stall_node != null and is_instance_valid(stall_node):
		stall_cell = stall_node.get_meta("cell", Vector2i(-1, -1))
		g.cam_rig.focus(g.wb.castle_pos, 24.0)
		g.cam_rig.snap_now()
		for _i in 10:
			await process_frame
		var sp: Vector2 = g.cam.unproject_position(stall_node.global_position + Vector3(0, 1.0, 0))
		stall_hit = g.merchants.at_screen(sp)

	# Count prop instances across the v3 map (tiles, props, apron_props).
	var prop_counts := {}
	for p in g.map.get("props", []) + g.map.get("apron_props", []):
		var id := str(p.get("id", ""))
		prop_counts[id] = int(prop_counts.get(id, 0)) + 1

	# Shots (optional): 4 castle yaws at game camera + full v3 map overview.
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
		g.hud.visible = false
		for n in g.hud.get_children():
			if n is CanvasItem:
				n.visible = false
		# 4 diagonal yaws around castle5 + merchant stall
		for k in 4:
			if k > 0:
				g.cam_rig.rotate_step(1)
			g.cam_rig.focus(g.wb.castle_pos, 22.0)
			g.cam_rig.snap_now()
			for _i in 15:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/castle5_yaw_%d.png" % [shots_dir, k])
		# Whole v3 strip map overview (reveal entire canvas so layout & castle scale read cleanly)
		var size: Vector2i = g.map.size
		var centre := Vector2(size) * 0.5
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(centre, size.length()))
		for _i in 20:
			await process_frame
		var sr: Rect2i = g.map.v3.strip_rect
		var sc := Vector3((sr.position.x + sr.size.x * 0.5) * 2.0, 0.0, -(sr.position.y + sr.size.y * 0.5) * 2.0)
		g.cam_rig.focus(sc, 68.0)
		g.cam_rig.snap_now()
		for _i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/v3_map_overview.png" % [shots_dir, ])
		# Restore castle zoom for perf bench
		g.hud.visible = true

	# Perf measurement at two camera views: castle+towers close (zoom 28) and whole-strip wide (zoom 64).
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var sr: Rect2i = g.map.v3.strip_rect
	var strip_center := Vector3((sr.position.x + sr.size.x * 0.5) * 2.0, 0.0, -(sr.position.y + sr.size.y * 0.5) * 2.0)

	var castle_perf := await _measure_view(vp, g, g.wb.castle_pos, 26.0, sample_frames)
	var strip_perf := await _measure_view(vp, g, strip_center, 64.0, sample_frames)

	var result := {
		"seed": seed_value,
		"renderer": RenderingServer.get_video_adapter_name(),
		"viewport": [root.size.x, root.size.y],
		"castle_cell": [g.map.castle.x, g.map.castle.y],
		"castle_pos": [snappedf(g.wb.castle_pos.x, 0.01), snappedf(g.wb.castle_pos.y, 0.01), snappedf(g.wb.castle_pos.z, 0.01)],
		"castle_modules": g.wb.castle_modules.size(),
		"stall_cell": [stall_cell.x, stall_cell.y],
		"stall_clickable": stall_hit == "castle",
		"towers_built": built,
		"prop_counts": prop_counts,
		"castle_view": castle_perf,
		"strip_view": strip_perf,
	}
	print("V3_CASTLE_PROBE " + JSON.stringify(result))
	if out_json != "":
		DirAccess.make_dir_recursive_absolute(out_json.get_base_dir())
		var f := FileAccess.open(out_json, FileAccess.WRITE)
		f.store_string(JSON.stringify(result, "  ") + "\n")
		f.close()
	quit(0)


func _measure_view(vp: RID, g, target: Vector3, zoom: float, frames: int) -> Dictionary:
	g.cam_rig.focus(target, zoom)
	g.cam_rig.snap_now()
	for _i in 30:
		await process_frame
	var f_ms: Array[float] = []
	var rcpu: Array[float] = []
	var rgpu: Array[float] = []
	var last := Time.get_ticks_usec()
	for _i in frames:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		f_ms.append((now - last) / 1000.0)
		last = now
		rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		rgpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	return {
		"frames": frames,
		"zoom": zoom,
		"frame_ms": _stats(f_ms),
		"render_cpu_ms": _stats(rcpu),
		"render_gpu_ms": _stats(rgpu),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"vram_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.2),
	}


func _stats(a: Array[float]) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var sum := 0.0
	for x in s: sum += x
	var n := s.size()
	return {
		"avg": snappedf(sum / maxf(1.0, float(n)), 0.02),
		"p50": snappedf(s[n / 2], 0.02),
		"p95": snappedf(s[mini(n - 1, int(n * 0.95))], 0.02),
		"max": snappedf(s.back(), 0.02),
	}
