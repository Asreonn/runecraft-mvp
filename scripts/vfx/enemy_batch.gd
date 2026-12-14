extends Node3D
## One body, planar shadow and contact decal batch per enemy model/material.
## Slots store world transforms only. An effect model can take over the body independently of the decal.

const Rig := preload("res://scripts/vfx/enemy_rig.gd")
const PlanarShadow := preload("res://scripts/planar_shadow_node.gd")
const CHUNK_SIZE := 64
const POOL_LIMIT := 32


class Slot:
	var index := -1
	var pose := Transform3D.IDENTITY


class Draws:
	var instances: MultiMesh
	var shadows: MultiMesh
	var slots: Array[Slot] = []

	func write(slot: Slot, pose: Transform3D) -> void:
		if slot.index >= 0:
			if pose == slot.pose:
				return
		else:
			slot.index = slots.size()
			if slot.index == instances.instance_count:
				instances.instance_count += CHUNK_SIZE
				for other in slots:
					_write(other)
			slots.append(slot)
			_set_count()
		slot.pose = pose
		_write(slot)

	func remove(slot: Slot) -> void:
		if slot.index < 0:
			return
		var last: Slot = slots.pop_back()
		if last != slot:
			last.index = slot.index
			slots[last.index] = last
			_write(last)
		slot.index = -1
		_set_count()

	func _write(slot: Slot) -> void:
		instances.set_instance_transform(slot.index, slot.pose)

	func _set_count() -> void:
		instances.visible_instance_count = slots.size()


class Group:
	var rig: Rig
	var limbs: Array[Draws] = []
	var body: Draws
	var contact: Draws
	var pool: Array[Node3D] = []


var _groups: Dictionary[String, Group] = {}


func group_for(key: String, make_model: Callable, contact_mesh: Mesh, contact_material: Material) -> Group:
	if not _groups.has(key):
		var model: Node3D = make_model.call()
		_groups[key] = _make_group(model, contact_mesh, contact_material)
	return _groups[key]


func _make_group(model: Node3D, contact_mesh: Mesh, contact_material: Material) -> Group:
	var group := Group.new()
	group.rig = Rig.new(model)
	if group.rig.parts.is_empty():
		model.free()
		return null
	# Preserve individual surface colours. A MultiMesh override would paint every
	# surface the same colour, so bake any per-surface tint into a shared mesh.
	for part: MeshInstance3D in group.rig.parts:
		var mesh := part.mesh
		var mat: Material
		if mesh.get_surface_count() == 1:
			mat = part.get_active_material(0)
		elif part.get_surface_override_material_count() > 0:
			for i in mesh.get_surface_count():
				if part.get_surface_override_material(i) != null:
					if mesh == part.mesh:
						mesh = mesh.duplicate()
					mesh.surface_set_material(i, part.get_active_material(i))
		var limb := Draws.new()
		limb.instances = _multimesh("Body", mesh, mat, part.cast_shadow, part.extra_cull_margin)
		if part.get_node_or_null("PlanarShadow") != null:
			# One pose buffer for both draws. Even slot swaps during fog,
			# hit flashes and phase changes cannot leave a stale shadow.
			limb.shadows = limb.instances
			var shadow := MultiMeshInstance3D.new()
			shadow.name = "PlanarShadow"
			shadow.top_level = true
			shadow.multimesh = limb.instances
			shadow.extra_cull_margin = part.extra_cull_margin + 2.0
			shadow.material_override = PlanarShadow.material()
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# The path is at y=0, independent of each animated joint's pivot.
			shadow.set_instance_shader_parameter("ground_y", 0.0)
			add_child(shadow, true)
		group.limbs.append(limb)
	group.body = group.limbs[0]
	group.contact = Draws.new()
	group.contact.instances = _multimesh("ContactShadow", contact_mesh, contact_material,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, 0.0)
	model.hide()
	add_child(model)
	return group


func _multimesh(label: String, mesh: Mesh, material: Material, shadow_mode: int, margin: float) -> MultiMesh:
	var draw := MultiMeshInstance3D.new()
	draw.name = label
	draw.top_level = true # The slots already contain world transforms.
	draw.cast_shadow = shadow_mode
	draw.material_override = material
	draw.extra_cull_margin = margin
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.visible_instance_count = 0
	draw.multimesh = mm
	add_child(draw, true)
	return mm


func take_model(group: Group, make_model: Callable, parent: Node3D, pose: Transform3D) -> Node3D:
	var model: Node3D
	if group.pool.is_empty():
		model = make_model.call()
	else:
		model = group.pool.pop_back()
		remove_child(model)
	model.transform = pose
	parent.add_child(model)
	model.show()
	return model


func put_model(group: Group, model: Node3D) -> void:
	if model.get_parent() != null:
		model.get_parent().remove_child(model)
	if group.pool.size() >= POOL_LIMIT:
		model.queue_free()
		return
	model.hide()
	add_child(model)
	group.pool.append(model)
