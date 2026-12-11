extends RefCounted
## Independent graph, tile, building and water checks for the roads validator and test suite.
const MapGen := preload("res://scripts/map_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i.RIGHT, Vector2i(0, -1), Vector2i.LEFT]
const BITS := [1, 2, 4, 8]
const Director := preload("res://scripts/world/wave_director.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const STRUCTURES := "res://data/structures_v1.json"


static func validate(world: Dictionary, check: Callable, map_index := 1, roads_revision := 0) -> void:
	var net: Dictionary = world.road_net
	var compound := MapGen._cell_set(net.compound)
	var buildable := MapGen._cell_set(world.buildable)
	check.call("roads_size_castle", (world.get("layout_v5", false) or world.size == Vector2i(64, 64)) and world.castle == world.size / 2
		and compound.has(world.castle))
	check.call("roads_four", net.roads.size() == 4)
	var road_at: Dictionary = {}
	var segments: Array[Dictionary] = []
	var approach_masks: Dictionary = {}
	var inside_ends: Dictionary = {}
	var tiles: Dictionary = {}
	for tile: Dictionary in world.tiles + world.apron_tiles:
		tiles[tile.cell] = tile
	var prop_cells: Dictionary = {}
	if roads_revision >= Rules.ROADS_APPROACH:
		for prop: Dictionary in world.props:
			prop_cells[prop.cell] = true
		check.call("roads_approach_compound", compound.size() == 121)
	for road: Dictionary in net.roads:
		check.call("roads_gate", road.principal[0] == road.gate and compound.has(road.gate)
			and not compound.has(road.principal[1]) and net.nodes[road.root].kind == "gate")
		_register(road.principal, int(road.id), road_at, segments, check)
		for branch: Array in road.branches:
			check.call("roads_branch", branch.size() - 1 in (range(floori(6.0 * preload("res://scripts/world/world_spread.gd").SCALE), ceili(18.0 * preload("res://scripts/world/world_spread.gd").SCALE) + 1) if world.get("layout_v5", false) else range(6, 19)) and branch[0] in road.principal
				and branch.slice(1).all(func(c: Vector2i) -> bool: return c not in road.principal))
			_register(branch, int(road.id), road_at, segments, check)
		if roads_revision >= Rules.ROADS_APPROACH:
			var axis: Vector2i = (road.gate - world.castle).sign()
			var expected: Array[Vector2i] = []
			var straight := 10 if axis.x != 0 else 5
			var back: bool = road.gate - world.castle == world.castle - net.roads[0].gate
			for depth in range(1 if back else 2, 6):
				var cell: Vector2i = world.castle + depth * axis
				expected.append(cell)
				var tile: Dictionary = tiles[cell]
				check.call("roads_approach_tile", compound.has(cell) and not buildable.has(cell)
					and not prop_cells.has(cell) and tile.level == 0 and tile.water == 0
					and tile.mask == straight and str(tile.id).begins_with("path_straight")
					and MapGen.rotate_mask(5, tile.rot) == straight)
				check.call("roads_approach_overlap", not road_at.has(cell) or cell == road.gate)
				road_at[cell] = road.id
				approach_masks[cell] = straight
			check.call("roads_approach_span", road.get("approach", []) == expected and expected[-1] == road.gate)
			inside_ends[expected[0]] = expected[0] - axis
		else:
			check.call("roads_legacy_no_approach", not road.has("approach"))
	check.call("roads_masks_complete", road_at.size() == net.masks.size() and road_at.keys().all(func(c): return net.masks.has(c)))
	for i in segments.size():
		for j in range(i + 1, segments.size()):
			var a: Dictionary = segments[i]
			var b: Dictionary = segments[j]
			if a.horizontal == b.horizontal and a.axis != b.axis and mini(a.hi, b.hi) >= maxi(a.lo, b.lo):
				check.call("roads_parallel_spacing", absi(a.axis - b.axis) >= 4)
	for cell: Vector2i in compound:
		check.call("roads_compound_dry", int(tiles[cell].water) == 0)
		if road_at.has(cell) and not approach_masks.has(cell):
			check.call("roads_compound_gates_only", net.roads[road_at[cell]].gate == cell)
	var edge_masks: Dictionary = {}
	for edge: Dictionary in net.edges:
		check.call("roads_edge_nodes", edge.cells[0] == net.nodes[edge.a].cell and edge.cells[-1] == net.nodes[edge.b].cell)
		var masks := MapGen._route_masks(edge.cells)
		for c: Vector2i in masks:
			edge_masks[c] = int(edge_masks.get(c, 0)) | int(masks[c])
	check.call("roads_edges_forest", net.edges.size() == net.nodes.size() - 4
		and edge_masks.keys().all(func(c): return not approach_masks.has(c) or c == net.roads[road_at[c]].gate)
		and edge_masks.merged(approach_masks, true) == net.masks)
	for cell: Vector2i in road_at:
		var mask: int = net.masks[cell]
		check.call("roads_tiles", tiles[cell].mask == mask)
		for dir in DIRS.size():
			var next := cell + DIRS[dir]
			var connected := bool(mask & BITS[dir])
			var neighbour := road_at.has(next)
			var into_castle: bool = inside_ends.get(cell) == next
			check.call("roads_induced", connected == (neighbour or into_castle)
				and (not neighbour or road_at[cell] == road_at[next]
					and bool(int(net.masks[next]) & BITS[(dir + 2) % 4])))
	var data := Director.config()
	var hostile: Dictionary = {}
	var profiles := {}
	var fortresses := 0
	var footprints := {}
	for camp: Dictionary in net.camps:
		var route: Array = net.routes[camp.route]
		var road: Dictionary = net.roads[camp.road]
		hostile[camp.road] = int(hostile.get(camp.road, 0)) + 1
		check.call("roads_route_endpoints", route[0] == camp.cell and route[-1] == road.gate)
		check.call("roads_route_tree", MapGen._cell_set(route).size() == route.size()
			and route.all(func(cell: Vector2i) -> bool:
				return road_at.get(cell, -1) == camp.road and (not approach_masks.has(cell) or cell == road.gate)))
		for i in range(1, route.size()):
			var bit := MapGen._step_bit(route[i] - route[i - 1])
			check.call("roads_route_steps", bool(int(net.masks[route[i - 1]]) & bit))
		var archetype: Dictionary = data.archetypes[camp.archetype]
		var key := [camp.road, camp.composition]
		check.call("roads_profile_diversity", camp.composition in archetype.profiles and not profiles.has(key))
		profiles[key] = true
		check.call("roads_archetype_placement", (camp.archetype != "outpost" or route.size() * 2 <= road.principal.size())
			and (camp.archetype != "town" or route.size() * 2 > road.principal.size()))
		check.call("roads_camp_state", camp.attacks_total in [2, 3, 4, 5] and camp.attacks_left == camp.attacks_total
			and camp.local_attack == 0 and camp.composition in data.profiles and camp.rank_on_road >= 0 and camp.status == "waiting" and not camp.discovered)
		if camp.archetype == "fortress":
			fortresses += 1
			check.call("roads_fortress_end", camp.cell == road.principal[-1])
		check.call("roads_camp_dry", tiles[camp.cell].water == 0 and not camp.cells.is_empty())
		for cell: Vector2i in camp.cells:
			check.call("roads_camp_footprint", not footprints.has(cell) and not buildable.has(cell)
				and not compound.has(cell) and not road_at.has(cell) and tiles[cell].water == 0 and tiles[cell].level == 0)
			footprints[cell] = true
	var counts := hostile.values()
	counts.sort()
	var expected := Director.map_value(data.director.camps_per_map, map_index)
	check.call("roads_hostile_distribution", net.camps.size() == expected and hostile.size() >= 3 and counts[0] >= 2 and fortresses <= 1)
	for road: Dictionary in net.roads:
		if hostile.has(road.id): continue
		check.call("roads_peaceful_structure", world.pois.any(func(p): return p.kind != "merchant" and road_at.get(p.approach, -1) == road.id))
	_check_content(world, road_at, tiles, compound, footprints, buildable, check, roads_revision)
	_check_rivers(world, tiles, road_at, check)
	if world.get("layout_v5", false): preload("res://tests/world/spread_invariants.gd").validate(world, check)
	for cell: Vector2i in buildable:
		check.call("roads_buildable", not compound.has(cell) and not road_at.has(cell) and int(tiles[cell].water) == 0
			and not str(tiles[cell].id).begins_with("stairs"))


static func _register(cells: Array, road: int, road_at: Dictionary, segments: Array[Dictionary], check: Callable) -> void:
	var start: Vector2i = cells[0]
	var heading: Vector2i = cells[1] - start
	for i in cells.size():
		var cell: Vector2i = cells[i]
		check.call("roads_cell_owner", not road_at.has(cell) or (i == 0 and int(road_at[cell]) == road))
		road_at[cell] = road
		var step: Vector2i = cells[i + 1] - cell if i < cells.size() - 1 else Vector2i.ZERO
		if step != heading:
			var horizontal := heading.y == 0
			var from := start.x if horizontal else start.y
			var to := cell.x if horizontal else cell.y
			segments.append({"horizontal": horizontal, "axis": start.y if horizontal else start.x, "lo": mini(from, to), "hi": maxi(from, to)})
			start = cell
			heading = step


static func _check_content(world: Dictionary, road_at: Dictionary, tiles: Dictionary, compound: Dictionary,
		footprints: Dictionary, buildable: Dictionary, check: Callable, roads_revision: int) -> void:
	var cfg: Dictionary = preload("res://scripts/data_override.gd").load_json(STRUCTURES)
	var kinds: Dictionary = cfg.kinds.duplicate()
	for kind in kinds.keys():
		if int(kinds[kind].get("roads_min_revision", 0)) > roads_revision:
			kinds.erase(kind)
	kinds["merchant"] = cfg.merchant
	var counts := {}
	for poi: Dictionary in world.pois:
		var kind: String = poi.kind
		check.call("roads_structure_rule", kinds.has(kind))
		var cells: Array = poi.cells
		var anchor: Vector2i = poi.approach
		check.call("roads_structure_access", road_at.has(anchor) and (world.get("layout_v5", false) or cells.any(
			func(c: Vector2i) -> bool: return c + poi.front == anchor)))
		if road_at.has(anchor) and kinds.has(kind) and not world.get("layout_v5", false):
			var road: Dictionary = world.road_net.roads[road_at[anchor]]
			var rule: Dictionary = kinds[kind].placement
			var distance: int = road.principal.find(anchor)
			var end_kind := "dead_end" if anchor == road.principal[-1] else "roadside"
			for branch: Array in road.branches:
				var index := branch.find(anchor)
				if index == 0:
					end_kind = "junction"
				elif index > 0:
					distance = road.principal.find(branch[0]) + index
					if anchor == branch[-1]: end_kind = "branch_end"
			check.call("roads_structure_anchor_rule", distance >= rule.dist_min and distance <= rule.dist_max
				and (end_kind == rule.anchor or (end_kind == "branch_end" and rule.anchor == "dead_end")))
		for cell: Vector2i in cells:
			check.call("roads_structure_footprint", not footprints.has(cell) and not buildable.has(cell)
				and not compound.has(cell) and not road_at.has(cell) and tiles[cell].water == 0 and tiles[cell].level == 0)
			footprints[cell] = true
		counts[kind] = int(counts.get(kind, 0)) + 1
	for kind: String in kinds:
		check.call("roads_structure_count", int(counts.get(kind, 0)) == int(kinds[kind].placement.per_map))


static func _check_rivers(world: Dictionary, tiles: Dictionary, road_at: Dictionary, check: Callable) -> void:
	var remaining := MapGen._cell_set(world.river)
	var bridges := MapGen._cell_set(world.bridges)
	check.call("roads_unique_water", remaining.size() == world.river.size() and bridges.size() == world.bridges.size())
	for cell: Vector2i in road_at:
		check.call("roads_bridge_presence", bridges.has(cell) == remaining.has(cell))
	for cell: Vector2i in bridges:
		var tile: Dictionary = tiles[cell]
		check.call("roads_bridge_crosses", remaining.has(cell) and road_at.has(cell)
			and [tile.mask, tile.water] in [[10, 5], [5, 10]]
			and str(tile.id).trim_suffix("_b") == "bridge_crossing")
		var straight := Vector2i.RIGHT if tile.mask == 10 else Vector2i.UP
		check.call("roads_bridge_straights", tiles[cell + straight].mask == tile.mask and tiles[cell - straight].mask == tile.mask)
	var components := 0
	while not remaining.is_empty():
		components += 1
		var start: Vector2i = remaining.keys()[0]
		var group: Array[Vector2i] = [start]
		var seen := {start: true}
		var head := 0
		var north := 0
		var south := 0
		var crossing := 0
		while head < group.size():
			var cell := group[head]
			head += 1
			north += int(cell.y == 0)
			south += int(cell.y == world.size.y - 1)
			crossing += int(bridges.has(cell))
			var degree := 0
			for i in DIRS.size():
				var next := cell + DIRS[i]
				if remaining.has(next):
					degree += 1
					check.call("roads_river_mask", bool(int(tiles[cell].water) & BITS[i]))
					if not seen.has(next):
						seen[next] = true
						group.append(next)
				if road_at.has(next):
					check.call("roads_river_bank", bridges.has(cell) or bridges.has(next))
			var boundary := cell.y in [0, world.size.y - 1]
			check.call("roads_river_induced", degree == (1 if boundary else 2))
			if boundary and int(world.apron) > 0:
				var into_apron := Vector2i.UP if cell.y == 0 else Vector2i.DOWN
				check.call("roads_river_apron", tiles[cell + into_apron].water == 5)
		for cell: Vector2i in group:
			remaining.erase(cell)
		check.call("roads_river_spans_map", north == 1 and south == 1 and crossing >= 1)
	check.call("roads_river_count", components in [1, 2])
