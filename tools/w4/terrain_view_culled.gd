extends "res://scripts/world/terrain_view.gd"
## TODO W4 PROTOTYPE (isolated, not used by the game): the same chunked MultiMesh terrain, but tile meshes lose faces
## nobody can see. Every tile drops its bottom face (the fixed 45° camera never looks up at it). A tile whose four
## neighbours are drawn and cover its whole height on every side ("interior") also drops its four outer side walls.
## Edge tiles (map / apron edge, fog border, lower neighbours: plateau walls, river banks, bridges) keep their sides.
## Two mesh variants per tile model -> at most twice the tile batches per chunk.

const EPS := 0.005

var _variant_cache: Dictionary = {}    # "<mesh id>|<kind>" -> Mesh
var _tris: Dictionary = {}             # mesh id -> triangle count (cached: counting reads the arrays)
var _yr: Dictionary = {}               # cell -> Vector2(min y, max y) of its single tile in world space, or null
var culled_tris := 0                   # triangles removed from the drawn tiles (all chunks, last rebuild of each)
var interior_tiles := 0
var edge_tiles := 0


func setup(m: Dictionary, vis: RefCounted) -> void:
	_yr.clear()
	super.setup(m, vis)


## World-space height range of the cell's tile; null when the cell has no tile or several tile meshes.
func _range(c: Vector2i):
	if _yr.has(c):
		return _yr[c]
	var r = null
	var tiles: Array = []
	for e in _cells.get(c, []):
		if (e[0] as String).begins_with("tiles/"):
			tiles.append(e)
	if tiles.size() == 1:
		var ms := _meshes(tiles[0][0])
		if ms.size() == 1:
			var ab: AABB = ((tiles[0][1] as Transform3D) * (ms[0][1] as Transform3D)) * (ms[0][0] as Mesh).get_aabb()
			r = Vector2(ab.position.y, ab.end.y)
	_yr[c] = r
	return r


func _drawn(c: Vector2i) -> bool:
	return _cells.has(c) and (_vis.is_explored(c) or _vis.explored_neighbours(c) > 0)


func _interior(c: Vector2i) -> bool:
	var me = _range(c)
	if me == null:
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + d
		if not _drawn(n):
			return false
		var r = _range(n)
		if r == null or r.x > me.x + EPS or r.y < me.y - EPS:
			return false
	return true


## kind "nobottom": drop downward faces on the mesh's lowest plane. kind "interior": also drop faces on the four
## outer side planes of the mesh's bounding box (they touch the neighbour tiles).
func _variant(mesh: Mesh, kind: String) -> Mesh:
	var key := "%d|%s" % [mesh.get_instance_id(), kind]
	if _variant_cache.has(key):
		return _variant_cache[key]
	var ab := mesh.get_aabb()
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null:
			idx = PackedInt32Array(range(v.size()))
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var a: int = idx[t]
			var b: int = idx[t + 1]
			var cc: int = idx[t + 2]
			var nn: Vector3 = (n[a] + n[b] + n[cc]) / 3.0
			var bottom := nn.y < -0.9 and maxf(v[a].y, maxf(v[b].y, v[cc].y)) <= ab.position.y + EPS
			var side := false
			if kind == "interior":
				for ax in [0, 2]:
					for lim in [ab.position[ax], ab.end[ax]]:
						if absf(nn[ax]) > 0.9 and absf(v[a][ax] - lim) < EPS and absf(v[b][ax] - lim) < EPS and absf(v[cc][ax] - lim) < EPS:
							side = true
			if bottom or side:
				continue
			keep.append_array([a, b, cc])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_variant_cache[key] = out
	return out


func _tc(mesh: Mesh) -> int:
	var id := mesh.get_instance_id()
	if not _tris.has(id):
		_tris[id] = tri_count(mesh)
	return _tris[id]


static func tri_count(mesh: Mesh) -> int:
	var t := 0
	for s in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		t += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arr[Mesh.ARRAY_INDEX] != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t


## Same as the parent _rebuild, except that tile instances use a culled variant of their mesh.
func _rebuild(k: Vector2i) -> void:
	var node: Node3D = _chunk_nodes.get(k)
	var batches: Dictionary = _chunk_batches.get(k, {})
	for batch: MultiMeshInstance3D in batches.values():
		if batch.multimesh.instance_count > 0:
			draw_calls -= 1
			instances -= batch.multimesh.instance_count
		batch.visible = false
	var area: Rect2i = _vis.chunk_rect(k)
	var groups := {}
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := Vector2i(x, y)
			if not _cells.has(c):
				continue
			var explored: bool = _vis.is_explored(c)
			if not explored and _vis.explored_neighbours(c) == 0:
				continue
			for e in _cells[c]:
				if e[2] and _removed_small.has(c):
					continue
				var is_tile: bool = (e[0] as String).begins_with("tiles/")
				if not explored and not is_tile:
					continue
				var kind := ""
				if is_tile:
					kind = "interior" if _interior(c) else "nobottom"
					if kind == "interior":
						interior_tiles += 1
					else:
						edge_tiles += 1
				for mx in _meshes(e[0]):
					var mesh: Mesh = mx[0]
					if kind != "":
						var vm := _variant(mesh, kind)
						culled_tris += _tc(mesh) - _tc(vm)
						mesh = vm
					var key := "%d|%d|%d" % [mesh.get_instance_id(), int(is_tile), int(e[2])]
					if not groups.has(key):
						groups[key] = [mesh, [], is_tile, e[2]]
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
		var buf := PackedFloat32Array()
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
