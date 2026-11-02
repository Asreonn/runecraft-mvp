extends SceneTree
## Triangle / surface count of every runtime GLB (diagnostic for primitive-heavy scenes).
##   godot --headless --path . --script res://tools/mesh_census.gd
const GLB := preload("res://scripts/glb.gd")


func _initialize() -> void:
	var rows := []
	for dir in ["tiles", "props", "units", "runes", "summons"]:
		for f in DirAccess.get_files_at("res://assets/" + dir):
			if not f.ends_with(".glb"):
				continue
			var n := GLB.instance(dir + "/" + f)
			var tri := [0, 0]
			_count(n, tri)
			rows.append([tri[0], tri[1], dir + "/" + f])
			n.free()
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows:
		print("%8d tris %3d surf  %s" % r)
	quit(0)


func _count(n: Node, tri: Array) -> void:
	if n is MeshInstance3D and n.mesh != null:
		for s in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			var idx = a[Mesh.ARRAY_INDEX]
			tri[0] += (idx.size() if idx != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			tri[1] += 1
	for c in n.get_children():
		_count(c, tri)
