extends RefCounted
## Rune Mechanics v2 in the Godot compiler / combat: spec depth, width ×0.75^rank per effect family on one
## event (no floor), host ops never scaled, utility statuses not width-scaled, generation allowance per depth.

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
	t.check(rl.model() == "v2", "spec selects Rune Mechanics v2")
	var c: Dictionary = game.spec.coefficients
	var host: Dictionary = rl.compile_recipe("fire3")
	var one: Dictionary = rl.compile_recipe("fire3{fire_hit:[mana3]}")
	var many: Dictionary = rl.compile_recipe("fire3{fire_hit:[%s]}" % ",".join(PackedStringArray(_n("mana3", 64))))
	var s1 := _sum(one.ops, "ManaSiphon", "siphon")
	var s64 := _sum(many.ops, "ManaSiphon", "siphon")
	t.check(s64[0] <= s1[1] / (1.0 - float(c.width_decay)) + 1e-9, "64 Mana donors: total siphon below 4× one donor", "%.4f vs %.4f" % [s64[0], s1[1]])
	t.check(absf(s64[1] - s1[1]) < 1e-9, "strongest Mana donor keeps full value")
	var d1 := _sum(rl.compile_recipe("fire3{fire_hit:[fire1]}").ops, "Damage", "amount")
	var d64 := _sum(rl.compile_recipe("fire3{fire_hit:[%s]}" % ",".join(PackedStringArray(_n("fire1", 64)))).ops, "Damage", "amount")
	t.check(d64[0] < d1[1] * 4.0, "64 same-element damage donors stay below 4× one (no floor)", "%.3f" % d64[0])
	var hd: float = _sum(host.ops, "Damage", "amount", 0)[0]
	var hd64: float = _sum(rl.compile_recipe("fire3{fire_hit:[%s]}" % ",".join(PackedStringArray(_n("fire1", 64)))).ops, "Damage", "amount", 0)[0] - d64[0]
	t.check(absf(hd - hd64) < 1e-9, "host damage is never width-scaled")
	# Depth follows the shared mechanics spec (AO6: 0.80, carrier 1 on fire_hit).
	var base: float = rl.grade_stats(game.spec.runes.fire, 1).hit
	var nest: Dictionary = rl.compile_recipe("fire1{fire_hit:[fire1{fire_hit:[fire1]}]}")
	var depths := {}
	for o in nest.ops:
		if o.family == "Damage":
			depths[int(o.depth)] = float(o.params.amount)
	# both donors land on the same hit event, so the deeper (weaker) one also takes the rank-1 width factor 0.75
	t.check(absf(depths.get(1, 0.0) - base * float(c.depth_damage)) < 1e-6 and absf(depths.get(2, 0.0) - base * pow(float(c.depth_damage), 2) * float(c.width_decay)) < 1e-6, "spec depth per graft level (+ width rank on one event)", str(depths))
	# utility statuses are not width-scaled (strongest wins at runtime)
	var slows: Array = []
	for o in rl.walk(rl.compile_recipe("fire3{fire_hit:[ice2,ice2,ice2]}").ops):
		if o.family == "ApplyStatus" and o.params.status == "slow":
			slows.append(float(o.params.pct))
	t.check(slows.size() == 3 and slows.min() == slows.max(), "slow from three donors: same strength each (utility, strongest wins)")
	# generation allowance: depth 1 → 2, depth 4 → 5, never ≥ hard cap
	var cb = game.combat
	t.check(cb.gen_limit({"depth": 1}) == 2 and cb.gen_limit({"depth": 4}) == 5 and cb.gen_limit({"depth": 40}) == int(game.spec.budgets.max_generation_hard), "generation allowance grows with recipe depth, capped")
	t.check(cb.no_spread_gen() >= cb.gen_limit({"depth": 40}), "later status ticks never spread")
	# parity C1 (found by Codex c2): payload order must be stable — Burn before the donors' Wet, like Python
	game.start_wave()
	game._spawn("normal")
	var e = game.enemies.back()
	e.hp = 1e7
	var prog: Dictionary = rl.compile_recipe("fire3{fire_hit:[water3,water3,water3,water3,water3]}")
	cb.run_event(prog.ops.filter(func(o): return o.family not in ["SummonVolcano", "SummonGolem", "SummonHive", "MeteorCall"]), e, e.tile_pos(), cb.ctx_new(0))
	t.check(e.st.size() == 6, "fire + 5 water donors keep 6 statuses (Python reference: 6)", str(e.st.keys()))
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
