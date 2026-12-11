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
	for e in es:
		e.st.clear(); e.st["burn|sk"] = {"left": 2.0, "stacks": 1, "element": "fire"}
		v.monitor._statuses(e, g.now, .12)
	var meshes: Array = es[0].model.find_children("*", "MeshInstance3D", true, false)
	t.check(not meshes.is_empty(), "enemy with active skin has model meshes")
	var mats := {}
	for e in es:
		for m in e.model.find_children("*", "MeshInstance3D", true, false):
			if m.material_overlay != null: mats[m.material_overlay.get_instance_id()] = true
	t.check(mats.size() == 1, "every burning enemy shares ONE overlay material", str(mats.size()))
	t.check(is_equal_approx(float(meshes[0].get_instance_shader_parameter("st_mode")), 1.0), "burn → skin mode 1")
	var badges = es[0].get_node_or_null("StatusIcons")
	t.check(badges != null and badges.visible and skin.badges_of(es[0]) == ["burn"], "burn shows a status badge above the head")
	if badges != null:
		t.check(badges.material_override == skin.icon_mat and skin.icon_mat.shader.code.contains("depth_test_disabled"),
			"badges are screen-constant and never hidden by the body")
	# several statuses at once: one badge each, priority order, shared icon for the mark family, capped at 4
	es[0].st["poison|sk"] = {"left": 3.0, "stacks": 1, "element": "poison"}
	es[0].st["wet|sk"] = {"left": 3.0, "element": "water"}
	es[0].st["prime|sk"] = {"left": 3.0, "element": "arcane"}
	es[0].st["imprint|sk"] = {"left": 3.0, "element": "arcane"}
	es[0].st["slow|sk"] = {"left": 3.0, "element": "ice"}
	v.monitor._statuses(es[0], g.now, .12)
	t.check(skin.badges_of(es[0]) == ["burn", "poison", "wet", "slow"], "four badges in priority order", str(skin.badges_of(es[0])))
	t.check(is_equal_approx(float(badges.get_instance_shader_parameter("ic_count")), 4.0), "the shader draws four badges")
	t.check(skin.icon_statuses(["prime", "imprint", "mana_mark", "burn"]) == ["burn", "prime"], "mark family shares one badge")
	var tot: Vector4 = badges.get_instance_shader_parameter("ic_total")
	t.check(is_equal_approx(tot.x, 2.0) and is_equal_approx(tot.y, 3.0), "each badge ring knows its own duration", str(tot))
	es[0].st["burn|sk"].left = 1.0
	v.monitor._statuses(es[0], g.now, .12)
	var end1: Vector4 = badges.get_instance_shader_parameter("ic_end")
	t.check(is_equal_approx(end1.x - skin.time, 1.0) and is_equal_approx(float(badges.get_instance_shader_parameter("ic_total").x), 2.0),
		"the ring drains: 1 s left of 2", str(end1))
	es[0].st["burn|sk"].left = 2.5
	v.monitor._statuses(es[0], g.now, .12)
	t.check(is_equal_approx(float(badges.get_instance_shader_parameter("ic_total").x), 2.5), "a refresh fills the ring again")
	for k in ["poison|sk", "wet|sk", "prime|sk", "imprint|sk", "slow|sk"]: es[0].st.erase(k)
	es[0].st["burn|sk"].left = 2.0
	v.monitor._statuses(es[0], g.now, .12)
	# tick pulse flares then decays
	v.kit.time = 10.0
	v.tick(es[0], "fire")
	skin.step(10.0)
	t.check(float(meshes[0].get_instance_shader_parameter("st_pulse")) > 0.9, "a DoT tick flares the skin")
	var tk: Vector4 = es[0].get_node("StatusIcons").get_instance_shader_parameter("ic_tick")
	t.check(is_equal_approx(tk.x, 10.0), "a DoT tick bounces the burn badge", str(tk))
	skin.step(10.0 + skin.PULSE_LIFE + 0.01)
	t.check(float(meshes[0].get_instance_shader_parameter("st_pulse")) <= 0.0, "the tick pulse decays to zero")
	# status priority + frozen keeps its ice shell (no skin)
	es[1].st["charge|sk"] = {"left": 2.0, "stacks": 1, "element": "electric"}
	v.monitor._statuses(es[1], g.now, .12)
	var m1: MeshInstance3D = es[1].model.find_children("*", "MeshInstance3D", true, false)[0]
	t.check(is_equal_approx(float(m1.get_instance_shader_parameter("st_mode")), 1.0), "burn outranks charge on the skin")
	es[2].frozen_until = g.now + 5.0
	v.monitor._statuses(es[2], g.now, .12)
	es[2].refresh_visual(g.now, 0.0)
	var m2: MeshInstance3D = es[2].model.find_children("*", "MeshInstance3D", true, false)[0]
	t.check(m2.material_overlay == null, "frozen enemy keeps its ice shell, no skin overlay")
	# status ends → overlay and glyph go away
	es[0].st.clear()
	v.monitor._statuses(es[0], g.now, .12)
	t.check(meshes[0].material_overlay == null, "skin removed when the status ends")
	t.check(not es[0].get_node("StatusIcons").visible and skin.badges_of(es[0]).is_empty(), "badges hidden when the status ends")
	# Repeated observations, external tick/focus writes and carrier clear must not leave cached old values.
	es[0].st["burn|cache"] = {"left": 2.0, "element": "fire"}
	v.monitor._statuses(es[0], g.now, .12)
	for _i in 3: v.monitor._statuses(es[0], g.now, .12)
	skin.time = 30.0
	skin.pulse(es[0], 30.0, "fire")
	v.monitor._statuses(es[0], g.now, .12)
	t.check(is_equal_approx(float(badges.get_instance_shader_parameter("ic_tick").x), 30.0), "same-state cache keeps an intervening tick")
	skin.set_zoom(22.0, es[0])
	v.monitor._statuses(es[0], g.now, .12)
	t.check(float(badges.get_instance_shader_parameter("ic_focus")) == 1.0, "same-state cache keeps selected badge focus")
	skin.clear_carriers()
	v.monitor._statuses(es[0], g.now, .12)
	t.check(meshes[0].material_overlay == skin.mat and badges.visible, "same statuses restore after cosmetics clear")
	t.check(float(meshes[0].get_instance_shader_parameter("st_pulse")) == 0.0, "restored skin has no stale tick pulse")
	for e in es: e.queue_free()
	g.enemies.clear()
	v.kit.clear_all()
	g.remove_child(v); v.free()
	t.finish()
