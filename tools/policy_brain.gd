extends RefCounted
## Strategy-oriented, multi-competence decision brain for Gameplay V2 automated players.
##
## Strictly operates on fair `PlayerObservation` snapshots produced by `tools/player_obs.gd`
## (no cheating on hidden schedules, undiscovered camps, or hidden RNG). Both the isolated
## held-out validation suite (`tools/policy_validate.gd`) and the full campaign runner
## (`tools/strategy_bot.gd`) call this exact decision engine.

const Bodies := preload("res://scripts/bodies.gd")
const CraftAdvisor := preload("res://tools/craft_advisor.gd")

const POLICIES := [
	"concentrated_builder",
	"multi_front_defender",
	"mechanic_crafter",
	"economy_specialist",
	"explorer",
	"artifact_adapter",
	"support_architect",
	"adaptive_generalist",
]

const TIERS := ["novice", "competent", "advanced", "omniscient_upper_bound"]


static func is_advanced(tier: String) -> bool:
	return tier in ["advanced", "omniscient_upper_bound"]


static func is_competent_or_better(tier: String) -> bool:
	return tier in ["competent", "advanced", "omniscient_upper_bound"]


## Summarizes visible per-front pressure using ONLY fair observation fields.
static func front_analysis(obs: Dictionary) -> Dictionary:
	var next_fronts: Array = obs.get("next_wave_fronts", [])
	var last_wave: Dictionary = obs.get("last_wave", {})
	var leaked_by_road: Dictionary = last_wave.get("leaked_by_road", {})
	var seen_by_road: Dictionary = last_wave.get("seen_kinds_by_road", {})
	var roads: Dictionary = obs.get("roads", {})
	var out := {}

	for rid_raw in roads.keys():
		var rid: int = int(rid_raw)
		var camps_on_road: Array = []
		var attacks_left_sum := 0
		var boss_imminent := false
		var fortress_boss := false
		var seen: Array[String] = []
		for k in seen_by_road.get(rid, seen_by_road.get(str(rid), [])):
			var ks := str(k)
			if ks not in seen:
				seen.append(ks)
		for c in obs.get("discovered_camps", []):
			if int(c.road) != rid:
				continue
			camps_on_road.append(c)
			if str(c.status) == "standing":
				var left := int(c.attacks_left)
				attacks_left_sum += left
				if left == 1:
					boss_imminent = true
					if str(c.archetype) in ["fortress", "town"]:
						fortress_boss = true
			for sk in c.get("seen_kinds", []):
				var sks := str(sk)
				if sks not in seen:
					seen.append(sks)

		var attackers: Array = []
		var supporters: Array = []
		var power := 0.0
		for t in obs.get("towers", []):
			var cov_roads: Array = t.get("covered_roads", [])
			var covers_rid: bool = (rid in cov_roads) if not cov_roads.is_empty() else (int(t.road) == rid)
			if not covers_rid:
				continue
			if str(t.role) == "supporter":
				supporters.append(t)
				var srg := maxi(0, int(t.get("rune_grade", 0)))
				if srg > 0:
					var spot := float(Bodies.def(str(t.get("body_id", ""))).get("potency", 1.0))
					power += 0.55 * spot * (1.0 + 0.25 * float(int(t.body_grade) - 1)) * (1.0 + 0.2 * float(srg - 1))
			else:
				attackers.append(t)
				var rg := maxi(0, int(t.get("rune_grade", 0)))
				if rg > 0:
					var bid := str(t.get("body_id", ""))
					var bg := maxi(1, int(t.get("body_grade", 1)))
					var body_mult := 1.0 + 0.35 * float(bg - 1)
					if bid != "" and Bodies.has(bid):
						body_mult = clampf(Bodies.aps(bid, bg) * Bodies.rune_mult(bid, bg) / 1.5, 0.85, 4.5)
					var rune_mult := pow(1.55, float(rg - 1))
					power += rune_mult * body_mult * (1.0 + 0.35 * float(t.get("graft_count", 0)))
				else:
					power += 0.05

		var is_next: bool = rid in next_fronts
		var prev_leaks: int = int(leaked_by_road.get(rid, leaked_by_road.get(str(rid), 0)))
		var is_hostile: bool = is_next or attacks_left_sum > 0 or prev_leaks > 0 or not seen.is_empty()
		var map_idx: int = maxi(1, int(obs.get("map_index", 1)))
		var biome_scale: float = pow(1.85, float(map_idx - 1))
		var w: int = int(obs.get("next_wave", 1))
		var desired := 0.0
		if is_next:
			desired = (1.2 + float(w) * 0.42) * biome_scale
			if boss_imminent:
				desired += (2.2 + (1.2 if fortress_boss else 0.0)) * sqrt(biome_scale)
			if prev_leaks > 0:
				desired += (1.6 + float(prev_leaks) * 0.65) * sqrt(biome_scale)
		elif attacks_left_sum > 0:
			desired = (0.85 + float(attacks_left_sum) * 0.25) * biome_scale
		elif is_hostile:
			desired = (1.0 + float(prev_leaks) * 0.5 + 0.14 * float(w)) * biome_scale

		var deficit: float = desired - power
		if is_next and attackers.is_empty():
			deficit += 6.0 * sqrt(biome_scale)  # Uncovered active front is highest emergency!

		out[rid] = {
			"road": rid,
			"is_next_front": is_next,
			"hostile": is_hostile,
			"uncovered": is_hostile and attackers.is_empty(),
			"threat_exceeds_dps": desired > power + 0.05,
			"attackers": attackers,
			"supporters": supporters,
			"power": power,
			"desired": desired,
			"deficit": deficit,
			"prev_leaks": prev_leaks,
			"boss_imminent": boss_imminent,
			"fortress_boss": fortress_boss,
			"attacks_left_sum": attacks_left_sum,
			"seen_kinds": seen,
		}
	return out


## Returns road IDs that are known hostile/active (announced next wave, discovered standing camp,
## or seen/leaked last wave), have 0 attackers, and have visible buildable cells.
## Announced next-wave fronts come first, then leaked fronts, then discovered standing-camp fronts.
static func uncovered_fronts(obs: Dictionary, fronts: Dictionary) -> Array[int]:
	var active_uncov: Array[int] = []
	var other_uncov: Array[int] = []
	var roads: Dictionary = obs.get("roads", {})
	for rid_raw in fronts.keys():
		var rid := int(rid_raw)
		var f: Dictionary = fronts[rid_raw]
		if not bool(f.get("hostile", false)) or not f.get("attackers", []).is_empty():
			continue
		var rinfo: Dictionary = roads.get(rid, roads.get(str(rid), {}))
		if rinfo.get("buildable", []).is_empty():
			continue
		if bool(f.get("is_next_front", false)):
			active_uncov.append(rid)
		else:
			other_uncov.append(rid)
	active_uncov.sort()
	other_uncov.sort_custom(func(a, b):
		var fa: Dictionary = fronts[a]
		var fb: Dictionary = fronts[b]
		if int(fa.get("prev_leaks", 0)) != int(fb.get("prev_leaks", 0)):
			return int(fa.get("prev_leaks", 0)) > int(fb.get("prev_leaks", 0))
		if int(fa.get("attacks_left_sum", 0)) != int(fb.get("attacks_left_sum", 0)):
			return int(fa.get("attacks_left_sum", 0)) > int(fb.get("attacks_left_sum", 0))
		return a < b
	)
	var out: Array[int] = []
	out.append_array(active_uncov)
	out.append_array(other_uncov)
	return out


## Fair stone reserve to guarantee covering known uncovered hostile fronts and expected unopened
## opening fronts (up to 3 roads during waves 1-6) without stone-locking or over-inflating prices.
static func opening_front_reserve(obs: Dictionary, fronts: Dictionary, extra_attacker_buy := false) -> int:
	if bool(obs.get("tower_cap_reached", false)):
		return 0
	var uncov := uncovered_fronts(obs, fronts)
	var defended := 0
	for f in fronts.values():
		if not f.get("attackers", []).is_empty():
			defended += 1
	var expected_unopened := 0
	if fronts.size() >= 2 and int(obs.get("wave", 0)) < 6:
		expected_unopened = maxi(0, mini(3, fronts.size()) - defended)
	var needed := maxi(uncov.size(), expected_unopened)
	if needed <= 0:
		return 0
	var eco: Dictionary = obs.get("economy", {})
	var base_cost: float = float(maxi(1, int(eco.get("attacker_cost", eco.get("tower_cost", 6)))))
	var step := 1.18
	if extra_attacker_buy:
		base_cost *= step
	var total := 0
	for i in needed:
		total += ceili(base_cost * pow(step, float(i)))
	return total


## True when any announced next-wave front's estimated threat exceeds its current board DPS.
static func next_wave_threat_exceeds_dps(obs: Dictionary, fronts: Dictionary) -> bool:
	var next_fronts: Array = obs.get("next_wave_fronts", [])
	for raw in next_fronts:
		var f: Dictionary = fronts.get(int(raw), {})
		if bool(f.get("threat_exceeds_dps", false)) or f.get("attackers", []).is_empty():
			return true
	return false


## Picks the most urgent road to defend right now.
static func urgent_front(obs: Dictionary, fronts: Dictionary, policy_id: String, tier: String) -> int:
	var next_fronts: Array = obs.get("next_wave_fronts", [])
	if tier == "novice" and not next_fronts.is_empty():
		# Novice naively focuses on the first listed front without comparing per-front deficits.
		return int(next_fronts[0])
	var best_road := int(next_fronts[0]) if not next_fronts.is_empty() else 0
	var best_score := -1e9
	for rid in fronts.keys():
		var f: Dictionary = fronts[rid]
		var s: float = float(f.deficit)
		if bool(f.is_next_front):
			s += 3.5
		if bool(f.boss_imminent) and is_competent_or_better(tier):
			s += 3.0 + (1.5 if bool(f.fortress_boss) else 0.0)
		if int(f.prev_leaks) > 0 and is_competent_or_better(tier):
			s += 3.5 + float(f.prev_leaks)
		if policy_id == "multi_front_defender" and bool(f.is_next_front) and f.attackers.is_empty():
			s += 4.0
		if policy_id == "explorer" and int(f.attacks_left_sum) > 0:
			s += float(f.attacks_left_sum) * 0.6
		if s > best_score:
			best_score = s
			best_road = int(rid)
	return best_road


## Picks the best visible buildable cell for an attacker on `road_id`.
static func choose_build_cell(obs: Dictionary, road_id: int, policy_id: String, tier: String,
		for_mana_tower := false) -> Variant:
	var rinfo: Dictionary = obs.get("roads", {}).get(road_id, {})
	var cells: Array = rinfo.get("buildable", [])
	if cells.is_empty():
		return null
	if tier == "novice":
		# Novice picks the closest cell near castle regardless of exposure/elevation.
		var nearest = cells[0]
		for row in cells:
			if float(row.dist_castle) < float(nearest.dist_castle):
				nearest = row
		return nearest.cell

	var best_cell = null
	var best_score := -1e9
	for row in cells:
		var c: Vector2i = row.cell
		var s: float = float(row.coverage) * 3.0 + float(row.level) * 2.2
		if for_mana_tower or policy_id == "economy_specialist":
			# Frontline mana towers earn more when positioned further out to tag enemies early
			s += float(row.dist_castle) * 0.45
		elif policy_id == "concentrated_builder":
			s += float(row.coverage) * 1.8
		elif policy_id == "support_architect" and not obs.get("unlocks", {}).get("supporters", []).is_empty():
			# Moderate clustering tie-breaker so supporters cover multiple attackers without sacrificing road coverage.
			var nearby_atk := 0
			var close_atk := 0
			var nearby_sup := 0
			for t in obs.get("towers", []):
				var d := Vector2(c - Vector2i(t.cell)).length()
				if str(t.role) == "supporter":
					var sr := float(Bodies.def(str(t.get("body_id", ""))).get("coverage", {}).get("r", 2.5))
					if d <= sr + 0.05:
						nearby_sup += 1
				else:
					if d <= 2.6:
						nearby_atk += 1
					if d <= 2.1:
						close_atk += 1
			var adj_buildable := 0
			for other in cells:
				var od := Vector2(c - Vector2i(other.cell)).length()
				if od > 0.1 and od <= 1.6:
					adj_buildable += 1
			s += float(nearby_atk) * 1.6 + float(close_atk) * 1.2 + float(nearby_sup) * 2.5 + minf(1.5, float(adj_buildable) * 0.4)
		# Slight spacing preference so towers don't clump redundantly unless support_architect
		if policy_id != "support_architect":
			for t in obs.get("towers", []):
				if int(t.road) == road_id and Vector2(c - Vector2i(t.cell)).length() < 1.5:
					s -= 1.2
		if s > best_score:
			best_score = s
			best_cell = c
	return best_cell


## Returns the attacker tower dicts covered by placing `body_id` at cell `c` (fair geometry for every provider).
static func supporter_covered_list(c: Vector2i, body_id: String, attackers: Array, existing_supporters: Array = []) -> Array:
	var bdef: Dictionary = Bodies.def(body_id)
	var cov: Dictionary = bdef.get("coverage", {"provider": "circle", "r": 2.5})
	var prov := str(cov.get("provider", "circle"))
	var r: float = float(cov.get("r", cov.get("link_r", 2.5)))
	var r_in: float = float(cov.get("r_in", 0.0))
	var out: Array = []

	match prov:
		"cone":
			var steps := maxi(1, int(cov.get("steps", 8)))
			var half := deg_to_rad(float(cov.get("half_deg", 35.0)))
			var best_list: Array = []
			for i in steps:
				var dir := Vector2.RIGHT.rotated(TAU * float(i) / float(steps))
				var cand: Array = []
				for t in attackers:
					var v := Vector2(Vector2i(t.cell) - c)
					var d := v.length()
					if d <= r + 0.05 and (d < 0.01 or absf(v.angle_to(dir)) <= half + 0.01):
						cand.append(t)
				if cand.size() > best_list.size():
					best_list = cand
			return best_list
		"graph":
			var max_links := int(cov.get("max_links", 4))
			var link_r := float(cov.get("link_r", 2.6))
			var seen := {}
			var from := Vector2(c)
			for _step in max_links:
				var best_t = null
				var best_d2 := INF
				for t in attackers:
					var tid := int(t.get("tid", -1))
					if seen.has(tid):
						continue
					var d2 := Vector2(Vector2i(t.cell)).distance_squared_to(from)
					if d2 <= link_r * link_r + 0.01 and d2 < best_d2:
						best_d2 = d2
						best_t = t
				if best_t == null:
					break
				seen[int(best_t.get("tid", -1))] = true
				out.append(best_t)
				from = Vector2(Vector2i(best_t.cell))
			return out
		"triangle":
			var partner_r := float(cov.get("partner_r", 6.0))
			var ps: Array = []
			for s in existing_supporters:
				var d2 := Vector2(Vector2i(s.cell) - c).length_squared()
				if d2 > 0.01 and d2 <= partner_r * partner_r + 0.01:
					ps.append([d2, Vector2(Vector2i(s.cell))])
			ps.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
			if ps.size() >= 2:
				var p0 := Vector2(c)
				var a2: Vector2 = ps[0][1]
				var b2: Vector2 = ps[1][1]
				if absf((a2 - p0).cross(b2 - p0)) * 0.5 >= 0.5:
					for t in attackers:
						var p := Vector2(Vector2i(t.cell))
						var d1 := (a2 - p0).cross(p - p0)
						var d2 := (b2 - a2).cross(p - a2)
						var d3 := (p0 - b2).cross(p - b2)
						var neg := d1 < -0.01 or d2 < -0.01 or d3 < -0.01
						var pos := d1 > 0.01 or d2 > 0.01 or d3 > 0.01
						if not (neg and pos):
							out.append(t)
					return out
			var fb_r := float(cov.get("fallback_r", 1.0))
			for t in attackers:
				if Vector2(c - Vector2i(t.cell)).length() <= fb_r + 0.05:
					out.append(t)
			return out
		"overlap":
			var min_ov := int(cov.get("min_overlap", 2))
			for t in attackers:
				if Vector2(c - Vector2i(t.cell)).length() > r + 0.05:
					continue
				var ov := 0
				for s in existing_supporters:
					var sb_cov: Dictionary = Bodies.def(str(s.get("body_id", ""))).get("coverage", {})
					var sr := float(sb_cov.get("r", sb_cov.get("link_r", 2.5)))
					if Vector2(Vector2i(s.cell) - Vector2i(t.cell)).length() <= sr + 0.05:
						ov += 1
				if ov >= min_ov:
					out.append(t)
			return out
		_:
			for t in attackers:
				var d := Vector2(c - Vector2i(t.cell)).length()
				if d >= r_in - 0.01 and d <= r + 0.05:
					out.append(t)
			return out


## Returns weighted rune families of attackers currently covered by supporter tower `sup_tower`.
static func supporter_covered_families(obs: Dictionary, sup_tower: Dictionary) -> Dictionary:
	var attackers: Array = []
	var supporters: Array = []
	for t in obs.get("towers", []):
		if str(t.role) == "attacker":
			attackers.append(t)
		elif int(t.get("tid", -1)) != int(sup_tower.get("tid", -2)):
			supporters.append(t)
	var covered := supporter_covered_list(Vector2i(sup_tower.cell), str(sup_tower.get("body_id", "")), attackers, supporters)
	var fams := {}
	for a in covered:
		var rf := str(a.get("rune_family", ""))
		var rg := maxi(1, int(a.get("rune_grade", 0)))
		if rf != "":
			fams[rf] = float(fams.get(rf, 0.0)) + float(rg)
		for f in a.get("families", []):
			var fs := str(f)
			if fs != "" and fs != rf and fs != "mana":
				fams[fs] = float(fams.get(fs, 0.0)) + 0.25 * float(rg)
	return fams


## Picks the best visible buildable cell for a supporter body (covering maximum attackers!).
static func choose_supporter_cell(obs: Dictionary, body_id: String, tier: String) -> Dictionary:
	var attackers: Array = []
	var supporters: Array = []
	var occupied := {}
	for t in obs.get("towers", []):
		occupied[Vector2i(t.cell)] = true
		if str(t.role) == "attacker":
			attackers.append(t)
		else:
			supporters.append(t)

	var all_cells: Dictionary = {}
	for rinfo in obs.get("roads", {}).values():
		for row in rinfo.get("buildable", []):
			if not occupied.has(Vector2i(row.cell)):
				all_cells[row.cell] = row

	if all_cells.is_empty():
		return {"cell": null, "covered_attackers": 0, "fresh_attackers": 0}

	if tier == "novice" or attackers.is_empty():
		var first_cell: Vector2i = all_cells.keys()[0]
		var first_cov := supporter_covered_list(first_cell, body_id, attackers, supporters)
		return {"cell": first_cell, "covered_attackers": first_cov.size(), "fresh_attackers": first_cov.size()}

	# Track how many existing supporters already cover each attacker to avoid redundant stacking on one cluster
	var existing_sup_cov := {}
	for s in supporters:
		var scov := supporter_covered_list(Vector2i(s.cell), str(s.get("body_id", "")), attackers, supporters)
		for a in scov:
			var aid := int(a.get("tid", -1))
			existing_sup_cov[aid] = int(existing_sup_cov.get(aid, 0)) + 1

	var next_fronts: Array = obs.get("next_wave_fronts", [])
	var best_cell = null
	var best_count := -1
	var best_fresh := 0
	var best_score := -1e9
	for c: Vector2i in all_cells.keys():
		var covered_list := supporter_covered_list(c, body_id, attackers, supporters)
		var covered := covered_list.size()
		var fresh := 0
		var weighted := 0.0
		for t in covered_list:
			var tid := int(t.get("tid", -1))
			var already := int(existing_sup_cov.get(tid, 0))
			if already == 0:
				fresh += 1
			var dim := 1.0 / (1.0 + 0.65 * float(already))
			var active_bonus := 1.25 if int(t.get("road", -1)) in next_fronts else 1.0
			weighted += (1.0 + 0.35 * float(maxi(1, int(t.get("rune_grade", 1)))) + 0.25 * float(t.get("body_grade", 1))) * dim * active_bonus
		var score := float(covered) * 10.0 + float(fresh) * 3.5 + weighted * 2.2 + float(all_cells[c].coverage) * 0.25
		if score > best_score:
			best_score = score
			best_count = covered
			best_fresh = fresh
			best_cell = c
	return {"cell": best_cell, "covered_attackers": best_count, "fresh_attackers": best_fresh, "score": best_score}


static func _count_covered_attackers(c: Vector2i, attackers: Array, r_in: float, r: float) -> int:
	var n := 0
	for t in attackers:
		var d := Vector2(c - Vector2i(t.cell)).length()
		if d >= r_in - 0.01 and d <= r + 0.05:
			n += 1
	return n


## Selects which tower (if any) should be sold when stones are tight — strictly protects profitable Mana towers!
static func choose_sell_candidate(obs: Dictionary, policy_id: String, tier: String) -> Dictionary:
	var towers: Array = obs.get("towers", [])
	if towers.size() <= 1:
		return {"tid": -1, "reason": "keep_minimum_defense"}
	var next_fronts: Array = obs.get("next_wave_fronts", [])
	var best_tid := -1
	var worst_keep_value := 1e9
	var best_reason := ""

	for t in towers:
		var keep := 0.0
		var is_mana: bool = str(t.rune_family) == "mana" or "mana" in t.get("families", [])
		var mana_earned: float = float(t.get("last_mana_earned", 0.0))
		var real_dmg: float = float(t.get("last_real", 0.0))
		var on_active_front: bool = int(t.road) in next_fronts

		if tier == "novice":
			# Novice judges naively by direct combat damage only (misses Mana tower ROI!)
			keep = real_dmg + float(t.rune_grade) * 10.0
		else:
			keep = real_dmg * 0.25 + float(t.rune_grade) * 25.0 + float(t.body_grade) * 20.0 + float(t.graft_count) * 35.0
			if on_active_front:
				keep += 45.0
			if str(t.role) == "supporter":
				keep += 40.0
			# Economy protection (V6): profitable Mana towers have huge long-term ROI!
			if is_mana:
				keep += 180.0 + mana_earned * 6.0
				if policy_id == "economy_specialist":
					keep += 200.0
			elif real_dmg <= 1.0 and not on_active_front:
				keep -= 40.0  # Idle non-mana back tower is the natural salvage candidate

		if keep < worst_keep_value:
			worst_keep_value = keep
			best_tid = int(t.tid)
			best_reason = "tid=%d fam=%s real=%.1f mana=%.1f keep=%.1f" % [best_tid, str(t.rune_family), real_dmg, mana_earned, keep]

	return {"tid": best_tid, "keep_value": worst_keep_value, "reason": best_reason}


## Selects the best artifact from an offered list (never blind enabled[0] for competent/advanced!).
static func choose_artifact(game, obs: Dictionary, offered_ids: Array, policy_id: String, tier: String) -> Dictionary:
	if offered_ids.is_empty():
		return {"id": "", "score": 0.0, "reason": "empty"}
	if tier == "novice":
		return {"id": str(offered_ids[0]), "score": 10.0, "reason": "novice_first"}
	var best_id := str(offered_ids[0])
	var best_score := -1e9
	for raw_id in offered_ids:
		var aid := str(raw_id)
		var s := CraftAdvisor.score_artifact(game, obs, aid, policy_id)
		if s > best_score:
			best_score = s
			best_id = aid
	return {"id": best_id, "score": best_score, "reason": "synergy_score=%.1f" % best_score}


## Evaluates whether to buy a traveling merchant offer given current defensive pressure.
static func evaluate_merchant_offer(game, obs: Dictionary, offer: Dictionary, policy_id: String, tier: String) -> Dictionary:
	var fronts := front_analysis(obs)
	var pressure := 0.0
	for rid in obs.get("next_wave_fronts", []):
		var f: Dictionary = fronts.get(int(rid), {})
		if f.get("attackers", []).is_empty():
			pressure += 0.95
		elif float(f.get("deficit", 0.0)) > 1.5:
			pressure += 0.55
		if bool(f.get("boss_imminent", false)):
			pressure += 0.45
	pressure = clampf(pressure, 0.0, 2.0)

	if tier == "novice":
		var price := int(offer.get("price", 999))
		var cur := str(offer.get("currency", "stones"))
		var can_pay := (price <= int(obs.wallet.stones)) if cur == "stones" else (float(price) <= float(obs.wallet.mana))
		return {"buy": can_pay, "net": 1.0 if can_pay else -1.0, "reason": "novice_impulse"}
	return CraftAdvisor.score_merchant_offer(game, obs, offer, policy_id, pressure)


## Evaluates exploration choices: visible high-value POIs (Watchtower, Runestone, Caravan, Tribe) or road frontier scouting.
static func choose_exploration_action(obs: Dictionary, policy_id: String, tier: String) -> Dictionary:
	var mana := float(obs.wallet.mana)
	var stones := int(obs.wallet.stones)
	var fronts := front_analysis(obs)
	var uncovered := 0
	for rid in obs.get("next_wave_fronts", []):
		if fronts.get(int(rid), {}).get("attackers", []).is_empty():
			uncovered += 1

	# 1. Check visible POIs first (Watchtower / Runestone / Caravan / Tribe / Forge)
	var pois: Array = obs.get("discovered_pois", [])
	var poi_priority := {
		"watchtower": 95.0,
		"runestone": 82.0,
		"echo_stone": 82.0,
		"caravan": 70.0,
		"tribe": 62.0,
		"forge": 58.0,
		"cave": 48.0,
		"altar": 35.0,
	}
	if policy_id == "explorer":
		poi_priority["watchtower"] = 120.0
		poi_priority["tribe"] = 85.0
		poi_priority["cave"] = 72.0
	elif policy_id == "mechanic_crafter":
		poi_priority["runestone"] = 115.0
		poi_priority["echo_stone"] = 115.0

	if is_competent_or_better(tier) and not pois.is_empty():
		var best_poi = null
		var best_pscore := -1e9
		for p in pois:
			var kind := str(p.kind)
			var c_mana := float(p.costs.get("mana", 0.0))
			var c_stones := int(p.costs.get("stones", 0))
			if c_mana > mana or c_stones > stones:
				continue
			# Don't starve an uncovered active front on stones
			if uncovered > 0 and c_stones > 0 and stones - c_stones < int(obs.economy.tower_cost):
				continue
			var ps: float = float(poi_priority.get(kind, 45.0)) - c_mana * 0.2 - float(c_stones) * 2.5
			if ps > best_pscore:
				best_pscore = ps
				best_poi = p
		if best_poi != null and best_pscore > 20.0:
			return {
				"action": "interact_poi",
				"poi_id": str(best_poi.id),
				"kind": str(best_poi.kind),
				"score": best_pscore,
				"reason": "poi_%s" % str(best_poi.kind),
			}

	# 2. Structured frontier scouting along visible road tips bordering fog
	var probe: Dictionary = obs.get("probe", {})
	if probe.is_empty() or uncovered > 0:
		return {"action": "none", "reason": "defense_first_or_no_probe"}
	var scout_budget := 26.0 if policy_id == "explorer" else (14.0 if is_advanced(tier) else 0.0)
	if tier == "novice" or mana < scout_budget + 35.0:
		return {"action": "none", "reason": "insufficient_scout_surplus"}

	var best_target = null
	var best_sscore := -1e9
	var probe_pos: Vector2 = probe.pos
	var cost_per_tile: float = maxf(0.1, float(probe.get("mana_per_tile", 2.0)))
	for rid in obs.get("roads", {}).keys():
		var rinfo: Dictionary = obs.roads[rid]
		var f: Dictionary = fronts.get(int(rid), {})
		for fc: Vector2i in rinfo.get("frontier_cells", []):
			var dist := probe_pos.distance_to(Vector2(fc))
			var trip_mana := dist * cost_per_tile
			if trip_mana > scout_budget or trip_mana > mana * 0.35:
				continue
			# Prefer scouting active fronts where we haven't discovered any camp yet!
			var s := 30.0 - trip_mana * 0.8
			if bool(f.get("is_next_front", false)):
				s += 18.0
			if int(f.get("attacks_left_sum", 0)) == 0:
				s += 14.0  # Undiscovered road intel!
			if s > best_sscore:
				best_sscore = s
				best_target = fc
	if best_target != null and best_sscore > 8.0:
		return {
			"action": "scout",
			"cell": best_target,
			"score": best_sscore,
			"reason": "frontier_road_scout",
		}
	return {"action": "none", "reason": "no_good_frontier"}


## Picks the best rune family to buy/upgrade for a front need (reacts to seen_kinds, boss_imminent, policy).
static func choose_rune_family(game, obs: Dictionary, front_info: Dictionary,
		role: String, grade: int, policy_id: String, tier: String, covered_families: Dictionary = {}) -> String:
	var open_runes: Array = obs.get("unlocks", {}).get("runes", [])
	if open_runes.is_empty():
		return "fire"
	if tier == "novice":
		return str(open_runes[0])

	var need := {
		"role": role,
		"seen_kinds": front_info.get("seen_kinds", []),
		"boss_imminent": bool(front_info.get("boss_imminent", false)),
		"front_attackers": front_info.get("attackers", []).size(),
		"covered_families": covered_families,
	}
	var best_fam := str(open_runes[0])
	var best_score := -1e9
	for rid in open_runes:
		var fam := str(rid)
		var s := CraftAdvisor.score_rune_for_need(game, obs, fam, grade, need, policy_id)
		# Strong artifact-adapter pivot bonuses
		if policy_id == "artifact_adapter":
			var arts: Array = obs.get("artifacts", [])
			if ("R02" in arts or "L05" in arts) and fam in ["poison", "fire", "blood"]:
				s *= 1.35
			elif ("R03" in arts or "E03" in arts) and fam in ["fire", "volcano", "wind", "meteor"]:
				s *= 1.35
			elif ("N10" in arts or "N12" in arts) and fam == "mana":
				s *= 1.65
		if s > best_score:
			best_score = s
			best_fam = fam
	return best_fam


## Picks the best body from castle shelf for an attacker or supporter build (evaluates all shelf options, never hardcoded).
static func choose_castle_body(obs: Dictionary, want_role: String, policy_id: String) -> String:
	var shelf: Array = obs.get("castle_shelf", [])
	var best_bid := ""
	var best_score := -1e9
	for raw in shelf:
		var bid := str(raw)
		if Bodies.role(bid) != want_role:
			continue
		var s := CraftAdvisor.score_body(bid, 1, obs, policy_id)
		if want_role == "supporter":
			var sp := choose_supporter_cell(obs, bid, "advanced")
			s *= 1.0 + 0.35 * float(int(sp.get("covered_attackers", 0)))
		if s > best_score:
			best_score = s
			best_bid = bid
	if best_bid != "":
		return best_bid
	if not shelf.is_empty():
		return str(shelf[0])
	var open_role: Array = obs.get("unlocks", {}).get("supporters" if want_role == "supporter" else "attackers", [])
	if not open_role.is_empty():
		return str(open_role[0])
	var fallback: Array = Bodies.supporter_ids() if want_role == "supporter" else Bodies.attacker_ids()
	return str(fallback[0]) if not fallback.is_empty() else "sentinel"


## Plans one concrete lawful prep action for the full strategy runner.
static func plan_prep_step(game, obs: Dictionary, policy_id: String, tier: String) -> Dictionary:
	if not bool(obs.get("can_act", false)):
		return {"action": "done", "reason": "cannot_act"}

	var mana := float(obs.wallet.mana)
	var stones := int(obs.wallet.stones)
	var fronts := front_analysis(obs)
	var target_road := urgent_front(obs, fronts, policy_id, tier)
	var finfo: Dictionary = fronts.get(target_road, {"road": target_road, "seen_kinds": [], "boss_imminent": false, "attackers": [], "supporters": []})
	var uncov := uncovered_fronts(obs, fronts)
	var uncov_next: Array[int] = []
	for rid in uncov:
		if bool(fronts[rid].get("is_next_front", false)):
			uncov_next.append(rid)
	var attackers_on_board := 0
	var supporters_on_board := 0
	var empty_supporters := 0
	for t in obs.get("towers", []):
		if str(t.role) == "supporter":
			supporters_on_board += 1
			if t.rune == null:
				empty_supporters += 1
		else:
			attackers_on_board += 1
	var split_counters: bool = bool(obs.economy.get("split_counters", false))
	var reserve_atk: int = opening_front_reserve(obs, fronts, true)
	var reserve_sup: int = opening_front_reserve(obs, fronts, not split_counters)
	var cheapest_rune := INF
	for r_id in obs.get("unlocks", {}).get("runes", []):
		cheapest_rune = minf(cheapest_rune, float(game.rune_grade_cost(str(r_id), 1)))
	if cheapest_rune == INF:
		cheapest_rune = 40.0
	var threat_high := next_wave_threat_exceeds_dps(obs, fronts)

	# 0. Combine identical plain runes in inventory (frees inventory slots & upgrades for 0 mana!)
	if is_competent_or_better(tier) and obs.inventory.size() >= 2:
		for i in obs.inventory.size():
			var a: Dictionary = obs.inventory[i]
			if int(a.get("graft_count", 0)) > 0 or int(a.get("grade", 1)) >= int(obs.economy.shop_grade_cap):
				continue
			for j in range(i + 1, obs.inventory.size()):
				var b: Dictionary = obs.inventory[j]
				if int(b.get("graft_count", 0)) > 0:
					continue
				if str(a.get("rune", "")) == str(b.get("rune", "")) and int(a.get("grade", 1)) == int(b.get("grade", 1)):
					return {"action": "combine_inv", "a": int(a.slot), "b": int(b.slot), "reason": "combine_inv_%s_g%d" % [str(a.get("rune", "")), int(a.get("grade", 1))]}

	# 1. Socket any unsocketed tower first (never leave an empty tower sitting idle!)
	for t in obs.get("towers", []):
		if t.rune == null:
			var t_front: Dictionary = fronts.get(int(t.road), finfo)
			if not obs.inventory.is_empty():
				return {"action": "socket_inv", "tid": int(t.tid), "inv_slot": int(obs.inventory[0].slot), "reason": "socket_existing_rune"}
			var cov_fams: Dictionary = supporter_covered_families(obs, t) if str(t.role) == "supporter" else {}
			var reserve_mana: float = float(maxi(0, uncov.size() - obs.inventory.size())) * cheapest_rune if is_competent_or_better(tier) else 0.0
			var want_grade := 2 if (is_competent_or_better(tier) and int(obs.economy.shop_grade_cap) >= 2 and mana - reserve_mana >= (240.0 if str(t.role) == "supporter" else 94.0)) else 1
			var fam := choose_rune_family(game, obs, t_front, str(t.role), want_grade, policy_id, tier, cov_fams)
			if game.rune_grade_cost(fam, want_grade) > mana - reserve_mana and want_grade > 1:
				want_grade = 1
			if game.rune_grade_cost(fam, want_grade) > mana:
				want_grade = 1
			if game.rune_grade_cost(fam, want_grade) <= mana and int(obs.free_inventory_slots) >= 1:
				return {"action": "buy_and_socket", "tid": int(t.tid), "family": fam, "grade": want_grade, "reason": "fill_empty_tower_road_%d" % int(t.road)}

	# 2. Place armory bodies (uncovered fronts first for attackers; supporters when >= 2 attackers exist)
	for item in obs.get("armory", []):
		if str(item.role) == "supporter":
			if uncov_next.is_empty() and attackers_on_board >= 2 and (not obs.inventory.is_empty() or mana >= cheapest_rune):
				var sup_pick := choose_supporter_cell(obs, str(item.body_id), tier)
				var min_cov := 1 if (policy_id == "support_architect" and supporters_on_board == 0) else 2
				if sup_pick.cell != null and (int(sup_pick.covered_attackers) >= min_cov or tier == "novice"):
					return {"action": "place_armory", "armory_slot": int(item.slot), "cell": sup_pick.cell, "reason": "place_supporter_cov_%d" % int(sup_pick.covered_attackers)}
		elif str(item.role) == "attacker":
			if not uncov.is_empty() and is_competent_or_better(tier):
				var uroad := uncov[0]
				var ucell = choose_build_cell(obs, uroad, policy_id, tier)
				if ucell != null:
					return {"action": "place_armory", "armory_slot": int(item.slot), "cell": ucell, "reason": "place_armory_uncovered_road_%d" % uroad}
			# Swap strictly stronger unlocked body onto an existing attacker
			var item_power := CraftAdvisor.score_body(str(item.body_id), int(item.grade), obs, policy_id)
			for t in obs.get("towers", []):
				if str(t.role) != "attacker":
					continue
				if str(t.body_id) == str(item.body_id) and int(t.body_grade) == int(item.grade) and int(t.body_grade) < int(obs.unlocks.body_grade_cap):
					return {"action": "place_armory", "armory_slot": int(item.slot), "cell": t.cell, "reason": "merge_body_upgrade"}
				if str(t.body_id) != str(item.body_id) and item_power > CraftAdvisor.score_body(str(t.body_id), int(t.body_grade), obs, policy_id) * 1.18:
					return {"action": "place_armory", "armory_slot": int(item.slot), "cell": t.cell, "reason": "swap_stronger_body"}
			var bcell = choose_build_cell(obs, target_road, policy_id, tier)
			if bcell != null:
				return {"action": "place_armory", "armory_slot": int(item.slot), "cell": bcell, "reason": "place_armory_attacker_road_%d" % target_road}

	# 3a. Cover EVERY uncovered active/announced hostile front BEFORE any front gets a second tower!
	var can_socket_new: bool = not obs.inventory.is_empty() or mana >= cheapest_rune
	if is_competent_or_better(tier) and not uncov.is_empty() and int(obs.free_armory_slots) >= 1:
		var must_cover_road := uncov[0]
		if must_cover_road >= 0 and can_socket_new:
			var bid := choose_castle_body(obs, "attacker", policy_id)
			var bprice := int(game.body_price(bid, 1))
			var for_mana: bool = (policy_id == "economy_specialist" and CraftAdvisor._count_mana_towers(obs) == 0)
			var cell = choose_build_cell(obs, must_cover_road, policy_id, tier, for_mana)
			if cell != null and bprice <= stones:
				return {"action": "buy_and_place_body", "body_id": bid, "cell": cell, "reason": "cover_front_road_%d" % must_cover_road}

	# 3b. Supporter placement once >= 2 attackers exist (and active fronts are covered!)
	var sup_target: int = mini(3, maxi(1, attackers_on_board - 1)) if policy_id == "support_architect" else (attackers_on_board / 2)
	if uncov.is_empty() and empty_supporters == 0 and attackers_on_board >= 2 and supporters_on_board < sup_target and int(obs.free_armory_slots) >= 1:
		var sup_bid := choose_castle_body(obs, "supporter", policy_id)
		if Bodies.role(sup_bid) == "supporter":
			var sprice := int(game.body_price(sup_bid, 1))
			if sprice <= stones and (reserve_sup <= 0 or stones - sprice >= reserve_sup):
				var sp := choose_supporter_cell(obs, sup_bid, tier)
				var min_cov := 1 if (policy_id == "support_architect" and (supporters_on_board == 0 or attackers_on_board >= 3)) else 2
				if sp.cell != null and int(sp.covered_attackers) >= min_cov and (int(sp.get("fresh_attackers", 1)) > 0 or supporters_on_board == 0):
					return {"action": "buy_and_place_body", "body_id": sup_bid, "cell": sp.cell, "reason": "support_network_cov_%d" % int(sp.covered_attackers)}

	# 3c. Reinforce covered fronts when all hostile fronts are covered and threat > DPS or carrying stones
	var tower_cap: int = maxi(5, fronts.size() + 2) if policy_id == "concentrated_builder" else (maxi(10, fronts.size() * 3) if policy_id == "multi_front_defender" else maxi(8, fronts.size() * 2 + 2))
	var allow_second_on_front: bool = (tier == "novice") or uncov.is_empty()
	var stone_surplus: bool = is_advanced(tier) and stones >= int(obs.economy.tower_cost) * 2 and obs.towers.size() < tower_cap
	var need_new_tower: bool = (finfo.get("attackers", []).is_empty() or (allow_second_on_front and (float(finfo.get("deficit", 0.0)) > 0.8 or threat_high or stone_surplus) and obs.towers.size() < tower_cap))
	if policy_id == "concentrated_builder" and not finfo.get("attackers", []).is_empty() and obs.towers.size() >= fronts.size() + 1:
		need_new_tower = false

	if need_new_tower and can_socket_new:
		var bid := choose_castle_body(obs, "attacker", policy_id)
		var bprice := int(game.body_price(bid, 1))
		var need_reserve: bool = (not finfo.get("attackers", []).is_empty()) and (tier != "novice")
		var for_mana: bool = (policy_id == "economy_specialist" and CraftAdvisor._count_mana_towers(obs) == 0)
		var cell = choose_build_cell(obs, target_road, policy_id, tier, for_mana)
		if cell != null and bprice <= stones and (not need_reserve or stones - bprice >= reserve_atk) and int(obs.free_armory_slots) >= 1:
			return {"action": "buy_and_place_body", "body_id": bid, "cell": cell, "reason": "defend_road_%d_deficit_%.1f" % [target_road, float(finfo.get("deficit", 0.0))]}

	# 4. Exploration (POIs / structured frontier scout) when defense is covered
	if uncov_next.is_empty() and policy_id in ["explorer", "adaptive_generalist", "mechanic_crafter", "economy_specialist", "support_architect"]:
		var exp_act := choose_exploration_action(obs, policy_id, tier)
		if str(exp_act.action) != "none":
			return exp_act

	# 5. Traveling merchant evaluation (opportunity-cost aware!)
	for m in obs.get("active_merchants", []):
		for offer in m.get("offers", []):
			var eval := evaluate_merchant_offer(game, obs, offer, policy_id, tier)
			if bool(eval.buy):
				return {"action": "buy_merchant", "merchant_id": str(m.id), "offer_id": str(offer.id), "reason": str(eval.reason)}

	# 6. Dynamic Crafting / Grafting (for competent+ policies, especially mechanic_crafter / adaptive_generalist)
	if is_competent_or_better(tier) and int(obs.free_inventory_slots) >= 2:
		var best_graft := _find_best_tower_graft(game, obs, fronts, policy_id, tier)
		var min_score := 14.0 if policy_id == "mechanic_crafter" else (18.0 if is_advanced(tier) else 22.0)
		if bool(best_graft.get("legal", false)) and float(best_graft.score) >= min_score:
			if float(best_graft.cost) <= mana:
				return {
					"action": "graft_tower",
					"tid": int(best_graft.tid),
					"slot": str(best_graft.slot),
					"donor_family": str(best_graft.donor.rune),
					"donor_grade": int(best_graft.donor.grade),
					"pick": str(best_graft.donor.get("pick", "")),
					"reason": str(best_graft.reason),
				}

	# 7. Direct-grade / Mode C rune upgrade on strongest/most urgent tower (uses D21 castle shop!)
	var best_upg := _find_best_rune_upgrade(game, obs, fronts, policy_id, tier)
	if int(best_upg.get("tid", -1)) >= 0:
		return best_upg

	# 8. Body grade merge upgrade ONLY when every hostile front is covered and opening fronts are reserved
	var merge_allowed: bool = (tier == "novice") or (uncov.is_empty() and (threat_high or stones >= int(obs.economy.tower_cost) * 2))
	if merge_allowed and stones >= int(obs.economy.tower_cost) and int(obs.free_armory_slots) >= 1:
		var max_merge_g := int(obs.unlocks.body_grade_cap) - 1 if is_advanced(tier) else 1
		for t in finfo.get("attackers", []):
			var bg := int(t.body_grade)
			if bg <= max_merge_g and bg < int(obs.unlocks.body_grade_cap):
				if str(t.body_id) in obs.get("castle_shelf", []):
					var mprice: int = int(game.body_price(str(t.body_id), bg))
					if mprice <= stones and (tier == "novice" or stones - mprice >= reserve_atk):
						return {"action": "buy_and_place_body", "body_id": str(t.body_id), "grade": bg, "cell": t.cell, "reason": "merge_upgrade_attacker_g%d_road_%d" % [bg, target_road]}

	return {"action": "done", "reason": "prep_complete"}


static func _find_best_tower_graft(game, obs: Dictionary, fronts: Dictionary, policy_id: String, tier: String) -> Dictionary:
	var best := {"legal": false, "score": -999.0}
	var open_runes: Array = obs.get("unlocks", {}).get("runes", [])
	var gcap: int = int(obs.economy.shop_grade_cap)
	var mana := float(obs.wallet.mana)

	for t in obs.get("towers", []):
		if t.rune == null or int(t.rune_grade) < 2:
			continue
		if int(t.graft_count) >= (4 if (policy_id == "mechanic_crafter" and is_advanced(tier)) else (3 if (policy_id == "mechanic_crafter" or is_advanced(tier)) else 2)):
			continue
		var host: Dictionary = t.rune
		var open_abs: Array = game.open_abilities(host)
		if open_abs.is_empty():
			continue
		var f: Dictionary = fronts.get(int(t.road), {})
		var ctx := {
			"seen_kinds": f.get("seen_kinds", []),
			"boss_imminent": bool(f.get("boss_imminent", false)),
			"policy_id": policy_id,
			"tower_role": str(t.role),
		}
		var dgrade: int = 2 if (gcap >= 2 and mana >= 150.0) else 1
		for ab in open_abs:
			var slot_id := str(ab.id)
			# Limit width per slot to avoid diminishing-return waste
			if host.get("grafts", {}).get(slot_id, []).size() >= 2:
				continue
			for fam_raw in open_runes:
				var fam := str(fam_raw)
				if fam == str(host.rune):
					continue
				if game.rune_grade_cost(fam, dgrade) > mana:
					continue
				var donor := {"rune": fam, "grade": dgrade, "grafts": {}}
				var res := CraftAdvisor.score_graft(game, obs, host, slot_id, donor, ctx)
				if bool(res.get("legal", false)) and not bool(res.get("off_carrier", false)) and float(res.cost) <= mana:
					if float(res.score) > float(best.score):
						best = res
						best["tid"] = int(t.tid)
	return best


static func _find_best_rune_upgrade(game, obs: Dictionary, fronts: Dictionary, policy_id: String, tier: String) -> Dictionary:
	var mana := float(obs.wallet.mana)
	var gcap: int = int(obs.economy.shop_grade_cap)
	var best_tid := -1
	var best_grade := 0
	var best_fam := ""
	var best_is_root_replace := false
	var best_score := -1e9

	for t in obs.get("towers", []):
		if t.rune == null or str(t.role) == "supporter":
			continue
		var is_grafted: bool = int(t.graft_count) > 0
		if is_grafted and tier == "novice":
			continue
		var cur_g := int(t.rune_grade)
		if cur_g >= gcap:
			continue
		var next_g := cur_g + 1
		var fam := str(t.rune_family)
		var extra_fee := 30.0 if is_grafted else 0.0
		var cost := float(game.rune_grade_cost(fam, next_g)) + extra_fee
		if cost > mana:
			continue
		var f: Dictionary = fronts.get(int(t.road), {})
		var s := (40.0 * float(next_g) * (1.25 if is_grafted else 1.0)) / maxf(25.0, cost) * 100.0
		if bool(f.get("is_next_front", false)):
			s *= 1.45
		if bool(f.get("boss_imminent", false)):
			s *= 1.35
		if policy_id == "concentrated_builder":
			s *= 1.35
		if s > best_score:
			best_score = s
			best_tid = int(t.tid)
			best_grade = next_g
			best_fam = fam
			best_is_root_replace = is_grafted

	if best_tid < 0:
		return {"tid": -1}
	return {
		"action": "upgrade_rune_root_replace" if best_is_root_replace else "upgrade_rune_direct",
		"tid": best_tid,
		"family": best_fam,
		"grade": best_grade,
		"reason": "%s_%sG%d" % ["root_replace" if best_is_root_replace else "direct_upgrade", best_fam, best_grade],
	}
