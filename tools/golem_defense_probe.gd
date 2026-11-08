extends SceneTree
## Deterministic real-runtime sandbox A/B. BEFORE disables only contact DPS, reproducing immortal summons.
## Bare and defense-grafted golems face the same stream; no path, HP or damage overrides.
const Recipes := preload("res://scripts/rune_lib.gd")
var rows: Array = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for grade in [1, 3, 5]:
		for kind in ["normal", "brute"]:
			for grafted in ([false] if grade == 1 else [true]):
				for before in [true, false]:
					await _case(grade, kind, grafted, before)
	var f := FileAccess.open("res://tests/artifacts/golem-defense-balance.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"dt": 0.05, "duration": 75.0, "rows": rows}, "  "))
	var ok := true
	for i in range(0, rows.size(), 2):
		var old: Dictionary = rows[i]
		var new: Dictionary = rows[i + 1]
		var retained: float = float(new.damage) / maxf(0.001, float(old.damage))
		var native_retained: float = float(new.physical_damage) / maxf(0.001, float(old.physical_damage))
		var lifetime: float = float(new.mean_life) / float(new.authored_life)
		print("D6_BALANCE G%d %s graft=%s life=%.3f damage=%.3f triggers=%d" % [new.grade, new.kind, new.grafted, lifetime, retained, new.defense_triggers])
		ok = ok and retained >= 0.75 and native_retained >= 0.75 and lifetime >= 0.70 and int(new.ended) > 0
	print("D6_BALANCE_ACCEPT ", ok)
	quit(0 if ok else 1)

func _case(grade: int, kind: String, grafted: bool, before: bool) -> void:
	seed(3)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game.sandbox = true
	game.paused = false
	game.wave_state = "sandbox"
	game.wave = {1: 1, 3: 11, 5: 21}[grade]
	game.now = 0.0
	game.mana = 1e9
	game.stones = 100000
	game.set_speed(1.0)
	if before:
		for type in game.spec.enemies: game.spec.enemies[type].contact_dps = 0.0
	var at := 8.0
	var path_pos: Vector3 = game.path_point(at)
	var cells: Array = game.wb.buildable.keys()
	cells.sort_custom(func(a, b): return game.cell_world(a).distance_squared_to(path_pos) < game.cell_world(b).distance_squared_to(path_pos))
	game.try_build(cells[0])
	var tower = game.towers.back()
	var recipe := "golem%d" % grade
	if grafted: recipe += "{stone_skin:[poison4{poison_tick:[ice2]}]}"
	tower.set_rune(game.rl.parse(recipe))
	var next_spawn := 0.0
	var count := 0
	var dt := 0.05
	for frame in 1500:
		if game.now + 1e-9 >= next_spawn:
			# Continuous crowded ranks use D1 admission rather than artificial overlapping bodies.
			for _lane in 3:
				if game.try_spawn(kind, 4.0): count += 1
			next_spawn += 0.75
		game._process(dt)
		if frame % 200 == 0:
			print("D6_PROGRESS G%d %s before=%s t=%.1f" % [grade, kind, before, game.now])
			await process_frame
	var stats: Dictionary = game.combat.stats
	var ended: float = float(stats.get("golem.ended", 0))
	var row := {"grade": grade, "wave": game.wave, "map": 1, "kind": kind, "grafted": grafted, "before": before,
		"spawned_enemies": count, "damage": game.combat.damage_total, "real_damage": game.combat.damage_real, "physical_damage": stats.get("dmg.physical", 0),
		"summons": stats.get("golem.spawn", 0), "ended": ended, "deaths": stats.get("golem.death", 0),
		"mean_life": float(stats.get("golem.lifetime", 0)) / maxf(1.0, ended), "authored_life": tower.summon.params.life,
		"incoming": stats.get("golem.incoming", 0), "defense_triggers": stats.get("golem.defense_trigger", 0)}
	rows.append(row)
	print("D6_CASE ", JSON.stringify(row))
	root.remove_child(game)
	game.free()
	await process_frame
