extends RefCounted
## Opposite live streams must draw the newly contacted stream's route tangent.
## These drive the real stream handler and cosmetic facade; no pixel claim.
const Routes := preload("res://scripts/combat_routes.gd")
const Validation := preload("res://scripts/dev/vnext_validation.gd")
const Kit := preload("res://scripts/vfx/vfx_kit.gd")


func _actor(g):
	Validation.reset(g)
	g.vfx.monitor.clear()
	g.vfx.kit.clear_all()
	var e = Validation.enemies(g, 1, float(g.camps.camps[0].s))[0]
	e.visible = true
	e.navigation = null
	e.spawn_s = 0.0
	e.sync_position()
	Validation.reveal(g, e.cell(), 10.0)
	return e


func _start(g, e, direction: float, distance: float, seed_eid := -1) -> Dictionary:
	var op := {"family": "PathStream", "uid": "vfx.r7.stream", "rune": "wind", "grade": 5, "depth": 0,
		"params": {"length": 2.0, "speed": 1.0, "front_width": 0.02, "direction": direction,
			"frac": 1.0, "carry_host": false, "element": "wind"}, "slots": {}}
	var ctx: Dictionary = g.combat.ctx_new(-970, 0, null, 1.0, "wind")
	ctx.path_s = float(e.s) - direction * distance
	ctx.route_id = Routes.route_of(e)
	ctx.route_seed_eid = seed_eid
	Routes.stream(g.combat, op, [], null, Vector2.ZERO, ctx, 1.0)
	return g.combat.route_streams.back()


func _flows(kit: Kit) -> Array:
	return kit.anims.filter(func(row): return row.kind == "flow")


func _tangent(e) -> Vector3:
	return e.path.sample_baked((float(e.s) + 0.05) * 2.0) - e.path.sample_baked((float(e.s) - 0.05) * 2.0)


func _check_direction(g, t, e, direction: float, label: String) -> void:
	var flows: Array = _flows(g.vfx.kit)
	t.check(not flows.is_empty(), label + " emits route pack cards")
	for row in flows:
		var points: Array = row.points
		t.check((points.back() - points[0]).dot(_tangent(e)) * direction > 0.0,
			label + " follows the contacted stream's tangent")
	if not flows.is_empty():
		var row: Dictionary = flows[0]
		var before: Vector3 = row.node.position
		g.vfx.kit.step(0.08)
		t.check((row.node.position - before).dot(_tangent(e)) * direction > 0.0,
			label + " moves along that tangent on the cosmetic clock")


func _duplicate(g, t, e) -> void:
	var before: int = g.vfx.kit.total_emits()
	var count: int = _flows(g.vfx.kit).size()
	g.vfx.event("route_stream", e.world_pos(), "wind")
	t.check(g.vfx.kit.total_emits() == before and _flows(g.vfx.kit).size() == count,
		"duplicate callback cannot reemit an already observed visit")


func run(g, t) -> void:
	g.vfx.set_process(false)
	g.vfx.set_cosmetics(true)
	var kit: Kit = g.vfx.kit
	var mon = g.vfx.monitor
	for first in [-1.0, 1.0]:
		t.context = "vfx_r7/routes/sequential/" + str(first)
		var e = _actor(g)
		var hp: float = e.hp
		var along: float = e.s
		var earlier := _start(g, e, first, 0.2)
		var later := _start(g, e, -first, 0.6)
		Routes.step_streams(g.combat, 0.25)
		t.check(earlier.visited.has(e.eid) and not later.visited.has(e.eid),
			"first stream contacts the actor while opposite stream is still approaching")
		_check_direction(g, t, e, first, "first stream")
		_duplicate(g, t, e)
		kit.clear_all()
		Routes.step_streams(g.combat, 0.4)
		t.check(g.combat.route_streams.has(earlier) and earlier.visited.has(e.eid) and later.visited.has(e.eid),
			"old visited record remains live when the opposite stream arrives")
		_check_direction(g, t, e, -first, "next opposite stream")
		_duplicate(g, t, e)
		t.check(e.s == along and e.hp == hp, "empty stream payload and observer preserve actor position and HP")

	for first in [-1.0, 1.0]:
		t.context = "vfx_r7/routes/same_step/" + str(first)
		var e = _actor(g)
		var earlier := _start(g, e, first, 0.2)
		var later := _start(g, e, -first, 0.2)
		Routes.step_streams(g.combat, 0.25)
		t.check(earlier.visited.has(e.eid) and later.visited.has(e.eid),
			"both opposite streams contact the same actor in one real combat step")
		var positive: Array = []
		var negative: Array = []
		for row in _flows(kit):
			var points: Array = row.points
			var dot: float = (points.back() - points[0]).dot(_tangent(e))
			if dot > 0.0: positive.append(row)
			if dot < 0.0: negative.append(row)
		t.check(not positive.is_empty() and not negative.is_empty(), "same-step callbacks retain both opposite tangents")
		t.check(positive.size() == negative.size(), "each opposite contact gets its own complete card set")
		var positive_start: Vector3 = positive[0].node.position if not positive.is_empty() else Vector3.ZERO
		var negative_start: Vector3 = negative[0].node.position if not negative.is_empty() else Vector3.ZERO
		kit.step(0.08)
		if not positive.is_empty():
			t.check((positive[0].node.position - positive_start).dot(_tangent(e)) > 0.0, "forward cards travel forward")
		if not negative.is_empty():
			t.check((negative[0].node.position - negative_start).dot(_tangent(e)) < 0.0, "reverse cards travel backward")
		_duplicate(g, t, e)

	t.context = "vfx_r7/routes/skipped_and_seed_visits"
	var e = _actor(g)
	var seeded := _start(g, e, 1.0, 0.2, e.eid)
	var hidden := _start(g, e, -1.0, 0.2)
	e.visible = false
	Routes.step_streams(g.combat, 0.25)
	t.check(hidden.visited.has(e.eid) and _flows(kit).is_empty(), "hidden real contact is observed without drawing")
	e.visible = true
	_start(g, e, 1.0, 0.2)
	Routes.step_streams(g.combat, 0.25)
	_check_direction(g, t, e, 1.0, "visible contact after hidden and seed visits")
	t.check(seeded.visited.has(e.eid), "initial seed exclusion remains gameplay-owned")

	t.context = "vfx_r7/routes/lifecycle"
	t.check(not mon._stream_visits.is_empty(), "observer retains live stream visit samples")
	Routes.step_streams(g.combat, 3.0)
	t.check(g.combat.route_streams.is_empty(), "real stream handler expires finished streams")
	kit.cosmetics = false
	mon.step(0.0)
	t.check(mon._stream_visits.is_empty(), "expired streams prune even with cosmetics disabled")
	kit.cosmetics = true
	_start(g, e, -1.0, 0.2)
	Routes.step_streams(g.combat, 0.25)
	t.check(not mon._stream_visits.is_empty(), "new contact repopulates observer")
	g.combat.reset()
	mon.clear()
	kit.clear_all()
	t.check(mon._stream_visits.is_empty() and mon.route_events.is_empty(), "run clear discards observed visits and event evidence")
	var reused := _start(g, e, 1.0, 0.2)
	t.check(int(reused.sid) == 1, "combat reset reuses the initial stream id")
	Routes.step_streams(g.combat, 0.25)
	_check_direction(g, t, e, 1.0, "reused stream id after run reset")
	mon.clear()
	kit.clear_all()
	g.combat.reset()
	t.finish()
