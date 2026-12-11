extends RefCounted
## Game log (user 30 Nov): on by default, off in script runs unless forced, writes one JSON row per action and a per-wave
## build report (ledger rows + counters) that tools/run_log_report.py reads.


func run(_g, t) -> void:
	t.context = "run_log"
	var g = await t.fresh_game()
	t.check(bool(g.settings.get("game_log", false)), "the game log setting defaults to on")
	t.check(not g.runlog.active(), "script runs (tests, bots) write no log unless forced")
	g.runlog.forced = true
	var tower = t.build(g)
	if tower == null:
		t.finish(); return
	tower.set_rune(g.rl.parse("fire3{burn:[ice2:chill]}"))
	g.runlog.add("socket", {"tid": int(tower.tid), "recipe": g.runlog.recipe(tower.rune)})
	g.start_wave()                                         # the real hook: snapshot + wave_start
	g.damage_ledger.record(int(tower.tid), 40.0, 30.0, "fire", {"uid": "r.burn", "tower": int(tower.tid)})
	g.runlog.wave_end("cleared")
	var path: String = g.runlog.path
	t.check(path.begins_with("user://logs/run_") and FileAccess.file_exists(path), "wave end flushes a run log file", path)
	var rows: Array = []
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		rows.append(JSON.parse_string(line))
	var evs: Array = rows.map(func(r): return r.ev if r is Dictionary else "?")
	t.check(evs.has("run_start") and evs.has("socket") and evs.has("snapshot") and evs.has("wave_start") and evs.has("wave_end"),
		"rows: run_start, the action, snapshot, wave_start, wave_end", str(evs))
	var end: Dictionary = rows.filter(func(r): return r.ev == "wave_end")[0]
	var row: Dictionary = end.towers.filter(func(x): return int(x.tid) == int(tower.tid))[0]
	t.check(row.recipe == "fire3{burn:[ice2:chill]}" and float(row.total) >= 40.0 and row.has("by_ability") and row.has("by_node")
		and end.has("counters"), "wave_end carries the tower's recipe, damage, ability and graft-path split and counters", str(row))
	var snap: Dictionary = rows.filter(func(r): return r.ev == "snapshot")[0]
	t.check(snap.towers.size() == g.towers.size() and snap.has("relics") and snap.has("curses") and snap.has("inventory"),
		"wave-start snapshot lists towers, inventory, relics and curses")
	g.apply_setting("game_log", false)                    # forced stays on: the setting alone must stop it
	var before: int = FileAccess.get_file_as_string(path).length()
	g.runlog.add("sell", {})
	g.runlog.flush()
	t.check(FileAccess.get_file_as_string(path).length() == before, "the setting turns the log off")
	g.apply_setting("game_log", true)
	g.runlog.forced = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	t.finish()
