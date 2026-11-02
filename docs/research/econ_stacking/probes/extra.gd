extends SceneTree
var g: Variant
var base_dir: String
var data: Dictionary = {"caps": [], "donor_width": [], "attribution_with_mana": []}

func _initialize() -> void:
	run.call_deferred()

func reset() -> Variant:
	for e: Variant in g.enemies:
		e.queue_free()
	g.enemies.clear()
	g.now = 0.0
	g.combat = load("res://scripts/combat.gd").new(g, g.spec)
	g.economy = load(base_dir.path_join("observed_economy.gd")).new(g)
	g.observed_damage = {}
	g.dmg_log = {}
	var e: Variant = enemy(0)
	return e

func enemy(id_value: int) -> Variant:
	var e: Variant = load("res://scripts/enemy.gd").new()
	g.add_child(e)
	e.eid = id_value
	e.hp = 1000000.0
	e.max_hp = e.hp
	e.armor = 0.0
	e.path = Curve3D.new()
	e.path.add_point(Vector3.ZERO)
	e.path.add_point(Vector3(400, 0, 0))
	g.enemies.append(e)
	return e

func recipe_ops(recipe: String) -> Array:
	var parsed: Dictionary = g.rl.parse(recipe)
	assert(not parsed.has("error"), str(parsed))
	return g.rl.compile_recipe(parsed).ops

func run() -> void:
	base_dir = get_script().resource_path.get_base_dir()
	g = load(base_dir.path_join("observed_game.gd")).new()
	root.add_child(g)
	current_scene = g
	g.paused = true
	for grade: int in [1, 2, 3, 4, 5]:
		reset()
		var gains: Array = []
		for i: int in 2:
			gains.append(g.economy.rune_income(6, "10|r.mana%d" % grade, grade, 10, Vector3.ZERO, "siphon" if i == 0 else "mark"))
		var second_tower: float = g.economy.rune_income(12, "20|r.mana%d" % grade, grade, 20, Vector3.ZERO, "siphon")
		g.now = 1.0
		var reset_gain: float = g.economy.rune_income(12, "10|r.mana%d" % grade, grade, 10, Vector3.ZERO, "siphon")
		data.caps.append({"grade": grade, "cap": g.economy._cap(grade), "same_node_two_requests_6": gains,
			"separate_tower_request_12": second_tower, "next_second_request_12": reset_gain})
	for count: int in [1, 2, 4, 6, 16, 32, 64]:
		var e: Variant = reset()
		var donors: PackedStringArray = []
		for i: int in count:
			donors.append("mana3")
		var recipe: String = "fire3{fire_hit:[%s]}" % ",".join(donors)
		var compiled_ops: Array = recipe_ops(recipe)
		g.combat.run_event(compiled_ops, e, e.tile_pos(), g.combat.ctx_new(10))
		data.donor_width.append({"count": count, "recipe": recipe, "damage": g.combat.damage_real,
			"mana": g.economy.total_rune_income, "per_donor": g.economy.total_rune_income / count,
			"sources": g.economy.observed_by_source.duplicate(), "requests": g.economy.observed_requested.duplicate()})
	for recipe: String in ["poison4{contagion:[mana3]}", "ice4{ice_shards:[mana3]}"]:
		var e: Variant = reset()
		var ops: Array = recipe_ops(recipe)
		var status: Dictionary = {}
		for op: Dictionary in ops:
			if op.family == "ApplyStatus" and op.params.status in ["poison", "cold"]:
				status = op
		assert(not status.is_empty())
		if status.params.status == "poison":
			g.combat.apply_status(e, status, g.combat.ctx_new(10))
		else:
			g.combat.freeze(e, status, 2.0, g.combat.ctx_new(10), false)
		var neighbor: Variant = enemy(1)
		neighbor.position = Vector3(0.5, 0, 0)
		g.combat.deal(e, 2000000, "physical", g.combat.ctx_new(20))
		data.attribution_with_mana.append({"recipe": recipe, "status_owner": 10, "killer": 20,
			"damage_by_tower": g.observed_damage.duplicate(), "mana_by_tower": g.economy.observed_by_tower.duplicate(),
			"mana_sources": g.economy.observed_by_source.duplicate(), "target_statuses": neighbor.st.duplicate(true)})
	var f: FileAccess = FileAccess.open(base_dir.path_join("../results/extra.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	print("EXTRA_DONE")
	g.queue_free()
	await process_frame
	quit()
