extends SceneTree
## Independent world checks. Use --roads for the original layout or --roads --roads-rev 3 for new runs.
const RoadInvariants := preload("res://tests/world/road_invariants.gd")
const WorldGen = preload("res://scripts/world/world_gen.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const MapGen = preload("res://scripts/map_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i.RIGHT, Vector2i(0, -1), Vector2i.LEFT]
const BITS: Array[int] = [1, 2, 4, 8]
const TILE_MASKS := {"grass": 0, "path_straight": 5, "path_straight_specks": 5, "path_corner": 3,
	"path_end": 4, "bridge_crossing": 5, "river_straight": 10, "river_corner": 3,
	"plateau_grass_l1": 0, "stairs_stone": 0}
var failures: Dictionary = {}
var samples: Array[Dictionary] = []
var assets: Dictionary = {}
var current_seed := 0
var max_run := 8                       # v2 layout: straights up to 11 cells (world_gen._path_v2)


func _init() -> void:
	call_deferred("_run")


func _check(rule: String, ok: bool) -> void:
	if not failures.has(rule): failures[rule] = 0
	if not ok:
		failures[rule] += 1
		if samples.size() < 40:
			samples.append({"seed": current_seed, "rule": rule})


func _run() -> void:
	var n := 300
	var w := 64
	var h := 64
	var modifiers := {}
	var spread: bool = false
	var layout := 1
	var roads := false
	var roads_revision := 0
	var map_index := 1
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		if args[i] == "--roads":
			roads = true
			i += 1
			continue
		if args[i] not in ["--seeds", "--w", "--h", "--layout", "--spread", "--map", "--roads-rev"] or i + 1 >= args.size() or not args[i + 1].is_valid_int():
			printerr("Expected --seeds N --w W --h H [--layout 1|2|3|4|5] [--spread 0|1] [--roads [--roads-rev 1|2|3]] [--map 1|2|3]")
			quit(2)
			return
		match args[i]:
			"--seeds": n = int(args[i + 1])
			"--map": map_index = int(args[i + 1])
			"--w": w = int(args[i + 1])
			"--h": h = int(args[i + 1])
			"--spread": spread = int(args[i + 1]) == 1
			"--roads-rev": roads_revision = int(args[i + 1])
			"--layout":
				var lv := int(args[i + 1])
				layout = lv
				modifiers = {"layout_v2": true, "layout_v3": true, "layout_v4": true} if lv == 4 else ({"layout_v2": true, "layout_v3": true} if lv == 3 else ({"layout_v2": true} if lv == 2 else {}))
				max_run = 11 if lv >= 2 else 8
		i += 2
	if layout == 5:
		roads = true
		roads_revision = Rules.ROADS_APPROACH
	if roads:
		modifiers = {"roads_v1": true, "layout_v4": true, "structure_spread_v1": true}
		if roads_revision != 0: modifiers["roads_rev"] = roads_revision
		if layout == 5: modifiers["layout_v5"] = true
	elif spread:
		modifiers["structure_spread_v1"] = true
	if map_index not in [1, 2, 3] or roads_revision < 0 or roads_revision > Rules.ROADS_APPROACH or (not roads and roads_revision != 0) or n < 1 or w < 32 or h < 32 or (roads and Vector2i(w, h) != Vector2i(64, 64)):
		printerr("Positive seed count and map dimensions >=32 required")
		quit(2)
		return
	var apron := int(Rules.config().apron) if roads else 6
	var rejected: Array[int] = []
	var times: Array[float] = []
	var lengths: Array[int] = []
	var passed := 0
	var edge_counts: Dictionary = {}
	var river_counts: Dictionary = {}
	var peaceful_roads := [0, 0, 0, 0]
	var double_river_seeds: Array[int] = []
	var generated_sizes := {}
	for seed in range(1, n + 1):
		current_seed = posmod(seed + (map_index - 1) * 104729, 2147483647) if roads else seed
		var before := _failure_total()
		var begin := Time.get_ticks_usec()
		var world := WorldGen.generate(current_seed, w, h, apron, true, modifiers, map_index)
		var ms := (Time.get_ticks_usec() - begin) / 1000.0
		times.append(ms)
		_check("generation", not world.is_empty())
		if not roads: _check("timing_under_400_ms", ms < 400.0)
		if not world.is_empty():
			if roads:
				generated_sizes[str(world.size)] = int(generated_sizes.get(str(world.size), 0)) + 1
				RoadInvariants.validate(world, _check, map_index, roads_revision)
			else:
				_validate(world, seed, w, h)
			var regenerated := WorldGen.generate(current_seed, w, h, apron, true, modifiers, map_index)
			_check("determinism", var_to_bytes(world) == var_to_bytes(regenerated) if roads else var_to_str(world) == var_to_str(regenerated))
			if roads:
				for road: Dictionary in world.road_net.roads:
					lengths.append(road.principal.size())
					if not world.road_net.camps.any(func(camp: Dictionary) -> bool: return camp.road == road.id):
						peaceful_roads[road.id] += 1
			else:
				lengths.append(world.path.size())
			edge_counts[world.castle_edge] = int(edge_counts.get(world.castle_edge, 0)) + 1
			var count := _components(_cells(world.river)).size()
			river_counts[str(count)] = int(river_counts.get(str(count), 0)) + 1
			if count == 2 and roads: double_river_seeds.append(seed)
		if _failure_total() == before:
			passed += 1
		else:
			rejected.append(seed)
		if seed % 25 == 0: print("WORLD_PROGRESS %d/%d passed=%d" % [seed, n, passed])
	# The original implementation is exercised directly with its original size.
	var old_before := _failure_total()
	for seed in range(1, 21):
		current_seed = seed
		var old := MapGen.generate(seed, 22, 14)
		_check("old_generator_20_seeds", not old.is_empty())
		if old.is_empty(): continue
		_check("old_generator_20_seeds", old.size == Vector2i(22, 14) and old.tiles.size() == 308 and old.path[0] == old.spawn and old.path[-1] == old.castle)
		_check("old_generator_20_seeds", old.path[0].x == 0 and old.castle.x == 19 and old.buildable.size() >= 40)
		_check("old_generator_20_seeds", _valid_route(old.path) and var_to_str(old) == var_to_str(MapGen.generate(seed, 22, 14)))
	var report := {"map_index": map_index, "modifiers": modifiers, "requested_seeds": n, "passed_seeds": passed, "size": {"w": w, "h": h}, "apron": apron, "valid_rate": float(passed) / n, "rejected_seeds": rejected,
		"failure_counts": failures, "failure_samples": samples, "avg_ms": _average(times), "max_ms": times.max(),
		"path_length": {"min": lengths.min() if not lengths.is_empty() else 0, "max": lengths.max() if not lengths.is_empty() else 0, "avg": _average(lengths)},
		"castle_edges": edge_counts, "river_counts": river_counts, "old_generator_seeds": 20,
		"old_generator_ok": old_before == _failure_total(), "timing_samples": n}
	if roads:
		report["generated_sizes"] = generated_sizes
		report["peaceful_roads"] = peaceful_roads
		report["double_river_seeds"] = double_river_seeds
	var revision_suffix := "-rev%d" % roads_revision if roads_revision != 0 else ""
	if layout == 5: revision_suffix += "-layout5"
	var roads_file := "res://tests/artifacts/world-validation-roads%s%s.json" % [revision_suffix, "" if map_index == 1 else "-map%d" % map_index]
	var file := FileAccess.open(roads_file if roads else "res://tests/artifacts/world-validation-layout%d.json" % layout, FileAccess.WRITE)
	if file == null:
		printerr("Cannot write validation report")
		quit(2)
		return
	file.store_string(JSON.stringify(report, "\t") + "\n")
	file.close()
	print("WORLD_VALIDATION %d/%d seeds ok | avg %.2f ms max %.2f ms | path %s..%s | old 20/20 %s" % [passed, n, report.avg_ms, report.max_ms, report.path_length.min, report.path_length.max, "ok" if report.old_generator_ok else "FAILED"])
	if not samples.is_empty(): printerr(JSON.stringify(samples))
	var valid: bool = _failure_total() == 0 if (not roads or layout == 5) else float(passed) / n >= 0.99 and report.old_generator_ok
	quit(0 if valid else 1)


func _validate(m: Dictionary, seed: int, w: int, h: int) -> void:
	var required := ["size", "apron", "spawn", "castle", "path", "path_world", "river", "bridge", "bridges", "castle_edge", "path_len", "plateaus", "mountains", "tiles", "buildable", "blocked", "props", "apron_tiles", "apron_props", "regions", "pois"]
	for key: String in required:
		_check("schema", m.has(key))
		if not m.has(key): return
	_check("schema", m.size is Vector2i and m.apron is int and m.size == Vector2i(w, h) and m.apron == 6)
	var path: Array = m.path
	_check("path_endpoints", path.size() >= 2 and path[0] == m.spawn and path[-1] == m.castle)
	if path.size() < 2: return
	var path_set := _cells(path)
	_check("path_no_repeats", path_set.size() == path.size())
	_check("path_connected", _connected_steps(path))
	_check("path_no_touching_loops", _valid_route(path))
	var run_length := 1
	var last_step: Vector2i = path[1] - path[0]
	for j in range(2, path.size()):
		var step: Vector2i = path[j] - path[j - 1]
		if step == last_step:
			run_length += 1
		else:
			_check("path_straight_runs", run_length >= 3 and run_length <= max_run)
			last_step = step
			run_length = 1
	_check("path_straight_runs", run_length >= 3 and run_length <= max_run)
	_check("path_length", path.size() >= ceili(2.6 * w) and path.size() <= floori(4.2 * w) and m.path_len == path.size())
	_check("spawn_distance", Vector2(m.spawn - m.castle).length() >= 0.6 * w)
	_check("path_world", m.path_world.size() == path.size())
	for j in range(path.size()):
		var c: Vector2i = path[j]
		_check("path_interior", c.x >= 2 and c.y >= 2 and c.x <= w - 3 and c.y <= h - 3)
		if j < m.path_world.size(): _check("path_world", m.path_world[j] == Vector3(c.x * 2.0, 0, -c.y * 2.0))
	var castle: Vector2i = m.castle
	var edge: String = m.castle_edge
	var behind := Vector2i.ZERO
	match edge:
		"east": behind = Vector2i.RIGHT
		"west": behind = Vector2i.LEFT
		"north": behind = Vector2i(0, 1)
		"south": behind = Vector2i(0, -1)
	_check("castle_edge", edge in ["east", "west", "north", "south"])
	_check("castle_edge", (edge == "east" and castle.x == w - 3) or (edge == "west" and castle.x == 2) or (edge == "north" and castle.y == h - 3) or (edge == "south" and castle.y == 2))
	var perpendicular := castle.y if edge in ["east", "west"] else castle.x
	var span := h if edge in ["east", "west"] else w
	_check("castle_middle_half", perpendicular >= ceili(span * 0.25) and perpendicular <= floori(span * 0.75))
	_check("castle_approach", castle - path[-2] == behind)
	var blocked := _cells(m.blocked)
	var side := Vector2i(-behind.y, behind.x)
	_check("castle_block", blocked.size() == 6)
	for d in range(2):
		for s in range(-1, 2):
			var c := castle + behind * d + side * s
			_check("castle_block", blocked.has(c) and _inside(c, w, h) and (c == castle or not path_set.has(c)))
	var tiles: Dictionary = {}
	for t: Dictionary in m.tiles:
		_check("tile_shape", _tile_shape(t))
		_check("tile_coverage", not tiles.has(t.cell) and _inside(t.cell, w, h))
		tiles[t.cell] = t
		_check("tile_assets", _asset("tiles", str(t.id).trim_suffix("_b")))
		_validate_tile(t)
	_check("tile_coverage", tiles.size() == w * h)
	for y in range(h):
		for x in range(w): _check("tile_coverage", tiles.has(Vector2i(x, y)))
	var apron_tiles: Dictionary = {}
	for t: Dictionary in m.apron_tiles:
		_check("tile_shape", _tile_shape(t))
		_check("apron_coverage", not _inside(t.cell, w, h) and _inside(t.cell + Vector2i(6, 6), w + 12, h + 12) and not apron_tiles.has(t.cell))
		apron_tiles[t.cell] = t
		_check("apron_no_path", t.mask == 0)
		_check("tile_assets", _asset("tiles", str(t.id).trim_suffix("_b")))
		_validate_tile(t)
	_check("apron_coverage", apron_tiles.size() == (w + 12) * (h + 12) - w * h)
	var river := _cells(m.river)
	var bridges := _cells(m.bridges)
	_check("river_unique", river.size() == m.river.size())
	_check("bridges", not bridges.is_empty() and m.bridge == m.bridges[0] and bridges.size() == m.bridges.size())
	var all_tiles := tiles.duplicate()
	all_tiles.merge(apron_tiles)
	for c: Vector2i in all_tiles:
		var t: Dictionary = all_tiles[c]
		var expected := 0
		for k in range(4):
			if path_set.has(c + DIRS[k]): expected |= BITS[k]
		_check("path_masks", t.mask == (expected if path_set.has(c) else 0))
		if _inside(c, w, h): _check("water_membership", (t.water != 0) == river.has(c))
		if t.water != 0:
			var water_mask := 0
			for k in range(4):
				var next := c + DIRS[k]
				if all_tiles.has(next) and all_tiles[next].water != 0: water_mask |= BITS[k]
			if c.y == h + 5: water_mask |= 1
			if c.y == -6: water_mask |= 4
			_check("water_masks", t.water == water_mask and t.water in [3, 5, 6, 9, 10, 12])
		if path_set.has(c) and river.has(c): _check("river_path_intersection", bridges.has(c))
	for c: Vector2i in river:
		_check("river_inside_blocked", _inside(c, w, h) and not blocked.has(c))
		for d in DIRS:
			if path_set.has(c + d): _check("river_path_clearance", bridges.has(c) or bridges.has(c + d))
	for c: Vector2i in bridges:
		_check("bridge_crossing", path_set.has(c) and river.has(c) and tiles[c].mask == 10 and tiles[c].water == 5 and tiles[c].rot == 1 and tiles[c].id.trim_suffix("_b") == "bridge_crossing")
		for d in [Vector2i.LEFT, Vector2i.RIGHT]: _check("bridge_straight_neighbours", tiles.has(c + d) and tiles[c + d].mask == 10)
	var components := _components(river)
	_check("river_count", components.size() in [1, 2])
	for group: Array in components:
		var crossings := 0
		var north := 0
		var south := 0
		for c: Vector2i in group:
			if bridges.has(c): crossings += 1
			if c.y == h - 1: north += 1
			if c.y == 0: south += 1
			var degree := 0
			for d in DIRS:
				if river.has(c + d): degree += 1
			_check("river_induced_route", degree == (1 if c.y in [0, h - 1] else 2))
		_check("river_bridge_per_river", crossings >= 1)
		_check("river_whole_map", north == 1 and south == 1)
	var stairs: Dictionary = {}
	var raised: Dictionary = {}
	_check("plateau_count", m.plateaus.size() >= 4 and m.plateaus.size() <= 9)
	for p: Dictionary in m.plateaus:
		var rect: Rect2i = p.rect
		if p.has("cells"):
			var p_cells: Array = p.cells
			var p_set := _cells(p_cells)
			var upper_set := _cells(p.get("upper_cells", []))
			var has_ustair: bool = p.has("upper_stairs")
			var ustair: Vector2i = p.get("upper_stairs", Vector2i(-999, -999))
			_check("plateau_size", p_cells.size() >= 6 and p_cells.size() <= 36 and rect.size.x >= 2 and rect.size.x <= 8 and rect.size.y >= 2 and rect.size.y <= 8)
			_check("plateau_connected", _components(p_set).size() == 1 and p_set.size() == p_cells.size())
			for c: Vector2i in p_cells:
				_check("plateau_clearance", _inside(c, w, h) and rect.has_point(c) and not blocked.has(c) and not path_set.has(c) and not river.has(c) and not MapGen._near(c, raised, 1) and not MapGen._near(c, stairs, 1))
				for d in DIRS: _check("plateau_clearance", not path_set.has(c + d) and not river.has(c + d))
				if has_ustair and c == ustair:
					_check("plateau_tiles", tiles[c].level == 1 and tiles[c].id.trim_suffix("_b") == "stairs_stone" and tiles[c].rot == int(p.upper_stairs_rot))
					for d in DIRS: _check("plateau_upper_support", p_set.has(c + d))
				elif upper_set.has(c):
					_check("plateau_tiles", tiles[c].level == 2 and tiles[c].id.trim_suffix("_b") == "plateau_grass_l1")
					for d in DIRS: _check("plateau_upper_support", p_set.has(c + d))
				else:
					_check("plateau_tiles", tiles[c].level == 1 and tiles[c].id.trim_suffix("_b") == "plateau_grass_l1")
			if has_ustair:
				var ustep := _rotate(1, int(p.upper_stairs_rot))
				var uup := DIRS[BITS.find(ustep)]
				_check("stairs", p_set.has(ustair) and upper_set.has(ustair + uup))
				stairs[ustair] = true
			var step := _rotate(1, p.stairs_rot)
			var up := DIRS[BITS.find(step)]
			_check("stairs", _inside(p.stairs, w, h) and not p_set.has(p.stairs) and p_set.has(p.stairs + up) and not upper_set.has(p.stairs + up) and (not has_ustair or p.stairs + up != ustair) and not stairs.has(p.stairs) and tiles[p.stairs].id.trim_suffix("_b") == "stairs_stone" and tiles[p.stairs].rot == p.stairs_rot and tiles[p.stairs].level == 0)
			raised.merge(p_set)
			stairs[p.stairs] = true
		else:
			_check("plateau_size", rect.size.x >= 2 and rect.size.x <= 5 and rect.size.y >= 2 and rect.size.y <= 4)
			for c in MapGen._rect_cells(rect):
				_check("plateau_clearance", _inside(c, w, h) and not blocked.has(c) and not path_set.has(c) and not river.has(c) and not MapGen._near(c, raised, 1) and not MapGen._near(c, stairs, 1))
				for d in DIRS: _check("plateau_clearance", not path_set.has(c + d) and not river.has(c + d))
				_check("plateau_tiles", tiles[c].level == 1 and tiles[c].id.trim_suffix("_b") == "plateau_grass_l1")
			var step := _rotate(1, p.stairs_rot)
			var up := DIRS[BITS.find(step)]
			_check("stairs", _inside(p.stairs, w, h) and not rect.has_point(p.stairs) and rect.has_point(p.stairs + up) and not stairs.has(p.stairs) and tiles[p.stairs].id.trim_suffix("_b") == "stairs_stone" and tiles[p.stairs].rot == p.stairs_rot)
			raised.merge(_cells(MapGen._rect_cells(rect)))
			stairs[p.stairs] = true
	var mountains := _cells(m.mountains)
	var mountain_groups := _components(mountains)
	_check("mountain_clusters", mountain_groups.size() >= 3 and mountain_groups.size() <= 7)
	for group: Array in mountain_groups: _check("mountain_cluster_size", group.size() >= 2 and group.size() <= 5)
	for c: Vector2i in mountains:
		_check("mountain_clearance", not MapGen._near(c, path_set, 2) and not MapGen._near(c, river, 2) and not stairs.has(c) and not raised.has(c) and not blocked.has(c))
	var large: Dictionary = {}
	var prop_cells: Dictionary = {}
	for p: Dictionary in m.props + m.apron_props:
		_check("prop_shape", p.has_all(["cell", "id", "rot", "anchor", "foot", "level", "large"]) and p.cell is Vector2i and p.anchor is Vector2i and p.foot is Vector2i and p.large is bool)
		_check("prop_assets", _asset("props", p.id))
		_check("prop_cells", all_tiles.has(p.cell) and (not prop_cells.has(p.cell) or (not p.large and not prop_cells[p.cell])))
		prop_cells[p.cell] = p.large
		if p.large: large[p.cell] = true
		_check("prop_clearance", not path_set.has(p.cell) and not stairs.has(p.cell) and not blocked.has(p.cell) and (not river.has(p.cell) or p.id == "deco_reeds"))
	for p: Dictionary in m.props: _check("prop_inside", _inside(p.cell, w, h))
	for p: Dictionary in m.apron_props: _check("prop_apron", not _inside(p.cell, w, h))
	var buildable := _cells(m.buildable)
	_check("buildable_unique", buildable.size() == m.buildable.size())
	for c: Vector2i in buildable:
		_check("buildable", _inside(c, w, h) and not path_set.has(c) and not river.has(c) and not stairs.has(c) and not blocked.has(c) and not mountains.has(c) and not large.has(c))
	var region_ids: Dictionary = {}
	var region_cells: Dictionary = {}
	_check("region_count", m.regions.size() >= 4 and m.regions.size() <= 10)
	for j in range(m.regions.size()):
		var r: Dictionary = m.regions[j]
		_check("region_ids", r.id == "reg_%d" % j and r.kind == "side" and not region_ids.has(r.id))
		region_ids[r.id] = _cells(r.cells)
		_check("region_connected", not r.cells.is_empty() and _components(region_ids[r.id]).size() == 1 and r.center in r.cells and region_ids[r.id].size() == r.cells.size())
		for c: Vector2i in r.cells:
			_check("region_open", _inside(c, w, h) and not river.has(c) and not stairs.has(c) and not blocked.has(c) and not mountains.has(c) and not large.has(c) and not region_cells.has(c))
			_check("region_distance", not MapGen._near(c, path_set, 3))
			region_cells[c] = true
	_check("poi_count", m.pois.size() >= 6 and m.pois.size() <= 14)
	var ids: Dictionary = {}
	var cells: Dictionary = {}
	var kinds: Dictionary = {}
	var in_regions := 0
	for j in range(m.pois.size()):
		var p: Dictionary = m.pois[j]
		_check("poi_ids", str(p.id).begins_with("poi_%d_" % seed) and not ids.has(p.id))
		ids[p.id] = true
		_check("poi_kind", p.kind == "merchant" or preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json").kinds.has(p.kind))
		kinds[p.kind] = true
		var c: Vector2i = p.cell
		_check("poi_open_unique", _inside(c, w, h) and not cells.has(c) and not path_set.has(c) and not river.has(c) and not stairs.has(c) and not blocked.has(c) and not mountains.has(c) and not large.has(c) and not buildable.has(c))
		for footprint_cell in p.get("cells", [c]):
			_check("poi_footprint", not cells.has(footprint_cell) and not buildable.has(footprint_cell) and not large.has(footprint_cell) and not path_set.has(footprint_cell) and not river.has(footprint_cell) and not blocked.has(footprint_cell) and tiles[footprint_cell].level == tiles[c].level)
			cells[footprint_cell] = true
		_check("poi_region_reference", region_ids.has(p.region))
		if region_ids.has(p.region) and region_ids[p.region].has(c): in_regions += 1
	_check("poi_merchant_and_structure", kinds.has("merchant") and kinds.size() >= 2)
	_check("poi_mostly_in_regions", in_regions > m.pois.size() / 2)
	# Traverse the enemy route using actual tile connections, from spawn to castle.
	var walked := {m.spawn: true}
	var queue: Array[Vector2i] = [m.spawn]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for k in range(4):
			var next := c + DIRS[k]
			if path_set.has(next) and not walked.has(next) and tiles[c].mask & BITS[k] and tiles[next].mask & BITS[(k + 2) % 4]:
				walked[next] = true
				queue.append(next)
	_check("enemy_walking_route", walked.has(m.castle) and walked.size() == path.size())


func _validate_tile(t: Dictionary) -> void:
	var id: String = t.id.trim_suffix("_b")
	_check("tile_ids", TILE_MASKS.has(id))
	if not TILE_MASKS.has(id): return
	_check("tile_rotation", t.rot >= 0 and t.rot < 4)
	if id.begins_with("path_") or id == "bridge_crossing":
		_check("tile_geometry", _rotate(TILE_MASKS[id], t.rot) == t.mask)
	elif id.begins_with("river_"):
		_check("tile_geometry", _rotate(TILE_MASKS[id], t.rot) == t.water)
	else:
		_check("tile_geometry", t.mask == 0 and t.water == 0)


func _tile_shape(t: Dictionary) -> bool:
	return t.has_all(["cell", "id", "rot", "mask", "water", "level"]) and t.cell is Vector2i and t.id is String and t.rot is int and t.mask is int and t.water is int and t.level is int


func _asset(folder: String, id: String) -> bool:
	var file := "res://assets/%s/%s.glb" % [folder, id]
	if not assets.has(file): assets[file] = FileAccess.file_exists(file)
	return assets[file]


func _rotate(mask: int, turns: int) -> int:
	var result := mask
	for _turn in range(turns):
		result = ((result >> 1) | ((result & 1) << 3)) & 15
	return result


func _cells(cells: Array) -> Dictionary:
	var result: Dictionary = {}
	for c: Vector2i in cells: result[c] = true
	return result


func _inside(c: Vector2i, w: int, h: int) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func _connected_steps(route: Array) -> bool:
	for j in range(1, route.size()):
		var delta: Vector2i = route[j] - route[j - 1]
		if absi(delta.x) + absi(delta.y) != 1: return false
	return true


func _valid_route(route: Array) -> bool:
	if not _connected_steps(route): return false
	var seen: Dictionary = {}
	for j in range(route.size()):
		var c: Vector2i = route[j]
		if seen.has(c): return false
		for d in DIRS:
			if seen.has(c + d) and (j == 0 or c + d != route[j - 1]): return false
		seen[c] = true
	return true


func _components(cells: Dictionary) -> Array[Array]:
	var seen: Dictionary = {}
	var result: Array[Array] = []
	for start: Vector2i in cells:
		if seen.has(start): continue
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var head := 0
		while head < group.size():
			var c := group[head]
			head += 1
			for d in DIRS:
				var next := c + d
				if cells.has(next) and not seen.has(next):
					seen[next] = true
					group.append(next)
		result.append(group)
	return result


func _failure_total() -> int:
	var total := 0
	for value: int in failures.values(): total += value
	return total


func _average(values: Array) -> float:
	var total := 0.0
	for value: float in values: total += value
	return total / values.size() if not values.is_empty() else 0.0
