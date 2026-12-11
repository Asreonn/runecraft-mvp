extends RefCounted
## Pure planning and threat allocation. IDs stay stable for the lifetime of a map.
const DATA_PATH := "res://data/camps_v2.json"
const ROAD_COUNT := 4


static func config() -> Dictionary:
	return preload("res://scripts/data_override.gd").load_json(DATA_PATH)


static func map_value(values: Array, map_index: int) -> int:
	return int(values[clampi(map_index - 1, 0, values.size() - 1)])


static func cap(wave: int, rules: Dictionary) -> int:
	for i in range(rules.parallel_cap.size() - 1, -1, -1):
		if wave >= int(rules.parallel_cap[i][0]):
			return int(rules.parallel_cap[i][1])
	return 1


static func is_opening_camp(c: Dictionary) -> bool:
	return int(c.rank_on_road) == 0 and c.archetype in ["outpost", "camp"]


static func is_terminal(c: Dictionary) -> bool:
	return c.status in ["destroyed", "routed"]


## The same transition advances a hypothetical clear and books an actual champion outcome.
static func resolve_attack(c: Dictionary, champion_dead: bool) -> void:
	if int(c.attacks_left) > 1:
		c.attacks_left -= 1
		c.status = "waiting"
	elif champion_dead:
		c.attacks_left = 0
		c.status = "destroyed"
	else:
		# User decision (2026-12-02): first champion leak deals heavy castle damage and immediately routs the camp with no reward (no retry).
		c.attacks_left = 0
		c.status = "routed"


static func plan(camps: Array, seed: int, map_index: int, completed: int, recent: Array, data: Dictionary, diagnostics: Variant = null) -> Array:
	var virtual: Array = camps.duplicate(true)
	var remaining := 0
	for c: Dictionary in virtual:
		remaining += int(c.attacks_left)
	var schedule: Array = []
	var previous: Array = recent.duplicate(true)
	for w in range(completed + 1, completed + remaining + 1):
		if remaining == 0: break
		var launch := _choose(virtual, seed, map_index, w, remaining, previous, data)
		var ids: Array = launch.ids
		assert(not ids.is_empty(), "director has no legal launch")
		if ids.is_empty(): break
		schedule.append(ids)
		if diagnostics != null: diagnostics.append(launch.coordination)
		for id: int in ids:
			resolve_attack(virtual[id], true)
		remaining -= ids.size()
		previous.push_front(ids)
		if previous.size() > 2: previous.pop_back()
	return schedule


static func _choose(camps: Array, seed: int, map_index: int, w: int, remaining: int, recent: Array, data: Dictionary) -> Dictionary:
	var rules: Dictionary = data.director
	var front_cap := cap(w, rules)
	var horizon := maxi(w, map_value(rules.waves_per_map, map_index))
	var capacity := [0, 0, 0, 0, 0]
	for future in range(w + 1, horizon + 1):
		var future_cap := cap(future, rules)
		for count in range(1, ROAD_COUNT + 1):
			capacity[count] += mini(count, future_cap)
	var road_demand := [0, 0, 0, 0]
	var candidates: Array[Dictionary] = []
	var retries: Array[Dictionary] = []
	var previous: Array = recent[0] if not recent.is_empty() else []
	var idle := [true, true, true, true]
	for ids: Array in recent:
		for id: int in ids:
			idle[camps[id].road] = false
	for c: Dictionary in camps:
		if is_terminal(c): continue
		road_demand[c.road] += int(c.attacks_left)
		var first := int(data.compositions[c.composition].get("first_wave", 1))
		if not is_opening_camp(c): first = maxi(first, 3)
		if w < first: continue
		var eligible := maxi(1, horizon - maxi(w, first) + 1)
		var urgency := float(c.attacks_left) / eligible
		for ahead: Dictionary in camps:
			if ahead.road == c.road and int(ahead.rank_on_road) < int(c.rank_on_road) and ahead.attacks_left == ahead.attacks_total:
				urgency *= float(rules.rear_weight)
				break
		var repeat: bool = c.id in previous
		if repeat: urgency *= float(rules.repeat_penalty)
		if idle[c.road]: urgency *= 1.0 + float(rules.idle_front_bonus)
		var row := {"id": c.id, "road": c.road, "profile": c.composition, "final": int(c.attacks_left) == 1,
			"score": urgency, "repeat": repeat, "tie": hash([seed, w, c.id]), "retry": int(c.retries) > 0}
		(retries if row.retry else candidates).append(row)
	# 4 Dec (user: "a camp behind sent troops down the road while the camp in front still stood — must not happen"):
	# a camp may attack only once every camp ahead of it on its road (lower rank_on_road) is finished. Falls back to
	# the old weighting only if that would leave no legal launch at all (the director never stalls).
	var open_cands := candidates.filter(func(row): return not _blocked_by_front(camps, int(row.id)))
	var open_retries := retries.filter(func(row): return not _blocked_by_front(camps, int(row.id)))
	if not open_cands.is_empty() or not open_retries.is_empty():
		candidates.assign(open_cands)
		retries.assign(open_retries)

	var normal_demand := road_demand.duplicate()
	for retry: Dictionary in retries: normal_demand[retry.road] -= 1
	var early := float(w) < float(horizon) * float(rules.front_exhaustion_before)
	if early:
		for row: Dictionary in candidates:
			if normal_demand[row.road] == 1:
				row.score *= float(rules.front_exhaustion_weight)
	var slots := _slot_target(seed, w, horizon, remaining - retries.size(), rules)
	var picked: Array[Dictionary] = []
	# Construct the wave that would have run after a champion death, then let retries displace it.
	while picked.size() < slots:
		var best := _best(candidates, picked, normal_demand, w, horizon, front_cap, false)
		if best.is_empty(): break
		picked.append(best)
	_fill_required(candidates, picked, normal_demand, w, horizon, front_cap, capacity)
	var coordination := "none"
	if w >= int(rules.coordinated_same_road_from):
		var pair := _coordinated_pick(candidates, picked, normal_demand, w, front_cap, capacity, early)
		if not pair.is_empty():
			coordination = "eligible"
			var roll := float(hash([seed, w, "coordinated_front"]) % 10000) / 10000.0
			if roll < float(rules.coordinated_same_road_chance):
				coordination = "intentional"
				picked = pair
	for retry: Dictionary in retries:
		var displaced := _replacement(picked, retry, w, front_cap)
		if displaced >= 0: picked.remove_at(displaced)
		if _fits(retry, picked, w, front_cap, true): picked.append(retry)
	if picked.is_empty():
		var best := _best(candidates, picked, road_demand, w, horizon, front_cap, false)
		if not best.is_empty(): picked.append(best)
	var ids: Array = picked.map(func(row): return int(row.id))
	ids.sort()
	return {"ids": ids, "coordination": coordination}


## True when a camp ahead of `id` on the same road (closer to the castle) still has attacks to make.
static func _blocked_by_front(camps: Array, id: int) -> bool:
	var c: Dictionary = camps[id]
	for ahead: Dictionary in camps:
		if ahead.road == c.road and int(ahead.rank_on_road) < int(c.rank_on_road) and not is_terminal(ahead):
			return true
	return false


## Trade one ordinary slot for a second camp on an already selected road. A trade must
## leave enough distinct-front capacity in the suffix and cannot consume a front early.
static func _coordinated_pick(candidates: Array[Dictionary], picked: Array[Dictionary], demand: Array,
		w: int, front_cap: int, capacity: Array, early: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if picked.size() < 2: return result
	var fronts := {}
	for row: Dictionary in picked:
		if fronts.has(row.road): return result
		fronts[row.road] = row
	var lowest := INF
	for row: Dictionary in candidates:
		if row.repeat or row in picked or not fronts.has(row.road): continue
		var partner: Dictionary = fronts[row.road]
		if partner.repeat or (early and demand[row.road] <= 2): continue
		for i in picked.size():
			var victim: Dictionary = picked[i]
			if victim.road == row.road or float(victim.score) > lowest: continue
			var trial := picked.duplicate()
			trial.remove_at(i)
			if not _fits(row, trial, w, front_cap, true): continue
			trial.append(row)
			if _deficit(trial, demand, capacity).is_empty():
				result = trial
				lowest = float(victim.score)
	return result


static func _fill_required(candidates: Array[Dictionary], picked: Array[Dictionary], demand: Array, w: int,
		horizon: int, front_cap: int, capacity: Array) -> void:
	# A Hall capacity bound over every subset of roads identifies mandatory launches.
	# When a distinct slot cannot cover the deficit, merge before extending the schedule.
	for merge: bool in [false, true]:
		var needed := _deficit(picked, demand, capacity)
		while not needed.is_empty():
			var best := _best(candidates, picked, demand, w, horizon, front_cap, merge, needed)
			if best.is_empty(): break
			picked.append(best)
			needed = _deficit(picked, demand, capacity)


static func _slot_target(seed: int, w: int, horizon: int, remaining: int, rules: Dictionary) -> int:
	if remaining <= horizon - w + 1: return 1
	var extras := remaining - (horizon - w + 1)
	var opportunities: Array = []
	for future in range(w, horizon + 1):
		for slot in range(1, cap(future, rules)):
			# Second fronts spread across the later waves. Third fronts arrive after those.
			var jitter := float(hash([seed, future, slot, "slots"]) % 1000) / 1000.0
			opportunities.append([future, float(future) * 0.12 + jitter - float(slot) * 2.0])
	opportunities.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[0] > b[0])
	var target := 1
	for i in mini(extras, opportunities.size()):
		if opportunities[i][0] == w: target += 1
	return target


static func _fits(row: Dictionary, picked: Array[Dictionary], w: int, front_cap: int, merge: bool) -> bool:
	var roads := {}
	for other: Dictionary in picked:
		if other.id == row.id or (w < 6 and row.final and other.final): return false
		if not merge and row.road == other.road: return false
		roads[other.road] = true
	return roads.has(row.road) or roads.size() < front_cap


static func _best(candidates: Array[Dictionary], picked: Array[Dictionary], demand: Array, w: int, horizon: int,
		front_cap: int, merge: bool, needed: Array = []) -> Dictionary:
	var best := {}
	var best_priority := -INF
	for row: Dictionary in candidates:
		if not needed.is_empty() and row.road not in needed: continue
		if not _fits(row, picked, w, front_cap, merge): continue
		var priority: float = row.score
		priority += 2.0 * maxi(0, int(demand[row.road]) - (horizon - w))
		if row.repeat and candidates.any(func(other): return other.road == row.road and not other.repeat and _fits(other, picked, w, front_cap, merge)):
			priority -= 4.0
		if best.is_empty() or priority > best_priority or (is_equal_approx(priority, best_priority) and _variety_key(row, picked) > _variety_key(best, picked)):
			best = row
			best_priority = priority
	return best


static func _variety_key(row: Dictionary, picked: Array[Dictionary]) -> int:
	return int(row.tie) + (4294967296 if not picked.any(func(other): return other.profile == row.profile) else 0)


static func _replacement(picked: Array[Dictionary], retry: Dictionary, w: int, front_cap: int) -> int:
	var victim := -1
	for i in picked.size():
		if picked[i].retry: continue
		var others := picked.duplicate()
		others.remove_at(i)
		if _fits(retry, others, w, front_cap, false) and (victim == -1 or float(picked[i].score) < float(picked[victim].score)):
			victim = i
	if victim >= 0: return victim
	for i in picked.size():
		if picked[i].retry: continue
		var others := picked.duplicate()
		others.remove_at(i)
		if _fits(retry, others, w, front_cap, true) and (victim == -1 or float(picked[i].score) < float(picked[victim].score)):
			victim = i
	return victim


static func _deficit(picked: Array[Dictionary], demand: Array, capacity: Array) -> Array:
	var left := demand.duplicate()
	for row: Dictionary in picked: left[row.road] -= 1
	# For k roads only the k largest demands can produce the worst deficit.
	var ordered := [0, 1, 2, 3]
	ordered.sort_custom(func(a, b): return left[a] > left[b] if left[a] != left[b] else a < b)
	var total := 0
	var most := 0
	var size := 0
	for i in ROAD_COUNT:
		total += int(left[ordered[i]])
		var deficit: int = total - int(capacity[i + 1])
		if deficit > most:
			most = deficit
			size = i + 1
	return ordered.slice(0, size)


static func _wave_threat(wave: int, length: int, map_scale: float, t0: float, wave_25: float, rules: Dictionary) -> float:
	var mode := str(rules.get("curve_mode", "legacy"))
	var w := float(maxi(1, wave) - 1)
	match mode:
		"power":
			# Smooth power-law curve (avoids blind wave-25 compression and Wave-6 brick wall).
			var b0: float = float(rules.get("threat_base", t0))
			var k: float = maxf(1.0, float(rules.get("threat_k", 5.0)))
			var p: float = float(rules.get("threat_power", 1.45))
			return b0 * pow(1.0 + w / k, p) * map_scale
		"bounded_exp":
			# Bounded-exponential curve with decelerating exponent over wave index.
			var b0: float = float(rules.get("threat_base", t0))
			var r0: float = float(rules.get("threat_rate", 1.16))
			var cap_mult: float = float(rules.get("threat_cap_mult", 9.0))
			var raw: float = pow(r0, w)
			var bounded: float = cap_mult * raw / (cap_mult - 1.0 + raw)
			return b0 * bounded * map_scale
		"piecewise":
			# Three-act pacing: Early W1-5 gentle, Mid W6-11 steady, Late W12-16 climax.
			var b0: float = float(rules.get("threat_base", t0))
			var mult := 1.0
			if wave <= 5:
				mult = 1.0 + 0.32 * float(wave - 1)
			elif wave <= 11:
				mult = 2.28 + 0.55 * float(wave - 5)
			else:
				mult = 5.58 + 0.85 * float(wave - 11)
			return b0 * mult * map_scale
		_:
			var growth := pow(wave_25 / (t0 * map_scale), 1.0 / maxi(1, length - 1))
			return t0 * pow(growth, w) * map_scale


static func budgets(camps: Array, ids: Array, wave: int, map_index: int, data: Dictionary,
		t0: float, wave_25: float, map_factor: float, boss_threat: float) -> Dictionary:
	if ids.is_empty(): return {}
	var rules: Dictionary = data.director
	var map_scale := pow(map_factor, map_index - 1)
	var length := map_value(rules.waves_per_map, map_index)
	var roads := {}
	for id: int in ids:
		var r: int = camps[id].road
		roads[r] = int(roads.get(r, 0)) + 1
	var wave_t := _wave_threat(wave, length, map_scale, t0, wave_25, rules)
	var base := wave_t * pow(float(roads.size()), -float(rules.front_exponent))
	var out := {}
	for id: int in ids:
		var c: Dictionary = camps[id]
		var index := int(c.attacks_total) - int(c.attacks_left) + 1
		# mean(class) times the camp's proportional class share simplifies to class / camp count.
		var regular := base * float(c.threat_class) / float(roads[c.road]) * (1.0 + float(rules.local_step) * (index - 1))
		var champion: Dictionary = data.champions[data.archetypes[c.archetype].champion]
		var final := int(c.attacks_left) == 1
		out[id] = {"regular": regular, "champion": champion if final else {},
			"total": regular + (boss_threat * float(champion.factor) if final else 0.0), "index": index}
	_apply_opening(out, wave, rules)
	return out


## User 6 Dec: the opening ramp (3 soldiers, then 4, runners from wave 3, brutes from wave 4). The whole wave's
## regular threat is capped at opening.threat[w-1] (shared by its camps in their curve proportions) and drawn only
## from opening.weights[w-1]. Champion power is untouched. Waves past the table follow the curve alone.
static func _apply_opening(out: Dictionary, wave: int, rules: Dictionary) -> void:
	var opening: Dictionary = rules.get("opening", {})
	var caps: Array = opening.get("threat", [])
	if wave < 1 or wave > caps.size() or out.is_empty(): return
	var sum := 0.0
	for id in out: sum += float(out[id].regular)
	var scale := minf(1.0, float(caps[wave - 1]) / sum) if sum > 0.0 else 1.0
	var weights: Array = opening.get("weights", [])
	for id in out:
		var row: Dictionary = out[id]
		var champion := float(row.total) - float(row.regular)
		row.regular = float(row.regular) * scale
		row.total = float(row.regular) + champion
		if wave <= weights.size(): row["weights"] = weights[wave - 1]
