extends SceneTree
## Headless CPU evidence; run under the shared Godot lock. No GPU claims.
var game: Node

func _initialize() -> void:
	_run.call_deferred()

func warm_chunks(terrain: Node, vis: RefCounted) -> Dictionary:
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x): vis.explore(Vector2i(x, y))
	terrain.process_terrain()
	var all := []
	var single := []
	for rep in 7:
		var started := Time.get_ticks_usec()
		for k in vis.chunks():
			var chunk_started := Time.get_ticks_usec()
			terrain._rebuild(k)
			single.append((Time.get_ticks_usec() - chunk_started) / 1000.0)
		all.append((Time.get_ticks_usec() - started) / 1000.0)
	all.sort()
	single.sort()
	return {"all_p50_ms": all[3], "p50_ms": single[single.size() / 2],
		"p95_ms": single[int((single.size() - 1) * 0.95)], "samples": single.size()}

func _run() -> void:
	create_timer(120.0).timeout.connect(func(): quit(1))
	root.size = Vector2i(1920, 1080)
	seed(3)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.paused = true
	game.set_process(false)
	await process_frame
	var terrain: Node = game.wb.terrain
	var report := {"seed": game.seed_value, "boot_prep_ms": terrain.face_prepare_ms,
		"boot_profiles": terrain._faces._profile_count, "boot_tile_meshes": terrain._faces._info.size(), "transitions": []}
	var boot_save: Dictionary = game.serialize()
	for index in 3:
		await game._next_map()
		terrain = game.wb.terrain
		var sample := {"map_index": game.campaign.run.map_index, "seed": game.seed_value,
			"prep_ms": terrain.face_prepare_ms, "max_face_slice_ms": terrain.max_face_slice_ms,
			"max_terrain_slice_ms": game.campaign.max_terrain_slice_ms,
			"profiles": terrain._faces._profile_count, "tile_meshes": terrain._faces._info.size(), "ready": terrain.ready_for_play,
			"phase_max_ms": terrain.setup_slice_max_ms.duplicate(),
			"generation_ms": game.campaign.generation_ms, "rebuild_map_ms": game.campaign.rebuild_ms}
		report.transitions.append(sample)
	# Benchmark only AFTER actual transitions, so fully-explored mesh variants
	# cannot prewarm or hide a first-transition stall.
	if not game.restore(boot_save):
		push_error("boot restore failed")
		quit(1)
		return
	terrain = game.wb.terrain
	report["seed3_chunk_rebuild"] = warm_chunks(terrain, game.world_rt.vis)
	var args := OS.get_cmdline_user_args()
	var compare := args.find("--compare-round1")
	if compare >= 0:
		var original: Node = load(args[compare + 1]).new()
		game.add_child(original)
		original.setup(game.map, game.world_rt.vis)
		original._removed_small = terrain._removed_small.duplicate()
		report["round1_paired"] = []
		for rep in 3:
			var pair := {}
			for label in (["round1", "followup"] if rep % 2 == 0 else ["followup", "round1"]):
				pair[label] = warm_chunks(original if label == "round1" else terrain, game.world_rt.vis)
			report.round1_paired.append(pair)
		original.free()
	var ix := args.find("--out")
	var path: String = args[ix + 1] if ix >= 0 else "tests/artifacts/perf_w/followup/transitions.json"
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string(JSON.stringify(report, "\t"))
	print("TERRAIN_TRANSITIONS " + JSON.stringify(report))
	quit()
