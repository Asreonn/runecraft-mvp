extends RefCounted
## Shared, fog-aware layouts of the approved POI GLBs. No generated artwork or reward logic.
## Local piece offsets match tools/poi_shot.gd; complete layouts turn toward a free walking side.
const Assets := preload("res://scripts/runtime_assets.gd")
const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const FRONT_YAW := 90.0          # quarter turns only (voxel grid); was a 135° diagonal
const TILE := 2.0
## VN3 (2026-11-19, user reference set): one composed model per kind fills its footprint (props/v2/, from
## production/units/pipeline/structures_v2.py; front = model +X, hence +180° against the old pieces); an optional
## `<name>_idle` part floats / turns (structures_meta.json).
const V2_LAYOUTS := {
	"tribe": [["v2/tribe3", 1.0, 1.0, 180.0]],
	"altar": [["v2/altar2", 1.0, 1.0, 180.0]],
	"caravan": [["v2/caravan3", 1.0, 0.5, 180.0]],
	"cave": [["v2/cave2", 1.0, 1.0, 180.0]],
	"runestone": [["v2/runestone2", 0.5, 0.5, 180.0]],
	"watchtower": [["v2/runestone2", 0.5, 0.5, 180.0]],
	"forge": [["v2/caravan3", 1.0, 0.5, 180.0]],
}
static var _v2_meta: Dictionary = {}
const LAYOUTS := V2_LAYOUTS
## Native-size V2 cores with four chunky flank pieces, on a 150×150 voxel (3×3 tile) footprint.
## Coordinates stay on the 2-voxel lattice (0.08 units); no rescaling or new art.
const SPREAD_LAYOUTS := {
	"tribe": [["v2/tribe3", 1.5, 1.5, 180.0]],
	"altar": [["v2/altar2", 1.5, 1.5, 180.0]],
	"caravan": [["v2/caravan3", 1.5, 1.5, 180.0]],
	"cave": [["v2/cave2", 1.5, 1.5, 180.0]],
	"runestone": [["v2/runestone2", 1.5, 1.5, 180.0]],
	"watchtower": [["v2/runestone2", 1.5, 1.5, 180.0]],
	"forge": [["v2/caravan3", 1.5, 1.5, 180.0]],
}

static func layout(poi: Dictionary) -> Array:
	if int(poi.get("dressing_version", 1)) < 2:
		return LAYOUTS[poi.kind]
	# User 2026-11-26: the camp barricades belong to enemy camps only, not around every discovery structure.
	return SPREAD_LAYOUTS[poi.kind].duplicate(true)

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
		# User 2026-11-26: the front shows on one of the two sides the player sees (screen bottom-left / bottom-right,
		# world +Z / +X at the starting camera), picked per structure at random but stable. At rotation 0 the composed
		# model's front (+X, +180° layout, +FRONT_YAW) faces +Z; a quarter turn shows it on +X (square footprints only).
		var face_x: bool = size.x == size.y and posmod(hash(str(poi.id)), 2) == 1
		holder.rotation.y = PI * 0.5 if face_x else 0.0
		if poi.get("layout_v5", false):
			# Native composed front is +Z (cell UP); turn only by lattice quarters toward the road.
			holder.rotation.y = atan2(float(front.x), float(-front.y))
		var legacy_fit: bool = int(poi.get("dressing_version", 1)) < 2
		for row in layout(poi):
			_piece(holder, row, size, legacy_fit)
		if game.structures.is_seraph(poi):
			var standard: Array = ["v2/seraph_standard", size.x * 0.5, size.y - 0.5, 0.0] if not legacy_fit else ["v2/seraph_standard", 0.3, size.y - 0.3, 0.0]
			_piece(holder, standard, size, legacy_fit)
		for c in poi.get("cells", [poi.cell]):
			game.wb.take_cell(c)
			game.wb.buildable_all.erase(c)
		# VN3: no tree / rock canopy may touch the structure — clear the decor ring around the footprint
		for c in poi.get("cells", [poi.cell]):
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					game.wb.clear_decor(c + Vector2i(dx, dy))
	refresh()

func _piece(holder: Node3D, row: Array, size: Vector2, legacy_fit := false) -> void:
	var piece := GLB.instance("props/%s.glb" % str(row[0]))
	holder.add_child(piece)
	piece.position = Vector3((float(row[1]) - size.x * 0.5) * TILE, 0.0, (float(row[2]) - size.y * 0.5) * TILE)
	piece.rotation_degrees.y = float(row[3]) + FRONT_YAW
	attach_idle(piece, str(row[0]))
	if legacy_fit:
		var box := VoxelSnap.world_bounds(piece)
		var max_x := size.x * TILE - 0.16
		var max_z := size.y * TILE - 0.16
		if box.size.x > max_x or box.size.z > max_z:
			var s := minf(max_x / maxf(0.01, box.size.x), max_z / maxf(0.01, box.size.z))
			piece.scale = Vector3.ONE * s
	VoxelSnap.node(piece)


## Moving parts of a structure (structures_meta.json "parts": floating crystals, rings, flames, lanterns, lids, signs).
## Display only; tweens run on the part node so swept bounds stay bounded. Shared with camp_dressing.gd and merchants.gd.
static func attach_idle(piece: Node3D, name: String) -> void:
	if piece.has_meta("duet_file"):
		return # Emissive parts are already embedded in the Duet model.
	if _v2_meta.is_empty() and Assets.exists("res://assets/props/v2/structures_meta.json"):
		_v2_meta = JSON.parse_string(Assets.text("res://assets/props/v2/structures_meta.json")).models
		var GLBS := preload("res://scripts/glb.gd")
		if GLBS.override_dir != "" and FileAccess.file_exists(GLBS.override_dir.path_join("structures_meta.json")):
			_v2_meta.merge(JSON.parse_string(FileAccess.get_file_as_string(GLBS.override_dir.path_join("structures_meta.json"))).models, true)
	var m: Dictionary = _v2_meta.get(name.get_file(), {})
	var parts: Array = m.get("parts", [])
	for pt: Dictionary in parts:
		var rel := "props/v2/%s.glb" % str(pt.file)
		var od: String = preload("res://scripts/glb.gd").override_dir
		if not Assets.exists("res://assets/" + rel) and not (od != "" and FileAccess.file_exists(od.path_join(rel.get_file()))):
			continue
		var part := GLB.instance(rel)
		part.name = "Idle" if pt.has("spin") else ("Part_" + str(pt.name))
		var base_pos := Vector3(float(pt.get("x", 0.0)), float(pt.get("y", 0.0)), float(pt.get("z", 0.0)))
		part.position = base_pos
		piece.add_child(part)
		if pt.has("bob"):
			var amp := float(pt.bob[0])
			var spd := maxf(0.1, float(pt.bob[1]))
			if amp > 0.0:
				var bob := part.create_tween().set_loops()
				bob.tween_property(part, "position:y", base_pos.y + amp, PI / spd).set_trans(Tween.TRANS_SINE)
				bob.tween_property(part, "position:y", base_pos.y - amp, PI / spd).set_trans(Tween.TRANS_SINE)
		elif pt.has("beat"):
			var amp := float(pt.beat[0])
			var spd := maxf(0.1, float(pt.beat[1]))
			if amp > 0.0:
				var beat := part.create_tween().set_loops()
				beat.tween_property(part, "position:y", base_pos.y + amp, PI / (2.0 * spd)).set_trans(Tween.TRANS_SINE)
				beat.tween_property(part, "position:y", base_pos.y, PI / (2.0 * spd)).set_trans(Tween.TRANS_SINE)
		if pt.has("spin"):
			var turn := float(pt.spin)
			if absf(turn) > 0.01:
				var spin := part.create_tween().set_loops()
				spin.tween_property(part, "rotation:y", TAU if turn > 0.0 else -TAU, TAU / absf(turn)).from(0.0)
		elif pt.has("sweep"):
			var ang := float(pt.sweep[0])
			var spd := maxf(0.1, float(pt.sweep[1]))
			var sw := part.create_tween().set_loops()
			sw.tween_property(part, "rotation:y", ang, PI / spd).set_trans(Tween.TRANS_SINE)
			sw.tween_property(part, "rotation:y", -ang, PI / spd).set_trans(Tween.TRANS_SINE)
		elif pt.has("swing"):
			var ang := float(pt.swing[0])
			var spd := maxf(0.1, float(pt.swing[1]))
			var sw := part.create_tween().set_loops()
			sw.tween_property(part, "rotation:x", ang, PI / spd).set_trans(Tween.TRANS_SINE)
			sw.tween_property(part, "rotation:x", -ang, PI / spd).set_trans(Tween.TRANS_SINE)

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
			# final polish 2026-11-27: was a flat 0.3 grey override (read as a black silhouette); now the model's own
			# colours, desaturated and dimmed, emission off (shaders/structure_spent.gdshader), per original material
			mesh.material_override = null
			if mesh.mesh == null: continue
			for si in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(si, _spent_material(mesh.mesh.surface_get_material(si)) if spent else null)

static var _spent_cache: Dictionary = {}

static func _spent_material(src: Material) -> Material:
	var key: int = src.get_instance_id() if src != null else 0
	if _spent_cache.has(key): return _spent_cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/structure_spent.gdshader")
	if src is BaseMaterial3D:
		var b := src as BaseMaterial3D
		m.set_shader_parameter("base", b.albedo_color)
		m.set_shader_parameter("use_tex", b.albedo_texture != null)
		if b.albedo_texture != null: m.set_shader_parameter("albedo_tex", b.albedo_texture)
		m.set_shader_parameter("use_vcol", b.vertex_color_use_as_albedo)
	_spent_cache[key] = m
	return m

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
