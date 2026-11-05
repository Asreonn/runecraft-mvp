extends "res://tools/army_combo_probe.gd"
## Diagnostic common-class trials, actual damage/TTK and runtime campaign HP.
## Fixed classic geometry isolates stats; map_index changes campaign scaling only.

func _run() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("RUNE_BALANCE_MANIFEST")))
	out = OS.get_environment("RUNE_BALANCE_OUT")
	duration = float(manifest.seconds)
	seed(3)
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.hud.set_process(false)
	game.vfx.set_process(false)
	initial_buildable = game.wb.buildable.duplicate(true)
	for child in game.get_children():
		if child != game.vfx: persistent[child.get_instance_id()] = true
	var result: Dictionary = {"metadata": manifest.metadata.duplicate(true), "rows": []}
	result.metadata.merge({"complete": false, "dt_s": DT, "seed": 3, "seconds_limit": duration,
		"effective_spec_sha256": JSON.stringify(game.spec).sha256_text(),
		"effective_towers_sha256": JSON.stringify(Towers.data()).sha256_text(),
		"probe_sha256": FileAccess.get_sha256("res://tools/balance_metrics.gd"),
		"geometry": "classic fixed seed 3; map 2/3 campaign HP scaling, not generated map layouts",
		"tower_policy": "forced class/common seeded stats; diagnostic, not random shop availability",
		"ttk_policy": "elapsed spawn-to-death of first target; null on leak/time cap; never HP/DPS formula",
		"cost_policy": "fresh shop actual G1 purchases and combine fees; first tower stone price",
		"override": OS.get_environment("RUNECRAFT_BALANCE_OVERRIDE"), "headless": true,
		"limits": ["No attacking/healing enemies: defence and heal suppression value unmeasured", "Finite moving targets: DPS includes travel and downtime", "Crowd is three-wide ranks every 0.6s, max 120 spawns/96 alive"]})
	for case in manifest.cases:
		var row: Dictionary = await _measure(case)
		if row.is_empty():
			quit(3)
			return
		result.rows.append(row)
		_write(result)
		print("BALANCE_METRIC " + str(result.rows.size()) + "/" + str(manifest.cases.size()))
	result.metadata.complete = result.rows.size() == manifest.cases.size()
	result.metadata["measured_rows"] = result.rows.size()
	_write(result)
	game.combat.minis.combat = null
	root.remove_child(game)
	game.free()
	quit()

func _purchase(rid: String, grade: int) -> int:
	if grade == 1:
		var empty: int = game.inventory.find(null)
		if empty < 0 or not game.buy_rune(rid): return -1
		return empty
	var a: int = _purchase(rid, grade - 1)
	var b: int = _purchase(rid, grade - 1)
	if a < 0 or b < 0 or not game.combine(a, b): return -1
	return a

func _measure(case: Dictionary) -> Dictionary:
	game.combat.minis.combat = null
	_reset()
	seed(3)
	game.inventory.fill(null)
	game.campaign.run.map_index = int(case.map_index)
	game.wave = int(case.wave)
	game.sandbox_hp = -1.0
	game.combat.intent_measure = true
	var before: float = game.mana
	var idx: int = _purchase(str(case.rune), int(case.grade))
	if idx < 0:
		push_error("Metric purchase failed")
		quit(3)
		return {}
	var mana_paid: float = before - game.mana
	var stone_paid: int = game.tower_cost()
	var recipe: String = str(case.rune) + str(int(case.grade))
	var placed: Array = _place_towers([{"recipe": recipe, "class": case.tower_class, "rarity": "common", "at": 4.0}])
	if placed.size() != 1:
		push_error("Metric placement failed")
		quit(4)
		return {}
	for tower in placed: tower.set_process(false)
	var next_spawn: float = 0.0
	var spawned: int = 0
	var first_id: int = -1
	var target_hp: float = 0.0
	var ttk: Variant = null
	var censor_reason: String = "time_limit"
	var enemy_seconds: float = 0.0
	var frozen_seconds: float = 0.0
	var control_seconds: float = 0.0
	var slowed_seconds: float = 0.0
	var control_time_seconds: float = 0.0
	var frames: int = 0
	while game.now < duration - DT * 0.1:
		if next_spawn <= game.now and spawned < 120 and game.enemies.size() < 96 and (case.formation == "crowd" or spawned == 0):
			var slots: Array = game.lanes.admit_rank(str(case.kind), 3 if case.formation == "crowd" else 1, 2.0)
			if not slots.is_empty():
				for lane_id in slots:
					game._spawn(str(case.kind), 2.0, int(lane_id))
					var enemy: Node = game.enemies.back()
					if first_id < 0:
						first_id = enemy.eid
						target_hp = enemy.hp
					enemy.lateral_offset = float(lane_id) * game.lanes.rank_offset(str(case.kind))
					enemy.set_meta("army_rank", game.lanes.rank_serial)
					enemy.set_meta("army_rank_size", slots.size())
					enemy.sync_position()
					spawned += 1
				game.lanes.rank_serial += 1
				next_spawn += 0.6
		game._process(DT)
		game.vfx._process(DT)
		for enemy in game.enemies:
			if not enemy.alive or enemy.leaked: continue
			enemy_seconds += DT
			if game.now < enemy.frozen_until: frozen_seconds += DT
			control_seconds += (1.0 - enemy.speed_factor(game.now)) * DT
			if enemy.has("slow"): slowed_seconds += DT
			if enemy.speed_factor(game.now) < 1.0: control_time_seconds += DT
		if ttk == null:
			for death in game.combat.intent_deaths:
				if int(death.eid) == first_id:
					ttk = float(death.time)
					censor_reason = ""
		if case.formation == "single" and spawned > 0 and game.enemies.is_empty():
			if ttk == null: censor_reason = "leaked"
			break
		frames += 1
		if frames % 40 == 0: await process_frame
	var seconds: float = game.now
	var damage: float = game.combat.damage_real
	var row: Dictionary = case.duplicate(true)
	row.merge({"recipe": recipe, "target_hp": target_hp, "elapsed_s": seconds, "damage_real": damage,
		"dps_measured": damage / maxf(seconds, DT), "ttk_measured_s": ttk, "ttk_censored": ttk == null,
		"ttk_censor_reason": censor_reason, "ttk_observation_limit_s": seconds,
		"spawned": spawned, "killed": game.combat.stats.get("kill", 0), "leaked": game.combat.stats.get("leak", 0),
		"survivors": game.enemies.size(), "enemy_seconds": enemy_seconds, "frozen_enemy_seconds": frozen_seconds,
		"frozen_share": frozen_seconds / maxf(enemy_seconds, DT), "control_share": control_seconds / maxf(enemy_seconds, DT),
		"slowed_enemy_seconds": slowed_seconds, "slowed_share": slowed_seconds / maxf(enemy_seconds, DT),
		"control_time_share": control_time_seconds / maxf(enemy_seconds, DT),
		"mana_paid": mana_paid, "stones_paid": stone_paid,
		"damage_per_mana": damage / maxf(mana_paid, 1.0), "damage_per_stone": damage / maxf(stone_paid, 1),
		"dps_per_mana": damage / maxf(seconds * mana_paid, DT), "dps_per_stone": damage / maxf(seconds * stone_paid, DT),
		"dps_per_100_mana": damage * 100.0 / maxf(seconds * mana_paid, DT),
		"stats": game.combat.stats.duplicate(true), "tower_cell": [placed[0].cell.x, placed[0].cell.y]})
	return row
