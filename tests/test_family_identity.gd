extends RefCounted
## Same grade growth, separate authored family shapes. Actual moving DoT/intent
## checks live in intent_combo_probe; source ratios alone do not prove visibility.
func run(g, t) -> void:
	t.context = "family_identity"
	for grade in range(1,6):
		for heavy in ["stone","light"]:
			var h: float = g.rl.grade_stats(heavy,grade).hit
			for pair in [["electric","hit"],["water","hit"],["meteor","hit"],["volcano","lava"]]:
				var c: float = g.rl.grade_stats(pair[0],grade)[pair[1]]
				t.check(h/c>=1.6-0.0001,"G%d %s/%s >=1.6" % [grade,heavy,pair[0]])
		var ice: float = g.rl.grade_stats("ice",grade).hit
		for rid in ["fire","electric","water","stone","light"]:
			t.check(ice<float(g.rl.grade_stats(rid,grade).hit),"G%d control hit below %s" % [grade,rid])
		if grade>=2:
			var fire: Dictionary = g.rl.grade_stats("fire",grade)
			t.check(float(fire.burn_dps)*float(fire.burn_dur)>=float(fire.hit),"G%d burn lifetime >= root hit" % grade)
	var enemy_script = load("res://scripts/enemy.gd")
	var e = enemy_script.new()
	e.eid=100001; e.hp=10000; e.max_hp=10000
	g.add_child(e)
	var op: Dictionary = g.rl.compile_recipe("ice5").ops.filter(func(o): return o.family=="ApplyStatus" and o.params.status=="cold")[0]
	var cb = load("res://scripts/combat.gd").new(g,g.spec)
	cb.freeze(e,op,2.5,cb.ctx_new(0),false)
	var end: float = e.frozen_until
	cb.freeze(e,op,2.5,cb.ctx_new(0),false)
	t.check(e.frozen_until==end and cb.stats.get("freeze.reapply_denied",0)==1,"freeze window does not refresh during immunity")
	e.free(); cb.minis.combat=null
	t.finish()
