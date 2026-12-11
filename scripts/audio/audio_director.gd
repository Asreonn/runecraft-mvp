extends Node
## Presentation-only audio. Each scene owns its director and the players it leases.

const REGISTRY := "res://data/audio/audio_events_v1.json"
const CANDIDATES := "res://data/audio/audio_candidates_dev.json"
const DEFAULT_CANDIDATES := true
const VOLUME_KEYS := {"Master": "vol_master", "Music": "vol_music", "SFX": "vol_sfx",
	"UI": "vol_ui", "Ambience": "vol_ambience"}
const GROUP := "audio_directors"
const MAX_RECORDS := 256
const DEATH_WINDOW := 0.15
const DEATH_BATCH := 4
const TILE_SIZE := 2.0
const FADE_FLOOR := -80.0
const DEFERRED_STATUS_SLOTS := ["threshold", "freeze", "discharge", "nova", "shards",
	"echo", "infect", "crystal", "wound", "rupture", "link", "ember", "wave"]

var dry_run := false
var events := {}
var tokens := {}
var clock := 0.0
var statistics := {"played": 0, "coalesced": 0, "cooldown": 0, "culled": 0, "dropped": 0, "stolen": 0}
var plays: Array[Dictionary] = []
var camera: Camera3D
var voices: Array[Dictionary] = []
var _streams := {}
var _audio_rng := RandomNumberGenerator.new()
var _settings := {}
var _last := {}
var _status_at := {}
var _applications := {}
var _ducks: Array[Dictionary] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _music := ""
var _beds := {}
var _death_queue: Array[Vector3] = []
var _death_until := 0.0
var _use_candidates := false
var _prune_at := 5.0


static func emit_at(node: Node, id: String, pos := Vector3.INF, opts := {}) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return false
	var director := node.get_tree().get_first_node_in_group(GROUP)
	return director != null and director.call("play", id, pos, opts)


static func bind_button(button: Button) -> void:
	if button.has_meta("audio_button_bound"):
		return
	button.set_meta("audio_button_bound", true)
	button.mouse_entered.connect(func():
		if not button.disabled:
			emit_at(button, "ui.hover"))
	button.button_down.connect(func():
		if not button.disabled:
			emit_at(button, "ui.click"))


static func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static var SCRIPT_RUN: bool = "--script" in OS.get_cmdline_args()     # tests / captures / bots: Master stays muted


func _ready() -> void:
	# User 4 Dec: "mute the sounds during tests" — every script run (tests, captures, bots, agents) is silent; the
	# buses still exist and route, so audio tests keep working, only the master output is muted.
	if SCRIPT_RUN and AudioServer.bus_count > 0:
		AudioServer.set_bus_mute(0, true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	dry_run = dry_run or DisplayServer.get_name() == "headless"
	add_to_group(GROUP)
	var manifest := _json(REGISTRY)
	events = manifest.get("events", {})
	tokens = manifest.get("tokens", {})
	_create_buses()
	apply_settings(_settings)


func attach_listener(view: Camera3D, focus_distance: float) -> void:
	camera = view
	var listener := AudioListener3D.new()
	listener.name = "WorldAudioListener"
	# The orthographic camera sits 60 units from its focus. Mix near the board.
	listener.position.z = float(tokens.get("spatial", {}).get("unit_size", 6.0)) - focus_distance
	view.add_child(listener)
	listener.make_current()


func _create_buses() -> void:
	for bus in tokens.get("buses", {}):
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, str(tokens.buses[bus].parent))
		if bus == "Combat":
			var limiter := AudioEffectHardLimiter.new()
			limiter.ceiling_db = float(tokens.buses.Combat.limiter_ceiling_db)
			AudioServer.add_bus_effect(index, limiter)


func apply_settings(settings: Dictionary) -> void:
	_settings = settings.duplicate()
	var candidates := bool(settings.get("audio_candidates", DEFAULT_CANDIDATES)) and FileAccess.file_exists(CANDIDATES)
	if candidates != _use_candidates:
		var previous_music := _music
		reset()
		_use_candidates = candidates
		_streams.clear()
		if not previous_music.is_empty():
			music_state(previous_music)
	_update_bus_levels()


## 6 Dec QoL (Settings › Audio "Mute when the window loses focus", default on).
var _unfocused := false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_unfocused = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		if not _settings.is_empty():
			_update_bus_levels()


func _update_bus_levels() -> void:
	for bus in tokens.get("buses", {}):
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		var key: String = VOLUME_KEYS.get(bus, "")
		var percent := clampf(float(_settings.get(key, 100)), 0.0, 100.0)
		var gain := float(tokens.buses[bus].get("default_db", 0))
		for ducked in _ducks:
			gain = minf(gain, float(tokens.buses[bus].get("default_db", 0)) + float(ducked.buses.get(bus.to_lower(), 0.0)))
		AudioServer.set_bus_volume_db(index, gain + linear_to_db(maxf(percent / 100.0, 0.0001)))
		AudioServer.set_bus_mute(index, percent <= 0.0 or (bus == "Master" and (bool(_settings.get("mute", false)) or SCRIPT_RUN
			or (_unfocused and bool(_settings.get("mute_unfocused", true))))))


func _load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path, "AudioStream"):
		return load(path) as AudioStream
	# Runtime assets are packed raw under the project's assets/.gdignore contract.
	if path.begins_with("res://assets/audio/") and path.ends_with(".ogg") and FileAccess.file_exists(path):
		return AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
	return null


func _clip(id: String, event: Dictionary, donors := 0) -> Dictionary:
	var key := "%s:%d" % [id, donors]
	if _streams.has(key):
		return _streams[key]
	var selected := event
	if _use_candidates:
		if not _streams.has("development_manifest"):
			_streams.development_manifest = _json(CANDIDATES).get("events", {})
		var candidate: Dictionary = _streams.development_manifest.get(id, {})
		if not candidate.get("files", []).is_empty():
			selected = candidate
	var files: Array = selected.get("donor_files", {}).get(str(donors), selected).get("files", [])
	var pool: Array[AudioStream] = []
	var loops: Dictionary = selected.get("loops", {})
	for path in files:
		var source := _load_stream(path)
		if source == null:
			continue
		if loops.has(path):
			source = source.duplicate()
			if source is AudioStreamOggVorbis:
				source.loop = true
				source.loop_offset = float(loops[path])
		pool.append(source)
	var result := {"pool": pool, "last": -1}
	_streams[key] = result
	return result


func _pick_stream(clip: Dictionary) -> AudioStream:
	# Godot's AudioStreamRandomizer draws from the same global RNG as GDScript randf().
	# Keep the variant, pitch and gain draws local to this presentation node.
	var count: int = clip.pool.size()
	var previous := int(clip.last)
	var index := 0
	if count > 1 and previous >= 0 and tokens.variation.no_repeat:
		index = _audio_rng.randi_range(0, count - 2)
		if index >= previous:
			index += 1
	else:
		index = _audio_rng.randi_range(0, count - 1)
	clip.last = index
	return clip.pool[index]


func on_screen(pos: Vector3) -> bool:
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return true
	var margin := float(tokens.get("spatial", {}).get("cull_offscreen_tiles", 1)) * TILE_SIZE
	# Frustum planes face outwards. Use horizontal tile extents for the four side planes.
	var frustum := camera.get_frustum()
	for index in frustum.size():
		var plane := frustum[index]
		var allowance := margin * (absf(plane.normal.x) + absf(plane.normal.z)) if index >= 2 else 0.0
		if plane.distance_to(pos) > allowance:
			return false
	return true


func _player(spatial: bool, pos: Vector3):
	if spatial:
		var player: AudioStreamPlayer3D
		if _pool_3d.is_empty():
			player = AudioStreamPlayer3D.new()
			var space: Dictionary = tokens.get("spatial", {})
			player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			player.unit_size = float(space.get("unit_size", 6))
			player.max_distance = float(space.get("max_distance", 60))
			add_child(player)
		else:
			player = _pool_3d.pop_back()
		player.global_position = pos
		return player
	var flat: AudioStreamPlayer
	if _pool_2d.is_empty():
		flat = AudioStreamPlayer.new()
		add_child(flat)
	else:
		flat = _pool_2d.pop_back()
	return flat


func _release(voice: Dictionary) -> void:
	voices.erase(voice)
	var player = voice.get("player")
	if player == null:
		return
	player.stop()
	player.stream = null
	if player is AudioStreamPlayer3D:
		_pool_3d.append(player)
	else:
		_pool_2d.append(player)


func _admit(event: Dictionary) -> bool:
	var event_count := 0
	var category: Array[Dictionary] = []
	for voice in voices:
		if voice.id == event.id:
			event_count += 1
		if voice.budget == event.budget:
			category.append(voice)
	if event_count >= int(event.max_voices):
		return false
	if category.size() < int(tokens.get("budgets", {}).get(event.budget, 4)):
		return true
	var victim: Dictionary = {}
	for voice in category:
		if voice.priority >= event.priority or not voice.stealable:
			continue
		if victim.is_empty() or voice.gain < victim.gain or (voice.gain == victim.gain and voice.started < victim.started):
			victim = voice
	if victim.is_empty():
		return false
	_release(victim)
	statistics.stolen += 1
	return true


func play(id: String, pos := Vector3.INF, opts := {}) -> bool:
	var event: Dictionary = events.get(id, {})
	if event.is_empty() and id == "music.boss" and _use_candidates and events.has("music.combat"):
		event = events["music.combat"].merged({"id": id, "files": []}, true)
	if event.is_empty():
		return false
	var spatial := bool(event.spatial) and pos.is_finite()
	var cull: bool = event.bus == "Combat" or event.category == "combat"
	if spatial and cull and not on_screen(pos):
		statistics.culled += 1
		return false
	var clip := {}
	var fallback: Callable = opts.get("fallback", Callable())
	if not dry_run:
		clip = _clip(id, event, clampi(int(opts.get("donors", 0)), 0, 5))
		if clip.pool.is_empty() and not fallback.is_valid():
			return false
	var tower := str(opts.get("tower", ""))
	var key := id
	var is_status := bool(event.get("status_like", false))
	var receipt := str(opts.get("application", ""))
	var application := ""
	if is_status and receipt != "":
		application = "%s|%s|%s|%s" % [id, tower, opts.get("target", -1), receipt]
		if _applications.has(application):
			return false
		_applications[application] = clock
	if is_status:
		key += "|" + tower
	var elapsed := clock - float(_last.get(key, -INF))
	var window := float(event.coalesce_ms) / 1000.0
	if not opts.get("persistent", false) and elapsed < window:
		statistics.coalesced += 1
		for index in range(voices.size() - 1, -1, -1):
			var voice := voices[index]
			if voice.key == key:
				voice.boost = minf(2.0, voice.boost + 0.5)
				voice.gain = voice.base_gain + voice.boost
				if voice.player != null:
					voice.player.volume_db = voice.gain
				break
		return false
	if elapsed < float(event.cooldown_ms) / 1000.0:
		statistics.cooldown += 1
		return false
	if is_status and clock - float(_status_at.get(tower, -INF)) < float(tokens.coalesce_ms.status) / 1000.0:
		statistics.cooldown += 1
		return false
	if not _admit(event):
		statistics.dropped += 1
		return false
	var persistent := bool(opts.get("persistent", false))
	var player = null if dry_run else _player(spatial, pos)
	var gain := float(opts.get("gain_db", 0.0))
	var length := 0.3
	if player != null:
		var stream: AudioStream = fallback.call() if clip.pool.is_empty() else _pick_stream(clip)
		var cents: float = float(event.pitch_cents)
		var random_gain: float = float(event.gain_db)
		var pitch := pow(2.0, _audio_rng.randf_range(-cents, cents) / 1200.0)
		gain += _audio_rng.randf_range(-random_gain, random_gain)
		length = maxf(0.05, stream.get_length() / pitch)
		player.stream = stream
		player.pitch_scale = pitch
		player.volume_db = gain
		player.bus = event.bus
		player.play(float(opts.get("offset", 0.0)))
	length = float(opts.get("duration", length))
	var voice := {"id": id, "key": key, "budget": event.budget, "priority": int(event.priority),
		"stealable": bool(tokens.tiers[event.tier].stealable), "started": clock,
		"until": INF if persistent else clock + length, "gain": gain, "base_gain": gain, "boost": 0.0, "player": player,
		"persistent": persistent, "fade": {}}
	voices.append(voice)
	_last[key] = clock
	if is_status:
		_status_at[tower] = clock
	statistics.played += 1
	if dry_run:
		plays.append({"id": id, "pos": pos, "tower": opts.get("tower", -1), "at": clock})
		if plays.size() > MAX_RECORDS:
			plays.pop_front()
	duck(event.tier, length)
	return true


func ability(op: Dictionary, pos: Vector3, tower: int, target: int, application: String, slot := "") -> void:
	var rune := str(op.get("rune", ""))
	for ability_id in op.get("abilities", []):
		var id := "ab.%s.%s" % [rune, ability_id]
		var authored_slot: String = events.get(id, {}).get("slot", "")
		if slot != "" and authored_slot != slot:
			continue
		if slot == "" and op.get("family") == "ApplyStatus" and authored_slot in DEFERRED_STATUS_SLOTS:
			continue
		play(id, pos, {"tower": tower, "target": target, "application": application})


func duck(tier: String, duration := 0.3) -> void:
	var buses: Dictionary = tokens.get("tiers", {}).get(tier, {}).get("ducks", {})
	if buses.is_empty():
		return
	_ducks.append({"until": clock + duration, "buses": buses})
	_update_bus_levels()


func death(pos: Vector3) -> void:
	if not on_screen(pos):
		statistics.culled += 1
		return
	if not dry_run and _clip("enemy.death_batch", events.get("enemy.death_batch", {})).pool.is_empty():
		play("enemy.death", pos)
		return
	if _death_queue.is_empty():
		_death_until = clock + DEATH_WINDOW
	_death_queue.append(pos)
	if _death_queue.size() == DEATH_BATCH:
		play("enemy.death_batch", pos)
		_death_queue.clear()
		_death_until = clock + DEATH_WINDOW


func bed(id: String, on: bool, pos := Vector3.INF) -> void:
	var voice: Dictionary = _beds.get(id, {})
	if voice in voices:
		if not on:
			_release(voice)
		elif voice.get("player") is AudioStreamPlayer3D and pos.is_finite():
			voice.player.global_position = pos
		return
	_beds.erase(id)
	if on and play(id, pos, {"persistent": true}):
		_beds[id] = voices.back()


func music_state(state: String) -> void:
	if state == _music:
		return
	_music = state
	var desired: Array[String] = ["music." + state]
	if state == "boss":
		desired = ["music.combat"]
		if tokens.get("music", {}).get("boss_layer", true):
			desired.append("music.boss")
	var duration := float(tokens.get("music", {}).get("crossfade_s", 2.5))
	var existing: Array[String] = []
	var combat_position := 0.0
	for voice in voices:
		if not str(voice.id).begins_with("music."):
			continue
		if voice.id == "music.combat" and voice.player != null:
			combat_position = voice.player.get_playback_position()
		var keep: bool = voice.id in desired
		var current := float(voice.player.volume_db) if voice.player != null else float(voice.gain)
		voice.fade = {"from": current, "to": 0.0 if keep else FADE_FLOOR, "at": clock,
			"end": clock + duration, "stop": not keep}
		existing.append(voice.id)
	for id in desired:
		if id not in existing and play(id, Vector3.INF, {"persistent": true, "gain_db": FADE_FLOOR, "offset": combat_position if id == "music.boss" else 0.0}):
			voices.back().fade = {"from": FADE_FLOOR, "to": 0.0, "at": clock, "end": clock + duration, "stop": false}


func reset() -> void:
	for voice in voices.duplicate():
		_release(voice)
	_beds.clear()
	_death_queue.clear()
	_ducks.clear()
	_last.clear()
	_status_at.clear()
	_applications.clear()
	_music = ""
	_update_bus_levels()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	clock += delta
	if not _death_queue.is_empty() and clock >= _death_until:
		for pos in _death_queue:
			play("enemy.death", pos)
		_death_queue.clear()
	var duck_count := _ducks.size()
	for index in range(_ducks.size() - 1, -1, -1):
		if _ducks[index].until <= clock:
			_ducks.remove_at(index)
	if duck_count != _ducks.size():
		_update_bus_levels()
	for voice in voices.duplicate():
		var player = voice.player
		if clock >= voice.until and (player == null or not player.playing or clock > voice.until + 0.1):
			_release(voice)
			continue
		var fade: Dictionary = voice.fade
		if fade.is_empty():
			continue
		var weight := clampf((clock - float(fade.at)) / maxf(0.001, float(fade.end) - float(fade.at)), 0.0, 1.0)
		if player != null:
			player.volume_db = linear_to_db(maxf(0.0001, lerpf(db_to_linear(fade.from), db_to_linear(fade.to), weight)))
		if weight >= 1.0:
			if fade.stop:
				_release(voice)
			else:
				voice.gain = fade.to
				voice.fade = {}
	if clock >= _prune_at:
		for key in _last.keys():
			if clock - float(_last[key]) >= 5.0:
				_last.erase(key)
		for id in _status_at.keys():
			if clock - float(_status_at[id]) >= 5.0:
				_status_at.erase(id)
		for receipt in _applications.keys():
			if clock - float(_applications[receipt]) >= 5.0:
				_applications.erase(receipt)
		_prune_at = clock + 5.0
