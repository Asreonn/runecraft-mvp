extends RefCounted
## The save and generator retain their logical asset keys. Fit Duet geometry once
## per GLB prototype so MultiMeshes, face certificates and picking see the same mesh.
const Assets := preload("res://scripts/runtime_assets.gd")
static var _catalog: Dictionary = {}


static func binding(key: String) -> Dictionary:
	if _catalog.is_empty():
		_catalog = JSON.parse_string(Assets.text("res://data/duet_models.json"))
	return _catalog.get(key, {})


static func source(key: String) -> String:
	return str(binding(key).get("file", key))


static func prepare(root: Node3D, spec: Dictionary) -> void:
	root.set_meta("duet_file", spec.file)
	if spec.mode == "chest":
		return # preserve the AnimationPlayer's node paths and bind positions
	var turn := Basis(Vector3.UP, float(spec.turn) * PI * 0.5)
	var factor := float(spec.scale)
	if spec.mode == "structure":
		if str(spec.file).begins_with("props/duet/structures/camp_"):
			_strip_pad(root, str(spec.file).get_file().get_basename())
		# Preserve authored emissive surfaces. Put the correction below the root
		# so that the existing placement code can still assign a world transform.
		for child in root.get_children():
			if child is Node3D:
				child.transform = Transform3D(turn.scaled(Vector3.ONE * factor), Vector3.ZERO) * child.transform
		return
	var dimensions := Vector3(factor, float(spec.get("scale_y", factor)), factor)
	var baked := {}
	for node: Node3D in root.find_children("*", "Node3D", true, false):
		node.position *= dimensions
		if not node is MeshInstance3D:
			continue
		var mi := node as MeshInstance3D
		var original := mi.mesh
		if original == null:
			continue
		if not baked.has(original):
			baked[original] = _palette_mesh(original, spec.mode, turn, dimensions)
		mi.mesh = baked[original]


## Crop only the base layers of the 21 Duet camp prototypes, before scaling
## and footprint baking. Source voxels here are 1/8 m (structures/voxlib.py).
## Keep the authored materials and the nodes used by idle animations.
static func _strip_pad(root: Node3D, part: String) -> void:
	var layers := 1
	if part.begins_with("camp_gate") or part.begins_with("camp_tower") or part == "camp_banner":
		layers = 2
	elif part == "camp_wall":
		layers = 4
	elif part == "camp_totem":
		layers = 5
	var cut := layers * 0.125
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var src := mi.mesh
		var out := ArrayMesh.new()
		for surface in src.get_surface_count():
			var a := src.surface_get_arrays(surface)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var kept := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				if maxf(v[idx[i]].y, maxf(v[idx[i + 1]].y, v[idx[i + 2]].y)) > cut + 0.001:
					kept.append(idx[i])
					kept.append(idx[i + 1])
					kept.append(idx[i + 2])
			if kept.is_empty(): continue
			for i in v.size(): v[i].y = maxf(v[i].y - cut, 0.0)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_INDEX] = kept
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(surface))
		if out.get_surface_count() > 0: mi.mesh = out


## The terrain and tower shaders expect one indexed surface with sRGB vertex
## colours. Duet supplies a linear base colour per material plus vertex lighting.
static func _palette_mesh(mesh: Mesh, mode: String, turn: Basis, factor: Vector3) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		var tint := mat.albedo_color.srgb_to_linear() if mat != null else Color.WHITE
		var glowing := mode == "body" and mat != null and mat.emission_enabled
		var offset := vertices.size()
		for i in v.size():
			var p := turn * v[i] * factor
			if mode == "tile":
				# 24 source columns -> 50 game voxels. Snap shared edges to
				# ±1, sunk path to -0.04, river -0.08, base -0.16, steps +0.96.
				# Recover source lattice coordinates before scaling. Different
				# surfaces can decode the same half-voxel at opposite sides
				# of a rounding boundary. Use symmetric rounding across turns.
				p.x = roundf(roundf(p.x * 8.0) * 25.0 / 12.0) * 0.04
				p.z = roundf(roundf(p.z * 8.0) * 25.0 / 12.0) * 0.04
				p.y = snappedf(p.y * (0.32 if p.y < 0.0 else 0.96), 0.04)
			vertices.append(p)
			normals.append((turn * n[i]).snapped(Vector3.ONE * 0.00001))
			var light: Color = a[Mesh.ARRAY_COLOR][i] if a[Mesh.ARRAY_COLOR] != null else Color.WHITE
			colors.append(Color.MAGENTA if glowing else (tint * light).linear_to_srgb())
		if a[Mesh.ARRAY_INDEX] == null:
			for i in v.size(): indices.append(offset + i)
		else:
			for i: int in a[Mesh.ARRAY_INDEX]: indices.append(offset + i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
