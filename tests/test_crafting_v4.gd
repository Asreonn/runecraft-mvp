extends RefCounted
## V4 contracts covered before Wave 3 integrates the live combat handlers.

const Modes := preload("res://scripts/rune_modes.gd")
const Describe := preload("res://scripts/rune_describe.gd")
const Extensibility := preload("res://tests/test_extensibility.gd")
const T := preload("res://ui/i18n.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")
const CombatStatuses := preload("res://scripts/combat_statuses.gd")

const PREPARED := "meteor3{meteor_area:[ice5:frost_nova],meteor_fragments:[poison1:poison_tick]}"
const CARRIER := "meteor3=(" + PREPARED + ")"
const CHAIN := "electric2{chain:[" + CARRIER + ":meteor_strike]}"

const OPERATORS := [
	["fire3{fire_hit:[water2:wet]}", "ApplyStatus", {"status": "prime", "element": "water", "consume_on_hit": true}, "op_prime"],   # 2026-11-24: statuses keep their element
	["poison1{poison_tick:[ice5:frost_nova]}", "ExpandingRing", {"carry_status": true}, "op_expanding_ring"],
	["fire1{fire_hit:[water5:pressure_wave]}", "Decompression", {"r": 1.2, "spread_head": 1}, "op_decompression"],
	["fire1{fire_hit:[golem5:quake_step]}", "TravelingWave", {"shape": "strip"}, "op_traveling_wave"],
	["fire1{fire_hit:[meteor5:meteor_shower]}", "ScatteredImpacts", {"n": 3}, "op_scattered_impacts"],
	["fire1{fire_hit:[blood4:rupture]}", "ThresholdCounter", {"threshold": 3, "adapter": "threshold_counter", "element": "fire"}, "op_threshold_counter"],
	["fire1{fire_hit:[volcano5:heating_crater]}", "CadenceRamp", {"adapter": "cadence_ramp"}, "op_cadence_ramp"],
	["fire1{fire_hit:[golem4:intercept]}", "Intercept", {"ally_only": true, "anchor_fallback": "tower_or_castle"}, "op_intercept_ward"],
	["fire1{fire_hit:[hive2:brood]}", "OnKill", {"child_event": true}, "op_on_kill_child"],
	["fire1{fire_hit:[golem2:stone_skin]}", "Guard", {"ally_only": true}, "op_ally_only"],
	["fire1{fire_hit:[hive5:mother_hive]}", "Aura", {"ally_only": true, "dedupe_by_uid": true}, "op_dedupe_by_uid"],
	["electric2{chain:[meteor2:meteor_area]}", "AreaImpact", {"shape": "disc"}, "op_area"],
	["poison1{poison_tick:[volcano2:splash]}", "AreaImpact", {"shape": "splash"}, "op_area"],
	["fire1{fire_hit:[golem3:ground_slam]}", "AreaImpact", {"shape": "ground_slam", "grounded_only": true, "every": 2}, "op_area"],
	["electric1{electric_hit:[water3:water_hit]}", "InvokeNativeAttack", {"donor_grade": 3, "element": "water"}, "op_invoke_native"],
]


func run(game, t) -> void:
	_check_compiler(game, t)
	_check_transactions(game, t)
	_check_sealed_transactions(game, t)
	_check_inactive_slots(game, t)
	game = await _check_save(game, t)
	await _check_ui(game, t)
	_check_text(game, t)
	t.context = "crafting_v4/P7"
	Extensibility.check_v4_rune(game, t)
	_check_combat_runtime(game, t)
	t.finish()


func _compile(game, t, recipe: String) -> Dictionary:
	var c: Dictionary = game.rl.compile_recipe(recipe)
	t.check(c.get("canonical") == recipe and c.get("rejected", [false]).is_empty(), "compiles " + recipe,
		str(c.get("error", c.get("rejected", c.get("canonical", "")))))
	return c


func _ops(game, c: Dictionary, family: String, depth := -1) -> Array:
	return game.rl.walk(c.get("ops", [])).filter(func(op):
		return op.family == family and (depth < 0 or int(op.depth) == depth))


func _check_compiler(game, t) -> void:
	t.context = "crafting_v4/compiler"
	var count := 0
	for rid in game.spec.runes:
		var definition: Dictionary = game.spec.runes[rid]
		for ability in definition.abilities:
			count += 1
			var donor: Dictionary = game.rl.parse("%s5:%s" % [rid, ability.id])
			var native: bool = int(ability.grade) == 1
			var mode := Modes.MODE_NATIVE_ATTACK if native else Modes.MODE_MECHANIC_FUSION
			t.check(Modes.resolve_craft_mode(game.rl.spec, donor, 1) == mode, "mode " + str(ability.id))
			var recipe := "fire2{fire_hit:[%s]}" % game.rl.canonical(donor)
			var c := _compile(game, t, recipe)
			var indexed: Dictionary = Describe.presentation_index(c.get("ops", []))
			var owned: Array = indexed.get("r.fire_hit0", [])
			var native_ops: Array = owned.filter(func(op): return op.params.get("native_attack") == 1)
			if native:
				t.check(native_ops.size() == 1 and int(native_ops[0].params.donor_grade) == 5
					and native_ops[0].params.element == definition.element, "G1 uses donor grade and element " + str(ability.id))
			else:
				# 2026-11-24 (user): a grafted status keeps its own element; every other payload is the host's
				t.check(not owned.is_empty() and native_ops.is_empty() and owned.all(func(op):
					return op.family not in Describe.SUMMONS and op.params.get("element", "fire") == ("fire" if op.family != "ApplyStatus" else op.params.get("element", "fire"))),
					"G2–G5 carries only host-owned mechanics " + str(ability.id))
	t.check(count == game.spec.runes.size() * 5, "all registered abilities exercised")

	for row in OPERATORS:
		var compiled := _compile(game, t, row[0])
		var candidates := _ops(game, compiled, row[1], 1)
		t.check(candidates.any(func(op):
			return row[2].keys().all(func(key): return op.params.get(key) == row[2][key])),
			"%s metadata for %s" % [row[1], row[0]], str(candidates.map(func(op): return op.params)))
	var prime: Dictionary = game.rl.compile_recipe(OPERATORS[0][0])
	t.check(_ops(game, prime, "ApplyStatus").all(func(op): return op.params.status != "wet"), "Mode A prime never applies wet")
	var wet := _ops(game, game.rl.compile_recipe(OPERATORS[-1][0]), "ApplyStatus", 1)
	t.check(wet.any(func(op): return op.params.status == "wet"), "Mode B retains native wet")

	var echo := _compile(game, t, "fire2{burn:[mana4:mana_echo]}")
	var contagion := _compile(game, t, "fire2{burn:[poison4:contagion]}")
	var echo_status := _ops(game, echo, "ApplyStatus", 0)
	var transfer_status := _ops(game, contagion, "ApplyStatus", 0)
	t.check(echo_status.any(func(op): return op.params.get("echo_fresh") == true and float(op.params.get("echo_n", 0)) > 0.0),
		"Mana Echo applies a fresh status")
	t.check(transfer_status.any(func(op): return float(op.params.get("contagion_n", 0)) > 0.0 and not op.params.has("echo_fresh")),
		"Contagion transfers the remaining status")
	var ordered: Dictionary = game.rl.compile_recipe("fire2{burn:[poison2:toxic_stack,mana4:mana_echo,volcano5:heating_crater]}")
	var reversed: Dictionary = game.rl.compile_recipe("fire2{burn:[volcano5:heating_crater,mana4:mana_echo,poison2:toxic_stack]}")
	t.check(not ordered.has("error") and not reversed.has("error") and game.rl.to_json(ordered) == game.rl.to_json(reversed),
		"T-16 sibling transform order leaves the canonical event graph equal")

	t.context = "crafting_v4/M-ROOT-001"
	var full: Dictionary = game.rl.compile_recipe(CARRIER)
	var prepared: Dictionary = game.rl.compile_recipe(PREPARED)
	if t.check(not full.has("error") and not prepared.has("error"), "prepared rune and its carrier compile"):
		t.check(Modes.resolve_craft_mode(game.rl.spec, full.root, 0) == Modes.MODE_ROOT_REPLACEMENT
			and game.rl.to_json(full).ops == game.rl.to_json(prepared).ops, "Mode C replaces the complete root without a second root")
	var chained: Dictionary = game.rl.compile_recipe(CHAIN)
	if t.check(not chained.has("error") and chained.rejected.is_empty(), "two-Meteor carrier grafts onto Electric Bounce"):
		var meteors := _ops(game, chained, "MeteorFall", 1)
		t.check(meteors.size() == 1 and _ops(game, chained, "MeteorCall").is_empty(), "one MeteorFall per compiled Bounce event")
		t.check(_ops(game, chained, "ExpandingRing", 2).size() == 1
			and _ops(game, chained, "InvokeNativeAttack", 2).any(func(op): return op.rune == "poison"),
			"Mode B carries both prepared Meteor branches")
	var normal: Dictionary = game.rl.compile_recipe("electric2{chain:[meteor3:meteor_strike{meteor_area:[ice5:frost_nova]}]}")
	t.check(not normal.has("error") and _ops(game, normal, "ExpandingRing", 2).is_empty(), "ordinary G1 graft excludes G2 branch")
	var selected: Dictionary = game.rl.compile_recipe("electric2{chain:[meteor3:meteor_area{meteor_area:[ice5:frost_nova]}]}")
	t.check(not selected.has("error") and _ops(game, selected, "ExpandingRing", 2).size() == 1, "Mode A carries the selected child branch")

	t.context = "crafting_v4/nested descriptions"
	var layered := _compile(game, t, "fire3=(fire2=(fire1){fire_hit:[water2:wet]})")
	var descriptions: String = game.rl.describe(layered)
	t.check(_ops(game, layered, "ApplyStatus", 1).any(func(op): return op.params.status == "prime")
		and descriptions.contains(game.rl.ability_name("water", "wet"))
		and not descriptions.contains(game.rl._t("no_contribution")), "two-hop Mode C compiles and describes intermediate graft")
	var layered_graft := _compile(game, t, "electric1{electric_hit:[fire3=(fire2=(fire1){fire_hit:[water2:wet]}):fire_hit]}")
	t.check(_ops(game, layered_graft, "ApplyStatus", 2).any(func(op): return op.params.status == "prime")
		and game.rl.describe(layered_graft).contains(game.rl.ability_name("water", "wet")),
		"Mode B preserves and describes the intermediate Mode C graft")

	var transform := _compile(game, t, "fire1{fire_hit:[poison1:poison_tick{poison_tick:[poison2:toxic_stack]}]}")
	var by_path := Describe.presentation_index(transform.get("ops", []))
	var child: Array = by_path.get("r.fire_hit0.poison_tick0", [])
	var text: String = game.rl.describe(transform)
	t.check(child.any(func(op): return op.family == "Transform" and "toxic_stack" in op.abilities)
		and text.contains(game.rl.ability_name("poison", "toxic_stack")) and not text.contains(game.rl._t("no_contribution")),
		"inline native attack describes Toxic Stack at its own recipe path", text)


func _check_transactions(game, t) -> void:
	t.context = "crafting_v4/transactions"
	game.inventory.fill(null)
	var base: Dictionary = game.rl.parse("meteor3{meteor_strike:[water2:wet]}")
	var source: Dictionary = game.rl.parse(PREPARED)
	game.inventory[0] = base
	game.inventory[1] = source
	t.check(game.craft_set_base(0), "sets carrier base")
	t.check(game.can_root_replace(game.rl.parse("fire3")).get("code") == "root_family_mismatch", "rejects a different family")
	var grade_check: Dictionary = game.can_root_replace(game.rl.parse("meteor5"))
	t.check(grade_check.get("code") == "root_grade_too_low" and grade_check.get("need") == 5
		and grade_check.get("have") == 3, "rejects a higher prepared grade")
	var cycle := {"rune": "meteor", "grade": 3, "grafts": {}, "root_replacement": game.craft.base}
	t.check(game.can_root_replace(cycle).get("code") == "root_cycle", "rejects a root chain back to the carrier")
	game.inventory[2] = game.rl.parse("meteor5")
	var before_rejected: Dictionary = t.snapshot(game)
	t.check(not game.craft_set_root_replacement(2) and t.snapshot(game) == before_rejected,
		"grade rejection leaves every item and the wallet in place")
	t.check(game.craft_set_root_replacement(1) and game.inventory[1] == null
		and game.craft.get("root_replacement") == source, "stages the whole prepared rune")
	t.check(game.craft_remove_root_replacement() and game.craft.get("root_replacement") == null
		and game.inventory.has(source), "removes and returns staged root")
	t.check(game.craft_set_root_replacement(game.inventory.find(source)), "restages returned root")
	var prepared_state: Dictionary = game.craft.duplicate(true)
	t.fill(game, true)
	var full_inventory: Array = game.inventory.duplicate(true)
	var mana: float = game.mana
	t.check(not game.craft_remove_root_replacement() and game.craft == prepared_state and game.inventory == full_inventory,
		"full inventory rolls back staged root removal")
	game.inventory[0] = null
	var one_slot: Array = game.inventory.duplicate(true)
	t.check(not game.do_craft() and game.inventory == one_slot and game.craft == prepared_state and game.mana == mana,
		"one free slot is insufficient for the result plus a returned base graft")
	game.inventory[1] = null
	var fee: int = game.craft_fee()
	t.check(game.do_craft(), "commits with exactly two available slots")
	var made: Dictionary = game.inventory[0] if game.inventory[0] is Dictionary else {}
	t.check(made.get("root_replacement") == source and made.get("grafts", {}).is_empty()
		and game.inventory[1] == game.rl.parse("water2") and game.mana == mana - fee,
		"commit consumes the carrier and prepared rune, returns the old graft and charges once")
	t.check(game.inventory.slice(2) == full_inventory.slice(2) and game.craft.base == null and game.craft.get("root_replacement") == null,
		"commit preserves every unrelated item and clears the table")
	if made.has("root_replacement"):
		var native: Array = game.store.pick_split(made, "meteor_strike")
		var fusion: Array = game.store.pick_split(made, "meteor_area")
		t.check(native[0].get("root_replacement") == source and native[1].is_empty(),
			"G1 retains the prepared root", "returned runes: " + str(native[1]))
		t.check(not fusion[0].has("root_replacement") and fusion[1] == [source], "G2 returns the prepared root")
	game.inventory.fill(null)
	game.store.invalidate()


func _check_sealed_transactions(game, t) -> void:
	t.context = "crafting_v4/sealed inventory"
	game.structure_run.curses.append("sealed_bag")
	t.check(game.artifacts.add("S03"), "artifact opens space in Sealed Bag")
	var sealed: int = game.inventory_limit() - 1
	t.fill(game, true)
	var source: Dictionary = game.rl.parse("fire3{burn:[water2:wet]}")
	game.inventory[sealed] = source
	game.craft.base = game.rl.parse("fire3")
	game.craft.root_replacement = game.rl.parse("fire2")
	t.check(game.artifacts.remove("S03") and not game.inv_open(sealed), "losing the artifact seals an occupied cell")
	t.check(game.store.free_slots(sealed) == 0, "sealed source provides no usable vacancy")
	t.operation(game, "craft_set_base", [sealed], false)
	t.operation(game, "craft_set_root_replacement", [sealed], false)
	t.operation(game, "craft_add", ["fire_hit", sealed, "fire_hit"], false)
	var full_bag: Array = game.inventory.duplicate(true)
	game.store.swap_inventory(1, sealed)
	t.check(game.inventory == full_bag, "sealed source cannot receive an occupied swap target")
	game.inventory[0] = null
	t.check(game.craft_add("fire_hit", sealed, "fire_hit") and game.inventory[sealed] == null
		and game.inventory[0] == game.rl.parse("water2"), "a genuinely open vacancy receives the discarded branch")
	game.structure_run.curses.clear()
	game.craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}
	game.inventory.fill(null)


func _check_inactive_slots(game, t) -> void:
	t.context = "crafting_v4/effective slots"
	for row in [["fire2=(fire1)", "burn"], ["meteor5=(meteor2)", "meteor_fragments"]]:
		game.craft.base = game.rl.parse(row[0])
		game.inventory[0] = game.rl.parse("water2")
		t.check(not game.graft_check(row[1], game.inventory[0])[0], "graft check rejects inactive " + row[1])
		t.operation(game, "craft_add", [row[1], 0, "wet"], false)
		game.craft.pending = {row[1]: [game.rl.parse("water2:wet")]}
		t.operation(game, "do_craft", [], false)
		game.craft.pending.clear()
	game.craft.base = game.rl.parse("fire2")
	game.craft.root_replacement = game.rl.parse("fire1")
	t.operation(game, "craft_add", ["burn", 0, "wet"], false)
	game.inventory[0] = game.rl.parse("fire2=(fire1)")
	game.inventory[1] = game.rl.parse("fire2{burn:[water2:wet]}")
	t.operation(game, "combine", [0, 1], false)
	t.operation(game, "combine", [1, 0], false)
	game.craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}


func _check_save(game, t):
	t.context = "crafting_v4/save"
	var tower = t.build(game)
	if tower == null:
		return game
	var serial: int = tower.tid
	var cell: Vector2i = tower.cell
	var carrier: Dictionary = game.rl.parse(CARRIER)
	var staged: Dictionary = game.rl.parse(PREPARED)
	tower.set_rune(carrier.duplicate(true))
	game.inventory[0] = carrier.duplicate(true)
	game.craft = {"base": game.rl.parse("meteor4"), "pending": {}, "output": null, "root_replacement": staged}
	var name := "v4-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var path: String = t.fixture_dir.path_join(name + ".json")
	t.check(game.save_game(path), "writes a current save")
	var saved = game.saves.read(path)
	if not t.check(saved is Dictionary and int(saved.version) == game.SAVE_VERSION, "reads a validated current save"):
		return game
	game = await t.fresh_game()
	t.check(game.towers.is_empty(), "fresh scene has no source tower")
	t.check(game.restore(saved), "restores the current save")
	t.check(game.towers.size() == 1 and game.towers[0].tid == serial and game.towers[0].cell == cell
		and game.towers[0].rune == carrier and game.rl.canonical(game.towers[0].rune) == CARRIER,
		"current save restores exactly one tower with the original serial, cell and Mode C recipe")
	t.check(game.inventory[0] == carrier and game.craft.get("root_replacement") == staged,
		"roundtrip preserves Mode C in inventory and table")

	var corrupt: Dictionary = saved.duplicate(true)
	corrupt.inventory[0]["root_replacement"] = game.rl.parse("ice1")
	var changed: Dictionary = game.serialize()
	var corrupt_path: String = t.write_fixture(name + "-corrupt.json", JSON.stringify(corrupt))
	t.check(game.saves.read(corrupt_path) == null and not game.restore(corrupt)
		and game.serialize() == changed, "corrupt cross-family root is rejected before mutating the game")
	corrupt = saved.duplicate(true)
	corrupt.craft["root_replacement"] = "invalid"
	t.check(game.saves.check(corrupt) != "", "save rejects malformed staged root")
	_check_save_validation(game, t, saved)

	var legacy: Dictionary = saved.duplicate(true)
	legacy.version = 12
	legacy.inventory[0] = game.rl.parse("meteor3")
	legacy.towers[0].rune = game.rl.parse("meteor3")
	legacy.craft.erase("root_replacement")
	var original := JSON.stringify(legacy)
	var v12_path: String = t.write_fixture(name + "-v12.json", original)
	var backup := v12_path + ".pre_v13.json"
	t.write_fixture(name + "-v12.json.pre_v13.json", "{")
	var read = game.saves.read(v12_path)
	t.check(read is Dictionary and FileAccess.get_file_as_string(backup) == original, "v12 load atomically repairs a truncated backup byte-for-byte")
	if read is Dictionary:
		game = await t.fresh_game()
		t.check(game.restore(read) and not game.v4_migration.is_empty() and game.craft.get("root_replacement") == null
			and game.inventory[0] == legacy.inventory[0], "v12 migrates without losing inventory")
	legacy.mana += 1
	t.write_fixture(name + "-v12.json", JSON.stringify(legacy))
	t.check(game.saves.read(v12_path) is Dictionary and FileAccess.get_file_as_string(backup) == original,
		"subsequent legacy reads preserve the original backup")

	return game


func _check_save_validation(game, t, saved: Dictionary) -> void:
	var draft := {"base": game.rl.parse("fire2"), "root_replacement": game.rl.parse("fire1"), "pending": {}}
	var donor: Dictionary = game.rl.parse("water2:wet")
	for patch in [{"base": null}, {"base": null, "root_replacement": null, "pending": {"fire_hit": [donor]}},
			{"root_replacement": game.rl.parse("ice1")}, {"root_replacement": game.rl.parse("fire3")},
			{"pending": []}, {"pending": {"fire_hit": donor}}, {"pending": {"missing": [donor]}},
			{"pending": {"burn": [donor]}}, {"pending": {"fire_hit": ["rune"]}}]:
		var bad: Dictionary = saved.duplicate(true)
		bad.craft = draft.duplicate(true)
		bad.craft.merge(patch, true)
		t.check(not game.restore(bad), "rejects incoherent craft: " + str(patch))
	var missing_pending: Dictionary = saved.duplicate(true)
	missing_pending.craft.erase("pending")
	t.check(not game.restore(missing_pending), "rejects a craft table without its pending dictionary")
	var without_craft: Dictionary = saved.duplicate(true)
	without_craft.erase("craft")
	t.check(game.saves.check(without_craft) == "", "accepts save without a craft table")

	var node: Dictionary = game.rl.parse("fire2")
	for grade in [2.5, NAN, INF, "2", true, 0, 6]:
		var bad: Dictionary = saved.duplicate(true)
		bad.inventory[0] = node.duplicate(true)
		bad.inventory[0].grade = grade
		t.check(not game.restore(bad), "rejects invalid rune grade " + str(grade))
	for patch in [{"grafts": null}, {"grafts": []}, {"tower": "hunter"}, {"passive": "echo"},
			{"grade": 1, "grafts": {"burn": [donor]}},
			{"root_replacement": game.rl.parse("fire1"), "grafts": {"burn": [donor]}}]:
		var bad: Dictionary = saved.duplicate(true)
		bad.craft.output = node.duplicate(true)
		bad.craft.output.merge(patch, true)
		t.check(not game.restore(bad), "rejects malformed rune: " + str(patch))
	var malformed: Dictionary = saved.duplicate(true)
	malformed.inventory[0] = node
	node.erase("grafts")
	t.check(not game.restore(malformed), "rejects a missing graft dictionary")
	node.grafts = {}
	node.root_replacement = node
	t.check(not game.restore(malformed), "rejects a replacement cycle")
	var prepared: Dictionary = game.rl.parse("fire1")
	node.root_replacement = prepared
	prepared.grafts.fire_hit = [node]
	t.check(not game.restore(malformed), "rejects a cycle through a replacement and a graft")
	prepared.grafts.clear()
	node.erase("root_replacement")

	var chain: Dictionary = node
	for i in Modes.MAX_ROOT_REPLACE_DEPTH + 1:
		chain = {"rune": "fire", "grade": 2, "grafts": {}, "root_replacement": chain}
	malformed.inventory[0] = chain.root_replacement
	t.check(game.saves.check(malformed) == "", "accepts the maximum replacement depth")
	malformed.inventory[0] = chain
	t.check(not game.restore(malformed), "rejects a replacement chain beyond the depth cap")


func _check_ui(game, t) -> void:
	t.context = "crafting_v4/craft UI"
	game.craft = {"base": game.rl.parse("meteor4=(meteor3){meteor_strike:[water2:wet]}"),
		"pending": {}, "output": null, "root_replacement": null}
	game.structure_run.curses.append("heavy_magic")
	t.check(game.artifacts.add("R01"), "adds the graft fee artifact")
	game.artifacts.graft_bosses = 2
	game.inventory.fill(null)
	var source: Dictionary = game.rl.parse(PREPARED)
	game.inventory[0] = source
	game.inventory[1] = game.rl.parse("meteor5")
	game.inventory[2] = game.rl.parse("fire3")
	game.store.invalidate()
	var hud = game.hud
	hud.set_panel_collapsed(false, false, false)
	hud.select_tab("craft", false)
	hud.refresh(true)
	await game.get_tree().process_frame
	var table = hud.table
	var ring = table.picker
	t.check(ring.open_for("meteor_strike", 1), "higher-grade donor reaches G1 picker")
	if t.check(is_instance_valid(ring.root_transfer_btn), "same-family G1 offers transfer"):
		var expected: String = game.rl._t("v4_root_need_grade", {"need": 5, "have": 4})
		t.check(ring.root_transfer_btn.disabled and ring.root_transfer_btn.tooltip_text == expected, "button explains exact grade rejection")
	ring.close()

	var drop := {"src": "inv", "idx": 0, "node": source}
	var socket = table.ab_slots[0].slot
	t.check(socket.can_drop.call(drop), "real G1 socket accepts prepared rune")
	socket.on_drop.call(drop)
	if t.check(ring.visible and is_instance_valid(ring.root_transfer_btn) and not ring.root_transfer_btn.disabled,
			"real drop opens an enabled transfer action"):
		ring.open_t = 1.0
		ring._layout()
		var rect: Rect2 = ring.root_transfer_btn.get_rect()
		t.check(ring.rows.all(func(row): return not rect.intersects(row.slot.get_rect()) and not rect.intersects(row.label.get_rect()))
			and (not ring.close_btn.visible or not rect.intersects(ring.close_btn.get_rect())) and rect.end.y <= ring.size.y, "transfer button fits below the sockets and clears Cancel")
		var fee: float = game.rl.graft_fee(1 + game.rl.node_size(source))
		var expected_fee := T.t("pick_fee", {"n": game.artifacts.graft_price(fee * 1.25)})
		t.check(ring.root_transfer_btn.tooltip_text.contains(expected_fee), "transfer tooltip quotes the charged fee")
		t.check(ring._tip("meteor_strike", false, 1).contains(game.rl._t("v4_mode_native"))
			and ring._tip("meteor_area", false, 2).contains(game.rl._t("v4_mode_mechanic")), "picker names Mode B and Mode A")
		ring.root_transfer_btn.pressed.emit()
	t.check(not ring.visible and game.craft.get("root_replacement") == source, "transfer closes ring and stages the prepared rune")
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	var staged_line: String = game.rl._t("v4_root_staged", {"src": game.rl.node_label(source), "dst": game.rl.node_label(game.craft.base)})
	t.check(table.status.tooltip_text.contains(staged_line) and table.base_slot.tooltip_fn.call().contains(staged_line),
		"staged root appears in both tooltips")
	t.check(not table.craft_btn.disabled and not table.cancel_btn.disabled, "root-only craft and Cancel are enabled")
	t.check(table.base_slot.node == source and table.graph_tree.active_branches == 2
		and table.status.text.contains(T.t("pick_returns", {"list": game.rl.node_label(game.rl.parse("meteor3"))
			+ ", " + game.rl.node_label(game.rl.parse("water2:wet"))})), "projected root shows active branches and lists both returned items")
	var unchanged_base = game.craft.base
	t.check(table.return_root_btn.visible and not table.return_root_btn.disabled, "staged root has an enabled return button")
	var return_rect: Rect2 = table.return_root_btn.get_rect()
	t.check(not return_rect.intersects(table.craft_btn.get_rect()) and not return_rect.intersects(table.cancel_btn.get_rect()),
		"staged-root return sits clear of Craft and Cancel")
	table.return_root_btn.pressed.emit()
	t.check(game.craft.base == unchanged_base and game.craft.get("root_replacement") == null and game.inventory.has(source),
		"return button sends only the staged root back")
	t.check(game.craft_set_root_replacement(game.inventory.find(source)), "restages root after using the return button")
	var original_inventory: Array = game.inventory.duplicate(true)
	t.fill(game, true)
	game.inventory[0] = null
	table.update_cost()
	t.check(table.craft_btn.disabled, "craft disables when returned graft has no room")
	game.inventory.assign(original_inventory)
	game.store.invalidate()
	table.update_cost()
	var mana: float = game.mana
	var expected_commit: int = game.artifacts.graft_price(game.rl.graft_fee(1 + game.rl.node_size(source)) * 1.25)
	t.check(game.craft_fee() == expected_commit, "Mode C fee excludes the old root and returned graft")
	table.craft_btn.pressed.emit()
	t.check(game.craft.base == null and game.inventory[0] is Dictionary and game.inventory[0].get("root_replacement") == source
		and game.inventory.has(game.rl.parse("meteor3")) and game.inventory.has(game.rl.parse("water2"))
		and game.mana == mana - expected_commit, "Craft button charges the quoted Mode C fee and returns both old branches")

	t.check(game.craft_set_base(0), "places committed carrier back on the table")
	t.check(table.base_slot.tooltip_fn.call().contains("⇐"), "base tooltip shows committed effective root")
	game.inventory[4] = game.rl.parse("meteor5")
	game.inventory[5] = game.rl.parse("fire3")
	t.check(ring.open_for("meteor_strike", 5) and ring.root_transfer_btn == null, "cross-family G1 has no transfer button")
	ring.close()
	t.check(ring.open_for("meteor_area", 4) and ring.root_transfer_btn == null, "same-family G2 has no transfer button")
	ring.close()
	game.inventory[0] = source
	game.store.invalidate()
	if ring.open_for("meteor_strike", 0) and is_instance_valid(ring.root_transfer_btn):
		ring.root_transfer_btn.pressed.emit()
	table.cancel_btn.pressed.emit()
	t.check(game.craft.base == null and game.craft.get("root_replacement") == null and game.inventory.has(source),
		"Cancel returns both staged items")

	game.craft.base = game.rl.parse("fire2")
	game.inventory[0] = game.rl.parse("fire1")
	t.check(ring.open_for("fire_hit", 0) and is_instance_valid(ring.root_transfer_btn), "same-family G1 offers both modes")
	var mode_b_fee: int = game.artifacts.graft_price(game.rl.graft_fee(2) * 1.25)
	t.check(ring._preview_text("fire_hit").contains(T.t("pick_fee", {"n": mode_b_fee})), "Mode B picker includes both fee modifiers")
	ring.root_transfer_btn.grab_focus()
	t.check(ring.root_transfer_btn.has_focus(), "Root Transfer receives keyboard focus")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_RIGHT
	ring._input(key)
	t.check(ring.has_focus() and ring.selected_pick == "fire_hit", "arrow highlights Mode B and gives focus to the ring")
	key.keycode = KEY_ENTER
	ring._input(key)
	t.check(not ring.visible and game.craft.get("root_replacement") == null and game.craft.pending.has("fire_hit"),
		"Enter confirms the highlighted Mode B choice")
	var mode_b_mana: float = game.mana
	t.check(game.craft_fee() == mode_b_fee and game.do_craft() and game.mana == mode_b_mana - mode_b_fee,
		"Mode B commit matches the modified picker quote")

	game.craft.base = game.rl.parse("fire2")
	game.craft.pending = {"fire_hit": [game.rl.parse("fire1:fire_hit")],
		"burn": [game.rl.parse("poison2:poison_tick{poison_tick:[water2:wet]}")]}
	game.inventory[0] = game.rl.parse("water2")
	t.check(ring.open_for("fire_hit", 0), "picker opens on the earlier of two staged slots")
	var ordered_fee: int = game.artifacts.graft_price(1.25 * (
		game.rl.graft_fee(2) + game.rl.graft_fee(3) + game.rl.graft_fee(5)))
	t.check(ring._preview_text("wet").contains(T.t("pick_fee", {"n": ordered_fee})),
		"Mode A quote prices the additional donor in its actual slot order")
	ring.select_pick("wet")
	ring._confirm_pick()
	var mode_a_mana: float = game.mana
	t.check(game.craft_fee() == ordered_fee and game.do_craft() and game.mana == mode_a_mana - ordered_fee,
		"Mode A commit charges the quoted fee for all staged donors")
	ring.close()

	game.craft.base = game.rl.parse("fire1")
	game.inventory[0] = game.rl.parse("water4")
	t.check(ring.open_for("fire_hit", 0), "Water pressure ability is inspectable in the picker")
	ring.select_pick("decompression")
	t.check(ring.selected_pick == "decompression", "picker selects the new ability ID")
	ring._confirm_pick()
	t.check(not ring.visible and game.craft.pending.get("fire_hit", []).size() == 1
		and game.craft.pending.fire_hit[0].pick == "decompression", "selected pressure ability is staged")
	ring.close()

	# Mode C visibility in Floating Rune Inspector (RuneView), CraftGraphLayout, and Expanded Craft Graph
	const RuneView := preload("res://ui/rune_view.gd")
	const GraphLayout := preload("res://ui/craft_graph_layout.gd")
	var view_c: Dictionary = RuneView.build(game, game.rl.parse(CARRIER))
	var active_c: Array = view_c.kids.filter(func(ab): return not ab.kids.is_empty())
	t.check(active_c.size() == 2, "RuneView shows both Mode C prepared branches", str(active_c.size()))
	var view_chain: Dictionary = RuneView.build(game, game.rl.parse(CHAIN))
	var chain_ab: Array = view_chain.kids.filter(func(ab): return ab.ability == "chain")
	t.check(chain_ab.size() == 1 and chain_ab[0].kids.size() == 1 and chain_ab[0].kids[0].kids.size() == 2,
		"RuneView shows nested M-ROOT-001 carrier branches under Mode B")
	var chain_tree: Dictionary = GraphLayout.extract_tree(game, game.rl.parse(CHAIN), {})
	t.check(int(chain_tree.max_depth) >= 2 and int(chain_tree.total_nested) >= 2,
		"CraftGraphLayout expands Mode B carrier branches", str([chain_tree.max_depth, chain_tree.total_nested]))
	if hud.craft_expanded != null:
		game.craft = {"base": game.rl.parse("meteor3"), "pending": {}, "output": null, "root_replacement": source}
		game.inventory.fill(null)
		game.store.invalidate()
		hud.craft_expanded.open()
		t.check(int(hud.craft_expanded.graph_tree.active_branches) == 2 and not hud.craft_expanded._craft_btn.disabled,
			"Expanded craft graph renders staged Mode C branches and enables Craft")
		hud.craft_expanded.close()
		game.craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}
	await game.get_tree().process_frame


func _check_text(game, t) -> void:
	t.context = "crafting_v4/locale"
	var before: String = game.rl.locale_id
	for lang in ["tr", "en"]:
		if not t.check(game.rl.set_locale("res://scripts/locale/%s.json" % lang) == OK, lang + " exact locale keys and placeholders"):
			continue
		for row in OPERATORS:
			var c: Dictionary = game.rl.compile_recipe(row[0])
			var ops := _ops(game, c, row[1], 1)
			if not t.check(not ops.is_empty(), lang + " has formatter input " + str(row[1])):
				continue
			var op: Dictionary = ops[0]
			var text: String = Describe.op_text(game.rl, op)
			var description: String = game.rl.describe(c)
			var clean: bool = not text.is_empty() and text != row[1] and not text.contains("{") and not text.contains("?")
			t.check(clean and not description.contains("{") and not description.contains("?")
				and game.rl.locale_keys_used.has("templates." + row[3]),
				lang + " describes " + str(row[1]), text)
		var native: String = game.rl.picked_export_preview(game.rl.parse("water3"), "water_hit", "projectile_hit", game.rl.parse("electric1"), "electric_hit")
		t.check(native.contains(game.rl.node_label(game.rl.parse("water3"))) and not native.contains("{"),
			lang + " native preview names the donor and real grade", native)
		var c: Dictionary = game.rl.compile_recipe(CARRIER)
		t.check(game.rl.describe(c).contains("⇐") and game.rl.rune_summary(c).contains("⇐"),
			lang + " describes the effective root in full and compact text")
		var status: String = game.rl.status_name("prime")
		t.check(status == ("Hazırlık" if lang == "tr" else "Prime"), lang + " localizes prime", status)   # Duet 13 Dec: statuses capitalised
		var receiver: Dictionary = game.rl.parse("fire1")
		var fusion := Describe.craft_mode_summary(game.rl, receiver, "fire_hit", game.rl.parse("blood4"), "rupture")
		t.check(fusion.ok and str(fusion.summary).contains(game.rl._t("v4_fallback_counter")), lang + " explains counter fallback")
		var pressure := Describe.craft_mode_summary(game.rl, receiver, "fire_hit", game.rl.parse("water4"), "decompression")
		t.check(pressure.ok and game.rl.ability_desc("water", "decompression", 4).contains("35"),
			lang + " explains capped-head damage")
		var echo: String = game.rl.rune_summary("fire2{burn:[mana4:mana_echo]}")
		var cadence: String = game.rl.rune_summary("fire2{burn:[volcano5:heating_crater]}")
		t.check(not echo.contains("{") and game.rl.locale_keys_used.has("templates.op_tf_echo"), lang + " describes the fresh echo transform")
		t.check(not cadence.contains("{") and game.rl.locale_keys_used.has("templates.op_tf_cadence"), lang + " describes the cadence transform")
	game.rl.set_locale("res://scripts/locale/%s.json" % before)


func _check_combat_runtime(game, t) -> void:
	t.context = "crafting_v4/combat_runtime"
	# 1. M-ROOT-001 two-Meteor carrier on Electric Bounce executes once per bounce with both prepared branches.
	V.reset(game)
	var es: Array = V.enemies(game, 2, 6.0, 0.3, 10000.0)
	var compiled: Dictionary = game.rl.compile_recipe(CHAIN)
	var frost := _ops(game, compiled, "ExpandingRing", 2)
	var ring_keys: Array = []
	if frost.size() == 1:
		for e in es:
			ring_keys.append("-100|%s|%d" % [frost[0].uid, e.eid])
	for count in [1, 2]:
		var contacts_before: Array = ring_keys.map(func(key): return int(game.combat.counters.get(key, 0)))
		var ring_before := V.stat(game, "prop.ExpandingRing.start")
		var poison_before := V.stat(game, "status.poison")
		V.hit(game, CHAIN, es[0])
		t.check(V.stat(game, "prop.ChainTransfer.hit") == float(count), "M-ROOT-001 bounce %d" % count)
		t.check(V.stat(game, "meteor.graft.scheduled") == float(count), "M-ROOT-001 schedules one grafted MeteorFall on bounce %d" % count)
		V.advance(game, 1.5, 0.05)
		t.check(V.stat(game, "meteor.graft.impact") == float(count), "M-ROOT-001 lands one MeteorFall on bounce %d" % count)
		var ring_delta := V.stat(game, "prop.ExpandingRing.start") - ring_before
		var poison_delta := V.stat(game, "status.poison") - poison_before
		var contacts: Array = []
		for i in ring_keys.size():
			contacts.append(int(game.combat.counters.get(ring_keys[i], 0)) - contacts_before[i])
		# Frost Nova starts on every second contact per target in the area.
		t.check(contacts == [1, 1] and ring_delta == float((count - 1) * es.size()) and poison_delta == 1.0,
			"M-ROOT-001 meteor %d advances Frost Nova and applies poison" % count,
			"frost contacts=%s rings=%s poison applications=%s" % [contacts, ring_delta, poison_delta])

	# 2. K-V4-03 PrimeStatus: Mode A water2:wet applies prime (never wet) and consumes on next hit for +25%.
	V.reset(game)
	es = V.enemies(game, 1, 6.0, 0.3, 10000.0)
	var prime_recipe := "electric1{electric_hit:[water2:wet]}"
	V.hit(game, prime_recipe, es[0])
	var dmg1: float = es[0].max_hp - es[0].hp
	t.check(es[0].has("prime") and not es[0].has("wet"), "Mode A water2:wet applies prime and zero wet")
	game.now += 0.05                          # the next attack: a prime is never consumed in the instant it was applied
	V.hit(game, prime_recipe, es[0])
	var dmg2: float = (es[0].max_hp - es[0].hp) - dmg1
	t.check(V.stat(game, "prime.consume") == 1.0 and absf(dmg2 - dmg1 * 1.25) < 0.05,
		"PrimeStatus consumes on next hit for +25% damage", "dmg1=%.2f dmg2=%.2f" % [dmg1, dmg2])

	# 3. K-V4-05 ThresholdCounter: Blood G4 Rupture on non-DoT host counts per (tower, op, target) with host element.
	V.reset(game)
	es = V.enemies(game, 2, 6.0, 0.5, 10000.0)
	var rup_recipe := "water1{water_hit:[blood4:rupture]}"
	V.hit(game, rup_recipe, es[0])
	V.hit(game, rup_recipe, es[0])
	t.check(V.stat(game, "rupture") == 0.0, "ThresholdCounter does not fire before threshold 3")
	V.hit(game, rup_recipe, es[0])
	t.check(V.stat(game, "rupture") == 1.0 and V.stat(game, "threshold.counter") == 1.0
		and not es[0].has("bleed") and V.stat(game, "dmg.blood") == 0.0 and V.stat(game, "dmg.water") > 0.0,
		"ThresholdCounter bursts on 3rd hit in host element with zero bleed")
	V.hit(game, rup_recipe, es[1])
	t.check(V.stat(game, "rupture") == 1.0, "ThresholdCounter is target-isolated")

	# 4. K-V4-04 Brood Mode A OnKill emits 1 child host event without spawning helper beetles.
	V.reset(game)
	es = V.enemies(game, 2, 6.0, 0.3, 100.0)
	V.hit(game, "poison1{poison_tick:[hive2:brood]}", es[0])
	es[0].hp = 0.5
	V.advance(game, 1.0, 0.05)
	t.check(not es[0].alive and V.stat(game, "onkill.child_event") == 1.0 and es[1].has("poison")
		and V.stat(game, "unit.spawn.helper") == 0.0,
		"Brood Mode A emits a child host poison event on kill with zero beetle spawns")

	# 5. K-V4-08 Ally-only support: Guard -> castle ward, Intercept -> ward (no field), Aura -> uid-deduped, CadenceRamp -> tower speed.
	V.reset(game)
	es = V.enemies(game, 1, 6.0, 0.3, 10000.0)
	V.hit(game, "fire1{fire_hit:[golem2:stone_skin]}", es[0])
	t.check(float(game.combat.castle_ward.pct) > 0.0 and V.stat(game, "guard.castle") >= 1.0,
		"Stone Skin falls back to castle ward when no ally summon is present")
	V.hit(game, "fire1{fire_hit:[golem4:intercept]}", es[0])
	t.check(not game.combat.intercept_wards.is_empty() and game.combat.fields.is_empty() and V.stat(game, "intercept.ward") >= 1.0,
		"Intercept creates an ally defensive ward with zero slow field")
	V.hit(game, "fire1{fire_hit:[hive5:mother_hive]}", es[0])
	V.hit(game, "fire1{fire_hit:[hive5:mother_hive]}", es[0])
	t.check(game.combat.auras.size() == 1 and V.stat(game, "aura.refresh") >= 1.0,
		"Mother Hive aura dedupes and refreshes by uid")
	V.hit(game, "fire1{fire_hit:[volcano5:heating_crater]}", es[0])
	var ramps: Array = game.combat.cadence_ramps.values()
	if t.check(V.stat(game, "cadence_ramp.apply") >= 1.0 and ramps.size() == 1, "Heating Crater installs a cadence ramp"):
		var ramp: Dictionary = ramps[0]
		V.advance(game, float(ramp.step_s) + 0.05, 0.05)
		t.check(float(ramp.age) >= float(ramp.step_s) and CombatStatuses.cadence_mult(game.combat, -100) > 1.0
			and game.combat.minis.list.is_empty(), "Heating Crater ramps cadence after one step with zero Volcano spawns")

	# Both threshold counters reset their stacks, while retaining the crossing contact's identity.
	for row in [["cold", "ice", "freeze", {"threshold": 3, "freeze": 0.5, "per_hit": 1}],
			["charge", "electric", "threshold.charge", {"max": 3, "burst": 1.0}]]:
		V.reset(game)
		es = V.enemies(game, 1, 6.0, 0.3, 10000.0)
		var kind: String = row[0]
		var uid := "test." + kind
		var params: Dictionary = row[3].merged({"status": kind})
		var op := {"uid": uid, "family": "ApplyStatus", "rune": row[1], "grade": 3, "depth": 0,
			"params": params, "slots": {}}
		var ctx: Dictionary = game.combat.ctx_new(-100)
		var status_key := kind + "|" + uid
		for hit in 3:
			ctx.valid_hit_uid = "%s.%d" % [kind, hit]
			CombatStatuses.apply_status(game.combat, es[0], op, ctx)
			if hit < 2:
				t.check(V.stat(game, row[2]) == 0.0 and es[0].st[status_key].stacks == hit + 1,
					"%s counts unique contacts before crossing" % kind)
		t.check(V.stat(game, row[2]) == 1.0 and es[0].st[status_key].stacks == 0, "%s crosses and resets its counter" % kind)
		CombatStatuses.apply_status(game.combat, es[0], op, ctx)
		t.check(V.stat(game, row[2]) == 1.0 and es[0].st[status_key].stacks == 0
			and V.stat(game, "threshold.deduped") == 1.0, "%s rejects the threshold-crossing UID after reset" % kind)
	V.reset(game)
