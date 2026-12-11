extends "res://tools/profile_bot.gd"
## Wall-time profile of one profile-bot campaign tick by section (research probe, no game changes).
## Times the native game and VFX processors, both policy phases and the tween phase.
##   flock work/locks/godot.lock timeout 900 nice -n 10 godot --headless --path . --script res://tools/sim_profile.gd -- \
##     --profile average --seed 3 --out tests/artifacts/sim_profile/avg3.json --wall-seconds 240 --dt 0.016666666666666666
## Profile JSON is written as usual; the section table goes to <out>.prof.json.
var prof := {}
var prof_n := {}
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
		if prof.has("lanes"): nl.c = prof.lanes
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

func _session_tick() -> void:
	if game.structures.is_open(): return
	var real_dt: float = session.simulation_step / game.speed
	enemy_ticks += game.enemies.size()
	tower_ticks += game.towers.size()
	var t := Time.get_ticks_usec()
	game._process(real_dt)
	_t("game._process", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	game.vfx._process(real_dt)
	_t("vfx._process", Time.get_ticks_usec() - t)
	t = Time.get_ticks_usec()
	var nt := 0
	for tween in get_processed_tweens():
		if tween.is_valid():
			tween.pause()
			tween.custom_step(real_dt)
			nt += 1
	_t("tweens", Time.get_ticks_usec() - t)
	prof["tweens.count"] = int(prof.get("tweens.count", 0)) + nt
	session.elapsed += session.simulation_step
	session.ticks += 1
	tick_count += 1

func _write_probe_result() -> bool:
	var wall: float = (Time.get_ticks_usec() - wall0) / 1e6
	var rows: Array = []
	for k in prof:
		if k in ["tweens.count", "lanes"]: continue
		rows.append({"section": k, "ms": prof[k] / 1000.0, "calls": prof_n.get(k, 0), "us_per_call": float(prof[k]) / maxf(1.0, float(prof_n.get(k, 1)))})
	rows.sort_custom(func(a, b): return a.ms > b.ms)
	var res := {"wall_s": wall, "sim_s": game.now, "ticks": tick_count, "sim_per_wall": game.now / maxf(wall, 0.001),
		"avg_enemies": float(enemy_ticks) / maxf(1.0, tick_count), "avg_towers": float(tower_ticks) / maxf(1.0, tick_count),
		"avg_tweens": float(prof.get("tweens.count", 0)) / maxf(1.0, tick_count), "map": game.campaign.run.map_index, "wave": game.wave,
		"sections": rows, "lanes": prof.get("lanes", {}), "native_processors": true}
	var file := FileAccess.open(out + ".prof.json", FileAccess.WRITE)
	if file == null:
		push_error("SIM_PROFILE_ERROR cannot open " + out + ".prof.json")
		return false
	file.store_string(JSON.stringify(res, "  "))
	file.close()
	print("SIM_PROFILE wall=%.1f sim=%.1f x%.2f enemies=%.1f" % [wall, game.now, res.sim_per_wall, res.avg_enemies])
	return true

# ---- optional lanes counters (SIM_PROFILE_LANES=1): call counts only, timings inflate.
class CountLanes extends "res://scripts/enemy_lanes.gd":
	var c := {"advance": 0, "clear_at": 0, "position_at": 0, "blocked": 0, "requested_steps": 0}
	func position_at(s: float, offset: float) -> Vector3:
		c.position_at += 1
		return super.position_at(s, offset)
	func clear_at(e, s: float, offset: float) -> bool:
		c.clear_at += 1
		return super.clear_at(e, s, offset)
	func advance(e, distance: float) -> float:
		c.advance += 1
		var moved := super.advance(e, distance)
		if absf(moved) + 1e-6 < absf(distance): c.blocked += 1
		c.requested_steps += ceili(absf(distance) / WALK_STEP)
		return moved

