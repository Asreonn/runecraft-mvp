extends RefCounted
## Shared held-out validation suite (Anti-Cheat A1-A4 + Scenarios V1-V9) for Gameplay V2 player policies.
## Used identically by `tools/policy_validate.gd` (report generator) and `tests/test_policy_validate.gd` (CI gate).

const PlayerObs := preload("res://tools/player_obs.gd")
const CraftAdvisor := preload("res://tools/craft_advisor.gd")
const PolicyBrain := preload("res://tools/policy_brain.gd")


static func run_suite(game) -> Dictionary:
	var checks: Array[Dictionary] = []
	_run_anticheat(game, checks)
	_run_v1_two_front(game, checks)
	_run_v2_discovered_boss_prep(game, checks)
	_run_v3_artifact_synergy(game, checks)
	_run_v4_merchant_opportunity_cost(game, checks)
	_run_v5_native_vs_off_carrier_graft(game, checks)
	_run_v6_preserve_mana_tower(game, checks)
	_run_v7_leak_adaptation(game, checks)
	_run_v8_supporter_placement(game, checks)
	_run_v9_meaningful_exploration(game, checks)

	var passed := 0
	var v_passed := 0
	var v_total := 0
	for c in checks:
		if bool(c.ok):
			passed += 1
		if str(c.id).begins_with("V"):
			v_total += 1
			if bool(c.ok):
				v_passed += 1
	return {
		"passed": passed,
		"total": checks.size(),
		"v_passed": v_passed,
		"v_total": v_total,
		"checks": checks,
	}


static func _rec(checks: Array[Dictionary], id: String, name: String, ok: bool, detail: String) -> void:
	checks.append({"id": id, "name": name, "ok": ok, "detail": detail})


static func _run_anticheat(game, checks: Array[Dictionary]) -> void:
	var obs := PlayerObs.observe(game, {}, false)
	_rec(checks, "A1", "Fair observation omits omniscient block",
		not bool(obs.is_omniscient) and not obs.has("omniscient"),
		"is_omniscient=%s has_key=%s" % [str(obs.is_omniscient), str(obs.has("omniscient"))])

	var total_camps: int = game.camps.camps.size() if game.camps != null else 0
	var hidden_leaked := false
	for dc in obs.discovered_camps:
		if not bool(game.camps.camps[int(dc.id)].get("discovered", false)):
			hidden_leaked = true
	_rec(checks, "A2", "Undiscovered camps strictly omitted from PlayerObservation",
		not hidden_leaked and obs.discovered_camps.size() < total_camps,
		"discovered=%d total=%d hidden_leaked=%s" % [obs.discovered_camps.size(), total_camps, str(hidden_leaked)])

	# Discover camp 0 and confirm attacks_left IS exposed per 2026-12-02 §3.3
	var cid := 0
	for c in game.camps.camps:
		if not bool(c.get("discovered", false)):
			cid = int(c.id)
			break
	var cell: Vector2i = game.camps.camps[cid].cell
	if game.world_rt != null:
		game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(cell), 4.0))
		game.camps.update_visibility()
	var obs2 := PlayerObs.observe(game, {}, false)
	var found_camp := {}
	for dc in obs2.discovered_camps:
		if int(dc.id) == cid:
			found_camp = dc
			break
	_rec(checks, "A3", "Discovered camp exposes attacks_left, archetype, status, seen_kinds",
		not found_camp.is_empty() and found_camp.has("attacks_left") and int(found_camp.attacks_left) == int(game.camps.camps[cid].attacks_left) and found_camp.has("archetype"),
		"camp=%d obs=%s" % [cid, str(found_camp)])

	var expected_fronts: Array = game.camps.front_roads(int(game.wave) + 1) if game.camps != null and game.camps.roads_v1 else [0]
	_rec(checks, "A4", "next_wave_fronts reveals only wave+1 gate roads",
		obs2.next_wave_fronts == expected_fronts and not obs2.has("schedule"),
		"fronts=%s expected=%s" % [str(obs2.next_wave_fronts), str(expected_fronts)])


static func _base_obs() -> Dictionary:
	return {
		"is_omniscient": false,
		"roads_v1": true,
		"map_index": 1,
		"wave": 4,
		"next_wave": 5,
		"wave_state": "build",
		"can_act": true,
		"wallet": {"mana": 220.0, "stones": 30},
		"castle": {"hp": 20, "max_hp": 20, "cell": Vector2i(32, 32)},
		"next_wave_fronts": [0, 1],
		"roads": {
			0: {"id": 0, "gate": Vector2i(32, 25), "visible_road_cells": [Vector2i(32, 24)], "frontier_cells": [Vector2i(32, 20)],
				"buildable": [{"cell": Vector2i(31, 24), "road": 0, "level": 0, "coverage": 6, "dist_castle": 8.0}]},
			1: {"id": 1, "gate": Vector2i(39, 32), "visible_road_cells": [Vector2i(40, 32)], "frontier_cells": [Vector2i(44, 32)],
				"buildable": [{"cell": Vector2i(40, 31), "road": 1, "level": 0, "coverage": 6, "dist_castle": 8.0}]},
			2: {"id": 2, "gate": Vector2i(32, 39), "visible_road_cells": [Vector2i(32, 40)], "frontier_cells": [Vector2i(32, 44)],
				"buildable": [{"cell": Vector2i(31, 40), "road": 2, "level": 0, "coverage": 6, "dist_castle": 8.0}]},
		},
		"discovered_camps": [],
		"discovered_pois": [],
		"active_merchants": [],
		"castle_shelf": ["hunter", "support_pulse"],
		"towers": [],
		"inventory": [],
		"free_inventory_slots": 20,
		"armory": [],
		"free_armory_slots": 6,
		"artifacts": [],
		"artifact_slot_limit": 6,
		"artifact_slots_free": 6,
		"curses": [],
		"unlocks": {"runes": ["fire", "ice", "electric", "poison", "water", "stone", "light", "blood", "wind", "mana"], "rune_grade_cap": 5, "body_grade_cap": 5, "graft_depth_limit": 5},
		"economy": {"tower_cost": 10, "tower_buys": 2, "rune_buys": {}, "shop_grade_cap": 5, "graft_modifier": 1.0},
		"last_wave": {"leaked_by_road": {}, "seen_kinds_by_road": {}, "tower_damage": {}, "mana_earned_by_tower": {}},
		"probe": {"pos": Vector2(32, 32), "mana_per_tile": 2.0, "sight_radius": 3.5},
	}


static func _run_v1_two_front(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.towers = [
		{"tid": 1, "cell": Vector2i(31, 24), "road": 0, "body_id": "hunter", "body_grade": 2, "role": "attacker",
			"rune": {"rune": "fire", "grade": 2, "grafts": {}}, "rune_family": "fire", "rune_grade": 2, "graft_count": 1, "families": ["fire", "poison"], "last_real": 320.0, "last_mana_earned": 0.0},
		{"tid": 2, "cell": Vector2i(33, 24), "road": 0, "body_id": "hunter", "body_grade": 1, "role": "attacker",
			"rune": {"rune": "ice", "grade": 2, "grafts": {}}, "rune_family": "ice", "rune_grade": 2, "graft_count": 0, "families": ["ice"], "last_real": 180.0, "last_mana_earned": 0.0},
	]
	var fronts := PolicyBrain.front_analysis(obs)
	var adv_road := PolicyBrain.urgent_front(obs, fronts, "multi_front_defender", "advanced")
	var nov_road := PolicyBrain.urgent_front(obs, fronts, "multi_front_defender", "novice")
	var act := PolicyBrain.plan_prep_step(game, obs, "multi_front_defender", "advanced")
	_rec(checks, "V1", "Two-front split: defends uncovered East road (1) instead of over-investing North (0)",
		adv_road == 1 and str(act.action) == "buy_and_place_body" and act.cell == Vector2i(40, 31) and nov_road == 0,
		"adv_road=%d act=%s cell=%s nov_road=%d" % [adv_road, str(act.action), str(act.get("cell")), nov_road])


static func _run_v2_discovered_boss_prep(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.towers = [
		{"tid": 1, "cell": Vector2i(31, 24), "road": 0, "body_id": "hunter", "body_grade": 1, "role": "attacker",
			"rune": {"rune": "fire", "grade": 1, "grafts": {}}, "rune_family": "fire", "rune_grade": 1, "graft_count": 0, "families": ["fire"], "last_real": 100.0, "last_mana_earned": 0.0},
		{"tid": 2, "cell": Vector2i(40, 31), "road": 1, "body_id": "hunter", "body_grade": 1, "role": "attacker",
			"rune": {"rune": "fire", "grade": 1, "grafts": {}}, "rune_family": "fire", "rune_grade": 1, "graft_count": 0, "families": ["fire"], "last_real": 100.0, "last_mana_earned": 0.0},
	]
	obs.discovered_camps = [
		{"id": 1, "cell": Vector2i(48, 32), "road": 1, "archetype": "fortress", "attacks_left": 1, "status": "standing", "seen_kinds": ["brute", "armored"]},
	]
	var fronts := PolicyBrain.front_analysis(obs)
	var adv_road := PolicyBrain.urgent_front(obs, fronts, "adaptive_generalist", "advanced")
	var chosen_fam := PolicyBrain.choose_rune_family(game, obs, fronts[1], "attacker", 2, "adaptive_generalist", "advanced")
	_rec(checks, "V2", "Discovered Fortress with attacks_left==1 triggers boss/anti-armor prep on that front",
		adv_road == 1 and bool(fronts[1].boss_imminent) and chosen_fam in ["stone", "poison", "fire", "blood"],
		"adv_road=%d boss_imminent=%s chosen_fam=%s" % [adv_road, str(fronts[1].boss_imminent), chosen_fam])


static func _run_v3_artifact_synergy(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.towers = [
		{"tid": 1, "cell": Vector2i(31, 24), "road": 0, "body_id": "hunter", "body_grade": 2, "role": "attacker",
			"rune": {"rune": "fire", "grade": 2, "grafts": {}}, "rune_family": "fire", "rune_grade": 2, "graft_count": 2, "families": ["fire", "poison", "stone"], "last_real": 200.0, "last_mana_earned": 0.0},
		{"tid": 2, "cell": Vector2i(40, 31), "road": 1, "body_id": "hunter", "body_grade": 2, "role": "attacker",
			"rune": {"rune": "electric", "grade": 2, "grafts": {}}, "rune_family": "electric", "rune_grade": 2, "graft_count": 1, "families": ["electric", "ice"], "last_real": 200.0, "last_mana_earned": 0.0},
		{"tid": 3, "cell": Vector2i(31, 40), "road": 2, "body_id": "hunter", "body_grade": 2, "role": "attacker",
			"rune": {"rune": "wind", "grade": 2, "grafts": {}}, "rune_family": "wind", "rune_grade": 2, "graft_count": 1, "families": ["wind", "blood"], "last_real": 200.0, "last_mana_earned": 0.0},
	]
	var pick_v2 := PolicyBrain.choose_artifact(game, obs, ["C01", "N25", "S05"], "mechanic_crafter", "advanced")
	var pick_live := PolicyBrain.choose_artifact(game, obs, ["S05", "R01", "C02"], "mechanic_crafter", "advanced")
	var pick_nov := PolicyBrain.choose_artifact(game, obs, ["C01", "N25", "S05"], "mechanic_crafter", "novice")
	_rec(checks, "V3", "Artifact synergy choice selects Elemental Covenant / Graft Ledger over blind first option",
		str(pick_v2.id) == "N25" and str(pick_live.id) == "R01" and str(pick_nov.id) == "C01",
		"v2=%s live=%s novice=%s" % [str(pick_v2.id), str(pick_live.id), str(pick_nov.id)])


static func _run_v4_merchant_opportunity_cost(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.wallet = {"mana": 100.0, "stones": 14}
	obs.economy.tower_cost = 10
	obs.towers = [
		{"tid": 1, "cell": Vector2i(31, 24), "road": 0, "body_id": "hunter", "body_grade": 1, "role": "attacker",
			"rune": {"rune": "fire", "grade": 1, "grafts": {}}, "rune_family": "fire", "rune_grade": 1, "graft_count": 0, "families": ["fire"], "last_real": 90.0, "last_mana_earned": 0.0},
	]
	# Overpriced off-build G1 rune for 12 stones while East front is completely uncovered!
	var bad_offer := {"id": "m1_0", "type": "rune", "item": {"rune": "golem", "grade": 1, "grafts": {}}, "price": 12, "currency": "stones"}
	var adv_eval := PolicyBrain.evaluate_merchant_offer(game, obs, bad_offer, "adaptive_generalist", "advanced")
	var nov_eval := PolicyBrain.evaluate_merchant_offer(game, obs, bad_offer, "adaptive_generalist", "novice")
	_rec(checks, "V4", "Poor merchant opportunity cost declined before uncovered 2-front wave",
		not bool(adv_eval.buy) and bool(nov_eval.buy),
		"adv_buy=%s (net=%.1f) nov_buy=%s" % [str(adv_eval.buy), float(adv_eval.net), str(nov_eval.buy)])


static func _run_v5_native_vs_off_carrier_graft(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	var host := {"rune": "electric", "grade": 2, "grafts": {}}
	var cands := [
		{"slot": "chain", "donor": {"rune": "water", "grade": 3, "pick": "hydrostatic_head", "grafts": {}}, "already_owned": false},
		{"slot": "chain", "donor": {"rune": "ice", "grade": 2, "pick": "chill", "grafts": {}}, "already_owned": false},
	]
	var chosen := CraftAdvisor.choose_best_graft(game, obs, host, cands, {"policy_id": "mechanic_crafter", "seen_kinds": ["fast"]})
	_rec(checks, "V5", "Crafting intelligence selects native-carrier ice:chill over expensive/off-carrier option",
		bool(chosen.get("legal", false)) and str(chosen.donor.rune) == "ice" and not bool(chosen.off_carrier),
		"chosen=%s off_carrier=%s score=%.1f" % [str(chosen.get("reason", "")), str(chosen.get("off_carrier")), float(chosen.get("score", -1))])


static func _run_v6_preserve_mana_tower(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.next_wave_fronts = [0]
	obs.towers = [
		{"tid": 10, "cell": Vector2i(31, 24), "road": 0, "body_id": "hunter", "body_grade": 1, "role": "attacker",
			"rune": {"rune": "mana", "grade": 2, "grafts": {}}, "rune_family": "mana", "rune_grade": 2, "graft_count": 0, "families": ["mana"], "last_real": 18.0, "last_mana_earned": 65.0},
		{"tid": 11, "cell": Vector2i(31, 40), "road": 2, "body_id": "hunter", "body_grade": 1, "role": "attacker",
			"rune": {"rune": "fire", "grade": 1, "grafts": {}}, "rune_family": "fire", "rune_grade": 1, "graft_count": 0, "families": ["fire"], "last_real": 45.0, "last_mana_earned": 0.0},
	]
	var adv_sell := PolicyBrain.choose_sell_candidate(obs, "economy_specialist", "advanced")
	var nov_sell := PolicyBrain.choose_sell_candidate(obs, "economy_specialist", "novice")
	_rec(checks, "V6", "Preserves profitable frontline Mana tower (+65 mana/wave) over quiet back tower",
		int(adv_sell.tid) == 11 and int(nov_sell.tid) == 10,
		"adv_sell_tid=%d (%s) nov_sell_tid=%d" % [int(adv_sell.tid), str(adv_sell.reason), int(nov_sell.tid)])


static func _run_v7_leak_adaptation(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.next_wave_fronts = [2]
	obs.last_wave = {
		"leaked_by_road": {2: 4},
		"seen_kinds_by_road": {2: ["fast", "support"]},
		"tower_damage": {},
		"mana_earned_by_tower": {},
	}
	var fronts := PolicyBrain.front_analysis(obs)
	var fam := PolicyBrain.choose_rune_family(game, obs, fronts[2], "attacker", 2, "adaptive_generalist", "advanced")
	_rec(checks, "V7", "Leak adaptation vs fast raiders + support healers chooses CC/anti-heal family",
		int(fronts[2].prev_leaks) == 4 and fam in ["poison", "ice", "wind", "blood", "light"],
		"leaks=%d chosen_fam=%s" % [int(fronts[2].prev_leaks), fam])


static func _run_v8_supporter_placement(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.towers = [
		{"tid": 1, "cell": Vector2i(20, 20), "road": 0, "body_id": "hunter", "body_grade": 2, "role": "attacker", "rune_grade": 2, "graft_count": 0, "families": ["fire"]},
		{"tid": 2, "cell": Vector2i(22, 20), "road": 0, "body_id": "hunter", "body_grade": 2, "role": "attacker", "rune_grade": 2, "graft_count": 0, "families": ["electric"]},
		{"tid": 3, "cell": Vector2i(21, 22), "road": 0, "body_id": "hunter", "body_grade": 2, "role": "attacker", "rune_grade": 2, "graft_count": 0, "families": ["ice"]},
	]
	obs.roads = {
		0: {
			"id": 0, "gate": Vector2i(32, 25), "visible_road_cells": [Vector2i(21, 19)], "frontier_cells": [],
			"buildable": [
				{"cell": Vector2i(38, 38), "road": 0, "level": 0, "coverage": 2, "dist_castle": 10.0},
				{"cell": Vector2i(21, 21), "road": 0, "level": 0, "coverage": 5, "dist_castle": 15.0},
			],
		},
	}
	var adv_sup := PolicyBrain.choose_supporter_cell(obs, "support_pulse", "advanced")
	var nov_sup := PolicyBrain.choose_supporter_cell(obs, "support_pulse", "novice")
	_rec(checks, "V8", "Supporter placement covers all 3 clustered attackers instead of isolated edge tile",
		adv_sup.cell == Vector2i(21, 21) and int(adv_sup.covered_attackers) == 3 and int(nov_sup.covered_attackers) == 0,
		"adv=%s (cov=%d) nov=%s (cov=%d)" % [str(adv_sup.cell), int(adv_sup.covered_attackers), str(nov_sup.cell), int(nov_sup.covered_attackers)])


static func _run_v9_meaningful_exploration(game, checks: Array[Dictionary]) -> void:
	var obs := _base_obs()
	obs.towers = [
		{"tid": 1, "cell": Vector2i(31, 24), "road": 0, "body_id": "hunter", "body_grade": 1, "role": "attacker", "rune_grade": 2, "graft_count": 0, "families": ["fire"]},
		{"tid": 2, "cell": Vector2i(40, 31), "road": 1, "body_id": "hunter", "body_grade": 1, "role": "attacker", "rune_grade": 2, "graft_count": 0, "families": ["ice"]},
	]
	obs.discovered_pois = [
		{"id": "poi_wt_1", "kind": "watchtower", "cell": Vector2i(36, 28), "costs": {"mana": 20.0, "stones": 4}},
	]
	var act_poi := PolicyBrain.choose_exploration_action(obs, "explorer", "advanced")
	obs.discovered_pois = []
	var act_scout := PolicyBrain.choose_exploration_action(obs, "explorer", "advanced")
	var act_nov := PolicyBrain.choose_exploration_action(obs, "explorer", "novice")
	_rec(checks, "V9", "Meaningful exploration activates visible Watchtower or scouts road frontier",
		str(act_poi.action) == "interact_poi" and str(act_poi.kind) == "watchtower" and str(act_scout.action) == "scout" and str(act_nov.action) == "none",
		"poi=%s scout=%s nov=%s" % [str(act_poi.action), str(act_scout.action), str(act_nov.action)])
