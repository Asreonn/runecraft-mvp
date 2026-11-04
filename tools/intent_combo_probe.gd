extends "res://tools/army_combo_probe.gd"
## Exact player-intent recipes; real actors, ranked admission and paired hosts.
const INTENT := "res://docs/sandbox/intent_combos/intent_combos.json"

func _run() -> void:
	duration = float(OS.get_environment("RUNE_INTENT_SECONDS")) if OS.get_environment("RUNE_INTENT_SECONDS") != "" else 60.0
	spec_path = OS.get_environment("RUNE_AP_SPEC") if OS.get_environment("RUNE_AP_SPEC") != "" else "res://data/rune_mechanics_v1.json"
	out = OS.get_environment("RUNE_COMBO_OUT")
	if out == "": out = "res://tests/artifacts/army_balance/intent-picked.json"
	seed(3)
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.hud.set_process(false)
	game.vfx.set_process(false)
	game.rl = load("res://scripts/rune_lib.gd").new(spec_path)
	game.spec = game.rl.spec
	var graft_mode := OS.get_environment("RUNE_GRAFT_MODE")  # this override was recorded in metadata but never applied (bug)
	if graft_mode != "":
		if graft_mode not in ["picked", "picked_plus_hit", "all_open"]: quit(2); return
		game.spec["graft_pick_mode"] = graft_mode
	initial_buildable = game.wb.buildable.duplicate(true)
	for child in game.get_children():
		if child != game.vfx: persistent[child.get_instance_id()] = true
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INTENT))
	var result := {"metadata": {"spec": spec_path, "spec_sha256": FileAccess.get_sha256(spec_path), "dt": DT, "duration": duration, "seed": 3, "wave": 20, "ranks": 3, "brute_every_rank": 6, "rank_interval_s": 0.6, "headless": true, "graft_mode": OS.get_environment("RUNE_GRAFT_MODE"), "complete": false}, "rows": [], "bosses": {}, "calibration": {}}
	game.sandbox_hp = -1.0
	var hp: float = game.wave_hp(20)
	result.metadata["normal_hp"] = hp
	for build in ([] if OS.get_environment("RUNE_INTENT_FAMILY_ALL") == "1" else source.builds):
		var hosts: Array = []
		var cost := 0.0
		for recipe in build.towers:
			hosts.append(str(recipe).split("{")[0])
			var compiled: Dictionary = game.rl.compile_recipe(recipe)
			if compiled.has("error"):
				push_error("INTENT invalid exact recipe: " + recipe + " " + JSON.stringify(compiled.error))
				quit(3)
				return
			cost += float(game.rl.cost(recipe).total_mana)
		var alone: Dictionary = await _intent_trial(hosts, hp)
		var combo: Dictionary = await _intent_trial(build.towers, hp)
		var row := {"id": build.id, "recipes": build.towers, "hosts": hosts, "cost_mana": cost, "power_per_1000_mana": float(combo.damage_real) * 1000.0 / cost, "alone": alone, "combo": combo, "damage_gain": float(combo.damage_real) / maxf(float(alone.damage_real), 0.001) - 1.0, "requested_checks": build.checks}
		result.rows.append(row)
		print("INTENT_ROW " + str(build.id) + " " + JSON.stringify({"kills": combo.killed, "damage": combo.damage_real, "gain": row.damage_gain, "dot": combo.dot_share, "field": combo.field_share}))
		if str(build.id).begins_with("B_") or str(build.id).begins_with("C_"):
			result.bosses[build.id] = await _intent_trial(build.towers, hp, true)
		_write(result)
	if OS.get_environment("RUNE_INTENT_FAMILY_ALL") == "1":
		for grade in range(1, 6):
			game.sandbox_hp = -1.0
			var family_hp: float = game.wave_hp(grade * 5)
			for rid in game.spec.runes:
				var recipe := str(rid) + str(grade)
				result.calibration[recipe] = {"hp_wave": grade * 5, "normal_hp": family_hp, "crowd": await _intent_trial([recipe], family_hp, false, grade * 5), "boss": await _intent_trial([recipe], family_hp, true, grade * 5), "compiled": game.rl.compile_recipe(recipe)}
				print("INTENT_FAMILY " + recipe)
				_write(result)
	else:
		for recipe in ["stone5", "ice5", "electric5", "light5"]:
			result.calibration[recipe] = await _intent_trial([recipe], hp)
	result.metadata.complete = true
	result.metadata["spec_sha256_after"] = FileAccess.get_sha256(spec_path)
	_write(result)
	print("INTENT_PROBE_OK " + out)
	root.remove_child(game)
	game.free()
	await process_frame
	quit()

func _intent_trial(recipes: Array, hp: float, boss := false, hp_wave := 20) -> Dictionary:
	_reset()
	seed(3)
	game.wave = hp_wave
	game.sandbox_hp = hp / game.pace("enemy_hp")
	game.combat.intent_measure = true
	var cfg := []
	for i in recipes.size(): cfg.append({"recipe": recipes[i], "at": 6.0 + 2.0 * i, "class": "sharpshooter", "rarity": "common"})
	var placed: Array = _place_towers(cfg)
	if placed.size() != recipes.size():
		push_error("Intent tower placement failed")
		quit(4)
		return {}
	for tower in placed: tower.set_process(false)
	var next_spawn := 0.0
	var ranks := 0
	var spawned := 0
	var alive_seconds := 0.0
	var engaged_seconds := 0.0
	var controlled_seconds := 0.0
	var frozen_seconds := 0.0
	var shred_seconds := 0.0
	var boss_start := -1.0
	var boss_ttk := -1.0
	var frames := 0
	while game.now < duration - DT * 0.1:
		if next_spawn <= game.now + 1e-9 and game.enemies.size() < 120 and (not boss or spawned == 0):
			var kind := "boss" if boss else ("brute" if ranks % 6 == 5 else "normal")
			var slots: Array = game.lanes.admit_rank(kind, 1 if boss else 3, 2.0)
			if not slots.is_empty():
				for lane_id in slots:
					game._spawn(kind, 2.0, int(lane_id))
					var enemy = game.enemies.back()
					if boss: boss_start = game.now
					enemy.lateral_offset = float(lane_id) * game.lanes.rank_offset(kind)
					enemy.set_meta("army_rank", game.lanes.rank_serial)
					enemy.set_meta("army_rank_size", slots.size())
					enemy.sync_position()
					spawned += 1
				game.lanes.rank_serial += 1
				ranks += 1
				next_spawn += 0.6
		game._process(DT)
		game.vfx._process(DT)
		for enemy in game.enemies:
			if not enemy.alive or enemy.leaked: continue
			alive_seconds += DT
			if enemy.has("shred"): shred_seconds += DT
			if game.now < enemy.frozen_until:
				frozen_seconds += DT
				if enemy.frozen_by != null: game.combat.count("intent.control.uid." + str(enemy.frozen_by.uid), DT)
			for slow in enemy.get_all("slow"):
				game.combat.count("intent.control.uid." + str(slow.op.uid), DT)
			if game.now < enemy.frozen_until or enemy.has("slow"): controlled_seconds += DT
			for tower in placed:
				if Vector2(enemy.cell() - tower.cell).length() <= tower.range_tiles() + 0.01:
					engaged_seconds += DT
					break
		if boss and not game.combat.intent_deaths.is_empty():
			boss_ttk = float(game.combat.intent_deaths[0].time) - boss_start
			break
		frames += 1
		if frames % 40 == 0: await process_frame
	var stats: Dictionary = game.combat.stats.duplicate()
	var deaths: Array = game.combat.intent_deaths.duplicate(true)
	var ticks: Array = deaths.map(func(d): return d.ticks)
	ticks.sort()
	var median := 0.0
	if not ticks.is_empty(): median = float(ticks[ticks.size() / 2]) if ticks.size() % 2 else (float(ticks[ticks.size()/2-1]) + float(ticks[ticks.size()/2])) / 2.0
	var second_s := _path_s(placed[1]) if placed.size() > 1 else -1.0
	var dot := float(stats.get("intent.real.origin.dot", 0))
	var field := float(stats.get("intent.real.origin.field", 0))
	return {"damage_real": game.combat.damage_real, "damage_nominal": game.combat.damage_total, "killed": deaths.size(), "leaked": stats.get("leak", 0), "spawned": spawned, "duration_s": game.now, "enemy_seconds": alive_seconds, "engaged_enemy_seconds": engaged_seconds, "slow_or_frozen_share": controlled_seconds / maxf(alive_seconds, DT), "frozen_share": frozen_seconds / maxf(alive_seconds, DT), "shred_uptime": shred_seconds / maxf(alive_seconds, DT), "ticks_before_death_median": median, "kill_burn_2_ticks_share": _death_share(deaths, "burn_ticks", 2.0), "kill_frozen_once_share": _death_share(deaths, "freezes", 1.0), "kill_poison_cap_share": _death_share(deaths, "poison_cap", 1.0), "kill_bled_tile_share": _death_share(deaths, "bled_tiles", 1.0), "dot_share": dot / maxf(game.combat.damage_real, 0.001), "field_share": field / maxf(game.combat.damage_real, 0.001), "dot_plus_field_share": (dot + field) / maxf(game.combat.damage_real, 0.001), "kills_before_second_tower_share": float(deaths.filter(func(d): return second_s >= 0.0 and float(d.s) < second_s).size()) / maxf(deaths.size(), 1), "second_tower_s": second_s, "boss_ttk": boss_ttk, "boss_ttk_censored": boss and boss_ttk < 0.0, "tower_cells": placed.map(func(t): return [t.cell.x, t.cell.y]), "stats": stats, "deaths": deaths}

func _death_share(deaths: Array, key: String, threshold: float) -> float:
	return float(deaths.filter(func(d): return float(d[key]) >= threshold).size()) / maxf(deaths.size(), 1)
