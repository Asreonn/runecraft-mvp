extends RefCounted
## Mixed wave release (quality pass 2026-11-27, contract §6; v2 final polish: spread meeting points; spec waves.mix_release): fast units are spread through
## the army order and held back so they meet the army mid-path. Counts and kinds never change, the plan is
## deterministic, the slower kinds keep the old cadence, the switch restores the old flow, and every unit spawns.

func _counts(a: Array) -> Dictionary:
	var c := {}
	for k in a: c[str(k)] = int(c.get(str(k), 0)) + 1
	return c


func _spawn_times(g, n: int) -> Dictionary:
	g.wave = n - 1
	g.wave_state = "build"
	g.castle_hp = 1000000000
	g.start_wave()
	var planned: int = g.to_spawn.size()
	var t := 0.0
	var first := {}
	var seen := {}
	while (not g.to_spawn.is_empty()) and t < 240.0:
		g._waves(0.05)
		t += 0.05
		for e in g.enemies:
			if not seen.has(e.eid):
				seen[e.eid] = true
				first[e.eid] = [t, str(e.kind)]
	var out := {"planned": planned, "spawned": seen.size(), "times": first.values()}
	for e in g.enemies: e.queue_free()
	g.enemies.clear()
	return out


func run(g, t) -> void:
	t.context = "spawn_mix"
	var rule: Dictionary = g.spec.waves.get("mix_release", {})
	t.check(bool(rule.get("enabled", false)) and rule.get("meet") is Array and rule.meet.size() == 2, "the spec enables the mixed release with a band of meeting points (v2)")
	# v2 (final polish 2026-11-27): meeting points spread over the band, one per stratum, seeded and shuffled
	var band: Array = rule.meet
	var pts: Array = g.mix_meet_points(8, rule, 77)
	var sorted_pts := pts.duplicate()
	sorted_pts.sort()
	var strata_ok := true
	for i in 8:
		var lo: float = float(band[0]) + (float(band[1]) - float(band[0])) * i / 8.0
		strata_ok = strata_ok and float(sorted_pts[i]) >= lo and float(sorted_pts[i]) <= lo + (float(band[1]) - float(band[0])) / 8.0
	t.check(strata_ok, "eight fast units meet at eight different stretches of the band", str(sorted_pts))
	t.check(pts != sorted_pts and pts == g.mix_meet_points(8, rule, 77) and pts != g.mix_meet_points(8, rule, 78), "which unit meets where is shuffled, deterministic per seed")
	var v1_rule := rule.duplicate()
	v1_rule.erase("meet")
	t.check(g.mix_meet_points(3, v1_rule, 77) == [0.6, 0.6, 0.6], "without a band every unit meets at `at` (the v1 rule)")
	var n := 13
	var on: Array = g.wave_schedule(n)[0]
	var on2: Array = g.wave_schedule(n)[0]
	t.check(on == on2, "the plan is deterministic for a seed and wave")
	g.spec.waves.mix_release.enabled = false
	var off: Array = g.wave_schedule(n)[0]
	t.check(_counts(on) == _counts(off) and on.size() == off.size(), "same kinds and counts with and without mixing", str([_counts(on), _counts(off)]))
	# fast units are spread through the body, not bunched at the front
	var fast_idx: Array = []
	for i in on.size():
		if str(on[i]) == "fast": fast_idx.append(i)
	if fast_idx.size() >= 3:
		var third: int = on.size() / 3
		t.check(fast_idx.any(func(i): return i < third) and fast_idx.any(func(i): return i >= on.size() - third - 3), "fast units reach the early and late part of the order", str(fast_idx))
	t.check(on.find("support") == -1 or on.rfind("support") >= on.size() - _counts(on).get("support", 0) - _counts(on).get("mage", 0), "healers / casters stay at the rear")
	# release plan: only fast units are held, the hold grows with the path left
	var gaps: Array = []
	for k in on: gaps.append(0.2)
	g.spec.waves.mix_release.enabled = true
	var plan_near: Array = g.mix_release_plan(on, gaps, (g.wb.curve.get_baked_length() * 0.5) - 20.0)
	var plan_far: Array = g.mix_release_plan(on, gaps, 0.0)
	var only_fast := true
	var grows := true
	for i in on.size():
		if str(on[i]) != "fast": only_fast = only_fast and float(plan_far[i]) == 0.0
		else: grows = grows and float(plan_far[i]) > float(plan_near[i])
	t.check(only_fast, "slower kinds are never held")
	t.check(grows, "a longer path holds fast units longer (they catch up on the way)")
	# a real wave: everything spawns, fast units leave later, the others keep the old timeline
	var mixed := _spawn_times(g, n)
	g.spec.waves.mix_release.enabled = false
	var old := _spawn_times(g, n)
	g.spec.waves.mix_release.enabled = true
	t.check(mixed.planned == mixed.spawned and old.planned == old.spawned and mixed.spawned == old.spawned, "every planned unit spawns (no loss, no duplicates)", str([mixed.planned, mixed.spawned, old.spawned]))
	var last_slow := func(times: Array) -> float:
		var m := 0.0
		for r in times:
			if str(r[1]) != "fast": m = maxf(m, float(r[0]))
		return m
	var last_fast := func(times: Array) -> float:
		var m := 0.0
		for r in times:
			if str(r[1]) == "fast": m = maxf(m, float(r[0]))
		return m
	var slow_old: float = last_slow.call(old.times)
	var slow_new: float = last_slow.call(mixed.times)
	t.check(absf(slow_new - slow_old) <= 1.0, "the slower army keeps its old release timeline (±1 s)", "%.2f vs %.2f" % [slow_new, slow_old])
	t.check(fast_idx.is_empty() or last_fast.call(mixed.times) > last_fast.call(old.times), "fast units leave later than in the burst")
	t.finish()
