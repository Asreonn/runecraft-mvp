extends SceneTree
## Run against the baseline or the current project with --path and the same seed/candidate inputs.
## The first user argument is a project-local directory for the byte-comparable dumps.

const SAVE_FIXTURES := ["corrupt", "robust_save", "roundtrip", "world_save", "wrong_version"]
var out_dir: String
var game_script: GDScript
var scene: PackedScene
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _game(blob = null) -> Node:
	game_script.menu_new_run = true
	game_script.pending_load = blob
	var g = scene.instantiate()
	root.add_child(g)
	current_scene = g
	g.set_process(false)
	g.set_physics_process(false)
	return g


func _snapshot(g) -> Dictionary:
	var d: Dictionary = g.serialize()
	return {"towers": d.towers, "wallet": [d.mana, d.stones, d.castle_hp], "wave": [d.wave, d.countdown],
		"world": d.world, "path": g.map.path, "campaign": d.run, "inventory": d.inventory,
		"craft": d.craft, "armory": d.armory, "camps": d.camps,
		"camp_reserves": g.camps.camps.map(func(c): return [c.id, c.status, c.troops]),
		"artifacts": d.artifacts, "merchants": d.merchants, "economy": d.economy}


func _capture(name: String, raw: String, d) -> void:
	var save_system := load("res://scripts/save_system.gd")
	var candidate_path := out_dir.path_join(name + ".input.json")
	var f := FileAccess.open(candidate_path, FileAccess.WRITE)
	f.store_string(raw)
	f.close()
	var g := _game(save_system.ints(d) if d is Dictionary and int(d.version) <= save_system.VERSION else null)
	var result := {"version": int(d.version) if d is Dictionary else -1, "error": g.saves.check(d)}
	if result.error == "":
		result["fresh_continue"] = _snapshot(g)
		# Prove the same-map path replaces a populated run.
		g.mana += 90.0
		g.stones += 100
		var free: Array = g.wb.buildable.keys()
		if not free.is_empty():
			g.place_tower(free[0], 8)
	result["accepted"] = g.load_game(candidate_path)
	var should_accept := name not in ["corrupt", "wrong_version"]
	if result.accepted != should_accept or (result.error == "") != should_accept:
		failures += 1
	if result.accepted:
		result["same_map"] = _snapshot(g)
	f = FileAccess.open(out_dir.path_join(name + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	print("SAVE_FIXTURE ", name, " v", result.version, " accepted=", result.accepted, " ", result.error)
	g.free()


func _versioned(g, version: int) -> Dictionary:
	var d: Dictionary = g.serialize()
	d.version = version
	if version < 13:
		d.craft.erase("root_replacement")
	if version < 12:
		for tower in d.towers:
			tower.erase("body")
			tower.erase("grade")
		d.armory.fill(null)
	if version < 10:
		d.erase("artifacts")
		d.run.carry.artifacts = []
	else:
		d.artifacts.ids = ["C03"]
		d.run.carry.artifacts = ["C03"]
		d.artifacts.map.first_placed = true
		d.artifacts.map.bonus_tid = 0
	if version == 13:
		d.craft.base = {"rune": "fire", "grade": 2, "grafts": {}}
		d.craft.root_replacement = {"rune": "fire", "grade": 1, "grafts": {}}
	if version < 9:
		d.erase("structure_run")
	if version < 8:
		d.erase("run")
	if version < 7:
		d.erase("armory")
	if version == 6:
		# Paid, unopened legacy pack with one reserved cell and two choices.
		d.merchants.pending = {"pack": {"kind": "tower_sharpshooter", "size": "small", "quality": "common"},
			"kept": 1, "options": [{"tower": "hunter", "grade": 1}, {"tower": "hunter", "grade": 2}]}
	if version < 6:
		d.erase("merchants")
	if version < 5:
		for tower in d.towers:
			for child in tower.rune.grafts.fire_hit:
				child.erase("pick")
	if version < 4:
		for tower in d.towers:
			for key in ["class", "rarity", "rolls", "passives", "serial", "name_index"]:
				tower.erase(key)
	if version < 3:
		d.erase("world")
	return d


func _run() -> void:
	out_dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	game_script = load("res://scripts/game.gd")
	scene = load("res://main.tscn")
	game_script.new_runs_layout_v2 = false
	game_script.new_runs_layout_v3 = false
	game_script.new_runs_layout_v4 = false
	game_script.new_runs_structure_spread = false
	game_script.new_runs_compact_world = false
	game_script.new_runs_supporters = false
	game_script.new_runs_crit = false
	game_script.new_runs_merchants_v2 = false
	game_script.new_runs_meta_rewards = false
	game_script.new_runs_all_unlocked = true
	for name in SAVE_FIXTURES:
		var path := "res://tests/fixtures/%s.json" % name
		var raw := FileAccess.get_file_as_string(path)
		var parser := JSON.new()
		_capture(name, raw, parser.data if parser.parse(raw) == OK else null)
	var examples := []
	for kind in ["classic", "large"]:
		var g := _game({"seed": 83244, "world": {"kind": kind, "size": 64}, "version": 13})
		g.mana = 432.125
		g.stones = 56
		g.wave = 2
		g.countdown = 7.75
		var c: Vector2i = g.wb.buildable.keys()[0]
		var tower = g.place_tower(c, 8)
		tower.configure_body("hunter", 2)
		tower.set_rune({"rune": "fire", "grade": 2, "grafts": {"fire_hit": [
			{"rune": "water", "grade": 1, "grafts": {}, "pick": "water_hit"}]}})
		g.inventory[0] = {"rune": "ice", "grade": 2, "grafts": {}}
		for version in (range(1, 3) if kind == "classic" else range(3, 14)):
			examples.append(_versioned(g, version))
		g.free()
	for d: Dictionary in examples:
		var raw := JSON.stringify(d)
		_capture("version_%02d" % d.version, raw, JSON.parse_string(raw))
	quit(0 if failures == 0 else 1)
