extends RefCounted

func run(g, t) -> void:
	t.context = "phase2_traits"
	const Enemy = preload("res://scripts/enemy.gd")
	const Clear = preload("res://tools/enemy_lane_probe.gd")
	var original_spec: Dictionary = g.spec.duplicate(true)
	var original_now: float = g.now
	var types: Dictionary = Enemy.get_types(g.spec)
	for kind in ["normal", "fast", "brute", "boss"]:
		t.check(int(types[kind].stones) == {"normal":1,"fast":1,"brute":3,"boss":10}[kind], kind + " fixed stone reward")
	g.spec["enemies"] = {"boss":{"control_resist":0.5,"mana":17.0}}
	g._spawn("boss", 6.0, 0)
	var e = g.enemies.back()
	e.sync_position()
	t.check(is_equal_approx(e.control_factor(), 0.5) and e.mana_reward == 17.0, "spawn consumes data traits and kind mana")
	var cold: Dictionary = g.rl.compile_recipe("ice3").ops.filter(func(o): return o.family == "ApplyStatus" and o.params.get("status") == "cold")[0]
	g.combat.freeze(e, cold, 2.0, g.combat.ctx_new(0), false)
	t.check(is_equal_approx(e.frozen_until - g.now, 1.0), "resistance halves freeze duration")
	e.frozen_until = -1.0
	e.st["slow|test"] = {"pct":0.6,"left":10.0}
	t.check(is_equal_approx(e.speed_factor(g.now), 0.7), "resistance halves slow magnitude")
	e.st.clear()
	var stun: Dictionary = {"uid":"test.stun","params":{"status":"stun","dur":2.0},"slots":{}}
	var saturated: float = float(e.get_meta("cc_res", 0.0))
	t.check(saturated > 0.0, "vNext: the freeze built target control saturation", str(saturated))
	e.remove_meta("cc_res")                      # isolate the data trait from vNext control saturation
	g.combat.apply_status(e, stun, g.combat.ctx_new(0))
	t.check(is_equal_approx(e.stun_until - g.now, 1.0), "resistance halves stun duration")
	Clear.clear(g)
	g.spec["waves"]["army"] = {"camp_patterns":[{"sequence":["fast"],"cadence":0.1},{"sequence":["brute"],"cadence":0.2}]}
	# This contract is the authored-pattern path; the locked BA18 data also enables seeded camp templates.
	g.spec.waves["use_camp_templates"] = false; g.spec.waves["enemy_system_v2"] = false
	for n in [1,5,6,10,11,15]:
		var plan: Array = g.wave_schedule(n)
		var expected: String = "fast" if ((n - 1) / 5) % 2 == 0 else "brute"
		t.check(plan[0].all(func(k): return k == expected or k == "boss"), "wave %d camp archetype consumes data" % n)
		t.check(plan[0].size() == g.wave_plan_count(n), "wave %d count agrees with schedule" % n)
		var gap: float = 0.1 if expected == "fast" else 0.2
		t.check(is_equal_approx(float(plan[1][0]),gap), "wave %d data cadence" % n)
	g.spec = original_spec
	g.now = original_now
	t.finish()
