extends RefCounted
## Status badge zoom LOD (quality pass 2026-11-27, contract §7): near zoom keeps the full four-badge row; far zoom
## simplifies gradually (smaller badges, fewer slots, top priority kept) as a continuous function of the camera size
## (no threshold flicker); the boss and the selected enemy always keep the full row; statuses and durations are never
## removed or changed by the LOD.
const VFX := preload("res://scripts/vfx.gd")


func run(g, t) -> void:
	t.context = "status_badge_lod"
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	var skin = v.monitor.skin
	t.check(skin.icon_mat.shader.code.contains("far_lod") and skin.icon_mat.shader.code.contains("ic_focus"), "the badge shader has the zoom LOD and focus inputs")
	g._spawn("normal", g.camps.camps[0].s)
	var e = g.enemies.back()
	e.visible = true
	for k in ["burn|sk", "poison|sk", "wet|sk", "slow|sk"]:
		e.st[k] = {"left": 3.0, "stacks": 1, "element": {"burn|sk": "fire", "poison|sk": "poison", "wet|sk": "water", "slow|sk": "ice"}[k]}
	v.monitor._statuses(e, g.now, .12)
	var node: MeshInstance3D = e.get_node_or_null("StatusIcons")
	t.check(node != null and skin.badges_of(e).size() == 4, "four statuses → four badges")
	# continuous, monotonic in the camera size
	var prev := -1.0
	var mono := true
	var smooth := true
	var last := 0.0
	for i in 101:
		var size := 8.0 + 44.0 * i / 100.0
		skin.set_zoom(size)
		mono = mono and skin.far_lod >= prev - 1e-6
		if i > 0: smooth = smooth and absf(skin.far_lod - last) < 0.06
		prev = skin.far_lod
		last = skin.far_lod
	t.check(mono and smooth, "the LOD rises smoothly with the zoom (no jumps)")
	skin.set_zoom(24.0)
	t.check(skin.far_lod == 0.0 and is_equal_approx(float(skin.icon_mat.get_shader_parameter("far_lod")), 0.0), "opening zoom 24: full badges")
	skin.set_zoom(52.0)
	t.check(is_equal_approx(skin.far_lod, 1.0) and is_equal_approx(float(skin.icon_mat.get_shader_parameter("far_lod")), 1.0), "max zoom-out 52: simplest row")
	t.check(skin.badges_of(e).size() == 4 and is_equal_approx(float(node.get_instance_shader_parameter("ic_count")), 4.0), "the LOD never drops a status from the data")
	var tot: Vector4 = node.get_instance_shader_parameter("ic_total")
	t.check(is_equal_approx(tot.x, 3.0), "durations unchanged under the LOD")
	# the selected enemy keeps the full row
	t.check(is_equal_approx(float(node.get_instance_shader_parameter("ic_focus")), 0.0), "an ordinary enemy follows the LOD")
	skin.set_zoom(52.0, e)
	t.check(is_equal_approx(float(node.get_instance_shader_parameter("ic_focus")), 1.0), "selecting an enemy gives it the full row")
	skin.set_zoom(52.0, null)
	t.check(is_equal_approx(float(node.get_instance_shader_parameter("ic_focus")), 0.0), "deselecting returns it to the LOD")
	# the boss always keeps its row
	g._spawn("boss", g.camps.camps[0].s)
	var b = g.enemies.back()
	b.visible = true
	b.st["burn|sk"] = {"left": 3.0, "stacks": 1, "element": "fire"}
	v.monitor._statuses(b, g.now, .12)
	var bn: MeshInstance3D = b.get_node_or_null("StatusIcons")
	t.check(bn != null and is_equal_approx(float(bn.get_instance_shader_parameter("ic_focus")), 1.0), "the boss always shows its full row")
	# the monitor drives it from the real camera
	g.cam.size = 52.0
	v.monitor.step(0.0)
	t.check(is_equal_approx(skin.far_lod, 1.0), "the monitor feeds the camera size every frame")
	g.cam.size = 24.0
	v.monitor.step(0.0)
	t.check(skin.far_lod == 0.0, "zooming back in restores the full row")
	for x in [e, b]:
		g.enemies.erase(x)
		x.queue_free()
	v.queue_free()
	t.finish()
