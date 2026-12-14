extends RefCounted
const Kit := preload("res://scripts/vfx/vfx_kit.gd")
const Styles := preload("res://scripts/vfx/vfx_styles.gd")
const Geometry := preload("res://scripts/combat_geometry.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")
const Stage := preload("res://tests/visual/vfx_showcase.gd")


func run(g, t) -> void:
	t.context = "vfx_area/runtime"
	var kit: Kit = g.vfx.kit
	kit.clear_all()
	kit.cosmetics = true
	# Exercise exactly the canonical compiler path used by the render catalogue.
	for donor in ["ice5:frost_nova", "fire5:heat_wave", "meteor4:aftershock"]:
		var compiled: Dictionary = g.rl.compile_recipe("fire5{fire_hit:[%s]}" % donor)
		var ops: Array = g.rl.walk(compiled.get("ops", []))
		t.check(ops.any(func(row): return row.family == "ExpandingRing"), "capture donor compiles a real ring: " + donor)
	for level in Styles.QUALITY:
		kit.set_quality(level)
		for el in Styles.HUES:
			g.vfx.area(Vector3.ZERO,0.8,el)
			t.check(kit.anims.size()>=2 and is_equal_approx(kit.anims[0].size,1.6),"true radius "+el+"/"+level)
			for a in kit.anims: t.check(a.size<=1.6,"area stays within footprint")
			kit.step(1.0)
			kit.flush()
			t.check(kit.anims.is_empty(),"area expires "+el)
	_waves(g,t)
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
		t.check(not rec.visible,"exclusion hides the newborn front")
		var previous := -1.0
		for dt in [0.1,0.22]:
			g.combat.step_scheduled(dt)
			waves.step()
			var inner: float = rec.inner
			var outer: float = rec.outer
			var expected: float = float(wave.cur_r) * 2.0
			t.check(is_equal_approx(outer, expected + float(wave.front_width)), "outer edge follows real cur_r + half-width")
			t.check(is_equal_approx(inner, maxf(float(wave.center_exclude) * 2.0, expected - float(wave.front_width))), "inner edge follows width and centre exclusion")
			t.check(expected > previous and outer < float(wave.max_r) * 2.0, "front advances instead of appearing at maximum R")
			t.check(rec.at.distance_to(Vector3(pos.x*2.0,rec.at.y,pos.y*2.0))<0.0001,"front uses combat coordinates")
			previous = expected
		var held: float = rec.outer
		kit.step(2.0)
		waves.step()
		t.check(rec.outer==held,"pausing holds the front")
		g.combat.step_scheduled(2.0)
		waves.step()
		t.check(g.combat.active_waves.is_empty() and waves.records.is_empty(),"front ends with real wave")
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

