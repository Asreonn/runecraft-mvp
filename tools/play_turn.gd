extends SceneTree
## Headless player entry point. The ordinary save blob stays v8; replay metadata preserves live
## projectiles, cooldowns and statuses that the game's between-wave save intentionally omits.
const Session = preload("res://tools/player_session.gd")
var player
var opts: Dictionary = {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		var key: String = args[i].trim_prefix("--")
		if args[i] == "--new":
			opts["new"] = true
		else:
			if key not in ["seed", "load", "actions", "out", "lang", "max-seconds"] or i + 1 >= args.size():
				fail("Unknown or incomplete argument: " + args[i]); return
			i += 1
			opts[key] = args[i]
		i += 1
	if not opts.has("out") or opts.has("new") == opts.has("load"):
		fail("Use --new --seed N --out DIR, or --load DIR/save.json --actions FILE --out DIR"); return
	# Never read or write the desktop user's settings/saves.
	var base: String = ProjectSettings.globalize_path("res://tests/artifacts/player-userdata")
	for kind in ["data", "config", "cache"]:
		DirAccess.make_dir_recursive_absolute(base.path_join(kind))
		OS.set_environment("XDG_%s_HOME" % kind.to_upper(), base.path_join(kind))
	_run.call_deferred()

func fail(why: String) -> void:
	push_error("PLAY_TURN_ERROR: " + why)
	if player != null: player.close()
	quit(2)

static func normalized(value: Variant) -> String:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		var parts: Array[String] = []
		for key in keys: parts.append(JSON.stringify(key) + ":" + normalized(value[key]))
		return "{" + ",".join(parts) + "}"
	if value is Array:
		var parts: Array[String] = []
		for item in value: parts.append(normalized(item))
		return "[" + ",".join(parts) + "]"
	if value is int or value is float: return "%.6f" % float(value)
	return JSON.stringify(value)

static func atomic_json(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(data, "  ") + "\n")
	var err: Error = f.get_error()
	f.close()
	return err == OK and DirAccess.rename_absolute(path + ".tmp", path) == OK

func _run() -> void:
	var requested: String = str(opts.out)
	var out: String = ProjectSettings.globalize_path(requested if requested.is_absolute_path() or requested.begins_with("res://") else "res://" + requested).simplify_path()
	var project: String = ProjectSettings.globalize_path("res://").trim_suffix("/")
	if not out.begins_with(project + "/"):
		fail("Output directory must be inside this project"); return
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		fail("Cannot create output directory"); return
	var actions: Variant = []
	if opts.has("actions"):
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(opts.actions)) != OK or not parser.data is Array:
			fail("actions.json must be a JSON array"); return
		actions = parser.data
	if actions.size() > 1024:
		fail("Too many actions in one turn"); return
	var cap: float = float(opts.get("max-seconds", Session.MAX_SECONDS))
	if not is_finite(cap) or cap <= 0.0 or cap > Session.MAX_SECONDS:
		fail("Invalid simulated-time cap"); return
	var saved: Dictionary = {}
	var metadata: Dictionary = {}
	var origin: Dictionary = {}
	var seed_value: int = 3
	var language: String = str(opts.get("lang", "en"))
	if opts.has("load"):
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(opts.load)) != OK or not parser.data is Dictionary:
			fail("Invalid save JSON"); return
		saved = parser.data
		metadata = saved.get("player_turn", {})
		seed_value = int(metadata.get("seed", saved.get("seed", 3)))
		language = str(metadata.get("lang", language))
		origin = metadata.get("origin", {}) if not metadata.is_empty() else saved.duplicate(true)
	elif opts.has("seed"):
		if not str(opts.seed).is_valid_int(): fail("Invalid seed"); return
		seed_value = int(opts.seed)
	if seed_value < 0 or seed_value >= 2147483647 or language not in ["en", "tr"]:
		fail("Invalid seed or language"); return
	player = Session.new(self)
	player.start(seed_value, language, origin)
	if not saved.is_empty():
		# Validate via the real save reader. Replay only reconstructs transient runtime state;
		# the native snapshot is checked against replay before accepting any new actions.
		if player.game.saves.read(str(opts.load)) == null:
			fail("Save system rejected input"); return
		if not metadata.is_empty():
			if int(metadata.get("version", 0)) != 1 or not metadata.get("journal") is Array:
				fail("Invalid replay metadata"); return
			for previous in metadata.journal:
				if not previous is Dictionary or not previous.get("actions") is Array:
					fail("Invalid replay turn"); return
				var replay_cap: float = float(previous.get("cap", Session.MAX_SECONDS))
				if not is_finite(replay_cap) or replay_cap <= 0 or replay_cap > Session.MAX_SECONDS:
					fail("Invalid replay time limit"); return
				await player.turn(previous.actions, float(previous.get("cap", Session.MAX_SECONDS)))
			var expected := saved.duplicate(true)
			expected.erase("player_turn")
			if normalized(player.game.serialize()) != normalized(expected):
				atomic_json(out.path_join("replay-mismatch.json"), {"expected": expected, "actual": player.game.serialize()})
				fail("Replay differs from native save; no new actions applied"); return
	var result: Dictionary = await player.turn(actions, cap)
	if player.error != "":
		fail(player.error); return
	# Capture observation before save notifications replace the gameplay message.
	var observation: Dictionary = player.observation()
	var snapshot: Dictionary = player.game.serialize()
	if player.game.wave_state == "build" and not player.game.save_game(out.path_join("save.json")):
		fail("Native save write failed"); return
	# Terminal/capped states use the real serializer plus the replay extension. A normal game
	# still saves only between waves; this extension cannot skip a wave or revive a lost castle.
	snapshot["player_turn"] = {"version": 1, "seed": seed_value, "lang": language, "origin": origin, "journal": player.journal}
	if not atomic_json(out.path_join("save.json"), snapshot) or not atomic_json(out.path_join("observation.json"), observation):
		fail("Cannot write checkpoint/observation"); return
	print("PLAY_TURN_OK decision=%s wave=%d actions=%d seconds=%.3f" % [result.decision, player.game.wave, actions.size(), result.simulated_seconds])
	player.close()
	await process_frame
	quit(0)
