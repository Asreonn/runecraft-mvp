extends "res://tools/sandbox.gd"
## AP2/AP4 controlled real-runtime measurements. No source overrides except the
## optional frozen spec loaded by army_balance_game.gd via RUNE_AP_SPEC.
## Run headless, under COMMON's shared Godot lock, nice and a hard timeout.
## Stationary TTK isolates damage/intervals; dense status fixtures isolate trigger
## opportunity. Neither is a wave/placement/fog acceptance result.

const HIT_WAVES := [1, 5, 10, 15, 20, 25]
const HIT_RUNES := ["light", "fire", "ice", "electric", "water", "stone", "meteor", "mana"]
const HIT_KINDS := ["normal", "fast", "brute", "boss"]
const STEP := 0.05
const TTK_LIMIT := 120.0
const DENSE_SECONDS := 15.0

var test_tower
var hit_rows: Array = []
var dense_rows: Array = []
var source_hashes: Dictionary = {}
var started_usec := 0
var fixture_s := 6.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	started_usec = Time.get_ticks_usec()
	for path in ["res://data/rune_mechanics_v1.json", "res://scripts/combat.gd", "res://scripts/tower.gd", "res://scripts/game.gd", "res://tools/army_hits_probe.gd"]:
		source_hashes[path] = FileAccess.get_sha256(path)
	var frozen := OS.get_environment("RUNE_AP_SPEC")
	if frozen != "": source_hashes[frozen] = FileAccess.get_sha256(frozen)
	game = load("res://tools/army_balance_game.gd").new()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.sandbox = true
	game.mana = 1e9
	game.stones = 1000000
	game.speed = 1.0
	game.paused = false
	game.wave_state = "sandbox"
	var placed := _place_towers([{"recipe": "light1", "class": "sharpshooter", "rarity": "common", "at": 6.0}])
	if placed.size() != 1:
		quit(2)
		return
	test_tower = placed[0]
	fixture_s = _find_fixture_s()
	for wave_number in HIT_WAVES:
		var grade: int = mini(5, 1 + int((int(wave_number) - 1) / 5))
		for rune_id in HIT_RUNES:
			for enemy_kind in HIT_KINDS:
				_reset("%s%d" % [rune_id, grade], int(wave_number))
				game._spawn(str(enemy_kind), fixture_s, 0)
				var enemy = game.enemies.back()
				enemy.base_speed = 0.0
				var row := _single(enemy, str(rune_id), grade, int(wave_number))
				hit_rows.append(row)
				if row.first_hit_damage <= 0.0:
					print("ARMY_HITS_ERROR no actual delivery " + JSON.stringify(row))
					_save(false)
					quit(3)
					return
				await process_frame
		print("ARMY_HITS_PROGRESS wave=%d cases=%d" % [int(wave_number), hit_rows.size()])
		_save(false)
	for rune_id in ["ice", "electric", "poison", "blood"]:
		var first_grade := 3 if rune_id == "ice" else (2 if rune_id == "electric" else 1)
		for grade in range(first_grade, 6):
			_reset("%s%d" % [rune_id, grade], 1 + (grade - 1) * 5)
			# Deliberately authored static 4 x 3 rank fixture, .22 tiles between
			# rows and the real normal-rank lateral offset. Admission is bypassed:
			# this measures available neighbours, not spawn/formation correctness.
			for i in 12:
				var lane: int = i % 3 - 1
				game._spawn("normal", fixture_s - float(i / 3) * 0.22, lane)
				var enemy = game.enemies.back()
				enemy.base_speed = 0.0
				enemy.hp = 1e7
				enemy.max_hp = 1e7
				enemy.lateral_offset = float(lane) * game.lanes.rank_offset("normal")
				enemy.sync_position()
			dense_rows.append(_dense(str(rune_id), grade))
			await process_frame
	_save(true)
	_reset("light1", 1)
	game.combat.minis.combat = null
	root.remove_child(game)
	game.free()
	print("ARMY_HITS_OK hit_cases=%d dense_cases=%d" % [hit_rows.size(), dense_rows.size()])
	quit()


func _find_fixture_s() -> float:
	# Meteor legitimately lands at a cell centre and then looks within .45
	# tiles. An arbitrary point on the apron bend can be outside that circle;
	# use the nearest straight, centred route point inside the same tower range.
	var best := 6.0
	var best_score := INF
	for i in range(40, 101):
		var at := float(i) * 0.1
		var position: Vector3 = game.path_point(at)
		var cell: Vector2i = game.wb.world_to_cell(position)
		if Vector2(cell - test_tower.cell).length() > test_tower.range_tiles(): continue
		var centre: Vector3 = game.cell_world(cell)
		var delta := Vector2(position.x - centre.x, position.z - centre.z)
		var score: float = delta.length() * 100.0 + absf(at - 6.0)
		if score < best_score:
			best_score = score
			best = at
	return best


func _reset(recipe: String, wave_number: int) -> void:
	# Invalidate and release pending projectiles before their captured actor ids
	# can be reused. Clear the combat/minis reference cycle at every reset.
	test_tower.set_rune(null)
	for enemy in game.enemies:
		enemy.free()
	game.enemies.clear()
	game.combat.minis.combat = null
	game.combat = load("res://scripts/combat.gd").new(game, game.spec)
	game.vfx.free()
	game.vfx = load("res://scripts/vfx.gd").new()
	game.add_child(game.vfx)
	game.vfx.setup(game, game.cam)
	game.vfx.set_process(false)
	game.wave = wave_number
	game.wave_state = "sandbox"
	game.dmg_log.clear()
	test_tower.attacks = 0
	test_tower.set_rune(game.rl.parse(recipe))


func _step() -> void:
	game._process(STEP)
	game.vfx._process(STEP)


func _single(enemy, rune_id: String, grade: int, wave_number: int) -> Dictionary:
	var begin: float = game.now
	var max_hp: float = enemy.max_hp
	var first_damage := 0.0
	var first_time := -1.0
	var first_raw := 0.0
	var removed := 0.0
	var alive_time := 0.0
	var frozen_time := 0.0
	var period: float = float(test_tower.summon.params.period) / (game.pace("attack_speed") * test_tower.attack_speed()) if test_tower.kind == "meteor" else test_tower.period()
	while enemy.alive and game.now - begin < TTK_LIMIT - 0.00001:
		var hp_before: float = enemy.hp
		var raw_before: float = game.combat.damage_total
		alive_time += STEP
		if game.now < enemy.frozen_until: frozen_time += STEP
		_step()
		var damage: float = maxf(0.0, hp_before - maxf(enemy.hp, 0.0))
		removed += damage
		if damage > 0.0 and first_time < 0.0:
			first_damage = damage
			first_time = game.now - begin
			first_raw = game.combat.damage_total - raw_before
	var killed: bool = not enemy.alive
	return {"wave": wave_number, "grade": grade, "recipe": "%s%d" % [rune_id, grade], "rune": rune_id,
		"kind": enemy.kind, "hp": max_hp, "armor": enemy.armor, "attack_period_s": period,
		"first_hit_damage": first_damage, "first_hit_raw_damage": first_raw, "first_hit_hp_fraction": first_damage / max_hp,
		"first_hit_at_s": first_time, "attacks": test_tower.attacks, "damage_removed": removed,
		"killed": killed, "ttk_s": game.now - begin if killed else null,
		"ttk_after_first_hit_s": game.now - begin - first_time if killed else null,
		"observation_s": game.now - begin, "censored": not killed, "remaining_hp": maxf(enemy.hp, 0.0),
		"starting_path_s": fixture_s, "ending_path_s": enemy.s, "forced_displacement_from_start_tiles": enemy.s - fixture_s,
		"freeze_events": game.combat.stats.get("freeze", 0), "frozen_time_share": frozen_time / maxf(alive_time, STEP),
		"normal_hit_share_target": enemy.kind != "normal" or (first_damage / max_hp >= 0.145 and first_damage / max_hp <= 0.355),
		"normal_hit_count_target": enemy.kind != "normal" or (killed and test_tower.attacks >= 3 and test_tower.attacks <= 7)}


func _dense(rune_id: String, grade: int) -> Dictionary:
	var begin: float = game.now
	var frozen_seconds := 0.0
	var alive_seconds := 0.0
	var status_seconds := 0.0
	var cap_seconds := 0.0
	var max_stacks := 0
	var touched := {}
	var capped := {}
	var delivered_attacks := 0
	while game.now - begin < DENSE_SECONDS - 0.00001:
		var before_damage: float = game.combat.damage_real
		_step()
		if game.combat.damage_real > before_damage: delivered_attacks += 1
		for enemy in game.enemies:
			alive_seconds += STEP
			if game.now < enemy.frozen_until: frozen_seconds += STEP
			if enemy.hp < enemy.max_hp: touched[enemy.eid] = true
			for status in ["poison", "bleed"]:
				for instance in enemy.get_all(status):
					status_seconds += STEP
					var stacks: int = int(instance.get("stacks", instance.get("int", 0)))
					var cap: int = int(instance.op.params.get("max_stacks", instance.op.params.get("max_int", 1)))
					max_stacks = maxi(max_stacks, stacks)
					if stacks >= cap:
						cap_seconds += STEP
						capped[enemy.eid] = true
	var seconds: float = game.now - begin
	var attacks: int = test_tower.attacks
	var thresholds: float = float(game.combat.stats.get("threshold.poison", 0.0)) + float(game.combat.stats.get("threshold.bleed", 0.0))
	return {"fixture": "stationary_4x3_ranks_0.22_tiles", "recipe": "%s%d" % [rune_id, grade], "rune": rune_id, "grade": grade,
		"duration_s": seconds, "enemy_count": 12, "hp_each": 1e7, "attacks": attacks,
		"freeze_events": game.combat.stats.get("freeze", 0),
		"freezes_per_minute_per_tower": 60.0 * float(game.combat.stats.get("freeze", 0)) / seconds,
		"frozen_time_share": frozen_seconds / maxf(alive_seconds, STEP),
		"damage_delivery_frames": delivered_attacks,
		"average_chain_targets_per_attack": 1.0 + float(game.combat.stats.get("prop.ChainTransfer.hit", 0)) / maxi(delivered_attacks if rune_id == "electric" else attacks, 1),
		"unique_damaged_targets": touched.size(), "max_observed_stacks": max_stacks,
		"cap_threshold_events": thresholds, "cap_threshold_events_per_minute": 60.0 * thresholds / seconds,
		"unique_enemies_observed_at_cap": capped.size(), "cap_time_share_of_status_time": cap_seconds / maxf(status_seconds, STEP),
		"blood_cap_note": "Rupture consumes intensity immediately; threshold counters also record caps that sampling cannot see.",
		"stats": game.combat.stats.duplicate(true)}


func _save(complete: bool) -> void:
	var target := OS.get_environment("RUNE_HITS_OUT")
	if target == "": target = "res://tests/artifacts/army_balance/hits.json"
	var data := {"complete": complete, "metadata": {"world": "classic", "seed": game.seed_value,
		"dt_s": STEP, "ttk_limit_s": TTK_LIMIT, "fixture_path_s": fixture_s, "source_hashes": source_hashes, "spec_override": OS.get_environment("RUNE_AP_SPEC"),
		"elapsed_wall_s": float(Time.get_ticks_usec() - started_usec) / 1e6,
		"fixture_note": "Single enemy starts stationary in real tower range (base walking speed 0; authored force movement remains active); actual game._process and projectile/meteor VFX delivery, common sharpshooter, no passives. Time limit censors long kills and push-out-of-range. Dense ranks isolate available targets and repeated status opportunity; no moving-wave claim."},
		"hits": hit_rows, "dense": dense_rows}
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		push_error("ARMY_HITS_ERROR cannot write " + target)
		return
	file.store_string(JSON.stringify(data, "  "))
	file.close()
