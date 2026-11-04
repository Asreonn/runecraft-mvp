extends "res://tools/sandbox.gd"
## AP5: paired, deterministic real-game combat. Reuses terrain; resets every actor,
## combat/economy clock and VFX callback before each independent experiment.
const DT := 0.05
const MANIFEST := "res://tests/artifacts/army_balance/combo-recipes.json"
var persistent := {}
var initial_buildable := {}
var host_cache := {}
var duration := 32.0
var requested_hp := -1.0
var no_kill := false
var spec_path := "res://data/rune_mechanics_v1.json"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_environment("RUNE_COMBO_SECONDS") != "": duration = float(OS.get_environment("RUNE_COMBO_SECONDS"))
	if OS.get_environment("RUNE_COMBO_HP") != "": requested_hp = float(OS.get_environment("RUNE_COMBO_HP"))
	no_kill = OS.get_environment("RUNE_COMBO_NO_KILL") == "1"
	if OS.get_environment("RUNE_AP_SPEC") != "": spec_path = OS.get_environment("RUNE_AP_SPEC")
	out = OS.get_environment("RUNE_COMBO_OUT")
	if out == "": out = "res://tests/artifacts/army_balance/combo-final.json"
	var runtime_sha := {}
	for path in ["res://scripts/game.gd", "res://scripts/combat.gd", "res://scripts/rune_lib.gd", "res://scripts/enemy.gd", "res://scripts/enemy_lanes.gd", "res://scripts/tower.gd", "res://scripts/minis.gd", "res://scripts/field_membership.gd", "res://scripts/economy.gd", "res://scripts/vfx.gd", "res://data/towers_v1.json"]:
		runtime_sha[path] = FileAccess.get_sha256(path)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var only := OS.get_environment("RUNE_COMBO_FILTER")
	var cases: Array = manifest.cases.filter(func(c): return only == "" or JSON.stringify(c.sources).contains(only) or JSON.stringify(c.recipes).contains(only))
	var slice_text := OS.get_environment("RUNE_COMBO_SLICE")
	if slice_text != "":
		var bounds := slice_text.split(":")
		cases = cases.slice(int(bounds[0]), int(bounds[1]))
	var limit := int(OS.get_environment("RUNE_COMBO_LIMIT"))
	if limit > 0: cases = cases.slice(0, limit)
	var result := {"metadata": {"world": "classic", "seed": 3, "dt_s": DT, "duration_s": duration,
		"spawn_interval_s": 0.2, "spawn_start_s": 2.0, "alive_cap": 96, "hp_policy": "no-kill 1e9" if no_kill else ("fixed sandbox HP before scale" if requested_hp > 0 else "root grade end-of-band wave HP"),
		"requested_hp": requested_hp, "slice": slice_text, "tower_class": "sharpshooter", "tower_rarity": "common", "spec_path": spec_path,
		"spec_sha256": FileAccess.get_sha256(spec_path), "probe_sha256": FileAccess.get_sha256("res://tools/army_combo_probe.gd"),
		"runtime_sha256": runtime_sha, "manifest_sha256": FileAccess.get_sha256(MANIFEST), "sources": manifest.metadata,
		"meaningful_bar": "damage or kills +15%, OR movement prevented +5 percentage points, OR rune Mana +1, OR rune stones +1", "selected_cases": cases.size(), "complete": false},
		"invalid_inputs": manifest.invalid, "rows": []}
	seed(3)
	game = load("res://scripts/game.gd").new()
	root.add_child(game)
	game.set_process(false)
	game.hud.set_process(false)
	game.vfx.set_process(false)
	game.rl = load("res://scripts/rune_lib.gd").new(spec_path)
	game.spec = game.rl.spec
	var graft_mode := OS.get_environment("RUNE_GRAFT_MODE")
	if graft_mode != "":
		if graft_mode not in ["picked", "picked_plus_hit", "all_open"]: quit(2); return
		game.spec["graft_pick_mode"] = graft_mode
	result.metadata["graft_pick_mode"] = game.spec.get("graft_pick_mode", "picked")
	initial_buildable = game.wb.buildable.duplicate(true)
	for child in game.get_children():
		if child != game.vfx: persistent[child.get_instance_id()] = true
	for case in cases:
		game.sandbox_hp = -1.0
		var hp_wave := mini(25, int(case.max_host_grade) * 5)
		var effective_hp: float = 1e9 if no_kill else (requested_hp * game.pace("enemy_hp") if requested_hp > 0 else game.wave_hp(hp_wave))
		var host_key := JSON.stringify([case.hosts, effective_hp])
		if not host_cache.has(host_key): host_cache[host_key] = await _trial(case.hosts, effective_hp)
		var alone: Dictionary = host_cache[host_key]
		var combo: Dictionary = await _trial(case.recipes, effective_hp) if case.has_graft else alone
		if alone.tower_cells != combo.tower_cells:
			push_error("COMBO_PROBE paired tower cells differ")
			quit(3)
			return
		var damage_delta: float = (float(combo.damage_real) / float(alone.damage_real) - 1.0) if float(alone.damage_real) > 1e-9 else (1.0 if float(combo.damage_real) > 1e-9 else 0.0)
		var kill_delta: float = (float(combo.killed) / float(alone.killed) - 1.0) if int(alone.killed) > 0 else (1.0 if int(combo.killed) > 0 else 0.0)
		var control_delta: float = float(combo.control_share) - float(alone.control_share)
		var engaged_delta: float = float(combo.engaged_control_share) - float(alone.engaged_control_share)
		var mana_delta: float = float(combo.rune_mana) - float(alone.rune_mana)
		var stone_delta: int = int(combo.rune_stones) - int(alone.rune_stones)
		var meaningful: bool = bool(case.has_graft) and (damage_delta >= 0.15 - 1e-9 or kill_delta >= 0.15 - 1e-9 or maxf(control_delta, engaged_delta) >= 0.05 - 1e-9 or mana_delta >= 1.0 - 1e-9 or stone_delta >= 1)
		var unchanged: bool = absf(float(combo.damage_real) - float(alone.damage_real)) < 0.001 and absf(control_delta) < 0.0001 and absf(mana_delta) < 0.001 and stone_delta == 0 and int(combo.killed) == int(alone.killed)
		var row: Dictionary = case.duplicate(true)
		row.merge({"effective_normal_hp": effective_hp, "hp_wave": hp_wave, "alone": alone, "combo": combo,
			"damage_delta_pct": damage_delta * 100.0, "kills_delta_pct": kill_delta * 100.0,
			"control_delta_pp": control_delta * 100.0, "engaged_control_delta_pp": engaged_delta * 100.0, "rune_mana_delta": mana_delta, "rune_stones_delta": stone_delta, "meaningful": meaningful,
			"unchanged": unchanged, "reason": _reason(case, combo, meaningful, unchanged)})
		result.rows.append(row)
		print("COMBO_ROW " + JSON.stringify({"n": result.rows.size(), "of": cases.size(), "id": case.id, "damage_delta_pct": row.damage_delta_pct, "control_delta_pp": row.control_delta_pp, "meaningful": meaningful, "recipes": case.recipes}))
		if result.rows.size() % 10 == 0: _write(result)
	result.metadata["complete"] = result.rows.size() == cases.size()
	result.metadata["host_trials_cached"] = host_cache.size()
	result.metadata["spec_sha256_after"] = FileAccess.get_sha256(spec_path)
	result.metadata["spec_source_unchanged"] = result.metadata.spec_sha256 == result.metadata.spec_sha256_after
	result.metadata["runtime_source_unchanged"] = true
	for path in runtime_sha:
		if runtime_sha[path] != FileAccess.get_sha256(path): result.metadata.runtime_source_unchanged = false
	result["summary"] = {"rows": result.rows.size(), "grafted": result.rows.filter(func(r): return r.has_graft).size(),
		"meaningful": result.rows.filter(func(r): return r.meaningful).size(), "unchanged_grafts": result.rows.filter(func(r): return r.has_graft and r.unchanged).size()}
	_write(result)
	root.remove_child(game)
	game.free()
	await process_frame
	print("COMBO_PROBE_OK " + out + " " + JSON.stringify(result.summary))
	quit()

func _write(value: Dictionary) -> void:
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(value, "  "))
	f.close()

func _reset() -> void:
	game.enemies.clear()
	game.towers.clear()
	game.selected_tower = null
	game.hovered_tower = null
	game.drop_tower = null
	for child in game.get_children():
		if not persistent.has(child.get_instance_id()):
			game.remove_child(child)
			child.free()
	game.wb.buildable = initial_buildable.duplicate(true)
	game.now = 0.0
	game.next_eid = 0
	game.next_tid = 0
	game.speed = 1.0
	game.paused = false
	game.sandbox = true
	game.wave = 1
	game.wave_state = "sandbox"
	game.countdown = 0.0
	game.to_spawn.clear()
	game.spawn_gaps.clear()
	game.spawn_timer = 0.0
	game.dmg_log.clear()
	game.mana = 1e9
	game.stones = 1000000
	game.vfx = load("res://scripts/vfx.gd").new()
	game.add_child(game.vfx)
	game.vfx.setup(game, game.cam)
	game.vfx.set_process(false)
	game.combat = load("res://scripts/combat.gd").new(game, game.spec)
	game.economy = load("res://scripts/economy.gd").new(game)
	game.lanes = load("res://scripts/enemy_lanes.gd").new(game)

func _trial(recipes: Array, hp: float) -> Dictionary:
	_reset()
	seed(3)
	game.sandbox_hp = hp / game.pace("enemy_hp")
	var towers_cfg := []
	for i in recipes.size():
		towers_cfg.append({"recipe": recipes[i], "at": 6.0 + float(i) * 2.0, "class": "sharpshooter", "rarity": "common"})
	var placed: Array = _place_towers(towers_cfg)
	if placed.size() != recipes.size():
		push_error("COMBO_PROBE placement failed")
		quit(2)
		return {}
	for tower in placed: tower.set_process(false)
	var next_spawn := 0.0
	var spawned := 0
	var alive_ticks := 0.0
	var frozen_ticks := 0.0
	var slow_ticks := 0.0
	var control_ticks := 0.0
	var engaged_ticks := 0.0
	var engaged_frozen := 0.0
	var engaged_control := 0.0
	var peak := 0
	var frames := 0
	var stones_start: int = game.stones
	var begun := Time.get_ticks_usec()
	while game.now < duration - DT * 0.1:
		while next_spawn <= game.now + 1e-9 and spawned < 256:
			if game.enemies.size() >= 96 or not game.try_spawn("normal", 2.0): break
			spawned += 1
			next_spawn += 0.2
		game._process(DT)
		game.vfx._process(DT)
		var alive_now := 0
		for enemy in game.enemies:
			if not enemy.alive or enemy.leaked: continue
			alive_now += 1
			alive_ticks += DT
			if game.now < enemy.frozen_until: frozen_ticks += DT
			if enemy.has("slow"): slow_ticks += DT
			control_ticks += (1.0 - enemy.speed_factor(game.now)) * DT
			for tower in placed:
				if Vector2(enemy.cell() - tower.cell).length() <= tower.range_tiles() + 0.01:
					engaged_ticks += DT
					if game.now < enemy.frozen_until: engaged_frozen += DT
					engaged_control += (1.0 - enemy.speed_factor(game.now)) * DT
					break
		peak = maxi(peak, alive_now)
		frames += 1
		if frames % 40 == 0: await process_frame
	var stats: Dictionary = game.combat.stats.duplicate()
	var attack_count := 0.0
	for tower in placed: attack_count += float(stats.get("attack.%d" % tower.tid, 0))
	var chain_hits := float(stats.get("prop.ChainTransfer.hit", 0))
	# All spawned actors are normal. Remove their ordinary kill bounty so the
	# remaining wallet increase measures actual crystallization, not extra kills.
	var bounty: int = load("res://scripts/enemy.gd").TYPES.normal.stones
	var rune_stones: int = int(game.stones) - stones_start - int(stats.get("kill", 0)) * bounty
	return {"damage_real": game.combat.damage_real, "damage_nominal": game.combat.damage_total, "killed": int(stats.get("kill", 0)),
		"leaked": int(stats.get("leak", 0)), "spawned": spawned, "survivors": game.enemies.size(), "alive_peak": peak,
		"duration_s": game.now, "frames": frames, "wall_ms": (Time.get_ticks_usec() - begun) / 1000.0,
		"frozen_share": frozen_ticks / maxf(alive_ticks, DT), "slow_share": slow_ticks / maxf(alive_ticks, DT),
		"control_share": control_ticks / maxf(alive_ticks, DT), "enemy_seconds": alive_ticks,
		"engaged_enemy_seconds": engaged_ticks, "engaged_frozen_share": engaged_frozen / maxf(engaged_ticks, DT),
		"engaged_control_share": engaged_control / maxf(engaged_ticks, DT), "freezes_per_tower_minute": float(stats.get("freeze", 0)) * 60.0 / maxf(game.now * placed.size(), DT),
		"chain_targets_per_attack": chain_hits / maxf(attack_count, 1.0), "rune_mana": game.economy.total_rune_income, "rune_stones": rune_stones,
		"tower_cells": placed.map(func(t): return [t.cell.x, t.cell.y]), "stats": stats}

func _reason(case: Dictionary, combo: Dictionary, meaningful: bool, unchanged: bool) -> String:
	if not case.has_graft: return "Aşısız kontrol / çok kuleli senaryo: aynı kurulum."
	if meaningful: return "Hasar / öldürme / kontrol / Mana / kristal taşı katkısı ölçüm eşiğini geçti."
	var text := JSON.stringify(case.recipes)
	if text.contains("stone_skin") or text.contains("heal_suppression"): return "Savunma / iyileşme bastırma için saldıran veya iyileşen düşman yok; bu akışta koşul oluşmaz."
	if text.contains("crystallize") and int(combo.killed) == 0: return "Ölüm tetikleyicisi için öldürme oluşmadı."
	if int(combo.stats.get("freeze", 0)) == 0 and text.contains("freeze"): return "Taşıyıcı donma koşulu oluşmadı."
	if unchanged: return "Bu akışta hasar / kontrol / Mana farkı sıfır; tetikleyici ve olay sayaçları satırda."
	return "Katkı var ancak seçilen anlamlı fark eşiğinin altında; sayaçlar satırda."
