extends RefCounted
## Run v3 castle events engine tests (docs/design/run_v3/EVENTS.md, BALANCE.md §6).
const Events := preload("res://scripts/events.gd")
const T := preload("res://ui/i18n.gd")


func _fresh_events(g) -> Events:
	if g.campaign != null and g.campaign.run is Dictionary:
		g.campaign.run["v3"] = {"ledger": []}
	g.wave_state = "build"
	return Events.new(g)


func run(g, t) -> void:
	t.context = "events_v3"
	var old_lang: String = T.lang if not T.lang.is_empty() else "en"

	_test_catalog_and_locale(t)
	_test_schedule_and_arrival(g, t)
	_test_preparation_gate(g, t)
	_test_costs_and_effects(g, t)
	_test_ledger_lifecycle(g, t)
	_test_conditions_and_weighting(g, t)
	_test_expire_all(g, t)
	_test_no_repeat(g, t)
	_test_blob_roundtrip(g, t)
	_test_gamble_view_and_replay(g, t)

	T.load_lang(old_lang)
	t.finish()


func _test_catalog_and_locale(t) -> void:
	var d := Events.data()
	var events: Dictionary = d.get("events", {})
	var curses: Dictionary = d.get("curses", {})
	var random_n := 0
	var stage_n := 0
	for eid in events:
		if bool(events[eid].get("stage", false)): stage_n += 1
		elif float(events[eid].get("weight", 1.0)) > 0.0: random_n += 1
	# 26 live v3 events + 14 profession events; the category letter is explicitly offered.
	t.check(random_n == 40 and stage_n == 5, "catalog has 40 random events + 5 follow-up stages", "random=%d stages=%d" % [random_n, stage_n])
	t.check(curses.size() == 7, "curse table has 7 live curses", "got %d" % curses.size())
	for cid in curses:
		t.check(int(curses[cid].get("maps", 0)) == 2, "curse %s lasts 2 maps" % cid)
	for eid in events:
		var ev: Dictionary = events[eid]
		var cards: Array = ev.get("cards", [])
		t.check(cards.size() >= (2 if float(ev.get("weight", 1.0)) > 0.0 else 1), "event %s has actionable cards" % eid)
		var has_ignore := false
		for c in cards:
			if bool((c as Dictionary).get("ignore", false)):
				has_ignore = true
				break
		t.check(not has_ignore, "event %s has no ignore card (v2: closing postpones)" % eid)
		t.check(ev.has("story_key"), "event %s has a story" % eid)
	for lang in ["tr", "en"]:
		T.load_lang(lang)
		for eid in events:
			var ev: Dictionary = events[eid]
			var tk := str(ev.get("title_key", ""))
			var lk := str(ev.get("line_key", ""))
			t.check(T.has(tk) and T.t(tk) != tk and not T.t(tk).is_empty(), "%s has title for %s" % [lang, eid])
			t.check(T.has(lk) and T.t(lk) != lk and not T.t(lk).is_empty(), "%s has line for %s" % [lang, eid])
			for i in (ev.get("cards", []) as Array).size():
				var ck := str(ev.cards[i].get("label_key", ""))
				t.check(T.has(ck) and T.t(ck) != ck, "%s has card label %s" % [lang, ck])
		for cid in curses:
			var nk := str(curses[cid].get("name_key", ""))
			var ek := str(curses[cid].get("effect_key", ""))
			t.check(T.has(nk) and T.t(nk) != nk, "%s has curse name %s" % [lang, cid])
			t.check(T.has(ek) and T.t(ek) != ek, "%s has curse effect %s" % [lang, cid])


func _test_schedule_and_arrival(g, t) -> void:
	var ev := _fresh_events(g)
	var boss_w := ev.schedule("boss", 2, 12345)
	t.check(boss_w == [3], "boss map schedules wave 3 only", "got %s" % str(boss_w))
	var w3_hits := 0
	var all_have_w2 := true
	for s in range(1, 101):
		var nw := ev.schedule("normal", 1, s * 7919)
		if 2 not in nw:
			all_have_w2 = false
		if 3 in nw:
			w3_hits += 1
	t.check(all_have_w2, "normal map always schedules wave 2")
	t.check(w3_hits >= 40 and w3_hits <= 80, "normal map schedules wave 3 ~60% of seeds", "got %d/100" % w3_hits)
	var det_a := ev.schedule("normal", 1, 424242)
	var det_b := ev.schedule("normal", 1, 424242)
	t.check(det_a == det_b, "schedule is deterministic for same inputs")

	# Pick a seed where normal map triggers both W2 and W3.
	var double_seed := 1
	for s in range(1, 200):
		if ev.schedule("normal", 1, s) == [2, 3]:
			double_seed = s
			break
	ev = _fresh_events(g)
	var sched := ev.schedule("normal", 1, double_seed)
	t.check(sched == [2, 3], "found normal seed with W2 and W3")
	ev.on_wave_cleared(1)
	t.check(ev.pending().is_empty(), "wave 1 does not spawn event")
	ev.on_wave_cleared(2)
	t.check(ev.pending().size() == 1, "wave 2 spawns 1 pending event")
	ev.on_wave_cleared(2)
	t.check(ev.pending().size() == 1, "repeating wave 2 does not duplicate event")
	ev.on_wave_cleared(3)
	t.check(ev.pending().size() == 2, "wave 3 spawns 2nd pending event")
	t.check(ev.pending()[0] != ev.pending()[1], "wave 2 and wave 3 events are distinct")


func _test_preparation_gate(g, t) -> void:
	var ev := _fresh_events(g)
	g.mana = 500.0
	g.wave_state = "fighting"
	t.check(not ev.can_open(), "cannot open event during fighting")
	var v := ev.view("festival")
	t.check(v.cards[0].disabled == true and not str(v.cards[0].reason).is_empty(), "view disables cards outside build phase")
	var ok := ev.choose("festival", 0)
	t.check(not ok and g.mana == 500.0, "choose fails atomically during fighting")
	g.wave_state = "build"
	t.check(ev.can_open(), "can open event during build")
	t.check(ev.choose("festival", 0) and g.mana == 450.0, "choose succeeds during build")


func _test_costs_and_effects(g, t) -> void:
	var ev := _fresh_events(g)
	t.fill(g, false)
	t.fill_armory(g, false)
	g.mana = 10.0
	g.stones = 2
	g.castle_hp = 20
	g.castle_max = 20

	# Unaffordable mana / stones costs fail atomically.
	t.check(not ev.choose("festival", 0), "mana cost blocks when insufficient")
	t.check(g.mana == 10.0, "mana unchanged on failed choose")
	t.check(not ev.choose("stonemasons", 0), "stones cost blocks when insufficient")
	t.check(g.stones == 2, "stones unchanged on failed choose")

	# Top up wallet for full effect testing.
	g.mana = 1000.0
	g.stones = 200

	# 1. mana cost + merchant_visit (v4: the castle has no lines; a visitor comes instead)
	g.campaign.run.modifiers["run_v3"] = true
	t.check(ev.choose("market_fire", 0), "market_fire merchant_visit succeeds")
	t.check(g.mana == 960.0 and not g.merchants.v3_to_blob().arrivals.is_empty(), "market_fire spent 40 mana and queued a real visitor")

	# 2. stones cost + pack
	t.check(ev.choose("smuggler", 0), "smuggler mega pack succeeds")
	t.check(g.stones == 188, "smuggler spent 12 stones")
	var shelf: Array = g.merchants.v3_showcase()
	t.check(shelf.size() == 1 and shelf[0].size == "mega" and shelf[0].price == 0, "paid letter delivers a claimable mega chest at no second cost")
	var opened: Dictionary = g.merchants.v3_buy_showcase(0)
	t.check(bool(opened.get("ok", false)) and g.stones == 188 and not g.merchants.pending.is_empty(), "letter chest opens through the normal pack escrow")
	g.merchants.confirm_pack([])
	g.campaign.run.modifiers.erase("run_v3")

	# 3. catalogue_capacity
	t.check(ev.choose("guild_offer", 0), "guild_offer succeeds")
	var caps := ev.ledger_take("resident_capacity")
	t.check(caps.size() == 1 and int(caps[0].params.delta) == 1, "resident_capacity +1 recorded")

	# 4. stones effect + castle_hp temp_max
	var st_before: int = g.stones
	t.check(ev.choose("refugees", 1), "refugees stones reward succeeds")
	t.check(g.stones == st_before + 4, "refugees added 4 stones")

	ev = _fresh_events(g)
	g.castle_hp = 20
	g.castle_max = 20
	t.check(ev.choose("wall_repair", 0), "wall_repair temp_max succeeds")
	t.check(g.castle_hp == 25 and g.castle_max == 25, "wall_repair raised hp and temp max to 25")
	ev.on_map_end()
	t.check(g.castle_max == 20 and g.castle_hp == 20, "temp_max reverted on map end")

	# 5. castle_hp plain heal (prayer card 1)
	g.castle_hp = 15
	g.castle_max = 20
	t.check(ev.choose("prayer", 1), "prayer +2 castle hp succeeds")
	t.check(g.castle_hp == 17, "prayer healed 2 castle hp")

	# 6. castle_max_hp_run (+3 and -4)
	t.check(ev.choose("stonemasons", 0), "stonemasons +3 max hp succeeds")
	t.check(g.castle_max == 23 and g.castle_hp == 20, "stonemasons raised max hp and hp by 3")
	t.check(ev.choose("blood_rite", 0), "blood_rite -4 max hp + epic offer succeeds")
	t.check(g.castle_max == 19, "blood_rite lowered max hp by 4")
	var max_entries := ev.ledger_take("castle_max_hp_run")
	t.check(max_entries.size() == 2 and int(max_entries[0].maps_left) == -1, "castle_max_hp_run stored permanently in ledger")

	# 7. artifact_offer + offer_requested signal
	var offered_seen: Array = []
	var cb := func(ids: Array, _src: String): offered_seen.append_array(ids)
	g.artifacts.offer_requested.connect(cb)
	t.check(ev.choose("thief", 0), "thief common artifact offer succeeds")
	g.artifacts.offer_requested.disconnect(cb)
	var art_offers := ev.ledger_take("artifact_offer")
	t.check(art_offers.size() >= 1 and not offered_seen.is_empty(), "artifact_offer wrote to ledger and emitted offer_requested")

	# 8. artifact_sacrifice cost (offering)
	for aid in g.artifacts.ids():
		g.artifacts.remove(str(aid))
	t.check(not ev.choose("offering", 0), "offering blocked with no owned artifact")
	var seed_aid := str(g.artifacts.known_ids()[0])
	t.check(g.artifacts.add(seed_aid), "seeded artifact for sacrifice")
	t.check(ev.choose("offering", 0, {"artifact_id": seed_aid}), "offering sacrifices chosen artifact")
	t.check(not g.artifacts.has(seed_aid), "sacrificed artifact removed")

	# 9. artifact_swap effect
	var swap_aid := str(g.artifacts.known_ids()[1])
	t.check(g.artifacts.add(swap_aid), "seeded artifact for swap")
	t.check(ev.apply_effect({"type": "artifact_swap", "rarities": ["common", "rare"]}, "test_swap", {"artifact_id": swap_aid}), "artifact_swap succeeds")
	t.check(not g.artifacts.has(swap_aid) and not g.artifacts.ids().is_empty(), "artifact_swap replaced old artifact")

	# 10. rune effect (open G3 via blood_price with castle_hp cost)
	t.fill(g, false)
	g.castle_hp = 3
	t.check(not ev.choose("blood_price", 0), "castle_hp cost blocks when hp <= cost")
	g.castle_hp = 10
	t.check(ev.choose("blood_price", 0, {"rune_family": "fire"}), "blood_price gives G3 rune and costs 3 hp")
	t.check(g.castle_hp == 7, "blood_price deducted 3 castle hp")
	t.check(g.inventory[0] is Dictionary and str(g.inventory[0].rune) == "fire" and int(g.inventory[0].grade) == 3, "blood_price placed fire G3 rune in inventory")

	# 11. rune curated (rune_master) and rune upgrade (unstable_rune)
	var free_before: int = g.store.free_slots()
	t.check(ev.choose("rune_master", 0), "rune_master curated recipe succeeds")
	t.check(g.store.free_slots() == free_before - 1, "rune_master placed curated rune into inventory")
	g.inventory[0] = {"rune": "fire", "grade": 1, "grafts": {}}
	t.check(ev.choose("unstable_rune", 0, {"inv_slot": 0}), "unstable_rune upgrades rune")
	t.check(int(g.inventory[0].grade) == 2, "unstable_rune raised rune grade from 1 to 2")
	t.check(is_equal_approx(ev.ledger_mult("upgraded_rune_tower_speed"), 1.0), "unstable_rune applies only its live effects")

	# 12. body effect (armory_cache G2 attacker + tribe_envoy)
	t.fill_armory(g, false)
	var arm_before: int = g.store.free_armory_slots()
	t.check(ev.choose("armory_cache", 0), "armory_cache gives G2 attacker body")
	t.check(g.store.free_armory_slots() == arm_before - 1, "body added to armory")
	var placed_body: Dictionary = g.armory[0]
	t.check(int(placed_body.grade) == 2 and preload("res://scripts/bodies.gd").role(str(placed_body.tower)) == "attacker", "armory_cache body is G2 attacker")

	# 13. remaining ledger effects: map_buff, seal_preview, faith, graft_coupon, wave_preview, map_element, mana + next_map_mult cost
	ev = _fresh_events(g)
	g.mana = 500.0
	g.stones = 50
	t.check(ev.choose("festival", 0), "festival map_buff")
	t.check(is_equal_approx(ev.ledger_mult("kill_mana"), 1.3), "ledger_mult returns 1.3 for kill_mana")
	t.check(ev.choose("prophecy", 0), "prophecy seal_preview + faith")
	var seals := ev.ledger_take("seal_preview")
	t.check(seals.size() == 1 and int(seals[0].params.extra_choices) == 1, "seal_preview taken from ledger")
	t.check(ev.choose("prayer", 0), "prayer faith mult")
	t.check(is_equal_approx(ev.ledger_mult("faith_gain"), 1.2), "prayer faith_gain mult active on current map")
	t.check(ev.choose("sacred_flame", 0), "sacred_flame graft_coupon")
	t.check(ev.ledger_take("graft_coupon").size() == 1, "graft_coupon recorded")
	t.check(ev.choose("scout_report", 0), "scout_report wave_preview")
	t.check(ev.ledger_take("wave_preview").size() == 1, "wave_preview recorded")
	t.check(ev.choose("crystal_vein", 0), "a legacy crystal_vein letter still delivers its sale")
	t.check(ev.ledger_take("map_element").is_empty(), "retired map_element is not recorded")
	var mana_before: float = g.mana
	t.check(ev.choose("loan", 0), "loan grants +120 mana and deferred cost")
	t.check(g.mana == mana_before + 120.0, "loan granted 120 mana")
	var loan_t: Array = ev.timers()
	t.check(loan_t.size() == 1 and str(loan_t[0].kind) == "delayed" and int(loan_t[0].waves_left) == 3, "loan repayment waits 3 waves")
	var mana_mid: float = g.mana
	ev.on_wave_cleared(90)
	ev.on_wave_cleared(91)
	t.check(g.mana == mana_mid, "loan not due after 2 waves")
	ev.on_wave_cleared(92)
	t.check(is_equal_approx(g.mana, maxf(0.0, mana_mid - 150.0)), "loan repaid 150 mana on the 3rd wave", "mana=%s" % g.mana)
	t.check(ev.timers().is_empty(), "loan timer consumed")

	# 14. curse (visible in view, maps_left=2) + curse_remove (purification)
	ev = _fresh_events(g)
	g.mana = 200.0
	var cv := ev.view("cursed_treasure")
	var shown_curse_id := str(cv.cards[0].effects[1].id)
	t.check(Events.curses_data().has(shown_curse_id), "cursed_treasure view resolves concrete visible curse")
	t.check(ev.choose("cursed_treasure", 0), "cursed_treasure applies curse")
	var cur := ev.active_curses()
	t.check(cur.size() == 1 and str(cur[0].params.id) == shown_curse_id and int(cur[0].maps_left) == 2,
		"curse applied matches visible id with maps_left == 2")
	t.check(ev.choose("purification", 0), "purification removes active curse")
	t.check(ev.active_curses().is_empty(), "curse removed by purification")


func _test_ledger_lifecycle(g, t) -> void:
	var ev := _fresh_events(g)
	g.mana = 500.0
	t.check(ev.choose("festival", 0), "festival map_buff active on map 1")
	t.check(ev.choose("market_fire", 2), "market_fire 'let the looters be' adds next_map_mult mana_gain 0.9")
	t.check(ev.apply_effect({"type": "curse", "id": "dry_spring", "maps": 2}, "test_curse"), "dry_spring curse applied")

	# Map 1: festival active (1.3), dry_spring active (0.8), market_fire dormant (1.0)
	t.check(is_equal_approx(ev.ledger_mult("kill_mana"), 1.3), "map 1 kill_mana is 1.3")
	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 0.8), "map 1 curse wave_clear_mana is 0.8")
	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 1.0), "map 1 next_map_mult mana_gain is dormant")

	# End Map 1 -> Map 2
	ev.on_map_end()
	t.check(is_equal_approx(ev.ledger_mult("kill_mana"), 1.0), "map 2 festival expired")
	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 0.8), "map 2 curse still active (maps_left=1)")
	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 0.9), "map 2 next_map_mult mana_gain now 0.9")

	# End Map 2 -> Map 3
	ev.on_map_end()
	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 1.0), "map 3 curse expired after 2 maps")
	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 1.0), "map 3 next_map_mult expired")


func _test_conditions_and_weighting(g, t) -> void:
	var ev := _fresh_events(g)
	g.campaign.run["map_index"] = 1
	g.campaign.run["v3"]["biome"] = 2
	g.campaign.run["v3"]["map_kind"] = "boss"
	g.campaign.run["v3"]["seal_add"] = 2
	g.campaign.run["v3"]["start_tier"] = 1
	g.castle_hp = 12
	g.mana = 75.0
	g.stones = 10

	t.check(ev.conditions_met({"biome": 2}) and not ev.conditions_met({"biome": 1}), "biome condition")
	t.check(ev.conditions_met({"biome": [1, 2]}) and not ev.conditions_met({"biome": [1, 3]}), "biome array condition")
	t.check(ev.conditions_met({"map_kind": "boss"}) and not ev.conditions_met({"map_kind": "normal"}), "map_kind condition")
	t.check(ev.conditions_met({"castle_hp_below": 15}) and not ev.conditions_met({"castle_hp_below": 12}), "castle_hp_below condition")
	t.check(ev.conditions_met({"mana_at_least": 75}) and not ev.conditions_met({"mana_at_least": 76}), "mana_at_least condition")
	t.check(ev.conditions_met({"stones_at_least": 10}) and not ev.conditions_met({"stones_at_least": 11}), "stones_at_least condition")
	t.check(ev.conditions_met({"tier_at_least": 4}) and not ev.conditions_met({"tier_at_least": 5}), "tier_at_least condition")

	# has_family condition
	var old_all: bool = g.unlocks.all_open
	var old_fams: Array = g.unlocks.rune_families.duplicate()
	g.unlocks.all_open = false
	g.unlocks.rune_families = ["water"]
	t.check(ev.conditions_met({"has_family": "water"}) and not ev.conditions_met({"has_family": "fire"}), "has_family condition")
	var sf_view := ev.view("sacred_flame")
	t.check(sf_view.cards[0].disabled == true, "sacred_flame card 0 disabled when fire locked")

	# Event group gating: temple/mine/blood locked when all_open is false and no flags set.
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001
	var drawn_locked: Array = []
	while true:
		var eid := ev.pick(rng)
		if eid.is_empty():
			break
		drawn_locked.append(eid)
	var gated_groups := ["temple", "mine", "blood"]
	var any_gated := false
	for eid in drawn_locked:
		if str(Events.data().events[eid].group) in gated_groups:
			any_gated = true
	t.check(not any_gated and drawn_locked.size() == 16, "locked groups and retired letters excluded", "got %d" % drawn_locked.size())

	# has_artifact_axis condition
	g.campaign.run["v3"]["artifact_axes"] = ["tick"]
	t.check(ev.conditions_met({"has_artifact_axis": "tick"}) and not ev.conditions_met({"has_artifact_axis": "summon"}), "has_artifact_axis condition")

	# has_curse condition on purification
	t.check(not ev.conditions_met({"has_curse": true}), "has_curse false when uncursed")
	ev.apply_effect({"type": "curse", "id": "greed", "maps": 2}, "cond_test")
	t.check(ev.conditions_met({"has_curse": true}), "has_curse true when cursed")

	# x2 build-fit weighting: owning a fire rune makes sacred_flame (~2x) more likely than neutral prayer.
	g.unlocks.all_open = true
	g.campaign.run["v3"].erase("artifact_axes")
	for aid in g.artifacts.ids():
		g.artifacts.remove(str(aid))
	t.fill(g, false)
	g.inventory[0] = {"rune": "fire", "grade": 1, "grafts": {}}
	var sf_hits := 0
	var pr_hits := 0
	var sample_rng := RandomNumberGenerator.new()
	sample_rng.seed = 20261207
	for _i in 600:
		var ev_w := _fresh_events(g)
		var picked := ev_w.pick(sample_rng)
		if picked == "sacred_flame":
			sf_hits += 1
		elif picked == "prayer":
			pr_hits += 1
	t.check(sf_hits > pr_hits, "build-fit x2 weighting favors fire-aligned sacred_flame over unaligned prayer",
		"sacred_flame=%d prayer=%d" % [sf_hits, pr_hits])

	# Restore unlocks
	g.unlocks.all_open = old_all
	g.unlocks.rune_families = old_fams
	g.campaign.run["v3"].erase("biome")
	g.campaign.run["v3"].erase("map_kind")
	g.campaign.run["v3"].erase("tier")
	g.campaign.run["v3"].erase("artifact_axes")


func _test_expire_all(g, t) -> void:
	var ev := _fresh_events(g)
	g.castle_hp = 20
	g.castle_max = 20
	# Queue wall_repair (ignore: -2 hp) and market_fire (ignore: next_map_mult mana_gain 0.9) via blob
	ev.from_blob({"pending": ["wall_repair", "market_fire"], "seen": ["wall_repair", "market_fire"], "resolved": [], "ledger": []})
	# Even outside build phase (e.g. resolve at map end), expire_all must apply ignore cards.
	g.wave_state = "resolve"
	ev.expire_all()
	g.wave_state = "build"
	t.check(ev.pending().is_empty(), "expire_all clears pending list")
	t.check(g.castle_hp == 18, "expire_all applied wall_repair silence (-2 hp)", "hp=%d" % g.castle_hp)
	ev.on_map_end()
	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 0.9), "expire_all applied market_fire silence (next map mana 0.9)")
	_test_v2_followup_and_view(g, t)


func _test_no_repeat(g, t) -> void:
	var ev := _fresh_events(g)
	# Grant a curse so purification is also eligible (all 30 events eligible when all_open is true).
	ev.apply_effect({"type": "curse", "id": "greed", "maps": 2}, "norepeat_seed")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	var seen := {}
	var dup := false
	while true:
		var eid := ev.pick(rng)
		if eid.is_empty():
			break
		if seen.has(eid):
			dup = true
		seen[eid] = true
	t.check(not dup, "pick never repeats an event within a run")
	t.check(seen.size() == 26, "all 26 live events reachable with no repeats", "got %d" % seen.size())
	t.check(ev.pick(rng) == "", "pick returns empty string once pool is exhausted")


func _test_blob_roundtrip(g, t) -> void:
	var ev := _fresh_events(g)
	g.mana = 500.0
	ev.schedule("normal", 1, 777)
	ev.on_wave_cleared(2)
	var p1 := ev.pending()
	t.check(p1.size() == 1, "blob test queued 1 pending event")
	t.check(ev.apply_effect({"type": "curse", "id": "heavy_magic", "maps": 2}, "blob_test"), "blob test added curse")
	var blob := ev.to_blob()
	var json_round: Dictionary = JSON.parse_string(JSON.stringify(blob))

	var ev2 := _fresh_events(g)
	ev2.from_blob(json_round)
	t.check(ev2.pending() == p1, "pending preserved across JSON blob round-trip")
	t.check(ev2.active_curses().size() == 1 and int(ev2.active_curses()[0].maps_left) == 2, "ledger preserved across JSON blob round-trip")
	t.check(is_equal_approx(ev2.ledger_mult("graft_fee"), 1.25), "curse multiplier preserved after restore")
	# Ensure already-seen pending event is not picked again after load.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var repeated := false
	for _i in 35:
		var eid := ev2.pick(rng)
		if eid.is_empty():
			break
		if eid in p1:
			repeated = true
	t.check(not repeated, "seen events never repeat after from_blob restore")


func _test_gamble_view_and_replay(g, t) -> void:
	var ev := _fresh_events(g)
	t.fill(g, false)
	g.mana = 500.0
	var v := ev.view("caravan")
	var g_list: Array = v.cards[0].gamble
	t.check(g_list.size() == 4, "caravan gamble lists all 4 outcomes", "got %d" % g_list.size())
	var any_weight := false
	for item in g_list:
		if (item as Dictionary).has("w"):
			any_weight = true
	t.check(not any_weight, "gamble weights are hidden in view")

	# Seeded deterministic replay: same seed + state produces identical gamble outcome.
	g.campaign.run["seed"] = 314159
	var ev_a := _fresh_events(g)
	t.fill(g, false)
	g.mana = 500.0
	t.check(ev_a.choose("caravan", 0), "caravan gamble A succeeds")
	var out_a := ev_a.last_outcome()

	var ev_b := _fresh_events(g)
	t.fill(g, false)
	g.mana = 500.0
	t.check(ev_b.choose("caravan", 0), "caravan gamble B succeeds")
	var out_b := ev_b.last_outcome()
	t.check(int(out_a.gamble_index) == int(out_b.gamble_index) and int(out_a.gamble_index) >= 0,
		"gamble replays identically with same run seed", "A=%s B=%s" % [str(out_a), str(out_b)])

	# Across multiple seeds, multiple outcomes occur.
	var distinct := {}
	for s in range(1, 40):
		g.campaign.run["seed"] = s * 1009
		var ev_s := _fresh_events(g)
		t.fill(g, false)
		g.mana = 500.0
		if ev_s.choose("caravan", 0):
			distinct[int(ev_s.last_outcome().gamble_index)] = true
	t.check(distinct.size() >= 3, "gamble produces varied outcomes across seeds", "got %d distinct" % distinct.size())


## v2 (user 9 Dec): follow-up stages arrive as letters after N cleared waves, are never drawn at random, and the panel
## view carries story, cost/outcome lines with tones, and no ignore option.
func _test_v2_followup_and_view(g, t) -> void:
	var ev := _fresh_events(g)
	g.mana = 200.0
	var pv := ev.panel_view("loan")
	t.check(str(pv.get("story", "")) != "" and (pv.get("options", []) as Array).size() == 2, "loan panel: story + 2 options")
	var tones := []
	for ln in pv.options[0].lines:
		tones.append(str(ln.tone))
	t.check("gain" in tones and "delayed" in tones, "loan option shows gain + delayed lines", str(tones))
	var gv := ev.panel_view("guild_offer")
	t.check(str(gv.options[0].cost_lines[0].text).find("10") >= 0 and str(gv.options[0].cost_lines[0].text).find(".") < 0, "guild cost is an integer with a currency word", str(gv.options[0].cost_lines))
	var wv := ev.panel_view("wall_repair")
	t.check(str(wv.get("silence", "")) != "", "wall_repair shows its unanswered outcome")
	t.check(ev.choose("refugees", 0), "refugees: open the gate")
	var tm: Array = ev.timers()
	t.check(tm.size() == 1 and str(tm[0].event) == "refugees_gift", "refugees schedules the gift stage")
	for w in 3:
		ev.on_wave_cleared(80 + w)
	t.check("refugees_gift" in ev.pending(), "gift stage arrives as a letter after 3 waves", str(ev.pending()))
	var rng := RandomNumberGenerator.new()
	for i in 200:
		rng.seed = i
		var e2 := _fresh_events(g)
		var picked := e2.pick(rng)
		if bool(Events.data().events.get(picked, {}).get("stage", false)):
			t.check(false, "a stage event was drawn at random", picked)
			break
	t.check(true, "no stage event drawn at random in 200 picks")
