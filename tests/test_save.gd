extends RefCounted

func run(game, t) -> void:
	t.context = "save/API"
	var versioned: bool = game.get_script().get_script_constant_map().has("SAVE_VERSION")
	t.check(versioned, "SAVE_VERSION constant", "missing API: SAVE_VERSION")
	# Each path is guarded independently so main records every missing API.
	var can_serialize: bool = t.require_api(game, ["serialize"])
	var can_restore: bool = t.accepts(game, "restore", 1)
	var can_save: bool = t.accepts(game, "save_game", 1)
	var can_load: bool = t.accepts(game, "load_game", 1)
	if can_serialize and can_restore:
		await _round_trip(t, false)
	if can_serialize and can_save and can_load:
		await _round_trip(t, true)
	if can_serialize and can_restore and versioned:
		for phase in ["spawning", "fighting"]:
			await _interrupted_wave(t, phase)
	if can_serialize and can_restore:
		await _armory_saves(t)
	if can_load:
		await _bad_loads(t, can_serialize, versioned)
	t.finish()

func _populate(t):
	var game = await t.fresh_game()
	t.fill(game, false)
	# Exercise persistent purchase counters for multiple rune types.
	for rid in ["fire", "fire", "ice"]:
		t.operation(game, "buy_rune", [rid], true)
	for i in 3:
		var tower = t.build(game)
		if tower != null:
			if i == 0:
				t.operation(game, "sell_tower", [tower], true)
			else:
				tower.call("set_rune", t.node("golem") if i == 1 else t.node("fire", 3, {"fire_hit": [t.nested()]}))
	t.craft_fixture(game)
	game.craft.output = t.node("water", 3, {"water_hit": [t.node("stone")]})
	game.inventory[5] = t.nested()
	game.mana = 1234.567
	game.stones = 54321
	game.castle_hp = 13
	return game

func _round_trip(t, disk: bool) -> void:
	t.context = "save/" + ("disk" if disk else "JSON_restore")
	var game = await _populate(t)
	var expected := {"items": t.items(game), "mana": game.mana, "stones": game.stones,
		"castle_hp": game.castle_hp, "towers": t.tower_rows(game), "prices": t.prices(game)}
	var names: Array = game.towers.map(func(tower): return tower.display_name())
	var state: Dictionary = t.snapshot(game)
	var raw = t.invoke(game, "serialize")
	if not t.check(raw is Dictionary, "serialize returns Dictionary", str(raw)):
		return
	var constants: Dictionary = game.get_script().get_script_constant_map()
	t.check(constants.has("SAVE_VERSION") and raw.get("version") == constants.get("SAVE_VERSION"), "serialize includes current SAVE_VERSION")
	t.check(t.snapshot(game) == state, "serialize is read-only")
	var parsed = JSON.parse_string(JSON.stringify(raw))
	if not t.check(parsed is Dictionary, "serialized data survives JSON stringify/parse"):
		return
	var path := "res://tests/artifacts/fixtures/roundtrip.json"
	if disk:
		var saved = t.invoke(game, "save_game", [path])
		t.check(saved is bool and saved == true, "save_game(path) returns true", str(saved))
		t.check(FileAccess.file_exists(path), "save exists at explicit fixture path")
		t.check(t.snapshot(game) == state, "save_game is read-only")
	game = await t.fresh_game() # Restore/load is always applied to a new scene.
	var result = t.invoke(game, "load_game", [path]) if disk else t.invoke(game, "restore", [parsed])
	t.check(result is bool and result == true, "load/restore returns true", str(result))
	# Freeze again in case restore sets pause state. No simulated frame between comparisons.
	game.set("paused", true)
	t.check(t.items(game) == expected.items, "round trip all_items multiset")
	t.check(game.towers.map(func(tower): return tower.display_name()) == names, "round trip preserves tower names")
	t.check(absf(game.mana - expected.mana) <= 0.01, "round trip mana within 0.01")
	t.check(game.stones == expected.stones, "round trip stones")
	t.check(game.castle_hp == expected.castle_hp, "round trip castle_hp")
	t.check(t.tower_rows(game) == expected.towers, "round trip tower cells and recipes")
	t.check(t.prices(game) == expected.prices, "round trip every rune price and tower price")
	# Arrays/Dictionary locations must also survive; multiset equality alone
	# would miss pending/output/inventory being silently rearranged.
	t.check(game.inventory == state.inventory and game.craft == state.craft, "round trip inventory and craft placements")
	if not disk:
		for tower: Dictionary in parsed.towers:
			tower.erase("name_index")
		game = await t.fresh_game()
		t.check(game.restore(parsed), "legacy tower save without a name index loads")
		t.check(game.towers.map(func(tower): return tower.display_name()) == names,
			"legacy names derive from the seed and saved serials despite a sold tower")


func _interrupted_wave(t, phase: String) -> void:
	t.context = "save/interrupted/" + phase
	var game = await t.fresh_game()
	if not t.require_api(game, ["start_wave"]):
		return
	game.wave = 3
	game.call("start_wave")
	if phase == "fighting":
		game.wave_state = "fighting"
		game.to_spawn = []
	var interrupted: int = game.wave
	var enemy := preload("res://scripts/enemy.gd").new()
	enemy.push_stacks = 2
	enemy.push_decay_at = game.now + 1.5
	game.add_child(enemy)
	game.enemies.append(enemy)
	var raw = t.invoke(game, "serialize")
	if not t.check(raw is Dictionary, "wave serialize returns Dictionary"):
		return
	var parsed = JSON.parse_string(JSON.stringify(raw))
	if not t.check(parsed is Dictionary, "wave JSON Dictionary"):
		return
	game = await t.fresh_game()
	var restored = t.invoke(game, "restore", [parsed])
	t.check(restored is bool and restored == true, "wave restore returns true", str(restored))
	game.paused = true
	t.check(game.wave_state == "build", "restored wave returns to build")
	t.check(game.enemies.is_empty(), "replayed wave restores no actors or transient push resistance")
	t.check(game.wave == interrupted - 1, "interrupted wave is scheduled again", "interrupted=%d restored=%d" % [interrupted, game.wave])
	game.call("start_wave")
	t.check(game.wave == interrupted, "next start replays interrupted wave; no skip")

func _bad_loads(t, can_serialize: bool, versioned: bool) -> void:
	for kind in ["corrupt", "missing", "wrong_version", "malformed_economy"]:
		t.context = "save/reject/" + kind
		var game = await _populate(t)
		var path: String = "res://tests/artifacts/fixtures/" + kind + ".json"
		if kind == "corrupt":
			path = t.write_fixture("corrupt.json", "{not valid JSON\n")
		elif kind == "missing":
			# Reserve a unique filename without deleting any existing artifact.
			var suffix := 0
			while FileAccess.file_exists(path):
				suffix += 1
				path = "res://tests/artifacts/fixtures/missing_%d.json" % suffix
		elif kind == "wrong_version":
			if not can_serialize or not versioned:
				t.check(false, "wrong version fixture", "missing API: serialize / SAVE_VERSION")
				continue
			var raw = t.invoke(game, "serialize")
			if not t.check(raw is Dictionary, "wrong version source Dictionary"):
				continue
			var data: Dictionary = raw.duplicate(true)
			var version = game.get_script().get_script_constant_map().get("SAVE_VERSION")
			if not t.check(version is int and data.has("version"), "serialized version field", "expected integer SAVE_VERSION and serialized version"):
				continue
			data["version"] = version + 1000
			path = t.write_fixture("wrong_version.json", JSON.stringify(data))
		elif kind == "malformed_economy":
			var data: Dictionary = game.serialize()
			data.economy = []
			path = t.write_fixture("malformed_economy.json", JSON.stringify(data))
		if path == "":
			continue
		var before: Dictionary = t.snapshot(game)
		var serialized_before := JSON.stringify(t.invoke(game, "serialize")).to_utf8_buffer() if can_serialize else PackedByteArray()
		var result = t.invoke(game, "load_game", [path])
		t.check(result is bool and result == false, "bad load returns false", str(result))
		t.check(t.snapshot(game) == before, "bad load leaves all state unchanged")
		if can_serialize:
			t.check(JSON.stringify(t.invoke(game, "serialize")).to_utf8_buffer() == serialized_before,
				"bad same-map load preserves the complete serialized state byte-for-byte")


func _armory_saves(t) -> void:
	const Towers = preload("res://scripts/towers.gd")
	const Packs = preload("res://scripts/packs.gd")
	t.context = "save/armory-v7"
	var game = await t.fresh_game()
	var body := {"tower": "sharpshooter", "rarity": "common", "rolls": Towers.roll_stats(42, 9, "common"), "paid": 27}
	var passive := {"passive": "echo", "tier": 3}
	game.armory[1] = body.duplicate(true)
	game.armory[3] = passive.duplicate(true)
	game.base_tower_serial = 19
	var raw: Dictionary = game.serialize()
	t.check(int(raw.version) == game.SAVE_VERSION and game.SAVE_VERSION >= 10, "artifact saves use the current version (>= v10)")
	var quote: int = Packs.removed_value(passive, game.economy.tower_cost(0, false))
	var stones: int = int(raw.stones)
	game = await t.fresh_game()
	t.check(game.restore(JSON.parse_string(JSON.stringify(raw))), "v7 armory JSON restore")
	# VN3-2b: the load migration converts the legacy class item to its v2 body and refunds the passive.
	t.check(game.armory[1] == {"tower": "hunter", "grade": 1, "paid": 27}, "legacy class item loads as its v2 body")
	t.check(game.armory[3] == null, "a socket-era passive refunds at load, never stores")
	t.check(game.stones == stones + quote, "passive refund uses the shop quote", str(game.stones - stones))
	t.check(game.base_tower_serial == 19, "v7 base body serial persists")
	var before: Dictionary = game.serialize()
	var bad: Dictionary = before.duplicate(true)
	bad.armory[0] = {"passive": "unknown", "tier": 1}
	t.check(not game.restore(bad), "invalid armory rejected")
	t.check(game.serialize() == before, "invalid armory restore is atomic")
	bad = before.duplicate(true)
	bad.unplaced_items = [passive.duplicate(true)]
	t.check(not game.restore(bad), "v7 rune recovery rejects non-runes")
	t.check(game.serialize() == before, "invalid recovery restore is atomic")
	t.context = "save/armory-v6-migration"
	var legacy: Dictionary = raw.duplicate(true)
	legacy.version = 6
	legacy.erase("armory")
	legacy.erase("base_tower_serial")
	legacy.inventory.fill(null)
	legacy.inventory[0] = body.duplicate(true)
	legacy.inventory[1] = passive.duplicate(true)
	legacy.inventory[2] = t.node("fire")
	legacy.unplaced_items = []
	for i in game.ARMORY_SIZE + 3:
		legacy.unplaced_items.append(passive.duplicate(true))
	legacy.unplaced_items.append(t.node("ice"))
	game = await t.fresh_game()
	var v6_stones: int = int(legacy.stones)
	t.check(game.restore(JSON.parse_string(JSON.stringify(legacy))), "v6 mixed inventory migration")
	# VN3-2b: bodies migrate once; every pre-v6 passive refunds at the shop quote, overflow included.
	t.check(game.armory[0] == {"tower": "hunter", "grade": 1, "paid": 27} and game.armory.count(body) == 0, "v6 migrates the legacy body to its v2 item once")
	t.check(game.armory.count(passive) == 0 and int(game.bodies_migration.passives) == game.ARMORY_SIZE + 4, "every pre-v6 passive refunds instead of migrating")
	t.check(game.stones == v6_stones + (game.ARMORY_SIZE + 4) * quote, "the refund totals the shop quote for each passive", str(game.stones - v6_stones))
	t.check(game.inventory[0] == null and game.inventory[1] == null and game.inventory[2] == t.node("fire"), "v6 rune placements retained")
	t.check(game.unplaced_runes == [t.node("ice")], "v6 pending non-runes migrate out of rune recovery")
	before = game.serialize()
	t.check(not game.armory_put(passive), "the armory never re-admits passives")
	t.check(game.serialize() == before, "passive admission refusal preserves owned items")
	var migrated: Dictionary = game.serialize()
	game = await t.fresh_game()
	t.check(game.restore(JSON.parse_string(JSON.stringify(migrated))), "migrated state loads again as current")
	t.check(game.armory == migrated.armory, "migrated armory remains lossless")

	t.context = "save/unplaceable-tower-recovery"
	var recovery: Dictionary = migrated.duplicate(true)
	recovery.towers = [{"cell": [1, 1], "rune": t.node("stone"), "paid": 43, "serial": 0,
		"class": "sharpshooter", "rarity": "uncommon", "rolls": Towers.roll_stats(42, 0, "uncommon"),
		"passives": [passive.duplicate(true)], "blood_oath": 0, "attacks": 7}]
	recovery.next_tid = 1
	game = await t.fresh_game()
	# Use the saved exploration to make every cell unavailable on the same large map.
	var rect: Rect2i = game.world_rt.vis.rect
	recovery.world.explored.runs = [rect.size.x * rect.size.y]
	var rec_stones: int = int(recovery.stones)
	t.check(game.restore(recovery), "unplaceable tower save restores")
	t.check(game.towers.is_empty(), "no tower placed without buildable cells")
	# VN3-2b: the tower's socketed passive refunds; its class body migrates to a v2 body; the rune is kept.
	t.check(game.armory.count(passive) == 0 and int(game.bodies_migration.passives) == 1, "unplaceable tower passive refunds instead of overflowing")
	t.check(game.stones == rec_stones + quote, "recovery refund uses the shop quote")
	var recovered_body := {"tower": "hunter", "grade": 2, "paid": 43}
	t.check(game.armory.count(recovered_body) == 1, "unplaceable tower body migrates to its v2 body with the paid value")
	t.check(game.inventory.has(t.node("stone")), "unplaceable tower rune retained")

	t.context = "save/unplaceable-v2-body"
	recovery.version = 12
	recovery.towers[0]["body"] = "ricochet"
	recovery.towers[0]["grade"] = 5
	recovery.towers[0]["passives"] = []
	game = await t.fresh_game()
	t.check(game.restore(recovery) and game.towers.is_empty(), "unplaceable v12 tower enters recovery")
	t.check(game.armory.count({"tower": "ricochet", "grade": 5, "paid": 43}) == 1
		and not game.armory.has(recovered_body), "v2 recovery preserves the saved body grade and paid value")


	t.context = "save/paid-escrow-settle"
	# VN3-2b: a paid pack escrow that still holds passive options settles to its Mana Stone value at load
	# (never a passive item, never a lost payment); the settle pays the kept-count best options.
	var escrow: Dictionary = migrated.duplicate(true)
	escrow.merchants.pending = {"pack": {"kind": "passive_tempo", "size": "small", "quality": "common"},
		"options": [passive.duplicate(true), {"passive": "momentum", "tier": 1}], "kept": 1}
	game = await t.fresh_game()
	var esc_stones: int = int(escrow.stones)
	t.check(game.restore(JSON.parse_string(JSON.stringify(escrow))), "passive-escrow save restores")
	t.check(game.merchants.pending.is_empty(), "the paid passive escrow settles at load")
	var best: int = maxi(quote, Packs.removed_value({"passive": "momentum", "tier": 1}, game.economy.tower_cost(0, false)))
	t.check(game.stones == esc_stones + best, "the settle pays the kept-count best option value", str(game.stones - esc_stones))
	var settled: Dictionary = game.serialize()
	game = await t.fresh_game()
	t.check(game.restore(JSON.parse_string(JSON.stringify(settled))), "settled state reloads as current")
	t.check(game.merchants.pending.is_empty() and int(settled.stones) == game.stones and not game.armory.any(func(x): return x != null and x.has("passive")), "no passive survives the round trip")
