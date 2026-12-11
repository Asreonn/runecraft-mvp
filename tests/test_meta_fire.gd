extends RefCounted
## F7 (2026-11-20): Specialization fire (burn) nodes — Python twin tests/python/test_meta_fire.py, same cases.
##   UF01 heat mark (burning enemy in a field → next fire hit ×1.10, once per target per 4 s) · UF02 ember strike (fire hit
##   on a burning target ×1.15, its burn not refreshed) · UF03 of two towers' burns the stronger dps record stays · UF04 an
##   expiring Fire Trail piece leaves ash (1.5 s, 30 % dps) · UF05 first ignition (not burned for 5 s → ×1.4 duration) ·
##   UF07 a burning death leaves an ash crown (1 tile, 2 s, fire taken ×1.10; no crown from a death inside one) · UF09
##   4 ignitions in 3 s → next trail piece ×1.5 wide (6 s cooldown) · UF10 burn kill → ash (40 % of its dps), first direct
##   fire hit per target ×0.8.

const V := preload("res://scripts/dev/vnext_validation.gd")
const SpecEffects := preload("res://scripts/meta/spec_effects.gd")

var g
var towers: Array = []


func _setup(t, recipes: Array, fx: Array, n := 4) -> Array:
	g = await t.fresh_game()
	towers.clear()
	var cells: Array = g.wb.buildable.keys()
	var first = t.build(g)
	first.set_rune(g.rl.parse(str(recipes[0])))
	towers.append(first)
	for i in range(1, recipes.size()):
		for c in cells:
			if g.tower_at_cell(c) == null:
				var tw = g.place_tower(c, 0)
				tw.set_rune(g.rl.parse(str(recipes[i])))
				towers.append(tw)
				break
	V.reset(g)
	var on := {}
	for k in fx: on[k] = {}
	g.spec_fx = SpecEffects.with(on)
	return V.enemies(g, n, 8.0, 0.4, 1e6)


func _hit(e, i := 0) -> void:
	g.combat.run_event(towers[i].hit_ops, e, e.tile_pos(), towers[i].root_ctx())


func _burn(e) -> Array:
	for k in e.st:
		if str(k).begins_with("burn|"): return [str(k), e.st[k]]
	return ["", null]


func _st(k: String) -> int:
	return int(g.combat.stats.get(k, 0))


func run(_g, t) -> void:
	t.context = "meta_fire/UF05"
	var es: Array = await _setup(t, ["fire3"], [])
	_hit(es[0])
	var left0: float = float(_burn(es[0])[1].left)
	es = await _setup(t, ["fire3"], ["burn.first_ignition"])
	_hit(es[0])
	t.check(absf(float(_burn(es[0])[1].left) / left0 - 1.4) < 1e-6 and _st("burn.first_ignition") == 1, "UF05: a fresh target burns ×1.4 longer")
	es[1].set_meta("burn_seen", g.now - 1.0)
	_hit(es[1])
	t.check(_st("burn.first_ignition") == 1, "UF05: not on a target that burned 1 s ago")

	t.context = "meta_fire/UF02"
	var res := {}
	for on in [false, true]:
		es = await _setup(t, ["fire3"], ["burn.ember_strike"] if on else [])
		_hit(es[0])
		V.advance(g, 1.0, 0.25)
		var l0: float = float(_burn(es[0])[1].left)
		var hp0: float = es[0].hp
		_hit(es[0])
		res[on] = [hp0 - es[0].hp, float(_burn(es[0])[1].left), l0, _st("burn.ember_strike")]
	t.check(res[false][1] > res[false][2] and absf(res[true][1] - res[true][2]) < 1e-6, "UF02: the ember hit does not refresh the burn (it does without the node)")
	t.check(res[true][3] == 1 and res[true][0] > res[false][0], "UF02: the hit on a burning target is stronger")

	t.context = "meta_fire/UF03"
	es = await _setup(t, ["fire5", "fire3"], ["burn.keep_strongest"])
	if t.check(towers.size() == 2, "two towers"):
		_hit(es[0], 0)
		_hit(es[0], 1)
		t.check(es[0].st.keys().filter(func(k): return str(k).begins_with("burn|")).size() == 1 and _st("burn.keep_strongest.kept") == 1, "UF03: the weaker second burn is dropped")
		_hit(es[1], 1)
		_hit(es[1], 0)
		t.check(_st("burn.keep_strongest.replaced") == 1 and es[1].st.keys().filter(func(k): return str(k).begins_with("burn|")).size() == 1, "UF03: a stronger burn replaces the weaker one")

	t.context = "meta_fire/UF04"
	es = await _setup(t, ["fire3"], ["burn.ash_trail"])
	g.combat.add_field({"pos": es[0].tile_pos(), "r": 0.6, "left": 0.01, "dur": 1.0, "native": [{"family": "Damage", "uid": "t", "params": {"amount": 10.0, "element": "fire"}, "slots": {}}],
		"subs": [], "gen": 0, "kind": "fire_trail", "tower": towers[0].tid, "next_tick": g.now + 5.0})
	g.combat.update_fields(0.05)
	var ash: Array = g.combat.fields.filter(func(f): return str(f.kind) == "ash")
	t.check(ash.size() == 1 and absf(g.combat._native_amount(ash[0]) - 3.0) < 1e-6 and _st("burn.ash_trail") == 1, "UF04: the expired trail piece leaves ash at 30 % dps")

	t.context = "meta_fire/UF07"
	es = await _setup(t, ["fire3"], ["burn.ash_crown"])
	_hit(es[0])
	g.combat.kill(es[0], towers[0].root_ctx())
	t.check(g.combat.fields.filter(func(f): return str(f.kind) == "ash_crown").size() == 1, "UF07: a burning death leaves an ash crown")
	var hp1: float = es[1].hp
	g.combat.deal(es[1], 100.0, "fire", towers[0].root_ctx())
	t.check(absf((hp1 - es[1].hp) - 100.0 * 1.1 * (1.0 - es[1].effective_armor())) < 1e-3, "UF07: fire damage inside the crown ×1.10", str(hp1 - es[1].hp))
	_hit(es[1])
	g.combat.kill(es[1], towers[0].root_ctx())
	t.check(_st("burn.ash_crown") == 1, "UF07: a death inside a crown makes no second crown")

	t.context = "meta_fire/UF09"
	es = await _setup(t, ["fire3"], ["burn.flame_wave"], 5)
	for i in 4: _hit(es[i])
	# 2026-11-24: trails start at ignition, so the wide piece may already be laid (flag consumed at once)
	t.check(_st("burn.flame_wave") == 1 and (bool(g.combat.wide_trail.get(towers[0].tid, false)) or _st("burn.flame_wave.trail") >= 1), "UF09: four ignitions in 3 s → the next trail piece is wide")
	_hit(es[4])
	t.check(_st("burn.flame_wave") == 1, "UF09: 6 s cooldown")

	t.context = "meta_fire/UF10"
	es = await _setup(t, ["fire3"], ["burn.ash_legacy"])
	_hit(es[0])
	_hit(es[0])
	t.check(_st("burn.ash_legacy.opener") == 1, "UF10: only the first direct fire hit per target is weakened")
	var kb: Array = _burn(es[0])
	var kc: Dictionary = towers[0].root_ctx()
	kc["source_effect"] = kb[0]
	g.combat.kill(es[0], kc)
	ash = g.combat.fields.filter(func(f): return str(f.kind) == "ash")
	t.check(ash.size() == 1 and absf(g.combat._native_amount(ash[0]) - float(kb[1].dps) * 0.4) < 1e-6, "UF10: a burn kill leaves ash at 40 % of its dps")

	t.context = "meta_fire/UF01"
	es = await _setup(t, ["fire3"], ["burn.heat_mark"])
	_hit(es[0])
	g.combat.add_field({"pos": es[0].tile_pos(), "r": 0.5, "left": 5.0, "dur": 5.0, "native": [], "subs": [], "gen": 0, "kind": "crater", "tower": towers[0].tid, "next_tick": g.now})
	g.combat.update_fields(0.05)
	t.check(_st("burn.heat_mark") == 1 and float(es[0].get_meta("heat_mark_until", -1.0)) >= g.now, "UF01: a burning enemy in a field gets a heat mark")
	_hit(es[0])
	t.check(_st("burn.heat_mark.hit") == 1, "UF01: the next fire hit uses it up")

	for eff in ["burn.heat_mark", "burn.ember_strike", "burn.keep_strongest", "burn.ash_trail", "burn.first_ignition", "burn.ash_crown", "burn.flame_wave", "burn.ash_legacy"]:
		t.check(eff in preload("res://scripts/meta/account.gd").rules().spec.ready_effects, "%s is marked ready" % eff)
	t.finish()
