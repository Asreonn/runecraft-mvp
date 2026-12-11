extends SceneTree
## Probe: build the rounded variant of road tiles headless and report size / failure reason.
##   godot --headless --path . --script res://tools/round_tiles_probe.gd -- tiles/path_corner.glb [...]
const RoundTiles := preload("res://scripts/world/round_tiles.gd")


func _initialize() -> void:
	for rel in OS.get_cmdline_user_args():
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path("res://assets/" + rel), st) != OK:
			print("PROBE ", rel, " unreadable")
			continue
		var scene: Node = doc.generate_scene(st)
		var entries := []
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != scene:
				if cur is Node3D: xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			entries.append([mi.mesh, xf])
		var src_tris := 0
		for e in entries: src_tris += (e[0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3 if (e[0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX] == null else (e[0] as Mesh).surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
		var m: Mesh = RoundTiles.build(entries)
		if m == null:
			print("PROBE ", rel, " NULL: ", RoundTiles.last_error)
		else:
			print("PROBE ", rel, " ok tris=", m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3, " src_tris=", src_tris)
			if OS.get_cmdline_user_args().size() == 1:
				for pair in [["SRC", entries], ["ROUND", [[m, Transform3D.IDENTITY]]]]:
					var top: Dictionary = RoundTiles._sample(pair[1])
					var yg := -1e9
					for k in top: yg = maxf(yg, float(top[k][0]))
					print(pair[0])
					for iz in range(0, 50, 2):
						var line := ""
						for ix in range(0, 50):
							var k := Vector2i(ix, iz)
							line += "?" if not top.has(k) else ("." if float(top[k][0]) > yg - 0.02 else "#")
						print(line)
		scene.free()
	quit(0)
