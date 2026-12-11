extends RefCounted
## Real crafting, artifact, and merchant opportunity-cost evaluator for automated Gameplay V2 policies.
##
## Uses the live compiler (scripts/rune_lib.gd + data/rune_mechanics_v1.json) and unlock-filtered
## curated build pool (data/curated_builds_v1.json) rather than hardcoded Electric+Poison recipes.

const Artifacts := preload("res://scripts/artifacts.gd")
const Bodies := preload("res://scripts/bodies.gd")

static var _curated_cache: Array = []

const ENEMY_COUNTERS := {
	"support":  {"poison": 1.65, "light": 1.45, "fire": 1.2, "meteor": 1.25},
	"healers":  {"poison": 1.65, "light": 1.45, "fire": 1.2, "meteor": 1.25},
	"brute":    {"stone": 1.65, "fire": 1.35, "poison": 1.35, "blood": 1.2},
	"armored":  {"stone": 1.65, "fire": 1.35, "poison": 1.35, "blood": 1.2},
	"boss":     {"stone": 1.6, "poison": 1.45, "fire": 1.35, "ice": 1.25, "light": 1.2},
	"fast":     {"ice": 1.65, "wind": 1.55, "blood": 1.45, "electric": 1.3},
	"raiders":  {"ice": 1.65, "wind": 1.55, "blood": 1.45, "electric": 1.3},
	"mage":     {"ice": 1.4, "wind": 1.4, "light": 1.35, "electric": 1.25},
	"shielded": {"electric": 1.45, "light": 1.4, "fire": 1.3, "hive": 1.3, "poison": 1.25},
	"swarm":    {"electric": 1.5, "meteor": 1.45, "volcano": 1.45, "fire": 1.35, "wind": 1.3},
	"normal":   {"fire": 1.15, "electric": 1.15, "wind": 1.1, "stone": 1.1, "ice": 1.1},
}

const PAIR_SYNERGY := {
	"water+electric": 1.35,   # wet_conducts
	"electric+water": 1.35,
	"water+ice": 1.35,        # wet_freezes_faster
	"ice+water": 1.35,
	"fire+stone": 1.30,       # burn_softens_shred
	"stone+fire": 1.30,
	"wind+blood": 1.40,       # forced_bleed
	"blood+wind": 1.40,
	"ice+light": 1.25,        # frozen_refracts
	"light+ice": 1.25,
	"fire+poison": 1.25,      # dual sustained DoT
	"poison+fire": 1.25,
	"electric+ice": 1.25,     # instant multi-target CC
	"electric+mana": 1.30,    # high-frequency siphon engine
	"light+stone": 1.28,      # column armor shred
	"fire+water": 0.65,       # wet_douses_burn anti-synergy on same tower
	"water+fire": 0.65,
}

const SUPPORTER_FAMILIES := {
	"ice": 1.45,
	"water": 1.45,
	"stone": 1.40,
	"light": 1.40,
	"wind": 1.30,
	"mana": 1.30,
	"poison": 1.20,
}

const HIGH_CADENCE_HOSTS := ["electric", "light", "wind", "fire", "water", "ice", "blood", "poison"]

## Empirical carry-role base multipliers grounded in BUILD_BENCHMARK_RESULTS.md
## (distinguishes standalone carry hosts from control/enabler hosts when a front has 0-1 towers).
const CARRY_HOST_WEIGHT := {
	"electric": 1.32,
	"fire": 1.28,
	"poison": 1.26,
	"stone": 1.25,
	"light": 1.25,
	"meteor": 1.24,
	"volcano": 1.22,
	"hive": 1.15,
	"ice": 1.04,
	"blood": 0.94,
	"wind": 0.92,
	"golem": 0.88,
	"water": 0.85,
	"mana": 0.76,
}

const BODY_MECHANIC_WEIGHT := {
	"execute": 1.38,
	"echo": 1.32,
	"bounce": 1.30,
	"split": 1.30,
	"pierce": 1.28,
	"death_wave": 1.24,
	"aura": 1.22,
	"disrupt": 1.20,
	"focus": 1.18,
	"rhythm": 1.18,
	"mark": 1.16,
	"proximity": 1.12,
	"slow_tile": 1.10,
	"traps": 1.08,
}


## Generic data-driven body evaluator using public Bodies definitions (aps, rune_mult, mechanic, potency, coverage).
static func score_body(body_id: String, grade: int, obs: Dictionary, policy_id := "adaptive_generalist") -> float:
	var d: Dictionary = Bodies.def(body_id)
	if d.is_empty():
		return 1.0
	var role := Bodies.role(body_id)
	if role == "supporter":
		var potency: float = float(d.get("potency", 1.0)) * (1.0 + 0.15 * float(maxi(1, grade) - 1))
		var clk: Dictionary = d.get("clock", {})
		var clk_kind := str(clk.get("kind", "always"))
		var clk_mult := 1.0
		if clk_kind == "pulse":
			clk_mult = 0.82
		elif clk_kind == "dwell":
			clk_mult = 1.08
		elif clk_kind == "threshold":
			clk_mult = 0.78
		var cov: Dictionary = d.get("coverage", {})
		var prov := str(cov.get("provider", "circle"))
		var reach: float = float(cov.get("r", cov.get("link_r", cov.get("partner_r", 2.5))))
		var reach_mult: float = clampf(0.75 + reach * 0.14, 0.85, 1.45)
		var existing_sups := 0
		for t in obs.get("towers", []):
			if str(t.get("role", "")) == "supporter":
				existing_sups += 1
		if prov == "overlap" and existing_sups < 2:
			reach_mult *= 0.45
		elif prov == "triangle" and existing_sups < 2:
			reach_mult *= 0.50
		elif prov == "cone":
			reach_mult *= 0.90
		var rrank := _rarity_rank(Bodies.rarity(body_id))
		var base := potency * clk_mult * reach_mult * (1.0 + 0.08 * float(rrank))
		if policy_id == "support_architect":
			base *= 1.15
		return base

	var aps_val: float = Bodies.aps(body_id, grade)
	var rmult: float = Bodies.rune_mult(body_id, grade)
	var mech := Bodies.mechanic(body_id)
	var mech_mult: float = float(BODY_MECHANIC_WEIGHT.get(mech, 1.05))
	var rrank := _rarity_rank(Bodies.rarity(body_id))
	var score := aps_val * rmult * mech_mult * (1.0 + 0.06 * float(rrank))

	var same_count := 0
	var has_mech := false
	var atk_count := 0
	for t in obs.get("towers", []):
		if str(t.get("role", "")) != "attacker":
			continue
		atk_count += 1
		if str(t.get("body_id", "")) == body_id:
			same_count += 1
		if Bodies.mechanic(str(t.get("body_id", ""))) == mech:
			has_mech = true
	if atk_count >= 1 and not has_mech and mech in ["mark", "slow_tile", "disrupt", "aura"]:
		score *= 1.12
	elif same_count >= 3:
		score *= 0.93
	return score


static func curated_builds(obs: Dictionary) -> Array:
	if _curated_cache.is_empty():
		var raw := FileAccess.get_file_as_string("res://data/curated_builds_v1.json")
		var parsed = JSON.parse_string(raw)
		if parsed is Dictionary and parsed.get("builds") is Array:
			_curated_cache = parsed.builds
	var open_runes: Array = obs.get("unlocks", {}).get("runes", [])
	var gcap: int = int(obs.get("unlocks", {}).get("rune_grade_cap", 5))
	var dcap: int = int(obs.get("unlocks", {}).get("graft_depth_limit", 5))
	var out: Array = []
	for b in _curated_cache:
		if int(b.get("min_unlocked_grade", 1)) > gcap:
			continue
		if int(b.get("depth", 1)) > dcap:
			continue
		var ok := true
		for fam in b.get("required_families", []):
			if not open_runes.is_empty() and str(fam) not in open_runes:
				ok = false
				break
		if ok:
			out.append(b)
	return out


## Scores attaching `donor_node` (optional `pick`) onto `host_node`'s `slot_id` using the live compiler.
static func score_graft(game, obs: Dictionary, host_node: Dictionary, slot_id: String,
		donor_node: Dictionary, context: Dictionary = {}) -> Dictionary:
	var rl = game.rl
	var candidate: Dictionary = host_node.duplicate(true)
	if not candidate.has("grafts") or not (candidate.grafts is Dictionary):
		candidate["grafts"] = {}
	var existing: Array = candidate.grafts.get(slot_id, []).duplicate(true)
	var width_rank: int = existing.size()
	var donor_copy: Dictionary = donor_node.duplicate(true)
	if not donor_copy.has("grafts"):
		donor_copy["grafts"] = {}
	existing.append(donor_copy)
	candidate.grafts[slot_id] = existing

	var compiled: Dictionary = rl.compile_recipe(candidate)
	if compiled.has("error"):
		return {"legal": false, "score": -999.0, "reason": str(compiled.error.get("message", "compile_error"))}
	var rejected: Array = compiled.get("rejected", [])
	if not rejected.is_empty():
		return {"legal": false, "score": -999.0, "reason": "rejected"}

	# Read REAL compiler-measured adapter, pressure normalization, and off-carrier flags.
	var donor_fam := str(donor_copy.get("rune", ""))
	var donor_grade := int(donor_copy.get("grade", 1))
	var host_fam := str(host_node.get("rune", ""))
	var host_grade := int(host_node.get("grade", 1))
	var donor_depth: int = int(rl.node_depth(donor_copy))
	var host_depth: int = int(rl.node_depth(host_node))
	var new_depth: int = maxi(1, donor_depth)
	var all_ops: Array = rl.walk(compiled.get("ops", []))
	var off_carrier: bool = not compiled.get("off_carrier", []).is_empty()
	var pressure_m := 1.0
	var added_ops := 0
	var adapted_fallback := false
	for o in all_ops:
		var uid := str(o.get("uid", ""))
		if uid.contains(".%s%d." % [donor_fam, donor_grade]) or uid.contains(".%s0." % slot_id):
			added_ops += 1
			var p: Dictionary = o.get("params", {})
			if bool(o.get("off_carrier", false)) or float(o.get("carrier_mult", 1.0)) < 0.99:
				off_carrier = true
			if str(p.get("adapter", "")) in ["threshold_counter", "cadence_ramp", "imprint"]:
				adapted_fallback = true
			if p.get("pressure") is Dictionary:
				pressure_m = minf(pressure_m, float(p.pressure.get("m", 1.0)))
	for note in compiled.get("notes", []):
		var ns := str(note).to_lower()
		if ns.contains("off-carrier") or ns.contains("off_carrier"):
			off_carrier = true
	var carrier_compatible := not off_carrier and not adapted_fallback

	var depth_mult: float = pow(0.72, float(new_depth))
	var width_mult: float = pow(0.75, float(width_rank))
	var carrier_mult: float = 0.35 if off_carrier else (0.72 if adapted_fallback else 1.0)
	var pressure_factor: float = clampf(pressure_m, 0.35, 1.35)
	var base_power: float = (18.0 + 14.0 * float(donor_grade)) * (1.0 + 0.15 * float(host_grade - 1)) * pressure_factor

	# Pair elemental/mechanical synergy
	var pair_key := "%s+%s" % [host_fam, donor_fam]
	var pair_mult: float = float(PAIR_SYNERGY.get(pair_key, 1.05 if host_fam != donor_fam else 0.92))

	# Enemy trait counter bonus
	var counter_mult := 1.0
	var seen_kinds: Array = context.get("seen_kinds", [])
	for kind in seen_kinds:
		var m: float = float(ENEMY_COUNTERS.get(str(kind), {}).get(donor_fam, 1.0))
		counter_mult = maxf(counter_mult, m)
	if bool(context.get("boss_imminent", false)):
		counter_mult = maxf(counter_mult, float(ENEMY_COUNTERS["boss"].get(donor_fam, 1.0)))

	# Role & policy preferences
	var policy_id := str(context.get("policy_id", "adaptive_generalist"))
	var role_mult := 1.0
	if str(context.get("tower_role", "attacker")) == "supporter":
		role_mult = float(SUPPORTER_FAMILIES.get(donor_fam, 0.75))
	elif policy_id == "economy_specialist" and donor_fam == "mana":
		role_mult = 1.65
	elif policy_id == "mechanic_crafter" and host_fam != donor_fam:
		role_mult = 1.25

	# Diversity bonus (prevents collapsing all towers onto Electric+Poison)
	var fam_counts: Dictionary = _tower_family_counts(obs)
	var existing_count: int = int(fam_counts.get(donor_fam, 0))
	var diversity_mult: float = 1.15 if existing_count == 0 else (1.0 if existing_count == 1 else 0.85)
	if "N25" in obs.get("artifacts", []):
		diversity_mult *= 1.25 if existing_count == 0 else 1.0

	# Cost accounting (exact marginal mana cost + graft fee)
	var already_owned: bool = bool(context.get("already_owned", false))
	var buy_cost: float = 0.0 if already_owned else float(game.rune_grade_cost(donor_fam, donor_grade))
	var total_nodes: int = int(rl.node_size(host_node)) + int(rl.node_size(donor_copy))
	var fee: float = float(game.artifacts.graft_price(rl.graft_fee(total_nodes) * float(obs.get("economy", {}).get("graft_modifier", 1.0))))
	var marginal_cost: float = maxf(15.0, buy_cost + fee)

	# Respect account graft depth limit; only penalize stacking past the unlocked depth cap / very deep chains
	var dlim: int = maxi(1, int(obs.get("unlocks", {}).get("graft_depth_limit", 2)))
	var depth_penalty: float = 1.0 if (host_depth + new_depth) <= mini(3, dlim + 1) else 0.65

	var utility: float = base_power * depth_mult * width_mult * carrier_mult * pair_mult * counter_mult * role_mult * diversity_mult * depth_penalty
	var efficiency: float = (utility / marginal_cost) * 100.0
	return {
		"legal": true,
		"score": efficiency,
		"utility": utility,
		"cost": marginal_cost,
		"fee": fee,
		"off_carrier": off_carrier,
		"carrier_compatible": carrier_compatible,
		"pair_mult": pair_mult,
		"counter_mult": counter_mult,
		"slot": slot_id,
		"donor": donor_copy,
		"reason": "%s[%s]<-%sG%d (carrier=%s eff=%.1f)" % [host_fam, slot_id, donor_fam, donor_grade, "native" if not off_carrier else "off", efficiency],
	}


## Evaluates a list of candidate `{slot, donor}` options and returns the best legal option.
static func choose_best_graft(game, obs: Dictionary, host_node: Dictionary, candidates: Array, context: Dictionary = {}) -> Dictionary:
	var best := {"legal": false, "score": -999.0}
	for c in candidates:
		var slot_id := str(c.get("slot", ""))
		var donor: Dictionary = c.get("donor", {})
		var c_ctx := context.duplicate(true)
		if c.has("already_owned"):
			c_ctx["already_owned"] = bool(c.already_owned)
		var res := score_graft(game, obs, host_node, slot_id, donor, c_ctx)
		if bool(res.get("legal", false)) and float(res.score) > float(best.score):
			best = res
	return best


## Scores a host rune family for a new tower or upgrade, balancing counters, inflation, and diversity.
static func score_rune_for_need(game, obs: Dictionary, family: String, grade: int,
		need: Dictionary = {}, policy_id := "adaptive_generalist") -> float:
	var open_runes: Array = obs.get("unlocks", {}).get("runes", [])
	if not open_runes.is_empty() and family not in open_runes:
		return -999.0
	var cost: float = maxf(20.0, float(game.rune_grade_cost(family, grade)))
	var buys: float = float(obs.get("economy", {}).get("rune_buys", {}).get(family, 0.0))
	var inflation_pen: float = 1.0 / (1.0 + 0.14 * buys)

	var base_val := 40.0 * pow(1.65, float(grade - 1))
	if str(need.get("role", "attacker")) == "supporter":
		# Ally-mode supporters directly amp damage carrying their rune's tags (support_projections_v1.json).
		# Matching the covered attackers' rune families gives real multiplicative board DPS!
		var cov_fams: Dictionary = need.get("covered_families", {})
		if not cov_fams.is_empty():
			var w: float = float(cov_fams.get(family, 0.0))
			if w > 0.0:
				base_val *= 2.15 + minf(0.95, 0.35 * w)
			else:
				base_val *= float(SUPPORTER_FAMILIES.get(family, 0.85)) * 0.70
		else:
			base_val *= float(SUPPORTER_FAMILIES.get(family, 0.95))
	else:
		# Standalone fronts need real damage carries before pure utility/enabler hosts.
		var front_attackers: int = int(need.get("front_attackers", 0))
		if front_attackers == 0:
			base_val *= float(CARRY_HOST_WEIGHT.get(family, 1.0))
		else:
			base_val *= 0.5 + 0.5 * float(CARRY_HOST_WEIGHT.get(family, 1.0))
		if family == "mana":
			if policy_id == "economy_specialist":
				base_val *= 1.95
			elif obs.get("towers", []).size() <= 1:
				base_val *= 0.35
			else:
				base_val *= 0.85 if int(obs.get("wave", 0)) <= 4 else 0.55

	var counter_mult := 1.0
	for k in need.get("seen_kinds", []):
		counter_mult = maxf(counter_mult, float(ENEMY_COUNTERS.get(str(k), {}).get(family, 1.0)))
	if bool(need.get("boss_imminent", false)):
		counter_mult = maxf(counter_mult, float(ENEMY_COUNTERS["boss"].get(family, 1.0)))

	# Policy preferences (distinct strategic identities)
	var pol_mult := 1.0
	match policy_id:
		"concentrated_builder":
			if family in ["fire", "electric", "stone", "light", "meteor"]:
				pol_mult = 1.25
		"mechanic_crafter":
			if family in HIGH_CADENCE_HOSTS:
				pol_mult = 1.20
		"support_architect":
			if str(need.get("role", "")) == "supporter":
				var cov_fams: Dictionary = need.get("covered_families", {})
				if not cov_fams.is_empty():
					pol_mult = 1.25 if float(cov_fams.get(family, 0.0)) > 0.0 else 0.90
				else:
					pol_mult = float(SUPPORTER_FAMILIES.get(family, 1.0))
		"economy_specialist":
			if family == "mana" and _count_mana_towers(obs) == 0:
				pol_mult = 2.1

	# Family diversity across attackers (for supporters, matching covered attackers' families is desirable!)
	var fam_counts := _tower_family_counts(obs)
	var div_mult := 1.0
	if str(need.get("role", "attacker")) == "supporter":
		div_mult = 1.15 if int(fam_counts.get(family, 0)) >= 1 else 0.92
	else:
		div_mult = 1.18 if int(fam_counts.get(family, 0)) == 0 else (1.0 if int(fam_counts.get(family, 0)) == 1 else 0.85)
	return (base_val * counter_mult * pol_mult * inflation_pen * div_mult) / cost * 100.0


## Real synergy-aware artifact scoring (replaces blind enabled[0] in legacy profile_bot.gd).
static func score_artifact(game, obs: Dictionary, aid: String, policy_id := "adaptive_generalist") -> float:
	var catalog: Dictionary = Artifacts.data().get("artifacts", {})
	var a: Dictionary = catalog.get(aid, {})
	var rarity := str(a.get("rarity", "common"))
	var base_by_rarity := {"common": 32.0, "uncommon": 42.0, "rare": 54.0, "epic": 70.0, "legendary": 88.0}
	var score: float = float(base_by_rarity.get(rarity, 32.0))

	var towers: Array = obs.get("towers", [])
	var grafted_towers := 0
	var distinct_families: Dictionary = {}
	var has_mana := false
	var has_supporter := false
	var has_burn := false
	var has_poison := false
	var has_chain := false
	var has_field := false
	for t in towers:
		if int(t.get("graft_count", 0)) > 0:
			grafted_towers += 1
		for f in t.get("families", []):
			distinct_families[str(f)] = true
		var rf := str(t.get("rune_family", ""))
		if rf == "mana" or "mana" in t.get("families", []):
			has_mana = true
		if str(t.get("role", "")) == "supporter":
			has_supporter = true
		if rf == "fire" or "fire" in t.get("families", []):
			has_burn = true
		if rf == "poison" or "poison" in t.get("families", []):
			has_poison = true
		if rf == "electric" or "electric" in t.get("families", []):
			has_chain = true
		if rf in ["fire", "volcano", "wind", "meteor"]:
			has_field = true

	# Handle V2 planned artifacts (for both live catalog and V3 validation tests)
	match aid:
		"N25", "elemental_covenant":
			# Elemental Covenant scales powerfully with multi-family grafted towers
			score = 62.0 + float(grafted_towers) * 24.0 + float(distinct_families.size()) * 8.0
			if policy_id == "mechanic_crafter" or policy_id == "artifact_adapter":
				score += 18.0
			return score
		"N10", "mint_licence":
			score = 52.0 + (32.0 if has_mana else 8.0) + (20.0 if policy_id == "economy_specialist" else 0.0)
			return score
		"N12", "siphon_ledger":
			score = 48.0 + (36.0 if has_mana else 6.0) + (24.0 if policy_id == "economy_specialist" else 0.0)
			return score
		"N03", "relay_beacons":
			score = 46.0 + (34.0 if has_supporter else 4.0) + (24.0 if policy_id == "support_architect" else 0.0)
			return score
		"N08", "wayfinder_lantern":
			score = 44.0 + (26.0 if policy_id == "explorer" else 8.0)
			return score
		"N17", "grafters_insight":
			score = 50.0 + float(grafted_towers) * 18.0 + (22.0 if policy_id == "mechanic_crafter" else 0.0)
			return score

	# Live catalog scoring by actual effect / params
	var params: Dictionary = a.get("params", {})
	var grants := str(a.get("grants_effect", ""))
	if aid == "R01" or grants.begins_with("graft."):
		score += float(grafted_towers) * 16.0 + (22.0 if policy_id == "mechanic_crafter" else 6.0)
	if aid == "R02" or params.has("status_duration_mult"):
		score += 18.0 if (has_burn or has_poison or grafted_towers >= 2) else 4.0
	if aid in ["R03", "R04"] or params.has("field_duration_mult"):
		score += 20.0 if has_field else 2.0
	if aid == "R07" or params.has("shared_target_bonus"):
		score += 16.0 if towers.size() >= 2 else 4.0
	if aid == "C03" or params.has("attack_speed_mult"):
		score += 14.0
	if aid == "C04" or params.has("boss_stones"):
		score += 14.0 if int(obs.get("wave", 0)) <= 10 else 4.0
	if aid == "C02" or params.has("merchant_discount"):
		score += 18.0 if policy_id in ["explorer", "economy_specialist"] else 5.0
	if aid == "C01":
		score += 12.0 if int(obs.get("wave", 0)) <= 6 else 4.0
	if grants.begins_with("burn."):
		score += 24.0 if has_burn else -14.0
	if grants.begins_with("poison."):
		score += 24.0 if has_poison else -14.0
	if grants.begins_with("chain."):
		score += 24.0 if has_chain else -14.0
	if aid == "E02" or aid == "E03":
		score += 16.0 + float(grafted_towers) * 8.0
	if aid == "S05":
		score -= 10.0  # weak under V2 no-passive-mana unless reworked
	if policy_id == "artifact_adapter" and rarity in ["rare", "epic", "legendary"]:
		score += 12.0
	return score


## Scores a traveling merchant offer against stone opportunity cost and current defensive pressure.
static func score_merchant_offer(game, obs: Dictionary, offer: Dictionary,
		policy_id := "adaptive_generalist", defense_pressure := 0.0) -> Dictionary:
	var price := int(offer.get("price", 999))
	var currency := str(offer.get("currency", "stones"))
	var stones := int(obs.get("wallet", {}).get("stones", 0))
	var mana := float(obs.get("wallet", {}).get("mana", 0.0))
	if currency == "stones" and price > stones:
		return {"buy": false, "net": -999.0, "reason": "unaffordable"}
	if currency == "mana" and float(price) > mana:
		return {"buy": false, "net": -999.0, "reason": "unaffordable"}

	var tower_cost: int = maxi(1, int(obs.get("economy", {}).get("tower_cost", 10)))
	var otype := str(offer.get("type", ""))
	var intrinsic := 0.0

	if otype == "artifact" or offer.has("artifact"):
		var aid := str(offer.get("artifact", ""))
		intrinsic = score_artifact(game, obs, aid, policy_id) * 1.15
	elif otype == "body" and offer.get("item") is Dictionary:
		var bid := str(offer.item.get("tower", ""))
		var bgrade := int(offer.item.get("grade", 1))
		var rrank := _rarity_rank(Bodies.rarity(bid))
		var role := Bodies.role(bid)
		var bscore := score_body(bid, bgrade, obs, policy_id)
		# Traveling merchant bodies do NOT advance the castle tower_buys counter and unlock non-common rarities.
		intrinsic = (24.0 + 18.0 * float(rrank) + bscore * 8.0) * pow(1.65, float(bgrade - 1))
		if bid not in obs.get("castle_shelf", []):
			intrinsic *= 1.18
		if role == "supporter":
			if policy_id == "support_architect":
				intrinsic *= 1.55
			else:
				var atk_cnt := 0
				for t in obs.get("towers", []):
					if str(t.get("role", "")) == "attacker":
						atk_cnt += 1
				intrinsic *= 1.10 if atk_cnt >= 3 else 0.70
		# Check if it merges with an owned tower/armory body
		for t in obs.get("towers", []):
			if str(t.body_id) == bid and int(t.body_grade) == bgrade:
				intrinsic *= 1.4
				break
	elif otype == "rune" and offer.get("item") is Dictionary:
		var rid := str(offer.item.get("rune", ""))
		var rgrade := int(offer.item.get("grade", 1))
		var castle_mana_equiv: float = float(game.rune_grade_cost(rid, rgrade))
		# Stones are scarce (~10-14 mana/stone); paying excessive stones for a low-grade off-build rune is poor EV
		intrinsic = castle_mana_equiv / 12.0 * (1.2 if rgrade >= 3 else 0.75)
		if rid in _owned_families(obs):
			intrinsic *= 1.15
		else:
			intrinsic *= 0.80
	elif otype == "pack":
		var qrank := _rarity_rank(str(offer.get("pack", {}).get("quality", "common")))
		var psize := str(offer.get("pack", {}).get("size", "small"))
		var size_mult := 1.45 if psize == "mega" else (1.15 if psize == "large" else 1.0)
		var open_bodies: Array = obs.get("unlocks", {}).get("bodies", [])
		var unlock_mult := 1.25 if open_bodies.size() >= 8 else (1.10 if open_bodies.size() >= 5 else 0.95)
		intrinsic = (28.0 + 18.0 * float(qrank)) * size_mult * unlock_mult
		if policy_id == "support_architect" and not obs.get("unlocks", {}).get("supporters", []).is_empty():
			intrinsic *= 1.20

	# Opportunity cost: if defense_pressure is high (e.g. undefended front before 2-front wave),
	# every stone spent away from building a tower carries a heavy penalty!
	var stone_weight: float = (1.55 if otype in ["body", "pack"] and defense_pressure < 0.5 else 2.2) + defense_pressure * 3.8
	if currency == "stones" and stones - price < tower_cost and defense_pressure >= 0.7:
		stone_weight *= 2.4
	var cost_penalty: float = float(price) * (stone_weight if currency == "stones" else 0.18)
	var net: float = intrinsic - cost_penalty
	return {
		"buy": net > 4.0,
		"net": net,
		"intrinsic": intrinsic,
		"cost_penalty": cost_penalty,
		"reason": "type=%s price=%d net=%.1f pressure=%.2f" % [otype, price, net, defense_pressure],
	}


static func _ability_carrier(spec: Dictionary, family: String, ability_id: String) -> String:
	var r: Dictionary = spec.get("runes", {}).get(family, {})
	for a in r.get("abilities", []):
		if str(a.get("id", "")) == ability_id:
			return str(a.get("carrier", ""))
	return ""


static func _best_pick_carrier(spec: Dictionary, family: String, grade: int, want_carrier: String) -> String:
	var r: Dictionary = spec.get("runes", {}).get(family, {})
	var fallback := ""
	for a in r.get("abilities", []):
		if int(a.get("grade", 1)) > grade:
			continue
		var c := str(a.get("carrier", ""))
		if fallback == "":
			fallback = c
		if _carriers_match(spec, want_carrier, c):
			return c
	return fallback


static func _carriers_match(spec: Dictionary, host_carrier: String, donor_carrier: String) -> bool:
	if host_carrier == "" or donor_carrier == "" or host_carrier == donor_carrier:
		return true
	var rules: Dictionary = spec.get("carriers", {})
	var host_def: Dictionary = rules.get(host_carrier, {})
	var accepts: Array = host_def.get("accepts", [])
	if donor_carrier in accepts:
		return true
	return false


static func _tower_family_counts(obs: Dictionary) -> Dictionary:
	var counts := {}
	for t in obs.get("towers", []):
		for f in t.get("families", []):
			var k := str(f)
			counts[k] = int(counts.get(k, 0)) + 1
	return counts


static func _owned_families(obs: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in _tower_family_counts(obs).keys():
		out.append(str(k))
	return out


static func _count_mana_towers(obs: Dictionary) -> int:
	var n := 0
	for t in obs.get("towers", []):
		if str(t.get("rune_family", "")) == "mana" or "mana" in t.get("families", []):
			n += 1
	return n


static func _rarity_rank(r: String) -> int:
	return {"common": 0, "uncommon": 1, "rare": 2, "epic": 3, "legendary": 4}.get(r, 0)
