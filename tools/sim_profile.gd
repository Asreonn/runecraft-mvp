extends "res://tools/profile_bot.gd"
## Wall-time profile of one profile-bot campaign tick by section (research probe, no game changes).
## Replicates game._process step by step with the same calls and order, timed per section.
##   flock work/locks/godot.lock timeout 900 nice -n 10 godot --headless --path . --script res://tools/sim_profile.gd -- \
##     --profile average --seed 3 --out tests/artifacts/sim_profile/avg3.json --wall-seconds 240 --dt 0.016666666666666666
## Profile JSON is written as usual; the section table goes to <out>.prof.json.
var prof := {}
var prof_n := {}
var tower_kinds := {}
var tick_count := 0
var enemy_ticks := 0
var tower_ticks := 0
var wall0 := 0

func _t(key: String, us: int) -> void:
	prof[key] = int(prof.get(key, 0)) + us
	prof_n[key] = int(prof_n.get(key, 0)) + 1

var count_lanes := false
func _shop() -> void:
	if count_lanes and not (game.lanes is CountLanes):
		var old = game.lanes
		var nl := CountLanes.new(game)
		nl.serial = old.serial
		nl.rank_serial = old.rank_serial
		if old is CountLanes: nl.c = old.c
		elif prof.has("lanes"): nl.c = prof.lanes
		prof["lanes"] = nl.c
		game.lanes = nl
		for e in game.enemies:
			if e.navigation != null: e.navigation = nl
	var t0 := Time.get_ticks_usec()
	super._shop()
	_t("bot.shop", Time.get_ticks_usec() - t0)

func _world_actions() -> void:
	var t0 := Time.get_ticks_usec()
	super._world_actions()
	_t("bot.world_actions", Time.get_ticks_usec() - t0)

func _tick() -> void:
	if wall0 == 0:
		count_lanes = OS.get_environment("SIM_PROFILE_LANES") == "1"
		wall0 = Time.get_ticks_usec()
	var mana: float = game.mana
	var stones: int = game.stones
	var exploration: float = game.world_rt.probe.mana_spent
	var t0 := Time.get_ticks_usec()
	_session_tick()
	_t("tick.total", Time.get_ticks_usec() - t0)
	var cost: float = game.world_rt.probe.mana_spent - exploration
	_account("scouting/light", cost, 0.0)
	total_income.mana += game.mana - mana + cost
	total_income.stones += game.stones - stones
	frame += 1
	if frame % 3600 == 0:
		_dump()

func _session_tick() -> void:
	var real_dt: float = session.simulation_step / game.speed
	var t := Time.get_ticks_usec()
	_game_process(real_dt)
	_t("game._process", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	game.vfx._process(real_dt)
	_t("vfx._process", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	var nt := 0
	for tween in tree_tweens():
		if tween.is_valid():
			tween.pause()
			tween.custom_step(real_dt)
			nt += 1
	_t("tweens", Time.get_ticks_usec() - t)
	prof["tweens.count"] = int(prof.get("tweens.count", 0)) + nt
	session.elapsed += session.simulation_step
	session.ticks += 1
	tick_count += 1

func tree_tweens() -> Array:
	return get_processed_tweens()

# Same body as scripts/game.gd _process, section-timed.
func _game_process(real_dt: float) -> void:
	var g = game
	var t := Time.get_ticks_usec()
	g.message_t -= real_dt
	if g.merchants != null:
		g.merchants.process()
	_t("g.merchants.process", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	g._update_indicators()
	_t("g.indicators", Time.get_ticks_usec() - t)
	var dt: float = real_dt * g.time_mult()
	t = Time.get_ticks_usec()
	if g.world_rt != null:
		g.world_rt.process(real_dt, dt)
	_t("g.world_rt.process", Time.get_ticks_usec() - t)
	if dt == 0.0:
		g._update_ghost()
		return
	g.now += dt
	g.mana += g.mana_regen * (minf(dt, maxf(0.0, g.countdown)) if g.wave_state == "build" else dt)
	t = Time.get_ticks_usec()
	g._waves(dt)
	_t("g.waves", Time.get_ticks_usec() - t)
	if g.lanes.has_method("begin_step"): g.lanes.begin_step()
	t = Time.get_ticks_usec()
	var movers: Array = g.enemies.duplicate()
	movers.sort_custom(func(a, b): return a.s > b.s)
	_t("e.sort", Time.get_ticks_usec() - t)
	for e in movers:
		if not e.alive:
			continue
		enemy_ticks += 1
		t = Time.get_ticks_usec()
		g.combat.tick_statuses(e, dt)
		_t("e.statuses", Time.get_ticks_usec() - t)
		if not e.alive:
			continue
		t = Time.get_ticks_usec()
		var sp: float = e.base_speed * e.speed_factor(g.now) * float(g.spec.reference.wave.speed_tiles_s)
		if sp > 0.0:
			_move(e, sp * dt)
		_t("e.move", Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
		e.refresh_visual(g.now, dt)
		_t("e.refresh_visual", Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
		if g.world_rt != null:
			g.world_rt.update_enemy(e)
		_t("e.world_update", Time.get_ticks_usec() - t)
		if e.s * 2.0 >= g.wb.curve.get_baked_length() - 0.4 and e.alive:
			g._leak(e)
	t = Time.get_ticks_usec()
	g.combat.update_fields(dt)
	_t("g.fields", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	g.combat.minis.step(dt)
	_t("g.minis", Time.get_ticks_usec() - t)
	for tw in g.towers:
		tower_ticks += 1
		t = Time.get_ticks_usec()
		tw.step(dt)
		var us := Time.get_ticks_usec() - t
		_t("tower.step", us)
		var k := "tower." + str(tw.kind) + "." + str(tw.class_def().get("shape", "single"))
		tower_kinds[k] = int(tower_kinds.get(k, 0)) + us
	if g.lanes.has_method("end_step"): g.lanes.end_step()
	t = Time.get_ticks_usec()
	g._cleanup_dead()
	_t("g.cleanup", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	g._update_ghost()
	_t("g.ghost", Time.get_ticks_usec() - t)

# Same body as combat.move(e, dist, false), sub-timed.
func _move(e, dist: float) -> void:
	var cb = game.combat
	var t := Time.get_ticks_usec()
	if e.navigation != null:
		dist = e.navigation.advance(e, dist)
	else:
		e.s += dist
		e.s = maxf(e.s, 0.0)
	_t("m.advance", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	e.sync_position()
	_t("m.sync", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	if not cb.fields.is_empty():
		cb.membership.moved(e, false, null)
	_t("m.fields", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	var keys: Array = e.st.keys()
	prof["m.status_keys"] = int(prof.get("m.status_keys", 0)) + keys.size()
	for key in keys:
		if not e.alive or not e.st.has(key):
			continue
		var v: Dictionary = e.st[key]
		if key.begins_with("bleed|"):
			var p: Dictionary = v.op.params
			var dmg: float = float(p.per_tile) * cb.tick_rate(int(v.tower), v.op) * dist * (1.0 + float(p.get("int_step", 0.25)) * (v.int - 1))
			var c: Dictionary = cb.ctx_new(v.tower, v.gen)
			if cb.intent_measure:
				cb.intent_actor(e).bled_tiles += dist
				c["intent_origin"] = "dot"
				c["intent_uid"] = str(v.op.uid)
			cb.deal(e, dmg, "blood", c)
			v.acc += dist * cb.tick_rate(int(v.tower), v.op)
			while v.acc >= 1.0 and e.alive:
				cb.count("tick.bleed")
				if cb.intent_measure: cb.intent_actor(e).ticks += 1
				v.acc -= 1.0
				game.vfx.tick(e, "blood")
				var subs: Array = v.op.slots.get("move", [])
				if cb._echo_take(v) and not subs.is_empty():
					subs = cb._echo_ops(subs)
				if not subs.is_empty():
					cb.run_event(subs, e, e.tile_pos(), c)
		elif key.begins_with("burn|"):
			var bp: Dictionary = v.op.params
			if float(bp.get("trail_dps", 0)) > 0 and v.get("last_drop_pos", null) != null \
					and (v.last_drop_pos as Vector2).distance_to(e.tile_pos()) >= float(bp.trail_r):
				cb._burn_drop_trail(e, v, bp, null)
		elif key.begins_with("trailing|"):
			if (v.last_drop_pos as Vector2).distance_to(e.tile_pos()) >= float(v.op.params.r):
				cb._trailing_drop(e, v)
	_t("m.status", Time.get_ticks_usec() - t)

func _dump() -> void:
	var wall: float = (Time.get_ticks_usec() - wall0) / 1e6
	var rows: Array = []
	for k in prof:
		if k in ["tweens.count", "lanes", "m.status_keys"]: continue
		rows.append({"section": k, "ms": prof[k] / 1000.0, "calls": prof_n.get(k, 0), "us_per_call": float(prof[k]) / maxf(1.0, float(prof_n.get(k, 1)))})
	rows.sort_custom(func(a, b): return a.ms > b.ms)
	var res := {"wall_s": wall, "sim_s": game.now, "ticks": tick_count, "sim_per_wall": game.now / maxf(wall, 0.001),
		"avg_enemies": float(enemy_ticks) / maxf(1.0, tick_count), "avg_towers": float(tower_ticks) / maxf(1.0, tick_count),
		"avg_tweens": float(prof.get("tweens.count", 0)) / maxf(1.0, tick_count), "map": game.campaign.run.map_index, "wave": game.wave,
		"status_keys_per_move": float(prof.get("m.status_keys", 0)) / maxf(1.0, float(prof_n.get("m.status", 1))), "sections": rows, "lanes": prof.get("lanes", {}), "lanes_tm": (game.lanes.tm if game.lanes is CountLanes else {}), "tower_kinds_ms": tower_kinds.duplicate()}
	for k in res.tower_kinds_ms:
		res.tower_kinds_ms[k] = res.tower_kinds_ms[k] / 1000.0
	var f := FileAccess.open(out + ".prof.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(res, "  "))
		f.close()
	print("SIM_PROFILE wall=%.1f sim=%.1f x%.2f enemies=%.1f" % [wall, game.now, res.sim_per_wall, res.avg_enemies])

# ---- optional lanes counters (SIM_PROFILE_LANES=1): call counts only, timings inflate.
class CountLanes extends "res://scripts/enemy_lanes.gd":
	var c := {"advance": 0, "clear_at": 0, "position_at": 0, "blocked": 0, "sweep": 0, "steps": 0}
	func position_at(s: float, offset: float) -> Vector3:
		c.position_at += 1
		return super.position_at(s, offset)
	func clear_at(e, s: float, offset: float) -> bool:
		c.clear_at += 1
		if _indexed and _sweep_actor == e: c.sweep += _sweep_s.size()
		var ok := super.clear_at(e, s, offset)
		return ok
	var tm := {"rank": 0, "build": 0, "steps": 0, "relocate": 0, "rank_n": 0, "cand": 0, "kept": 0}
	func advance(e, distance: float) -> float:
		if OS.get_environment("SIM_PROFILE_ADV") == "1": return _adv(e, distance)
		c.advance += 1
		var before: int = c.clear_at
		var r := super.advance(e, distance)
		if c.clear_at - before > 1 + maxi(1, ceili(absf(distance) / 0.06)) - 1: c.blocked += 1
		c.steps += maxi(1, ceili(absf(distance) / 0.06))
		return r

	func _adv(e, distance: float) -> float:
		c.advance += 1
		var t := Time.get_ticks_usec()
		var start: float = e.s
		if distance > 0.0 and e.has_meta("army_rank"):
			tm.rank_n += 1
			var tail: float = e.s
			var cohesive := true
			var speed: float = e.speed_factor(game.now)
			var members := []
			var peers: Array = _rank_members.get(int(e.get_meta("army_rank")), []) if _indexed else game.enemies
			for other in peers:
				if other.alive and not other.leaked and other.get_meta("army_rank", -1) == e.get_meta("army_rank"):
					members.append(other)
					tail = minf(tail, other.s)
					cohesive = cohesive and is_equal_approx(other.hp, other.max_hp) and is_equal_approx(speed, other.speed_factor(game.now))
			cohesive = cohesive and members.size() == int(e.get_meta("army_rank_size", members.size()))
			if not cohesive:
				for member in members: member.remove_meta("army_rank")
			elif e.s - tail <= maxf(0.04, distance + 0.0001):
				distance = minf(distance, maxf(0.0, tail + distance - e.s))
		elif distance < 0.0:
			e.remove_meta("army_rank")
		tm.rank += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		if _indexed:
			_sweep_actor = e
			_sweep_s.clear()
			_sweep_positions.clear()
			_sweep_clearance2.clear()
			var own_radius := radius(e.kind)
			var p0 := position_at(start, e.lateral_offset)
			var reach := absf(distance) * 2.0 + absf(e.lateral_offset) * 4.0 + 0.05
			for bucket in range(floori(minf(start, start + distance) - 1.5), floori(maxf(start, start + distance) + 1.5) + 1):
				for other in _route_buckets.get(bucket, []):
					tm.cand += 1
					if other == e or not other.alive or other.leaked or other.navigation == null: continue
					var at := Vector2(other.position.x, other.position.z)
					var separation := (maxf(MIN_GAP, own_radius + radius(other.kind) + 0.02) - 0.00001) * 2.0
					var limit := separation + reach
					if Vector2(p0.x - at.x, p0.z - at.y).length_squared() >= limit * limit: continue
					tm.kept += 1
					_sweep_s.append(other.s)
					_sweep_positions.append(at)
					_sweep_clearance2.append(separation * separation)
		tm.build += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		var steps := maxi(1, ceili(absf(distance) / 0.06))
		var step := distance / steps
		for i in steps:
			var next := maxf(0.0, e.s + step)
			if not clear_at(e, next, e.lateral_offset):
				var low := 0.0
				var high := 1.0
				for j in 9:
					var mid := (low + high) * 0.5
					if clear_at(e, lerpf(e.s, next, mid), e.lateral_offset):
						low = mid
					else:
						high = mid
				e.s = lerpf(e.s, next, low)
				break
			e.s = next
		_sweep_actor = null
		_sweep_s.clear()
		_sweep_positions.clear()
		_sweep_clearance2.clear()
		tm.steps += Time.get_ticks_usec() - t
		t = Time.get_ticks_usec()
		_relocate(e, start)
		tm.relocate += Time.get_ticks_usec() - t
		return absf(e.s - start)
