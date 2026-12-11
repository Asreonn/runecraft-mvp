extends RefCounted
## Real support boundaries, route-direction cards and complete capture inventory.
## Headless tests inspect transforms, clocks and runtime handlers, never pixels.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Routes := preload("res://scripts/combat_routes.gd")
const Support := preload("res://scripts/enemy_support.gd")
const Lab := preload("res://tests/visual/vfx_showcase.gd")
const Validation := preload("res://scripts/dev/vnext_validation.gd")

class RecordingBatch extends "res://scripts/vfx/vfx_batch.gd":
	var calls: Array = []
	func decal(t0: float, pos: Vector3, yaw: float, diameter: float, life: float, shape: int, seed: float, c: Color, param := 0.0) -> void:
		calls.append({"diameter": diameter, "pos": pos, "shape": shape})
		super.decal(t0, pos, yaw, diameter, life, shape, seed, c, param)

func _flow(kit: Kit) -> Array:
	return kit.anims.filter(func(row): return row.kind == "flow")

func _camera_corner(g, corner: int) -> void:
	g.cam_rig.rotate_step(posmod(corner - g.cam_rig.yaw_index + 2, 4) - 2)
	g.cam_rig.snap_now()

func _tick(g, lab, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		g.now += 1.0 / 60.0
		lab._run_queue()
		g.combat.step_scheduled(1.0 / 60.0)
		g.combat.update_fields(1.0 / 60.0)
		g.vfx._process(1.0 / 60.0)
		lab._refresh_fixture_evidence()
		for e in lab.crowd:
			for status in e.st.values():
				if status.has("left"): status.left = maxf(0.0, float(status.left) - 1.0 / 60.0)

func _reset(g, lab) -> void:
	g.combat.reset()
	g.vfx.monitor.clear()
	g.vfx.kit.clear_all()
	lab.queue.clear()
	lab._reset_enemy_fixtures()
	for tower in lab.towers:
		for trap in tower.traps:
			if is_instance_valid(trap.node): trap.node.queue_free()
		tower.traps.clear()
	for e in lab.crowd:
		e.st.clear()
		e.frozen_until = -1.0
		e.stun_until = -1.0
		g.vfx.monitor._seen_ids[e.eid] = true
		g.vfx.monitor._route_samples[e.eid] = float(e.s)

func run(g, t) -> void:
	t.context = "vfx_r6/capture_clock"
	var fixed: Array[float] = []
	for i in 8: fixed.append(1.0 / 60.0)
	t.check(Lab.capture_clock_valid(fixed), "measured 60 FPS clock accepted without inspecting consumed engine arguments")
	t.check(not Lab.capture_clock_valid([1.0 / 60.0]), "short clock sample refused")
	for delta in [1.0 / 30.0, 1.0 / 120.0, 0.017, NAN, INF]:
		var changed: Array[float] = fixed.duplicate()
		changed[4] = delta
		t.check(not Lab.capture_clock_valid(changed), "non-fixed engine delta refused: " + str(delta))
	g.vfx.set_process(false)
	g.vfx.set_cosmetics(true)
	g.speed = 1.0
	g.paused = false
	var kit: Kit = g.vfx.kit
	var mon = g.vfx.monitor
	var actors: Array = []
	var base: float = float(g.camps.camps[0].s)
	for kind in ["normal", "brute", "fast", "shielded", "support"]:
		g._spawn(kind, base + float(actors.size()) * 0.3)
		var e = g.enemies.back()
		e.visible = true
		e.navigation = null
		e.spawn_s = 0.0
		e.control_resist = 0.0
		e.sync_position()
		Validation.reveal(g, e.cell(), 10.0)
		actors.append(e)
	var lab: Node = Lab.new()
	lab.game = g
	lab.crowd = actors
	for i in 2:
		var tower = t.build(g)
		tower.configure_body("current" if i == 0 else "prism", 1)
		tower.set_rune(g.rl.parse("fire5"))
		lab.towers.append(tower)
	lab._build_catalog()
	_reset(g, lab)
	t.context = "vfx_r6/inventory"
	t.check(lab.catalog_errors().is_empty(), "all 12 groups match the independent inventory", str(lab.catalog_errors()))
	var removed: Dictionary = lab.catalog.pop_back()
	# The last entry is live; delete an actual required sample too.
	var sample: Dictionary = lab.catalog.pop_back()
	t.check(not lab.catalog_errors().is_empty(), "entire missing sample fails catalogue coverage")
	lab.catalog.append(sample)
	lab.catalog.append(removed)
	t.context = "vfx_r6/group_filter"
	for group in ["beam", "death"]:
		var selected: Array = lab.catalog.filter(func(c): return Lab.matches_capture(c, group, ""))
		var expected: Array = lab.catalog.filter(func(c): return c.group == group)
		t.check(not selected.is_empty() and selected == expected, "exact group capture matches the real " + group + " catalogue")
		t.check(selected.all(func(c): return c.group == group), "same word in another sample name never leaks into " + group)
	for entry in lab.catalog:
		if entry.name in ["pierce beam", "champion death", "death wave"]:
			var group: String = "beam" if entry.name == "pierce beam" else "death"
			t.check(not Lab.matches_capture(entry, group, ""), "exact filter excludes cross-group name: " + entry.name)
			t.check(Lab.matches_capture(entry, "", str(entry.name)), "full sample search still finds: " + entry.name)
			t.check(not Lab.matches_capture(entry, group, group), "free text cannot bypass exact group: " + entry.name)
	t.context = "vfx_r6/support"
	var source = lab._enemy("support")
	# 4 Dec (ENEMIES_V3 §3): live supports are area auras (enemy_fx); these checks cover the legacy pulse visuals
	source.support = {"period": 4.0, "radius": 2.5, "heal_fraction": 0.025, "heal_flat": 0.0, "status_shorten": 0.2, "buff_duration": 2.5, "armor_up": 0.1, "control_resist_up": 0.12}
	source.support_next_at = -1.0
	# Dummy MultiMesh reads return identity; capture the real batch submission
	# without treating dummy renderer readback as evidence of GPU geometry.
	var original_batch = kit.ground_soft
	var submissions: RecordingBatch = RecordingBatch.new()
	submissions.setup(original_batch.mat.shader, original_batch.capacity, true, kit.noise)
	kit.add_child(submissions)
	kit.ground_soft = submissions
	for radius in [1.0, 3.0]:
		_reset(g, lab)
		source.support = {"period": 4.0, "radius": 2.5, "heal_fraction": 0.025, "heal_flat": 0.0, "status_shorten": 0.2, "buff_duration": 2.5, "armor_up": 0.1, "control_resist_up": 0.12}
		source.support.radius = radius
		submissions.calls.clear()
		source.support_next_at = g.now + 0.1
		mon._support_cast(source, g.now)
		g.now += 0.1
		Support.step(source, g.enemies, g.now)
		mon._support_cast(source, g.now)
		t.check(submissions.calls.size() == 1 and is_equal_approx(float(submissions.calls[0].diameter), radius * 4.0), "support footprint submission diameter tracks actual R=" + str(radius * 2.0), str(submissions.calls))
		var surfaces: Array = kit.anims.filter(func(a): return a.kind == "area_surface")
		t.check(surfaces.size() == 1 and is_equal_approx(surfaces[0].node.scale.x, radius * 4.0), "support interior uses the same real disk")
		t.check(not mon.support_contacts.is_empty(), "support actually contacts allies")
		for contact in mon.support_contacts:
			t.check(float(contact.distance) <= float(contact.radius), "ally contact inside mechanical support radius")
		kit.step(1.0)
		t.check(kit.anims.is_empty(), "support pulse returns to pool after expiry")
	kit.ground_soft = original_batch
	submissions.free()
	_reset(g, lab)
	source.support = {"period": 4.0, "radius": 2.5, "heal_fraction": 0.025, "heal_flat": 0.0, "status_shorten": 0.2, "buff_duration": 2.5, "armor_up": 0.1, "control_resist_up": 0.12}
	source.support_next_at = -1.0
	lab._stage_support(3.0, true)
	_tick(g, lab, 0.3)
	t.check(lab._fixture_evidence_valid("support suppressed"), "real support clock triggers suppressed-ally composition")
	t.check(mon.support_contacts.any(func(c): return c.event == "support_suppressed"), "poison suppression selects fizzle at real ally contact")
	t.context = "vfx_r6/control"
	for kind in ["push", "gather", "stream"]:
		for direction in [-1.0, 1.0]:
			g.cam_rig.focus(actors[2].global_position, 10.0)
			_camera_corner(g, 0)
			var base_basis: Basis = g.cam.global_basis
			for corner in [0, 1]:
				_reset(g, lab)
				g.cam_rig.focus(actors[2].global_position, 10.0)
				_camera_corner(g, corner)
				var expected_basis: Basis = Basis(Vector3.UP, float(corner) * PI * 0.5) * base_basis
				t.check(g.cam.global_basis.is_equal_approx(expected_basis), "real camera basis follows rotate_step at corner " + str(corner))
				if corner == 1:
					t.check(is_zero_approx(base_basis.x.dot(g.cam.global_basis.x)), "turned control camera has a measured 90 degree yaw")
				lab._stage_control(kind, direction)
				if kind == "stream": _tick(g, lab, 0.14)
				var flows: Array = _flow(kit)
				t.check(not flows.is_empty(), "%s %s corner %s produces travelling pack cards" % [kind, direction, corner])
				if flows.is_empty(): continue
				var record: Dictionary = flows[0]
				var points: Array = record.points
				var start: Vector3 = record.node.position
				var age: float = float(record.age)
				kit.step(0.08)
				var travel: Vector3 = record.node.position - start
				var tangent: Vector3 = points.back() - points[0]
				t.check(travel.dot(tangent) > 0.0, "pack moves toward the observed destination through camera turn")
				t.check(float(record.age) > age, "direction card progresses on kit clock")
				var expected_tangent: Vector3 = actors[2].path.sample_baked((float(actors[2].s) + 0.05) * 2.0) - actors[2].path.sample_baked((float(actors[2].s) - 0.05) * 2.0)
				t.check(tangent.dot(expected_tangent) * direction > 0.0, "opposite control directions produce opposite route traces")
				kit.step(1.0)
				t.check(_flow(kit).is_empty(), "direction cards are pooled after termination")
	t.context = "vfx_r6/fixtures"
	var required: Array = ["wind", "imprint", "crystal", "trap set / trigger", "route_current", "route_vortex", "prime", "trailing", "haste"]
	for name in required:
		_reset(g, lab)
		var entries: Array = lab.catalog.filter(func(c): return c.name == name and (name != "wind" or c.group == "projectile"))
		t.check(entries.size() == 1, "required function fixture exists exactly once: " + name)
		if entries.size() != 1: continue
		entries[0].fn.call(0)
		_tick(g, lab, 0.4)
		if name in ["trap set / trigger", "route_current", "route_vortex"]:
			t.check(lab._fixture_evidence_valid(name), "fixture has real runtime emission: " + name, str(lab.fixture_events))
		if name in ["route_current", "route_vortex"]:
			t.check(not g.combat.fields.is_empty() and not g.vfx.field_nodes.is_empty(), "route field remains visible during mechanical lifetime")
			_tick(g, lab, 2.4)
			t.check(g.combat.fields.is_empty() and g.vfx.field_nodes.is_empty(), "route field expires through real runtime handler")
		if name in ["prime", "trailing", "haste"]:
			for e in actors: mon._statuses(e, g.now, 0.2)
			t.check(mon.status_last.values().any(func(kinds): return name in kinds), name + " observed during its status lifetime")
			_tick(g, lab, 1.4)
			for e in actors: mon._statuses(e, g.now, 0.2)
			t.check(not mon.status_last.values().any(func(kinds): return name in kinds), name + " removed after status expiry")
		if name == "imprint":
			for e in actors: mon._statuses(e, g.now, 0.2)
			t.check(mon.status_last.values().any(func(kinds): return "imprint" in kinds), "imprint observed as a live status")
			_tick(g, lab, 1.4)
			t.check(not mon._loops.keys().any(func(key): return str(key).ends_with("|imprint")), "imprint loop releases on real status expiry")
		if name == "crystal":
			t.check(kit.anims.any(func(a): return a.kind == "action_stone"), "crystal death actually emits crystallized shards")
	_reset(g, lab)
	_camera_corner(g, 0)
	lab.free()
	t.finish()
