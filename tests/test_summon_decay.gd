extends RefCounted

const Runtime := preload("res://scripts/summon_runtime.gd")

func _enemy(g, at: Vector3):
	for old in g.enemies: old.alive = false
	g._spawn("normal")
	var e = g.enemies.back()
	e.global_position = at
	e.hp = 1000000.0
	e.max_hp = e.hp
	e.contact_dps = 0.0
	return e

func run(g, t) -> void:
	g.wave = 1
	var tower = t.build(g)
	var rows: Array = []
	for kind in ["golem", "hive"]:
		for grade in range(1, 6):
			tower.set_rune(t.node(kind, grade))
			var enemy = _enemy(g, tower.global_position)
			tower.timer = 0.0
			tower.step(0.0)
			var unit: Dictionary = tower.entity
			var life: float = tower.summon.params.life
			var maximum: float = unit.max_hp
			t.check(not unit.has("left") and unit.alive, "%s G%d has HP instead of a lifetime timer" % [kind, grade])
			if kind == "hive":
				t.check(maximum == 100.0, "hive abstract pool is 100 HP")
			# Lose all targets: wear must keep running even when the Golem returns early.
			enemy.alive = false
			tower.step(life)
			t.check(tower.entity != null and is_equal_approx(unit.hp / maximum, 0.375), "%s G%d survives old lifetime with 37.5%% HP" % [kind, grade])
			var bar: Node3D = unit.node.get_node("SummonHealth")
			t.check(bar.visible and not unit.node.has_meta("damage_flash_until"), "passive wear shows HP without enemy-hit flash")
			rows.append({"kind": kind, "grade": grade, "elapsed": life, "max_hp": maximum, "hp": unit.hp})
			tower.step(life * 0.6)
			t.check(tower.entity == null and not unit.alive and unit.hp == 0.0, "HP zero removes native %s" % kind)
			t.check(is_equal_approx(tower.timer, 1.5), "native death waits 1.5 s")
			if kind == "hive": t.check(tower.beetles.is_empty(), "hive death clears every beetle")
			tower.step(1.5)
			t.check(tower.entity == null, "no native respawn without a target")
			enemy = _enemy(g, tower.global_position)
			tower.step(0.0)
			t.check(tower.entity != null and tower.entity.hp == maximum, "native %s respawns at full HP when a target returns" % kind)
			# A second death tests the actual cooldown with a continuously available target.
			tower.entity.hp = 0.0
			tower.step(0.0)
			tower.step(1.49)
			t.check(tower.entity == null, "native cannot respawn before 1.5 s")
			tower.step(0.011)
			t.check(tower.entity != null, "native respawns after cooldown with target in range")
	for kind in ["golem", "hive"]:
		tower.set_rune(t.node(kind, 3))
		_enemy(g, tower.global_position)
		tower.timer = 0.0
		tower.step(0.0)
		var unit: Dictionary = tower.entity
		tower.enemy_stopped_until = g.now + 100.0
		tower.step(1.0)
		t.check(is_equal_approx(unit.hp, unit.max_hp - unit.decay_per_s), "stopped tower still wears down its %s" % kind)
		tower.enemy_stopped_until = -1.0
	# Incoming contacts consume the same decaying pool; wards do not suppress wear.
	tower.set_rune(t.node("golem", 3, {"stone_skin": [t.node("poison", 2)]}))
	var e = _enemy(g, tower.global_position)
	tower.timer = 0.0
	tower.step(0.0)
	var golem: Dictionary = tower.entity
	golem.pos = tower.global_position
	golem["guard"] = {"pct": 1.0, "until": g.now + 10.0}
	e.contact_dps = 0.0
	var triggers: float = g.combat.stats.get("golem.defense_trigger", 0)
	tower.step(1.0)
	t.check(is_equal_approx(golem.hp, golem.max_hp - golem.decay_per_s), "full ward cannot reduce passive wear")
	t.check(g.combat.stats.get("golem.defense_trigger", 0) == triggers, "wear never triggers defense grafts")
	golem.erase("guard")
	e.contact_dps = 2.0
	var before: float = golem.hp
	tower.step(0.1)
	var skin: float = g.rl.grade_stats("golem", 3).armor
	t.check(is_equal_approx(golem.hp, before - golem.decay_per_s * 0.1 - 0.2 * (1.0 - skin)), "contact damage and wear share HP")
	t.check(e.has("poison") and golem.node.has_meta("damage_flash_until"), "only enemy contact retaliates and flashes")
	rows.append({"kind": "golem", "grade": 3, "elapsed": 1.1, "contact_s": 0.1, "contact_dps": 2.0, "max_hp": golem.max_hp, "hp": golem.hp})
	tower.set_rune(null)
	# Picked Mode B and legacy event-born bundles both use wear and never respawn themselves.
	for kind in ["golem", "hive"]:
		var ability: String = "golem_punch" if kind == "golem" else "beetle_bite"
		for picked in [false, true]:
			var recipe: String = "fire3{fire_hit:[%s3%s]}" % [kind, ":" + ability if picked else ""]
			var prog: Dictionary = g.rl.compile_recipe(recipe)
			var family: String = "SummonGolem" if kind == "golem" else "SummonHive"
			var op: Dictionary = g.rl.walk(prog.ops).filter(func(o): return o.family == family)[0]
			g.combat.minis.clear_owner(85)
			g.combat.minis.spawn(op, null, Vector2.ONE, g.combat.ctx_new(85))
			var unit: Dictionary = g.combat.minis.list.back()
			_enemy(g, Vector3(1000, 0, 1000)).alive = false
			var initial_count: int = g.combat.minis.spawned[kind]
			g.combat.minis.step(float(op.params.life))
			t.check(is_equal_approx(unit.hp / unit.max_hp, 0.375) and not unit.has("left"), "event-born %s retains HP after old lifetime" % kind)
			rows.append({"kind": kind, "grade": 3, "mini": true, "picked": picked, "elapsed": float(op.params.life), "max_hp": unit.max_hp, "hp": unit.hp})
			g.combat.minis.step(float(op.params.life) * 0.6)
			t.check(not g.combat.minis.list.has(unit) and not unit.alive, "event-born %s dies at zero HP" % kind)
			t.check(unit.children.is_empty(), "event-born death clears its children")
			g.combat.minis.step(100.0)
			t.check(g.combat.minis.spawned[kind] == initial_count, "event-born units never respawn")
	# Real-valued stretch is read from the spec, not hard-coded into runtime or text.
	var spec: Dictionary = g.spec.duplicate(true)
	spec.summon_decay.stretch = 2.4
	var a: Dictionary = {}
	var b: Dictionary = {}
	Runtime.start_decay(a, spec, 10.0)
	Runtime.start_decay(b, spec, 10.0)
	Runtime.decay(a, 12.0)
	for _i in 120: Runtime.decay(b, 0.1)
	t.check(is_equal_approx(a.hp, 50.0) and is_equal_approx(a.hp, b.hp), "decay is data-driven and independent of step size")
	var saved_locale: String = g.rl.locale_id
	for lang in ["en", "tr"]:
		g.rl.set_locale("res://scripts/locale/%s.json" % lang)
		for kind in ["golem", "hive"]:
			var ability: String = "golem_punch" if kind == "golem" else "beetle_bite"
			var expected: String = g.rl._f(float(g.rl.grade_stats(kind, 5).life) * float(g.spec.summon_decay.stretch))
			var native: Dictionary = g.rl.compile_recipe(kind + "5")
			var op: Dictionary = native.ops.filter(func(o): return o.family == ("SummonGolem" if kind == "golem" else "SummonHive"))[0]
			for text in [g.rl.ability_desc(kind, ability, 5), g.rl.ability_short(kind, ability, 5), g.rl.op_text(op)]:
				t.check(text.contains(expected) and not text.contains("?"), "native wear duration resolved in %s" % lang)
			var graft: Dictionary = g.rl.compile_recipe("fire3{fire_hit:[%s5:%s]}" % [kind, ability])
			var mini_op: Dictionary = g.rl.walk(graft.ops).filter(func(o): return o.family == op.family)[0]
			t.check(g.rl.op_text(mini_op).contains(expected), "event-born wear duration resolved in %s" % lang)
	g.rl.set_locale("res://scripts/locale/%s.json" % saved_locale)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/artifacts/summon_decay"))
	var f: FileAccess = FileAccess.open("res://tests/artifacts/summon_decay/runtime-parity.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"spec": g.spec.summon_decay, "rows": rows}))
	t.finish()
