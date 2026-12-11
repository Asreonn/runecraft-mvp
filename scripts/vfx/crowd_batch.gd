extends Node3D
## Display-only instances. IDs survive buffer growth and swap-with-last removal.
const GLB := preload("res://scripts/glb.gd")
const VoxelSnap := preload("res://scripts/voxel_snap.gd")
const CROWD_MAX := 1200
const CHUNK_SIZE := 64
const FADE_S := 0.18

class Batch extends MultiMeshInstance3D:
	var ids: Array[int] = []
	var bounds: AABB

class Instance:
	var batch: Batch
	var slot: int
	var scale: float
	var pose: Transform3D
	var drawn: Transform3D
	var weight := 0.0
	var elapsed := 0.0
	var retiring := false
	var shrink_from := 1.0

static var _meshes: Dictionary[String, ArrayMesh] = {}
var _batches: Dictionary[String, Batch] = {}
var _instances: Dictionary[int, Instance] = {}
var _dirty: Dictionary[int, Instance] = {}
var _animating: Dictionary[int, Instance] = {}
var _next_id := 1


func count() -> int:
	# A shrinking instance occupies a slot until its animation completes.
	return _instances.size()


func add(rel: String, pos: Vector3, scale: float, yaw: float) -> int:
	if count() >= CROWD_MAX:
		return -1
	var batch := _batch(rel)
	var mm := batch.multimesh
	var slot := batch.ids.size()
	if slot == mm.instance_count:
		mm.instance_count += CHUNK_SIZE
		# Resizing a MultiMesh clears the buffer. Restore only the allocated prefix.
		for old_id in batch.ids:
			var old := _instances[old_id]
			mm.set_instance_transform(old.slot, old.drawn)
	var id := _next_id
	_next_id += 1
	var entry := Instance.new()
	entry.batch = batch
	entry.slot = slot
	entry.scale = scale
	entry.pose = _pose(entry, pos, yaw)
	entry.drawn = _scaled_pose(entry)
	_instances[id] = entry
	_animating[id] = entry
	batch.ids.append(id)
	mm.set_instance_transform(slot, entry.drawn)
	mm.visible_instance_count = batch.ids.size()
	return id


func move(id: int, pos: Vector3, yaw: float) -> void:
	var entry: Instance = _instances.get(id)
	if entry == null or entry.retiring:
		return
	var pose := _pose(entry, pos, yaw)
	if pose != entry.pose:
		entry.pose = pose
		_dirty[id] = entry


func remove(id: int) -> void:
	var entry: Instance = _instances.get(id)
	if entry == null or entry.retiring:
		return
	entry.retiring = true
	entry.shrink_from = entry.weight
	entry.elapsed = 0.0
	_animating[id] = entry


func step(dt: float) -> void:
	for id in _animating.keys():
		var entry := _animating[id]
		entry.elapsed = minf(entry.elapsed + dt, FADE_S)
		var fraction := entry.elapsed / FADE_S
		if entry.retiring and fraction >= 1.0:
			_release(id, entry)
			continue
		entry.weight = entry.shrink_from * (1.0 - fraction) if entry.retiring else fraction
		_dirty[id] = entry
		if fraction >= 1.0:
			_animating.erase(id)
	for entry in _dirty.values():
		var xf := _scaled_pose(entry)
		if xf != entry.drawn:
			entry.drawn = xf
			entry.batch.multimesh.set_instance_transform(entry.slot, xf)
	_dirty.clear()


func _release(id: int, entry: Instance) -> void:
	var batch := entry.batch
	var mm := batch.multimesh
	var last: int = batch.ids.pop_back()
	if id != last:
		var moved := _instances[last]
		moved.slot = entry.slot
		batch.ids[entry.slot] = last
		mm.set_instance_transform(moved.slot, moved.drawn)
	mm.visible_instance_count = batch.ids.size()
	_dirty.erase(id)
	_animating.erase(id)
	_instances.erase(id)


func _batch(rel: String) -> Batch:
	if not _batches.has(rel):
		if not _meshes.has(rel):
			var model := GLB.instance(rel)
			_meshes[rel] = _bake_mesh(model)
			model.free()
		var batch := Batch.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _meshes[rel]
		mm.visible_instance_count = 0
		batch.multimesh = mm
		batch.bounds = mm.mesh.get_aabb()
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
		_batches[rel] = batch
	return _batches[rel]


static func _pose(entry: Instance, pos: Vector3, yaw: float) -> Transform3D:
	var basis := Basis(Vector3.UP, VoxelSnap.quarter(yaw)).scaled(Vector3.ONE * entry.scale)
	pos.y = VoxelSnap.snap_scalar(pos.y)
	# Match VoxelSnap's horizontal mesh-edge alignment for off-centre pivots.
	var edge := (Transform3D(basis, Vector3.ZERO) * entry.batch.bounds).position
	pos.x = VoxelSnap.snap_scalar(pos.x + edge.x) - edge.x
	pos.z = VoxelSnap.snap_scalar(pos.z + edge.z) - edge.z
	return Transform3D(basis, pos)


static func _scaled_pose(entry: Instance) -> Transform3D:
	return Transform3D(entry.pose.basis.scaled(Vector3.ONE * entry.weight), entry.pose.origin)


static func _bake_mesh(model: Node3D) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	_bake_parts(model, Transform3D.IDENTITY, mesh)
	return mesh


static func _bake_parts(part: Node, parent_xf: Transform3D, out: ArrayMesh) -> void:
	var xf := parent_xf
	if part is Node3D:
		xf *= part.transform
	if part is MeshInstance3D and part.mesh != null:
		var source: ArrayMesh = part.mesh
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			var primitive := source.surface_get_primitive_type(surface)
			if xf != Transform3D.IDENTITY:
				_bake_transform(arrays, xf, primitive)
			out.add_surface_from_arrays(primitive, arrays)
			out.surface_set_material(out.get_surface_count() - 1, part.get_active_material(surface))
	for child in part.get_children():
		_bake_parts(child, xf, out)


static func _bake_transform(arrays: Array, xf: Transform3D, primitive: int) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_VERTEX] = xf * vertices
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var normal_basis := xf.basis.inverse().transposed()
		for i in normals.size():
			normals[i] = (normal_basis * normals[i]).normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals
	var mirrored := xf.basis.determinant() < 0.0
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		for i in range(0, tangents.size(), 4):
			var t := (xf.basis * Vector3(tangents[i], tangents[i + 1], tangents[i + 2])).normalized()
			tangents[i] = t.x
			tangents[i + 1] = t.y
			tangents[i + 2] = t.z
			if mirrored:
				tangents[i + 3] = -tangents[i + 3]
		arrays[Mesh.ARRAY_TANGENT] = tangents
	if mirrored and primitive == Mesh.PRIMITIVE_TRIANGLES:
		var indices: PackedInt32Array
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			indices.resize(vertices.size())
			for i in indices.size():
				indices[i] = i
		for i in range(0, indices.size(), 3):
			var first := indices[i]
			indices[i] = indices[i + 1]
			indices[i + 1] = first
		arrays[Mesh.ARRAY_INDEX] = indices
