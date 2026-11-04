extends SceneTree
## Greedy re-mesh of the voxel GLBs. The exporter wrote one quad per voxel face (a plain grass tile had 11 600
## triangles). Every surface here is one flat material colour, so coplanar faces with the same normal can merge
## into rectangles without changing a single pixel of colour or lighting.
##   godot --headless --path . --script res://tools/optimize_meshes.gd [-- --only tiles/grass.glb]
## Optional --source-root / --out-root keep new versioned batches separate from
## historical inputs and exports (defaults preserve the original invocation).
## Reads the untouched high-poly originals from production/mesh_originals/<dir>/ and writes res://assets/<dir>/.
## A surface that is not a clean axis-aligned voxel surface is copied unchanged (reported as "kept").

const DIRS := ["tiles", "props", "units", "runes", "summons"]
var src_root := ""
var report := []
var dst_root := ""
var best_cover := false


func _initialize() -> void:
	src_root = ProjectSettings.globalize_path("res://").path_join("production/mesh_originals")
	dst_root = ProjectSettings.globalize_path("res://assets")
	var only := ""
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--only" and i + 1 < a.size():
			only = a[i + 1]
	for i in a.size():
		if a[i] == "--best-cover":
			best_cover = true
		if a[i] == "--source-root" and i + 1 < a.size():
			src_root = ProjectSettings.globalize_path(a[i + 1])
		if a[i] == "--out-root" and i + 1 < a.size():
			dst_root = ProjectSettings.globalize_path(a[i + 1])
	var before := 0
	var after := 0
	for dir in DIRS:
		if not DirAccess.dir_exists_absolute(src_root.path_join(dir)):
			continue
		for f in DirAccess.get_files_at(src_root.path_join(dir)):
			if not f.ends_with(".glb"):
				continue
			var rel: String = dir + "/" + f
			if only != "" and rel != only:
				continue
			var r := _optimize(rel)
			before += r[0]
			after += r[1]
			print("%-48s %7d -> %6d tris, 1 surface%s" % [rel, r[0], r[1], "" if r[2] == 0 else "  (%d surfaces not re-meshed)" % r[2]])
	print("TOTAL %d -> %d tris" % [before, after])
	quit(0)


func _optimize(rel: String) -> Array:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(src_root.path_join(rel), st) != OK:
		push_error("load failed " + rel)
		return [0, 0, 0]
	var scene: Node = doc.generate_scene(st)
	var tri := [0, 0, 0]
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		var parts := []                       # [arrays, sRGB albedo]
		for s in m.get_surface_count():
			var arrays: Array = m.surface_get_arrays(s)
			var n_in := _tri_count(arrays)
			var merged = remesh(arrays, best_cover)
			if merged == null:
				merged = arrays
				tri[2] += 1
			var mat = m.surface_get_material(s)
			parts.append([merged, mat.albedo_color if mat is BaseMaterial3D else Color.WHITE])
			tri[0] += n_in
			tri[1] += _tri_count(merged)
		mi.mesh = one_surface(parts)
	var wdoc := GLTFDocument.new()
	var wst := GLTFState.new()
	wdoc.append_from_scene(scene, wst)
	var dst := dst_root.path_join(rel)
	DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
	if wdoc.write_to_filesystem(wst, dst) != OK:
		push_error("write failed " + dst)
	scene.free()
	return tri


## Every material of these GLBs is the same (roughness 0.9, no emission, no texture) except its colour, so all
## surfaces of a mesh merge into ONE surface: the colour moves into the vertex colour (sRGB, like albedo_color).
## One draw call per mesh instead of one per colour (a G5 rune had 14, a tree 3).
static func one_surface(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for p in parts:
		var a: Array = p[0]
		var base := v.size()
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		v.append_array(pv)
		n.append_array(a[Mesh.ARRAY_NORMAL])
		var col: Color = p[1]
		for _i in pv.size():
			c.append(col)
		var pi = a[Mesh.ARRAY_INDEX]
		if pi == null:
			pi = PackedInt32Array(range(pv.size()))
		for k in pi:
			idx.append(base + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, shared_material())
	return out


static func shared_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	m.metallic = 0.0
	return m


func _tri_count(arrays: Array) -> int:
	var idx = arrays[Mesh.ARRAY_INDEX]
	return (idx.size() if idx != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3


## Per-axis voxel grid of a surface: [origin, unit] or null when the vertices are not on one regular grid.
static func _grid(verts: PackedVector3Array, axis: int):
	var vals := {}
	for v in verts:
		vals[snappedf(v[axis], 0.00001)] = true
	var ks: Array = vals.keys()
	ks.sort()
	var unit := INF
	for i in range(1, ks.size()):
		unit = minf(unit, ks[i] - ks[i - 1])
	if ks.size() < 2:
		return [ks[0] if ks.size() > 0 else 0.0, 1.0]
	if unit < 0.004:
		return null
	var span: float = ks[ks.size() - 1] - ks[0]
	unit = span / maxf(1.0, roundf(span / unit))         # the exporter's float noise: fit the unit to the span
	for k in ks:
		var q: float = (k - ks[0]) / unit
		if absf(q - roundf(q)) > 0.02:
			return null
	return [ks[0], unit]


## Merge one flat-colour surface. Returns new surface arrays, or null to keep the original.
static func remesh(arrays: Array, choose_best_cover := false):
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms = arrays[Mesh.ARRAY_NORMAL]
	if arrays[Mesh.ARRAY_COLOR] != null or arrays[Mesh.ARRAY_TEX_UV] != null or norms == null or verts.size() < 3:
		return null
	var idx = arrays[Mesh.ARRAY_INDEX]
	if idx == null:
		idx = PackedInt32Array(range(verts.size()))
	var grid := []
	for ax in 3:
		var g = _grid(verts, ax)
		if g == null:
			return null
		grid.append(g)
	var q := []                                   # integer grid coordinates per vertex
	q.resize(verts.size())
	for i in verts.size():
		var v := verts[i]
		q[i] = Vector3i(roundi((v.x - grid[0][0]) / grid[0][1]), roundi((v.y - grid[1][0]) / grid[1][1]), roundi((v.z - grid[2][0]) / grid[2][1]))
	var planes := {}                              # Vector3i(axis, dir, plane) -> {Vector2i cell: true}
	var wind := 0                                 # +1 / -1: geometric normal vs. stored normal (constant per mesh)
	for t in range(0, idx.size(), 3):
		var ia: int = idx[t]
		var ib: int = idx[t + 1]
		var ic: int = idx[t + 2]
		var a: Vector3i = q[ia]
		var b: Vector3i = q[ib]
		var c: Vector3i = q[ic]
		var cr := Vector3(b - a).cross(Vector3(c - a))
		if cr.length_squared() == 0.0:
			continue
		var ax := 0
		for k in 3:
			if absf(cr[k]) > absf(cr[ax]):
				ax = k
		if absf(cr[(ax + 1) % 3]) > 0.0 or absf(cr[(ax + 2) % 3]) > 0.0 or a[ax] != b[ax] or a[ax] != c[ax]:
			return null                           # not axis-aligned
		var nrm: Vector3 = norms[ia]
		var dir := 1 if nrm[ax] > 0.0 else -1
		var w := (1 if cr[ax] > 0.0 else -1) * dir
		if wind == 0:
			wind = w
		elif w != wind:
			return null
		var u := (ax + 1) % 3
		var vv := (ax + 2) % 3
		var p := [Vector2(a[u], a[vv]), Vector2(b[u], b[vv]), Vector2(c[u], c[vv])]
		var key := Vector3i(ax, dir, a[ax])
		if not planes.has(key):
			planes[key] = {}
		var cells: Dictionary = planes[key]
		var x0 := mini(a[u], mini(b[u], c[u]))
		var x1 := maxi(a[u], maxi(b[u], c[u]))
		var y0 := mini(a[vv], mini(b[vv], c[vv]))
		var y1 := maxi(a[vv], maxi(b[vv], c[vv]))
		for y in range(y0, y1):
			for x in range(x0, x1):
				if _inside(Vector2(x + 0.5, y + 0.5), p[0], p[1], p[2]):
					cells[Vector2i(x, y)] = true
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_i := PackedInt32Array()
	for key in planes:
		var ax: int = key.x
		var dir: int = key.y
		var u := (ax + 1) % 3
		var vv := (ax + 2) % 3
		var normal := Vector3.ZERO
		normal[ax] = float(dir)
		var rects := _best_greedy(planes[key]) if choose_best_cover else _greedy(planes[key])
		for r in rects:
			var corners := []
			for cxy in [Vector2i(r.position.x, r.position.y), Vector2i(r.end.x, r.position.y), Vector2i(r.end.x, r.end.y), Vector2i(r.position.x, r.end.y)]:
				var g := Vector3.ZERO
				g[ax] = grid[ax][0] + key.z * grid[ax][1]
				g[u] = grid[u][0] + cxy.x * grid[u][1]
				g[vv] = grid[vv][0] + cxy.y * grid[vv][1]
				corners.append(g)
			var base := out_v.size()
			for g in corners:
				out_v.append(g)
				out_n.append(normal)
			# corners run counter-clockwise around +axis; flip so the winding matches the source mesh
			if dir * wind > 0:
				out_i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
			else:
				out_i.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	var res := []
	res.resize(Mesh.ARRAY_MAX)
	res[Mesh.ARRAY_VERTEX] = out_v
	res[Mesh.ARRAY_NORMAL] = out_n
	res[Mesh.ARRAY_INDEX] = out_i
	return res


static func _inside(pt: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := (pt - b).cross(a - b)
	var d2 := (pt - c).cross(b - c)
	var d3 := (pt - a).cross(c - a)
	var neg := d1 < -0.0001 or d2 < -0.0001 or d3 < -0.0001
	var pos := d1 > 0.0001 or d2 > 0.0001 or d3 > 0.0001
	return not (neg and pos)


## Greedy rectangle cover of a cell set (row-major, widest first). Exact: covers each cell once.
static func _greedy(cells: Dictionary) -> Array:
	var keys: Array = cells.keys()
	keys.sort_custom(func(p, q): return p.y < q.y or (p.y == q.y and p.x < q.x))
	var used := {}
	var rects := []
	for c in keys:
		if used.has(c):
			continue
		var w := 1
		while cells.has(Vector2i(c.x + w, c.y)) and not used.has(Vector2i(c.x + w, c.y)):
			w += 1
		var h := 1
		var grow := true
		while grow:
			for x in range(c.x, c.x + w):
				var n := Vector2i(x, c.y + h)
				if not cells.has(n) or used.has(n):
					grow = false
					break
			if grow:
				h += 1
		for y in range(c.y, c.y + h):
			for x in range(c.x, c.x + w):
				used[Vector2i(x, y)] = true
		rects.append(Rect2i(c.x, c.y, w, h))
	return rects


## Exact alternate scan orders reduce fragmentation on small new polish batches.
## All eight signed/transposed covers contain precisely the same unit face cells.
## Existing callers retain the original row-major cover unless --best-cover is set.
static func _best_greedy(cells: Dictionary) -> Array:
	var best := _greedy(cells)
	for swap in [false, true]:
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				var transformed := {}
				for c in cells:
					var p: Vector2i = Vector2i(c.y, c.x) if swap else c
					transformed[Vector2i(sx * p.x, sy * p.y)] = true
				var cover := _greedy(transformed)
				if cover.size() >= best.size():
					continue
				var restored := []
				for r in cover:
					var pos := Vector2i(r.position.x if sx > 0 else 1 - r.end.x, r.position.y if sy > 0 else 1 - r.end.y)
					var size: Vector2i = r.size
					if swap:
						pos = Vector2i(pos.y, pos.x)
						size = Vector2i(size.y, size.x)
					restored.append(Rect2i(pos, size))
				best = restored
	return best
