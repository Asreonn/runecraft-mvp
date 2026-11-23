extends RefCounted
## Runtime GLB cache. Assets live under res://assets (ignored by the importer) and are
## loaded with GLTFDocument once, then duplicated per instance (meshes/materials shared).
const Assets := preload("res://scripts/runtime_assets.gd")

static var _cache: Dictionary = {}


static func instance(rel: String, optional: bool = false) -> Node3D:
	# A new optional presentation asset may be pending authoring/approval. Never substitute another rune's art.
	# Mandatory assets continue through the strict GLTF load below, preserving their existing error behavior.
	if optional and not FileAccess.file_exists("res://assets/" + rel):
		push_warning("optional model pending: " + rel)
		var placeholder := Node3D.new()
		placeholder.name = "PendingOptionalModel"
		placeholder.set_meta("missing_asset", rel)
		return placeholder
	var proto: Node3D = _cache.get(rel)
	if proto == null:
		var path: String = "res://assets/" + rel
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var data: PackedByteArray = Assets.bytes(path)
		var err: Error = doc.append_from_buffer(data, path.get_base_dir(), st) if not data.is_empty() else ERR_FILE_NOT_FOUND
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

