extends SceneTree
var g: Variant
var e: Variant
var base_dir: String
var report: Dictionary = {"statuses": [], "shop": {}, "attribution": [], "unsupported": {}}
var failures: Array = []

func _initialize() -> void:
	run.call_deferred()

func fresh_enemy(id_value: int = 0, hp_value: float = 1000000.0) -> Variant:
	var target: Variant = load("res://scripts/enemy.gd").new()
	g.add_child(target)
	target.eid = id_value
	target.hp = hp_value
	target.max_hp = hp_value
	target.armor = 0.0
	target.path = Curve3D.new()
	target.path.add_point(Vector3.ZERO)
	target.path.add_point(Vector3(400, 0, 0))
	return target

func reset_fixture() -> void:
	for target: Variant in g.enemies:
		target.queue_free()
	g.enemies.clear()
	g.combat = load("res://scripts/combat.gd").new(g, g.spec)
	g.economy = load(base_dir.path_join("observed_economy.gd")).new(g)
	g.observed_damage = {}
	g.observed_mana = {}
	g.observed_stones = 0
	g.observed_kills = 0
	g.dmg_log = {}
	g.now = 0.0
	g.mana = 0.0
	e = fresh_enemy()
	g.enemies.append(e)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func ops(recipe: String) -> Array:
	var parsed: Dictionary = g.rl.parse(recipe)
	assert(not parsed.has("error"), str(parsed))
	var compiled: Dictionary = g.rl.compile_recipe(parsed)
	assert(not compiled.has("error"), str(compiled))
	return compiled.ops

func find_status(items: Array, status: String) -> Dictionary:
	for op: Dictionary in items:
		if op.family == "ApplyStatus" and op.params.status == status:
			return op
		for children: Array in op.slots.values():
			var found: Dictionary = find_status(children, status)
			if not found.is_empty():
				return found
	return {}

func summary() -> Dictionary:
	return {"time": g.now, "states": e.st.duplicate(true), "hp": e.hp,
		"speed_factor": e.speed_factor(g.now), "frozen_until": e.frozen_until,
		"damage": g.combat.damage_real, "damage_credit": g.observed_damage.duplicate(),
		"mana": g.economy.total_rune_income, "mana_credit": g.economy.observed_by_tower.duplicate()}

func status_case(status: String, recipes: Array, mode: String, stagger: float = 0.5) -> Dictionary:
	reset_fixture()
	if status == "shred":
		e.armor = 0.4
	var selected: Array = []
	for recipe: String in recipes:
		var op: Dictionary = find_status(ops(recipe), status)
		assert(not op.is_empty(), recipe + " " + status)
		selected.append(op)
	var trace: Array = []
	var applications: Array = []
	var tick_damage: Array = []
	var probe_hits: Array = []
	var distance: float = 0.0
	var frozen_seconds: float = 0.0
	var dt: float = 1.0 / 60.0
	var ticks: int = 600
	var active_ids: Array = [0] if mode == "single_a" else ([1] if mode == "single_b" else ([1, 0] if mode == "reversed" else [0, 1]))
	for frame: int in ticks:
		g.now = frame * dt
		# single_a applies at t=0; single_b at the pair's second application time.
		for index: int in active_ids:
			var apply_frame: int = 0 if index == active_ids[0] and mode != "single_b" else roundi(stagger / dt)
			if frame == apply_frame:
				g.combat.apply_status(e, selected[index], g.combat.ctx_new(index))
				applications.append({"time": g.now, "tower": index, "op": selected[index]})
				trace.append({"event": "apply", "tower": index, "snapshot": summary()})
		var before: float = g.combat.damage_real
		var before_credit: Dictionary = g.observed_damage.duplicate()
		g.combat.tick_statuses(e, dt)
		if g.combat.damage_real > before:
			tick_damage.append({"time": g.now, "damage": g.combat.damage_real - before,
				"credit_before": before_credit, "credit_after": g.observed_damage.duplicate()})
		if status == "bleed":
			g.combat.move(e, 0.5 * dt, false)
		distance += 0.5 * e.speed_factor(g.now) * dt
		if e.speed_factor(g.now) == 0.0:
			frozen_seconds += dt
		if status in ["wet", "shred", "blind", "lit", "mana_mark"] and frame in [45, 105, 165, 225, 285]:
			var d0: float = g.combat.damage_real
			g.combat.deal(e, 10.0, "electric" if status == "wet" else "physical", g.combat.ctx_new(9))
			probe_hits.append({"time": g.now, "damage": g.combat.damage_real - d0, "snapshot": summary()})
		if frame in [29, 59, 119, 179, 239, 299, 359]:
			trace.append({"event": "sample", "snapshot": summary()})
	return {"status": status, "recipes": recipes, "mode": mode, "stagger": stagger, "dt": dt,
		"fixture": {"hp": 1000000, "armor": 0.4 if status == "shred" else 0.0, "walk_tiles_s": 0.5,
		"scope": "only the named compiled status; fixed test strikes for utility statuses; production handlers unchanged"},
		"applications": applications, "trace": trace, "tick_events": tick_damage, "probe_hits": probe_hits,
		"distance_tiles": distance, "frozen_seconds": frozen_seconds, "final": summary()}

func measure_statuses() -> void:
	var definitions: Dictionary = {
		"burn": ["fire3", "fire2", "fire3"],
		"poison": ["poison3", "poison2", "poison3"],
		"slow": ["ice3", "ice2", "ice3"],
		"cold": ["ice3", "ice3", "ice4"],
		"bleed": ["blood3", "blood2", "blood3"],
		"wet": ["water3", "water2", "water3"],
		"shred": ["stone3", "stone2", "stone3"],
		"blind": ["light3", "light2", "light3"],
		"mana_mark": ["mana3", "mana3", "mana4"],
		"lit": ["light5", "light4", "light5"]}
	for status: String in definitions:
		var def: Array = definitions[status]
		var low: String = def[1]
		if status == "lit":
			low = "light5" # light4 has no lit. Different-grade lit is unsupported.
		var pairs: Dictionary = {"identical": [def[0], def[0]], "different_grade": [low, def[2]],
			"different_hosts": ["fire3{fire_hit:[%s]}" % def[0], "water3{water_hit:[%s]}" % def[0]]}
		# A fire host already has a native burn; use water and stone to select the donor unambiguously.
		if status == "burn":
			pairs.different_hosts = ["water3{water_hit:[fire3]}", "stone3{stone_hit:[fire3]}"]
		if status == "wet":
			pairs.different_hosts = ["fire3{fire_hit:[water3]}", "stone3{stone_hit:[water3]}"]
		for kind: String in pairs:
			if status == "lit" and kind == "different_grade":
				continue
			for mode: String in ["single_a", "single_b", "pair", "reversed"]:
				var row: Dictionary = status_case(status, pairs[kind], mode)
				row["case"] = kind
				report.statuses.append(row)
		# Simultaneous identical applications make the independent-stack comparison unambiguous.
		var simultaneous: Dictionary = status_case(status, [def[0], def[0]], "pair", 0.0)
		simultaneous["case"] = "simultaneous_identical"
		report.statuses.append(simultaneous)
	# Repeated cold hits show pooled threshold vs separate grade counters.
	for recipes: Array in [["ice3", "ice3"], ["ice3", "ice4"]]:
		reset_fixture()
		var history: Array = []
		for i: int in 3:
			g.now = i * 0.1
			g.combat.apply_status(e, find_status(ops(recipes[i % 2]), "cold"), g.combat.ctx_new(i % 2))
			history.append(summary())
		report.attribution.append({"case": "cold_threshold", "recipes": recipes, "trace": history})

func measure_shop() -> void:
	g.inventory.fill(null)
	g.mana = 100000.0
	g.stones = 100000
	g.economy = load(base_dir.path_join("observed_economy.gd")).new(g)
	var shop: Dictionary = {"runes": {}, "sale_orders": [], "cycles": [], "refund_grid": []}
	for rid: String in ["mana", "volcano"]:
		g.inventory.fill(null)
		var buys: Array = []
		for i: int in 20:
			var before: float = g.mana
			var price: int = g.rune_cost(rid)
			var ok: bool = g.buy_rune(rid)
			check(ok and is_equal_approx(before - g.mana, float(price)), "rune charge")
			buys.append({"n": i + 1, "paid": price, "next": g.rune_cost(rid), "k": g.economy.rune_buys[rid]})
		var cooling: Array = []
		for wave: int in 6:
			g.economy.on_wave_cleared()
			cooling.append({"clears": wave + 1, "k": g.economy.rune_buys.get(rid, 0), "price": g.rune_cost(rid)})
		shop.runes[rid] = {"purchases": buys, "cooling": cooling}
	# Failed buys must not raise k or charge mana.
	g.inventory.fill(null)
	g.mana = 0.0
	var saved: Dictionary = g.economy.serialize()
	check(not g.buy_rune("mana") and g.economy.serialize() == saved, "failed poor purchase")
	g.inventory.fill({"rune": "mana", "grade": 1, "grafts": {}})
	g.mana = 10000.0
	var m0: float = g.mana
	check(not g.buy_rune("mana") and g.mana == m0 and g.economy.serialize() == saved, "failed full purchase")
	for newest_first: bool in [false, true]:
		g.inventory.fill(null)
		var towers_bought: Array = []
		var paid: Array = []
		var cells: Array = g.wb.buildable.keys()
		for i: int in 6:
			var price: int = g.tower_cost()
			check(g.try_build(cells[i]), "build for sale ordering")
			towers_bought.append(g.towers[-1])
			paid.append(price)
		var sales: Array = []
		var ordered: Array = towers_bought.duplicate()
		if newest_first:
			ordered.reverse()
		for t: Variant in ordered:
			var before: int = g.stones
			var original_paid: int = int(t.get_meta("paid"))
			check(g.sell_tower(t), "sell for sale ordering")
			var refund: int = g.stones - before
			check(refund < original_paid and refund < g.tower_cost(), "sale cannot profit")
			sales.append({"tid": t.tid, "paid": original_paid, "refund": refund, "rebuild": g.tower_cost()})
		shop.sale_orders.append({"order": "newest_first" if newest_first else "oldest_first", "paid": paid, "sales": sales})
	for i: int in 10:
		var before: int = g.stones
		var c: Vector2i = g.wb.buildable.keys()[0]
		var price: int = g.tower_cost()
		check(g.try_build(c), "cycle build")
		check(g.sell_tower(g.towers[-1]), "cycle sell")
		shop.cycles.append({"cycle": i + 1, "paid": price, "loss": before - g.stones})
		check(g.stones < before, "cycle never profits")
	# Exercise the refund implementation on a dense count/paid grid (fixture towers are not gameplay builds).
	for owned: int in range(1, 65):
		var old_towers: Array = g.towers
		var placeholders: Array = []
		placeholders.resize(owned)
		g.towers = placeholders
		for paid: int in [0, 1, 4, 5, 12, 100, 100000]:
			var t: Node = Node.new()
			t.set_meta("paid", paid)
			var refund: int = g.economy.tower_refund(t)
			var rebuild: int = g.economy.tower_cost(owned - 1)
			check(refund <= paid and refund < rebuild, "refund grid")
			shop.refund_grid.append({"owned": owned, "paid": paid, "refund": refund, "rebuild": rebuild})
			t.free()
		g.towers = old_towers
	# Buy -> combine -> socket -> sell returns the G2 rune, not its mana cost.
	g.inventory.fill(null)
	g.mana = 10000.0
	g.economy.rune_buys = {}
	var mana_before: float = g.mana
	check(g.buy_rune("mana") and g.buy_rune("mana"), "two rune buys")
	check(g.combine(0, 1), "combine bought runes")
	var c: Vector2i = g.wb.buildable.keys()[0]
	check(g.try_build(c), "combined-rune tower")
	var t: Variant = g.towers[-1]
	check(g.socket(t, 0), "socket combined rune")
	var stones_before: int = g.stones
	check(g.sell_tower(t), "sell combined-rune tower")
	shop.combine_sell = {"mana_spent": mana_before - g.mana, "mana_after_sale": g.mana,
		"stones_refunded": g.stones - stones_before, "returned_items": g.all_items().duplicate(true),
		"has_sell_rune_api": g.has_method("sell_rune") or g.store.has_method("sell_rune")}
	report.shop = shop

func measure_attribution() -> void:
	# A's poison transfers on B's killing blow. Check the actual source of the new DoT.
	reset_fixture()
	var poison: Dictionary = find_status(ops("poison4"), "poison")
	g.combat.apply_status(e, poison, g.combat.ctx_new(10))
	var next: Variant = fresh_enemy(1)
	next.position = Vector3(1, 0, 0)
	g.enemies.append(next)
	g.combat.deal(e, 2000000.0, "physical", g.combat.ctx_new(20))
	var before: Dictionary = next.st.duplicate(true)
	g.now = 1.0
	g.combat.tick_statuses(next, 1.0)
	report.attribution.append({"case": "poison_contagion_owner", "status_applier": 10, "killer": 20,
		"transferred_status": before, "damage_credit": g.observed_damage.duplicate()})
	# A's freeze creates shards on B's lethal hit. The freezing op is A's, but the damage is B's.
	reset_fixture()
	var ice: Dictionary = find_status(ops("ice4"), "cold")
	g.combat.freeze(e, ice, 2.0, g.combat.ctx_new(10), false)
	next = fresh_enemy(1)
	next.position = Vector3(0.5, 0, 0)
	g.enemies.append(next)
	g.combat.deal(e, 2000000.0, "physical", g.combat.ctx_new(20))
	report.attribution.append({"case": "frozen_shard_owner", "freezer": 10, "killer": 20,
		"damage_credit": g.observed_damage.duplicate(), "secondary_hp_removed": 1000000.0 - next.hp})
	# Strong and weak recipes with the same root grade have the same native burn uid.
	reset_fixture()
	var a: String = "fire3{burn:[mana3]}"
	var b: String = "fire3{burn:[water1]}"
	var oa: Dictionary = find_status(ops(a), "burn")
	var ob: Dictionary = find_status(ops(b), "burn")
	g.combat.apply_status(e, oa, g.combat.ctx_new(10))
	g.combat.apply_status(e, ob, g.combat.ctx_new(20))
	report.attribution.append({"case": "different_recipes_same_native_uid", "recipes": [a, b], "uids": [oa.uid, ob.uid], "status": e.st.duplicate(true)})

func run() -> void:
	base_dir = get_script().resource_path.get_base_dir()
	g = load(base_dir.path_join("observed_game.gd")).new()
	root.add_child(g)
	current_scene = g
	g.paused = true
	g.economy = load(base_dir.path_join("observed_economy.gd")).new(g)
	for recipe: String in ["fire4{burning_ground:[mana3]}", "volcano3{lava_shot:[mana3]}"]:
		report.unsupported[recipe] = g.rl.parse(recipe)
	report.unsupported["heat"] = "No heat status in the spec or runtime; lit (light G5 damage amplification) measured separately."
	measure_statuses()
	measure_attribution()
	measure_shop()
	report["failures"] = failures
	report["engine"] = Engine.get_version_info().string
	var f: FileAccess = FileAccess.open(base_dir.path_join("../results/micro.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t"))
	print("MICRO_DONE statuses=", report.statuses.size(), " failures=", failures.size())
	g.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
