extends SceneTree
## Exercises the production Godot planner on seeded road layouts, with no scene, rendering or combat.
const Director := preload("res://scripts/world/wave_director.gd")
const RoadNet := preload("res://scripts/world/road_net.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const OUT := "res://tests/artifacts/director_sim"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var started := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var count := int(args[1]) if args.size() == 2 and args[0] == "--seeds" else 10000
	if count < 1:
		quit(2)
		return
	var data := Director.config()
	var cfg := Rules.config().roads as Dictionary
	var summary := {"seeds_per_map": count, "maps": []}
	var campaigns: Array[Vector3i] = []
	campaigns.resize(count)
	campaigns.fill(Vector3i.ZERO)
	var csv := ["map,metric,bin,count"]
	var failed := false
	for map_index in range(1, 4):
		var row := {"map": map_index, "deadlocks": 0, "wrong_attack_counts": 0, "rule_violations": 0,
			"retry_cases": 0, "retry_failures": 0, "front_activity_failures": 0, "min_front_activity": 1.0,
			"waves": 0, "waves_with_repeat": 0, "avoidable_repeats": 0, "same_road_merges": 0,
			"length_histogram": {}, "attack_histogram": {}, "parallel_histogram": {}, "samples": [],
			"active_fronts_by_wave": {}, "earliest_front_exhaustion": {}, "max_front_inactivity_streak": {},
			"consecutive_same_direction_waves": {"pairs": 0, "shared": 0, "identical": 0},
			"intentional_same_road_waves": {"count": 0, "eligible": 0}, "late_game_front_concentration": {},
			"campaign_duration_with_retries": {"wave_histogram": {}, "retry_histogram": {}, "routed_histogram": {}}}
		for run_seed in range(1, count + 1):
			var seed := posmod(run_seed + (map_index - 1) * 104729, 2147483647)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var net := RoadNet.generate(Vector2i(64, 64), cfg, rng)
			while net.is_empty(): net = RoadNet.generate(Vector2i(64, 64), cfg, rng)
			RoadNet.seed_camps(net, data, seed, rng, map_index)
			campaigns[run_seed - 1] += _sample(net.camps, seed, map_index, data, row)
		row["repeat_rate"] = float(row.waves_with_repeat) / maxi(1, row.waves)
		var intentional: Dictionary = row.intentional_same_road_waves
		intentional["rate"] = float(intentional.count) / maxi(1, int(intentional.eligible))
		for key: String in ["length_histogram", "attack_histogram", "parallel_histogram"]:
			_append_csv(csv, map_index, key, row[key])
		for key: String in ["earliest_front_exhaustion", "max_front_inactivity_streak", "late_game_front_concentration"]:
			_append_csv(csv, map_index, key, row[key])
			row[key] = _distribution(row[key])
		_export_retry_stats(csv, map_index, row.campaign_duration_with_retries)
		for wave: int in row.active_fronts_by_wave:
			_append_csv(csv, map_index, "active_front_count_w%d" % wave, row.active_fronts_by_wave[wave])
		summary.maps.append(row)
		print("DIRECTOR_MAP ", JSON.stringify(row, "", true))
		for violation: String in ["deadlocks", "wrong_attack_counts", "rule_violations", "retry_failures", "front_activity_failures", "avoidable_repeats"]:
			failed = failed or int(row[violation]) != 0
	var campaign_stats := {"wave_histogram": {}, "retry_histogram": {}, "routed_histogram": {}}
	for totals: Vector3i in campaigns:
		_bin(campaign_stats.wave_histogram, totals.x)
		_bin(campaign_stats.retry_histogram, totals.y)
		_bin(campaign_stats.routed_histogram, totals.z)
	# Map 0 in the CSV denotes the three-map aggregate for each shared run seed.
	_export_retry_stats(csv, 0, campaign_stats)
	summary["campaign_duration_with_retries"] = campaign_stats
	summary["runtime_seconds"] = float(Time.get_ticks_msec() - started) / 1000.0
	DirAccess.make_dir_recursive_absolute(OUT)
	for file: String in ["summary.json", "histograms.csv"]:
		var out := FileAccess.open(OUT.path_join(file), FileAccess.WRITE)
		if out == null:
			quit(2)
			return
		out.store_string((JSON.stringify(summary, "\t") if file.ends_with(".json") else "\n".join(csv)) + "\n")
	quit(1 if failed else 0)


func _bin(histogram: Dictionary, n: int) -> void:
	histogram[n] = int(histogram.get(n, 0)) + 1


func _append_csv(csv: Array, map_index: int, metric: String, histogram: Dictionary) -> void:
	var bins: Array = histogram.keys()
	bins.sort()
	for bin: int in bins: csv.append("%d,%s,%d,%d" % [map_index, metric, bin, histogram[bin]])


func _export_retry_stats(csv: Array, map_index: int, retry_stats: Dictionary) -> void:
	for key: String in ["wave_histogram", "retry_histogram", "routed_histogram"]:
		_append_csv(csv, map_index, key + "_with_retries", retry_stats[key])
	retry_stats["duration"] = _distribution(retry_stats.wave_histogram)


func _quantile(histogram: Dictionary, ordered: Array, rank: int) -> int:
	for bin: int in ordered:
		rank -= int(histogram[bin])
		if rank <= 0: return bin
	return 0


func _distribution(histogram: Dictionary) -> Dictionary:
	var ordered: Array = histogram.keys()
	ordered.sort()
	var n: int = histogram.values().reduce(func(total, count): return total + int(count), 0)
	return {"min": ordered.front() if n > 0 else 0, "median": _quantile(histogram, ordered, ceili(n * 0.5)),
		"p10": _quantile(histogram, ordered, ceili(n * 0.10)), "p95": _quantile(histogram, ordered, ceili(n * 0.95)),
		"max": ordered.back() if n > 0 else 0}


func _sample(camps: Array, seed: int, map_index: int, data: Dictionary, row: Dictionary) -> Vector3i:
	var coordination := []
	var schedule := Director.plan(camps, seed, map_index, 0, [], data, coordination)
	var states := camps.duplicate(true)
	var activity := {}
	var remaining_by_road := {}
	for c: Dictionary in camps:
		remaining_by_road[c.road] = int(remaining_by_road.get(c.road, 0)) + int(c.attacks_total)
	var last_active := {}
	var last_fronts := {}
	var earliest := 0
	var worst_gap := 0
	var late_fronts := {}
	var bad := false
	var retry_at := -1
	var retry_id := -1
	var last_retry_id := -1
	var attacks := 0
	for i in schedule.size():
		var w := i + 1
		var ids: Array = schedule[i]
		var previous: Array = schedule[i - 1] if i > 0 else []
		var roads := {}
		var finals := 0
		var repeat := false
		attacks += ids.size()
		for id: int in ids:
			var c: Dictionary = states[id]
			var first := int(data.compositions[c.composition].get("first_wave", 1))
			bad = bad or c.attacks_left == 0 or w < first or (w <= 2 and (ids.size() != 1 or not Director.is_opening_camp(c)))
			if c.attacks_left == 1:
				finals += 1
				if w >= 6 and i < schedule.size() - 1:
					retry_at = i
					retry_id = id
				if i == schedule.size() - 1: last_retry_id = id
			if id in previous:
				repeat = true
				if states.any(func(other): return (other.id not in ids and other.id not in previous and other.road == c.road
						and other.attacks_left > 0 and w >= int(data.compositions[other.composition].get("first_wave", 1))
						and (w >= 3 or Director.is_opening_camp(other)) and (w >= 6 or other.attacks_left > 1))):
					row.avoidable_repeats += 1
			roads[c.road] = true
		for id: int in ids:
			Director.resolve_attack(states[id], true)
			var road: int = states[id].road
			remaining_by_road[road] -= 1
			if earliest == 0 and remaining_by_road[road] == 0: earliest = w
		var repeat_front := false
		for road: int in roads:
			activity[road] = int(activity.get(road, 0)) + 1
			worst_gap = maxi(worst_gap, w - int(last_active.get(road, 0)) - 1)
			last_active[road] = w
			if i >= schedule.size() - 3: late_fronts[road] = int(late_fronts.get(road, 0)) + 1
			repeat_front = repeat_front or last_fronts.has(road)
		if i > 0:
			row.consecutive_same_direction_waves.pairs += 1
			row.consecutive_same_direction_waves.shared += int(repeat_front)
			row.consecutive_same_direction_waves.identical += int(roads == last_fronts)
		last_fronts = roads
		if not row.active_fronts_by_wave.has(w): row.active_fronts_by_wave[w] = {}
		_bin(row.active_fronts_by_wave[w], roads.size())
		if coordination[i] != "none": row.intentional_same_road_waves.eligible += 1
		if coordination[i] == "intentional": row.intentional_same_road_waves.count += 1
		bad = bad or roads.is_empty() or roads.size() > Director.cap(w, data.director) or (w < 6 and finals > 1)
		if repeat: row.waves_with_repeat += 1
		if roads.size() < ids.size(): row.same_road_merges += 1
		_bin(row.parallel_histogram, roads.size())
	_bin(row.length_histogram, schedule.size())
	_bin(row.attack_histogram, attacks)
	row.waves += schedule.size()
	_bin(row.earliest_front_exhaustion, earliest)
	_bin(row.max_front_inactivity_streak, worst_gap)
	var appearances: int = late_fronts.values().reduce(func(total, count): return total + int(count), 0)
	if appearances > 0:
		_bin(row.late_game_front_concentration, roundi(100.0 * float(late_fronts.values().max()) / appearances))
	var outcomes := _retry_campaign(camps, schedule, seed, map_index, data, row)
	if states.any(func(c): return not Director.is_terminal(c)):
		row.deadlocks += 1
	if attacks != camps.reduce(func(total, c): return total + int(c.attacks_total), 0):
		row.wrong_attack_counts += 1
	if bad:
		row.rule_violations += 1
		if row.samples.size() < 8: row.samples.append(seed)
	var min_rate := 1.0
	for c: Dictionary in camps:
		min_rate = minf(min_rate, float(activity.get(c.road, 0)) / maxi(1, schedule.size()))
	row.min_front_activity = minf(row.min_front_activity, min_rate)
	if min_rate < 0.25: row.front_activity_failures += 1
	if retry_at >= 0:
		row.retry_cases += 1
		if not _retry(camps, schedule, retry_at, retry_id, seed, map_index, data): row.retry_failures += 1
	if last_retry_id >= 0:
		row.retry_cases += 1
		if not _retry(camps, schedule, schedule.size() - 1, last_retry_id, seed, map_index, data): row.retry_failures += 1
	return outcomes


## Deterministic outcome mix for duration measurement. Final champions first leak
## in 20% of cases and retries leak again in 50%. Castle HP is outside this probe.
func _retry_campaign(camps: Array, schedule: Array, seed: int, map_index: int, data: Dictionary, row: Dictionary) -> Vector3i:
	var states := camps.duplicate(true)
	var remaining := schedule.duplicate()
	var recent: Array = []
	var w := 0
	var first_leaks := 0
	var routed := 0
	while not remaining.is_empty():
		w += 1
		var ids: Array = remaining.pop_front()
		var replan := false
		for id: int in ids:
			var camp: Dictionary = states[id]
			var chance := 20 if int(camp.retries) == 0 else 50
			var death := int(camp.attacks_left) != 1 or hash([seed, id, w, "sim_leak"]) % 100 >= chance
			Director.resolve_attack(camp, death)
			if camp.status == "routed": routed += 1
			if not death and not Director.is_terminal(camp):
				first_leaks += 1
				replan = true
		recent.push_front(ids)
		if recent.size() > 2: recent.pop_back()
		if replan: remaining = Director.plan(states, seed, map_index, w, recent, data)
	var stats: Dictionary = row.campaign_duration_with_retries
	_bin(stats.wave_histogram, w)
	_bin(stats.retry_histogram, first_leaks)
	_bin(stats.routed_histogram, routed)
	if states.any(func(c): return not Director.is_terminal(c)): row.retry_failures += 1
	return Vector3i(w, first_leaks, routed)


func _retry(camps: Array, schedule: Array, at: int, id: int, seed: int, map_index: int, data: Dictionary) -> bool:
	var states := camps.duplicate(true)
	for i in range(at + 1):
		for launch: int in schedule[i]: Director.resolve_attack(states[launch], i != at or launch != id)
	var camp: Dictionary = states[id]
	# User decision (2026-12-02): first champion leak immediately routs the camp with no retry wave.
	if camp.status != "routed" or camp.attacks_left != 0: return false
	var rest := Director.plan(states, seed, map_index, at + 1, [schedule[at], schedule[at - 1]], data)
	return rest.size() == schedule.size() - at - 1 and not rest.any(func(w): return id in w)
