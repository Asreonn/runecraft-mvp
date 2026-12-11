extends RefCounted
## Verifies fair-information bot front coverage, carried-stone spending, supporter placement,
## and non-starter unlock usage after a Biome 2 map transition (BOT-FRONTS).

const Obs := preload("res://tools/player_obs.gd")
const Brain := preload("res://tools/policy_brain.gd")
const Policy := preload("res://tools/progression/policy.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Advisor := preload("res://tools/craft_advisor.gd")


func run(_game, t) -> void:
	t.context = "bot_front_coverage"
	var g = await t.fresh_director()
	if g == null:
		return
	g.paused = false
	g.campaign.run.modifiers["supporters_v1"] = true

	# Advance cleanly to Biome 2 (4 roads, board reset, carried stones & mana)
	g.mana = 720.0
	g.stones = 115
	g.wave_state = "travel"
	g._next_map()
	var wait_frames := 0
	while (int(g.campaign.run.map_index) < 2 or g.wave_state != "build") and wait_frames < 1800:
		await t.process_frame
		wait_frames += 1
	t.check(int(g.campaign.run.map_index) == 2 and g.wave_state == "build",
		"transitioned cleanly to map 2 build phase",
		"map=%d state=%s" % [int(g.campaign.run.map_index), str(g.wave_state)])
	if int(g.campaign.run.map_index) != 2:
		t.finish()
		return

	var init_obs := Obs.observe(g, {}, false, true)
	var total_roads: int = init_obs.roads.size()
	t.check(total_roads >= 4, "biome 2 exposes 4+ roads", "roads=%d" % total_roads)
	t.check(init_obs.unlocks.has("bodies") and init_obs.unlocks.has("supporters") and not init_obs.unlocks.supporters.is_empty(),
		"fair observation exposes unlocked bodies and supporters",
		"bodies=%d sups=%d" % [init_obs.unlocks.get("bodies", []).size(), init_obs.unlocks.get("supporters", []).size()])

	# (a) & (b): Run improved planner prep on Map 2 W1 with carried stones/mana.
	# Test multi-front priority fairly by marking 2 distinct roads as announced next_wave_fronts
	# (plus checking that unannounced roads are NOT prematurely built on while stones stay reserved).
	var planner := Policy.new()
	var second_before_all_covered := false
	var paid_merge_before_all_covered := false
	var built_on_non_hostile := false
	var rejected := {}
	var rids: Array = init_obs.roads.keys()
	rids.sort()
	var multi_fronts: Array[int] = [int(rids[0]), int(rids[1])]
	for _step in 40:
		var obs := Obs.observe(g, {}, false, true)
		obs["next_wave_fronts"] = multi_fronts.duplicate()
		obs["rejected_actions"] = rejected
		var fronts := Brain.front_analysis(obs)
		var uncov := Brain.uncovered_fronts(obs, fronts)
		var act := planner.decide(g, obs, "adaptive_generalist", "advanced")
		if str(act.action) == "done":
			break
		if str(act.get("reason", "")) == "expand_front":
			var r: int = int(act.get("road", -1))
			if r >= 0 and not bool(fronts.get(r, {}).get("hostile", false)) and fronts.get(r, {}).get("attackers", []).is_empty():
				built_on_non_hostile = true
			if not uncov.is_empty() and r >= 0 and not fronts.get(r, {}).get("attackers", []).is_empty():
				second_before_all_covered = true
		elif not uncov.is_empty() and str(act.get("reason", "")) == "merge_matching_body" and int(act.get("stone_cost", 0)) > 0:
			paid_merge_before_all_covered = true
		if not _exec(g, act):
			rejected[Policy.action_key(act)] = true

	var after_obs := Obs.observe(g, {}, false, true)
	after_obs["next_wave_fronts"] = multi_fronts.duplicate()
	var after_fronts := Brain.front_analysis(after_obs)
	var active_covered := 0
	for rid in multi_fronts:
		if not after_fronts[rid].attackers.is_empty():
			active_covered += 1
	var empty_towers: int = after_obs.towers.filter(func(tw): return tw.rune == null).size()
	t.check(not second_before_all_covered, "no front receives a second attacker before every active hostile front gets one")
	t.check(not paid_merge_before_all_covered, "no paid body merge runs before every active hostile front is covered")
	t.check(not built_on_non_hostile, "unannounced peaceful roads are never pre-built before becoming hostile")
	t.check(active_covered == multi_fronts.size(), "every active/announced map-2 front receives an attacker during prep",
		"covered=%d/%d stones_left=%d mana_left=%.1f" % [active_covered, multi_fronts.size(), int(g.stones), float(g.mana)])
	t.check(empty_towers == 0, "every placed tower is socketed with a rune", "empty=%d" % empty_towers)
	var next_front_cost: int = int(after_obs.economy.get("attacker_cost", after_obs.economy.tower_cost))
	t.check(int(g.stones) >= next_front_cost, "opening reserve keeps enough stones for the 3rd unopened front",
		"stones_left=%d next_atk_cost=%d" % [int(g.stones), next_front_cost])
	var total_body_grades := 0
	for tw in after_obs.towers:
		total_body_grades += int(tw.body_grade)
	t.check(int(g.stones) < 95 and (after_obs.towers.size() >= multi_fronts.size() + 1 or total_body_grades > multi_fronts.size()),
		"carried stones are spent on reinforcing bodies when biome-2 threat exceeds board DPS",
		"towers=%d body_grades=%d stones_left=%d" % [after_obs.towers.size(), total_body_grades, int(g.stones)])

	# Now announce the 3rd front (simulating Wave 2-4 opening with normal wave-clear mana income): bot must immediately cover it with reserved stones!
	var third_road: int = int(rids[2])
	g.mana += 140.0
	rejected.clear()
	for _step in 16:
		var obs := Obs.observe(g, {}, false, true)
		obs["next_wave_fronts"] = [third_road]
		obs["rejected_actions"] = rejected
		var act := planner.decide(g, obs, "adaptive_generalist", "advanced")
		if str(act.action) == "done":
			break
		if not _exec(g, act):
			rejected[Policy.action_key(act)] = true
	var after3_obs := Obs.observe(g, {}, false, true)
	after3_obs["next_wave_fronts"] = [third_road]
	var after3_fronts := Brain.front_analysis(after3_obs)
	t.check(not after3_fronts[third_road].attackers.is_empty(),
		"newly announced 3rd front is covered immediately using reserved stones",
		"road=%d attackers=%d stones_left=%d" % [third_road, after3_fronts[third_road].attackers.size(), int(g.stones)])

	# (c): Test support_architect on Map 2 reset with supporters available
	g._clear_run()
	g.mana = 780.0
	g.stones = 120
	g.camps.preview(1)
	# Ensure a supporter is available in armory if the random map-2 shelf rolled 4 attackers
	var shelf_has_sup := Bodies.castle_shelf(g).any(func(bid): return Bodies.role(str(bid)) == "supporter")
	if not shelf_has_sup:
		g.store.put_armory({"tower": "support_pulse", "grade": 1, "paid": 6})
	var sup_planner := Policy.new()
	rejected.clear()
	for _step in 44:
		var obs := Obs.observe(g, {}, false, true)
		obs["next_wave_fronts"] = multi_fronts.duplicate()
		obs["rejected_actions"] = rejected
		var act := sup_planner.decide(g, obs, "support_architect", "advanced")
		if str(act.action) == "done":
			break
		if not _exec(g, act):
			rejected[Policy.action_key(act)] = true

	var sup_obs := Obs.observe(g, {}, false, true)
	sup_obs["next_wave_fronts"] = multi_fronts.duplicate()
	var sup_fronts := Brain.front_analysis(sup_obs)
	var sup_covered := 0
	for rid in multi_fronts:
		if not sup_fronts[rid].attackers.is_empty():
			sup_covered += 1
	var placed_sups: Array = sup_obs.towers.filter(func(tw): return tw.role == "supporter")
	var placed_atks: Array = sup_obs.towers.filter(func(tw): return tw.role == "attacker")
	var sup_near_atk := false
	for s in placed_sups:
		var cov_list := Brain.supporter_covered_list(Vector2i(s.cell), str(s.body_id), placed_atks, placed_sups)
		if cov_list.size() >= 1:
			sup_near_atk = true
	t.check(sup_covered == multi_fronts.size(), "support_architect covers every active hostile front on map 2",
		"covered=%d/%d" % [sup_covered, multi_fronts.size()])
	t.check(not placed_sups.is_empty() and sup_near_atk,
		"support_architect places at least one supporter covering attackers once >= 2 attackers exist",
		"sups=%d atks=%d near=%s" % [placed_sups.size(), placed_atks.size(), str(sup_near_atk)])

	# (a) on PolicyBrain.plan_prep_step (used by strategy_bot.gd) as well
	g._clear_run()
	g.mana = 650.0
	g.stones = 110
	g.camps.preview(1)
	var brain_second_early := false
	for _step in 32:
		var obs := Obs.observe(g, {}, false, false)
		obs["next_wave_fronts"] = multi_fronts.duplicate()
		var fronts := Brain.front_analysis(obs)
		var uncov := Brain.uncovered_fronts(obs, fronts)
		var act := Brain.plan_prep_step(g, obs, "adaptive_generalist", "advanced")
		if str(act.action) == "done":
			break
		if not uncov.is_empty() and str(act.action) == "buy_and_place_body" and Bodies.role(str(act.body_id)) == "attacker":
			var near_r := Obs._nearest_road_for_cell(act.cell, obs.roads)
			if not fronts.get(near_r, {}).get("attackers", []).is_empty():
				brain_second_early = true
		if not _exec(g, act):
			break
	var brain_obs := Obs.observe(g, {}, false, false)
	brain_obs["next_wave_fronts"] = multi_fronts.duplicate()
	var brain_fronts := Brain.front_analysis(brain_obs)
	var brain_cov := 0
	for rid in multi_fronts:
		if not brain_fronts[rid].attackers.is_empty():
			brain_cov += 1
	t.check(not brain_second_early and brain_cov == multi_fronts.size(),
		"PolicyBrain.plan_prep_step covers all active map-2 fronts before stacking a second tower",
		"covered=%d/%d early_second=%s" % [brain_cov, multi_fronts.size(), str(brain_second_early)])

	# (d): Unlocked non-starter families and bodies are chosen without hard-coded starter fallback
	var custom_obs := Obs.observe(g, {}, false, true)
	custom_obs.unlocks.runes = ["poison", "stone", "light"]
	custom_obs.castle_shelf = ["rhythm", "marker", "support_pulse"]
	var picked_fam := Brain.choose_rune_family(g, custom_obs, {"seen_kinds": [], "boss_imminent": false, "attackers": []}, "attacker", 1, "adaptive_generalist", "advanced")
	var picked_nov_fam := Brain.choose_rune_family(g, custom_obs, {"seen_kinds": [], "boss_imminent": false, "attackers": []}, "attacker", 1, "adaptive_generalist", "novice")
	var picked_atk := Brain.choose_castle_body(custom_obs, "attacker", "adaptive_generalist")
	var picked_sup := Brain.choose_castle_body(custom_obs, "supporter", "support_architect")
	t.check(picked_fam in ["poison", "stone", "light"] and picked_nov_fam in ["poison", "stone", "light"],
		"rune selection uses unlocked families with no starter fallback",
		"adv=%s nov=%s" % [picked_fam, picked_nov_fam])
	t.check(picked_atk in ["rhythm", "marker"] and picked_sup == "support_pulse",
		"body selection evaluates unlocked shelf attackers and supporters without hard-coded hunter",
		"atk=%s sup=%s" % [picked_atk, picked_sup])

	# Supporter rune matching: ally-mode supporter prefers the covered attacker's rune family
	var sup_match_obs := Obs.observe(g, {}, false, true)
	sup_match_obs.unlocks.runes = ["fire", "ice", "poison", "water"]
	sup_match_obs.towers = [
		{"tid": 1, "cell": Vector2i(20, 20), "road": 0, "body_id": "rhythm", "body_grade": 2, "role": "attacker",
			"rune_family": "poison", "rune_grade": 3, "families": ["poison"], "graft_count": 0},
		{"tid": 2, "cell": Vector2i(21, 20), "road": 0, "body_id": "support_pulse", "body_grade": 1, "role": "supporter",
			"rune_family": "", "rune_grade": 0, "families": [], "graft_count": 0},
	]
	var cov_fams := Brain.supporter_covered_families(sup_match_obs, sup_match_obs.towers[1])
	var sup_fam := Brain.choose_rune_family(g, sup_match_obs, {"seen_kinds": [], "boss_imminent": false, "attackers": [sup_match_obs.towers[0]]}, "supporter", 1, "support_architect", "advanced", cov_fams)
	t.check(sup_fam == "poison", "ally-mode supporter chooses rune matching covered attacker's family",
		"picked=%s cov_fams=%s" % [sup_fam, str(cov_fams)])

	t.finish()


func _exec(g, act: Dictionary) -> bool:
	match str(act.get("action", "")):
		"buy_and_place_body":
			var slot: int = g.armory.find(null)
			return slot >= 0 and g.buy_body(str(act.body_id), int(act.get("grade", 1))) and g.use_tower_body(slot, act.cell)
		"place_armory":
			return g.use_tower_body(int(act.armory_slot), act.cell)
		"buy_and_socket":
			var tw = _tower(g, int(act.tid))
			var slot: int = g.first_free_inv()
			return tw != null and slot >= 0 and g.buy_rune(str(act.family), int(act.grade)) and g.socket(tw, slot)
		"socket_inv":
			var tw = _tower(g, int(act.tid))
			return tw != null and g.socket(tw, int(act.inv_slot))
		"combine_inv":
			return g.store.combine(int(act.a), int(act.b))
		"combine_tower_rune":
			var tw = _tower(g, int(act.tid))
			if tw == null or tw.rune == null:
				return false
			var donor_slot: int = int(act.get("inv_slot", -1))
			if donor_slot < 0:
				donor_slot = g.first_free_inv()
				if donor_slot < 0 or not g.buy_rune(str(act.family), int(act.grade)):
					return false
			var host_slot: int = g.first_free_inv()
			if host_slot < 0 or not g.unsocket(tw):
				return false
			var combined: bool = g.combine(host_slot, donor_slot)
			return g.socket(tw, host_slot) and combined
		"combine_armory":
			return g.combine_bodies_cross_type(int(act.a), int(act.b))
		"scout":
			if g.world_rt == null:
				return false
			g.world_rt.send_probe(act.cell)
			var guard := 0
			while g.world_rt.probe.moving() and guard < 200:
				g.world_rt.process(0.1, 0.1)
				guard += 1
			return true
		"graft_tower":
			var tw = _tower(g, int(act.tid))
			if tw == null or tw.rune == null or g.store.free_slots() < 2:
				return false
			var dslot: int = int(act.get("inv_slot", -1))
			if dslot < 0:
				dslot = g.first_free_inv()
				if dslot < 0 or not g.buy_rune(str(act.donor_family), int(act.donor_grade)):
					return false
			var hslot: int = g.first_free_inv()
			if hslot < 0 or not g.unsocket(tw):
				return false
			if g.craft_set_base(hslot) and g.craft_add(str(act.slot), dslot, str(act.get("pick", ""))) and g.do_craft():
				return g.socket_output(tw)
			g.craft_clear()
			g.socket(tw, hslot)
			return false
	return false


func _tower(g, tid: int):
	for tw in g.towers:
		if is_instance_valid(tw) and int(tw.tid) == tid:
			return tw
	return null
