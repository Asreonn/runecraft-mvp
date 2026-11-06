extends RefCounted
## Camp threat budget and seeded random army composition (v2).
## Constrains drawn army threat to camp budget (±10 %) and respects special unit caps.
## Special units (mage, shielded, support) never scale with normal count.
## Introduction order teaches each special type alone before pairs/triples.

const THREAT_VALUES := {
	"normal": 1.0,
	"fast": 1.15,
	"brute": 2.6,
	"shielded": 2.2,
	"mage": 2.8,
	"support": 2.5,
	"boss": 14.0,
}

const SPECIAL_KINDS := ["mage", "shielded", "support"]

const DEFAULT_CAMP_TEMPLATES: Array = [
	# Camp 1: Fundamentals (Normal, Fast, Brute, Boss) - No special units
	{
		"camp": 1,
		"weights": {"normal": 60, "fast": 30, "brute": 10},
		"caps": {"mage": 0, "shielded": 0, "support": 0},
		"min_wave": {},
		"threat_per_wave": [8.0, 10.0, 12.0, 14.0, 24.0]
	},
	# Camp 2: Introducing Mage alone (Haste aura alone, max 1 active, W9-10)
	{
		"camp": 2,
		"weights": {"normal": 45, "fast": 35, "brute": 15, "mage": 10},
		"caps": {"mage": 1, "shielded": 0, "support": 0},
		"min_wave": {"mage": 9},
		"threat_per_wave": [14.0, 16.0, 18.0, 20.0, 32.0]
	},
	# Camp 3: Introducing Shielded alone (Front guard, max 2 active)
	{
		"camp": 3,
		"weights": {"normal": 40, "fast": 30, "brute": 15, "shielded": 15},
		"caps": {"shielded": 2, "mage": 0, "support": 0},
		"min_wave": {"shielded": 11},
		"threat_per_wave": [20.0, 22.0, 24.0, 26.0, 40.0]
	},
	# Camp 4: Introducing Support (Healing / buffs, max 2 active)
	{
		"camp": 4,
		"weights": {"normal": 35, "fast": 25, "brute": 15, "shielded": 15, "support": 10},
		"caps": {"support": 2, "shielded": 2, "mage": 0},
		"min_wave": {"support": 16},
		"threat_per_wave": [26.0, 28.0, 30.0, 32.0, 48.0]
	},
	# Camp 5: Synergies / Pairs (Mage + Shielded / Support, max 2 of each)
	{
		"camp": 5,
		"weights": {"normal": 30, "fast": 20, "brute": 15, "shielded": 15, "mage": 10, "support": 10},
		"caps": {"mage": 2, "shielded": 2, "support": 1},
		"min_wave": {},
		"threat_per_wave": [32.0, 35.0, 38.0, 41.0, 58.0]
	},
	# Camp 6: Climax / Triples (Mage + Shielded + Support + Boss)
	{
		"camp": 6,
		"weights": {"normal": 25, "fast": 20, "brute": 15, "shielded": 15, "mage": 12, "support": 13},
		"caps": {"mage": 2, "shielded": 3, "support": 2},
		"min_wave": {},
		"threat_per_wave": [40.0, 44.0, 48.0, 52.0, 72.0]
	}
]


static func get_threat_values(spec: Dictionary = {}) -> Dictionary:
	var out: Dictionary = THREAT_VALUES.duplicate()
	var custom = spec.get("waves", {}).get("threat_values", {})
	if custom is Dictionary:
		out.merge(custom, true)
	return out


static func get_camp_templates(spec: Dictionary = {}) -> Array:
	var custom = spec.get("waves", {}).get("camp_templates", [])
	if custom is Array and not custom.is_empty():
		return custom
	return DEFAULT_CAMP_TEMPLATES


static func threat_of_army(troops: Array, threat_values: Dictionary) -> float:
	var total := 0.0
	for k in troops:
		total += float(threat_values.get(k, 1.0))
	return total


static func template_for(camp_index: int, wave_in_camp: int, spec: Dictionary = {}) -> Dictionary:
	var templates: Array = get_camp_templates(spec)
	var template: Dictionary = templates[camp_index % templates.size()].duplicate(true)
	var overrides: Array = template.get("wave_overrides", [])
	if not overrides.is_empty():
		var patch: Dictionary = overrides[clampi(wave_in_camp - 1, 0, overrides.size() - 1)]
		for key in patch:
			template[key] = patch[key].duplicate(true) if patch[key] is Dictionary or patch[key] is Array else patch[key]
	return template


static func generate_wave(camp_index: int, wave_in_camp: int, global_wave: int, seed_val: int, spec: Dictionary = {}, budget_mult: float = 1.0) -> Dictionary:
	var threat_values: Dictionary = get_threat_values(spec)
	var template: Dictionary = template_for(camp_index, wave_in_camp, spec)
	
	var wave_idx: int = clamp(wave_in_camp - 1, 0, template.threat_per_wave.size() - 1)
	var target_budget: float = float(template.threat_per_wave[wave_idx]) * budget_mult
	var min_budget: float = target_budget * 0.90
	var max_budget: float = target_budget * 1.10
	
	var is_boss_wave: bool = (wave_in_camp == 5)
	var caps: Dictionary = template.get("caps", {}).duplicate()
	var min_waves: Dictionary = template.get("min_wave", {}).duplicate()
	var weights: Dictionary = template.get("weights", {}).duplicate()
	
	# Small explicit stream, identical in Python; independent of engine RNG implementation.
	var rng_state: int = posmod(seed_val * 65537 + global_wave * 104729 + camp_index * 31 + wave_in_camp * 7, 2147483647)
	if rng_state <= 0: rng_state += 2147483646
	
	var troops: Array = []
	var special_counts: Dictionary = {"mage": 0, "shielded": 0, "support": 0}
	var current_threat := 0.0
	
	if is_boss_wave:
		troops.append("boss")
		current_threat += float(threat_values.get("boss", 14.0))
	assert(current_threat <= max_budget, "champion threat exceeds the authored camp budget")
	# Explicit teaching rows can guarantee the first sighting, without RNG skipping it.
	var minimum: Dictionary = template.get("minimum", {})
	for k in minimum:
		var n: int = mini(int(minimum[k]), int(caps.get(k, minimum[k])))
		for _j in n:
			if global_wave < int(min_waves.get(k, 1)): break
			var cost: float = float(threat_values.get(k, 1.0))
			if current_threat + cost > max_budget: break
			troops.append(k)
			current_threat += cost
			if special_counts.has(k): special_counts[k] += 1
	
	# Draw candidate units until near budget
	var attempts := 0
	while current_threat < target_budget * 0.92 and attempts < 200:
		attempts += 1
		var candidate_keys: Array = []
		var candidate_weights: Array = []
		var total_w := 0.0
		
		for k in weights:
			var allowed := true
			if special_counts.has(k):
				if special_counts[k] >= int(caps.get(k, 0)):
					allowed = false
				if global_wave < int(min_waves.get(k, 1)):
					allowed = false
			if allowed:
				candidate_keys.append(k)
				var w := float(weights[k])
				candidate_weights.append(w)
				total_w += w
		
		if candidate_keys.is_empty():
			candidate_keys = ["normal"]
			candidate_weights = [1.0]
			total_w = 1.0
		
		# Weighted choice
		rng_state = (rng_state * 48271) % 2147483647
		var roll: float = float(rng_state - 1) / 2147483646.0 * total_w
		var chosen := str(candidate_keys[0])
		var acc := 0.0
		for j in candidate_keys.size():
			acc += float(candidate_weights[j])
			if roll <= acc:
				chosen = str(candidate_keys[j])
				break
		
		var t_cost: float = float(threat_values.get(chosen, 1.0))
		if current_threat + t_cost <= max_budget:
			troops.append(chosen)
			current_threat += t_cost
			if special_counts.has(chosen):
				special_counts[chosen] += 1
		else:
			# If this unit would exceed max budget, try smaller units
			if chosen != "normal":
				var norm_cost: float = float(threat_values.get("normal", 1.0))
				if current_threat + norm_cost <= max_budget:
					troops.append("normal")
					current_threat += norm_cost
			break
	
	# Budget constraint enforcement (must be strictly within ±10%)
	# 1. If under min_budget, pad with normal units
	while current_threat < min_budget:
		troops.append("normal")
		current_threat += float(threat_values.get("normal", 1.0))
	
	# 2. If over max_budget, downgrade or remove non-boss units
	var trim_idx := troops.size() - 1
	while trim_idx >= 0 and current_threat > max_budget:
		var k := str(troops[trim_idx])
		if k != "boss":
			var t_cost: float = float(threat_values.get(k, 1.0))
			if current_threat - t_cost >= min_budget:
				troops.remove_at(trim_idx)
				current_threat -= t_cost
				if special_counts.has(k):
					special_counts[k] -= 1
			elif k != "normal":
				var norm_cost: float = float(threat_values.get("normal", 1.0))
				if current_threat - t_cost + norm_cost >= min_budget and current_threat - t_cost + norm_cost <= max_budget:
					troops[trim_idx] = "normal"
					current_threat = current_threat - t_cost + norm_cost
					if special_counts.has(k):
						special_counts[k] -= 1
		trim_idx -= 1

	# Front guards precede their protected champion; no boss-first solo focus exploit.
	if is_boss_wave:
		troops.erase("boss")
		troops.insert(mini(troops.size(), int(floor(troops.size() * float(template.get("boss_position", 0.75))))), "boss")
	return {
		"troops": troops,
		"threat": current_threat,
		"target_budget": target_budget,
		"min_budget": min_budget,
		"max_budget": max_budget,
		"caps": caps,
		"special_counts": special_counts
	}
