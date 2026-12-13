extends SceneTree
## Model performance pipeline, stage `dump` (bash tools/model_perf/run.sh): writes the EXACT runtime geometry of every
## shadow caster (after GLB.instance / Duet fitting, the same meshes the game draws) for tools/model_perf/shadows.py.
##   godot --headless --path . --script res://tools/model_perf/dump_meshes.gd -- [--out DIR]
## Keys (scripts/world/footprints.gd uses the same ones):
##   static  "<rel>|<i>"     mesh i (MeshInstance3D order) of GLB.instance(rel), in that mesh's own local space
##   body    "body:<id>_g<N>" the whole BodyView.make(id, N) tower model in its root space (rest pose)
##   enemy   "<rel>"          the whole enemy model, rig posed at idle frame 0, in model root space
## Output: DIR/dump.bin (float32 triangle corners, x y z per corner) + DIR/index.json (key -> kind, offset, tris).

const GLB := preload("res://scripts/glb.gd")
const BodyView := preload("res://scripts/body_view.gd")
const Rig := preload("res://scripts/vfx/enemy_rig.gd")
const Footprints := preload("res://scripts/world/footprints.gd")

var _bin := PackedFloat32Array()
var _index := {}


func _initialize() -> void:
	var out := "res://tests/artifacts/model_perf/dump"
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/duet_models.json"))
	var statics: Array[String] = []
	var bodies: Array[String] = []
	for key: String in catalog:
		var mode := str(catalog[key].mode)
		if mode in ["prop", "structure", "tile"]:
			statics.append(key)
		elif mode == "body":
			bodies.append(key)
	# Legacy models loaded by their own path (no Duet binding): props and tiles folders, outside Duet's own files.
	for dir in ["props", "tiles"]:
		for rel in _glbs("res://assets/" + dir, dir):
			if not rel.contains("/duet/") and not rel.begins_with("props/chests/") and rel not in statics:
				statics.append(rel)
	statics.sort()
	for rel in statics:
		var root := GLB.instance(rel, true)
		var i := 0
		for mi: MeshInstance3D in Footprints.static_meshes(root):
			_add(Footprints.static_key(rel, i), "static", mi.mesh, Transform3D.IDENTITY)
			i += 1
		root.free()
	for key in bodies:
		var stem := key.get_file().get_basename()            # <id>_g<N>
		var grade := int(stem.get_slice("_g", stem.get_slice_count("_g") - 1))
		var body_id := stem.trim_suffix("_g%d" % grade)
		var view := BodyView.make(body_id, grade)
		if view == null:
			continue
		get_root().add_child(view)
		_add_model("body:" + stem, "body", view)
		view.free()
	for rel in _glbs("res://assets/units/enemies", "units/enemies"):
		var model := GLB.instance(rel, true)
		get_root().add_child(model)
		var rig := Rig.new(model)
		if rig.player != null and rig.player.has_animation(&"idle"):
			var poses: Array = rig.sample(&"idle", 0.0)
			var tris := PackedFloat32Array()
			for p in rig.parts.size():
				tris.append_array(_mesh_tris((rig.parts[p] as MeshInstance3D).mesh, poses[p]))
			_put(rel, "enemy", tris)
		else:
			_add_model(rel, "enemy", model)
		model.free()
	var f := FileAccess.open(out.path_join("dump.bin"), FileAccess.WRITE)
	f.store_buffer(_bin.to_byte_array())
	f.close()
	var sun := Footprints.sun_dir()
	var j := FileAccess.open(out.path_join("index.json"), FileAccess.WRITE)
	j.store_string(JSON.stringify({"sun_dir": [sun.x, sun.y, sun.z], "keys": _index}, " ", true))
	j.close()
	print("dump: %d keys, %d triangles -> %s" % [_index.size(), _bin.size() / 9, out])
	quit(0)


func _glbs(path: String, rel_dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".glb"):
			out.append(rel_dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_glbs(path.path_join(sub), rel_dir.path_join(sub)))
	return out


func _add_model(key: String, kind: String, root: Node3D) -> void:
	var tris := PackedFloat32Array()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var xf := mi.transform
		var cur := mi.get_parent()
		while cur != root and cur != null:
			if cur is Node3D:
				xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		tris.append_array(_mesh_tris(mi.mesh, xf))
	_put(key, kind, tris)


func _add(key: String, kind: String, mesh: Mesh, xf: Transform3D) -> void:
	_put(key, kind, _mesh_tris(mesh, xf))


func _put(key: String, kind: String, tris: PackedFloat32Array) -> void:
	if tris.is_empty():
		return
	_index[key] = {"kind": kind, "offset": _bin.size(), "tris": tris.size() / 9}
	_bin.append_array(tris)


func _mesh_tris(mesh: Mesh, xf: Transform3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if mesh == null:
		return out
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		var order: PackedInt32Array = idx if idx != null else PackedInt32Array(range(v.size()))
		for k in order:
			var p := xf * v[k]
			out.append(p.x)
			out.append(p.y)
			out.append(p.z)
	return out
