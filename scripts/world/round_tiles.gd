extends RefCounted
## Rounded road tiles (user, 10 Dec 2026: "path köşeleri rounded olsun, keskin değil — inner round, outer round";
## the first overlay version looked broken). Rebuilds a road tile (path_corner / path_t / path_cross) at voxel level
## from its own GLB: the top surface is read on the 0.04 lattice (50 x 50 columns), the elbow's outer corner becomes
## ground outside a quarter circle tangent to both band edges, every pair of perpendicular arms gets a road fillet in
## its inner corner, and the band's edge profile (outline + groove) is re-applied along the new arcs by distance to
## the ground. Untouched columns keep their exact height and colour, so the tile still meets its neighbours seamlessly.
## The result is a heightfield mesh in the tile's local frame (row runs merged), drawn exactly like the source tile.

const N := 50
const VOX := 0.04
# Concentric arcs around the tile corner between two arms (a + b): inner radius 1 - h, outer 1 + h (h = band
# half-width), so the road keeps its width through the bend and both arcs meet the straight band edges exactly at
# the tile border (seamless with the neighbouring straight tiles).
const PROFILE := 3       # edge-profile depth re-applied along new edges (voxels)

const N8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

static var last_error := ""   # why the last build() returned null (diagnostics)


## `entries` = terrain_view._meshes() rows of the source tile ([mesh, xform, ...]). Returns null if unreadable.
static func build(entries: Array) -> Mesh:
	var top := _sample(entries)
	if top.size() < N * N - 20:
		last_error = "top surface %d columns" % top.size()
		return null
	var ys := {}
	for k: Vector2i in top:
		var yk := snappedf(float(top[k][0]), 0.01)
		ys[yk] = int(ys.get(yk, 0)) + 1
	var yg := -1e9                              # ground top: the highest level that covers a real area
	for yk in ys:
		if int(ys[yk]) >= 50 and float(yk) > yg:
			yg = float(yk)
	var bottom := 1e9
	for e in entries:
		var m: Mesh = e[0]
		bottom = minf(bottom, ((e[1] as Transform3D) * m.get_aabb()).position.y)
	var is_road := func(k: Vector2i) -> bool: return top.has(k) and float(top[k][0]) < yg - 0.02
	# Arms: the road reaches the middle of that tile edge.
	var arms: Array[Vector2] = []
	for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var probe := Vector2i(24, 24) + d * 24
		if is_road.call(probe) or is_road.call(probe + Vector2i(1, 1)):
			arms.append(Vector2(d))
	if arms.size() < 2:
		last_error = "arms %s" % [arms]
		return null
	# Band half-width and the edge profile, measured across the first arm near the tile edge.
	var a0 := arms[0]
	var across := Vector2(-a0.y, a0.x)
	var row_c := Vector2(24.5, 24.5) + a0 * 20.0
	var lo := 99
	var hi := -99
	for t in range(-25, 25):
		var k := Vector2i((row_c + across * t).floor())
		if is_road.call(k):
			lo = mini(lo, t)
			hi = maxi(hi, t)
	if lo > hi:
		last_error = "no band"
		return null
	var h := float(hi - lo + 1) * 0.5 * VOX
	var profile: Array = []                     # [y, Color] at distance 0.. from the ground edge
	for d in PROFILE:
		var k := Vector2i((row_c + across * (lo + d)).floor())
		profile.append(top[k] if top.has(k) else [yg - 0.04, Color.GRAY])
	var road_counts := {}
	var road_ys := {}
	for k: Vector2i in top:
		if is_road.call(k):
			var ck := (top[k][1] as Color).to_html(false)
			road_counts[ck] = int(road_counts.get(ck, 0)) + 1
			var yk := snappedf(float(top[k][0]), 0.01)
			road_ys[yk] = int(road_ys.get(yk, 0)) + 1
	var road_fill := [float(_most_common(road_ys)), Color.html(str(_most_common(road_counts)))]
	# New classification.
	var road := {}
	for iz in N:
		for ix in N:
			road[Vector2i(ix, iz)] = is_road.call(Vector2i(ix, iz))
	var orig := road.duplicate()
	var changed_ground: Array = []     # [column, outward step]
	for i in arms.size():
		for j in range(i + 1, arms.size()):
			var a := arms[i]
			var b := arms[j]
			if absf(a.dot(b)) > 0.01:
				continue
			var centre := a + b
			var r_in := 1.0 - h
			var r_out := 1.0 + h
			for iz in N:
				for ix in N:
					var p := Vector2(-1.0 + VOX * (ix + 0.5), -1.0 + VOX * (iz + 0.5))
					var pa := p.dot(a)
					var pb := p.dot(b)
					var k := Vector2i(ix, iz)
					if pa >= h and pb >= h and p.distance_to(centre) > r_in:
						road[k] = true
					if arms.size() == 2 and p.distance_to(centre) > r_out and bool(road[k]):
						road[k] = false
						changed_ground.append([k, Vector2i(-roundi(a.x + b.x), -roundi(a.y + b.y))])
	var d_new := _edge_distance(road)
	var d_old := _edge_distance(orig)
	var cols := {}
	for k: Vector2i in top:
		cols[k] = top[k]
	for k: Vector2i in road:
		if bool(road[k]):
			var d: int = d_new[k]
			if not bool(orig[k]) or d != int(d_old.get(k, -1)):
				cols[k] = profile[d] if d < PROFILE else road_fill   # old outline inside the new road is cleared too
	for row in changed_ground:
		# Ground copied from the first original ground column outward from the corner (diagonal), same texture.
		var k: Vector2i = row[0]
		var step: Vector2i = row[1]
		var src := k
		while src.x >= 0 and src.y >= 0 and src.x < N and src.y < N and bool(orig.get(src, true)):
			src += step
		var c: Color = top[src][1] if top.has(src) else Color(top[k][1])
		cols[k] = [yg, c]
	return _heightfield(cols, bottom)


## Top surface: topmost upward face per 0.04 column (greedy quads are axis-aligned, so the bbox raster is exact).
static func _sample(entries: Array) -> Dictionary:
	var top := {}
	for entry in entries:
		var mesh: Mesh = entry[0]
		var xf: Transform3D = entry[1]
		for si in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var c = arr[Mesh.ARRAY_COLOR]
			var idx = arr[Mesh.ARRAY_INDEX]
			var indexed: bool = idx != null and (idx as PackedInt32Array).size() > 0
			var n: int = (idx as PackedInt32Array).size() if indexed else v.size()
			for t in range(0, n - 2, 3):
				var i0: int = idx[t] if indexed else t
				var p0: Vector3 = xf * v[i0]
				var p1: Vector3 = xf * v[idx[t + 1] if indexed else t + 1]
				var p2: Vector3 = xf * v[idx[t + 2] if indexed else t + 2]
				var nrm := (p1 - p0).cross(p2 - p0)
				if nrm.length() < 1e-9 or absf(nrm.normalized().y) < 0.9:
					continue
				var col: Color = c[i0] if c != null and (c as PackedColorArray).size() > i0 else Color.WHITE
				var a := p0.min(p1).min(p2)
				var b := p0.max(p1).max(p2)
				for ix in range(clampi(roundi((a.x + 1.0) / VOX), 0, N), clampi(roundi((b.x + 1.0) / VOX), 0, N)):
					for iz in range(clampi(roundi((a.z + 1.0) / VOX), 0, N), clampi(roundi((b.z + 1.0) / VOX), 0, N)):
						var k := Vector2i(ix, iz)
						if not top.has(k) or float(top[k][0]) < p0.y:
							top[k] = [p0.y, col]
	return top


## 8-neighbour distance (in columns) from each road column to the nearest ground column, so the outline keeps one
## thickness along diagonal arcs; tile borders continue the road.
static func _edge_distance(road: Dictionary) -> Dictionary:
	var dist := {}
	var q: Array[Vector2i] = []
	for k: Vector2i in road:
		if not bool(road[k]):
			dist[k] = -1
			for d: Vector2i in N8:
				var nb := k + d
				if bool(road.get(nb, false)) and not dist.has(nb):
					dist[nb] = 0
					q.append(nb)
	var qi := 0
	while qi < q.size():
		var k := q[qi]
		qi += 1
		for d: Vector2i in N8:
			var nb := k + d
			if bool(road.get(nb, false)) and not dist.has(nb):
				dist[nb] = int(dist[k]) + 1
				q.append(nb)
	for k: Vector2i in road:
		if bool(road[k]) and not dist.has(k):
			dist[k] = 99
	return dist


## Heightfield mesh: merged row runs on top, 1-column walls where neighbours are lower, skirt down to `bottom` at the
## tile border. Vertex colours as in the source tile; front faces clockwise from the normal side (Godot).
static func _heightfield(cols: Dictionary, bottom: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top: greedy rectangles of equal height + colour.
	var used := {}
	for iz in N:
		for ix in N:
			var k := Vector2i(ix, iz)
			if used.has(k):
				continue
			var y: float = cols[k][0]
			var c: Color = cols[k][1]
			var w := 1
			while ix + w < N and not used.has(Vector2i(ix + w, iz)) and _same(cols[Vector2i(ix + w, iz)], y, c):
				w += 1
			var hgt := 1
			while iz + hgt < N:
				var ok := true
				for dx in w:
					var kk := Vector2i(ix + dx, iz + hgt)
					if used.has(kk) or not _same(cols[kk], y, c):
						ok = false
						break
				if not ok:
					break
				hgt += 1
			for dz in hgt:
				for dx in w:
					used[Vector2i(ix + dx, iz + dz)] = true
			var x0 := -1.0 + VOX * ix
			var z0 := -1.0 + VOX * iz
			var x1 := x0 + VOX * w
			var z1 := z0 + VOX * hgt
			_quad(st, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, c)
	# Walls where the neighbour (or the outside, down to `bottom`) is lower, merged along the wall line.
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var along := Vector2i(absi(d.y), absi(d.x))       # walk direction along the wall
		for line in N:
			var t := 0
			while t < N:
				var k := Vector2i(line, t) if along == Vector2i(0, 1) else Vector2i(t, line)
				var info := _wall(cols, k, d, bottom)
				if info.is_empty():
					t += 1
					continue
				var run := 1
				while t + run < N:
					var k2 := k + along * run
					var i2 := _wall(cols, k2, d, bottom)
					if i2.is_empty() or not is_equal_approx(float(i2[0]), float(info[0])) or not is_equal_approx(float(i2[1]), float(info[1])) \
							or not (i2[2] as Color).is_equal_approx(info[2]):
						break
					run += 1
				var y: float = info[0]
				var ny: float = info[1]
				var c: Color = info[2]
				var x0 := -1.0 + VOX * k.x
				var z0 := -1.0 + VOX * k.y
				var x1 := x0 + VOX * (run if along.x == 1 else 1)
				var z1 := z0 + VOX * (run if along.y == 1 else 1)
				var n3 := Vector3(d.x, 0, d.y)
				match d:
					Vector2i(1, 0): _quad(st, Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x1, ny, z1), Vector3(x1, ny, z0), n3, c)
					Vector2i(-1, 0): _quad(st, Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x0, ny, z1), Vector3(x0, ny, z0), n3, c)
					Vector2i(0, 1): _quad(st, Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, ny, z1), Vector3(x0, ny, z1), n3, c)
					_: _quad(st, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, ny, z0), Vector3(x0, ny, z0), n3, c)
				t += run
	return st.commit()


static func _same(cell: Array, y: float, c: Color) -> bool:
	return is_equal_approx(float(cell[0]), y) and (cell[1] as Color).is_equal_approx(c)


## [top y, neighbour y, colour] of the wall on side `d` of column `k`, or [] when there is none.
static func _wall(cols: Dictionary, k: Vector2i, d: Vector2i, bottom: float) -> Array:
	var y: float = cols[k][0]
	var nb := k + d
	var ny: float = float(cols[nb][0]) if cols.has(nb) else bottom
	if ny >= y - 0.001:
		return []
	return [y, ny, cols[k][1]]


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(st, a, b, c, n, col)
	_tri(st, a, c, d, n, col)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for p in [a, b, c]:
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(p)


static func _most_common(d: Dictionary) -> Variant:
	var best: Variant = null
	var n := -1
	for k in d:
		if int(d[k]) > n:
			n = int(d[k])
			best = k
	return best
