extends SceneTree
## -- --seeds 100 --out tests/artifacts/road-coverage.json
const WorldGen := preload("res://scripts/world/world_gen.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const RANGE := 4
const MIN_TILES := 3
const MODIFIERS := {"roads_v1": true, "roads_rev": Rules.ROADS_STAGE_E, "layout_v4": true, "structure_spread_v1": true}


func _initialize() -> void:
	var seed_count := 100
	var out := "tests/artifacts/road-coverage.json"
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size(), 2):
		if i + 1 >= args.size() or args[i] not in ["--seeds", "--out"]:
			printerr("Expected --seeds N or --out FILE")
			quit(2)
			return
		if args[i] == "--seeds":
			seed_count = int(args[i + 1])
		else:
			out = args[i + 1]
	if seed_count <= 0 or not out.begins_with("tests/artifacts/") or ".." in out.split("/"):
		printerr("Use a positive seed count and an output path inside tests/artifacts/")
		quit(2)
		return
	var cfg := Rules.config()
	var radius := int(cfg.roads.compound_radius)
	var offsets: Array[Vector2i] = []
	for y in range(-RANGE, RANGE + 1):
		for x in range(-RANGE, RANGE + 1):
			if x * x + y * y <= RANGE * RANGE:
				offsets.append(Vector2i(x, y))
	var rows: Array[Dictionary] = []
	var rejected: Array[int] = []
	var near_multi := 0
	var total_multi := 0
	var total_cells := 0
	var road_coverage := [0, 0, 0, 0]
	for seed in range(1, seed_count + 1):
		var world := WorldGen.generate(seed, 64, 64, int(cfg.apron), true, MODIFIERS)
		if world.is_empty():
			rejected.append(seed)
			continue
		var row := _measure(world, offsets, radius)
		row["seed"] = seed
		total_multi += int(row.multi_road_count)
		near_multi += int(row.near_castle_multi_road_count)
		total_cells += int(row.buildable_cells)
		for id in road_coverage.size():
			road_coverage[id] += int(row.per_road[id].cells_with_at_least_three)
		rows.append(row)
	var report := {"radius": radius, "tower_range": RANGE, "requested_seeds": seed_count,
		"valid_seeds": rows.size(), "rejected_seeds": rejected, "total_buildable_cells": total_cells,
		"multi_road_count": total_multi, "multi_road_share": float(total_multi) / maxi(1, total_cells),
		"near_castle_multi_road_count": near_multi, "per_road_coverage_count": road_coverage, "seeds": rows}
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		printerr("Cannot write coverage report")
		quit(2)
		return
	file.store_string(JSON.stringify(report, "\t") + "\n")
	file.close()
	print("ROAD_COVERAGE %d/%d seeds, %d cells, multi %.4f%%, near castle %d" %
		[rows.size(), seed_count, total_cells, float(report.multi_road_share) * 100.0, near_multi])
	quit(0 if not rows.is_empty() and near_multi == 0 else 1)


func _measure(world: Dictionary, offsets: Array[Vector2i], radius: int) -> Dictionary:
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
	var per_road: Array[Dictionary] = []
	for _road in hits:
		per_road.append({"cells_with_any": 0, "cells_with_at_least_three": 0, "max_tiles": 0})
	var multi := 0
	var near_multi := 0
	var near_cells := 0
	var best: Dictionary = {}
	for cell: Vector2i in world.buildable:
		var counts: Array[int] = []
		var covered := 0
		var any := 0
		var total := 0
		for id in hits.size():
			var count := int(hits[id].get(cell, 0))
			counts.append(count)
			covered += int(count >= MIN_TILES)
			any += int(count > 0)
			total += count
			per_road[id].cells_with_any += int(count > 0)
			per_road[id].cells_with_at_least_three += int(count >= MIN_TILES)
			per_road[id].max_tiles = maxi(int(per_road[id].max_tiles), count)
		if best.is_empty() or covered > int(best.roads) or (covered == int(best.roads) and any > int(best.touched)) \
			or (covered == int(best.roads) and any == int(best.touched) and total > int(best.tiles)):
			best = {"cell": [cell.x, cell.y], "roads": covered, "touched": any, "tiles": total, "tiles_by_road": counts}
		multi += int(covered >= 2)
		var delta: Vector2i = (cell - world.castle).abs()
		if maxi(delta.x, delta.y) <= radius + RANGE:
			near_cells += 1
			near_multi += int(any >= 2)
	for row: Dictionary in per_road:
		row["share_at_least_three"] = float(row.cells_with_at_least_three) / maxi(1, world.buildable.size())
	return {"buildable_cells": world.buildable.size(), "near_castle_cells": near_cells,
		"near_castle_multi_road_count": near_multi, "multi_road_count": multi,
		"multi_road_share": float(multi) / maxi(1, world.buildable.size()), "best_universal_cell": best,
		"per_road": per_road}
