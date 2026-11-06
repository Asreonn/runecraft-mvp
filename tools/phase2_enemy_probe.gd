extends "res://tools/phase2_counter_probe.gd"
## Funded, paired native fights through the complete wave; never a 40-second no-leak claim.
class EnemyGame extends CounterGame:
	var spawn_rows: Array = []
	var haste_seconds := 0.0
	var actor_seconds := 0.0
	var active_peak: Dictionary = {}
	func special_spawn_room(kind: String) -> int:
		return super.special_spawn_room(kind) if bool(case_cfg.get("enforce_caps", true)) else lanes.COUNT
	func wave_schedule(n: int) -> Array:
		if not case_cfg.has("army"): return super.wave_schedule(n)
		var kinds: Array = case_cfg.army.duplicate()
		var gaps: Array = []
		for k in kinds: gaps.append(float(case_cfg.get("cadence", 0.18)))
		return [kinds, gaps]
	func _spawn(kind: String, entry := -1.0, lane_id := 99) -> void:
		super._spawn(kind, entry, lane_id)
		var e = enemies.back()
		spawn_rows.append({"eid":e.eid,"kind":kind,"hp":e.max_hp,"shield":e.max_shield,"armor":e.effective_armor(),"control_resist":e.control_resist,"speed":e.base_speed})
	func _process(dt: float) -> void:
		super._process(dt)
		var counts := {}
		for e in enemies:
			if not e.alive or e.leaked: continue
			counts[e.kind] = int(counts.get(e.kind, 0)) + 1
			actor_seconds += dt
			haste_seconds += e.haste * dt
		for k in counts: active_peak[k] = maxi(int(active_peak.get(k, 0)), int(counts[k]))

func _create_counter_game():
	return EnemyGame.new()

func _fight(c: Dictionary, mult: float) -> Dictionary:
	var row: Dictionary = await super._fight(c, mult)
	row["spawn_stats"] = game.spawn_rows.duplicate(true)
	row["haste_seconds"] = game.haste_seconds
	row["actor_seconds"] = game.actor_seconds
	row["active_peak"] = game.active_peak.duplicate(true)
	row["damage_attempted"] = game.combat.damage_total
	return row
