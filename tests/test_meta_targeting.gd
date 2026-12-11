extends RefCounted
## F7 (2026-11-20): targeting policies (Grace DT15) + Specialization U06 / U09 / U11.
## A tower keeps its target while it stays in range; a NEW target follows the tower's policy (first / last / strongest /
## weakest). Without DT15 every tower stays "first". U09 sets new towers by distance to the castle, U06 a run default,
## U11 changes every tower once per build phase. Policies are saved per tower; the Python twin picks the same enemy.

const Targeting := preload("res://scripts/targeting.gd")
const Unlocks := preload("res://scripts/unlocks.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")
const Account := preload("res://scripts/meta/account.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")


## Road position closest to the tower, so enemies there are inside its range.
func _near_s(g, tower) -> float:
	var best := 0.0
	var bd := 1e9
	var s := 0.0
	var len: float = g.wb.curve.get_baked_length() * 0.5
	while s <= len:
		var d: float = (g.path_point(s) - tower.global_position).length()
		if d < bd: bd = d; best = s
		s += 0.25
	return best


func _tw(game, tid: int) -> Array:
	if game == null:
		return []
	return game.towers.filter(func(x): return x.tid == tid)


func run(g, t) -> void:
	t.context = "meta_targeting/choose"
	g = await t.fresh_game()
	var tower = t.build(g)
	if tower == null:
		t.finish(); return
	V.reset(g)
	var s0 := _near_s(g, tower)
	var es: Array = V.enemies(g, 3, s0 - 0.5, 0.5)                   # s: es[0] rear … es[2] front
	es[0].hp = 500.0; es[1].hp = 90.0; es[2].hp = 300.0
	var tg: Array = tower.in_range()
	t.check(tg.size() == 3 and tg[0] == es[2], "three enemies in range, road order front first", str(tg.size()))
	t.check(Targeting.choose(tg, "first") == es[2] and Targeting.choose(tg, "last") == es[0], "first = furthest along, last = least far")
	t.check(Targeting.choose(tg, "strongest") == es[0] and Targeting.choose(tg, "weakest") == es[1], "strongest = most HP, weakest = least HP")

	t.context = "meta_targeting/lock"
	g.unlocks = Unlocks.starting()
	g.spec_fx = SpecEffects.new()
	t.check(not g.policies_open() and not g.set_tower_policy(tower, "last") and tower.target_policy == "first", "without Grace DT15 the selector is closed and towers stay 'first'")
	t.check(g.unlocks.apply_effect("unlock.flag:targeting_policies") and g.policies_open(), "DT15's effect opens the selector")
	var acc = Account.memory()
	preload("res://scripts/meta/progression.gd").settle(acc, "tgt", 100000, "lost")
	var r15: Dictionary = preload("res://scripts/meta/tree_engine.gd").grace_purchase(acc, "GF_targeting")
	t.check(bool(r15.get("ok", false)) and bool(Unlocks.from_account(acc).flag("targeting_policies")) and Unlocks.from_account(acc).feature("targeting"), "Grace Targeting Orders gives a new run the selector", str(r15))

	t.context = "meta_targeting/pick"
	tower.target = null
	t.check(tower.pick() == es[2], "'first' picks the front enemy")
	t.check(g.set_tower_policy(tower, "weakest") and tower.target == null and tower.pick() == es[1], "changing the policy re-picks: 'weakest'")
	es[1].hp = 1000.0
	t.check(tower.pick() == es[1], "sticky: the current target stays while in range even when it is no longer the weakest")
	var c0: float = float(g.combat.stats.get("target.pick.last", 0))
	g.set_tower_policy(tower, "last")
	t.check(tower.pick() == es[0] and float(g.combat.stats.get("target.pick.last", 0)) == c0 + 1.0, "'last' picks the rear enemy and the combat log counts it")

	t.context = "meta_targeting/save"
	var blob: Dictionary = JSON.parse_string(JSON.stringify(g.saves.serialize()))
	var row: Dictionary = (blob.towers as Array).filter(func(r): return int(r.serial) == tower.tid)[0]
	t.check(str(row.get("policy", "")) == "last", "the policy is saved with the tower")
	var tid: int = tower.tid
	# restore is the load path of a freshly started game (it does not clear towers of a running one)
	var g2 = await t.fresh_game()
	t.check(g2.restore(blob.duplicate(true)) and _tw(g2, tid).size() == 1 and _tw(g2, tid)[0].target_policy == "last", "…and restored", str(_tw(g2, tid).map(func(x): return x.target_policy)))
	var old_blob: Dictionary = blob.duplicate(true)
	for r in old_blob.towers: r.erase("policy")
	g2 = await t.fresh_game()
	t.check(g2.restore(old_blob) and _tw(g2, tid).size() == 1 and _tw(g2, tid)[0].target_policy == "first", "an older tower without a policy loads as 'first'", str(_tw(g2, tid).map(func(x): return x.target_policy)))
	var spec_blob: Dictionary = blob.duplicate(true)
	spec_blob.unlocks["spec_build"] = {"profile_id": "p", "oath_id": "oath_tower", "active_node_ids": ["U02", "U00", "U06"]}
	g2 = await t.fresh_game()
	t.check(g2.restore(spec_blob) and g2.spec_fx.has("target.run_default") and not g2.spec_fx.has("target.two_lines"), "a loaded run rebuilds its Specialization effects from the saved build")

	t.context = "meta_targeting/spec"
	g = await t.fresh_game()
	g.unlocks.apply_effect("unlock.flag:targeting_policies")
	var cells: Array = g.wb.buildable.keys()
	var dist := func(c): var w: Vector3 = g.cell_world(c) - g.wb.castle_pos; return Vector2(w.x, w.z).length() * 0.5
	cells.sort_custom(func(a, b): return dist.call(a) < dist.call(b))
	var near_c: Vector2i = cells[0]
	var far_c: Vector2i = cells[-1]
	g.spec_fx = SpecEffects.new()
	t.check(g.new_tower_policy(far_c) == "first" and not g.set_run_policy("weakest"), "no Specialization: new towers 'first', no run default")
	g.spec_fx = SpecEffects.with({"target.run_default": {}})
	t.check(g.set_run_policy("strongest") and g.new_tower_policy(far_c) == "strongest", "U06: the run default applies to new towers")
	var placed = g.place_tower(near_c, 0)
	t.check(placed.target_policy == "strongest", "U06: a tower built afterwards starts with it")
	g.spec_fx = SpecEffects.with({"target.two_lines": {}})
	var inner := float(g.spec_fx.p("target.two_lines", "inner_tiles", 4.0))
	t.check(dist.call(near_c) <= inner and g.new_tower_policy(near_c) == "first" and dist.call(far_c) > inner and g.new_tower_policy(far_c) == "last", "U09: inner line (≤%d tiles) 'first', outer line 'last'" % int(inner))
	g.spec_fx = SpecEffects.new()
	t.check(not g.bulk_policy_ready() and not g.bulk_set_policy("weakest"), "no U11: no bulk change")
	g.spec_fx = SpecEffects.with({"target.bulk_change": {}})
	var second = g.place_tower(far_c, 0)
	g.wave_state = "fighting"
	t.check(not g.bulk_set_policy("weakest"), "U11: not while a wave is running")
	g.wave_state = "countdown"
	t.check(g.bulk_set_policy("weakest") and g.towers.all(func(x): return x.target_policy == "weakest"), "U11: between waves every tower changes at once")
	t.check(not g.bulk_set_policy("last") and second.target_policy == "weakest", "U11: once per build phase")
	g.wave += 1
	t.check(g.bulk_policy_ready(), "U11: ready again in the next build phase")

	await _priority(t)
	await _bolts(t)

	t.context = "meta_targeting/registry"
	for eff in ["target.run_default", "target.two_lines", "target.bulk_change", "tower.site_plan", "tower.first_threat", "tower.long_aim", "tower.no_empty_shot"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready (the profile may activate it)" % eff)
	t.finish()


## UT13 first threat + UT01 site plan.
func _priority(t) -> void:
	t.context = "meta_targeting/priority"
	var g = await t.fresh_game()
	var tower = t.build(g)
	V.reset(g)
	var es: Array = V.enemies(g, 3, _near_s(g, tower) - 0.5, 0.5)    # es[0] rear … es[2] front
	g.spec_fx = SpecEffects.with({"tower.first_threat": {}})
	t.check(tower.pick() == es[2] and int(g.combat.stats.get("target.first_threat", 0)) == 0, "UT13: no elite → the normal choice")
	tower.target = null
	es[0].kind = "mage"
	t.check(tower.pick() == es[0] and int(g.combat.stats.get("target.first_threat", 0)) == 1, "UT13: the wave's first elite in range is focused")
	g.now += float(g.spec_fx.p("tower.first_threat", "focus_s", 2.0)) + 0.1
	tower.target = null
	t.check(tower.pick() == es[2], "UT13: after focus_s the tower chooses by its own rule again")
	es[1].kind = "shielded"
	tower.target = null
	t.check(tower.pick() == es[2] and int(g.combat.stats.get("target.first_threat", 0)) == 1, "UT13: once per wave")
	g.wave += 1
	tower.target = null
	t.check(tower.pick() == es[1] and int(g.combat.stats.get("target.first_threat", 0)) == 2, "UT13: the next wave's first elite triggers again")
	es[0].kind = "normal"; es[1].kind = "normal"
	g.spec_fx = SpecEffects.with({"tower.site_plan": {}})
	es[0].kind = "boss"
	tower.target = es[2]
	g.campaign.run["first_tower_tid"] = tower.tid + 100
	t.check(tower.pick() == es[2], "UT01: another tower keeps its target")
	g.campaign.run["first_tower_tid"] = tower.tid
	t.check(tower.pick() == es[0] and int(g.combat.stats.get("target.site_plan", 0)) == 1, "UT01: the run's first tower takes the boss in range")
	var g2 = await t.fresh_game()
	var first = t.build(g2)
	t.check(int(g2.campaign.run.get("first_tower_tid", -1)) == first.tid, "the run remembers its first tower")


## UT06 long aim + UT10 no empty shot (projectile flight exists only in the runtime; no Python twin).
func _bolts(t) -> void:
	t.context = "meta_targeting/bolts"
	var g = await t.fresh_game()
	var tower = t.build(g)
	tower.set_rune(g.rl.parse("fire1"))
	V.reset(g)
	g.paused = false                              # bolts only fly while the game runs (frames are stepped by hand below)
	var es: Array = V.enemies(g, 3, _near_s(g, tower) - 0.5, 0.5)
	var hp0: Array = es.map(func(e): return e.hp)
	# L4 (30 Nov): bolts land from the combat scheduler in simulation time; the VFX bolt is display only.
	var fly := func():
		for i in 40:
			g.now += 0.05
			g.combat.step_scheduled(0.05)
			g.vfx._process(0.05)
	g.spec_fx = SpecEffects.new()
	tower._fire(es[2]); es[2].alive = false
	fly.call()
	t.check(es[0].hp == hp0[0] and es[1].hp == hp0[1], "without UT06 a bolt whose target died fizzles")
	es[2].alive = true
	g.spec_fx = SpecEffects.with({"tower.long_aim": {}})
	tower._fire(es[2]); es[2].alive = false
	fly.call()
	t.check(int(g.combat.stats.get("target.long_aim", 0)) == 1 and (es[0].hp < hp0[0] or es[1].hp < hp0[1]), "UT06: it flies on to a new target in range")
	es[2].alive = true
	hp0 = es.map(func(e): return e.hp)
	es[2].base_speed = 60.0                       # will be far out of range when the bolt lands
	es[2].speed_cap = 100.0                       # (the normal speed cap would hold it to ~3.5 tiles/s)
	t.check(not tower._in_range_at_impact(es[2]) and tower._in_range_at_impact(es[1]), "impact prediction: the fast front enemy leaves the range, the others do not")
	g.spec_fx = SpecEffects.new()
	tower._fire(es[2])
	fly.call()
	t.check(es[2].hp < hp0[2], "without UT10 the tower shoots the leaving target")
	hp0 = es.map(func(e): return e.hp)
	g.spec_fx = SpecEffects.with({"tower.no_empty_shot": {}})
	tower._fire(es[2])
	fly.call()
	t.check(int(g.combat.stats.get("target.no_empty_shot", 0)) == 1 and es[2].hp == hp0[2] and (es[0].hp < hp0[0] or es[1].hp < hp0[1]), "UT10: it shoots one that stays in range instead")
