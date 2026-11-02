extends SceneTree
## Gameplay research sandbox: the REAL game (scene, combat runtime, towers, summons, statuses), run headless and fast,
## with an endless enemy stream, a castle that never falls and no economy (any recipe, any number of towers).
## Built for agents (and people) that design a combo, run it and check whether it did what they wanted.
##
##   godot --headless --fixed-fps 60 --path . --script res://tools/sandbox.gd -- --exp EXP.json [--out OUT.json]
##   godot --headless --path . --script res://tools/sandbox.gd -- --describe "ice5{ice_shards:[electric3{chain:[ice2]}]}"
##   godot --headless --path . --script res://tools/sandbox.gd -- --catalog [--out CATALOG.json]
##
## Experiment file (every key optional; docs/SANDBOX.md has the full reference):
##   {"world": "classic", "seed": 3, "duration": 60, "warmup": 5, "speed": 3,
##    "enemies": {"interval": 0.8, "kinds": ["normal"], "hp": 60, "speed_mult": 1.0, "pack": 1, "pack_gap": 0.25},
##    "towers": [{"recipe": "ice5", "at": 6.0}, {"recipe": "electric3{chain:[ice2]}", "at": 8.0}],
##    "spec": {"budgets.chain_range_tiles": 2.0, "runes.ice.grades.3.freeze": 1.5}}
## "at" = distance along the enemy path in tiles where the tower should stand (nearest buildable cell beside it).
## The report has kills / leaks, enemy density (spacing, neighbours within chain range), damage per tower and
## element, and event counters (freezes, frozen kills, shards, chain hops, statuses, pushes, mini summons, ...).

const Towers := preload("res://scripts/towers.gd")

var game: Node
var exp_cfg: Dictionary = {}
var out := ""
var freeze_book: Dictionary = {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var exp_path := ""
	var describe := ""
	var catalog := false
	for i in a.size():
		match a[i]:
			"--exp":
				exp_path = a[i + 1]
			"--out":
				out = a[i + 1]
			"--describe":
				describe = a[i + 1]
			"--catalog":
				catalog = true
	if describe != "" or catalog:
		_offline(describe, catalog)
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(exp_path)) if exp_path != "" else {}
	if not d is Dictionary:
		print("SANDBOX_ERROR cannot read experiment " + exp_path)
		quit(2)
		return
	exp_cfg = d
	_run.call_deferred()


## Recipe text / rune catalogue without starting the game.
func _offline(describe: String, catalog: bool) -> void:
	var rl = load("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	rl.set_locale("res://scripts/locale/en.json")
	if describe != "":
		var c: Dictionary = rl.compile_recipe(describe)
		print(c.error.message if c.has("error") else rl.describe(c))
		if not c.has("error"):
			var kc: Dictionary = rl.cost(describe)
			print("COST %d mana (runes %d + graft fees %d), %d runes, %d graft steps" % [kc.total_mana, kc.runes_mana, kc.graft_fees_mana, kc.nodes, kc.graft_steps])
	if catalog:
		var cat := {}
		for rid in rl.spec.runes:
			var r: Dictionary = rl.spec.runes[rid]
			var abil := []
			for ab in r.abilities:
				abil.append({"id": ab.id, "unlock_grade": ab.grade, "name": rl.ability_name(rid, ab.id), "carrier": ab.carrier,
					"g5": rl.ability_desc(rid, ab.id, 5)})
			cat[rid] = {"kind": r.kind, "element": r.element, "grades": r.grades, "abilities": abil}
		var txt := JSON.stringify(cat, " ")
		if out != "":
			var f := FileAccess.open(out, FileAccess.WRITE)
			f.store_string(txt)
		else:
			print(txt)
	quit(0)


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	game.sandbox = true
	game.mana = 1e9
	game.stones = 1000000
	_apply_spec(exp_cfg.get("spec", {}))
	if game.world_rt != null:                 # large world: everything explored (towers only target explored cells)
		var vis = game.world_rt.vis
		var cells: Array[Vector2i] = []
		for y in range(vis.rect.position.y, vis.rect.end.y):
			for x in range(vis.rect.position.x, vis.rect.end.x):
				if vis.explore(Vector2i(x, y)):
					cells.append(Vector2i(x, y))
		game.world_rt._on_revealed(cells)
	var placed := _place_towers(exp_cfg.get("towers", []))
	var en: Dictionary = exp_cfg.get("enemies", {})
	# "waves" mode: the game's real waves (packs, kinds, HP curve, bosses) back to back from wave `from`;
	# otherwise the custom stream below
	var waves_mode: bool = str(en.get("mode", "stream")) == "waves"
	game.sandbox_hp = float(en.get("hp", -1.0 if waves_mode else 60.0))
	var wave_break := float(en.get("break", 3.0))
	if waves_mode:
		game.wave = int(en.get("from", 1)) - 1
		game.wave_state = "build"
		game.countdown = 0.0
	else:
		game.wave = 1
		game.wave_state = "sandbox"
	game.set_speed(float(exp_cfg.get("speed", 3.0)))
	var duration := float(exp_cfg.get("duration", 60.0))
	var warmup := float(exp_cfg.get("warmup", 5.0))
	var interval := float(en.get("interval", 0.8))
	var kinds: Array = en.get("kinds", ["normal"])
	var pack := int(en.get("pack", 1))
	var pack_gap := float(en.get("pack_gap", 0.25))
	var speed_mult := float(en.get("speed_mult", 1.0))
	var start_s := float(en.get("start_s", 0.0))
	var spawn_t := 0.0
	var k := 0
	var queue: Array = []                    # [time, kind]
	var samples := {"n": 0, "alive": 0.0, "gap": 0.0, "gap_n": 0, "neigh": 0.0, "neigh_n": 0, "in_range": 0.0}
	var spawned := 0
	var stats0 := {}
	var t_measure := -1.0
	var last_sample := 0.0
	var killed_ages: Array = []
	var stall := 0
	var frames := 0
	while game.now < duration:
		frames += 1
		if frames % 600 == 0:
			print("SANDBOX_PROGRESS t=%.1f alive=%d" % [game.now, game.enemies.size()])
		var before: float = game.now
		if waves_mode:
			if game.wave_state == "build" and game.countdown > wave_break:
				game.countdown = wave_break
			await process_frame
			_sample_freeze(before, game.now)
			stall = stall + 1 if game.now <= before else 0
			if stall > 300:
				print("SANDBOX_ERROR the simulation clock stopped")
				quit(3)
				return
			if t_measure < 0.0 and game.now >= warmup:
				t_measure = game.now
				stats0 = game.combat.stats.duplicate()
			if t_measure >= 0.0 and game.now - last_sample >= 0.25:
				last_sample = game.now
				_sample(samples, placed)
			continue
		# spawner: packs of `pack` enemies every `interval` s, `pack_gap` s apart inside a pack
		while spawn_t <= game.now:
			for j in pack:
				queue.append([spawn_t + j * pack_gap, kinds[k % kinds.size()]])
				k += 1
			spawn_t += interval
		while not queue.is_empty() and queue[0][0] <= game.now:
			var q = queue.pop_front()
			game._spawn(q[1])
			var e = game.enemies.back()
			e.base_speed *= speed_mult
			e.s = start_s
			e.set_meta("born", game.now)
			spawned += 1
		await process_frame
		_sample_freeze(before, game.now)
		stall = stall + 1 if game.now <= before else 0
		if stall > 300:
			print("SANDBOX_ERROR the simulation clock stopped (paused=%s state=%s)" % [game.paused, game.wave_state])
			quit(3)
			return
		if t_measure < 0.0 and game.now >= warmup:
			t_measure = game.now
			stats0 = game.combat.stats.duplicate()
		if t_measure >= 0.0 and game.now - last_sample >= 0.25:
			last_sample = game.now
			_sample(samples, placed)
	var stats: Dictionary = game.combat.stats
	_finalize_freeze(game.now)
	var measured: float = game.now - maxf(t_measure, 0.0)
	var delta := {}
	for key in stats:
		var v := float(stats[key]) - float(stats0.get(key, 0.0))
		if absf(v) > 1e-9:
			delta[key] = snappedf(v, 0.01)
	var per_tower := []
	for t in placed:
		var dmg: float = float(delta.get("tower.%d" % t.tid, 0.0))
		var kc: Dictionary = game.rl.cost(t.rune)
		per_tower.append({"recipe": game.rl.canonical(t.rune), "cell": [t.cell.x, t.cell.y], "path_s": snappedf(_path_s(t), 0.1),
			"class": t.tower_class, "rarity": t.rarity, "rolls": t.rolls, "passives": t.passives,
			"cost_mana": kc.total_mana, "cost_rune_nodes": kc.nodes, "tower_stones": int(t.get_meta("stones_paid", 0)),
			"damage": snappedf(dmg, 0.1), "dps": snappedf(dmg / maxf(measured, 0.001), 0.01)})
	var dmg_total := 0.0
	var real_total := 0.0                    # HP actually removed (overkill excluded)
	for key in delta:
		if str(key).begins_with("dmg."):
			dmg_total += float(delta[key])
		elif str(key).begins_with("real."):
			real_total += float(delta[key])
	var n: float = maxf(1.0, samples.n)
	var res := {
		"experiment": exp_cfg, "measured_s": snappedf(measured, 0.01),
		"enemies": {"spawned": spawned if not waves_mode else game.next_eid, "killed": int(delta.get("kill", 0)), "leaked": int(delta.get("leak", 0)),
			"alive_end": game.enemies.size(), "hp_base": game.sandbox_hp, "wave_reached": game.wave,
			"kill_rate_per_s": snappedf(float(delta.get("kill", 0)) / maxf(measured, 0.001), 0.01)},
		"density": {"alive_avg": snappedf(samples.alive / n, 0.01),
			"gap_tiles_avg": snappedf(samples.gap / maxf(1.0, samples.gap_n), 0.01),
			"neighbours_within_chain_range_avg": snappedf(samples.neigh / maxf(1.0, samples.neigh_n), 0.01),
			"enemies_in_tower_range_avg": snappedf(samples.in_range / n, 0.01)},
		"damage": {"total": snappedf(dmg_total, 0.1), "dps": snappedf(dmg_total / maxf(measured, 0.001), 0.01),
			"real_total": snappedf(real_total, 0.1), "real_dps": snappedf(real_total / maxf(measured, 0.001), 0.01)},
		"towers": per_tower, "events": delta, "mini_summons": game.combat.minis.spawned,
		"freeze_measure": _freeze_summary(),
	}
	var txt := JSON.stringify(res, " ")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(txt)
	print("SANDBOX kills=%d leaked=%d real_dps=%.1f alive=%.1f gap=%.2f neighbours=%.2f freeze=%d kill_frozen=%d shards=%d chain_hits=%d" % [
		res.enemies.killed, res.enemies.leaked, res.damage.real_dps, res.density.alive_avg, res.density.gap_tiles_avg,
		res.density.neighbours_within_chain_range_avg, int(delta.get("freeze", 0)), int(delta.get("kill_frozen", 0)),
		int(delta.get("shard", 0)), int(delta.get("prop.ChainTransfer.hit", 0))])
	quit(0)


func _sample(acc: Dictionary, placed: Array) -> void:
	var alive: Array = game.enemies.filter(func(e): return e.alive and not e.leaked)
	acc.n += 1
	acc.alive += alive.size()
	var ss: Array = alive.map(func(e): return float(e.s))
	ss.sort()
	for i in range(1, ss.size()):
		acc.gap += ss[i] - ss[i - 1]
		acc.gap_n += 1
	var rng := float(game.spec.budgets.chain_range_tiles)
	for e in alive:
		var c := 0
		for o in alive:
			if o != e and (o.tile_pos() - e.tile_pos()).length() <= rng:
				c += 1
		acc.neigh += c
		acc.neigh_n += 1
	var in_r := 0
	for t in placed:
		in_r += t.in_range().size()
	acc.in_range += float(in_r) / maxf(1.0, placed.size())


func _path_s(t) -> float:
	var off: float = game.wb.curve.get_closest_offset(t.global_position)
	return off * 0.5


## Towers at path distances: the buildable cell nearest the path point `at` tiles from the start.
func _place_towers(list: Array) -> Array:
	var placed := []
	for spec_t in list:
		var want: Vector3 = game.path_point(float(spec_t.get("at", 6.0)))
		var best = null
		var bd := INF
		for c in game.wb.buildable.keys():
			if game.tower_at_cell(c) != null:
				continue
			var d: float = (game.cell_world(c) - want).length()
			if d < bd:
				bd = d
				best = c
		if spec_t.has("cell"):
			best = Vector2i(int(spec_t.cell[0]), int(spec_t.cell[1]))
		if best == null:
			print("SANDBOX_WARN no buildable cell for ", spec_t)
			continue
		var stones_paid: int = game.tower_cost()        # what this tower would cost a player now (grows per tower)
		var t = game.place_tower(best, stones_paid)
		if spec_t.has("class") or spec_t.has("rarity"):
			var cls := str(spec_t.get("class", "sharpshooter"))
			var quality := str(spec_t.get("rarity", "common"))
			if not Towers.data().classes.has(cls) or not Towers.data().rarities.has(quality):
				print("SANDBOX_ERROR unknown class or rarity")
				quit(2)
				return []
			t.configure(cls, quality, Towers.roll_stats(game.seed_value, t.tid, quality))
		var supports: Array = spec_t.get("passives", [])
		if supports.size() > t.passives.size():
			print("SANDBOX_ERROR too many passives for rarity")
			quit(2)
			return []
		for i in supports.size():
			var pair = supports[i]
			if not pair is Array or pair.size() != 2 or not Towers.passive_ok({"passive": pair[0], "tier": pair[1]}):
				print("SANDBOX_ERROR invalid passive")
				quit(2)
				return []
			t.passives[i] = {"passive": pair[0], "tier": int(pair[1])}
		var node: Dictionary = game.rl.parse(str(spec_t.get("recipe", "fire1")))
		if node.has("error"):
			print("SANDBOX_ERROR recipe ", spec_t.get("recipe"), ": ", node.error.message)
			quit(2)
			return []
		t.set_rune(node)
		t.set_meta("stones_paid", stones_paid)
		placed.append(t)
	return placed


## "a.b.c": value overrides on the live spec (game and compiler share the numbers after this).
func _apply_spec(over: Dictionary) -> void:
	for path in over:
		for sp in [game.spec, game.rl.spec]:
			var parts: PackedStringArray = str(path).split(".")
			var cur = sp
			for i in parts.size() - 1:
				cur = cur.get(parts[i]) if cur is Dictionary else null
				if cur == null:
					break
			if cur is Dictionary:
				cur[parts[parts.size() - 1]] = over[path]
			else:
				print("SANDBOX_WARN unknown spec path ", path)


func _sample_freeze(t0: float, t1: float) -> void:
	for e in game.enemies:
		var key := str(e.eid)
		if not freeze_book.has(key):
			freeze_book[key] = {"enemy_id": e.eid, "kind": e.kind, "total_s": 0.0, "episodes": [], "active": false, "until": -1.0, "episode_s": 0.0, "first_cold": null, "first_freeze": null, "first_threshold_freeze": null, "last_cold_stacks": 0}
		var rec: Dictionary = freeze_book[key]
		if rec.first_cold == null:
			for status_key in e.st:
				if str(status_key).begins_with("cold|"):
					rec.first_cold = t1
					break
		var cold_stacks := 0
		for status_key in e.st:
			if str(status_key).begins_with("cold|"):
				cold_stacks += int(e.st[status_key].get("stacks", 0))
		if rec.first_freeze == null and float(e.frozen_until) > t1:
			rec.first_freeze = t1
		if rec.first_threshold_freeze == null and rec.last_cold_stacks > 0 and cold_stacks == 0 and float(e.frozen_until) > t1:
			rec.first_threshold_freeze = t1
		rec.last_cold_stacks = cold_stacks
		if rec.active:
			var elapsed := maxf(0.0, minf(t1, float(rec.until)) - t0)
			rec.total_s += elapsed
			rec.episode_s += elapsed
			if t1 >= float(rec.until):
				rec.episodes.append(snappedf(float(rec.episode_s), 0.01))
				rec.episode_s = 0.0
				rec.active = false
		var until_now: float = float(e.frozen_until)
		if until_now > t1:
			if rec.active:
				rec.until = maxf(float(rec.until), until_now)
			else:
				rec.active = true
				rec.until = until_now
		freeze_book[key] = rec


func _finalize_freeze(now: float) -> void:
	for key in freeze_book:
		var rec: Dictionary = freeze_book[key]
		if rec.active:
			rec.episodes.append(snappedf(float(rec.episode_s), 0.01))
			rec.active = false
		freeze_book[key] = rec


func _freeze_summary() -> Dictionary:
	var total := 0.0
	var episodes: Array = []
	var ever := 0
	var delays: Array = []
	var per_enemy := []
	for key in freeze_book:
		var rec: Dictionary = freeze_book[key]
		var enemy_s: float = float(rec.total_s)
		if enemy_s > 0.0:
			ever += 1
			total += enemy_s
		for d in rec.episodes: episodes.append(float(d))
		var delay = null
		if rec.first_cold != null and rec.first_threshold_freeze != null:
			delay = maxf(0.0, float(rec.first_threshold_freeze) - float(rec.first_cold))
			delays.append(delay)
		per_enemy.append({"enemy_id": rec.enemy_id, "kind": rec.kind, "first_cold_s": rec.first_cold, "first_freeze_s": rec.first_freeze, "first_threshold_freeze_s": rec.first_threshold_freeze, "first_cold_to_freeze_s": delay, "frozen_s": snappedf(enemy_s, 0.01), "freeze_episodes": rec.episodes})
	return {"enemies_seen": freeze_book.size(), "enemies_ever_frozen": ever, "share_ever_frozen": snappedf(float(ever) / maxf(1.0, float(freeze_book.size())), 0.001),
		"union_frozen_s": snappedf(total, 0.01), "mean_frozen_s_per_enemy_seen": snappedf(total / maxf(1.0, float(freeze_book.size())), 0.01),
		"mean_frozen_s_per_enemy_frozen": snappedf(total / maxf(1.0, float(ever)), 0.01),
		"episode_count": episodes.size(), "mean_s_per_freeze_episode": snappedf(episodes.reduce(func(a, b): return a + b, 0.0) / maxf(1.0, float(episodes.size())), 0.01),
		"enemies_with_first_cold_and_freeze": delays.size(), "mean_first_cold_to_freeze_s": snappedf(delays.reduce(func(a, b): return a + b, 0.0) / maxf(1.0, float(delays.size())), 0.01),
		"per_enemy": per_enemy}
