extends RefCounted
## Conservative face certificates from the ACTUAL mesh, never just its AABB.
## Bits: local +X, -X, +Z, -Z, bottom. A side height band covers a neighbour only
## where opaque boundary faces tile the FULL width (-1..+1) without a gap: one quad
## or a mosaic of colour strips (Duet tiles, 13 Dec 2026). Bridges/stairs with gaps
## cannot pass that certificate.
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
	var side_tris := [[], [], [], []]
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var bits := PackedByteArray()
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
				side_tris[d].append([Vector2(a[u], a.y), Vector2(b[u], b.y), Vector2(c[u], c.y)])
			bits.append(bit)
		r.tri_bits.append(bits)
	for d in 4:
		r.sides[d] = full_spans(side_tris[d])
	_info[id] = r
	return r


## Height bands [lo, hi] of one side that its opaque boundary triangles cover across the whole width -1..+1.
## Exact on the compressed grid of the triangles' own coordinates: a band counts only if every cell centre of every
## row in it lies inside some triangle, so any gap (bridge slats, stair notch, missing strip) breaks the band.
static func full_spans(tris: Array) -> Array:
	var out := []
	if tris.is_empty():
		return out
	var us := {}
	var ys := {}
	for tri: Array in tris:
		for p: Vector2 in tri:
			us[snappedf(p.x, EPS)] = true
			ys[snappedf(p.y, EPS)] = true
	var ul: Array = us.keys()
	var yl: Array = ys.keys()
	ul.sort()
	yl.sort()
	if float(ul[0]) > -1.0 + EPS or float(ul[-1]) < 1.0 - EPS:
		return out
	for j in yl.size() - 1:
		var cy := (float(yl[j]) + float(yl[j + 1])) * 0.5
		var full := true
		for i in ul.size() - 1:
			var cu := (float(ul[i]) + float(ul[i + 1])) * 0.5
			if cu < -1.0 or cu > 1.0:
				continue
			var hit := false
			for tri: Array in tris:
				if _inside(tri, Vector2(cu, cy)):
					hit = true
					break
			if not hit:
				full = false
				break
		if not full:
			continue
		if not out.is_empty() and absf((out[-1] as Vector2).y - float(yl[j])) <= EPS:
			out[-1] = Vector2((out[-1] as Vector2).x, float(yl[j + 1]))
		else:
			out.append(Vector2(float(yl[j]), float(yl[j + 1])))
	return out


static func _inside(tri: Array, p: Vector2) -> bool:
	var a: Vector2 = tri[0]
	var b: Vector2 = tri[1]
	var c: Vector2 = tri[2]
	var d1 := (p - b).cross(a - b)
	var d2 := (p - c).cross(b - c)
	var d3 := (p - a).cross(c - a)
	return not ((d1 < 0.0 or d2 < 0.0 or d3 < 0.0) and (d1 > 0.0 or d2 > 0.0 or d3 > 0.0))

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
