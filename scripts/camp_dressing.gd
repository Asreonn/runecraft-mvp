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
## VN3 (2026-11-19, user: "the enemy camp spreads to the right and left of the road"): tile-sized pieces
## (props/v2/camp4_*, production/units/pipeline/structures_v2.py). The 5th field "gate" turns a piece like the gate
## (palisade wings continue the gate line across the road); the others face the road from their side.
const GATE := "props/v2/camp4_gate.glb"
const LEGACY_LAYOUT := [
	[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(-1, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0],
	[Vector2i(-1, -1), "props/v2/camp4_tower.glb", 0.0, 0.0],
	[Vector2i(-1, 2), "props/v2/camp4_tent_small.glb", 0.0, 0.0],
	[Vector2i(-1, -2), "props/v2/camp4_fire.glb", 0.0, 0.0],
	[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
	[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
]

## Symmetric 5-cell-wide camp. Each static piece keeps its native voxel size and owns one full square.
## Opt in with structure_spread_v1; flagless saves retain their original dressing/buildable cells.
const LAYOUT := [
	[Vector2i(0, 1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, -1), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, 2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(0, -2), "props/v2/camp4_wall.glb", 0.0, 0.0, "gate"],
	[Vector2i(-1, 1), "props/v2/camp4_tent_big.glb", 0.0, 0.0],
	[Vector2i(-1, -1), "props/v2/camp4_tent_big.glb", 0.0, 0.0],
	[Vector2i(-1, 2), "props/v2/camp4_tent_small.glb", 0.0, 0.0],
	[Vector2i(-1, -2), "props/v2/camp4_tent_small.glb", 0.0, 0.0],
	[Vector2i(-2, 1), "props/v2/camp4_tower.glb", 0.0, 0.0],
	[Vector2i(-2, -1), "props/v2/camp4_tower.glb", 0.0, 0.0],
	[Vector2i(-2, 2), "props/v2/camp4_fire.glb", 0.0, 0.0],
	[Vector2i(-2, -2), "props/v2/camp4_fire.glb", 0.0, 0.0],
	[Vector2i(1, 1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
	[Vector2i(1, -1), "props/v2/camp4_barricade.glb", 0.0, 0.0],
]


## Builds the dressing under `n` (placed at the camp's path point). Returns the cells it took.
static func build(game, n: Node3D, s: float, cell: Vector2i) -> Array:
	var spot := _gate_spot(game, s, cell)
	var at: Vector2i = spot[0]
	var fwd: Vector2i = spot[1]
	var side := Vector2i(-fwd.y, fwd.x)
	var taken := []
	var gate := GLB.instance(GATE)
	n.add_child(gate)                       # child 0: the tests read the first prop's visibility
	_orient(gate, fwd, 0.0)
	gate.position = game.cell_world(at) - n.position
	VoxelSnap.node(gate)
	for dy in range(-1, 2):                      # VN3: no decor canopy on or around the gate
		for dx in range(-1, 2):
			game.wb.clear_decor(at + Vector2i(dx, dy))
	cell = at
	var rows: Array = LAYOUT if bool(game.campaign.run.modifiers.get("structure_spread_v1", false)) else LEGACY_LAYOUT
	for row in rows:
		var off: Vector2i = row[0]
		var c: Vector2i = cell + fwd * off.x + side * off.y
		if not _free(game, c, cell):
			continue
		var prop := GLB.instance(str(row[1]))
		n.add_child(prop)
		prop.set_meta("cell", c)            # hidden if an older save already has a tower here (enemy_camps._sync_props)
		_orient(prop, fwd if row.size() > 4 and row[4] == "gate" else side * off.y, float(row[2]))    # model +X points away, so its front (door, VOX X = 0) faces the road
		preload("res://scripts/structure_dressing.gd").attach_idle(prop, str(row[1]).trim_prefix("props/").trim_suffix(".glb"))
		prop.position = game.cell_world(c) - n.position + _w(fwd) * float(row[3]) * TILE
		VoxelSnap.node(prop)
		taken.append(c)
		for dy in range(-1, 2):                  # VN3: keep decor canopies off the camp pieces
			for dx in range(-1, 2):
				game.wb.clear_decor(c + Vector2i(dx, dy))
		game.wb.take_cell(c)
		game.wb.buildable_all.erase(c)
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
