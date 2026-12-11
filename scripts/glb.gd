extends RefCounted
## Runtime GLB cache. Assets live under res://assets (ignored by the importer) and are
## loaded with GLTFDocument once, then duplicated per instance (meshes/materials shared).
const Assets := preload("res://scripts/runtime_assets.gd")

static var _cache: Dictionary = {}
## Tools only (tools/court_shot.gd --glb DIR, the model loop's in-game judge): a res:// folder whose `<file>.glb` replaces
## `props/v2/<file>.glb` when present. Empty in the game.
static var override_dir := ""


## Release the detached template nodes when a test or tool finishes its SceneTree.
static func clear_cache() -> void:
	for template: Node3D in _cache.values():
		template.free()
	_cache.clear()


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
		preload("res://scripts/perf_sections.gd").begin("glb.load")
		var path: String = "res://assets/" + rel
		if override_dir != "" and FileAccess.file_exists(override_dir.path_join(rel.get_file())):
			path = override_dir.path_join(rel.get_file())
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var data: PackedByteArray = Assets.bytes(path)
		var err: Error = doc.append_from_buffer(data, path.get_base_dir(), st) if not data.is_empty() else ERR_FILE_NOT_FOUND
		if err != OK:
			push_error("GLB load failed: %s (%d)" % [path, err])
			return Node3D.new()
		proto = doc.generate_scene(st)
		_vertex_colours(proto)
		_planar_shadows(proto, rel)
		_cache[rel] = proto
		preload("res://scripts/perf_sections.gd").end("glb.load")
	return proto.duplicate() as Node3D


## tools/optimize_meshes.gd stores each mesh as ONE surface whose colours are sRGB vertex colours (one draw call
## per mesh). glTF import does not switch the material to vertex colours, so do it here: one shared material.
static var _vcol_mat: StandardMaterial3D


static func _vertex_colours(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi.mesh
		if m != null and m.get_surface_count() == 1 and m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR == 0:
			_atlas_material(m)
		if m == null or m.get_surface_count() != 1 or m.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR == 0:
			continue
		if _vcol_mat == null:
			_vcol_mat = StandardMaterial3D.new()
			_vcol_mat.vertex_color_use_as_albedo = true
			_vcol_mat.vertex_color_is_srgb = true
			_vcol_mat.roughness = 0.9
		m.surface_set_material(0, _vcol_mat)




## Baked shadow mode (scripts/world/baked_shadows.gd, scripts/graphics.gd): moving things — enemies, tower bodies,
## summons — carry a flattened copy of each mesh drawn as their sun shadow (scripts/planar_shadow_node.gd).
static func _planar_shadows(root: Node, rel: String) -> void:
	if not (rel.begins_with("units/") or rel.begins_with("summons/")):
		return
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var sh: Node3D = preload("res://scripts/planar_shadow_node.gd").new()
		sh.name = "PlanarShadow"
		sh.mesh = mi.mesh
		mi.add_child(sh)
		sh.owner = root


## Atlas-meshed voxel models (work/models_cleanup/vox_opt.py mesh_voxel_grid_atlas, 3 Dec perf pass): one texel per
## voxel face. Crisp texels up close (nearest), mipmaps so far zooms do not shimmer, the same matte as vertex colour.
static func _atlas_material(m: Mesh) -> void:
	var mat := m.surface_get_material(0) as StandardMaterial3D
	if mat == null or mat.albedo_texture == null:
		return
	var img: Image = mat.albedo_texture.get_image()
	if img != null and not img.has_mipmaps():
		img.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.roughness = 0.9
	mat.metallic = 0.0
