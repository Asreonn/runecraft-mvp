extends RefCounted
## Game log (user 30 Nov: "a log system, on by default in Settings, that logs everything done in the game, so build
## trials can be saved: what damage it dealt, which mechanic worked properly, good or bad for balance, whether the
## craft engine needs an update"). Display-free and simulation-free: it only reads state the game already keeps.
##
## One JSON object per line in `user://logs/run_<date>_seed<S>_map<M>.jsonl` (a new file per game session). Rows:
##   run_start / snapshot (wave start: wallet, towers + canonical recipes, inventory, armory, relics, curses)
##   wave_start (planned enemy kinds) · wave_end (per tower: the damage ledger's wave row — total / real / overkill /
##   kills / hits / by_ability / by_element / by_node / cc — plus host-ability event counts, and the combat counter
##   delta of the wave: graft triggers, propagator runs, statuses …) · action rows (build, sell, buy, craft, combine,
##   socket, merchant, relic, curse, structure, save, load) · run_end.
## Per-hit events are never written (the ledger already aggregates them), so the cost is a few rows per wave.
## Off in script runs (tests, bots), the developer map and the sandbox unless `forced`; `settings.game_log` (default
## on) turns it off. `tools/run_log_report.py` turns a log into a build/mechanic report.

signal event_added(event: String, data: Dictionary)

const DIR := "user://logs"
const KEEP := 30
const FLUSH_ON := ["wave_end", "run_end", "save", "load", "map_end"]

var game
var path := ""
var forced := false
var _buf: PackedStringArray = []
var _stats_at_wave: Dictionary = {}
var _castle_at_wave := 0


func _init(g) -> void:
	game = g


func active() -> bool:
	if not bool(game.settings.get("game_log", true)):
		return false
	if forced:
		return true
	# The tutorial never writes run logs (they would rotate real campaign logs out; review 2026-12-02).
	if game.has_method("is_tutorial") and game.is_tutorial():
		return false
	return not (bool(game.get("dev_map")) or game.get("sandbox") == true or "--script" in OS.get_cmdline_args())


## One log row. `data` keys are merged into the row; values must be JSON-safe.
func add(ev: String, data: Dictionary = {}) -> void:
	if not event_added.get_connections().is_empty():
		var event_data := data.duplicate()
		event_data["wave"] = int(game.wave)
		event_added.emit(ev, event_data)
	if not active():
		return
	if path.is_empty():
		_open()
	var row := {"ev": ev, "wave": int(game.wave), "t": snappedf(float(game.now), 0.01), "clock": Time.get_time_string_from_system()}
	row.merge(data, true)
	_buf.append(JSON.stringify(row))
	if ev in FLUSH_ON or _buf.size() >= 200:
		flush()


func flush() -> void:
	if _buf.is_empty() or path.is_empty():
		return
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	for line in _buf:
		f.store_line(line)
	f.close()
	_buf.clear()


func _open() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var run: Dictionary = game.campaign.run if game.campaign != null else {}
	path = "%s/run_%s_seed%d_map%d.jsonl" % [DIR, stamp, int(run.get("seed", game.seed_value)), int(run.get("map_index", 1))]
	_rotate()
	_buf.append(JSON.stringify({"ev": "run_start", "wave": int(game.wave), "t": snappedf(float(game.now), 0.01),
		"clock": Time.get_time_string_from_system(), "seed": int(game.seed_value), "run": _safe(run),
		"lang": str(game.settings.get("lang", "en")), "version": int(preload("res://scripts/save_system.gd").VERSION)}))


func _rotate() -> void:
	var files: Array = Array(DirAccess.get_files_at(DIR)).filter(func(n): return str(n).begins_with("run_") and str(n).ends_with(".jsonl"))
	files.sort()
	while files.size() >= KEEP:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR.path_join(str(files.pop_front()))))


func recipe(node) -> String:
	if node == null:
		return ""
	return game.rl.canonical(node) if game.rl.has_method("canonical") else JSON.stringify(node)


func snapshot(tag := "snapshot") -> void:
	if not active():
		return
	var towers: Array = []
	for t in game.towers:
		towers.append({"tid": int(t.tid), "cell": [t.cell.x, t.cell.y], "body": str(t.body_id), "grade": int(t.body_grade),
			"role": str(t.role()), "recipe": recipe(t.rune), "policy": str(t.target_policy)})
	add(tag, {"mana": snappedf(float(game.mana), 0.1), "stones": int(game.stones), "castle_hp": int(game.castle_hp),
		"castle_max": int(game.castle_max), "towers": towers,
		"inventory": game.inventory.map(func(n): return recipe(n)),
		"relics": game.artifacts.ids() if game.artifacts.has_method("ids") else [],
		"curses": game.structure_run.get("curses", []).duplicate()})


func wave_start(kinds: Array) -> void:
	snapshot()
	var counts := {}
	for k in kinds:
		counts[str(k)] = int(counts.get(str(k), 0)) + 1
	add("wave_start", {"enemies": counts})
	if game.get("telemetry") != null: game.telemetry.wave_start_rows()
	_stats_at_wave = game.combat.stats.duplicate()
	_castle_at_wave = int(game.castle_hp)


func wave_end(result: String) -> void:
	if not active():
		add("wave_end", {"result": result})
		return
	var towers: Array = []
	for t in game.towers:
		var r: Dictionary = game.damage_ledger.row(int(t.tid), "wave")
		towers.append({"tid": int(t.tid), "body": str(t.body_id), "recipe": recipe(t.rune),
			"total": snappedf(float(r.get("total", 0.0)), 0.1), "real": snappedf(float(r.get("real", 0.0)), 0.1),
			"overkill": snappedf(float(r.get("overkill", 0.0)), 0.1), "kills": int(r.get("kills", 0)), "hits": int(r.get("hits", 0)),
			"by_ability": _round(r.get("by_ability", {})), "by_element": _round(r.get("by_element", {})),
			"by_node": _round(r.get("by_node", {})), "cc": _round(r.get("cc", {})), "support": snappedf(float(r.get("support", 0.0)), 0.1),
			"events": _safe(game.combat.ability_events.get(int(t.tid), {}))})
	var delta := {}
	for k in game.combat.stats:
		var v = game.combat.stats[k]
		if (v is float or v is int) and not is_equal_approx(float(v), float(_stats_at_wave.get(k, 0.0))):
			delta[str(k)] = snappedf(float(v) - float(_stats_at_wave.get(k, 0.0)), 0.01)
	var row := {"result": result, "castle_hp": int(game.castle_hp), "castle_lost": maxi(0, _castle_at_wave - int(game.castle_hp)),
		"mana": snappedf(float(game.mana), 0.1), "stones": int(game.stones), "towers": towers, "counters": delta}
	if game.get("telemetry") != null:
		row.merge(game.telemetry.wave_end_fields())      # enemies by kind, economy, map, camps (scripts/telemetry.gd)
	add("wave_end", row)


static func _round(d) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			var v = d[k]
			out[str(k)] = snappedf(float(v), 0.1) if (v is float or v is int) else _safe(v)
	return out


## JSON-safe copy (Vector2i → [x, y], nested containers walked).
static func _safe(v):
	if v is Dictionary:
		var out := {}
		for k in v:
			out[str(k)] = _safe(v[k])
		return out
	if v is Array:
		return v.map(func(x): return _safe(x))
	if v is Vector2i or v is Vector2:
		return [v.x, v.y]
	if v is Object:
		return str(v)
	return v
