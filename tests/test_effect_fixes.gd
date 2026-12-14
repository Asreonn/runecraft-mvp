extends RefCounted
## Effect audit fixes (user, 10–11 Dec 2026: "do the artifacts and the skill tree really work — VFX and hitbox too?";
## Muse Ember traced all 215 items, Claude verified and fixed the wiring bugs). One check per fixed item.

const Bazaar := preload("res://scripts/bazaar_v3.gd")
const BuildMods := preload("res://scripts/meta/build_mods.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
const Fields := preload("res://scripts/combat_fields.gd")
const Statuses := preload("res://scripts/combat_statuses.gd")


func run(_g, t) -> void:
	var flags := ["fresh_run_v3", "fresh_roads", "fresh_layout_v2", "fresh_layout_v3",
		"fresh_layout_v4", "fresh_layout_v5", "fresh_structure_spread"]
	var previous := {}
	for flag in flags:
		previous[flag] = t.get(flag)
		t.set(flag, true)
	var g = await t.fresh_game(true)
	for flag in flags:
		t.set(flag, previous[flag])
	if g == null:
		t.finish()
		return
	if g.structures.is_open(): g.structures.choose(0)
	_merchant_gates(g, t)
	_preview_range(g, t)
	_field_visual_base(g, t)
	_combat_modifiers(g, t)
	_artifact_receipts(g, t)
	_round_three(g, t)
	_additional_artifact_effects(g, t)
	_legion_hive(g, t)
	_ash_map(t)
	_crystal_fallback(g, t)
	_graft_coupon(g, t)
	t.finish()


## MERCH_M1..M6: the faith tree's merchant list decides who visits (merchant_open() is true for every type in v3).
func _merchant_gates(g, t) -> void:
	var bz = g.merchants._bazaar_v3()
	var st: Dictionary = bz._state()
	var had: bool = st.has("open_merchants")
	var old = st.get("open_merchants")
	var all_open: bool = g.unlocks.all_open
	g.unlocks.all_open = false                       # test games open everything; a real faith run does not
	st["open_merchants"] = []
	var closed: Array = bz._open_types()
	t.check(closed.is_empty(), "MERCH: with no merchant node no merchant visits (user 13 Dec 2026: the tower merchant needs MERCHANT_ROOT)", str(closed))
	st["open_merchants"] = ["rune_merchant", "keeper"]
	var some: Array = bz._open_types()
	t.check("rune_merchant" in some and "packer" in some and "gambler" not in some,
		"MERCH_M1/M2: bought merchants (and legacy names) visit, others do not", str(some))
	g.unlocks.all_open = all_open
	if had: st["open_merchants"] = old
	else: st.erase("open_merchants")
	var changer := {"type": "money_changer", "rate": 16}
	var exchange := {"line_type": "exchange"}
	var before: int = bz._product_price(changer, exchange)
	var mods = g.mods
	g.mods = BuildMods.new()
	g.mods.add_entries([{"stat": "shop_price", "kind": "more", "value": -0.2}])
	t.check(bz._product_price(changer, exchange) == roundi(before * 0.8),
		"MERCH_K5: shop discounts apply to the money changer")
	g.mods = mods


## TW_SPEC_K1 / EV_N2 / V3S_HEIGHTS: the build preview ring includes build-mod range like the placed tower.
func _preview_range(g, t) -> void:
	var c: Vector2i = g.map.buildable[0]
	var item := {"tower": "hunter", "grade": 1}
	var before: float = g.body_range(item, c)
	var saved = g.mods
	var m = BuildMods.new()
	m.add_entries([{"stat": "range", "kind": "flat", "value": 0.5}])
	g.mods = m
	var after: float = g.body_range(item, c)
	g.mods = saved
	t.check(is_equal_approx(after - before, 0.5), "TW_SPEC_K1: preview ring shows the +0.5 range", "%.2f -> %.2f" % [before, after])


## AXIS_AREA_E1: a field made under a radius bonus keeps its unmodified radius for the visual scale.
func _field_visual_base(g, t) -> void:
	var saved = g.mods
	var m = BuildMods.new()
	m.add_entries([{"stat": "field_radius", "kind": "inc", "value": 0.2}])
	g.mods = m
	var n0: int = g.combat.fields.size()
	var Fields := preload("res://scripts/combat_fields.gd")
	var o := {"uid": "t.field", "rune": "fire", "family": "Field", "params": {"r": 0.5, "dur": 2.0, "kind": "fire_field"}, "slots": {}}
	Fields.make_field(g.combat, Vector2(g.map.buildable[0]), o, g.combat.ctx_new(-1, 0, null, 1.0, "fire"))
	g.mods = saved
	var ok: bool = g.combat.fields.size() > n0
	var f: Dictionary = g.combat.fields[-1] if ok else {}
	t.check(ok and is_equal_approx(float(f.get("vis_base_r", -1.0)), 0.5) and float(f.r) > 0.55,
		"AXIS_AREA_E1: field keeps vis_base_r so the disc grows with the radius bonus", str(f.get("r", "?")))


func _combat_modifiers(g, t) -> void:
	var cb = g.combat
	g._spawn("normal")
	var e = g.enemies.back()
	e.hp = 1000.0
	e.armor = 0.0
	e.control_resist = 0.0
	e.shield = 0.0
	var tid: int = g.place_tower(g.map.buildable[0], 0).tid
	var ctx: Dictionary = cb.ctx_new(tid, 0, null, 1.0, "fire")
	g.artifacts.add("V3_BARE_TARGET")
	g.artifacts.add("V3_HOT_GROUND")
	g.artifacts.add("V3_GROWING_FIELD")
	g.mods.add_entries([
		{"stat": "field_radius", "kind": "inc", "value": 0.4},
		{"stat": "field_duration", "kind": "inc", "value": 0.25},
		{"stat": "area_radius", "kind": "inc", "value": 0.4},
		{"stat": "status_duration", "kind": "inc", "value": 0.2},
		{"stat": "status_duration", "kind": "more", "value": 1.0, "filter": {"status": "cold"}},
	])
	ctx.path_s = e.s
	ctx.route_id = str(e.path.get_instance_id())
	ctx.route_curve = e.path
	var field := {"family": "CreateGroundField", "uid": "test.route", "rune": "wind", "slots": {},
		"params": {"r": 1.0, "route_radius": 1.0, "dur": 4.0, "kind": "test_route", "route_flow": {"mode": "rewind", "dist": 0.2}}}
	g.map.v3.elements.append({"type": "ash_ground", "cells": [e.cell()]})
	Fields.make_field(cb, e.tile_pos(), field, ctx)
	var band: Dictionary = cb.fields.back()
	t.check(is_equal_approx(float(band.route_radius), 1.4) and is_equal_approx(float(band.dur), 7.5),
		"AXIS_AREA_E1/E2 / V3_WIDE_RINGS / EV_M5: route band radius and duration include field and ash modifiers", str(band.get("dur")))
	Fields.grow_field(cb, band, 1.0)
	t.check(is_equal_approx(float(band.route_radius), 1.61) and is_equal_approx(float(band.r), float(band.route_radius)),
		"V3_GROWING_FIELD: route targeting and display share the radius", str(band.r))
	var wave: Dictionary = cb.mods_area_params({"family": "TravelingWave", "params": {"length": 3.0, "width": 0.5, "front_width": 0.4}})
	var meteor: Dictionary = cb.mods_area_params({"family": "MeteorFall", "rune": "meteor", "params": {"r": 0.65}})
	t.check(is_equal_approx(float(wave.length), 4.2) and is_equal_approx(float(wave.width), 0.7) and is_equal_approx(float(meteor.r), 0.91),
		"METEOR_K2 / AXIS_AREA_E1: wave dimensions and meteor victim radius scale")
	var burn := {"family": "ApplyStatus", "uid": "test.burn", "rune": "fire", "depth": 0, "slots": {},
		"params": {"status": "burn", "dur": 4.0, "dps": 10.0}}
	cb.apply_status(e, burn, ctx)
	var key := "burn|t%d|test.burn" % tid
	var record: Dictionary = e.st[key]
	t.check(is_equal_approx(float(record.left), 4.8), "AXIS_CONTROL_E1: status duration scales DoT lifetime", str(record.left))
	var hp: float = e.hp
	Statuses.dot_tick(cb, e, key, record)
	var tick: float = hp - e.hp
	hp = e.hp
	var charge := {"family": "ApplyStatus", "uid": "test.charge", "rune": "electric", "depth": 0, "slots": {},
		"params": {"status": "charge", "max": 1, "burst": 10.0, "stun": 1.0, "element": "electric"}}
	cb.apply_status(e, charge, ctx)
	var burst: float = hp - e.hp
	t.check(is_equal_approx(tick, 15.0) and is_equal_approx(burst, 15.0),
		"V3_HOT_GROUND / V3_BARE_TARGET: route band and bare-target bonuses reach ticks and discharge", "tick %.3f, burst %.3f" % [tick, burst])
	t.check(is_equal_approx(float(e.stun_until) - g.now, 1.2), "AXIS_CONTROL_E1: discharge stun duration scales")
	var cold := {"family": "ApplyStatus", "uid": "test.cold", "rune": "ice", "depth": 0, "slots": {},
		"params": {"status": "cold", "per_hit": 1, "threshold": 4, "freeze": 2.0}}
	cb.apply_status(e, cold, ctx)
	t.check(is_equal_approx(float(e.st["cold|test.cold"].left), 9.6), "V3S_ICE_HEART: cold lifetime receives the multiplier")
	e.remove_meta("cc_res")
	e.remove_meta("cc_last")
	cb.freeze(e, cold, 2.0, ctx, false)
	t.check(is_equal_approx(float(e.frozen_until) - g.now, 2.4), "AXIS_CONTROL_E1: freeze duration scales; cold multiplier stays on cold")
	e.remove_meta("cc_res")
	e.remove_meta("cc_last")
	t.check(is_equal_approx(cb.stun_dur(e, 1.0), 1.2), "AXIS_CONTROL_E1: raw stun sources use the same duration bonus")


func _artifact_receipts(g, t) -> void:
	var cb = g.combat
	var tower = g.place_tower(g.map.buildable[1], 0)
	g.artifacts.add("V3S_EARLY_MASTER")
	g.artifacts.map_state["early_master_tid"] = tower.tid
	var rune := {"rune": "fire", "grade": 1, "grafts": {}}
	tower.configure_body("hunter", 1)
	tower.set_rune(rune)
	t.check(int(tower.rune.grade) == 2 and int(tower.body_grade) == 2 and rune.grade == 1 and int(tower.inventory_rune().grade) == 1 and tower.inventory_body_grade() == 1,
		"V3S_EARLY_MASTER: temporary upgrades belong to the tower")
	var effects = cb.effects
	t.check(effects.real({"left": 1.0, "stacks": 1, "int": 3, "op": {"params": {"status": "bleed"}}}) == 3,
		"L04: bleed contributes extra intensity to the shared pool")
	var saved_ids: Array = g.artifacts.ids()
	for id in saved_ids: g.artifacts.remove(id)
	g.artifacts.add("E02")
	var ctx: Dictionary = cb.ctx_new(tower.tid, 0, {"left": 1})
	var op := {"family": "Damage", "uid": "r.native", "depth": 0, "params": {}}
	effects.graft(op, null, ctx)
	op.depth = 1
	ctx.budget.left = 0
	effects.graft(op, null, ctx)
	t.check(tower.artifact_echo_count == 0, "E02: native or budget-exhausted operations do not advance Echo Seed")


func _round_three(g, t) -> void:
	const Menu := preload("res://ui/meta_menu.gd")
	var cb = g.combat
	t.check(not Menu.uses_v3_transition({"run": []}, true, false)
		and not Menu.uses_v3_transition({"run": {"modifiers": "old"}}, true, false),
		"R3 F-01: malformed resume metadata safely uses the classic transition")
	var state: Dictionary = g.v3_state()
	state["seal_picked"] = {"id": "selected_third", "tier_add": 2}
	state["seal_offers"] = {"for": "2", "seals": [{"id": "plain"}]}
	t.check(g.v3_pick_seal().id == "selected_third" and not state.has("seal_picked"),
		"R3 seal preview: the chosen seal survives expiration of its offer")
	state.erase("seal_offers")
	var connection := Callable(g.structures, "_on_artifact_offer_requested")
	t.check(g.artifacts.offer_requested.is_connected(connection), "R3-02: active structures receive artifact offers")
	g.structures.dispose()
	t.check(not g.artifacts.offer_requested.is_connected(connection), "R3-02: disposed structures disconnect their offer signal")

	var tower = g.towers[0]
	tower.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	g.mods = BuildMods.new()
	g.mods.add_entries([
		{"stat": "range", "kind": "flat", "value": 0.6, "filter": {"rune": "fire"}},
		{"stat": "support_radius", "kind": "flat", "value": 0.5},
	])
	tower.configure_body("hunter", 1)
	t.check(is_equal_approx(g.body_range({"tower": "hunter", "grade": 1}, tower.cell), tower.range_tiles()),
		"R-07: same rune-filtered range in a swap preview and after placement")
	tower.configure_body("support_core", 1)
	t.check(is_equal_approx(g.body_range({"tower": "support_core", "grade": 1}, tower.cell), tower.range_tiles()),
		"R-06: supporter preview includes the placed supporter reach bonus")
	tower.configure_body("hunter", 1)

	var a = _enemy(g)
	var b = _enemy(g)
	a.hp = 10.0
	var ctx: Dictionary = cb.ctx_new(tower.tid)
	var support = cb.support
	support.active = true
	var row: Dictionary = support._rec_ally(tower.tid)
	row.conditional[99] = {"cond": {"hp_below": 0.4}, "transforms": {"Pierce": {"op": {"uid": "test.support"}, "k": 1.0, "sid": 99}}}
	var pierce := {"family": "Pierce"}
	var count_a: int = cb.CombatPropagators.with_support(cb, pierce, [], ctx, a).size()
	var count_b: int = cb.CombatPropagators.with_support(cb, pierce, [], ctx, b).size()
	t.check(count_a == 1 and count_b == 0, "R3 F-02: supporter transform follows the actual landing enemy")
	row.conditional.clear()
	row.patch["mana_mark"] = {"crystal_chance": 1.0}
	row.patch["bleed"] = {"wound_ext": 0.5}
	var mark := {"family": "ApplyStatus", "uid": "test.mark", "grade": 1, "depth": 0, "slots": {},
		"params": {"status": "mana_mark", "r": 1.0, "dur": 4.0, "mark_pct": 0.0}}
	cb.apply_status(b, mark, ctx)
	var mark_key := "mana_mark|t%d|test.mark" % int(tower.tid)
	t.check(is_equal_approx(float(b.st[mark_key].get("support_params", {}).get("crystal_chance", 0.0)), 1.0),
		"R3-03: Mana Mark keeps the supporter crystal rider")
	cb.deal(b, 2000.0, "physical", ctx)
	t.check(is_equal_approx(float(cb.stats.get("crystal.stone", 0.0)), 1.0), "R3-03 and F01: supported mark pays a stone on death")

	var bleed := {"family": "ApplyStatus", "uid": "test.bleed", "rune": "blood", "depth": 0, "slots": {},
		"params": {"status": "bleed", "dur": 4.0, "per_tile": 0.0, "max_int": 2}}
	cb.apply_status(a, bleed, ctx)
	var bleed_key := "bleed|t%d|test.bleed" % int(tower.tid)
	cb._after_move(a, 1.0, false)
	t.check(is_equal_approx(float(a.st[bleed_key].left), 4.5), "R3-04: Movement Refresh lengthens the stored bleed")
	support.active = false
	support.ally.clear()


func _enemy(g):
	g._spawn("normal")
	var e = g.enemies.back()
	e.max_hp = 1000.0
	e.hp = 1000.0
	e.armor = 0.0
	e.control_resist = 0.0
	e.shield = 0.0
	return e


func _additional_artifact_effects(g, t) -> void:
	var cb = g.combat
	var tower = g.towers[0]
	var e = _enemy(g)
	g.artifacts.remove("E02")
	for id in ["L01", "L05", "E05", "V3_BLOOD_MOON"]:
		g.artifacts.add(id)
	var ctx: Dictionary = cb.ctx_new(tower.tid)
	var poison := {"family": "ApplyStatus", "uid": "test.poison", "rune": "poison", "depth": 0, "slots": {},
		"params": {"status": "poison", "dur": 4.0, "dps": 1.0, "max_stacks": 5, "acid_shred": 0.03}}
	cb.apply_status(e, poison, ctx, 3)
	t.check(int(e.st.get("cold|artifact.chill.test.poison", {}).get("stacks", 0)) == 3,
		"L01: a single application granting three Poison stacks also adds three Cold")
	var bleed := {"family": "ApplyStatus", "uid": "test.bleed", "rune": "blood", "depth": 0, "slots": {},
		"params": {"status": "bleed", "dur": 4.0, "rupture": 20.0}}
	var hp: float = e.hp
	Statuses.rupture(cb, e, {"op": bleed, "int": 2}, ctx)
	t.check(is_equal_approx(hp - float(e.hp), 25.0), "V3_BLOOD_MOON: +25% reaches native rupture")
	var key := "poison|t%d|test.poison" % int(tower.tid)
	tower.timer = 7.0
	tower.body_timer = 7.0
	cb.effects.expiring(e, key, e.st[key])
	t.check(tower.timer == 0.0 and tower.body_timer == 0.0, "E05: spark readies both tower clocks")
	var death_snapshot: Array = [{"family": "poison", "rec": e.st[key]}]
	cb.effects.death(e, death_snapshot, ctx)
	var field: Dictionary = cb.fields.back()
	t.check(field.kind == "artifact_garden" and float(field.expand) > 0.0
		and is_equal_approx(float(field.native[0].params.dur), float(e.st[key].left)),
		"L05: garden copies remaining duration and uses the expanded radius")


func _ash_map(t) -> void:
	const Strip := preload("res://scripts/world/strip_gen.gd")
	var request := {"v3_map": {"gen": 3, "elements_open": ["ash_ground"]}}
	var m := Strip.generate(17, request)
	var ash: Array = m.v3.elements.filter(func(el): return el.type == "ash_ground")
	var cells: Array = ash[0].cells if ash.size() == 1 else []
	var props: Array = m.props.filter(func(prop): return prop.get("ash_ground", false))
	t.check(cells.size() == 4 and props.size() == 4 and cells.all(func(c): return c in m.path and not c in m.buildable),
		"EV_M5: four road cells use the existing ash and cinder props")
	request.v3_map.gen = 2
	m = Strip.generate(17, request)
	t.check(not m.v3.elements.any(func(el): return el.type == "ash_ground"), "EV_M5: gen 2 ignores Ash Ground")


func _legion_hive(g, t) -> void:
	var minis = g.combat.minis
	var tower = g.towers[0]
	var e = _enemy(g)
	var damage := {"family": "Damage", "uid": "test.hive_bite", "depth": 1, "slots": {},
		"params": {"amount": 10.0, "element": "physical"}}
	var hive := {"family": "SummonHive", "uid": "test.hive", "depth": 1,
		"slots": {"attack": [damage]}, "params": {"life": 10.0, "beetles": 3, "brood": 1}}
	var ctx: Dictionary = g.combat.ctx_new(tower.tid)
	for id in g.artifacts.ids():
		g.artifacts.remove(id)
	t.check(g.artifacts.add("L03"), "L03: equip Legion for the brood quota fixture")
	for i in 3:
		minis.spawn(hive, e, e.tile_pos(), ctx)
	t.check(minis.active_units(tower.tid) == 18, "L03: a third brood cannot overshoot the 24-unit quota")
	minis.clear_owner(tower.tid)
	g.artifacts.remove("L03")
	g.mods.add_entries([{"stat": "v3_hive_giant_beetle", "kind": "flag", "value": 1.0,
		"filter": {"rune": "hive"}, "params": {"count": 1, "scale": 1.6}}])
	minis.spawn(hive, e, e.tile_pos(), ctx)
	var home: Dictionary = minis.list.back()
	e.hp = 1.0
	minis._strike(home, e)
	t.check(not e.alive and home.giant and home.children.is_empty(), "R-05: grafted giant beetle kills without producing offspring")
	minis.clear_owner(tower.tid)


func _crystal_fallback(g, t) -> void:
	var before: int = g.map.v3.elements.size()
	g.map.v3.extra_mana_crystals_applied = 0
	g.artifacts.map_state["crystal_heart_placed"] = true
	V3Artifacts.ensure_extra_crystal(g)
	var crystal: Dictionary = g.map.v3.elements.back()
	var cell: Vector2i = crystal.cells[0]
	t.check(g.map.v3.elements.size() == before + 1 and crystal.type == "mana_crystal"
		and not g.wb.buildable_all.has(cell), "V3S_CRYSTAL_HEART: failed generation triggers a visible, reserved fallback even with an old save flag")
	V3Artifacts.ensure_extra_crystal(g)
	t.check(g.map.v3.elements.size() == before + 1, "V3S_CRYSTAL_HEART: repeated map-start calls do not add another crystal")


func _graft_coupon(g, t) -> void:
	var coupon := {"type": "graft_coupon", "maps_left": 2,
		"params": {"count": 1, "discount": 1.0, "starts_next_map": true}}
	g.v3_state().ledger = [coupon]
	g.craft.base = t.node("fire", 3)
	g.craft.pending = {"burn": [t.node("ice", 2)]}
	t.check(g.v3_coupon_mult() == 1.0 and g.craft_fee() > 0, "E2: the next-map coupon is dormant")
	coupon.params.starts_next_map = false
	var mana: float = g.mana
	var success: bool = g.craft_fee() == 0 and g.store.craft()
	t.check(success and g.mana == mana and g.v3_state().ledger.is_empty(),
		"E2: a successful free graft consumes the coupon without spending mana")
