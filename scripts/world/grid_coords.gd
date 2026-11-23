extends RefCounted
## Pure world-grid coordinate & voxel-prop placement math shared by WorldBuilder and TerrainView.
## Cell (x, y) with y = north -> world (x * TILE, 0, -y * TILE). Rotation k = quarter turns CCW.
## Keeping this module zero-dependency breaks the WorldBuilder <-> TerrainView cycle.

const TILE := 2.0
const VOX := 0.04
const LEVEL_H := 0.96


static func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3(c.x * TILE, 0.0, -c.y * TILE)


static func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / TILE), roundi(-p.z / TILE))


static func prop_position(p: Dictionary) -> Vector3:
	var c: Vector2i = p.cell
	var a: Vector2i = p.anchor
	var f: Vector2i = p.foot
	var centre: Vector2 = p.get("center", Vector2(a) + Vector2(f) * 0.5)
	var x := c.x * TILE - TILE * 0.5 + centre.x * VOX
	var z := -c.y * TILE + TILE * 0.5 - centre.y * VOX
	return Vector3(x, float(p.get("level", 0)) * LEVEL_H, z)


static func prop_xform(p: Dictionary) -> Transform3D:
	var basis := Basis(Vector3.UP, float(p.yaw) if p.has("yaw") else p.rot * PI * 0.5)
	if p.has("scale"):
		basis = basis.scaled(Vector3.ONE * float(p.scale))
	return Transform3D(basis, prop_position(p))
