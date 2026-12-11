extends RefCounted
## Opt-in tutorial configuration. Normal world generation and director planning keep their own rules.
const PATH := "res://data/tutorial_v1.json"
const Rules := preload("res://scripts/world/world_rules.gd")

static func config() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))

static func modifiers() -> Dictionary:
	return {"tutorial": 1, "roads_v1": true, "roads_rev": Rules.ROADS_APPROACH,
		"layout_v2": true, "layout_v3": true, "layout_v4": true}

static func camp_rules(data: Dictionary, tutorial: Dictionary) -> void:
	data.director.waves_per_map = [tutorial.schedule.size()]
	data.director.parallel_cap = [[1, 1], [5, 2]]
	data.director.camps_per_map = [tutorial.camps.size()]

static func targets(map: Dictionary, cfg: Dictionary) -> Dictionary:
	if not map.has("road_net"):
		return {}
	var out := {"castle": map.castle, "camp:0": map.road_net.camps[0].cell}
	var start := Rules.start_reveal_radius(Rules.config(), true, modifiers())
	var scout_radius := float(Rules.config().probe.sight_radius)
	var size := Vector2(map.size)
	for poi: Dictionary in map.pois:
		out[poi.kind] = poi.cell
		out[poi.kind + "_id"] = poi.id
	if not out.has("runestone") or not out.has("merchant"):
		return {}
	var castle := Vector2(map.castle)
	var a := Vector2(out.runestone)
	var b := Vector2(out.merchant)
	if a.distance_to(castle) <= start or b.distance_to(castle) <= start:
		return {}
	var scout := Vector2i((a + b) * 0.5 + Vector2(0.5, 0.5))
	if Vector2(scout).distance_to(castle) > start + scout_radius or (
			maxf(Vector2(scout).distance_to(a), Vector2(scout).distance_to(b)) > scout_radius):
		return {}
	out["scout"] = scout
	for i in 2:
		var road: int = int(cfg.camps[i].road)
		var route: Array = map.road_net.roads[road].principal
		var desired: Vector2i = route[2]
		var best := INF
		for cell: Vector2i in map.buildable:
			if Vector2(cell).distance_to(castle) > start - 1.0:
				continue
			var score := Vector2(cell).distance_squared_to(Vector2(desired))
			if score >= best or score > 9.0:
				continue
			best = score
			out["build_" + str(i)] = cell
		if best == INF:
			return {}
		out["road:" + str(road)] = desired.clamp(Vector2i.ZERO, Vector2i(size) - Vector2i.ONE)
	return out
