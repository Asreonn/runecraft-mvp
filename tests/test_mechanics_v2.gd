extends RefCounted
## Graft strength model in the Godot compiler / combat. Superseded by Rune Kit vNext (2026-11-09): one central
## trigger-pressure normalization replaces width ×0.75^rank, depth ×0.80, carrier coefficients and generation caps.
## What remains true is restated: host ops are never scaled, utility statuses keep full strength, wide stacking is
## bounded by its cost and by "each HP converts once", depth costs ×0.9 per extra level, payload order is stable.

func _sum(ops: Array, fam: String, key: String, min_depth := 1) -> Array:
	var tot := 0.0
	var mx := 0.0
	for o in ops:
		if o.family == fam and int(o.depth) >= min_depth and o.params.has(key):
			tot += float(o.params[key])
			mx = maxf(mx, float(o.params[key]))
	return [tot, mx]


func run(game, t) -> void:
	var rl = game.rl
	t.check(rl.model() == "vnext", "spec selects the Rune Kit vNext model")
	var pv: Dictionary = game.spec.vnext.pressure
	var one: Dictionary = rl.compile_recipe("fire3{fire_hit:[mana3]}")
	var many_text := "fire3{fire_hit:[%s]}" % ",".join(PackedStringArray(_n("mana3", 64)))
	var s1 := _sum(one.ops, "ManaSiphon", "siphon")
	var s64 := _sum(rl.compile_recipe(many_text).ops, "ManaSiphon", "siphon")
	t.check(absf(s64[1] - s1[1]) < 1e-9, "each Mana donor keeps its own normalized rate (no hidden width discount)")
	t.check(rl.cost(many_text).total_mana > 1000000, "64 stacked donors are bounded by the graft fee growth", str(rl.cost(many_text).total_mana))
	var d64text := "fire3{fire_hit:[%s]}" % ",".join(PackedStringArray(_n("fire1", 64)))
	var host: Dictionary = rl.compile_recipe("fire3")
	var hd: float = _sum(host.ops, "Damage", "amount", 0)[0]
	var hd64: float = _sum(rl.compile_recipe(d64text).ops, "Damage", "amount", 0)[0] - _sum(rl.compile_recipe(d64text).ops, "Damage", "amount")[0]
	t.check(absf(hd - hd64) < 1e-9, "host damage is never scaled by grafts")
	# depth: ×0.9 per extra graft level on top of the node's own pressure (both nodes ride the same hit cadence)
	var nest: Dictionary = rl.compile_recipe("fire1{fire_hit:[fire1{fire_hit:[fire1]}]}")
	var m := {}
	for o in rl.walk(nest.ops):
		if o.family == "Damage" and int(o.depth) > 0:
			m[int(o.depth)] = float(o.params.pressure.m)
	t.check(m.has(1) and m.has(2) and absf(m[2] / m[1] - float(pv.depth_base)) < 1e-6, "depth costs ×%s per extra level" % str(pv.depth_base), str(m))
	var slows: Array = []
	for o in rl.walk(rl.compile_recipe("fire3{fire_hit:[ice2:chill,ice2:chill,ice2:chill]}").ops):
		if o.family == "ApplyStatus" and o.params.status == "slow":
			slows.append(float(o.params.pct))
	t.check(slows.size() == 3 and slows.min() == slows.max() and is_equal_approx(slows[0], float(rl.grade_stats("ice", 2).slow)), "control statuses keep their full strength (no damage normalization)")
	var cb = game.combat
	t.check(cb.gen_limit({"depth": 40}) >= 1 << 30, "vNext: no generation cap (lineage guards recursion)")
	# parity C1: payload order is stable - Burn before the donors' Wet, like Python
	game.start_wave()
	game._spawn("normal")
	var e = game.enemies.back()
	e.hp = 1e7
	var prog: Dictionary = rl.compile_recipe("fire3{fire_hit:[water3:wet,water3:wet,water3:wet,water3:wet,water3:wet]}")
	cb.run_event(prog.ops.filter(func(o): return o.family not in ["SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"]), e, e.tile_pos(), cb.ctx_new(0))
	t.check(e.st.size() == 6, "fire burn + 5 wet donors keep 6 statuses", str(e.st.keys()))
	var burn_left := -1.0
	for k in e.st:
		if str(k).begins_with("burn|"):
			burn_left = float(e.st[k].left)
	t.check(absf(burn_left - float(rl.grade_stats(game.spec.runes.fire, 3).burn_dur)) < 1e-6, "burn keeps its full authored duration (not doused by later Wet of same hit)", str(burn_left))
	t.finish()


func _n(r: String, n: int) -> Array:
	var a := []
	for i in n:
		a.append(r)
	return a
