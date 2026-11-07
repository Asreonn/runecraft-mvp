extends RefCounted
const VFX := preload("res://scripts/vfx.gd")
const Impulse := preload("res://scripts/camera_impulse.gd")

func run(g, t) -> void:
	t.context = "visual_v1/camera"
	var rig = g.cam_rig
	rig.set_process(false)
	seed(192)
	var expected := randf()
	seed(192)
	var pulse := Impulse.new()
	pulse.request(1.0)
	var peak := 0.0
	for i in 60:
		pulse.step(1.0 / 120.0)
		peak = maxf(peak, pulse.offset().length())
	t.check(peak > 0.0 and peak <= Impulse.MAX_VIEW_FRACTION, "short translation stays within 0.25 percent of view")
	t.check(pulse.offset() == Vector2.ZERO and randf() == expected, "effect settles exactly and never consumes game RNG")
	pulse.request(0.4)
	pulse.request(1.0)
	t.check(pulse.strength == 0.4, "crowded hits cannot stack or restart the pulse")
	pulse.enabled = false
	t.check(pulse.offset() == Vector2.ZERO, "disable clears active movement immediately")
	pulse.request(1.0)
	t.check(pulse.strength == 0.0, "disabled effect stays dormant")
	for corner in 4:
		rig.yaw_index = corner
		rig._yaw_goal = rig._yaw_of(corner)
		for zoom: float in [7.0, 24.0, 40.0]:
			rig.focus(g.wb.castle_pos, zoom)
			rig.snap_now()
			var basis: Basis = g.cam.global_basis
			var size: float = g.cam.size
			var center: Vector3 = rig._target
			rig.impulse.clear()
			rig.impact(1.0)
			for frame in 32: rig._process(1.0 / 120.0)
			t.check(g.cam.global_basis.is_equal_approx(basis) and g.cam.size == size and rig._target == center, "corner %d size %.0f preserves angle, zoom, target" % [corner, zoom])
			var vp: Vector2 = g.get_viewport().get_visible_rect().size
			for point: Vector2 in [Vector2.ZERO, Vector2(vp.x, 0), Vector2(0, vp.y), vp]:
				var at: Vector3 = rig.screen_to_ground(point)
				t.check(rig._bounds.grow(0.001).has_point(Vector2(at.x, at.z)), "entire shaken footprint stays in world")
	g.apply_setting("camera_effects", false)
	rig.impact(1.0)
	t.check(not rig.impulse.enabled and rig.impulse.offset() == Vector2.ZERO, "saved accessibility setting reaches rig")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.SETTINGS_PATH))
	t.check(saved.camera_effects == false, "accessibility setting persists in isolated user settings")
	g.apply_setting("camera_effects", true)
	t.check(rig.impulse.enabled, "effect can be reenabled")
	for corner in 4:
		rig.yaw_index = corner
		rig._yaw_goal = rig._yaw_of(corner)
		for edge in [Vector3(-1000, 0, -1000), Vector3(1000, 0, 1000)]:
			rig.focus(edge, 24.0)
			rig.snap_now()
			rig.impulse.clear()
			rig.impact(1.0)
			var inside := true
			for frame in 32:
				rig._process(1.0 / 120.0)
				var vp: Vector2 = g.get_viewport().get_visible_rect().size
				for point: Vector2 in [Vector2.ZERO, Vector2(vp.x, 0), Vector2(0, vp.y), vp]:
					var at: Vector3 = rig.screen_to_ground(point)
					inside = inside and rig._bounds.grow(0.001).has_point(Vector2(at.x, at.z))
			t.check(inside, "corner %d: every impulse frame remains bounded at world edge" % corner)
	# Leave global RNG in a deterministic state for the remaining test file.
	seed(3)

	await preload("res://tests/fixtures/visual_scenarios.gd").settings(g, t)
	t.context = "visual_v1/budgets"
	var v := VFX.new()
	g.add_child(v)
	v.setup(g, g.cam)
	v.set_process(false)
	for i in 300: v.particles(Vector3.ZERO, Color.WHITE, Color.RED, 100)
	t.check(v._emitter_count == VFX.MAX_EMITTERS and v.fx.size() == VFX.MAX_EMITTERS, "particle admission bounded in a crowded burst")
	t.check(v.fx.all(func(f): return f.node.amount <= VFX.MAX_PARTICLES), "per-emitter particle budget")
	v._update_fx(2.0)
	t.check(v.fx.is_empty() and v._emitter_count == 0 and v._particle_pool.size() == VFX.MAX_EMITTERS, "emitters return to bounded pool")
	var emitter_ids := []
	for p in v._particle_pool: emitter_ids.append(p.get_instance_id())
	v.particles(Vector3.ZERO, Color.BLUE, Color.GREEN)
	t.check(emitter_ids.has(v.fx[0].node.get_instance_id()) and v.fx[0].node.visible, "next burst reuses and wakes existing emitter")
	v._update_fx(2.0)
	for i in 300: v.sprite(Vector3.ZERO, "vfx_glow", Color.RED, 0.04, 0.1)
	t.check(v.fx.size() == VFX.MAX_COSMETICS, "transient sprites bounded")
	v._update_fx(1.0)
	t.check(v._mesh_pool.sprite.size() == VFX.MAX_POOL and v.fx.is_empty(), "sprite pool bounded after expiry")
	var pooled_id: int = v._mesh_pool.sprite.back().get_instance_id()
	v.sprite(Vector3.ZERO, "vfx_ring", Color.BLUE, 0.2, 0.3, 0.2, true)
	var sprite: MeshInstance3D = v.fx[0].node
	t.check(sprite.get_instance_id() == pooled_id and sprite.visible and sprite.scale == Vector3.ONE, "pooled sprite resets transform and visibility")
	t.check(not sprite.material_override.no_depth_test and sprite.material_override.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and sprite.material_override.albedo_color == Color.BLUE, "pooled material resets flat/depth/colour state")
	for i in 180: v.link(Vector3.ZERO, Vector3.ONE, "electric", "chain")
	t.check(v.links.size() == VFX.MAX_LINKS, "chain ribbons bounded")
	# Saturating cosmetic admission cannot lose, delay or duplicate a gameplay callback.
	g._spawn("normal", g.camps.camps[0].s)
	var enemy = g.enemies.back()
	var calls := [0]
	for i in 240: v.sprite(Vector3.ZERO, "vfx_glow", Color.WHITE, 0.04, 0.1)
	v.projectile(Vector3.ZERO, enemy, "fire", "fire", func(): calls[0] += 1)
	var flight: float = v.movers[0].dur
	v._update_movers(flight - 0.001)
	t.check(calls[0] == 0 and v.movers.size() == 1, "budget pressure preserves projectile delivery time")
	v._update_movers(0.002)
	v._update_movers(1.0)
	t.check(calls[0] == 1 and v.movers.is_empty(), "budget pressure still delivers exactly once")
	g.remove_child(v)
	v.free()
	t.finish()
