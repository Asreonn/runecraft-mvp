extends SceneTree
## Scripted acceptance, not the blind player's strategy or a balance verdict.
const Session = preload("res://tools/player_session.gd")
const CLI = preload("res://tools/play_turn.gd")
var s
var checks: int = 0
var failures: int = 0
var trace: Array = []
var wave_three: Dictionary = {}
var tape_three: Array = []
func _initialize() -> void:
	create_timer(120.0, true, false, true).timeout.connect(func():
		push_error("PLAYER_SMOKE_TIMEOUT")
		quit(2))
	_run.call_deferred()
func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures += 1
	print(("PASS " if value else "FAIL ") + label)
func act(action: Dictionary) -> void:
	var turn: Dictionary = await s.turn([action])
	check(turn.results.size() == 1 and turn.results[0].ok, "player action " + str(action) + " " + str(turn.results))
func free_rune() -> int:
	for slot in s.observation().inventory:
		if slot.item == null: return int(slot.slot)
	return -1
func acquire(rid: String, grade: int) -> int:
	if grade == 1:
		var slot: int = free_rune()
		await act({"type": "buy_rune", "rune": rid})
		return slot
	var left: int = await acquire(rid, grade - 1)
	var right: int = await acquire(rid, grade - 1)
	await act({"type": "combine", "a": left, "b": right})
	return left
func build(body: String) -> void:
	var arm: int = s.game.armory.find(null)
	await act({"type": "buy_tower", "body": body})
	var best := Vector2i(-1, -1)
	var best_score := -INF
	var cells: Array = s.game.wb.buildable.keys()
	cells.sort_custom(func(a, b): return a.y < b.y if a.y != b.y else a.x < b.x)
	for cell: Vector2i in cells:
		if not s.game.can_use_tower_body(arm, cell): continue
		var coverage := 0.0
		var reach: float = s.game.body_range({"tower": body, "grade": 1}, cell)
		for path_cell: Vector2i in s.game.map.path:
			if s.game.cell_visible(path_cell) and Vector2(cell).distance_to(Vector2(path_cell)) <= reach:
				coverage += 1.0
		for tower in s.game.towers:
			coverage -= maxf(0.0, 3.0 - Vector2(cell).distance_to(Vector2(tower.cell)))
		if coverage > best_score:
			best_score = coverage
			best = cell
	check(best_score > 0.0, "paid body has an observed path in range")
	await act({"type": "build", "armory": arm, "cell": [best.x, best.y]})

func finish_camp_decisions() -> void:
	for step in 8:
		if s.stop != "structure_choice": return
		var view: Dictionary = s.observation().structure_choice
		await act({"type": "cancel"} if view.get("cancel", false) else {"type": "choose", "index": 0})
	check(s.stop != "structure_choice", "all campaign decisions resolve")

func scout_merchant() -> void:
	# Test fixture picks deterministic coordinates from this seed's generated map.
	# Discovery itself still requires a real scout trip, mana and a visible merchant.
	var stalls: Array = s.game.map.pois.filter(func(poi): return poi.kind == "merchant")
	var castle: Vector2i = s.game.map.castle
	stalls.sort_custom(func(a, b): return castle.distance_squared_to(a.cell) < castle.distance_squared_to(b.cell))
	for stall in stalls:
		var cell: Vector2i = stall.cell
		await act({"type": "scout", "cell": [cell.x, cell.y]})
		if not s.observation().merchants.filter(func(m): return m.id == stall.id).is_empty():
			check(s.game.cell_visible(cell), "real scout flight revealed merchant cell")

func trade() -> bool:
	var obs: Dictionary = s.observation()
	for merchant in obs.merchants:
		if merchant.id == "castle" or merchant.join_refused_reason != "": continue
		for offer in merchant.offers:
			if offer.kind != "pack" or offer.refused_reason != "": continue
			var paid: int = int(merchant.join_price) + int(offer.price)
			if obs.hud.stones < paid: continue
			await act({"type": "join_merchant", "merchant": merchant.id})
			await act({"type": "buy_offer", "merchant": merchant.id, "offer": offer.id})
			check(s.stop == "pack_choice", "paid pack is a blocking decision")
			await act({"type": "open_pack"})
			await act({"type": "pick_pack", "indices": [0]})
			check(s.game.stones == int(obs.hud.stones) - paid, "join and pack each charge their native stone quote once")
			return s.game.merchants.pending.is_empty()
	return false

func upgrade(id: int, rid: String, grade: int) -> void:
	var slot: int = free_rune()
	await act({"type": "unsocket", "tower": id})
	var donor: int = await acquire(rid, grade)
	await act({"type": "combine", "a": slot, "b": donor})
	await act({"type": "socket", "tower": id, "inventory": slot})
func _run() -> void:
	s = Session.new(self)
	s.start(3)
	await build("hunter")
	# Call first to receive exactly the normal early-call bonus; paused UI can buy/craft before time advances.
	# One turn keeps these instantaneous UI operations together.
	var first: Array = [{"type": "early_call"}, {"type": "buy_rune", "rune": "light"}, {"type": "buy_rune", "rune": "light"}, {"type": "combine", "a": 0, "b": 1}, {"type": "socket", "tower": 0, "inventory": 0}]
	var result: Dictionary = await s.turn(first)
	for row in result.results: check(row.ok, "first-wave setup " + str(row.action))
	trace.append(s.observation())
	check(s.game.wave == 1 and s.game.wave_state == "build" and s.game.castle_hp > 0, "first wave completed alive")
	print("SMOKE_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " mana=", s.game.mana)
	if failures > 0:
		quit(1)
		return
	for wave in range(2, 7):
		match wave:
			2:
				await build("hunter")
				var rune: int = await acquire("stone", 2)
				await act({"type": "socket", "tower": 1, "inventory": rune})
			3:
				await upgrade(0, "light", 2)
			4:
				var donor: int = await acquire("fire", 2)
				var base: int = free_rune()
				await act({"type": "unsocket", "tower": 0})
				await act({"type": "craft_base", "inventory": base})
				await act({"type": "graft", "ability": "light_beam", "inventory": donor, "pick": "burn"})
				await act({"type": "craft"})
				var output: int = s.game.inventory.find_custom(func(item):
					return item != null and item.rune == "light" and not item.grafts.is_empty())
				await act({"type": "socket", "tower": 0, "inventory": output})
			5:
				await upgrade(1, "stone", 2)
			6:
				await build("hunter")
				var rune: int = await acquire("stone", 2)
				await act({"type": "socket", "tower": 2, "inventory": rune})
		if failures > 0:
			quit(1)
			return
		await act({"type": "early_call"})
		await finish_camp_decisions()
		check(s.game.wave == wave and s.game.wave_state == "build" and s.game.castle_hp > 0, "wave %d completed alive" % wave)
		trace.append(s.observation())
		print("SMOKE_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " mana=", s.game.mana, " stones=", s.game.stones)
		if wave == 3:
			wave_three = s.game.serialize()
			tape_three = s.journal.duplicate(true)
			check(s.game.save_game("res://tests/artifacts/player-smoke-native.json"), "real save at third wave")
		if failures > 0:
			quit(1)
			return
	var six_waves: Dictionary = s.game.serialize()
	var six_turns: int = s.journal.size()
	await scout_merchant()
	var pack_bought: bool = await trade()
	for wave in range(7, 13):
		if pack_bought or s.game.wave_state == "lost": break
		await act({"type": "early_call"})
		await finish_camp_decisions()
		trace.append(s.observation())
		print("SMOKE_MARKET_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " stones=", s.game.stones)
		pack_bought = await trade()
	check(s.observation().merchants.any(func(m): return m.id != "castle" and m.joined), "explored merchant joined with earned stones")
	check(pack_bought, "pack bought with earned stones")
	var full_native: Dictionary = s.game.serialize()
	var full_observation: Dictionary = s.observation()
	var full_tape: Array = s.journal.duplicate(true)
	check(s.game.save_game("res://tests/artifacts/player-smoke-final-native.json"), "real save after smoke")
	s.close()
	await process_frame
	# Reconstruct the native third-wave checkpoint, then apply exactly the later inputs.
	s = Session.new(self)
	s.start(3)
	s.game.campaign.run["run_id"] = wave_three.run.run_id
	check(s.game.saves.read("res://tests/artifacts/player-smoke-native.json") != null, "native checkpoint validates before continuation")
	for turn in tape_three: await s.turn(turn.actions, turn.cap)
	check(CLI.normalized(s.game.serialize()) == CLI.normalized(wave_three), "third-wave load/replay state equals uninterrupted state")
	for i in range(tape_three.size(), full_tape.size()):
		await s.turn(full_tape[i].actions, full_tape[i].cap)
		if i + 1 == six_turns:
			check(CLI.normalized(s.game.serialize()) == CLI.normalized(six_waves), "continued sixth-wave state equals uninterrupted run")
	check(CLI.normalized(s.game.serialize()) == CLI.normalized(full_native), "continued post-trade state equals uninterrupted run")
	check(CLI.normalized(s.observation()) == CLI.normalized(full_observation), "continued observation equals uninterrupted run")
	CLI.atomic_json(ProjectSettings.globalize_path("res://tests/artifacts/player-smoke-result.json"), {"checks": checks, "passed": checks - failures, "failures": failures, "waves": trace, "actions": full_tape, "final": s.observation()})
	s.close()
	await process_frame
	print("PLAYER_SMOKE %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
