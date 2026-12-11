extends RefCounted
const Clear := preload("res://tools/enemy_lane_probe.gd")

func _step(g, dt: float, measure: bool = false) -> float:
	var minimum := [INF]
	if measure:
		g.lanes.motion_observer = func(e,before: Vector3,after: Vector3):
			var a := Vector2(before.x,before.z); var b := Vector2(after.x,after.z)
			for other in g.enemies:
				if other == e or not other.alive or other.leaked: continue
				var c := Vector2(other.position.x,other.position.z)
				var closest := Geometry2D.get_closest_point_to_segment(c,a,b)
				minimum[0] = minf(minimum[0],closest.distance_to(c)*0.5/(g.lanes.radius(e.kind)+g.lanes.radius(other.kind)))
	g.lanes.begin_step()
	var ordered: Array = g.enemies.duplicate()
	ordered.sort_custom(func(a, b): return a.s > b.s)
	for e in ordered:
		var speed: float = e.base_speed * e.speed_factor(g.now) * float(g.spec.reference.wave.speed_tiles_s)
		if speed > 0.0: g.combat.move(e,speed*dt,false)
	g.lanes.end_step()
	g.now += dt
	g.lanes.motion_observer = Callable()
	return float(minimum[0])

func run(g, t) -> void:
	t.context = "enemy_flow"
	for control in ["freeze", "stun", "slow"]:
		Clear.clear(g)
		for lane in [-1, 0, 1]:
			g._spawn("normal", 10.0, lane)
			var e = g.enemies.back()
			if control == "freeze": e.frozen_until = g.now + 100.0
			elif control == "stun": e.stun_until = g.now + 100.0
			else: e.st["slow|flow"] = {"pct": 0.99}
		var followers := []
		for lane in [-1, 0, 1]:
			g._spawn("fast", 9.5, lane)
			followers.append(g.enemies.back())
		var closest := INF
		for frame in 120: closest = minf(closest,_step(g, 1.0 / 60.0, true))
		t.check(closest >= g.lanes.CORE_RATIO - 0.0002, "three blocked lanes: swept centres keep the soft core under " + control, str(closest))
		print("SOFT_FLOW ", control, " minimum_radius_sum_ratio=",closest," progress=",followers.map(func(e): return e.s-9.5))
		t.check(followers.all(func(e): return e.s > 11.0), "three blocked lanes: every follower passes in 2s under " + control)
		if control != "slow": t.check(g.enemies.slice(0, 3).all(func(e): return e.s == 10.0), control + " remains individual and immobile")
	# World-space swept protection must hold at bends too, not just straight s/lateral coordinates.
	for corner in g.lanes.corners.slice(0,3):
		Clear.clear(g)
		var at := float(corner.s)
		for lane in [-1,0,1]:
			g._spawn("normal",at,lane); g.enemies.back().frozen_until = g.now+100.0
		var followers := []
		for lane in [-1,0,1]:
			g._spawn("fast",at-0.5,lane); followers.append(g.enemies.back())
		var closest := INF
		for frame in 180: closest = minf(closest,_step(g,1.0/60.0,true))
		t.check(followers.all(func(e): return e.s > at+1.0),"three frozen corner lanes pass within 3s at "+str(at))
		t.check(closest >= g.lanes.CORE_RATIO-0.0002,"corner sweep retains solid cores at "+str(at),str(closest))
	# Wide followers need edge squeezing as well as the narrow fast corridors.
	Clear.clear(g)
	for lane in [-1,0,1]:
		g._spawn("brute",10.0,lane)
		var e = g.enemies.back()
		e.lateral_offset = lane*g.lanes.rank_offset("brute"); e.sync_position()
		e.frozen_until = g.now+100.0
	g._spawn("brute",9.5,0); var wide = g.enemies.back()
	var wide_min := INF
	for frame in 240: wide_min = minf(wide_min,_step(g,1.0/60.0,true))
	t.check(wide.s > 11.0,"wide follower squeezes past three frozen brutes within 4s",str(wide.s))
	t.check(wide_min >= g.lanes.CORE_RATIO-0.0002,"wide squeeze preserves swept solid cores",str(wide_min))
	Clear.clear(g)
	g._spawn("normal",10.0,0)
	g._spawn("fast",9.0,0); var mover = g.enemies.back()
	g.lanes.begin_step()
	var center: Vector3 = g.enemies.front().position
	t.check(not g.lanes._motion_clear(mover,center+Vector3(-1,0,0),center+Vector3(1,0,0)),"sweep rejects a centre crossing with both endpoints clear")
	t.check(g.lanes._motion_clear(mover,center+Vector3(-1,0,0.3),center+Vector3(1,0,0.3)),"sweep admits a side corridor past the same body")
	g.lanes.end_step()
	Clear.clear(g)
	# Free neighbouring lane: bounded multi-frame transition before overlap.
	g._spawn("normal", 10.0, 0); g.enemies.back().frozen_until = g.now + 100.0
	g._spawn("fast", 9.7, 0); var fast = g.enemies.back()
	_step(g, 1.0 / 60.0)
	t.check(fast.lane != 0 and absf(fast.lateral_offset) > 0.0 and absf(fast.lateral_offset) < g.lanes.OFFSET, "overtake begins smoothly in an empty adjacent lane")
	for frame in 60: _step(g, 1.0 / 60.0)
	t.check(fast.s > 10.8 and absf(fast.lateral_offset) >= g.lanes.OFFSET - 0.001, "lane transition completes and frozen leader is passed")
	# Mixed kinds / original same lane: nominal fast progress, not leader speed.
	var traces := []
	for repeat in 2:
		Clear.clear(g); seed(916)
		g.next_eid = 1200; g.lanes.serial = 0; g.now = 0.0
		for i in 24:
			g._spawn("fast" if i % 2 else "brute", 8.0 + (i / 3) * 0.3, [-1, 0, 1][i % 3])
		var start := {}; var nominal := {}
		for e in g.enemies:
			if e.kind == "fast":
				start[e] = e.s
				nominal[e] = e.base_speed * e.speed_factor(g.now) * float(g.spec.reference.wave.speed_tiles_s)
		var trace := []
		for frame in 180:
			_step(g, 1.0 / 60.0)
			for e in g.enemies: trace.append([e.s, e.lane, e.lateral_offset])
		var ratio := 0.0
		for e in start: ratio += (e.s - float(start[e])) / (3.0 * float(nominal[e]))
		ratio /= start.size()
		t.check(ratio >= 0.95 and ratio <= 1.00001, "mixed wave fast mean >=95%% nominal (run %d)" % repeat, str(ratio))
		traces.append(JSON.stringify(trace).sha256_text())
	t.check(traces[0] == traces[1], "same seed and inputs produce identical longitudinal/lateral trace")
	Clear.clear(g)
	# Forced displacement bypasses packed actors in BOTH directions, only s=0 clamps.
	for lane in [-1, 0, 1]: g._spawn("normal", 9.7, lane)
	g._spawn("normal", 10.0, 0); var target = g.enemies.back()
	target.set_meta("army_rank", 77)
	g.combat.move(target, 0.5, true)
	t.check(is_equal_approx(target.s, 9.5) and not target.has_meta("army_rank"), "packed rear: full 0.5-tile push detaches rank")
	var cores_clear := true
	for other in g.enemies:
		if other == target: continue
		cores_clear = cores_clear and target.position.distance_to(other.position)*0.5 >= g.lanes.core_gap(target,other)-0.0001
	t.check(cores_clear,"full packed push ends beside solid centres, not inside them")
	g.combat.move(target, -0.5, true)
	t.check(is_equal_approx(target.s, 10.0), "packed front: full 0.5-tile pull")
	g.combat.move(target, 20.0, true)
	t.check(target.s == 0.0 and target.position.distance_to(target.world_pos()) < 0.00001, "forced movement clamps only at route start and syncs immediately")
	Clear.clear(g)
	# A frozen gate must not hold the next troops forever, or lose reserve ownership.
	var Legacy := preload("res://tests/fixtures/pre_ba18.gd")
	var saved: Dictionary = Legacy.use(g)
	g.wave = 0; g.wave_state = "build"; g.start_wave()
	var total: int = g.to_spawn.size(); var reserve: int = g.camps.inspect(0).total
	for frame in 200:
		g._waves(0.05)
		for e in g.enemies: e.frozen_until = g.now + 100.0
	t.check(g.to_spawn.is_empty() and g.enemies.size() == total, "frozen camp gate still releases complete wave within 10s")
	t.check(g.camps.inspect(0).total == reserve - total, "soft admission consumes exactly its own reserve")
	var spawned_clear := true
	for i in g.enemies.size():
		for j in range(i+1,g.enemies.size()):
			var a = g.enemies[i]; var b = g.enemies[j]
			spawned_clear = spawned_clear and a.position.distance_to(b.position)*0.5 >= g.lanes.core_gap(a,b)-0.0001
	t.check(spawned_clear,"frozen gate releases ranks at distinct soft-core positions")
	Clear.clear(g); Legacy.restore(g, saved)
	g.to_spawn.clear(); g.spawn_gaps.clear(); g.wave_state = "build"
	# Tangent-core contact with an inward flow_target must not freeze the leader (v3 seed 3 boss/brute deadlock).
	Clear.clear(g)
	g._spawn("boss", 6.0, 1); var rear_boss = g.enemies.back()
	rear_boss.spawn_s = 0.0; rear_boss.lateral_offset = 0.267; rear_boss.set_meta("flow_target", -0.178); rear_boss.sync_position()
	g._spawn("brute", 6.0848, 1); var lead_brute = g.enemies.back()
	var rr_pair: float = g.lanes._flow_core(rear_boss) + g.lanes._flow_core(lead_brute)
	var ds_pair: float = lead_brute.s - rear_boss.s
	var dlat_pair: float = sqrt(maxf(rr_pair * rr_pair - ds_pair * ds_pair, 0.0)) - 1e-6
	lead_brute.spawn_s = 0.0; lead_brute.lateral_offset = rear_boss.lateral_offset - dlat_pair
	lead_brute.set_meta("flow_target", rear_boss.lateral_offset); lead_brute.sync_position()
	var tangent_min := INF
	for frame in 60: tangent_min = minf(tangent_min, _step(g, 1.0 / 60.0, true))
	t.check(lead_brute.s > 6.5 and rear_boss.s > 6.3, "tangent core contact with inward flow_target advances without deadlock",
		"brute=%.3f boss=%.3f" % [lead_brute.s, rear_boss.s])
	t.check(tangent_min >= g.lanes.CORE_RATIO - 0.0005, "tangent core recovery preserves solid core separation", str(tangent_min))
	Clear.clear(g)
	t.finish()
