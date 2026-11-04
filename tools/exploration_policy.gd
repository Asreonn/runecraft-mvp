extends RefCounted
## Bounded reference policy for measurements, not automatic exploration in the game.
static func order(game, max_tiles: float = 12.0) -> void:
	if game.world_rt == null: return
	var probe = game.world_rt.probe
	var goals: Array[Vector2] = []
	for camp in game.camps.camps:
		if not game.cell_visible(camp.cell): goals.append(Vector2(camp.cell))
	for poi in game.map.pois:
		if not game.cell_visible(poi.cell): goals.append(Vector2(poi.cell))
	if goals.is_empty(): return
	goals.sort_custom(func(a, b): return probe.pos.distance_squared_to(a) < probe.pos.distance_squared_to(b))
	var target: Vector2 = probe.pos.move_toward(goals[0], max_tiles)
	game.world_rt.send_probe(Vector2i(roundi(target.x), roundi(target.y)))
