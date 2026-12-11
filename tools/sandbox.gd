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

const Bodies := preload("res://scripts/bodies.gd")
const SupportData := preload("res://scripts/support/support_data.gd")
const Towers := preload("res://scripts/towers.gd")

var game: Node
var exp_cfg: Dictionary = {}
var out := ""
var _input_error := ""


var perf_out := ""                 # --perf OUT.json: per-frame CPU/GPU sampling (tools/wave_perf_sampler.gd), run rendered
var _perf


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
			"--perf":
				perf_out = a[i + 1]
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
		if c.has("error"):
			_fail("recipe %s: %s" % [describe, c.error.message])
			return
		print(rl.describe(c))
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


func _fail(message: String) -> void:
	printerr("SANDBOX_ERROR ", message)
	quit(2)


func _run() -> void:
	var en = exp_cfg.get("enemies", {})
	if not en is Dictionary or not en.get("mode", "stream") in ["stream", "waves"]:
		_fail("enemies.mode must be stream or waves")
		return
	if not exp_cfg.get("towers", []) is Array:
		_fail("towers must be an array")
		return
	if not exp_cfg.get("spec", {}) is Dictionary:
		_fail("spec overrides must be an object")
		return
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	game.sandbox = true
	game.vfx.enemy_batch_enabled = not OS.get_cmdline_user_args().has("--enemy-node-visuals")
	game.combat.audit_conv = bool(exp_cfg.get("audit_conversion", false))
	game.mana = 1e9
	game.stones = 1000000
	_apply_spec(exp_cfg.get("spec", {}))
	if not _input_error.is_empty():
		_fail(_input_error)
		return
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
	if not _input_error.is_empty():
		_fail(_input_error)
		return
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
		if frames % 100 == 0:
			print("SANDBOX_PROGRESS t=%.1f alive=%d" % [game.now, game.enemies.size()])
		var before: float = game.now
		if waves_mode:
			if game.wave_state == "build" and game.countdown > wave_break:
				game.countdown = wave_break
			await process_frame
			# Gameplay V2 D2: the real loop no longer counts down; the sandbox starts each wave after its break itself.
			if game.wave_state == "build" and game.manual_start():
				game.countdown -= game.now - before
				if game.countdown <= 0.0:
					game.start_wave()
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
		if perf_out != "":
			if _perf == null:
				_perf = preload("res://tools/wave_perf_sampler.gd").new()
				_perf.start(root)
			_perf.sample(game)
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
		if f == null or not f.store_string(txt):
			_fail("cannot write result " + out)
			return
		f.close()
	if _perf != null:
		var pr: Dictionary = _perf.write(perf_out)
		print("PERF frame p50 %.2f p95 %.2f p99 %.2f ms | process p95 %.2f | gpu p95 %.2f | enemies p95 %.0f | minis p95 %.0f" % [pr.frame.p50, pr.frame.p95, pr.frame.p99, pr.process.p95, pr.gpu.p95, pr.enemies.p95, pr.minis.p95])
	print("SANDBOX kills=%d leaked=%d real_dps=%.1f alive=%.1f gap=%.2f neighbours=%.2f freeze=%d kill_frozen=%d shards=%d chain_hits=%d" % [
		res.enemies.killed, res.enemies.leaked, res.damage.real_dps, res.density.alive_avg, res.density.gap_tiles_avg,
		res.density.neighbours_within_chain_range_avg, int(delta.get("freeze", 0)), int(delta.get("kill_frozen", 0)),
		int(delta.get("shard", 0)), int(delta.get("prop.ChainTransfer.hit", 0))])
	preload("res://scripts/glb.gd").clear_cache()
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


## An exact cell takes precedence over a path distance.
func _tower_cell(request: Dictionary) -> Variant:
	if request.has("cell"):
		var cell = request.cell
		if not cell is Array or cell.size() != 2:
			return null
		for axis in cell:
			if not _number(axis) or absf(axis) > 2147483647.0 or axis != floorf(axis):
				return null
		var exact := Vector2i(int(cell[0]), int(cell[1]))
		return exact if game.wb.buildable.has(exact) and game.tower_at_cell(exact) == null else null
	var at = request.get("at", 6.0)
	var length: float = game.wb.curve.get_baked_length() * 0.5
	if not _number(at):
		return null
	var route_s: float = float(at) + length if at < 0 else float(at)
	if route_s < 0.0 or route_s > length:
		return null
	var want: Vector3 = game.path_point(route_s)
	var best = null
	var bd := INF
	for c in game.wb.buildable:
		if game.tower_at_cell(c) != null:
			continue
		var d: float = (game.cell_world(c) - want).length()
		if d < bd:
			bd = d
			best = c
	return best


func _reject_placement(message: String) -> Array:
	_input_error = message
	return []


func _place_towers(list: Array) -> Array:
	var placed := []
	for index in list.size():
		var request = list[index]
		var prefix := "towers[%d]" % index
		if not request is Dictionary:
			return _reject_placement(prefix + " must be an object")
		var cell = _tower_cell(request)
		if cell == null:
			return _reject_placement("%s invalid placement: %s" % [prefix, request.get("cell", request.get("at", 6.0))])
		var recipe = request.get("recipe", "fire1")
		if not recipe is String:
			return _reject_placement(prefix + ".recipe must be a string")
		var compiled: Dictionary = game.rl.compile_recipe(recipe)
		if compiled.has("error"):
			return _reject_placement("%s recipe %s: %s" % [prefix, recipe, compiled.error.message])
		if not compiled.rejected.is_empty():
			return _reject_placement("%s recipe %s has rejected grafts: %s" % [prefix, recipe, compiled.rejected])
		var body := str(request.get("body", ""))
		if not body.is_empty() and not Bodies.has(body):
			return _reject_placement("%s unknown body %s" % [prefix, body])
		var mode = request.get("mode", "ally")
		if request.has("mode") and (not mode is String or not SupportData.valid_mode(mode) or Bodies.role(body) != "supporter"):
			return _reject_placement("%s.mode must be ally or enemy on a supporter body" % prefix)
		var stones_paid: int = game.tower_cost()
		var t = game.place_tower(cell, stones_paid)
		if request.has("body"):
			t.configure_body(body, int(request.get("grade", 1)))
		if request.has("class") or request.has("rarity"):
			var cls := str(request.get("class", "sharpshooter"))
			var quality := str(request.get("rarity", "common"))
			if not Towers.data().classes.has(cls) or not Towers.data().rarities.has(quality):
				return _reject_placement(prefix + " unknown class or rarity")
			t.configure(cls, quality, Towers.roll_stats(game.seed_value, t.tid, quality))
		var passives = request.get("passives", [])
		if not passives is Array or passives.size() > t.passives.size():
			return _reject_placement(prefix + " invalid passive list or too many passives for rarity")
		for i in passives.size():
			var pair = passives[i]
			if not pair is Array or pair.size() != 2 or not Towers.passive_ok({"passive": pair[0], "tier": pair[1]}):
				return _reject_placement(prefix + " invalid passive")
			t.passives[i] = {"passive": pair[0], "tier": int(pair[1])}
		t.set_rune(compiled.root)
		if request.has("mode") and mode != t.support_mode and not game.set_support_mode(t, mode):
			return _reject_placement("%s could not apply supporter mode %s" % [prefix, mode])
		t.set_meta("stones_paid", stones_paid)
		placed.append(t)
	return placed


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


## "a.b.c": override an existing scalar leaf in both the runtime and the compiler.
func _apply_spec(over: Dictionary) -> void:
	_input_error = _apply_checked_spec(over)


func _apply_checked_spec(over: Dictionary) -> String:
	return checked_overrides(over, [game.spec, game.rl.spec])


## Atomic scalar overrides, with numeric path segments for arrays such as camp templates.
static func checked_overrides(over: Dictionary, specs: Array) -> String:
	var writes: Array = []
	for path in over:
		var parts: PackedStringArray = str(path).split(".")
		var leaf := parts[-1]
		for spec in specs:
			var row = spec
			for i in parts.size() - 1:
				if row is Dictionary:
					row = row.get(parts[i])
				elif row is Array and parts[i].is_valid_int() and int(parts[i]) >= 0 and int(parts[i]) < row.size():
					row = row[int(parts[i])]
				else:
					row = null
			if not row is Dictionary or not row.has(leaf):
				return "unknown spec override %s" % path
			var before = row[leaf]
			var value = over[path]
			var compatible := (_number(before) and _number(value)) or (before is bool and value is bool) or (before is String and value is String)
			if not compatible:
				return "spec override %s must replace a scalar with a value of the same type" % path
			writes.append([row, leaf, value])
	for write in writes:
		write[0][write[1]] = write[2]
	return ""
