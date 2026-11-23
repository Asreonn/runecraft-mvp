extends RefCounted
## F7 (2026-11-20): Specialization poison nodes — Python twin tests/python/test_meta_poison.py (combat cases).
##   UP01 poison targeting rules near_threshold / fresh (offered only to a poison tower) · UP03 inspector shows stacks per
##   source tower · UP05 mark at threshold−1 · UP06 death passes half the stacks (min 1) to the nearest enemy · UP07 at the
##   cap +1 intensity instead of a lost stack (max +2) · UP08 ledger keeps poison tick vs application damage apart (rows
##   shown with the node) · UP09 tick grafts once per target per 0.5 s, ×1.2 · UP10 death passes the full stacks to the 2
##   nearest, poison ticks ×0.8. Copies never spread again.

const V := preload("res://scripts/dev/vnext_validation.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")
const Targeting := preload("res://scripts/targeting.gd")

var g
var tower


func _setup(t, recipe: String, fx: Array, n := 4) -> Array:
	g = await t.fresh_game()
	tower = t.build(g)
	tower.set_rune(g.rl.parse(recipe))
	V.reset(g)
	var on := {}
	for k in fx: on[k] = {}
	g.spec_fx = SpecEffects.with(on)
	return V.enemies(g, n, 8.0, 0.4, 1e6)


func _hit(e, times := 1) -> void:
	for i in times:
		g.combat.run_event(tower.hit_ops, e, e.tile_pos(), tower.root_ctx())


func _poison(e) -> Array:
	for k in e.st:
		if str(k).begins_with("poison|"): return [str(k), e.st[k]]
	return ["", null]


func _st(k: String) -> int:
	return int(g.combat.stats.get(k, 0))


func run(_g, t) -> void:
	t.context = "meta_poison/UP07"
	var es: Array = await _setup(t, "poison3", [])
	_hit(es[0], 8)
	t.check(int(_poison(es[0])[1].int) == 1, "without UP07 extra applications at the cap are spent")
	es = await _setup(t, "poison3", ["poison.intensify"])
	_hit(es[0], 8)
	t.check(int(_poison(es[0])[1].int) == 3 and _st("poison.intensify") == 2 and _st("dot.capped") > 0, "UP07: +1 intensity per capped application, at most +2")

	t.context = "meta_poison/UP05"
	es = await _setup(t, "poison3", ["poison.threshold_mark"])
	_hit(es[0])
	var cap: int = g.combat.dot_max_stacks(_poison(es[0])[1].op.params)
	_hit(es[0], cap - 2)
	t.check(int(_poison(es[0])[1].stacks) == cap - 1 and _st("poison.threshold_mark") == 1 and bool(es[0].get_meta("poison_marked", false)), "UP05: marked at threshold−1")

	t.context = "meta_poison/UP01"
	es = await _setup(t, "poison3", [])
	_hit(es[0], 1)
	_hit(es[1], 3)
	var order: Array = es.duplicate()
	order.sort_custom(func(a, b): return a.s > b.s if a.s != b.s else a.eid < b.eid)
	t.check(Targeting.choose(order, "near_threshold") == es[1], "UP01: near_threshold picks the most stacks still below the cap")
	t.check(int(Targeting.poison_state(Targeting.choose(order, "fresh"))[0]) == 0, "UP01: fresh picks an unpoisoned enemy")
	g.unlocks.apply_effect("unlock.flag:targeting_policies")
	t.check(not "near_threshold" in g.tower_policies(tower) and not g.set_tower_policy(tower, "fresh"), "without UP01 the poison rules are not offered")
	g.spec_fx = SpecEffects.with({"target.poison_modes": {}})
	t.check("near_threshold" in g.tower_policies(tower) and g.set_tower_policy(tower, "fresh"), "UP01: a poison tower may use them")
	var other = await _setup(t, "fire3", [])
	g.spec_fx = SpecEffects.with({"target.poison_modes": {}})
	t.check(not "fresh" in g.tower_policies(tower), "UP01: a tower without poison is not offered them")

	t.context = "meta_poison/UP09"
	var drops := {}
	for k in [["tick", "poison3", []], ["plain", "poison3{poison_tick:[fire2:fire_hit]}", []], ["clock", "poison3{poison_tick:[fire2:fire_hit]}", ["poison.clock"]]]:
		es = await _setup(t, str(k[1]), k[2])
		_hit(es[0])
		var pv: Array = _poison(es[0])
		var d: Array = []
		for i in 2:
			var hp: float = es[0].hp
			g.combat._dot_tick(es[0], pv[0], pv[1])
			d.append(hp - es[0].hp)
		drops[k[0]] = d
	var tk: float = drops.tick[0]
	t.check(absf(drops.clock[1] - tk) < 1e-6 and absf((drops.clock[0] - tk) / (drops.plain[0] - tk) - 1.2) < 1e-6, "UP09: one graft per 0.5 s, at ×1.2", str(drops))

	t.context = "meta_poison/UP06"
	es = await _setup(t, "poison3", ["poison.contagious_end"])
	_hit(es[0], 4)
	var st0: int = int(_poison(es[0])[1].stacks)
	g.combat.kill(es[0], tower.root_ctx())
	var got: Array = _poison(es[1])
	t.check(got[1] != null and int(got[1].stacks) == maxi(1, st0 / 2) and bool(got[1].get("no_spread", false)), "UP06: half the stacks go to the nearest enemy")
	g.combat.kill(es[1], tower.root_ctx())
	t.check(_st("poison.contagious_end") == 1, "UP06: the copy never spreads again")

	t.context = "meta_poison/UP10"
	es = await _setup(t, "poison3", ["poison.plague"])
	_hit(es[1], 3)
	var st1: int = int(_poison(es[1])[1].stacks)
	g.combat.kill(es[1], tower.root_ctx())
	var infected: Array = es.filter(func(e): return e != es[1] and _poison(e)[1] != null)
	t.check(infected.size() == 2 and infected.all(func(e): return int(_poison(e)[1].stacks) == st1) and _st("poison.plague") == 2, "UP10: full stacks to the 2 nearest")
	var dm := {}
	for on in [false, true]:
		es = await _setup(t, "poison3", ["poison.plague"] if on else [])
		_hit(es[0])
		var pv: Array = _poison(es[0])
		var hp: float = es[0].hp
		g.combat._dot_tick(es[0], pv[0], pv[1])
		dm[on] = hp - es[0].hp
	t.check(absf(dm[true] / dm[false] - 0.8) < 1e-6, "UP10: poison ticks ×0.8")

	t.context = "meta_poison/UP08"
	es = await _setup(t, "poison3", ["poison.split_rows"])
	_hit(es[0])
	var pv2: Array = _poison(es[0])
	g.combat._dot_tick(es[0], pv2[0], pv2[1])
	g.combat.deal(es[0], 10.0, "poison", tower.root_ctx())
	var row: Dictionary = g.damage_ledger.row(tower.tid, "wave")
	t.check(float(row.get("poison_tick", 0.0)) > 0.0 and float(row.get("poison_hit", 0.0)) > 0.0, "UP08: the ledger keeps tick and application damage apart", str([row.get("poison_tick"), row.get("poison_hit")]))

	t.context = "meta_poison/UP03"
	es = await _setup(t, "poison3", [])
	_hit(es[0], 2)
	var insp = g.hud.get("camp_inspector") if g.hud != null else null
	var lines: Array = []
	if insp != null and insp.has_method("_extra_lines"):
		lines = insp._extra_lines(es[0])
		t.check(not lines.any(func(l): return str(l).find("×2") >= 0), "no UP03: no per-source poison line")
		g.spec_fx = SpecEffects.with({"poison.source_view": {}})
		lines = insp._extra_lines(es[0])
		t.check(lines.any(func(l): return str(l).find("×2") >= 0), "UP03: the inspector lists poison stacks per source tower", str(lines))
	else:
		t.check(false, "camp inspector reachable from the HUD")

	for eff in ["target.poison_modes", "poison.source_view", "poison.threshold_mark", "poison.contagious_end", "poison.intensify", "poison.split_rows", "poison.clock", "poison.plague"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()
