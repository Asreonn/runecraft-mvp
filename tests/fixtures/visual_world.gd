extends RefCounted
## Frozen seed/camera comparisons. The baseline source is retained under artifacts/visual_v1/baseline.
const Scenes := preload("res://tests/fixtures/visual_scenarios.gd")
const Enemy := preload("res://scripts/enemy.gd")
const VFX := preload("res://scripts/vfx.gd")

static func scale_view(e, value: float) -> void:
	preload("res://tests/fixtures/visual_scale.gd").set_view(e, value)

static func freeze_tree(n: Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children(): freeze_tree(child)

static func set_look(g, before: bool) -> void:
	for child in g.get_children():
		if child is DirectionalLight3D:
			child.rotation_degrees = Vector3(-52, -38, 0) if before else Vector3(-48, -22, 0)
			child.light_energy = 0.42 if before else 0.58
			child.directional_shadow_max_distance = 90.0 if before else 85.0
			child.shadow_normal_bias = 1.0 if before else 1.6
			child.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if before else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if child is WorldEnvironment:
			child.environment.ambient_light_energy = 0.18 if before else 0.24
	for e in g.enemies: scale_view(e, 1.3 if before else Enemy.VIEW_SCALE)

static func vfx_source(t, before: bool) -> GDScript:
	var source = VFX
	if before:
		var path := "res://tests/artifacts/visual_v1/baseline/vfx.gd"
		if not t.check(FileAccess.file_exists(path), "original VFX source retained for before frame"): return null
		source = GDScript.new()
		source.source_code = FileAccess.get_file_as_string(path)
		# Adapter for the old inline cleanup visual; no new mechanics in the baseline replay.
		source.source_code += "\nfunc death(e) -> void:\n\tparticles(e.global_position + Vector3(0, 0.4, 0), Color(1, 0.9, 0.8), Color(0.6, 0.25, 0.25), 18, 2.6, 0.1, 0.5)\n"
		if not t.check(source.reload() == OK, "original VFX parses"): return null
	return source

static func swap_vfx(g, t, before: bool, source: GDScript = null) -> void:
	if source == null: source = vfx_source(t, before)
	if source == null: return
	# Old baseline manages shells outside its own subtree.
	for record in g.vfx.fx:
		if is_instance_valid(record.node) and record.node.get_parent() != g.vfx: record.node.queue_free()
	for e in g.enemies:
		if e.has_meta("ice_shell"): e.remove_meta("ice_shell")
	g.remove_child(g.vfx)
	g.vfx.free()
	g.vfx = source.new()
	g.add_child(g.vfx)
	g.vfx.setup(g, g.cam)
	g.vfx.set_process(false)

static func effect_sample(g) -> void:
	for i in mini(12, g.enemies.size()):
		var e = g.enemies[i]
		if i % 3 == 0: g.vfx.tick(e, "fire")
		elif i % 3 == 1: g.vfx.tick(e, "poison")
		else:
			e.frozen_until = g.now + 2.0
			g.vfx.freeze(e, 2.0)
		if i < 4: g.vfx.beam(e.global_position + Vector3(1, 0.4, 1), g.vfx.hit_point(e), "electric")
	if g.enemies.size() >= 12:
		g.vfx.link(g.enemies[4].global_position, g.enemies[7].global_position, "electric", "seker")
		g.vfx.death(g.enemies[11])
	g.vfx._process(0.04)

static func captures(g, t, shot: Callable) -> void:
	# Two contexts: each can be framed even on portrait without pretending castle and camp are adjacent.
	for place: String in ["castle", "camp"]:
		for e in g.enemies: e.free()
		g.enemies.clear()
		# Keep the leading ranks beside the castle even in the narrow 9:16 near view.
		var center_s: float = g.camps.camps[0].s if place == "camp" else g.map.path.size() - 2.5
		var center: Vector3 = g.cell_world(g.camps.camps[0].cell) if place == "camp" else g.wb.castle_pos
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(center.x, -center.z) * 0.5, 12.0))
		# This historical VFX A/B replaces the facade while retaining its enemies.
		g.vfx.enemy_batch_enabled = false
		var actors := Scenes.crowd(g, center_s)
		g.vfx.enemy_batch_enabled = true
		g.camps.update_visibility()
		# Real build on the nearest available cell; no fabricated tower/castle/tent meshes.
		var cells: Array = g.wb.buildable.keys()
		cells.sort_custom(func(a, b): return g.cell_world(a).distance_squared_to(center) < g.cell_world(b).distance_squared_to(center))
		if not cells.is_empty(): g.try_build(cells[0])
		for _i in 10: g.world_rt.process(0.1, 0.0)
		freeze_tree(g)
		for zoom: float in [14.0, 30.0]:
			g.cam_rig.focus(center, zoom)
			g.cam_rig.snap_now()
			var camera: Transform3D = g.cam.global_transform
			for before: bool in [true, false]:
				set_look(g, before)
				await Scenes.settle(t)
				var name := "%s_%s_%s" % [place, "near" if zoom == 14.0 else "far", "before" if before else "after"]
				t.check(g.cam.global_transform == camera, name + " identical camera")
				var screen: Rect2 = g.get_viewport().get_visible_rect()
				t.check(screen.has_point(g.cam.unproject_position(center)) and screen.has_point(g.cam.unproject_position(actors[0].global_position)), name + " context and enemy in screen")
				if shot.is_valid(): await shot.call(name)
			if place == "castle" and zoom == 14.0:
				for candidate: float in [1.5, 1.6, 1.8]:
					for e in actors: scale_view(e, candidate)
					if shot.is_valid(): await shot.call("scale_%.1f" % candidate)
				for e in actors: scale_view(e, Enemy.VIEW_SCALE)
		# Same snapshot/time and VFX seed: compare effect family colours and freeze shell.
		g.cam_rig.focus(actors[0].global_position, 10.0)
		g.cam_rig.snap_now()
		for before: bool in [true, false]:
			set_look(g, before)
			swap_vfx(g, t, before)
			g.paused = false
			seed(73)
			effect_sample(g)
			g.paused = true
			await Scenes.settle(t)
			if shot.is_valid(): await shot.call(place + "_effects_" + ("before" if before else "after"))
		set_look(g, false)
	# An identical frozen world makes the tiny translation and its complete recovery reviewable.
	g.cam_rig.impulse.enabled = true
	g.cam_rig.impulse.clear()
	g.cam_rig.snap_now()
	var calm: Transform3D = g.cam.global_transform
	if shot.is_valid(): await shot.call("camera_calm_before")
	g.cam_rig.impact(0.85)
	g.cam_rig.impulse.step(1.0 / 60.0)
	g.cam_rig._apply_view()
	t.check(g.cam.global_basis == calm.basis and not g.cam.global_position.is_equal_approx(calm.origin), "camera impulse translates without tilt")
	if shot.is_valid(): await shot.call("camera_impulse_after")
	g.cam_rig.impulse.step(1.0)
	g.cam_rig._apply_view()
	t.check(g.cam.global_transform.is_equal_approx(calm), "camera impulse recovers exact frozen view")
	if shot.is_valid(): await shot.call("camera_settled_after")
