extends RefCounted
const Probe := preload("res://tools/enemy_lane_probe.gd")

static func measure(g, n: int, dt := 1.0 / 60.0) -> Dictionary:
	Probe.clear(g)
	g.wave = n - 1; g.wave_state = "build"; g.countdown = 0.0
	g.start_wave()
	var times := []
	var lanes := {}
	var rank_sizes := {}
	var changes := 0
	var spread := 0.0
	var violations := 0
	var minimum := INF
	var clock := 0.0
	var fast_ratio := 1.0
	var fast_actual := 0.0
	var fast_nominal := 0.0
	var sample_frame := 0
	var total: int = g.to_spawn.size()
	var old_eid: int = g.next_eid
	while clock < 300.0 and (not g.to_spawn.is_empty() or not g.enemies.is_empty()):
		sample_frame += 1
		g._waves(dt)
		for e in g.enemies:
			if e.eid >= old_eid:
				times.append(clock)
				lanes[e.eid] = e.lane
				var rank: int = e.get_meta("army_rank", -1)
				rank_sizes[rank] = int(rank_sizes.get(rank, 0)) + 1
		old_eid = g.next_eid
		g.enemies.sort_custom(func(a, b): return a.s > b.s)
		g.lanes.begin_step()
		for e in g.enemies:
			var before: float = e.s
			g.combat.move(e, e.base_speed * dt, false)
			if e.kind == "fast":
				fast_ratio = minf(fast_ratio, (e.s - before) / (e.base_speed * dt))
				fast_actual += e.s - before
				fast_nominal += e.base_speed * dt
			e.sync_position()
		g.lanes.end_step()
		var ranks := {}
		var positions := {}
		for e in g.enemies: positions[e.eid] = Vector2(e.position.x, e.position.z) * 0.5
		for e in g.enemies:
			if e.lane != lanes[e.eid]:
				changes += 1
				lanes[e.eid] = e.lane
			var rank: int = e.get_meta("army_rank", -1)
			if rank >= 0:
				if not ranks.has(rank): ranks[rank] = [e.s, e.s]
				ranks[rank][0] = minf(ranks[rank][0], e.s)
				ranks[rank][1] = maxf(ranks[rank][1], e.s)
			# Gap/overlap is presentation telemetry, sampled at 10 Hz for the default 60 Hz step. The actual
			# contracts (every step's speed, rank cohesion, spawn totals) stay 60 Hz.
			if sample_frame % 6 == 0:
				for other in g.enemies:
					if e.eid >= other.eid: continue
					var d: float = positions[e.eid].distance_to(positions[other.eid])
					minimum = minf(minimum, d)
					if d < g.lanes.gap(e, other) - 0.0001: violations += 1
		for rank in ranks: spread = maxf(spread, ranks[rank][1] - ranks[rank][0])
		for e in g.enemies.duplicate():
			if e.s >= g.wb.curve.get_baked_length() * 0.5 - 0.2:
				g.enemies.erase(e); e.free()
		clock += dt
	var max_gap := 0.0
	var groups := 1
	for i in range(1, times.size()):
		var gap: float = times[i] - times[i - 1]
		max_gap = maxf(max_gap, gap)
		if gap > 0.6 + 0.00001: groups += 1
	var row := {"wave": n, "dt_s": dt, "total": total, "spawned": times.size(), "complete": clock < 300.0,
		"lane_changes": changes, "minimum_fast_speed_ratio": fast_ratio, "mean_fast_speed_ratio": fast_actual/maxf(fast_nominal,0.0001) if fast_nominal > 0.0 else 1.0, "gap_sample_every_steps": 6, "maximum_rank_spread_tiles": spread, "minimum_gap_tiles": minimum,
		"gap_violations": violations, "maximum_spawn_gap_s": max_gap, "groups": groups,
		"spawn_seconds": times.back() if not times.is_empty() else -1.0, "rank_sizes": rank_sizes}
	Probe.clear(g)
	g.to_spawn.clear(); g.spawn_gaps.clear(); g.wave_state = "build"
	return row
