extends RefCounted
const Game := preload("res://scripts/game.gd")
const Account := preload("res://scripts/meta/account.gd")
const World := preload("res://scripts/tutorial_world.gd")
const Walk := preload("res://tools/tutorial_walkthrough.gd")
const Tutorial := preload("res://scripts/tutorial.gd")

func run(_initial, s) -> void:
	var account = Account.shared()
	var before: Dictionary = account.data.duplicate(true)
	var test_save := "user://tutorial-isolation-fixture.json"
	var writer := FileAccess.open(test_save, FileAccess.WRITE)
	writer.store_string("tutorial-save-sentinel")
	writer.close()
	Game.tutorial_requested = true
	var g = await s.fresh_game(true)
	g.settings.introductions = false
	g.settings.game_log = false
	if not s.check(g.tutorial != null and not g.tutorial.targets.is_empty(), "fixed seed resolves scout, road and build targets"):
		account.data = before
		DirAccess.remove_absolute(test_save)
		s.finish()
		return
	s.check(g.campaign.run.run_id.begins_with("tutorial-") and g.campaign.run.modifiers.tutorial == 1, "isolated run id and explicit world modifier")
	s.check(g.campaign.run.modifiers.roads_rev == World.Rules.ROADS_APPROACH
		and g.map.road_net.roads.all(func(road): return road.get("approach", []).size() >= 4),
		"tutorial has the four castle approaches")
	s.check(g.camps.camps.size() == 3 and g.camps.last_wave() == 6, "three camps in six waves")
	s.check(g.camps.schedule == World.config().schedule, "fixed schedule, first parallel launch on wave five")
	s.check(g.camps.camps.map(func(c): return int(c.attacks_left)) == [2, 3, 2], "outpost, camp, later outpost")
	s.check(g.camps.camps[0].discovered and not g.camps.camps[2].discovered, "only the intended opening camp is visible")
	s.check(g.mana == 200.0 and g.stones == 30 and g.manual_start() and not g.passive_mana(), "dedicated start wallet and manual waves")
	s.check(not g.save_game(test_save) and not g.saves.save(test_save) and not g.saves.autosave(true)
		and not g.saves.write_run_record(test_save) and not g.load_game(test_save)
		and FileAccess.get_file_as_string(test_save) == "tutorial-save-sentinel", "tutorial cannot overwrite or load a campaign save")
	DirAccess.remove_absolute(test_save)
	s.check(g.meta == null and g.account != account and g.account.data.active_run.is_empty()
		and g.unlocks.serialize() == preload("res://scripts/unlocks.gd").from_account(g.account).serialize(), "fresh unlock snapshot without XP or specialization lock")
	s.check(not g.buy_body("sentinel") and not g.buy_rune("fire"), "gated purchases cannot spend the wallet")
	g.start_wave()
	s.check(g.wave == 0 and g.tutorial.step_id() == "welcome", "gated wave start and initial coach step")
	g.runlog.add("buy_body", {"body": "sentinel", "grade": 1})
	s.check(g.tutorial.step_id() == "welcome", "unexpected event cannot advance")
	var intros_started: Array = []
	g.runlog.event_added.connect(func(event, row):
		if event == "intro_started": intros_started.append(str(row.group) + "/" + str(row.id)))
	for row: Dictionary in g.tutorial.config.steps:
		var step := str(row.id)
		await s.process_frame
		if not s.check(g.tutorial.step_id() == step, "reached " + step, "got " + g.tutorial.step_id()): break
		if step == "camera":
			var scroll := InputEventMouseButton.new()
			scroll.pressed = true
			scroll.button_index = MOUSE_BUTTON_WHEEL_UP
			g.cam_rig.handle_input(scroll)
			g.cam_rig.handle_input(scroll)
			s.check(g.tutorial.step_id() == "camera", "a repeated zoom does not count as movement")
		if step == "buy_rune":
			s.check(not g.buy_rune("ice"), "correct gate also requires the displayed item")
		if step == "structure":
			s.check(g.merchants.traveling.has(g.tutorial.targets.merchant_id), "one actual scout trip reveals the travelling merchant")
			s.check(not g.structures.choose(100), "a rejected option does not advance the tutorial")
		g.cam_rig.snap_now()
		if not s.check(Walk.act(g, step), "accepted action for " + step): break
		# Keep successful event handling on the real simulation. Use fixed dt with a finite tick budget.
		if step == "second_front":
			await s.process_frame
			s.check(Walk.place(g, g.tutorial.targets.build_1), "place purchased body from the visible armory")
		if step in ["enemy_intro", "wave_done", "scout"]:
			for i in 2400:
				if g.intros.holding(): g.intros.dismiss()        # the player presses Space (intros wait, 4 Dec)
				g._process(1.0 / 60.0)
				if g.tutorial.step_id() != step:
					break
		if step in ["place", "scout", "second_front"]:
			for i in 1100:
				if g.intros.holding(): g.intros.dismiss()        # the player presses Space (intros wait, 4 Dec)
				g._process(1.0 / 60.0)
				if g.intros.queue.is_empty() and not g.intros.holding():
					break
		if step == "structure" and g.structures.is_open():
			g.structures.choose(0)
	s.check(not g.tutorial.scripted() and g.wave == 1, "walkthrough reaches free play after the first wave")
	s.check(intros_started.has("bodies/sentinel") and intros_started.has("enemies/normal")
		and intros_started.has("structures/runestone") and intros_started.any(func(id): return id.begins_with("structures/merchant_")), "four intro categories from actual player actions")
	s.check(intros_started.count("bodies/sentinel") == 1, "second tower of the same body does not repeat the intro")
	s.check(g.settle_run("lost").is_empty(), "settlement bypasses tutorial")
	var expected := before.duplicate(true)
	expected.once["tutorial_v1_finished"] = true
	# A badge dismissal can use Account.once, which records only that preference and a save revision.
	var after: Dictionary = account.data.duplicate(true)
	after["revision"] = expected.revision
	s.check(after == expected and not Tutorial.fresh_badge(account), "only the finished badge preference changes on the real account")
	var fresh = Account.memory()
	s.check(Tutorial.fresh_badge(fresh), "fresh account sees the badge")
	fresh.data.progress.runs["normal-settled"] = {"final": true}
	s.check(not Tutorial.fresh_badge(fresh), "settled normal run hides the badge")
	account.data = before
	Game.tutorial_requested = true
	var skipped = await s.fresh_game(true)
	skipped.tutorial.coach.narrator.skip.pressed.emit()
	s.check(not skipped.tutorial.scripted() and skipped.gate("buy_rune"), "skip releases every scripted gate")
	s.check(not Tutorial.fresh_badge(account) and skipped.wave == 0, "skip acknowledges badge without starting a wave")
	account.data = before
	s.finish()
