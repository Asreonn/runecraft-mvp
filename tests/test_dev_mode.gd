extends RefCounted
## Settings → Developer Mode → Developer Test Map (prompt §D/§E): isolation, unlimited resources reaching the real
## store/shop, builder → real tower, campaign-aware Wave Lab (Map 3 / Camp 2 / Wave 8) with exact counts, step/pause,
## diagnostics, and the parked campaign coming back unchanged. The scene reload of DevSession.enter/leave is
## reproduced with the runner's fresh_game() (same _ready path with DevSession.pending / pending_load).

const DevSession := preload("res://scripts/dev/dev_session.gd")


func _norm(d: Dictionary) -> String:
	var c: Dictionary = d.duplicate(true)
	c.erase("countdown")
	return JSON.stringify(c, "", true)


func run(game, t) -> void:
	t.context = "dev_mode/settings"
	game.apply_setting("dev_mode", true)
	t.check(bool(game.settings.get("dev_mode", false)), "Developer Mode is a persisted local preference")
	var save_path: String = ProjectSettings.globalize_path(game.SAVE_PATH)
	var save_before: String = FileAccess.get_file_as_string(game.SAVE_PATH) if FileAccess.file_exists(game.SAVE_PATH) else "<none>"
	# a campaign with something in it, between waves
	game.store.put({"rune": "fire", "grade": 3, "grafts": {}})
	var original: Dictionary = game.serialize()
	t.check(DevSession.can_park(game), "the run can be parked in the build phase")
	game.wave_state = "fighting"
	game.enter_dev_map()
	t.check(DevSession.pending == null and not game.dev_map, "entering mid-wave is refused (run cannot be parked safely)")
	game.wave_state = "build"

	# --- what DevSession.enter does, without the engine scene reload
	DevSession.parked = game.serialize()
	DevSession.pending = "lane"
	var dev = await t.fresh_game()
	t.context = "dev_mode/map"
	t.check(dev.dev_map and dev.sandbox, "the Developer Test Map is the real game in sandbox mode")
	t.check(dev.dev_lab != null, "the Developer Lab panel exists")
	t.check(dev.dev_lab.badge.text == "DEVELOPER SANDBOX", "DEVELOPER SANDBOX indicator")
	dev.paused = false
	await t.process_frame
	t.check(dev.mana >= 1e8 and dev.stones >= 1 << 29, "unlimited mana and mana stones")
	t.check(not dev.save_game(), "saving is refused on the dev map")
	var lab = dev.dev_lab
	# resources reach the real store
	lab.w.g_rune.select(0)
	lab.w.g_grade.value = 5
	lab.w.g_count.value = 3
	lab._grant_rune()
	t.check(dev.store.free_slots() <= dev.inventory_limit() - 3, "granted runes are real inventory items")
	lab._grant_all()
	# builder → real tower with the compiled graft
	lab._set_recipe("fire2{burn:[meteor5:meteor_shower]}")
	lab._build_tower()
	t.check(dev.towers.size() == 1 and dev.towers[0].rune != null and dev.rl.canonical(dev.towers[0].rune) == "fire2{burn:[meteor5:meteor_shower]}", "builder places a real tower with the recipe")
	t.check(lab.dyn.preview.text.contains("ScatteredImpacts") and lab.dyn.preview.text.contains("R "), "preview shows the compiled graph with pressure")
	for i in 99:
		var c = lab._next_cell()
		if c == null: break
		dev.place_tower(c, 0)
	t.check(dev.towers.size() >= 60, "dozens of towers on valid cells, no count limit", str(dev.towers.size()))
	lab._clear_towers()

	t.context = "dev_mode/wave_lab"
	var src: Dictionary = lab.lab.resolve(3, 2, 3, 4242)
	t.check(src.label == "Map 3 / Camp 2 / Wave 8", "resolves the campaign position label", str(src.label))
	var saved_run: Dictionary = dev.campaign.run.duplicate(true)
	dev.campaign.run.seed = 4242
	dev.campaign.run.map_index = 3
	var direct: Array = dev.wave_schedule(8)[0]
	dev.campaign.run = saved_run
	t.check(src.kinds_order == direct, "composition comes from the real campaign generator", "%s vs %s" % [str(src.kinds_order), str(direct)])
	lab.lab.start(src)
	for i in 600:
		dev._process(1.0 / 60.0)
		if lab.lab.queue.is_empty(): break
	t.check(int(lab.lab.progress.spawned) == int(src.total), "the original wave spawns exactly its enemies", "%d / %d" % [lab.lab.progress.spawned, src.total])
	lab.lab.clear_enemies()
	lab.lab.start(src, {"count": 500, "groups": 25, "interval": 0.02})
	for i in 3000:
		dev._process(1.0 / 60.0)
		if lab.lab.queue.is_empty(): break
	t.check(int(lab.lab.progress.spawned) == 500, "500 requested = 500 logical enemies", str(lab.lab.progress.spawned))
	dev.paused = true
	var now0: float = dev.now
	dev.step_once = true
	dev._process(1.0 / 60.0)
	t.check(dev.now > now0 and dev.now - now0 < 0.1, "Step advances exactly one frame while paused")
	dev.paused = false
	lab.lab.clear_enemies()
	t.check(not lab._diag_text().is_empty(), "diagnostics render")
	var exported: String = lab.telemetry.export_json(dev)
	t.check(exported.contains("dev_lab") and FileAccess.file_exists(exported), "telemetry exports under user://dev_lab")

	t.context = "dev_mode/exit"
	# what DevSession.leave does
	var parked = DevSession.parked
	DevSession.parked = null
	DevSession.active_preset = ""
	dev.pending_load = parked
	var back = await t.fresh_game()
	t.check(not back.dev_map and back.dev_lab == null, "leaving returns to the normal game")
	t.check(_norm(back.serialize()) == _norm(original), "the parked campaign is restored unchanged")
	var save_after: String = FileAccess.get_file_as_string(back.SAVE_PATH) if FileAccess.file_exists(back.SAVE_PATH) else "<none>"
	t.check(save_after == save_before, "the player's save slot was never written", save_path)
	back.apply_setting("dev_mode", false)
	t.finish()
