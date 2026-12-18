extends RefCounted
## Turns a map_gen.generate() dictionary into 3D: tiles (incl. river, bridge, plateau, stairs),
## voxel-grid props, castle, path curve and the decorative apron around the map.
## Cell (x, y) with y = north -> world (x*2, 0, -y*2). Rotation k = quarter turns CCW.
## Props sit on the 0.04-unit voxel grid: anchor/foot are tile-local voxels (u east, v north).
## The apron (outside the playable map) is drawn with MultiMeshes so it costs a few draw calls.

const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const GridCoords := preload("res://scripts/world/grid_coords.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const SealLooks := preload("res://scripts/seal_looks.gd")
const MaterialKeep := preload("res://scripts/material_keep.gd")
const TILE := GridCoords.TILE
const VOX := GridCoords.VOX
const LEVEL_H := GridCoords.LEVEL_H
static var _skirt_mats: Dictionary = {}
static var _prop_rel_cache: Dictionary = {}

var root: Node3D
const RoadRoute := preload("res://scripts/world/road_route.gd")
var curve := Curve3D.new()
var camp_curves: Array[Curve3D] = []
var road_curves: Array[Curve3D] = []
var buildable: Dictionary = {}        # Vector2i -> true
var small_props: Dictionary = {}      # Vector2i -> Array[Node3D] (removed when building)
var path_set: Dictionary = {}
var levels: Dictionary = {}           # Vector2i -> int (map + apron)
var castle_node: Node3D
var castle_modules: Array[Node3D] = []
var castle_pos := Vector3.ZERO
var bounds := Rect2()                 # XZ rectangle covered by tiles (map + apron)
var _mm: Dictionary = {}              # "mesh_id" -> {mesh, xforms: Array[Transform3D]}
var terrain                           # large world: terrain_view.gd (chunked, explored cells only)
var vis                               # large world: visibility.gd
var buildable_all: Dictionary = {}    # every buildable cell; `buildable` = the explored ones


static func cell_to_world(c: Vector2i) -> Vector3:
	return GridCoords.cell_to_world(c)


static func world_to_cell(p: Vector3) -> Vector2i:
	return GridCoords.world_to_cell(p)


func level_of(c: Vector2i) -> int:
	return levels.get(c, 0)


func summon_ok(c: Vector2i) -> bool:
	return buildable.has(c)


## Grid props turn in quarter steps; small decor (map_gen._decorate) carries a quarter-step yaw and a scale.
static func prop_xform(p: Dictionary) -> Transform3D:
	return GridCoords.prop_xform(p)


static func prop_position(p: Dictionary) -> Vector3:
	return GridCoords.prop_position(p)


## `v` (visibility.gd) switches to the large-world mode: chunked MultiMesh terrain that only draws explored
## cells, and `buildable` limited to explored cells (see on_explored).
func build(m: Dictionary, parent: Node3D, v = null) -> void:
	root = Node3D.new()
	root.name = "World"
	parent.add_child(root)
	prepare_grid(m, v)
	if v != null:
		_build_large(m, v)
		return
	var biome_id := _biome_id(m)
	var tiles := Node3D.new(); tiles.name = "Tiles"; root.add_child(tiles)
	for t in m.tiles:
		var n := GLB.instance(_tile_rel(biome_id, str(t.id)))
		n.position = cell_to_world(t.cell)
		n.rotation_degrees.y = t.rot * 90.0
		tiles.add_child(n)
	var props := Node3D.new(); props.name = "Props"; root.add_child(props)
	for p in m.props:
		var n := GLB.instance(_prop_rel(biome_id, str(p.id)))
		n.transform = prop_xform(p)
		props.add_child(n)
		VoxelSnap.node(n)
		if not p.large:
			if not small_props.has(p.cell):
				small_props[p.cell] = []
			small_props[p.cell].append(n)
	# apron: batched
	for t in m.get("apron_tiles", []):
		_batch(_tile_rel(biome_id, str(t.id)), Transform3D(Basis(Vector3.UP, t.rot * PI * 0.5), cell_to_world(t.cell)))
	for p in m.get("apron_props", []):
		_batch(_prop_rel(biome_id, str(p.id)), prop_xform(p))
	_flush_batches()
	var ap: int = int(m.get("apron", 0))
	var sz: Vector2i = m.size
	bounds = Rect2(-ap * TILE - TILE * 0.5, -(sz.y + ap - 1) * TILE - TILE * 0.5, (sz.x + 2 * ap) * TILE, (sz.y + 2 * ap) * TILE)
	_build_castle(m)
	_add_skirt(biome_id)


## Build the logical grid and curve without constructing presentation nodes.
func prepare_grid(m: Dictionary, v = null) -> void:
	vis = v
	for t in m.tiles:
		levels[t.cell] = int(t.get("level", 0))
	for t in m.get("apron_tiles", []):
		levels[t.cell] = int(t.get("level", 0))
	if m.has("road_net"):
		path_set = m.road_net.masks.duplicate()
		for camp: Dictionary in m.road_net.camps:
			camp_curves.append(RoadRoute.create(m.road_net.routes[camp.route], camp.road))
		for road: Dictionary in m.road_net.roads:
			var route: Array = road.principal.duplicate()
			route.reverse()
			road_curves.append(RoadRoute.create(route, road.id))
		curve = road_curves[0]
	else:
		for c in m.path:
			path_set[c] = true
	for c in m.buildable:
		buildable_all[c] = true
		if v == null or v.is_explored(c):
			buildable[c] = true
	if m.has("road_net"):
		return
	if v == null:
		_build_curve(m.path)
	else:
		for c in m.path:                    # large maps have no apron lead-in
			curve.add_point(cell_to_world(c))
		curve.bake_interval = 0.1


func _build_large(m: Dictionary, v) -> void:
	terrain = preload("res://scripts/world/terrain_view.gd").new()
	terrain.name = "Terrain"
	root.add_child(terrain)
	terrain.setup(m, vis)
	var ap: int = int(m.get("apron", 0))
	var sz: Vector2i = m.size
	bounds = Rect2(-ap * TILE - TILE * 0.5, -(sz.y + ap - 1) * TILE - TILE * 0.5, (sz.x + 2 * ap) * TILE, (sz.y + 2 * ap) * TILE)
	_build_castle(m)
	_add_skirt(_biome_id(m))


## `buildable` = generator-buildable ∩ explored (large world) ∖ occupied. These three are its only writers
## besides take_cell(): newly explored cells, a cell released by a sale / cleared run, and a full rebuild (load).
func base_buildable(c: Vector2i) -> bool:
	return buildable_all.has(c) and (vis == null or vis.is_explored(c))


func on_explored(cells: Array, occupied: Callable) -> void:
	for c in cells:
		if base_buildable(c) and not occupied.call(c):
			buildable[c] = true


func release_cell(c: Vector2i) -> void:
	if base_buildable(c):
		buildable[c] = true


func refresh_buildable(occupied: Callable) -> void:
	buildable.clear()
	for c in buildable_all:
		if base_buildable(c) and not occupied.call(c):
			buildable[c] = true


## Collect every MeshInstance3D of a GLB (with its local transform) into per-mesh MultiMesh batches.
func _batch(rel: String, xf: Transform3D) -> void:
	var proto := GLB.instance(rel)
	for mi in proto.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var local: Transform3D = _local_xf(proto, m)
		var key := "%s|%s" % [rel, m.name]
		if not _mm.has(key):
			_mm[key] = {"mesh": m.mesh, "xforms": []}
		_mm[key].xforms.append(xf * local)
	proto.free()


func _local_xf(top: Node3D, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != top:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


func _flush_batches() -> void:
	var holder := Node3D.new(); holder.name = "Apron"; root.add_child(holder)
	for key in _mm:
		var e: Dictionary = _mm[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = e.mesh
		mm.instance_count = e.xforms.size()
		for i in e.xforms.size():
			mm.set_instance_transform(i, e.xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		holder.add_child(mmi)
	_mm.clear()


func _build_curve(path: Array) -> void:
	curve.clear_points()
	var first: Vector2i = path[0]
	var second: Vector2i = path[1]
	var back := first - (second - first)
	var into := first + back * 3                       # enemies walk in along the apron path, 3 tiles out
	curve.add_point(cell_to_world(into))
	for c in path:
		curve.add_point(cell_to_world(c))
	curve.bake_interval = 0.1


func _build_castle(m: Dictionary) -> void:
	var path: Array = m.path
	var last: Vector2i = m.castle
	var prev: Vector2i = path[path.size() - 2]
	var d := cell_to_world(prev) - cell_to_world(path[-1])
	d = d.normalized()
	if m.has("v3"):
		_build_castle5(m)
		return
	if m.has("road_net"):
		_build_castle4(m)
		return
	# VN3 (user 2026-11-19): the castle in the new structure language (structures_v2.py castle2), floating rune crystal
	castle_node = GLB.instance("props/v2/castle2.glb")
	preload("res://scripts/structure_dressing.gd").attach_idle(castle_node, "v2/castle2")
	# gate is on the model's -X side: turn it towards the incoming path, push the keep back a little
	castle_node.rotation.y = atan2(d.z, -d.x)
	castle_pos = cell_to_world(last) if m.has("road_net") else cell_to_world(last) - d * 0.9
	castle_node.position = castle_pos
	castle_node.scale = Vector3.ONE * 1.18
	root.add_child(castle_node)
	VoxelSnap.node(castle_node)


## Castle v5 (user 2026-12-08: compact single-gate keep for Run v3 strip maps): one gate facing the incoming road,
## 4 blue-roofed corner towers, central keep with floating crystal, and a compact market plaza tile on the
## camera-facing front flank of the radius-2 compound (read by scripts/merchants.gd).
const CASTLE5_MARKET_DIST := 2

static func castle5_gate_dir(m: Dictionary) -> Vector2i:
	var c: Vector2i = m.castle
	var path: Array = m.get("path", [])
	if path.size() >= 2:
		var step: Vector2i = Vector2i(path[path.size() - 2]) - c
		if absi(step.x) + absi(step.y) == 1:
			return step
	return Vector2i(-1, 0)


static func castle5_market_cell(m: Dictionary) -> Vector2i:
	var c: Vector2i = m.castle
	var g := castle5_gate_dir(m)
	var side_a := Vector2i(-g.y, g.x)
	var side_b := -side_a
	var a := c + (g + side_a) * CASTLE5_MARKET_DIST
	var b := c + (g + side_b) * CASTLE5_MARKET_DIST
	# Prefer the camera-facing front quadrant (+x, -y in cell coords = world +X, +Z).
	return a if (a.x - a.y) >= (b.x - b.y) else b


func _build_castle5(m: Dictionary) -> void:
	var c: Vector2i = m.castle
	var g := castle5_gate_dir(m)
	var d := Vector3(float(g.x), 0.0, float(-g.y)).normalized()
	var bid := _biome_id(m)
	var rel := "props/v2/castle5.glb"
	if bid != RunV3.default_biome():
		var b_rel := "props/v2/castle5_%s.glb" % bid
		if FileAccess.file_exists("res://assets/" + b_rel):
			rel = b_rel
	var game = root.get_parent()
	var seal_rel := SealLooks.castle_rel(game, bid)    # castle15 seal: the damaged keep (display only)
	if seal_rel != "":
		rel = seal_rel
	castle_node = GLB.instance(rel)
	castle_node.set_meta("model_rel", rel)
	preload("res://scripts/structure_dressing.gd").attach_idle(castle_node, "v2/castle5")
	# Gate is on model -X: exact quarter turn so -X faces the incoming strip road.
	castle_node.rotation.y = atan2(d.z, -d.x)
	castle_pos = cell_to_world(c)
	castle_node.position = castle_pos
	root.add_child(castle_node)
	VoxelSnap.node(castle_node)
	SealLooks.dress_castle(game, castle_node, seal_rel != "")
	_castle_piece("castle5_plaza", cell_to_world(castle5_market_cell(m)), 0.0)
	_build_seal_court(m, game)
	if terrain != null and terrain.has_method("clear_decor") and m.has("road_net"):
		for cell in m.road_net.get("compound", []):
			clear_decor(cell)


## Seal looks in the castle court (scripts/seal_looks.gd, display only; castle frame a = toward the gate road,
## b = across it). Free court cells only: castle_court.gd uses (0, ±3) wings, (1, ±3) lamps, (2, ±1..3) street,
## (-2, ±3) houses and (3..4, ±1) booths, so the stones stand in a row on the flank away from the market plaza
## ((1..0, ±2); the plaza side only if that flank is blocked) and the broken second gate
## (two_entries) at the back (-2, 0). The broken barricade lies across the road where the two entry roads merge.
func _build_seal_court(m: Dictionary, game) -> void:
	var active := SealLooks.mods(game)
	if active.is_empty():
		return
	var c: Vector2i = m.castle
	var g := castle5_gate_dir(m)
	var sa := Vector2i(-g.y, g.x)
	var near := sa if castle5_market_cell(m) == c + (g + sa) * CASTLE5_MARKET_DIST else -sa
	var far := -near
	var gw := Vector3(float(g.x), 0.0, float(-g.y))
	var at := func(a: float, b: float, side: Vector2i) -> Vector3:
		var sw := Vector3(float(side.x), 0.0, float(-side.y))
		return cell_to_world(c) + gw * (a * TILE) + sw * (b * TILE)
	var free := func(cell: Vector2i) -> bool:
		return not buildable_all.has(cell) and not path_set.has(cell) and int(levels.get(cell, 0)) == int(levels.get(c, 0))
	var spots: Array = []
	for slot in [[1.3, far], [0.55, far], [-0.2, far], [1.3, near], [0.55, near]]:   # a row on the far flank first
		var cell: Vector2i = c + g * int(round(float(slot[0]))) + Vector2i(slot[1]) * 2
		if free.call(cell):
			var p: Vector3 = at.call(float(slot[0]), 2.3, Vector2i(slot[1]))
			p.y = cell_to_world(cell).y
			spots.append(p)
			_seal_clear(cell)
	for n in SealLooks.castle_stones(game, root, spots, atan2(gw.x, gw.z)):
		VoxelSnap.node(n)
	if "two_entries" in active:
		var back := c - g * 2
		if free.call(back):
			var gate := GLB.instance("props/v2/castle5_breach_gate.glb")
			gate.name = "SealBreachGate"
			var p: Vector3 = at.call(-2.05, 0.0, sa)
			p.y = cell_to_world(back).y
			gate.position = p
			gate.rotation.y = atan2(-gw.x, -gw.z)          # front (model +Z) faces away from the castle
			root.add_child(gate)
			VoxelSnap.node(gate)
			_seal_clear(back)
		var v3: Dictionary = m.get("v3", {})
		var merge: Vector2i = v3.get("merge_cell", Vector2i(-1, -1))
		var path: Array = m.get("path", [])
		var i := path.find(merge)
		if bool(v3.get("two_entries", false)) and merge.x >= 0 and i >= 0 and i + 1 < path.size():
			var r: Vector2i = Vector2i(path[i + 1]) - merge
			var bar := GLB.instance("props/v2/camp4_barricade_broken.glb")
			bar.name = "SealMergeBarricade"
			bar.position = cell_to_world(merge)
			bar.rotation.y = atan2(-float(r.x), float(r.y))   # front faces the incoming roads, width across
			root.add_child(bar)
			VoxelSnap.node(bar)
			_seal_clear(merge)


func _seal_clear(cell: Vector2i) -> void:
	if terrain != null and terrain.has_method("clear_decor"):
		clear_decor(cell)


## Castle v4 (user 2026-12-03: "redo the castle for the 4 roads; place the castle merchant accordingly"): a 4-fold
## symmetric core with a gate on every road axis (production/units/pipeline/castle4.py), and four modules in the diagonal
## quadrants between the roads, inside the unbuildable compound. The camera-facing quadrant (cell +x, -y) is the market
## plaza the castle merchant's stall stands on (CASTLE_MARKET_OFFSET, read by scripts/merchants.gd).
const CASTLE_MARKET_OFFSET := Vector2i(3, -3)
## Castle town (user 2026-12-03: "draw an outer wall around the castle and small houses between it and the castle, so
## it looks like a castle people live in"): town quarters in the four diagonal quadrants (world direction -> model),
## an outer curtain wall at CASTLE_WALL_D world units with corner towers and a gate over each road.
const CASTLE_QUARTERS := {Vector2(1, 1): "castle4_q_market", Vector2(-1, -1): "castle4_q_watch",
	Vector2(-1, 1): "castle4_q_smithy", Vector2(1, -1): "castle4_q_store"}
const CASTLE_QUARTER_D := 4.9          # quarter centre along each axis (its canvas spans 1.3 .. 8.5 u)
const CASTLE_WALL_D := 8.8
const CASTLE_WALL_SEG := 4.76          # wall segment centre along its side (segments span 1.4 .. 8.1 u)

func _build_castle4(m: Dictionary) -> void:
	var c: Vector2i = m.castle
	castle_node = GLB.instance("props/v2/castle4.glb")
	preload("res://scripts/structure_dressing.gd").attach_idle(castle_node, "v2/castle4")
	castle_pos = cell_to_world(c)
	castle_node.position = castle_pos
	root.add_child(castle_node)
	VoxelSnap.node(castle_node)
	for dir: Vector2 in CASTLE_QUARTERS:
		# the quarter canvas' origin corner (local -X, +Z) must face the castle: pick the quarter turn that does it
		var want := -dir
		var yaw := 0.0
		for k in 4:
			var th := k * PI * 0.5
			var v := Vector2(-cos(th) + sin(th), sin(th) + cos(th))
			if v.dot(want) > 1.9:
				yaw = th
				break
		_castle_piece(str(CASTLE_QUARTERS[dir]), castle_pos + Vector3(dir.x, 0, dir.y) * CASTLE_QUARTER_D, yaw)
	# outer wall: local -Z is a piece's outside
	var sides := [[Vector3(0, 0, -1), 0.0], [Vector3(0, 0, 1), PI], [Vector3(1, 0, 0), -PI * 0.5], [Vector3(-1, 0, 0), PI * 0.5]]
	for sd in sides:
		var out: Vector3 = sd[0]
		var along := Vector3(out.z, 0, -out.x)
		_castle_piece("castle4_gate", castle_pos + out * CASTLE_WALL_D, sd[1])
		for sgn in [-1.0, 1.0]:
			_castle_piece("castle4_wall", castle_pos + out * CASTLE_WALL_D + along * CASTLE_WALL_SEG * sgn, sd[1])
	for dx in [-1.0, 1.0]:
		for dz in [-1.0, 1.0]:
			_castle_piece("castle4_corner", castle_pos + Vector3(dx, 0, dz) * CASTLE_WALL_D, 0.0)
	if terrain != null and terrain.has_method("clear_decor") and m.has("road_net"):
		for cell in m.road_net.get("compound", []):
			clear_decor(cell)


func _castle_piece(model: String, at: Vector3, yaw: float) -> void:
	var n := GLB.instance("props/v2/%s.glb" % model)
	n.name = model
	n.position = at
	n.rotation.y = yaw
	root.add_child(n)
	castle_modules.append(n)
	VoxelSnap.node(n)


static func _biome_id(m: Dictionary) -> String:
	var v3: Variant = m.get("v3")
	if v3 is Dictionary and v3.has("biome"):
		return RunV3.normalize_biome(str(v3.biome))
	return RunV3.default_biome()


static func _tile_rel(biome_id: String, tile_id: String) -> String:
	var base := tile_id if tile_id == "grass_b" else tile_id.trim_suffix("_b")
	if biome_id == "meadow":
		return "tiles/%s.glb" % base
	var prefix := str(RunV3.biome_def(biome_id).get("tiles_prefix", "tiles/"))
	return "%s%s.glb" % [prefix, base]


static func _prop_rel(biome_id: String, prop_id: String) -> String:
	if biome_id == "meadow" or prop_id.begins_with("v3_"):
		return "props/%s.glb" % prop_id
	var key := "%s|%s" % [biome_id, prop_id]
	if _prop_rel_cache.has(key):
		return str(_prop_rel_cache[key])
	var prefix := str(RunV3.biome_def(biome_id).get("props_prefix", "props/"))
	var cand := "%s%s.glb" % [prefix, prop_id]
	var out := cand if not GLB.Duet.binding(cand).is_empty() or FileAccess.file_exists("res://assets/" + cand) else ("props/%s.glb" % prop_id)
	_prop_rel_cache[key] = out
	return out


func _add_skirt(biome_id: String = "meadow") -> void:
	# Soil stays below the lowest terrain plane; the sun points down, so its shadow
	# cannot reach an above-ground receiver. Reuse one kept StandardMaterial3D per biome.
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(bounds.size.x, 1.4, bounds.size.y)
	mi.mesh = bm
	mi.name = "SoilSkirt"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: StandardMaterial3D = _skirt_mats.get(biome_id)
	if m == null:
		m = StandardMaterial3D.new()
		var hex := str(RunV3.biome_def(biome_id).get("shader", {}).get("skirt_color", "#8A5E36"))
		m.albedo_color = Color(hex)
		_skirt_mats[biome_id] = m
		MaterialKeep.keep(m)
	mi.material_override = m
	mi.position = Vector3(bounds.get_center().x, -0.86, bounds.get_center().y)
	root.add_child(mi)


## VN3: clear all decor (small and large) on `c` without taking it from building (a structure's surroundings).
func clear_decor(c: Vector2i) -> void:
	if terrain != null and terrain.has_method("clear_decor"):
		terrain.clear_decor(c)
	if small_props.has(c):
		for n in small_props[c]:
			(n as Node3D).queue_free()
		small_props.erase(c)


func take_cell(c: Vector2i) -> void:
	buildable.erase(c)
	if terrain != null:
		terrain.remove_small(c)
	if small_props.has(c):
		for n in small_props[c]:
			(n as Node3D).queue_free()
		small_props.erase(c)
