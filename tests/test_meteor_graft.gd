extends RefCounted
## M01/M06/M07 regressions restated for Rune Kit vNext (2026-11-09): a grafted meteor falls on EVERY host event
## (each bounce of every attack - the M06/M07 node cooldown and 1/sqrt(k) repeat rule are gone), keeps the
## triggering event's power, is normalized by trigger pressure at compile time, and dies with its owner. Plus the
## M01 view-only trail checks.

const Geometry := preload("res://scripts/combat_geometry.gd")
const Propagators := preload("res://scripts/combat_propagators.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")


func run(game, t) -> void:
	t.context = "meteor_graft/compiler"
	var rl = game.rl
	var c: Dictionary = rl.compile_recipe("electric5{chain:[meteor3:meteor_strike]}")
	var falls: Array = rl.walk(c.ops).filter(func(o): return o.family == "MeteorFall")
	t.check(falls.size() == 1 and int(falls[0].params.n) == 1, "a picked Meteor Fall compiles one meteor per event")
	if not falls.is_empty():
		var imp: Array = falls[0].slots.get("impact", [])
		t.check(not imp.is_empty() and str(imp[0].params.element) == "impact", "Mode B meteor hits in its native impact element (K-V4-02)")
		t.check(float(falls[0].params.pressure.r) > 1.0 and float(falls[0].params.pressure.m) < 1.0, "five bounces raise trigger pressure and lower per-contact power", str(falls[0].params.pressure))
		t.check(not falls[0].params.has("icd"), "no node cooldown")
	for lang in ["en", "tr"]:
		rl.set_locale("res://scripts/locale/%s.json" % lang)
		t.check(rl.picked_export_preview(rl.parse("meteor3"), "meteor_strike", "retarget", rl.parse("electric5"), "chain").contains(rl.op_text(falls[0])), "%s preview is the compiled meteor" % lang)
	rl.set_locale("res://scripts/locale/en.json")
	for row in [["meteor3", "SpawnFragments"], ["meteor4", "ExpandingRing"], ["meteor5", "MultiImpact"], ["electric5{chain:[meteor5:meteor_shower]}", "ScatteredImpacts"]]:
		var branch_ops: Array = rl.walk(rl.compile_recipe(row[0]).ops).filter(func(o): return o.family == row[1])
		t.check(not branch_ops.is_empty() and branch_ops.all(func(o): return bool(o.params.get("impact_group", false))),
			"%s declares a separate per-impact delivery group" % row[1])

	t.context = "meteor_graft/runtime"
	game = await t.fresh_game()
	V.reset(game)
	var es: Array = V.enemies(game, 8, 6.0, 0.3)
	var cb = game.combat
	var first = es[0]
	var compiled: Dictionary = game.rl.compile_recipe("electric5{chain:[meteor3:meteor_strike]}")
	cb.run_event(compiled.ops, first, first.tile_pos(), cb.ctx_new(0, 0, null, 0.25))
	var hops: float = cb.stats.get("prop.ChainTransfer.hit", 0)
	t.check(hops == 5.0, "five deterministic bounces")
	t.check(cb.stats.get("meteor.graft.scheduled", 0) == hops, "a meteor on each of the five bounces")
	cb.run_event(compiled.ops, first, first.tile_pos(), cb.ctx_new(0, 0, null, 0.25))
	t.check(cb.stats.get("meteor.graft.scheduled", 0) == hops * 2.0, "the next attack drops its meteors too (no cooldown)")
	V.advance(game, 1.0, 0.1)
	t.check(cb.stats.get("meteor.graft.impact", 0) + cb.stats.get("meteor.graft.miss", 0) == hops * 2.0, "every meteor lands")
	V.reset(game)
	es = V.enemies(game, 2, 6.0, 0.3)
	var grouped_fall: Dictionary = game.rl.walk(game.rl.compile_recipe("fire1{fire_hit:[meteor1:meteor_strike]}").ops).filter(func(o): return o.family == "MeteorFall")[0]
	var grouped: Dictionary = cb.ctx_new(2)
	grouped.impact_group_uid = "meteor.branch.test"
	grouped.impact_group_seen = {}
	var grouped_damage: Array = grouped_fall.slots.impact.duplicate(true)
	for grouped_op in grouped_damage:
		grouped_op.params.erase("pressure")
	var grouped_deferred: Array = []
	Propagators.transfer(cb, grouped_deferred, grouped_damage, [], es[0], grouped)
	var grouped_first_damage: float = cb.damage_real
	var child_group: Dictionary = cb.child_ctx(grouped, 1, 1.0)
	Propagators.transfer(cb, grouped_deferred, grouped_damage, [], es[0], child_group)
	t.check(cb.damage_real == grouped_first_damage, "a duplicate carrier is rejected before any carried damage")
	Propagators.transfer(cb, grouped_deferred, grouped_damage, [], es[1], child_group)
	t.check(cb.stats.get("impact_group.delivery", 0) == 2 and cb.stats.get("impact_group.duplicate", 0) == 1,
		"one branch skips a repeated target but still delivers to a distinct target")
	var separate_branch: Dictionary = cb.ctx_new(2)
	separate_branch.impact_group_uid = "meteor.after_ring.test"
	separate_branch.impact_group_seen = {}
	Propagators.transfer(cb, grouped_deferred, grouped_damage, [], es[0], separate_branch)
	t.check(cb.stats.get("impact_group.delivery", 0) == 3, "a separate Meteor branch may hit the same target")
	var nested_slow: Dictionary = game.rl.compile_recipe("ice2").ops.filter(func(o): return o.family == "ApplyStatus" and o.params.status == "slow")[0].duplicate(true)
	nested_slow.slots["apply"] = grouped_damage
	var rain_group: Dictionary = cb.ctx_new(2)
	rain_group.impact_group_uid = "meteor.rain.test"
	rain_group.impact_group_seen = {}
	var rain_stub := {"uid": "rain.test"}
	var rain_before: float = cb.damage_real
	Geometry._deliver_hit(cb, grouped_deferred, rain_stub, "scatter", [nested_slow], [], grouped_damage, es[0], rain_group, rain_group)
	var rain_once: float = cb.damage_real
	Geometry._deliver_hit(cb, grouped_deferred, rain_stub, "scatter", [nested_slow], [], grouped_damage, es[0], rain_group, rain_group)
	t.check(rain_once > rain_before and cb.damage_real == rain_once, "overlapping rain admits native and nested status payload exactly once")
	t.check(is_equal_approx(rain_once - rain_before, 2.0 * grouped_first_damage), "an admitted carrier preserves a same-target status subtree and native payload")
	# Real scheduled rain: all three discs overlap, one contact for the whole branch.
	var rain_op := {"uid": "scheduled.rain", "family": "ScatteredImpacts", "params": {"n": 3, "spread": 0.0, "r": 0.5, "delay": 0.1, "stagger_s": 0.1, "frac": 1.0, "impact_group": true}, "slots": {}, "depth": 0}
	es[1].global_position = es[0].global_position + Vector3(0.2, 0, 0)
	var rain_carry: Dictionary = cb.ctx_new(2)
	rain_carry.carried = grouped_damage
	var rain_damage_before: float = cb.damage_real
	cb.run_event([rain_op], es[0], es[0].tile_pos(), rain_carry)
	V.advance(game, 0.5, 0.05)
	t.check(is_equal_approx(cb.damage_real - rain_damage_before, grouped_first_damage * 2.0), "three overlapping scheduled discs hit each of two targets once", "actual=%f expected=%f deliveries=%s duplicates=%s" % [cb.damage_real - rain_damage_before, grouped_first_damage * 2.0, cb.stats.get("impact_group.delivery", 0), cb.stats.get("impact_group.duplicate", 0)])
	# Event power is kept through the delay.
	V.reset(game)
	es = V.enemies(game, 1, 6.0, 0.3)
	var single: Dictionary = game.rl.compile_recipe("fire1{fire_hit:[meteor1:meteor_strike]}")
	var fall: Dictionary = game.rl.walk(single.ops).filter(func(o): return o.family == "MeteorFall")[0]
	var damage0: float = cb.damage_real
	cb.run_event(single.ops.filter(func(o): return o.family == "MeteorFall"), es[0], es[0].tile_pos(), cb.ctx_new(2, 0, null, 0.125))
	V.advance(game, 1.0, 0.1)
	t.check(is_equal_approx(cb.damage_real - damage0, float(fall.slots.impact[0].params.amount) * 0.125), "a delayed meteor keeps the event power", "%f vs %f" % [cb.damage_real - damage0, float(fall.slots.impact[0].params.amount) * 0.125])
	for donor in ["volcano3:lava_blob", "golem3:golem_punch", "hive3:beetle_bite"]:
		var ops: Array = game.rl.compile_recipe("fire3{fire_hit:[" + donor + "]}").ops
		var summon: Dictionary = ops.filter(func(o): return o.params.get("mini", 0))[0]
		cb.minis.spawn(summon, es[0], es[0].tile_pos(), cb.ctx_new(2, 0, null, 0.125))
		t.check(is_equal_approx(float(cb.minis.list.back().power), 0.125), "%s inherits the same event power" % donor)
	cb.run_event([fall], es[0], es[0].tile_pos(), cb.ctx_new(2, 0, null, 0.125))
	cb.minis.clear_owner(2)
	damage0 = cb.damage_real
	V.advance(game, 1.0, 0.1)
	t.check(cb.damage_real == damage0 and cb.stats.get("meteor.graft.cancelled", 0) == 1, "clearing the owner cancels a pending meteor")
	V.reset(game)

	t.context = "meteor_graft/trail"
	var vf = game.vfx
	var calls := [0]
	vf.set_cosmetics(true)
	vf.meteor(Vector3(10, 0, 10), 0.8, func(): calls[0] += 1)
	var mover: Dictionary = vf.movers.back()
	t.check(mover.trail_style == "fire" and mover.style == "impact", "independent fire trail and impact styles")
	# Source/export geometry is checked independently by tools/meteor_rock_v2.py verify.
	t.check(FileAccess.file_exists("res://assets/summons/meteor_rock_v2.glb"), "versioned rock-only GLB exists")
	var motes: int = vf.kit.total_emits()
	vf._update_movers(0.4)
	t.check(vf.kit.total_emits() > motes, "meteor embers use the shared particle batch")
	t.check(calls[0] == 0 and is_equal_approx(float(mover.dur), 0.8), "trail never changes callback timing")
	vf._update_movers(0.4)
	vf._update_movers(0.4)
	t.check(calls[0] == 1, "meteor callback fires exactly once")
	vf.set_cosmetics(false)
	vf.meteor(Vector3.ZERO, 0.8, func(): calls[0] += 1)
	vf._update_movers(0.8)
	t.check(calls[0] == 2, "cosmetics off still delivers exactly once")
	t.finish()
