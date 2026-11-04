extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	if FileAccess.file_exists("res://tests/fixtures/army_balance_before.json"):
		push_error("Existing historical fixture is immutable; capture a new version explicitly.")
		quit(2); return
	var g = load("res://scripts/game.gd").new()
	root.add_child(g); g.paused = true
	var co: Dictionary = g.spec.coefficients
	var data := {"depth_damage": co.depth_damage, "width_decay": co.width_decay, "carriers": {}, "schedules": {},
		"hp_base": g.spec.waves.get("hp_base", 14.0), "hp_growth": g.spec.waves.get("hp_growth", 1.22),
		"spec_sha256": FileAccess.get_sha256("res://data/rune_mechanics_v1.json"),
		"game_sha256": FileAccess.get_sha256("res://scripts/game.gd"),
		"lanes_sha256": FileAccess.get_sha256("res://scripts/enemy_lanes.gd")}
	for c in g.spec.carriers: data.carriers[c] = g.spec.carriers[c].coef
	for n in range(1, 36): data.schedules[str(n)] = g.wave_schedule(n)
	var f := FileAccess.open("res://tests/fixtures/army_balance_before.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data)); f.close()
	root.remove_child(g); g.free(); quit()
