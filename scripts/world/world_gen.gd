extends RefCounted
## Large, deterministic data worlds. No nodes, resources, clocks or global RNG.
const Spread := preload("res://scripts/world/world_spread.gd")
const RoadNet := preload("res://scripts/world/road_net.gd")
const WorldRules := preload("res://scripts/world/world_rules.gd")
const MapGen = preload("res://scripts/map_gen.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const EDGES: Array[String] = ["east", "west", "north", "south"]
const HILL_BUSHES: Array[String] = ["deco_bush_block_a", "deco_bush_block_b", "deco_rock_outcrop"]


static func generate(seed: int, w: int = 64, h: int = 64, apron: int = 6, structures_enabled: bool = true, modifiers: Dictionary = {}, map_index := 1) -> Dictionary:
	if bool(modifiers.get("run_v3", false)):
		var strip := StripGen.generate(seed, modifiers, map_index)
		var request: Dictionary = modifiers.get("v3_map", {})
		if int(request.get("gen", 1)) >= 3 and int(request.get("extra_mana_crystals", 0)) > 0:
			# The legacy generator's receipt counts requested extras whenever any crystal exists.
			# Compare with the same RNG input and no extra placement to derive the actual count.
			var without_extra := modifiers.duplicate(true)
			without_extra.v3_map.erase("extra_mana_crystals")
			var base := StripGen.generate(seed, without_extra, map_index)
			var count_crystal := func(el): return el.type == "mana_crystal"
			strip.v3.extra_mana_crystals_applied = maxi(0, strip.v3.elements.filter(count_crystal).size()
				- base.v3.elements.filter(count_crystal).size())
		# run v3 (İP 3): the strip's camps and routes in road_net shape, so the roads director runs unchanged
		strip["road_net"] = preload("res://scripts/world/strip_net.gd").build(strip, map_index, seed)
		return strip
	if not bool(modifiers.get("layout_v5", false)):
		return _generate(seed, w, h, apron, structures_enabled, modifiers, map_index)
	# Always derive the smallest supported size from the seed, including after save/load or map travel.
	# A previously grown map's saved size must not become the next generation's starting size.
	var flags := modifiers.duplicate(true)
	flags.merge({"roads_v1": true, "roads_rev": WorldRules.ROADS_APPROACH}, true)
	for span in range(64, Spread.MAX_SIZE + 1, Spread.SIZE_STEP):
		var result := _generate(seed, span, span, apron, structures_enabled, flags, map_index)
		if not result.is_empty(): return result
	return {}


static func _generate(seed: int, w: int, h: int, apron: int, structures_enabled: bool, modifiers: Dictionary, map_index: int) -> Dictionary:
	# Below this size the requested route, clearings and terrain may not fit.
	if w < 32 or h < 32 or apron < 0:
		return {}
	var rng := RandomNumberGenerator.new()
	# Each grown candidate owns its stream. Replaying the same 12 failed road candidates at
	# every size would make map growth ineffective for seeds rejected by the source graph.
	rng.seed = hash([seed, w, h, "layout_v5"]) if bool(modifiers.get("layout_v5", false)) else seed
	# Layout v2 (TODO BE G01/G02/G04/G06, user 2026-11-09): varied road straights, groves with clearings, rocks and
	# bushes around hills, clustered small decor. New runs set it in campaign.run.modifiers; saves without it (and the
	# decor baseline) keep the v1 layout, so a loaded game regenerates exactly the map it was saved on.
	# Layout v3 (2026-11-27 CONTRACT §4): organic meandering rivers (no parallel canals), natural woodland massifs
	# with feathered edges and glades, mountain-anchored highland plateaus, and distinct camp archetype silhouettes.
	# Layout v4 (2026-11-27 final polish): few large aperiodic river bends (no periodic wiggle), composite L / U /
	# stepped two-level plateaus with shape-driven sparse vegetation, and non-repeating camp module compositions.
	# Opt-in for new runs only; flagless v1/v2/v3 saves regenerate identically.
	var v5 := bool(modifiers.get("layout_v5", false))
	var v4 := bool(modifiers.get("layout_v4", false)) or v5
	var v3 := bool(modifiers.get("layout_v3", false)) or v4
	var v2 := bool(modifiers.get("layout_v2", false)) or v3
	var edge := EDGES[rng.randi_range(0, 3)]
	var path: Array[Vector2i] = []
	var blocked: Array[Vector2i] = []
	var rivers: Array[Array] = []
	var drift_sign := (1 if rng.randf() < 0.5 else -1) if v3 else 1
	var net: Dictionary = {}
	var roads := bool(modifiers.get("roads_v1", false))
	var revision := int(modifiers.get("roads_rev", 0)) if roads else 0
	var road_masks: Dictionary = {}
	var principal_path: Array[Vector2i] = []
	var castle := Vector2i.ZERO
	var road_pois: Array[Dictionary] = []
	var open_land := {}
	if roads:
		var road_cfg := WorldRules.road_config(WorldRules.config(), revision)
		var content_cfg := RoadNet.content_config(revision)
		var interim := bool(modifiers.get("director_interim_layout", false))
		var tutorial := preload("res://scripts/tutorial_world.gd").config() if bool(modifiers.get("tutorial", false)) else {}
		if not tutorial.is_empty():
			content_cfg = {"kinds": {"runestone": content_cfg.kinds.runestone}, "merchant": content_cfg.merchant}
			for entry: Dictionary in [content_cfg.kinds.runestone, content_cfg.merchant]:
				entry.placement = {"anchor": "roadside", "dist_min": 5, "dist_max": 8, "per_map": 1, "road": int(tutorial.camps[0].road)}
		if not v5 and (w != 64 or h != 64):
			return {}
		for _attempt in range(12):
			net = RoadNet.generate(Vector2i(w, h), road_cfg, rng, v5)
			if net.is_empty():
				continue
			road_masks = net.masks
			path.assign(road_masks.keys())
			blocked.assign(net.compound)
			var camp_cells := RoadNet.place_camps(net, road_cfg, seed, rng, map_index, interim, tutorial)
			blocked.append_array(camp_cells)
			if v5 and not Spread.camps_fit(net): continue
			open_land = Spread.castle_ring(net) if v5 else {}
			var no_water := blocked.duplicate()
			no_water.append_array(open_land.keys())
			for camp: Dictionary in net.camps:
				no_water.append(camp.cell)
			var first := _river_v4(path, no_water, {}, w, h, rng, drift_sign, road_masks)
			if first.is_empty():
				continue
			var draft_rivers: Array[Array] = [first]
			if rng.randf() < 0.32:
				var second := _river_v4(path, no_water, MapGen._cell_set(first), w, h, rng, -drift_sign, road_masks)
				if not second.is_empty():
					draft_rivers.append(second)
			var unavailable := MapGen._cell_set(no_water)
			unavailable.merge(road_masks)
			for draft: Array in draft_rivers: unavailable.merge(MapGen._cell_set(draft))
			if v5:
				for cell: Vector2i in camp_cells:
					for dy in range(-1, 2):
						for dx in range(-1, 2): unavailable[cell + Vector2i(dx, dy)] = true
				for camp: Dictionary in net.camps:
					for dy in range(-1, 2):
						for dx in range(-1, 2): unavailable[camp.cell + Vector2i(dx, dy)] = true
			road_pois = Spread.place_content(net, content_cfg, unavailable, Vector2i(w, h), seed, structures_enabled) if v5 else RoadNet.place_content(net, content_cfg, unavailable, Vector2i(w, h), seed, structures_enabled)
			# A late river or camp may consume the last legal anchor of a constrained structure.
			# Retry the complete deterministic layout before committing any terrain or POI IDs.
			if not tutorial.is_empty() and road_pois.size() != (2 if structures_enabled else 1):
				continue
			if tutorial.is_empty() and not interim and not RoadNet.content_complete(net, content_cfg, road_pois, structures_enabled):
				continue
			rivers = draft_rivers
			castle = net.castle
			principal_path.assign(net.roads[0].principal)
			principal_path.reverse()
			break
	else:
		for _attempt in range(160):
			path = _path_v2(edge, w, h, rng) if v2 else _path(edge, w, h, rng)
			if path.is_empty():
				continue
			blocked = _castle_block(path[-1], edge)
			var first := _river_v4(path, blocked, {}, w, h, rng, drift_sign) if v4 else (_river_v3(path, blocked, {}, w, h, rng, drift_sign) if v3 else _river(path, blocked, {}, w, h, rng))
			if not first.is_empty():
				rivers.append(first)
				break
	if rivers.is_empty():
		return {}
	if not roads and v4:
		if rng.randf() < 0.32:
			var second := _river_v4(path, blocked, MapGen._cell_set(rivers[0]), w, h, rng, -drift_sign)
			if not second.is_empty():
				rivers.append(second)
	elif not roads and v3:
		# One strong meandering river is cleaner on most maps; ~30% spawn a second diverging river well separated.
		if rng.randf() < 0.30:
			var second := _river_v3(path, blocked, MapGen._cell_set(rivers[0]), w, h, rng, -drift_sign)
			if not second.is_empty():
				rivers.append(second)
	elif not roads and rng.randf() < 0.5:
		var second := _river(path, blocked, MapGen._cell_set(rivers[0]), w, h, rng)
		if not second.is_empty():
			rivers.append(second)
	var path_set := MapGen._cell_set(path)
	var blocked_set := MapGen._cell_set(blocked)
	var masks := road_masks if roads else MapGen._route_masks(path)
	var river: Array[Vector2i] = []
	var full_rivers: Array[Array] = []
	var waters: Dictionary = {}
	var bridges: Array[Vector2i] = []
	for route: Array[Vector2i] in rivers:
		var full: Array[Vector2i] = []
		for y in range(h + apron - 1, h - 1, -1):
			full.append(Vector2i(route[0].x, y))
		full.append_array(route)
		for y in range(-1, -apron - 1, -1):
			full.append(Vector2i(route[-1].x, y))
		var water_masks := MapGen._route_masks(full)
		water_masks[full[0]] |= MapGen.N
		water_masks[full[-1]] |= MapGen.S
		waters.merge(water_masks)
		full_rivers.append(full)
		river.append_array(route)
		for cell in route:
			if path_set.has(cell):
				bridges.append(cell)
	var forbidden := path_set.duplicate()
	forbidden.merge(MapGen._cell_set(river))
	forbidden.merge(open_land)
	if roads:
		for poi: Dictionary in road_pois:
			blocked_set.merge(MapGen._cell_set(poi.cells))
		RoadNet.finish_graph(net, road_pois)
	var plateaus: Array[Dictionary] = []
	var raised: Dictionary = {}
	var stairs: Dictionary = {}
	var upper_stairs: Dictionary = {}
	var mountains: Array[Vector2i] = []
	var mountain_set: Dictionary = {}
	var clusters := 0
	if v4:
		clusters = _elevations_v4(w, h, path_set, forbidden, blocked_set, plateaus, raised, stairs, upper_stairs, mountains, mountain_set, rng)
	elif v3:
		clusters = _elevations_v3(w, h, forbidden, blocked_set, plateaus, raised, stairs, mountains, mountain_set, rng)
	else:
		var plateau_target := rng.randi_range(4, 9)
		for _try in range(1200):
			if plateaus.size() == plateau_target:
				break
			var size := Vector2i(rng.randi_range(2, 5), rng.randi_range(2, 4))
			var rect := Rect2i(Vector2i(rng.randi_range(1, w - size.x - 1), rng.randi_range(1, h - size.y - 1)), size)
			if not MapGen._plateau_ok(rect, forbidden, blocked_set, raised, stairs, {}):
				continue
			var options := MapGen._stairs_options(rect, forbidden, blocked_set, raised, stairs, w, h)
			# Keep the approach clear of water/path and existing stairs, too.
			options = options.filter(func(o: Dictionary) -> bool: return not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))
			if options.is_empty():
				continue
			var option: Dictionary = options[rng.randi_range(0, options.size() - 1)]
			plateaus.append({"rect": rect, "stairs": option.cell, "stairs_rot": option.rot})
			raised.merge(MapGen._cell_set(MapGen._rect_cells(rect)))
			stairs[option.cell] = option.rot
		var mountain_target := rng.randi_range(3, 7)
		for _try in range(600):
			if clusters == mountain_target:
				break
			var start := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
			if not _mountain_ok(start, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
				continue
			var cluster: Array[Vector2i] = [start]
			var target := rng.randi_range(2, 5)
			for _grow in range(24):
				if cluster.size() == target:
					break
				var next := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
				if next not in cluster and _mountain_ok(next, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
					cluster.append(next)
			if cluster.size() >= 2:
				mountains.append_array(cluster)
				mountain_set.merge(MapGen._cell_set(cluster))
				clusters += 1
	# Reserve connected clearings before forest placement, so regions stay open.
	var region_forbidden := forbidden.duplicate()
	region_forbidden.merge(blocked_set)
	region_forbidden.merge(raised)
	region_forbidden.merge(stairs)
	region_forbidden.merge(mountain_set)
	var regions := _regions(path_set, region_forbidden, w, h, rng)
	if regions.size() < 4 or plateaus.size() < 4 or clusters < 3:
		return {}
	var clearing: Dictionary = open_land.duplicate()
	if v5:
		for poi: Dictionary in road_pois:
			for cell: Vector2i in poi.cells:
				for dy in range(-1, 2):
					for dx in range(-1, 2): clearing[cell + Vector2i(dx, dy)] = true
	for region: Dictionary in regions:
		clearing.merge(MapGen._cell_set(region.cells))
	# Wide structures may extend two cells beyond their anchor's original clearing. Reserve that dry,
	# flat-land envelope before trees/rocks are drawn, rather than silently omitting a POI later.
	# No flag: the exact legacy RNG/forest/POI stream stays untouched.
	if structures_enabled and bool(modifiers.get("structure_spread_v1", false)):
		for region: Dictionary in regions:
			for anchor: Vector2i in region.cells:
				for dy: int in range(3):
					for dx: int in range(3):
						var cell: Vector2i = anchor + Vector2i(dx, dy)
						if MapGen._inside(cell, w, h) and not region_forbidden.has(cell):
							clearing[cell] = true
	var tiles: Array[Dictionary] = []
	var apron_tiles: Array[Dictionary] = []
	var lookup: Dictionary = {}
	for y in range(-apron, h + apron):
		for x in range(-apron, w + apron):
			var cell := Vector2i(x, y)
			var tile: Dictionary
			if v4 and upper_stairs.has(cell):
				var sid := "stairs_stone_b" if posmod(cell.x + cell.y, 2) == 1 else "stairs_stone"
				tile = {"cell": cell, "id": sid, "rot": int(upper_stairs[cell]), "mask": 0, "water": 0, "level": 1}
			elif v4 and int(raised.get(cell, 0)) >= 2:
				var pid := "plateau_grass_l1_b" if posmod(cell.x + cell.y, 2) == 1 else "plateau_grass_l1"
				tile = {"cell": cell, "id": pid, "rot": rng.randi_range(0, 3), "mask": 0, "water": 0, "level": 2}
			else:
				tile = MapGen._tile_v2(cell, masks.get(cell, 0), waters.get(cell, 0), raised.has(cell), stairs, rng)
				if roads and tile.mask == MapGen.N + MapGen.S and tile.water != 0:
					tile.rot = 0
			lookup[cell] = tile
			if MapGen._inside(cell, w, h):
				tiles.append(tile)
			else:
				apron_tiles.append(tile)
	var props: Array[Dictionary] = []
	var apron_props: Array[Dictionary] = []
	var reserved: Dictionary = {}
	for cell in mountains:
		MapGen._place(cell, "deco_rock_mountain_a" if rng.randf() < 0.5 else "deco_rock_mountain_b", true, 0, props, reserved, rng)
	var hazards := forbidden.duplicate()
	hazards.merge(waters)
	hazards.merge(stairs)
	if v4:
		hazards.merge(upper_stairs)
	var noise := MapGen._noise_grid(rng, w + apron * 2, h + apron * 2)
	var coarse := MapGen._noise_grid(rng, (w + apron * 2) / 2 + 1, (h + apron * 2) / 2 + 1)
	var eligible: Array[Dictionary] = []
	var outer: Array[Dictionary] = []
	for tile: Dictionary in tiles + apron_tiles:
		var cell: Vector2i = tile.cell
		if hazards.has(cell) or blocked_set.has(cell) or mountain_set.has(cell) or clearing.has(cell) or MapGen._near(cell, hazards, 1):
			continue
		var p := cell + Vector2i(apron, apron)
		var entry := {"cell": cell, "score": 0.72 * MapGen._value_noise(coarse, p / 2) + 0.28 * MapGen._value_noise(noise, p)}
		if MapGen._inside(cell, w, h):
			eligible.append(entry)
		else:
			outer.append(entry)
	MapGen._rank(eligible, w + apron * 2)
	MapGen._rank(outer, w + apron * 2)
	var forest: Dictionary = {}
	var depths: Dictionary
	var large := mountain_set.duplicate()
	if v4:
		var frng := RandomNumberGenerator.new()
		frng.seed = hash([seed, 4049])
		depths = _forest_v4(eligible, outer, w, h, seed, waters, raised, frng)
		forest = depths
		for cell: Vector2i in _sorted_cells(forest):
			var output: Array[Dictionary] = props if MapGen._inside(cell, w, h) else apron_props
			var before := output.size()
			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, frng)
			if output.size() > before:
				output[-1].scale = snappedf(frng.randf_range(0.88, 1.12), 0.01)
			large[cell] = true
		_plateau_dressing_v4(plateaus, w, h, path_set, hazards, blocked_set, large, clearing, stairs, upper_stairs, mountain_set, lookup, props, reserved, frng)
	elif v3:
		var frng := RandomNumberGenerator.new()
		frng.seed = hash([seed, 4033])
		depths = _forest_v3(eligible, outer, w, h, seed, waters, raised, frng)
		forest = depths
		for cell: Vector2i in _sorted_cells(forest):
			var output: Array[Dictionary] = props if MapGen._inside(cell, w, h) else apron_props
			var before := output.size()
			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, frng)
			if output.size() > before:
				output[-1].scale = snappedf(frng.randf_range(0.88, 1.12), 0.01)
			large[cell] = true
		_hill_dressing_v3(plateaus, w, h, hazards, blocked_set, large, clearing, stairs, mountain_set, lookup, props, reserved, frng)
	elif v2:
		var frng := RandomNumberGenerator.new()
		frng.seed = hash([seed, 4021])
		depths = _forest_v2(eligible, outer, seed, frng)
		forest = depths
		for cell: Vector2i in _sorted_cells(forest):
			var output: Array[Dictionary] = props if MapGen._inside(cell, w, h) else apron_props
			var before := output.size()
			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, frng)
			if output.size() > before:
				output[-1].scale = snappedf(frng.randf_range(0.9, 1.1), 0.01)   # G08: same model, slightly different size
			large[cell] = true
		_hill_dressing(plateaus, w, h, hazards, blocked_set, large, clearing, stairs, lookup, props, reserved, frng)
	else:
		for i in range(roundi(eligible.size() * 0.40)):
			forest[eligible[i].cell] = true
		for i in range(roundi(outer.size() * 0.84)):
			forest[outer[i].cell] = true
		depths = MapGen.forest_depths(forest)
		for cell: Vector2i in forest:
			var output: Array[Dictionary] = props if MapGen._inside(cell, w, h) else apron_props
			MapGen._forest(cell, depths[cell], lookup[cell].level, output, reserved, rng)
			large[cell] = true
	var buildable: Array[Vector2i] = []
	for tile: Dictionary in tiles + apron_tiles:
		var cell: Vector2i = tile.cell
		var inside := MapGen._inside(cell, w, h)
		var output: Array[Dictionary] = props if inside else apron_props
		if tile.water != 0:
			if tile.mask == 0 and tile.water in [5, 10] and rng.randf() < 0.3:
				MapGen._place(cell, "deco_reeds", false, 0, output, reserved, rng, tile.water)
			continue
		if tile.mask != 0 or stairs.has(cell) or upper_stairs.has(cell) or blocked_set.has(cell) or large.has(cell):
			continue
		if inside and tile.level == 0 and not clearing.has(cell) and not MapGen._near(cell, hazards, 1):
			var rocky := MapGen._near(cell, mountain_set, 2)
			if rng.randf() < (0.55 if rocky else 0.025):
				var ids: Array[String] = MapGen.ROCKS if rocky else MapGen.LARGE
				MapGen._place(cell, ids[rng.randi_range(0, ids.size() - 1)], true, 0, output, reserved, rng)
				large[cell] = true
				continue
		if inside:
			buildable.append(cell)
		if v5 and open_land.has(cell): continue
		if rng.randf() < 0.35:
			var ids: Array[String] = MapGen.SMALL if rng.randf() < 0.5 else MapGen.TINY
			MapGen._place(cell, ids[rng.randi_range(0, ids.size() - 1)], false, tile.level, output, reserved, rng)
	var pois: Array[Dictionary] = []
	var kinds: Array[String] = ["merchant", "chest", "event"]
	var poi_cells: Dictionary = {}
	var poi_cfg: Dictionary = preload("res://scripts/world/world_rules.gd").config().get("poi", {})
	var poi_min: int = int(poi_cfg.get("count_min", 6)) + (1 if v3 and structures_enabled else 0)
	if roads:
		pois = road_pois
		for poi: Dictionary in pois:
			poi_cells.merge(MapGen._cell_set(poi.cells))
	else:
		var poi_target: int = rng.randi_range(poi_min, int(poi_cfg.get("count_max", 14)))
		for i in range(poi_target):
			var region: Dictionary = regions[i % regions.size()]
			var choices: Array[Vector2i] = []
			for cell: Vector2i in region.cells:
				if not poi_cells.has(cell):
					choices.append(cell)
			var cell := choices[rng.randi_range(0, choices.size() - 1)]
			poi_cells[cell] = true
			pois.append({"id": "poi_%d_%d" % [seed, i], "kind": kinds[i % 3], "cell": cell, "region": region.id})
			buildable.erase(cell)
		if structures_enabled:
			_replace_structures(pois, buildable, poi_cells, lookup, large, regions, path_set, blocked_set, path[-1], seed, Vector2i(w, h), modifiers)
	MapGen.decorate_map(props, apron_props, seed, poi_cells, v2)
	if revision >= WorldRules.ROADS_APPROACH:
		# Compound cells are already reserved. Paint them after the last generation roll
		# so the approaches cannot move terrain, camp routes or roadside content.
		var approaches := RoadNet.add_castle_approaches(net)
		for cell: Vector2i in approaches:
			lookup[cell].merge(MapGen._tile_v2(cell, approaches[cell], 0, false, {}, rng), true)
	if roads:
		path = principal_path
	else:
		castle = path[-1]
	var path_world: Array[Vector3] = []
	for cell in path:
		path_world.append(Vector3(cell.x * 2.0, 0.0, -cell.y * 2.0))
	var result := {"size": Vector2i(w, h), "apron": apron, "spawn": path[0], "castle": castle, "path": path,
		"path_world": path_world, "river": river, "bridge": bridges[0], "bridges": bridges, "castle_edge": edge,
		"path_len": path.size(), "plateaus": plateaus, "mountains": mountains, "tiles": tiles,
		"buildable": buildable, "blocked": blocked, "props": props, "apron_tiles": apron_tiles,
		"apron_props": apron_props, "regions": regions, "pois": pois}
	if roads: result["road_net"] = net
	if v5: result["layout_v5"] = true
	if structures_enabled: result["structures_revision"] = 1
	return result




static func _path(edge: String, w: int, h: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	# Advance on one axis with bounded lateral excursions. Separate parallel runs
	# by >=3 cells: this proves the induced-path rule without backtracking.
	var horizontal := edge in ["east", "west"]
	var major := w if horizontal else h
	var minor := h if horizontal else w
	var u := 2
	var v := rng.randi_range(2, minor / 4)
	var route: Array[Vector2i] = [Vector2i(u, v)]
	var tendency := 1
	var compact := major < w or w < 48
	var lateral_min := 8 if w > major * 1.15 else 6
	# A first lateral run supplies length on compact/landscape maps without
	# weakening the minimum separation between subsequent parallel runs.
	if compact:
		for _i in range(rng.randi_range(lateral_min, 8)):
			v += 1
			route.append(Vector2i(u, v))
	var low := route[0].y
	var high := v
	while u < major - 3:
		var left := major - 3 - u
		var run_min := 3 if major < w * 1.35 else 6
		var run_max := (3 if major < w else 4) if major < w * 1.35 else 8
		var run := mini(rng.randi_range(run_min, run_max), left)
		if left - run in [1, 2]:
			run = left if left <= 8 else left - 3
		for _i in range(run):
			u += 1
			route.append(Vector2i(u, v))
		if u == major - 3:
			break
		var length := rng.randi_range(lateral_min, 8)
		if v + tendency * length < 2 or v + tendency * length > minor - 3:
			tendency *= -1
		if v + tendency * length < 2 or v + tendency * length > minor - 3:
			return []
		for _i in range(length):
			v += tendency
			route.append(Vector2i(u, v))
		low = mini(low, v)
		high = maxi(high, v)
	if v < ceili(minor * 0.25) or v > floori(minor * 0.75) or high - low < minor * 0.6:
		return []
	if route.size() < ceili(2.6 * w) or route.size() > floori(4.2 * w):
		return []
	var result: Array[Vector2i] = []
	for cell in route:
		match edge:
			"east": result.append(cell)
			"west": result.append(Vector2i(w - 1 - cell.x, cell.y))
			"north": result.append(Vector2i(cell.y, cell.x))
			"south": result.append(Vector2i(cell.y, h - 1 - cell.x))
	if Vector2(result[0] - result[-1]).length() < 0.6 * w:
		return []
	return result


## v2 road (G02, user 2026-11-09: "yolun genişliği sabit; grid korunarak farklı uzunluklarda düz bölümler ve kontrollü
## zikzaklar; tamamen kıvrımlı da olmasın"). Same frame and acceptance rules as _path: advance on the major axis,
## sweep across the minor axis, turn back at the bounds. The straights vary (3–4 mostly, now and then 5–8 along the
## road; 3–11 across), and a sweep sometimes doubles back for one short leg (a controlled zigzag). Every straight
## between two opposite legs is >= 3 cells, so parallel legs keep room for towers.
static func _path_v2(edge: String, w: int, h: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var horizontal := edge in ["east", "west"]
	var major := w if horizontal else h
	var minor := h if horizontal else w
	var u := 2
	var v := rng.randi_range(2, minor / 4)
	var route: Array[Vector2i] = [Vector2i(u, v)]
	var tendency := 1
	var compact := major < w or w < 48
	if compact:
		for _i in range(rng.randi_range(6 if w <= major * 1.15 else 8, 8)):
			v += 1
			route.append(Vector2i(u, v))
	var low := route[0].y
	var high := v
	var previous := tendency if compact else 0
	while u < major - 3:
		var left := major - 3 - u
		var k := rng.randf()
		var run := 3 if k < 0.45 else (4 if k < 0.8 else (rng.randi_range(5, 6) if k < 0.95 else rng.randi_range(7, 8)))
		run = mini(run, left)
		if left - run in [1, 2]:
			run = left if left <= 8 else left - 3
		for _i in range(run):
			u += 1
			route.append(Vector2i(u, v))
		if u == major - 3:
			break
		k = rng.randf()
		var length := rng.randi_range(3, 5) if k < 0.12 else (rng.randi_range(6, 9) if k < 0.45 else rng.randi_range(9, 11))
		var step := tendency
		if previous == tendency and rng.randf() < 0.15:
			step = -tendency
			length = rng.randi_range(3, 5)
		if v + step * length < 2 or v + step * length > minor - 3:
			step = -step
			tendency = step
		if v + step * length < 2 or v + step * length > minor - 3:
			return []
		for _i in range(length):
			v += step
			route.append(Vector2i(u, v))
		previous = step
		low = mini(low, v)
		high = maxi(high, v)
	if v < ceili(minor * 0.25) or v > floori(minor * 0.75) or high - low < minor * 0.6:
		return []
	if route.size() < ceili(2.6 * w) or route.size() > floori(4.2 * w):
		return []
	var result: Array[Vector2i] = []
	for cell in route:
		match edge:
			"east": result.append(cell)
			"west": result.append(Vector2i(w - 1 - cell.x, cell.y))
			"north": result.append(Vector2i(cell.y, cell.x))
			"south": result.append(Vector2i(cell.y, h - 1 - cell.x))
	if Vector2(result[0] - result[-1]).length() < 0.6 * w:
		return []
	return result


## v2 trees (G01, user 2026-11-09: "mevcut ağaç modelleri korunsun; rastgele tek tek yerine 3–7 ağaçlık gruplar,
## aralarında küçük açıklıklar ve bazen tek başına ağaçlar; kenardaki orman da fazla düzenli görünmesin").
## Returns forest cell -> size tier (1 small, 2 medium, 3 big, MapGen._forest's depth): a few coherent woods with
## small clearings inside, groves of 3–7 with open ground between them, a few lone trees, and a ragged edge forest
## with meadow pockets. `eligible` / `outer` are the noise-ranked candidates (best first), as in v1.
static func _forest_v2(eligible: Array[Dictionary], outer: Array[Dictionary], seed: int, rng: RandomNumberGenerator) -> Dictionary:
	var woods: Dictionary = {}
	for i in range(roundi(eligible.size() * 0.26)):
		woods[eligible[i].cell] = true
	for i in range(roundi(outer.size() * 0.86)):
		var c: Vector2i = outer[i].cell
		if posmod(hash([seed, c.x, c.y, 31]), 100) >= 9:      # meadow pockets break the edge forest's wall
			woods[c] = true
	var depth := MapGen.forest_depths(woods)
	var tiers: Dictionary = {}
	for c: Vector2i in _sorted_cells(woods):
		var d: int = depth[c]
		if d >= 3 and posmod(hash([seed, c.x, c.y, 57]), 100) < 9:
			continue                                           # a small clearing inside the wood
		# sizes step inward but not in rings: an edge tree may be medium, a core tree medium
		tiers[c] = clampi(d + rng.randi_range(-1, 1) if d > 1 else rng.randi_range(1, 2), 1, 3)
	# groves in the open: 3–7 trees, never touching another wood or grove, so small gaps stay between them
	var open: Dictionary = {}
	for e: Dictionary in eligible:
		if not woods.has(e.cell):
			open[e.cell] = true
	var candidates: Array = open.keys()
	candidates.sort()
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = candidates[i]; candidates[i] = candidates[j]; candidates[j] = tmp
	var grove_target := roundi(eligible.size() * 0.10)
	var lone_target := roundi(eligible.size() * 0.015)
	var grove_cells := 0
	var lone := 0
	for start: Vector2i in candidates:
		if grove_cells >= grove_target and lone >= lone_target:
			break
		if _touches(start, tiers, 2):
			continue
		var want := rng.randi_range(3, 7) if grove_cells < grove_target else 1
		if want == 1 and lone >= lone_target:
			continue
		var grove: Array[Vector2i] = [start]
		for _grow in range(want * 4):
			if grove.size() >= want:
				break
			var next: Vector2i = grove[rng.randi_range(0, grove.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if open.has(next) and next not in grove and not _touches(next, tiers, 2):
				grove.append(next)
		if want > 1 and grove.size() < 3:
			continue
		for i in grove.size():
			tiers[grove[i]] = rng.randi_range(2, 3) if i == 0 else rng.randi_range(1, 2)   # one taller tree leads
		if want == 1:
			lone += 1
		else:
			grove_cells += grove.size()
	return tiers


## v2 hills (G04, user 2026-11-09: "tepeler zaten var; merdiven ve patikalar korunsun; tepe çevresine birkaç kaya/çalı
## grubu"): 2–4 large rocks or bushes on free ground cells touching each plateau, never next to its stairs.
static func _hill_dressing(plateaus: Array[Dictionary], w: int, h: int, hazards: Dictionary, blocked: Dictionary,
		large: Dictionary, clearing: Dictionary, stairs: Dictionary, lookup: Dictionary, props: Array[Dictionary],
		reserved: Dictionary, rng: RandomNumberGenerator) -> void:
	for plateau: Dictionary in plateaus:
		var rect: Rect2i = plateau.rect
		var ring: Array[Vector2i] = []
		for y in range(rect.position.y - 1, rect.end.y + 1):
			for x in range(rect.position.x - 1, rect.end.x + 1):
				var c := Vector2i(x, y)
				if rect.has_point(c) or not MapGen._inside(c, w, h) or not lookup.has(c) or int(lookup[c].level) != 0:
					continue
				if hazards.has(c) or blocked.has(c) or large.has(c) or clearing.has(c) or MapGen._near(c, stairs, 1) \
						or MapGen._near(c, hazards, 1) or int(lookup[c].mask) != 0:
					continue
				ring.append(c)
		var want := mini(ring.size(), rng.randi_range(2, 4))
		var rocky := rng.randf() < 0.6
		for _i in range(want):
			var c: Vector2i = ring.pop_at(rng.randi_range(0, ring.size() - 1))
			var ids: Array[String] = MapGen.ROCKS if rocky else HILL_BUSHES
			if MapGen._place(c, ids[rng.randi_range(0, ids.size() - 1)], true, 0, props, reserved, rng):
				props[-1].scale = snappedf(rng.randf_range(0.85, 1.05), 0.01)
				large[c] = true


static func _touches(c: Vector2i, cells: Dictionary, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if (dx != 0 or dy != 0) and cells.has(c + Vector2i(dx, dy)):
				return true
	return false


static func _sorted_cells(cells: Dictionary) -> Array:
	var out: Array = cells.keys()
	out.sort()
	return out


## v3 meandering river (2026-11-27 CONTRACT §4.1): grid-compatible sweeping curves with >= 3-tile straight legs
## (no long parallel straight canals, no pointless 1-tile zigzags). Retains exact induced-route, bridge-crossing,
## and straight apron invariants.
static func _river_v3(path: Array[Vector2i], blocked: Array[Vector2i], old: Dictionary, w: int, h: int, rng: RandomNumberGenerator, drift_sign: int) -> Array[Vector2i]:
	var path_set := MapGen._cell_set(path)
	var masks := MapGen._route_masks(path)
	var blocked_set := MapGen._cell_set(blocked)
	var old_sep := 2 if not old.is_empty() else 1
	var clear: Dictionary = {}
	var clear_grid := PackedByteArray()
	clear_grid.resize(w * h)
	for y in range(h):
		for x in range(w):
			var c := Vector2i(x, y)
			if path_set.has(c) or blocked_set.has(c) or (not old.is_empty() and MapGen._near(c, old, old_sep)):
				continue
			var near_path := false
			for d in DIRS:
				if path_set.has(c + d):
					near_path = true
					break
			if not near_path:
				clear[c] = true
				clear_grid[y * w + x] = 1
	var candidates: Array[Dictionary] = []
	for c in path:
		if masks[c] == 10 and masks.get(c + Vector2i.LEFT, 0) == 10 and masks.get(c + Vector2i.RIGHT, 0) == 10:
			var north := c + Vector2i(0, 2)
			var south := c - Vector2i(0, 2)
			if clear.has(north) and clear.has(south) and not blocked_set.has(c) and (old.is_empty() or not MapGen._near(c, old, 8)):
				var central := 0.45 if (c.x >= 8 and c.x <= w - 9) else 0.0
				candidates.append({"cell": c, "score": central + rng.randf()})
	MapGen._rank(candidates, w)
	var best: Array[Vector2i] = []
	var best_score := -1
	for entry: Dictionary in candidates.slice(0, 24):
		var c: Vector2i = entry.cell
		var tunnel: Array[Vector2i] = [c + Vector2i(0, 1), c, c - Vector2i(0, 1)]
		var north := _water_leg_v3(c + Vector2i(0, 2), h - 1, clear_grid, tunnel, w, h, rng, drift_sign)
		if north.is_empty():
			continue
		var occupied: Array[Vector2i] = north.duplicate()
		occupied.append_array(tunnel)
		var south := _water_leg_v3(c - Vector2i(0, 2), 0, clear_grid, occupied, w, h, rng, -drift_sign)
		if south.is_empty():
			continue
		north.reverse()
		north.append_array(tunnel)
		north.append_array(south)
		var min_x := w
		var max_x := 0
		var bends := 0
		for i in range(north.size()):
			min_x = mini(min_x, north[i].x)
			max_x = maxi(max_x, north[i].x)
			if i >= 2 and (north[i] - north[i - 1]) != (north[i - 1] - north[i - 2]):
				bends += 1
		var span := max_x - min_x
		var q := span * 10 + bends
		if span >= 8 and bends >= 4:
			return north
		if q > best_score:
			best_score = q
			best = north
	return best if not best.is_empty() else _river(path, blocked, old, w, h, rng)


## Monotone-Y row-by-row DP meandering river leg using a flat PackedByteArray passability grid.
## Globally navigates around path loops without dead ends, mathematically guarantees an induced simple route
## (every horizontal bend of 3..18 tiles is followed by >= 4 straight vertical tiles or reaches the map border ->
## zero self-touching and zero 1-tile stair-step zigzags), and follows a smooth seeded sinusoidal + macro-drift
## centerline so rivers sweep gracefully across the landscape.
static func _water_leg_v3(start: Vector2i, target_y: int, clear_grid: PackedByteArray, occupied: Array[Vector2i], w: int, h: int, rng: RandomNumberGenerator, drift_sign: int) -> Array[Vector2i]:
	if start.x < 0 or start.x >= w or start.y < 0 or start.y >= h:
		return []
	if clear_grid[start.y * w + start.x] == 0:
		return []
	var passable := clear_grid.duplicate()
	for oc: Vector2i in occupied:
		if oc == start:
			return []
		if oc.x >= 0 and oc.x < w and oc.y >= 0 and oc.y < h:
			passable[oc.y * w + oc.x] = 0
		for d in DIRS:
			var nb := oc + d
			if nb != start and nb.x >= 0 and nb.x < w and nb.y >= 0 and nb.y < h:
				passable[nb.y * w + nb.x] = 0
	if start.y == target_y:
		return [start]
	var dy := 1 if target_y > start.y else -1
	var steps := absi(target_y - start.y)
	# Seeded sweeping centerline x_target(step) with broad graceful bends and gentle macro drift.
	var amp := rng.randf_range(5.5, 9.5)
	var period := rng.randf_range(22.0, 34.0)
	var drift := float(drift_sign) * rng.randf_range(0.20, 0.42)
	var x_target := PackedFloat32Array()
	x_target.resize(steps + 1)
	for s in range(steps + 1):
		var tx := float(start.x) + drift * float(s) + float(drift_sign) * amp * sin(TAU * float(s) / period)
		x_target[s] = clampf(tx, 3.0, float(w - 4))
	# dp[s * w + x] = min cost to reach (x, start.y + s * dy) via a vertical arrival.
	var total_states := (steps + 1) * w
	var dp := PackedFloat32Array()
	dp.resize(total_states)
	dp.fill(1e20)
	var par_s := PackedInt32Array()
	par_s.resize(total_states)
	par_s.fill(-1)
	var par_x := PackedInt32Array()
	par_x.resize(total_states)
	par_x.fill(-1)
	dp[start.x] = 0.0
	for s in range(steps):
		var y := start.y + s * dy
		var y_off := y * w
		var ny_off := (y + dy) * w
		var row_off := s * w
		var rem := steps - s
		var v_step := mini(4, rem)
		for x in range(1, w - 1):
			var base_cost := dp[row_off + x]
			if base_cost >= 1e19:
				continue
			# 1. Straight vertical step (x, y) -> (x, y + dy)
			if passable[ny_off + x] != 0:
				var vcost := base_cost + 1.0 + 0.55 * absf(float(x) - x_target[s + 1])
				var idx1 := (s + 1) * w + x
				if vcost < dp[idx1]:
					dp[idx1] = vcost
					par_s[idx1] = s
					par_x[idx1] = x
			# 2. Macro horizontal bend of length 3..18 + v_step vertical clearance (s >= 1 keeps >= 3 vertical cells from bridge)
			if s >= 1:
				for dir in [-1, 1]:
					var max_l := mini(18, (w - 3 - x) if dir > 0 else (x - 2))
					for L in range(1, max_l + 1):
						var nx: int = x + dir * L
						if passable[y_off + nx] == 0:
							break
						if L < 3:
							continue
						var v_ok := true
						var err_sum := 0.0
						for k in range(1, v_step + 1):
							if passable[(y + dy * k) * w + nx] == 0:
								v_ok = false
								break
							err_sum += absf(float(nx) - x_target[s + k])
						if v_ok:
							var bcost := base_cost + float(v_step) + 2.6 + 0.08 * float(L) + 0.55 * err_sum
							var idx_v := (s + v_step) * w + nx
							if bcost < dp[idx_v]:
								dp[idx_v] = bcost
								par_s[idx_v] = s
								par_x[idx_v] = x
	var best_x := -1
	var best_cost := 1e19
	var end_off := steps * w
	for x in range(1, w - 1):
		if dp[end_off + x] < best_cost:
			best_cost = dp[end_off + x]
			best_x = x
	if best_x < 0:
		return []
	# Reconstruct transitions backward into an ordered cell list from start to (best_x, target_y).
	var hops: Array[Vector2i] = []
	var cs := steps
	var cx := best_x
	while cs > 0:
		var ps := par_s[cs * w + cx]
		var px := par_x[cs * w + cx]
		hops.append(Vector2i(px, ps))
		cs = ps
		cx = px
	hops.reverse()
	var leg: Array[Vector2i] = [start]
	var cur_x := start.x
	var cur_s := 0
	for h_idx in range(hops.size()):
		var next_x := best_x if h_idx == hops.size() - 1 else hops[h_idx + 1].x
		var next_s := steps if h_idx == hops.size() - 1 else hops[h_idx + 1].y
		var y0 := start.y + cur_s * dy
		if next_x != cur_x:
			var step_dir := signi(next_x - cur_x)
			for k in range(1, absi(next_x - cur_x) + 1):
				leg.append(Vector2i(cur_x + step_dir * k, y0))
		for k in range(1, next_s - cur_s + 1):
			leg.append(Vector2i(next_x, y0 + k * dy))
		cur_x = next_x
		cur_s = next_s
	return leg


## v3 elevations (2026-11-27 CONTRACT §4.2): cohesive highland plateaus (larger elongated shelves, often paired
## along ridgelines) with mountain rock clusters anchored directly to plateau backs/flanks so elevations read as
## natural terrain shoulders rather than isolated floating stone rectangles.
static func _elevations_v3(w: int, h: int, forbidden: Dictionary, blocked_set: Dictionary, plateaus: Array[Dictionary],
		raised: Dictionary, stairs: Dictionary, mountains: Array[Vector2i], mountain_set: Dictionary, rng: RandomNumberGenerator) -> int:
	var plateau_target := rng.randi_range(4, 7)
	var pref_sizes: Array[Vector2i] = [Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4)]
	for attempt in range(1400):
		if plateaus.size() == plateau_target:
			break
		var size: Vector2i = pref_sizes[rng.randi_range(0, pref_sizes.size() - 1)] if attempt < 700 else Vector2i(rng.randi_range(2, 5), rng.randi_range(2, 4))
		var pos := Vector2i(rng.randi_range(1, w - size.x - 1), rng.randi_range(1, h - size.y - 1))
		if not plateaus.is_empty() and attempt < 800 and rng.randf() < 0.55:
			var anchor: Rect2i = plateaus[rng.randi_range(0, plateaus.size() - 1)].rect
			var ox := rng.randi_range(-7, 7)
			var oy := rng.randi_range(-7, 7)
			if absi(ox) >= 3 or absi(oy) >= 3:
				pos = Vector2i(clampi(anchor.position.x + ox, 1, w - size.x - 1), clampi(anchor.position.y + oy, 1, h - size.y - 1))
		var rect := Rect2i(pos, size)
		if not MapGen._plateau_ok(rect, forbidden, blocked_set, raised, stairs, {}):
			continue
		var options := MapGen._stairs_options(rect, forbidden, blocked_set, raised, stairs, w, h)
		options = options.filter(func(o: Dictionary) -> bool: return not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))
		if options.is_empty():
			continue
		var option: Dictionary = options[rng.randi_range(0, options.size() - 1)]
		plateaus.append({"rect": rect, "stairs": option.cell, "stairs_rot": option.rot})
		raised.merge(MapGen._cell_set(MapGen._rect_cells(rect)))
		stairs[option.cell] = option.rot
	# Anchor mountain clusters against plateau flanks first so elevations blend into rocky shoulders.
	var mountain_target := rng.randi_range(3, 6)
	var clusters := 0
	var flank_starts: Array[Vector2i] = []
	for p: Dictionary in plateaus:
		var r: Rect2i = p.rect
		var st_c: Vector2i = p.stairs
		for y in range(r.position.y - 1, r.end.y + 1):
			for x in range(r.position.x - 1, r.end.x + 1):
				var c := Vector2i(x, y)
				if r.has_point(c) or (c.x != r.position.x - 1 and c.x != r.end.x and c.y != r.position.y - 1 and c.y != r.end.y):
					continue
				# Skip corners and cells touching the stair approach.
				var on_x := c.x >= r.position.x and c.x < r.end.x
				var on_y := c.y >= r.position.y and c.y < r.end.y
				if not (on_x or on_y) or (c - st_c).length_squared() <= 2:
					continue
				if _mountain_ok(c, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
					flank_starts.append(c)
	for i in range(flank_starts.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := flank_starts[i]; flank_starts[i] = flank_starts[j]; flank_starts[j] = tmp
	var flank_goal := mini(mountain_target - 1, 4)
	for start: Vector2i in flank_starts:
		if clusters >= flank_goal:
			break
		if not _mountain_ok(start, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
			continue
		var cluster: Array[Vector2i] = [start]
		var target := rng.randi_range(2, 5)
		for _grow in range(28):
			if cluster.size() == target:
				break
			var next := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if next not in cluster and _mountain_ok(next, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
				cluster.append(next)
		if cluster.size() >= 2:
			mountains.append_array(cluster)
			mountain_set.merge(MapGen._cell_set(cluster))
			clusters += 1
	for _try in range(600):
		if clusters == mountain_target:
			break
		var start := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		if not _mountain_ok(start, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
			continue
		var cluster: Array[Vector2i] = [start]
		var target := rng.randi_range(2, 5)
		for _grow in range(24):
			if cluster.size() == target:
				break
			var next := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if next not in cluster and _mountain_ok(next, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
				cluster.append(next)
		if cluster.size() >= 2:
			mountains.append_array(cluster)
			mountain_set.merge(MapGen._cell_set(cluster))
			clusters += 1
	return clusters


## v3 natural forests (2026-11-27 CONTRACT §4.2): coherent macro woodland massifs with dense cores, ragged
## organic feathered edges, internal meadow glades, and river/plateau-anchoring groves rather than uniform scatter.
static func _forest_v3(eligible: Array[Dictionary], outer: Array[Dictionary], w: int, h: int, seed: int,
		waters: Dictionary, raised: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	# Multi-scale macro score per eligible cell: broad 9-tile woodland massifs + ragged 3.5-tile edge breakup.
	var scored: Array[Dictionary] = []
	for e: Dictionary in eligible:
		var c: Vector2i = e.cell
		var macro := MapGen.patch_value(seed + 101, c, 9.5)
		var med := MapGen.patch_value(seed + 211, c, 4.0)
		var edge_bias := 0.08 if (c.x <= 4 or c.y <= 4 or c.x >= w - 5 or c.y >= h - 5) else 0.0
		# Slight affinity for plateau flanks & outer river valleys (keeps central corridors readable)
		var land_bias := 0.05 if MapGen._near(c, raised, 2) else (0.04 if MapGen._near(c, waters, 2) else 0.0)
		scored.append({"cell": c, "score": 0.62 * macro + 0.28 * med + 0.10 * float(e.score) + edge_bias + land_bias})
	MapGen._rank(scored, w + 24)
	var woods: Dictionary = {}
	var massif_count := roundi(scored.size() * 0.25)
	for i in range(massif_count):
		var c: Vector2i = scored[i].cell
		# Feather the outer 20% of the massif threshold so borders are naturally ragged, never stamped shapes
		if i > roundi(massif_count * 0.80) and posmod(hash([seed, c.x, c.y, 73]), 100) < 28:
			continue
		woods[c] = true
	for i in range(roundi(outer.size() * 0.86)):
		var c: Vector2i = outer[i].cell
		if posmod(hash([seed, c.x, c.y, 31]), 100) >= 11:
			woods[c] = true
	var depth := MapGen.forest_depths(woods)
	var tiers: Dictionary = {}
	for c: Vector2i in _sorted_cells(woods):
		var d: int = depth[c]
		# Coherent small glades inside deep woodland cores (paired patch check, not single-cell noise holes)
		if d >= 3 and MapGen.patch_value(seed + 307, c, 3.0) > 0.82:
			continue
		if d >= 3:
			tiers[c] = 3 if rng.randf() < 0.72 else 2
		elif d == 2:
			tiers[c] = 2 if rng.randf() < 0.65 else (3 if rng.randf() < 0.5 else 1)
		else:
			tiers[c] = 1 if rng.randf() < 0.72 else 2
	# Cohesive 4-7 tree groves framing open valleys, river bends and plateau flanks + a few lone landmark trees.
	var open: Dictionary = {}
	for e: Dictionary in eligible:
		if not woods.has(e.cell):
			open[e.cell] = true
	var candidates: Array = open.keys()
	candidates.sort()
	# Prefer grove seeds near river bends or plateaus, then shuffled open meadow.
	var anchored: Array[Vector2i] = []
	var plain: Array[Vector2i] = []
	for c: Vector2i in candidates:
		if MapGen._near(c, raised, 2) or MapGen._near(c, waters, 3):
			anchored.append(c)
		else:
			plain.append(c)
	for arr in [anchored, plain]:
		for i in range(arr.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: Vector2i = arr[i]; arr[i] = arr[j]; arr[j] = tmp
	var ordered: Array[Vector2i] = []
	ordered.append_array(anchored)
	ordered.append_array(plain)
	var grove_target := roundi(eligible.size() * 0.11)
	var lone_target := clampi(roundi(eligible.size() * 0.008), 3, 10)
	var grove_cells := 0
	var lone := 0
	for start: Vector2i in ordered:
		if grove_cells >= grove_target and lone >= lone_target:
			break
		if _touches(start, tiers, 2):
			continue
		var want := rng.randi_range(4, 7) if grove_cells < grove_target else 1
		if want == 1 and lone >= lone_target:
			continue
		var grove: Array[Vector2i] = [start]
		for _grow in range(want * 4):
			if grove.size() >= want:
				break
			var next: Vector2i = grove[rng.randi_range(0, grove.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if open.has(next) and next not in grove and not _touches(next, tiers, 2):
				grove.append(next)
		if want > 1 and grove.size() < 3:
			continue
		for i in grove.size():
			tiers[grove[i]] = 3 if i == 0 else (2 if i <= grove.size() / 2 else 1)
		if want == 1:
			lone += 1
		else:
			grove_cells += grove.size()
	return tiers


## v3 hill dressing: richer rocky talus + bush skirts blending plateau cliffs into surrounding ground and saddles.
static func _hill_dressing_v3(plateaus: Array[Dictionary], w: int, h: int, hazards: Dictionary, blocked: Dictionary,
		large: Dictionary, clearing: Dictionary, stairs: Dictionary, mountain_set: Dictionary, lookup: Dictionary,
		props: Array[Dictionary], reserved: Dictionary, rng: RandomNumberGenerator) -> void:
	for plateau: Dictionary in plateaus:
		var rect: Rect2i = plateau.rect
		var ring: Array[Vector2i] = []
		for y in range(rect.position.y - 1, rect.end.y + 1):
			for x in range(rect.position.x - 1, rect.end.x + 1):
				var c := Vector2i(x, y)
				if rect.has_point(c) or not MapGen._inside(c, w, h) or not lookup.has(c) or int(lookup[c].level) != 0:
					continue
				if hazards.has(c) or blocked.has(c) or large.has(c) or clearing.has(c) or MapGen._near(c, stairs, 1) \
						or MapGen._near(c, hazards, 1) or int(lookup[c].mask) != 0:
					continue
				ring.append(c)
		var want := mini(ring.size(), rng.randi_range(3, 6))
		for _i in range(want):
			var c: Vector2i = ring.pop_at(rng.randi_range(0, ring.size() - 1))
			var rocky := MapGen._near(c, mountain_set, 2) or rng.randf() < 0.65
			var ids: Array[String] = MapGen.ROCKS if rocky else HILL_BUSHES
			if MapGen._place(c, ids[rng.randi_range(0, ids.size() - 1)], true, 0, props, reserved, rng):
				props[-1].scale = snappedf(rng.randf_range(0.85, 1.08), 0.01)
				large[c] = true


## v4 rivers (2026-11-27 final polish): few large, irregular, aperiodic bends (piecewise-constant macro
## corridor + high turn penalty + wide vertical spacing between turns) instead of periodic sinusoidal wiggles.
## Retains exact induced-route, bridge-crossing, and straight-apron invariants.
static func _river_v4(path: Array[Vector2i], blocked: Array[Vector2i], old: Dictionary, w: int, h: int, rng: RandomNumberGenerator, drift_sign: int, road_masks: Dictionary = {}) -> Array[Vector2i]:
	var path_set := MapGen._cell_set(path)
	var masks := MapGen._route_masks(path) if road_masks.is_empty() else road_masks
	var blocked_set := MapGen._cell_set(blocked)
	var old_sep := 3 if not old.is_empty() else 1
	var clear: Dictionary = {}
	var clear_grid := PackedByteArray()
	clear_grid.resize(w * h)
	for y in range(h):
		for x in range(w):
			var c := Vector2i(x, y)
			if path_set.has(c) or blocked_set.has(c) or (not old.is_empty() and MapGen._near(c, old, old_sep)):
				continue
			var near_path := false
			for d in DIRS:
				if path_set.has(c + d):
					near_path = true
					break
			if not near_path:
				clear[c] = true
				clear_grid[y * w + x] = 1
	var candidates: Array[Dictionary] = []
	for c in path:
		if masks[c] == 10 and masks.get(c + Vector2i.LEFT, 0) == 10 and masks.get(c + Vector2i.RIGHT, 0) == 10:
			var north := c + Vector2i(0, 2)
			var south := c - Vector2i(0, 2)
			if not road_masks.is_empty() and not _crossing_tunnel_clear(c, path_set, blocked_set):
				continue
			if clear.has(north) and clear.has(south) and not blocked_set.has(c) and (old.is_empty() or not MapGen._near(c, old, 10)):
				var central := 0.50 if (c.x >= 9 and c.x <= w - 10) else 0.0
				candidates.append({"cell": c, "score": central + rng.randf()})
	MapGen._rank(candidates, w)
	var best: Array[Vector2i] = []
	var best_score := -1e9
	var valid_found := 0
	for entry: Dictionary in candidates.slice(0, 14):
		var c: Vector2i = entry.cell
		var tunnel: Array[Vector2i] = [c + Vector2i(0, 1), c, c - Vector2i(0, 1)]
		var north := _water_leg_v4(c + Vector2i(0, 2), h - 1, clear_grid, tunnel, w, h, rng, drift_sign)
		if north.is_empty():
			continue
		var occupied: Array[Vector2i] = north.duplicate()
		occupied.append_array(tunnel)
		var south := _water_leg_v4(c - Vector2i(0, 2), 0, clear_grid, occupied, w, h, rng, -drift_sign)
		if south.is_empty():
			continue
		north.reverse()
		north.append_array(tunnel)
		north.append_array(south)
		valid_found += 1
		var q := _score_river_v4(north, w)
		if q > best_score:
			best_score = q
			best = north
		if q >= 135.0 or valid_found >= 6:
			return best
	return best if not best.is_empty() else _river(path, blocked, old, w, h, rng, road_masks)


static func _score_river_v4(route: Array[Vector2i], w: int) -> float:
	if route.size() < 4:
		return -1e9
	var min_x := w
	var max_x := 0
	var segs: Array[int] = []
	var h_segs: Array[int] = []
	var cur_dir: Vector2i = route[1] - route[0]
	var cur_len := 1
	for i in range(1, route.size()):
		min_x = mini(min_x, route[i].x)
		max_x = maxi(max_x, route[i].x)
		if i == 1:
			continue
		var d: Vector2i = route[i] - route[i - 1]
		if d == cur_dir:
			cur_len += 1
		else:
			segs.append(cur_len)
			if cur_dir.x != 0:
				h_segs.append(cur_len)
			cur_dir = d
			cur_len = 1
	min_x = mini(min_x, route[0].x)
	max_x = maxi(max_x, route[0].x)
	segs.append(cur_len)
	if cur_dir.x != 0:
		h_segs.append(cur_len)
	var span := max_x - min_x
	var turns := segs.size() - 1
	var max_h := 0
	var tiny_h := 0
	var tiny_any := 0
	for sl in segs:
		if sl <= 3:
			tiny_any += 1
	for hl in h_segs:
		max_h = maxi(max_h, hl)
		if hl <= 4:
			tiny_h += 1
	# Prefer wide macro sweeps (span 10..26), few bold turns (4..8 corners), big horizontal legs, irregular lengths.
	var score := float(mini(span, 26)) * 6.5
	score += float(mini(max_h, 16)) * 4.0
	if turns >= 2 and turns <= 8:
		score += 45.0
	elif turns <= 10:
		score += 18.0 - float(turns - 8) * 8.0
	else:
		score -= float(turns - 8) * 14.0
	score -= float(tiny_h) * 18.0
	score -= float(tiny_any) * 20.0
	if segs.size() >= 3:
		var smin: int = segs.min()
		var smax: int = segs.max()
		score += float(mini(smax - smin, 18)) * 1.5
	return score


## Monotone-Y DP river leg with an aperiodic piecewise-constant macro corridor and strong turn cost.
## Emits 1..2 large irregular bends per leg (varying segment lengths, zero sinusoidal periodicity) while
## mathematically guaranteeing an induced simple path around any road obstacles.
static func _water_leg_v4(start: Vector2i, target_y: int, clear_grid: PackedByteArray, occupied: Array[Vector2i], w: int, h: int, rng: RandomNumberGenerator, drift_sign: int) -> Array[Vector2i]:
	if start.x < 0 or start.x >= w or start.y < 0 or start.y >= h:
		return []
	if clear_grid[start.y * w + start.x] == 0:
		return []
	var passable := clear_grid.duplicate()
	for oc: Vector2i in occupied:
		if oc == start:
			return []
		if oc.x >= 0 and oc.x < w and oc.y >= 0 and oc.y < h:
			passable[oc.y * w + oc.x] = 0
		for d in DIRS:
			var nb := oc + d
			if nb != start and nb.x >= 0 and nb.x < w and nb.y >= 0 and nb.y < h:
				passable[nb.y * w + nb.x] = 0
	if start.y == target_y:
		return [start]
	var dy := 1 if target_y > start.y else -1
	var steps := absi(target_y - start.y)
	# Build aperiodic piecewise-constant waypoint corridor (0, 1 or 2 major bends, never periodic).
	var bend_rows: Array[int] = []
	if steps >= 20:
		if rng.randf() < 0.55:
			var s1 := rng.randi_range(maxi(4, int(steps * 0.18)), mini(steps - 13, int(steps * 0.42)))
			var s2 := rng.randi_range(maxi(s1 + 9, int(steps * 0.56)), mini(steps - 4, int(steps * 0.84)))
			var d1 := s1
			var d2 := s2 - s1
			var d3 := steps - s2
			if absi(d1 - d2) <= 2 or absi(d2 - d3) <= 2:
				var nudged := clampi(s1 - 3, 4, s2 - 9)
				if nudged != s1:
					s1 = nudged
				else:
					s2 = clampi(s2 + 3, s1 + 9, steps - 4)
			bend_rows = [s1, s2]
		else:
			bend_rows = [rng.randi_range(maxi(5, int(steps * 0.28)), mini(steps - 5, int(steps * 0.72)))]
	elif steps >= 8:
		bend_rows = [rng.randi_range(maxi(3, int(steps * 0.26)), mini(steps - 4, int(steps * 0.74)))]
	var cur_col := start.x
	var cur_dir := drift_sign
	var prev_mag := 0
	var x_target := PackedFloat32Array()
	x_target.resize(steps + 1)
	var b_idx := 0
	for s in range(steps + 1):
		if b_idx < bend_rows.size() and s == bend_rows[b_idx]:
			var want_dir := cur_dir
			if b_idx > 0:
				want_dir = -cur_dir if rng.randf() < 0.65 else cur_dir
			var room_same := (w - 4 - cur_col) if want_dir > 0 else (cur_col - 3)
			if room_same < 6:
				want_dir = -want_dir
				room_same = (w - 4 - cur_col) if want_dir > 0 else (cur_col - 3)
			if room_same >= 5:
				var max_mag := mini(room_same, mini(19, maxi(9, w / 3)))
				var min_mag := mini(6, max_mag)
				var mag := rng.randi_range(min_mag, max_mag)
				if prev_mag > 0 and absi(mag - prev_mag) <= 2 and max_mag - min_mag >= 4:
					mag = clampi(prev_mag + (4 if prev_mag + 4 <= max_mag else -4), min_mag, max_mag)
				cur_col = clampi(cur_col + want_dir * mag, 3, w - 4)
				cur_dir = want_dir
				prev_mag = mag
			b_idx += 1
		x_target[s] = float(cur_col)
	var total_states := (steps + 1) * w
	# Precompute O(1) vertical passability run length & cumulative target error per (s, x).
	var v_clear := PackedInt32Array()
	v_clear.resize(total_states)
	var err_pref := PackedFloat32Array()
	err_pref.resize(total_states)
	for x in range(1, w - 1):
		var run := 0
		for s in range(steps, -1, -1):
			var py := start.y + s * dy
			if passable[py * w + x] != 0:
				run += 1
			else:
				run = 0
			v_clear[s * w + x] = run
		var acc := 0.0
		for s in range(steps + 1):
			acc += absf(float(x) - x_target[s])
			err_pref[s * w + x] = acc
	var dp := PackedFloat32Array()
	dp.resize(total_states)
	dp.fill(1e20)
	var par_s := PackedInt32Array()
	par_s.resize(total_states)
	par_s.fill(-1)
	var par_x := PackedInt32Array()
	par_x.resize(total_states)
	par_x.fill(-1)
	dp[start.x] = 0.0
	for s in range(steps):
		var y := start.y + s * dy
		var y_off := y * w
		var ny_off := (y + dy) * w
		var row_off := s * w
		var next_row_off := (s + 1) * w
		var rem := steps - s
		var v_main := mini(7, rem)
		var v_fb := mini(4, rem)
		var v_main_off := (s + v_main) * w
		var v_fb_off := (s + v_fb) * w
		for x in range(1, w - 1):
			var base_cost := dp[row_off + x]
			if base_cost >= 1e19:
				continue
			# 1. Straight vertical step
			if passable[ny_off + x] != 0:
				var vcost := base_cost + 1.0 + 0.65 * absf(float(x) - x_target[s + 1])
				var idx1 := next_row_off + x
				if vcost < dp[idx1]:
					dp[idx1] = vcost
					par_s[idx1] = s
					par_x[idx1] = x
			# 2. Broad irregular horizontal sweep (O(1) vertical clearance & error via prefix tables)
			if s >= 1:
				for dir in [-1, 1]:
					var max_l := mini(24, (w - 3 - x) if dir > 0 else (x - 2))
					for L in range(1, max_l + 1):
						var nx: int = x + dir * L
						if passable[y_off + nx] == 0:
							break
						if L < 3:
							continue
						var avail: int = v_clear[next_row_off + nx]
						if avail < v_fb:
							continue
						var turn_pen := 10.5 if L >= 5 else 16.5
						if avail >= v_main:
							var err_sum: float = err_pref[v_main_off + nx] - err_pref[row_off + nx]
							var bcost := base_cost + float(v_main) + turn_pen + 0.10 * float(L) + 0.65 * err_sum
							var idx_v := v_main_off + nx
							if bcost < dp[idx_v]:
								dp[idx_v] = bcost
								par_s[idx_v] = s
								par_x[idx_v] = x
						elif v_fb < v_main:
							var fb_err: float = err_pref[v_fb_off + nx] - err_pref[row_off + nx]
							var fbcost := base_cost + float(v_fb) + turn_pen + 11.0 + 0.10 * float(L) + 0.65 * fb_err
							var idx_fb := v_fb_off + nx
							if fbcost < dp[idx_fb]:
								dp[idx_fb] = fbcost
								par_s[idx_fb] = s
								par_x[idx_fb] = x
	var best_x := -1
	var best_cost := 1e19
	var end_off := steps * w
	for x in range(1, w - 1):
		if dp[end_off + x] < best_cost:
			best_cost = dp[end_off + x]
			best_x = x
	if best_x < 0:
		return []
	var hops: Array[Vector2i] = []
	var cs := steps
	var cx := best_x
	while cs > 0:
		var ps := par_s[cs * w + cx]
		var px := par_x[cs * w + cx]
		hops.append(Vector2i(px, ps))
		cs = ps
		cx = px
	hops.reverse()
	var leg: Array[Vector2i] = [start]
	var cur_x := start.x
	var cur_s := 0
	for h_idx in range(hops.size()):
		var next_x := best_x if h_idx == hops.size() - 1 else hops[h_idx + 1].x
		var next_s := steps if h_idx == hops.size() - 1 else hops[h_idx + 1].y
		var y0 := start.y + cur_s * dy
		if next_x != cur_x:
			var step_dir := signi(next_x - cur_x)
			for k in range(1, absi(next_x - cur_x) + 1):
				leg.append(Vector2i(cur_x + step_dir * k, y0))
		for k in range(1, next_s - cur_s + 1):
			leg.append(Vector2i(next_x, y0 + k * dy))
		cur_x = next_x
		cur_s = next_s
	return leg


## v4 composite elevations (2026-11-27 final polish): varied sizes, L / U promontories, and stepped
## two-level terraced highlands (level-2 summits strictly nested inside level-1 terraces with embedded
## 1->2 stone stairs so zero undersides ever float), anchored to mountains and map borders.
static func _elevations_v4(w: int, h: int, path_set: Dictionary, forbidden: Dictionary, blocked_set: Dictionary,
		plateaus: Array[Dictionary], raised: Dictionary, stairs: Dictionary, upper_stairs: Dictionary,
		mountains: Array[Vector2i], mountain_set: Dictionary, rng: RandomNumberGenerator) -> int:
	var plateau_target := rng.randi_range(5, 7)
	# Guaranteed rich shape mix per map: stepped (two-level), L-promontories, U-horseshoe, and compact bluffs.
	var plan: Array[String] = ["stepped", "L", "U", "stepped", "L", "compact", "compact"]
	plan = plan.slice(0, plateau_target)
	# Keep at least one stepped + one L + one U first while randomizing relative placement order.
	for i in range(plan.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := plan[i]; plan[i] = plan[j]; plan[j] = tmp
	for slot_idx in range(plateau_target):
		var want_shape: String = plan[slot_idx]
		var placed := false
		for attempt in range(340):
			var shape_kind := want_shape
			if attempt >= 210:
				shape_kind = "L" if attempt < 260 else "compact"
			var spec := _build_plateau_shape_v4(shape_kind, rng)
			var dims: Vector2i = spec.size
			var pos: Vector2i
			# Anchor some highlands near map edges or along ridgelines near earlier plateaus.
			if attempt < 90 and slot_idx < 2 and rng.randf() < 0.45:
				var border := rng.randi_range(0, 3)
				var bx := rng.randi_range(1, w - dims.x - 1)
				var by := rng.randi_range(1, h - dims.y - 1)
				match border:
					0: bx = rng.randi_range(1, mini(5, w - dims.x - 1))
					1: bx = rng.randi_range(maxi(1, w - dims.x - 5), w - dims.x - 1)
					2: by = rng.randi_range(1, mini(5, h - dims.y - 1))
					_: by = rng.randi_range(maxi(1, h - dims.y - 5), h - dims.y - 1)
				pos = Vector2i(bx, by)
			elif not plateaus.is_empty() and attempt < 150 and rng.randf() < 0.40:
				var anchor: Rect2i = plateaus[rng.randi_range(0, plateaus.size() - 1)].rect
				var ox := rng.randi_range(-8, 8)
				var oy := rng.randi_range(-8, 8)
				if absi(ox) < 3 and absi(oy) < 3:
					ox = 5 if ox >= 0 else -5
				pos = Vector2i(clampi(anchor.position.x + ox, 1, w - dims.x - 1), clampi(anchor.position.y + oy, 1, h - dims.y - 1))
			else:
				pos = Vector2i(rng.randi_range(1, w - dims.x - 1), rng.randi_range(1, h - dims.y - 1))
			var world_cells: Array[Vector2i] = []
			var cells_set: Dictionary = {}
			var ok := true
			for lc: Vector2i in spec.cells:
				var wc := pos + lc
				if not MapGen._inside(wc, w, h) or wc.x < 1 or wc.y < 1 or wc.x >= w - 1 or wc.y >= h - 1:
					ok = false; break
				if forbidden.has(wc) or blocked_set.has(wc) or MapGen._near(wc, raised, 1) or MapGen._near(wc, stairs, 1):
					ok = false; break
				for d in DIRS:
					if forbidden.has(wc + d):
						ok = false; break
				if not ok:
					break
				world_cells.append(wc)
				cells_set[wc] = true
			if not ok:
				continue
			var world_upper: Array[Vector2i] = []
			var upper_set: Dictionary = {}
			for lc: Vector2i in spec.upper_cells:
				var wc := pos + lc
				world_upper.append(wc)
				upper_set[wc] = true
			var has_ustair: bool = spec.has("upper_stairs")
			var world_ustair := (pos + (spec.upper_stairs as Vector2i)) if has_ustair else Vector2i(-999, -999)
			var options := _stairs_options_cells(world_cells, cells_set, upper_set, world_ustair, forbidden, blocked_set, raised, stairs, w, h)
			if options.is_empty():
				continue
			# Prefer a stair approach facing toward the road so the highland reads as a playable ramp.
			var chosen: Dictionary = options[0]
			var best_d := 1e9
			for opt: Dictionary in options:
				var oc: Vector2i = opt.cell
				var md := 1e9
				for pc: Vector2i in path_set:
					var d2 := float((oc - pc).length_squared())
					if d2 < md:
						md = d2
				var jitter := md + rng.randf() * 9.0
				if jitter < best_d:
					best_d = jitter
					chosen = opt
			var rect := _cells_bounds(world_cells)
			var entry := {
				"rect": rect,
				"cells": world_cells,
				"shape": shape_kind,
				"stairs": chosen.cell,
				"stairs_rot": chosen.rot,
			}
			for wc: Vector2i in world_cells:
				raised[wc] = 2 if upper_set.has(wc) else 1
			if not world_upper.is_empty() and has_ustair:
				entry["upper_cells"] = world_upper
				entry["upper_stairs"] = world_ustair
				entry["upper_stairs_rot"] = int(spec.upper_stairs_rot)
				upper_stairs[world_ustair] = int(spec.upper_stairs_rot)
			stairs[chosen.cell] = chosen.rot
			plateaus.append(entry)
			placed = true
			break
		if not placed and plateaus.size() < 4:
			# Guaranteed compact fallback if a tight seed ran out of space for a big shape
			for _fb in range(300):
				var sz := Vector2i(rng.randi_range(2, 3), rng.randi_range(2, 3))
				var rect := Rect2i(Vector2i(rng.randi_range(1, w - sz.x - 1), rng.randi_range(1, h - sz.y - 1)), sz)
				if not MapGen._plateau_ok(rect, forbidden, blocked_set, raised, stairs, {}):
					continue
				var opts := MapGen._stairs_options(rect, forbidden, blocked_set, raised, stairs, w, h)
				opts = opts.filter(func(o: Dictionary) -> bool: return not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))
				if opts.is_empty():
					continue
				var opt: Dictionary = opts[rng.randi_range(0, opts.size() - 1)]
				var fb_cells := MapGen._rect_cells(rect)
				plateaus.append({"rect": rect, "cells": fb_cells, "shape": "compact", "stairs": opt.cell, "stairs_rot": opt.rot})
				for wc in fb_cells:
					raised[wc] = 1
				stairs[opt.cell] = opt.rot
				break
	# Anchor mountain clusters directly against plateau back/flank edges so composite highlands root into rocky massifs.
	var mountain_target := rng.randi_range(4, 6)
	var clusters := 0
	var flank_starts: Array[Vector2i] = []
	var flank_seen: Dictionary = {}
	for p: Dictionary in plateaus:
		var p_cells: Array = p.get("cells", MapGen._rect_cells(p.rect))
		var p_set := MapGen._cell_set(p_cells)
		var st_c: Vector2i = p.stairs
		for wc: Vector2i in p_cells:
			for d in DIRS:
				var nb := wc + d
				if p_set.has(nb) or flank_seen.has(nb) or (nb - st_c).length_squared() <= 2:
					continue
				if _mountain_ok(nb, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
					flank_seen[nb] = true
					flank_starts.append(nb)
	for i in range(flank_starts.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := flank_starts[i]; flank_starts[i] = flank_starts[j]; flank_starts[j] = tmp
	var flank_goal := mini(mountain_target - 1, 4)
	for start: Vector2i in flank_starts:
		if clusters >= flank_goal:
			break
		if not _mountain_ok(start, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
			continue
		var cluster: Array[Vector2i] = [start]
		var target := rng.randi_range(2, 5)
		for _grow in range(28):
			if cluster.size() == target:
				break
			var next := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if next not in cluster and _mountain_ok(next, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
				cluster.append(next)
		if cluster.size() >= 2:
			mountains.append_array(cluster)
			mountain_set.merge(MapGen._cell_set(cluster))
			clusters += 1
	for _try in range(600):
		if clusters == mountain_target:
			break
		var start := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		if not _mountain_ok(start, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
			continue
		var cluster: Array[Vector2i] = [start]
		var target := rng.randi_range(2, 5)
		for _grow in range(24):
			if cluster.size() == target:
				break
			var next := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if next not in cluster and _mountain_ok(next, forbidden, blocked_set, raised, stairs, mountain_set, w, h):
				cluster.append(next)
		if cluster.size() >= 2:
			mountains.append_array(cluster)
			mountain_set.merge(MapGen._cell_set(cluster))
			clusters += 1
	return clusters


static func _build_plateau_shape_v4(kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var cells: Array[Vector2i] = []
	var upper: Array[Vector2i] = []
	var has_ustair := false
	var ustair := Vector2i.ZERO
	var utarget := Vector2i.ZERO
	match kind:
		"stepped":
			var bases: Array[Vector2i] = [Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(7, 5)]
			var base: Vector2i = bases[rng.randi_range(0, bases.size() - 1)]
			var bw := base.x
			var bh := base.y
			var cset: Dictionary = {}
			for y in range(bh):
				for x in range(bw):
					cset[Vector2i(x, y)] = true
			var iw := bw - 2
			var ih := bh - 2
			var uw := rng.randi_range(2, mini(3, iw))
			var uh := rng.randi_range(2, mini(3 if ih >= 4 else 2, ih))
			if uw == iw and uh == ih:
				if uw > 2:
					uw -= 1
				else:
					uh -= 1
			var ux := rng.randi_range(1, bw - 1 - uw)
			var uy := rng.randi_range(1, bh - 1 - uh)
			var uset: Dictionary = {}
			for y in range(uy, uy + uh):
				for x in range(ux, ux + uw):
					uset[Vector2i(x, y)] = true
			# Optional L-shaped summit on larger crowns
			if uw >= 3 and uh >= 2 and rng.randf() < 0.50:
				var corners: Array[Vector2i] = [Vector2i(ux, uy), Vector2i(ux + uw - 1, uy), Vector2i(ux, uy + uh - 1), Vector2i(ux + uw - 1, uy + uh - 1)]
				uset.erase(corners[rng.randi_range(0, 3)])
			# Pick an interior level-1 cell adjacent to the level-2 crown for the 1->2 stairs.
			var stair_cands: Array[Array] = []
			for y in range(1, bh - 1):
				for x in range(1, bw - 1):
					var sc := Vector2i(x, y)
					if uset.has(sc):
						continue
					for d in DIRS:
						if uset.has(sc + d):
							stair_cands.append([sc, sc + d])
			var picked: Array = stair_cands[rng.randi_range(0, stair_cands.size() - 1)]
			ustair = picked[0]
			utarget = picked[1]
			has_ustair = true
			# Sculpt 1..3 outer corners so the stepped base has an organic non-rectangular footprint.
			var outer_corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(bw - 1, 0), Vector2i(0, bh - 1), Vector2i(bw - 1, bh - 1)]
			var trim_n := rng.randi_range(1, 3)
			for i in range(outer_corners.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp := outer_corners[i]; outer_corners[i] = outer_corners[j]; outer_corners[j] = tmp
			for i in range(trim_n):
				cset.erase(outer_corners[i])
			for c: Vector2i in cset:
				cells.append(c)
			for c: Vector2i in uset:
				upper.append(c)
		"L":
			var a := rng.randi_range(5, 7)
			var b := rng.randi_range(4, 6)
			var t1 := rng.randi_range(2, mini(3, b - 2))
			var t2 := rng.randi_range(2, mini(3, a - 2))
			var cset: Dictionary = {}
			for y in range(b):
				for x in range(a):
					if y < t1 or x < t2:
						cset[Vector2i(x, y)] = true
			if rng.randf() < 0.35 and t1 >= 2 and t2 >= 2:
				cset.erase(Vector2i(0, 0))
			for c: Vector2i in cset:
				cells.append(c)
		"U":
			var uw := rng.randi_range(6, 7)
			var uh := rng.randi_range(4, 5)
			var left_h := uh
			var right_h := uh - 1 if (uh >= 5 and rng.randf() < 0.55) else uh
			for y in range(uh):
				for x in range(uw):
					if y < 2 or (x < 2 and y < left_h) or (x >= uw - 2 and y < right_h):
						cells.append(Vector2i(x, y))
		_:
			var opts: Array[Vector2i] = [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 2), Vector2i(4, 3), Vector2i(3, 2)]
			var sz: Vector2i = opts[rng.randi_range(0, opts.size() - 1)]
			var cset: Dictionary = {}
			for y in range(sz.y):
				for x in range(sz.x):
					cset[Vector2i(x, y)] = true
			if sz.x >= 3 and sz.y >= 3 and rng.randf() < 0.55:
				cset.erase(Vector2i(sz.x - 1, sz.y - 1))
			for c: Vector2i in cset:
				cells.append(c)
	# Randomly rotate (0..3 quarter turns) and optionally mirror X, then re-normalize origin to (0, 0).
	var rot := rng.randi_range(0, 3)
	var flip := rng.randf() < 0.5
	var xform := func(c: Vector2i) -> Vector2i:
		var p := Vector2i(-c.x if flip else c.x, c.y)
		for _k in range(rot):
			p = Vector2i(-p.y, p.x)
		return p
	var t_cells: Array[Vector2i] = []
	for c in cells:
		t_cells.append(xform.call(c))
	var bnd := _cells_bounds(t_cells)
	var shift := bnd.position
	for i in range(t_cells.size()):
		t_cells[i] -= shift
	var t_upper: Array[Vector2i] = []
	for c in upper:
		t_upper.append(xform.call(c) - shift)
	var out := {"cells": t_cells, "upper_cells": t_upper, "size": bnd.size}
	if has_ustair:
		var ts: Vector2i = xform.call(ustair) - shift
		var tt: Vector2i = xform.call(utarget) - shift
		var step_dir := tt - ts
		var urot := 0
		for k in range(4):
			if MapGen.rotate_mask(MapGen.N, k) == MapGen._step_bit(step_dir):
				urot = k
				break
		out["upper_stairs"] = ts
		out["upper_stairs_rot"] = urot
	return out


static func _cells_bounds(cells: Array[Vector2i]) -> Rect2i:
	var min_x := 999999
	var min_y := 999999
	var max_x := -999999
	var max_y := -999999
	for c: Vector2i in cells:
		min_x = mini(min_x, c.x)
		min_y = mini(min_y, c.y)
		max_x = maxi(max_x, c.x)
		max_y = maxi(max_y, c.y)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func _stairs_options_cells(cells: Array[Vector2i], cells_set: Dictionary, upper_set: Dictionary,
		ustair: Vector2i, forbidden: Dictionary, blocked: Dictionary, old: Dictionary, stairs: Dictionary,
		w: int, h: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen: Dictionary = {}
	for cell: Vector2i in cells:
		if upper_set.has(cell) or cell == ustair:
			continue
		for step in MapGen.DIRECTIONS:
			var low := cell - step
			if not MapGen._inside(low, w, h) or cells_set.has(low) or seen.has(low):
				continue
			if forbidden.has(low) or blocked.has(low) or stairs.has(low):
				continue
			if MapGen._near(low, old, 1) or MapGen._near(low, forbidden, 1) or MapGen._near(low, stairs, 1):
				continue
			for rot in range(4):
				if MapGen.rotate_mask(MapGen.N, rot) == MapGen._step_bit(step):
					result.append({"cell": low, "rot": rot})
					seen[low] = true
	return result


## v4 forest: preserves the acclaimed v3 woodland massifs and groves across valleys/meadows, while
## excluding plateau cells from random forest scatter so plateaus receive deliberate shape-based dressing.
static func _forest_v4(eligible: Array[Dictionary], outer: Array[Dictionary], w: int, h: int, seed: int,
		waters: Dictionary, raised: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var ground_eligible: Array[Dictionary] = []
	for e: Dictionary in eligible:
		if not raised.has(e.cell):
			ground_eligible.append(e)
	return _forest_v3(ground_eligible, outer, w, h, seed, waters, raised, rng)


## v4 shape-aware plateau dressing: keeps tactical ledges & stepped summits clean, tucks at most 1..2 trees
## into mountain-side back corners/elbows of large L/U/stepped formations (zero trees on small bluffs),
## and skirts cliff bases with rocky talus and bushes.
static func _plateau_dressing_v4(plateaus: Array[Dictionary], w: int, h: int, path_set: Dictionary,
		hazards: Dictionary, blocked: Dictionary, large: Dictionary, clearing: Dictionary, stairs: Dictionary,
		upper_stairs: Dictionary, mountain_set: Dictionary, lookup: Dictionary, props: Array[Dictionary],
		reserved: Dictionary, rng: RandomNumberGenerator) -> void:
	for plateau: Dictionary in plateaus:
		var p_cells: Array = plateau.get("cells", MapGen._rect_cells(plateau.rect))
		var p_set := MapGen._cell_set(p_cells)
		var shape := str(plateau.get("shape", "compact"))
		var upper_set := MapGen._cell_set(plateau.get("upper_cells", []))
		var st_c: Vector2i = plateau.stairs
		# 1. Sparse, shape-driven on-plateau trees (never generic scatter across a rectangle)
		var max_trees := 0
		if shape in ["L", "U"] and p_cells.size() >= 12:
			max_trees = mini(2, p_cells.size() / 9)
		elif shape == "stepped" and p_cells.size() >= 16:
			max_trees = 2 if p_cells.size() >= 22 else 1
		if max_trees > 0:
			var tree_cands: Array[Dictionary] = []
			for wc: Vector2i in p_cells:
				if upper_stairs.has(wc) or large.has(wc) or clearing.has(wc) or MapGen._near(wc, hazards, 1):
					continue
				if (wc - st_c).length_squared() <= 4:
					continue
				# Keep small stepped crowns clean; only allow a single sentinel on a >= 6-cell summit back corner.
				if upper_set.has(wc) and upper_set.size() < 6:
					continue
				var near_m := 12.0 if MapGen._near(wc, mountain_set, 2) else 0.0
				var min_path_d := 999.0
				for pc: Vector2i in path_set:
					var d := Vector2(wc - pc).length()
					if d < min_path_d:
						min_path_d = d
				# Count plateau neighbors (elbows / back corners sit along outer edges with 2..3 plateau neighbors)
				var p_deg := 0
				for d in DIRS:
					if p_set.has(wc + d):
						p_deg += 1
				var back_bias := 3.5 if p_deg <= 2 else 0.0
				var crown_pen := -4.0 if upper_set.has(wc) else 0.0
				tree_cands.append({"cell": wc, "score": near_m + minf(min_path_d, 14.0) * 0.7 + back_bias + crown_pen + rng.randf() * 1.5})
			MapGen._rank(tree_cands, w)
			var placed_trees: Array[Vector2i] = []
			for cand: Dictionary in tree_cands:
				if placed_trees.size() >= max_trees:
					break
				var tc: Vector2i = cand.cell
				# Don't crowd two trees onto the summit or right next to upper stairs
				if upper_set.has(tc) and placed_trees.any(func(o: Vector2i) -> bool: return upper_set.has(o)):
					continue
				var tier := 2 if (not upper_set.has(tc) and rng.randf() < 0.6) else 1
				var before := props.size()
				MapGen._forest(tc, tier, int(lookup[tc].level), props, reserved, rng)
				if props.size() > before:
					props[-1].scale = snappedf(rng.randf_range(0.86, 1.06), 0.01)
					large[tc] = true
					placed_trees.append(tc)
		# 2. Ground cliff-base talus (rocks near mountains, hill bushes along meadow skirts, U-court accents)
		var ring_seen: Dictionary = {}
		var ring: Array[Vector2i] = []
		for wc: Vector2i in p_cells:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var c := wc + Vector2i(dx, dy)
					if p_set.has(c) or ring_seen.has(c) or not MapGen._inside(c, w, h) or not lookup.has(c):
						continue
					ring_seen[c] = true
					if int(lookup[c].level) != 0 or int(lookup[c].mask) != 0:
						continue
					if hazards.has(c) or blocked.has(c) or large.has(c) or clearing.has(c) or MapGen._near(c, stairs, 1) or MapGen._near(c, hazards, 1):
						continue
					ring.append(c)
		var want := mini(ring.size(), rng.randi_range(3, 7))
		for _i in range(want):
			var c: Vector2i = ring.pop_at(rng.randi_range(0, ring.size() - 1))
			var rocky := MapGen._near(c, mountain_set, 2) or rng.randf() < 0.65
			var ids: Array[String] = MapGen.ROCKS if rocky else HILL_BUSHES
			if MapGen._place(c, ids[rng.randi_range(0, ids.size() - 1)], true, 0, props, reserved, rng):
				props[-1].scale = snappedf(rng.randf_range(0.85, 1.08), 0.01)
				large[c] = true


static func _castle_block(c: Vector2i, edge: String) -> Array[Vector2i]:
	var behind := Vector2i.RIGHT
	if edge == "west": behind = Vector2i.LEFT
	elif edge == "north": behind = Vector2i(0, 1)
	elif edge == "south": behind = Vector2i(0, -1)
	var side := Vector2i(-behind.y, behind.x)
	var cells: Array[Vector2i] = []
	for d in range(2):
		for s in range(-1, 2):
			cells.append(c + behind * d + side * s)
	return cells


static func _river(path: Array[Vector2i], blocked: Array[Vector2i], old: Dictionary, w: int, h: int, rng: RandomNumberGenerator, road_masks: Dictionary = {}) -> Array[Vector2i]:
	var path_set := MapGen._cell_set(path)
	var masks := MapGen._route_masks(path) if road_masks.is_empty() else road_masks
	var blocked_set := MapGen._cell_set(blocked)
	var clear: Dictionary = {}
	for y in range(h):
		for x in range(w):
			var c := Vector2i(x, y)
			if path_set.has(c) or blocked_set.has(c) or MapGen._near(c, old, 1):
				continue
			var near_path := false
			for d in DIRS:
				if path_set.has(c + d): near_path = true
			if not near_path:
				clear[c] = true
	var candidates: Array[Dictionary] = []
	for c in path:
		if masks[c] == 10 and masks.get(c + Vector2i.LEFT, 0) == 10 and masks.get(c + Vector2i.RIGHT, 0) == 10:
			var north := c + Vector2i(0, 2)
			var south := c - Vector2i(0, 2)
			if not road_masks.is_empty() and not _crossing_tunnel_clear(c, path_set, blocked_set):
				continue
			if clear.has(north) and clear.has(south) and not MapGen._near(c, old, 2) and not blocked_set.has(c):
				candidates.append({"cell": c, "score": rng.randf()})
	MapGen._rank(candidates, w)
	for entry: Dictionary in candidates.slice(0, 24):
		var c: Vector2i = entry.cell
		var tunnel: Array[Vector2i] = [c + Vector2i(0, 1), c, c - Vector2i(0, 1)]
		var north := _water_leg(c + Vector2i(0, 2), h - 1, clear, MapGen._cell_set(tunnel), w)
		if north.is_empty():
			continue
		var occupied := MapGen._cell_set(north)
		occupied.merge(MapGen._cell_set(tunnel))
		var south := _water_leg(c - Vector2i(0, 2), 0, clear, occupied, w)
		if south.is_empty():
			continue
		north.reverse()
		north.append_array(tunnel)
		north.append_array(south)
		return north
	return []


static func _crossing_tunnel_clear(cell: Vector2i, path: Dictionary, blocked: Dictionary) -> bool:
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
		var bank := cell + step
		if blocked.has(bank) or path.has(bank) or path.has(bank + Vector2i.LEFT) or path.has(bank + Vector2i.RIGHT):
			return false
	return true


static func _water_leg(start: Vector2i, target_y: int, clear: Dictionary, occupied: Dictionary, w: int) -> Array[Vector2i]:
	# Shortest four-neighbour legs cannot touch themselves. Precompute the
	# occupied halo once; no per-node scans or full-map searches per plateau.
	var forbidden := occupied.duplicate()
	for c: Vector2i in occupied:
		for d in DIRS:
			forbidden[c + d] = true
	var queue: Array[Vector2i] = [start]
	var parent := {start: start}
	var head := 0
	var directions: Array[Vector2i] = [Vector2i(0, 1 if target_y > start.y else -1), Vector2i.RIGHT, Vector2i.LEFT, Vector2i(0, -1 if target_y > start.y else 1)]
	while head < queue.size():
		var c := queue[head]
		head += 1
		if c.y == target_y:
			var result: Array[Vector2i] = [c]
			while c != start:
				c = parent[c]
				result.append(c)
			result.reverse()
			return result
		for d in directions:
			var next := c + d
			# Straight boundary cells make apron extension safe and seamless.
			if next.x < 1 or next.x >= w - 1 or not clear.has(next) or forbidden.has(next) or parent.has(next):
				continue
			parent[next] = c
			queue.append(next)
	return []


static func _mountain_ok(c: Vector2i, forbidden: Dictionary, blocked: Dictionary, raised: Dictionary, stairs: Dictionary, old: Dictionary, w: int, h: int) -> bool:
	return MapGen._inside(c, w, h) and not MapGen._near(c, forbidden, 2) and not blocked.has(c) and not raised.has(c) and not stairs.has(c) and not MapGen._near(c, old, 1)


static func _regions(path: Dictionary, forbidden: Dictionary, w: int, h: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var available: Dictionary = {}
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := Vector2i(x, y)
			if not forbidden.has(c) and not MapGen._near(c, path, 3):
				available[c] = true
	var candidates: Array[Dictionary] = []
	for c: Vector2i in available:
		candidates.append({"cell": c, "score": rng.randf()})
	MapGen._rank(candidates, w)
	var result: Array[Dictionary] = []
	var used: Dictionary = {}
	var target := rng.randi_range(4, 10)
	for entry: Dictionary in candidates:
		if result.size() == target:
			break
		var start: Vector2i = entry.cell
		if used.has(start): continue
		var cells: Array[Vector2i] = [start]
		var seen := {start: true}
		var head := 0
		var count := rng.randi_range(10, 24)
		while head < cells.size() and cells.size() < count:
			var c := cells[head]
			head += 1
			for d in DIRS:
				var next := c + d
				if available.has(next) and not used.has(next) and not seen.has(next):
					seen[next] = true
					cells.append(next)
					if cells.size() == count: break
		if cells.size() < 6: continue
		result.append({"id": "reg_%d" % result.size(), "kind": "side", "center": start, "cells": cells})
		for c in cells:
			used[c] = true
			for d in DIRS: used[c + d] = true
	return result


## Retain the original placement RNG and merchant anchors, then replace reserved chest/event identities with
## data-driven structures in an independent stream. The exclusion switch is for baseline audits only.
static func _replace_structures(pois: Array[Dictionary], buildable: Array[Vector2i], occupied: Dictionary,
		lookup: Dictionary, large: Dictionary, regions: Array[Dictionary], path: Dictionary,
		blocked: Dictionary, castle: Vector2i, seed_value: int, world_size: Vector2i, modifiers: Dictionary) -> void:
	var cfg: Dictionary = preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json")
	var world_cfg: Dictionary = preload("res://scripts/world/world_rules.gd").config()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "structures_v1"])
	var candidates: Array[Dictionary] = []
	for region in regions:
		for c: Vector2i in region.cells:
			candidates.append({"cell": c, "region": region.id})
	var old_anchors: Array[Vector2i] = []
	var legacy_kinds: Array = cfg.kinds.keys().filter(func(k): return not bool(cfg.kinds[k].get("roads_only", false)))
	var total := 0.0
	for kind in legacy_kinds: total += float(cfg.kinds[kind].weight)
	for poi in pois:
		if poi.kind == "merchant": continue
		var roll := rng.randf() * total
		var kind: String = legacy_kinds[0]
		for k: String in legacy_kinds:
			roll -= float(cfg.kinds[k].weight)
			if roll <= 0.0:
				kind = k
				break
		var spread: bool = bool(modifiers.get("structure_spread_v1", false))
		var dims: Array = [3, 3] if spread else cfg.kinds[kind].footprint
		var footprint := Vector2i(int(dims[0]), int(dims[1]))
		var old_cell: Vector2i = poi.cell
		old_anchors.append(old_cell)
		# Preserve original anchor if it fits, otherwise take the nearest valid clearing. Ties have fixed order.
		candidates.sort_custom(func(a, b):
			var da: int = (a.cell - old_cell).length_squared()
			var db: int = (b.cell - old_cell).length_squared()
			return da < db if da != db else (a.cell.y < b.cell.y if a.cell.y != b.cell.y else a.cell.x < b.cell.x))
		occupied.erase(old_cell)
		var placed := false
		for candidate in candidates:
			var cells: Array[Vector2i] = []
			var start: Vector2i = candidate.cell
			var level: int = int(lookup[start].level)
			var valid := true
			for y in footprint.y:
				for x in footprint.x:
					var c := start + Vector2i(x, y)
					cells.append(c)
					if not MapGen._inside(c, world_size.x, world_size.y) or not lookup.has(c) or occupied.has(c) or large.has(c) or blocked.has(c) or MapGen._near(c, path, 3):
						valid = false
						continue
					var tile: Dictionary = lookup[c]
					if int(tile.mask) != 0 or int(tile.water) != 0 or int(tile.level) != level or str(tile.id).begins_with("stairs"):
						valid = false
					if Vector2(c - castle).length() <= float(world_cfg.start_reveal_radius): valid = false
			if not valid: continue
			var front := Vector2i.ZERO
			var approach := Vector2i.ZERO
			var front_directions := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT] if footprint.x == footprint.y else [Vector2i.DOWN, Vector2i.UP]
			for direction in front_directions:
				var edge: Vector2i = start + Vector2i(footprint.x / 2, footprint.y / 2)
				if direction.x < 0: edge.x = start.x - 1
				elif direction.x > 0: edge.x = start.x + footprint.x
				elif direction.y < 0: edge.y = start.y - 1
				else: edge.y = start.y + footprint.y
				if MapGen._inside(edge, world_size.x, world_size.y) and lookup.has(edge) and not occupied.has(edge) and not large.has(edge) and not blocked.has(edge):
					var tile: Dictionary = lookup[edge]
					if int(tile.water) == 0 and int(tile.level) == level:
						front = direction
						approach = edge
						break
			if front == Vector2i.ZERO: continue
			poi.kind = kind
			poi.cell = start
			poi.region = candidate.region
			poi["footprint"] = dims.duplicate()
			if spread: poi["dressing_version"] = 2
			poi["cells"] = cells
			poi["front"] = front
			poi["approach"] = approach
			var chance: float = float(cfg.seraph.chance) if preload("res://scripts/structures.gd").feature_active("seraph", modifiers) else 0.0
			poi["seraph"] = rng.randf() < chance # Keep placement RNG identical when the feature is off.
			# Keep the chosen entry side free from structures placed later in this pass.
			occupied[approach] = true
			for c in cells:
				occupied[c] = true
				buildable.erase(c)
			placed = true
			break
		# Side clearings normally have ample space. If a future data footprint cannot fit, omit that POI,
		# never leave a chest/event placeholder or create a fictitious interaction.
		if not placed: poi["omit"] = true
	for i in range(pois.size() - 1, -1, -1):
		if pois[i].get("omit", false): pois.remove_at(i)
	# Reclaim obsolete placeholder anchors; keep tile-order iteration for merchant/camp callers.
	for c in old_anchors:
		if not occupied.has(c) and not buildable.has(c): buildable.append(c)
	buildable.sort_custom(func(a, b): return a.y < b.y if a.y != b.y else a.x < b.x)
