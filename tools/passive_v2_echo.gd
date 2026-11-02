extends "res://tests/run_all.gd"
## Read-only runtime observations for the pending Echo v2 design. Never changes game programs.
const Towers = preload("res://scripts/towers.gd")
var rows: Array = []
var subject: Node
var out_path := "res://tests/artifacts/passive-v2-echo.json"

func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	var g: Node = await fresh_game()
	context = "passive-v2-echo"
	subject = g.place_tower(g.wb.buildable.keys()[0], 0)
	subject.configure("sharpshooter", "epic", {"attack": 1.0, "power": 1.0, "range_add": 0.0})
	_tiers(g)
	for fixture: Array in [["fire3{burn:[light1]}", "burn", "tick"], ["poison3{poison_tick:[light1]}", "poison", "tick"], ["blood3{bleed:[light1]}", "bleed", "move"]]:
		_status_orders(g, fixture)
		_natural_life(g, fixture)
		_extended_refresh(g, fixture)
		_expiry(g, fixture)
	_thresholds(g)
	_trails(g)
	_minis(g)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if check(f != null, "result file opens", out_path):
		f.store_string(JSON.stringify({"checks": checks, "passed": passed, "rows": rows}, "  ") + "\n")
		f.close()
	g.sell_tower(subject)
	_clear(g)
	root.remove_child(scene)
	scene.free()
	await process_frame
	print("%d/%d checks passed" % [passed, checks])
	quit(0 if passed == checks else 1)

func _clear(g: Node) -> void:
	g.combat.minis.clear()
	g.combat.minis.spawned.clear()
	g.combat.fields.clear()
	g.combat.membership.clear()
	for e: Node in g.enemies:
		e.free()
	g.enemies.clear()
	g.combat.stats.clear()
	g.now = 0.0

func _enemy(g: Node) -> Node:
	g._spawn("normal")
	var e: Node = g.enemies.back()
	e.hp = 1000000.0
	e.armor = 0.0
	e.s = 8.0
	e.sync_position()
	return e

func _setup(g: Node, recipe: String) -> Node:
	_clear(g)
	subject.passives = [{"passive": "echo", "tier": 5}, null]
	subject.set_rune(g.rl.parse(recipe))
	return _enemy(g)

func _hit(g: Node, e: Node, echo: bool) -> void:
	subject.attacks = 3 if echo else 1
	g.combat.run_event(subject.hit_ops, e, e.tile_pos(), subject.root_ctx())

func _status(e: Node, name: String) -> Dictionary:
	for key: String in e.st:
		if key.begins_with(name + "|"):
			return e.st[key]
	return {}

func _snapshot(e: Node, name: String) -> Dictionary:
	var v := _status(e, name)
	if v.is_empty():
		return {}
	var counts: Dictionary = {}
	for key: String in v.op.slots:
		counts[key] = v.op.slots[key].size()
	return {"slots": counts, "params": v.op.params.duplicate(true), "left": v.left,
		"stacks": v.get("stacks", v.get("int", 1)), "next": v.get("next", 0.0), "spread": v.get("spread", false)}

func _advance(g: Node, e: Node, name: String, seconds: float) -> void:
	for i: int in roundi(seconds * 100):
		g.now += 0.01
		if name == "bleed":
			# Do not add movement after numerical residue at the exact lifetime boundary.
			var v := _status(e, name)
			if not v.is_empty() and float(v.left) > 1e-9:
				g.combat.move(e, 0.01, false)
		g.combat.tick_statuses(e, 0.01)

func _record(g: Node, name: String, e: Node, hp0: float, details: Dictionary = {}) -> void:
	rows.append({"case": name, "damage": hp0 - e.hp, "events": g.combat.stats.duplicate(true), "details": details})

func _tiers(g: Node) -> void:
	var results: Array = []
	for tier: int in [2, 3]:
		var e := _setup(g, "light1{light_beam:[fire1]}")
		subject.passives = [{"passive": "echo", "tier": tier}, null]
		var boundaries: Array = []
		for n: int in range(1, 31):
			subject.attacks = n - 1
			subject._begin_attack()
			if subject.root_ctx().echo:
				boundaries.append(n)
			g.combat.run_event(subject.hit_ops, e, e.tile_pos(), subject.root_ctx())
		var result := {"every": Towers.value(subject.passives, "echo", "every"), "boundaries": boundaries, "damage": 1000000.0 - e.hp,
			"events": g.combat.stats.duplicate(true), "has_effect": Towers.has_effect(subject.compiled, subject.passives[0])}
		# Cosmetic donor pulses have a separate wall-clock cache, unrelated to combat equality.
		result.events.erase("graft_burst")
		results.append(result)
		rows.append({"case": "tier-%d" % tier, "result": result})
	check(results[0] == results[1], "T2 and T3 exactly equal across thirty attacks", str(results))
	check(Towers.effective([{"passive": "echo", "tier": 2}, {"passive": "echo", "tier": 3}]).echo == 3, "duplicate Echo selects T3 without stacking")

func _status_orders(g: Node, fixture: Array) -> void:
	var doubled: Dictionary = {}
	for order: String in ["N", "E", "NE", "EN", "NEN", "ENE"]:
		var e := _setup(g, fixture[0])
		for flag: String in order:
			_hit(g, e, flag == "E")
		var snap := _snapshot(e, fixture[1])
		g.combat.stats.clear()
		var hp0: float = e.hp
		_advance(g, e, fixture[1], 2.0)
		var tick_count: int = int(g.combat.stats.get("tick." + str(fixture[1]), 0))
		var graft_count: int = int(g.combat.stats.get("graft_trigger", 0))
		doubled[order] = graft_count
		check(tick_count == 2 and graft_count == (4 if order.begins_with("E") else 2), str(fixture[1]) + " latches first program " + order)
		_record(g, str(fixture[1]) + "-order-" + order, e, hp0, {"before": snap, "after": _snapshot(e, fixture[1]), "seconds": 2, "tiles_if_bleed": 2})
	check(doubled.N == doubled.NE and doubled.NE == doubled.NEN and doubled.E == doubled.EN and doubled.EN == doubled.ENE,
		str(fixture[1]) + " later Echo and normal refresh never replace first op")

func _natural_life(g: Node, fixture: Array) -> void:
	for echo: bool in [false, true]:
		var e := _setup(g, fixture[0])
		_hit(g, e, echo)
		var duration: float = _status(e, fixture[1]).left
		g.combat.stats.clear()
		var hp0: float = e.hp
		_advance(g, e, fixture[1], duration + 0.1)
		check(_status(e, fixture[1]).is_empty(), str(fixture[1]) + " natural lifetime ends")
		_record(g, str(fixture[1]) + "-natural-" + ("E" if echo else "N"), e, hp0,
			{"duration": duration, "elapsed": duration + 0.1, "movement_tiles_per_second_if_bleed": 1})

func _extended_refresh(g: Node, fixture: Array) -> void:
	for echo: bool in [false, true]:
		var e := _setup(g, fixture[0])
		_hit(g, e, echo)
		g.combat.stats.clear()
		var hp0: float = e.hp
		var refreshes: Array = []
		for period: int in 5:
			_advance(g, e, fixture[1], 2.0)
			if period < 4:
				_hit(g, e, false)
				refreshes.append({"at": g.now, "snapshot": _snapshot(e, fixture[1])})
		check(not _status(e, fixture[1]).is_empty(), str(fixture[1]) + " normal refresh keeps status alive ten seconds")
		check(int(g.combat.stats.get("graft_trigger", 0)) == (20 if echo else 10), str(fixture[1]) + " first op persists past original expiry")
		_record(g, str(fixture[1]) + "-extended-" + ("E" if echo else "N"), e, hp0,
			{"refreshes": refreshes, "seconds": 10, "normal_refresh_every_s": 2, "snapshot": _snapshot(e, fixture[1])})

func _expiry(g: Node, fixture: Array) -> void:
	for first_echo: bool in [false, true]:
		var e := _setup(g, fixture[0])
		_hit(g, e, first_echo)
		var duration: float = _status(e, fixture[1]).left
		_advance(g, e, fixture[1], duration + 0.1)
		check(_status(e, fixture[1]).is_empty(), str(fixture[1]) + " expiry removes prior program")
		_hit(g, e, not first_echo)
		var snap := _snapshot(e, fixture[1])
		g.combat.stats.clear()
		var hp0: float = e.hp
		_advance(g, e, fixture[1], 2.0)
		check(int(g.combat.stats.get("graft_trigger", 0)) == (2 if first_echo else 4), str(fixture[1]) + " recreation takes fresh attack program")
		_record(g, str(fixture[1]) + "-expiry-" + ("E-to-N" if first_echo else "N-to-E"), e, hp0,
			{"old_duration": duration, "recreated": snap, "seconds": 2})

func _thresholds(g: Node) -> void:
	for echo: bool in [false, true]:
		var e := _setup(g, "poison3{poison_tick:[light1],toxic_stack:[light1]}")
		_hit(g, e, false)
		var mx: int = int(_status(e, "poison").op.params.max_stacks)
		for n: int in range(1, mx - 1):
			_hit(g, e, false)
		g.combat.stats.clear()
		var hp0: float = e.hp
		_hit(g, e, echo)
		check(int(g.combat.stats.get("threshold.poison", 0)) == 1 and int(g.combat.stats.get("graft_trigger", 0)) == (2 if echo else 1), "poison threshold uses current attack program")
		_record(g, "poison-threshold-final-" + ("E" if echo else "N"), e, hp0, {"max_stacks": mx, "saved": _snapshot(e, "poison")})

func _trails(g: Node) -> void:
	for order: String in ["NE", "EN"]:
		var e := _setup(g, "fire3{fire_trail:[light1]}")
		for flag: String in order:
			_hit(g, e, flag == "E")
		g.combat.stats.clear()
		g.combat.move(e, 1.0, false)
		check(g.combat.fields.size() == 1, "trail is created for " + order)
		var field: Dictionary = g.combat.fields[0]
		check(field.subs.size() == (2 if order.begins_with("E") else 1), "trail inherits first status program " + order)
		rows.append({"case": "burn-trail-" + order, "details": {"field_subs": field.subs.size(), "duration": field.left}, "events": g.combat.stats.duplicate(true)})

func _minis(g: Node) -> void:
	var compared: Array = []
	for echo: bool in [false, true]:
		var e := _setup(g, "light1{light_beam:[golem1{golem_punch:[fire3{burn:[light1]}]}]}")
		_hit(g, e, echo)
		check(g.combat.minis.list.size() == 1, "mini ICD admits one golem even on Echo")
		var m: Dictionary = g.combat.minis.list[0]
		var saved := Towers.walk(m.nat).size()
		var ctx: Dictionary = g.combat.minis.attack_ctx(subject.tid, m.power)
		check(not ctx.get("echo", false), "mini attacks carry no tower Echo flag")
		rows.append({"case": "mini-admission-" + ("E" if echo else "N"), "events": g.combat.stats.duplicate(true),
			"details": {"spawned": g.combat.minis.spawned.duplicate(true), "life": m.left, "params": m.P.duplicate(true)}})
		# Admission may also carry companion payload; isolate the mini's own newly created status.
		e.st.clear()
		g.combat.stats.clear()
		var hp0: float = e.hp
		g.combat.run_event(m.nat, e, e.tile_pos(), ctx)
		compared.append({"saved_attack_op_count": saved, "damage": hp0 - e.hp, "burn": _snapshot(e, "burn"), "events": g.combat.stats.duplicate(true)})
		_record(g, "mini-attack-from-" + ("E" if echo else "N"), e, hp0,
			{"saved_attack_op_count": saved, "ctx_has_echo": ctx.get("echo", false), "mini_count": g.combat.minis.list.size(), "burn": _snapshot(e, "burn")})
		g.combat.stats.clear()
		hp0 = e.hp
		_advance(g, e, "burn", 2.0)
		_record(g, "mini-burn-from-" + ("E" if echo else "N"), e, hp0, {"seconds": 2})
	# Ignore cosmetic pulse count; real payload and inherited status must be exactly equal.
	for result: Dictionary in compared:
		result.events.erase("graft_burst")
	check(compared[0] == compared[1], "mini attack payload and created burn equal for normal and Echo birth")
