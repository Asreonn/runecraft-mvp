extends SceneTree
## Kill budget per wave (ST3 level curve, 23 Kas 2026): the real enemy count of every wave of maps 1-3 on a new run
## (layout v2), from game.wave_plan_count (camp templates / enemy system v2). Kills of a run = Σ counts of the waves the
## player reaches (enemies of a lost wave partly die; tools/meta/level_sim.py models that).
##   godot --headless --path . --script res://tools/meta/wave_kill_probe.gd -- --out tests/artifacts/meta/wave_kills.json

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "tests/artifacts/meta/wave_kills.json"
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
	var G = load("res://scripts/game.gd")
	G.new_runs_layout_v2 = true
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	for f in 5: await process_frame
	var game = scene if "wave_plan_count" in scene else scene.find_child("Game", true, false)
	var maps := {}
	for m in [1, 2, 3]:
		game.campaign.run.map_index = m
		var counts: Array = []
		for n in range(1, game.camps.last_wave() + 1):
			counts.append(game.wave_plan_count(n))
		maps[str(m)] = counts
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"maps": maps, "waves_per_map": game.camps.last_wave()}, " "))
	f.close()
	print(JSON.stringify(maps))
	quit(0)
