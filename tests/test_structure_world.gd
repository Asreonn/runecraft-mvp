extends RefCounted
const Gen := preload("res://scripts/world/world_gen.gd")
const Dressing := preload("res://scripts/structure_dressing.gd")

func run(g, t) -> void:
	t.context = "structure_world"
	var found := {}
	var seraph_found := false
	var active_seed := 0
	for seed_value in range(1, 21):
		var m: Dictionary = Gen.generate(seed_value)
		var enabled: Dictionary = Gen.generate(seed_value, 64, 64, 6, true, {"seraph": true})
		t.check(m.pois.all(func(p): return not p.get("seraph", false)), "seed %d default Seraph chance is zero" % seed_value)
		for i in enabled.pois.size():
			var active: Dictionary = enabled.pois[i].duplicate(true)
			if active.get("seraph", false):
				seraph_found = true
				active_seed = seed_value
			if active.has("seraph"): active.seraph = false
			t.check(active == m.pois[i], "run modifier only changes Seraph variant, retaining placement")
		var old: Dictionary = Gen.generate(seed_value, 64, 64, 6, false)
		t.check(m == Gen.generate(seed_value), "seed %d deterministic structure map" % seed_value)
		for key in ["tiles", "path", "river", "plateaus", "mountains", "blocked", "regions"]:
			t.check(m[key] == old[key], "seed %d retains legacy %s" % [seed_value, key])
		var merchants := []
		var old_merchants := []
		for p in m.pois:
			if p.kind == "merchant": merchants.append(p)
		for p in old.pois:
			if p.kind == "merchant": old_merchants.append(p)
		t.check(merchants == old_merchants, "seed %d retains merchant identities and anchors" % seed_value)
		var occupied := {}
		var tile_at := {}
		var trees := {}
		for tile in m.tiles: tile_at[tile.cell] = tile
		for p in m.props:
			if p.large: trees[p.cell] = true
		var valid := true
		var no_decor := true
		for poi in m.pois:
			if poi.kind == "merchant":
				valid = valid and not occupied.has(poi.cell)
				occupied[poi.cell] = true
		for poi in m.pois:
			if poi.kind == "merchant": continue
			found[poi.kind] = true
			valid = valid and Dressing.LAYOUTS.has(poi.kind) and poi.seraph is bool
			valid = valid and poi.cells.size() == int(poi.footprint[0]) * int(poi.footprint[1])
			for c in poi.cells:
				var tile: Dictionary = tile_at.get(c, {})
				valid = valid and not tile.is_empty() and tile.mask == 0 and tile.water == 0
				valid = valid and tile.level == tile_at[poi.cell].level and c not in m.buildable and c not in m.blocked
				valid = valid and not occupied.has(c) and not trees.has(c) and c not in m.path
				occupied[c] = true
				for p in m.props:
					if p.cell == c: no_decor = false
			t.check(not poi.front == Vector2i.ZERO, "seed %d structure has walking approach" % seed_value)
		t.check(valid, "seed %d footprints free, flat, reserved, unique" % seed_value)
		t.check(no_decor, "seed %d every footprint cell clears small decor" % seed_value)
	t.check(seraph_found, "Seraph variants generate only through the run modifier hook")
	var classic_kinds: int = g.structures.data().kinds.keys().filter(func(k): return not bool(g.structures.data().kinds[k].get("roads_only", false))).size()
	t.check(found.size() == classic_kinds, "all five classic data kinds generated across legacy seeds")
	# Rendering is a host gate; headless verifies approved meshes, occupancy and fog state only.
	g.world_kind = "large"
	g.rebuild_map(Gen.generate(3))
	var dressing := Dressing.new()
	dressing.setup(g)
	var hidden := true
	var picked := ""
	for id in dressing.holders:
		picked = str(id)
		hidden = hidden and not dressing.holders[id].visible
		t.check(dressing.holders[id].get_child_count() == Dressing.LAYOUTS[dressing._pois[id].kind].size(), "default structure has no Seraph standard")
	t.check(not picked.is_empty() and hidden, "all structures begin hidden by real fog")
	if not picked.is_empty():
		var poi: Dictionary = dressing._pois[picked]
		g.world_rt.vis.explore(poi.cell)
		dressing.refresh()
		t.check(dressing.holders[picked].visible and dressing.at_cell(poi.cell) == picked, "reveal enables world interaction")
		g.world_rt.content[picked] = {"used": true}
		dressing.refresh()
		t.check(dressing.holders[picked].get_meta("spent"), "used structure is visually spent")
		g.world_rt.content[picked] = {"used": true, "vanished": true}
		dressing.refresh()
		t.check(not dressing.holders[picked].visible and dressing.at_cell(poi.cell) == "", "vanished Seraph removed from world interaction")
	dressing.dispose()
	# The actual campaign hook reaches generation, the standard prop, and a cross-modifier load.
	g.seed_value = active_seed
	g.campaign.run.seed = active_seed
	g.campaign.run.modifiers.seraph = true
	g.rebuild_map()
	var standards := 0
	for id in g.structures.dressing.holders:
		var p: Dictionary = g.structures.poi(str(id))
		var count: int = g.structures.dressing.holders[id].get_child_count()
		t.check(count == Dressing.LAYOUTS[p.kind].size() + (1 if p.seraph else 0), "enabled hook places a standard only beside a Seraph variant")
		if p.seraph: standards += 1
	t.check(standards > 0, "campaign hook generates Seraph variants and standard props")
	var saved: Dictionary = g.serialize()
	g.campaign.run.modifiers = {}
	t.check(g.restore(JSON.parse_string(JSON.stringify(saved))) and g.structures.feature_enabled("seraph"), "save restores the generic run modifier hook")
	t.check(g.serialize().world.content == saved.world.content, "loading retains each stored variant and its initial reward state", "saved=%s restored=%s" % [str(saved.world.content), str(g.serialize().world.content)])
	t.finish()
