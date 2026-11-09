extends RefCounted
## Shared, fog-aware layouts of the approved POI GLBs. No generated artwork or reward logic.
## Local piece offsets match tools/poi_shot.gd; complete layouts turn toward a free walking side.
const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const FRONT_YAW := 90.0          # quarter turns only (voxel grid); was a 135° diagonal
const TILE := 2.0
const LAYOUTS := {
	"tribe": [["poi_tribe_yurt", 0.55, 0.6, 0.0], ["poi_tribe_yurt", 1.45, 1.35, -90.0],
		["poi_tribe_totem", 1.35, 0.5, 90.0], ["camp_fire", 0.6, 1.45, 0.0]],
	"altar": [["poi_altar", 1.0, 1.0, 0.0], ["poi_altar_pillar_a", 0.25, 0.25, 0.0],
		["poi_altar_pillar_b", 1.75, 0.3, 90.0], ["poi_altar_pillar_a", 1.75, 1.75, 0.0], ["poi_altar_pillar_b", 0.3, 1.7, 180.0]],
	"caravan": [["poi_caravan_wagon", 0.85, 0.5, 0.0], ["poi_caravan_cargo", 1.7, 0.55, 0.0]],
	"cave": [["poi_cave", 1.0, 1.0, 0.0]],
	"runestone": [["poi_runestone", 0.5, 0.5, 0.0]],
}
var game
var holders: Dictionary = {}
var _pois: Dictionary = {}

func setup(g) -> void:
	game = g
	if game.world_rt == null: return
	for poi in game.map.get("pois", []):
		if not LAYOUTS.has(poi.kind): continue
		var holder := Node3D.new()
		holder.name = "Structure_" + str(poi.id)
		holder.set_meta("poi", str(poi.id))
		game.add_child(holder)
		holders[poi.id] = holder
		_pois[poi.id] = poi
		var dims: Array = poi.footprint
		var size := Vector2(float(dims[0]), float(dims[1]))
		holder.position = game.cell_world(poi.cell) + Vector3((size.x - 1.0), 0.0, -(size.y - 1.0))
		var front: Vector2i = poi.get("front", Vector2i.DOWN)
		# The approved preview faces a diagonal corner. A half turn keeps the exact rectangular
		# footprint and turns that front into the open side's half-plane.
		holder.rotation.y = 0.0 if front.x > 0 or front.y < 0 else PI
		for row in LAYOUTS[poi.kind]:
			_piece(holder, row, size)
		if game.structures.is_seraph(poi):
			_piece(holder, ["poi_seraph_standard", 0.15, size.y - 0.15, 0.0], size)
		for c in poi.get("cells", [poi.cell]):
			game.wb.take_cell(c)
			game.wb.buildable_all.erase(c)
	refresh()

func _piece(holder: Node3D, row: Array, size: Vector2) -> void:
	var piece := GLB.instance("props/%s.glb" % str(row[0]))
	holder.add_child(piece)
	piece.position = Vector3((float(row[1]) - size.x * 0.5) * TILE, 0.0, (float(row[2]) - size.y * 0.5) * TILE)
	piece.rotation_degrees.y = float(row[3]) + FRONT_YAW
	VoxelSnap.node(piece)

func refresh() -> void:
	if game == null or game.world_rt == null: return
	for id in holders:
		var poi: Dictionary = _pois[id]
		var state: Dictionary = game.world_rt.content.get(id, {})
		var holder: Node3D = holders[id]
		holder.visible = game.cell_visible(poi.cell) and not bool(state.get("vanished", false))
		# Spent art uses a muted material override; original imported GLB resources stay untouched.
		var spent := bool(state.get("used", false))
		if holder.get_meta("spent", false) == spent: continue
		holder.set_meta("spent", spent)
		for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			if spent:
				var material := StandardMaterial3D.new()
				material.albedo_color = Color(0.3, 0.3, 0.3, 1.0)
				material.roughness = 1.0
				mesh.material_override = material
			else: mesh.material_override = null

func at_cell(cell: Vector2i) -> String:
	for id in holders:
		var poi: Dictionary = _pois[id]
		if holders[id].visible and game.cell_visible(cell) and cell in poi.get("cells", [poi.cell]): return str(id)
	return ""

func dispose() -> void:
	for holder in holders.values():
		if is_instance_valid(holder): holder.free()
	holders.clear()
	_pois.clear()
