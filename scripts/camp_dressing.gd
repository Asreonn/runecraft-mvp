extends RefCounted
## Enemy camp look (AQ10, user 2026-11-04: "a simple camp area, a few tiles: a gate on the path, tents around it").
## A palisade gate straddles the camp's path cell, across the road so every lane walks through it. Tents, a fire and
## crates sit on the neighbouring cells beside it and one step back (towards the spawn). A piece is placed only on
## a free, flat, generator-buildable cell. Those cells leave `buildable` while the camp stands and come back when
## it is destroyed (release()). Props are children of the camp node, so its fog visibility and collapse apply.
## Models: production/tileset/pipeline/generator/decorations.py (camp_*), optimised into assets/props/.
const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const TILE := 2.0

## [cell offset (forward, side), prop, yaw: 0 = door faces the road, nudge along the road in tiles]
const LAYOUT := [
	[Vector2i(0, 1), "props/camp_tent_b.glb", 0.0, -0.25],
	[Vector2i(0, -1), "props/camp_tent_a.glb", 0.0, -0.2],
	[Vector2i(-1, 1), "props/camp_tent_a.glb", PI * 0.5, 0.0],
	[Vector2i(-1, -1), "props/camp_fire.glb", 0.0, 0.0],
]


## Builds the dressing under `n` (placed at the camp's path point). Returns the cells it took.
static func build(game, n: Node3D, s: float, cell: Vector2i) -> Array:
	var spot := _gate_spot(game, s, cell)
	var at: Vector2i = spot[0]
	var fwd: Vector2i = spot[1]
	var side := Vector2i(-fwd.y, fwd.x)
	var taken := []
	var gate := GLB.instance("props/camp_gate.glb")
	n.add_child(gate)                       # child 0: the tests read the first prop's visibility
	_orient(gate, fwd, 0.0)
	gate.position = game.cell_world(at) - n.position
	VoxelSnap.node(gate)
	cell = at
	for row in LAYOUT:
		var off: Vector2i = row[0]
		var c: Vector2i = cell + fwd * off.x + side * off.y
		if not _free(game, c, cell):
			continue
		var prop := GLB.instance(str(row[1]))
		n.add_child(prop)
		prop.set_meta("cell", c)            # hidden if an older save already has a tower here (enemy_camps._sync_props)
		_orient(prop, side * off.y, float(row[2]))    # model +X points away, so its front (door, VOX X = 0) faces the road
		prop.position = game.cell_world(c) - n.position + _w(fwd) * float(row[3]) * TILE
		VoxelSnap.node(prop)
		taken.append(c)
		game.wb.take_cell(c)
		game.wb.buildable_all.erase(c)
		if off.x == 0:                      # a crate by the gate post on this side, just ahead of the gate
			var crate := GLB.instance("props/deco_crate.glb")
			n.add_child(crate)
			crate.set_meta("cell", c)
			crate.scale = Vector3.ONE * 0.8
			crate.position = game.cell_world(cell) - n.position + _w(side) * off.y * 1.6 + _w(fwd) * 0.85
			VoxelSnap.node(crate)
	return taken


## Cells come back to the builder when the camp falls (and on a full refresh after load).
static func release(game, cells: Array) -> void:
	for c in cells:
		game.wb.buildable_all[c] = true
		game.wb.release_cell(c)


static func _free(game, c: Vector2i, camp: Vector2i) -> bool:
	return game.in_map(c) and game.wb.buildable_all.has(c) and not game.wb.path_set.has(c) \
		and game.tower_at_cell(c) == null and game.cell_level(c) == game.cell_level(camp)


## Where the gate stands: the camp's path cell, or the nearest path cell within two steps on a straight stretch, so
## a road turning inside the gate's cell never runs into a post. Returns [cell, forward towards the castle].
static func _gate_spot(game, s: float, cell: Vector2i) -> Array:
	var path: Array = game.map.path
	var i := path.find(cell)
	if i == 0 and game.world_rt != null: return [cell, _forward(game, s)]
	if i >= 0:
		for k in [0, -1, 1, -2, 2]:
			var j: int = i + k
			if j < 1 or j > path.size() - 2:
				continue
			var a: Vector2i = path[j] - path[j - 1]
			var b: Vector2i = path[j + 1] - path[j]
			var sd := Vector2i(-b.y, b.x)
			if a == b and not game.wb.path_set.has(path[j] + sd) and not game.wb.path_set.has(path[j] - sd):
				return [path[j], b]
	return [cell, _forward(game, s)]


## The road direction at the camp in cell steps (y = north), pointing towards the castle.
static func _forward(game, s: float) -> Vector2i:
	var a: Vector3 = game.path_point(maxf(0.0, s - 0.3))
	var b: Vector3 = game.path_point(s + 0.3)
	var d := Vector2(b.x - a.x, -(b.z - a.z))
	if d.length() < 0.001:
		return Vector2i(1, 0)
	return Vector2i(signi(roundi(d.x)) if absf(d.x) >= absf(d.y) else 0, signi(roundi(d.y)) if absf(d.y) > absf(d.x) else 0)


static func _w(c: Vector2i) -> Vector3:
	return Vector3(c.x, 0.0, -c.y)


## Model X (VOX X = along the road / the door axis) onto the given cell direction, then an extra yaw.
static func _orient(node: Node3D, dir: Vector2i, extra: float) -> void:
	var d := _w(dir)
	node.rotation.y = atan2(-d.z, d.x) + extra
