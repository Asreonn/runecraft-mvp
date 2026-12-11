extends SceneTree
## Probe: print a tile GLB's top surface as a coarse 25x25 character map (height + colour class).
##   godot --headless --path . --script res://tools/tile_top_probe.gd -- res://assets/tiles/path_corner.glb


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var path := a[0] if a.size() > 0 else "res://assets/tiles/path_corner.glb"
	# assets/ is .gdignore'd: GLBs load at runtime through GLTFDocument, like the game does.
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path), st) != OK:
		print("PROBE_ERROR cannot read ", path)
		quit(1)
		return
	var scene: Node = doc.generate_scene(st)
	var mis: Array = scene.find_children("*", "MeshInstance3D", true, false)
	var top := {}
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for mi: MeshInstance3D in mis:
		var xf: Transform3D = mi.transform
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var c = arr[Mesh.ARRAY_COLOR]
			var idx = arr[Mesh.ARRAY_INDEX]
			var n: int = idx.size() if idx != null and idx.size() > 0 else v.size()
			for t in range(0, n, 3):
				var i0: int = idx[t] if idx != null and idx.size() > 0 else t
				var i1: int = idx[t + 1] if idx != null and idx.size() > 0 else t + 1
				var i2: int = idx[t + 2] if idx != null and idx.size() > 0 else t + 2
				var p0: Vector3 = xf * v[i0]
				var p1: Vector3 = xf * v[i1]
				var p2: Vector3 = xf * v[i2]
				for p in [p0, p1, p2]:
					lo = lo.min(p); hi = hi.max(p)
				var nrm := (p1 - p0).cross(p2 - p0).normalized()
				if absf(nrm.y) < 0.9:
					continue
				# rasterize the triangle's bbox at 0.04 steps
				var bmin := p0.min(p1).min(p2)
				var bmax := p0.max(p1).max(p2)
				var col: Color = c[i0] if c != null and c.size() > i0 else Color.WHITE
				var x := bmin.x + 0.04
				while x < bmax.x:
					var z := bmin.z + 0.04
					while z < bmax.z:
						var k := Vector2i(int(floor(x / 0.04)), int(floor(z / 0.04)))
						if not top.has(k) or top[k][0] < p0.y:
							top[k] = [p0.y, col]
						z += 0.04
					x += 0.04
	print("BOUNDS ", lo, " ", hi)
	var ys := {}
	var cols := {}
	for k in top:
		ys[snappedf(top[k][0], 0.01)] = true
	print("TOP_YS ", ys.keys())
	var kx := []
	for k in top: kx.append(k)
	var mn := Vector2i(1 << 20, 1 << 20)
	var mx := -mn
	for k: Vector2i in kx:
		mn = Vector2i(mini(mn.x, k.x), mini(mn.y, k.y)); mx = Vector2i(maxi(mx.x, k.x), maxi(mx.y, k.y))
	print("GRID ", mn, " ", mx)
	for zz in range(mn.y, mx.y + 1):
		var line := ""
		for xx in range(mn.x, mx.x + 1):
			var k := Vector2i(xx, zz)
			if not top.has(k):
				line += " "
				continue
			var col: Color = top[k][1]
			var key := col.to_html(false).substr(0, 6)
			if not cols.has(key):
				cols[key] = char(65 + cols.size())
			line += cols[key]
		print(line)
	print("COLS ", cols)
	# Exact voxel-step scans through the north arm (z = -0.8) and the east arm (x = 0.8).
	for scan in [["x@z-0.8", Vector2(-0.98, -0.8), Vector2(0.04, 0)], ["z@x0.8", Vector2(0.8, -0.98), Vector2(0, 0.04)]]:
		var line := ""
		var p: Vector2 = scan[1]
		for i in 50:
			var k := Vector2i(int(floor(p.x / 0.04)), int(floor(p.y / 0.04)))
			if top.has(k):
				var col: Color = top[k][1]
				line += "%s%d " % [cols.get(col.to_html(false).substr(0, 6), "?"), int(round(float(top[k][0]) / 0.04))]
			p += scan[2]
		print("SCAN ", scan[0], " ", line)
	quit(0)
