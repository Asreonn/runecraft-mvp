extends Node3D
## Large-world terrain: tiles and props of the map AND the apron, drawn as MultiMeshes per 16×16 chunk.
## Only EXPLORED cells are drawn, plus the GROUND TILES (no props) of the fog border cells, so the gaps between
## the moving border blocks show ground instead of a void (user request). Deeper unexplored ground, path, rivers
## and every prop of an unexplored cell are not in the scene at all. Explored chunks rebuild when the
## visibility layer reports them dirty (consumer "terrain"). Small props of a cell can be removed (building).

const GLB := preload("res://scripts/glb.gd")
const WB := preload("res://scripts/world_builder.gd")
const CHUNK := 16

var ready_for_play: bool = false
var max_setup_slice_ms: float = 0.0
var _vis: RefCounted
var _cells: Dictionary = {}            # cell -> Array of [rel, Transform3D, small: bool]
var _mesh_cache: Dictionary = {}       # rel -> Array of [Mesh, local Transform3D]
var _chunk_nodes: Dictionary = {}      # chunk -> Node3D
var _chunk_batches: Dictionary = {}    # chunk -> mesh key -> persistent batch
var _removed_small: Dictionary = {}    # cell -> true
var draw_calls := 0                    # MultiMeshInstances alive (perf reports)
var instances := 0
var small_visible := true              # small props (grass, flowers, stones) are hidden when zoomed far out
const SMALL_HIDE_ZOOM := 26.0          # camera ortho size above which small props are hidden


func setup(m: Dictionary, vis: RefCounted) -> void:
	_vis = vis
	_cells.clear()
	_removed_small.clear()
	# Retire old map chunks synchronously from the tree before names/groups are reused.
	for node in _chunk_nodes.values():
		remove_child(node)
		node.free()
	_chunk_nodes.clear()
	_chunk_batches.clear()
	draw_calls = 0
	instances = 0
	ready_for_play = false
	if bool(m.get("_staged_terrain", false)):
		_populate_staged.call_deferred(m)
		return
	for t in m.tiles + m.get("apron_tiles", []):
		_add(t.cell, "tiles/%s.glb" % t.id, Transform3D(Basis(Vector3.UP, t.rot * PI * 0.5), WB.cell_to_world(t.cell)), false)
	for p in m.props + m.get("apron_props", []):
		_add(p.cell, "props/%s.glb" % p.id, Transform3D(Basis(Vector3.UP, p.rot * PI * 0.5), WB.prop_position(p)), not p.large)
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
		if count % 512 == 0:
			max_setup_slice_ms = maxf(max_setup_slice_ms, (Time.get_ticks_usec() - started) / 1000.0)
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	for p in m.props + m.get("apron_props", []):
		_add(p.cell, "props/%s.glb" % p.id, Transform3D(Basis(Vector3.UP, p.rot * PI * 0.5), WB.prop_position(p)), not p.large)
		count += 1
		if count % 512 == 0:
			max_setup_slice_ms = maxf(max_setup_slice_ms, (Time.get_ticks_usec() - started) / 1000.0)
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	_vis.take_dirty_chunks("terrain")
	for k in _vis.chunks():
		_rebuild(k)
		max_setup_slice_ms = maxf(max_setup_slice_ms, (Time.get_ticks_usec() - started) / 1000.0)
		await get_tree().process_frame
		started = Time.get_ticks_usec()
	ready_for_play = true


func _add(c: Vector2i, rel: String, xf: Transform3D, small: bool) -> void:
	if not _cells.has(c):
		_cells[c] = []
	_cells[c].append([rel, xf, small])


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


## Level of detail for the orthographic camera (its distance never changes, its size does).
func set_zoom(ortho_size: float) -> void:
	var want := ortho_size <= SMALL_HIDE_ZOOM
	if want == small_visible:
		return
	small_visible = want
	for n in get_tree().get_nodes_in_group("terrain_small"):
		(n as Node3D).visible = want


func remove_small(c: Vector2i) -> void:
	if _removed_small.has(c):
		return
	_removed_small[c] = true
	_rebuild(Vector2i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK))))


func _meshes(rel: String) -> Array:
	if _mesh_cache.has(rel):
		return _mesh_cache[rel]
	var out := []
	var proto := GLB.instance(rel)
	for mi in proto.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != proto:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		out.append([(mi as MeshInstance3D).mesh, xf])
	proto.free()
	_mesh_cache[rel] = out
	return out


func _rebuild(k: Vector2i) -> void:
	var node: Node3D = _chunk_nodes.get(k)
	var batches: Dictionary = _chunk_batches.get(k, {})
	for batch: MultiMeshInstance3D in batches.values():
		if batch.multimesh.instance_count > 0:
			draw_calls -= 1
			instances -= batch.multimesh.instance_count
		batch.visible = false
	var area: Rect2i = _vis.chunk_rect(k)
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
				for mx in _meshes(e[0]):
					var key := "%d|%d|%d" % [(mx[0] as Mesh).get_instance_id(), int(is_tile), int(e[2])]
					if not groups.has(key):
						groups[key] = [mx[0], [], is_tile, e[2]]
					groups[key][1].append((e[1] as Transform3D) * (mx[1] as Transform3D))
	if groups.is_empty():
		for batch: MultiMeshInstance3D in batches.values():
			batch.multimesh.instance_count = 0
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
			if g[2] or g[3]:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if g[3]:
				mmi.add_to_group("terrain_small")
			node.add_child(mmi)
			batches[key] = mmi
		var mm := mmi.multimesh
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
		mmi.visible = small_visible if g[3] else true
		draw_calls += 1
		instances += g[1].size()
	for key in batches:
		if not groups.has(key):
			(batches[key] as MultiMeshInstance3D).multimesh.instance_count = 0
