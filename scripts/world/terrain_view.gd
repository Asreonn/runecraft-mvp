extends Node3D
## Large-world terrain: tiles and props of the map AND the apron, drawn as MultiMeshes per 16×16 chunk.
## Only EXPLORED cells are drawn, plus the GROUND TILES (no props) of the fog border cells, so the gaps between
## the moving border blocks show ground instead of a void (user request). Deeper unexplored ground, path, rivers
## and every prop of an unexplored cell are not in the scene at all. Explored chunks rebuild when the
## visibility layer reports them dirty (consumer "terrain"). Small props of a cell can be removed (building).

const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const WB := preload("res://scripts/world/grid_coords.gd")
const MapGen := preload("res://scripts/map_gen.gd")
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
var _removed_large: Dictionary = {}    # cell -> true (VN3: structures clear the big decor around them)
var draw_calls := 0                    # MultiMeshInstances alive (perf reports)
var instances := 0


func setup(m: Dictionary, vis: RefCounted) -> void:
	_vis = vis
	if GROUND_MAT == null:
		GROUND_MAT = ShaderMaterial.new()
		GROUND_MAT.shader = load("res://shaders/ground_tiles.gdshader")
	var piers := PackedVector4Array()
	for b in m.get("bridges", [m.get("bridge")]):
		if b is Vector2i and piers.size() < 8: piers.append(Vector4(b.x * 2.0, -b.y * 2.0, 0.0, 0.0))
	piers.resize(8)
	GROUND_MAT.set_shader_parameter("bridges", piers)
	GROUND_MAT.set_shader_parameter("bridge_count", mini(8, m.get("bridges", [m.get("bridge")]).filter(func(b): return b is Vector2i).size()))
	_cells.clear()
	_removed_small.clear()
	_removed_large.clear()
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

## View-only ground detail (no map data, no save). v2 composition (TODO BE, user 2026-11-09): small things gather in
## patches of one shared field (MapGen.patch_value) and the lawn between them stays open on purpose (G06/G12); a patch
## is one kind of flower among tufts; stones, bushes and logs come in their own sparser groups; reeds and bank stones
## only at some stretches of the river (G03); the road verge gets sparse grass and the odd pebble, never covering the
## dirt (G07); each discovery structure gets two or three objects of its own around it (G09).
const POI_DRESSING := {
	"altar": ["deco_stone_pair", "deco_stone_cube", "deco_flower_clover_white"],
	"runestone": ["deco_stone_pair", "deco_flower_clover_blue", "deco_stone_cube"],
	"cave": ["deco_rock_block_c", "deco_bush_single", "deco_stone_pair"],
	"caravan": ["deco_crate", "deco_log_short", "deco_crate"],
	"tribe": ["deco_log_short", "deco_crate", "deco_bush_single"],
}
const FLORA := ["deco_flower_tiny_yellow", "deco_flower_tiny_white", "deco_flower_clover_white",
	"deco_flower_clover_red", "deco_flower_clover_blue", "deco_flower_tiny_yellow"]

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
	var salt := hash(castle) if castle is Vector2i else 0
	var anchors: Array = [castle] if castle is Vector2i else []
	for poi in m.get("pois", []): anchors.append(poi.cell)
	for a: Vector2i in anchors:
		for dy in range(-2, 3):
			for dx in range(-2, 3): keep_out[a + Vector2i(dx, dy)] = true
	var scale_of := {}
	for d: Array in DETAIL_GRASS: scale_of[d[0]] = [float(d[1]), float(d[2])]
	for c: Vector2i in kind:
		if keep_out.has(c) or kind[c] in ["other", "river"]: continue
		var crowded := false
		for e in _cells.get(c, []):
			if (e[0] as String).begins_with("props/") and not e[2]: crowded = true   # a tree / rock already fills it
		if crowded: continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([c.x, c.y, 5113])
		var pv := MapGen.patch_value(salt, c)
		var av := MapGen.patch_value(salt + 1, c, 7.0)
		var items: Array = []
		var spot := func(lo: float, hi: float) -> Vector2: return Vector2(rng.randf_range(lo, hi), rng.randf_range(lo, hi))
		if kind[c] == "grass":
			var n := 0
			if pv >= 0.62: n = 3 + mini(3, int((pv - 0.62) * 14.0))
			elif pv >= 0.45: n = rng.randi_range(0, 2)
			elif rng.randf() < 0.08: n = 1
			var flower: String = FLORA[posmod(hash([salt, floori(c.x / 6.0), floori(c.y / 6.0)]), FLORA.size())]
			# a patch huddles toward one point of the cell instead of spreading evenly over it
			var heart: Vector2 = spot.call(14.0, 36.0)
			for i in n:
				var id := flower if pv >= 0.62 and rng.randf() < 0.65 else "deco_grass_tiny"
				var at: Vector2 = (heart + Vector2(rng.randf_range(-11, 11), rng.randf_range(-11, 11))).clamp(Vector2(5, 5), Vector2(45, 45))
				items.append([id, at, rng.randf_range(scale_of[id][0], scale_of[id][1])])
			if av > 0.8 and rng.randf() < 0.75:
				var group := posmod(hash([salt, floori(c.x / 9.0), floori(c.y / 9.0), 3]), 3)
				var accent: String = ["deco_stone_pair", "deco_bush_single", "deco_bush_single"][group]
				if rng.randf() < 0.12: accent = "deco_log_short"
				items.append([accent, spot.call(14.0, 36.0), rng.randf_range(0.55, 0.8)])
			for nb: Vector2i in N4:
				if kind.get(c + nb, "") != "river": continue
				if rng.randf() < (0.75 if pv > 0.55 else 0.06):
					items.append(["deco_reeds", _edge_point(nb, rng, 6.0), rng.randf_range(0.7, 1.0)])
				if av > 0.66 and rng.randf() < 0.35:
					items.append(["deco_stone_pair", _edge_point(nb, rng, 7.0), rng.randf_range(0.45, 0.65)])
		else:
			# path: sparse grass creeping in from the verges, the odd pebble; the dirt stays readable
			for nb: Vector2i in N4:
				if kind.get(c + nb, "") == "grass" and rng.randf() < (0.55 if pv > 0.5 else 0.12):
					items.append(["deco_grass_tiny", _edge_point(nb, rng, 3.0), rng.randf_range(0.7, 1.0)])
			if rng.randf() < 0.3:
				items.append(["deco_stone_pair", spot.call(10.0, 40.0), rng.randf_range(0.22, 0.3)])
		for it: Array in items:
			var p := {"cell": c, "anchor": Vector2i.ZERO, "foot": Vector2i.ONE, "center": it[1], "yaw": rng.randi_range(0, 3) * PI * 0.5, "scale": it[2], "level": level[c]}
			_add(c, "props/%s.glb" % it[0], WB.prop_xform(p), true)
	_poi_dressing(m, kind, level, salt)


## G09: two or three objects of the structure's own kind on free grass cells touching it, near the shared edge.
func _poi_dressing(m: Dictionary, kind: Dictionary, level: Dictionary, salt: int) -> void:
	for poi in m.get("pois", []):
		var ids: Array = POI_DRESSING.get(str(poi.kind), [])
		if ids.is_empty(): continue
		var cells: Array = poi.get("cells", [poi.cell])
		var own := {}
		for c in cells: own[c] = true
		var ring: Array = []
		for c: Vector2i in cells:
			for nb: Vector2i in N4:
				var o: Vector2i = c + nb
				if own.has(o) or kind.get(o, "") != "grass" or ring.any(func(r): return r[0] == o): continue
				var busy := false
				for e in _cells.get(o, []):
					if (e[0] as String).begins_with("props/") and not e[2]: busy = true
				if not busy: ring.append([o, -nb])
		ring.sort_custom(func(a, b): return a[0] < b[0])
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([salt, str(poi.id), 9001])
		for i in mini(ids.size(), maxi(2, ring.size() / 3)):
			if ring.is_empty(): break
			var r: Array = ring.pop_at(rng.randi_range(0, ring.size() - 1))
			var p := {"cell": r[0], "anchor": Vector2i.ZERO, "foot": Vector2i.ONE, "center": _edge_point(r[1], rng, 12.0),
				"yaw": rng.randi_range(0, 3) * PI * 0.5, "scale": rng.randf_range(0.6, 0.85), "level": level.get(r[0], 0)}
			_add(r[0], "props/%s.glb" % ids[i], WB.prop_xform(p), true)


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


## VN3 (user 2026-11-19: structures must never touch decoration): remove every decor model (large too, never the
## ground tile) on cell `c`. Used for the cells around a structure / camp piece / merchant stall.
func clear_decor(c: Vector2i) -> void:
	if _removed_large.has(c) and _removed_small.has(c):
		return
	_removed_large[c] = true
	_removed_small[c] = true
	if ready_for_play:
		_rebuild(Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK))))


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
				if not e[2] and _removed_large.has(c) and not (e[0] as String).begins_with("tiles/"):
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
		for file in DirAccess.get_files_at("res://assets/" + folder):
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
