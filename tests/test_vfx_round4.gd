extends RefCounted
## Round 4 function contracts: movement direction, status attachment/expiry,
## carried palette, and bounded raised area geometry. Headless is not visual QA.
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Sculpt := preload("res://scripts/vfx/vfx_sculpt.gd")

func run(g, t) -> void:
	g.vfx.set_process(false)
	var kit: Kit = g.vfx.kit
	kit.cosmetics = true
	var at: Vector3 = g.path_point(g.camps.camps[0].s)
	t.context = "vfx_r4/action_direction"
	for action in ["tower_build", "tower_sell", "rune_socket", "rune_unsocket"]:
		kit.clear_all()
		kit.play(Styles.event(action), at, "physical", {"mode": "world"})
		var stones: Array = kit.anims.filter(func(a): return a.kind == "action_stone")
		t.check(not stones.is_empty(), action + " owns an action mesh")
		for a in stones:
			var before: Vector3 = a.node.position
			kit.step(0.2)
			var after: Vector3 = a.node.position
			if action in ["tower_build", "tower_sell", "rune_socket"]:
				t.check(after.y < before.y, action + " travels down into its destination")
			else:
				t.check(after.y > before.y, "rune extraction reverses the socket direction")
			break
		kit.step(2.0)
		t.check(kit.anims.is_empty(), action + " returns transient layers to pool")
	var BodyView := preload("res://scripts/body_view.gd")
	var tower = t.build(g)
	var placement: Kit = g.vfx._placement_kit
	for body_id in ["current", "prism"]:
		tower.configure_body(body_id, 1)
		var actual_y: float = tower.orbit.position.y
		var expected_y: float = BodyView.rune_y(body_id, 1) * tower.VIEW_SCALE
		t.check(is_equal_approx(actual_y, expected_y) and actual_y > 0.5, body_id + " fixture has its authored socket height")
		for action in ["rune_socket", "rune_unsocket"]:
			placement.clear_all()
			# Exercise the unchanged gameplay facade: origin identifies the actual tower.
			g.vfx.event(action, tower.position, "fire")
			var stones: Array = placement.anims.filter(func(a): return a.kind == "action_stone")
			t.check(stones.size() == 1, body_id + " " + action + " owns one rune stone")
			if stones.size() == 1:
				var stone: Dictionary = stones[0]
				var endpoint: Vector3 = stone.end if action == "rune_socket" else stone.start
				t.check(endpoint.is_equal_approx(Vector3(0, actual_y, 0)), body_id + " " + action + " reaches the real socket")
				if action == "rune_socket": placement.step(float(stone.life) * 0.8)
				t.check(stone.node.position.is_equal_approx(tower.position + Vector3(0, actual_y, 0)), body_id + " " + action + " mesh endpoint matches the socket")
	placement.clear_all()
	g.vfx.event("rune_socket", at, "fire", {"socket_y": 2.345, "tower": tower})
	var explicit: Array = placement.anims.filter(func(a): return a.kind == "action_stone")
	t.check(explicit.size() == 1 and is_equal_approx(float(explicit[0].end.y), 2.345), "explicit socket_y context is preserved")
	placement.clear_all()
	g.vfx.event("rune_unsocket", at, "fire", {"tower": tower})
	var contextual: Array = placement.anims.filter(func(a): return a.kind == "action_stone")
	t.check(contextual.size() == 1 and is_equal_approx(float(contextual[0].start.y), tower.orbit.position.y), "tool tower context supplies its actual socket")
	placement.clear_all()
	t.context = "vfx_r4/pooled_state"
	var loop_mat := kit.flip_mat("flames", "fire", true, 1.0, false, "duo", 1.0, 13.0)
	var old: MeshInstance3D = kit.take("quad", loop_mat)
	old.set_instance_shader_parameter("fade", 0.0)
	old.set_instance_shader_parameter("progress", 1.0)
	old.set_instance_shader_parameter("roll", 1.8)
	kit.release(old)
	var reused: MeshInstance3D = kit.take("quad", loop_mat)
	t.check(reused == old and float(reused.get_instance_shader_parameter("fade")) == 1.0, "persistent loop survives a faded quad pool predecessor")
	t.check(float(reused.get_instance_shader_parameter("progress")) == 0.0 and float(reused.get_instance_shader_parameter("roll")) == 0.0, "new loop starts upright at a clean frame")
	kit.release(reused)
	t.context = "vfx_r4/raised_area"
	var mesh := Sculpt.area_mesh()
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var reach := 0.0
	for p in verts:
		# Largest shader displacement is bounded by 0.13 * outer centre radius.
		reach = maxf(reach, Vector2(p.x, p.z).length() + 0.13)
	t.check(reach < 1.0, "all raised area corners plus shader sway fit the real radius", str(reach))
	for el in ["fire", "ice", "water", "poison", "lava", "wind"]:
		kit.clear_all()
		kit.step(2.0)
		kit.play(Styles.layers(el, "area"), at, el, {"mode": "area", "R": 1.6})
		var raised: Array = kit.anims.filter(func(a): return a.kind == "area_sculpt")
		t.check(raised.size() == 1, el + " owns a raised silhouette")
		if raised.size() == 1:
			var record: Dictionary = raised[0]
			var node: MeshInstance3D = record.node
			var mat: ShaderMaterial = node.material_override
			t.check(mat.get_shader_parameter("flip") != null, "raised silhouette retains the user pack texture")
			t.check(mat.get_shader_parameter("body_color") == Styles.duo(el), "surface and raised motif share element tones")
			t.check(float(node.get_instance_shader_parameter("progress")) == 0.0, el + " starts at the first frame")
			kit.step(float(record.life) * 0.35)
			t.check(is_equal_approx(float(node.get_instance_shader_parameter("progress")), 0.35), el + " raised shader advances at intermediate age")
			kit.step(float(record.life) * 0.50)
			t.check(is_equal_approx(float(node.get_instance_shader_parameter("progress")), 0.85) and node.visible, el + " raised shader reaches late erosion while alive")
			kit.step(float(record.life) * 0.16)
			t.check(not kit.anims.has(record) and not node.visible and node.get_parent() == kit, el + " expired raised layer returns to pool")
	kit.clear_all()
	t.context = "vfx_r4/body_status"
	g._spawn("normal", g.camps.camps[0].s - 1.0)
	var e = g.enemies.back()
	e.visible = true
	var mon = g.vfx.monitor
	mon.clear()
	mon._seen_ids[e.eid] = true
	for kind in ["burn", "poison", "bleed", "charge", "wet"]:
		e.st.clear()
		e.st[kind + "|r4"] = {"left": 1.0}
		mon._statuses(e, g.now, 0.2)
		var key := "%d|%s" % [e.eid, kind]
		t.check(mon._loops.has(key), kind + " attached for active duration")
		if mon._loops.has(key):
			var root: Node3D = mon._loops[key]
			t.check(root.get_parent() == e and root.position.y < Kit.body(e.kind), "status stays on the actor body")
			var held: Vector3 = root.global_position
			e.position.x += 0.4
			t.check(is_equal_approx(root.global_position.x - held.x, 0.4), "status follows actual actor motion")
		e.st[kind + "|r4"].left = 0.0
		mon._statuses(e, g.now, 0.2)
		t.check(not mon._loops.has(key), "expired " + kind + " releases its attached layers")
	mon.clear()
	kit.clear_all()
	t.context = "vfx_r5/enemy_fixtures"
	var stage_script = load("res://tests/visual/vfx_stage.gd")
	t.check("shielded" in stage_script.STAGE_KINDS and "support" in stage_script.STAGE_KINDS, "real stage includes shield and support actors")
	var lab = load("res://tests/visual/vfx_showcase.gd").new()
	lab.game = g
	for kind in ["shielded", "support"]:
		g._spawn(kind, g.camps.camps[0].s - 1.0)
		var actor = g.enemies.back()
		actor.visible = true
		if kind == "support":       # legacy pulse visuals (live supports are area auras since 4 Dec)
			actor.support = {"period": 4.0, "radius": 2.5, "heal_fraction": 0.025, "heal_flat": 0.0, "status_shorten": 0.2, "buff_duration": 2.5, "armor_up": 0.1, "control_resist_up": 0.12}
			actor.support_next_at = -1.0
		lab.crowd.append(actor)
	lab._build_catalog()
	for camera in ["close", "game"]:
		for sample in ["shield hit / break", "support pulse"]:
			mon.clear()
			kit.clear_all()
			lab.queue.clear()
			lab._reset_enemy_fixtures()
			t.check(not lab._fixture_evidence_valid(sample), camera + " " + sample + " label alone is insufficient evidence")
			var entries: Array = lab.catalog.filter(func(c): return c.name == sample)
			t.check(entries.size() == 1, sample + " catalog fixture exists once")
			if entries.size() != 1: continue
			entries[0].fn.call(0)
			var shield = lab._enemy("shielded")
			var support = lab._enemy("support")
			if sample == "shield hit / break":
				t.check(shield.shield > 0.0 and mon._shields.has(shield.eid), camera + " observer sees intact shield first")
			else:
				t.check(mon._support.has(support.eid) and lab.fixture_events.is_empty(), camera + " support baseline does not pretend to emit")
			g.now += 0.08
			kit.step(0.08)
			lab._run_queue()
			if sample == "shield hit / break":
				t.check(int(lab.fixture_events.get("shield_hit", {}).get("emitted", 0)) > 0 and mon._shields.has(shield.eid), camera + " shield hit emits before break")
			g.now += 0.18
			kit.step(0.18)
			lab._run_queue()
			t.check(lab._fixture_evidence_valid(sample), camera + " " + sample + " proves actual layer emission", str(lab.fixture_events))
			if sample == "shield hit / break":
				t.check(shield.shield == 0.0 and not mon._shields.has(shield.eid), camera + " break releases observed shield")
			else:
				t.check(is_equal_approx(mon._support[support.eid], support.support_next_at), camera + " pulse follows observed support clock advance")
	lab.free()
	mon.clear()
	kit.clear_all()
	t.finish()
