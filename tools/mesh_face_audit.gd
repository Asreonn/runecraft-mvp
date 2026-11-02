extends SceneTree
## TODO W3: do the shipped voxel meshes still contain faces nobody can see? For every game GLB (tiles, props,
## units, summons, runes) this counts, per mesh, the voxel-face cells that have a back-to-back twin: a face of the
## opposite direction on the same plane covering the same cell. Those are faces between two solid voxels (internal
## faces). Also reports bottom faces (normal −Y), which the fixed 45° camera never sees on ground-level tiles.
##   godot --headless --path . --script res://tools/mesh_face_audit.gd [-- --out FILE.json]

const Opt := preload("res://tools/optimize_meshes.gd")
const GLB := preload("res://scripts/glb.gd")
const DIRS := ["tiles", "props", "units", "summons", "runes"]


func _initialize() -> void:
	var out := ""
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
	var rows := []
	var tot := {"files": 0, "tris": 0, "cells": 0, "internal_cells": 0, "bottom_cells": 0, "skipped_surfaces": 0}
	for d in DIRS:
		var dir := DirAccess.open("res://assets/" + d)
		if dir == null:
			continue
		var files := Array(dir.get_files()).filter(func(f): return f.ends_with(".glb"))
		files.sort()
		for f in files:
			var r := _audit(d + "/" + f)
			rows.append(r)
			tot.files += 1
			for k in ["tris", "cells", "internal_cells", "bottom_cells", "skipped_surfaces"]:
				tot[k] += int(r[k])
	rows.sort_custom(func(x, y): return int(x.internal_cells) > int(y.internal_cells))
	var res := {"total": tot, "internal_share": snappedf(float(tot.internal_cells) / maxf(1.0, tot.cells), 0.0001),
		"bottom_share": snappedf(float(tot.bottom_cells) / maxf(1.0, tot.cells), 0.0001), "worst": rows.slice(0, 15), "files": rows}
	print("MESH_FACE_AUDIT " + JSON.stringify({"total": tot, "internal_share": res.internal_share, "bottom_share": res.bottom_share}))
	for r in rows.slice(0, 8):
		print("  %s internal=%d / %d cells, bottom=%d, tris=%d" % [r.file, r.internal_cells, r.cells, r.bottom_cells, r.tris])
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	quit(0)


func _audit(rel: String) -> Dictionary:
	var r := {"file": rel, "tris": 0, "cells": 0, "internal_cells": 0, "bottom_cells": 0, "skipped_surfaces": 0}
	var root := GLB.instance(rel)
	if root == null:
		r["error"] = "load failed"
		return r
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		# one mesh = one voxel model: collect every surface on a shared grid
		var all_v := PackedVector3Array()
		var all_n := PackedVector3Array()
		var tris := []
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null:
				idx = PackedInt32Array(range(v.size()))
			var base := all_v.size()
			all_v.append_array(v)
			var nn = arr[Mesh.ARRAY_NORMAL]
			if nn == null:
				nn = PackedVector3Array()
				nn.resize(v.size())
			all_n.append_array(nn)
			for t in range(0, idx.size(), 3):
				tris.append([base + idx[t], base + idx[t + 1], base + idx[t + 2]])
		r.tris += tris.size()
		var grid := []
		for ax in 3:
			var g = Opt._grid(all_v, ax)
			if g == null:
				break
			grid.append(g)
		if grid.size() < 3:
			r.skipped_surfaces += 1
			continue
		var planes := {}                          # Vector3i(axis, dir, plane) -> {cell: true}
		for t in tris:
			var q := []
			for i in t:
				var p: Vector3 = all_v[i]
				q.append(Vector3i(roundi((p.x - grid[0][0]) / grid[0][1]), roundi((p.y - grid[1][0]) / grid[1][1]), roundi((p.z - grid[2][0]) / grid[2][1])))
			var cr := Vector3(q[1] - q[0]).cross(Vector3(q[2] - q[0]))
			if cr.length_squared() == 0.0:
				continue
			var ax := 0
			for k in 3:
				if absf(cr[k]) > absf(cr[ax]):
					ax = k
			var dir := 1 if all_n[t[0]][ax] > 0.0 else -1   # the face's stored normal
			var u := (ax + 1) % 3
			var vv := (ax + 2) % 3
			var p2 := [Vector2(q[0][u], q[0][vv]), Vector2(q[1][u], q[1][vv]), Vector2(q[2][u], q[2][vv])]
			var key := Vector3i(ax, dir, q[0][ax])
			if not planes.has(key):
				planes[key] = {}
			var cells: Dictionary = planes[key]
			for y in range(mini(q[0][vv], mini(q[1][vv], q[2][vv])), maxi(q[0][vv], maxi(q[1][vv], q[2][vv]))):
				for x in range(mini(q[0][u], mini(q[1][u], q[2][u])), maxi(q[0][u], maxi(q[1][u], q[2][u]))):
					if Opt._inside(Vector2(x + 0.5, y + 0.5), p2[0], p2[1], p2[2]):
						cells[Vector2i(x, y)] = true
		var ymin := 1 << 30
		for key in planes:
			if key.x == 1:
				ymin = mini(ymin, key.z)
		for key in planes:
			var n: int = planes[key].size()
			r.cells += n
			var twin := Vector3i(key.x, -key.y, key.z)
			if key.y == 1 and planes.has(twin):
				var both := 0
				for c in planes[key]:
					if planes[twin].has(c):
						both += 1
				r.internal_cells += both * 2
			if key.x == 1 and key.y == -1 and key.z == ymin:
				r.bottom_cells += n
	root.free()
	return r
