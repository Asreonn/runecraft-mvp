extends SceneTree
## CPU-only HUD notification microbenchmark. Identical input on baseline and candidate.
var game: Node
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.paused = true
	game.mana = 100000.0
	var donors := []
	for i in 20:
		donors.append({"rune": "ice", "grade": 3, "grafts": {"ice_hit": [{"rune": "water", "grade": 2, "grafts": {}}]}})
	game.craft = {"base": {"rune": "fire", "grade": 5, "grafts": {"fire_hit": donors}}, "pending": {}, "output": null}
	game.hud.refresh()
	await process_frame
	var samples := []
	for rep in 5:
		var t := Time.get_ticks_usec()
		for i in 2000:
			game.changed.emit()
			game.hud._process(0.0)
		samples.append(Time.get_ticks_usec() - t)
	samples.sort()
	var result := {"notifications": 2000, "samples_us": samples, "median_us": samples[2], "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT))}
	print("HUD_CPU " + JSON.stringify(result))
	var a := OS.get_cmdline_user_args()
	if a.has("--out"):
		var f := FileAccess.open(a[a.find("--out") + 1], FileAccess.WRITE)
		f.store_string(JSON.stringify(result, " "))
	root.remove_child(game)
	game.free()
	await process_frame
	quit()
