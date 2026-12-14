extends RefCounted
## V4 geometry handlers. The combat runtime owns wave state, owner epochs and scheduling.

const SpecCombat := preload("res://scripts/meta/spec_combat.gd")


static func focus_prioritize(candidates: Array, pos: Vector2, prefer: Array = ["focus"]) -> Array:
	var ranked: Array = []
	for e in candidates:
		ranked.append([_status_rank(e, prefer), (e.tile_pos() - pos).length(), e.eid, e])
	ranked.sort_custom(_rank_less)
	return ranked.map(func(row): return row[3])


static func make_hit_uid(cb, tag: String, op_uid: String, eid: int) -> String:
	if cb.has_method("next_hit_uid"):
		return cb.next_hit_uid(tag, eid)
	var seq := int(cb.get_meta("geometry_hit_seq", 0)) + 1
	cb.set_meta("geometry_hit_seq", seq)
	return "%s|%s|%d|%d" % [tag, op_uid, eid, seq]


static func expanding_ring(cb, p: Dictionary, P: Dictionary, carry: Array, _target, pos: Vector2,
		ctx: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var max_r := float(P.get("r", 1.0))
	var center_exclude := float(P.get("center_exclude", 0.0))
	var rc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * float(P.get("frac", 0.5)) * scale)
	var delay := float(P.get("delay", 0.0))
	if delay > 0.0:
		delay += SpecCombat.late_graft(cb, p, rc)
	var tw := int(ctx.tower)
	var epoch: int = cb._epoch(tw)
	var wave := {"kind": "ring", "pos": pos, "max_r": max_r, "cur_r": 0.0,
		"speed": maxf(0.25, float(P.get("speed", 3.0))), "front_width": maxf(0.15, float(P.get("front_width", 0.35))),
		"center_exclude": center_exclude, "hit_eids": {}, "op": p, "carry": carry.duplicate(),
		"natives": natives, "subs": subs, "ctx": rc, "el": el, "tower": tw, "epoch": epoch}
	var combat_ref: WeakRef = weakref(cb)
	var start := func():
		var combat = combat_ref.get_ref()
		if combat == null or combat._epoch(tw) != epoch:
			return
		combat.count("prop.ExpandingRing.start")
		# Presentation observes active_waves; a ring must never emit an instantaneous disk.
		combat.active_waves.append(wave)
	if delay > 0.0:
		cb.count("ring.scheduled")
		cb.schedule(delay, start)
	else:
		start.call()


static func traveling_wave(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2,
		ctx: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var origin: Vector2 = target.tile_pos() if target != null else pos
	var dir := _event_dir(cb, ctx, target, pos)
	var length := float(P.get("length", P.get("r", 1.8)))
	var rc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * float(P.get("frac", 0.55)) * scale)
	rc["dir"] = dir
	var hit_eids := {}
	if target != null and bool(P.get("exclude_origin_target", true)):
		hit_eids[target.eid] = true
	var tw := int(ctx.tower)
	cb.count("prop.TravelingWave.start")
	cb.game.vfx.link(_world_pos(origin, 0.15), _world_pos(origin + dir * length, 0.15), el, "dalga")
	cb.active_waves.append({"kind": "wave", "shape": str(P.get("shape", "fan")), "pos": origin, "dir": dir,
		"max_d": length, "cur_d": 0.0, "speed": maxf(0.25, float(P.get("speed", 3.0))),
		"front_width": maxf(0.15, float(P.get("front_width", 0.35))),
		"fan_cos": cos(deg_to_rad(float(P.get("fan_deg", 75.0)) * 0.5)), "width": float(P.get("width", 0.45)),
		"hit_eids": hit_eids, "op": p, "carry": carry.duplicate(), "natives": natives, "subs": subs,
		"ctx": rc, "el": el, "tower": tw, "epoch": cb._epoch(tw)})


static func step_waves(cb, dt: float) -> void:
	if cb.active_waves.is_empty():
		return
	var deferred: Array = []
	for w in cb.active_waves.duplicate():
		if cb._epoch(int(w.tower)) != int(w.epoch):
			cb.active_waves.erase(w)
			continue
		var ring: bool = w.kind == "ring"
		var front: String = "cur_r" if ring else "cur_d"
		var limit: float = float(w.max_r) if ring else float(w.max_d)
		var prev := float(w[front])
		var cur := minf(limit, prev + float(w.speed) * dt)
		w[front] = cur
		var half_width := 0.5 * float(w.front_width)
		var lower := maxf(float(w.center_exclude) if ring else 0.0, prev - half_width)
		var upper := cur + half_width
		var matches: Array = []
		for e in cb.game.enemies:
			if not _is_alive(e) or w.hit_eids.has(e.eid):
				continue
			var d := _wave_distance(w, e.tile_pos() - w.pos)
			if d >= lower and d <= upper:
				matches.append([d, e.eid, e])
		if matches.size() > 1:
			matches.sort_custom(_distance_less)
		for row in matches:
			if cb._epoch(int(w.tower)) != int(w.epoch):
				break
			var e = row[2]
			if not _is_alive(e):
				continue
			w.hit_eids[e.eid] = true
			cb.count("prop.ExpandingRing.hit" if ring else "prop.TravelingWave.hit")
			_deliver_hit(cb, deferred, w.op, "ring" if ring else "wave", w.carry, w.subs, w.natives, e, w.ctx, w.ctx)
		if cur >= limit - 1e-6 or cb._epoch(int(w.tower)) != int(w.epoch):
			cb.active_waves.erase(w)
	_run_deferred(cb, deferred)


static func scattered_impacts(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2,
		ctx: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var n := maxi(1, int(P.get("n", 3)))
	var spread := float(P.get("spread", 0.75))
	var r := float(P.get("r", 0.45))
	var delay := float(P.get("delay", 0.25))
	var stagger_s := float(P.get("stagger_s", 0.15))
	var power := float(ctx.power) * float(P.get("frac", 0.55)) * scale
	var tw := int(ctx.tower)
	var epoch: int = cb._epoch(tw)
	var base: Vector2 = target.tile_pos() if _is_alive(target) else pos
	var scat_carry := carry.duplicate()
	var seam: Color = cb.game.vfx.carrier_hue(el)
	var combat_ref: WeakRef = weakref(cb)
	for i in n:
		var ang := TAU * float(i) / float(n) + float(tw % 7) * 0.37
		var dist := spread * (0.45 + 0.55 * float(i % 2))
		var at := base + Vector2(cos(ang), sin(ang)) * dist
		# late_graft adjusts power in-place. Each impact starts at the same base power.
		var sc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, power)
		var fire_delay := delay + float(i) * stagger_s + SpecCombat.late_graft(cb, p, sc)
		cb.count("prop.ScatteredImpacts.scheduled")
		cb.schedule(fire_delay, func():
			var combat = combat_ref.get_ref()
			if combat == null or combat._epoch(tw) != epoch:
				return
			combat.game.vfx.area(_world_pos(at, 0.05), r, el, int(p.get("grade", 1)), "", seam)
			combat.count("prop.ScatteredImpacts.impact")
			var candidates: Array = combat.alive().filter(func(e): return (e.tile_pos() - at).length() <= r)
			var deferred: Array = []
			for e in focus_prioritize(candidates, at):
				if combat._epoch(tw) != epoch:
					break
				if not _is_alive(e):
					continue
				combat.count("prop.ScatteredImpacts.hit")
				_deliver_hit(combat, deferred, p, "scatter", scat_carry, subs, natives, e, sc, sc)
			_run_deferred(combat, deferred)
		)


static func area_impact_v4(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2,
		ctx: Dictionary, deferred: Array, visited: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var shape := str(P.get("shape", "disc"))
	var grounded_only := bool(P.get("grounded_only", false))
	var stagger_dur := float(P.get("stagger_dur", 0.0))
	var max_targets := int(P.get("max_targets", 0))
	var r := float(P.r)
	var c: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * float(P.get("frac", 0.6)) * scale)
	var area_carry: Array = carry if float(P.get("frac", 0.0)) > 0.0 or P.get("carry_status", false) else []
	cb.game.vfx.area(_world_pos(pos, 0.05), r, el, int(p.get("grade", 1)))
	var candidates: Array = []
	for e in cb.alive():
		if grounded_only and e.get("airborne") == true:
			continue
		if (e.tile_pos() - pos).length() <= r:
			candidates.append(e)
	if shape == "splash" and max_targets > 0:
		candidates = candidates.filter(func(e): return e != target and not visited.has(e.eid))
		candidates = focus_prioritize(candidates, pos).slice(0, max_targets)
		cb.count("prop.AreaImpact.splash")
	if shape == "ground_slam":
		cb.count("prop.AreaImpact.ground_slam")
	for e in candidates:
		if not _is_alive(e):
			continue
		if visited.has(e.eid):
			# The initiating delivery already applied its carried payload.
			var local_natives: Array = natives if e == target else []
			_deliver_hit(cb, deferred, p, "area", area_carry, subs, local_natives, e, c, ctx, false)
		else:
			cb.count("prop.AreaImpact.hit")
			_deliver_hit(cb, deferred, p, "area", area_carry, subs, natives, e, c, ctx)
		if stagger_dur > 0.0 and _is_alive(e):
			var sd: float = cb.stun_dur(e, stagger_dur, p, ctx)
			e.stun_until = maxf(e.stun_until, cb.game.now + sd)
			cb.count("stun.ground_slam")
			if sd > 0.0:
				cb.ledger.cc(int(ctx.tower), "stun", sd, str(p.get("uid", "")))


static func pierce_v4(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2,
		ctx: Dictionary, deferred: Array, visited: Dictionary, natives: Array, scale: float, el: String) -> void:
	var origin: Vector2 = target.tile_pos() if target != null else pos
	var dir := _event_dir(cb, ctx, target, pos)
	var rng := float(P.get("range", 2.5))
	var width := float(P.get("width", 0.35))
	var directional := bool(P.get("directional", true))
	var matches: Array = []
	if directional:
		for e in cb.alive():
			if visited.has(e.eid):
				continue
			var rel: Vector2 = e.tile_pos() - origin
			var proj := rel.dot(dir)
			if proj > 1e-4 and proj <= rng and absf(dir.cross(rel)) <= width:
				matches.append([proj, e.eid, e])
		matches.sort_custom(_distance_less)
	elif target != null:
		visited[target.eid] = true
	var prev_pos: Vector3 = target.global_position if target != null else _world_pos(origin, 0.6)
	var subs: Array = p.get("slots", {}).get("pierce", [])
	var next := 0
	var bm = cb.game.get("mods") if cb.game != null else null
	var fctx := {"rune": str(p.get("rune", "")), "element": el, "mechanic": "pierce"}
	var max_n := int(P.get("n", 1))
	if bm != null:
		max_n += int(bm.flat("body_targets", fctx) + bm.flat("v3_rune_pierce_targets", fctx))
	if bm != null and bm.has_entry("v3_light_infinite_pierce", fctx):
		max_n = 999
		cb.count("v3.light_infinite_pierce")
	var cp_mult: float = float(bm.value("v3_chain_pierce_power", 1.0, fctx)) if bm != null and bm.any("v3_chain_pierce_power") else 1.0
	for k in range(1, max_n + 1):
		var e = null
		if directional:
			while next < matches.size():
				var candidate = matches[next][2]
				next += 1
				if _is_alive(candidate) and not visited.has(candidate.eid):
					e = candidate
					break
		else:
			e = cb.nearest(origin, visited, 0.9)
		if e == null:
			cb.count("prop.Pierce.no_target")
			break
		visited[e.eid] = true
		cb.count("prop.Pierce.hit")
		var c: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * scale * pow(float(P.get("power", 1.0)), k) * cp_mult)
		c["dir"] = dir
		var hit_pos: Vector3 = e.global_position
		cb.game.vfx.link(prev_pos, hit_pos, el, "ışın deler")
		_deliver_hit(cb, deferred, p, "pierce", carry, cb.CombatPropagators.with_support(cb, p, subs, c, e), natives, e, c, ctx)
		prev_pos = hit_pos


static func angle_split_fork(cb, p: Dictionary, P: Dictionary, carry: Array, target, pos: Vector2,
		ctx: Dictionary, deferred: Array, visited: Dictionary, natives: Array, subs: Array, el: String, scale: float) -> void:
	var origin: Vector2 = target.tile_pos() if target != null else pos
	var origin_world: Vector3 = target.global_position if target != null else _world_pos(origin, 0.6)
	var base_dir := _event_dir(cb, ctx, target, pos)
	var k := maxi(1, int(P.get("k", 2)))
	var spread := deg_to_rad(float(P.get("spread_deg", 35.0)))
	var rng := float(P.get("range", 1.8))
	var max_angle := maxf(spread * 0.75, deg_to_rad(30.0))
	var frac := float(P.get("frac", 1.0))
	if target != null:
		visited[target.eid] = true
	for i in k:
		var da := 0.0 if k == 1 else lerpf(-spread, spread, float(i) / float(k - 1))
		var sdir := base_dir.rotated(da)
		var matches: Array = []
		for e in cb.alive():
			if visited.has(e.eid):
				continue
			var rel: Vector2 = e.tile_pos() - origin
			var d := rel.length()
			if d <= 1e-4 or d > rng:
				continue
			var angle := absf(sdir.angle_to(rel))
			if angle <= max_angle:
				matches.append([_status_rank(e, ["focus", "conductive"]), angle, d, e.eid, e])
		cb.count("fork.branch")
		if matches.is_empty():
			cb.count("prop.Fork.miss")
			continue
		matches.sort_custom(_sector_less)
		var e = matches[0][4]
		visited[e.eid] = true
		var c: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, float(ctx.power) * frac * scale)
		c["dir"] = sdir
		cb.count("prop.Fork.hit")
		cb.count("prop.Prism.hit")
		cb.game.vfx.link(origin_world, e.global_position, el, "çatal")
		_deliver_hit(cb, deferred, p, "prism", carry, subs, natives, e, c, ctx)


static func _world_pos(pos: Vector2, height: float) -> Vector3:
	return Vector3(pos.x * 2.0, height, pos.y * 2.0)


static func _is_alive(e) -> bool:
	return is_instance_valid(e) and e.alive and not e.leaked


static func _event_dir(cb, ctx: Dictionary, target, pos: Vector2) -> Vector2:
	var dir: Vector2 = ctx.get("dir", Vector2.ZERO)
	if dir.length() > 0.01:
		return dir.normalized()
	var owner = cb.tower_owner(int(ctx.tower))
	if owner != null:
		var at: Vector2 = target.tile_pos() if target != null else pos
		dir = at - Vector2(owner.cell.x, -owner.cell.y)
		if dir.length() > 0.01:
			return dir.normalized()
	return Vector2.RIGHT


static func _wave_distance(w: Dictionary, rel: Vector2) -> float:
	if w.kind == "ring":
		return rel.length()
	var dir: Vector2 = w.dir
	if w.shape == "fan":
		var dist := rel.length()
		return dist if dist > 1e-4 and rel.dot(dir) / dist >= float(w.fan_cos) else -INF
	return rel.dot(dir) if absf(dir.cross(rel)) <= float(w.width) else -INF


static func _status_rank(e, prefer: Array) -> int:
	for i in prefer.size():
		if e.has(str(prefer[i])):
			return i
	return prefer.size()


static func _distance_less(a: Array, b: Array) -> bool:
	return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1])


static func _rank_less(a: Array, b: Array) -> bool:
	if a[0] != b[0]:
		return a[0] < b[0]
	if a[1] != b[1]:
		return a[1] < b[1]
	return a[2] < b[2]


static func _sector_less(a: Array, b: Array) -> bool:
	if a[0] != b[0]:
		return a[0] < b[0]
	if a[1] != b[1]:
		return a[1] < b[1]
	if a[2] != b[2]:
		return a[2] < b[2]
	return a[3] < b[3]


static func _deliver_hit(cb, deferred: Array, p: Dictionary, tag: String, carry: Array, subs: Array,
		natives: Array, n, ctx: Dictionary, native_parent: Dictionary, apply_carry := true) -> void:
	var c := ctx.duplicate(false)
	if not cb.admit_impact_contact(c, n):
		return
	var uid := make_hit_uid(cb, tag, str(p.get("uid", "")), int(n.eid))
	c["hit_uid"] = uid
	c["valid_hit_uid"] = uid
	var was_alive: bool = n.alive
	var at: Vector2 = n.tile_pos()
	var real0: float = cb.damage_real
	var replay_delivery: Array = []
	var post: Array = subs
	if apply_carry:
		# Merge the compiler-ordered pre-phase with the carried payload as one delivery.
		var pre: Array = cb.minis.gate(cb.phase_ops(subs, "pre_damage", true), c)
		post = cb.phase_ops(subs, "pre_damage", false)
		var merged: Array = []
		var i := 0
		var j := 0
		while i < carry.size() or j < pre.size():
			if j >= pre.size() or (i < carry.size() and int(carry[i].params.get("event_order", 1050)) <= int(pre[j].params.get("event_order", 1050))):
				merged.append(carry[i])
				i += 1
			else:
				merged.append(pre[j])
				j += 1
		if not merged.is_empty():
			cb.apply_payload(merged, n, c, at)
			replay_delivery.append_array(merged)
	if not natives.is_empty() and _is_alive(n):
		var nc: Dictionary = cb.child_ctx(native_parent, int(native_parent.gen) + 1, float(native_parent.power))
		nc["impact_group_uid"] = ""
		nc["impact_group_seen"] = {}
		nc["dir"] = c.get("dir", Vector2.ZERO)
		nc["hit_uid"] = uid
		nc["valid_hit_uid"] = uid
		cb.apply_payload(natives, n, nc, at)
		replay_delivery.append_array(natives)
	if not post.is_empty():
		c["carried"] = carry if apply_carry else []
		c["replay_delivery"] = replay_delivery
		var dealt_here: float = cb.damage_real - real0
		if dealt_here > 0.0:
			c["link_damage"] = dealt_here
		c["intent_via"] = ""
		if was_alive and not n.alive:
			c["killed_target"] = int(n.eid)
		deferred.append([post, n, c, at])


static func _run_deferred(cb, deferred: Array) -> void:
	for d in deferred:
		if is_instance_valid(d[1]):
			cb.run_event(d[0], d[1], d[3], d[2])
