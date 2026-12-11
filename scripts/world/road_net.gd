extends RefCounted
## A seeded forest of four grid trees, rooted at the castle gates.
const MapGen := preload("res://scripts/map_gen.gd")
const Director := preload("res://scripts/world/wave_director.gd")
const Dressing := preload("res://scripts/camp_dressing.gd")
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
# The castle2 plinth crosses the inner edge of tile 2 (3 world units) on three axes.
# Its shallow +X face is inside that edge. WorldBuilder points local -X toward road 0.
const CASTLE_EDGE_TILE := 2
const CASTLE_BACK_EDGE_TILE := 1


static func generate(size: Vector2i, cfg: Dictionary, rng: RandomNumberGenerator, spread := false) -> Dictionary:
	if spread:
		var source := generate(Vector2i(64, 64), cfg, rng)
		return preload("res://scripts/world/world_spread.gd").expand(source, size, int(cfg.compound_radius)) if not source.is_empty() else {}
	var radius := int(cfg.compound_radius)
	var centre := size / 2
	var compound := MapGen._rect_cells(Rect2i(centre - Vector2i.ONE * radius, Vector2i.ONE * (2 * radius + 1)))
	var roads: Array[Dictionary] = []
	var masks: Dictionary = {}
	var bounds := Rect2i(Vector2i.ONE * 2, size - Vector2i.ONE * 4)
	for id in cfg.gates.size():
		var offset: Array = cfg.gates[id]
		var dir := Vector2i(int(offset[0]), int(offset[1]))
		var side := Vector2i(-dir.y, dir.x)
		var gate := centre + dir * radius
		var last_depth := (size.x if dir.x != 0 else size.y) / 2 - 4
		var principal: Array[Vector2i] = [gate]
		var depth := radius
		var lateral := 0
		var turn := -1 if rng.randi_range(0, 1) == 0 else 1
		var first_turn := turn
		var min_junction := maxi(int(cfg.junction_min_offset), int(cfg.junction_min_depth) - radius)
		var approach := rng.randi_range(min_junction + 5, min_junction + 6)
		_leg(principal, dir, approach)
		depth += approach
		var junction_index := rng.randi_range(min_junction, min_junction + 1)
		var junction: Vector2i = principal[junction_index]
		# The existing road style uses varied straight legs and occasional short reversals.
		# In each sector the outward legs also separate parallel cross-legs by ≥3 empty cells.
		for jog in range(2):
			var max_lateral := depth - 6
			var first_side := turn if jog == 0 else signi(lateral)
			var shift := turn * rng.randi_range(4, 8)
			var next_side := clampi((lateral + shift) * first_side, 0, max_lateral)
			shift = next_side * first_side - lateral
			if absi(shift) < 4:
				shift = -first_side * 4
			_leg(principal, side * signi(shift), absi(shift))
			lateral += shift
			var advance := rng.randi_range(4, 6) if jog == 0 else last_depth - depth
			_leg(principal, dir, advance)
			depth += advance
			turn = -turn if rng.randf() < 0.38 else turn
		var branch: Array[Vector2i] = [junction]
		var junction_depth := radius + junction_index
		var branch_dir := side * -first_turn
		# Keep each tree away from the neighbouring gate fan. A second leg lets the branch
		# grow into its sector while retaining room between it and the principal road.
		var branch_width := junction_depth - 7
		_leg(branch, branch_dir, branch_width)
		_leg(branch, dir, rng.randi_range(6 - branch_width, mini(13, 18 - branch_width)))
		var road := {"id": id, "gate": gate, "principal": principal, "branches": [branch]}
		for cells: Array[Vector2i] in [principal, branch]:
			var segment_masks := MapGen._route_masks(cells)
			for cell: Vector2i in cells:
				if not bounds.has_point(cell):
					return {}
				masks[cell] = int(masks.get(cell, 0)) | int(segment_masks[cell])
		roads.append(road)
	if not _induced(masks):
		return {}
	return {"castle": centre, "compound": compound, "roads": roads, "masks": masks,
		"nodes": [], "edges": [], "routes": [], "camps": []}


## Extend the tile masks after the enemy graph and terrain have been laid out.
static func add_castle_approaches(net: Dictionary) -> Dictionary:
	var centre: Vector2i = net.castle
	var front: Vector2i = (net.roads[0].gate - centre).sign()
	var changed := {}
	for road: Dictionary in net.roads:
		var gate: Vector2i = road.gate
		var offset := gate - centre
		var dir := offset.sign()
		var approach: Array[Vector2i] = []
		var first_tile := CASTLE_BACK_EDGE_TILE if dir == -front else CASTLE_EDGE_TILE
		for depth in range(first_tile, absi(offset.x) + absi(offset.y) + 1):
			approach.append(centre + dir * depth)
		road["approach"] = approach
		var masks := MapGen._route_masks(approach)
		# Continue the innermost tile into the castle footprint so there is no visible cap.
		masks[approach[0]] |= MapGen._step_bit(-dir)
		masks[gate] |= net.masks[gate]
		changed.merge(masks)
	net.masks.merge(changed, true)
	return changed


static func _leg(cells: Array[Vector2i], dir: Vector2i, length: int) -> void:
	for _step in length:
		cells.append(cells[-1] + dir)


static func _induced(masks: Dictionary) -> bool:
	for cell: Vector2i in masks:
		for dir in DIRS:
			if masks.has(cell + dir) != bool(int(masks[cell]) & MapGen._step_bit(dir)):
				return false
	return true


static func place_camps(net: Dictionary, cfg: Dictionary, seed: int, rng: RandomNumberGenerator,
		map_index := 1, interim_layout := false, tutorial: Dictionary = {}) -> Array[Vector2i]:
	var data := Director.config()
	if not tutorial.is_empty():
		for row: Dictionary in tutorial.camps:
			var road: int = int(row.road)
			_add_director_camp(net, road, net.roads[road].principal.slice(0, int(row.length)), str(row.archetype), data)
			net.camps[-1].merge({"rank_on_road": 0, "retries": 0, "seen_kinds": [], "composition": row.profile})
	elif interim_layout:
		_place_interim_camps(net, cfg, rng)
		_assign_profiles(net, data, seed)
	else:
		seed_camps(net, data, seed, rng, map_index)

	var blocked := MapGen._cell_set(net.compound)
	var footprints: Array[Vector2i] = []
	for camp: Dictionary in net.camps:
		var route: Array[Vector2i] = net.routes[camp.route]
		var spec := Dressing.road_spec(seed, camp, cfg)
		var cells: Array[Vector2i] = []
		var fwd := route[1] - route[0]
		var side := Vector2i(-fwd.y, fwd.x)
		for row: Array in spec.rows:
			var cell: Vector2i = camp.cell + fwd * row[0].x + side * row[0].y
			if not blocked.has(cell) and not net.masks.has(cell):
				cells.append(cell)
				footprints.append(cell)
				blocked[cell] = true
		camp["cells"] = cells
	return footprints


static func _place_interim_camps(net: Dictionary, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var peaceful := rng.randi_range(0, 3)
	var three_camps := (peaceful + rng.randi_range(1, 3)) % 4
	var fortress := (peaceful + rng.randi_range(1, 3)) % 4
	for road: Dictionary in net.roads:
		if road.id == peaceful:
			continue
		var principal: Array[Vector2i] = road.principal
		var branch: Array[Vector2i] = road.branches[0]
		var junction := principal.find(branch[0])
		var near_route: Array[Vector2i] = principal.slice(0, junction + 3)
		_add_interim_camp(net, road.id, near_route, "outpost", cfg, rng)
		var branch_route: Array[Vector2i] = principal.slice(0, junction + 1)
		branch_route.append_array(branch.slice(1))
		if road.id == three_camps or (road.id != fortress and rng.randf() < 0.5):
			var archetype := "camp" if branch_route.size() * 2 <= principal.size() else "town"
			_add_interim_camp(net, road.id, branch_route, archetype, cfg, rng)
			if road.id != three_camps:
				continue
		_add_interim_camp(net, road.id, principal.duplicate(), "fortress" if road.id == fortress else "town", cfg, rng)


static func seed_camps(net: Dictionary, data: Dictionary, seed: int, rng: RandomNumberGenerator, map_index: int) -> void:
	var peaceful := rng.randi_range(0, 3)
	var hostile := [(peaceful + 1) % 4, (peaceful + 2) % 4, (peaceful + 3) % 4]
	var fortress: int = hostile[rng.randi_range(0, hostile.size() - 1)]
	var offset := rng.randi_range(0, hostile.size() - 1)
	var count := Director.map_value(data.director.camps_per_map, map_index)
	var extras := count - 2 * hostile.size()
	for i in hostile.size():
		var road: Dictionary = net.roads[hostile[(i + offset) % hostile.size()]]
		var principal: Array[Vector2i] = road.principal
		var branch: Array[Vector2i] = road.branches[0]
		var junction := principal.find(branch[0])
		_add_director_camp(net, road.id, principal.slice(0, junction + (4 if net.get("layout_v5", false) else 3)), "outpost", data)
		if i < extras:
			var branch_route: Array[Vector2i] = principal.slice(0, junction + 1)
			branch_route.append_array(branch.slice(1))
			_add_director_camp(net, road.id, branch_route, "camp", data)
		if i + hostile.size() < extras:
			_add_director_camp(net, road.id, principal.slice(0, principal.size() / 2 + 1), "camp", data)
		_add_director_camp(net, road.id, principal.duplicate(), "fortress" if road.id == fortress else "town", data)
	net["peaceful_road"] = peaceful
	_assign_profiles(net, data, seed)


static func _add_director_camp(net: Dictionary, road: int, route: Array[Vector2i], archetype: String, data: Dictionary) -> void:
	var id: int = net.camps.size()
	var rules: Dictionary = data.archetypes[archetype]
	route.reverse()
	net.routes.append(route)
	net.camps.append({"id": id, "cell": route[0], "road": road, "route": id, "archetype": archetype,
		"attacks_total": int(rules.attacks), "attacks_left": int(rules.attacks), "local_attack": 0,
		"threat_class": float(rules.threat), "discovered": false, "status": "waiting"})


static func _assign_profiles(net: Dictionary, data: Dictionary, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "camp_profiles"])
	for road: Dictionary in net.roads:
		var camps: Array = net.camps.filter(func(c): return c.road == road.id)
		camps.sort_custom(func(a, b):
			var da: int = net.routes[a.route].size()
			var db: int = net.routes[b.route].size()
			return da < db if da != db else a.id < b.id)
		for rank in camps.size():
			camps[rank]["rank_on_road"] = rank
			camps[rank]["retries"] = 0
			camps[rank]["seen_kinds"] = []
		# Assign narrower profile pools first, backtracking only if a later camp cannot use a free profile.
		camps.sort_custom(func(a, b):
			var na: int = data.archetypes[a.archetype].profiles.size()
			var nb: int = data.archetypes[b.archetype].profiles.size()
			return na < nb if na != nb else a.id < b.id)
		var choices: Array = []
		for camp: Dictionary in camps:
			var pool: Array = data.archetypes[camp.archetype].profiles.duplicate()
			var roll := rng.randi_range(0, pool.size() - 1)
			choices.append(pool.slice(roll) + pool.slice(0, roll))
		if not _distinct_profiles(camps, choices, 0, []):
			for i in camps.size(): camps[i].composition = choices[i][0]


static func _distinct_profiles(camps: Array, choices: Array, i: int, used: Array) -> bool:
	if i == camps.size(): return true
	for profile: String in choices[i]:
		if profile in used: continue
		camps[i]["composition"] = profile
		used.append(profile)
		if _distinct_profiles(camps, choices, i + 1, used): return true
		used.pop_back()
	return false


static func _add_interim_camp(net: Dictionary, road: int, route: Array[Vector2i], archetype: String,
		cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var id: int = net.camps.size()
	var rules: Dictionary = cfg.archetypes[archetype]
	route.reverse()
	net.routes.append(route)
	net.camps.append({"id": id, "cell": route[0], "road": road, "route": id, "archetype": archetype,
		"attacks_total": int(rules.attacks), "attacks_left": int(rules.attacks), "local_attack": 0,
		"threat_class": float(rules.threat), "composition": rng.randi_range(0, cfg.profiles.size() - 1),
		"discovered": false, "status": "waiting"})


static func finish_graph(net: Dictionary, pois: Array[Dictionary]) -> void:
	var masks: Dictionary = net.masks
	var roles: Dictionary = {}
	for camp: Dictionary in net.camps:
		roles[camp.cell] = "camp"
	for poi: Dictionary in pois:
		if not roles.has(poi.approach):
			roles[poi.approach] = "structure_access"
	for road: Dictionary in net.roads:
		roles[road.gate] = "gate"
	var ids: Dictionary = {}
	var links: Dictionary = {}
	for cell: Vector2i in masks:
		var neighbours: Array[Vector2i] = []
		for dir in DIRS:
			if int(masks[cell]) & MapGen._step_bit(dir):
				neighbours.append(cell + dir)
		links[cell] = neighbours
		var kind: String = roles.get(cell, "")
		if neighbours.size() >= 3:
			kind = "junction"
		elif kind.is_empty():
			if neighbours.size() == 1:
				kind = "end"
			elif masks[cell] not in [5, 10]:
				kind = "bend"
		if not kind.is_empty():
			ids[cell] = net.nodes.size()
			net.nodes.append({"id": ids[cell], "cell": cell, "kind": kind})
	for road: Dictionary in net.roads:
		road["root"] = ids[road.gate]
	for start: Vector2i in ids:
		for next: Vector2i in links[start]:
			var cells: Array[Vector2i] = [start, next]
			while not ids.has(next):
				var neighbours: Array[Vector2i] = links[next]
				next = neighbours[1] if neighbours[0] == cells[-2] else neighbours[0]
				cells.append(next)
			if int(ids[start]) < int(ids[next]):
				net.edges.append({"a": ids[start], "b": ids[next], "cells": cells})


static func content_config(revision: int) -> Dictionary:
	var cfg: Dictionary = preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json")
	for kind in cfg.kinds.keys():
		if int(cfg.kinds[kind].get("roads_min_revision", 0)) > revision:
			cfg.kinds.erase(kind)
	return cfg


static func place_content(net: Dictionary, cfg: Dictionary, unavailable: Dictionary,
		size: Vector2i, seed: int, structures_enabled: bool) -> Array[Dictionary]:
	var entries: Dictionary = cfg.kinds.duplicate() if structures_enabled else {}
	entries["merchant"] = cfg.merchant
	var candidates: Array[Dictionary] = []
	for road: Dictionary in net.roads:
		_add_anchors(candidates, net.masks, road.principal, 0, false, road.id)
		for branch: Array in road.branches:
			_add_anchors(candidates, net.masks, branch.slice(1), road.principal.find(branch[0]) + 1, true, road.id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "road_content"])
	for row: Dictionary in candidates:
		row["score"] = rng.randf()
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) < float(b.score))
	var pois: Array[Dictionary] = []
	var interior := Rect2i(Vector2i.ZERO, size)
	var preferred := ""
	if structures_enabled and net.has("peaceful_road"):
		for kind: String in cfg.kinds:
			var rule: Dictionary = entries[kind].placement
			if int(rule.per_map) <= 0: continue
			for row: Dictionary in candidates:
				if row.road != net.peaceful_road or not _matches_anchor(row, rule): continue
				var dims: Array = entries[kind].footprint
				var poi := _footprint(row.cell, Vector2i(int(dims[0]), int(dims[1])), interior, unavailable)
				if not poi.is_empty():
					_add_content(pois, poi, kind, dims, seed, unavailable)
					preferred = kind
					break
			if not preferred.is_empty(): break
	for kind: String in entries:
		var data: Dictionary = entries[kind]
		var rule: Dictionary = data.placement
		var dims := Vector2i(int(data.footprint[0]), int(data.footprint[1]))
		var remaining := int(rule.per_map) - int(kind == preferred)
		for row: Dictionary in candidates:
			if remaining <= 0:
				break
			if not _matches_anchor(row, rule) or net.camps.any(func(camp: Dictionary) -> bool: return camp.cell == row.cell):
				continue
			var poi := _footprint(row.cell, dims, interior, unavailable)
			if poi.is_empty():
				continue
			_add_content(pois, poi, kind, data.footprint, seed, unavailable)
			remaining -= 1
	return pois


static func content_complete(net: Dictionary, cfg: Dictionary, pois: Array[Dictionary], enabled: bool) -> bool:
	var counts := {}
	for poi: Dictionary in pois: counts[poi.kind] = int(counts.get(poi.kind, 0)) + 1
	if int(counts.get("merchant", 0)) < int(cfg.merchant.placement.per_map): return false
	if not enabled: return true
	for kind: String in cfg.kinds:
		if int(counts.get(kind, 0)) < int(cfg.kinds[kind].placement.per_map): return false
	var quiet: Dictionary = net.roads[net.peaceful_road]
	return pois.any(func(p): return p.kind != "merchant" and (p.approach in quiet.principal
		or quiet.branches.any(func(branch): return p.approach in branch)))


static func _add_content(pois: Array[Dictionary], poi: Dictionary, kind: String, footprint: Array, seed: int, unavailable: Dictionary) -> void:
	poi.merge({"id": "poi_%d_%d" % [seed, pois.size()], "kind": kind,
		"footprint": footprint.duplicate(), "seraph": false})
	pois.append(poi)
	for cell: Vector2i in poi.cells:
		unavailable[cell] = true


static func _add_anchors(out: Array[Dictionary], masks: Dictionary, cells: Array, offset: int, branch: bool, road: int) -> void:
	for i in cells.size():
		var cell: Vector2i = cells[i]
		var mask := int(masks[cell])
		var degree := 0
		for dir in DIRS:
			degree += int(bool(mask & MapGen._step_bit(dir)))
		var kind := "roadside"
		if degree >= 3:
			kind = "junction"
		elif degree == 1 and offset + i > 0:
			kind = "branch_end" if branch else "dead_end"
		out.append({"cell": cell, "distance": offset + i, "kind": kind, "road": road})


static func _matches_anchor(row: Dictionary, rule: Dictionary) -> bool:
	return int(rule.get("road", row.road)) == int(row.road) and row.distance >= int(rule.dist_min) and row.distance <= int(rule.dist_max) and (
		row.kind == rule.anchor or (rule.anchor == "dead_end" and row.kind == "branch_end"))


static func _footprint(approach: Vector2i, dims: Vector2i, interior: Rect2i, unavailable: Dictionary) -> Dictionary:
	for front in DIRS:
		# Rectangular models have their door on a short-axis side.
		if dims.x != dims.y and front.x != 0:
			continue
		var start := approach - dims / 2 - front
		if front.x > 0: start.x = approach.x - dims.x
		elif front.x < 0: start.x = approach.x + 1
		elif front.y > 0: start.y = approach.y - dims.y
		else: start.y = approach.y + 1
		var rect := Rect2i(start, dims)
		if not interior.encloses(rect):
			continue
		var cells := MapGen._rect_cells(rect)
		if cells.any(func(cell: Vector2i) -> bool: return unavailable.has(cell)):
			continue
		return {"cell": start, "cells": cells, "front": front, "approach": approach}
	return {}
