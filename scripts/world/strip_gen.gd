extends RefCounted
## Run v3 strip map generator (pure data, deterministic, no scene nodes or global RNG).
## Spec: docs/design/run_v3/MAPS.md, data/map_v3.json.
## Produces a square canvas (default 48x48) with a centred playable strip surrounded by non-buildable decor,
## returning the same dictionary schema as world_gen.generate plus the `v3` payload.

const MapGen := preload("res://scripts/map_gen.gd")
const DataOverride := preload("res://scripts/data_override.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const CONFIG_PATH := "res://data/map_v3.json"
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const HILL_BUSHES: Array[String] = ["deco_bush_block_a", "deco_bush_block_b", "deco_rock_outcrop"]
const CRYSTAL_PROPS: Array[String] = ["v3_crystal_ridge_a", "v3_crystal_ridge_b"]
const V3_PROP_FOOTPRINTS := {
	"v3_rune_spring": Vector2i(40, 40),
	"v3_mana_crystal": Vector2i(38, 38),
	"v3_old_foundation_a": Vector2i(48, 48),
	"v3_old_foundation_b": Vector2i(48, 48),
	"v3_old_foundation_c": Vector2i(48, 48),
	"v3_rock_ridge": Vector2i(48, 48),
	"v3_gate_open": Vector2i(16, 32),
	"v3_gate_closed": Vector2i(48, 32),
	"v3_current_stone": Vector2i(34, 24),
	"v3_crystal_ridge_a": Vector2i(44, 44),
	"v3_crystal_ridge_b": Vector2i(42, 42),
}

static var _cfg_cache: Dictionary = {}


static func config() -> Dictionary:
	if _cfg_cache.is_empty():
		var loaded: Variant = DataOverride.load_json(CONFIG_PATH)
		_cfg_cache = loaded if loaded is Dictionary else {}
	return _cfg_cache


static func generate(seed_value: int, modifiers: Dictionary = {}, map_index: int = 1) -> Dictionary:
	var cfg := config()
	var canvas: int = int(cfg.get("canvas_size", 48))
	var apron: int = int(cfg.get("apron", 8))
	var v3_req: Dictionary = modifiers.get("v3_map", {}) if modifiers.get("v3_map") is Dictionary else {}
	var kind := str(v3_req.get("kind", "normal")).to_lower()
	if kind != "boss":
		kind = "normal"
	var idx: int = int(v3_req.get("index", map_index))
	if idx < 1:
		idx = maxi(1, map_index)
	var biome_id := RunV3.normalize_biome(str(v3_req.get("biome", RunV3.default_biome())))
	var biome_decor: Dictionary = RunV3.biome_def(biome_id).get("decor", {}) if biome_id != "meadow" else {}
	var template := _resolve_template(seed_value, idx, str(v3_req.get("template", "")), cfg)
	var strip_cfg: Dictionary = cfg.strips[kind]
	var sw: int = int(strip_cfg.width)
	var sh: int = int(strip_cfg.height)
	var x0: int = (canvas - sw) / 2
	var y0: int = (canvas - sh) / 2
	var strip_rect := Rect2i(x0, y0, sw, sh)

	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, idx, kind, template, "run_v3_strip"])

	var seal_mods: Array = v3_req.get("seal_mods", []) if v3_req.get("seal_mods") is Array else []
	var two_entries: bool = kind == "boss" and _has_seal(seal_mods, "two_entries")
	var req_camps: Array = v3_req.get("camps", []) if v3_req.get("camps") is Array else []
	var boss_two_camps: bool = kind == "boss" and req_camps.size() >= 2
	var no_terrain: bool = _has_seal(seal_mods, "no_terrain")
	# Generator revision (saved maps keep theirs; game.v3_map_modifier sets it for new runs):
	# 1 original, 2 meandering river, 3 (user 10 Dec evening) only the strip + 2 cells is generated (the rest lies
	# under the opaque fog and is never drawn), the decor budget goes to the visible strip, and every road detour gets
	# a forest / rock barrier across its mouth so the bend reads as forced by the land.
	var gen: int = int(v3_req.get("gen", 1))
	var gen3: bool = gen >= 3
	var gen_rect := strip_rect.grow(int(cfg.terrain.get("gen3", {}).get("margin", 2))) if gen3 else Rect2i(-apron, -apron, canvas + 2 * apron, canvas + 2 * apron)
	var frame_rect := strip_rect.grow(1)     # gen 3: explored at start (world_runtime K15); decor beyond it is never seen

	var flip_x := rng.randf() < 0.5
	var flip_y := rng.randf() < 0.5
	var edge := "west" if flip_x else "east"

	# 1. Build canonical local road topology, U-bend pocket, and clean river crossing band.
	# B2 save compatibility: legacy boss saves without `v3_map.camps` keep the 1-camp boss topology (`_build_boss_topology`);
	# new v3 boss runs pass `camps: ["camp", "fortress"]` and get the two-camp boss layout.
	var topo: Dictionary
	if kind == "boss":
		if two_entries:
			topo = _build_boss_two_entries_topology(sw, sh, template, rng, false)
		elif boss_two_camps:
			topo = _build_boss_two_entries_topology(sw, sh, template, rng, true)
		else:
			topo = _build_boss_topology(sw, sh, template, rng)
	else:
		topo = _build_normal_topology(sw, sh, template, rng)

	# Transform local strip coordinates -> 48x48 canvas coordinates (with seeded X/Y mirror).
	var to_canvas := func(p: Vector2i) -> Vector2i:
		var cx := x0 + p.x
		var cy := y0 + p.y
		if flip_x:
			cx = canvas - 1 - cx
		if flip_y:
			cy = canvas - 1 - cy
		return Vector2i(cx, cy)

	var to_canvas_rect := func(r: Rect2i) -> Rect2i:
		var a: Vector2i = to_canvas.call(r.position)
		var b: Vector2i = to_canvas.call(r.end - Vector2i.ONE)
		var lo := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
		var hi := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
		return Rect2i(lo, hi - lo + Vector2i.ONE)

	var castle: Vector2i = to_canvas.call(topo.castle)
	var merge_cell: Vector2i = to_canvas.call(topo.merge_cell) if topo.merge_cell.x >= 0 else Vector2i(-1, -1)
	var camps: Array[Dictionary] = []
	var road_masks: Dictionary = {}
	var all_road_set: Dictionary = {}
	for raw_camp: Dictionary in topo.camps:
		var route: Array[Vector2i] = []
		for lc: Vector2i in raw_camp.route:
			route.append(to_canvas.call(lc))
		var rmasks := MapGen._route_masks(route)
		for rc: Vector2i in rmasks:
			road_masks[rc] = int(road_masks.get(rc, 0)) | int(rmasks[rc])
			all_road_set[rc] = true
		camps.append({"id": str(raw_camp.id), "cell": route[0], "route": route})

	var path: Array[Vector2i] = camps[0].route.duplicate()
	var u_pocket: Rect2i = to_canvas_rect.call(topo.u_pocket)
	var u_bend := {
		"orientation": str(topo.u_bend.orientation),
		"arm1": int(to_canvas.call(Vector2i(topo.u_bend.arm1, 0)).x) if topo.u_bend.orientation == "vertical" else int(to_canvas.call(Vector2i(0, topo.u_bend.arm1)).y),
		"arm2": int(to_canvas.call(Vector2i(topo.u_bend.arm2, 0)).x) if topo.u_bend.orientation == "vertical" else int(to_canvas.call(Vector2i(0, topo.u_bend.arm2)).y),
		"conn": int(to_canvas.call(Vector2i(0, topo.u_bend.conn)).y) if topo.u_bend.orientation == "vertical" else int(to_canvas.call(Vector2i(topo.u_bend.conn, 0)).x),
		"pocket": u_pocket,
	}

	# 2. Castle compound (Chebyshev radius 5, clipped to canvas).
	var compound_r: int = int(cfg.geometry.castle_compound_radius)
	var blocked: Array[Vector2i] = []
	var blocked_set: Dictionary = {}
	for dy in range(-compound_r, compound_r + 1):
		for dx in range(-compound_r, compound_r + 1):
			var c := castle + Vector2i(dx, dy)
			if MapGen._inside(c, canvas, canvas):
				blocked.append(c)
				blocked_set[c] = true

	# 3. Single meandering N-S river crossing the strip once with a bridge (omitted under `no_terrain` seal).
	var river: Array[Vector2i] = []
	var river_set: Dictionary = {}
	var bridges: Array[Vector2i] = []
	var waters: Dictionary = {}
	if not no_terrain:
		var band_a: Vector2i = to_canvas.call(Vector2i(int(topo.river_band.x), int(topo.bridge_y)))
		var band_b: Vector2i = to_canvas.call(Vector2i(int(topo.river_band.y), int(topo.bridge_y)))
		var bridge_x_lo := mini(band_a.x, band_b.x)
		var bridge_x_hi := maxi(band_a.x, band_b.x)
		var bridge_y := band_a.y
		var bridge_cell := Vector2i(rng.randi_range(bridge_x_lo, bridge_x_hi), bridge_y)
		river = _build_river(bridge_cell, all_road_set, blocked_set, u_pocket, canvas, rng, gen >= 2)
		river_set = MapGen._cell_set(river)
		bridges = [bridge_cell]

		var full_river: Array[Vector2i] = []
		for y in range(canvas + apron - 1, canvas - 1, -1):
			full_river.append(Vector2i(river[0].x, y))
		full_river.append_array(river)
		for y in range(-1, -apron - 1, -1):
			full_river.append(Vector2i(river[-1].x, y))
		waters = MapGen._route_masks(full_river)
		waters[full_river[0]] = int(waters[full_river[0]]) | MapGen.N
		waters[full_river[-1]] = int(waters[full_river[-1]]) | MapGen.S

	# 4. Plateaus (2..4, 2x2 to 4x3; at least one inside the U-bend; omitted under `no_terrain` seal).
	var forbidden := all_road_set.duplicate()
	forbidden.merge(river_set)
	var camp_halo: Dictionary = {}
	for camp: Dictionary in camps:
		var cc: Vector2i = camp.cell
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				camp_halo[cc + Vector2i(dx, dy)] = true

	var plateaus: Array[Dictionary] = []
	var raised: Dictionary = {}
	var stairs: Dictionary = {}
	var extra_high_applied := 0
	if not no_terrain:
		_place_plateaus(strip_rect, u_bend, merge_cell, all_road_set, forbidden, blocked_set, camp_halo, plateaus, raised, stairs, canvas, cfg, rng)
		var extra_high_want := int(v3_req.get("extra_high_cells", 0))
		if extra_high_want > 0:
			var eh_cells: Array[Vector2i] = []
			var eh_rng := RandomNumberGenerator.new()
			eh_rng.seed = hash([seed_value, idx, "v3_extra_high"])
			var eh_cands: Array[Vector2i] = []
			for y in range(strip_rect.position.y, strip_rect.end.y):
				for x in range(strip_rect.position.x, strip_rect.end.x):
					var cc := Vector2i(x, y)
					if not forbidden.has(cc) and not blocked_set.has(cc) and not camp_halo.has(cc) and not raised.has(cc) and not stairs.has(cc):
						eh_cands.append(cc)
			while eh_cells.size() < extra_high_want and not eh_cands.is_empty():
				var pick: Vector2i = eh_cands.pop_at(eh_rng.randi_range(0, eh_cands.size() - 1))
				raised[pick] = 1
				eh_cells.append(pick)
			if not eh_cells.is_empty():
				plateaus.append({"cells": eh_cells})
				extra_high_applied = eh_cells.size()

	# 5. Build canvas tiles and apron tiles.
	var tiles: Array[Dictionary] = []
	var apron_tiles: Array[Dictionary] = []
	var lookup: Dictionary = {}
	for y in range(-apron, canvas + apron):
		for x in range(-apron, canvas + apron):
			var cell := Vector2i(x, y)
			if gen3 and not gen_rect.has_point(cell):
				continue
			# user 8 Dec 2026: "merdiven karosunu oyundan kaldıralım" — the reserved stair cell stays plain ground
			var tile := MapGen._tile_v2(cell, int(road_masks.get(cell, 0)), int(waters.get(cell, 0)), raised.has(cell), {}, rng)
			lookup[cell] = tile
			if MapGen._inside(cell, canvas, canvas):
				tiles.append(tile)
			else:
				apron_tiles.append(tile)

	# 6. Outer mountains (outside strip, inside canvas) & decor/forests.
	var props: Array[Dictionary] = []
	var apron_props: Array[Dictionary] = []
	var reserved: Dictionary = {}
	var hazards := forbidden.duplicate()
	hazards.merge(waters)
	hazards.merge(stairs)

	var mountains: Array[Vector2i] = []
	var mountain_set: Dictionary = {}
	_place_outer_mountains(strip_rect, hazards, blocked_set, raised, stairs, mountains, mountain_set, canvas, cfg, rng, frame_rect if gen3 else Rect2i())
	for cell: Vector2i in mountains:
		if biome_decor.is_empty():
			MapGen._place(cell, "deco_rock_mountain_a" if rng.randf() < 0.5 else "deco_rock_mountain_b", true, 0, props, reserved, rng)
		else:
			var m_ids: Array = biome_decor.get("mountains", ["deco_rock_mountain_a", "deco_rock_mountain_b"])
			_place_biome_prop(cell, str(m_ids[rng.randi_range(0, m_ids.size() - 1)]), true, 0, props, reserved, rng, 0, biome_decor)

	var large: Dictionary = mountain_set.duplicate()
	var forest_set: Dictionary = {}
	_place_forests(strip_rect, tiles, apron_tiles, hazards, blocked_set, raised, stairs, camp_halo, mountain_set, lookup, props, apron_props, reserved, large, forest_set, canvas, apron, seed_value, cfg, rng, not no_terrain, biome_decor, frame_rect if gen3 else Rect2i())
	if gen3 and not no_terrain:
		_place_detour_barriers(camps, strip_rect, hazards, blocked_set, raised, stairs, camp_halo, lookup, props, reserved, large, forest_set, cfg, rng, biome_decor)

	# 7. Outer rocks/bushes (outside strip) + reeds on rivers + collect base buildable cells inside strip.
	var outer_rock_chance: float = float(cfg.terrain.decor.outer_rock_chance)
	var reeds_chance: float = float(cfg.terrain.river.reeds_chance)
	var buildable_set: Dictionary = {}
	var water_buildable: Array[Vector2i] = []

	for tile: Dictionary in tiles + apron_tiles:
		var cell: Vector2i = tile.cell
		var inside_canvas := MapGen._inside(cell, canvas, canvas)
		var in_strip := strip_rect.has_point(cell)
		var output: Array[Dictionary] = props if inside_canvas else apron_props
		if gen3 and not frame_rect.has_point(cell):
			continue
		if int(tile.water) != 0:
			if int(tile.mask) == 0 and int(tile.water) in [MapGen.N | MapGen.S, MapGen.E | MapGen.W] and rng.randf() < reeds_chance:
				if biome_decor.is_empty():
					MapGen._place(cell, "deco_reeds", false, 0, output, reserved, rng, int(tile.water))
				else:
					_place_biome_prop(cell, str(biome_decor.get("reeds", "deco_reeds")), false, 0, output, reserved, rng, int(tile.water), biome_decor)
			if in_strip and int(tile.mask) == 0 and not blocked_set.has(cell):
				buildable_set[cell] = true
				water_buildable.append(cell)
			continue
		if int(tile.mask) != 0 or stairs.has(cell) or blocked_set.has(cell) or large.has(cell):
			continue
		if not in_strip:
			if inside_canvas and not MapGen._near(cell, hazards, 1) and rng.randf() < outer_rock_chance:
				var rocky := MapGen._near(cell, mountain_set, 2) or rng.randf() < 0.55
				if biome_decor.is_empty():
					var ids: Array[String] = MapGen.ROCKS if rocky else HILL_BUSHES
					if MapGen._place(cell, ids[rng.randi_range(0, ids.size() - 1)], true, 0, output, reserved, rng):
						props[-1]["scale"] = snappedf(rng.randf_range(0.86, 1.08), 0.01)
						large[cell] = true
						continue
				else:
					var b_ids: Array = biome_decor.get("rocks" if rocky else "hill_bushes", [])
					if not b_ids.is_empty() and _place_biome_prop(cell, str(b_ids[rng.randi_range(0, b_ids.size() - 1)]), true, 0, output, reserved, rng, 0, biome_decor):
						props[-1]["scale"] = snappedf(rng.randf_range(0.86, 1.08), 0.01)
						large[cell] = true
						continue
		else:
			buildable_set[cell] = true

	# 8. Crystal ridge (0..1 cluster of 2..3 rock cells inside strip; omitted under `no_terrain` seal).
	var crystal_cells: Array[Vector2i] = []
	if not no_terrain:
		crystal_cells = _place_crystal_ridge(strip_rect, buildable_set, all_road_set, river_set, raised, stairs, blocked_set, camp_halo, props, reserved, large, cfg, rng)

	# 9. Map elements (1..2 on normal, 1 on boss; never on road; reachable for building; unique types; only from elements_open; omitted under `no_terrain` seal).
	var elements: Array[Dictionary] = []
	if not no_terrain:
		elements = _place_elements(kind, v3_req, strip_rect, buildable_set, all_road_set, river_set, water_buildable, raised, stairs, blocked_set, camp_halo, large, cfg, rng)
		_place_element_props(elements, all_road_set, props, reserved, cfg, rng)

	var element_cells_set: Dictionary = {}
	for elem: Dictionary in elements:
		for ec: Vector2i in elem.cells:
			element_cells_set[ec] = true
	for cc: Vector2i in crystal_cells:
		element_cells_set[cc] = true

	# 10. Small ground decor (flowers / grass tufts) on open grass, avoiding elements & crystal ridge.
	var small_chance: float = float(cfg.terrain.decor.small_decor_chance)
	for tile: Dictionary in tiles + apron_tiles:
		var cell: Vector2i = tile.cell
		if int(tile.water) != 0 or int(tile.mask) != 0 or stairs.has(cell) or blocked_set.has(cell) or large.has(cell) or element_cells_set.has(cell):
			continue
		var inside_canvas := MapGen._inside(cell, canvas, canvas)
		var output: Array[Dictionary] = props if inside_canvas else apron_props
		if gen3 and not frame_rect.has_point(cell):
			continue
		if rng.randf() < small_chance:
			if biome_decor.is_empty():
				var ids: Array[String] = MapGen.SMALL if rng.randf() < 0.5 else MapGen.TINY
				MapGen._place(cell, ids[rng.randi_range(0, ids.size() - 1)], false, int(tile.level), output, reserved, rng)
			else:
				var b_ids: Array = biome_decor.get("small" if rng.randf() < 0.5 else "tiny", [])
				if not b_ids.is_empty():
					_place_biome_prop(cell, str(b_ids[rng.randi_range(0, b_ids.size() - 1)]), false, int(tile.level), output, reserved, rng, 0, biome_decor)

	if biome_decor.is_empty():
		MapGen.decorate_map(props, apron_props, seed_value, element_cells_set, true)
	else:
		_decorate_biome_map(props, apron_props, seed_value, element_cells_set, biome_decor)

	# Unlike regular decor, the ash markers belong to the road element.
	if not no_terrain and gen3 and "ash_ground" in v3_req.get("elements_open", []):
		var ash := _place_ash_ground(path, river_set, props, reserved, cfg.elements.types.ash_ground, seed_value)
		if not ash.is_empty():
			elements.append({"type": "ash_ground", "cells": ash})

	# 11. Final sorted buildable list and v3 terrain summaries.
	var buildable: Array[Vector2i] = []
	for cell: Vector2i in _sorted_cells(buildable_set):
		buildable.append(cell)

	water_buildable.sort_custom(_cell_less)

	var high_terrain: Array = []
	for p: Dictionary in plateaus:
		var p_cells: Array[Vector2i] = []
		for pc: Vector2i in p.cells:
			p_cells.append(pc)
		p_cells.sort_custom(_cell_less)
		high_terrain.append(p_cells)

	var forest_edge: Array[Vector2i] = []
	if not no_terrain:
		for cell: Vector2i in buildable:
			if river_set.has(cell):
				continue
			for d in DIRS:
				if forest_set.has(cell + d):
					forest_edge.append(cell)
					break

	var path_world: Array[Vector3] = []
	for cell: Vector2i in path:
		path_world.append(Vector3(cell.x * 2.0, 0.0, -cell.y * 2.0))

	var v3 := {
		"kind": kind,
		"biome": biome_id,
		"template": template,
		"merge_cell": merge_cell,
		"camps": camps,
		"camp_archetypes": req_camps.duplicate() if not req_camps.is_empty() else (["fortress"] if kind == "boss" and not two_entries else []),
		"two_entries": two_entries,
		"strip_rect": strip_rect,
		"terrain": {
			"high": high_terrain,
			"water": water_buildable,
			"forest_edge": forest_edge,
			"crystal": crystal_cells,
		},
		"elements": elements,
		"extra_high_cells_applied": extra_high_applied,
		"extra_mana_crystals_applied": int(v3_req.get("extra_mana_crystals", 0)) if elements.filter(func(e): return str(e.type) == "mana_crystal").size() > 0 else 0,
	}

	return {
		"size": Vector2i(canvas, canvas),
		"apron": apron,
		"spawn": path[0],
		"castle": castle,
		"path": path,
		"path_world": path_world,
		"river": river,
		"bridge": bridges[0] if not bridges.is_empty() else Vector2i(-1, -1),
		"bridges": bridges,
		"castle_edge": edge,
		"path_len": path.size(),
		"plateaus": plateaus,
		"mountains": mountains,
		"tiles": tiles,
		"buildable": buildable,
		"blocked": blocked,
		"props": props,
		"apron_tiles": apron_tiles,
		"apron_props": apron_props,
		"regions": [],
		"pois": [],
		"v3": v3,
	}


# ------------------------------------------------------------------ template selection

static func _resolve_template(seed_value: int, map_index: int, requested: String, cfg: Dictionary) -> String:
	var templates: Array = cfg.templates
	var aliases: Dictionary = cfg.get("template_aliases", {})
	var clean := requested.strip_edges().to_lower()
	if aliases.has(clean):
		clean = str(aliases[clean])
	if clean != "" and clean in templates:
		return clean
	# Modular step +2 per map_index guarantees:
	# - Same seed with consecutive map_index: delta = +2 (mod n) != 0 (never repeats back-to-back, n >= 3).
	# - campaign.map_seed(m) = seed + (m-1)*104729 (104729 == 1 mod 4, == 4 mod 5): delta = +3/+6 (mod n) != 0,
	#   cycling templates (incl. procedural "proc") and never repeating back-to-back or on consecutive normal/boss maps.
	var n := templates.size()
	var pick := posmod(seed_value + 2 * (map_index - 1), n)
	return str(templates[pick])


# ------------------------------------------------------------------ road topologies (local strip coords)

static func _build_normal_topology(sw: int, sh: int, template: String, rng: RandomNumberGenerator) -> Dictionary:
	# Local strip coords: lx in [0..sw-1] (44), ly in [0..sh-1] (18).
	var y_low := rng.randi_range(2, 3)
	var y_high := rng.randi_range(sh - 4, sh - 3)
	var ax := rng.randi_range(2, 3)
	var bx := rng.randi_range(2, 3)
	var cx := sw - 3  # 41
	var arm_a: Array[Vector2i] = []
	var arm_b: Array[Vector2i] = []
	var shared: Array[Vector2i] = []
	var merge_cell := Vector2i.ZERO
	var castle := Vector2i.ZERO
	var u_pocket := Rect2i()
	var u_bend := {}
	var river_band := Vector2i.ZERO
	var bridge_y := y_low

	match template:
		"snake":
			var mx := rng.randi_range(16, 17)
			var u1 := mx + 9
			var u2 := u1 + 9
			merge_cell = Vector2i(mx, y_low)
			castle = Vector2i(cx, y_low)
			arm_a = _polyline([Vector2i(ax, y_low), merge_cell])
			arm_b = _polyline([Vector2i(bx, y_high), Vector2i(mx, y_high), merge_cell])
			shared = _polyline([merge_cell, Vector2i(u1, y_low), Vector2i(u1, y_high), Vector2i(u2, y_high), Vector2i(u2, y_low), castle])
			u_pocket = Rect2i(u1 + 2, y_low + 2, (u2 - 2) - (u1 + 2) + 1, (y_high - 2) - (y_low + 2) + 1)
			u_bend = {"orientation": "vertical", "arm1": u1, "arm2": u2, "conn": y_high}
			river_band = Vector2i(mx + 2, u1 - 2)
			bridge_y = y_low
		"spiral":
			y_low = rng.randi_range(2, 3)
			var dy := rng.randi_range(9, 10)
			y_high = y_low + dy
			ax = rng.randi_range(1, 2)
			bx = rng.randi_range(1, 2)
			var mx := rng.randi_range(15, 16)
			cx = mx + 17  # 32..33 (>= 12 tiles outside radius-5 compound)
			var x_far := sw - 2  # 42 (9..10 tiles east of castle)
			merge_cell = Vector2i(mx, y_low)
			castle = Vector2i(cx, y_high)
			arm_a = _polyline([Vector2i(ax, y_low), merge_cell])
			arm_b = _polyline([Vector2i(bx, y_high), Vector2i(mx, y_high), merge_cell])
			shared = _polyline([merge_cell, Vector2i(x_far, y_low), Vector2i(x_far, y_high), castle])
			var px0 := cx + 6
			var px1 := x_far - 2
			u_pocket = Rect2i(px0, y_low + 2, px1 - px0 + 1, (y_high - 2) - (y_low + 2) + 1)
			u_bend = {"orientation": "horizontal", "arm1": y_low, "arm2": y_high, "conn": x_far}
			river_band = Vector2i(mx + 2, cx - 7)
			bridge_y = y_low
		"straight_bend":
			var mx := rng.randi_range(15, 17)
			var u_w := rng.randi_range(9, 10)
			var u1 := mx + u_w
			merge_cell = Vector2i(mx, y_low)
			castle = Vector2i(cx, y_high)
			arm_a = _polyline([Vector2i(ax, y_low), merge_cell])
			arm_b = _polyline([Vector2i(bx, y_high), Vector2i(mx, y_high), merge_cell])
			shared = _polyline([merge_cell, Vector2i(u1, y_low), Vector2i(u1, y_high), castle])
			u_pocket = Rect2i(mx + 2, y_low + 2, (u1 - 2) - (mx + 2) + 1, (y_high - 2) - (y_low + 2) + 1)
			u_bend = {"orientation": "vertical", "arm1": mx, "arm2": u1, "conn": y_low}
			river_band = Vector2i(u1 + 2, cx - 7)
			bridge_y = y_high
		"proc":
			# Procedural topology (user, 10 Dec: "always the same map types — make a real
			# map generator"): seeded merge/castle_x/rows, then 1+ seeded row excursions
			# (>= parallel_min_sep apart) instead of one authored bend shape.
			var pmx := rng.randi_range(12, 19)
			var pdy := rng.randi_range(9, 12)
			y_low = rng.randi_range(2, 3)
			y_high = mini(y_low + pdy, sh - 3)
			ax = rng.randi_range(1, 4)
			bx = rng.randi_range(1, 11)
			cx = rng.randi_range(maxi(pmx + 15, sw - 14), sw - 3)
			merge_cell = Vector2i(pmx, y_low)
			arm_a = _polyline([Vector2i(ax, y_low), merge_cell])
			arm_b = _polyline([Vector2i(bx, y_high), Vector2i(pmx, y_high), merge_cell])
			var shared_pts: Array[Vector2i] = [merge_cell]
			var bend_xs: Array[int] = []
			var cur_y := y_low
			var cur_x := pmx
			while cur_x + 9 <= cx - 2:
				cur_x += rng.randi_range(9, 12)
				if cur_x > cx - 2:
					break
				# Run along the current row to the bend, then turn (orthogonal legs only).
				shared_pts.append(Vector2i(cur_x, cur_y))
				cur_y = y_high if cur_y == y_low else y_low
				shared_pts.append(Vector2i(cur_x, cur_y))
				bend_xs.append(cur_x)
			shared_pts.append(Vector2i(cx, cur_y))
			shared = _polyline(shared_pts)
			castle = Vector2i(cx, cur_y)
			if bend_xs.size() >= 2:
				u_pocket = Rect2i(bend_xs[0] + 2, y_low + 2, (bend_xs[1] - 2) - (bend_xs[0] + 2) + 1, (y_high - 2) - (y_low + 2) + 1)
			else:
				var px1 := bend_xs[0] if not bend_xs.is_empty() else pmx
				u_pocket = Rect2i(pmx + 2, y_low + 2, maxi(1, (px1 - 2) - (pmx + 2) + 1), (y_high - 2) - (y_low + 2) + 1)
			u_bend = {"orientation": "vertical", "arm1": bend_xs[0] if not bend_xs.is_empty() else pmx,
				"arm2": bend_xs[1] if bend_xs.size() > 1 else cx, "conn": y_high}
			river_band = Vector2i(pmx + 2, maxi(pmx + 2, (bend_xs[0] if not bend_xs.is_empty() else cx) - 2))
			bridge_y = y_low
		_:  # "fork"
			var mx := rng.randi_range(18, 20)
			ax = rng.randi_range(2, 4)
			bx = rng.randi_range(9, 11)
			var u1 := mx + 9
			merge_cell = Vector2i(mx, y_low)
			castle = Vector2i(cx, y_high)
			arm_a = _polyline([Vector2i(ax, y_low), merge_cell])
			arm_b = _polyline([Vector2i(bx, y_high), Vector2i(mx, y_high), merge_cell])
			shared = _polyline([merge_cell, Vector2i(u1, y_low), Vector2i(u1, y_high), castle])
			u_pocket = Rect2i(mx + 2, y_low + 2, (u1 - 2) - (mx + 2) + 1, (y_high - 2) - (y_low + 2) + 1)
			u_bend = {"orientation": "vertical", "arm1": mx, "arm2": u1, "conn": y_low}
			river_band = Vector2i(u1 + 2, cx - 7)
			bridge_y = y_high

	var route_a: Array[Vector2i] = arm_a.duplicate()
	route_a.append_array(shared.slice(1))
	var route_b: Array[Vector2i] = arm_b.duplicate()
	route_b.append_array(shared.slice(1))
	return {
		"castle": castle,
		"merge_cell": merge_cell,
		"camps": [
			{"id": "A", "route": route_a},
			{"id": "B", "route": route_b},
		],
		"u_pocket": u_pocket,
		"u_bend": u_bend,
		"river_band": river_band,
		"bridge_y": bridge_y,
	}


static func _build_boss_topology(sw: int, sh: int, template: String, rng: RandomNumberGenerator) -> Dictionary:
	# Local strip coords: lx in [0..sw-1] (38), ly in [0..sh-1] (17).
	# Single entry "K"; route forms a U-bend on the west and wraps the castle in a giant U on the east.
	var y_low := 2
	var y_high := sh - 3  # 14 (dy = 12 >= 9)
	var y_mid := sh / 2   # 8 (6 tiles from both y_low and y_high, clearing radius-5 compound)
	var v0 := 2
	var u_w := 9
	var cx := rng.randi_range(25, 26)
	var v2 := sw - 2  # 36 (10..11 tiles east of castle)
	var invert := false

	match template:
		"snake":
			v0 = 2
			u_w = rng.randi_range(9, 10)
			invert = false
		"spiral":
			v0 = 2
			u_w = 9
			invert = true
		"straight_bend":
			v0 = rng.randi_range(2, 3)
			u_w = 10 if v0 == 2 else 9
			invert = false
		"proc":
			v0 = rng.randi_range(2, 4)
			u_w = rng.randi_range(9, 10)
			cx = rng.randi_range(25, 27)
			invert = rng.randf() < 0.5
		_:  # "fork"
			v0 = 3
			u_w = 9
			cx = 26
			invert = true

	var v1 := v0 + u_w
	var y_a := y_high if not invert else y_low
	var y_b := y_low if not invert else y_high
	var castle := Vector2i(cx, y_mid)
	# Camp K -> vertical U-bend (v0 -> v1) -> cross along y_a past castle -> wrap east v2 -> return along y_b -> enter castle.
	var route_k := _polyline([
		Vector2i(v0, y_a),
		Vector2i(v0, y_b),
		Vector2i(v1, y_b),
		Vector2i(v1, y_a),
		Vector2i(v2, y_a),
		Vector2i(v2, y_b),
		Vector2i(cx, y_b),
		castle,
	])
	var u_pocket := Rect2i(v0 + 2, y_low + 2, (v1 - 2) - (v0 + 2) + 1, (y_high - 2) - (y_low + 2) + 1)
	var u_bend := {"orientation": "vertical", "arm1": v0, "arm2": v1, "conn": y_b}
	var river_band := Vector2i(v1 + 2, cx - 7)
	return {
		"castle": castle,
		"merge_cell": Vector2i(-1, -1),
		"camps": [{"id": "K", "route": route_k}],
		"u_pocket": u_pocket,
		"u_bend": u_bend,
		"river_band": river_band,
		"bridge_y": y_a,
	}


static func _build_boss_two_entries_topology(sw: int, sh: int, template: String, rng: RandomNumberGenerator, as_camp_and_fortress: bool = false) -> Dictionary:
	# Boss map under `two_entries` seal (38x17): two entries on the west merging >= 12 tiles outside the radius-5
	# castle compound, then a vertical U-bend (width 9) and east U-wrap around the castle.
	var y_low := 2
	var y_high := sh - 3  # 14 (dy = 12 >= 9)
	var y_mid := sh / 2   # 8 (6 tiles from both y_low and y_high, clearing radius-5 compound)
	var cx := 27          # v2 - cx = 9 >= 9; compound x in [22..32]
	var v2 := sw - 2      # 36
	var mx := 8
	var ax := 1
	var bx := 1
	var invert := false

	match template:
		"snake":
			mx = 8
			ax = 1
			bx = 1
			invert = false
		"spiral":
			mx = 8
			ax = 1
			bx = 2
			invert = true
		"straight_bend":
			mx = 9
			ax = 1
			bx = 2
			invert = false
		_:  # "fork"
			mx = 9
			ax = 2
			bx = 1
			invert = true

	var u1 := mx + 9      # 17..18 (u1 - mx = 9 >= 9, cx - u1 = 9..10 >= 9)
	var y_a := y_high if not invert else y_low
	var y_b := y_low if not invert else y_high
	var merge_cell := Vector2i(mx, y_a)   # cheb to castle = 18..19 -> 13..14 >= 12 outside compound
	var castle := Vector2i(cx, y_mid)
	var arm_a := _polyline([Vector2i(ax, y_a), merge_cell])
	var arm_b := _polyline([Vector2i(bx, y_b), Vector2i(mx, y_b), merge_cell])
	var shared := _polyline([
		merge_cell,
		Vector2i(u1, y_a),
		Vector2i(u1, y_b),
		Vector2i(v2, y_b),
		Vector2i(v2, y_a),
		Vector2i(cx, y_a),
		castle,
	])
	var route_a: Array[Vector2i] = arm_a.duplicate()
	route_a.append_array(shared.slice(1))
	var route_b: Array[Vector2i] = arm_b.duplicate()
	route_b.append_array(shared.slice(1))
	var u_pocket := Rect2i(mx + 2, y_low + 2, (u1 - 2) - (mx + 2) + 1, (y_high - 2) - (y_low + 2) + 1)
	var u_bend := {"orientation": "vertical", "arm1": mx, "arm2": u1, "conn": y_a}
	var river_band := Vector2i(u1 + 2, cx - 6)   # 19..21 or 20..21: clear of u1 and castle compound
	return {
		"castle": castle,
		"merge_cell": merge_cell,
		"camps": [
			{"id": "A" if as_camp_and_fortress else "K", "route": route_a},
			{"id": "K" if as_camp_and_fortress else "K2", "route": route_b},
		],
		"u_pocket": u_pocket,
		"u_bend": u_bend,
		"river_band": river_band,
		"bridge_y": y_b,
	}


static func _has_seal(seal_mods: Array, id: String) -> bool:
	for item in seal_mods:
		if str(item) == id:
			return true
	return false


static func _polyline(pts: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if pts.is_empty():
		return out
	var cur: Vector2i = pts[0]
	out.append(cur)
	for i in range(1, pts.size()):
		var nxt: Vector2i = pts[i]
		while cur != nxt:
			var step := Vector2i(signi(nxt.x - cur.x), signi(nxt.y - cur.y))
			assert(absi(step.x) + absi(step.y) == 1, "StripGen polyline must be orthogonal")
			cur += step
			out.append(cur)
	return out


# ------------------------------------------------------------------ meandering N-S river

## `meander` (generator 2, new maps since 10 Dec 2026): a bend every 4..7 rows instead of one or two, so the river winds
## like a stream instead of running as a straight canal. Saved maps keep generator 1 (no `gen` in their v3_map).
static func _build_river(bridge: Vector2i, road_set: Dictionary, blocked_set: Dictionary, u_pocket: Rect2i, canvas: int, rng: RandomNumberGenerator, meander := false) -> Array[Vector2i]:
	var passable := PackedByteArray()
	passable.resize(canvas * canvas)
	for y in range(canvas):
		for x in range(canvas):
			var c := Vector2i(x, y)
			if x < 2 or x >= canvas - 2:
				continue
			if road_set.has(c) or blocked_set.has(c) or u_pocket.has_point(c):
				continue
			var near_road := false
			for d in DIRS:
				if road_set.has(c + d):
					near_road = true
					break
			if near_road:
				continue
			passable[y * canvas + x] = 1

	var tunnel: Array[Vector2i] = [bridge + Vector2i(0, 1), bridge, bridge + Vector2i(0, -1)]
	var drift_sign := 1 if rng.randf() < 0.5 else -1
	var north := _river_leg(bridge + Vector2i(0, 2), canvas - 1, 1, passable, canvas, drift_sign, rng, meander)
	var south := _river_leg(bridge + Vector2i(0, -2), 0, -1, passable, canvas, -drift_sign, rng, meander)
	north.reverse()
	var full: Array[Vector2i] = []
	full.append_array(north)
	full.append_array(tunnel)
	full.append_array(south)
	return full


static func _river_leg(start: Vector2i, target_y: int, dy: int, passable: PackedByteArray, canvas: int, drift_sign: int, rng: RandomNumberGenerator, meander := false) -> Array[Vector2i]:
	# Monotone-Y walk with 1..2 gentle horizontal bends separated by >= 3 vertical rows.
	# Falls back to straight column steps whenever a bend is obstructed, guaranteeing induced degree-2 paths.
	var leg: Array[Vector2i] = [start]
	var cur := start
	var steps := absi(target_y - start.y)
	if steps == 0:
		return leg
	var bend_rows: Array[int] = []
	if steps >= 14:
		var r1 := rng.randi_range(3, maxi(3, steps / 3))
		var r2 := rng.randi_range(maxi(r1 + 5, steps / 2), maxi(r1 + 5, steps - 4))
		if r2 <= steps - 3:
			bend_rows = [r1, r2]
		else:
			bend_rows = [r1]
	elif steps >= 7:
		bend_rows = [rng.randi_range(2, steps - 3)]
	if meander and steps >= 7:
		bend_rows = []
		var r := rng.randi_range(2, 4)
		while r <= steps - 4:
			bend_rows.append(r)
			r += rng.randi_range(4, 7)

	var cur_dir := drift_sign
	var s := 0
	var b_idx := 0
	while s < steps:
		# Attempt a gentle horizontal shift on scheduled bend rows if safe for next >= 3 vertical steps.
		if b_idx < bend_rows.size() and s == bend_rows[b_idx] and s >= 2 and steps - s >= 3:
			b_idx += 1
			var try_dirs: Array[int] = [cur_dir, -cur_dir]
			for dir: int in try_dirs:
				var want_l := rng.randi_range(2, 3) if meander else rng.randi_range(2, 5)
				var best_l := 0
				for L in range(1, want_l + 1):
					var nx := cur.x + dir * L
					if nx < 3 or nx >= canvas - 3:
						break
					if passable[cur.y * canvas + nx] == 0:
						break
					# Verify vertical exit at nx stays clear for remaining steps (at least to target_y along straight fallback).
					var clear_to_end := true
					var py := cur.y + dy
					while (dy > 0 and py <= target_y) or (dy < 0 and py >= target_y):
						if passable[py * canvas + nx] == 0:
							clear_to_end = false
							break
						py += dy
					if clear_to_end:
						best_l = L
				if best_l >= 2:
					for k in range(1, best_l + 1):
						cur = Vector2i(cur.x + dir, cur.y)
						leg.append(cur)
					cur_dir = -dir if rng.randf() < 0.6 else dir
					break
		cur = Vector2i(cur.x, cur.y + dy)
		leg.append(cur)
		s += 1
	return leg


# ------------------------------------------------------------------ plateaus

static func _place_plateaus(strip_rect: Rect2i, u_bend: Dictionary, merge_cell: Vector2i, road_set: Dictionary,
		forbidden: Dictionary, blocked_set: Dictionary, camp_halo: Dictionary, plateaus: Array[Dictionary],
		raised: Dictionary, stairs: Dictionary, canvas: int, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var pcfg: Dictionary = cfg.terrain.plateaus
	var target_count := rng.randi_range(int(pcfg.count_min), int(pcfg.count_max))
	var w_min: int = int(pcfg.width_min)
	var w_max: int = int(pcfg.width_max)
	var h_min: int = int(pcfg.height_min)
	var h_max: int = int(pcfg.height_max)

	# 1. Guaranteed anchor plateau inside the U-bend pocket whose inner cell sees both parallel arms (range 5 on high ground).
	var anchor := _find_ubend_plateau(u_bend, forbidden, blocked_set, raised, stairs, canvas, w_min, w_max, h_min, h_max, rng)
	if not anchor.is_empty():
		_commit_plateau(anchor, plateaus, raised, stairs)
	elif merge_cell.x >= 0:
		# Conservative fallback: plateau 5..7 tiles from merge_cell.
		var fb := _find_merge_plateau(strip_rect, merge_cell, forbidden, blocked_set, raised, stairs, canvas, pcfg, rng)
		if not fb.is_empty():
			_commit_plateau(fb, plateaus, raised, stairs)

	# 2. Additional tactical plateaus (up to target_count) inside the strip near the road.
	var road_cells: Array[Vector2i] = []
	for c: Vector2i in _sorted_cells(road_set):
		road_cells.append(c)

	var sizes: Array[Vector2i] = []
	for ph in range(h_min, h_max + 1):
		for pw in range(w_min, w_max + 1):
			sizes.append(Vector2i(pw, ph))

	var bx0 := strip_rect.position.x + 1
	var by0 := strip_rect.position.y + 1
	var bx1 := strip_rect.end.x - 1
	var by1 := strip_rect.end.y - 1

	for _slot in range(plateaus.size(), target_count):
		var best: Dictionary = {}
		var best_score := -1e9
		for _attempt in range(180):
			var sz: Vector2i = sizes[rng.randi_range(0, sizes.size() - 1)]
			if bx1 - sz.x < bx0 or by1 - sz.y < by0:
				continue
			var pos := Vector2i(rng.randi_range(bx0, bx1 - sz.x), rng.randi_range(by0, by1 - sz.y))
			var rect := Rect2i(pos, sz)
			if not _strip_plateau_ok(rect, strip_rect, forbidden, blocked_set, camp_halo, raised, stairs):
				continue
			var opts := _strip_stairs_options(rect, strip_rect, forbidden, blocked_set, camp_halo, raised, stairs, canvas)
			if opts.is_empty():
				continue
			var min_rd := _rect_min_dist(rect, road_cells)
			# Prefer positions 2..5 tiles from the road so high-ground towers cover the path.
			var score := 10.0 - absf(min_rd - 3.0) * 2.0 + rng.randf() * 1.5
			if score > best_score:
				best_score = score
				var opt: Dictionary = opts[rng.randi_range(0, opts.size() - 1)]
				best = {"rect": rect, "stairs": opt.cell, "stairs_rot": opt.rot}
		if not best.is_empty():
			_commit_plateau(best, plateaus, raised, stairs)


static func _find_ubend_plateau(u_bend: Dictionary, forbidden: Dictionary, blocked_set: Dictionary,
		raised: Dictionary, stairs: Dictionary, canvas: int, w_min: int, w_max: int, h_min: int, h_max: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var pocket: Rect2i = u_bend.pocket
	var orient := str(u_bend.orientation)
	var arm1: int = int(u_bend.arm1)
	var arm2: int = int(u_bend.arm2)
	var cands: Array[Dictionary] = []

	for ph in range(h_min, mini(h_max, pocket.size.y) + 1):
		for pw in range(w_min, mini(w_max, pocket.size.x) + 1):
			for y in range(pocket.position.y, pocket.end.y - ph + 1):
				for x in range(pocket.position.x, pocket.end.x - pw + 1):
					var rect := Rect2i(x, y, pw, ph)
					if not MapGen._plateau_ok(rect, forbidden, blocked_set, raised, stairs, {}):
						continue
					# Require at least one cell inside rect that sees BOTH parallel U-bend arms with range 5 (plateau tower).
					var sees_both := false
					for c: Vector2i in MapGen._rect_cells(rect):
						var coord := c.x if orient == "vertical" else c.y
						if absi(coord - arm1) <= 5 and absi(coord - arm2) <= 5:
							sees_both = true
							break
					if not sees_both:
						continue
					var opts := MapGen._stairs_options(rect, forbidden, blocked_set, raised, stairs, canvas, canvas)
					opts = opts.filter(func(o: Dictionary) -> bool:
						return pocket.has_point(o.cell) and not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))
					if opts.is_empty():
						continue
					var center := Vector2(rect.position) + Vector2(rect.size) * 0.5
					var pcenter := Vector2(pocket.position) + Vector2(pocket.size) * 0.5
					var score := float(pw * ph) * 0.6 - center.distance_to(pcenter) * 0.8 + rng.randf() * 0.75
					cands.append({"rect": rect, "opts": opts, "score": score})

	if cands.is_empty():
		return {}
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.score) > float(b.score))
	var pick_idx := rng.randi_range(0, mini(3, cands.size() - 1))
	var chosen: Dictionary = cands[pick_idx]
	var opt: Dictionary = chosen.opts[rng.randi_range(0, chosen.opts.size() - 1)]
	return {"rect": chosen.rect, "stairs": opt.cell, "stairs_rot": opt.rot}


static func _find_merge_plateau(strip_rect: Rect2i, merge_cell: Vector2i, forbidden: Dictionary, blocked_set: Dictionary,
		raised: Dictionary, stairs: Dictionary, canvas: int, pcfg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var d_min: float = float(pcfg.merge_anchor_dist_min)
	var d_max: float = float(pcfg.merge_anchor_dist_max)
	for ph in range(int(pcfg.height_min), int(pcfg.height_max) + 1):
		for pw in range(int(pcfg.width_min), int(pcfg.width_max) + 1):
			for y in range(strip_rect.position.y + 1, strip_rect.end.y - ph):
				for x in range(strip_rect.position.x + 1, strip_rect.end.x - pw):
					var rect := Rect2i(x, y, pw, ph)
					if not MapGen._plateau_ok(rect, forbidden, blocked_set, raised, stairs, {}):
						continue
					var center := Vector2(rect.position) + Vector2(rect.size) * 0.5
					var d := center.distance_to(Vector2(merge_cell))
					if d < d_min or d > d_max:
						continue
					var opts := MapGen._stairs_options(rect, forbidden, blocked_set, raised, stairs, canvas, canvas)
					opts = opts.filter(func(o: Dictionary) -> bool:
						return strip_rect.has_point(o.cell) and not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))
					if not opts.is_empty():
						var opt: Dictionary = opts[rng.randi_range(0, opts.size() - 1)]
						return {"rect": rect, "stairs": opt.cell, "stairs_rot": opt.rot}
	return {}


static func _strip_plateau_ok(rect: Rect2i, strip_rect: Rect2i, forbidden: Dictionary, blocked_set: Dictionary,
		camp_halo: Dictionary, raised: Dictionary, stairs: Dictionary) -> bool:
	if not strip_rect.encloses(rect):
		return false
	for c: Vector2i in MapGen._rect_cells(rect):
		if camp_halo.has(c):
			return false
	return MapGen._plateau_ok(rect, forbidden, blocked_set, raised, stairs, {})


static func _strip_stairs_options(rect: Rect2i, strip_rect: Rect2i, forbidden: Dictionary, blocked_set: Dictionary,
		camp_halo: Dictionary, raised: Dictionary, stairs: Dictionary, canvas: int) -> Array[Dictionary]:
	var opts := MapGen._stairs_options(rect, forbidden, blocked_set, raised, stairs, canvas, canvas)
	return opts.filter(func(o: Dictionary) -> bool:
		return strip_rect.has_point(o.cell) and not camp_halo.has(o.cell) and not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))


static func _commit_plateau(entry: Dictionary, plateaus: Array[Dictionary], raised: Dictionary, stairs: Dictionary) -> void:
	var rect: Rect2i = entry.rect
	var cells := MapGen._rect_cells(rect)
	plateaus.append({
		"rect": rect,
		"cells": cells,
		"stairs": entry.stairs,
		"stairs_rot": int(entry.stairs_rot),
	})
	for c: Vector2i in cells:
		raised[c] = 1
	stairs[entry.stairs] = int(entry.stairs_rot)   # still reserved (placement unchanged); no stair tile is laid (below)


# ------------------------------------------------------------------ outer mountains & forests

static func _place_outer_mountains(strip_rect: Rect2i, hazards: Dictionary, blocked_set: Dictionary,
		raised: Dictionary, stairs: Dictionary, mountains: Array[Vector2i], mountain_set: Dictionary,
		canvas: int, cfg: Dictionary, rng: RandomNumberGenerator, limit := Rect2i()) -> void:
	var mcfg: Dictionary = cfg.terrain.mountains
	var target := rng.randi_range(int(mcfg.outer_clusters_min), int(mcfg.outer_clusters_max))
	var c_min: int = int(mcfg.cluster_size_min)
	var c_max: int = int(mcfg.cluster_size_max)
	var clusters := 0
	for _try in range(400):
		if clusters >= target:
			break
		var start := Vector2i(rng.randi_range(0, canvas - 1), rng.randi_range(0, canvas - 1))
		if limit.has_area() and not limit.has_point(start):
			continue
		if not _outer_mountain_ok(start, strip_rect, hazards, blocked_set, raised, stairs, mountain_set, canvas):
			continue
		var cluster: Array[Vector2i] = [start]
		var goal := rng.randi_range(c_min, c_max)
		for _grow in range(20):
			if cluster.size() >= goal:
				break
			var nxt := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if nxt not in cluster and (not limit.has_area() or limit.has_point(nxt)) and _outer_mountain_ok(nxt, strip_rect, hazards, blocked_set, raised, stairs, mountain_set, canvas):
				cluster.append(nxt)
		if cluster.size() >= c_min:
			mountains.append_array(cluster)
			mountain_set.merge(MapGen._cell_set(cluster))
			clusters += 1


static func _outer_mountain_ok(c: Vector2i, strip_rect: Rect2i, hazards: Dictionary, blocked_set: Dictionary,
		raised: Dictionary, stairs: Dictionary, old: Dictionary, canvas: int) -> bool:
	if not MapGen._inside(c, canvas, canvas) or strip_rect.has_point(c):
		return false
	return not MapGen._near(c, hazards, 2) and not blocked_set.has(c) and not raised.has(c) and not stairs.has(c) and not MapGen._near(c, old, 1)


static func _place_forests(strip_rect: Rect2i, tiles: Array[Dictionary], apron_tiles: Array[Dictionary],
		hazards: Dictionary, blocked_set: Dictionary, raised: Dictionary, stairs: Dictionary, camp_halo: Dictionary,
		mountain_set: Dictionary, lookup: Dictionary, props: Array[Dictionary], apron_props: Array[Dictionary],
		reserved: Dictionary, large: Dictionary, forest_set: Dictionary, canvas: int, apron: int,
		seed_value: int, cfg: Dictionary, rng: RandomNumberGenerator, allow_inner_groves: bool = true,
		biome_decor: Dictionary = {}, frame := Rect2i()) -> void:
	var fcfg: Dictionary = cfg.terrain.forest
	var outer_density: float = float(fcfg.outer_density)
	var apron_density: float = float(fcfg.apron_density)

	var outer_cands: Array[Dictionary] = []
	var apron_cands: Array[Dictionary] = []
	var inner_open: Dictionary = {}

	for tile: Dictionary in tiles + apron_tiles:
		var c: Vector2i = tile.cell
		if hazards.has(c) or blocked_set.has(c) or mountain_set.has(c) or raised.has(c) or stairs.has(c):
			continue
		if MapGen._near(c, hazards, 1):
			continue
		var inside_canvas := MapGen._inside(c, canvas, canvas)
		if frame.has_area() and not frame.has_point(c):
			continue
		if not inside_canvas:
			var sc := 0.65 * MapGen.patch_value(seed_value + 131, c, 8.0) + 0.35 * MapGen.patch_value(seed_value + 257, c, 3.5)
			apron_cands.append({"cell": c, "score": sc})
		elif not strip_rect.has_point(c):
			var sc := 0.62 * MapGen.patch_value(seed_value + 101, c, 8.5) + 0.38 * MapGen.patch_value(seed_value + 211, c, 3.5)
			outer_cands.append({"cell": c, "score": sc})
		else:
			# Inside strip: keep camps and plateau stairs clear.
			if not camp_halo.has(c) and not MapGen._near(c, raised, 1) and not MapGen._near(c, stairs, 1) and not MapGen._near(c, blocked_set, 1):
				inner_open[c] = true

	MapGen._rank(outer_cands, canvas + apron * 2)
	MapGen._rank(apron_cands, canvas + apron * 2)

	var woods: Dictionary = {}
	var outer_take := roundi(outer_cands.size() * outer_density)
	for i in range(outer_take):
		var c: Vector2i = outer_cands[i].cell
		if i > roundi(outer_take * 0.85) and posmod(hash([seed_value, c.x, c.y, 73]), 100) < 22:
			continue
		woods[c] = true
	var apron_take := roundi(apron_cands.size() * apron_density)
	for i in range(apron_take):
		var c: Vector2i = apron_cands[i].cell
		if posmod(hash([seed_value, c.x, c.y, 31]), 100) >= 10:
			woods[c] = true

	# Add a few organic groves along the edges of the playable strip (for natural framing + forest_edge),
	# plus groves flanking the roads inside the strip (user, 10 Dec: bare straight road runs with empty
	# ground beside them — trees/elevations belong there so the road reads as going somewhere).
	if allow_inner_groves:
		var inner_edge: Array[Vector2i] = []
		for c: Vector2i in _sorted_cells(inner_open):
			if c.x == strip_rect.position.x or c.x == strip_rect.end.x - 1 or c.y == strip_rect.position.y or c.y == strip_rect.end.y - 1:
				inner_edge.append(c)
		for c: Vector2i in _sorted_cells(inner_open):
			if MapGen._near(c, hazards, 2):
				inner_edge.append(c)
		_shuffle_cells(inner_edge, rng)
		var grove_target := rng.randi_range(int(fcfg.inner_grove_min), int(fcfg.inner_grove_max)) + rng.randi_range(2, 4)
		if frame.has_area():                 # gen 3: the decor budget of the unseen outer forest goes to the strip
			grove_target += int(cfg.terrain.get("gen3", {}).get("extra_groves", 3))
		var g_min: int = int(fcfg.inner_grove_size_min)
		var g_max: int = int(fcfg.inner_grove_size_max)
		var groves_placed := 0
		var inner_trees: Dictionary = {}
		for start: Vector2i in inner_edge:
			if groves_placed >= grove_target:
				break
			if _touches_any(start, inner_trees, 2):
				continue
			var want := rng.randi_range(g_min, g_max)
			var grove: Array[Vector2i] = [start]
			for _grow in range(want * 4):
				if grove.size() >= want:
					break
				var nxt := grove[rng.randi_range(0, grove.size() - 1)] + DIRS[rng.randi_range(0, 3)]
				if inner_open.has(nxt) and nxt not in grove and not _touches_any(nxt, inner_trees, 2):
					grove.append(nxt)
			if grove.size() >= g_min:
				for gc: Vector2i in grove:
					woods[gc] = true
					inner_trees[gc] = true
				groves_placed += 1

	var depths := MapGen.forest_depths(woods)
	for c: Vector2i in _sorted_cells(woods):
		var d: int = int(depths[c])
		# Occasional small meadow glades deep in the outer forest.
		if not strip_rect.has_point(c) and d >= 4 and MapGen.patch_value(seed_value + 307, c, 3.0) > 0.84:
			continue
		var tier: int
		if d >= 3:
			tier = 3 if rng.randf() < 0.72 else 2
		elif d == 2:
			tier = 2 if rng.randf() < 0.65 else (3 if rng.randf() < 0.5 else 1)
		else:
			tier = 1 if rng.randf() < 0.72 else 2
		var output: Array[Dictionary] = props if MapGen._inside(c, canvas, canvas) else apron_props
		var before := output.size()
		if biome_decor.is_empty():
			MapGen._forest(c, tier, int(lookup[c].level), output, reserved, rng)
		else:
			var key := "trees_small" if tier == 1 else ("trees_medium" if tier == 2 else "trees_big")
			var pool: Array = biome_decor.get(key, [])
			var variants: Array = biome_decor.get("tree_variants", [""])
			if not pool.is_empty():
				var tid := str(pool[rng.randi_range(0, pool.size() - 1)]) + str(variants[rng.randi_range(0, variants.size() - 1)])
				_place_biome_prop(c, tid, true, int(lookup[c].level), output, reserved, rng, 0, biome_decor)
		if output.size() > before:
			output[-1]["scale"] = snappedf(rng.randf_range(0.88, 1.12), 0.01)
			large[c] = true
			forest_set[c] = true


## Gen 3 (user, 10 Dec evening: "the lower camp's road climbs, joins the other camp's road and comes back down — put
## forest, elevation, rocks there to explain why it does not go straight"): every U in a camp route (a leg, a run,
## a leg back the other way) gets a barrier across its open mouth, i.e. on the straight line the road would have
## taken, from one row inside the mouth out to the strip edge. Forest, or a rock spur with trees around it.
static func _place_detour_barriers(camps: Array[Dictionary], strip_rect: Rect2i, hazards: Dictionary,
		blocked_set: Dictionary, raised: Dictionary, stairs: Dictionary, camp_halo: Dictionary, lookup: Dictionary,
		props: Array[Dictionary], reserved: Dictionary, large: Dictionary, forest_set: Dictionary, cfg: Dictionary,
		rng: RandomNumberGenerator, biome_decor: Dictionary) -> void:
	var bcfg: Dictionary = cfg.terrain.get("gen3", {})
	var inside: int = int(bcfg.get("barrier_inside", 1))
	var depth: int = int(bcfg.get("barrier_depth", 3))       # rows from the mouth outward (to the strip edge if it is that close)
	var rock_share: float = float(bcfg.get("barrier_rock_share", 0.45))
	var seen: Dictionary = {}
	for camp: Dictionary in camps:
		var pts := _corners(camp.route)
		for i in range(pts.size() - 3):
			var a: Vector2i = pts[i]
			var b: Vector2i = pts[i + 1]
			var c: Vector2i = pts[i + 2]
			var d: Vector2i = pts[i + 3]
			var d1 := (b - a).sign()
			var d2 := (c - b).sign()
			var d3 := (d - c).sign()
			if d1 != -d3 or d1.x * d2.x + d1.y * d2.y != 0:
				continue
			var vertical := d1.x == 0                     # legs run along y; the mouth is a row
			var la := absi((b - a).y if vertical else (b - a).x)
			var ld := absi((d - c).y if vertical else (d - c).x)
			var mouth_end := a if la <= ld else d          # the shorter leg's open end
			var mouth := mouth_end.y if vertical else mouth_end.x
			var out := -(d1.y if vertical else d1.x)       # away from the U's base
			var lo := (mini(a.x, c.x) if vertical else mini(a.y, c.y)) + 1
			var hi := (maxi(a.x, c.x) if vertical else maxi(a.y, c.y)) - 1
			var key := [vertical, mouth, lo, hi]
			if hi - lo < 2 or seen.has(key):
				continue
			seen[key] = true
			# a long mouth gets a barrier across its middle only (the ends stay open ground for towers)
			var span := hi - lo + 1
			var keep := clampi(roundi(span * float(bcfg.get("barrier_span", 0.7))), mini(span, 6), int(bcfg.get("barrier_max", 12)))
			lo += (span - keep) / 2
			hi = lo + keep - 1
			var edge := (strip_rect.end.y - 1 if out > 0 else strip_rect.position.y) if vertical else (strip_rect.end.x - 1 if out > 0 else strip_rect.position.x)
			if (edge - mouth) * out > depth + 2:
				edge = mouth + out * (depth - 1)        # far from the edge: a band, not a wall across the whole strip
			var cells: Dictionary = {}
			var k := mouth - out * inside
			while (k - edge) * out <= 0:
				for t in range(lo, hi + 1):
					var cell := Vector2i(t, k) if vertical else Vector2i(k, t)
					if not strip_rect.has_point(cell) or hazards.has(cell) or MapGen._near(cell, hazards, 1) or blocked_set.has(cell) \
							or raised.has(cell) or MapGen._near(cell, stairs, 1) or camp_halo.has(cell) or large.has(cell):
						continue
					cells[cell] = true
				if k == edge:
					break
				k += out
			if cells.is_empty():
				continue
			var rocky := rng.randf() < rock_share
			var mid := (lo + hi) * 0.5
			var half := maxf(1.0, (hi - lo) * 0.12)
			var depths := MapGen.forest_depths(cells)
			for cell: Vector2i in _sorted_cells(cells):
				var t := cell.x if vertical else cell.y
				var row := cell.y if vertical else cell.x
				var lvl := int(lookup[cell].level) if lookup.has(cell) else 0
				var before := props.size()
				# rock spur: the middle of the mouth line (and outward), the U's "reason"
				if rocky and absf(t - mid) <= half and (row - mouth) * out >= 0 and (row - mouth) * out <= 1:
					if biome_decor.is_empty():
						MapGen._place(cell, MapGen.ROCKS[rng.randi_range(0, 3)], true, lvl, props, reserved, rng)
					else:
						var r_ids: Array = biome_decor.get("rocks", [])
						if not r_ids.is_empty():
							_place_biome_prop(cell, str(r_ids[rng.randi_range(0, r_ids.size() - 1)]), true, lvl, props, reserved, rng, 0, biome_decor)
					if props.size() > before:
						props[-1]["scale"] = snappedf(rng.randf_range(0.95, 1.15), 0.01)
						large[cell] = true
					continue
				var tier := clampi(int(depths.get(cell, 1)), 1, 3)
				if biome_decor.is_empty():
					MapGen._forest(cell, tier, lvl, props, reserved, rng)
				else:
					var pool: Array = biome_decor.get("trees_small" if tier == 1 else ("trees_medium" if tier == 2 else "trees_big"), [])
					var variants: Array = biome_decor.get("tree_variants", [""])
					if not pool.is_empty():
						_place_biome_prop(cell, str(pool[rng.randi_range(0, pool.size() - 1)]) + str(variants[rng.randi_range(0, variants.size() - 1)]), true, lvl, props, reserved, rng, 0, biome_decor)
				if props.size() > before:
					props[-1]["scale"] = snappedf(rng.randf_range(0.9, 1.12), 0.01)
					large[cell] = true
					forest_set[cell] = true


## Turning points of an orthogonal cell route (first and last cell included).
static func _corners(route: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if route.is_empty():
		return out
	out.append(route[0])
	for i in range(1, route.size() - 1):
		var d_in: Vector2i = route[i] - route[i - 1]
		var d_out: Vector2i = route[i + 1] - route[i]
		if d_in != d_out:
			out.append(route[i])
	if route.size() > 1:
		out.append(route[-1])
	return out


static func _biome_footprint(id: String, rot: int, biome_decor: Dictionary) -> Vector2i:
	var base := id.trim_suffix("_warm").trim_suffix("_cool")
	var fps: Dictionary = biome_decor.get("footprints", {})
	var foot := Vector2i(16, 16)
	if fps.has(base):
		var pair: Array = fps[base]
		foot = Vector2i(int(pair[0]), int(pair[1]))
	elif MapGen.FOOTPRINTS.has(base):
		foot = MapGen.FOOTPRINTS[base]
	return foot if posmod(rot, 2) == 0 else Vector2i(foot.y, foot.x)


static func _place_biome_prop(cell: Vector2i, id: String, large: bool, level: int, output: Array[Dictionary],
		reserved: Dictionary, rng: RandomNumberGenerator, water: int, biome_decor: Dictionary) -> bool:
	if reserved.has(cell):
		return false
	var rot := rng.randi_range(0, 3)
	var foot := _biome_footprint(id, rot, biome_decor)
	var anchor := (Vector2i(50, 50) - foot) / 2
	if water != 0:
		var low_bank := rng.randf() < 0.5
		if water == MapGen.E | MapGen.W:
			anchor.y = (12 - foot.y) / 2 + (0 if low_bank else 38)
		else:
			anchor.x = (12 - foot.x) / 2 + (0 if low_bank else 38)
	var prop := {"cell": cell, "id": id, "rot": rot, "anchor": anchor, "foot": foot, "level": level, "large": large}
	output.append(prop)
	reserved[cell] = [Rect2i(anchor, foot).grow(2)]
	return true


static func _decorate_biome_map(props: Array[Dictionary], apron_props: Array[Dictionary], seed: int,
		blocked: Dictionary, biome_decor: Dictionary) -> void:
	var large := {}
	for p in props + apron_props:
		if p.large: large[p.cell] = true
	var reeds_id := str(biome_decor.get("reeds", "deco_reeds"))
	var companions: Array = []
	for item in biome_decor.get("tiny", []):
		companions.append(str(item))
	for item in biome_decor.get("small", []):
		companions.append(str(item))
	if companions.is_empty():
		return
	for output in [props, apron_props]:
		for i in range(output.size() - 1, -1, -1):
			if not output[i].large and blocked.has(output[i].cell):
				output.remove_at(i)
		for i in range(output.size() - 1, -1, -1):
			var q: Dictionary = output[i]
			if q.large or str(q.id) == reeds_id: continue
			var pv := MapGen.patch_value(seed, q.cell)
			if pv < 0.45:
				output.remove_at(i)
		var heads: Array[Dictionary] = []
		for p in output:
			if not p.large and str(p.id) != reeds_id:
				heads.append(p)
		var budget := floori(heads.size() * MapGen.DECOR_EXTRA_RATIO)
		for head in heads:
			var cell: Vector2i = head.cell
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([seed, cell.x, cell.y, 7717])
			var lo := Vector2(4, 4)
			var hi := Vector2(46, 46)
			if large.has(cell + Vector2i(-1, 0)): lo.x = 14
			if large.has(cell + Vector2i(1, 0)): hi.x = 36
			if large.has(cell + Vector2i(0, -1)): lo.y = 14
			if large.has(cell + Vector2i(0, 1)): hi.y = 36
			var patch := clampf((MapGen.patch_value(seed, cell) - 0.45) / 0.3, 0.0, 1.0) * 1.4
			var extras := mini(budget, rng.randi_range(1, MapGen.DECOR_MAX_PER_CELL - 1)) if rng.randf() < lerpf(0.08, 0.38, patch) else 0
			var centre := Vector2(rng.randf_range(lo.x + 8, hi.x - 8), rng.randf_range(lo.y + 8, hi.y - 8))
			var placed := []
			var added := 0
			for i in range(1 + extras):
				var p: Dictionary = head if i == 0 else {"cell": cell, "id": str(companions[rng.randi_range(0, companions.size() - 1)]),
					"rot": 0, "level": head.level, "large": false}
				var foot := _biome_footprint(str(p.id), 0, biome_decor)
				var sc := rng.randf_range(0.6, 0.8) if i == 0 else rng.randf_range(0.45, 0.65)
				var unscaled_radius := Vector2(foot).length() * 0.5 + 1.0
				sc = minf(sc, (minf(hi.x - lo.x, hi.y - lo.y) * 0.5 - 0.5) / unscaled_radius)
				var radius := unscaled_radius * sc
				for _attempt in 12:
					var at := centre if i == 0 else centre + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0))
					at = at.clamp(lo + Vector2.ONE * radius, hi - Vector2.ONE * radius)
					var clear := true
					for q in placed:
						if at.distance_to(q[0]) < radius + q[1] + MapGen.DECOR_GAP:
							clear = false
							break
					if not clear: continue
					p.foot = foot
					p.anchor = Vector2i((at - Vector2(foot) * 0.5).round())
					p.center = at
					p.yaw = float(int(rng.randf() * 4.0) % 4) * PI * 0.5
					p.scale = sc
					placed.append([at, radius])
					if i > 0:
						p.companion = true
						output.append(p)
						added += 1
					break
			budget -= added


# ------------------------------------------------------------------ crystal ridge & map elements

static func _place_crystal_ridge(strip_rect: Rect2i, buildable_set: Dictionary, road_set: Dictionary,
		river_set: Dictionary, raised: Dictionary, stairs: Dictionary, blocked_set: Dictionary, camp_halo: Dictionary,
		props: Array[Dictionary], reserved: Dictionary, large: Dictionary, cfg: Dictionary,
		rng: RandomNumberGenerator) -> Array[Vector2i]:
	var ccfg: Dictionary = cfg.terrain.crystal_ridge
	if rng.randf() >= float(ccfg.chance):
		return []
	var road_cells: Array[Vector2i] = []
	for rc: Vector2i in _sorted_cells(road_set):
		road_cells.append(rc)

	var flat_open: Dictionary = {}
	for c: Vector2i in _sorted_cells(buildable_set):
		if river_set.has(c) or raised.has(c) or stairs.has(c) or blocked_set.has(c) or camp_halo.has(c) or large.has(c):
			continue
		if not strip_rect.has_point(c):
			continue
		var rd := _point_min_dist(c, road_cells)
		if rd >= 1.9 and rd <= 4.6:
			flat_open[c] = true

	var starts: Array[Vector2i] = []
	for c: Vector2i in _sorted_cells(flat_open):
		starts.append(c)
	_shuffle_cells(starts, rng)
	var want := rng.randi_range(int(ccfg.cells_min), int(ccfg.cells_max))
	for start: Vector2i in starts:
		var cluster: Array[Vector2i] = [start]
		for _grow in range(16):
			if cluster.size() >= want:
				break
			var nxt := cluster[rng.randi_range(0, cluster.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if flat_open.has(nxt) and nxt not in cluster:
				cluster.append(nxt)
		if cluster.size() < int(ccfg.cells_min):
			continue
		# Ensure at least 2 adjacent buildable cells remain around the ridge.
		var adj_ok := 0
		var cset := MapGen._cell_set(cluster)
		for cc: Vector2i in cluster:
			for d in DIRS:
				var nb := cc + d
				if buildable_set.has(nb) and not cset.has(nb):
					adj_ok += 1
		if adj_ok < 2:
			continue
		cluster.sort_custom(_cell_less)
		var models: Array = ccfg.get("models", CRYSTAL_PROPS)
		if models.is_empty():
			models = CRYSTAL_PROPS
		var start_idx := rng.randi_range(0, models.size() - 1)
		for i in range(cluster.size()):
			var cc: Vector2i = cluster[i]
			var prop_id := str(models[(start_idx + i) % models.size()])
			_place_v3_prop(cc, prop_id, rng.randi_range(0, 3), props, reserved)
			large[cc] = true
			buildable_set.erase(cc)
		return cluster
	return []


static func _place_v3_prop(cell: Vector2i, id: String, rot: int, props: Array[Dictionary], reserved: Dictionary, center_override: Variant = null) -> void:
	var r := posmod(rot, 4)
	var base_foot: Vector2i = V3_PROP_FOOTPRINTS.get(id, Vector2i(48, 48))
	var foot := base_foot if r % 2 == 0 else Vector2i(base_foot.y, base_foot.x)
	var anchor := (Vector2i(50, 50) - foot) / 2
	var prop := {"cell": cell, "id": id, "rot": r, "anchor": anchor, "foot": foot, "level": 0, "large": true}
	if center_override is Vector2:
		prop["center"] = center_override
	props.append(prop)
	reserved[cell] = [Rect2i(anchor, foot).grow(2)]


static func _place_element_props(elements: Array[Dictionary], road_set: Dictionary, props: Array[Dictionary],
		reserved: Dictionary, cfg: Dictionary, rng: RandomNumberGenerator) -> void:
	var types_cfg: Dictionary = cfg.get("elements", {}).get("types", {})
	for elem: Dictionary in elements:
		var etype := str(elem.get("type", ""))
		var spec: Dictionary = types_cfg.get(etype, {})
		var cells: Array = elem.get("cells", [])
		if etype == "gate":
			var prop_id := str(spec.get("model", "v3_gate_closed"))
			for ec: Vector2i in cells:
				var dir := Vector2i(1, 0)
				var rot := 0
				for pair in [[Vector2i(1, 0), 0], [Vector2i(0, 1), 1], [Vector2i(-1, 0), 2], [Vector2i(0, -1), 3]]:
					if road_set.has(ec + pair[0]):
						dir = pair[0]
						rot = int(pair[1])
						break
				# Gate model is 48 vox along +X (posts at x=4..12, beam tip at x=48); center offset +26 vox puts the
				# posts on the gate tile (x=31..39) and extends the closed beam 25 vox over the adjacent road tile.
				var center := Vector2(25.0, 25.0) + Vector2(dir) * 26.0
				_place_v3_prop(ec, prop_id, rot, props, reserved, center)
		elif spec.has("models") and spec.models is Array and not (spec.models as Array).is_empty():
			var models: Array = spec.models
			for i in range(cells.size()):
				_place_v3_prop(cells[i], str(models[i % models.size()]), rng.randi_range(0, 3), props, reserved)
		else:
			var prop_id := str(spec.get("model", "v3_" + etype))
			for ec: Vector2i in cells:
				_place_v3_prop(ec, prop_id, rng.randi_range(0, 3), props, reserved)


static func _place_ash_ground(path: Array, river: Dictionary, props: Array[Dictionary],
		reserved: Dictionary, spec: Dictionary, seed_value: int) -> Array[Vector2i]:
	var size := int(spec.cells)
	var starts: Array[int] = []
	for start in range(1, path.size() - size - 3):
		var clear := true
		for i in range(start, start + size):
			var from_castle: Vector2i = path[i] - path.back()
			if river.has(path[i]) or reserved.has(path[i]) or maxi(absi(from_castle.x), absi(from_castle.y)) <= 3:
				clear = false
				break
		if clear: starts.append(start)
	var cells: Array[Vector2i] = []
	if starts.is_empty(): return cells
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "ash_ground"])
	var start := starts[rng.randi_range(0, starts.size() - 1)]
	var decor: Dictionary = RunV3.biome_def("volcanic").get("decor", {})
	for i in size:
		var cell: Vector2i = path[start + i]
		cells.append(cell)
		if _place_biome_prop(cell, str(spec.models[i % spec.models.size()]), false, 0, props, reserved, rng, 0, decor):
			props[-1]["ash_ground"] = true
	return cells


static func _place_elements(kind: String, v3_req: Dictionary, strip_rect: Rect2i, buildable_set: Dictionary,
		road_set: Dictionary, river_set: Dictionary, water_buildable: Array[Vector2i], raised: Dictionary,
		stairs: Dictionary, blocked_set: Dictionary, camp_halo: Dictionary, large: Dictionary,
		cfg: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var ecfg: Dictionary = cfg.elements
	var types_cfg: Dictionary = ecfg.types
	var all_types: Array[String] = []
	for k in types_cfg:
		if str(k) != "ash_ground": # Road elements are placed separately; keep the legacy pool and RNG intact.
			all_types.append(str(k))
	all_types.sort()

	var open_types: Array[String] = []
	if v3_req.has("elements_open") and v3_req.elements_open is Array:
		var allowed := {}
		for item in v3_req.elements_open:
			allowed[str(item)] = true
		for t: String in all_types:
			if allowed.has(t):
				open_types.append(t)
	else:
		open_types = all_types.duplicate()

	if open_types.is_empty():
		return []

	var range_arr: Array = ecfg.count[kind]
	var want_count := rng.randi_range(int(range_arr[0]), int(range_arr[1]))
	want_count = mini(want_count, open_types.size())
	if want_count <= 0:
		return []

	# Shuffle open types deterministically; never two of the same type on one map.
	var pool: Array[String] = open_types.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var road_cells: Array[Vector2i] = []
	for rc: Vector2i in _sorted_cells(road_set):
		road_cells.append(rc)

	var min_spacing: int = int(ecfg.get("min_spacing", 2))
	var placed_cells: Dictionary = {}
	var elements: Array[Dictionary] = []

	for etype: String in pool:
		if elements.size() >= want_count:
			break
		var spec: Dictionary = types_cfg[etype]
		var cells := _find_element_cells(etype, spec, strip_rect, buildable_set, road_set, road_cells, river_set, water_buildable, raised, stairs, blocked_set, camp_halo, large, placed_cells, min_spacing, rng)
		if cells.is_empty():
			continue
		cells.sort_custom(_cell_less)
		var build_on := bool(spec.get("build_on", false))
		for c: Vector2i in cells:
			placed_cells[c] = true
			if not build_on:
				buildable_set.erase(c)
		elements.append({"type": etype, "cells": cells})

	var extra_mc := int(v3_req.get("extra_mana_crystals", 0))
	if extra_mc > 0 and types_cfg.has("mana_crystal"):
		var mc_rng := RandomNumberGenerator.new()
		mc_rng.seed = hash([int(v3_req.get("index", 1)), elements.size(), "v3_extra_mc"])
		for _ei in extra_mc:
			var mcells := _find_element_cells("mana_crystal", types_cfg["mana_crystal"], strip_rect, buildable_set, road_set, road_cells, river_set, water_buildable, raised, stairs, blocked_set, camp_halo, large, placed_cells, min_spacing, mc_rng)
			if mcells.is_empty():
				break
			mcells.sort_custom(_cell_less)
			for c: Vector2i in mcells:
				placed_cells[c] = true
				if not bool(types_cfg["mana_crystal"].get("build_on", false)):
					buildable_set.erase(c)
			elements.append({"type": "mana_crystal", "cells": mcells})

	return elements


static func _find_element_cells(etype: String, spec: Dictionary, strip_rect: Rect2i, buildable_set: Dictionary,
		road_set: Dictionary, road_cells: Array[Vector2i], river_set: Dictionary, water_buildable: Array[Vector2i],
		raised: Dictionary, stairs: Dictionary, blocked_set: Dictionary, camp_halo: Dictionary, large: Dictionary,
		placed_cells: Dictionary, min_spacing: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var cell_count: int = int(spec.get("cells", 1))
	var r_min: float = float(spec.get("road_dist_min", 1))
	var r_max: float = float(spec.get("road_dist_max", 4))
	var min_adj: int = int(spec.get("min_adj_buildable", 1))
	var water_max: float = float(spec.get("water_dist_max", 0))

	var eligible: Dictionary = {}
	for c: Vector2i in _sorted_cells(buildable_set):
		if not strip_rect.has_point(c):
			continue
		if road_set.has(c) or river_set.has(c) or raised.has(c) or stairs.has(c) or blocked_set.has(c) or camp_halo.has(c) or large.has(c):
			continue
		if _touches_any(c, placed_cells, min_spacing) or placed_cells.has(c):
			continue
		eligible[c] = true

	var cands: Array[Vector2i] = []
	var fallback_cands: Array[Vector2i] = []

	for c: Vector2i in _sorted_cells(eligible):
		var adj_b := 0
		for d in DIRS:
			if buildable_set.has(c + d):
				adj_b += 1
		if adj_b < min_adj:
			continue
		if etype == "gate":
			# Gate sits orthogonally adjacent to a road cell (never on the road).
			var touches_road := false
			for d in DIRS:
				if road_set.has(c + d):
					touches_road = true
					break
			if touches_road:
				cands.append(c)
			continue
		var rd := _point_min_dist(c, road_cells)
		if rd < r_min - 0.01 or rd > r_max + 0.01:
			continue
		if water_max > 0.0 and not water_buildable.is_empty():
			var wd := _point_min_dist(c, water_buildable)
			if wd <= water_max + 0.01:
				cands.append(c)
			else:
				fallback_cands.append(c)
		else:
			cands.append(c)

	if cands.is_empty():
		cands = fallback_cands
	if cands.is_empty():
		return []

	_shuffle_cells(cands, rng)
	if cell_count == 1:
		return [cands[0]]

	# Multi-cell element (old_foundation: 3 connected flat buildable cells).
	for start: Vector2i in cands:
		var group: Array[Vector2i] = [start]
		for _grow in range(18):
			if group.size() >= cell_count:
				break
			var nxt := group[rng.randi_range(0, group.size() - 1)] + DIRS[rng.randi_range(0, 3)]
			if eligible.has(nxt) and nxt not in group:
				group.append(nxt)
		if group.size() == cell_count:
			return group
	return []


# ------------------------------------------------------------------ small helpers

static func _sorted_cells(dict: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in dict:
		out.append(k)
	out.sort_custom(_cell_less)
	return out


static func _cell_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y if a.y != b.y else a.x < b.x


static func _shuffle_cells(arr: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _touches_any(c: Vector2i, cells: Dictionary, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if (dx != 0 or dy != 0) and cells.has(c + Vector2i(dx, dy)):
				return true
	return false


static func _point_min_dist(c: Vector2i, targets: Array[Vector2i]) -> float:
	var best := 1e9
	for t: Vector2i in targets:
		var d2 := float((c - t).length_squared())
		if d2 < best:
			best = d2
	return sqrt(best)


static func _rect_min_dist(rect: Rect2i, targets: Array[Vector2i]) -> float:
	var best := 1e9
	for c: Vector2i in MapGen._rect_cells(rect):
		for t: Vector2i in targets:
			var d2 := float((c - t).length_squared())
			if d2 < best:
				best = d2
	return sqrt(best)
