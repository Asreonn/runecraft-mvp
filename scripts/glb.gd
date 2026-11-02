extends RefCounted
## Runtime GLB cache. Assets live under res://assets (ignored by the importer) and are
## loaded with GLTFDocument once, then duplicated per instance (meshes/materials shared).

static var _cache: Dictionary = {}


static func instance(rel: String) -> Node3D:
	var proto: Node3D = _cache.get(rel)
	if proto == null:
		var path := ProjectSettings.globalize_path("res://assets/" + rel)
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var err := doc.append_from_file(path, st)
		if err != OK:
			push_error("GLB load failed: %s (%d)" % [path, err])
			return Node3D.new()
		proto = doc.generate_scene(st)
		_vertex_colours(proto)
		_cache[rel] = proto
	return proto.duplicate() as Node3D


## tools/optimize_meshes.gd stores each mesh as ONE surface whose colours are sRGB vertex colours (one draw call
## per mesh). glTF import does not switch the material to vertex colours, so do it here: one shared material.
static var _vcol_mat: StandardMaterial3D


static func _vertex_colours(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh
		if m == null or m.get_surface_count() != 1 or m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR == 0:
			continue
		if _vcol_mat == null:
			_vcol_mat = StandardMaterial3D.new()
			_vcol_mat.vertex_color_use_as_albedo = true
			_vcol_mat.vertex_color_is_srgb = true
			_vcol_mat.roughness = 0.9
		m.surface_set_material(0, _vcol_mat)

