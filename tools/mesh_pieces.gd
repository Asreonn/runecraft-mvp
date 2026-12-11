extends RefCounted
## Connected pieces of a mesh (triangles that share a vertex position belong together) and a filtered copy without
## the loose ground scatter (quality pass 2026-11-27, user: "binaların render'ında etraflarındaki zemin
## dekorasyonlarını render etme"): tiny, low pieces standing apart from the building — grass tufts, flowers,
## pebbles — are dropped; everything attached to or as big as a real part stays.

## [{tris, aabb, idx: PackedInt32Array (triangle indices)}] over all surfaces (surface s triangle t → s << 24 | t).
static func pieces(mesh: Mesh) -> Array:
	var key_of := func(p: Vector3) -> Vector3i: return Vector3i((p * 1000.0).round())
	var uf := {}
	var tris: Array = []
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pos.size()))
		for t in idx.size() / 3:
			var ks: Array = []
			var pts: Array = []
			for j in 3:
				var p: Vector3 = pos[idx[t * 3 + j]]
				pts.append(p)
				ks.append(key_of.call(p))
			tris.append([s, t, ks, pts])
	# union-find over vertex keys
	for tr in tris:
		for k in tr[2]:
			if not uf.has(k): uf[k] = k
		_union(uf, tr[2][0], tr[2][1])
		_union(uf, tr[2][0], tr[2][2])
	var groups := {}
	for tr in tris:
		var r = _root(uf, tr[2][0])
		if not groups.has(r): groups[r] = {"tris": 0, "aabb": AABB(tr[3][0], Vector3.ZERO), "idx": PackedInt32Array()}
		var g: Dictionary = groups[r]
		g.tris += 1
		for p in tr[3]: g.aabb = (g.aabb as AABB).expand(p)
		g.idx.append((int(tr[0]) << 24) | int(tr[1]))
	return groups.values()


static func _root(uf: Dictionary, k):
	var r = k
	while uf[r] != r: r = uf[r]
	while uf[k] != r:
		var nx = uf[k]
		uf[k] = r
		k = nx
	return r


static func _union(uf: Dictionary, a, b) -> void:
	var ra = _root(uf, a)
	var rb = _root(uf, b)
	if ra != rb: uf[ra] = rb


## Measured on the v2 structure models (2026-11-27): every ground speck is <= 0.16 units on each side and stands on
## the ground (base <= 0.16); every real part is >= 0.2 on some side or sits high up (the cave's roof detail).
const SCATTER_MAX := 0.161
const GROUND_MAX := 0.161

const LOOSE_TRIS := 44       # a detached tuft anywhere (the cave's roof tuft); the smallest real part has 70
const LOOSE_MAX := 0.401

static func is_scatter(piece: Dictionary) -> bool:
	var b: AABB = piece.aabb
	if b.size.x <= SCATTER_MAX and b.size.y <= SCATTER_MAX and b.size.z <= SCATTER_MAX and b.position.y <= GROUND_MAX:
		return true
	return int(piece.tris) <= LOOSE_TRIS and b.size.x <= LOOSE_MAX and b.size.y <= LOOSE_MAX and b.size.z <= LOOSE_MAX


## A copy of `mesh` without its loose ground scatter (same surfaces, materials and vertex data; fewer triangles).
static func without_scatter(mesh: Mesh) -> ArrayMesh:
	var drop := {}
	for piece in pieces(mesh):
		if is_scatter(piece):
			for code in piece.idx: drop[code] = true
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pos.size()))
		var keep := PackedInt32Array()
		for t in idx.size() / 3:
			if drop.has((s << 24) | t): continue
			keep.append(idx[t * 3]); keep.append(idx[t * 3 + 1]); keep.append(idx[t * 3 + 2])
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out
