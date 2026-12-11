extends SceneTree
## Loads a save file into a real game scene the way the main menu's Continue does (pending_load) and prints what
## came back: wave, castle HP, wallet, towers with their recipes, and the run id. Read-only on the given file.
## godot --headless --path . --script res://tools/save_load_probe.gd -- --save /abs/path/map1_wave018.json
var save_path := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--save" and i + 1 < args.size(): save_path = args[i + 1]
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n: await process_frame


func _run() -> void:
	var SaveSystem = load("res://scripts/save_system.gd")
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not d is Dictionary:
		print("PROBE unreadable json: ", save_path)
		quit(2)
		return
	var game_script = load("res://scripts/game.gd")
	game_script.pending_load = SaveSystem.ints(d)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await _frames(30)
	var ok: bool = g.wave == int(d.get("wave", -1)) and g.seed_value == int(d.get("seed", -1))
	print("PROBE loaded=%s wave=%d seed=%d state=%s castle=%s mana=%d stones=%d towers=%d run=%s" % [ok, g.wave,
		g.seed_value, g.wave_state, str(g.castle_hp), int(g.mana), int(g.stones), g.towers.size(),
		str(g.campaign.run.get("run_id", ""))])
	for t in g.towers:
		var recipe: String = g.rl.canonical(t.rune) if t.rune != null and g.rl.has_method("canonical") else str(t.rune)
		print("PROBE tower tid=%d cell=%s body=%s g%d rune=%s" % [t.tid, str(t.cell), str(t.body_id), int(t.body_grade), recipe])
	quit(0 if ok else 1)
