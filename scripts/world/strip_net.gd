extends RefCounted
## Run v3 adapter (İP 3): turns a strip map's `v3` block (scripts/world/strip_gen.gd) into the `road_net` shape that the
## roads director, world builder, camp dressing and front markers already understand, so the proven camp / lane / spawn
## machinery runs unchanged on the small maps. Pure data; called inside world_gen.generate (worker thread safe).

const MapGen := preload("res://scripts/map_gen.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const Director := preload("res://scripts/world/wave_director.gd")
const Dressing := preload("res://scripts/camp_dressing.gd")
const WorldRules := preload("res://scripts/world/world_rules.gd")


static func build(map: Dictionary, map_index: int, seed: int) -> Dictionary:
	var v3: Dictionary = map.get("v3", {})
	var castle: Vector2i = map.castle
	var info := RunV3.map_info(map_index)
	var camps: Array = v3.get("camps", [])
	var req_arch: Array = v3.get("camp_archetypes", []) if v3.get("camp_archetypes") is Array else []
	var archetypes: Array = req_arch if not req_arch.is_empty() else (["fortress"] if str(v3.get("kind", "")) == "boss" and camps.size() == 1 else info.get("camps", ["camp"]))
	var data: Dictionary = Director.config()
	var net := {"castle": castle, "compound": [], "roads": [], "masks": {}, "nodes": [], "edges": [], "routes": [], "camps": [],
		"peaceful_road": -1, "strip_v3": true}
	var compound_r: int = int(StripGen.config().get("geometry", {}).get("castle_compound_radius", 2))
	for dx in range(-compound_r, compound_r + 1):
		for dy in range(-compound_r, compound_r + 1):
			net.compound.append(castle + Vector2i(dx, dy))
	var boss_two_entries := str(v3.get("kind", "")) == "boss" and camps.size() > 1 and (bool(v3.get("two_entries", false)) or str(camps[1].get("id", "")) == "K2")
	var linked_entries := boss_two_entries and str(camps[1].get("id", "")) == "K2"
	if boss_two_entries:
		net["boss_two_entries"] = true
	for i in camps.size():
		var c: Dictionary = camps[i]
		var full_route: Array[Vector2i] = []
		for cell in c.get("route", []): full_route.append(Vector2i(cell))
		if full_route.is_empty(): continue
		# castle5 (2026-12-08): enemies walk into the gatehouse arch (castle + incoming_dir) and leak there
		# instead of clipping through the central keep; net.masks retains the full route including the castle tile.
		var route: Array[Vector2i] = full_route.slice(0, full_route.size() - 1) if (full_route.size() >= 2 and full_route[-1] == castle) else full_route.duplicate()
		# road i: castle gate -> camp ("principal" starts at the gate, the first cell in front of the keep)
		var principal: Array[Vector2i] = route.duplicate()
		principal.reverse()
		var road := {"id": i, "gate": principal[0], "principal": principal, "branches": []}
		net.roads.append(road)
		var full_rev: Array[Vector2i] = full_route.duplicate()
		full_rev.reverse()
		var segment: Dictionary = MapGen._route_masks(full_rev)
		for cell: Vector2i in full_rev:
			net.masks[cell] = int(net.masks.get(cell, 0)) | int(segment.get(cell, 0))
		var archetype: String = "fortress" if linked_entries else str(archetypes[mini(i, archetypes.size() - 1)])
		var rules: Dictionary = data.archetypes.get(archetype, data.archetypes.camp)
		var attacks := RunV3.attacks_of(map_index, 0, 1) if linked_entries else (RunV3.waves_in_map(map_index) if boss_two_entries else RunV3.attacks_of(map_index, i, camps.size()))
		net.routes.append(route)
		var profiles: Array = rules.get("profiles", ["distributed"])
		var row := {"id": i, "cell": route[0], "road": i, "route": i, "archetype": archetype,
			"attacks_total": attacks, "attacks_left": attacks, "local_attack": 0, "threat_class": float(rules.threat),
			"discovered": true, "status": "waiting", "rank_on_road": 0, "retries": 0, "seen_kinds": [],
			"composition": str(profiles[posmod(hash([seed, map_index, i, "profile"]), profiles.size())])}
		if linked_entries and i > 0:
			row["linked_camp"] = 0
		net.camps.append(row)
	_footprints(net, map, seed)
	return net


## Camp dressing footprints (tents, gate), like road_net.place_camps: off the road, then removed from building.
static func _footprints(net: Dictionary, map: Dictionary, seed: int) -> void:
	var cfg: Dictionary = WorldRules.road_config(WorldRules.config(), WorldRules.ROADS_APPROACH)
	var blocked := {}
	for c in map.get("blocked", []): blocked[c] = true
	for c in net.compound: blocked[c] = true
	for el in map.get("v3", {}).get("elements", []):
		for c in el.get("cells", []): blocked[c] = true
	for camp: Dictionary in net.camps:
		var route: Array = net.routes[camp.route]
		var cells: Array[Vector2i] = []
		if route.size() >= 2:
			var spec := Dressing.road_spec(seed, camp, cfg)
			var fwd: Vector2i = route[1] - route[0]
			var side := Vector2i(-fwd.y, fwd.x)
			for row: Array in spec.rows:
				var cell: Vector2i = camp.cell + fwd * row[0].x + side * row[0].y
				if not blocked.has(cell) and not net.masks.has(cell):
					cells.append(cell)
					blocked[cell] = true
		camp["cells"] = cells
		var buildable = map.get("buildable")
		if buildable is Array:
			for c in cells: buildable.erase(c)
