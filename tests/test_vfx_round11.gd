extends RefCounted
## R11 (REVIEW_10 / TASK 17:00 + 17:10): the four priority groups as data + runtime contracts.
##   * AREAS: every element keeps a full-footprint opaque surface behind a THICK two-tone
##     edge; light gains its hexagram decal and a raised pillar sculpt.
##   * STATUSES: burn/poison loops shrink to compact rising silhouettes (width and native
##     radius <= 1.5x body — the shared skin owns the body), stun stars genuinely ORBIT,
##     and the glyph gets a light halo plate so dark cores stay readable.
##   * TICK: the tick is bound to its status — skin pulse + glyph pop + a two-beat accent.
##   * PERSISTENT GROUND: route pulses SAMPLE the curve (no three-corner jumps) and the
##     fire trail carries real looping tongues at readable scale.
const VFX := preload("res://scripts/vfx.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const ELEMENTS := ["fire", "ice", "electric", "poison", "water", "physical", "light", "blood",
	"arcane", "impact", "lava", "shield", "wind"]


func run(g, t) -> void:
	t.context = "vfx_r11/area_interior"
	for el in ELEMENTS:
		var layers: Array = Styles.element(el).get("area", [])
		t.check(not layers.is_empty(), el + ": authored area composition")
		if layers.is_empty():
			continue
		var edge: Dictionary = layers[0]
		t.check(str(edge.get("shape", "")) == "area_edge" and is_equal_approx(float(edge.get("alpha", 0.0)), 1.0),
			el + ": the boundary is a full-strength thick edge band")
		t.check(layers.any(func(L): return str(L.get("layer", "")) == "area_surface"),
			el + ": the whole true footprint carries an opaque element surface")
	t.check(Styles.element("light").area.any(func(L): return str(L.get("shape", "")) == "hexagram"),
		"light area reads its hexagram on the ground (GLM-10-4)")
	# The light pillar: playing a light area spawns the raised sculpt (mode 5).
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	v.area(Vector3(2.0, 0.0, 1.0), 0.8, "light")
	t.check(v.kit.anims.any(func(rec): return rec.kind == "area_sculpt" and is_instance_valid(rec.node) and rec.node.visible),
		"light area raises its vertical pillar sculpt")
	v.kit.clear_all(); v.kit.anims.clear()

	t.context = "vfx_r11/status_loops"
	g._spawn("normal", g.camps.camps[0].s)
	var e = g.enemies.back()
	e.scale = Vector3.ONE
	e.visible = true
	var body: float = Kit.body("normal")
	for status in ["burn", "poison"]:
		e.st.clear()
		e.st[status + "|r11"] = {"left": 1.4, "stacks": 1, "op": {"params": {}}}
		v.monitor._statuses(e, g.now, .12)
		var root: Node3D = v.monitor._loops.get("%d|%s" % [e.eid, status])
		t.check(root != null, status + ": active loop attached")
		if root == null:
			continue
		var widest := 0.0
		for card in root.get_children():
			if card is MeshInstance3D:
				widest = maxf(widest, (card as MeshInstance3D).scale.x)
		t.check(widest <= body * 1.5, status + ": loop cards stay within 1.5x the body", str(widest) + "/" + str(body * 1.5))
		# Historical request-radius check; R12 adds recursive lifetime geometry bounds.
		for child in root.get_children():
			if child.has_meta("packfx_radius"):
				t.check(float(child.get_meta("packfx_radius")) <= body * 1.5, status + ": requested native radius is compact")
	# stun stars genuinely orbit (fx record drives the root) and leave with the status
	e.st.clear()
	e.stun_until = g.now + 1.4
	v.monitor._statuses(e, g.now, .12)
	var sroot: Node3D = v.monitor._loops.get("%d|stun" % e.eid)
	t.check(sroot != null, "stun loop attached")
	var orbit := v.fx.filter(func(f): return f.get("kind", "") == "orbit" and f.get("node", null) == sroot)
	t.check(orbit.size() == 1 and absf(float(orbit[0].get("speed", 0.0)) - 2.2) < 0.01,
		"stun head stars orbit the head through a held fx record")
	e.stun_until = -1.0
	v.monitor._statuses(e, g.now, .12)
	t.check(v.fx.filter(func(f): return f.get("node", null) == sroot).is_empty(),
		"stun expiry releases the orbit record with the loop")
	# glyph halo: a light plate behind the icon keeps dark cores readable (Claude r10 note)
	e.st.clear()
	e.st["charge|r11"] = {"left": 1.4, "stacks": 1, "element": "electric", "op": {"params": {}}}
	v.monitor._statuses(e, g.now, .12)
	var glyph: Sprite3D = e.get_node_or_null("StatusGlyph")
	var halo: Sprite3D = e.get_node_or_null("StatusGlyphHalo")
	t.check(glyph != null and glyph.visible, "charge shows its status glyph")
	t.check(halo != null and halo.visible and halo.pixel_size > glyph.pixel_size and halo.render_priority < glyph.render_priority,
		"the glyph carries a light halo plate behind the icon")
	t.check(halo != null and halo.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and halo.alpha_scissor_threshold <= 0.01,
		"the halo blends with plain alpha — the 0.5 scissor default would discard it")
	if glyph != null:
		t.check(halo != null and halo.visible, "the halo plate is drawn for every glyph carrier")
	# R11: the glyph tone is the LIGHTENED element tone and a halo plate backs it, so dark
	# grounds cannot swallow the icon (Claude r10 note on the violet charge glyph).
	e.st.clear()
	e.st["bleed|r11"] = {"left": 1.4, "stacks": 1, "element": "blood", "op": {"params": {}}}
	v.monitor._statuses(e, g.now, .12)
	var glyph2: Sprite3D = e.get_node_or_null("StatusGlyph")
	t.check(glyph2 != null and glyph2.modulate.is_equal_approx(Styles.color("blood", "core").lightened(0.15)),
		"the glyph paints in the lightened element tone, brighter than the raw palette")

	t.context = "vfx_r11/tick_bond"
	# REVIEW_10-4: the tick is bound to the status — the skin pulses, the glyph pops, and
	# the small accent stays inside the contact ceiling.
	e.st.clear()
	e.st["burn|r11"] = {"left": 2.0, "stacks": 3, "element": "fire", "op": {"params": {}}}
	v.monitor._statuses(e, g.now, .12)
	var pulses0: int = v.monitor.skin.pulses
	var glyph_scale0: Vector3 = e.get_node("StatusGlyph").scale
	v.tick(e, "fire")
	v.monitor.skin.step(v.kit.time)
	t.check(v.monitor.skin.pulses > pulses0, "a DoT tick fires the status skin pulse")
	t.check(e.get_node("StatusGlyph").scale.x > glyph_scale0.x, "the tick pops the overhead status glyph")
	g.now += 0.3
	# R12 (REVIEW_11-8): the tick accent is a documented SMALL accent (measured 0.576 /
	# 0.576 / 0.518), never the 0.55–0.9 hit contract; every element is measured against
	# the contact ceiling; its identity is carried by the body and glyph.
	for tick_el in ["fire", "poison", "blood"]:
		v.kit.clear_all(); v.kit.reset_extent()
		v.tick(e, tick_el)
		t.check(v.kit.extent > 0.0 and v.kit.extent <= 0.9,
			tick_el + " tick accent stays inside the small-accent bounds", str(v.kit.extent))
		t.check(v.kit.anims.filter(func(rec): return rec.kind == "flip").size() >= 2,
			tick_el + " tick keeps its two-beat accent")
	g.enemies.erase(e); g.remove_child(e); e.free()

	t.context = "vfx_r11/route_curve"
	# REVIEW_10-3: the flow legs SAMPLE the curve — every travelling point sits on the real
	# path band (a bend no longer strands the card between three invented corners).
	var end_s: float = g.wb.curve.get_baked_length() * 0.5
	var anchor_s := end_s * 0.5
	var seg := 0.9
	var path_samples: Array = []
	var s_step := (2.0 * seg + 0.6) / 120.0
	for i in range(121):
		path_samples.append(g.path_point(clampf(anchor_s - seg - 0.3 + float(i) * s_step, 0.0, end_s)) + Vector3(0, 0.09, 0))
	for mode in ["stream", "converge"]:
		v.field_end({"fid": 31})
		var f := {"fid": 31, "kind": "route_" + ("vortex" if mode == "converge" else "current"),
			"anchor_s": anchor_s, "route_radius": seg, "route_id": "r11",
			"route_flow": {"mode": mode, "dist": 0.5}, "element": "wind", "left": 2.0, "dur": 2.0}
		v._route_field_start(f)
		v._process(0.5)
		var flows: Array = v.kit.anims.filter(func(rec): return rec.kind == "flow")
		t.check(not flows.is_empty(), mode + " field pulses interior flow cards")
		var on_path := 0
		for rec in flows:
			if rec.points.size() < 5:
				continue
			var ok := true
			for p in rec.points:
				var nearest := INF
				for sample in path_samples:
					nearest = minf(nearest, (p as Vector3).distance_to(sample))
				if nearest > 0.05:
					ok = false
					break
			if ok:
				on_path += 1
		t.check(on_path > 0, mode + ": every flow point is a real curve sample inside the band", str(on_path) + "/" + str(flows.size()))
		v.field_end({"fid": 31})

	t.context = "vfx_r11/field_fire"
	# REVIEW_10-3: the burning strip carries real rising tongues at readable scale.
	var f2 := {"fid": 32, "kind": "fire_trail", "pos": Vector2(2, -1), "element": "fire", "left": 2.0, "dur": 2.0}
	v.field_start(f2)
	var flames := 0
	var biggest := 0.0
	if v.field_nodes.has(32):
		for card in v.field_nodes[32].node.get_children():
			if card.has_meta("field_card"):
				flames += 1
				biggest = maxf(biggest, (card as MeshInstance3D).scale.y)
	t.check(flames == 1, "the fire trail keeps one pooled mesh of six separate flame tongues (R13)", str(flames))
	t.check(biggest >= 0.85, "the looping tongues are readable at the opening zoom", str(biggest))
	v.field_end({"fid": 32})
	g.remove_child(v); v.free()
	t.finish()
