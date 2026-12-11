extends RefCounted
## R13 regression: native billboard scale loss must fail the envelope, raised
## silhouettes stay inside R, persistent fire/lava have living pooled volumes,
## and every single/mixed tick fixture photographs exactly one real enemy.
const VFX := preload("res://scripts/vfx.gd")
const Lab := preload("res://tests/visual/vfx_showcase.gd")
const Probe := preload("res://tools/vfx_size_probe.gd")

func run(g, t) -> void:
	var v := VFX.new()
	g.add_child(v); v.setup(g, g.cam); v.set_process(false); v.set_cosmetics(true)
	g._spawn("normal", g.camps.camps[0].s)
	var e = g.enemies.back()
	e.scale = Vector3.ONE; e.visible = true
	e.st = {"burn|r13": {"left": 2.0, "element": "fire"}}
	v.monitor._statuses(e, g.now, .12)
	var loop: Node3D = v.monitor._loops["%d|burn" % e.eid]
	var particles: Array = loop.find_children("*", "GPUParticles3D", true, false)
	t.context = "vfx_r13/billboard"
	t.check(not particles.is_empty(), "burn retains the native particle spine")
	for particle in particles:
		t.check(Probe.particle_draw_keeps_scale(particle), "adapted billboard retains root AND particle scale")
		var material: ShaderMaterial = particle.material_override
		t.check("pack_time" in material.shader.code and not "TIME" in material.shader.code, "adapted shader still shares the simulation clock")
		var adapted: Shader = material.shader
		var previous := 0.0
		for age in [.05, .2, .5, .8, 1.3]:
			v.kit.packfx.step(float(age) - previous); previous = float(age)
			var correct: AABB = Probe.status_bounds(loop)
			# Put the original scale-dropping shader back on the SAME emitter; the
			# probe must now catch the world-sized cards that r12 mistakenly shrank.
			material.shader = load("res://vfx_packs/BinbunVFX_Vol2/FlameFX/shader/fire_particle.gdshader")
			t.check(not Probe.particle_draw_keeps_scale(particle), "probe detects the unadapted billboard at " + str(age))
			var broken: AABB = Probe.status_bounds(loop)
			t.check(broken.size.x > correct.size.x * 2.0 and broken.size.y > correct.size.y, "vendor shader restoration breaks the measured envelope at " + str(age), str([correct, broken]))
			material.shader = adapted

	t.context = "vfx_r13/raised_silhouettes"
	for el in ["fire", "water", "poison"]:
		v.kit.clear_all(); v.kit.anims.clear(); v.area(Vector3.ZERO, 1.0, el)
		var raised: Array = v.kit.anims.filter(func(a): return a.kind == "area_sculpt")
		t.check(raised.size() == 1, el + " has one pooled vertical layer")
		if raised.is_empty(): continue
		var node: MeshInstance3D = raised[0].node
		var reach := 0.0
		for vertex in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			reach = maxf(reach, Vector2(vertex.x, vertex.z).length())
		# Worst-case shader sway/curl uses < .11 horizontal units for these meshes.
		t.check(reach + .11 <= 1.0, el + " raised geometry including sway stays inside real R", str(reach))
		t.check(node.mesh != v.kit.meshes.area_sculpt, el + " has its own open geometry, not generic atlas curtains")
		t.check(node.mesh.get_aabb().size.y * node.scale.y > .4, el + " actual silhouette rises above the substrate")

	t.context = "vfx_r13/persistent_fields"
	for kind in ["fire_trail", "fire_field", "ash_crown", "lava_pool"]:
		var f := {"fid": 1313, "kind": kind, "element": "lava" if kind == "lava_pool" else "fire", "pos": Vector2.ZERO, "dur": 3.0, "left": 3.0}
		v.field_start(f)
		var root: Node3D = v.field_nodes[1313].node
		var volumes: Array = root.get_children().filter(func(n): return n.has_meta("field_card"))
		t.check(volumes.size() == (3 if kind == "lava_pool" else 1), kind + " persistent pooled volume count")
		var previous_scale := Vector3.ZERO
		for age in [.05, .5, 1.5, 2.65]:
			f.left = 3.0 - age; v._process(.01)
			t.check(volumes.all(func(n): return n.is_visible_in_tree()), kind + " volumes survive at " + str(age))
			var mat: ShaderMaterial = volumes[0].material_override
			t.check(is_equal_approx(float(mat.get_shader_parameter("sim_time")), age), kind + " volume reads the actual field age")
			if kind == "lava_pool":
				t.check(volumes[0].scale != previous_scale, "lava dome grows/collapses rather than a fixed tiny cap")
				previous_scale = volumes[0].scale
				t.check(volumes[0].scale.y > .1 and volumes[0].position.y > .04, "lava dome has a separate raised body")
			else:
				t.check(volumes[0].mesh == v.kit.meshes.area_flames and volumes[0].scale.y >= .9, kind + " keeps the separated upright tongues")
			t.check(float(mat.get_shader_parameter("strength")) > 0.0, kind + " does not disappear before field end")
		f.left = .01; v._process(.01)
		t.check(float(volumes[0].material_override.get_shader_parameter("strength")) < .02, kind + " erodes to ash at expiry")
		v.field_end(f)
		t.check(not v.field_nodes.has(1313) and volumes.all(func(n): return not n.visible and n.get_parent() == v.kit), kind + " releases every volume into the kit pool")

	t.context = "vfx_r13/tick_fixture"
	var actors: Array = [e]
	for kind in ["fast", "brute", "shielded", "support"]:
		g._spawn(kind, g.camps.camps[0].s)
		actors.append(g.enemies.back())
	var lab := Lab.new()
	lab.game = g; lab.crowd = actors; lab._build_catalog()
	var ticks: Array = lab.catalog.filter(func(row): return row.group == "tick")
	t.check(ticks.size() == 7, "four single-element ticks, two mixed cases and the four-badge status case")
	# Claude r13: this fixture has no towers, so only the tick (and status) rows are comparable here.
	var tick_errors: Array = lab.catalog_errors().filter(func(err): return not String(err).begins_with("tower "))
	t.check(tick_errors.is_empty(), "updated tick inventory agrees with the real catalogue", str(tick_errors))
	for row in ticks:
		lab._prepare_capture_actors(row)
		t.check(lab._actor_evidence(lab._target(0)).visible_actors == 1, str(row.name) + " shows one actor")
		var frames: Array = Lab.capture_ages(row).map(func(age): return Lab.capture_frames(age))
		t.check(frames.size() == 6 and frames.back() >= 42, str(row.name) + " includes pulse and return to persistent skin")
	lab.free()
	v.monitor.clear(); g.remove_child(v); v.free()
	for actor in actors:
		g.enemies.erase(actor); g.remove_child(actor); actor.free()
	t.finish()
