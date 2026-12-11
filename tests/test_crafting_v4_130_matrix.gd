extends RefCounted
## QA v2 recipes and runtime oracles for the real crafting compiler and combat engine.

const V := preload("res://scripts/dev/vnext_validation.gd")
const MATRIX := "res://tests/fixtures/crafting_v4/scenarios_130.json"
const DT := 0.05
const TEST_TOWER := -100
const NATIVE_FAMILIES := ["InvokeNativeAttack", "MeteorFall", "SummonVolcano", "SummonGolem", "SummonHive"]
const PARAMETERS := {
	"expected_shape": "shape", "directional": "directional", "angle_split": "angle_split",
	"link_graph": "link_graph", "child_event": "child_event",
}


func run(game, t) -> void:
	t.context = "crafting_v4_130_matrix"
	var rows = JSON.parse_string(FileAccess.get_file_as_string(MATRIX))
	if not t.check(rows is Array and rows.size() == 130, "130 QA scenario rows"):
		t.finish()
		return
	var compiled := {}
	var by_id := {}
	for index in rows.size():
		var row: Dictionary = rows[index]
		var id := str(row.id)
		t.context = "crafting_v4_130_matrix/" + id
		t.check(id == "F%03d" % (index + 1), "ordered, unique scenario ID")
		by_id[id] = row
		var recipe := str(row.recipe)
		var node: Dictionary = game.rl.parse(recipe)
		if not t.check(not node.has("error"), "parse", str(node.get("error", {}))):
			continue
		var canonical: String = game.rl.canonical(node)
		t.check(canonical == recipe, "canonical roundtrip", canonical)
		var program: Dictionary = game.rl.compile_recipe(recipe)
		if t.check(not program.has("error") and program.get("canonical") == recipe
				and not program.get("ops", []).is_empty() and program.get("rejected", []).is_empty(),
				"compile", str(program.get("error", program.get("rejected", [])))):
			compiled[id] = program
	_chain_onkill_isolated(game, t)
	if game.rl.spec.has("v4") and compiled.size() == rows.size():
		for row in rows:
			t.context = "crafting_v4_130_matrix/" + str(row.id)
			var errors := _contract_errors(game, row, compiled[row.id])
			t.check(errors.is_empty(), "V4 compiler contract", "; ".join(errors))
		await _exercise_matrix(game, t, rows, compiled)
		await _compare_groups(game, t, by_id, compiled)
	elif not game.rl.spec.has("v4"):
		print("V4 runtime oracles deferred: mechanics spec has no v4 section")
	t.finish()


## F114 mechanism without the scenario's timing: a chain hop that kills fires the jump-slot OnKill (child event) once
## per kill; a lethal PRIMARY hit does not (OnKill lives in the hop payload).
func _chain_onkill_isolated(game, t) -> void:
	t.context = "crafting_v4_130_matrix/F114_isolated"
	_reset(game)
	var program: Dictionary = game.rl.compile_recipe("electric2{chain:[hive2:brood]}")
	var es := V.enemies(game, 3, 5.6, 0.3, 1000.0)
	es[1].hp = 1.0
	es[2].hp = 1.0
	game.combat.stats.clear()
	_cast(game, program, es[0])
	t.check(not es[1].alive and not es[2].alive and V.stat(game, "onkill.trigger") == 2.0 and V.stat(game, "onkill.child_event") == 2.0,
		"two lethal chain hops fire the jump-slot OnKill twice", str(game.combat.stats))
	_reset(game)
	var es2 := V.enemies(game, 3, 5.6, 0.3, 1000.0)
	es2[0].hp = 1.0
	game.combat.stats.clear()
	_cast(game, program, es2[0])
	t.check(not es2[0].alive and V.stat(game, "onkill.trigger") == 0.0, "a lethal primary hit does not (OnKill is in the hop payload)")
	_reset(game)


func _family(op: Dictionary) -> String:
	if op.family == "ApplyStatus":
		return "ApplyStatus:" + str(op.params.get("status", ""))
	return str(op.family)


func _donor_ops(game, row: Dictionary, program: Dictionary) -> Array:
	return game.rl.walk(program.ops).filter(func(op):
		return int(op.depth) > 0 and op.rune == row.donor_rune and row.donor_ability_id in op.abilities)


func _elements(value: Variant) -> Array:
	var found: Array = []
	if value is Dictionary:
		if not str(value.get("element", "")).is_empty():
			found.append(value.element)
		for nested in value.values():
			found.append_array(_elements(nested))
	elif value is Array:
		for nested in value:
			found.append_array(_elements(nested))
	return found


func _contract_errors(game, row: Dictionary, program: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var ops := _donor_ops(game, row, program)
	var expected := str(row.expected_v4_family)
	var matches := ops.filter(func(op):
		return _family(op) == expected or (expected == "CadenceRamp" and _family(op) == "Transform:cadence_ramp"))
	var transformed := false
	if expected.begins_with("Transform:") or expected == "CadenceRamp":
		var transform := "cadence_ramp" if expected == "CadenceRamp" else expected.get_slice(":", 1)
		var signature := str({"contagion": "contagion_n", "echo": "echo_fresh"}.get(transform, transform))
		for op in game.rl.walk(program.ops):
			for entry in op.get("transformed_by", []) + op.get("patched_by", []):
				if entry.rune != row.donor_rune or entry.ability != row.donor_ability_id:
					continue
				var patch: Dictionary = entry.get("patch", {})
				transformed = transformed or patch.has(signature)
				if _elements(patch).any(func(element): return element != row.expected_element):
					errors.append("transform changed element")
	if matches.is_empty() and not transformed:
		errors.append("expected %s, got %s" % [expected, str(ops.map(_family))])
	for key in PARAMETERS:
		if row.has(key) and (matches.is_empty() or matches.any(func(op):
				return op.params.get(PARAMETERS[key]) != row[key])):
			errors.append("%s requires %s" % [expected, key])
	if row.craft_mode == "native_attack":
		for op in matches:
			var grade := int(op.params.get("source_item_grade", op.params.get("grade", op.grade)))
			if grade != int(row.source_item_grade):
				errors.append("native attack compiled at G%d" % grade)
			if row.expected_element not in _elements(op.params):
				errors.append("native element missing")
	else:
		for op in ops:
			if _family(op) in NATIVE_FAMILIES:
				errors.append("native donor attack leaked")
			if _elements(op.params).any(func(element): return element != row.expected_element):
				errors.append("expected host element %s in %s" % [row.expected_element, op.family])
	return errors


func _reset(game) -> void:
	game.vfx.drop_movers()
	V.reset(game)
	game.combat.membership.clear()
	game.combat.field_event_counts.clear()
	game.now = 0.0


func _step(game, dt: float = DT) -> void:
	V.advance(game, dt, dt, true)
	game.combat.update_fields(dt)
	game.vfx._update_movers(dt)


func _cast(game, program: Dictionary, target) -> void:
	game.combat.run_event(program.ops, target, target.tile_pos(), game.combat.ctx_new(TEST_TOWER))


func _finite(value: Variant) -> bool:
	if value is float:
		return is_finite(value)
	if value is Dictionary:
		return value.values().all(_finite)
	if value is Array:
		return value.all(_finite)
	return true


func _exercise_matrix(game, t, rows: Array, compiled: Dictionary) -> void:
	for row in rows:
		t.context = "crafting_v4_130_matrix/" + str(row.id)
		_reset(game)
		var enemies := V.enemies(game, 18, 5.6, 0.08, 1000.0)
		var best = null
		var distance := INF
		var near: Vector3 = game.path_point(6.0)
		for cell in game.wb.buildable:
			if game.tower_at_cell(cell) != null:
				continue
			var candidate: float = game.cell_world(cell).distance_squared_to(near)
			if candidate < distance:
				distance = candidate
				best = cell
		if not t.check(best != null, "buildable cell near test enemies"):
			return
		var tower = game.place_tower(best, 0)
		tower.set_rune(game.rl.parse(str(compiled[row.id].canonical)))
		for index in enemies.size():
			if index == enemies.size() - 1:
				enemies[index].hp = 5.0
			elif index == enemies.size() - 2:
				enemies[index].hp = 40.0
			elif index == enemies.size() - 3:
				enemies[index].hp = 1000.0
			else:
				var bucket := index % 4
				if bucket == 1:
					enemies[index].hp = 90.0
				elif bucket >= 2:
					enemies[index].hp = 5.0
		if row.get("seed_wet_head", false):
			for enemy in enemies:
				var hp: float = enemy.hp
				var wet_ops: Array = game.rl.compile_recipe("water2").ops.filter(func(o): return o.family == "ApplyStatus")
				game.combat.run_event(wet_ops, enemy, enemy.tile_pos(), game.combat.ctx_new(TEST_TOWER))
				game.combat.tick_statuses(enemy, 2.0)
				enemy.hp = hp
			game.combat.stats.clear()
			game.combat.damage_total = 0.0
		var baseline_hp: Array = enemies.map(func(e): return float(e.hp))
		# F008's authored Fork is every third bleed tick; F113's OnKill waits for that DoT to
		# finish the low-health target. F114's OnKill sits in the chain's jump slot, so only a kill landed BY A HOP
		# counts: the fixture tower hits 2.1 and its hops 1.5 / 1.0, so the first hop kill of a 5 HP target lands
		# around 13.7 s — the edge of the 15 s window, lost to small spacing changes (quality pass 2026-11-27 trace;
		# the mechanism itself is checked in isolation below). Give these delayed event contracts enough runtime.
		var sim_frames := 1200 if row.id in ["F008", "F113", "F114"] else 300
		for _frame in sim_frames:
			tower.step(DT)
			game.lanes.begin_step()
			for enemy in enemies:
				if enemy.alive:
					var speed: float = enemy.speed_factor(game.now)
					game.combat.move(enemy, speed * 1.2 * DT, false)
					if enemy.s > 7.6:
						enemy.s = 5.4
						enemy.sync_position()
			_step(game)
			game.lanes.end_step()
		t.check(_finite([game.now, game.combat.stats, enemies.map(func(e): return [e.hp, e.s])]),
			"finite combat simulation")
		var dealt_post_setup := false
		for idx in enemies.size():
			if not enemies[idx].alive or float(enemies[idx].hp) < float(baseline_hp[idx]):
				dealt_post_setup = true
				break
		t.check(dealt_post_setup and game.combat.damage_total > 0.0, "recipe dealt post-setup combat damage")
		t.check(_donor_participated(game, row, compiled[row.id]), "donor mechanic participated in combat",
			str(row.expected_v4_family) + " stats=" + str(game.combat.stats.keys()))
		for key in row.forbidden_stats:
			var actual := V.stat(game, key)
			t.check(actual == 0.0, "forbidden stat " + str(key), str(actual))
		_reset(game)
		tower.cleanup()
		game.wb.release_cell(tower.cell)
		game.towers.erase(tower)
		tower.queue_free()
		await game.get_tree().process_frame


func _donor_participated(game, row: Dictionary, compiled_row: Dictionary) -> bool:
	var fam: String = str(row.expected_v4_family)
	var st: Dictionary = game.combat.stats
	var donor_ab: String = str(row.donor_ability_id)
	var is_transformed := false
	for op in game.rl.walk(compiled_row.ops):
		for tb in op.get("transformed_by", []):
			if str(tb.get("ability", "")) == donor_ab:
				is_transformed = true
				break
	if is_transformed:
		return game.combat.damage_total > 0.0 and not st.is_empty()
	if fam == "InvokeNativeAttack":
		return float(st.get("native_attack.invoke", 0)) > 0.0 or float(st.get("dmg." + str(row.expected_element), 0)) > 0.0
	if fam.begins_with("ApplyStatus:"):
		var sname := fam.get_slice(":", 1)
		for k in st:
			if str(k).find(sname) >= 0 and float(st[k]) > 0.0:
				return true
		return game.enemies.any(func(e): return e.has(sname))
	if fam.begins_with("Transform:"):
		return game.combat.damage_total > 0.0 and not st.is_empty()
	match fam:
		"ExpandingRing", "TravelingWave", "ScatteredImpacts", "AreaImpact", "Fork", "Pierce", "ChainTransfer", "Volley", "SpawnFragments", "Line":
			for k in st:
				if str(k).begins_with("prop." + fam + ".") or str(k).begins_with("volley.") or str(k).begins_with("ring.") or str(k).begins_with("wave.") or str(k).begins_with("scatter.") or str(k).begins_with("fork.") or k == "fragment":
					if float(st[k]) > 0.0:
						return true
			return false
		"CreateGroundField":
			return float(st.get("field.create", 0)) > 0.0 or float(st.get("field.tick", 0)) > 0.0 or float(st.get("field.created_logical", 0)) > 0.0 or not game.combat.fields.is_empty()
		"ForceMove":
			return float(st.get("push", 0)) > 0.0 or float(st.get("force_move", 0)) > 0.0 or float(st.get("prop.ForceMove.hit", 0)) > 0.0
		"HeadReader":
			return V.stat(game, "water.head_amp") > 0.0
		"Decompression":
			return V.stat(game, "water.decompression") > 0.0
		"Replay":
			return float(st.get("replay.fire", 0)) > 0.0 or float(st.get("replay.scheduled", 0)) > 0.0
		"OnDeath":
			return float(st.get("ondeath.trigger", 0)) > 0.0 or float(st.get("ice_shards", 0)) > 0.0 or float(st.get("prop.SpawnFragments.hit", 0)) > 0.0 or float(st.get("status.death_watch", 0)) > 0.0
		"OnKill":
			return float(st.get("onkill.child_event", 0)) > 0.0
		"Link":
			return float(st.get("link.effect", 0)) > 0.0 or float(st.get("link.reflect", 0)) > 0.0 or float(st.get("link.no_target", 0)) > 0.0 or float(st.get("link_graph.mark", 0)) > 0.0
		"MeteorFall":
			return float(st.get("prop.MeteorFall.run", 0)) > 0.0 or float(st.get("meteor.graft.scheduled", 0)) > 0.0 or float(st.get("meteor.graft.impact", 0)) > 0.0 or float(st.get("meteor.mini_impact", 0)) > 0.0
		"SummonVolcano", "SummonGolem", "SummonHive":
			for k in st:
				if str(k).begins_with("unit.spawn.") and float(st[k]) > 0.0:
					return true
			return false
		"CadenceRamp":
			return float(st.get("cadence_ramp.apply", 0)) > 0.0
		"Guard":
			return float(st.get("guard.unit", 0)) > 0.0 or float(st.get("guard.tower", 0)) > 0.0 or float(st.get("guard.castle", 0)) > 0.0
		"Intercept":
			return float(st.get("intercept.ward", 0)) > 0.0 or float(st.get("intercept.start", 0)) > 0.0 or float(st.get("intercept.hold", 0)) > 0.0 or float(st.get("intercept.refresh", 0)) > 0.0
		"Relay":
			return float(st.get("relay.unit", 0)) > 0.0 or float(st.get("relay.network", 0)) > 0.0 or float(st.get("relay.helper", 0)) > 0.0
		"Aura":
			return float(st.get("aura.start", 0)) > 0.0 or float(st.get("aura.refresh", 0)) > 0.0
		"ThresholdCounter":
			return float(st.get("counter.hit", 0)) > 0.0 or float(st.get("counter.fire", 0)) > 0.0 or float(st.get("rupture", 0)) > 0.0
	return not _donor_ops(game, row, compiled_row).is_empty()


func _graft_op(game, rows: Dictionary, compiled: Dictionary, key: String) -> Dictionary:
	for op in _donor_ops(game, rows[key], compiled[key]):
		if _family(op) == rows[key].expected_v4_family:
			return op
	return {}


func _radius(op: Dictionary) -> float:
	return float(op.get("params", {}).get("r", op.get("params", {}).get("radius", 0.0)))


func _effect_times(game, program: Dictionary, near: float, far: float) -> Array:
	var enemies := V.enemies(game, 3, 6.0, 0.1, 10000.0)
	var origin: Vector2 = enemies[0].tile_pos()
	enemies[1].global_position = enemies[0].global_position + Vector3(near * 2.0, 0.0, 0.0)
	enemies[2].global_position = enemies[0].global_position + Vector3(far * 2.0, 0.0, 0.0)
	assert(absf(enemies[1].tile_pos().distance_to(origin) - near) < 0.02)
	assert(absf(enemies[2].tile_pos().distance_to(origin) - far) < 0.02)
	_cast(game, program, enemies[0])
	var arrivals := [-1, -1]
	for frame in 160:
		_step(game)
		for i in 2:
			var enemy = enemies[i + 1]
			if arrivals[i] < 0 and (enemy.hp < enemy.max_hp or enemy.has("poison")):
				arrivals[i] = frame
	return arrivals


func _compare_geometry(game, t, rows: Dictionary, compiled: Dictionary) -> void:
	t.context = "crafting_v4_130_matrix/ring_disc_splash"
	var ring := _radius(_graft_op(game, rows, compiled, "F019"))
	var disc := _radius(_graft_op(game, rows, compiled, "F084"))
	var splash := _radius(_graft_op(game, rows, compiled, "F093"))
	var outer := minf(ring, disc)
	if not t.check(splash > 0.0 and splash < outer, "splash has a smaller radius"):
		return
	var trace := {}
	for key in ["F019", "F084", "F093"]:
		_reset(game)
		trace[key] = _effect_times(game, compiled[key], splash * 0.60, (splash + outer) * 0.5)
	t.check(trace.F019[0] >= 0 and trace.F019[1] > trace.F019[0], "F019 ring reaches near then far", str(trace.F019))
	t.check(trace.F084[0] >= 0 and trace.F084[0] == trace.F084[1], "F084 disk reaches both at once", str(trace.F084))
	t.check(trace.F093[0] >= 0 and trace.F093[1] < 0, "F093 splash only reaches near target", str(trace.F093))


func _compare_slam(game, t, rows: Dictionary, compiled: Dictionary) -> void:
	t.context = "crafting_v4_130_matrix/disc_vs_ground_slam"
	for key in ["F083", "F105"]:
		_reset(game)
		var op := _graft_op(game, rows, compiled, key)
		if not t.check(_radius(op) > 0.0, key + " graft operator has a positive radius"):
			continue
		var enemies := V.enemies(game, 2, 6.0, _radius(op) * 0.5, 10000.0)
		var target = enemies[0]
		var neighbor = enemies[1]
		var trace := []
		var hits := 0
		for _contact in 4:
			var before: float = neighbor.hp
			var ctx: Dictionary = game.combat.ctx_new(TEST_TOWER)
			ctx.carried = compiled[key].ops.filter(func(host): return host.family == "Damage")
			ctx["tag"] = "retarget"
			game.combat.run_event([op], target, target.tile_pos(), ctx)
			hits += int(neighbor.hp < before)
			trace.append(hits)
		var expected := [1, 2, 3, 4] if key == "F083" else [0, 1, 1, 2]
		t.check(trace == expected, key + " cumulative damaging impacts", str(trace))


func _compare_death(game, t, compiled: Dictionary) -> void:
	t.context = "crafting_v4_130_matrix/contagion_vs_echo"
	for key in ["F037", "F127"]:
		_reset(game)
		var status := "burn" if key == "F037" else "poison"
		var enemies := V.enemies(game, 2, 6.0, 0.25, 10000.0)
		_cast(game, compiled[key], enemies[0])
		var source := V.dot(enemies[0], status)
		if not t.check(not source.is_empty(), key + " source status"):
			continue
		var full := float(source.left)
		source.left = full * 0.5
		source.stacks = 2
		source.stack_left = [full * 0.5, full * 0.5]
		game.combat.kill(enemies[0], game.combat.ctx_new(TEST_TOWER))
		var copied := V.dot(enemies[1], status)
		var expected := [2, full * 0.5] if key == "F037" else [1, full]
		var actual := [int(copied.get("stacks", 0)), float(copied.get("left", 0.0))]
		t.check(actual == expected, key + " transfers remaining stacks or initializes a fresh status", str(actual))


func _compare_rupture(game, t, compiled: Dictionary) -> void:
	t.context = "crafting_v4_130_matrix/rupture_counter"
	_reset(game)
	var target = V.enemies(game, 1)[0]
	_cast(game, compiled.F077, target)
	t.check(V.stat(game, "rupture") == 0.0, "F077 no rupture before first burn tick")
	V.advance(game, 5.0, DT)
	t.check(V.stat(game, "rupture") >= 1.0, "F077 burn ticks triggered rupture")
	_reset(game)
	var enemies := V.enemies(game, 2, 6.0, 0.5, 10000.0)
	var trace := []
	for _contact in 4:
		_cast(game, compiled.F078, enemies[0])
		trace.append(int(V.stat(game, "rupture")))
	t.check(trace in [[0, 0, 1, 1], [0, 0, 0, 1]], "F078 rupture only at contact three or four", str(trace))
	_cast(game, compiled.F078, enemies[1])
	t.check(V.stat(game, "rupture") == 1.0 and V.stat(game, "status.bleed") == 0.0,
		"F078 counter is target-specific and applies no bleed")


func _freeze(game, program: Dictionary, target) -> void:
	for _contact in 8:
		_cast(game, program, target)
		if V.stat(game, "freeze") > 0.0:
			return


func _compare_control(game, t, rows: Dictionary, compiled: Dictionary) -> void:
	t.context = "crafting_v4_130_matrix/hard_cc_resist"
	_reset(game)
	var target = V.enemies(game, 1)[0]
	var stun := _graft_op(game, rows, compiled, "F059")
	var locked := false
	var can_move := false
	for frame in (120 if t.check(not stun.is_empty(), "F059 has a compiled stagger") else 0):
		var ctx: Dictionary = game.combat.ctx_new(TEST_TOWER)
		ctx["tag"] = "dot_tick"
		game.combat.run_event([stun], target, target.tile_pos(), ctx)
		V.advance(game, DT, DT)
		locked = locked or target.speed_factor(game.now) == 0.0
		can_move = can_move or (frame >= 40 and target.speed_factor(game.now) > 0.0)
	t.check(locked and can_move, "F059 fast ticks cause short, resistible control")
	_reset(game)
	var enemies := V.enemies(game, 2, 6.0, 0.5, 10000.0)
	_freeze(game, compiled.F087, enemies[0])
	var neighbor = enemies[1]
	t.check(V.stat(game, "freeze") == 1.0 and neighbor.hp == neighbor.max_hp and not neighbor.has("cold"),
		"F087 no immediate neighboring hit at freeze threshold")
	for _frame in 50:
		_step(game)
	t.check((neighbor.hp < neighbor.max_hp or not neighbor.st.is_empty()) and V.stat(game, "freeze") == 1.0
		and neighbor.frozen_until < game.now, "F087 delayed ring contacts neighbor without recursive freeze")


func _compare_field(game, t, compiled: Dictionary) -> void:
	t.context = "crafting_v4_130_matrix/field_first_tick"
	_reset(game)
	var target = V.enemies(game, 1, 6.0, 0.1, 10000.0)[0]
	_freeze(game, compiled.F098, target)
	if not t.check(not game.combat.fields.is_empty(), "F098 freeze threshold creates a field"):
		return
	var field: Dictionary = game.combat.fields[0]
	var first := float(field.next_tick)
	var interval := float(game.spec.reference.field_tick_s)
	t.check(is_equal_approx(first - game.now, interval), "F098 first field tick scheduled one interval after creation")
	var freezes := V.stat(game, "freeze")
	# Step a fixed number of frames even when a broken scheduler supplies a bad timestamp.
	var before := maxi(0, roundi(interval / DT) - 1)
	for _frame in before:
		_step(game)
	t.check(int(game.combat.field_event_counts.get("field_enter", 0)) > 0
		and V.stat(game, "field.hit") == 0.0 and V.stat(game, "freeze") == freezes,
		"F098 enter is observable before the first tick and has no tick effect")
	_step(game)
	t.check(V.stat(game, "field.hit") > 0.0 and float(field.next_tick) > first
		and V.stat(game, "freeze") == freezes, "F098 first scheduled field tick does not recount the freeze")


func _compare_groups(game, t, rows: Dictionary, compiled: Dictionary) -> void:
	_compare_geometry(game, t, rows, compiled)
	_compare_slam(game, t, rows, compiled)
	_compare_death(game, t, compiled)
	_compare_rupture(game, t, compiled)
	_compare_control(game, t, rows, compiled)
	_compare_field(game, t, compiled)
	_reset(game)
	await game.get_tree().process_frame
