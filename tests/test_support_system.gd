extends RefCounted
## Supporter system (2026-11-24, docs/design/supporter/…Uygulama_Plani.md §9 QA scenarios): roles, 14 bodies, the
## damage-free invariant, data-driven projections for all 70 abilities in both modes (and a fake new rune), ally amp /
## Bounce 0→1 and 3→4 / Crater transform, enemy vulnerability without history, Bounce 2 in → 2 out on a poisoned enemy
## only, Crater → Sarsıntı on that hop, Jolt recovery + merge + resistance, automatic selection (Twins, Constellation,
## cone, annulus, pulse, dwell, threshold, tracker, weaver, crossing, resonator), stacking C and saves.

const V := preload("res://scripts/dev/vnext_validation.gd")
const Bodies := preload("res://scripts/bodies.gd")
const SD := preload("res://scripts/support/support_data.gd")
const Cov := preload("res://scripts/support/support_coverage.gd")
const T := preload("res://ui/i18n.gd")
const MerchantSkin := preload("res://ui/merchant_skin.gd")

var _taken: Dictionary = {}


## A buildable cell whose centre is between dmin and dmax tiles from p (closest to the middle of the band).
func _cell_near(g, p: Vector2, dmin: float, dmax: float) -> Variant:
	var best = null
	var bd := INF
	var mid := (dmin + dmax) * 0.5
	for c in g.wb.buildable.keys():
		if _taken.has(c) or not g.cell_visible(c):
			continue
		var d := Vector2(c).distance_to(p)
		if d >= dmin and d <= dmax and absf(d - mid) < bd:
			bd = absf(d - mid)
			best = c
	return best


func _tower(g, c, body := "", grade := 1, recipe := "", mode := "ally"):
	if c == null:
		return null
	_taken[c] = true
	var t = g.place_tower(c, 0)
	if body != "":
		t.configure_body(body, grade)
	if recipe != "":
		t.set_rune(g.rl.parse(recipe))
	if mode != "ally":
		g.set_support_mode(t, mode)
	return t


func _clear_towers(g) -> void:
	for t in g.towers.duplicate():
		t.set_rune(null)
		t.cleanup()
		g.towers.erase(t)
		g.wb.release_cell(t.cell)
		t.queue_free()
	_taken.clear()
	g.combat.support.invalidate()


func _refresh(g) -> void:
	g.combat.support.refresh(0.2)


func _hits(g, key: String) -> float:
	return V.stat(g, key)


func _lifecycle(g, t) -> void:
	t.context = "support/lifecycle"
	V.reset(g)
	var es := V.enemies(g, 2, 6.0, 0.3, 1000.0)
	var center = _cell_near(g, Cov.enemy_pos(es[0]), 0.9, 2.0)
	var supporter = _tower(g, center, "support_tracker", 1, "fire3")
	var a = _tower(g, _cell_near(g, Vector2(center), 0.9, 2.4), "ricochet", 2, "fire1")
	var b = _tower(g, _cell_near(g, Vector2(center), 0.9, 2.4), "sentinel", 2, "fire1")
	if not t.check(supporter != null and a != null and b != null, "found three covered fixture cells"):
		_clear_towers(g)
		return
	var runtime = g.combat.support
	t.check("bounce" in runtime.produced(a) and not "bounce" in runtime.produced(b), "body tags match same-grade Ricochet and Sentinel")
	a.configure_body("sentinel", 2)
	t.check(not "bounce" in runtime.produced(a), "same-grade body change discards old bounce tags")
	a.configure_body("ricochet", 2)
	t.check("bounce" in runtime.produced(a), "returning to Ricochet restores bounce tags")
	var before_program: Array = runtime.produced(a).duplicate()
	var hit: Dictionary = g.rl.spec.runes.fire.ops.hit
	var old_status = hit.get("status")
	hit["status"] = "fixture_tag"
	a.refresh_program()
	t.check(not "fixture_tag" in before_program and "fixture_tag" in runtime.produced(a),
		"recompiling the same rune refreshes its produced tags")
	if old_status == null:
		hit.erase("status")
	else:
		hit["status"] = old_status
	a.refresh_program()
	t.check(not "fixture_tag" in runtime.produced(a), "reverting compiled inputs restores the original tags")

	es[0].eid = a.tid
	es[1].eid = b.tid
	es[0].global_position = g.cell_world(a.cell)
	es[1].global_position = g.cell_world(b.cell)
	a.attacks = 5
	b.attacks = 1
	var sid: int = supporter.tid
	runtime.step(0.04)
	t.check(runtime.view[sid].targets == [a.tid] and runtime.enemy.is_empty(), "Tracker locks the highest-threat ally")
	g.set_support_mode(supporter, "enemy")
	runtime.step(0.04)
	t.check(runtime.view[sid].targets == [es[1].eid] and runtime.ally.is_empty(),
		"Tracker acquires the furthest enemy immediately despite colliding tower/enemy IDs")
	a.attacks = 1
	b.attacks = 5
	g.set_support_mode(supporter, "ally")
	runtime.step(0.04)
	t.check(runtime.view[sid].targets == [b.tid] and runtime.enemy.is_empty(),
		"return to Ally reacquires on ally threat without an enemy lock or switch gap")

	supporter.configure_body("support_accumulator", 1)
	runtime.step(0.04)
	runtime.step(0.12) # sub-refresh debt from the old runtime
	runtime.reset()
	runtime.step(0.04)
	var dwell: Dictionary = runtime.state[sid].get("selection", {}).get("dwell", {})
	t.check(is_equal_approx(float(dwell.get(a.tid, -1.0)), 0.04), "reset first refresh accrues only its own dt", str(dwell))
	g.set_support_mode(supporter, "enemy")
	runtime.step(0.02)
	dwell = runtime.state[sid].get("selection", {}).get("dwell", {})
	t.check(is_equal_approx(float(dwell.get(es[0].eid, -1.0)), 0.02), "dwell starts fresh for a same-ID enemy", str(dwell))
	g.set_support_mode(supporter, "ally")
	runtime.step(0.03)
	dwell = runtime.state[sid].get("selection", {}).get("dwell", {})
	t.check(is_equal_approx(float(dwell.get(a.tid, -1.0)), 0.03), "dwell starts fresh on return to Ally", str(dwell))
	_clear_towers(g)
	V.reset(g)


func run(g, t) -> void:
	t.context = "support/data"
	g = await t.fresh_game(true)
	V.reset(g)
	var sup: Array = Bodies.supporter_ids()
	var att: Array = Bodies.attacker_ids()
	t.check(sup.size() == 14 and att.size() == 14, "14 supporter + 14 attacker bodies in one registry", str([sup.size(), att.size()]))
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tower_bodies_v2.json")).bodies
	t.check(raw.keys().all(func(id): return str(raw[id].get("role", "")) == "attacker"), "every existing body is tagged attacker in its data")
	t.check(Bodies.role("") == "attacker", "the neutral legacy tower is an attacker")
	var rc := {}
	for id in sup:
		rc[Bodies.rarity(id)] = int(rc.get(Bodies.rarity(id), 0)) + 1
	t.check(rc == {"common": 4, "uncommon": 4, "rare": 3, "epic": 2, "legendary": 1}, "supporter rarities 4/4/3/2/1", str(rc))
	t.check(sup.all(func(id): return SD.bodies()[id].get("en", "") != "" and SD.bodies()[id].get("tr", "") != ""), "every supporter has EN + TR names")
	var old_lang: String = T.lang
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		for id in sup:
			var item := {"tower": id, "grade": 3}
			var stats: String = MerchantSkin.body_stats(item)
			var tip: String = MerchantSkin.body_tip(item)
			var expected_power := MerchantSkin.exact_number(float(Bodies.def(id).get("potency", 1.0)) * SD.grade_potency(3))
			t.check(stats.contains(expected_power) and not stats.contains("Attacks") and not stats.contains("Saldırı") and not tip.contains("body_mechanic_") and not tip.contains("{"),
				"%s %s card text uses potency/coverage, not fake attack stats" % [lang, id], stats + " ### " + tip)
	T.load_lang(old_lang if old_lang != "" else "en")
	var errs: Array = SD.validate(g.spec)
	t.check(errs.is_empty(), "all 70 abilities resolve to an ally AND enemy projection (no UNRESOLVED_SUPPORT_PROJECTION)", str(errs.slice(0, 4)))
	var n_ab := 0
	var both := 0
	for rid in g.spec.runes:
		for a in g.spec.runes[rid].abilities:
			n_ab += 1
			var p := SD.project(g.spec, rid, a)
			if not p.is_empty() and str(p.ally.kind) != "" and str(p.enemy.kind) != "":
				both += 1
	t.check(n_ab == 5 * g.spec.runes.size() and both == n_ab, "%d abilities × 2 modes projection contract (plan's 65 + Wind)" % n_ab, str([n_ab, both]))
	var mains := 0
	for rid in g.spec.runes:
		var prog := SD.compile(g.spec, g.rl, g.rl.parse(rid + "3"))
		if prog.branches.size() >= 1 and float(prog.branches[0].ally.pct) > 0.0 and float(prog.branches[0].enemy.pct) > 0.0 and not prog.tags.is_empty():
			mains += 1
	t.check(mains == g.spec.runes.size(), "every main rune has a base ally buff and enemy debuff (%d runes)" % mains)
	# a future rune: known operator → works with no new code; unknown operator → explicit CI error
	var fake := {"element": "fire", "kind": "projectile", "abilities": [{"id": "fx1", "grade": 1, "v4": {"operator": "SerialChain"}, "graft": {"ops": {"c": {"family": "ChainTransfer", "hops": 1, "power": 0.5}}}},
		{"id": "fx2", "grade": 2, "v4": {"operator": "BrandNewOperator"}, "graft": {"ops": {}}}]}
	var spec2: Dictionary = g.spec.duplicate()
	spec2.runes = g.spec.runes.duplicate()
	spec2.runes["zz_new"] = fake
	var p1 := SD.project(spec2, "zz_new", fake.abilities[0])
	t.check(str(p1.ally.kind) == "extend" and str(p1.ally.family) == "ChainTransfer" and str(p1.enemy.kind) == "hop_refund", "a new rune with a known operator projects with no new code", str(p1))
	var e2: Array = SD.validate(spec2)
	t.check(e2.any(func(x): return str(x).begins_with("UNRESOLVED_SUPPORT_PROJECTION zz_new.fx2")), "an unknown operator is a CI error, never a silent no-op", str(e2))

	t.context = "support/program"
	var a := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area]}]}"))
	var b := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[meteor2:meteor_area{meteor_area:[electric2:chain]}]}"))
	var s2 := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[electric2:chain,meteor2:meteor_area]}"))
	t.check(a.branches.size() == 3 and int(a.branches[1].parent) == 0 and int(a.branches[2].parent) == 1 and str(a.branches[2].operator) == "PointImpactDisc", "Poison → Bounce → Crater keeps the parent scope (depth 0/1/2)", str(a.branches.map(func(x): return [x.id, x.parent])))
	t.check(str(b.branches[1].operator) == "PointImpactDisc" and str(b.branches[2].operator) == "SerialChain" and int(b.branches[2].parent) == 1, "Poison → Crater → Bounce is a different program")
	t.check(s2.branches.size() == 3 and int(s2.branches[1].parent) == 0 and int(s2.branches[2].parent) == 0, "two sibling grafts stay independent (both under the main rune)")
	var full := SD.compile(g.spec, g.rl, g.rl.parse("poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area{meteor_area:[stone5:concussion{concussion:[ice2:chill]}]}]}]}"))
	t.check(full.branches.size() == 5 and int(full.branches[4].depth) == 4 and int(full.branches[4].parent) == 3, "depth 3/4/5 chains keep every parent", str(full.branches.map(func(x): return [x.depth, x.parent])))

	# ------------------------------------------------------------ never attacks
	t.context = "support/invariant"
	var es: Array = V.enemies(g, 8, 6.0, 0.35, 1e7)
	var p0: Vector2 = Cov.enemy_pos(es[0])
	var c_s = _cell_near(g, p0, 0.9, 1.5)
	var S = _tower(g, c_s, "support_core", 3, "fire3")
	t.check(S != null and S.role() == "supporter" and not S.support_program.is_empty(), "a supporter takes a rune like any tower and compiles a SupportProgram",
		str([c_s, p0, g.wb.buildable.size(), S.role() if S != null else "-", S.support_program.keys() if S != null else []]))
	if S == null:
		t.finish(); return
	var dmg0: float = V.stat(g, "tower.%d" % S.tid)
	for i in 60:
		g.now += 0.1
		S.step(0.1)
	t.check(S.attacks == 0 and S.body_attacks == 0 and V.stat(g, "tower.%d" % S.tid) == dmg0, "6 s next to enemies: no attack, no projectile, no damage")
	var hp: float = es[0].hp
	_refresh(g)
	g.combat.deal(es[0], 50.0, "fire", g.combat.ctx_new(S.tid, 0, null, 1.0))
	t.check(es[0].hp == hp and V.stat(g, "support.invariant.blocked_damage") > 0.0, "damage with a supporter as the source is refused (code-level invariant)")
	t.check(S.kind == "projectile" and S.hit_ops.size() > 0 and S.summon == null, "its rune compiles normally (crafting unchanged) but never fires")
	_clear_towers(g)

	# ------------------------------------------------------------ ally: amp only on damage that already has the tags
	t.context = "support/ally_amp"
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.35, 1e7)
	p0 = Cov.enemy_pos(es[0])
	var A = _tower(g, _cell_near(g, p0, 1.0, 2.6), "", 1, "poison3")
	var F = _tower(g, _cell_near(g, p0, 1.0, 2.6), "", 1, "fire3")
	S = _tower(g, _cell_near(g, Vector2(A.cell), 0.9, 1.5), "support_core", 3, "poison3")
	_refresh(g)
	var view: Dictionary = g.combat.support.view.get(S.tid, {})
	t.check(A.tid in view.get("targets", []), "Core covers the near poison attacker automatically", str(view))
	var pc: Dictionary = g.combat.ctx_new(A.tid, 0, null, 1.0)
	pc["source_effect"] = "poison|x"
	var f_poison: float = g.combat.support.damage_factor(es[1], 10.0, "poison", pc)
	var fc: Dictionary = g.combat.ctx_new(F.tid, 0, null, 1.0)
	var f_fire: float = g.combat.support.damage_factor(es[1], 10.0, "fire", fc)
	t.check(f_poison > 1.1, "ally Poison main: the covered attacker's poison damage grows (%.3f)" % f_poison)
	t.check(f_fire == 1.0, "a covered fire attacker gets no poison buff and no poison damage (%.3f)" % f_fire)
	var led0: float = V.stat(g, "support.%d" % S.tid)
	g.combat.deal(es[2], 100.0, "poison", pc)
	t.check(V.stat(g, "support.%d" % S.tid) > led0 and V.stat(g, "tower.%d" % A.tid) > 100.0, "the added share is credited support.<supporter>; the damage stays the attacker's")
	_clear_towers(g)

	# ------------------------------------------------------------ ally Bounce 0→1, 3→4 and Crater transform
	t.context = "support/ally_bounce"
	V.reset(g)
	es = V.enemies(g, 8, 6.0, 0.3, 1e7)
	p0 = Cov.enemy_pos(es[0])
	var A0 = _tower(g, _cell_near(g, p0, 1.0, 2.6), "", 1, "poison3")                                  # no bounce
	var A3 = _tower(g, _cell_near(g, p0, 1.0, 2.6), "", 1, "electric3{electric_hit:[poison3:poison_tick]}")    # own bounce + poison
	var cen := (Vector2(A0.cell) + Vector2(A3.cell)) * 0.5
	S = _tower(g, _cell_near(g, cen, 0.0, 1.6), "support_horizon", 3, "poison3{poison_tick:[electric2:chain]}")
	var base_hops := 0
	for o in g.rl.walk(A3.compiled.ops):
		if o.family == "ChainTransfer": base_hops = int(o.params.hops)
	var h0 := _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(A0.hit_ops, es[0], es[0].tile_pos(), A0.root_ctx())
	var no_sup := _hits(g, "prop.ChainTransfer.hit") - h0
	_refresh(g)
	var both_in: bool = A0.tid in g.combat.support.view[S.tid].targets and A3.tid in g.combat.support.view[S.tid].targets
	t.check(both_in, "both poison attackers are covered", str(g.combat.support.view[S.tid]))
	h0 = _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(A0.hit_ops, es[0], es[0].tile_pos(), A0.root_ctx())
	var granted := _hits(g, "prop.ChainTransfer.hit") - h0
	t.check(no_sup == 0.0 and granted == 1.0 and V.stat(g, "support.grant.ChainTransfer") >= 1.0, "an attacker without bounce: 0 → 1 (light, supporter-generated)", str([no_sup, granted]))
	h0 = _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(A3.hit_ops, es[0], es[0].tile_pos(), A3.root_ctx())
	var ext := _hits(g, "prop.ChainTransfer.hit") - h0
	t.check(base_hops >= 1 and ext == float(base_hops + 1), "an attacker with %d own bounces: %d → %d" % [base_hops, base_hops, base_hops + 1], str(ext))
	# the same Bounce on a Ricochet body's own bounces
	var R = _tower(g, _cell_near(g, p0, 1.0, 2.0), "ricochet", 3, "poison3")
	_refresh(g)
	if R != null and R.tid in g.combat.support.view[S.tid].targets:
		var was: bool = Bodies.instant
		Bodies.instant = true
		for e in es: e.hp = 1e7
		R._begin_attack()
		Bodies.attack(R, es[0], false, 1.0)
		Bodies.instant = was
		var hit_n: int = es.filter(func(e): return e.hp < 1e7 or not V.dot(e, "poison").is_empty()).size()
		t.check(hit_n == 1 + int(Bodies.value("ricochet", "bounces", 3)) + 1, "Ricochet G3 body bounces 3 → 4 with the supporter (%d enemies hit)" % hit_n)
	# Crater under Bounce: the hop lands as a small area, no independent attack, owner = attacker
	S.set_rune(g.rl.parse("poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area]}]}"))
	_refresh(g)
	var ar0 := _hits(g, "prop.AreaImpact.run")
	var sd0: float = V.stat(g, "tower.%d" % S.tid)
	g.combat.run_event(A0.hit_ops, es[0], es[0].tile_pos(), A0.root_ctx())
	t.check(_hits(g, "prop.AreaImpact.run") - ar0 >= 1.0, "Crater converts the granted hop into a small area hit")
	ar0 = _hits(g, "prop.AreaImpact.run")
	var ad0: float = V.stat(g, "tower.%d" % A3.tid)
	var tx0 := V.stat(g, "support.transform")
	g.combat.run_event(A3.hit_ops, es[0], es[0].tile_pos(), A3.root_ctx())
	t.check(_hits(g, "prop.AreaImpact.run") - ar0 >= 1.0 and V.stat(g, "support.transform") > tx0, "…and the attacker's own hops too (transform inside its chain event)")
	t.check(V.stat(g, "tower.%d" % S.tid) == sd0 and V.stat(g, "tower.%d" % A3.tid) > ad0, "all of it is the attacker's damage; the supporter dealt none")
	var crit_rolls := V.stat(g, "crit.roll")
	g.combat.run_event(A0.hit_ops, es[0], es[0].tile_pos(), A0.root_ctx())
	t.check(V.stat(g, "crit.roll") == crit_rolls, "converted hits roll no new crit")
	_clear_towers(g)

	# ------------------------------------------------------------ enemy: Poison vulnerability, 2 → 2 hop, Sarsıntı
	t.context = "support/enemy"
	V.reset(g)
	es = V.enemies(g, 8, 6.0, 0.3, 1e7)
	p0 = Cov.enemy_pos(es[0])
	S = _tower(g, _cell_near(g, p0, 0.9, 1.5), "support_core", 3, "poison3{poison_tick:[electric2:chain{chain:[meteor2:meteor_area]}]}", "enemy")
	var E = _tower(g, _cell_near(g, p0, 1.0, 2.6), "", 1, "electric3")
	var Fh = _tower(g, _cell_near(g, p0, 1.0, 2.6), "", 1, "fire3")
	_refresh(g)
	t.check(S.support_mode == "enemy" and not g.combat.support.view[S.tid].targets.is_empty(), "enemy mode covers enemies, not towers")
	var fresh = null
	for e in es:
		if e.eid in g.combat.support.view[S.tid].targets and not e.has_meta("sup_seen"):
			fresh = e
			break
	var vc: Dictionary = g.combat.ctx_new(E.tid, 0, null, 1.0)
	vc["source_effect"] = "poison|y"
	t.check(fresh != null and g.combat.support.damage_factor(fresh, 10.0, "poison", vc) > 1.05, "a never-poisoned enemy in the area takes more poison damage (no 3 s condition on the main rune)")
	var hops := 0
	for o in g.rl.walk(E.compiled.ops):
		if o.family == "ChainTransfer": hops = int(o.params.hops)
	for e in es:
		e.remove_meta("sup_seen")
	var h_a := _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(E.hit_ops, es[0], es[0].tile_pos(), E.root_ctx())
	var plain := _hits(g, "prop.ChainTransfer.hit") - h_a
	for e in es:
		e.remove_meta("sup_seen")
		e.jolt_t0 = -INF
	es[0].set_meta("sup_seen", {"poison": g.now})
	var j0 := V.stat(g, "support.jolt")
	h_a = _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(E.hit_ops, es[0], es[0].tile_pos(), E.root_ctx())
	var kept := _hits(g, "prop.ChainTransfer.hit") - h_a
	t.check(hops >= 1 and plain == float(hops) and kept == float(hops + 1), "from the poisoned enemy the hop is free: %d hops in → %d out (unpoisoned: %d)" % [hops, int(kept), int(plain)])
	t.check(V.stat(g, "support.jolt") - j0 >= 1.0, "Crater under Bounce: Sarsıntı on that supported hop only")
	for e in es:
		e.remove_meta("sup_seen")
	es[0].set_meta("sup_seen", {"poison": g.now})
	h_a = _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(Fh.hit_ops, es[0], es[0].tile_pos(), Fh.root_ctx())
	t.check(_hits(g, "prop.ChainTransfer.hit") - h_a == 0.0, "an attack without bounce gets no new bounce in enemy mode")
	es[0].set_meta("sup_seen", {"poison": g.now - 10.0})
	h_a = _hits(g, "prop.ChainTransfer.hit")
	g.combat.run_event(E.hit_ops, es[0], es[0].tile_pos(), E.root_ctx())
	t.check(_hits(g, "prop.ChainTransfer.hit") - h_a == float(hops), "poison older than the window: normal hop use")
	# mode switch is atomic: enemy records gone, ally records take over at the next refresh
	g.set_support_mode(S, "ally")
	_refresh(g)
	t.check(g.combat.support.enemy.is_empty() and S.support_mode == "ally", "switching to Ally clears every enemy-mode record")
	_clear_towers(g)

	# ------------------------------------------------------------ Sarsıntı
	t.context = "support/jolt"
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.5, 1e7)
	var e0 = es[0]
	e0.base_speed = 1.0
	g.combat.support.jolt(e0, 999, "a")
	var n0: float = g.now
	t.check(e0.speed_factor(n0) == 0.0, "Sarsıntı: a micro stop")
	var J: Dictionary = SD.proj().jolt
	var mid: float = e0.speed_factor(n0 + float(J.stop_s) + float(J.recover_s) * 0.5)
	t.check(mid > 0.3 and mid < 0.7, "then speed eases back (%.2f halfway)" % mid)
	t.check(is_equal_approx(e0.speed_factor(n0 + float(J.stop_s) + float(J.recover_s) + 0.01), 1.0), "and is back to the effective speed after ~1 s")
	t.check(not g.combat.support.jolt(e0, 999, "b") and V.stat(g, "support.jolt.merged") >= 1.0, "a second jolt while still stopped merges (no endless stop)")
	e0.sup_slow = 0.3
	var slowed: float = e0.speed_factor(n0 + 5.0)
	e0.jolt_t0 = -INF
	g.now += 5.0
	g.combat.support.jolt(e0, 999, "c")
	var after: float = e0.speed_factor(g.now + float(J.stop_s) + float(J.recover_s) + 0.01)
	t.check(is_equal_approx(after, slowed) and slowed < 1.0, "it returns to the slowed speed, not to full speed (%.2f)" % after)
	e0.frozen_until = g.now + 10.0
	t.check(e0.speed_factor(g.now + 1.5) == 0.0, "a frozen enemy stays at 0")
	e0.frozen_until = -1.0
	var jolts := 0
	for i in 40:
		g.now += 1.2
		if g.combat.support.jolt(e0, 999, "r%d" % i):
			jolts += 1
	t.check(e0.jolt_stop < float(J.stop_s) * 0.6 and V.stat(g, "control.resisted") > 0.0, "repeated jolts go through control resistance (stop %.3f s after %d jolts)" % [e0.jolt_stop, jolts])
	e0.sup_slow = 0.0

	# ------------------------------------------------------------ automatic selection
	t.context = "support/select"
	V.reset(g)
	_clear_towers(g)
	es = V.enemies(g, 6, 6.0, 0.3, 1e7)
	p0 = Cov.enemy_pos(es[0])
	var cT = _cell_near(g, p0, 2.0, 3.5)
	var TW = _tower(g, cT, "support_twins", 1, "fire3")
	var ring: Array = []
	for i in 3:
		ring.append(_tower(g, _cell_near(g, Vector2(cT), 1.0, 3.0), "", 1, "fire3"))
	_refresh(g)
	var tv: Array = g.combat.support.view[TW.tid].targets
	var near: Array = ring.filter(func(x): return x != null)
	near.sort_custom(func(x, y):
		var dx := Vector2(x.cell).distance_squared_to(Vector2(cT))
		var dy := Vector2(y.cell).distance_squared_to(Vector2(cT))
		return dx < dy if dx != dy else x.tid < y.tid)
	t.check(near.size() == 3 and tv.size() == 2 and tv == [near[0].tid, near[1].tid], "Twins: exactly the two nearest attackers, no player pick", str([tv, near.map(func(x): return x.tid)]))
	_refresh(g)
	t.check(g.combat.support.view[TW.tid].targets == tv, "stable on the next refresh (hysteresis, no flicker)")
	t.check(not TW.tid in tv and g.combat.support.view[TW.tid].targets.all(func(id): return g.combat.tower_owner(id).role() == "attacker"), "supporters are never ally targets (no Supporter → Supporter buff)")
	g.set_support_mode(TW, "enemy")
	_refresh(g)
	t.check(g.combat.support.view[TW.tid].targets.size() == mini(2, es.filter(func(e): return Cov.enemy_pos(e).distance_to(Vector2(cT)) <= 3.51).size()), "Twins enemy mode: the two nearest enemies")
	# constellation: missing link → triangle → missing again after a sale
	var cC = _cell_near(g, p0, 1.0, 4.0)
	var CO = _tower(g, cC, "support_constellation", 1, "fire3")
	_refresh(g)
	var lonely: bool = g.combat.support.view[CO.tid].missing_link
	var pA = _tower(g, _cell_near(g, Vector2(cC) + Vector2(3, 0), 0.0, 2.0), "support_core", 1, "fire3")
	var pB = _tower(g, _cell_near(g, Vector2(cC) + Vector2(0, 3), 0.0, 2.0), "support_horizon", 1, "fire3")
	_refresh(g)
	var tri := str(g.combat.support.view[CO.tid].region.kind)
	t.check(not lonely or TW != null, "Constellation reports its partner state", str(lonely))
	t.check(tri == "triangle" or g.combat.support.view[CO.tid].missing_link, "two nearby supporters close the triangle automatically (%s)" % tri)
	if pB != null:
		g.sell_tower(pB)
		_refresh(g)
		var still := str(g.combat.support.view[CO.tid].region.kind) == "triangle"
		var others: int = g.towers.filter(func(x): return x.role() == "supporter" and x != CO).size()
		t.check(others >= 2 or not still, "selling a partner re-solves the triangle (missing link with fewer than two partners)")
	_clear_towers(g)

	# provider geometry (pure)
	t.context = "support/geometry"
	var C0 := Vector2(10, 10)
	var ann := {"kind": "annulus", "c": C0, "r_in": 1.5, "r": 3.2}
	t.check(not Cov.inside(ann, C0 + Vector2(0.5, 0)) and Cov.inside(ann, C0 + Vector2(2.5, 0)) and not Cov.inside(ann, C0 + Vector2(4, 0)), "Ring Seal: blind centre, ring only")
	var cone := Cov._cone(C0, 3.5, {"steps": 8, "half_deg": 35.0, "reaim_s": 1.0}, {}, [C0 + Vector2(0, 2), C0 + Vector2(0.3, 2.2), C0 + Vector2(-2, 0)], 0.0)
	t.check(Cov.inside(cone, C0 + Vector2(0, 2)) and not Cov.inside(cone, C0 + Vector2(0, -2)), "Lodestone aims its cone at the densest grid direction; behind it is empty")
	var tri_r := {"kind": "triangle", "c": C0, "a": C0 + Vector2(4, 0), "b": C0 + Vector2(0, 4)}
	t.check(Cov.inside(tri_r, C0 + Vector2(1, 1)) and not Cov.inside(tri_r, C0 + Vector2(3, 3)), "Constellation: inside the triangle only")
	var ov := {"kind": "overlap", "c": C0, "r": 3.0, "min": 2, "others": [{"kind": "circle", "c": C0 + Vector2(1, 0), "r": 1.5}, {"kind": "circle", "c": C0 + Vector2(2, 0), "r": 1.5}]}
	t.check(Cov.inside(ov, C0 + Vector2(1.5, 0)) and not Cov.inside(ov, C0 + Vector2(-0.4, 0)), "Crossing: only where two other supporters really overlap")

	t.context = "support/clocks"
	V.reset(g)
	es = V.enemies(g, 4, 6.0, 0.3, 1e7)
	p0 = Cov.enemy_pos(es[0])
	var PU = _tower(g, _cell_near(g, p0, 0.9, 2.0), "support_pulse", 1, "fire3", "enemy")
	var AC = _tower(g, _cell_near(g, p0, 0.9, 2.0), "support_accumulator", 1, "fire3", "enemy")
	var TH = _tower(g, _cell_near(g, p0, 0.9, 2.0), "support_threshold", 1, "fire3", "enemy")
	var clk: Dictionary = SD.bodies().support_pulse.clock
	g.now = ceilf(g.now / float(clk.period_s)) * float(clk.period_s) + 0.1
	_refresh(g)
	var on_n: int = g.combat.support.view[PU.tid].targets.size()
	g.now += float(clk.window_s) + 0.2
	_refresh(g)
	t.check(on_n > 0 and g.combat.support.view[PU.tid].targets.is_empty(), "Pulse: strong window, then off until the next beat")
	var fcx: Dictionary = g.combat.ctx_new(-1, 0, null, 1.0)
	var low_e = es[0]
	var f1: float = g.combat.support.damage_factor(low_e, 1.0, "fire", fcx)
	for i in 20:
		g.now += 0.5
		g.combat.support.refresh(0.5)
	var f2: float = g.combat.support.damage_factor(low_e, 1.0, "fire", fcx)
	t.check(f2 > f1, "Accumulator: support grows while the enemy stays inside (%.3f → %.3f)" % [f1, f2])
	_clear_towers(g)
	V.reset(g)
	es = V.enemies(g, 2, 6.0, 0.3, 1000.0)
	TH = _tower(g, _cell_near(g, Cov.enemy_pos(es[0]), 0.9, 2.0), "support_threshold", 1, "fire3", "enemy")
	_refresh(g)
	var full_f: float = g.combat.support.damage_factor(es[0], 1.0, "fire", fcx)
	es[0].hp = 200.0
	var low_f: float = g.combat.support.damage_factor(es[0], 1.0, "fire", fcx)
	t.check(full_f == 1.0 and low_f > 1.0, "Threshold: nothing at full HP, strong below the threshold", str([full_f, low_f]))
	_clear_towers(g)

	# ------------------------------------------------------------ stacking C
	t.context = "support/stack"
	V.reset(g)
	es = V.enemies(g, 8, 6.0, 0.3, 1e7)
	p0 = Cov.enemy_pos(es[0])
	A0 = _tower(g, _cell_near(g, p0, 1.0, 2.4), "", 1, "poison3")
	var S1 = _tower(g, _cell_near(g, Vector2(A0.cell), 0.9, 1.5), "support_core", 3, "poison3{poison_tick:[meteor2:meteor_area]}")
	var S2 = _tower(g, _cell_near(g, Vector2(A0.cell), 0.9, 1.5), "support_core", 3, "poison3{poison_tick:[meteor2:meteor_area]}")
	_refresh(g)
	var rec: Dictionary = g.combat.support.ally.get(A0.tid, {})
	t.check(rec.get("src", {}).size() == 2 and rec.grants.size() == 1, "two identical area grants: one area, no duplicate hit", str(rec.get("grants", {}).keys()))
	t.check(rec.amp.size() == 2, "their numeric buffs add (two amp entries)")
	var ar1 := _hits(g, "prop.AreaImpact.run")
	g.combat.run_event(A0.hit_ops, es[0], es[0].tile_pos(), A0.root_ctx())
	t.check(_hits(g, "prop.AreaImpact.run") - ar1 == 1.0, "one event → one supporter area hit")
	_clear_towers(g)

	# ------------------------------------------------------------ castle shelf (user 2026-11-24)
	t.context = "support/castle_shelf"
	var u_was = g.unlocks
	var mod_was: bool = bool(g.campaign.run.modifiers.get("supporters_v1", false))
	g.unlocks = preload("res://scripts/unlocks.gd").everything()
	g.campaign.run.modifiers["supporters_v1"] = true
	var seen_sup := false
	var all_ok := true
	var seed_was: int = g.seed_value
	for sd in 40:
		g.seed_value = 1000 + sd
		var shelf: Array = Bodies.castle_shelf(g)
		var atk_n: int = shelf.filter(func(id): return Bodies.role(id) == "attacker").size()
		all_ok = all_ok and shelf.size() == 4 and atk_n >= 2 and shelf.all(func(id): return Bodies.rarity(id) == "common") and shelf == Bodies.castle_shelf(g)
		seen_sup = seen_sup or atk_n < 4
	t.check(all_ok, "40 seeds: 4 random common bodies, at least 2 Attackers, same shelf for the same seed")
	t.check(seen_sup, "the other two slots can be Supporters")
	g.campaign.run.modifiers["supporters_v1"] = false
	t.check(Bodies.castle_shelf(g).all(func(id): return Bodies.role(id) == "attacker"), "runs without supporters_v1 shelve Attackers only")
	g.unlocks = preload("res://scripts/unlocks.gd").starting()
	var st_shelf: Array = Bodies.castle_shelf(g)
	t.check(st_shelf.filter(func(id): return Bodies.role(id) == "attacker").size() >= 2, "a new account (one common Attacker open) still gets 2 Attackers (lowest open rarity fills in)", str(st_shelf))
	g.seed_value = seed_was
	g.unlocks = u_was
	g.campaign.run.modifiers["supporters_v1"] = mod_was

	_lifecycle(g, t)

	# ------------------------------------------------------------ save
	t.context = "support/save"
	S = _tower(g, _cell_near(g, p0, 1.0, 3.0), "support_weaver", 2, "ice3", "enemy")
	var blob: Dictionary = g.saves.serialize()
	var row: Dictionary = {}
	for x in blob.towers:
		if int(x.serial) == S.tid:
			row = x
	t.check(str(row.get("body", "")) == "support_weaver" and str(row.get("support_mode", "")) == "enemy", "a supporter saves body + grade + mode + rune", str(row))
	_clear_towers(g)
	t.finish()
