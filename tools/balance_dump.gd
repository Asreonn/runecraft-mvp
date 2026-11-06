extends SceneTree
## Evaluated numbers only, using the same runtime methods as combat and buying.
const Enemy := preload("res://scripts/enemy.gd")
const Towers := preload("res://scripts/towers.gd")
const Tower := preload("res://scripts/tower.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(3)
	var g = load("res://tools/player_game.gd").new()
	g.player_seed = 3
	g.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(g)
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--out": out = args[i + 1]
	assert(not out.is_empty())
	var enemy_types: Dictionary = Enemy.get_types(g.spec)
	for kind in enemy_types:
		enemy_types[kind]["mana"] = float(enemy_types[kind].get("mana", g.spec.economy.mana_per_kill))
	var result := {"schema": 1, "seed": 3, "enemies": enemy_types, "waves": [], "towers": [], "runes": [], "prices": {}, "camps": [], "metadata": {"headless": true, "combat": false, "world": "large", "map_geometry": "seed3 map1; maps2/3 evaluate ramp only"}}
	for c in g.camps.camps:
		result.camps.append({"id": c.id + 1, "distance_s": c.s, "first_wave": int(c.id) * 5 + 1, "last_wave": (int(c.id) + 1) * 5})
	for m in range(1, 4):
		g.campaign.run.map_index = m
		for n in range(1, maxi(26, g.camps.last_wave() + 1)):
			var counts := {}
			var hp := {}
			var speed := {}
			var reward := {}
			var schedule: Array = g.wave_schedule(n)
			for kind in enemy_types:
				counts[kind] = schedule[0].count(kind)
				hp[kind] = g.wave_hp(n) * float(enemy_types[kind].hp) * g.campaign.multiplier(n, "hp", kind == "boss")
				speed[kind] = enemy_types[kind].speed
				reward[kind] = {"mana": enemy_types[kind].mana, "stones": enemy_types[kind].stones}
			result.waves.append({"map": m, "wave": n, "camp": g.camps.owner(n) + 1, "boss_wave": g.campaign.boss_wave(n), "count": schedule[0].size(), "counts": counts, "hp": hp, "speed": speed, "kill_income": reward, "wave_clear_mana": g.wave_clear_reward(n), "spawn_spacing": schedule[1]})
	g.campaign.run.map_index = 1
	for cls in Towers.data().classes:
		var t := Tower.new()
		t.game = g
		t.tower_class = cls
		t.rolls = {"attack": 1.0, "power": 1.0, "range_add": 0.0}
		t.rdef = {}
		t.cell = g.map.castle
		result.towers.append({"class": cls, "interval_s": t.period(), "power": t.power_mult() * g.pace("hit_damage"), "range_at_castle_level": t.range_tiles(), "special": t.class_def()})
		t.free()
	for rid in g.spec.runes:
		for grade in range(1, 6):
			var recipe := str(rid) + str(grade)
			result.runes.append({"recipe": recipe, "grades": g.spec.runes[rid].grades[str(grade)], "compiled": g.rl.compile_recipe(recipe), "reference_cost": g.rl.cost(recipe)})
	var prices := {"rune_g1": {}, "tower_stones": [], "graft_fees": []}
	for rid in g.spec.runes: prices.rune_g1[rid] = g.rune_cost(rid)
	for n in range(0, 41): prices.tower_stones.append({"bought": n, "stones": g.economy.tower_cost(n)})
	for n in range(1, 21): prices.graft_fees.append({"nodes_after": n, "mana": g.rl.graft_fee(n)})
	result.prices = prices
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	root.remove_child(g)
	g.free()
	print("BALANCE_DUMP_OK " + out)
	quit()
