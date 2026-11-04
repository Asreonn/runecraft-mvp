extends RefCounted
## Conservative face certificates from the ACTUAL mesh, never just its AABB.
## Bits: local +X, -X, +Z, -Z, bottom. Only full-width opaque boundary quads
## can cover a neighbour. Bridges/stairs with gaps cannot pass that certificate.
const EPS := 0.00001
const BOTTOM := 16
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const NORMALS := [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
var _info := {}
var _variants := {}
var _ranges := {}
var _profiles := {}
var _profile_count := 0

## Shared by terrain views for the lifetime of the GLB cache. A profile includes
## the tile's local rotation/height, never its map cell or visibility state.
func profile(mesh: Mesh, local_xf: Transform3D) -> Dictionary:
	var id := mesh.get_instance_id()
	if not _profiles.has(id): _profiles[id] = {}
	if _profiles[id].has(local_xf): return _profiles[id][local_xf]
	var meta := info(mesh)
	var p := {"id": _profile_count, "mesh": mesh, "world_sides": [], "local_sides": [-1, -1, -1, -1],
		"ranges": [], "spans": [], "bottom": BOTTOM if meta.bottom else 0, "coverage": {}}
	_profile_count += 1
	for d in 4:
		var side := -1
		var normal: Vector3 = local_xf.basis * NORMALS[d]
		for wd in 4:
			if normal.distance_to(NORMALS[wd]) <= EPS: side = wd
		p.world_sides.append(side)
		if side >= 0: p.local_sides[side] = d
		p.ranges.append(side_range(mesh, d) + Vector2.ONE * local_xf.origin.y)
		var spans := []
		for span: Vector2 in meta.sides[d]: spans.append(span + Vector2.ONE * local_xf.origin.y)
		p.spans.append(spans)
	_profiles[id][local_xf] = p
	return p

## Cache all four local-side certificates once per oriented tile pair. Per-cell
## preparation only looks up neighbours and intersects the appropriate bit.
func coverage(p: Dictionary, neighbour: Dictionary) -> int:
	if p.coverage.has(neighbour.id): return p.coverage[neighbour.id]
	var mask := 0
	for d in 4:
		var wd: int = p.world_sides[d]
		if wd < 0: continue
		var nd: int = neighbour.local_sides[wd ^ 1]
		if nd >= 0 and covers(neighbour.spans[nd], p.ranges[d]): mask |= 1 << d
	p.coverage[neighbour.id] = mask
	return mask

func info(mesh: Mesh) -> Dictionary:
	var id := mesh.get_instance_id()
	if _info.has(id): return _info[id]
	var r := {"sides": [[], [], [], []], "tri_bits": [], "bottom": false}
	var low := mesh.get_aabb().position.y
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var bits := PackedByteArray()
		var quads := {}
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		var opaque := mat != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.cull_mode == BaseMaterial3D.CULL_BACK
		for t in range(0, idx.size(), 3):
			var a := v[idx[t]]; var b := v[idx[t + 1]]; var c := v[idx[t + 2]]
			var normal := n[idx[t]] if not n.is_empty() else Vector3.ZERO
			var bit := 0
			if opaque and normal.y < -0.999 and maxf(a.y, maxf(b.y, c.y)) <= low + EPS:
				bit = BOTTOM
				r.bottom = true
			for d in 4:
				var ax := 0 if d < 2 else 2
				var limit: float = NORMALS[d][ax]
				if not opaque or normal.dot(NORMALS[d]) < 0.999 or absf(a[ax] - limit) > EPS or absf(b[ax] - limit) > EPS or absf(c[ax] - limit) > EPS: continue
				bit = 1 << d
				var u := 2 if ax == 0 else 0
				var lo := Vector2(minf(a[u], minf(b[u], c[u])), minf(a.y, minf(b.y, c.y)))
				var hi := Vector2(maxf(a[u], maxf(b[u], c[u])), maxf(a.y, maxf(b.y, c.y)))
				# A full-width rectangular quad requires the two complementary triangles.
				if absf(lo.x + 1.0) > EPS or absf(hi.x - 1.0) > EPS: continue
				var key := "%d|%.5f|%.5f" % [d, lo.y, hi.y]
				if not quads.has(key): quads[key] = []
				quads[key].append([Vector2(a[u], a.y), Vector2(b[u], b.y), Vector2(c[u], c.y)])
			bits.append(bit)
		for key in quads:
			var pair: Array = quads[key]
			if pair.size() != 2: continue
			var points := {}
			var area := 0.0
			for tri in pair:
				area += absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) * 0.5
				for p: Vector2 in tri: points[Vector2(snappedf(p.x, EPS), snappedf(p.y, EPS))] = true
			var parts := (key as String).split("|")
			var lo := float(parts[1]); var hi := float(parts[2])
			if points.size() == 4 and absf(area - 2.0 * (hi - lo)) < EPS:
				var corners := true
				for x in [-1.0, 1.0]:
					for y in [lo, hi]: corners = corners and points.has(Vector2(snappedf(x, EPS), snappedf(y, EPS)))
				if corners: r.sides[int(parts[0])].append(Vector2(lo, hi))
		r.tri_bits.append(bits)
	_info[id] = r
	return r

func side_range(mesh: Mesh, side: int) -> Vector2:
	var key := "%d|%d" % [mesh.get_instance_id(), side]
	if _ranges.has(key): return _ranges[key]
	var lo := INF; var hi := -INF
	var meta := info(mesh)
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t in meta.tri_bits[s].size():
			if meta.tri_bits[s][t] != 1 << side: continue
			for j in 3:
				lo = minf(lo, v[idx[t * 3 + j]].y)
				hi = maxf(hi, v[idx[t * 3 + j]].y)
	_ranges[key] = Vector2(lo, hi)
	return _ranges[key]

static func covers(intervals: Array, target: Vector2) -> bool:
	if target.x > target.y: return false
	var cursor := target.x
	var sorted := intervals.duplicate()
	sorted.sort_custom(func(a, b): return a.x < b.x)
	for span: Vector2 in sorted:
		if span.x > cursor + EPS: return false
		cursor = maxf(cursor, span.y)
		if cursor >= target.y - EPS: return true
	return false

func variant(mesh: Mesh, mask: int) -> Mesh:
	if mask == 0: return mesh
	var key := "%d|%d" % [mesh.get_instance_id(), mask]
	if _variants.has(key): return _variants[key]
	var meta := info(mesh)
	# Re-adding decoded arrays re-quantizes Godot's octahedral normals/tangents.
	# Use ArrayMesh's serialized surface storage to keep ALL packed vertex bytes.
	# Only slice the existing index bytes; the Godot 4.7 headless test checks both
	# decoded attributes and packed surface buffers exactly.
	var storage = mesh.get("_surfaces")
	if not storage is Array or storage.size() != mesh.get_surface_count(): return mesh
	var surfaces := []
	for s in mesh.get_surface_count():
		var raw: Dictionary = storage[s].duplicate()
		if not raw.has("index_data") or int(raw.get("index_count", 0)) == 0 or not raw.get("lods", {}).is_empty(): return mesh
		var original: PackedByteArray = raw.index_data
		var stride: int = original.size() / int(raw.index_count)
		if stride != 2 and stride != 4: return mesh
		var keep := PackedByteArray()
		for t in meta.tri_bits[s].size():
			if meta.tri_bits[s][t] & mask: continue
			keep.append_array(original.slice(t * 3 * stride, (t + 1) * 3 * stride))
		if keep.is_empty(): return mesh
		raw.index_data = keep
		raw.index_count = keep.size() / stride
		surfaces.append(raw)
	var out := ArrayMesh.new()
	out.set("_surfaces", surfaces)
	_variants[key] = out
	return out
