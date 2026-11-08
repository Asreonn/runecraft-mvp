extends RefCounted
## Production wave admission, movement and troop values; no tower damage or kills.
const Enemy := preload("res://scripts/enemy.gd")
const LaneProbe := preload("res://tools/enemy_lane_probe.gd")

static func measure(g, n: int) -> Dictionary:
	LaneProbe.clear(g)
	g.lanes.serial = 0
	g.wave = n - 1
	g.wave_state = "build"
	g.countdown = 0.0
	g.start_wave()
	var schedule: Array = g.wave_schedule(n)
	var counts := {"normal": 0, "fast": 0, "brute": 0, "boss": 0}
	var hp := 0.0
	var stones := 0
	for kind in schedule[0]:
		counts[kind] += 1
		hp += g.wave_hp(n) * float(Enemy.TYPES[kind].hp) * g.campaign.multiplier(n, "hp", kind == "boss")
		stones += int(Enemy.TYPES[kind].stones)
	var times := []
	var origins := []
	var clock := 0.0
	var serial: int = g.next_eid
	while not g.to_spawn.is_empty() and clock < 300.0:
		g._waves(1.0 / 60.0)
		if g.next_eid != serial:
			for e in g.enemies:
				if e.eid < serial: continue
				times.append(snappedf(clock, 0.000001))
				origins.append(e.s)
			serial = g.next_eid
		g.enemies.sort_custom(func(a, b): return a.s > b.s)
		g.lanes.begin_step()
		for e in g.enemies:
			g.combat.move(e, e.base_speed / 60.0, false)
			e.sync_position()
		g.lanes.end_step()
		for e in g.enemies.duplicate():
			if e.s >= g.wb.curve.get_baked_length() * 0.5 - 0.2:
				g.enemies.erase(e)
				e.free()
		clock += 1.0 / 60.0
	var max_gap := 0.0
	var groups := 1
	for i in range(1, times.size()):
		var gap: float = float(times[i]) - float(times[i - 1])
		max_gap = maxf(max_gap, gap)
		if gap > 0.6 + 0.00001: groups += 1
	LaneProbe.clear(g)
	g.to_spawn.clear(); g.spawn_gaps.clear(); g.wave_state = "build"
	return {"wave": n, "counts": counts, "total": schedule[0].size(), "hp_total": hp, "stones": stones,
		"speed_by_kind": {"normal": 1.0, "fast": 1.65, "brute": 0.7, "boss": 0.55},
		"scheduled_gaps": schedule[1], "spawn_times": times, "origins": origins,
		"spawn_seconds": times.back() if not times.is_empty() else -1.0,
		"maximum_gap_seconds": max_gap, "groups_over_0_6s": groups, "complete": times.size() == schedule[0].size()}
