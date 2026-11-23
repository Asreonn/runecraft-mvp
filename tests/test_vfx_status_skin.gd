extends RefCounted
## Status skin (Claude 23 Kas): one shared overlay material on the enemy meshes driven by instance uniforms, a
## screen-constant status glyph, and a DoT-tick pulse that decays. View only.
const VFX := preload("res://scripts/vfx.gd")

func run(g, t) -> void:
	t.context = "vfx_status_skin"
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	var skin = v.monitor.skin
	var es := []
	for i in 3:
		g._spawn("normal", g.camps.camps[0].s)
		var e = g.enemies.back()
		e.visible = true
		es.append(e)
	var meshes: Array = es[0].model.find_children("*", "MeshInstance3D", true, false)
	t.check(not meshes.is_empty(), "enemy model has meshes")
	for e in es:
		e.st.clear(); e.st["burn|sk"] = {"left": 2.0, "stacks": 1, "element": "fire"}
		v.monitor._statuses(e, g.now, .12)
	var mats := {}
	for e in es:
		for m in e.model.find_children("*", "MeshInstance3D", true, false):
			if m.material_overlay != null: mats[m.material_overlay.get_instance_id()] = true
	t.check(mats.size() == 1, "every burning enemy shares ONE overlay material", str(mats.size()))
	t.check(is_equal_approx(float(meshes[0].get_instance_shader_parameter("st_mode")), 1.0), "burn → skin mode 1")
	var glyph = es[0].get_node_or_null("StatusGlyph")
	t.check(glyph != null and glyph.visible and glyph.texture != null, "burn shows a status glyph above the head")
	if glyph != null:
		t.check(glyph.fixed_size and glyph.no_depth_test, "glyph is screen-constant and never hidden by the body")
	# tick pulse flares then decays
	v.kit.time = 10.0
	v.tick(es[0], "fire")
	skin.step(10.0)
	t.check(float(meshes[0].get_instance_shader_parameter("st_pulse")) > 0.9, "a DoT tick flares the skin")
	t.check(es[0].get_node("StatusGlyph").scale.x > 1.3, "a DoT tick pops the status glyph")
	skin.step(10.0 + skin.PULSE_LIFE + 0.01)
	t.check(float(meshes[0].get_instance_shader_parameter("st_pulse")) <= 0.0, "the tick pulse decays to zero")
	# status priority + frozen keeps its ice shell (no skin)
	es[1].st["charge|sk"] = {"left": 2.0, "stacks": 1, "element": "electric"}
	v.monitor._statuses(es[1], g.now, .12)
	var m1: MeshInstance3D = es[1].model.find_children("*", "MeshInstance3D", true, false)[0]
	t.check(is_equal_approx(float(m1.get_instance_shader_parameter("st_mode")), 1.0), "burn outranks charge on the skin")
	es[2].frozen_until = g.now + 5.0
	v.monitor._statuses(es[2], g.now, .12)
	var m2: MeshInstance3D = es[2].model.find_children("*", "MeshInstance3D", true, false)[0]
	t.check(m2.material_overlay == null, "frozen enemy keeps its ice shell, no skin overlay")
	# status ends → overlay and glyph go away
	es[0].st.clear()
	v.monitor._statuses(es[0], g.now, .12)
	t.check(meshes[0].material_overlay == null, "skin removed when the status ends")
	t.check(not es[0].get_node("StatusGlyph").visible, "glyph hidden when the status ends")
	for e in es: e.queue_free()
	g.enemies.clear()
	v.kit.clear_all()
	g.remove_child(v); v.free()
	t.finish()
