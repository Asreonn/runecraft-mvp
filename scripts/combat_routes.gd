extends RefCounted
## Generic route-space control, fixed-anchor fields and swept single-pass delivery.
## No rune identities, visual callbacks or count caps participate in gameplay.

const RoadRoute := preload("res://scripts/world/road_route.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")
const EPS := 0.000001


static func route_of(e) -> String:
	if str(e.route_id) != "": return str(e.route_id)
	return str(e.path.get_instance_id()) if e.path != null else ""


static func curve_of(cb, target = null) -> Curve3D:
	if target != null and target.path != null: return target.path
	if cb.game != null and "wb" in cb.game and cb.game.wb != null:
		return cb.game.wb.curve
	return null


## Capture before payload damage/movement. A lethal source still leaves a real anchor.
static func capture(cb, target, pos: Vector2, ctx: Dictionary) -> void:
	if target != null and target.path != null:
		ctx["path_s"] = float(target.s)
		ctx["route_id"] = route_of(target)
		ctx["route_curve"] = target.path if RoadRoute.is_network(target.path) else null
		ctx["route_seed_eid"] = int(target.eid)
		return
	if ctx.get("path_s", null) != null and str(ctx.get("route_id", "")) != "": return
	var curve := curve_of(cb)
	if RoadRoute.is_network(curve):
		# Ground effects pick their real road, including branches, once at creation.
		var origin := Vector3(pos.x * 2.0, 0.0, pos.y * 2.0)
		var best := INF
		for option: Curve3D in cb.game.wb.camp_curves + cb.game.wb.road_curves:
			var distance := option.get_closest_point(origin).distance_squared_to(origin)
			if distance < best:
				curve = option
				best = distance
		ctx["path_s"] = curve.get_closest_offset(origin) * 0.5
		ctx["route_curve"] = curve
	if curve == null or curve.point_count < 2: return
	ctx["route_id"] = str(curve.get_instance_id())
	if ctx.get("path_s", null) == null:
		# Project onto baked route segments; equal distances retain the earlier s.
		var points := curve.get_baked_points()
		var best_d := INF
		var best_s := 0.0
		var along := 0.0
		for i in range(1, points.size()):
			var a := Vector2(points[i - 1].x, points[i - 1].z) * 0.5
			var b := Vector2(points[i].x, points[i].z) * 0.5
			var ab := b - a
			var t := clampf((pos - a).dot(ab) / maxf(EPS, ab.length_squared()), 0.0, 1.0)
			var d := pos.distance_squared_to(a + ab * t)
			var span := points[i - 1].distance_to(points[i]) * 0.5
			if d < best_d - EPS:
				best_d = d
				best_s = along + t * span
			along += span
		ctx["path_s"] = best_s


static func has_route(ctx: Dictionary) -> bool:
	return ctx.get("path_s", null) != null and str(ctx.get("route_id", "")) != ""


static func projected_s(e, route_id: String, curve: Curve3D = null) -> float:
	if route_of(e) == route_id:
		return float(e.s)
	if curve != null:
		return RoadRoute.project(e.path, float(e.s), curve)
	return INF


static func eligible(cb, e, route_id: String, curve: Curve3D = null) -> bool:
	return is_instance_valid(e) and e.alive and not e.leaked and is_finite(projected_s(e, route_id, curve)) \
		and float(e.s) >= float(e.spawn_s) - EPS \
		and (not cb.game.has_method("cell_visible") or cb.game.cell_visible(e.cell()))


static func inside(f: Dictionary, e) -> bool:
	var s := projected_s(e, str(f.route_id), f.get("route_curve"))
	return absf(s - float(f.anchor_s)) <= float(f.route_radius) + EPS


static func snapshot(cb, anchor: float, radius: float, route_id: String, exclude := -1,
		curve: Curve3D = null) -> Array:
	var rows: Array = []
	for e in cb.game.enemies:
		if not eligible(cb, e, route_id, curve) or e.eid == exclude:
			continue
		var s := projected_s(e, route_id, curve)
		var distance := absf(s - anchor)
		if distance <= radius + EPS:
			rows.append([distance, int(e.eid), e, s])
	rows.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return rows


## Both local and inherited carry are filtered. Trigger producers never copy themselves.
static func filter_carry(carry: Array) -> Array:
	return carry.filter(func(o): return str(o.get("family", "")) in ["Damage", "ApplyStatus", "ForceMove", "ModifyIncomingDamage", "ManaSiphon", "ThresholdCounter"])


static func credit_config(cb) -> Dictionary:
	return cb.vnext.get("route_control", {})


static func credit_max(cb) -> float:
	return maxf(EPS, float(credit_config(cb).get("credit_max", 1.0)))


static func ensure_credit(cb, e) -> void:
	if e.rewind_credit < 0.0: e.rewind_credit = credit_max(cb)
	if e.spawn_s < 0.0: e.spawn_s = float(e.s)


static func regenerate(cb, e, walked: float) -> void:
	ensure_credit(cb, e)
	e.rewind_credit = minf(credit_max(cb), e.rewind_credit + walked * float(credit_config(cb).get("regen_per_tile", 0.25)))
	cb.count("route.walked", walked)


static func planned_delta(cb, e, delta_s: float, ctx: Dictionary, count_limits := false) -> float:
	if not eligible(cb, e, str(ctx.get("route_id", route_of(e))), ctx.get("route_curve")) or e.path == null or cb._shield_delivery(e, ctx): return 0.0
	ensure_credit(cb, e)
	var start: float = e.s
	var end: float = e.path.get_baked_length() * 0.5 - 0.02
	if start >= end or start < e.spawn_s - EPS: return 0.0
	var delta: float = delta_s * clampf(float(ctx.power), 0.0, 1.0) * float(e.control_factor())
	if cb.game.now < e.frozen_until:
		delta *= float(cb.INTER.frozen_pushed_short.effect.dist_mult)
	if delta < 0.0:
		var requested: float = -delta
		delta = -minf(-delta * e.rewind_credit / credit_max(cb), e.rewind_credit)
		if count_limits and -delta < requested - EPS: cb.count("route.move.credit_limited")
	return clampf(start + delta, float(e.spawn_s), end) - start


static func move_route(cb, e, delta_s: float, ctx: Dictionary) -> float:
	if not eligible(cb, e, str(ctx.get("route_id", route_of(e))), ctx.get("route_curve")) or e.path == null:
		cb.count("route.move.ineligible")
		return 0.0
	if cb._shield_delivery(e, ctx):
		cb.count("route.move.shield_blocked")
		return 0.0
	var start: float = e.s
	var delta := planned_delta(cb, e, delta_s, ctx, true)
	if absf(delta) <= EPS:
		cb.count("route.move.zero")
		return 0.0
	var goal := start + delta
	if e.navigation != null and e.navigation.has_method("force_advance"):
		e.navigation.force_advance(e, goal - start)
	else:
		e.s = goal
	var actual: float = e.s - start
	if actual < 0.0:
		e.rewind_credit = maxf(0.0, e.rewind_credit + actual)
		cb.count("route.rewound", -actual)
	elif actual > 0.0:
		cb.count("route.pulled_forward", actual)
	if absf(actual) > EPS:
		cb.count("route.move.success")
		cb._after_move(e, absf(actual), true, ctx.budget, ctx)
	return actual


static func mark_pressure(ctx: Dictionary, op: Dictionary) -> void:
	var pr: Dictionary = op.params.get("pressure", {})
	if not pr.is_empty():
		ctx.route_pressure_applied = ctx.route_pressure_applied.duplicate()
		ctx.route_pressure_applied[str(pr.get("node", ""))] = true


static func contact(cb, parent: Dictionary, op: Dictionary, instance_id: int, tick: int, e, natural := false) -> Dictionary:
	var ctx: Dictionary = cb.child_ctx(parent, int(parent.gen) + 1, float(parent.power))
	cb._delivery_seq += 1
	ctx.delivery = cb._delivery_seq
	ctx["route_pressure_nodes"] = {}
	ctx["route_pressure_applied"] = {}
	if natural:
		ctx.budget = {"left": cb.UNLIMITED}
		ctx.lineage = parent.get("propagation_lineage", {}).duplicate()
	ctx["host_carry"] = parent.get("host_carry", false)
	ctx = cb.with_lineage(ctx, str(op.uid))
	ctx.propagation_lineage = ctx.get("propagation_lineage", {}).duplicate()
	ctx.propagation_lineage[str(op.uid)] = true
	var uid := "%s|%d|%d|%d" % [str(op.uid), instance_id, tick, e.eid]
	ctx.hit_uid = uid
	ctx.valid_hit_uid = uid
	ctx["route_id"] = route_of(e)
	ctx["route_curve"] = e.path if RoadRoute.is_network(e.path) else null
	ctx["path_s"] = float(e.s)
	ctx = cb._delivery_ctx(ctx, e)
	ctx["route_contact"] = true
	return ctx


static func gather(cb, op: Dictionary, _target, _pos: Vector2, ctx: Dictionary, scale: float) -> void:
	if not has_route(ctx):
		cb.count("prop.PathGather.no_route")
		return
	var p: Dictionary = op.params
	cb._route_seq += 1
	var instance_id: int = cb._route_seq
	var anchor := float(ctx.path_s)
	var exclude := int(ctx.get("route_seed_eid", -1)) if bool(p.get("exclude_seed", true)) else -1
	var bm = cb.game.get("mods") if cb.game != null else null
	var wctx := {"rune": str(op.get("rune", "wind"))}
	var gather_r := float(p.get("route_radius", 1.0))
	if bm != null and bm.any("v3_wind_gather_radius"):
		gather_r = bm.value("v3_wind_gather_radius", gather_r, wctx)
	var gather_dist := float(p.get("dist", 0.0))
	if bm != null and bm.any("v3_wind_gather_strength"):
		gather_dist = bm.value("v3_wind_gather_strength", gather_dist, wctx)
	var rows := snapshot(cb, anchor, gather_r, str(ctx.route_id), exclude, ctx.get("route_curve"))
	if rows.is_empty(): cb.count("prop.PathGather.empty")
	for row in rows:
		var e = row[2]
		var c := contact(cb, ctx, op, instance_id, 0, e)
		c.power = float(c.power) * scale
		var pm: float = cb.pressure_hit(op, c)
		mark_pressure(c, op)
		c.power = float(c.power) * minf(1.0, pm)
		var requested := signf(anchor - float(row[3])) * minf(absf(anchor - float(row[3])), gather_dist)
		if absf(planned_delta(cb, e, requested, c)) <= EPS:
			cb.count("prop.PathGather.move_rejected")
			continue
		var subs: Array = cb.CombatPropagators.with_support(cb, op, op.slots.get("gather", []), c, e)
		var pre: Array = subs.filter(func(o): return str(o.params.get("event_phase", "")) in ["before_force_move", "pre_damage", "pre_tick_damage"])
		if absf(requested) > EPS and not cb._shield_delivery(e, c) and not pre.is_empty():
			cb.run_event(pre, e, e.tile_pos(), c)
		c["route_defer_membership"] = true
		var actual := move_route(cb, e, requested, c)
		if absf(actual) <= EPS:
			cb.count("prop.PathGather.move_rejected")
			cb.membership._flush(c.budget)
			continue
		cb.count("prop.PathGather.hit")
		cb.game.vfx.event("route_gather", e.world_pos(), str(p.get("element", "wind")))
		if e.alive and bm != null and bm.has_entry("v3_wind_gather_wet", wctx):
			var wet_s := float(bm.entry_params("v3_wind_gather_wet", wctx).get("wet_s", 1.0))
			cb.apply_status(e, {"family": "ApplyStatus", "uid": "v3.wind_gather_wet", "rune": "wind", "grade": 1, "depth": 0,
				"params": {"status": "wet", "dur": wet_s, "element": "water"}, "slots": {}}, c)
			cb.count("v3.wind_gather_wet")
		if e.alive and V3Artifacts.has(cb.game, "V3_STORM_CLOUD"):
			var sc_s := V3Artifacts.param("V3_STORM_CLOUD", "s", 2.0)
			cb.apply_status(e, {"family": "ApplyStatus", "uid": "v3.storm_cloud.cond", "rune": "wind", "grade": 1, "depth": 0,
				"params": {"status": "conductive", "dur": sc_s, "element": "electric"}, "slots": {}}, c)
			cb.apply_status(e, {"family": "ApplyStatus", "uid": "v3.storm_cloud.wet", "rune": "wind", "grade": 1, "depth": 0,
				"params": {"status": "wet", "dur": sc_s, "element": "water"}, "slots": {}}, c)
			cb.count("v3.storm_cloud")
		var post: Array = subs.filter(func(o): return str(o.params.get("event_phase", "")) not in ["before_force_move", "pre_damage", "pre_tick_damage"])
		if not post.is_empty() and e.alive:
			c.carried = []
			cb.run_event(post, e, e.tile_pos(), c)
		cb.membership._flush(c.budget)


static func stream(cb, op: Dictionary, carry: Array, _target, _pos: Vector2, ctx: Dictionary, scale: float) -> void:
	if not has_route(ctx):
		cb.count("prop.PathStream.no_route")
		return
	cb._route_seq += 1
	var c: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * float(op.params.get("frac", 1.0)) * scale)
	var visited := {}
	if int(ctx.get("route_seed_eid", -1)) >= 0: visited[int(ctx.route_seed_eid)] = true
	cb.route_streams.append({"sid": cb._route_seq, "tower": int(ctx.tower), "epoch": cb._epoch(int(ctx.tower)),
		"anchor_s": float(ctx.path_s), "route_id": str(ctx.route_id), "route_curve": ctx.get("route_curve"), "front": 0.0,
		"length": maxf(0.0, float(op.params.get("length", 0.0))), "speed": maxf(EPS, float(op.params.get("speed", 1.0))),
		"direction": -1.0 if float(op.params.get("direction", -1.0)) < 0.0 else 1.0,
		"width": maxf(0.0, float(op.params.get("front_width", 0.15))), "visited": visited,
		"carry_base_power": float(ctx.power) * float(op.params.get("frac", 1.0)), "op": op, "carry": filter_carry(carry) if bool(op.params.get("carry_host", true)) else [], "ctx": c})
	cb.count("prop.PathStream.start")


## Explicit split keeps enablers before actual motion; carry and slot share one contact UID.
static func deliver(cb, op: Dictionary, carry: Array, subs: Array, e, ctx: Dictionary, requested := 0.0, moving := false) -> void:
	var pre: Array = subs.filter(func(o): return str(o.params.get("event_phase", "")) in ["pre_damage", "pre_tick_damage", "before_force_move"])
	var post: Array = subs.filter(func(o): return str(o.params.get("event_phase", "")) not in ["pre_damage", "pre_tick_damage", "before_force_move"])
	if not pre.is_empty(): cb.run_event(pre, e, e.tile_pos(), ctx)
	if moving and e.alive: move_route(cb, e, requested, ctx)
	if e.alive and not carry.is_empty():
		var cc := ctx.duplicate(false)
		if ctx.has("route_carry_base_power"):
			cc.power = float(ctx.route_carry_base_power)
			cc["route_carry_scale"] = float(op.params.get("scale", 1.0))
			cc["route_carry_node"] = str(op.params.get("pressure", {}).get("node", ""))
		cb.apply_payload(carry, e, cc, e.tile_pos())
	if not post.is_empty():
		ctx.carried = carry
		ctx.replay_delivery = carry
		cb.run_event(post, e, e.tile_pos(), ctx)


static func step_streams(cb, dt: float) -> void:
	if cb.route_streams.is_empty():
		return
	for s in cb.route_streams.duplicate():
		if cb._epoch(int(s.tower)) != int(s.epoch):
			cb.route_streams.erase(s)
			continue
		var prev := float(s.front)
		var cur := minf(float(s.length), prev + float(s.speed) * maxf(0.0, dt))
		s.front = cur
		var matches: Array = []
		for e in cb.game.enemies:
			if not eligible(cb, e, str(s.route_id), s.route_curve) or s.visited.has(e.eid): continue
			var d: float = (projected_s(e, str(s.route_id), s.route_curve) - float(s.anchor_s)) * float(s.direction)
			if d >= maxf(0.0, prev - float(s.width) * 0.5) - EPS and d <= cur + float(s.width) * 0.5 + EPS:
				matches.append([d, e.eid, e])
		if matches.size() > 1:
			matches.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
		for row in matches:
			if cb._epoch(int(s.tower)) != int(s.epoch): break
			var e = row[2]
			if not eligible(cb, e, str(s.route_id), s.route_curve): continue
			s.visited[e.eid] = true
			cb.count("prop.PathStream.hit")
			cb.game.vfx.event("route_stream", e.world_pos(), str(s.op.params.get("element", "wind")))
			var c := contact(cb, s.ctx, s.op, int(s.sid), 0, e)
			# Count route contact once; copied host payload has its own existing pressure contract.
			var pm: float = cb.pressure_hit(s.op, c)
			c.power = float(c.power) * pm
			c["route_carry_base_power"] = float(s.carry_base_power) * pm
			mark_pressure(c, s.op)
			deliver(cb, s.op, s.carry, cb.CombatPropagators.with_support(cb, s.op, s.op.slots.get("pass", []), c, e), e, c)
		if cur >= float(s.length) - EPS: cb.route_streams.erase(s)


static func make_field(cb, pos: Vector2, op: Dictionary, ctx: Dictionary) -> void:
	cb.make_field(pos, op, ctx)


static func make_route_field(cb, pos: Vector2, op: Dictionary, p: Dictionary, ctx: Dictionary, base_r: float, factors: Vector2) -> void:
	if cb.lineage_blocked(op, ctx): return
	if not has_route(ctx):
		cb.count("field.no_route")
		return
	var interval := maxf(EPS, float(p.get("tick_interval", 1.0)))
	var radius := float(p.get("route_radius", p.get("r", 1.0))) * factors.x
	# Supporter patches scale r, while route delivery uses the authored route radius.
	if p.has("r") and op.params.has("r") and float(op.params.r) > 0.0 and p.has("route_radius"):
		radius *= float(p.r) / float(op.params.r)
	var duration := float(p.dur) * factors.y
	var field := {"pos": pos, "r": radius, "route_radius": radius, "vis_base_r": base_r,
		"element": str(p.get("element", "wind")), "shape": "route_band", "anchor_s": float(ctx.path_s), "route_id": str(ctx.route_id), "route_curve": ctx.get("route_curve"), "route_flow": p.route_flow.duplicate(),
		"left": duration, "dur": duration, "native": [], "subs": op.slots.get(str(p.get("tick_slot", "field")), []),
		"gen": int(ctx.gen), "kind": str(p.kind), "tower": int(ctx.tower), "epoch": cb._epoch(int(ctx.tower)),
		"next_tick": cb.game.now + interval, "tick_interval": interval, "tick_index": 0,
		"source": str(op.uid), "picked": true, "power": float(ctx.power), "expand": 0.0, "op": op,
		"ctx": ctx.duplicate(false), "carry": filter_carry(ctx.get("route_payload", ctx.get("carried", []))) if bool(p.get("carry_host", false)) else [],
		"artifact_child": ctx.get("artifact_child", false), "artifact_status_mult": ctx.get("artifact_status_mult", 1.0)}
	field.merge(cb.field_event_data(op))
	cb.add_field(field, ctx.budget)


static func expire(cb, f: Dictionary, reason := "field_expired") -> void:
	if not cb.fields.has(f): return
	cb.fields.erase(f)
	cb.membership.remove(f, reason)
	cb.game.vfx.field_end(f)
	if reason == "field_expired": cb.effects.field_expired(f)


static func step_field(cb, f: Dictionary, _dt: float) -> void:
	if cb._epoch(int(f.tower)) != int(f.epoch):
		expire(cb, f, "field_replaced")
		return
	# Absolute deadlines do not age a field by time preceding its creation.
	var expires_at: float = f.expires_at
	f.left = maxf(0.0, expires_at - cb.game.now)
	while float(f.next_tick) <= minf(cb.game.now, expires_at) + EPS:
		f.tick_index = int(f.tick_index) + 1
		f.next_tick = float(f.next_tick) + float(f.tick_interval)
		var rows := snapshot(cb, float(f.anchor_s), float(f.route_radius), str(f.route_id), -1, f.get("route_curve"))
		for row in rows:
			if not cb.fields.has(f) or cb._epoch(int(f.tower)) != int(f.epoch): break
			var e = row[2]
			if not eligible(cb, e, str(f.route_id), f.get("route_curve")): continue
			cb.count("field.hit")
			cb.count("field.picked_tick." + str(f.kind))
			var c := contact(cb, f.ctx, f.op, int(f.fid), int(f.tick_index), e, true)
			c.route_payload = f.carry
			var pm: float = cb.pressure_hit(f.op, c)
			var anchor_delta := float(f.anchor_s) - float(row[3])
			var requested := -float(f.route_flow.dist) if str(f.route_flow.mode) == "rewind" else signf(anchor_delta) * minf(absf(anchor_delta), float(f.route_flow.dist))
			var mc := c.duplicate(false)
			mc["route_defer_membership"] = true
			mc.power = float(mc.power) * minf(1.0, pm)
			# Carry fraction is applied once, independently from the control power.
			var carry: Array = f.carry
			var pre: Array = f.subs.filter(func(o): return str(o.params.get("event_phase", "")) in ["pre_damage", "pre_tick_damage", "before_force_move"])
			var post: Array = f.subs.filter(func(o): return str(o.params.get("event_phase", "")) not in ["pre_damage", "pre_tick_damage", "before_force_move"])
			if not pre.is_empty(): cb.run_event(pre, e, e.tile_pos(), c)
			if e.alive: move_route(cb, e, requested, mc)
			var cc := c.duplicate(false)
			cc.power = float(c.power) * float(f.op.params.get("frac", 1.0)) * pm
			cc["route_carry_scale"] = float(f.op.params.get("scale", 1.0))
			cc["route_carry_node"] = str(f.op.params.get("pressure", {}).get("node", ""))
			mark_pressure(cc, f.op)
			if e.alive and not carry.is_empty(): cb.apply_payload(carry, e, cc, e.tile_pos())
			if not post.is_empty():
				c.carried = carry
				c.replay_delivery = carry
				cb.run_event(post, e, e.tile_pos(), c)
			cb.membership._flush(c.budget)
	if float(f.left) <= EPS: expire(cb, f)
