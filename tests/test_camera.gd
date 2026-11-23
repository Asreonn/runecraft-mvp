extends RefCounted
## AF12: actual projected ground corners at the extended zoom limit, edges and every Q/E transition.
const Rig := preload("res://scripts/camera_rig.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1440, 1080), Vector2i(2560, 1080), Vector2i(1080, 1920)]


func inside(rig, size: Vector2i) -> bool:
	for pixel: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), Vector2(size)]:
		var hit: Variant = rig.screen_to_ground(pixel)
		if not hit is Vector3 or not rig._bounds.grow(0.001).has_point(Vector2(hit.x, hit.z)):
			return false
	return true


func run(g, t) -> void:
	t.context = "camera/AF12"
	t.check(is_equal_approx(g.cam_rig.max_size, 52.0), "large world zoom limit is 52 (+30 percent)")
	t.check(g.map.apron == 24 and g.cam_rig.overscroll == 0.0, "24 tile apron and strict bounds remain")
	var bounds: Rect2 = g.cam_rig._bounds
	var targets: Array[Vector3] = []
	for x: float in [-1000.0, 0.0, 1000.0]:
		for z: float in [-1000.0, 0.0, 1000.0]:
			targets.append(Vector3(bounds.get_center().x + x, 0, bounds.get_center().y + z))
	for size: Vector2i in SIZES:
		var viewport := SubViewport.new()
		viewport.size = size
		t.root.add_child(viewport)
		var rig := Rig.new()
		viewport.add_child(rig)
		var cam := Camera3D.new()
		rig.add_child(cam)
		rig.setup(cam, bounds, targets[4], 24.0)
		rig.set_process(false)
		t.check(rig.max_size == 52.0 and rig.pitch_deg == 45.0, "%s rig default preserves fixed pitch and extended limit" % size)
		for corner in 4:
			rig.rotate_step(1)
			rig.snap_now()
			for target: Vector3 in targets:
				rig.focus(target, 1000.0)
				rig.snap_now()
				t.check(is_equal_approx(cam.size, 52.0) and inside(rig, size), "%s corner %d max view contained at %s" % [size, corner, target])
			# Test both turn directions, including intermediate axis-aligned views and impulse at an edge.
			for direction in [-1, 1]:
				rig.rotate_step(direction)
				rig.impact(1.0)
				var contained := true
				var pitch_fixed := true
				for frame in 61:
					rig._process(1.0 / 120.0)
					contained = contained and inside(rig, size)
					pitch_fixed = pitch_fixed and is_equal_approx(cam.global_basis.z.dot(Vector3.UP), sin(PI / 4.0))
				t.check(contained and pitch_fixed and not rig._rotating, "%s corner %d Q/E direction %d entire smooth turn stays bounded at 45 degrees" % [size, corner, direction])
				t.check(is_equal_approx(absf(cam.global_basis.x.x), sqrt(0.5)), "turn finishes at a diagonal yaw")
		# Smaller/classic worlds and old apron sizes still take priority over the requested zoom limit.
		rig.setup(cam, Rect2(-13, -39, 68, 52), Vector3.ZERO, 52.0)
		for i in 30: rig.zoom_at(1.15, Vector2(size) * 0.5)
		for frame in 120: rig._process(1.0 / 60.0)
		t.check(cam.size < 52.0 and inside(rig, size), "%s small world fit cannot expose blank ground" % size)
		var far_size: float = cam.size
		rig.zoom_at(1.0 / 1.15, Vector2(size) * 0.5)
		for frame in 120: rig._process(1.0 / 60.0)
		t.check(cam.size < far_size - 0.1 and inside(rig, size), "wheel-in responds immediately after saturated wheel-out")
		viewport.free()
	g.cam_rig.focus(g.wb.castle_pos, g.cam_rig.max_size)
	g.cam_rig.snap_now()
	g.vfx.kit.step(0.0)
	t.check(is_equal_approx(g.vfx.kit.lod, float(Styles.budget().far_lod)), "existing far VFX budget engages at size 52")
	t.finish()
