extends RefCounted
## Round 7 real-camera fixture, six-frame timelines and persistent route-field uniforms.
const Lab := preload("res://tests/visual/vfx_showcase.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")

func run(g, t) -> void:
	t.context = "vfx_r7/fixture"
	g.vfx.set_cosmetics(true)
	g.vfx.set_process(false)
	var actors: Array = []
	for kind in ["normal", "fast", "brute", "shielded", "support"]:
		g._spawn(kind, g.camps.camps[0].s + 0.3 * actors.size())
		var e = g.enemies.back()
		e.visible = true
		e.scale = Vector3(.2, .05, .2)
		actors.append(e)
	var lab := Lab.new()
	lab.game = g
	lab.crowd = actors
	for i in 2: lab.towers.append(t.build(g))
	lab._build_catalog()
	for group in ["beam", "death"]:
		var explicit: Array = lab.catalog.filter(func(row): return Lab.matches_capture(row, group, ""))
		var legacy: Array = lab.catalog.filter(func(row): return Lab.matches_capture(row, "", group + " "))
		t.check(explicit == legacy and legacy.all(func(row): return row.group == group), "legacy orchestrator selector still means exact group: " + group)
	lab._prepare_capture_actors({"group": "status", "name": "burn"})
	var target = lab._target(0)
	var evidence: Dictionary = lab._actor_evidence(target)
	t.check(evidence.scale == [1.0, 1.0, 1.0], "isolation restores actor scale after stopping spawn tween", str(evidence))
	t.check(evidence.visible_actors == 1, "single-target fixture shows exactly one actor")
	t.check(evidence.world_bounds[1] > 0.1, "real approved model has a measurable upright height", str(evidence))
	t.check(absf(float(evidence.ground_gap)) < 0.15, "model sits on the real terrain", str(evidence))
	t.check(lab.fixture_walk, "status fixture walks on the real path")
	for row in lab.catalog:
		if row.group == "live": continue
		if row.group == "status" and row.name in ["frozen", "stun"]:
			t.check(float(Lab.capture_ages(row).back()) > 3.0, row.name + " includes an actual post-expiry frame")
		var frames: Array = Lab.capture_ages(row).map(func(age): return Lab.capture_frames(age))
		var unique: Dictionary = {}
		for frame in frames: unique[frame] = true
		t.check(frames.size() == 6 and unique.size() == 6, "six distinct ages: " + row.group + "/" + row.name, str(frames))
	# Exercise the shipped public facade for every contact/release, and count real
	# native scene spawns rather than the interpreter's requested layer count.
	for row in lab.catalog:
		if row.group != "burst" or row.name == "steam extinguish": continue
		g.vfx.kit.clear_all()
		g.vfx._accents.clear()
		var spawned: int = g.vfx.kit.packfx.spawned
		row.fn.call(0)
		t.check(g.vfx.kit.packfx.spawned > spawned, "native Binbun scene actually starts for " + row.name)
	for element in Styles.data().families.element_flip:
		if element == "*": continue
		t.check(lab.catalog.any(func(row): return row.group == "burst" and row.name == element), "every shipped element burst has a fixture: " + element)
	for kind in ["route_current", "route_vortex"]:
		lab._stage_route_field(kind)
		var fields: Array = g.vfx.field_nodes.values()
		var field: Dictionary = fields.back()
		var expected: int = 3 if kind == "route_vortex" else 2
		t.check(int(field.mat.get_shader_parameter("field_mode")) == expected, "persistent " + kind + " has a distinct shader composition")
		t.check(float(field.mat.get_shader_parameter("flow_anchor")) >= 0.0 and float(field.mat.get_shader_parameter("flow_anchor")) <= 1.0, "convergence anchor is inside route UV")
		g.combat.reset()
	for e in actors: e.queue_free()
	lab.free()
	t.finish()
