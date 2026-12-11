extends RefCounted
## R12: mixed tick identity, simulation clock, cosmetics lifecycle, live native envelopes,
## actual raised geometry and complete current/vortex legs including travelling positions.
const VFX := preload("res://scripts/vfx.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Probe := preload("res://tools/vfx_size_probe.gd")

func run(g, t) -> void:
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	g._spawn("normal", g.camps.camps[0].s)
	var e = g.enemies.back()
	e.scale = Vector3.ONE; e.visible = true
	var skin = v.monitor.skin
	t.context = "vfx_r12/mixed_tick"
	for combo in [["burn", "poison", "poison", 1.0, 2.0], ["stun", "bleed", "blood", 9.0, 5.0]]:
		e.st.clear(); e.stun_until = -1.0
		for status in [combo[0], combo[1]]:
			if status == "stun": e.stun_until = g.now + 2.0
			else: e.st[status + "|r12"] = {"left": 2.0, "element": "fire" if status == "burn" else combo[2]}
		v.monitor._statuses(e, g.now, .12)
		var m: MeshInstance3D = e.model.find_children("*", "MeshInstance3D", true, false)[0]
		g.now += .4
		v.tick(e, combo[2]); skin.step(v.kit.time)
		t.check(is_equal_approx(float(m.get_instance_shader_parameter("st_mode")), combo[3]), "persistent priority survives " + str(combo))
		t.check(m.get_instance_shader_parameter("st_tick") == Styles.color(combo[2], "hot"), "tick colour belongs to ticking element " + combo[2])
		t.check(is_equal_approx(float(m.get_instance_shader_parameter("st_tick_mode")), combo[4]), "tick pattern belongs to ticking element " + combo[2])
		var badges: MeshInstance3D = e.get_node("StatusIcons")
		var slot: int = skin.badges_of(e).find(combo[1])
		var ticks: Vector4 = badges.get_instance_shader_parameter("ic_tick")
		t.check(skin.badges_of(e) == [combo[0], combo[1]], "both statuses keep a badge " + str(combo), str(skin.badges_of(e)))
		t.check(slot == 1 and is_equal_approx(ticks[slot], v.kit.time) and ticks[0] < v.kit.time - 0.01, "mixed tick bounces its own badge only")
		skin.step(v.kit.time + skin.PULSE_LIFE + .01)
		t.check(is_zero_approx(float(m.get_instance_shader_parameter("st_pulse"))), "mixed pulse decays")
		t.check(badges.visible and skin.badges_of(e).front() == combo[0], "persistent badge order holds after the tick")

	t.context = "vfx_r12/priority"
	for statuses in [["blind", "mana_mark"], ["blind", "imprint"], ["stun", "burn"], ["frozen", "stun", "burn"]]:
		t.check(skin.top_status(statuses) == ("" if statuses[0] == "frozen" else statuses[0]), "priority " + str(statuses))

	t.context = "vfx_r12/clock_and_switch"
	e.stun_until = -1.0; e.st = {"burn|r12": {"left": 2.0, "element": "fire"}}
	e.global_position = g.cam.global_position - g.cam.global_basis.z * 8.0
	var old_speed: float = g.speed
	var old_pause: bool = g.paused
	var old_state: String = g.wave_state
	g.wave_state = "combat"; g.paused = false; g.speed = 1.0
	v._process(.12)
	var clock0: float = skin.mat.get_shader_parameter("st_time")
	g.paused = true
	v._process(.2)
	t.check(is_equal_approx(float(skin.mat.get_shader_parameter("st_time")), clock0), "pause freezes the shader pattern clock")
	g.paused = false; g.speed = 3.0
	v._process(.1)
	t.check(is_equal_approx(float(skin.mat.get_shader_parameter("st_time")) - clock0, .3), "3x advances shader patterns by 0.3 for 0.1 real seconds")
	t.check(is_equal_approx(float(skin.mat.get_shader_parameter("st_time")), v.kit.time), "skin shares the kit clock")
	g.now += .4; v.tick(e, "fire"); skin.step(v.kit.time)
	v.set_cosmetics(false)
	t.check(e.model == null and not e.get_node("StatusIcons").visible, "cosmetics off immediately strips overlay and badges")
	t.check(skin._pulse.is_empty() and v.monitor._loops.is_empty(), "cosmetics off clears pulse records and releases native loops")
	v.tick(e, "poison")
	t.check(skin._pulse.is_empty(), "ticks while cosmetics are closed cannot queue a later flash")
	e.st.clear(); v._process(.2)
	v.set_cosmetics(true); v._process(.13)
	t.check(e.model == null and not e.get_node("StatusIcons").visible, "expired status does not return on reopening")
	e.st["poison|r12"] = {"left": 2.0, "element": "poison"}; v._process(.13)
	var live_mesh: MeshInstance3D = e.model.find_children("*", "MeshInstance3D", true, false)[0]
	t.check(live_mesh.material_overlay == skin.mat and e.get_node("StatusIcons").visible, "live status returns through the real monitor step")
	g.speed = old_speed; g.paused = old_pause; g.wave_state = old_state

	t.context = "vfx_r12/native_lifetime"
	for status in ["burn", "poison"]:
		e.st = {status + "|r12": {"left": 2.0, "element": "fire" if status == "burn" else "poison"}}
		v.monitor._statuses(e, g.now, .12)
		var root: Node3D = v.monitor._loops["%d|%s" % [e.eid, status]]
		var native: Node3D
		for child in root.get_children():
			if child.has_meta("packfx_radius"): native = child
		t.check(native != null, status + " native spine retained")
		var previous_age := 0.0
		for age in [.05, .2, .5, .8, 1.3]:
			v.kit.packfx.step(float(age) - previous_age)
			previous_age = float(age)
			var box := Probe.status_bounds(root)
			var height: float = root.get_meta("model_height")
			t.check(box.size.y >= height * 1.5 and box.size.y <= height * 2.5, status + " full subtree lifetime height at " + str(age), str(box))
			var solid := 0
			for part in native.find_children("*", "MeshInstance3D", true, false):
				if part.layers != 0 and part.is_visible_in_tree(): solid += 1
			t.check(solid == 0, status + " filled native cut surfaces remain hidden at " + str(age))
			var native_box := Probe.status_bounds(native)
			var native_reach := 0.0
			for corner in 8:
				var p: Vector3 = native.transform * native_box.get_endpoint(corner)
				native_reach = maxf(native_reach, Vector2(p.x, p.z).length())
			t.check(native_reach <= v.kit.body(e.kind) * 1.5, status + " actual native lifetime envelope fits the body", str(native_reach))
			for part in native.find_children("*", "GPUParticles3D", true, false):
				t.check(part.amount <= 12 and part.process_material.scale_curve == null and part.process_material.radial_accel_max == 0.0, status + " finite sparse particle trajectories")

	t.context = "vfx_r12/raised_geometry"
	for el in ["arcane", "light", "fire"]:
		v.kit.clear_all(); v.kit.anims.clear()
		v.area(Vector3.ZERO, 1.0, el)
		var raised: Array = v.kit.anims.filter(func(a): return a.kind == "area_sculpt")
		t.check(raised.size() == 1, el + " raised geometry exists")
		if raised.is_empty(): continue
		var node: MeshInstance3D = raised[0].node
		var box: AABB = node.mesh.get_aabb()
		t.check(box.size.y * node.scale.y > .5, el + " actual geometry rises above ground")
		if el == "light": t.check(box.size.x < .5 and box.size.z < .5, "light column is central and narrow")
		if el == "arcane":
			var levels := {}
			for vertex in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: levels[snappedf(vertex.y, .01)] = true
			t.check(levels.size() == 3, "arcane has three real horizontal ring heights")
	v.kit.clear_all(); v.kit.anims.clear()

	t.context = "vfx_r12/complete_route"
	var end: float = g.wb.curve.get_baked_length() * .5
	# Pick the strongest bend so intermediate motion is tested where chords used to cut corners.
	var anchor := end * .5
	var bend := -1.0
	for i in range(5, 95):
		var s := end * float(i) / 100.0
		var a: Vector3 = (g.path_point(s) - g.path_point(s - .1)).normalized()
		var b: Vector3 = (g.path_point(s + .1) - g.path_point(s)).normalized()
		if 1.0 - a.dot(b) > bend: bend = 1.0 - a.dot(b); anchor = s
	for mode in ["stream", "converge"]:
		v.kit.anims.clear()
		var f := {"fid": 1212, "kind": "route_vortex" if mode == "converge" else "route_current", "anchor_s": anchor, "route_radius": .9, "route_flow": {"mode": mode}, "element": "wind", "left": 2.0, "dur": 2.0}
		v._route_field_start(f); v._route_flow_pulse(f)
		var flows: Array = v.kit.anims.filter(func(a): return a.kind == "flow")
		t.check(flows.size() == (4 if mode == "converge" else 2), mode + " has every expected leg and travelling card", str(flows.size()))
		for rec in flows:
			if mode == "converge":
				t.check(rec.points.back().distance_to(g.path_point(anchor) + Vector3(0, .09, 0)) < .001, "every vortex leg terminates at the anchor")
			for p in rec.points:
				var nearest := INF
				for i in 401:
					nearest = minf(nearest, p.distance_to(g.path_point(clampf(anchor - .9 + 1.8 * float(i) / 400.0, 0.0, end)) + Vector3(0, .09, 0)))
				t.check(nearest < .05, mode + " every authored flow point lies on the real curve", str(nearest))
			for progress in [.07, .23, .41, .63, .87]:
				v.kit._update_flow(rec, progress)
				var nearest := INF
				for i in 401:
					var sample: Vector3 = g.path_point(clampf(anchor - .9 + 1.8 * float(i) / 400.0, 0.0, end)) + Vector3(0, .18, 0)
					nearest = minf(nearest, rec.node.position.distance_to(sample))
				t.check(nearest < .05, mode + " travelling card stays on the real bend", str(nearest))
		if mode == "converge":
			var root: Node3D = v.field_nodes[1212].node
			t.check(root.get_node_or_null("VortexEye") != null and root.get_node_or_null("VortexFunnel") != null, "vortex holds a separate standing eye and funnel")
			for age in [.05, .5, 1.5]:
				f.left = 2.0 - age; v._process(.01)
				t.check(root.get_node("VortexFunnel").visible and root.global_position.distance_to(g.path_point(anchor) + Vector3(0, .05, 0)) < .001, "funnel stays anchored through life")
		v.field_end(f); v.kit.clear_all(); v.kit.anims.clear()
	v.monitor.clear()
	t.check(skin._carriers.is_empty() and skin._pulse.is_empty() and e.model == null, "monitor reset also clears all status carriers")
	g.enemies.erase(e); g.remove_child(e); e.free()
	g.remove_child(v); v.free()
	t.finish()
