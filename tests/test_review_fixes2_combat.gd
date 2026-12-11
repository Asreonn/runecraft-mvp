extends RefCounted

const CS := preload("res://scripts/combat_statuses.gd")
const Combat := preload("res://scripts/combat.gd")
const Mods := preload("res://scripts/meta/build_mods.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")


func run(g, t) -> void:
	_aura(g, t)
	_freeze(g, t)
	_hops(g, t)
	_quota(g, t)
	_caps(g, t)
	_hive_timeline(g, t)
	V.reset(g)
	t.finish()


func _aura(g, t) -> void:
	V.reset(g)
	var actor: Dictionary = {"tower": -100, "pos": Vector3(12, 0, 12), "bpos": Vector3(12, 0, 12), "left": 5.0, "alive": true}
	g.combat.minis.list.append(actor)
	var aura: Dictionary = {"uid": "trail_aura", "params": {"ally_only": true, "r": 1.0, "dur": 3.0, "mult": 0.5}, "slots": {}}
	CS.apply_aura(g.combat, aura, Vector2(6, 6), g.combat.ctx_new(-100))
	actor.bpos = Vector3(20, 0, 20)
	t.check(is_equal_approx(g.combat.aura_interval(-100, actor.bpos), 0.5), "N01: ally aura follows moving anchor")
	t.check(is_equal_approx(g.combat.aura_interval(-100, Vector3(12, 0, 12)), 1.0), "N01: old aura position no longer grants cadence")
	actor.alive = false
	t.check(is_equal_approx(g.combat.aura_interval(-100, actor.bpos), 1.0), "N01: dead anchor no longer grants cadence")
	# This fixture has no visual node to clean up.
	g.combat.minis.list.clear()
	g.combat.auras.clear()


func _freeze(g, t) -> void:
	V.reset(g)
	var es: Array = V.enemies(g, 2, 6.0, 0.2, 1e6)
	var calls: Array = []
	Combat.register_payload("TrailNova", func(_cb, e, _op, _ctx, _pos): calls.append(e.eid))
	var nova: Dictionary = {"family": "TrailNova", "uid": "trail_nova", "params": {}, "slots": {}}
	var cold: Dictionary = {"family": "ApplyStatus", "uid": "trail_cold", "rune": "ice", "grade": 4, "depth": 0,
		"params": {"status": "cold", "per_hit": 1, "threshold": 1, "freeze": 1.0, "nova_r": 3.0}, "slots": {"nova": [nova]}}
	var prior: float = g.combat.freeze_reapply_immunity_s
	g.combat.freeze_reapply_immunity_s = 1.0
	es[0].frozen_by = cold
	es[0].frozen_until = g.now + 1.0
	g.combat.apply_status(es[0], cold, g.combat.ctx_new(-100))
	t.check(calls.is_empty() and es[1].frozen_by == null, "N05: denied primary freeze launches no nova")
	es[0].frozen_by = null
	es[0].frozen_until = -1.0
	es[1].frozen_by = cold
	es[1].frozen_until = g.now + 1.0
	g.combat.apply_status(es[0], cold, g.combat.ctx_new(-100))
	t.check(calls.is_empty(), "N05: denied neighbor freeze launches no nova payload")
	for e in es:
		e.frozen_by = null
		e.frozen_until = -1.0
	g.combat.apply_status(es[0], cold, g.combat.ctx_new(-100))
	t.check(calls == [es[1].eid], "N05: admitted neighbor receives nova payload exactly once", str(calls))
	g.combat.freeze_reapply_immunity_s = prior
	Combat.unregister_payload("TrailNova")


func _hops(g, t) -> void:
	for family: String in ["ChainTransfer", "Pierce"]:
		V.reset(g)
		g.mods = Mods.empty()
		g.mods.add_entries([{"stat": "v3_chain_pierce_power", "kind": "more", "value": 0.5}])
		var es: Array = V.enemies(g, 4, 6.0, 0.3, 10000.0)
		var origin: Vector3 = es[0].global_position
		for i in es.size():
			es[i].navigation = null
			es[i].global_position = origin + Vector3(float(i) * 0.8, 0, 0)
		var damage: Dictionary = {"family": "Damage", "uid": "trail_damage", "rune": "electric", "grade": 3, "depth": 0,
			"params": {"amount": 100.0, "element": "electric"}, "slots": {}}
		var prop: Dictionary = {"family": family, "uid": "trail_prop", "rune": "electric", "grade": 3, "depth": 0,
			"params": {"hops": 3, "n": 3, "power": 0.5, "range": 3.0, "directional": true}, "slots": {}}
		var ctx: Dictionary = g.combat.ctx_new(-100)
		ctx.dir = Vector2.RIGHT
		g.combat.run_event([damage, prop], es[0], es[0].tile_pos(), ctx)
		for k in range(1, 4):
			t.check(is_equal_approx(10000.0 - float(es[k].hp), 100.0 * pow(0.5, k) * 1.5), "N03/N11: %s hop %d applies shared multiplier once" % [family, k], str(10000.0 - float(es[k].hp)))
	g.sync_build()
	V.reset(g)
	g.mods = Mods.empty()
	g.mods.add_entries([{"stat": "threshold_reduce", "kind": "flat", "value": 2}, {"stat": "v3_rupture_threshold_mult", "kind": "more", "value": -0.25}])
	var es: Array = V.enemies(g, 1, 6.0, 0.3, 10000.0)
	var counter: Dictionary = {"family": "ThresholdCounter", "uid": "trail_counter", "rune": "blood", "grade": 4, "depth": 0,
		"params": {"threshold": 6, "counter_kind": "rupture", "burst": 10.0, "element": "blood"}, "slots": {}}
	for i in 3:
		CS.threshold_counter(g.combat, es[0], counter, g.combat.ctx_new(-100))
		t.check(int(g.combat.stats.get("threshold.counter", 0)) == (1 if i == 2 else 0), "N04: threshold flat reduction precedes multiplier at contact %d" % (i + 1))
	g.sync_build()


func _quota(g, t) -> void:
	V.reset(g)
	g.artifacts.add("L03")
	var es: Array = V.enemies(g, 1, 6.0, 0.3, 1e6)
	var hive: Dictionary = {"family": "SummonHive", "uid": "trail_hive", "rune": "hive", "grade": 3, "depth": 0,
		"params": {"beetles": 2, "life": 5.0}, "slots": {}}
	for row: Array in [[18, 2, true], [18, 3, false], [24, 1, false]]:
		g.combat.minis.list.clear()
		for i in int(row[0]):
			g.combat.minis.list.append({"tower": -100, "children": []})
		hive.params.beetles = int(row[1])
		var admitted: bool = g.combat.minis.spawn(hive, es[0], es[0].tile_pos(), g.combat.ctx_new(-100))
		t.check(admitted == bool(row[2]) and g.combat.minis.active_units(-100) <= 24, "N06: full hive child reservation at %d occupied, %d beetles" % [row[0], row[1]])
		# Remove fixture rows before cleaning actual spawned visuals.
		g.combat.minis.list = g.combat.minis.list.filter(func(m): return m.has("node"))
		g.combat.minis.clear()
	g.artifacts.remove("L03")


func _caps(g, t) -> void:
	var inner: Dictionary = {"rune": "mana", "grade": 2, "grafts": {"mana_hit": [{"rune": "mana", "grade": 1, "grafts": {}}]}}
	var outer: Dictionary = {"rune": "mana", "grade": 5, "grafts": {"mana_hit": [{"rune": "mana", "grade": 3, "grafts": {}}]},
		"root_replacement": {"rune": "mana", "grade": 4, "grafts": {}, "root_replacement": inner}}
	var caps: Array = []
	g.economy._mana_caps(outer, caps)
	caps.sort()
	var expected: Array = [g.economy._cap(1), g.economy._cap(2), g.economy._cap(3)]
	expected.sort()
	t.check(caps == expected, "N08: terminal effective root plus grafts from all layers determine mana caps", str(caps))
	inner.root_replacement = outer
	caps.clear()
	g.economy._mana_caps(outer, caps)
	t.check(caps.is_empty(), "N08: invalid replacement cycle terminates without adding capacities")
	inner.erase("root_replacement")


func _hive_timeline(g, t) -> void:
	V.reset(g)
	var tw = t.build(g)
	if tw == null:
		return
	g.mods = Mods.empty()
	g.mods.add_entries([{"stat": "v3_hive_beetles_add", "kind": "flat", "value": 2}])
	tw.set_rune({"rune": "hive", "grade": 1, "grafts": {}})
	g._spawn("normal")
	var e = g.enemies.back()
	e.position = tw.position + Vector3(0, 0, 2)
	e.hp = 1e6
	e.max_hp = 1e6
	e.base_speed = 0.0
	V.reveal(g, e.cell(), 5.0)
	tw.timer = 0.0
	tw._hive(0.01)
	t.check(tw.entity != null and tw.beetles.size() == int(tw.summon.params.get("initial_beetles", 1)), "N07: hive bonuses do not inflate initial beetles")
	if tw.entity != null:
		tw.entity.spawn = 0.0
		tw._hive(0.01)
		t.check(tw.beetles.size() > int(tw.summon.params.get("initial_beetles", 1)), "N07: bonus beetles arrive on later spawning clock")
	tw.cleanup()
	g.sync_build()
