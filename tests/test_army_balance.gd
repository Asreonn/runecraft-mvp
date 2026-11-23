extends RefCounted
func run(g, t) -> void:
	t.context = "army_balance"
	var c: Dictionary = g.spec.coefficients
	t.check(is_equal_approx(c.depth_damage, 1.0) and is_equal_approx(c.depth_economy, 0.72) and is_equal_approx(c.host_grade_scale, 0.15), "BA18 damage depth 1.0 (user), economy depth 0.72, host grade scale 0.15")
	t.check(is_equal_approx(c.width_decay, 0.75) and is_equal_approx(c.depth_control, 0.85), "width and control coefficients preserved")
	for pair in [["dot_tick", 0.45], ["status_apply", 0.6], ["field", 0.3], ["impact_area", 0.6]]:
		t.check(is_equal_approx(g.spec.carriers[pair[0]].coef, pair[1]), "AO6 spec carrier: " + str(pair[0]))
	var compiled: Dictionary = g.rl.compile_recipe("fire3{fire_hit:[mana3:mana_siphon]}")
	for op in compiled.ops:
		if op.family == "ManaSiphon":
			# vNext: one economy normalization, R^-0.70 x 0.9^(depth-1) from the node's trigger pressure (no flat x0.72).
			t.check(is_equal_approx(op.params.siphon, float(g.rl.grade_stats("mana", 3).siphon) * float(op.params.pressure.econ)), "vNext: grafted economy rate follows the pressure model")
	var meteor: Dictionary = g.rl.compile_recipe("meteor3")
	for op in meteor.ops:
		if op.family == "AreaImpact":
			t.check(is_equal_approx(op.params.frac, 0.6 * float(c.area_secondary_damage)), "area fraction scaled once from spec")
	var previous: String = g.rl.locale_id
	for language in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % language)
		t.check(g.rl.ability_desc("meteor", "meteor_area", 3).contains(str(roundi(60.0 * float(c.area_secondary_damage)))), language + " inspector area fraction follows actual coefficient")
		var expected: String = g.rl._f(float(g.rl.grade_stats("fire", 3).trail_dps) * float(c.area_secondary_damage))
		t.check(g.rl.ability_desc("fire", "fire_trail", 3).contains(expected), language + " inspector native field damage follows actual coefficient")
	g.rl.set_locale("res://scripts/locale/%s.json" % previous)
	# AO7 exercises the real target filter: a live enemy under fog remains untargetable.
	if g.world_rt != null:
		var hidden = null
		for s in range(1, int(g.wb.curve.get_baked_length() * 0.5) - 1):
			var p: Vector3 = g.path_point(float(s))
			if not g.world_rt.cell_visible(Vector2i(roundi(p.x * 0.5), roundi(-p.z * 0.5))):
				g._spawn("normal", float(s), 0); hidden = g.enemies.back(); break
		if hidden != null:
			var tower = load("res://scripts/tower.gd").new()
			tower.game = g; tower.cell = hidden.cell()
			t.check(not tower.in_range().has(hidden), "AO7 real tower filter excludes unexplored enemy even in range")
			g.world_rt.vis.explore(hidden.cell())
			t.check(tower.in_range().has(hidden), "AO7 same enemy becomes targetable after exploration")
			tower.free()
			g.enemies.erase(hidden); hidden.free()
		else: t.check(false, "AO7 hidden target fixture exists")
	t.finish()
