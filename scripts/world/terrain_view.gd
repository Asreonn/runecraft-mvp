extends Node3D
## Large-world terrain: tiles and props of the map AND the apron, drawn as MultiMeshes per 16×16 chunk.
## Only EXPLORED cells are drawn, plus the GROUND TILES (no props) of the fog border cells, so the gaps between
## the moving border blocks show ground instead of a void (user request). Deeper unexplored ground, path, rivers
## and every prop of an unexplored cell are not in the scene at all. Explored chunks rebuild when the
## visibility layer reports them dirty (consumer "terrain"). Small props of a cell can be removed (building).

const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const WB := preload("res://scripts/world_builder.gd")
const CHUNK := 16
const Faces := preload("res://scripts/world/terrain_faces.gd")
## Tiles draw with one ground shader (natural tone drift instead of the light/dark checker); see the shader header.
static var GROUND_MAT: ShaderMaterial
## Decor (trees, rocks, flowers) shares the vertex-colour look but muted, so the gameplay pieces (enemies, towers,
## runes, effects) stay the most saturated things on screen.
static var PROP_MAT: ShaderMaterial
static var TREE_MAT: ShaderMaterial      # props that bend in the wind (user 2026-11-08: "ağaçlara sallanma")
static var PLANT_MAT: ShaderMaterial
static var SHADOW_MAT: ShaderMaterial
static var SHADOW_MESH: PlaneMesh
static var _footprints: Dictionary = {} # rel -> AABB of the prop meshes (model space): footprint and base height
var _chunk_decals: Dictionary = {}      # chunk -> MultiMeshInstance3D of contact shadows (not counted as geometry)
static var _faces := Faces.new()       # same lifetime as GLB prototypes, across map views
var _tile_geometry := {}              # cell -> [mesh, world transform, shared oriented profile]
var _face_masks := {}                 # static mesh/adjacency certificates
var _draw_masks := {}                 # visibility-revision cache
var _mask_revision := -1
var _geometry_dirty := true
var face_prepare_ms := 0.0
var max_face_slice_ms := 0.0
const SETUP_BUDGET_US := 3000
var setup_slice_max_ms := {}

var ready_for_play: bool = false
var max_setup_slice_ms: float = 0.0
var _vis: RefCounted
var _cells: Dictionary = {}            # cell -> Array of [rel, Transform3D, small: bool]
static var _mesh_cache: Dictionary = {} # rel -> [Mesh, local Transform3D, batch key, small batch key]
static var _catalog_prepared := false
var _chunk_nodes: Dictionary = {}      # chunk -> Node3D
var _chunk_batches: Dictionary = {}    # chunk -> mesh key -> persistent batch
var _removed_small: Dictionary = {}    # cell -> true
var draw_calls := 0                    # MultiMeshInstances alive (perf reports)
var instances := 0


func setup(m: Dictionary, vis: RefCounted) -> void:
	_vis = vis
	_cells.clear()
	_removed_small.clear()
	_tile_geometry.clear()
	_face_masks.clear()
	_draw_masks.clear()
	_mask_revision = -1
	_geometry_dirty = true
	# Retire old map chunks synchronously from the tree before names/groups are reused.
	for node in _chunk_nodes.values():
		remove_child(node)
		node.free()
	_chunk_nodes.clear()
	_chunk_batches.clear()
	_chunk_decals.clear()
	draw_calls = 0
	instances = 0
	ready_for_play = false
	max_setup_slice_ms = 0.0
	setup_slice_max_ms.clear()
	max_face_slice_ms = 0.0
	face_prepare_ms = 0.0
	if bool(m.get("_staged_terrain", false)):
		_populate_staged.call_deferred(m)
		return
	for t in m.tiles + m.get("apron_tiles", []):
		_add(t.cell, "tiles/%s.glb" % t.id, Transform3D(Basis(Vector3.UP, t.rot * PI * 0.5), WB.cell_to_world(t.cell)), false)
	for p in m.props + m.get("apron_props", []):
		_add(p.cell, "props/%s.glb" % p.id, WB.prop_xform(p), not p.large)
	_detail(m)
	_vis.take_dirty_chunks("terrain")      # register
	for k in _vis.chunks():
		_rebuild(k)
	ready_for_play = true


## Map transitions populate batches over frames; normal boot/restore keeps the synchronous API.
func _populate_staged(m: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var count: int = 0
	for t in m.tiles + m.get("apron_tiles", []):
		_add(t.cell, "tiles/%s.glb" % t.id, Transform3D(Basis(Vector3.UP, t.rot * PI * 0.5), WB.cell_to_world(t.cell)), false)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_setup_slice(started, "tiles")
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	for p in m.props + m.get("apron_props", []):
		_add(p.cell, "props/%s.glb" % p.id, WB.prop_xform(p), not p.large)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_setup_slice(started, "props")
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	_detail(m)
	_record_setup_slice(started, "populate_tail")
	await get_tree().process_frame
	# Prepare BEFORE the first chunk, sharing the transition's frame budget.
	await _prepare_faces_staged()
	started = Time.get_ticks_usec()
	_vis.take_dirty_chunks("terrain")
	for k in _vis.chunks():
		_rebuild(k)
		_record_setup_slice(started, "chunks")
		await get_tree().process_frame
		started = Time.get_ticks_usec()
	ready_for_play = true


## View-only ground detail (user 2026-11-08: "map çok boş, yollar çok düz"): grass tufts, tiny flowers and
## clover on open grass, tufts and pebbles along path edges, reeds on river banks. Deterministic per cell,
## never in map data/saves; registered as small decor so building a tower clears its cell like any clump.
const DETAIL_GRASS := [["deco_grass_tiny", 0.8, 1.25, 10], ["deco_flower_tiny_yellow", 1.0, 1.4, 3], ["deco_flower_tiny_white", 1.0, 1.4, 3],
	["deco_flower_clover_white", 0.38, 0.5, 1], ["deco_flower_clover_red", 0.38, 0.5, 1], ["deco_flower_clover_blue", 0.38, 0.5, 1]]
const N4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

func _detail(m: Dictionary) -> void:
	if OS.get_environment("RC_NO_DETAIL") != "": return     # perf probes: measure the bare terrain
	var kind := {}
	var level := {}
	for t in m.tiles + m.get("apron_tiles", []):
		var id := str(t.id)
		kind[t.cell] = "grass" if id.begins_with("grass") or id.begins_with("plateau_grass") else ("path" if id.begins_with("path") else ("river" if id.begins_with("river") else "other"))
		level[t.cell] = int(t.get("level", 0))
	var keep_out := {}
	var castle = m.get("castle", null)
	var anchors: Array = [castle] if castle is Vector2i else []
	for poi in m.get("pois", []): anchors.append(poi.cell)
	for a: Vector2i in anchors:
		for dy in range(-2, 3):
			for dx in range(-2, 3): keep_out[a + Vector2i(dx, dy)] = true
	var weights: Array = DETAIL_GRASS.map(func(d): return float(d[3]))
	var total: float = weights.reduce(func(a, b): return a + b, 0.0)
	for c: Vector2i in kind:
		if keep_out.has(c) or kind[c] in ["other", "river"]: continue
		var crowded := false
		for e in _cells.get(c, []):
			if (e[0] as String).begins_with("props/") and not e[2]: crowded = true   # a tree / rock already fills it
		if crowded: continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c.x, c.y, 5113])
		var items: Array = []
		if kind[c] == "grass":
			for i in rng.randi_range(1, 4):
				var r := rng.randf() * total
				var pick: Array = DETAIL_GRASS[0]
				for d: Array in DETAIL_GRASS:
					r -= float(d[3])
					if r <= 0.0: pick = d; break
				items.append([pick[0], Vector2(rng.randf_range(6, 44), rng.randf_range(6, 44)), rng.randf_range(pick[1], pick[2])])
			# now and then a bigger accent so open lawns are not empty
			var accent := rng.randf()
			if accent < 0.05: items.append(["deco_bush_single", Vector2(rng.randf_range(14, 36), rng.randf_range(14, 36)), rng.randf_range(0.6, 0.8)])
			elif accent < 0.08: items.append(["deco_stone_pair", Vector2(rng.randf_range(14, 36), rng.randf_range(14, 36)), rng.randf_range(0.5, 0.7)])
			elif accent < 0.095: items.append(["deco_log_short", Vector2(rng.randf_range(16, 34), rng.randf_range(16, 34)), rng.randf_range(0.6, 0.8)])
			for n: Vector2i in N4:
				if kind.get(c + n, "") == "river" and rng.randf() < 0.55:
					items.append(["deco_reeds", _edge_point(n, rng, 6.0), rng.randf_range(0.7, 1.0)])
		else:
			# path: soft grass creeping in from the verges, a few pebbles on the dirt
			for n: Vector2i in N4:
				if kind.get(c + n, "") == "grass" and rng.randf() < 0.7:
					items.append(["deco_grass_tiny", _edge_point(n, rng, 3.0), rng.randf_range(0.7, 1.05)])
			for i in rng.randi_range(0, 2):
				items.append(["deco_stone_pair", Vector2(rng.randf_range(10, 40), rng.randf_range(10, 40)), rng.randf_range(0.22, 0.32)])
		for it: Array in items:
			var p := {"cell": c, "anchor": Vector2i.ZERO, "foot": Vector2i.ONE, "center": it[1], "yaw": rng.randi_range(0, 3) * PI * 0.5, "scale": it[2], "level": level[c]}
			_add(c, "props/%s.glb" % it[0], WB.prop_xform(p), true)


## A tile-local point (voxels, 0..50) a few voxels inside the edge that faces neighbour `n`.
func _edge_point(n: Vector2i, rng: RandomNumberGenerator, inset: float) -> Vector2:
	var along := rng.randf_range(8, 42)
	# tile-local +x faces cell.x + 1 and tile-local +y faces cell.y + 1 (see WB.prop_position)
	if n.x != 0: return Vector2(50.0 - inset if n.x > 0 else inset, along)
	return Vector2(along, 50.0 - inset if n.y > 0 else inset)


func _add(c: Vector2i, rel: String, xf: Transform3D, small: bool) -> void:
	if not rel.begins_with("tiles/"): xf = VoxelSnap.xform(_footprint(rel), xf)   # quarter turns, voxel lattice
	if not _cells.has(c):
		_cells[c] = []
	_cells[c].append([rel, xf, small])
	if rel.begins_with("tiles/"): _geometry_dirty = true


func process_terrain() -> void:
	if not ready_for_play: return
	if not _vis.has_dirty_chunks("terrain"):
		return
	var todo := {}
	for k in _vis.take_dirty_chunks("terrain"):
		for dy in range(-1, 2):                # the fog border (tiles drawn under it) can cross chunk edges
			for dx in range(-1, 2):
				todo[k + Vector2i(dx, dy)] = true
	for k in todo:
		if _vis.chunk_rect(k).has_area():
			_rebuild(k)


## Camera compatibility hook. Decor visibility belongs only to fog and cell occupation.
func set_zoom(_ortho_size: float) -> void:
	pass


func remove_small(c: Vector2i) -> void:
	if _removed_small.has(c):
		return
	_removed_small[c] = true
	if ready_for_play:
		_rebuild(Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK))))


func _meshes(rel: String) -> Array:
	if _mesh_cache.has(rel):
		return _mesh_cache[rel]
	var out := []
	# The "_b" tiles only exist to make the checker; the map keeps their ids, the picture uses the base tile.
	var src := rel
	if rel.begins_with("tiles/") and rel.ends_with("_b.glb"):
		src = rel.trim_suffix("_b.glb") + ".glb"
	var proto := GLB.instance(src)
	for mi in proto.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != proto:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var mesh := (mi as MeshInstance3D).mesh
		var key := "%d|%d|" % [mesh.get_instance_id(), int(rel.begins_with("tiles/"))]
		out.append([mesh, xf, key + "0", key + "1"])
	proto.free()
	_mesh_cache[rel] = out
	return out


func _rebuild(k: Vector2i) -> void:
	if _geometry_dirty: _prepare_faces()
	if _mask_revision != _vis.revision:
		_draw_masks.clear()
		_mask_revision = _vis.revision
	var node: Node3D = _chunk_nodes.get(k)
	var batches: Dictionary = _chunk_batches.get(k, {})
	for batch: MultiMeshInstance3D in batches.values():
		if batch.multimesh.instance_count > 0:
			draw_calls -= 1
			instances -= batch.multimesh.instance_count
		batch.visible = false
	var area: Rect2i = _vis.chunk_rect(k)
	var shadows: Array[Transform3D] = []
	var groups := {}                     # "mesh id|tile|small" -> [mesh, Array[Transform3D], is_tile, is_small]
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if not _cells.has(c):
				continue
			var explored: bool = _vis.is_explored(c)
			if not explored and _vis.explored_neighbours(c) == 0:
				continue                         # deep fog: nothing at all
			for e in _cells[c]:
				if e[2] and _removed_small.has(c):
					continue
				var is_tile: bool = (e[0] as String).begins_with("tiles/")
				if not explored and not is_tile:
					continue                     # fog border: ground tile only, never props
				if e[2]: shadows.append(_shadow_xform(e[0], e[1]))
				for mx in _meshes(e[0]):
					# Diagnostic fixtures may inject the original [mesh, transform] pair.
					if mx.size() == 2:
						var prefix := "%d|%d|" % [(mx[0] as Mesh).get_instance_id(), int(is_tile)]
						mx.append(prefix + "0")
						mx.append(prefix + "1")
					var key: String = mx[3] if e[2] else mx[2]
					if not groups.has(key):
						groups[key] = [mx[0], [], is_tile, e[2], 31 if is_tile else 0, e[0]]
					# One shared mask for the existing batch: no extra variants/batches per tile.
					if is_tile: groups[key][4] &= _tile_mask(c)
					groups[key][1].append((e[1] as Transform3D) * (mx[1] as Transform3D))
	if groups.is_empty():
		for batch: MultiMeshInstance3D in batches.values():
			batch.multimesh.instance_count = 0
		_draw_shadows(k, node, shadows)
		return
	if node == null:
		node = Node3D.new()
		node.name = "Terrain_%d_%d" % [k.x, k.y]
		add_child(node)
		_chunk_nodes[k] = node
		_chunk_batches[k] = batches
	for key in groups:
		var g: Array = groups[key]
		var mmi: MultiMeshInstance3D = batches.get(key)
		if mmi == null:
			mmi = MultiMeshInstance3D.new()
			mmi.multimesh = MultiMesh.new()
			mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mmi.multimesh.mesh = g[0]
			mmi.set_meta("tile", g[2])
			if g[2]:
				mmi.set_meta("source_mesh", g[0])
				if GROUND_MAT == null:
					GROUND_MAT = ShaderMaterial.new()
					GROUND_MAT.shader = load("res://shaders/ground_tiles.gdshader")
				mmi.material_override = GROUND_MAT
			else:
				mmi.material_override = _prop_material(str(g[5]))
			if g[2] or g[3]:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if g[3]:
				mmi.add_to_group("terrain_small")
			node.add_child(mmi)
			batches[key] = mmi
		var mm := mmi.multimesh
		var draw_mesh: Mesh = _faces.variant(g[0], g[4]) if g[2] else g[0]
		if mm.mesh != draw_mesh: mm.mesh = draw_mesh
		if g[2]: mmi.set_meta("face_mask", g[4])
		mm.instance_count = g[1].size()
		var buf := PackedFloat32Array()         # one upload (row-major 3×4 per instance) instead of N calls
		buf.resize(g[1].size() * 12)
		var j := 0
		for xf: Transform3D in g[1]:
			var bs := xf.basis
			buf[j] = bs.x.x; buf[j + 1] = bs.y.x; buf[j + 2] = bs.z.x; buf[j + 3] = xf.origin.x
			buf[j + 4] = bs.x.y; buf[j + 5] = bs.y.y; buf[j + 6] = bs.z.y; buf[j + 7] = xf.origin.y
			buf[j + 8] = bs.x.z; buf[j + 9] = bs.y.z; buf[j + 10] = bs.z.z; buf[j + 11] = xf.origin.z
			j += 12
		mm.buffer = buf
		mmi.visible = true
		draw_calls += 1
		instances += g[1].size()
	for key in batches:
		if not groups.has(key):
			(batches[key] as MultiMeshInstance3D).multimesh.instance_count = 0
	_draw_shadows(k, node, shadows)


## Static props, trees (slow, small bend) and soft plants (grass, flowers, reeds, bushes: more bend) share one shader.
static func _prop_material(rel: String) -> ShaderMaterial:
	var kind := "static"
	if rel.contains("deco_tree"): kind = "tree"
	elif rel.contains("grass") or rel.contains("flower") or rel.contains("reeds") or rel.contains("bush"): kind = "plant"
	if PROP_MAT == null:
		for k: String in ["static", "tree", "plant"]:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/ground_tiles.gdshader")
			m.set_shader_parameter("all_faces", true)
			m.set_shader_parameter("saturation", 0.95)
			m.set_shader_parameter("value", 0.98)
			m.set_shader_parameter("sway", {"static": 0.0, "tree": 0.022, "plant": 0.09}[k])
			match k:
				"static": PROP_MAT = m
				"tree": TREE_MAT = m
				"plant": PLANT_MAT = m
	return {"static": PROP_MAT, "tree": TREE_MAT, "plant": PLANT_MAT}[kind]


## Ground footprint of a prop: its meshes' bounds in model space (x/z extent, base height), cached per GLB.
func _footprint(rel: String) -> AABB:
	if _footprints.has(rel): return _footprints[rel]
	var box := AABB()
	var first := true
	for mx in _meshes(rel):
		var b: AABB = (mx[1] as Transform3D) * (mx[0] as Mesh).get_aabb()
		box = b if first else box.merge(b)
		first = false
	_footprints[rel] = box
	return box


func _shadow_xform(rel: String, xf: Transform3D) -> Transform3D:
	var box := _footprint(rel)
	var c := box.get_center()
	# the decal sits a hair above the prop's own base (props stand on the tile surface, not at y = 0)
	var at := xf * Vector3(c.x, box.position.y, c.z)
	var size := Vector2(maxf(box.size.x, 0.08), maxf(box.size.z, 0.08)) * 2.1
	var b := xf.basis * Basis.from_scale(Vector3(size.x, 1.0, size.y))
	return Transform3D(b, at + Vector3(0.0, 0.01, 0.0))


## Contact shadows live in their own batch per chunk and are not counted in draw_calls/instances (geometry stats).
func _draw_shadows(k: Vector2i, node: Node3D, shadows: Array[Transform3D]) -> void:
	var mmi: MultiMeshInstance3D = _chunk_decals.get(k)
	if shadows.is_empty():
		if mmi != null: mmi.multimesh.instance_count = 0
		return
	if node == null: return
	if mmi == null:
		if SHADOW_MAT == null:
			SHADOW_MAT = ShaderMaterial.new()
			SHADOW_MAT.shader = load("res://shaders/contact_shadow.gdshader")
			SHADOW_MESH = PlaneMesh.new()
			SHADOW_MESH.size = Vector2.ONE
		mmi = MultiMeshInstance3D.new()
		mmi.name = "ContactShadows"
		mmi.set_meta("decal", true)
		mmi.set_meta("tile", false)
		mmi.multimesh = MultiMesh.new()
		mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mmi.multimesh.mesh = SHADOW_MESH
		mmi.material_override = SHADOW_MAT
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mmi)
		_chunk_decals[k] = mmi
	mmi.multimesh.instance_count = shadows.size()
	for i in shadows.size():
		mmi.multimesh.set_instance_transform(i, shadows[i])


## Certify touching full-width boundary quads once, from mesh data. AABB overlap alone
## is insufficient (stairs, bridge posts and river banks can have visible holes).
func _begin_faces() -> void:
	_tile_geometry.clear()
	_face_masks.clear()
	_draw_masks.clear()


func _prepare_cell(c: Vector2i) -> void:
	var tiles := []
	for e in _cells[c]:
		if (e[0] as String).begins_with("tiles/"): tiles.append(e)
	if tiles.size() != 1: return
	var parts := _meshes(tiles[0][0])
	if parts.size() != 1: return
	var xf: Transform3D = tiles[0][1] * parts[0][1]
	if not xf.basis.y.is_equal_approx(Vector3.UP): return
	if absf(xf.basis.determinant() - 1.0) > Faces.EPS or not xf.basis.is_equal_approx(xf.basis.orthonormalized()): return
	if Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(c.x * 2.0, -c.y * 2.0)) > Faces.EPS: return
	var local_xf := Transform3D(xf.basis, Vector3(0.0, xf.origin.y, 0.0))
	_tile_geometry[c] = [parts[0][0], xf, _faces.profile(parts[0][0], local_xf)]


func _prepare_mask(c: Vector2i) -> void:
	var p: Dictionary = _tile_geometry[c][2]
	var mask: int = p.bottom
	for d in 4:
		var wd: int = p.world_sides[d]
		if wd < 0: continue
		var neighbour: Array = _tile_geometry.get(c + Faces.DIRS[wd], [])
		if not neighbour.is_empty(): mask |= _faces.coverage(p, neighbour[2]) & (1 << d)
	_face_masks[c] = mask


func _prepare_faces() -> void:
	var start := Time.get_ticks_usec()
	_warm_catalog()
	_begin_faces()
	for c in _cells: _prepare_cell(c)
	for c in _tile_geometry: _prepare_mask(c)
	_geometry_dirty = false
	face_prepare_ms = (Time.get_ticks_usec() - start) / 1000.0
	max_face_slice_ms = face_prepare_ms


## A later map can introduce a tile/prop absent from the boot seed. Resolve the
## finite shipped catalog during synchronous boot, so a first GLB decode or face
## scan cannot become an indivisible transition slice. No scene instances survive
## here beyond the existing GLB prototypes and shared mesh resources.
func _warm_catalog() -> void:
	if _catalog_prepared: return
	for folder in ["tiles", "props"]:
		for file in DirAccess.get_files_at(ProjectSettings.globalize_path("res://assets/" + folder)):
			if not file.ends_with(".glb"): continue
			var parts := _meshes(folder + "/" + file)
			if folder != "tiles" or parts.size() != 1: continue
			for turn in 4:
				var xf: Transform3D = Transform3D(Basis(Vector3.UP, turn * PI * 0.5), Vector3.ZERO) * parts[0][1]
				xf.origin.x = 0.0
				xf.origin.z = 0.0
				_faces.profile(parts[0][0], xf)
	_catalog_prepared = true


func _prepare_faces_staged() -> void:
	var started := Time.get_ticks_usec()
	_begin_faces()
	var count := 0
	for c in _cells:
		_prepare_cell(c)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_face_slice(started)
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	for c in _tile_geometry:
		_prepare_mask(c)
		count += 1
		if count % 8 == 0 and Time.get_ticks_usec() - started >= SETUP_BUDGET_US:
			_record_face_slice(started)
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	_geometry_dirty = false
	_record_face_slice(started)
	await get_tree().process_frame


func _record_face_slice(started: int) -> void:
	var ms := (Time.get_ticks_usec() - started) / 1000.0
	face_prepare_ms += ms
	max_face_slice_ms = maxf(max_face_slice_ms, ms)
	_record_setup_slice(started, "faces")


func _record_setup_slice(started: int, phase: String) -> void:
	var ms := (Time.get_ticks_usec() - started) / 1000.0
	max_setup_slice_ms = maxf(max_setup_slice_ms, ms)
	setup_slice_max_ms[phase] = maxf(float(setup_slice_max_ms.get(phase, 0.0)), ms)


func _world_side(xf: Transform3D, local_side: int) -> int:
	var normal: Vector3 = xf.basis * Faces.NORMALS[local_side]
	for d in 4:
		if normal.distance_to(Faces.NORMALS[d]) <= Faces.EPS: return d
	return -1


func _tile_mask(c: Vector2i) -> int:
	if _draw_masks.has(c): return _draw_masks[c]
	var mask: int = _face_masks.get(c, 0)
	if _vis.explored_count != _vis.rect.get_area():
		for d in 4:
			if not mask & (1 << d): continue
			var nc: Vector2i = c + Faces.DIRS[_tile_geometry[c][2].world_sides[d]]
			if not _vis.is_explored(nc) and _vis.explored_neighbours(nc) == 0:
				mask &= ~(1 << d)
	_draw_masks[c] = mask
	return mask
