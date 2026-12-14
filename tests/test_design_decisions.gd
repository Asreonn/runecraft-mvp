extends RefCounted

const Account := preload("res://scripts/meta/account.gd")
const Artifacts := preload("res://scripts/artifacts.gd")
const Card := preload("res://ui/card_v8.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Events := preload("res://scripts/events.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const T := preload("res://ui/i18n.gd")
const V3Artifacts := preload("res://scripts/v3_artifacts.gd")


func run(g, t) -> void:
	t.context = "design_decisions"
	g.set_process(false)
	g.set_physics_process(false)
	t.check(not g.world_rt.no_scout, "S04: large-world scout remains available")
	await _shield(g, t)
	_support_tip(g, t)

	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run.map_index = 2
	g.campaign.run.modifiers["v3_map"] = g.v3_map_modifier(2)
	g.seed_value = g.campaign.map_seed()
	g.rebuild_map()
	g.events = Events.new(g)
	g.wave_state = "build"
	g.paused = true
	t.check(g.world_rt.no_scout and g.map.get("pois", []).all(func(poi): return poi.kind != "watchtower"), "S04: run v3 has no scout or scout tower")
	var saved_unlocks: bool = g.unlocks.all_open
	g.unlocks.all_open = false
	g.unlocks.features.erase("speed5")
	g.set_speed(5.0)
	t.check(not g.unlocks.feature("speed5") and g.speed5_open() and is_equal_approx(g.speed, 5.0), "TF-06: run v3 starts 5× without a tree unlock")
	g.unlocks.all_open = saved_unlocks
	_letters(g, t)
	_test_enemy(g, t)
	_curse_card(g, t)
	_ledger(g, t)
	_booths(g, t)
	_record(t)
	t.finish()


func _test_enemy(g, t) -> void:
	var wave: int = g.camps.last_wave()
	var fortress: int = g.camps.camps.size() - 1
	var army: Dictionary = g.camps.armies(wave)[fortress]
	t.check(army.troops.count(RunV3.ELITE_ESCORT) == 2, "E03: the fortress generates two elite escorts")
	g.camps.begin_directed(wave)
	var stream: Dictionary = g.camps.streams.back()
	stream.troops = [RunV3.ELITE_ESCORT, RunV3.ELITE_ESCORT]
	stream.release = [0.0, 0.0]
	stream.gaps = [0.15, 0.15]
	stream.paid = [false, false]
	g._spawn_rank(stream, 1.0, 0.0)
	t.check(g.enemies.size() == 2 and g.enemies.all(func(e): return e.kind == "brute" and e.v3_state.get("elite", false)),
		"E03: release treats both authored guards as real elites")
	g._spawn("boss", 6.0, 0, fortress, null, wave)
	var boss = g.enemies.back()
	t.check(is_equal_approx(boss.max_hp, g.wave_hp(wave) * float(RunV3.champion("fortress").hp)),
		"E03: v3 champion HP comes from the tier-scaled table")
	var types := Enemy.get_types(g.spec)
	var contact := {"splitter": "brute", "mudling": "fast", "mudlet": "fast", "necromancer": "normal",
		"rattle": "fast", "portal": "normal", "clockwright": "normal", "piper": "normal", "armadillo": "brute", "oiler": "fast"}
	for kind in contact:
		t.check(is_equal_approx(float(types[kind].contact_dps), float(types[contact[kind]].contact_dps)),
			"E06: %s inherits contact damage from its archetype" % kind)
	for e in g.enemies: e.alive = false
	g._spawn("armadillo", 6.0, 0, fortress)
	var enemy = g.enemies.back()
	var node := Node3D.new()
	g.add_child(node)
	var golem := {"pos": enemy.global_position, "hp": 100.0, "max_hp": 100.0, "alive": true, "incoming": [], "node": node}
	g.combat.golem_defense.step(golem, 0.1, 0, 1.0)
	t.check(is_equal_approx(golem.hp, 100.0 - enemy.contact_dps * 0.1), "E06: live golem defense takes new-enemy contact damage")
	node.queue_free()

	for kind in ["mudling", "mudlet", "rattle", "splitter", "necromancer"]:
		g._spawn(kind, 8.0, 0, fortress)
		var child = g.enemies.back()
		child.alive = false
		var mana := float(g.mana)
		g.on_enemy_killed(child)
		t.check(is_equal_approx(float(g.mana) - mana, RunV3.kill_mana(g.v3_tier()) if kind in ["splitter", "necromancer"] else 0.0),
			"E11: kill mana for %s matches the parent/child rule" % kind)


func _letters(g, t) -> void:
	g.mana = 1000.0
	g.stones = 100
	g.castle_hp = 20
	var ev = g.events
	var structures = g.structures
	var unlocks = g.unlocks
	g.unlocks = preload("res://scripts/meta/faith_tree.gd").build_unlocks(Account.memory())
	var effect: Dictionary = Events.data().events.crowded_square.cards[1].effects[0]
	var actual: int = ev.card_choices("crowded_square", 1).ids.size()
	var line: String = ev.effect_lines(effect, "crowded_square", 1)[0].text
	t.check(actual == 2 and line.contains(str(actual)), "L-09: a fresh Faith tree advertises only its two eligible bodies")
	g.unlocks = unlocks
	ev.offer("crowded_square")
	t.check(structures.open_event("crowded_square"), "L-09: open body letter in shared decision panel")
	var owned_before: int = g.store.free_armory_slots()
	t.check(structures.choose(1) and g.store.free_armory_slots() == owned_before, "L-09: first confirm opens cards without granting or charging")
	var view: Dictionary = structures.decision_view()
	t.check(view.options.size() > 1 and g.hud.structure_decision.archetype == "relic",
		"L-09: body candidates use the starting-artifact choice component")
	if view.options.size() > 1:
		var picked: String = view.options[1].pick_id
		t.check(structures.choose(1) and g.armory.any(func(item): return item is Dictionary and item.get("tower") == picked),
			"L-09: second body card grants the chosen body")

	ev.offer("blood_price")
	t.check(structures.open_event("blood_price") and structures.choose(0), "L-09: letter asks which rune family to grant")
	view = structures.decision_view()
	if view.options.size() > 1:
		var picked: String = view.options.back().pick_id
		t.check(structures.choose(view.options.size() - 1) and g.inventory.any(func(item): return item is Dictionary and item.get("rune") == picked),
			"L-09: chosen rune family is delivered")
	else:
		t.check(false, "L-09: at least two open rune families")

	var artifact_ids: Array = Artifacts.data().artifacts.keys()
	var first: String = artifact_ids[0]
	var second: String = artifact_ids[1]
	g.artifacts.add(first)
	g.artifacts.add(second)
	ev.offer("offering")
	t.check(structures.open_event("offering") and structures.choose(0), "L-10: select an owned artifact as the sacrifice")
	view = structures.decision_view()
	var picks: Array = view.get("options", []).map(func(row): return row.pick_id)
	t.check(picks.has(first) and picks.has(second) and picks.size() == g.artifacts.ids().size(), "L-10: every offered sacrifice is owned")
	if picks.has(second):
		t.check(structures.choose(picks.find(second)) and g.artifacts.has(first) and not g.artifacts.has(second),
			"L-10: sacrifice consumes the selected artifact")
	if structures.is_open(): structures._close()

	var legacy := {"pending": ["armory_cache"], "ledger": []}
	ev.from_blob(JSON.parse_string(JSON.stringify(legacy)))
	t.check(ev.pending().has("armory_cache") and ev.choose("armory_cache", 0), "Legacy pending body auto-pick still resolves")
	ev.offer("tribe_envoy")
	t.check(structures.open_event("tribe_envoy") and structures.choose(0), "Open a body picker before saving")
	var offers: Array = structures.decision_view().options.map(func(row): return row.pick_id)
	var raw := JSON.stringify(g.serialize())
	var path: String = t.write_fixture("letter-choice.json", raw)
	var why: String = g.saves.check(JSON.parse_string(raw))
	t.check(g.load_game(path) and g.events.pending().has("tribe_envoy"), "Pending letters survive a game save and load", why)
	var reloaded: Array = g.structures.decision_view().get("options", [])
	t.check(reloaded.map(func(row): return row.get("pick_id")) == offers, "A saved letter picker keeps its exact candidates")
	if g.structures.is_open(): g.structures._close()


func _curse_card(g, t) -> void:
	var old := T.lang
	for language in ["tr", "en"]:
		T.load_lang(language)
		var card := Card.new()
		card.setup({"rune": "fire", "grade": 2, "curse": {"id": "dry_spring"}}, 0, "stones", false)
		g.add_child(card)
		var label: Label = card.find_child("CurseName", true, false)
		var sigil: TextureRect = card.find_child("CurseSigil", true, false)
		var rim: Panel = card.find_child("CurseRim", true, false)
		t.check(label != null and label.text == T.t("ev3_curse_dry_spring_name") and label.position.y >= card.title_label.position.y + card.title_label.size.y,
			"AE-07/TLC-04: %s curse name sits below the reward" % language)
		t.check(sigil != null and sigil.texture != null and rim != null, "AE-07/TLC-04: existing sigil and curse rim are present")
		card.queue_free()
	T.load_lang(old)


func _support_tip(g, t) -> void:
	var tower = g.place_tower(g.wb.buildable.keys().front(), 0)
	tower.configure_body("support_tracker", 1)
	tower.set_rune(g.rl.parse("fire3"))
	var old := T.lang
	T.load_lang("en")
	var tip: String = g.hud.tips.tip_for(tower.rune, tower)
	t.check(tip.contains("Nearby attackers deal") and not tip.contains(g.rl.rune_summary(tower.rune, 6)),
		"TXT-02: support rune tooltip describes the compiled buff instead of an attack")
	tower.set_support_mode("enemy")
	tip = g.hud.tips.tip_for(tower.rune, tower)
	t.check(tip.contains("Enemies take"), "TXT-02: support rune tooltip follows active mode")
	T.load_lang(old)


func _ledger(g, t) -> void:
	var ev = g.events
	var active_axes := ["next_champion_hp", "alchemy_exchange", "upgraded_rune_tower_speed", "catalogue_lines"]
	var retired: Array = []
	for event_id in Events.data().events:
		for card: Dictionary in Events.data().events[event_id].cards:
			for effect: Dictionary in card.effects:
				if effect.get("axis", "") in active_axes or effect.type == "map_element":
					retired.append(event_id)
	t.check(retired.is_empty(), "TF-04: live letter cards contain only supported ledger axes", str(retired))
	ev.from_blob({"ledger": [{"type": "curse", "params": {"axis": "catalogue_lines", "id": "thin_stock"}, "maps_left": 2}]})
	t.check(not Events.curses_data().has("thin_stock") and ev.active_curses().is_empty(), "TF-04: retired curse omitted on load")
	var effect: Dictionary = Events.data().events.pr_pilgrim.cards[0].effects[0]
	var base := V3Artifacts.castle_max_hp(g)
	t.check(ev.apply_effect(effect) and V3Artifacts.castle_max_hp(g) == base, "TLC-02: next-map HP buff is dormant")
	ev.from_blob(JSON.parse_string(JSON.stringify(ev.to_blob())))
	ev.on_map_end()
	t.check(V3Artifacts.castle_max_hp(g) == base + 2, "TLC-02: saved +2 max HP activates on next map")
	ev.on_map_end()
	t.check(V3Artifacts.castle_max_hp(g) == base, "TLC-02: +2 max HP expires after that map")


func _booths(g, t) -> void:
	var bazaar = g.merchants._bazaar_v3()
	bazaar._residents.clear()
	for type in ["tower_merchant", "rune_merchant", "priest"]:
		bazaar._residents.append(bazaar._create_merchant(type, type))
	bazaar._arrivals = ["blacksmith", "gambler"]
	bazaar.on_map_start(3)
	t.check(bazaar.visiting_merchants().size() == 4 and "gambler" in bazaar._arrivals, "ND-6: overflow waits for another map")
	var old: Dictionary = bazaar.to_blob()
	var resident: Dictionary = bazaar._create_merchant("blacksmith", "blacksmith")
	old.residents.append(resident)
	old.residents.append(bazaar._create_merchant("gambler", "gambler"))
	bazaar.from_blob(JSON.parse_string(JSON.stringify(old)))
	t.check(bazaar.visiting_merchants().size() == 4 and bazaar.to_blob().residents.size() == 5, "ND-6: old fifth resident remains owned but only four trade")
	var active: Array = bazaar.visiting_merchants().map(func(m): return m.id)
	bazaar.on_map_start(4)
	t.check(bazaar.visiting_merchants().any(func(m): return m.id not in active), "ND-6: a legacy overflow resident trades on the next map")


func _shield(g, t) -> void:
	var structure = g.structures
	t.check(structure.after_camp(5), "T05: opens a real camp reward")
	var reward: Control = g.hud.structure_decision.relic
	await t.process_frame
	var blocker: Control = reward.get_node("Blocker")
	var received: Array = []
	blocker.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed: received.append(event.position))
	var right: Control = g.hud.right_panel
	var craft_received: Array = []
	var receive_craft := func(event):
		if event is InputEventMouseButton and event.pressed: craft_received.append(event.position)
	right.gui_input.connect(receive_craft)
	var points := [blocker.get_global_transform_with_canvas() * Vector2(24, 24),
		right.get_global_transform_with_canvas() * Vector2(6, 6)]
	# The open Craft panel beside the reward retains its input (decision 21).
	for point in points:
		var move := InputEventMouseMotion.new()
		move.position = point
		t.root.push_input(move, true)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = true
		t.root.push_input(click, true)
		click.pressed = false
		t.root.push_input(click, true)
	right.gui_input.disconnect(receive_craft)
	# Duet relic screen v2: the Craft panel closes, so the shield takes both clicks; with Craft open it keeps its own
	var shield_ok: bool = (g.hud.panel_collapsed and received.size() == 2 and received[0] == Vector2(24, 24) and craft_received.is_empty()) \
		or (received == [Vector2(24, 24)] and craft_received == [Vector2(6, 6)])
	t.check(shield_ok and structure.is_open(),
		"T05: the reward shield consumes the off-panel click (Duet relic screen v2 closes the Craft panel)",
		str([points, received, craft_received]))
	structure._close()


func _record(t) -> void:
	var account = Account.memory()
	var run := {"map_index": 4, "v3": {"start_tier": 2}}
	RunV3.note_map_reached(account, run)
	run.v3.record_wave_faith = 30.0
	var replay: Dictionary = run.duplicate(true)
	t.check(is_equal_approx(RunV3.pay_record_wave(account, run), 30.0 * float(RunV3.cfg().faith.record_bonus)),
		"T08: the first cleared record wave pays the configured bonus")
	t.check(RunV3.pay_record_wave(account, replay) == 0.0, "T08: replay of earlier run state cannot repay a record")
	var lower := {"map_index": 4, "v3": {"start_tier": 1}}
	RunV3.note_map_reached(account, lower)
	t.check(not lower.v3.has("record_map"), "T08: reaching a higher-tier record does not beat it")
	lower.map_index = 5
	RunV3.note_map_reached(account, lower)
	t.check(int(lower.v3.get("record_map", 0)) == 5, "T08: surpassing the higher-tier map qualifies")
	var new_profile = Account.memory()
	RunV3.note_map_reached(new_profile, {"map_index": 2, "v3": {"start_tier": 1}})
	t.check(RunV3.faith_store(new_profile).total == 0.0 and account.data.v3.map_records != new_profile.data.v3.map_records,
		"T08: profiles carry independent record progress")
