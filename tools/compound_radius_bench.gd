extends SceneTree
## Benchmarks castle compound radii (r = 4, 5, 6, 7) on roads_v1 maps per Gameplay V2 §2.1.
## Usage: godot --headless --path . --script res://tools/compound_radius_bench.gd -- --seeds 50 --out tests/artifacts/compound-radius-bench.json
const WorldGen := preload("res://scripts/world/world_gen.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const MODIFIERS := {"roads_v1": true, "roads_rev": Rules.ROADS_STAGE_E, "layout_v4": true, "structure_spread_v1": true}
const RADII := [4, 5, 6, 7]
const ORD_RANGE := 4
const LONG_RANGE := 6
const SUP_RANGE := 3.5
const MIN_TILES := 3
const ENEMY_SPEED_TILES_S := 1.0


func _offsets(r: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lim := ceili(r)
	var r2 := r * r
	for y in range(-lim, lim + 1):
		for x in range(-lim, lim + 1):
			if float(x * x + y * y) <= r2 + 0.0001:
				out.append(Vector2i(x, y))
	return out


func _initialize() -> void:
	var seed_count := 50
	var out := "tests/artifacts/compound-radius-bench.json"
	var single_radius := -1
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size(), 2):
		if i + 1 >= args.size():
			quit(2)
			return
		match args[i]:
			"--seeds": seed_count = int(args[i + 1])
			"--out": out = args[i + 1]
			"--radius": single_radius = int(args[i + 1])
	var cfg := Rules.config()
	var radii_to_run: Array[int] = []
	if single_radius > 0:
		radii_to_run.append(single_radius)
	else:
		radii_to_run.append(int(cfg.roads.compound_radius))
	var ord_off := _offsets(float(ORD_RANGE))
	var long_off := _offsets(float(LONG_RANGE))
	var sup_off := _offsets(SUP_RANGE)
	var results: Array[Dictionary] = []

	for radius: int in radii_to_run:
		var valid := 0
		var sum_buildable := 0.0
		var sum_useful := 0.0
		var sum_ord_multi3 := 0.0
		var sum_ord_touch2 := 0.0
		var sum_ord_near_touch2 := 0.0
		var sum_long_multi3 := 0.0
		var sum_long_touch2 := 0.0
		var sum_sup_bridge := 0.0
		var sum_route_len := 0.0
		var sum_near_camp_dist := 0.0
		var total_routes := 0

		for s in range(1, seed_count + 1):
			var world := WorldGen.generate(s, 64, 64, int(cfg.apron), true, MODIFIERS)
			if world.is_empty():
				continue
			valid += 1
			var m := _measure_world(world, radius, ord_off, long_off, sup_off)
			sum_buildable += float(m.buildable)
			sum_useful += float(m.useful)
			sum_ord_multi3 += float(m.ord_multi3)
			sum_ord_touch2 += float(m.ord_touch2)
			sum_ord_near_touch2 += float(m.ord_near_touch2)
			sum_long_multi3 += float(m.long_multi3)
			sum_long_touch2 += float(m.long_touch2)
			sum_sup_bridge += float(m.sup_bridge)
			sum_route_len += float(m.avg_route_len)
			sum_near_camp_dist += float(m.min_camp_dist)
			total_routes += 1

		var denom := maxf(1.0, float(valid))
		var compound_tiles := (2 * radius + 1) * (2 * radius + 1)
		var row := {
			"radius": radius,
			"compound_diameter_tiles": 2 * radius + 1,
			"compound_tiles": compound_tiles,
			"valid_seeds": valid,
			"requested_seeds": seed_count,
			"avg_buildable_cells": snapped(sum_buildable / denom, 0.1),
			"avg_useful_cells_r4": snapped(sum_useful / denom, 0.1),
			"avg_ord_r4_multi_3tiles": snapped(sum_ord_multi3 / denom, 0.01),
			"avg_ord_r4_touch_2roads": snapped(sum_ord_touch2 / denom, 0.01),
			"avg_ord_r4_near_castle_touch_2roads": snapped(sum_ord_near_touch2 / denom, 0.01),
			"avg_long_r6_multi_3tiles": snapped(sum_long_multi3 / denom, 0.01),
			"avg_long_r6_touch_2roads": snapped(sum_long_touch2 / denom, 0.01),
			"avg_supporter_bridge_cells": snapped(sum_sup_bridge / denom, 0.1),
			"avg_camp_route_tiles": snapped(sum_route_len / maxf(1.0, float(total_routes)), 0.1),
			"avg_nearest_camp_tiles": snapped(sum_near_camp_dist / maxf(1.0, float(total_routes)), 0.1),
		}
		results.append(row)
		print("RADIUS r=%d valid=%d/%d comp=%d build=%.0f useful=%.0f ord_m3=%.2f ord_t2=%.2f long_m3=%.2f sup_br=%.1f route=%.1f near=%.1f" % [
			radius, valid, seed_count, compound_tiles, row.avg_buildable_cells, row.avg_useful_cells_r4,
			row.avg_ord_r4_multi_3tiles, row.avg_ord_r4_touch_2roads, row.avg_long_r6_multi_3tiles,
			row.avg_supporter_bridge_cells, row.avg_camp_route_tiles, row.avg_nearest_camp_tiles
		])

	var f := FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"seeds": seed_count, "radii": results}, "\t") + "\n")
		f.close()
	quit(0)


func _road_hits(world: Dictionary, offsets: Array[Vector2i]) -> Array[Dictionary]:
	var hits: Array[Dictionary] = [{}, {}, {}, {}]
	for road: Dictionary in world.road_net.roads:
		var tiles: Dictionary = {}
		for cell: Vector2i in road.principal:
			tiles[cell] = true
		for branch: Array in road.branches:
			for cell: Vector2i in branch:
				tiles[cell] = true
		var counts := hits[int(road.id)]
		for cell: Vector2i in tiles:
			for offset: Vector2i in offsets:
				var at := cell + offset
				counts[at] = int(counts.get(at, 0)) + 1
	return hits


func _measure_world(world: Dictionary, radius: int, ord_off: Array[Vector2i], long_off: Array[Vector2i], sup_off: Array[Vector2i]) -> Dictionary:
	var ord_hits := _road_hits(world, ord_off)
	var long_hits := _road_hits(world, long_off)
	var buildable_set: Dictionary = {}
	var cell_primary_road: Dictionary = {}
	var useful := 0
	var ord_multi3 := 0
	var ord_touch2 := 0
	var ord_near_touch2 := 0
	var long_multi3 := 0
	var long_touch2 := 0

	for cell: Vector2i in world.buildable:
		buildable_set[cell] = true
		var o_cov := 0
		var o_any := 0
		var best_road := -1
		var best_cnt := 0
		var l_cov := 0
		var l_any := 0
		for id in 4:
			var oc := int(ord_hits[id].get(cell, 0))
			if oc >= MIN_TILES:
				o_cov += 1
				if oc > best_cnt:
					best_cnt = oc
					best_road = id
			if oc > 0: o_any += 1
			var lc := int(long_hits[id].get(cell, 0))
			if lc >= MIN_TILES: l_cov += 1
			if lc > 0: l_any += 1
		if o_cov >= 1:
			useful += 1
			cell_primary_road[cell] = best_road
		if o_cov >= 2: ord_multi3 += 1
		if o_any >= 2:
			ord_touch2 += 1
			var d: Vector2i = (cell - world.castle).abs()
			if maxi(d.x, d.y) <= radius + ORD_RANGE:
				ord_near_touch2 += 1
		if l_cov >= 2: long_multi3 += 1
		if l_any >= 2: long_touch2 += 1

	# Supporter bridge cells: buildable cells whose supporter aura (SUP_RANGE) can link useful attackers on >= 2 distinct roads.
	var sup_bridge := 0
	for cell: Vector2i in world.buildable:
		var road_mask := 0
		for off: Vector2i in sup_off:
			var nb := cell + off
			if cell_primary_road.has(nb):
				road_mask |= (1 << int(cell_primary_road[nb]))
				if (road_mask & (road_mask - 1)) != 0:
					sup_bridge += 1
					break

	var r_sum := 0.0
	var r_min := 9999.0
	for route: Array in world.road_net.routes:
		var n := float(route.size())
		r_sum += n
		r_min = minf(r_min, n)
	var avg_route := r_sum / maxf(1.0, float(world.road_net.routes.size()))
	return {
		"buildable": world.buildable.size(),
		"useful": useful,
		"ord_multi3": ord_multi3,
		"ord_touch2": ord_touch2,
		"ord_near_touch2": ord_near_touch2,
		"long_multi3": long_multi3,
		"long_touch2": long_touch2,
		"sup_bridge": sup_bridge,
		"avg_route_len": avg_route,
		"min_camp_dist": r_min,
	}
