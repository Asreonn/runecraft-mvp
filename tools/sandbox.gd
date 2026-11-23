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
## "at" = distance along the enemy path in tiles where the tower should stand (nearest buildable cell beside it);
## a negative "at" counts back from the castle end (real-wave mode on large maps spawns at the camps).
## The report has kills / leaks, enemy density (spacing, neighbours within chain range), damage per tower and
## element, and event counters (freezes, frozen kills, shards, chain hops, statuses, pushes, mini summons, ...).

const Towers := preload("res://scripts/towers.gd")

var game: Node
var exp_cfg: Dictionary = {}
var out := ""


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
	game.combat.audit_conv = bool(exp_cfg.get("audit_conversion", false))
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
	# ST3: a Specialization build (v3 node ids) + crits, exactly as a new run builds them (game.sync_build path)
	if exp_cfg.has("build") or exp_cfg.has("crit"):
		var ids: Array = ["S00"] + Array(exp_cfg.get("build", []))
		game.unlocks.spec_build = {"tree_version": 3, "profile_id": "sandbox", "oath_id": "", "active_node_ids": ids, "grace_flags": {}}
		game.campaign.run.modifiers["crit_v1"] = bool(exp_cfg.get("crit", true))
		game.spec_fx = load("res://scripts/meta/spec_effects.gd").from_build(game.unlocks.spec_build)
		game.sync_build()
		game.artifacts.sync_effects()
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
			var q = queue[0]
			if not game.try_spawn(q[1], start_s):
				break
			queue.pop_front()
			var e = game.enemies.back()
			e.base_speed *= speed_mult
			e.set_meta("born", game.now)
			spawned += 1
		await process_frame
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
	}
	if game.combat.audit_conv:              # "audit_conversion": true — each HP may become mana at most once
		var worst := 0.0
		var bad := []
		for eid in game.combat.conv_audit:
			var a: Array = game.combat.conv_audit[eid]
			if a[0] > 0.0:
				worst = maxf(worst, a[1] / a[0])
			if a[1] > a[0] + 1e-6:
				bad.append({"eid": eid, "real": a[0], "converted": a[1]})
		res["conversion_audit"] = {"enemies": game.combat.conv_audit.size(), "max_converted_share": snappedf(worst, 0.0001), "violations": bad}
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
		var at := float(spec_t.get("at", 6.0))
		if at < 0.0:                         # negative: tiles back from the castle end of the path
			at += game.wb.curve.get_baked_length() * 0.5
		var want: Vector3 = game.path_point(at)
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
		if spec_t.has("body"):                       # ST3 telemetry: a v2 body (its own crit chance / multiplier)
			t.configure_body(str(spec_t.body), int(spec_t.get("grade", 1)))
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
		if spec_t.has("mode"):                       # Supporter (2026-11-24): "ally" | "enemy"
			game.set_support_mode(t, str(spec_t.mode))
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
