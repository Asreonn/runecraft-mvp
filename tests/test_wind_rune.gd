extends RefCounted
## Generic route controls, fixed-phase fields, inherited delivery and anti-hold invariants.

const V := preload("res://scripts/dev/vnext_validation.gd")
const Routes := preload("res://scripts/combat_routes.gd")

class PartialNavigation extends RefCounted:
	var curve: Curve3D
	func force_advance(e, delta: float) -> float:
		e.s += delta * 0.25
		return absf(delta * 0.25)
	func position_at(along: float, _lateral: float) -> Vector3:
		return curve.sample_baked(along * 2.0)

func _op(family: String, uid: String, params: Dictionary = {}, slots: Dictionary = {}) -> Dictionary:
	return {"family": family, "uid": uid, "rune": "wind", "grade": 5, "depth": 0, "params": params, "slots": slots}

func _close(actual: float, expected: float) -> bool:
	return absf(actual - expected) < 0.00001

func _damage(amount := 10.0, uid := "test.host") -> Dictionary:
	return _op("Damage", uid, {"amount": amount, "element": "fire"})

func _gather(dist := 0.3, uid := "test.gather", slots: Dictionary = {}) -> Dictionary:
	return _op("PathGather", uid, {"route_radius": 1.1, "dist": dist, "exclude_seed": true, "carry_host": false}, slots)

func _field(mode := "converge", uid := "test.vortex", carry := true, slots: Dictionary = {}) -> Dictionary:
	return _op("CreateGroundField", uid, {"kind": "route_vortex" if mode == "converge" else "route_current", "shape": "route_band", "r": 1.1,
		"route_radius": 1.1, "route_flow": {"mode": mode, "dist": 0.1}, "dur": 2.0, "tick_interval": 0.5,
		"tick_slot": "vortex", "carry_host": carry, "frac": 0.15, "native": []}, slots)

func _stream(uid := "test.stream", slots: Dictionary = {}) -> Dictionary:
	return _op("PathStream", uid, {"length": 2.0, "speed": 2.0, "front_width": 0.15, "direction": -1, "frac": 0.35, "carry_host": true}, slots)

func _enemies(game, positions: Array) -> Array:
	V.reset(game)
	var out: Array = []
	for at in positions:
		var e = V.enemies(game, 1, float(at))[0]
		e.hp = 10000.0
		e.max_hp = 10000.0
		e.navigation = null
		e.spawn_s = 0.0
		e.control_resist = 0.0
		e.rewind_credit = -1.0
		e.sync_position()
		out.append(e)
	return out

func _hit(game, ops: Array, e, tower := -100) -> void:
	game.combat.run_event(ops, e, e.tile_pos(), game.combat.ctx_new(tower))

func _advance_fields(game, delta: float) -> void:
	game.now += delta
	game.combat.update_fields(delta)

func run(game, t) -> void:
	_catalog(game, t)
	var cb = game.combat
	var es := _enemies(game, [8.0, 7.5, 8.5, 10.0])
	var hits := _damage(2.0, "gather.child")
	_hit(game, [_damage(), _gather(0.3, "test.gather", {"gather": [hits]})], es[0])
	t.check(_close(es[0].s, 8.0) and _close(es[0].hp, 10000.0 - 10.0), "gather seed stays put and is hit once")
	t.check(_close(es[1].s, 7.8) and _close(es[2].s, 8.2), "gather pulls both route directions without overshoot")
	t.check(_close(es[1].hp, 10000.0 - 2.0) and _close(es[2].hp, 10000.0 - 2.0) and es[3].hp == 10000.0,
		"gather delivers only selected child, never host damage")
	es[1].route_id = "other-route"
	var hp := 0.0
	var before: float = es[1].s
	_hit(game, [_gather()], es[0])
	t.check(es[1].s == before, "gather excludes another route identity")
	es = _enemies(game, [8.0, 7.8])
	es[1].spawn_s = 8.0
	_hit(game, [_damage(), _field(), _stream(), _gather()], es[0])
	var waiting_field: Dictionary = cb.fields[0]
	_advance_fields(game, 0.5)
	cb.step_scheduled(0.5)
	t.check(es[1].s == 7.8 and es[1].hp == 10000.0 and not waiting_field.members.has(es[1].eid),
		"pre-spawn actor receives no gather, field membership, carried damage or stream contact")

	es = _enemies(game, [8.0, 8.5])
	es[0].hp = 1.0
	_hit(game, [_damage(), _gather()], es[0])
	t.check(not es[0].alive and es[1].s < 8.5, "lethal source preserves its pre-hit anchor")

	es = _enemies(game, [8.0])
	var ctx: Dictionary = cb.ctx_new(-100)
	ctx.route_id = Routes.route_of(es[0])
	es[0].spawn_s = 7.8
	var actual: float = cb.move_route(es[0], -3.0, ctx)
	t.check(_close(actual, -0.2) and _close(es[0].rewind_credit, 0.8), "spawn clamp consumes only actual rewind")
	cb.move_route(es[0], 0.3, ctx)
	t.check(_close(es[0].rewind_credit, 0.8), "forward forced pull never regenerates credit")
	cb.move(es[0], 0.4, false)
	t.check(_close(es[0].rewind_credit, 0.9), "actual natural forward walk regenerates at 0.25")
	es[0].shield = 2.0
	before = es[0].s
	cb.move_route(es[0], -0.2, ctx)
	t.check(es[0].s == before and _close(es[0].rewind_credit, 0.9), "shield rejection consumes no credit")
	es[0].shield = 0.0
	es[0].control_resist = 0.5
	actual = cb.move_route(es[0], -0.2, ctx)
	t.check(_close(actual, -0.09), "control resistance and soft credit attenuation apply once")

	es = _enemies(game, [8.0])
	var nav := PartialNavigation.new()
	nav.curve = es[0].path
	es[0].navigation = nav
	ctx = cb.ctx_new(-100)
	ctx.route_id = Routes.route_of(es[0])
	var bleed := _op("ApplyStatus", "test.bleed", {"status": "bleed", "per_tile": 4.0, "dur": 3.0, "max_stacks": 1, "max_int": 1})
	cb.apply_status(es[0], bleed, ctx)
	hp = es[0].hp
	actual = cb.move_route(es[0], -0.4, ctx)
	t.check(_close(actual, -0.1) and _close(es[0].rewind_credit, 0.9), "lane-limited movement consumes only actual credit")
	t.check(es[0].hp < hp and es[0].hp > hp - 2.0, "bleed uses real absolute forced travel after lane resolution")
	# A forced bleed sub-event never becomes a fresh root capable of recurring its producer.
	es = _enemies(game, [8.0, 8.5])
	var recursive := _gather(0.5, "lineage.gather")
	bleed = _op("ApplyStatus", "test.loop_bleed", {"status": "bleed", "per_tile": 0.0, "dur": 3.0, "max_stacks": 1, "max_int": 1}, {"move": [recursive]})
	ctx = cb.ctx_new(-100)
	cb.apply_status(es[1], bleed, ctx)
	for record in es[1].get_all("bleed"): record.acc = 0.9
	_hit(game, [recursive], es[0])
	t.check(int(cb.stats.get("prop.PathGather.run", 0)) == 1 and int(cb.stats.get("lineage.blocked", 0)) >= 1,
		"forced bleed movement keeps initiating gather lineage")

	# Fixed field clock, endpoint tick, live source refresh and independent source identities.
	es = _enemies(game, [8.0, 8.5])
	_hit(game, [_damage(), _field()], es[0])
	var f: Dictionary = cb.fields[0]
	var fid: int = f.fid
	var next_tick: float = f.next_tick
	hp = es[1].hp
	t.check(hp == 10000.0 and int(f.tick_index) == 0, "field creation admits membership without an immediate tick")
	_advance_fields(game, 0.25)
	es[0].s = 8.1
	es[0].sync_position()
	_hit(game, [_damage(100.0), _field()], es[0])
	t.check(cb.fields.size() == 1 and cb.fields[0].fid == fid and cb.fields[0].next_tick == next_tick and cb.fields[0].anchor_s == 8.0,
		"refresh preserves anchor, identity and original tick phase")
	_advance_fields(game, 0.25)
	t.check(_close(es[1].hp, hp - 1.5), "vortex fraction applies original host payload exactly once after refresh")
	_advance_fields(game, 1.5)
	t.check(int(f.tick_index) == 4 and cb.fields.size() == 1, "large dt catches all four original phase ticks before refreshed expiry")
	_advance_fields(game, 0.25)
	t.check(cb.fields.is_empty() and int(f.tick_index) == 4, "field expiry emits no duplicate terminal tick")

	es = _enemies(game, [8.0])
	var push := _op("ForceMove", "test.seed_push", {"dist": 0.3})
	_hit(game, [push, _field()], es[0])
	t.check(es[0].s < 8.0 and cb.fields[0].anchor_s == 8.0, "same-event source movement cannot drag pre-hit field anchor")
	f = cb.fields[0]
	cb.update_fields(0.5)
	t.check(_close(float(f.left), 2.0) and int(f.tick_index) == 0, "new field does not age by dt preceding its creation")

	es = _enemies(game, [8.0])
	_hit(game, [_field("rewind", "current", false)], es[0])
	f = cb.fields[0]
	_advance_fields(game, 2.0)
	t.check(int(f.tick_index) == 4 and cb.fields.is_empty(), "two second field delivers exactly four ticks including terminal boundary")
	t.check(es[0].hp == 10000.0 and es[0].s < 8.0, "current has movement and no native damage")

	es = _enemies(game, [8.0, 8.5])
	_hit(game, [_field("converge", "a"), _field("converge", "b")], es[0])
	t.check(cb.fields.size() == 2, "different producer source nodes keep independent fields")
	cb.minis.owner_epochs[-100] = 1
	_advance_fields(game, 0.5)
	t.check(cb.fields.is_empty() and es[1].hp == 10000.0, "sold-owner epoch drops fields before delivering")

	# A folded physical route cannot join a far route interval.
	es = _enemies(game, [8.0, 10.0])
	_hit(game, [_field()], es[0])
	es[1].position = es[0].position
	cb.membership.step()
	f = cb.fields[0]
	t.check(not f.members.has(es[1].eid), "route field membership excludes physically adjacent remote route arm")
	cb.move_route(es[0], -1.0, cb.ctx_new(-100))
	t.check(int(cb.field_event_counts.get("field_exit.pushed_out", 0)) == 0, "movement inside route band does not fake an exit")

	es = _enemies(game, [8.0, 7.8, 7.1, 6.2, 5.0])
	_hit(game, [_damage(), _stream()], es[0])
	t.check(cb.route_streams.size() == 1 and es[1].hp == 10000.0, "stream starts with no synchronous host redelivery")
	game.now += 1.0
	cb.step_scheduled(1.0)
	t.check(_close(es[0].hp, 10000.0 - 10.0) and _close(es[1].hp, 10000.0 - 3.5) and _close(es[3].hp, 10000.0 - 3.5) and es[4].hp == 10000.0,
		"large-dt stream sweeps every crossed target once with one fraction")
	t.check(cb.route_streams.is_empty() and int(cb.stats.get("prop.PathStream.hit", 0)) == 3, "completed stream cleans itself with exact contact count")

	es = _enemies(game, [8.0, 7.8])
	_hit(game, [_stream()], es[0])
	game.now += 0.2
	cb.step_scheduled(0.2)
	es[1].s = 7.0
	game.now += 0.5
	cb.step_scheduled(0.5)
	t.check(int(cb.stats.get("prop.PathStream.hit", 0)) == 1, "visited target cannot be recontacted after rewind")
	cb.minis.owner_epochs[-100] = 1
	cb.step_scheduled(0.2)
	t.check(cb.route_streams.is_empty(), "owner epoch cancels a live stream")

	es = _enemies(game, [8.0, 7.8])
	es[1].shield = 5.0
	var prebreak := _damage(20.0, "test.prebreak")
	prebreak.params.event_phase = "pre_damage"
	var chill := _op("ApplyStatus", "test.chill", {"status": "slow", "pct": 0.3, "dur": 2.0})
	_hit(game, [chill, _stream("shield.stream", {"pass": [prebreak]})], es[0])
	game.now += 1.0
	cb.step_scheduled(1.0)
	t.check(es[1].shield == 0.0 and es[1].hp < 10000.0 and not es[1].has("slow"),
		"pre-phase shield break cannot enable status carry in the same route contact")

	es = _enemies(game, [8.0])
	var receipts: Array = []
	cb.register_payload("RouteObserve", func(_combat, _enemy, operation, contact_ctx, _pos):
		receipts.append([operation.uid, contact_ctx.delivery, contact_ctx.valid_hit_uid]))
	var preprobe := _op("RouteObserve", "pre", {"event_phase": "pre_damage"})
	var postprobe := _op("RouteObserve", "post")
	_hit(game, [_damage(), _field("converge", "delivery.field", true, {"vortex": [preprobe, postprobe]})], es[0])
	var delivery_before: int = cb._delivery_seq
	_advance_fields(game, 0.5)
	t.check(receipts.size() == 2 and receipts[0][1] == receipts[1][1] and receipts[0][1] >= 0
		and receipts[0][2] == receipts[1][2] and cb._delivery_seq == delivery_before + 1,
		"one natural field contact shares one delivery and hit UID across pre/carry/post")
	cb.unregister_payload("RouteObserve")

	es = _enemies(game, [8.0, 7.8])
	var same_node := {"node": "same", "n": 1.0, "n0": 1.0}
	var scaled_host := _damage(5.0, "compiled.host")
	scaled_host.params.pressure = same_node
	var scaled_stream := _stream("compiled.stream")
	scaled_stream.params.scale = 0.5
	scaled_stream.params.pressure = same_node
	ctx = cb.ctx_new(-100)
	Routes.capture(cb, es[0], es[0].tile_pos(), ctx)
	cb.propagate(scaled_stream, [scaled_host], es[0], es[0].tile_pos(), ctx)
	game.now += 1.0
	cb.step_scheduled(1.0)
	t.check(_close(es[1].hp, 10000.0 - 5.0 * 0.35), "same-node compiled host power avoids a second source scale")

	es = _enemies(game, [8.0, 7.8])
	var old_vnext: Dictionary = cb.vnext
	cb.vnext = cb.vnext.duplicate(true)
	cb.vnext.pressure.realized_window = true
	cb.pressure_window["-100|same"] = {int(floor(game.now)): 10.0}
	scaled_stream.params.scale = 1.0
	ctx = cb.ctx_new(-100)
	Routes.capture(cb, es[0], es[0].tile_pos(), ctx)
	cb.propagate(scaled_stream, [scaled_host], es[0], es[0].tile_pos(), ctx)
	game.now += 1.0
	cb.step_scheduled(1.0)
	var expected_pm := pow(11.0, -float(cb.vnext.pressure.alpha))
	t.check(_close(es[1].hp, 10000.0 - 5.0 * 0.35 * expected_pm)
		and _close(cb.pressure_realized(-100, "same"), 11.0), "route contact counts and applies same-node realized pressure once")
	cb.vnext = old_vnext

	# Inherited producer ops cannot recur through delayed carry.
	es = _enemies(game, [8.0, 7.8])
	ctx = cb.ctx_new(-100)
	ctx.carried = [_damage(), _field(), _stream()]
	cb.run_event([_stream("outer")], es[0], es[0].tile_pos(), ctx)
	game.now += 1.0
	cb.step_scheduled(1.0)
	t.check(cb.fields.is_empty() and cb.route_streams.is_empty() and _close(es[1].hp, 10000.0 - 3.5), "inherited carry excludes all field and propagator producers")

	es = _enemies(game, [8.0, 7.8])
	var saved_curve: Curve3D = game.wb.curve
	game.wb.curve = null
	cb.run_event([_gather(), _stream(), _field()], null, Vector2.ZERO, cb.ctx_new(-100))
	t.check(cb.fields.is_empty() and cb.route_streams.is_empty() and cb.stats.get("field.no_route", 0) == 1,
		"no active route yields explicit no_route without invented actors")
	game.wb.curve = saved_curve

	# 120 simulated seconds, 1/10/50 sources; all share one target credit account.
	for sources in [1, 10, 50]:
		es = _enemies(game, [8.0])
		ctx = cb.ctx_new(-100)
		ctx.route_id = Routes.route_of(es[0])
		var walked := 0.0
		var rewound := 0.0
		for step in 1200:
			var start: float = es[0].s
			cb.move(es[0], 0.1, false)
			walked += es[0].s - start
			for source in sources:
				ctx.tower = source
				rewound -= minf(0.0, cb.move_route(es[0], -0.14, ctx))
		t.check(rewound <= 1.0 + 0.25 * walked + 0.00001 and es[0].s >= 8.0 + 0.75 * walked - 1.0 - 0.00001,
			"%d sources obey 120-second rewind inequality and cannot hold forever" % sources)
	_compiled_scenarios(game, t)
	V.reset(game)
	t.finish()


func _catalog(game, t) -> void:
	var abilities := 0
	for rune in game.spec.runes.values(): abilities += rune.abilities.size()
	t.check(game.spec.runes.size() == 14 and abilities == 70, "catalog contains 14 families and 70 abilities")
	for grade in range(1, 6):
		var program: Dictionary = game.rl.compile_recipe("wind%d" % grade)
		t.check(not program.has("error") and program.ops.size() == grade, "Wind G%d opens exactly %d verbs" % [grade, grade])
	t.check(game.rl.parse("fire1{fire_hit:[wind1:confluence]}").has("error"), "locked Wind ability cannot be grafted")
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/wind/parity_recipes_650.json"))
	var compiled := 0
	for recipe in recipes:
		var program: Dictionary = game.rl.compile_recipe(str(recipe))
		if not program.has("error") and program.get("rejected", []).is_empty(): compiled += 1
	t.check(recipes.size() == 650 and compiled == 650, "all 650 directed Wind graft recipes compile", "%d/650" % compiled)
	var prepared := "wind3{confluence:[fire2:burn],countercurrent:[ice2:chill]}"
	var native: Dictionary = game.rl.compile_recipe(prepared)
	var replacement: Dictionary = game.rl.compile_recipe("wind5=(%s)" % prepared)
	t.check(not native.has("error") and not replacement.has("error") and game.rl.to_json(native).ops == game.rl.to_json(replacement).ops,
		"Mode C replaces one Wind root and preserves both prepared branches")
	t.check(game.rl.compile_recipe("wind2=(%s)" % prepared).has("error"), "Mode C rejects an under-grade Wind carrier")
	var unlocks = preload("res://scripts/unlocks.gd").starting()
	t.check(not unlocks.rune_open("wind") and unlocks.grant("rune_families", "wind") and unlocks.rune_open("wind"),
		"Wind stays outside starting families and opens through the existing grant")
	var original: Dictionary = game.serialize()
	var saved: Dictionary = original.duplicate(true)
	saved.inventory[0] = game.rl.parse("wind5=(%s)" % prepared)
	t.check(int(saved.version) == 13 and game.restore(saved) and game.inventory[0] == saved.inventory[0],
		"save v13 preserves Wind and its prepared branches without a schema bump")
	t.check(game.restore(original), "catalog save probe restores its original game state")
	var offered := false
	for visit in 200:
		for offer in game.merchants.visit_stock("wind-pool-%d" % visit):
			if offer.get("item") is Dictionary and offer.item.get("rune", "") == "wind": offered = true
	t.check(offered, "unlocked Wind is actually offered by the live merchant pool")


func _compiled_scenarios(game, t) -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/wind/scenarios_10.json"))
	t.check(rows.size() == 10, "F131-F140 extend the unchanged 130-row matrix")
	for row in rows:
		var id := str(row.id)
		var es := _enemies(game, [8.0, 7.4, 8.4, 6.9, 7.8])
		var program: Dictionary = game.rl.compile_recipe(str(row.recipe))
		if not t.check(not program.has("error") and program.get("rejected", []).is_empty(), id + " compiles"):
			continue
		for repeat in (5 if id == "F134" else 1): _hit(game, program.ops, es[0])
		if id == "F136":
			for e in es: game.combat.move(e, 1.1, false)
		# Include fields explicitly: the shared V.advance helper only ages statuses and scheduled events.
		for step in 60:
			game.now += 0.05
			for e in es:
				if e.alive: game.combat.tick_statuses(e, 0.05)
			game.combat.update_fields(0.05)
			game.combat.step_scheduled(0.05)
		var stats: Dictionary = game.combat.stats
		if id in ["F131", "F132"]:
			t.check(float(stats.get("native_attack.invoke", 0)) > 0.0 and float(stats.get("dmg.wind", 0)) > 0.0
				and float(stats.get("field.created.route_current", 0)) > 0.0, id + " invokes the real Wind donor grade")
		else:
			t.check(float(stats.get("dmg.wind", 0)) == 0.0, id + " does not import donor Wind damage")
		if id in ["F133", "F134"]:
			t.check(float(stats.get("prop.PathGather.hit", 0)) > 0.0, id + " gathers live targets")
		elif id in ["F135", "F136"]:
			t.check(float(stats.get("field.created.route_current", 0)) > 0.0 and float(stats.get("route.rewound", 0)) > 0.0,
				id + " creates a working current from its host event")
		elif id in ["F137", "F138"]:
			t.check(float(stats.get("prop.PathStream.hit", 0)) > 0.0, id + " carries its host along the route")
		elif id in ["F139", "F140"]:
			t.check(float(stats.get("field.created.route_vortex", 0)) > 0.0 and float(stats.get("route.rewound", 0)) > 0.0
				and float(stats.get("route.pulled_forward", 0)) > 0.0, id + " vortex pulls in both directions")
