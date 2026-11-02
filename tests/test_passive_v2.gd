extends RefCounted
## Controlled dose timeline and expiry/re-application against the REAL compiler/runtime.
const Towers = preload("res://scripts/towers.gd")
const ProbeCombat = preload("res://tools/passive_v2_combat.gd")

func run(g: Node, t: SceneTree) -> void:
	t.context = "passive-v2"
	var tower: Node = g.place_tower(g.wb.buildable.keys()[0], 0)
	tower.configure("sharpshooter", "epic", {})
	tower.passives = [{"passive": "breaking_point", "tier": 5}, null]
	var original = g.combat
	var start: float = g.now
	var rows: Array = []
	for grade: int in range(1, 6):
		var pair: Array = []
		for arm: String in ["A", "B"]:
			g.now = 0.0
			g.combat = ProbeCombat.new(g, g.spec)
			g.combat.penalty_removed = arm == "B"
			var recipe := "poison%d" % grade
			if grade >= 2:
				recipe += "{toxic_stack:[light1]}"
			var base: Dictionary = g.rl.compile_recipe(recipe)
			var compiled: Dictionary = Towers.apply(base, tower.passives)
			ProbeCombat.annotate_caps(compiled, base)
			var op: Dictionary = {}
			for o: Dictionary in compiled.ops:
				if o.family == "ApplyStatus" and o.params.get("status", "") == "poison":
					op = o
			t.check(not op.is_empty(), "G%d %s poison compiled" % [grade, arm])
			g._spawn("normal")
			var e: Node = g.enemies.back()
			e.hp = 1000000.0
			e.armor = 0.0
			var trace: Array = []
			for dose: int in range(1, 13):
				g.combat.apply_status(e, op, g.combat.ctx_new(tower.tid))
				trace.append({"dose": dose, "time": g.now, "stacks": e.get_all("poison")[0].stacks,
					"thresholds": g.combat.stats.get("threshold.poison", 0)})
				_advance(g, e, 0.25)
			# At t=3 all arms have received 12 equal doses. Measure another 2s at cap.
			var sustained0: float = g.combat.damage_real
			_advance(g, e, 2.0)
			var sustained: float = g.combat.damage_real - sustained0
			# Let it expire without refresh, then prove a new crossing is admitted.
			_advance(g, e, float(op.params.dur) + 0.1)
			t.check(not e.has("poison"), "G%d %s expires" % [grade, arm])
			var pre: float = g.combat.stats.get("threshold.poison", 0)
			for dose: int in int(op.params.max_stacks):
				g.combat.apply_status(e, op, g.combat.ctx_new(tower.tid))
			t.check(float(g.combat.stats.get("threshold.poison", 0)) > pre, "G%d %s threshold after expiry" % [grade, arm])
			var row := {"grade": grade, "recipe": recipe, "arm": arm, "threshold": op.params.max_stacks,
				"native_cap": op.params._v2_cap, "effective_cap": op.params._v2_cap if arm == "B" else op.params.max_stacks,
				"timeline": trace, "sustained_2s_damage": sustained, "total_real_damage": g.combat.damage_real,
				"events": g.combat.stats.duplicate(true), "threshold_trace": g.combat.threshold_trace.duplicate(true)}
			rows.append(row)
			pair.append(row)
			g.enemies.erase(e)
			e.free()
		var a: Dictionary = pair[0]
		var b: Dictionary = pair[1]
		t.check(a.threshold == b.threshold and a.native_cap == b.native_cap, "G%d only cap differs" % grade)
		var times_a: Array = a.threshold_trace.map(func(x): return x.time)
		var times_b: Array = b.threshold_trace.map(func(x): return x.time)
		t.check(times_a == times_b, "G%d identical threshold timing" % grade, str([times_a, times_b]))
		t.check(float(b.sustained_2s_damage) > float(a.sustained_2s_damage), "G%d restored cap increases sustained DoT" % grade)
	var f := FileAccess.open("res://tests/artifacts/passive-v2-controlled.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  "))
	g.combat = original
	g.now = start
	g.sell_tower(tower)
	t.finish()

func _advance(g: Node, e: Node, duration: float) -> void:
	for i: int in roundi(duration * 100):
		g.now += 0.01
		g.combat.tick_statuses(e, 0.01)
