extends RefCounted
const Rules := preload("res://scripts/world/world_rules.gd")
const Gen := preload("res://scripts/world/world_gen.gd")

func run(g, t) -> void:
	t.context = "camp_spacing"
	var cfg := Rules.config()
	var old := cfg.duplicate(true); old.entry.erase("placement")
	var rows := []
	for seed_value in [3, 7, 54776]:
		for map_index in [1, 2, 3]:
			var map_seed := posmod(seed_value + (map_index - 1) * 104729, 2147483647)
			var m := Gen.generate(map_seed, 64, 64, 24)
			var length: int = m.path.size() - 1
			var indices := Rules.camp_indices(cfg, m.path.size())
			var distances := []; var before := []
			for i in indices.size():
				distances.append(length - indices[i])
				before.append(length - Rules.camp_indices(old, m.path.size())[i])
			var equal := true
			var ideal := float(length - 24) / float(indices.size() - 1)
			for i in range(1, distances.size()): equal = equal and absf(float(distances[i] - distances[i - 1]) - ideal) <= 1.0
			t.check(indices.size() == 6 and distances[0] == 24 and indices.back() == 0, "seed %d M%d: first camp 24 tiles, last exactly far start" % [seed_value, map_index])
			t.check(equal and indices == Rules.camp_indices(cfg, m.path.size()), "seed %d M%d: equal rounded intervals and deterministic anchors" % [seed_value, map_index])
			for wave in [1, 5, 6, 10, 11, 15, 16, 20, 21, 25, 26, 30]:
				t.check(Rules.entry_index(cfg, m.path.size(), wave) == indices[(wave - 1) / 5], "M%d W%d: compatibility anchor follows five-wave camp owner" % [map_index, wave])
			rows.append({"run_seed": seed_value, "map": map_index, "map_seed": map_seed, "length_tiles": length, "old_distances": before, "new_distances": distances})
	for size in [1, 2, 10, 25, 26, 30]:
		var indices := Rules.camp_indices(cfg, size)
		t.check(indices.all(func(i): return i >= 0 and i < size) and indices.back() == 0, "short route %d: every anchor valid, far endpoint retained" % size)
	var f := FileAccess.open("res://tests/artifacts/d1-camp-distances.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	# Runtime cells, visibility, dressing reservations and ownership use the same anchors.
	g.seed_value = 3; g.campaign.run.seed = 3; g.campaign.run.map_index = 1
	g.rebuild_map(); g.paused = true
	var indices := Rules.camp_indices(cfg, g.map.path.size())
	for i in g.camps.camps.size():
		var camp: Dictionary = g.camps.camps[i]
		t.check(camp.s == float(indices[i]) and camp.cell == g.map.path[indices[i]], "runtime camp %d anchor matches cell partition" % i)
		t.check(g.camps.nodes[i].position == g.path_point(camp.s), "runtime camp %d model anchor follows route" % i)
		var hidden: bool = not g.world_rt.cell_visible(camp.cell)
		t.check(g.camps.nodes[i].visible != hidden, "runtime camp %d remains fog-aware" % i)
		for cell in camp.cells: t.check(not g.wb.buildable_all.has(cell), "camp dressing retains reservation")
	# A v10 M1 W23 fixture with a tower in a cell newly reserved by a distant camp.
	# This models an old player's legal placement before camps moved; never reads user://.
	var conflict = null
	for i in range(g.camps.camps.size() - 1, 0, -1):
		if not g.camps.camps[i].cells.is_empty():
			conflict = g.camps.camps[i].cells[0]; break
	if t.check(conflict != null, "a new camp dressing cell exists for old-save conflict regression"):
		g.world_rt.vis.explore(conflict)
		g.camps.preserve_tower_cells([{"cell": [conflict.x, conflict.y]}])
		g.wb.refresh_buildable(func(_c): return false)
		t.check(g.try_build(conflict), "old-save tower fixture occupies newly reserved camp cell")
		g.towers.back().configure("sharpshooter", "rare", preload("res://scripts/towers.gd").roll_stats(3, g.towers.back().tid, "rare"))
		g.towers.back().set_rune(g.rl.parse("electric4{chain:[water3:push{push:[blood3:bleed]}]}"))
		# VN3-2b: the fixture's armory holds a v2 body (towers carry no passive sockets any more).
		for recipe in ["fire3", "ice3", "golem3"]:
			var tower = t.build(g)
			if tower != null: tower.set_rune(g.rl.parse(recipe))
		g.armory[0] = {"tower": "hunter", "grade": 2, "paid": 6}
		g.inventory[0] = g.rl.parse("golem4{stone_skin:[poison4:poison_tick]}")
		g.mana = 2529.0; g.stones = 640; g.castle_hp = 4
		g.wave = 23; g.wave_state = "build"; g.camps.preview(24)
		var saved: Dictionary = g.serialize()
		var source := JSON.stringify(saved)
		g.rebuild_map(); g.paused = true
		t.check(g.restore(JSON.parse_string(source)), "v10 M1 W23 JSON loads after camp relocation", g.saves.check(JSON.parse_string(source)))
		var restored: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
		saved = JSON.parse_string(source) # Normalize JSON numeric types (carry.stones 0 vs 0.0).
		for key in ["version", "wave", "mana", "stones", "castle_hp", "inventory", "armory", "craft", "towers", "economy", "artifacts", "run", "world", "camps"]:
			t.check(restored[key] == saved[key], "v10 camp relocation preserves " + key, "before=" + JSON.stringify(saved[key]) + " after=" + JSON.stringify(restored[key]))
		t.check(g.towers.size() == 4 and g.towers.any(func(tower): return tower.cell == conflict), "all four old towers remain; camp-conflict tower retains exact cell")
		var hidden_props := true
		for node in g.camps.nodes:
			for prop in node.get_children():
				if prop.has_meta("cell") and prop.get_meta("cell") == conflict: hidden_props = hidden_props and not prop.visible
		t.check(hidden_props, "camp decor yields visually to restored tower")
	t.finish()
