extends RefCounted

const Account := preload("res://scripts/meta/account.gd")
const Combat := preload("res://scripts/combat.gd")
const Codec := preload("res://scripts/save_codec.gd")
const Camps := preload("res://scripts/enemy_camps.gd")
const Enemy := preload("res://scripts/enemy.gd")
const Faith := preload("res://scripts/meta/faith_tree.gd")
const Menu := preload("res://ui/meta_menu.gd")
const Propagators := preload("res://scripts/combat_propagators.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const V := preload("res://scripts/dev/vnext_validation.gd")


func run(g, t) -> void:
	_test_save_and_continue(g, t)
	_test_escort_and_curses(g, t)
	_test_abort(g, t)
	_test_breadth(g, t)
	_test_support(g, t)
	_test_faith(t)
	_test_paid_pack(g, t)
	var live = await _player_defaults(t)
	if live != null:
		_test_live_run(live, t)
	t.finish()


func _test_save_and_continue(g, t) -> void:
	var valid: Dictionary = g.serialize()
	var decoded = Codec.parse_json(JSON.stringify(valid).to_utf8_buffer())
	t.check(Codec.check(decoded, g.saves._codec_context()) == "", "T-18: save codec accepts the current payload")
	decoded.wave = -1
	t.check(Codec.check(decoded, g.saves._codec_context()) != "", "T-18: save codec rejects negative waves")
	t.check(Codec.parse_json("{".to_utf8_buffer()) == null, "T-18: malformed JSON is rejected")
	var old: Dictionary = Codec.restore_run({"version": 2, "seed": 14}, 23.5, 2)
	t.check(old.seed == 14 and old.map_index == 1 and old.modifiers.is_empty() and old.carry.mana == 23.5, "T-18: v2 run migrates with its wallet and classic flags")
	t.check(not Menu.uses_v3_transition(valid, true, false) and Menu.uses_v3_transition({"run": {"modifiers": {"run_v3": true}}}, false, false),
		"A-01: Continue uses the actual save's mode in both directions")
	t.check(Menu.uses_v3_transition(null, true, false) and not Menu.uses_v3_transition(null, true, true), "A-04: new runs and tutorial keep their own transitions")


func _test_escort_and_curses(g, t) -> void:
	var sealed := ["boss"]
	Camps._v3_apply_champion_seals(sealed, 1, "shielded", 2, {"shielded": 0})
	t.check(sealed == ["normal", "normal", "boss"], "E01: zero-cap escorts cannot block the champion")
	sealed = ["boss"]
	Camps._v3_apply_champion_seals(sealed, 2, "shielded", 1, {"shielded": 1})
	t.check(sealed == ["shielded", "boss", "shielded", "boss"], "E01: legal escorts still accompany each champion")
	var prior: Array = g.structure_run.curses.duplicate()
	g.unlocks.all_open = false
	g.unlocks.artifact_slots = 1
	g.structure_run.curses = ["dry_spring"]
	var poi: Dictionary = g.map.pois.filter(func(row): return not g.structures.poi(str(row.id)).is_empty())[0]
	g.structures._settle_curses({"mode": "receipt", "poi": str(poi.id), "lines": [], "rewards": []}, ["heavy_magic"])
	var view: Dictionary = g.structures.decision_view()
	t.check(view.options.size() == 1 and view.options[0].curse == "dry_spring", "S01: a belt full of curses offers an existing curse")
	t.check(g.structures.choose(0) and g.structure_run.curses == ["heavy_magic"] and g.structures.meta().decision.mode == "receipt",
		"S01: replacement consumes the incoming curse and reaches the receipt")
	g.structures._close()
	g.structure_run.curses = prior
	g.unlocks.all_open = true
	var cave: Dictionary = g.map.pois.filter(func(row): return row.kind == "cave")[0]
	var stash: Dictionary = g.structures.state(str(cave.id))
	stash.bag = [{"kind": "rune", "item": g.rl.parse("fire1")}, {"kind": "curse", "curse": "dry_spring"}]
	t.fill(g, true)
	var pending_curses := []
	t.check(not g.structures._carry_out(str(cave.id), pending_curses) and stash.bag.size() == 2 and pending_curses.is_empty(),
		"S02/03: a blocked carry-out preserves the bag and collects no curse")
	t.fill(g, false)
	t.check(g.structures._carry_out(str(cave.id), pending_curses) and stash.bag.is_empty() and pending_curses == ["dry_spring"],
		"S02/03: a successful carry-out delivers the bag and settles its curse once")


func _test_abort(g, t) -> void:
	var ended: Array = []
	var receive := func(event: String, row: Dictionary):
		if event == "intro_finished": ended.append({"group": row.group, "id": row.id})
	g.runlog.event_added.connect(receive)
	g.intros.active = {"group": "enemies", "id": "normal"}
	g.intros._abort()
	g.intros._abort()
	g.runlog.event_added.disconnect(receive)
	t.check(ended == [{"group": "enemies", "id": "normal"}] and not g.intros.holding(), "TX-06: abort emits exactly one tutorial completion event")
	var tag := Control.new()
	g.add_child(tag)
	g.intros.tags["cave"] = tag
	g.intros.cancel_all()
	t.check(g.intros.tags.is_empty() and tag.is_queued_for_deletion(), "TX-07: map cancellation clears structure tags")


func _test_breadth(g, t) -> void:
	var actors := V.enemies(g, 2, 6.0, 0.3, 1e5)
	var calls := []
	Combat.register_payload("ReviewOrder", func(_cb, target, op, _ctx, _pos): calls.append([op.uid, target.eid]))
	var carried := {"uid": "carry", "family": "ReviewOrder", "params": {}, "slots": {}}
	var nested := {"uid": "nested", "family": "ReviewOrder", "params": {}, "slots": {}}
	var pending := []
	for target in actors:
		Propagators.transfer(g.combat, pending, [carried], [nested], target, g.combat.ctx_new(-100))
	Propagators.run_deferred(g.combat, pending)
	Combat.unregister_payload("ReviewOrder")
	t.check(calls.map(func(row): return row[0]) == ["carry", "carry", "nested", "nested"], "crafting S01: all carried payloads settle before nested events", str(calls))
	V.reset(g)


func _test_support(g, t) -> void:
	var tower = t.build(g)
	if tower == null: return
	var sr = g.combat.support
	sr.active = true
	var actors := V.enemies(g, 2, 6.0, 0.3, 1e5)
	var host: Dictionary = g.rl.compile_recipe("poison1").ops.filter(func(op): return op.family == "ApplyStatus")[0]
	var source := {"tid": 901, "support_program": {"branches": [
		{"depth": 0, "parent": -1, "ally": {"kind": "status_patch", "status": "poison", "patch": {"heal_supp": 0.1, "contagion_n": 1}}}
	]}}
	sr._apply_ally(source, tower, 1.0, {"hp_below": 0.4})
	actors[1].hp *= 0.3
	for actor in actors:
		g.combat.apply_status(actor, host, g.combat.ctx_new(tower.tid))
	var full: Dictionary = V.dot(actors[0], "poison")
	var low: Dictionary = V.dot(actors[1], "poison")
	var heal := preload("res://scripts/enemy_support.gd")
	t.check(not full.has("support_params") and int(low.get("support_params", {}).get("contagion_n", 0)) == 1,
		"BUG-02/03: threshold-only contagion is retained by the applied DoT")
	t.check(heal.heal_suppression(actors[1]) > heal.heal_suppression(actors[0]), "BUG-02: applied heal suppression reaches the heal reader")
	tower.set_rune(g.rl.parse("fire1"))
	var bodies := preload("res://scripts/bodies.gd")
	var period: float = bodies.period(tower, actors[1])
	var speed_source := {"tid": 902, "support_program": {"branches": [
		{"depth": 0, "parent": -1, "ally": {"kind": "speed", "pct": 0.2}}
	]}}
	sr._apply_ally(speed_source, tower, 1.0, {"hp_below": 0.4})
	t.check(is_equal_approx(bodies.period(tower, actors[0]), period) and bodies.period(tower, actors[1]) < period,
		"BUG-01/03: the body attack clock sees threshold speed only on an eligible target")
	var before: float = g.combat.control_dur(actors[0], 0.4)
	actors[1].sup_control = 0.25
	t.check(g.combat.control_dur(actors[1], 0.4) > before, "BUG-08: the shared control gate applies enemy-mode support")
	V.reset(g)


func _test_faith(t) -> void:
	var path := "res://tests/artifacts/review-faith-account.json"
	var acc = Account.memory()
	acc.path = path
	var run := {"run_id": "review-progress", "kills": 0}
	t.check(RunV3.claim_faith_kill(acc, run), "RUN-02: first kill can pay Faith")
	RunV3.earn_faith(acc, 2.5)
	t.check(acc.faith_dirty, "F05: earning Faith marks the account dirty")
	acc.flush_faith()
	var reopened = Account.open(path)
	t.check(float(RunV3.faith_store(reopened).faith) == 2.5 and not acc.faith_dirty, "F05: safe point persists Faith to disk")
	t.check(not RunV3.claim_faith_kill(reopened, run), "RUN-02: replaying an older save does not repay the kill")
	run.kills = 1
	t.check(RunV3.claim_faith_kill(reopened, run), "RUN-02: progress beyond the saved record pays again")
	var start = Faith.build_unlocks(acc)
	Faith.state(acc).ranks = {"CRAFT_R3": 1, "TW_MARK_M2": 1}
	var earned = Faith.build_unlocks(acc)
	t.check(start.body_grade_cap() == 2 and earned.body_grade_cap() == 3, "F03: CRAFT_R3 unlocks body G3")
	t.check(not start.body_open("executioner", "legendary") and earned.body_open("executioner", "legendary"),
		"F02: legendary body is only open after its mechanic")


func _test_paid_pack(g, t) -> void:
	t.fill_armory(g, false)
	g.merchants.pending = {"options": [{"tower": "hunter", "grade": 1}, {"tower": "sentinel", "grade": 1}], "kept": 2, "paid": 11}
	t.check(g.merchants.confirm_pack([0, 1]), "BUG-05: paid pack uses the normal confirmation")
	var bodies: Array = g.armory.filter(func(row): return row is Dictionary)
	t.check(bodies.size() == 2 and int(bodies[0].paid) + int(bodies[1].paid) == 11, "BUG-05: body cost basis conserves the paid stake")


func _player_defaults(t):
	t.fresh_run_v3 = true
	t.fresh_roads = true
	t.fresh_layout_v2 = true
	t.fresh_layout_v3 = true
	t.fresh_layout_v4 = true
	t.fresh_layout_v5 = true
	t.fresh_structure_spread = true
	t.fresh_crit = true
	t.fresh_supporters = true
	t.fresh_compact_world = true
	t.fresh_all_unlocked = false
	t.fresh_merchants_v2 = true
	t.fresh_meta_rewards = true
	t.fresh_loop_v2 = true
	var g = await t.fresh_game(true)
	t.fresh_run_v3 = false
	t.fresh_roads = false
	t.fresh_layout_v2 = false
	t.fresh_layout_v3 = false
	t.fresh_layout_v4 = false
	t.fresh_layout_v5 = false
	t.fresh_structure_spread = false
	t.fresh_crit = false
	t.fresh_supporters = false
	t.fresh_compact_world = false
	t.fresh_all_unlocked = true
	t.fresh_merchants_v2 = false
	t.fresh_meta_rewards = false
	t.fresh_loop_v2 = false
	return g


func _test_live_run(g, t) -> void:
	t.check(RunV3.active(g) and g.camps.roads_v1 and g.crit_on and g.merchants.v2 and g.map.has("v3"),
		"T-05: default player-mode features initialize together")
	if not RunV3.active(g): return
	g.account = Account.memory()
	if g.structures.is_open(): g.structures.choose(0)
	g.v3_state()["start_tier"] = 2
	t.check(is_equal_approx(g.wave_clear_reward(2), RunV3.wave_clear_mana(2, g.v3_tier())), "AE-01: live clear uses the current v3 tier")
	g._spawn("normal", -1.0, 99, 0, null, 1)
	g._spawn("normal", -1.0, 99, 0, null, 2)
	var a = g.enemies[-2]
	var b = g.enemies[-1]
	var kind: Dictionary = Enemy.get_types(g.spec).normal
	var hp_a := float(Enemy.scaled_stats(kind, g.wave_hp(1), g.spec, 1, 1).hp)
	var hp_b := float(Enemy.scaled_stats(kind, g.wave_hp(2), g.spec, 2, 1).hp)
	var elite_scale := float(RunV3.cfg().wave.elite.hp)
	t.check(is_equal_approx(a.max_hp, hp_a * elite_scale) and is_equal_approx(b.max_hp, hp_b * elite_scale)
		and a.get_meta("spawn_wave") == 1 and b.get_meta("spawn_wave") == 2,
		"E02: W1/W2 actors keep different spawn scaling and independent elite quotas", str([a.max_hp, b.max_hp, hp_a, hp_b]))
	var m: float = g.mana
	g.on_enemy_killed(a)
	t.check(is_equal_approx(g.mana - m, RunV3.kill_mana(g.v3_tier())), "AE-01: live kill payout reads run_v3.json")
	var boss_tier: int = g.v3_tier()
	t.check(a.armor > RunV3.armor_add(boss_tier), "E04: live enemy receives tier armor")
	g._spawn("boss", -1.0, 99, 0, null, 1)
	var boss = g.enemies.back()
	var enemy_info := preload("res://scripts/enemy_info.gd")
	t.check(is_equal_approx(float(enemy_info.info("boss", g, 0).stats.hp), boss.max_hp),
		"TX-05: champion preview matches the spawned camp champion")
	t.check(is_equal_approx(float(enemy_info.info("normal", g, 0, a).stats.hp), a.max_hp),
		"E10: inspected elite shows its actual HP")
	g.spawn_enemy_v3("rattle", a, a.s, 1, a.max_hp)
	t.check(not g.enemies.back().v3_state.get("elite", false), "E12: generated offspring never spend the elite quota")
	V.reset(g)
	var nearby := V.enemies(g, 3, 6.0, 0.3, 1e5)
	Faith.state(g.account).ranks = {"POISON_N1": 1}
	g.sync_build()
	var poison: Dictionary = g.rl.compile_recipe("poison1").ops.filter(func(op): return op.family == "ApplyStatus")[0]
	g.combat.apply_status(nearby[0], poison, g.combat.ctx_new(-101), 2)
	g.combat.deal(nearby[0], 1e7, "fire", g.combat.ctx_new(-102))
	t.check(nearby[1].has("poison") and nearby[2].has("poison"), "F01: a v3 plague spreads to two live targets without a legacy build")
	g.v3_state()["seal_mods"] = ["bazaar_closed"]
	t.check(not g.bazaar_closed() and is_equal_approx(g.merchants._bazaar_v3()._shop_price_mult(), 1.6),
		"seals v2: an old 'Closed Bazaar' save keeps the bazaar open at ×1.6 prices")
	g.v3_state()["seal_mods"] = []
	var seal_count: int = g.v3_seal_offers().size()
	g.events.apply_effect({"type": "seal_preview", "extra_choices": 1}, "test")
	t.check(g.v3_seal_offers().size() == seal_count + 1, "L-04: an extra seal is present in the generated choices")
	var decision_save: Dictionary = g.serialize()
	decision_save.world.content._structures.decision = {"mode": "event", "event": "thief"}
	t.check(g.saves.check(decision_save) == "", "S06: a v3 letter decision passes the live save validator", g.saves.check(decision_save))
	decision_save.camps.states = []
	t.check(g.saves.check(decision_save) == "damaged director camps", "RUN-20: v3 saves reject a damaged camp roster")
	var old_max: int = g.castle_max
	g.events.apply_effect({"type": "castle_max_hp_run", "delta": 3}, "test")
	g.artifacts._sync_castle()
	t.check(g.castle_max == old_max + 3, "L-05: artifact castle sync preserves letter HP")
	g.events.offer("thief")
	t.check(g.structures.open_event("thief") and g.structures.choose(0), "L-01: resolve a letter through the decision panel")
	var offer: Dictionary = g.structures.meta().decision
	if t.check(offer.get("mode") == "artifact" and not offer.ids.is_empty(), "L-01: letter remains open as an artifact selection"):
		var id := str(offer.ids[0])
		t.check(g.structures.choose(0) and g.artifacts.has(id), "L-01: picking the artifact adds it to the belt")
