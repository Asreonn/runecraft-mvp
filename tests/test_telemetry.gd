extends RefCounted
## Playtest telemetry (scripts/telemetry.gd, user 3 Dec): with the game log forced on, a short played stretch writes the
## session row, perf windows and the per-wave telemetry fields (enemies by kind, economy, map, camps); off writes nothing.

func run(g, t) -> void:
	var tel = g.telemetry
	t.check(tel != null and tel.get_parent() == g, "game owns a Telemetry node")
	t.check(not tel._active(), "telemetry is off in script runs unless the log is forced")
	g.runlog.forced = true
	g.runlog.path = ""
	var rows: Array = []
	var cb := func(ev, data): rows.append([ev, data])
	g.runlog.event_added.connect(cb)
	# a few frames: the session row appears, a perf window closes when forced
	for _i in 4:
		await g.get_tree().process_frame
	tel._win_t = tel.PERF_WINDOW
	await g.get_tree().process_frame
	var evs := rows.map(func(r): return r[0])
	t.check("session" in evs, "session row written (hardware + settings)")
	t.check("perf" in evs, "perf window row written")
	var perf: Dictionary = {}
	for r in rows:
		if r[0] == "perf": perf = r[1]
	t.check(perf.has("fps") and perf.has("frame_ms") and perf.has("draw_calls_max") and perf.has("sections_ms_per_frame"),
		"perf row carries fps, frame times, draw calls and CPU sections")
	# enemies: spawn two, kill one, leak one; economy income
	g._spawn("normal")
	g._spawn("fast")
	var a = g.enemies[g.enemies.size() - 2]
	var b = g.enemies[g.enemies.size() - 1]
	a.hp = 0.0
	a.alive = false
	g.on_enemy_killed(a)
	b.leaked = true
	g._cleanup_dead()
	var f: Dictionary = tel.wave_end_fields()
	t.check(f.has("enemies") and f.enemies.has("normal") and int(f.enemies.normal.killed) == 1, "killed enemy counted by kind: %s" % str(f.get("enemies")))
	t.check(f.enemies.has("fast") and int(f.enemies.fast.leaked) == 1, "leaked enemy counted by kind")
	t.check(f.has("economy") and float(f.economy.get("mana.kill", 0.0)) > 0.0, "kill mana income recorded: %s" % str(f.get("economy")))
	t.check(f.has("map") and f.map.has("explored_pct") and f.has("camps"), "map and camp fields present")
	t.check(tel.wave_end_fields().enemies.is_empty(), "wave aggregates reset after the wave row")
	g.runlog.event_added.disconnect(cb)
	g.runlog.forced = false
	t.finish()
