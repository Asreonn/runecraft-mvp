extends RefCounted
## Large, deterministic data worlds. No nodes, resources, clocks or global RNG.
const MapGen = preload("res://scripts/map_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const EDGES: Array[String] = ["east", "west", "north", "south"]
const HILL_BUSHES: Array[String] = ["deco_bush_block_a", "deco_bush_block_b", "deco_rock_outcrop"]


static func generate(seed: int, w: int = 64, h: int = 64, apron: int = 6, structures_enabled: bool = true, modifiers: Dictionary = {}) -> Dictionary:
	# Below this size the requested route, clearings and terrain may not fit.
	if w < 32 or h < 32 or apron < 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# Layout v2 (TODO BE G01/G02/G04/G06, user 2026-11-09): varied road straights, groves with clearings, rocks and
	# bushes around hills, clustered small decor. New runs set it in campaign.run.modifiers; saves without it (and the
	# decor baseline) keep the v1 layout, so a loaded game regenerates exactly the map it was saved on.
	var v2 := bool(modifiers.get("layout_v2", false))
	var edge := EDGES[rng.randi_range(0, 3)]
	var path: Array[Vector2i] = []
	var blocked: Array[Vector2i] = []
	var rivers: Array[Array] = []
	for _attempt in range(160):
		path = _path_v2(edge, w, h, rng) if v2 else _path(edge, w, h, rng)
		if path.is_empty():
			continue
		blocked = _castle_block(path[-1], edge)
		var first := _river(path, blocked, {}, w, h, rng)
		if not first.is_empty():
			rivers.append(first)
			break
	if rivers.is_empty():
		return {}
	if rng.randf() < 0.5:
		var second := _river(path, blocked, MapGen._cell_set(rivers[0]), w, h, rng)
		if not second.is_empty():
			rivers.append(second)
	var path_set := MapGen._cell_set(path)
	var blocked_set := MapGen._cell_set(blocked)
	var masks := MapGen._route_masks(path)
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
	var plateaus: Array[Dictionary] = []
	var raised: Dictionary = {}
	var stairs: Dictionary = {}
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
	var mountains: Array[Vector2i] = []
	var mountain_set: Dictionary = {}
	var mountain_target := rng.randi_range(3, 7)
	var clusters := 0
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
	var clearing: Dictionary = {}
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
			var tile := MapGen._tile_v2(cell, masks.get(cell, 0), waters.get(cell, 0), raised.has(cell), stairs, rng)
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
	if v2:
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
		if tile.mask != 0 or stairs.has(cell) or blocked_set.has(cell) or large.has(cell):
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
		if rng.randf() < 0.35:
			var ids: Array[String] = MapGen.SMALL if rng.randf() < 0.5 else MapGen.TINY
			MapGen._place(cell, ids[rng.randi_range(0, ids.size() - 1)], false, tile.level, output, reserved, rng)
	var pois: Array[Dictionary] = []
	var kinds: Array[String] = ["merchant", "chest", "event"]
	var poi_cfg: Dictionary = preload("res://scripts/world/world_rules.gd").config().get("poi", {})
	var poi_target: int = rng.randi_range(int(poi_cfg.get("count_min", 6)), int(poi_cfg.get("count_max", 14)))
	var poi_cells: Dictionary = {}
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
	var path_world: Array[Vector3] = []
	for cell in path:
		path_world.append(Vector3(cell.x * 2.0, 0.0, -cell.y * 2.0))
	var result := {"size": Vector2i(w, h), "apron": apron, "spawn": path[0], "castle": path[-1], "path": path,
		"path_world": path_world, "river": river, "bridge": bridges[0], "bridges": bridges, "castle_edge": edge,
		"path_len": path.size(), "plateaus": plateaus, "mountains": mountains, "tiles": tiles,
		"buildable": buildable, "blocked": blocked, "props": props, "apron_tiles": apron_tiles,
		"apron_props": apron_props, "regions": regions, "pois": pois}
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


static func _river(path: Array[Vector2i], blocked: Array[Vector2i], old: Dictionary, w: int, h: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var path_set := MapGen._cell_set(path)
	var masks := MapGen._route_masks(path)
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
	var total := 0.0
	for kind in cfg.kinds: total += float(cfg.kinds[kind].weight)
	for poi in pois:
		if poi.kind == "merchant": continue
		var roll := rng.randf() * total
		var kind: String = cfg.kinds.keys()[0]
		for k: String in cfg.kinds:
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
