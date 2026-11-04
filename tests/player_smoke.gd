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
var replay_target: Dictionary = {}
var after_three: Array = []
func _initialize() -> void:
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
func build(cls: String, cell: Array) -> void:
	var arm: int = -1
	for row in s.observation().armory:
		if row.item == null: arm = int(row.slot); break
	await act({"type": "buy_tower", "class": cls})
	await act({"type": "build", "armory": arm, "cell": cell})
func upgrade(id: int, rid: String, grade: int) -> void:
	var slot: int = free_rune()
	await act({"type": "unsocket", "tower": id})
	var donor: int = await acquire(rid, grade)
	await act({"type": "combine", "a": slot, "b": donor})
	await act({"type": "socket", "tower": id, "inventory": slot})
func _run() -> void:
	s = Session.new(self)
	s.start(3)
	await build("sharpshooter", [59, 14])
	# Call first to receive exactly the normal early-call bonus; paused UI can buy/craft before time advances.
	# One turn keeps these instantaneous UI operations together.
	var first: Array = [{"type": "early_call"}, {"type": "buy_rune", "rune": "light"}, {"type": "buy_rune", "rune": "light"}, {"type": "combine", "a": 0, "b": 1}, {"type": "socket", "tower": 0, "inventory": 0}]
	var result: Dictionary = await s.turn(first)
	for row in result.results: check(row.ok, "first-wave setup " + str(row.action))
	trace.append(s.observation())
	check(s.game.wave == 1 and s.game.wave_state == "build" and s.game.castle_hp > 0, "first wave completed alive")
	print("SMOKE_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " mana=", s.game.mana)
	for wave in range(2, 7):
		if wave == 2:
			await upgrade(0, "light", 2)
			await build("sharpshooter", [57, 14])
			var rune: int = await acquire("stone", 2)
			await act({"type": "socket", "tower": 1, "inventory": rune})
		if wave == 3:
			await upgrade(0, "light", 3)
			var donor: int = await acquire("fire", 2)
			var base: int = free_rune()
			await act({"type": "unsocket", "tower": 0})
			await act({"type": "craft_base", "inventory": base})
			await act({"type": "graft", "ability": "light_beam", "inventory": donor, "pick": "burn"})
			await act({"type": "craft"})
			await act({"type": "socket", "tower": 0, "inventory": donor})
		if wave == 4:
			await upgrade(1, "stone", 2)
			# A legal fixed scout destination on seed 3; no visibility masks are modified.
			await act({"type": "scout", "cell": [45, 16]})
		if wave == 5:
			await upgrade(1, "stone", 3)
			await act({"type": "scout", "cell": [40, 30]})
		if wave == 6:
			await build("sharpshooter", [59, 16])
			var rune: int = await acquire("stone", 3)
			await act({"type": "socket", "tower": 2, "inventory": rune})
		await act({"type": "early_call"})
		check(s.game.wave == wave and s.game.wave_state == "build" and s.game.castle_hp > 0, "wave %d completed alive" % wave)
		trace.append(s.observation())
		print("SMOKE_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " mana=", s.game.mana, " stones=", s.game.stones)
		if wave == 3:
			wave_three = s.game.serialize()
			tape_three = s.journal.duplicate(true)
			check(s.game.save_game("res://tests/artifacts/player-smoke-native.json"), "real save at third wave")
		if failures > 0: break
	# Buy an actually offered pack and keep one actual option; no bot auto-pick API.
	var obs: Dictionary = s.observation()
	var pack_bought: bool = false
	for merchant in obs.merchants:
		for offer in merchant.offers:
			if offer.kind == "pack" and offer.refused_reason == "" and not pack_bought:
				await act({"type": "buy_offer", "merchant": merchant.id, "offer": offer.id})
				check(s.stop == "pack_choice", "paid pack is a blocking decision")
				await act({"type": "open_pack"})
				await act({"type": "pick_pack", "indices": [0]})
				pack_bought = true
	check(pack_bought, "pack bought with earned stones")
	# Fixed legal seed-3 acceptance route; the harness reveals the merchant only on arrival.
	await act({"type": "scout", "cell": [47, 46]})
	var recruited: bool = false
	for merchant in s.observation().merchants:
		if merchant.id != "castle" and merchant.join_refused_reason == "":
			await act({"type": "join_merchant", "merchant": merchant.id})
			recruited = true
	check(recruited, "explored merchant joined with earned stones")
	var full_native: Dictionary = s.game.serialize()
	var full_observation: Dictionary = s.observation()
	var full_tape: Array = s.journal.duplicate(true)
	check(s.game.save_game("res://tests/artifacts/player-smoke-final-native.json"), "real save after smoke")
	s.close()
	await process_frame
	# Reconstruct the native third-wave checkpoint, then apply exactly the later inputs.
	s = Session.new(self)
	s.start(3)
	check(s.game.saves.read("res://tests/artifacts/player-smoke-native.json") != null, "native checkpoint validates before continuation")
	for turn in tape_three: await s.turn(turn.actions, turn.cap)
	check(CLI.normalized(s.game.serialize()) == CLI.normalized(wave_three), "third-wave load/replay state equals uninterrupted state")
	for i in range(tape_three.size(), full_tape.size()):
		await s.turn(full_tape[i].actions, full_tape[i].cap)
	check(CLI.normalized(s.game.serialize()) == CLI.normalized(full_native), "continued sixth-wave state equals uninterrupted run")
	check(CLI.normalized(s.observation()) == CLI.normalized(full_observation), "continued observation equals uninterrupted run")
	CLI.atomic_json(ProjectSettings.globalize_path("res://tests/artifacts/player-smoke-result.json"), {"checks": checks, "passed": checks - failures, "failures": failures, "waves": trace, "actions": full_tape, "final": s.observation()})
	s.close()
	await process_frame
	print("PLAYER_SMOKE %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
