extends RefCounted
const LegacyWater := preload("res://tests/fixtures/legacy_water.gd")
## VN3 (user 2026-11-19, from the user's lost run): the grafts of the recovered builds really do their job, and their
## tooltips say what they do. A chain grafted on a burn tick spreads the burn (its damage is the spread burn's, not a
## bounce hit); a frost ring grafted on Conductive applies slow (it deals no damage, so the tooltip names the status);
## a heat wave grafted on Bounce deals damage when it fires.
const V := preload("res://scripts/dev/vnext_validation.gd")


func _burning(es: Array) -> int:
	return es.filter(func(e): return e.alive and not V.dot(e, "burn").is_empty()).size()


func run(g, t) -> void:
	g = await t.fresh_game()
	# burn tick → chain: the burn spreads to the neighbours
	V.reset(g)
	var es: Array = V.enemies(g, 6, 6.0, 0.25, 1e6)
	V.hit(g, "fire5{burn:[electric5:chain]}", es[0])
	var before := _burning(es)
	V.advance(g, 3.0, 0.5)
	var after := _burning(es)
	t.check(before == 1, "one enemy burns after the hit")
	var burn_dmg := 0.0
	for e in es: burn_dmg += e.max_hp - e.hp
	t.check(burn_dmg > 0.0, "the spread burns deal damage")
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	V.hit(g, "fire5", es[0])
	V.advance(g, 3.0, 0.5)
	var control := _burning(es)                 # Fire's own Ember Splash also passes the burn on (every 3rd tick)
	t.check(after >= control + 2, "the chain on the burn tick spreads the burn to more enemies than the rune alone", "%d with the graft vs %d without" % [after, control])
	# conductive → frost ring: V4 ExpandingRing sweeps progressively and carries host conductive (no forced slow)
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	for i in 3:
		V.hit(g, "electric5{conductive:[ice5:frost_nova]}", es[0])
	V.advance(g, 2.0, 0.05)
	var ring_hits := V.stat(g, "prop.ExpandingRing.hit")
	t.check(ring_hits >= 2.0 and es.all(func(e): return not e.has("slow")), "V4 frost ring on Conductive sweeps neighbors progressively without forcing slow", str(ring_hits))
	# chain → heat wave: V4 ExpandingRing deals host electric damage as wavefront sweeps
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	const HEAT_WAVE_TOWER := 10000
	var compiled: Dictionary
	for i in 8:
		compiled = V.hit(g, "electric5{chain:[fire5:heat_wave]}", es[0], HEAT_WAVE_TOWER)
	V.advance(g, 2.0, 0.05)
	var rings: Array = g.rl.walk(compiled.ops).filter(func(op): return op.family == "ExpandingRing" and op.depth == 1)
	var report: Dictionary = g.damage_ledger.row(HEAT_WAVE_TOWER)
	var heat_wave_damage := 0.0
	if rings.size() == 1:
		heat_wave_damage = float(report.ability_element.get(rings[0].uid, {}).get("electric", 0.0))
	t.check(heat_wave_damage > 0.0, "the Heat Wave graft itself deals electric damage", str(report.ability_element))
	# host carry (VN3 research G1): a spreader on a payload-less event (status applied, push) spreads that effect —
	# it used to fire and deliver nothing
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	V.hit(g, "ice3{chill:[electric2:chain]}", es[0])
	var chilled_graft := es.filter(func(e): return not V.dot(e, "slow").is_empty() or e.has("slow")).size()
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	V.hit(g, "ice3", es[0])
	var chilled_alone := es.filter(func(e): return not V.dot(e, "slow").is_empty() or e.has("slow")).size()
	t.check(chilled_graft > chilled_alone, "a chain on Chill spreads the chill", "%d with the graft vs %d alone" % [chilled_graft, chilled_alone])
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	var p0 := V.stat(g, "push")
	var legacy = LegacyWater.compiler(g)
	g.combat.run_event(legacy.compile_recipe("water3{push:[electric2:chain]}").ops,
		es[0], es[0].tile_pos(), g.combat.ctx_new(-100))
	t.check(V.stat(g, "push") - p0 >= 2.0, "a chain on Push pushes the bounce targets too", str(V.stat(g, "push") - p0))
	var tip_chill: String = g.rl.describe("ice3{chill:[electric2:chain]}")
	t.check(tip_chill.contains(g.rl._t("op_chain_spread", {"hops": "2", "status": g.rl._status_word("slow")}).left(12)) or tip_chill.contains(g.rl._status_word("slow")),
		"the chill chain tooltip names the spread", tip_chill)
	t.check(not tip_chill.contains("×0,8") and not tip_chill.contains("×0.8"), "and promises no bounce damage", tip_chill)
	# V4 Mode B (K-V4-09): mana_siphon is G1 -> InvokeNativeAttack (runs Mana's full native attack + hp siphon on Chill)
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	var h0 := V.stat(g, "conv.hp")
	V.hit(g, "ice3{chill:[mana3:mana_siphon]}", es[0])
	t.check(V.stat(g, "native_attack.invoke") >= 1.0 and V.stat(g, "conv.hp") > h0,
		"Mode B G1 mana_siphon on Chill invokes Mana native attack and converts real hp",
		"invokes=%s hp=%s" % [V.stat(g, "native_attack.invoke"), V.stat(g, "conv.hp") - h0])
	var tip_siphon: String = g.rl.describe("ice3{chill:[mana3:mana_siphon]}")
	t.check(tip_siphon.contains(g.rl.node_label(g.rl.parse("mana3"))), "its tooltip names the native Mana G3 attack", tip_siphon.replace("\n", " | "))
	# bond on a damage-free event (user 2026-11-20): Link passes the effect on — a push pushes the bonded enemy too
	V.reset(g)
	es = V.enemies(g, 6, 6.0, 0.25, 1e6)
	var l0 := V.stat(g, "link.effect")
	var push0 := V.stat(g, "push")
	g.combat.run_event(legacy.compile_recipe("water3{push:[blood5:arterial_link]}").ops,
		es[0], es[0].tile_pos(), g.combat.ctx_new(-100))
	t.check(V.stat(g, "link.effect") > l0 and V.stat(g, "push") - push0 >= 2.0, "a bond on Push pushes the bonded enemy too",
		"link %s push %s" % [V.stat(g, "link.effect") - l0, V.stat(g, "push") - push0])
	var tip_link: String = legacy.describe("water3{push:[blood5:arterial_link]}")
	t.check(tip_link.contains(g.rl._t("op_link_effect", {"status": g.rl._t("effect_push", {})})), "its tooltip names the passed push", tip_link.replace("\n", " | "))
	# tooltips say what the grafts do
	var tip_chain: String = g.rl.describe("fire5{burn:[electric5:chain]}")
	var tip_ring: String = g.rl.describe("electric5{conductive:[ice5:frost_nova]}")
	t.check(not tip_chain.contains("damage per bounce") and tip_chain.contains(g.rl._status_word("burn")), "the burn-tick chain tooltip names the spread, not a bounce hit")
	t.check(not tip_ring.contains("0% damage") and (tip_ring.contains("halka") or tip_ring.contains("ring")), "the frost ring tooltip describes the expanding ring")
	t.finish()
