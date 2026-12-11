extends SceneTree
## Reusable world layout comparison metrics tool (v2 / v3 / v4).
## Measures across N seeds: castle->camp path distances, bridge counts, buildable tower cells (total & in path range),
## exploration cost (fog cells & wisp mana to reveal all POIs/structures), river length/turns/straight/autocorrelation,
## plateau count/area/shape mix/on-plateau trees, and camp module repetition & diversity.
##
## Usage:
##   godot --headless --path . --script res://tools/world_metrics.gd -- \
##     --seeds 20 --w 52 --h 52 --layouts 2,3,4 --spread 1 --out work/world_v3_accept/metrics.json

const WorldGen := preload("res://scripts/world/world_gen.gd")
const WorldRules := preload("res://scripts/world/world_rules.gd")
const Visibility := preload("res://scripts/world/visibility.gd")
const CampDressing := preload("res://scripts/camp_dressing.gd")
const CampThreat := preload("res://scripts/camp_threat.gd")
const DataOverride := preload("res://scripts/data_override.gd")
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]

var n_seeds := 20
var w := 52
var h := 52
var spread := true
var layouts: Array[int] = [2, 3, 4]
var seed_list: Array[int] = []
var out_path := "work/world_v3_accept/metrics.json"


func _init() -> void:
	call_deferred("_run")


func _parse_args() -> bool:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		if i + 1 >= args.size():
			printerr("Missing value for " + args[i])
			return false
		match args[i]:
			"--seeds": n_seeds = int(args[i + 1])
			"--seed-list":
				seed_list.clear()
				for tok in args[i + 1].split(","):
					if tok.strip_edges().is_valid_int():
						seed_list.append(int(tok.strip_edges()))
			"--w": w = int(args[i + 1])
			"--h": h = int(args[i + 1])
			"--spread": spread = int(args[i + 1]) != 0
			"--layouts":
				layouts.clear()
				for tok in args[i + 1].split(","):
					if tok.strip_edges().is_valid_int():
						layouts.append(int(tok.strip_edges()))
			"--out": out_path = args[i + 1]
			_:
				printerr("Unknown arg: " + args[i])
				return false
		i += 2
	return true


func _modifiers_for(lv: int) -> Dictionary:
	var m := {}
	if lv >= 2: m["layout_v2"] = true
	if lv >= 3: m["layout_v3"] = true
	if lv >= 4: m["layout_v4"] = true
	if spread: m["structure_spread_v1"] = true
	return m


func _run() -> void:
	if not _parse_args():
		quit(2)
		return
	var cfg: Dictionary = WorldRules.config()
	var spec: Dictionary = DataOverride.load_json("res://data/rune_mechanics_v1.json")
	var base_range := float(spec.get("reference", {}).get("tower_range_tiles", 4.0))
	var seeds: Array[int] = seed_list.duplicate()
	if seeds.is_empty():
		for s in range(1, n_seeds + 1):
			seeds.append(s)
	var report := {
		"w": w, "h": h, "spread": spread, "seeds": seeds, "layouts": {}
	}
	for lv in layouts:
		var mods := _modifiers_for(lv)
		var per_seed: Array[Dictionary] = []
		for seed_val in seeds:
			var t0 := Time.get_ticks_usec()
			var m := WorldGen.generate(seed_val, w, h, 6, true, mods)
			var gen_ms := (Time.get_ticks_usec() - t0) / 1000.0
			if m.is_empty():
				printerr("EMPTY map layout=%d seed=%d" % [lv, seed_val])
				continue
			per_seed.append(_measure_map(m, seed_val, lv, cfg, spec, base_range, gen_ms))
		report.layouts["v%d" % lv] = {
			"modifiers": mods,
			"count": per_seed.size(),
			"summary": _summarize(per_seed),
			"per_seed": per_seed,
		}
	var abs_out := ProjectSettings.globalize_path("res://" + out_path) if not out_path.begins_with("/") else out_path
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	if f == null:
		printerr("Cannot write " + abs_out)
		quit(2)
		return
	f.store_string(JSON.stringify(report, "  ") + "\n")
	f.close()
	print("WORLD_METRICS_OK %s (layouts=%s seeds=%d size=%dx%d)" % [out_path, str(layouts), seeds.size(), w, h])
	quit(0)


func _measure_map(m: Dictionary, seed_val: int, lv: int, cfg: Dictionary, spec: Dictionary, base_range: float, gen_ms: float) -> Dictionary:
	var path: Array = m.path
	var path_len := path.size()
	var indices := WorldRules.camp_indices(cfg, path_len)
	var camp_dists: Array[float] = []
	for idx in indices:
		camp_dists.append(float(path_len - 1 - idx))
	var camp_dist_min: float = camp_dists.min() if not camp_dists.is_empty() else 0.0
	var camp_dist_max: float = camp_dists.max() if not camp_dists.is_empty() else 0.0
	var camp_dist_mean := _mean(camp_dists)

	# Tiles lookup
	var tile_lvl := {}
	for t: Dictionary in m.tiles:
		tile_lvl[t.cell] = int(t.level)

	# Buildable tower cells (total and within tower_range(level) of any path cell)
	var buildable_total: int = m.buildable.size()
	var buildable_in_range := 0
	var buildable_high_in_range := 0
	var buildable_high_total := 0
	for c: Vector2i in m.buildable:
		var lvl: int = int(tile_lvl.get(c, 0))
		if lvl >= 1: buildable_high_total += 1
		var r := base_range + (1.0 if lvl >= 1 else 0.0)
		var r2 := r * r + 1e-5
		var ok := false
		for pc: Vector2i in path:
			var dx := float(c.x - pc.x)
			var dy := float(c.y - pc.y)
			if dx * dx + dy * dy <= r2:
				ok = true
				break
		if ok:
			buildable_in_range += 1
			if lvl >= 1: buildable_high_in_range += 1

	# Exploration cost (exact probe.gd parameters: start disk + greedy nearest-unrevealed-POI tour)
	var expl := _measure_exploration(m, cfg)

	# River length & bend statistics (turns, longest straight, segment CV, period autocorrelation)
	var riv := _measure_rivers(m.river, w, h)

	# Plateau metrics (count, total area, mean area, size spread, L2 cells, shape mix, on-plateau trees)
	var plat := _measure_plateaus(m, tile_lvl)

	# Camp composition metrics (module repetition across camps on this map)
	var camp := _measure_camps(m, seed_val, lv, indices, cfg, spec, tile_lvl)

	return {
		"seed": seed_val,
		"gen_ms": gen_ms,
		"path_len": path_len,
		"camp_dist_near": camp_dist_min,
		"camp_dist_far": camp_dist_max,
		"camp_dist_mean": camp_dist_mean,
		"bridge_count": m.bridges.size(),
		"river_count": riv.components,
		"buildable_total": buildable_total,
		"buildable_in_range": buildable_in_range,
		"buildable_in_range_pct": 100.0 * float(buildable_in_range) / maxf(1.0, float(buildable_total)),
		"buildable_high_total": buildable_high_total,
		"buildable_high_in_range": buildable_high_in_range,
		"poi_count": m.pois.size(),
		"explore_mana_all_pois": expl.mana,
		"explore_tiles_flown": expl.tiles_flown,
		"explore_fog_cells_revealed": expl.fog_cells_revealed,
		"explore_initial_fog_cells": expl.initial_fog_cells,
		"river_length": riv.total_len,
		"river_turn_count": riv.total_turns,
		"river_turns_per_river": riv.turns_per_river,
		"river_longest_straight": riv.longest_straight,
		"river_mean_segment": riv.mean_segment,
		"river_segment_cv": riv.segment_cv,
		"river_max_x_span": riv.max_x_span,
		"river_bend_autocorr": riv.bend_autocorr,
		"river_x_detrend_autocorr": riv.x_detrend_autocorr,
		"plateau_count": plat.count,
		"plateau_total_area": plat.total_area,
		"plateau_mean_area": plat.mean_area,
		"plateau_area_ratio": plat.area_ratio,
		"plateau_level2_cells": plat.level2_cells,
		"plateau_shapes": plat.shapes,
		"plateau_non_rect_pct": plat.non_rect_pct,
		"plateau_trees_total": plat.trees_total,
		"plateau_trees_per_plateau": plat.trees_per_plateau,
		"camp_blueprint_identical_pair_pct": camp.bp_identical_pair_pct,
		"camp_blueprint_adj_identical_pct": camp.bp_adjacent_identical_pct,
		"camp_blueprint_distinct_sets": camp.bp_distinct_sets,
		"camp_identical_pair_pct": camp.identical_pair_pct,
		"camp_adjacent_identical_pct": camp.adjacent_identical_pct,
		"camp_distinct_sets": camp.distinct_sets,
		"camp_mean_jaccard": camp.mean_jaccard,
		"camp_command_tent_count": camp.command_tent_count,
		"camp_piece_min": camp.piece_min,
		"camp_piece_max": camp.piece_max,
	}


func _measure_exploration(m: Dictionary, cfg: Dictionary) -> Dictionary:
	var vis := Visibility.new()
	vis.setup(Rect2i(0, 0, w, h))
	var start_r := float(cfg.get("start_reveal_radius", 7.5))
	var start_cells := vis.reveal_disk(Vector2(m.castle), start_r).size()
	var initial_fog := w * h - start_cells
	var probe_cfg: Dictionary = cfg.get("probe", {})
	var sight_r := float(probe_cfg.get("sight_radius", 3.5))
	var step_tiles := float(probe_cfg.get("reveal_step_tiles", 0.5))
	var mana_per_tile := float(probe_cfg.get("mana_per_tile", 2.0))
	var pos := Vector2(m.castle) + Vector2(0.0, 1.5)
	var flown := 0.0
	var revealed := 0
	var targets: Array[Vector2i] = []
	for poi: Dictionary in m.pois:
		targets.append(poi.cell)
	while true:
		var best_idx := -1
		var best_d := INF
		for i in targets.size():
			if vis.is_explored(targets[i]):
				continue
			var d := pos.distance_to(Vector2(targets[i]))
			if d < best_d:
				best_d = d
				best_idx = i
		if best_idx < 0:
			break
		var goal := Vector2(targets[best_idx])
		# Fly straight toward goal in probe steps, stopping as soon as target cell enters sight_radius
		var safety := 0
		while not vis.is_explored(targets[best_idx]) and safety < 400:
			safety += 1
			var d := pos.distance_to(goal)
			var mv := minf(d, step_tiles)
			if mv <= 1e-4:
				revealed += vis.reveal_disk(pos, sight_r).size()
				break
			pos = pos.move_toward(goal, mv)
			flown += mv
			revealed += vis.reveal_disk(pos, sight_r).size()
	return {
		"mana": flown * mana_per_tile,
		"tiles_flown": flown,
		"fog_cells_revealed": revealed,
		"initial_fog_cells": initial_fog,
	}


func _measure_rivers(river: Array, map_w: int, map_h: int) -> Dictionary:
	var rset := {}
	for c: Vector2i in river: rset[c] = true
	var seen := {}
	var components := 0
	var total_turns := 0
	var longest_straight := 0
	var all_segs: Array[float] = []
	var max_span := 0
	var bend_acs: Array[float] = []
	var x_acs: Array[float] = []
	for start: Vector2i in river:
		if seen.has(start): continue
		components += 1
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var head := 0
		var north: Vector2i = start
		while head < group.size():
			var cur := group[head]; head += 1
			if cur.y > north.y: north = cur
			for d in DIRS:
				var nxt := cur + d
				if rset.has(nxt) and not seen.has(nxt):
					seen[nxt] = true
					group.append(nxt)
		var ordered: Array[Vector2i] = [north]
		var vis := {north: true}
		while true:
			var cur := ordered[-1]
			var found := false
			for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				var nxt: Vector2i = cur + d
				if rset.has(nxt) and not vis.has(nxt):
					vis[nxt] = true
					ordered.append(nxt)
					found = true
					break
			if not found: break
		var min_x := map_w
		var max_x := 0
		var row_x_sum := PackedFloat64Array(); row_x_sum.resize(map_h)
		var row_cnt := PackedInt32Array(); row_cnt.resize(map_h)
		for c in ordered:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
			row_x_sum[c.y] += float(c.x)
			row_cnt[c.y] += 1
		max_span = maxi(max_span, max_x - min_x)
		if ordered.size() >= 2:
			var cur_dir := ordered[1] - ordered[0]
			var cur_len := 1
			for i in range(2, ordered.size()):
				var d := ordered[i] - ordered[i - 1]
				if d == cur_dir:
					cur_len += 1
				else:
					total_turns += 1
					longest_straight = maxi(longest_straight, cur_len)
					all_segs.append(float(cur_len))
					cur_dir = d
					cur_len = 1
			longest_straight = maxi(longest_straight, cur_len)
			all_segs.append(float(cur_len))
		# Row-wise bend event series b[y] = 1 if row y has horizontal shift (row_cnt[y] > 1) else 0
		var b_series: Array[float] = []
		var x_series: Array[float] = []
		for y in range(map_h):
			b_series.append(1.0 if row_cnt[y] > 1 else 0.0)
			x_series.append(row_x_sum[y] / float(maxi(1, row_cnt[y])))
		bend_acs.append(_max_period_autocorr(b_series, 3, 12))
		# Detrend x_series linearly from y=0 to y=map_h-1 to isolate periodic oscillations
		var x_det: Array[float] = []
		var x0: float = x_series[0]
		var x1: float = x_series[map_h - 1]
		for y in range(map_h):
			var lin: float = lerpf(x0, x1, float(y) / float(maxi(1, map_h - 1)))
			x_det.append(x_series[y] - lin)
		x_acs.append(_max_period_autocorr(x_det, 4, 16))
	var mean_seg := _mean(all_segs)
	var std_seg := _std(all_segs, mean_seg)
	return {
		"components": components,
		"total_len": river.size(),
		"total_turns": total_turns,
		"turns_per_river": float(total_turns) / maxf(1.0, float(components)),
		"longest_straight": longest_straight,
		"mean_segment": mean_seg,
		"segment_cv": std_seg / maxf(1e-6, mean_seg),
		"max_x_span": max_span,
		"bend_autocorr": _mean(bend_acs),
		"x_detrend_autocorr": _mean(x_acs),
	}


static func _max_period_autocorr(xs: Array[float], lag_min: int, lag_max: int) -> float:
	var n := xs.size()
	if n <= lag_max + 2:
		return 0.0
	var mu := 0.0
	for v in xs: mu += v
	mu /= float(n)
	var denom := 0.0
	for v in xs:
		var d := v - mu
		denom += d * d
	if denom < 1e-9:
		return 0.0
	var best := -1.0
	for lag in range(lag_min, mini(lag_max, n / 2) + 1):
		var num := 0.0
		for i in range(n - lag):
			num += (xs[i] - mu) * (xs[i + lag] - mu)
		# Normalize by active overlap length so lags are comparable
		var corr := (num / float(n - lag)) / (denom / float(n))
		if corr > best:
			best = corr
	return maxf(0.0, best)


func _measure_plateaus(m: Dictionary, tile_lvl: Dictionary) -> Dictionary:
	var tree_cells := {}
	for pr: Dictionary in m.props:
		if str(pr.id).begins_with("deco_tree_"):
			tree_cells[pr.cell] = true
	var areas: Array[float] = []
	var shapes := {}
	var total_area := 0
	var level2 := 0
	var non_rect := 0
	var trees := 0
	for p: Dictionary in m.plateaus:
		var cells: Array = p.get("cells", [])
		var area: int
		if not cells.is_empty():
			area = cells.size()
			for c: Vector2i in cells:
				if int(tile_lvl.get(c, 0)) >= 2: level2 += 1
				if tree_cells.has(c): trees += 1
		else:
			var r: Rect2i = p.rect
			area = r.get_area()
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var c := Vector2i(x, y)
					if int(tile_lvl.get(c, 0)) >= 2: level2 += 1
					if tree_cells.has(c): trees += 1
		var sh := str(p.get("shape", "rect"))
		if sh != "rect" and sh != "compact":
			non_rect += 1
		shapes[sh] = int(shapes.get(sh, 0)) + 1
		total_area += area
		areas.append(float(area))
	var amin: float = areas.min() if not areas.is_empty() else 1.0
	var amax: float = areas.max() if not areas.is_empty() else 1.0
	return {
		"count": m.plateaus.size(),
		"total_area": total_area,
		"mean_area": _mean(areas),
		"area_ratio": amax / maxf(1.0, amin),
		"level2_cells": level2,
		"shapes": shapes,
		"non_rect_pct": 100.0 * float(non_rect) / maxf(1.0, float(m.plateaus.size())),
		"trees_total": trees,
		"trees_per_plateau": float(trees) / maxf(1.0, float(m.plateaus.size())),
	}


func _measure_camps(m: Dictionary, seed_val: int, lv: int, indices: Array, _cfg: Dictionary, spec: Dictionary, tile_lvl: Dictionary) -> Dictionary:
	# Exact same camp placement & free-cell evaluation as enemy_camps.gd + camp_dressing.gd!
	var buildable_set := {}
	for c: Vector2i in m.buildable: buildable_set[c] = true
	var path_set := {}
	for c: Vector2i in m.path: path_set[c] = true
	var path: Array = m.path
	# Camp indices in enemy_camps.gd are sorted descending by s (nearest castle first = Camp 0..5)
	var sorted_idx := indices.duplicate()
	sorted_idx.sort_custom(func(a, b): return a > b)
	var multisets: Array[Dictionary] = []
	var keys: Array[String] = []
	var bp_keys: Array[String] = []
	var cmd_tents := 0
	var counts: Array[int] = []
	for camp_i in sorted_idx.size():
		var pi: int = sorted_idx[camp_i]
		var spot := _gate_spot_pure(path, path_set, pi)
		var at: Vector2i = spot[0]
		var fwd: Vector2i = spot[1]
		var side := Vector2i(-fwd.y, fwd.x)
		var arch := _archetype_for(camp_i, spec)
		var gate_rel: String
		var rows: Array
		if lv >= 4:
			var v4s := CampDressing.v4_camp_spec(seed_val, camp_i, arch, at)
			gate_rel = str(v4s.gate)
			rows = v4s.rows
		elif lv == 3:
			gate_rel = CampDressing.V3_GATES[arch]
			rows = CampDressing.V3_LAYOUTS[arch]
		else:
			var var_i := camp_i % CampDressing.VARIANT_LAYOUTS.size()
			gate_rel = CampDressing.VARIANT_GATES[var_i]
			rows = CampDressing.VARIANT_LAYOUTS[var_i]
		var bp_bag: Dictionary = {gate_rel: 1}
		for row: Array in rows:
			var brel := str(row[1])
			bp_bag[brel] = int(bp_bag.get(brel, 0)) + 1
		bp_keys.append(_bag_key(bp_bag))
		var bag: Dictionary = {gate_rel: 1}
		var piece_cnt := 0
		var has_cmd := false
		for row: Array in rows:
			var off: Vector2i = row[0]
			var c: Vector2i = at + fwd * off.x + side * off.y
			if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h: continue
			if not buildable_set.has(c) or path_set.has(c): continue
			if int(tile_lvl.get(c, 0)) != int(tile_lvl.get(at, 0)): continue
			var rel := str(row[1])
			bag[rel] = int(bag.get(rel, 0)) + 1
			piece_cnt += 1
			if rel.contains("camp4_command_tent"): has_cmd = true
			buildable_set.erase(c)
		if has_cmd: cmd_tents += 1
		counts.append(piece_cnt)
		multisets.append(bag)
		keys.append(_bag_key(bag))
	var pairs := 0
	var ident_pairs := 0
	var bp_ident_pairs := 0
	var jaccards: Array[float] = []
	for i in range(multisets.size()):
		for j in range(i + 1, multisets.size()):
			pairs += 1
			if keys[i] == keys[j]: ident_pairs += 1
			if bp_keys[i] == bp_keys[j]: bp_ident_pairs += 1
			jaccards.append(_multiset_jaccard(multisets[i], multisets[j]))
	var adj_pairs := maxi(0, multisets.size() - 1)
	var adj_ident := 0
	var bp_adj_ident := 0
	for i in range(adj_pairs):
		if keys[i] == keys[i + 1]: adj_ident += 1
		if bp_keys[i] == bp_keys[i + 1]: bp_adj_ident += 1
	var uniq := {}
	for k in keys: uniq[k] = true
	var bp_uniq := {}
	for k in bp_keys: bp_uniq[k] = true
	return {
		"bp_identical_pair_pct": 100.0 * float(bp_ident_pairs) / maxf(1.0, float(pairs)),
		"bp_adjacent_identical_pct": 100.0 * float(bp_adj_ident) / maxf(1.0, float(adj_pairs)),
		"bp_distinct_sets": bp_uniq.size(),
		"identical_pair_pct": 100.0 * float(ident_pairs) / maxf(1.0, float(pairs)),
		"adjacent_identical_pct": 100.0 * float(adj_ident) / maxf(1.0, float(adj_pairs)),
		"distinct_sets": uniq.size(),
		"mean_jaccard": _mean(jaccards),
		"command_tent_count": cmd_tents,
		"piece_min": counts.min() if not counts.is_empty() else 0,
		"piece_max": counts.max() if not counts.is_empty() else 0,
	}


static func _archetype_for(camp_i: int, spec: Dictionary) -> int:
	if camp_i >= 4: return 2
	var tpl := CampThreat.template_for(camp_i, 1, spec)
	var caps: Dictionary = tpl.get("caps", {})
	if int(caps.get("shielded", 0)) > 0 or int(caps.get("support", 0)) > 0:
		return 1
	return 0


static func _gate_spot_pure(path: Array, path_set: Dictionary, i: int) -> Array:
	var cell: Vector2i = path[i]
	if i == 0:
		return [cell, path[1] - path[0]]
	for k in [0, -1, 1, -2, 2]:
		var j: int = i + k
		if j < 1 or j > path.size() - 2: continue
		var a: Vector2i = path[j] - path[j - 1]
		var b: Vector2i = path[j + 1] - path[j]
		var sd := Vector2i(-b.y, b.x)
		if a == b and not path_set.has(path[j] + sd) and not path_set.has(path[j] - sd):
			return [path[j], b]
	var fwd: Vector2i = (path[mini(path.size() - 1, i + 1)] - path[maxi(0, i - 1)])
	if abs(fwd.x) >= abs(fwd.y):
		fwd = Vector2i(signi(fwd.x) if fwd.x != 0 else 1, 0)
	else:
		fwd = Vector2i(0, signi(fwd.y))
	return [cell, fwd]


static func _bag_key(bag: Dictionary) -> String:
	var ks: Array = bag.keys()
	ks.sort()
	var parts: Array[String] = []
	for k in ks: parts.append("%s:%d" % [str(k), int(bag[k])])
	return "|".join(parts)


static func _multiset_jaccard(a: Dictionary, b: Dictionary) -> float:
	var keys := {}
	for k in a: keys[k] = true
	for k in b: keys[k] = true
	var inter := 0
	var uni := 0
	for k in keys:
		var ca := int(a.get(k, 0))
		var cb := int(b.get(k, 0))
		inter += mini(ca, cb)
		uni += maxi(ca, cb)
	return float(inter) / maxf(1.0, float(uni))


func _summarize(rows: Array[Dictionary]) -> Dictionary:
	if rows.is_empty(): return {}
	var numeric_keys: Array[String] = []
	for k in rows[0]:
		if k in ["seed", "plateau_shapes"]: continue
		if rows[0][k] is int or rows[0][k] is float:
			numeric_keys.append(k)
	var out := {}
	for k in numeric_keys:
		var vals: Array[float] = []
		for r in rows: vals.append(float(r[k]))
		out[k] = {"mean": _mean(vals), "min": vals.min(), "max": vals.max()}
	var shape_totals := {}
	var total_p := 0
	for r in rows:
		for sh in r.plateau_shapes:
			var cnt := int(r.plateau_shapes[sh])
			shape_totals[sh] = int(shape_totals.get(sh, 0)) + cnt
			total_p += cnt
	var shape_pct := {}
	for sh in shape_totals:
		shape_pct[sh] = 100.0 * float(shape_totals[sh]) / maxf(1.0, float(total_p))
	out["plateau_shape_counts"] = shape_totals
	out["plateau_shape_pct"] = shape_pct
	return out


static func _mean(vals: Array[float]) -> float:
	if vals.is_empty(): return 0.0
	var s := 0.0
	for v in vals: s += v
	return s / float(vals.size())


static func _std(vals: Array[float], mu: float) -> float:
	if vals.is_empty(): return 0.0
	var s := 0.0
	for v in vals:
		var d := v - mu
		s += d * d
	return sqrt(s / float(vals.size()))
