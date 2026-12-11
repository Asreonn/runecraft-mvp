extends RefCounted
const T = preload("res://ui/i18n.gd")
var Types: Dictionary = preload("res://scripts/enemy.gd").TYPES

func threat(g, n: int) -> float:
	# Real spawn HP: with per-type scaling the map/camp growth lives in Enemy.scaled_stats, not the ramp.
	var total: float = 0.0
	for kind in g.wave_plan(n):
		var base: float = g.wave_hp(n) * g.campaign.multiplier(n, "hp", kind == "boss")
		total += float(preload("res://scripts/enemy.gd").scaled_stats(Types[kind], base, g.spec, n, int(g.campaign.run.map_index)).hp)
	return total

func run(g, t) -> void:
	t.context = "campaign"
	var probe = g.world_rt.probe
	var start: Vector2 = probe.pos
	probe.command(Vector2i(start) + Vector2i(10, 0))
	var cost: float = probe.trip_cost()
	g.mana = 3.0
	probe.step(2.0)
	t.check(is_equal_approx(start.distance_to(probe.pos), 1.5) and g.mana == 0.0 and not probe.moving(), "partial flight charges actual distance then stops without debt")
	t.check(probe.mana_spent == 3.0 and cost > 3.0 and g.message == T.t("probe_no_mana"), "actual exploration spend, estimate and localized stop")
	var stopped: Vector2 = probe.pos
	g.mana = 100.0
	probe.step(1.0)
	t.check(probe.pos == stopped, "income does not restart a cancelled order")
	probe.command(Vector2i(stopped) + Vector2i(3, 0))
	var before: float = g.mana
	probe.step(1.0)
	t.check(not probe.moving() and is_equal_approx(before - g.mana, stopped.distance_to(probe.pos) * 2.0), "a new order resumes with distance-based payment")
	var probe_blob: Dictionary = probe.serialize()
	probe.restore(probe_blob)
	t.check(probe.serialize() == probe_blob, "fractional stopped position/target reload without new travel or price float")
	# Boss death and every last soldier are independent gates; a leaked champion cannot win.
	g.camps.prepare(5, g.wave_plan(5), true)
	for i in g.wave_plan_count(5): g.camps.sent()
	t.check(not g.camps.finish_wave() and g.camps.inspect(0).status != "destroyed", "empty reserve without dead boss cannot destroy camp")
	g.camps.champion_killed()
	t.check(g.camps.finish_wave() and g.camps.inspect(0).status == "destroyed", "dead boss plus spent troops destroys camp")
	g.camps.prepare(5, g.wave_plan(5), true); g.camps.champion_killed()
	t.check(not g.camps.finish_wave(), "dead boss alone cannot destroy an unspent reserve")
	var curves: Array = []
	for index in [1, 2]:
		g.campaign.run.map_index = index
		var curve: Array = []
		for n in range(1, g.camps.last_wave() + 1):
			var hp: float = threat(g, n)
			curve.append({"wave": n, "hp": hp, "count": g.wave_plan_count(n), "boss_hp": g.wave_hp(n) * float(Types.boss.hp) * g.campaign.multiplier(n, "hp", true) if n % 5 == 0 else 0.0})
			if n % 5 != 1: t.check(hp > float(curve[n - 2].hp), "map %d wave %d threat rises within camp" % [index, n])
			if n > 5: t.check(hp > float(curve[n - 6].hp), "map %d camp grows at local wave %d" % [index, n])
			t.check(g.wave_plan(n).count("boss") == (1 if n % 5 == 0 else 0), "one camp champion per last wave")
		curves.append(curve)
	t.check(float(curves[1][0].hp) > float(curves[0][0].hp) and float(curves[1][0].hp) < float(curves[0].back().hp), "next map starts harder than previous start and easier than previous end")
	g.campaign.run.map_index = 1
	# HUD v3 (29 Nov): the wave number sits in the fixed 96 px crest medallion; the map · wave · boss text is the
	# medallion's tooltip (hud.wave_plaque_text) and the boss wave shows as a lit pip (no countdown number).
	for lang in ["en", "tr"]:
		T.load_lang(lang)
		g.wave = 29 # build phase previews the upcoming champion wave 30
		g.hud._update_live(0.0)
		await t.process_frame
		var medal: Control = g.hud.status.wave_medal
		var width: float = g.hud.wave_lbl.get_theme_font("font").get_string_size(g.hud.wave_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, g.hud.wave_lbl.get_theme_font_size("font_size")).x
		t.check(medal.size.x <= 96.01 and width <= 70.0 and g.hud.wave_lbl.text == "30" and g.hud.wave_plaque_text.contains(T.t("campaign_boss"))
			and g.hud.status.boss_lbl.text == "", lang + " boss wave: number fits the crest medallion, boss text in its tooltip, lit pip",
			"medal=%s text_width=%s text=%s" % [medal.size.x, width, g.hud.wave_lbl.text])
	T.load_lang("en")
	# Migration preserves all old inventory and money, including historical endless-wave saves.
	g.wave = 33; g.wave_state = "build"; g.mana = 1234.5; g.stones = 123
	g.inventory[0] = t.node("ice", 3)
	var old: Dictionary = g.serialize(); old.version = 7; old.erase("run"); old.erase("camps")
	t.check(g.restore(old) and int(g.campaign.run.map_index) == 1 and g.mana == 1234.5 and g.stones == 123 and g.inventory[0] == old.inventory[0], "v7 migrates to map one without losing existing items or currency")
	var invalid: Dictionary = g.serialize(); invalid.run.map_index = -1
	t.check(not g.restore(invalid), "malformed campaign rejected before mutation")
	# Resolve the REAL last wave -> victory state (not a direct transition call).
	g.wave = g.camps.last_wave(); g.wave_state = "fighting"
	g.camps.prepare(g.wave, [], true); g.camps.camps.back().troops.clear(); g.camps.champion_killed()
	var old_nodes: Array = g._world_nodes.duplicate() + g.camps.nodes + g.merchants.stalls.values()
	var old_seed: int = g.seed_value
	var initial_sample: Dictionary = {"index": 1, "seed": g.seed_value, "nodes": t.get_node_count(), "orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "memory": OS.get_static_memory_usage()}
	g._waves(0.05)
	# The map-final boss offers artifacts (boss_final); declining closes the screen and starts the transition.
	t.check(g.structures.is_open() and g.structures.meta().decision.get("mode", "") == "artifact" and g.wave_state == "build", "map-final boss opens an artifact choice before the transition")
	t.check(g.structures.cancel(), "declining the final artifact offer closes the choice")
	t.check(g.wave_state == "travel" and g.message == T.t("campaign_won", {"n": 1}), "last camp victory enters short transition")
	var wallet: Array = [g.mana, g.stones]
	await t.wait_until(func(): return g.wave_state != "travel", 6000)
	t.check(int(g.campaign.run.map_index) == 2 and g.wave == 0 and g.wave_state == "build" and g.seed_value != old_seed, "victory continues directly on a new deterministic map")
	t.check([g.mana, g.stones] == wallet and g.campaign.run.carry.artifacts == [], "only currencies and empty artifact hook carry")
	t.check(g.inventory.count(null) == g.INV_SIZE and g.armory.count(null) == g.ARMORY_SIZE and g.towers.is_empty() and g.merchants.traveling.is_empty() and int(g.merchants.castle.wave) == 0, "runes, armory, towers, merchants reset; fresh castle stock starts at wave zero")
	t.check(old_nodes.all(func(n): return not is_instance_valid(n)), "every old world, camp and merchant node freed")
	var saved: Dictionary = g.serialize()
	var path: Array = g.map.path.duplicate()
	t.check(g.restore(saved) and g.map.path == path and int(g.campaign.run.map_index) == 2, "v8 reload retains map index/seed and deterministic geometry")
	t.check(g.restore(JSON.parse_string(JSON.stringify(saved))) and g.campaign.run.map_index is int and g.campaign.run.seed is int, "a JSON reload keeps map index and seed integers (no \"Map 1.0\" plaque)")
	var samples: Array = [{"index": 2, "seed": g.seed_value, "nodes": t.get_node_count(), "orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "memory": OS.get_static_memory_usage(), "rebuild_ms": g.campaign.rebuild_ms, "generation_ms": g.campaign.generation_ms, "terrain_ms": g.campaign.terrain_ms, "max_terrain_slice_ms": g.campaign.max_terrain_slice_ms}]
	for index in range(3, 5):
		old_nodes = g._world_nodes.duplicate() + g.camps.nodes + g.merchants.stalls.values()
		await g._next_map()
		await t.process_frame
		t.check(old_nodes.all(func(n): return not is_instance_valid(n)), "transition %d releases previous map nodes" % (index - 1))
		samples.append({"index": g.campaign.run.map_index, "seed": g.seed_value, "nodes": t.get_node_count(), "orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "memory": OS.get_static_memory_usage(), "rebuild_ms": g.campaign.rebuild_ms, "generation_ms": g.campaign.generation_ms, "terrain_ms": g.campaign.terrain_ms, "max_terrain_slice_ms": g.campaign.max_terrain_slice_ms})
	var fourth: Dictionary = g.serialize()
	t.check(g.restore(saved) and g.map.path == path and int(g.campaign.run.map_index) == 2 and g.saves.check(g.serialize()) == "", "cross-map v8 restore regenerates saved seed without losing currencies")
	t.check(g.restore(old) and int(g.campaign.run.map_index) == 1 and int(g.campaign.run.seed) == int(old.seed) and g.saves.check(g.serialize()) == "", "old save restored from another map migrates correct run seed")
	g.restore(fourth)
	await t.process_frame
	await t.process_frame
	# Rebuild the SAME map after warm-up: stable node/resource counts reveal retained old graphs.
	var stable_nodes: int = t.get_node_count()
	var stable_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var stable_memory: int = OS.get_static_memory_usage()
	for i in 3:
		g.rebuild_map()
		await t.process_frame
		await t.process_frame
		t.check(t.get_node_count() == stable_nodes, "same-seed rebuild %d keeps node count constant" % i)
	t.check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == stable_orphans, "warm orphan count remains constant; GLB prototypes are cached")
	t.check(OS.get_static_memory_usage() < stable_memory + 2000000, "warm memory remains bounded after three rebuilds")
	var f: FileAccess = FileAccess.open("res://tests/artifacts/campaign.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"threat": curves, "before_transitions": initial_sample, "transitions": samples, "same_seed_nodes": stable_nodes, "warm_orphans_before": stable_orphans, "warm_orphans_after": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "memory_before": stable_memory, "memory_after": OS.get_static_memory_usage()}, "  "))
	t.finish()
