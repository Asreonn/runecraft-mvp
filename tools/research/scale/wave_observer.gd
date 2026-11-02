extends "res://tools/sandbox.gd"
## Measurement only: inherits the unmodified sandbox, observes a complete first wave,
## writes telemetry and ends the experiment. Never assigns gameplay state or mechanics.
var previous_timers := {}
var seen_movers := {}
var roots := 0
var launched_movers := 0
var alive_sum := 0.0
var movers_sum := 0.0
var observations := 0
var alive_max := 0
var movers_max := 0
var wave_started := false
var finished := false

func _initialize() -> void:
	super._initialize()
	process_frame.connect(_observe)

func _timer_reset(key: String, value: float) -> bool:
	var reset: bool = previous_timers.has(key) and value > float(previous_timers[key]) + 0.00001
	previous_timers[key] = value
	return reset

func _observe() -> void:
	if game == null or finished or not is_instance_valid(game):
		return
	var first: int = int(exp_cfg.get("enemies", {}).get("from", 1))
	if game.wave != first:
		return
	if game.wave_state != "build":
		wave_started = true
	if not wave_started:
		return
	observations += 1
	alive_sum += game.enemies.size()
	movers_sum += game.vfx.movers.size()
	alive_max = maxi(alive_max, game.enemies.size())
	movers_max = maxi(movers_max, game.vfx.movers.size())
	for m in game.vfx.movers:
		var ident: int = m.node.get_instance_id()
		if not seen_movers.has(ident):
			seen_movers[ident] = true
			launched_movers += 1
	for t in game.towers:
		var key := str(t.tid)
		if t.kind in ["projectile", "beam", "meteor"]:
			if _timer_reset(key, float(t.timer)):
				roots += 1
		elif t.kind == "hive":
			for b in t.beetles:
				var bk := key + "b" + str(b.node.get_instance_id())
				if _timer_reset(bk, float(b.cd)) or (not previous_timers.has(bk + "seen") and float(b.cd) > 0.0):
					roots += 1
				previous_timers[bk + "seen"] = true
		elif t.kind == "volcano" and t.entity != null:
			var vk := key + "v" + str(t.entity.node.get_instance_id())
			if _timer_reset(vk, float(t.entity.next)):
				# A reset can be an empty eruption; report this limitation explicitly.
				roots += 1
	if game.wave_state == "build" and game.enemies.is_empty():
		_finish_wave()

func _finish_wave() -> void:
	finished = true
	var stats: Dictionary = game.combat.stats.duplicate()
	var raw := 0.0
	var real := 0.0
	for key in stats:
		if str(key).begins_with("dmg."):
			raw += float(stats[key])
		if str(key).begins_with("real."):
			real += float(stats[key])
	var towers := []
	for t in game.towers:
		towers.append({"recipe": game.rl.canonical(t.rune), "cell": [t.cell.x, t.cell.y], "cost_mana": game.rl.cost(t.rune).total_mana})
	var result := {"experiment": exp_cfg, "complete_wave": true, "wave": game.wave, "measured_s": game.now,
		"enemies": {"spawned": game.next_eid, "killed": int(stats.get("kill", 0)), "leaked": int(stats.get("leak", 0)), "alive_end": 0},
		"damage": {"total": raw, "real_total": real, "real_dps": real / maxf(0.001, game.now)},
		"events": stats, "towers": towers, "mini_summons": game.combat.minis.spawned,
		"telemetry": {"root_timer_resets": roots, "movers_launched": launched_movers, "enemies_avg": alive_sum / maxf(1, observations),
			"enemies_max": alive_max, "movers_avg": movers_sum / maxf(1, observations), "movers_max": movers_max, "frames": observations}}
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, " "))
	f.close()
	print("WAVE_OBSERVER " + JSON.stringify({"wave": game.wave, "kills": result.enemies.killed, "leaks": result.enemies.leaked, "seconds": game.now}))
	quit(0)
