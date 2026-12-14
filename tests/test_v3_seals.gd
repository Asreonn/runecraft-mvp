extends RefCounted
## Run v3 seal modifiers (fast_swarm, shield_escort, double_champion, two_entries, no_terrain).
## Proves rolling, map generation, road_net adaptation, director armies, champion resolution, and strip invariants.

const RunV3 := preload("res://scripts/run_v3.gd")
const WorldGen := preload("res://scripts/world/world_gen.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const V3Terrain := preload("res://scripts/v3_terrain.gd")
const EnemyV3 := preload("res://scripts/enemy_v3_runtime.gd")
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const BITS: Array[int] = [1, 2, 4, 8]


func run(_game, t) -> void:
	_test_seal_data_and_rolling(t)
	_test_strip_generator_seals(t)
	var live = await t.fresh_game(true)
	if not t.check(live != null, "fresh live game", ""):
		t.finish()
		return
	_test_map_modifier_plumbing(live, t)
	_test_fast_swarm(live, t)
	_test_shield_escort(live, t)
	_test_double_champion(live, t)
	_test_two_entries_live(live, t)
	_test_no_terrain_live(live, t)
	t.finish()


func _test_seal_data_and_rolling(t) -> void:
	var mods: Dictionary = RunV3.cfg().seals.modifiers
	var target_ids := ["fast_swarm", "shield_escort", "double_champion", "two_entries", "no_terrain"]
	for id: String in target_ids:
		t.check(mods.has(id) and str(mods[id].get("status", "")) != "pending",
			"seal %s is active (not pending)" % id, str(mods.get(id, {})))

	var seen_normal := {}
	var seen_boss := {}
	for s in range(1, 250):
		for id in (RunV3.roll_seals(s, 1)[1].mods + RunV3.roll_seals(s, 1)[2].mods):   # trial + doom (seals v2)
			seen_normal[str(id)] = true
		for id in (RunV3.roll_seals(s, 3)[1].mods + RunV3.roll_seals(s, 3)[2].mods):   # trial + doom (seals v2)
			seen_normal[str(id)] = true
		for id in (RunV3.roll_seals(s, 2)[1].mods + RunV3.roll_seals(s, 2)[2].mods):   # trial + doom (seals v2)
			seen_boss[str(id)] = true
		for id in (RunV3.roll_seals(s, 4)[1].mods + RunV3.roll_seals(s, 4)[2].mods):   # trial + doom (seals v2)
			seen_boss[str(id)] = true

	t.check(not seen_normal.has("two_entries"), "two_entries never rolls on normal maps", str(seen_normal.keys()))
	# Seals v2 (13 Dec 2026): calm / trial / doom; trial never draws a heavy modifier, doom always draws one
	var heavy_ok := true
	var doom_heavy := true
	for s2 in range(1, 120):
		var seals := RunV3.roll_seals(s2, 2)
		heavy_ok = heavy_ok and seals.size() == 3 and (seals[0].mods as Array).is_empty() and int(seals[0].tier_add) == 0
		for id in seals[1].mods: heavy_ok = heavy_ok and str(mods[str(id)].get("group", "")) != "heavy"
		doom_heavy = doom_heavy and int(seals[2].tier_add) == 2 and (seals[2].mods as Array).any(func(i): return str(mods[str(i)].get("group", "")) == "heavy")
	t.check(heavy_ok, "seals v2: calm is plain, trial draws only light / medium modifiers")
	t.check(doom_heavy, "seals v2: doom is +2 tiers with a heavy modifier")
	t.check(not seen_normal.has("bazaar_closed") and not seen_boss.has("bazaar_closed"), "Closed Bazaar never rolls (it blocked every purchase)")
	t.check(seen_boss.has("two_entries"), "two_entries rolls on boss maps", str(seen_boss.keys()))
	for id: String in ["fast_swarm", "shield_escort", "double_champion", "no_terrain"]:
		t.check(seen_normal.has(id) and seen_boss.has(id),
			"seal %s rolls on both normal and boss maps" % id,
			"normal=%s boss=%s" % [str(seen_normal.has(id)), str(seen_boss.has(id))])


func _test_strip_generator_seals(t) -> void:
	var cfg := StripGen.config()
	var compound_r: int = int(cfg.geometry.castle_compound_radius)
	var merge_outside_min: int = int(cfg.geometry.merge_min_outside_compound)
	var min_sep: int = int(cfg.geometry.parallel_min_sep)

	var two_ok := 0
	var noterr_ok := 0
	var combo_ok := 0
	var seeds := 60

	for s in range(1, seeds + 1):
		# 1. Boss map with two_entries
		var mods_two := {"run_v3": true, "v3_map": {"kind": "boss", "index": 2, "seal_mods": ["two_entries"]}}
		var m_two := WorldGen.generate(s, 48, 48, 8, true, mods_two, 2)
		var m_two_re := WorldGen.generate(s, 48, 48, 8, true, mods_two, 2)
		if _validate_sealed_map(m_two, "boss", true, false, cfg, compound_r, merge_outside_min, min_sep) and var_to_bytes(m_two) == var_to_bytes(m_two_re):
			two_ok += 1

		# 2. Normal and boss maps with no_terrain
		var mods_nt_n := {"run_v3": true, "v3_map": {"kind": "normal", "index": 1, "seal_mods": ["no_terrain"], "extra_high_cells": 2, "extra_mana_crystals": 1}}
		var mods_nt_b := {"run_v3": true, "v3_map": {"kind": "boss", "index": 2, "seal_mods": ["no_terrain"], "extra_high_cells": 2, "extra_mana_crystals": 1}}
		var m_nt_n := WorldGen.generate(s, 48, 48, 8, true, mods_nt_n, 1)
		var m_nt_b := WorldGen.generate(s, 48, 48, 8, true, mods_nt_b, 2)
		if _validate_sealed_map(m_nt_n, "normal", false, true, cfg, compound_r, merge_outside_min, min_sep) \
				and _validate_sealed_map(m_nt_b, "boss", false, true, cfg, compound_r, merge_outside_min, min_sep):
			noterr_ok += 1

		# 3. Boss map with two_entries + no_terrain combined
		var mods_combo := {"run_v3": true, "v3_map": {"kind": "boss", "index": 2, "seal_mods": ["two_entries", "no_terrain"]}}
		var m_combo := WorldGen.generate(s, 48, 48, 8, true, mods_combo, 2)
		if _validate_sealed_map(m_combo, "boss", true, true, cfg, compound_r, merge_outside_min, min_sep):
			combo_ok += 1

	t.check(two_ok == seeds, "two_entries boss strip maps pass all geometry/tile/road_net invariants", "%d/%d" % [two_ok, seeds])
	t.check(noterr_ok == seeds, "no_terrain normal+boss strip maps pass all invariants", "%d/%d" % [noterr_ok, seeds])
	t.check(combo_ok == seeds, "two_entries + no_terrain combined boss maps pass all invariants", "%d/%d" % [combo_ok, seeds])

	# two_entries on a normal map is ignored (keeps normal topology & no boss_two_entries flag)
	var m_norm_two := WorldGen.generate(7, 48, 48, 8, true, {"run_v3": true, "v3_map": {"kind": "normal", "index": 1, "seal_mods": ["two_entries"]}}, 1)
	var m_norm_plain := WorldGen.generate(7, 48, 48, 8, true, {"run_v3": true, "v3_map": {"kind": "normal", "index": 1}}, 1)
	t.check(m_norm_two.v3.camps == m_norm_plain.v3.camps and not m_norm_two.road_net.get("boss_two_entries", false),
		"two_entries does not alter normal maps", "")


func _setup_v3_map(live, map_index: int, seal_mods: Array, seed_val: int = 17) -> void:
	live.campaign.run.seed = seed_val
	live.campaign.run.modifiers["run_v3"] = true
	live.campaign.run.modifiers.erase("roads_v1")
	live.campaign.run.modifiers.erase("layout_v5")
	live.campaign.run.map_index = map_index
	live.artifacts.bosses.clear()
	live.artifacts.on_new_map()
	live.v3_apply_seal({"tier_add": 0, "mods": seal_mods, "reward": RunV3.seal_reward(0, seal_mods)})
	live.campaign.run.modifiers["v3_map"] = live.v3_map_modifier(map_index)
	live.seed_value = live.campaign.map_seed()
	live.rebuild_map()
	live.paused = true


func _test_map_modifier_plumbing(live, t) -> void:
	live.campaign.run.modifiers["run_v3"] = true
	live.v3_apply_seal({"tier_add": 1, "mods": ["two_entries", "no_terrain"], "reward": 0.75})
	var mod: Dictionary = live.v3_map_modifier(2)
	t.check(mod.get("seal_mods", []) == ["two_entries", "no_terrain"],
		"v3_map_modifier forwards active seal_mods into v3_map", str(mod))


func _test_fast_swarm(live, t) -> void:
	# Prime bestiary with normal + fast + brute so later waves have multiple kinds
	var best: Dictionary = RunV3.bestiary(live.account)
	for kind in ["fast", "brute"]:
		for _i in 10: RunV3.note_kill(best, kind)

	# Normal map (map 1): waves 1-2 use `fast` opening template; wave 3+ doubles `fast` weight
	_setup_v3_map(live, 1, ["fast_swarm"], 19)
	var a1: Dictionary = live.camps.armies(1)
	var a2: Dictionary = live.camps.armies(2)
	var w1: Dictionary = a1[0].budget.get("weights", {})
	var w2: Dictionary = a2[1].budget.get("weights", {})
	t.check(is_equal_approx(float(w1.get("fast", 0.0)), 2.0) and is_equal_approx(float(w1.get("normal", 0.0)), 1.0),
		"fast_swarm wave 1 uses `fast` opening template", str(w1))
	t.check(is_equal_approx(float(w2.get("fast", 0.0)), 2.0) and is_equal_approx(float(w2.get("normal", 0.0)), 1.0),
		"fast_swarm wave 2 uses `fast` opening template", str(w2))
	t.check((a1[0].troops as Array).count("fast") > 0, "fast_swarm wave 1 draws fast units", str(a1[0].troops))

	# Wave 3+: camp 0 on map 1 is outpost (profiles: swarm/raiders/distributed — all have fast > 0)
	var a3: Dictionary = live.camps.armies(3)
	var comp0: String = str(live.camps.camps[0].composition)
	var base_fast: float = float(live.camps.data.compositions[comp0].weights.get("fast", 0.0))
	var w3: Dictionary = a3[0].budget.get("weights", {})
	t.check(base_fast > 0.0 and is_equal_approx(float(w3.get("fast", 0.0)), base_fast * 2.0),
		"fast_swarm wave 3 doubles fast weight", "comp=%s base=%.1f got=%s" % [comp0, base_fast, str(w3.get("fast", -1))])

	# Boss map (map 2): waves 1-2 ALSO use `fast` opening template under fast_swarm
	_setup_v3_map(live, 2, ["fast_swarm"], 23)
	var b1: Dictionary = live.camps.armies(1)
	var bw1: Dictionary = b1[0].budget.get("weights", {})
	t.check(is_equal_approx(float(bw1.get("fast", 0.0)), 2.0) and is_equal_approx(float(bw1.get("normal", 0.0)), 1.0),
		"fast_swarm boss map wave 1 uses `fast` opening template", str(bw1))


func _test_shield_escort(live, t) -> void:
	# Compare plain vs shield_escort on the exact same normal map & seed
	_setup_v3_map(live, 1, [], 31)
	var plain_w1: Array = (live.camps.armies(1)[0].troops as Array).duplicate()
	var plain_w4: Array = (live.camps.armies(4)[0].troops as Array).duplicate()
	var plain_w5: Array = (live.camps.armies(5)[1].troops as Array).duplicate()

	_setup_v3_map(live, 1, ["shield_escort"], 31)
	var se_w1: Array = live.camps.armies(1)[0].troops
	var se_w4: Array = live.camps.armies(4)[0].troops
	var se_w5: Array = live.camps.armies(5)[1].troops

	t.check(se_w1.count("shielded") == plain_w1.count("shielded"),
		"shield_escort does not alter non-champion waves", "%d vs %d" % [se_w1.count("shielded"), plain_w1.count("shielded")])
	t.check(se_w4.count("shielded") == plain_w4.count("shielded") and se_w4.count("normal") == plain_w4.count("normal") + 2,
		"shield_escort adds 2 normal escorts to camp A champion when the shielded cap is zero (W4)", str(se_w4))
	t.check(se_w5.count("shielded") == plain_w5.count("shielded") + 2,
		"shield_escort adds 2 shielded escorts to camp B champion (W5)", "%d vs %d" % [se_w5.count("shielded"), plain_w5.count("shielded")])
	var bpos := se_w4.find("boss")
	t.check(bpos >= 2 and se_w4.slice(bpos - 2, bpos) == ["normal", "normal"],
		"the fallback escorts precede the champion", str(se_w4))

	# Boss map (map 2, W6 warlord — camp 1 fortress on 2-camp boss map)
	_setup_v3_map(live, 2, [], 31)
	var plain_boss: Array = (live.camps.armies(6).values()[0].troops as Array).duplicate()
	_setup_v3_map(live, 2, ["shield_escort"], 31)
	var se_boss: Array = live.camps.armies(6).values()[0].troops
	t.check(se_boss.count("shielded") == plain_boss.count("shielded") + 2,
		"shield_escort adds 2 shielded escorts to boss warlord (W6)", "%d vs %d" % [se_boss.count("shielded"), plain_boss.count("shielded")])


func _test_double_champion(live, t) -> void:
	# Normal map: camp A (W4) and camp B (W5) each send 2 champions
	_setup_v3_map(live, 1, ["double_champion"], 41)
	var w3_a: Array = live.camps.armies(3)[0].troops
	var w4_a: Array = live.camps.armies(4)[0].troops
	var w5_b: Array = live.camps.armies(5)[1].troops
	t.check(w3_a.count("boss") == 0, "double_champion does not add champions to non-final waves", str(w3_a.count("boss")))
	t.check(w4_a.count("boss") == 2 and w5_b.count("boss") == 2,
		"double_champion sends 2 champions on each camp's champion wave", "W4=%d W5=%d" % [w4_a.count("boss"), w5_b.count("boss")])

	# On this route the shielded cap is zero, so each champion gets two normal escorts.
	_setup_v3_map(live, 1, [], 41)
	var base_w4: Array = (live.camps.armies(4)[0].troops as Array).duplicate()
	_setup_v3_map(live, 1, ["double_champion", "shield_escort"], 41)
	var combo_w4: Array = live.camps.armies(4)[0].troops
	t.check(combo_w4.count("boss") == 2 and combo_w4.count("normal") == base_w4.count("normal") + 4
			and combo_w4.count("shielded") == base_w4.count("shielded"),
		"double_champion + shield_escort gives 2 normal escorts to each champion on a zero-cap route", str(combo_w4))

	# Resolution check 1: kill 1st champion, leak 2nd -> camp is ROUTED, no reward
	_setup_v3_map(live, 1, ["double_champion"], 41)
	for w in range(1, 4):
		live.camps.begin_directed(w)
		live.camps.resolve_directed()
	live.camps.begin_directed(4)
	t.check(int(live.camps.outcomes[0].get("champions_expected", 0)) == 2, "W4 expects 2 champions", str(live.camps.outcomes[0]))
	live.camps.record_outcome(0, "boss", false)
	t.check(not bool(live.camps.outcomes[0].champion_dead), "killing only 1 of 2 champions is not yet resolved", "")
	live.camps.record_outcome(0, "boss", true)
	var mana_before: float = live.mana
	var stones_before: int = live.stones
	var offers_leaked: Array = live.camps.resolve_directed()
	t.check(live.camps.camps[0].status == "routed" and offers_leaked.is_empty() and live.mana == mana_before and live.stones == stones_before,
		"1 kill + 1 leak routs the camp with no reward", "status=%s offers=%d" % [live.camps.camps[0].status, offers_leaked.size()])

	# Resolution check 2: leak 1st champion, kill 2nd -> camp is ROUTED, no reward
	_setup_v3_map(live, 1, ["double_champion"], 41)
	for w in range(1, 4):
		live.camps.begin_directed(w)
		live.camps.resolve_directed()
	live.camps.begin_directed(4)
	live.camps.record_outcome(0, "boss", true)
	live.camps.record_outcome(0, "boss", false)
	var offers_leaked2: Array = live.camps.resolve_directed()
	t.check(live.camps.camps[0].status == "routed" and offers_leaked2.is_empty(),
		"1 leak + 1 kill routs the camp with no reward", "status=%s" % live.camps.camps[0].status)

	# Resolution check 3: kill BOTH champions -> camp is DESTROYED, SINGLE reward & SINGLE offer
	_setup_v3_map(live, 1, ["double_champion"], 41)
	for w in range(1, 4):
		live.camps.begin_directed(w)
		live.camps.resolve_directed()
	live.camps.begin_directed(4)
	live.camps.record_outcome(0, "boss", false)
	live.camps.record_outcome(0, "boss", false)
	t.check(bool(live.camps.outcomes[0].champion_dead), "killing both champions marks champion_dead", "")
	var m0: float = live.mana
	var s0: int = live.stones
	var offers_won: Array = live.camps.resolve_directed()
	var ch := RunV3.champion(str(live.camps.camps[0].archetype))
	var mm := RunV3.money_mult(live.v3_tier()) * preload("res://scripts/v3_artifacts.gd").spoils_mult(live)
	mm *= float(live.v3_state().seal_mult)
	var want_mana := float(ch.mana) * mm
	var want_stones := roundi(float(ch.stones) * mm)
	t.check(live.camps.camps[0].status == "destroyed" and offers_won.size() == 1,
		"killing both champions destroys camp with single offer", "status=%s offers=%d" % [live.camps.camps[0].status, offers_won.size()])
	t.check(is_equal_approx(live.mana - m0, want_mana) and live.stones - s0 == want_stones,
		"double_champion rewards stay single", "mana=%.1f (want %.1f) stones=%d (want %d)" % [live.mana - m0, want_mana, live.stones - s0, want_stones])


func _test_two_entries_live(live, t) -> void:
	_setup_v3_map(live, 2, ["two_entries"], 53)
	t.check(live.map.road_net.get("boss_two_entries", false), "two_entries sets boss_two_entries on road_net", "")
	t.check(live.camps.camps.size() == 2 and live.wb.camp_curves.size() == 2,
		"two_entries boss map builds 2 entry camps and 2 camp curves", "camps=%d curves=%d" % [live.camps.camps.size(), live.wb.camp_curves.size()])
	t.check(live.camps.last_wave() == 6, "two_entries boss map keeps 6 waves", str(live.camps.last_wave()))
	for w in range(1, 7):
		t.check(live.camps.plan(w) == [0, 1], "two_entries boss wave %d launches along both routes" % w, str(live.camps.plan(w)))

	# Wave 1 begins with 2 distinct route curves
	live.camps.begin_directed(1)
	t.check(live.camps.streams.size() == 2 and live.camps.streams[0].route != live.camps.streams[1].route,
		"two_entries streams walk two distinct curves", str(live.camps.streams.size()))
	_test_merged_portal(live, t)
	live.camps.resolve_directed()
	for w in range(2, 6):
		live.camps.begin_directed(w)
		live.camps.resolve_directed()

	# Wave 6 without double_champion: still 1 warlord total, single reward on kill, both entries destroyed
	var w6: Dictionary = live.camps.armies(6)
	var w6_bosses: int = (w6[0].troops as Array).count("boss") + (w6[1].troops as Array).count("boss")
	t.check(w6_bosses == 1 and not (w6[1].troops as Array).is_empty(),
		"two_entries wave 6 sends 1 warlord + troops on both routes", "bosses=%d r1=%d" % [w6_bosses, (w6[1].troops as Array).size()])
	live.camps.begin_directed(6)
	live.camps.record_outcome(0, "boss", false)
	var m0: float = live.mana
	var offers: Array = live.camps.resolve_directed()
	var ch := RunV3.champion("fortress")
	var mm := RunV3.money_mult(live.v3_tier()) * preload("res://scripts/v3_artifacts.gd").spoils_mult(live)
	mm *= float(live.v3_state().seal_mult)
	t.check(offers.size() == 1 and live.camps.camps[0].status == "destroyed" and live.camps.camps[1].status == "destroyed"
			and is_equal_approx(live.mana - m0, float(ch.mana) * mm),
		"two_entries boss destruction pays single fortress reward and destroys both entries",
		"offers=%d s0=%s s1=%s" % [offers.size(), live.camps.camps[0].status, live.camps.camps[1].status])


	# Wave 6 WITH two_entries + double_champion: 1 warlord on each route (2 total), both count, single reward
	_setup_v3_map(live, 2, ["two_entries", "double_champion"], 53)
	var w6d: Dictionary = live.camps.armies(6)
	t.check((w6d[0].troops as Array).count("boss") == 1 and (w6d[1].troops as Array).count("boss") == 1,
		"two_entries + double_champion sends 1 warlord on each entry route",
		"r0=%d r1=%d" % [(w6d[0].troops as Array).count("boss"), (w6d[1].troops as Array).count("boss")])
	for w in range(1, 6):
		live.camps.begin_directed(w)
		live.camps.resolve_directed()
	live.camps.begin_directed(6)
	live.camps.record_outcome(0, "boss", false)
	t.check(not bool(live.camps.outcomes[0].champion_dead), "two_entries + double_champion requires second route's warlord too", "")
	live.camps.record_outcome(1, "boss", false)
	t.check(bool(live.camps.outcomes[0].champion_dead), "killing warlords on both routes marks boss camp resolved", "")
	var offers_d: Array = live.camps.resolve_directed()
	t.check(offers_d.size() == 1 and live.camps.camps[0].status == "destroyed" and live.camps.camps[1].status == "destroyed",
		"two_entries + double_champion yields single boss offer", "offers=%d" % offers_d.size())

	# Save validation on two_entries boss map
	_setup_v3_map(live, 2, ["two_entries"], 53)
	var err: String = live.saves.check(JSON.parse_string(JSON.stringify(live.serialize())))
	t.check(err == "", "two_entries boss save validates", err)


func _test_merged_portal(live, t) -> void:
	var a: Curve3D = live.camps.streams[0].route
	var b: Curve3D = live.camps.streams[1].route
	var a_cells: Array = a.get_meta("road_cells")
	var b_cells: Array = b.get_meta("road_cells")
	var shared := 0
	while shared < mini(a_cells.size(), b_cells.size()) and a_cells[shared] == b_cells[shared]:
		shared += 1
	if not t.check(shared > 5 and a.get_meta("road") != b.get_meta("road"), "enemy T09: different road IDs share a trunk"):
		return
	var a_entry := float(a_cells.size() - shared) + 1.0
	var b_entry := float(b_cells.size() - shared) + 1.0
	var portal := {"route": a, "in_s": a_entry, "out_s": a_entry + 4.0, "left": 5.0, "used": {}}
	live.enemy_v3_portals.append(portal)
	live._spawn("normal", b_entry - 0.25, 0, 1, b, 1, false)
	var traveler = live.enemies.back()
	t.check(is_equal_approx(EnemyV3.walking_distance(live, traveler, 1.0), 0.25), "enemy T09: portal stops travelers from the other entry at IN")
	live.lanes.relocate_exact(traveler, b_entry)
	EnemyV3.after_move(live, traveler, b_entry - 0.25)
	t.check(is_equal_approx(traveler.s, b_entry + 4.0), "enemy T09: portal relocates on the traveler's own curve")
	var branch := {"route": a, "in_s": a_entry - 1.5, "out_s": a_entry + 2.5}
	t.check(EnemyV3._portal_endpoints(branch, b) == Vector2.INF, "enemy T09: portal upstream on a separate branch stays local")
	live.enemy_v3_portals.clear()
	live.enemies.erase(traveler)
	traveler.queue_free()


func _test_no_terrain_live(live, t) -> void:
	_setup_v3_map(live, 1, ["no_terrain"], 61)
	t.check(live.map.plateaus.is_empty() and (live.map.v3.terrain.high as Array).is_empty(),
		"no_terrain live map has no plateaus", "")
	t.check(live.map.river.is_empty() and live.map.bridges.is_empty() and (live.map.v3.terrain.water as Array).is_empty(),
		"no_terrain live map has no river or water cells", "")
	t.check((live.map.v3.terrain.forest_edge as Array).is_empty() and (live.map.v3.terrain.crystal as Array).is_empty(),
		"no_terrain live map has no forest edge bonus or crystal ridge", "")
	t.check((live.map.v3.elements as Array).is_empty(),
		"no_terrain live map has no map elements", "")
	var any_bonus := false
	for c: Vector2i in live.map.buildable:
		if V3Terrain.on_high(live, c) or V3Terrain.on_water(live, c) or c in live.map.v3.terrain.forest_edge:
			any_bonus = true
			break
	t.check(not any_bonus, "no buildable cell has high/water/forest_edge bonus under no_terrain", "")
	var err: String = live.saves.check(JSON.parse_string(JSON.stringify(live.serialize())))
	t.check(err == "", "no_terrain save validates", err)


# ------------------------------------------------------------------ strip invariant validator for sealed maps

func _validate_sealed_map(m: Dictionary, kind: String, two_entries: bool, no_terrain: bool,
		cfg: Dictionary, compound_r: int, merge_outside_min: int, min_sep: int) -> bool:
	if m.is_empty() or not m.has("v3") or not m.has("road_net"):
		return false
	var canvas: int = int(cfg.canvas_size)
	var strip_cfg: Dictionary = cfg.strips[kind]
	var sw: int = int(strip_cfg.width)
	var sh: int = int(strip_cfg.height)
	var strip_rect := Rect2i((canvas - sw) / 2, (canvas - sh) / 2, sw, sh)
	var v3: Dictionary = m.v3

	var tiles := {}
	for tile: Dictionary in m.tiles:
		tiles[tile.cell] = tile
	if tiles.size() != canvas * canvas:
		return false

	var expected_camps := 2 if (kind == "normal" or two_entries) else 1
	var camps: Array = v3.camps
	if camps.size() != expected_camps:
		return false

	var all_road := {}
	var all_segs: Array[Dictionary] = []
	for camp: Dictionary in camps:
		var route: Array = camp.route
		if route.size() < 10 or route[0] != camp.cell or route[-1] != m.castle:
			return false
		var seen := {}
		for c: Vector2i in route:
			if seen.has(c) or not strip_rect.has_point(c):
				return false
			seen[c] = true
			all_road[c] = true
		for j in range(1, route.size()):
			var a: Vector2i = route[j - 1]
			var b: Vector2i = route[j]
			var di := DIRS.find(b - a)
			if di < 0:
				return false
			if (int(tiles[a].mask) & BITS[di]) == 0 or (int(tiles[b].mask) & BITS[(di + 2) % 4]) == 0:
				return false
		all_segs.append_array(_extract_segments(route))

	# Induced road masks across canvas
	for c: Vector2i in tiles:
		var exp := 0
		if all_road.has(c):
			for k in 4:
				if all_road.has(c + DIRS[k]):
					exp |= BITS[k]
		if int(tiles[c].mask) != exp:
			return false

	# Parallel segment separation >= 9
	var merged := _dedupe_segments(all_segs)
	for i in merged.size():
		for j in range(i + 1, merged.size()):
			var a: Dictionary = merged[i]
			var b: Dictionary = merged[j]
			if a.horizontal == b.horizontal and int(a.axis) != int(b.axis):
				if mini(int(a.hi), int(b.hi)) >= maxi(int(a.lo), int(b.lo)):
					if absi(int(a.axis) - int(b.axis)) < min_sep:
						return false

	# Merge check on two_entries boss maps
	var castle: Vector2i = m.castle
	if kind == "boss" and two_entries:
		var mc: Vector2i = v3.merge_cell
		var ra: Array = camps[0].route
		var rb: Array = camps[1].route
		var ia := ra.find(mc)
		var ib := rb.find(mc)
		if ia <= 0 or ib <= 0 or ra.slice(ia) != rb.slice(ib):
			return false
		var pa := {}
		for c: Vector2i in ra.slice(0, ia): pa[c] = true
		for c: Vector2i in rb.slice(0, ib):
			if pa.has(c): return false
		var cheb := maxi(absi(mc.x - castle.x), absi(mc.y - castle.y))
		var eucl := Vector2(mc - castle).length()
		if cheb - compound_r < merge_outside_min or eucl - float(compound_r) < float(merge_outside_min):
			return false
		# Boss U-wrap on >= 3 sides outside compound
		var sides := {"n": false, "s": false, "e": false, "w": false}
		for c: Vector2i in ra:
			if maxi(absi(c.x - castle.x), absi(c.y - castle.y)) <= compound_r: continue
			if c.y > castle.y + compound_r: sides["n"] = true
			if c.y < castle.y - compound_r: sides["s"] = true
			if c.x > castle.x + compound_r: sides["e"] = true
			if c.x < castle.x - compound_r: sides["w"] = true
		if int(sides["n"]) + int(sides["s"]) + int(sides["e"]) + int(sides["w"]) < 3:
			return false
		# road_net checks
		var net: Dictionary = m.road_net
		if not net.get("boss_two_entries", false) or (net.camps as Array).size() != 2 or (net.routes as Array).size() != 2:
			return false
		if int(net.camps[1].get("linked_camp", -1)) != 0 or int(net.camps[0].attacks_total) != 6 or int(net.camps[1].attacks_total) != 6:
			return false

	# Terrain checks
	if no_terrain:
		if not (m.plateaus as Array).is_empty() or not (v3.terrain.high as Array).is_empty():
			return false
		if not (m.river as Array).is_empty() or not (m.bridges as Array).is_empty() or m.bridge != Vector2i(-1, -1):
			return false
		if not (v3.terrain.water as Array).is_empty() or not (v3.terrain.forest_edge as Array).is_empty() or not (v3.terrain.crystal as Array).is_empty():
			return false
		if not (v3.elements as Array).is_empty():
			return false
		for tile: Dictionary in m.tiles + m.apron_tiles:
			if int(tile.water) != 0 or int(tile.level) != 0 or str(tile.id).begins_with("stairs_"):
				return false
	else:
		if (m.plateaus as Array).size() < int(cfg.terrain.plateaus.count_min):
			return false
		if (m.bridges as Array).size() != 1 or (m.river as Array).is_empty():
			return false
		var bc: Vector2i = m.bridges[0]
		if not all_road.has(bc) or int(tiles[bc].mask) != 10 or int(tiles[bc].water) != 5:
			return false

	# Buildable count
	var bset := {}
	for c: Vector2i in m.buildable:
		if bset.has(c) or not strip_rect.has_point(c) or all_road.has(c):
			return false
		bset[c] = true
	if bset.size() < int(strip_cfg.min_buildable):
		return false

	return true


func _extract_segments(route: Array) -> Array[Dictionary]:
	var segs: Array[Dictionary] = []
	if route.size() < 2:
		return segs
	var start: Vector2i = route[0]
	var heading: Vector2i = route[1] - start
	for i in range(1, route.size()):
		var c: Vector2i = route[i]
		var nxt_step: Vector2i = (route[i + 1] - c) if i + 1 < route.size() else Vector2i.ZERO
		if nxt_step != heading:
			var horiz := heading.y == 0
			segs.append({
				"horizontal": horiz,
				"axis": start.y if horiz else start.x,
				"lo": mini(start.x, c.x) if horiz else mini(start.y, c.y),
				"hi": maxi(start.x, c.x) if horiz else maxi(start.y, c.y),
			})
			start = c
			heading = nxt_step
	return segs


func _dedupe_segments(segs: Array[Dictionary]) -> Array[Dictionary]:
	var groups := {}
	for s: Dictionary in segs:
		var key := "%d:%d" % [int(s.horizontal), int(s.axis)]
		if not groups.has(key): groups[key] = []
		groups[key].append(s)
	var out: Array[Dictionary] = []
	for key in groups:
		var lst: Array = groups[key]
		lst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.lo) < int(b.lo))
		var cur: Dictionary = lst[0].duplicate()
		for j in range(1, lst.size()):
			var nxt: Dictionary = lst[j]
			if int(nxt.lo) <= int(cur.hi):
				cur.hi = maxi(int(cur.hi), int(nxt.hi))
			else:
				out.append(cur)
				cur = nxt.duplicate()
		out.append(cur)
	return out
