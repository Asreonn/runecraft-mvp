extends RefCounted
## Opt-in layout_v5 spacing/placement, separate from frozen road generation streams.
const MapGen := preload("res://scripts/map_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## 4 Dec, after the first capture (user: "the map got too big — shrink it, but keep distance; structures must not
## sit close to camps"): the road skeleton grows only ×1.15 (was ×1.5, which pushed seed 3 to 86×86); spacing comes
## from the rules below instead of a bigger map.
const SCALE := 1.15
const FOOTPRINT_DISTANCE := 2 # structure ↔ structure: at least one empty cell between footprints
const CAMP_DISTANCE := 8     # camp centres (legacy shortest branch 6)
const STRUCT_CAMP_DISTANCE := 4  # structure ↔ any camp cell: at least three empty cells
const CASTLE_RING := 4
const SIZE_STEP := 2         # Even dimensions keep the castle and its four gates cell-centred.
const MAX_SIZE := 128
const WILD := ["cave", "runestone", "altar", "artifact", "artifact_site"]


static func is_wild(kind: String) -> bool:
	return kind in WILD or kind.begins_with("artifact_")


static func _axis(value: int, radius: int) -> int:
	return signi(value) * (radius + roundi((absi(value) - radius) * SCALE)) if absi(value) > radius else value


static func _stretch(cells: Array, from: Vector2i, centre: Vector2i, radius: int, axis: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		var delta := c - from
		var next := centre + Vector2i(_axis(delta.x, radius) if axis.x != 0 else roundi(delta.x * SCALE),
			_axis(delta.y, radius) if axis.y != 0 else roundi(delta.y * SCALE))
		if not out.is_empty():
			var dir := (next - out[-1]).sign()
			while out[-1] != next:
				out.append(out[-1] + dir)
		else:
			out.append(next)
	return out


static func expand(net: Dictionary, size: Vector2i, radius: int) -> Dictionary:
	var centre := size / 2
	var old: Vector2i = net.castle
	var bounds := Rect2i(Vector2i.ONE * 2, size - Vector2i.ONE * 4)
	var masks := {}
	for road: Dictionary in net.roads:
		var axis: Vector2i = (road.gate - old).sign()
		road.principal = _stretch(road.principal, old, centre, radius, axis)
		road.gate = road.principal[0]
		for i in road.branches.size():
			road.branches[i] = _stretch(road.branches[i], old, centre, radius, axis)
		for route: Array in [road.principal] + road.branches:
			for cell: Vector2i in route:
				if not bounds.has_point(cell): return {}
			var segment := MapGen._route_masks(route)
			for cell: Vector2i in segment:
				masks[cell] = int(masks.get(cell, 0)) | int(segment[cell])
	net.castle = centre
	net.compound = MapGen._rect_cells(Rect2i(centre - Vector2i.ONE * radius, Vector2i.ONE * (radius * 2 + 1)))
	net.masks = masks
	net["layout_v5"] = true
	return net


static func castle_ring(net: Dictionary) -> Dictionary:
	var compound: Array = net.compound
	var radius: int = absi(compound[0].x - net.castle.x)
	var out := {}
	for y in range(-radius - CASTLE_RING, radius + CASTLE_RING + 1):
		for x in range(-radius - CASTLE_RING, radius + CASTLE_RING + 1):
			if maxi(absi(x), absi(y)) > radius:
				out[net.castle + Vector2i(x, y)] = true
	return out


static func separated(a: Array, b: Array, minimum: int) -> bool:
	for x: Vector2i in a:
		for y: Vector2i in b:
			if maxi(absi(x.x - y.x), absi(x.y - y.y)) < minimum: return false
	return true


static func camps_fit(net: Dictionary) -> bool:
	var ring := castle_ring(net)
	for i in net.camps.size():
		var a: Dictionary = net.camps[i]
		var cells: Array = [a.cell] + a.cells
		if cells.any(func(c): return ring.has(c)): return false
		for j in i:
			var b: Dictionary = net.camps[j]
			if Vector2(a.cell - b.cell).length() < CAMP_DISTANCE: return false
			if not separated(cells, [b.cell] + b.cells, FOOTPRINT_DISTANCE): return false
			if a.road == b.road:
				var ar: Array = net.routes[a.route]
				var br: Array = net.routes[b.route]
				var common := 0
				while common < mini(ar.size(), br.size()) and ar[-common - 1] == br[-common - 1]: common += 1
				if ar.size() + br.size() - 2 * common < CAMP_DISTANCE: return false
	return true


static func road_distances(masks: Dictionary, size: Vector2i) -> Dictionary:
	var out := {}
	var queue: Array[Vector2i] = []
	for c: Vector2i in masks:
		out[c] = 0
		queue.append(c)
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]:
			var n: Vector2i = c + d
			if MapGen._inside(n, size.x, size.y) and not out.has(n):
				out[n] = int(out[c]) + 1
				queue.append(n)
	return out


static func place_content(net: Dictionary, cfg: Dictionary, unavailable: Dictionary, size: Vector2i,
		seed_value: int, enabled: bool) -> Array[Dictionary]:
	var entries: Dictionary = cfg.kinds.duplicate() if enabled else {}
	entries["merchant"] = cfg.merchant
	var distances := road_distances(net.masks, size)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "content_v5"])
	var anchors: Array[Dictionary] = []
	for road: Dictionary in net.roads:
		for route: Array in [road.principal] + road.branches:
			for index in route.size():
				anchors.append({"cell": route[index], "road": road.id, "score": rng.randf()})
	anchors.sort_custom(func(a, b): return a.score < b.score)
	# Reserve the quiet road's first human structure before the general pass.
	var jobs: Array[Dictionary] = []
	var preferred := ""
	if enabled:
		for kind: String in entries:
			if not is_wild(kind) and kind != "merchant" and int(entries[kind].placement.per_map) > 0:
				preferred = kind
				jobs.append({"kind": kind, "road": net.peaceful_road})
				break
	for kind: String in entries:
		for i in int(entries[kind].placement.per_map) - int(kind == preferred): jobs.append({"kind": kind, "road": -1})
	var pois: Array[Dictionary] = []
	var interior := Rect2i(Vector2i.ONE, size - Vector2i.ONE * 2)
	var occupied := unavailable.duplicate()
	if enabled:
		for camp: Dictionary in net.get("camps", []):
			var cc: Array = [camp.cell] + camp.get("cells", [])
			for c in cc:
				var cell: Vector2i = c if c is Vector2i else Vector2i(int(c[0]), int(c[1]))
				for dy in range(-STRUCT_CAMP_DISTANCE + 1, STRUCT_CAMP_DISTANCE):
					for dx in range(-STRUCT_CAMP_DISTANCE + 1, STRUCT_CAMP_DISTANCE):
						occupied[cell + Vector2i(dx, dy)] = true
	for job: Dictionary in jobs:
		var kind: String = job.kind
		var dims: Array = entries[kind].footprint
		var wild := is_wild(kind)
		var placed := false
		for anchor: Dictionary in anchors:
			if job.road >= 0 and anchor.road != job.road: continue
			for gap in (range(3, 11) if wild else range(2, 0, -1)):
				for front in DIRS:
					# Rectangular source models retain their short-axis front and native footprint.
					if dims[0] != dims[1] and front.x != 0: continue
					var dimensions := Vector2i(int(dims[0]), int(dims[1]))
					var start: Vector2i = anchor.cell - dimensions / 2 - front * gap
					if front.x > 0: start.x = anchor.cell.x - dimensions.x - gap + 1
					elif front.x < 0: start.x = anchor.cell.x + gap
					elif front.y > 0: start.y = anchor.cell.y - dimensions.y - gap + 1
					else: start.y = anchor.cell.y + gap
					var rect := Rect2i(start, dimensions)
					if not interior.encloses(rect): continue
					var cells := MapGen._rect_cells(rect)
					if cells.any(func(c): return occupied.has(c)): continue
					var nearest := 9999
					for c: Vector2i in cells: nearest = mini(nearest, int(distances[c]))
					if (wild and nearest < 3) or (not wild and nearest not in [1, 2]): continue
					var poi := {"id": "poi_%d_%d" % [seed_value, pois.size()], "kind": kind,
						"cell": start, "cells": cells, "footprint": dims.duplicate(), "front": front,
						"approach": anchor.cell, "seraph": false, "layout_v5": true}
					pois.append(poi)
					for c: Vector2i in cells:
						for dy in range(-FOOTPRINT_DISTANCE + 1, FOOTPRINT_DISTANCE):
							for dx in range(-FOOTPRINT_DISTANCE + 1, FOOTPRINT_DISTANCE): occupied[c + Vector2i(dx, dy)] = true
					placed = true
					break
				if placed: break
			if placed: break
		if not placed: return [] # Retry/grow the complete map; never silently discard a job.
	return pois
