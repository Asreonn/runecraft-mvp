extends "res://tools/craft_value_ab.gd"
## BA2.6 targeted crafting value: real purchases / crafts / placement at a real camp start,
## then the real five-wave band, climbing a test-only enemy HP ladder until the band is lost.
## Driven by tools/craft_target.py (manifest in RUNE_BALANCE_MANIFEST). No data is written.
const Packs = preload("res://scripts/packs.gd")
class CampGame extends "res://scripts/game.gd":
	var case_cfg: Dictionary = {}
	var hp_mult := 1.0
	var mix_counts: Dictionary = {}
	func _parse_args(_args: PackedStringArray) -> Dictionary:
		return {"seed": str(case_cfg.seed), "world": "large", "lang": "en", "roads": "0"}
	func _build_world(prepared: Dictionary = {}) -> void:
		campaign.run.map_index = int(case_cfg.map_index)
		seed_value = campaign.map_seed()
		super._build_world(prepared)
	func _next_map() -> void:
		pass
	func wave_schedule(n: int) -> Array:
		# Transform the already expanded schedule before _waves performs lane admission/ranking.
		# Keep every slot and its original cadence; only the enemy kind changes.
		var scheduled: Array = super.wave_schedule(n)
		var kinds: Array = scheduled[0].duplicate()
		var gaps: Array = scheduled[1].duplicate()
		var mix := str(case_cfg.get("mix", "natural"))
		for i in kinds.size():
			if str(kinds[i]) == "boss": continue
			match mix:
				"fast": kinds[i] = "fast"
				"armored": kinds[i] = "brute"
				"boss_heavy":
					if i % 4 == 0: kinds[i] = "boss"
		return [kinds, gaps]
	# Test-only toughness: every spawned enemy gets hp_mult × its native HP.
	func _spawn(kind: String, entry := -1.0, lane_id := 99) -> void:
		mix_counts[kind] = int(mix_counts.get(kind, 0)) + 1
		var n := enemies.size()
		super._spawn(kind, entry, lane_id)
		if enemies.size() > n and hp_mult != 1.0:
			var e = enemies.back()
			e.max_hp *= hp_mult
			e.hp = e.max_hp
var spend: Dictionary = {}
var receipts: Array = []
var coverage: Dictionary = {}
var overlap: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _write(result: Dictionary) -> void:
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()

func _run() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("RUNE_BALANCE_MANIFEST")))
	out = OS.get_environment("RUNE_BALANCE_OUT")
	var result := {"metadata": plan.metadata.duplicate(true), "rows": []}
	result.metadata.complete = false
	result.metadata["probe_sha256"] = FileAccess.get_sha256("res://tools/craft_target.gd")
	result.metadata["spec_sha256"] = FileAccess.get_sha256("res://data/rune_mechanics_v1.json")
	for c in plan.cases:
		var row: Dictionary = c.duplicate(true)
		row["rungs"] = []
		row["affordable"] = float(c.quote_mana) <= float(c.mana_budget) and int(c.quote_stones) <= int(c.stone_budget)
		if not row.affordable:
			row["not_measured_reason"] = "layout exceeds the band-start budget"
		else:
			for mult in c.ladder:
				var rung: Dictionary = await _rung(c, float(mult))
				if failed:
					quit(3)
					return
				if row.rungs.is_empty():
					for k in ["spent_mana", "spent_stones", "unspent_mana", "unspent_stones", "purchases", "sinks", "receipts", "graft_node_instances"]:
						row[k] = rung[k]
				for k in ["purchases", "sinks", "receipts"]:
					rung.erase(k)
				row.rungs.append(rung)
				print("CRAFT_TARGET ", c.id, " x", mult, " complete=", rung.complete_band, " leaked=", rung.leaked, " hp=", rung.castle_hp)
				if not bool(rung.complete_band) and bool(c.get("stop_on_loss", true)):
					break
		result.rows.append(row)
		_write(result)
	result.metadata.complete = true
	_write(result)
	quit()

func _rung(c: Dictionary, mult: float) -> Dictionary:
	seed(int(c.seed))
	game = CampGame.new()
	game.case_cfg = c
	game.hp_mult = mult
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	game.set_process(false); game.hud.set_process(false); game.vfx.set_process(false)
	game.speed = 1.0; game.sandbox = false; game.countdown = 0.0
	game.combat.minis.combat = null
	game.combat = load("res://tools/balance_trace_combat.gd").new(game, game.spec)
	game.combat.intent_measure = true
	game.mana = float(c.mana_budget); game.stones = int(c.stone_budget)
	game.wave = int(c.start_wave) - 1; game.wave_state = "build"
	# The same explored corridor for every layout: no visibility advantage.
	var revealed: Array[Vector2i] = []
	var entry: int = floori(float(game.camps.camps[game.camps.owner(int(c.start_wave))].s))
	for path_index in range(maxi(0, entry), game.map.path.size()):
		var p: Vector2i = game.map.path[path_index]
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				var cell := Vector2i(p) + Vector2i(dx, dy)
				if game.world_rt.vis.explore(cell): revealed.append(cell)
	game.world_rt._on_revealed(revealed)
	game.camps.preview(int(c.start_wave))
	spend = {"runes": 0.0, "combine": 0.0, "grafts": 0.0, "towers": 0, "fill": 0.0}
	receipts = []
	coverage = {}
	overlap = {}
	var rung: Dictionary = await _fight(c, mult)
	game.combat.minis.combat = null
	root.remove_child(game)
	game.free()
	await process_frame
	return rung

func _plain_t(rid: String, grade: int) -> int:
	if grade == 1:
		var idx: int = _empty()
		var before: float = game.mana
		if not _ok(idx >= 0 and game.buy_rune(rid), "G1 " + rid): return -1
		spend.runes += before - game.mana
		return idx
	var a: int = _plain_t(rid, grade - 1)
	var b: int = _plain_t(rid, grade - 1)
	var before: float = game.mana
	if not _ok(a >= 0 and b >= 0 and game.combine(a, b), "combine"): return -1
	spend.combine += before - game.mana
	return a

func _best_cell(c: Dictionary):
	var path: Array = game.map.path
	var entry: float = float(game.camps.camps[game.camps.owner(int(c.start_wave))].s)
	if coverage.is_empty():
		for cell in game.wb.buildable:
			if not game.can_place(cell): continue
			var reach: float = game.build_range(cell)
			var indices: Array = []
			for i in range(maxi(0, floori(entry)), path.size()):
				if Vector2(cell).distance_squared_to(Vector2(path[i])) <= reach * reach: indices.append(i)
			if not indices.is_empty(): coverage[cell] = indices
	var best = null
	var value := -INF
	for cell in coverage:
		if not game.can_place(cell): continue
		var score := 0.0
		for i in coverage[cell]:
			score += (1.0 / (1.0 + int(overlap.get(i, 0)))) * (1.0 + 0.25 * float(path.size() - i) / maxf(1.0, path.size() - entry))
		if score > value or (is_equal_approx(score, value) and (best == null or cell.y < best.y or (cell.y == best.y and cell.x < best.x))):
			best = cell; value = score
	if best != null:
		for i in coverage[best]: overlap[i] = int(overlap.get(i, 0)) + 1
	return best

## Spend the rest of the budget like a player who already owns higher-grade runes: raise the
## lowest host grade (shape and graft count unchanged) while the upgrade is affordable.
func _fill(purchases: Array) -> void:
	for attempt in 200:
		var chosen = null
		var best_quote := INF
		for tower in game.towers:
			if int(tower.rune.grade) >= 5: continue
			var plain := {"rune": str(tower.rune.rune), "grade": int(tower.rune.grade), "grafts": {}}
			var q: float = _quote(plain, game.economy.rune_buys.duplicate(true)) + game.combine_fee(int(tower.rune.grade))
			if q > game.mana: continue
			if chosen == null or int(tower.rune.grade) < int(chosen.rune.grade) or (int(tower.rune.grade) == int(chosen.rune.grade) and q < best_quote):
				chosen = tower; best_quote = q
		if chosen == null: break
		var before: float = game.mana
		var donor: int = _plain_t(str(chosen.rune.rune), int(chosen.rune.grade))
		var host: int = _empty()
		var cb: float = game.mana
		if not _ok(donor >= 0 and host >= 0 and game.unsocket(chosen) and game.combine(host, donor) and game.socket(chosen, host), "host upgrade"): return
		spend.combine += cb - game.mana
		spend.fill += before - game.mana
		receipts.append({"action": "host_upgrade", "tower": chosen.tid, "to_grade": int(chosen.rune.grade), "mana": before - game.mana})
		for p in purchases:
			if int(p.tower) == chosen.tid:
				p.recipe = game.rl.canonical(chosen.rune); p.mana += before - game.mana

func _fight(c: Dictionary, mult: float) -> Dictionary:
	var row := {"hp_mult": mult, "purchases": [], "waves": []}
	var dt: float = float(c.dt)
	var q := 0.0
	var buys: Dictionary = game.economy.rune_buys.duplicate(true)
	for node in c.recipes: q += _quote(node, buys)
	if not _ok(absf(q - float(c.quote_mana)) < 0.001, "Python/native purchase quote parity"): return row
	for node in c.recipes:
		var mana_before: float = game.mana
		var index: int = _make(node)
		if index < 0: return row
		game.chosen_class = "sharpshooter"
		var cell = _best_cell(c)
		var stones_before: int = game.stones
		if not _ok(cell != null and game.try_build(cell), "legal paid map placement"): return row
		var tower = game.towers.back()
		if not _ok(game.socket(tower, index), "native socket"): return row
		spend.towers += stones_before - game.stones
		row.purchases.append({"tower": tower.tid, "recipe": game.rl.canonical(tower.rune), "mana": mana_before - game.mana, "stones": stones_before - game.stones, "cell": [cell.x, cell.y]})
	spend.grafts = float(c.mana_budget) - game.mana - spend.runes - spend.combine
	# Phase 2.0 compares layer counts at the same authored host grade. The common wallet is still
	# recorded, but unused balance stays unused instead of silently upgrading one side of a pair.
	if not bool(c.get("phase20", false)) or str(c.get("phase20_part", "")) != "layers":
		_fill(row.purchases)
	var authored := 0
	var node_keys: Dictionary = {}
	var node_catalog: Array = []
	var host_grades: Array = []
	for tower in game.towers:
		host_grades.append(int(tower.rune.grade))
		authored += game.rl.node_size(tower.rune) - 1
		for op in game.rl.walk(tower.compiled.ops):
			if int(op.depth) > 0:
				var op_path := str(op.uid).rsplit(".", true, 1)[0]
				node_keys[str(tower.tid) + "|" + op_path] = true
				node_catalog.append({"key": str(tower.tid) + "|" + str(op.uid), "tower": int(tower.tid),
					"uid": str(op.uid), "path": op_path, "depth": int(op.depth), "rune": str(op.get("rune", "")),
					"family": str(op.get("family", "")), "pick": str(op.get("pick", ""))})
	if not _ok(authored == int(c.graft_nodes) and game.towers.size() == int(c.towers), "exact layout shape"): return row
	if bool(c.get("phase20", false)) and str(c.get("phase20_part", "")) == "layers" and not _ok(host_grades.all(func(g): return int(g) == int(c.host_grade)), "paired Phase 2.0 host grade"): return row
	row.merge({"spent_mana": float(c.mana_budget) - game.mana, "spent_stones": int(c.stone_budget) - game.stones,
		"unspent_mana": game.mana, "unspent_stones": game.stones, "sinks": spend.duplicate(true), "receipts": receipts.duplicate(true),
		"graft_node_instances": authored, "host_grades": host_grades, "pair_id": str(c.get("pair_id", ""))})
	var enemy_seconds := 0.0
	var frozen_seconds := 0.0
	var either_seconds := 0.0
	var frames := 0
	var stop_reason := ""
	for n in int(c.wave_cap):
		game.countdown = 0.0
		var stats0: Dictionary = game.combat.stats.duplicate(true)
		var damage0: float = game.combat.damage_real
		var hp0: int = game.castle_hp
		var t0: float = game.now
		var attempted_wave: int = game.wave + 1
		game.start_wave()
		while game.wave_state in ["spawning", "fighting"] and game.now - t0 < float(c.wave_seconds):
			game._process(dt); game.vfx._process(dt)
			for tween in get_processed_tweens():
				if tween.is_valid(): tween.pause(); tween.custom_step(dt)
			for enemy in game.enemies:
				if not enemy.alive or enemy.leaked: continue
				game.combat.observe_node_control(enemy, dt)
				enemy_seconds += dt
				var frozen: bool = game.now < enemy.frozen_until
				if frozen: frozen_seconds += dt
				if frozen or enemy.speed_factor(game.now) < 0.999: either_seconds += dt
			frames += 1
			if frames % 120 == 0: await process_frame
		var ended_wave: int = game.wave
		var champion_leaked: bool = ended_wave != attempted_wave
		var cleared: bool = game.wave_state in ["build", "travel"] and not champion_leaked
		if champion_leaked: stop_reason = "champion_leaked"
		elif game.now - t0 >= float(c.wave_seconds): stop_reason = "time_limit"
		row.waves.append({"wave": attempted_wave, "attempted_wave": attempted_wave, "ended_wave": ended_wave,
			"champion_leaked": champion_leaked, "cleared": cleared, "duration_s": game.now - t0, "castle_hp_end": game.castle_hp, "castle_hp_start": hp0,
			"leaks": int(game.combat.stats.get("leak", 0)) - int(stats0.get("leak", 0)), "kills": int(game.combat.stats.get("kill", 0)) - int(stats0.get("kill", 0)),
			"damage_real": game.combat.damage_real - damage0})
		if not cleared: break
		if game.wave_state == "travel" and n < int(c.wave_cap) - 1: game.wave_state = "build"
	var firing: Dictionary = game.combat.fired_node_instances
	var intent_real_by_uid: Dictionary = {}
	for stat_key in game.combat.stats:
		if str(stat_key).begins_with("intent.real.uid."):
			intent_real_by_uid[str(stat_key).trim_prefix("intent.real.uid.")] = float(game.combat.stats[stat_key])
	var completed: bool = row.waves.size() == int(c.wave_cap) and bool(row.waves.back().cleared)
	row.merge({"complete_band": completed, "waves_cleared": row.waves.filter(func(w): return w.cleared).size(),
		"stop_reason": stop_reason if not stop_reason.is_empty() else ("time_limit" if game.wave_state in ["spawning", "fighting"] else game.wave_state),
		"castle_hp": game.castle_hp, "leaked": int(game.combat.stats.get("leak", 0)), "kills": int(game.combat.stats.get("kill", 0)),
		"damage_real": game.combat.damage_real, "duration_s": game.now,
		"frozen_share": frozen_seconds / maxf(enemy_seconds, dt), "controlled_share": either_seconds / maxf(enemy_seconds, dt),
		"fired_graft_node_instances": firing.size(), "graft_firing_share": float(firing.size()) / maxf(1.0, authored),
		"node_damage_real": game.combat.node_damage_real.duplicate(true),
		"intent_real_by_uid": intent_real_by_uid,
		"node_catalog": node_catalog,
		"node_control_seconds": game.combat.node_control_seconds.duplicate(true),
		"node_push_events": game.combat.node_push_events.duplicate(true),
		"node_push_tiles": game.combat.node_push_tiles.duplicate(true),
		"mix_counts": game.mix_counts.duplicate(true),
		"node_control_definition": "effective frozen or strongest-slow movement-equivalent seconds by source node; slow/freeze are mutually exclusive per enemy step; stun is omitted because runtime does not retain its source; push route-distance tiles and events are attributed after excluding nested push movement",
		"damage_per_100_mana": 100.0 * game.combat.damage_real / maxf(1.0, float(row.spent_mana)),
		"bank_after_combat": {"mana": game.mana, "stones": game.stones}})
	return row
