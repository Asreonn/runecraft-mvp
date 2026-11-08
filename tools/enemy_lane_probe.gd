extends RefCounted
## Reproducible no-kill AoE probe. Same authored waves, real map and runtime distance checks.
## Legacy baseline is isolated here; it is never a gameplay option.
const Enemy := preload("res://scripts/enemy.gd")
const RADII := [0.3, 0.4, 0.45, 0.55, 0.6, 0.65, 0.7, 0.75, 1.0, 1.2, 1.4]

static func legacy_schedule(game, n: int) -> Array:
	var kinds: Array = game.wave_plan(n)
	# Frozen AN9 input retains W01's alternating kind blocks after AO4 groups kinds.
	var historical: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/army_balance_before.json"))
	if historical.schedules.has(str(n)): kinds = historical.schedules[str(n)][0].duplicate()
	var rule: Array = game.spec.waves.packs[0]
	for r in game.spec.waves.packs:
		if n >= int(r[0]): rule = r
	var gaps := []
	var index := 0
	while index < kinds.size():
		var size := 1
		while index + size < kinds.size() and kinds[index + size] == kinds[index] and size < int(rule[1]):
			size += 1
		for j in size:
			gaps.append(float(rule[2]) if j < size - 1 else maxf(float(rule[2]), float(rule[3]) - float(rule[2]) * (size - 1)))
		index += size
	if kinds.back() == "boss": gaps[-1] = 0.85
	return [kinds, gaps]

static func measure(game, n: int, legacy: bool, merged_baseline := false) -> Dictionary:
	clear(game)
	game.lanes.serial = 0
	var schedule: Array = legacy_schedule(game, n) if legacy or merged_baseline else game.wave_schedule(n)
	var kinds: Array = schedule[0].duplicate()
	var gaps: Array = schedule[1].duplicate()
	game.camps.prepare(n, kinds, true)
	var timer := 0.0
	var hits: Array = []
	hits.resize(RADII.size()); hits.fill(0)
	var attacks := 0
	var min_gap := INF
	var violations := 0
	var max_offset := 0.0
	var spawned := 0
	var frames := 0
	var original_total := kinds.size()
	var old_camps: Array = game.camps.camps.filter(func(c): return n >= int(c.unlock))
	var min_screen := INF
	var length: float = game.wb.curve.get_baked_length() * 0.5
	if not legacy and not merged_baseline:
		game.wave = n
		game.to_spawn = kinds
		game.spawn_gaps = gaps
		game.spawn_timer = 0.0
		game.wave_state = "spawning"
	while frames < 6000:
		frames += 1
		timer -= 0.05
		if not legacy and not merged_baseline:
			var old_id: int = game.next_eid
			game._waves(0.05)
			spawned += game.next_eid - old_id
		elif not kinds.is_empty() and timer <= 0.000001:
			var s: float = game.world_rt.entry_s(n) if legacy and game.world_rt != null else (0.0 if legacy else game.camps.spawn_s())
			if merged_baseline:
				# AM10's exact contiguous per-wave partition. Isolated measurement baseline only.
				var bucket: int = mini(old_camps.size() - 1, spawned * old_camps.size() / maxi(1, original_total))
				s = float(old_camps[bucket].s)
			var lane: int = 0 if legacy else game.lanes.admission(str(kinds[0]), s)
			if lane != 99:
				var e := Enemy.new()
				e.kind = str(kinds.pop_front())
				e.eid = spawned
				e.path = game.wb.curve
				e.s = s
				e.base_speed = float(Enemy.TYPES[e.kind].speed)
				if not legacy:
					e.navigation = game.lanes
					e.lane = lane
					e.lateral_offset = lane * game.lanes.OFFSET
				game.add_child(e)
				game.enemies.append(e)
				e.sync_position()
				spawned += 1
				timer = maxf(0.0, timer) + float(gaps.pop_front())
				if not legacy and not merged_baseline: game.camps.sent()
			else:
				timer = 0.0
		game.enemies.sort_custom(func(a, b): return a.s > b.s)
		game.lanes.begin_step()
		for e in game.enemies:
			if legacy:
				e.s += e.base_speed * 0.05
			else:
				game.combat.move(e, e.base_speed * 0.05, false)
			e.sync_position()
		game.lanes.end_step()
		for e in game.enemies.duplicate():
			if e.s >= length - 0.2:
				game.enemies.erase(e)
				e.free()
		if frames % 5 == 0:
			var positions := {}
			for e in game.enemies: positions[e.eid] = Vector2(e.position.x, e.position.z) * 0.5
			for e in game.enemies:
				attacks += 1
				max_offset = maxf(max_offset, absf(e.lateral_offset))
				for other in game.enemies:
					var d: float = positions[e.eid].distance_to(positions[other.eid])
					if e != other:
						min_gap = minf(min_gap, d)
						# Exact orthographic ground projection at 45° pitch/yaw, 1080p, size 24.
						var dp: Vector3 = e.position - other.position
						var screen := Vector2((dp.x - dp.z) / sqrt(2.0), (dp.x + dp.z) * 0.5) * (1080.0 / 24.0)
						min_screen = minf(min_screen, screen.length())
						if not legacy and d < game.lanes.gap(e, other) - 0.0001: violations += 1
					for j in RADII.size():
						if d <= float(RADII[j]) + 0.000001: hits[j] += 1
		if kinds.is_empty() and game.enemies.is_empty(): break
	var means := []
	for h in hits: means.append(float(h) / maxi(1, attacks))
	clear(game)
	if not legacy and not merged_baseline:
		game.wave_state = "build"
	return {"wave": n, "legacy": legacy, "merged_baseline": merged_baseline, "spawned": spawned, "attacks": attacks, "targets_per_hit": means,
		"radii": RADII, "minimum_gap_tiles": min_gap, "gap_violations": violations,
		"maximum_offset_tiles": max_offset, "minimum_screen_distance_1080p_size24": min_screen,
		"seconds": frames * 0.05, "complete": kinds.is_empty() and frames < 6000}

static func clear(game) -> void:
	for e in game.enemies: e.free()
	game.enemies.clear()
