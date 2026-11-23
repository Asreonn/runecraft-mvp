extends RefCounted
## Area presentation contracts: full-radius pack composition, bounded card travel,
## quality budgets, merge admission and pooled lifetime. No renderer assertion here.
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Geometry := preload("res://scripts/combat_geometry.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")
const Stage := preload("res://tests/visual/vfx_showcase.gd")


func run(g, t) -> void:
	t.context = "vfx_area/layout"
	for radius in [0.08, 0.4, 1.6, 6.0]:
		for rim in [false, true]:
			var size: float = radius * 0.18
			var travel: float = radius * 0.08
			var points: Array = Kit.area_layout(7, radius, size, 0.8, rim, travel)
			var farthest := 0.0
			for point in points:
				farthest = maxf(farthest, point.length())
				t.check(point.length() + sqrt(2.0) * size + travel <= radius + 0.00001,
					"card corners and full travel fit real area", str([radius, rim, point]))
			t.check(farthest > radius * 0.45, "motifs reach the outer disk instead of clumping centrally")
	t.check(Kit.area_layout(0, 1.0, 0.1, 0.8, false).is_empty(), "zero budget produces zero cards")

	t.context = "vfx_area/runtime"
	var kit: Kit = g.vfx.kit
	kit.clear_all()
	kit.cosmetics = true
	# Exercise exactly the canonical compiler path used by the render catalogue.
	for donor in ["ice5:frost_nova", "fire5:heat_wave", "meteor4:aftershock"]:
		var compiled: Dictionary = g.rl.compile_recipe("fire5{fire_hit:[%s]}" % donor)
		var ops: Array = g.rl.walk(compiled.get("ops", []))
		t.check(ops.any(func(row): return row.family == "ExpandingRing"), "capture donor compiles a real ring: " + donor)
	var anchor: Vector3 = g.path_point(g.camps.camps[0].s)
	for quality in ["low", "high", "ultra"]:
		kit.set_quality(quality)
		for element in Styles.data().elements:
			kit.step(2.0)
			var layers: Array = Styles.element(element).area
			t.check(layers[0].get("shape") == "area_edge" and layers[0].size == 1.0,
				"area %s has an exact-radius edge" % element)
			kit.play(layers, anchor, element, {"mode": "area", "R": 1.6})
			t.check(not kit.anims.is_empty(), "area %s emits its element motif at %s" % [element, quality])
			var surfaces: Array = kit.anims.filter(func(anim): return anim.kind == "area_surface")
			t.check(surfaces.size() == 1, "every quality retains one broad contact surface: %s/%s" % [element, quality])
			if surfaces.size() == 1:
				var surface: MeshInstance3D = surfaces[0].node
				t.check(is_equal_approx(surface.scale.x, 3.2) and is_equal_approx(surface.scale.z, 3.2), "surface uses the real disk diameter, not the square-card bound")
				t.check(surface.material_override.get_shader_parameter("flip") != null, "broad contact uses a real user-pack texture")
			var max_corner := 0.0
			for i in 50:
				kit.step(0.02)
				for anim in kit.anims:
					if anim.kind == "flip":
						var p: Vector3 = anim.node.position - anchor
						max_corner = maxf(max_corner, Vector2(p.x, p.z).length() + sqrt(2.0) * float(anim.size))
					elif anim.kind in ["spike", "rock"]:
						max_corner = maxf(max_corner, _mesh_corner(anim.node, anchor))
			t.check(max_corner <= 1.60001, "animated cards stay within area for their whole life", str(max_corner))
			kit.step(1.0)
			t.check(kit.anims.is_empty(), "area %s releases every transient card" % element)
	kit.set_quality("high")
	kit.step(2.0)
	var edge: Array = [Styles.element("fire").area[0]]
	var count0: int = kit.ground_soft.emitted
	kit.play(edge, anchor, "fire", {"mode": "area", "R": 0.8})
	kit.play(edge, anchor, "fire", {"mode": "area", "R": 1.6})
	t.check(kit.ground_soft.emitted == count0 + 2, "different radii never merge and hide the larger area")
	kit.play(edge, anchor + Vector3(0.3, 0, 0), "fire", {"mode": "area", "R": 1.6})
	t.check(kit.ground_soft.emitted == count0 + 3, "distinct centres keep their own area boundary")
	kit.clear_all()
	# Very small areas must also contain stone trajectories and tilted ice spikes.
	for element in ["ice", "physical", "impact"]:
		kit.step(2.0)
		kit.play(Styles.element(element).area, anchor, element, {"mode": "area", "R": 0.12})
		var peak := 0.0
		for i in 50:
			for anim in kit.anims:
				if anim.kind in ["spike", "rock"]: peak = maxf(peak, _mesh_corner(anim.node, anchor))
			kit.step(0.02)
		t.check(peak <= 0.12001, "small %s area contains its actual mesh corners from birth" % element, str(peak))
	kit.clear_all()
	# Coalescing and overload must bound the new pooled surfaces too. Distinct
	# centres still retain the inexpensive exact-radius batch boundary.
	kit.step(2.0)
	var layers: Array = Styles.element("fire").area
	kit.play(layers, anchor, "fire", {"mode": "area", "R": 1.6})
	kit.play(layers, anchor, "fire", {"mode": "area", "R": 1.6})
	t.check(kit.anims.filter(func(anim): return anim.kind == "area_surface").size() == 1, "same-impact coalescing also bounds full-footprint surfaces")
	for i in 20:
		kit.play(layers, anchor + Vector3(float(i + 1), 0, 0), "fire", {"mode": "area", "R": 1.6})
	t.check(kit.anims.filter(func(anim): return anim.kind == "area_surface").size() == 8, "overload retains at most eight detailed disk surfaces in the admission window")
	kit.clear_all()
	_waves(g, t)
	t.finish()


func _waves(g, t) -> void:
	t.context = "vfx_area/real_expanding_ring"
	V.reset(g)
	var es: Array = V.enemies(g, 3, 6.0, 0.4)
	var pos: Vector2 = es[0].tile_pos()
	var waves = g.vfx.monitor.waves
	var kit: Kit = g.vfx.kit
	kit.clear_all()
	kit.cosmetics = true
	var op: Dictionary = {"uid": "vfx-test-ring", "params": {}}
	var params: Dictionary = {"r": 1.25, "speed": 1.8, "front_width": 0.18, "center_exclude": 0.15}
	var ctx: Dictionary = g.combat.ctx_new(-901, 0, null, 1.0)
	for el in ["ice", "fire", "impact"]:
		Geometry.expanding_ring(g.combat, op, params, [], es[0], pos, ctx, [], [], el, 1.0)
		t.check(g.combat.active_waves.size() == 1, "%s creates one real runtime ring" % el)
		t.check(kit.anims.is_empty(), "ring start never plays the instantaneous disk recipe")
		var wave: Dictionary = g.combat.active_waves[0]
		var snapshot: Dictionary = wave.duplicate(true)
		waves.step()
		t.check(wave == snapshot, "observer never mutates live combat state")
		t.check(waves.records.size() == 1, "one observed wave owns one visual front")
		var rec: Dictionary = waves.records[0]
		var node: MeshInstance3D = rec.node
		var crest: MeshInstance3D = rec.crest
		t.check(crest.mesh.get_surface_count() == 1 and crest.material_override.get_shader_parameter("flip") != null, "raised front is one shared strip using the carried element's pack texture")
		t.check(crest.custom_aabb.size.y >= 0.0 and not crest.visible, "centre exclusion hides the newborn front with a non-negative culling box")
		var previous := -1.0
		for dt in [0.1, 0.22]:
			g.combat.step_scheduled(dt)
			# Neither a kit clock advance nor a fresh play call positions this front.
			waves.step()
			var inner: float = float(node.get_instance_shader_parameter("inner_radius"))
			var outer: float = float(node.get_instance_shader_parameter("outer_radius"))
			var expected: float = float(wave.cur_r) * 2.0
			t.check(is_equal_approx(outer, expected + float(wave.front_width)), "outer edge follows real cur_r + half-width")
			t.check(is_equal_approx(inner, maxf(float(wave.center_exclude) * 2.0, expected - float(wave.front_width))), "inner edge follows width and centre exclusion")
			t.check(expected > previous and outer < float(wave.max_r) * 2.0, "front advances instead of appearing at maximum R")
			t.check(node.position.distance_to(Vector3(pos.x * 2.0, node.position.y, pos.y * 2.0)) < 0.0001, "front uses the combat X/Z world coordinates")
			t.check(is_equal_approx(float(crest.get_instance_shader_parameter("inner_radius")), inner)
				and is_equal_approx(float(crest.get_instance_shader_parameter("outer_radius")), outer), "raised crest uses exactly the live ground-contact band")
			t.check(is_equal_approx(crest.custom_aabb.size.x, outer * 2.0)
				and crest.custom_aabb.size.y > 0.0, "shader-displaced crest has a live, bounded culling box")
			previous = expected
		var held: Transform3D = node.transform
		kit.step(2.0)
		waves.step()
		t.check(node.transform == held, "visual time cannot advance or expire a paused combat wave")
		g.combat.step_scheduled(2.0)
		waves.step()
		t.check(g.combat.active_waves.is_empty() and waves.records.is_empty() and not node.visible and not crest.visible, "both front layers release exactly when the real wave finishes")
	# Identical simultaneous rings stay separate; cosmetic limits never cap logical waves.
	for i in 26:
		Geometry.expanding_ring(g.combat, op, params, [], es[0], pos, ctx, [], [], "ice", 1.0)
	waves.step()
	t.check(g.combat.active_waves.size() == 26 and waves.records.size() == 24, "front budget drops cosmetics only, even for identical simultaneous rings")
	g.combat.minis.clear_owner(-901)
	g.combat.step_scheduled(0.01)
	waves.step()
	t.check(g.combat.active_waves.is_empty() and waves.records.is_empty(), "owner epoch cancellation drops every real and visual front")
	# Real delayed start: no anticipation disk or early front; reset cancels the live wave.
	params["delay"] = 0.4
	Geometry.expanding_ring(g.combat, op, params, [], es[0], pos, ctx, [], [], "ice", 1.0)
	waves.step()
	t.check(waves.records.is_empty() and g.combat.active_waves.is_empty(), "delayed ring has no early visual")
	g.now += 0.41
	g.combat.step_scheduled(0.0)
	waves.step()
	t.check(waves.records.size() == 1, "delayed ring appears only after real scheduled start")
	kit.clear_all()
	t.check(waves.records.is_empty(), "kit scene reset returns all observed wave nodes to their pools")
	waves.step()
	t.check(waves.records.size() == 1, "a still-live wave can be redrawn after capture reset")
	kit.cosmetics = false
	waves.step()
	t.check(waves.records.is_empty() and g.combat.active_waves.size() == 1, "cosmetics off releases fronts without dropping mechanics")
	kit.cosmetics = true
	# No enemies/particles: the facade must still wake up for an active ring.
	for e in es:
		e.alive = false
		e.queue_free()
	g.enemies.clear()
	g.vfx._process(0.0)
	t.check(waves.records.size() == 1, "empty-scene idle shortcut never hides an active front")
	g.combat.reset()
	g.vfx._process(0.0)
	t.check(waves.records.is_empty(), "combat reset releases the front even while paused")
	# A capture now advances real engine frames. Test its quantisation without
	# calling a render coroutine on an unattached Node under Dummy rendering.
	t.check(Stage.capture_frames(0.16) == 10, "capture age rounds up to ten actual engine frames")
	t.check(Stage.capture_frames(0.30) == 18, "exact frame boundary never drifts by a tick")
	t.check(Stage.capture_frames(0.0) == 0, "zero age adds no unreported engine frame")


static func _mesh_corner(node: MeshInstance3D, anchor: Vector3) -> float:
	var bounds: AABB = node.get_aabb()
	var reach := 0.0
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var p: Vector3 = node.transform * Vector3(x, y, z) - anchor
				reach = maxf(reach, Vector2(p.x, p.z).length())
	return reach
