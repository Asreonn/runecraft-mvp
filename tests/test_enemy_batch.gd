extends RefCounted

const Enemy := preload("res://scripts/enemy.gd")
const Batch := preload("res://scripts/vfx/enemy_batch.gd")
const PlanarShadow := preload("res://scripts/planar_shadow_node.gd")
const StatusSkin := preload("res://scripts/vfx/status_skin.gd")
const Fp := preload("res://scripts/world/footprints.gd")


func _spawn(g, kind: String):
	g._spawn(kind, g.camps.camps[0].s, 99, -1, null, -1, true, false, 0)
	var e = g.enemies.back()
	e.visible = true
	e.scale = Vector3.ONE
	e.refresh_visual(g.now, 0.0)
	return e


func _mesh(model: Node3D) -> MeshInstance3D:
	return model.find_children("*", "MeshInstance3D", true, false)[0]


func _remove(g, e) -> void:
	g.enemies.erase(e)
	e.free()


func run(g, t) -> void:
	t.context = "enemy_batch"
	# The planar per-limb path first (models without a pre-rendered footprint); the atlas-enabled path is proven below.
	Fp.disabled = true
	for kind: String in Enemy.DEFAULT_TYPES:
		var e = _spawn(g, kind)
		var group: Batch.Group = e._batch_group
		if not t.check(group != null and e.model == null and e.contact_shadow == null, kind + " uses all three passes without per-enemy render nodes"):
			continue
		var reference := Enemy.new()
		g.add_child(reference)
		reference.setup(e.eid, kind, 100.0, e.path, g.spec)
		reference.s = e.s
		reference.navigation = e.navigation
		reference.lateral_offset = e.lateral_offset
		reference.hp = e.hp
		reference.max_hp = e.max_hp
		reference.refresh_visual(g.now, 0.06)
		e.refresh_visual(g.now, 0.06)
		var part := _mesh(reference.model)
		t.check(group.body.instances.mesh == part.mesh and group.body.shadows.mesh == part.mesh,
			kind + " body and planar shadow share the reference mesh")
		t.check(group.body.instances.visible_instance_count == 1 and group.body.shadows.visible_instance_count == 1
			and e._body_slot.pose.is_equal_approx(part.global_transform)
			and e._contact_slot.pose.is_equal_approx(reference.contact_shadow.global_transform),
			kind + " animated body, shadow and planted contact retain the node transforms")
		t.check(not group.body.instances.use_colors and not group.body.instances.use_custom_data
			and not group.body.shadows.use_colors and not group.body.shadows.use_custom_data
			and not group.contact.instances.use_colors and not group.contact.instances.use_custom_data,
			kind + " uses only per-instance transforms")
		reference.free()
		_remove(g, e)

	var actors := []
	for i in Batch.CHUNK_SIZE + 3:
		actors.append(_spawn(g, "normal"))
	var group: Batch.Group = actors[0]._batch_group
	var last = actors.back()
	last.position += Vector3(1.0, 0.3, 0.5)
	last.force_update_transform()
	var last_body: Transform3D = last._body_slot.pose
	var last_contact: Transform3D = last._contact_slot.pose
	t.check(group.body.instances.instance_count == Batch.CHUNK_SIZE * 2 and group.contact.instances.instance_count == Batch.CHUNK_SIZE * 2
		and group.body.shadows.instance_count == Batch.CHUNK_SIZE * 2, "all three passes grow by chunks")
	actors[2].hide()
	t.check(last._body_slot.index == 2 and last._body_slot.pose == last_body and last._contact_slot.index == 2
		and last._contact_slot.pose == last_contact, "fog hide swap-removes both slots and preserves the moved poses")
	actors[2].show()
	t.check(group.body.instances.visible_instance_count == actors.size() and group.contact.instances.visible_instance_count == actors.size(),
		"revealing an enemy restores both slots")
	t.check(last_body.origin.x > actors[0]._body_slot.pose.origin.x + 0.5
		and last_contact.origin.y > actors[0]._contact_slot.pose.origin.y + 0.2,
		"root-only movement updates the batch even without animation refresh")

	var reentered = actors[3]
	g.remove_child(reentered)
	var removed: bool = reentered._body_slot.index < 0 and reentered._contact_slot.index < 0
	g.add_child(reentered)
	t.check(removed and reentered._body_slot.index >= 0 and reentered._contact_slot.index >= 0,
		"leaving and reentering the scene tree releases and restores slots")

	var hit = actors[0]
	var lane_path = hit.path   # kept: the atlas section below runs after every actor is freed
	hit.flash = 0.12
	hit.refresh_visual(g.now, 0.02)
	var flash_model: Node3D = hit.model
	var material := _mesh(flash_model).get_active_material(0) as BaseMaterial3D
	t.check(hit._body_slot.index < 0 and hit._contact_slot.index >= 0 and material.emission_enabled
		and material.emission == Color.WHITE and is_equal_approx(material.emission_energy_multiplier, 1.0),
		"hit flash keeps the exact node material and one contact decal")
	hit.refresh_visual(g.now, 0.12)
	# 6 Dec perf: emission stays enabled (black, energy 0) so the flash never switches the shader variant
	t.check(hit.model == null and hit._body_slot.index >= 0 and is_zero_approx(material.emission_energy_multiplier), "flash expiry restores the ordinary body")
	var frozen = actors[1]
	frozen.frozen_until = g.now + 1.0
	frozen.refresh_visual(g.now, 0.01)
	t.check(frozen.model == flash_model and material.emission_enabled and material.emission.is_equal_approx(Color(0.6, 0.85, 1.0))
		and is_equal_approx(material.emission_energy_multiplier, 0.9), "freeze reuses the pooled body with the baseline tint")
	var skin := StatusSkin.new()
	var skin_el := func(_status): return "fire"
	skin.apply(frozen, ["burn"], skin_el, frozen.model_bounds, g.now)
	frozen.refresh_visual(g.now + 1.1, 0.0)
	t.check(frozen.model == flash_model and _mesh(frozen.model).material_overlay == skin.mat and is_zero_approx(material.emission_energy_multiplier),
		"status overlay holds the same node after thaw")
	skin.clear_carriers()
	t.check(frozen.model == null and frozen._body_slot.index >= 0, "clearing the skin returns the enemy to the batch")

	var tinted_spec: Dictionary = g.spec.duplicate(true)
	tinted_spec.enemies.normal["tint"] = "#804020"
	var tinted := Enemy.new()
	g.add_child(tinted)
	tinted.setup(50001, "normal", 100.0, hit.path, tinted_spec, 1, 1, g.vfx.enemy_batch())
	tinted.refresh_visual(g.now, 0.0)
	var tint_group: Batch.Group = tinted._batch_group
	var tint_draw := g.vfx._enemy_batch.get_children().filter(func(n):
		return n is MultiMeshInstance3D and n.multimesh == tint_group.body.instances)[0] as MultiMeshInstance3D
	var tint := tint_draw.multimesh.mesh.surface_get_material(0) as BaseMaterial3D
	var original := group.body.instances.mesh.surface_get_material(0) as BaseMaterial3D
	t.check(tint_group != group and tint_group.body.shadows == tint_group.body.instances
		and tint_group.body.shadows.mesh.get_faces() == group.body.shadows.mesh.get_faces()
		and tint.albedo_color.is_equal_approx(original.albedo_color * Color("#804020")), "elemental tint splits the batch by material")
	t.check(g.vfx._enemy_batch.get_children().any(func(n):
		return n is MultiMeshInstance3D and n.multimesh == tint_group.body.shadows and n.material_override == PlanarShadow.material()), "planar pass uses the live shared shadow material")
	tinted.free()

	var dying = actors.pop_back()
	dying.play_death()
	t.check(dying.model != null and dying.contact_shadow != null and not dying.hp_bar.visible
		and dying._body_slot.index < 0 and dying._contact_slot.index < 0,
		"death releases all live slots and begins the original node tween")
	_remove(g, dying)
	for e in actors:
		_remove(g, e)
	t.check(group.body.instances.visible_instance_count == 0 and group.body.shadows.visible_instance_count == 0
		and group.contact.instances.visible_instance_count == 0, "freeing actors releases every slot")

	# Enabling the static atlas must never freeze a moving rig.
	Fp.disabled = false
	var fb := Batch.new()
	g.add_child(fb)
	var fe := Enemy.new()
	g.add_child(fe)
	fe.setup(50002, "normal", 100.0, lane_path, g.spec, 1, 1, fb)
	fe.visible = true
	fe.refresh_visual(g.now, 0.0)
	var fg: Batch.Group = fe._batch_group
	if t.check(Fp.has(fe._asset) and fg != null, "atlas contains this model", fe._asset):
		t.check(fg.limbs.all(func(l): return l.shadows == l.instances and l.shadows.visible_instance_count == 1),
			"every limb projects the exact live pose buffer even with an atlas entry")
		var passes := fb.get_children().filter(func(n): return n is MultiMeshInstance3D and n.material_override == PlanarShadow.material())
		t.check(passes.size() == fg.limbs.size() and passes.all(func(n): return n.get_instance_shader_parameter("ground_y") == 0.0),
			"one projection per limb uses the same road plane")
		fe.flash = 0.12
		fe.refresh_visual(g.now, 0.02)
		t.check(fe.model != null and fe.model.find_children("PlanarShadow", "", true, false).size() == fg.limbs.size()
			and fg.limbs.all(func(l): return l.shadows.visible_instance_count == 0), "node takeover projects only the live node pose")
		fe.play_death()
		t.check(fe.model != null and not fe.model.find_children("PlanarShadow", "", true, false).is_empty()
			and fe.get_node_or_null("FootprintShadow") == null, "death keeps the animated shadow without a second footprint")
	fe.free()
	fb.free()
	t.finish()
