extends RefCounted
const PreBA18 := preload("res://tests/fixtures/pre_ba18.gd")
const Probe := preload("res://tools/army_formation_probe.gd")
const LaneProbe := preload("res://tools/enemy_lane_probe.gd")

## Base-wave contract: run with the campaign ramp neutral (as test_army_waves.gd); the ramp has its own test_campaign.gd.
func run(g, t) -> void:
	var legacy: Dictionary = PreBA18.use(g) # historical-army regression (BA18 locked data has its own contracts)
	var ramp: Dictionary = g.campaign.cfg.ramp.duplicate(true)
	for section in ["per_wave", "per_camp", "per_map"]:
		for axis in g.campaign.cfg.ramp[section]: g.campaign.cfg.ramp[section][axis] = 1.0
	g.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}
	_run_base(g, t)
	g.campaign.cfg.ramp = ramp
	PreBA18.restore(g, legacy)


func _run_base(g, t) -> void:
	t.context = "army_ranks"
	for kind in ["normal", "fast", "brute"]:
		var bounded := true; var smooth := true
		for offset in [-g.lanes.rank_offset(kind), 0.0, g.lanes.rank_offset(kind)]:
			for c in g.lanes.corners:
				var last: Vector3 = g.lanes.position_at(float(c.s) - 0.4, offset)
				for j in 81:
					var p: Vector3 = g.lanes.position_at(float(c.s) - 0.4 + j * 0.01, offset)
					smooth = smooth and last.distance_to(p) < 0.04; last = p
					for a in 8:
						var q := p + Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0)) * float(g.lanes.radius(kind)) * 2.0
						bounded = bounded and g.wb.path_set.has(Vector2i(roundi(q.x * 0.5), roundi(-q.z * 0.5)))
		t.check(bounded and smooth, kind + " rank footprint stays on path through smooth corners")
	var frozen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/army_balance_before.json"))
	for n in range(1, 36):
		var now: Array = g.wave_plan(n)
		var old: Array = frozen.schedules[str(n)][0]
		var counts := {}; var old_counts := {}
		var last := ""; var seen := {}; var contiguous := true
		for kind in now:
			counts[kind] = int(counts.get(kind, 0)) + 1
			if last != kind:
				contiguous = contiguous and not seen.has(kind)
				seen[kind] = true; last = kind
		# AP changes troop count; preserve the W01 composition rule independently.
		var count := roundi(mini(6 + n * 2, 34) * g.pace("enemy_count"))
		for i in count:
			var kind := "brute" if n >= 3 and i % 5 == 4 else ("fast" if n >= 2 and i % 3 == 2 else "normal")
			old_counts[kind] = int(old_counts.get(kind, 0)) + 1
		if n % 5 == 0: old_counts["boss"] = 1
		t.check(counts == old_counts, "wave %d: scaled W01 kind composition conserved" % n)
		t.check(contiguous, "wave %d: each kind stays in one block" % n)
	for n in [1, 2, 5, 11, 20]:
		var row := Probe.measure(g, n)
		t.check(row.complete and row.spawned == row.total, "wave %d: all ranks reach castle" % n)
		t.check(row.mean_fast_speed_ratio >= 0.95, "wave %d: fast troops average >=95%% nominal speed while passing" % n, str(row.mean_fast_speed_ratio))
		# User 2026-11-26: ranks loosen naturally via +-4% per-enemy speed variance + small stagger (no rigid <=0.03 lockstep).
		t.check(row.maximum_rank_spread_tiles > 0.03 or row.total <= 2, "wave %d: natural walking loosens ranks instead of lockstep" % n, str(row.maximum_rank_spread_tiles))
		t.check(row.spawned == g.wave_plan_count(n), "wave %d: every troop survives soft body clearance" % n)
		t.check(row.maximum_spawn_gap_s <= 1.0 and row.groups <= 4, "wave %d: AP larger army: <=4 admission subgroups, no gap above 1s" % n)
		print("ARMY_RANK_TEST " + JSON.stringify(row))
	# A free healthy group advances at each member's own small speed variance (~ +-4%) without pinning or dissolving.
	LaneProbe.clear(g)
	for lane in [-1,0,1]:
		g._spawn("normal",8.0,lane)
		var e = g.enemies.back()
		e.lateral_offset = lane*g.lanes.rank_offset("normal"); e.sync_position()
		e.set_meta("army_rank",200000); e.set_meta("army_rank_size",3)
	for frame in 30:
		g.lanes.begin_step()
		for e in g.enemies: g.combat.move(e,e.base_speed/60.0,false)
		g.lanes.end_step()
	t.check(g.enemies.all(func(e): return e.get_meta("army_rank",-1)==200000 and is_equal_approx(e.s, 8.0 + 0.5 * e.base_speed)),"free healthy rank retains all members and advances at each enemy's own natural speed")
	# A free outer lane still lets fast troops pass; neither actor switches lane.
	LaneProbe.clear(g)
	g._spawn("normal", 10.0, 0); var slow = g.enemies.back()
	g._spawn("fast", 9.5, 1); var fast = g.enemies.back()
	for i in 120:
		g.combat.move(slow, slow.base_speed / 60.0, false)
		g.combat.move(fast, fast.base_speed / 60.0, false)
	t.check(fast.s > slow.s and slow.lane == 0 and fast.lane == 1, "fast passes in free lane without weaving")
	LaneProbe.clear(g)
	# Control stays individual: an untouched neighbour never inherits a rank-mate's slow/freeze.
	for effect in ["freeze", "slow", "push", "damage", "casualty"]:
		var row := []
		for lane in [-1, 0, 1]:
			g._spawn("normal", 10.0, lane)
			var e = g.enemies.back()
			e.lateral_offset = lane * g.lanes.rank_offset("normal")
			e.set_meta("army_rank", -1000); e.set_meta("army_rank_size", 3); e.sync_position(); row.append(e)
		if effect == "freeze": row[1].frozen_until = g.now + 5.0
		elif effect == "slow": row[1].st["slow|test"] = {"pct": 0.75}
		elif effect == "push": g.combat.move(row[1], 0.25, true)
		elif effect == "damage": row[1].hp -= 1.0
		else: row[1].alive = false
		var start: float = row[1].s
		for i in 30:
			for e in row:
				if not e.alive: continue
				var speed: float = e.speed_factor(g.now)
				if speed > 0.0: g.combat.move(e, speed / 60.0, false)
		var advanced: bool = row[0].s > 10.3 or row[2].s > 10.3
		t.check(advanced and (effect != "freeze" or is_equal_approx(row[1].s, start)), "rank neighbours keep individual movement under " + effect)
		if effect == "push": t.check(not row[1].has_meta("army_rank"), "forced move detaches only pushed soldier from rank")
		if effect in ["damage", "casualty"]: t.check(not row[0].has_meta("army_rank") and not row[2].has_meta("army_rank"), "combat losses dissolve rank without phantom barrier: " + effect)
		LaneProbe.clear(g)
	# Frozen camp: release every current-wave rank and keep future reserve intact.
	g.wave = 0; g.wave_state = "build"; g.start_wave()
	var total: int = g.to_spawn.size()
	var reserve: int = g.camps.inspect(0).total
	for i in 120: g._waves(0.05)
	t.check(g.enemies.size() == total and g.to_spawn.is_empty(), "frozen gate releases all ranks without losing troops")
	t.check(g.camps.inspect(0).total == reserve - total, "reserve decrements per admitted soldier")
	LaneProbe.clear(g); g.to_spawn.clear(); g.spawn_gaps.clear(); g.wave_state = "build"
	g.camps.preview(g.wave + 1)
	# Exact stalled classic seed-3 coordinates from real W10 combat, including a
	# noninteger corner caused by the classic apron. No targets may pin one another.
	var classic = load("res://scripts/game.gd").new()
	classic.world_kind = "classic"
	t.root.add_child(classic); classic.paused = true
	var continuous := true
	for c in classic.lanes.corners:
		for offset in [-0.206, 0.0, 0.206]:
			var last: Vector3 = classic.lanes.position_at(float(c.s) - 0.4, offset)
			for j in 81:
				var p: Vector3 = classic.lanes.position_at(float(c.s) - 0.4 + j * 0.01, offset)
				continuous = continuous and last.distance_to(p) < 0.04; last = p
	t.check(continuous, "classic fractional-distance corners remain smooth across bucket boundaries")
	for at in [33.5202564620975, 33.072790641785, 32.8812037277225]:
		classic._spawn("fast", at, 1)
		classic.enemies.back().lateral_offset = classic.lanes.rank_offset("fast")
		classic.enemies.back().sync_position()
	for i in 120:
		for e in classic.enemies: classic.combat.move(e, e.base_speed / 60.0, false)
	var advanced := true
	for e in classic.enemies: advanced = advanced and e.s > 34.0
	t.check(advanced, "real W10 fast-unit deadlock coordinates all advance through corrected corners")
	LaneProbe.clear(classic); t.root.remove_child(classic); classic.free()
	t.finish()
