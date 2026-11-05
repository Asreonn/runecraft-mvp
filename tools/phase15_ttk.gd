extends "res://tools/balance_metrics.gd"
## Phase 1.5: resolve the FIRST actor until actual kill/leak; retain failed kills.
## Same 0.05 step and sample axes as Phase 1 for comparable TTK observations.
## A hard guard is explicit residual censoring, never an invented kill time.

func _write(value: Dictionary) -> void:
	value.metadata["probe_sha256"] = FileAccess.get_sha256("res://tools/phase15_ttk.gd")
	value.metadata["ttk_policy"] = "first target actual death/leak; failed kills retained; time guard explicitly unresolved; 20s status captured from same trajectory"
	value.metadata["observation_policy"] = "stops at first actor terminal; crowd DPS horizon differs from Phase1 and must not be compared as a balance delta"
	super._write(value)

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
	var first_enemy: Node = null
	var terminal_reason := "time_guard"
	var terminal_s: Variant = null
	while game.now < duration - DT * 0.1:
		if next_spawn <= game.now and spawned < 120 and game.enemies.size() < 96 and (case.formation == "crowd" or spawned == 0):
			var slots: Array = game.lanes.admit_rank(str(case.kind), 3 if case.formation == "crowd" else 1, 2.0)
			if not slots.is_empty():
				for lane_id in slots:
					game._spawn(str(case.kind), 2.0, int(lane_id))
					var enemy: Node = game.enemies.back()
					if first_id < 0:
						first_id = enemy.eid
						first_enemy = enemy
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
		if ttk != null:
			terminal_reason = "killed"
			terminal_s = ttk
			break
		if spawned > 0 and (not is_instance_valid(first_enemy) or first_enemy.leaked or not first_enemy.alive):
			terminal_reason = "leaked"
			terminal_s = game.now
			censor_reason = "leaked"
			break
		frames += 1
		if frames % 40 == 0: await process_frame
	var seconds: float = game.now
	var damage: float = game.combat.damage_real
	var at20 := "time_censored"
	if terminal_s != null and float(terminal_s) <= 20.0 + DT * 0.1: at20 = terminal_reason
	var row: Dictionary = case.duplicate(true)
	row.merge({"recipe": recipe, "target_hp": target_hp,
		"terminal_reason":terminal_reason, "terminal_s":terminal_s, "failed_kill":ttk == null,
		"unresolved_time_censored":terminal_reason == "time_guard", "status_at_20s":at20,
		"ttk_null_at_20s":ttk == null or float(ttk) > 20.0 + DT * 0.1, "elapsed_s": seconds, "damage_real": damage,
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
