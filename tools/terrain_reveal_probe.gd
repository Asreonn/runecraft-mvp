## Reproducible extension of tests/artifacts/probe/reveal_cost.gd.
## Run headless under the shared lock, -- --seed 3 [--legacy-terrain].
extends SceneTree
const Terrain := preload("res://scripts/world/terrain_view.gd")
const PerfS := preload("res://scripts/perf_sections.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	Terrain.test_legacy_rebuild = "--legacy-terrain" in OS.get_cmdline_user_args()
	seed(3)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in 20: await process_frame
	PerfS.enabled = true
	var terrain: Node3D = g.wb.terrain
	terrain.test_measure_rebuilds = true
	var terrain_frames := PackedInt64Array()
	print("REVEAL_MODE legacy=", Terrain.test_legacy_rebuild, " seed=", g.seed_value)
	var cache_bytes: int = 0
	for chunk: RefCounted in terrain._draw_cache.chunks.values():
		for group: RefCounted in chunk.groups.values():
			cache_bytes += group.data.size() * 4 + (group.cells.size() + group.ends.size()) * 4
		cache_bytes += chunk.shadows.data.size() * 4 + (chunk.shadows.cells.size() + chunk.shadows.ends.size()) * 4
		cache_bytes += chunk.vis_indices.size() * 4 + chunk.masks.size() + chunk.sides.size() * 4 + chunk.cells.size() * 8
	print("REVEAL_CACHE packed_bytes=", cache_bytes)
	var c := Vector2(g.map.castle)
	for k in 8:
		var center := c + Vector2(6 + k * 3, 2)
		PerfS.take()
		var t0 := Time.get_ticks_usec()
		var cells = g.world_rt.vis.reveal_disk(center, 3.0)
		var t1 := Time.get_ticks_usec()
		g.world_rt._on_revealed(cells)
		var t2 := Time.get_ticks_usec()
		var worst := 0.0
		var secs := {}
		for f in 12:
			var f0 := Time.get_ticks_usec()
			await process_frame
			var fd := (Time.get_ticks_usec() - f0) / 1000.0
			var sx := PerfS.take()
			terrain_frames.append(int(sx.get("w.terrain", 0)))
			if fd > worst: worst = fd; secs = sx
		var t3 := t2 + int(worst * 1000.0)
		print("REVEAL cells=", cells.size(), " disk ", (t1-t0)/1000.0, " on_revealed ", (t2-t1)/1000.0, " next_frame ", (t3-t2)/1000.0, " ", secs)
	var rebuilds: PackedInt64Array = terrain.test_rebuild_us.duplicate()
	rebuilds.sort()
	terrain_frames.sort()
	if rebuilds.is_empty():
		push_error("no chunk rebuilds measured")
		quit(1)
		return
	print("REVEAL_SUMMARY chunks=%d rebuild_p50_us=%d rebuild_p95_us=%d rebuild_max_us=%d terrain_frame_p95_us=%d terrain_frame_max_us=%d" % [
		rebuilds.size(), rebuilds[rebuilds.size() / 2], rebuilds[int((rebuilds.size() - 1) * 0.95)], rebuilds[-1],
		terrain_frames[int((terrain_frames.size() - 1) * 0.95)], terrain_frames[-1]])
	# Dense chunks, including first activation from fog, measured separately from the
	# scheduled reveal frames above. Same world, all cells explored, three sweeps.
	var vis: RefCounted = g.world_rt.vis
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x): vis.explore(Vector2i(x, y))
	terrain.test_rebuild_us.clear()
	for sweep in 3:
		for k: Vector2i in vis.chunks(): terrain._rebuild(k)
	var dense: PackedInt64Array = terrain.test_rebuild_us.duplicate()
	dense.sort()
	print("DENSE_SUMMARY chunks=%d rebuild_p50_us=%d rebuild_p95_us=%d rebuild_max_us=%d" % [dense.size(), dense[dense.size() / 2], dense[int((dense.size() - 1) * 0.95)], dense[-1]])
	g.free()
	preload("res://scripts/glb.gd").clear_cache()
	quit(0)
