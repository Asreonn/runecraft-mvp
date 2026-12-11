extends RefCounted
## Utility planner for the campaign instrument. Only the observation and public quotes enter a decision.
const Brain := preload("res://tools/policy_brain.gd")
const Advisor := preload("res://tools/craft_advisor.gd")
const Bodies := preload("res://scripts/bodies.gd")
const RuneModes := preload("res://scripts/rune_modes.gd")
const Quotes := preload("res://tools/progression/quotes.gd")

var candidates: Array[Dictionary] = []
var obs: Dictionary
var policy: String
var tier: String
var fronts: Dictionary
var mana: float
var stones: int
var urgent: int
var graft_legality := {}


func decide(game, observation: Dictionary, strategy: String, competence: String) -> Dictionary:
	candidates.clear()
	obs = observation
	policy = strategy
	tier = competence
	mana = float(obs.wallet.mana)
	stones = int(obs.wallet.stones)
	fronts = Brain.front_analysis(obs)
	urgent = Brain.urgent_front(obs, fronts, policy, tier)
	if not obs.can_act:
		return {"action": "done", "reason": "actions_locked"}
	if policy == "deliberate_loss":
		return _deliberate_loss(game)

	_bodies(game)
	_runes(game)
	_exploration()
	_merchants(game)
	candidates.sort_custom(func(a, b): return float(a.score) > float(b.score))
	var threshold := 18.0 if tier == "advanced" else (23.0 if tier == "competent" else 32.0)
	for c in candidates:
		if c.blocked == "" and float(c.score) >= threshold:
			return c
	for c in candidates:
		if c.blocked == "":
			return {"action": "done", "reason": "best_legal_below_threshold", "threshold": threshold}
	return {"action": "done", "reason": "no_legal_candidate", "threshold": threshold}


func _deliberate_loss(game) -> Dictionary:
	# Test early XP farming with one cheap starter, no repairs, upgrades or other investments.
	if int(obs.wave) == 0 and obs.towers.is_empty():
		_bodies(game)
		var best := {}
		for candidate in candidates:
			if candidate.blocked != "" or candidate.get("road", -1) != urgent:
				continue
			if best.is_empty() or int(candidate.stone_cost) < int(best.stone_cost):
				best = candidate
		if not best.is_empty():
			return best
	elif int(obs.wave) == 0 and not obs.towers.is_empty() and obs.towers[0].rune == null:
		_runes(game)
		var best := {}
		for candidate in candidates:
			if candidate.action != "buy_and_socket" or candidate.grade != 1 or candidate.blocked != "":
				continue
			if best.is_empty() or float(candidate.score) > float(best.score):
				best = candidate
		if not best.is_empty():
			return best
	return {"action": "done", "reason": "deliberate_loss_starter_only"}


func _offer(action: Dictionary, score: float, mana_cost := 0.0, stone_cost := 0, blocked := "") -> void:
	action["score"] = snappedf(score, 0.01)
	action["mana_cost"] = mana_cost
	action["stone_cost"] = stone_cost
	if blocked == "" and mana_cost > mana + 0.00001:
		blocked = "insufficient_mana"
	if blocked == "" and stone_cost > stones:
		blocked = "insufficient_stones"
	if blocked == "" and obs.get("rejected_actions", {}).has(action_key(action)):
		blocked = "engine_rejected_this_prep"
	action["blocked"] = blocked
	candidates.append(action)


func _pressure(road: int) -> float:
	var f: Dictionary = fronts.get(road, {})
	var pressure := 1.0
	if f.get("is_next_front", false):
		pressure += 0.27
	if road == urgent:
		pressure += 0.22
	if tier == "advanced":
		pressure += minf(0.42, 0.07 * float(f.get("prev_leaks", 0)))
		if f.get("boss_imminent", false):
			pressure += 0.24
	return pressure


func _bodies(game) -> void:
	var body_options: Array = obs.armory.duplicate()
	for bid in obs.castle_shelf:
		body_options.append({"body_id": bid, "role": Bodies.role(bid), "grade": 1, "slot": -1})
		for g in range(2, int(obs.unlocks.body_grade_cap)):
			body_options.append({"body_id": bid, "role": Bodies.role(bid), "grade": g, "slot": -1})
	var at_cap: bool = obs.get("tower_cap_reached", false)
	var front_count: int = obs.towers.filter(func(t): return t.role == "attacker").size()
	var supporter_count: int = obs.towers.filter(func(t): return t.role == "supporter").size()
	var defended: int = fronts.values().filter(func(f): return not f.attackers.is_empty()).size()
	var target_opening_fronts: int = mini(3, fronts.size())
	var uncov: Array[int] = Brain.uncovered_fronts(obs, fronts)
	var uncov_next: Array[int] = []
	for ur in uncov:
		if bool(fronts[ur].get("is_next_front", false)):
			uncov_next.append(ur)
	var threat_high: bool = Brain.next_wave_threat_exceeds_dps(obs, fronts)
	var atk_cost: int = int(obs.economy.get("attacker_cost", obs.economy.tower_cost))
	var split_counters: bool = bool(obs.economy.get("split_counters", false))
	var opening_reserve_atk: int = Brain.opening_front_reserve(obs, fronts, true)
	var opening_reserve_sup: int = Brain.opening_front_reserve(obs, fronts, not split_counters)
	var empty_attackers: int = obs.towers.filter(func(t): return t.role == "attacker" and t.rune == null).size()
	var empty_supporters: int = obs.towers.filter(func(t): return t.role == "supporter" and t.rune == null).size()
	var rune_needed := maxi(0, empty_attackers + 1 - obs.inventory.size())
	var cheapest_rune := INF
	for family in obs.unlocks.runes:
		cheapest_rune = minf(cheapest_rune, float(Quotes.rune(game, family, 1)))
	if cheapest_rune == INF:
		cheapest_rune = 40.0
	var sup_cap: int = mini(3, maxi(1, front_count - 1)) if policy == "support_architect" else (front_count / 2)

	for b in body_options:
		var owned := int(b.slot) >= 0
		var cost := 0 if owned else int(Quotes.body(game, b.body_id, b.grade))
		var available := "" if owned or obs.free_armory_slots > 0 else "armory_full"
		var placing := {"action": "place_armory" if owned else "buy_and_place_body",
			"body_id": b.body_id, "grade": b.grade, "armory_slot": b.slot}
		var b_score: float = Advisor.score_body(str(b.body_id), int(b.grade), obs, policy)
		for t in obs.towers:
			if t.role != b.role:
				continue
			if t.rune == null and t.role == "attacker":
				continue
			if owned and t.body_id == b.body_id and int(b.grade) > int(t.body_grade):
				_offer(placing.merged({"cell": t.cell, "tid": t.tid, "reason": "equip_higher_grade_body"}),
					(58.0 + 6.0 * float(t.rune_grade)) * _pressure(int(t.road)))
			elif owned and t.body_id != b.body_id and uncov_next.is_empty():
				var cur_score: float = Advisor.score_body(str(t.body_id), int(t.body_grade), obs, policy)
				if b_score > cur_score * 1.18:
					_offer(placing.merged({"cell": t.cell, "tid": t.tid, "reason": "swap_stronger_body"}),
						(50.0 + 5.0 * float(t.rune_grade)) * _pressure(int(t.road)))
			if t.body_id != b.body_id or int(t.body_grade) >= int(obs.unlocks.body_grade_cap):
				continue
			if t.body_grade != b.grade:
				continue
			var opening_complete: bool = uncov.is_empty() and defended >= target_opening_fronts
			var stone_relief: float = clampf(float(stones) / maxf(1.0, float(cost) * 1.5), 1.0, 2.0) if (cost > 0 and opening_complete) else 1.0
			var gain := (28.0 + 6.5 * float(t.rune_grade) + 3.5 * float(t.graft_count)) * _pressure(int(t.road))
			if opening_complete and threat_high:
				gain += 8.0
			if opening_complete and cost > 0 and stones >= int(float(cost) * 1.5):
				gain += 8.0
			if not owned and not opening_complete and int(b.grade) >= 2:
				gain *= 0.72
			if not owned and b.role == "supporter":
				# Merging a supporter body gives small marginal DPS compared to attacker bodies/merges.
				gain *= 0.42
			gain *= (1.35 if policy == "concentrated_builder" else 1.0) / (1.0 + float(cost) * (0.020 if opening_complete else 0.027) / stone_relief)
			var merge_block := available
			var merge_reserve := opening_reserve_sup if b.role == "supporter" else opening_reserve_atk
			if not owned and merge_reserve > 0 and tier != "novice":
				if policy in ["concentrated_builder", "artifact_adapter"]:
					merge_block = "establish_opening_fronts_before_paid_merges"
				elif not uncov.is_empty():
					merge_block = "establish_opening_fronts_before_paid_merges"
				elif stones - cost < merge_reserve:
					merge_block = "reserve_for_opening_front"
			_offer(placing.merged({"cell": t.cell, "tid": t.tid, "reason": "merge_matching_body"}), gain, 0.0, cost, merge_block)
		if not owned and int(b.grade) > 1:
			continue
		var blocked := available
		if at_cap:
			blocked = "tower_limit"
		if b.role == "supporter":
			if front_count < 2 and tier != "novice":
				continue
			if supporter_count >= sup_cap and not owned:
				continue
			if not uncov.is_empty():
				blocked = "reserve_for_opening_front"
			elif not owned and empty_supporters > 0:
				blocked = "socket_existing_supporter_first"
			elif not owned and opening_reserve_sup > 0 and stones - cost < opening_reserve_sup:
				blocked = "reserve_for_opening_front"
			var support := Brain.choose_supporter_cell(obs, str(b.body_id), tier)
			var allow_single_sup: bool = (policy == "support_architect") and (supporter_count == 0 or (defended >= target_opening_fronts and front_count >= 3 and int(support.get("fresh_attackers", 0)) >= 1))
			var min_cov := 1 if (owned or allow_single_sup) else 2
			if support.cell != null and int(support.covered_attackers) >= min_cov and (int(support.get("fresh_attackers", 1)) > 0 or supporter_count == 0 or owned):
				var potency_scale := clampf(b_score / 1.45, 0.78, 1.85)
				var base_sup := (44.0 + 15.0 * int(support.covered_attackers) + 6.0 * int(support.get("fresh_attackers", 0))) if policy == "support_architect" else (28.0 + 13.0 * int(support.covered_attackers) + 5.0 * int(support.get("fresh_attackers", 0)))
				var value := base_sup * potency_scale * (1.0 + 0.22 * (int(b.grade) - 1)) / (1.0 + float(cost) * (0.018 if policy == "support_architect" else 0.025))
				if owned:
					value += 16.0
				_offer(placing.merged({"cell": support.cell, "reason": "support_attacker_cluster", "coverage": support.covered_attackers}), value, 0.0, cost, blocked)
			continue
		for road in fronts:
			var f: Dictionary = fronts[road]
			var attackers: int = f.attackers.size()
			# Never pre-build onto an unannounced, un-attacked, camp-free road (1 of 4 roads is peaceful!)
			if attackers == 0 and not bool(f.get("hostile", false)):
				continue
			var cell = Brain.choose_build_cell(obs, int(road), policy, tier)
			if cell == null:
				continue
			var road_block := blocked
			if road_block == "" and tier != "novice" and attackers > 0 and not at_cap:
				if not uncov.is_empty():
					road_block = "cover_all_hostile_fronts_first"
				elif not owned and opening_reserve_atk > 0 and stones - cost < opening_reserve_atk:
					road_block = "reserve_for_opening_front"
			var expected_cost := float(rune_needed) * cheapest_rune
			var value := (30.0 + minf(6.0, maxf(0.0, float(f.deficit))) * 3.8) * _pressure(int(road))
			var body_mult := clampf(b_score / 1.85, 0.75, 1.85) if tier == "advanced" else 1.0
			if f.is_next_front and attackers == 0:
				value = (138.0 + maxf(0.0, float(f.deficit)) * 4.5) * (0.85 + 0.15 * body_mult) if tier != "novice" or int(road) == urgent else 58.0
			elif bool(f.get("hostile", false)) and attackers == 0:
				value = (112.0 + float(f.get("prev_leaks", 0)) * 10.0 + float(f.attacks_left_sum) * 3.5) * (0.85 + 0.15 * body_mult)
			else:
				if not f.is_next_front:
					value *= 0.54
				if policy == "concentrated_builder" and attackers > 0:
					value *= 0.78
				if defended < target_opening_fronts and attackers >= 2:
					value *= 0.68
				value *= clampf(body_mult, 0.85, 1.35)
				var stone_relief: float = clampf(float(stones) / maxf(1.0, float(cost) * 1.6), 1.0, 1.8) if cost > 0 else 1.4
				value *= (1.0 + 0.24 * (int(b.grade) - 1)) / (1.0 + (float(cost) * 0.022 + 0.10 * float(front_count)) / stone_relief)
				if threat_high and f.is_next_front and tier != "novice" and (defended >= target_opening_fronts or stones >= cost * 3):
					value += 10.0
				if stones >= cost * 2 and f.is_next_front and tier != "novice":
					value += 8.0
				if attackers == 1 and int(f.get("prev_leaks", 0)) > 0 and tier != "novice":
					value += 22.0 + minf(18.0, float(f.get("prev_leaks", 0)) * 5.0)
			if policy == "multi_front_defender" and attackers == 0:
				value *= 1.13
			if owned:
				value += 14.0
			_offer(placing.merged({"cell": cell, "road": road, "reason": "expand_front"}), value, expected_cost, cost, road_block)

	for a in obs.armory:
		for b in obs.armory:
			if a.slot == b.slot or a.grade != b.grade or int(a.grade) >= int(obs.unlocks.body_grade_cap):
				continue
			var cross: bool = a.body_id != b.body_id
			if cross and ("N15" not in obs.artifacts or a.role != b.role):
				continue
			_offer({"action": "combine_armory", "a": a.slot, "b": b.slot, "cross_type": cross,
				"body_id": a.body_id, "grade": int(a.grade) + 1, "reason": "merge_spare_bodies"}, 45.0 if uncov.is_empty() and front_count >= 3 else 14.0)


func _runes(game) -> void:
	var gcap: int = obs.unlocks.rune_grade_cap
	var open_slots: int = obs.free_inventory_slots
	var empty_attackers: int = obs.towers.filter(func(t): return t.role == "attacker" and t.rune == null).size()
	var has_spare_rune: bool = not obs.inventory.is_empty()
	var uncov: Array[int] = Brain.uncovered_fronts(obs, fronts)
	var uncov_next: Array[int] = []
	for ur in uncov:
		if bool(fronts[ur].get("is_next_front", false)):
			uncov_next.append(ur)
	var cheapest_rune := INF
	for family in obs.unlocks.runes:
		cheapest_rune = minf(cheapest_rune, float(Quotes.rune(game, family, 1)))
	if cheapest_rune == INF:
		cheapest_rune = 40.0
	var atk_cost: int = maxi(1, int(obs.economy.get("attacker_cost", obs.economy.tower_cost)))
	var coverable_uncov: int = mini(uncov.size(), stones / atk_cost)
	var uncov_need_runes: int = maxi(0, coverable_uncov - obs.inventory.size())
	var mana_reserve_uncov: float = 0.0
	if tier != "novice" and not obs.get("tower_cap_reached", false) and uncov_need_runes > 0:
		mana_reserve_uncov = float(uncov_need_runes) * cheapest_rune

	for i in obs.inventory.size():
		var a: Dictionary = obs.inventory[i]
		if int(a.grade) >= gcap:
			continue
		for j in range(i + 1, obs.inventory.size()):
			var b: Dictionary = obs.inventory[j]
			if b.rune == a.rune and b.grade == a.grade:
				_offer({"action": "combine_inv", "a": a.slot, "b": b.slot, "family": a.rune,
					"grade": int(a.grade) + 1, "reason": "combine_owned_runes"}, 42.0 + 4.0 * int(a.grade),
					float(game.combine_fee(int(a.grade))), 0, _combine_block(game, a.node, b.node))

	for t in obs.towers:
		var f: Dictionary = fronts.get(int(t.road), {})
		var pressure := _pressure(int(t.road))
		var grade: int = t.rune_grade
		var empty := grade == 0
		var role_mult := (0.78 if empty else 0.35) if t.role == "supporter" else 1.0
		var need := {"role": t.role, "seen_kinds": f.get("seen_kinds", []), "boss_imminent": f.get("boss_imminent", false),
			"front_attackers": f.get("attackers", []).size()}
		if t.role == "supporter":
			need["covered_families"] = Brain.supporter_covered_families(obs, t)
		var grafted: bool = not empty and (t.graft_count > 0 or t.rune.has("root_replacement"))
		if not empty and grade < gcap:
			_offer_tower_combine(game, t, pressure * role_mult, open_slots, mana_reserve_uncov)
		for item in obs.inventory:
			if not empty and int(item.grade) <= grade:
				continue
			_upgrade(game, t, item.node, int(item.slot), 0.0,
				pressure * role_mult * Advisor.score_rune_for_need(game, obs, item.rune, int(item.grade), need, policy),
				grafted, "", false, mana_reserve_uncov)

		for want in range(grade + 1, gcap + 1):
			var families: Array = obs.unlocks.runes if empty or not grafted else [t.rune_family]
			var default_novice := str(obs.unlocks.runes[0]) if not obs.unlocks.runes.is_empty() else "fire"
			for fam in families:
				# Never overwrite a supporter's already-matching ally rune with a non-matching family!
				if t.role == "supporter" and not empty:
					var cov_f: Dictionary = need.get("covered_families", {})
					if float(cov_f.get(t.rune_family, 0.0)) > 0.0 and float(cov_f.get(fam, 0.0)) <= 0.0:
						continue
				var cost: float = float(Quotes.rune(game, fam, want))
				var value := Advisor.score_rune_for_need(game, obs, fam, want, need, policy)
				if policy == "artifact_adapter" and not obs.artifacts.is_empty():
					# The existing advisor measures the visible artifact/build fit.
					value *= 1.15 if fam in ["fire", "poison", "blood"] and ("R02" in obs.artifacts or "L05" in obs.artifacts) else 1.0
					value *= 1.20 if fam == "mana" and ("N10" in obs.artifacts or "N12" in obs.artifacts) else 1.0
				if tier == "novice":
					value = 26.0 if fam == default_novice else 20.0
				var upg_block := "" if open_slots > 0 else "inventory_full"
				if upg_block == "" and not empty and mana_reserve_uncov > 0.0 and mana - cost < mana_reserve_uncov:
					upg_block = "reserve_mana_for_uncovered_fronts"
				_upgrade(game, t, {"rune": fam, "grade": want, "grafts": {}}, -1, cost,
					value * pressure * role_mult, grafted, upg_block,
					(empty_attackers > 1 and not has_spare_rune) or mana_reserve_uncov > 0.0, mana_reserve_uncov)
		if not empty and open_slots > 0:
			_grafts(game, t, f, pressure * role_mult, mana_reserve_uncov)


func _offer_tower_combine(game, t: Dictionary, pressure: float, free_slots: int, mana_reserve := 0.0) -> void:
	var grade: int = t.rune_grade
	var family: String = t.rune_family
	var fee: float = float(game.combine_fee(grade))
	var value := (64.0 + 22.0 * grade + 8.0 * int(t.graft_count)) * pressure
	value *= 1.18 if policy == "concentrated_builder" else 1.0
	var act := {"action": "combine_tower_rune", "tid": t.tid, "family": family, "grade": grade,
		"reason": "merge_with_same_grade_to_preserve_recipe"}
	for item in obs.inventory:
		if item.grade == grade and item.rune == family:
			var blocked := _combine_block(game, t.rune, item.node) if free_slots > 0 else "inventory_full"
			if blocked == "" and mana_reserve > 0.0 and mana - fee < mana_reserve:
				blocked = "reserve_mana_for_uncovered_fronts"
			_offer(act.merged({"inv_slot": item.slot}), value, fee, 0, blocked)
	if family in obs.unlocks.runes:
		var cost: float = fee + float(Quotes.rune(game, family, grade))
		var score := value / (1.0 + cost / (220.0 if tier == "advanced" else 105.0))
		var blocked := "" if free_slots >= 2 else "inventory_full"
		if blocked == "" and mana_reserve > 0.0 and mana - cost < mana_reserve:
			blocked = "reserve_mana_for_uncovered_fronts"
		_offer(act.merged({"inv_slot": -1}), score, cost, 0, blocked)


static func _combine_block(game, first: Dictionary, second: Dictionary) -> String:
	if first.get("root_replacement") is Dictionary and second.get("root_replacement") is Dictionary:
		return "both_runes_replace_root"
	var merged := {"rune": first.rune, "grade": int(first.grade) + 1,
		"grafts": first.grafts.merged(second.grafts), "root_replacement": first.get("root_replacement", second.get("root_replacement"))}
	return "" if game.store.graft_slots_open(merged, merged.grafts) else "inactive_graft_slot"


func _upgrade(game, t: Dictionary, node: Dictionary, slot: int, cost: float, value: float, grafted: bool,
		blocked: String, reserve_for_other_tower := false, mana_reserve := 0.0) -> void:
	var grade: int = t.rune_grade
	var improvement := int(node.grade) - grade
	var currency_discount := 1.0 + cost / (115.0 if tier == "advanced" else 80.0)
	var score := (25.0 + value * 0.65) * (1.0 + 0.60 * (improvement - 1)) / currency_discount
	score += (64.0 if grade == 0 else 0.0) + (15.0 if slot >= 0 else 0.0)
	if grade == 0 and slot < 0 and int(node.grade) > 1:
		var min_keep: float = maxf(40.0 if reserve_for_other_tower else 0.0, mana_reserve)
		if t.role == "supporter":
			# Supporters gain full ally-tag amp at G1 (40 mana); save mana for attacker G3/G4 unless overflowing.
			if mana < 240.0:
				score -= 36.0
		elif min_keep > 0.0 and mana - cost < min_keep:
			score -= 42.0
		elif int(node.grade) == 2 and tier != "novice":
			score += 18.0
	var result := {"action": "socket_inv" if slot >= 0 else "buy_and_socket",
		"tid": t.tid, "inv_slot": slot, "family": node.rune, "grade": node.grade,
		"reason": "fill_empty_tower" if grade == 0 else "higher_grade_root"}
	if grade > 0 and policy == "concentrated_builder":
		score *= 1.18
	if grafted:
		result.action = "upgrade_rune_root_replace"
		result.reason = "preserve_grafted_root"
		var valid: Dictionary = game.store.can_root_replace(node, t.rune)
		if not valid.ok:
			blocked = str(valid.get("code", "invalid_root_replacement"))
		var returns := int(node.get("root_replacement") is Dictionary)
		for donors in node.get("grafts", {}).values():
			returns += donors.size()
		var return_room: int = obs.free_inventory_slots - 1 + int(slot >= 0 and game.inv_open(slot))
		if obs.free_inventory_slots < (2 if slot < 0 else 1) or returns > return_room:
			blocked = "inventory_full"
		cost += float(game.craft_fee_for(node, t.rune, {}))
		score *= 0.89
	_offer(result, score, cost, 0, blocked)


func _grafts(game, t: Dictionary, front: Dictionary, pressure: float, mana_reserve := 0.0) -> void:
	var limit := 2 if tier == "novice" else (3 if tier == "competent" else 4)
	if policy == "mechanic_crafter":
		limit += 1
	if int(t.graft_count) >= limit or (tier == "novice" and int(t.rune_grade) < 2):
		return
	var donors: Array = obs.inventory.duplicate()
	var max_donor_g: int = 1
	if tier == "advanced":
		max_donor_g = 3 if (int(obs.unlocks.rune_grade_cap) >= 4 and mana >= 280.0) else 2
	max_donor_g = mini(max_donor_g, int(obs.unlocks.rune_grade_cap))
	if obs.free_inventory_slots >= 2:
		for fam in obs.unlocks.runes:
			for grade in range(1, max_donor_g + 1):
				donors.append({"node": {"rune": fam, "grade": grade, "grafts": {}}, "slot": -1})
	var ctx := {"seen_kinds": front.get("seen_kinds", []), "boss_imminent": front.get("boss_imminent", false),
		"policy_id": policy, "tower_role": t.role}
	var active_root := RuneModes.effective_root(t.rune)
	for ability in game.open_abilities(active_root):
		var target_slot := str(ability.id)
		if t.rune.get("grafts", {}).get(target_slot, []).size() >= 2:
			continue
		for raw in donors:
			var donor: Dictionary = raw.node.duplicate(true)
			if donor.rune == t.rune_family:
				continue
			var pick: String = game.store.default_pick(donor)
			if pick == "":
				continue
			var split: Array = game.store.pick_split(donor, pick)
			donor = split[0]
			ctx["already_owned"] = int(raw.slot) >= 0
			var space: int = obs.free_inventory_slots - (0 if ctx.already_owned else 1)
			if game.rl.node_depth(donor) > int(obs.unlocks.graft_depth_limit) or split[1].size() > space:
				continue
			var fee: float = float(game.craft_fee_for(t.rune, null, {target_slot: [donor]}))
			var cost: float = fee + (0.0 if ctx.already_owned else float(Quotes.rune(game, donor.rune, donor.grade)))
			var action := {"action": "graft_tower", "tid": t.tid, "slot": target_slot,
				"donor_family": donor.rune, "donor_grade": donor.grade, "inv_slot": raw.slot,
				"pick": pick, "reason": "graft_marginal_utility"}
			if cost > mana:
				_offer(action, 0.0, cost)
				continue
			if mana_reserve > 0.0 and mana - cost < mana_reserve:
				_offer(action, 0.0, cost, 0, "reserve_mana_for_uncovered_fronts")
				continue
			var host_code: String = game.rl.canonical(t.rune)
			var donor_code: String = game.rl.canonical(donor)
			var key := "%s|%s|%s" % [host_code, target_slot, donor_code]
			if not graft_legality.has(key):
				var legal: Array = game.rl.check_graft(host_code, target_slot, donor_code)
				graft_legality[key] = "" if legal[0] else "; ".join(legal[1])
			if graft_legality[key] != "":
				_offer(action, 0.0, cost, 0, graft_legality[key])
				continue
			var rating := Advisor.score_graft(game, obs, t.rune, target_slot, donor, ctx)
			var grade_weight := 0.60 + 0.13 * float(t.rune_grade)
			var score := float(rating.score) * pressure * grade_weight
			score *= 0.68 if tier == "novice" else 1.0
			if rating.legal:
				action.reason = rating.reason
			_offer(action, score, cost, 0, "" if rating.legal else str(rating.reason))


func _exploration() -> void:
	for poi in obs.discovered_pois:
		var kind := str(poi.kind)
		if kind == "forge" and not obs.towers.any(func(t): return t.rune == null or (t.last_real == 0 and int(t.road) not in obs.next_wave_fronts)):
			continue
		var value: float = {"watchtower": 54.0, "runestone": 68.0, "caravan": 43.0, "tribe": 46.0, "forge": 40.0}.get(kind, 31.0)
		value += 16.0 if policy == "explorer" or policy == "artifact_adapter" else 0.0
		value += 15.0 if kind == "runestone" and policy == "mechanic_crafter" else 0.0
		_offer({"action": "interact_poi", "poi_id": poi.id, "kind": kind, "reason": "visible_structure"},
			value - 0.18 * float(poi.costs.get("mana", 0)), float(poi.costs.get("mana", 0)), int(poi.costs.get("stones", 0)))
	var probe: Dictionary = obs.probe
	if probe.is_empty() or obs.get("scouts_this_prep", 0) >= 1:
		return
	if obs.towers.is_empty():
		return
	for road in obs.roads:
		var info: Dictionary = obs.roads[road]
		var f: Dictionary = fronts[road]
		for cell: Vector2i in info.frontier_cells:
			var target: Vector2i = cell
			var dist := Vector2(target).distance_to(probe.pos)
			if dist < float(probe.sight_radius) * 0.55:
				continue
			var cost: float = dist * float(probe.mana_per_tile)
			var value := 39.0 + (7.0 if f.is_next_front else 0.0) - 0.50 * cost
			value += 22.0 if policy == "explorer" or policy == "artifact_adapter" else 0.0
			value += 8.0 if int(f.attacks_left_sum) == 0 else 0.0
			value -= 10.0 if tier == "novice" else 0.0
			var blocked := "reserve_for_filling_fronts" if mana - cost < 36.0 else ""
			_offer({"action": "scout", "cell": target, "road": road, "reason": "visible_road_frontier"}, value, cost, 0, blocked)


func _merchants(game) -> void:
	var uncov: Array[int] = Brain.uncovered_fronts(obs, fronts)
	var atk_cost: int = int(obs.economy.get("attacker_cost", obs.economy.tower_cost))
	var front_reserve: int = Brain.opening_front_reserve(obs, fronts, false)
	for merchant in obs.active_merchants:
		var recruit: Dictionary = merchant.get("recruit", {})
		if not recruit.is_empty():
			var cost: int = recruit.stones
			var reserve := maxi(2 * atk_cost, front_reserve)
			var score := 29.0 + (12.0 if policy == "economy_specialist" else 0.0)
			var blocked := str(recruit.blocked)
			if blocked == "" and stones - cost < reserve:
				blocked = "reserve_for_front_defense"
			_offer({"action": "recruit_merchant", "merchant_id": merchant.id, "reason": "restocking_visible_merchant"},
				score, 0.0, cost, blocked)
		for offer in merchant.offers:
			var rating := Brain.evaluate_merchant_offer(game, obs, offer, policy, tier)
			var mana_cost := float(offer.price) if offer.currency == "mana" else 0.0
			var stone_cost := int(offer.price) if offer.currency != "mana" else 0
			var score := 23.0 + float(rating.net)
			if offer.type in ["body", "pack", "artifact"] and stone_cost > 0 and uncov.is_empty() and stones >= stone_cost:
				score += 20.0 if stones >= 2 * atk_cost else 8.0
			score += 15.0 if offer.type == "artifact" and policy == "artifact_adapter" else 0.0
			var blocked := str(offer.get("blocked", ""))
			if blocked == "" and stone_cost > 0 and front_reserve > 0 and stones - stone_cost < front_reserve:
				blocked = "reserve_for_opening_front"
			if offer.type == "mint_exchange":
				score = 36.0 if stones < atk_cost and mana >= 160.0 else 0.0
			_offer({"action": "buy_merchant", "merchant_id": merchant.id, "offer_id": offer.id,
				"offer_type": offer.type, "royal": offer.get("royal", false), "item": offer.get("item", {}),
				"artifact": offer.get("artifact", ""), "reason": rating.reason}, score, mana_cost, stone_cost, blocked)


static func action_key(act: Dictionary) -> String:
	var parts := []
	for key in ["action", "tid", "cell", "family", "grade", "slot", "donor_family", "donor_grade",
			"poi_id", "merchant_id", "offer_id", "body_id", "inv_slot", "armory_slot", "a", "b"]:
		parts.append(str(act.get(key, "")))
	return "|".join(parts)
