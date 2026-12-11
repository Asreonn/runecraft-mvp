extends RefCounted
const Session = preload("res://tools/player_session.gd")
const CLI = preload("res://tools/play_turn.gd")
const T = preload("res://ui/i18n.gd")
func run(_g, t) -> void:
	t.context = "player-turn"
	var s = Session.new(t)
	s.start(3)
	var obs: Dictionary = s.observation()
	t.check(obs.keywords.size() == preload("res://ui/keyword_text.gd").glossary().size() and obs.keywords.trail.text.contains("burning strip"), "Alt glossary is readable without mouse input")
	var start: Dictionary = _g.spec.economy.start
	t.check(obs.hud.mana == int(start.mana) and obs.hud.stones == int(start.mana_stone) and obs.hud.wave == 0, "new run starts at real zero-progress wallet")
	var hidden: int = 0
	var exposed := {}
	var visible_ok := true
	var hidden_ok := true
	for cell in obs.map.cells:
		var c := Vector2i(int(cell.cell[0]), int(cell.cell[1]))
		exposed[c] = true
		visible_ok = visible_ok and s.game.cell_visible(c)
	for y in s.game.map.size.y:
		for x in s.game.map.size.x:
			var c := Vector2i(x, y)
			if not s.game.cell_visible(c):
				hidden += 1
				hidden_ok = hidden_ok and not exposed.has(c)
	t.check(visible_ok and hidden_ok and hidden > 0, "all cells match explored mask; every hidden cell excluded")
	for poi in obs.map.pois:
		t.check(s.game.cell_visible(Vector2i(int(poi.cell[0]), int(poi.cell[1]))), "POI visible")
	var hidden_pois: int = 0
	for poi in s.game.map.pois:
		if not s.game.cell_visible(poi.cell):
			hidden_pois += 1
			t.check(not str(obs).contains(str(poi.id)), "no hidden POI identifier in any observation section")
	t.check(hidden_pois > 0, "hidden POI test is non-vacuous")
	var actions: Array = [{"type": "buy_rune", "rune": "fire"}, {"type": "wait", "seconds": 0.5}]
	await s.turn(actions)
	var native: Dictionary = s.game.serialize()
	var observed: Dictionary = s.observation()
	var tape: Array = s.journal.duplicate(true)
	var path: String = "res://tests/artifacts/player-native-roundtrip.json"
	t.check(s.game.save_game(path), "uses real native save writer")
	t.check(s.game.saves.read(path) != null, "uses real native save reader")
	s.close()
	await t.process_frame
	var resumed = Session.new(t)
	resumed.start(3)
	for turn in tape: await resumed.turn(turn.actions, turn.cap)
	# F3: run_id is the run's identity (a new random id per run, keys its hrp claims), not game state
	var replayed: Dictionary = resumed.game.serialize()
	t.check(str(replayed.run.get("run_id", "")) != "" and str(native.run.get("run_id", "")) != "", "every run carries a run id")
	replayed.run.erase("run_id")
	native.run.erase("run_id")
	t.check(CLI.normalized(replayed) == CLI.normalized(native), "replay reconstructs native snapshot exactly")
	t.check(CLI.normalized(resumed.observation()) == CLI.normalized(observed), "roundtrip player observation equality")
	var wallet: float = resumed.game.mana
	var bad: Dictionary = await resumed.turn([{"type": "buy_rune", "rune": "unknown"}, {"type": "buy_rune", "rune": "stone"}])
	t.check(not bad.results[0].ok and bad.results[0].reason != "" and bad.results[1].not_applied, "refused and unapplied actions are both explicit")
	t.check(resumed.game.mana == wallet, "refused action cannot spend money")
	resumed.game.mana = 0.0                  # V2 start wallet (120) could still afford it here; the check is about the reason
	var first_denial: Dictionary = resumed.apply({"type": "buy_rune", "rune": "fire"})
	var second_denial: Dictionary = resumed.apply({"type": "buy_rune", "rune": "fire"})
	t.check(not first_denial.ok and first_denial == second_denial and first_denial.reason == (preload("res://ui/i18n.gd").t("msg_need_mana", {"n": resumed.game.rune_cost("fire")}) if resumed.game.can_act("buy_rune") else preload("res://ui/i18n.gd").t("msg_combat_locked")), "repeated rejection keeps exact native reason (Gameplay V2: the combat lock is the native reason mid-wave)", str(first_denial) + " " + resumed.game.wave_state + " " + str(resumed.game.mana))
	t.check(resumed.apply({"type": "speed", "value": 3.0}).ok and resumed.game.speed == 3.0, "JSON float speed value is accepted")
	resumed.game.unlocks = preload("res://scripts/unlocks.gd").starting()
	var slow: Dictionary = resumed.apply({"type": "speed", "value": 5})
	t.check(not slow.ok and slow.reason == preload("res://ui/i18n.gd").t("speed_invalid"), "locked 5x names its own reason")
	resumed.game.unlocks.features["speed5"] = true
	t.check(resumed.apply({"type": "speed", "value": 5}).ok and resumed.game.speed == 5.0, "Grace unlock enables native 5x")
	resumed.apply({"type": "speed", "value": 1})
	for malformed in [{"type": "socket", "tower": -1, "inventory": 999}, {"type": "graft", "ability": "burn", "inventory": 0}, {"type": "buy_tower", "class": []}, {"type": "wait", "seconds": -1}, {"type": "buy_rune", "rune": "fire", "grant": 100}]:
		t.check(not resumed.apply(malformed).ok, "malformed request rejected " + str(malformed))
	resumed.close()
	await t.process_frame
	# AY5: a refused socket names the real reason instead of the generic "Offer unavailable."
	var sp = Session.new(t)
	sp.start(3)
	var pg = sp.game
	var bought: Dictionary = sp.apply({"type": "buy_tower", "body": "hunter"})
	var tower_slot: int = -1
	for i in pg.armory.size():
		if pg.armory[i] is Dictionary and pg.armory[i].has("tower"): tower_slot = i
	var placed: Dictionary = {"ok": false}
	for cell in pg.map.buildable:
		if pg.cell_visible(cell):
			placed = sp.apply({"type": "build", "armory": tower_slot, "cell": [cell.x, cell.y]})
			if placed.ok: break
	var built = pg.towers[pg.towers.size() - 1] if not pg.towers.is_empty() else null
	# VN3-2b: socket_passive is gone with the passive system; the malformed-request guard covers it.
	var quoted: int = pg.body_price("hunter", 2)
	pg.stones = quoted
	var grade_two: Dictionary = sp.apply({"type": "buy_tower", "body": "hunter", "grade": 2.0})
	var observed_bodies: Array = sp.observation().armory.filter(func(row): return row.item != null)
	t.check(grade_two.ok and pg.stones == 0 and observed_bodies.size() == 1
		and observed_bodies[0].item.get("body") == "hunter" and observed_bodies[0].item.get("grade") == 2,
		"paid v2 body purchase exposes the actual grade without legacy fields")
	t.check(not sp.apply({"type": "buy_tower", "body": "hunter", "grade": 6}).ok, "out-of-range body grade is refused")
	t.check(not sp.apply({"type": "socket_passive", "tower": 0, "slot": 0, "armory": 0}).ok, "removed socket_passive action is refused as unknown")
	if not (bought.ok and placed.ok and built != null):
		t.check(false, "body purchase and build fixture must succeed", "%s %s" % [bought, placed])
	sp.close()
	# A persistent tool must not run the normal deferred map timer outside a turn/lock.
	var travel = Session.new(t)
	travel.start(3)
	var carried_mana: float = travel.game.mana
	var carried_stones: int = travel.game.stones
	travel.game.wave_state = "travel"
	travel.game._next_map.call_deferred()
	await t.create_timer(1.1, true, false, true).timeout
	t.check(travel.game.wave_state == "travel" and int(travel.game.campaign.run.map_index) == 1, "idle map victory never starts background generation")
	await travel.turn([])
	t.check(travel.game.wave_state == "build" and int(travel.game.campaign.run.map_index) == 2, "next player turn completes deferred map transition")
	t.check(travel.game.mana == carried_mana and travel.game.stones == carried_stones, "map transition preserves carried wallet")
	travel.close()
	await t.process_frame
	t.finish()
