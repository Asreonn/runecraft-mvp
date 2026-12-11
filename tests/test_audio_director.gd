extends RefCounted

const Director := preload("res://scripts/audio/audio_director.gd")
const Menu := preload("res://ui/meta_menu.gd")


func run(g, t) -> void:
	var audio: Director = g.audio
	audio.set_process(false)
	audio.reset()
	audio.plays.clear()
	t.check(audio.dry_run and audio.events.size() == 131, "headless director loads 131 authored events")
	var ability_count := 0
	for rune in g.spec.runes:
		for ability in g.spec.runes[rune].abilities:
			var id := "ab.%s.%s" % [rune, ability.id]
			var row: Dictionary = audio.events.get(id, {})
			t.check(row.get("carrier") == ability.carrier, "registry maps " + id)
			ability_count += 1
	t.check(ability_count == 70 and not audio.events.has("el.fire.launch"), "all 70 mechanics use the ability registry")

	t.check(not audio.play("audio.nonexistent"), "unknown event is silent")
	var centre: Vector3 = g.cam.global_position - g.cam.global_basis.z * 10.0
	var outside: Vector3 = centre + g.cam.global_basis.x * 1000.0
	var listener := g.cam.get_node_or_null("WorldAudioListener") as AudioListener3D
	t.check(listener != null and listener.is_current() and listener.position.z < -40.0, "3D audio mixes near the camera's board focus")
	t.check(audio.on_screen(centre) and not audio.on_screen(outside), "camera frustum culls far audio")
	t.check(not audio.play("ab.fire.fire_hit", outside) and audio.statistics.culled > 0, "spatial combat audio culled")
	t.check(audio.play("ab.fire.fire_hit", centre), "missing asset is simulated only in dry run")
	t.check(not audio.play("ab.fire.fire_hit", centre) and audio.statistics.coalesced > 0, "duplicate coalesced")
	t.check(is_equal_approx(audio.voices.back().gain, 0.5), "coalesce raises one voice")
	t.check(audio.play("ui.hover"), "hover admitted")
	audio.advance(0.01)
	t.check(not audio.play("ui.hover") and audio.statistics.coalesced > 1, "coalescing wins over cooldown")
	audio.events["ui.hover"].coalesce_ms = 0
	t.check(not audio.play("ui.hover") and audio.statistics.cooldown == 1, "cooldown enforced")
	audio.advance(0.1)
	t.check(audio.play("ui.hover") and not audio.play("ui.hover", Vector3.INF, {"persistent": true}), "second hover admitted once")
	audio.reset()
	audio.tokens.budgets.UI = 1
	t.check(audio.play("ui.hover") and audio.play("ui.click") and audio.statistics.stolen == 1, "higher priority steals lower")
	t.check(not audio.play("ui.tab") and audio.statistics.dropped > 0, "equal priority cannot steal")
	audio.reset()
	audio.tokens.budgets.Hero = 1
	t.check(audio.play("castle.hit") and not audio.play("wave.start"), "critical voice survives")
	var combat := AudioServer.get_bus_index("Combat")
	t.check(is_equal_approx(AudioServer.get_bus_volume_db(combat), -6.0), "critical voice ducks Combat")
	audio.advance(0.5)
	t.check(is_equal_approx(AudioServer.get_bus_volume_db(combat), -2.0), "duck expires")

	audio.reset()
	var burn := "ab.fire.burn"
	var chill := "ab.ice.chill"
	var application := {"tower": 1, "target": 9, "application": "hit-1"}
	t.check(audio.play(burn, centre, application), "status admitted once per application")
	t.check(not audio.play(chill, centre, {"tower": 1}), "status limiter shared across elements from one tower")
	t.check(audio.play(burn, centre, {"tower": 2, "target": 9, "application": "hit-1"}), "second tower has its own status limiter")
	audio.advance(0.81)
	t.check(not audio.play(burn, centre, application), "same enemy and tower cannot replay a status application")
	t.check(audio.play(chill, centre, {"tower": 1}), "0.8-second status limiter expires")

	audio.reset()
	audio.plays.clear()
	var saved_camera := audio.camera
	audio.camera = null
	g._spawn("normal", 6.0, 0)
	var enemy = g.enemies.back()
	enemy.visible = true
	enemy.hp = 100000.0
	enemy.max_hp = 100000.0
	var combo: Dictionary = g.rl.compile_recipe("electric2{chain:[fire4:ember_splash]}")
	var donor: Dictionary = {}
	for op in g.rl.walk(combo.ops):
		if op.rune == "fire" and "ember_splash" in op.abilities:
			donor = op
			break
	t.check(not donor.is_empty() and int(donor.get("depth", 0)) > 0, "compiler yields a grafted Fire ability")
	var ctx: Dictionary = g.combat.ctx_new(22, 0, null, 1.0, "electric")
	var host: Dictionary = g.rl.compile_recipe("electric1")
	g.combat.run_event(host.ops, enemy, enemy.tile_pos(), ctx)
	if not donor.is_empty():
		for contact in maxi(1, int(donor.params.get("every", 1))):
			g.combat.run_event([donor], enemy, enemy.tile_pos(), g.combat.ctx_new(22, 0, null, 1.0, "electric"))
	t.check(_played(audio, "ab.electric.electric_hit"), "combat emits the actual compiled host ability")
	t.check(_played(audio, "ab.fire.ember_splash"), "combat emits the donor ability even when damage inherits Electric")

	audio.reset()
	audio.plays.clear()
	var fire: Dictionary = g.rl.compile_recipe("fire2")
	g.combat.run_event(fire.ops, enemy, enemy.tile_pos(), g.combat.ctx_new(23))
	t.check(_played(audio, burn), "combat emits Burn when it is applied")
	var cold: Dictionary = g.rl.compile_recipe("ice3").ops.filter(func(op): return op.family == "ApplyStatus" and op.params.status == "cold")[0]
	for hit in int(cold.params.threshold):
		g.combat.run_event([cold], enemy, enemy.tile_pos(), g.combat.ctx_new(24))
	t.check(_played(audio, "ab.ice.freeze"), "the threshold ability sounds on a successful Freeze")
	var status_key := ""
	for key in enemy.st:
		if str(key).begins_with("burn|"):
			status_key = key
			break
	audio.advance(0.81)
	audio.plays.clear()
	if status_key != "":
		g.combat._dot_tick(enemy, status_key, enemy.st[status_key])
	t.check(status_key != "" and not _played(audio, burn), "periodic damage stays silent for the existing Burn")
	audio.camera = saved_camera

	audio.reset()
	for i in 4:
		audio.death(centre)
	t.check(audio.plays.back().id == "enemy.death_batch", "four deaths trigger batch")
	audio.apply_settings({"vol_music": 50, "mute": true, "vol_sfx": 0})
	t.check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), -8.0 + linear_to_db(0.5)), "volume maps to dB")
	t.check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")), "mute sets Master")
	t.check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "zero slider mutes SFX")
	audio.apply_settings(g.settings)
	var sample_pool: Array[AudioStream] = [AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new()]
	var clips := {"pool": sample_pool, "last": -1}
	seed(1729)
	var expected := randi()
	seed(1729)
	var previous := audio._pick_stream(clips)
	var avoid_repeat := true
	for i in 25:
		var selected := audio._pick_stream(clips)
		avoid_repeat = avoid_repeat and previous != selected
		previous = selected
	t.check(avoid_repeat and randi() == expected, "variant draws avoid repeats and leave simulation RNG alone")
	audio.dry_run = false
	audio.apply_settings({"audio_candidates": false})
	var missing_path := "res://assets/audio/".path_join("missing-test.ogg")
	var missing: Dictionary = audio.events["ui.click"].merged({"files": [missing_path]}, true)
	audio.events["audio.missing_test"] = missing
	t.check(not audio.play("audio.missing_test"), "missing asset silently skips real playback")
	audio.events.erase("audio.missing_test")
	if FileAccess.file_exists(Director.CANDIDATES):
		audio.apply_settings({})
		t.check(audio._use_candidates, "test sounds on by default")
		t.check(audio.play("ui.click"), "default setting decodes and plays exported Ogg")
		var candidate_events: Dictionary = Director._json(Director.CANDIDATES).events
		for event_id in audio.events:
			var paths: Array = candidate_events.get(event_id, {}).get("files", [])
			t.check(not paths.is_empty() and audio._load_stream(paths[0]) != null, "Godot decodes candidate " + event_id)
		audio.apply_settings({"audio_candidates": false})
		t.check(not audio._use_candidates, "settings can switch to approved assets")
	audio.dry_run = true
	audio.apply_settings(g.settings)

	var menu := Menu.new()
	t.root.remove_child(g)
	t.root.add_child(menu)
	t.check(menu.audio != null and menu.audio.plays.back().id == "music.menu", "main menu owns its music director")
	t.root.remove_child(menu)
	menu.free()
	t.root.add_child(g)
	t.finish()


func _played(audio: Director, id: String) -> bool:
	return audio.plays.any(func(record): return record.id == id)
