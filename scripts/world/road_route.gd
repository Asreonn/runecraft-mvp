extends RefCounted
## Runtime route coordinates. Enemy.s is still distance from its own spawn end.
## Road curves also store their cells from the gate outward, so shared cells have
## the same distance and segment key regardless of the camp's starting point.
const EPS := 0.00001


static func create(cells: Array, road: int) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.1
	for cell: Vector2i in cells:
		curve.add_point(Vector3(cell.x * 2.0, 0.0, -cell.y * 2.0))
	var from_gate := cells.duplicate()
	from_gate.reverse()
	curve.set_meta("road_cells", from_gate)
	curve.set_meta("road", road)
	return curve


static func point(curve: Curve3D, s: float) -> Vector3:
	return curve.sample_baked(clampf(s * 2.0, 0.0, curve.get_baked_length()))


static func actor_point(game, actor, s: float) -> Vector3:
	if "path" in actor and is_network(actor.path):
		return point(actor.path, s)
	return game.path_point(s)


static func progress(e) -> float:
	# Legacy targeting explicitly uses local s, including detached fixtures.
	if "path" in e and is_network(e.path):
		return float(e.s) - float(e.path.point_count - 1)
	return float(e.s)


static func is_network(curve: Curve3D) -> bool:
	return curve != null and curve.has_meta("road")


static func project(source: Curve3D, s: float, destination: Curve3D) -> float:
	# Project a point only if it belongs to the other route. The outward
	# endpoint identifies the current segment in a tree (unique parent edge).
	if not is_network(source) or not is_network(destination):
		return INF
	if source.get_meta("road") != destination.get_meta("road"):
		return INF
	var depth := float(source.point_count - 1) - s
	var cell_index := maxi(0, ceili(depth - EPS))
	if cell_index >= destination.point_count or cell_index >= source.point_count:
		return INF
	var source_cells: Array = source.get_meta("road_cells")
	var dest_cells: Array = destination.get_meta("road_cells")
	if source_cells[cell_index] != dest_cells[cell_index]:
		return INF
	return float(destination.point_count - 1) - depth
