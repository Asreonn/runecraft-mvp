extends SceneTree
## Independent validator for Run v3 strip maps (scripts/world/strip_gen.gd).
## Usage: godot --headless --path . --script res://tests/world/validate_strip.gd -- --seeds 300

const WorldGen := preload("res://scripts/world/world_gen.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const MapGen := preload("res://scripts/map_gen.gd")
const DIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const BITS: Array[int] = [1, 2, 4, 8]
const TILE_MASKS := {
	"grass": 0, "path_straight": 5, "path_straight_specks": 5, "path_corner": 3,
	"path_t": 7, "path_cross": 15, "path_end": 4,
	"bridge_crossing": 5, "river_straight": 10, "river_corner": 3,
	"plateau_grass_l1": 0, "stairs_stone": 0,
}

var failures: Dictionary = {}
var samples: Array[Dictionary] = []
var assets: Dictionary = {}
var current_label := ""


func _init() -> void:
	call_deferred("_run")


func _check(rule: String, ok: bool, detail: String = "") -> void:
	if not failures.has(rule):
		failures[rule] = 0
	if not ok:
		failures[rule] += 1
		if samples.size() < 40:
			samples.append({"case": current_label, "rule": rule, "detail": detail})


func _run() -> void:
	var n := 300
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		if args[i] == "--seeds" and i + 1 < args.size() and args[i + 1].is_valid_int():
			n = int(args[i + 1])
			i += 2
		else:
			printerr("Usage: --seeds N")
			quit(2)
			return
	if n < 1:
		printerr("--seeds must be >= 1")
		quit(2)
		return

	var cfg := StripGen.config()
	var times: Array[float] = []
	var passed := 0
	var total := 0
	var template_counts: Dictionary = {}
	var element_counts: Dictionary = {}
	var crystal_maps := 0

	for seed_val in range(1, n + 1):
		# Check template non-repetition across consecutive map_index 1..6 (fixed seed + campaign.map_seed).
		var prev_fixed := ""
		var prev_campaign := ""
		for mi in range(1, 7):
			current_label = "seq:%d:m%d" % [seed_val, mi]
			var t_fixed := StripGen._resolve_template(seed_val, mi, "", cfg)
			var c_seed := posmod(seed_val + (mi - 1) * 104729, 2147483647)
			var t_camp := StripGen._resolve_template(c_seed, mi, "", cfg)
			if mi > 1:
				_check("template_no_repeat_fixed_seed", t_fixed != prev_fixed, "%s == %s" % [t_fixed, prev_fixed])
				_check("template_no_repeat_campaign_seed", t_camp != prev_campaign, "%s == %s" % [t_camp, prev_campaign])
			prev_fixed = t_fixed
			prev_campaign = t_camp

		for kind: String in ["normal", "boss"]:
			total += 1
			var map_index := 1 if kind == "normal" else 2
			current_label = "%s:%d" % [kind, seed_val]
			var mods := {"run_v3": true, "v3_map": {"kind": kind, "index": map_index}}
			var before := _failure_total()
			var t0 := Time.get_ticks_usec()
			var m := WorldGen.generate(seed_val, 48, 48, 8, true, mods, map_index)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			times.append(ms)
			_check("generation", not m.is_empty())
			if not m.is_empty():
				_validate_map(m, kind, cfg)
				var regen := WorldGen.generate(seed_val, 48, 48, 8, true, mods, map_index)
				_check("determinism", var_to_bytes(m) == var_to_bytes(regen))
				var tmpl := str(m.v3.template)
				template_counts[tmpl] = int(template_counts.get(tmpl, 0)) + 1
				for e: Dictionary in m.v3.elements:
					var et := str(e.type)
					element_counts[et] = int(element_counts.get(et, 0)) + 1
				if not (m.v3.terrain.crystal as Array).is_empty():
					crystal_maps += 1
			if _failure_total() == before:
				passed += 1
		if seed_val % 50 == 0:
			print("STRIP_PROGRESS %d/%d seeds | %d/%d maps passed" % [seed_val, n, passed, total])

	var avg_ms := _average(times)
	var max_ms: float = times.max() if not times.is_empty() else 0.0
	var report := {
		"requested_seeds": n,
		"total_maps": total,
		"passed_maps": passed,
		"failure_total": _failure_total(),
		"failure_counts": failures,
		"failure_samples": samples,
		"avg_ms": avg_ms,
		"max_ms": max_ms,
		"template_counts": template_counts,
		"element_counts": element_counts,
		"crystal_maps": crystal_maps,
	}
	var out := FileAccess.open("res://tests/artifacts/strip-validation.json", FileAccess.WRITE)
	if out != null:
		out.store_string(JSON.stringify(report, "\t") + "\n")
		out.close()

	print("STRIP_VALIDATION %d/%d maps ok (%d seeds x 2) | avg %.2f ms max %.2f ms | failures=%d" % [passed, total, n, avg_ms, max_ms, _failure_total()])
	if not samples.is_empty():
		printerr(JSON.stringify(samples, "\t"))
	quit(0 if _failure_total() == 0 else 1)


func _validate_map(m: Dictionary, expected_kind: String, cfg: Dictionary) -> void:
	var required := [
		"size", "apron", "spawn", "castle", "path", "path_world", "river", "bridge", "bridges",
		"castle_edge", "path_len", "plateaus", "mountains", "tiles", "buildable", "blocked",
		"props", "apron_tiles", "apron_props", "regions", "pois", "v3",
	]
	for key: String in required:
		_check("schema_keys", m.has(key), "missing " + key)
		if not m.has(key):
			return

	var canvas: int = int(cfg.canvas_size)
	var apron: int = int(cfg.apron)
	_check("square_canvas", m.size is Vector2i and m.size == Vector2i(canvas, canvas) and m.size.x == m.size.y)
	_check("apron_value", m.apron is int and int(m.apron) == apron)
	_check("pois_empty", m.pois is Array and m.pois.is_empty())
	_check("castle_edge", str(m.castle_edge) in ["east", "west", "north", "south"])

	var v3: Dictionary = m.v3
	for vk: String in ["kind", "template", "merge_cell", "camps", "terrain", "elements"]:
		_check("v3_keys", v3.has(vk), "missing v3." + vk)
		if not v3.has(vk):
			return

	_check("v3_kind", str(v3.kind) == expected_kind)
	_check("v3_template", str(v3.template) in cfg.templates, str(v3.template))
	_check("v3_merge_type", v3.merge_cell is Vector2i)

	var strip_cfg: Dictionary = cfg.strips[expected_kind]
	var sw: int = int(strip_cfg.width)
	var sh: int = int(strip_cfg.height)
	var strip_rect := Rect2i((canvas - sw) / 2, (canvas - sh) / 2, sw, sh)
	_check("strip_aspect", float(sw) / float(sh) >= float(strip_cfg.min_aspect))

	# Tiles coverage & validity
	var tiles: Dictionary = {}
	for t: Dictionary in m.tiles:
		_check("tile_shape", _tile_shape(t))
		_check("tile_coverage", not tiles.has(t.cell) and _inside(t.cell, canvas, canvas))
		tiles[t.cell] = t
		_check("tile_assets", _asset("tiles", str(t.id).trim_suffix("_b")))
		_validate_tile(t)
	_check("tile_coverage", tiles.size() == canvas * canvas)

	var apron_tiles: Dictionary = {}
	for t: Dictionary in m.apron_tiles:
		_check("tile_shape", _tile_shape(t))
		_check("apron_coverage", not _inside(t.cell, canvas, canvas) and _inside(t.cell + Vector2i(apron, apron), canvas + 2 * apron, canvas + 2 * apron) and not apron_tiles.has(t.cell))
		apron_tiles[t.cell] = t
		_check("apron_no_path", int(t.mask) == 0)
		_check("tile_assets", _asset("tiles", str(t.id).trim_suffix("_b")))
		_validate_tile(t)
	_check("apron_coverage", apron_tiles.size() == (canvas + 2 * apron) * (canvas + 2 * apron) - canvas * canvas)

	var all_tiles := tiles.duplicate()
	all_tiles.merge(apron_tiles)

	# Camps & routes
	var camps: Array = v3.camps
	var expected_camps := 2 if expected_kind == "normal" else 1
	_check("camp_count", camps.size() == expected_camps)
	if camps.size() != expected_camps:
		return

	var all_road_set: Dictionary = {}
	var all_segments: Array[Dictionary] = []
	var u_bends: Array[Dictionary] = []

	for ci in camps.size():
		var camp: Dictionary = camps[ci]
		var expected_id := ("A" if ci == 0 else "B") if expected_kind == "normal" else "K"
		_check("camp_schema", str(camp.get("id", "")) == expected_id and camp.get("cell") is Vector2i and camp.get("route") is Array)
		var route: Array = camp.route
		_check("route_endpoints", route.size() >= 10 and route[0] == camp.cell and route[-1] == m.castle)
		var rset := _cells(route)
		_check("route_simple", rset.size() == route.size())
		_check("route_connected", _connected_steps(route))
		for c: Vector2i in route:
			_check("route_in_strip", strip_rect.has_point(c))
			all_road_set[c] = true
		# Walk using tile masks
		for j in range(1, route.size()):
			var a: Vector2i = route[j - 1]
			var b: Vector2i = route[j]
			var dir_idx := DIRS.find(b - a)
			var ok_step := dir_idx >= 0 and (int(tiles[a].mask) & BITS[dir_idx]) != 0 and (int(tiles[b].mask) & BITS[(dir_idx + 2) % 4]) != 0
			_check("route_tile_walk", ok_step)
		var segs := _extract_segments(route)
		all_segments.append_array(segs)
		u_bends.append_array(_detect_ubends(segs))

	# Principal path & path_world
	_check("principal_path", m.path == camps[0].route and m.spawn == m.path[0] and int(m.path_len) == m.path.size())
	_check("path_world", m.path_world.size() == m.path.size())
	for j in range(mini(m.path.size(), m.path_world.size())):
		var pc: Vector2i = m.path[j]
		_check("path_world", m.path_world[j] == Vector3(pc.x * 2.0, 0.0, -pc.y * 2.0))

	# Induced road mask check across full canvas
	for c: Vector2i in tiles:
		var expected_mask := 0
		if all_road_set.has(c):
			for k in range(4):
				if all_road_set.has(c + DIRS[k]):
					expected_mask |= BITS[k]
		_check("road_induced_masks", int(tiles[c].mask) == expected_mask)

	# Normal merge / Boss U-wrap checks
	var compound_r: int = int(cfg.geometry.castle_compound_radius)
	var merge_outside_min: int = int(cfg.geometry.merge_min_outside_compound)
	var castle: Vector2i = m.castle

	if expected_kind == "normal":
		var mc: Vector2i = v3.merge_cell
		var ra: Array = camps[0].route
		var rb: Array = camps[1].route
		var ia := ra.find(mc)
		var ib := rb.find(mc)
		_check("merge_on_both_routes", ia > 0 and ib > 0)
		if ia > 0 and ib > 0:
			_check("merge_single_corridor", ra.slice(ia) == rb.slice(ib))
			var pa_set := _cells(ra.slice(0, ia))
			var pb_set := _cells(rb.slice(0, ib))
			var disjoint := true
			for c: Vector2i in pa_set:
				if pb_set.has(c):
					disjoint = false
					break
			_check("merge_prefixes_disjoint", disjoint)
			var longer := maxi(ra.size(), rb.size()) - 1
			var merge_frac := float(maxi(ia, ib)) / float(maxi(1, longer))
			_check("merge_ratio_40pct", merge_frac >= float(cfg.geometry.merge_ratio_min) and merge_frac <= float(cfg.geometry.merge_ratio_max), "%.3f" % merge_frac)
			var cheb := maxi(absi(mc.x - castle.x), absi(mc.y - castle.y))
			var eucl := Vector2(mc - castle).length()
			_check("merge_outside_compound", cheb - compound_r >= merge_outside_min and eucl - float(compound_r) >= float(merge_outside_min), "cheb=%d eucl=%.2f" % [cheb, eucl])
	else:
		# Boss wraps castle in a U: road visits at least 3 sides of the castle outside its radius-5 compound.
		var sides := {"n": false, "s": false, "e": false, "w": false}
		for c: Vector2i in camps[0].route:
			if maxi(absi(c.x - castle.x), absi(c.y - castle.y)) <= compound_r:
				continue
			if c.y > castle.y + compound_r: sides["n"] = true
			if c.y < castle.y - compound_r: sides["s"] = true
			if c.x > castle.x + compound_r: sides["e"] = true
			if c.x < castle.x - compound_r: sides["w"] = true
		var wrapped := int(sides["n"]) + int(sides["s"]) + int(sides["e"]) + int(sides["w"])
		_check("boss_u_wrap_castle", wrapped >= 3, str(sides))

	# Geometry rule 1: parallel road segments >= 9 tiles apart
	var min_sep: int = int(cfg.geometry.parallel_min_sep)
	var merged_segs := _dedupe_segments(all_segments)
	for a_idx in range(merged_segs.size()):
		for b_idx in range(a_idx + 1, merged_segs.size()):
			var a: Dictionary = merged_segs[a_idx]
			var b: Dictionary = merged_segs[b_idx]
			if a.horizontal == b.horizontal and int(a.axis) != int(b.axis):
				if mini(int(a.hi), int(b.hi)) >= maxi(int(a.lo), int(b.lo)):
					var sep := absi(int(a.axis) - int(b.axis))
					_check("parallel_sep_ge_9", sep >= min_sep, "sep=%d" % sep)

	# Geometry rule 2: at least one U-bend whose inner cell sees both parallel segments
	_check("has_ubend", not u_bends.is_empty())

	# Blocked (castle compound)
	var blocked_set := _cells(m.blocked)
	_check("castle_blocked", blocked_set.has(castle))

	# River & bridge
	var river_set := _cells(m.river)
	var bridges_set := _cells(m.bridges)
	_check("river_unique", river_set.size() == m.river.size())
	_check("bridge_count", m.bridges.size() == 1 and m.bridge == m.bridges[0])
	for c: Vector2i in all_tiles:
		var t: Dictionary = all_tiles[c]
		if _inside(c, canvas, canvas):
			_check("water_membership", (int(t.water) != 0) == river_set.has(c))
		if int(t.water) != 0:
			var wmask := 0
			for k in range(4):
				var nb := c + DIRS[k]
				if all_tiles.has(nb) and int(all_tiles[nb].water) != 0:
					wmask |= BITS[k]
			if c.y == canvas + apron - 1: wmask |= 1
			if c.y == -apron: wmask |= 4
			_check("water_masks", int(t.water) == wmask and int(t.water) in [3, 5, 6, 9, 10, 12])
		if all_road_set.has(c) and river_set.has(c):
			_check("river_road_is_bridge", bridges_set.has(c))
	for c: Vector2i in river_set:
		_check("river_no_blocked", _inside(c, canvas, canvas) and not blocked_set.has(c))
		for d in DIRS:
			if all_road_set.has(c + d):
				_check("river_road_clearance", bridges_set.has(c) or bridges_set.has(c + d))
	for bc: Vector2i in bridges_set:
		_check("bridge_tile", all_road_set.has(bc) and river_set.has(bc) and int(tiles[bc].mask) == 10 and int(tiles[bc].water) == 5 and int(tiles[bc].rot) == 1 and str(tiles[bc].id).trim_suffix("_b") == "bridge_crossing")
		for d in [Vector2i.LEFT, Vector2i.RIGHT]:
			_check("bridge_neighbours", tiles.has(bc + d) and int(tiles[bc + d].mask) == 10)
	var river_comps := _components(river_set)
	_check("river_single_component", river_comps.size() == 1)
	if river_comps.size() == 1:
		var north_ends := 0
		var south_ends := 0
		for c: Vector2i in river_comps[0]:
			if c.y == canvas - 1: north_ends += 1
			if c.y == 0: south_ends += 1
			var deg := 0
			for d in DIRS:
				if river_set.has(c + d): deg += 1
			_check("river_induced", deg == (1 if c.y in [0, canvas - 1] else 2))
		_check("river_spans_canvas", north_ends == 1 and south_ends == 1)

	# Plateaus & high terrain
	var pcfg: Dictionary = cfg.terrain.plateaus
	_check("plateau_count", m.plateaus.size() >= int(pcfg.count_min) and m.plateaus.size() <= int(pcfg.count_max), str(m.plateaus.size()))
	var raised: Dictionary = {}
	var stairs_set: Dictionary = {}
	var high_terrain: Array = v3.terrain.high
	_check("terrain_high_matches_plateaus", high_terrain.size() == m.plateaus.size())

	var any_plateau_anchor_ok := false
	var any_ubend_inner_sees_both := false
	var buildable_set := _cells(m.buildable)

	for pi in range(m.plateaus.size()):
		var p: Dictionary = m.plateaus[pi]
		var rect: Rect2i = p.rect
		_check("plateau_size", rect.size.x >= int(pcfg.width_min) and rect.size.x <= int(pcfg.width_max) and rect.size.y >= int(pcfg.height_min) and rect.size.y <= int(pcfg.height_max))
		var rcells := MapGen._rect_cells(rect)
		for c: Vector2i in rcells:
			_check("plateau_in_strip", strip_rect.has_point(c))
			_check("plateau_clearance", not blocked_set.has(c) and not all_road_set.has(c) and not river_set.has(c) and not MapGen._near(c, raised, 1) and not MapGen._near(c, stairs_set, 1))
			for d in DIRS:
				_check("plateau_road_river_clearance", not all_road_set.has(c + d) and not river_set.has(c + d))
			_check("plateau_tile", int(tiles[c].level) == 1 and str(tiles[c].id).trim_suffix("_b") == "plateau_grass_l1")
		var step_bit := _rotate(1, int(p.stairs_rot))
		var up := DIRS[BITS.find(step_bit)]
		var sc: Vector2i = p.stairs
		_check("plateau_no_stair_tile", strip_rect.has_point(sc) and not rect.has_point(sc) and rect.has_point(sc + up) and not str(tiles[sc].id).begins_with("stairs") and int(tiles[sc].level) == 0)
		if pi < high_terrain.size():
			_check("terrain_high_cells", _cells(high_terrain[pi]) == _cells(rcells))
		# Check anchor rule: inside U-bend OR 5..7 tiles from merge_cell
		for ub: Dictionary in u_bends:
			for c: Vector2i in rcells:
				if _cell_inside_ubend_seeing_both(c, ub, float(cfg.geometry.base_tower_range) + float(cfg.geometry.high_ground_range_bonus)):
					any_plateau_anchor_ok = true
					if buildable_set.has(c):
						any_ubend_inner_sees_both = true
		if expected_kind == "normal":
			var pcenter := Vector2(rect.position) + Vector2(rect.size) * 0.5
			var dm := pcenter.distance_to(Vector2(v3.merge_cell))
			if dm >= float(pcfg.merge_anchor_dist_min) and dm <= float(pcfg.merge_anchor_dist_max):
				any_plateau_anchor_ok = true
		raised.merge(_cells(rcells))
		stairs_set[sc] = true

	# Also check any ground buildable cell inside U-bend (in case range-4 works)
	if not any_ubend_inner_sees_both:
		for ub: Dictionary in u_bends:
			for c: Vector2i in buildable_set:
				var r := float(cfg.geometry.base_tower_range) + (float(cfg.geometry.high_ground_range_bonus) if raised.has(c) else 0.0)
				if _cell_inside_ubend_seeing_both(c, ub, r):
					any_ubend_inner_sees_both = true
					break
			if any_ubend_inner_sees_both:
				break

	_check("ubend_inner_sees_both", any_ubend_inner_sees_both)
	_check("plateau_anchor_rule", any_plateau_anchor_ok)

	# Props & forest & mountains
	var large_set: Dictionary = {}
	var tree_set: Dictionary = {}
	var prop_cells: Dictionary = {}
	for p: Dictionary in m.props + m.apron_props:
		_check("prop_shape", p.has_all(["cell", "id", "rot", "anchor", "foot", "level", "large"]) and p.cell is Vector2i and p.anchor is Vector2i and p.foot is Vector2i and p.large is bool)
		_check("prop_assets", _asset("props", str(p.id)))
		_check("prop_overlap", all_tiles.has(p.cell) and (not prop_cells.has(p.cell) or (not p.large and not prop_cells[p.cell])))
		prop_cells[p.cell] = p.large
		# build_on element props (old foundation, rock ridge) are large models that towers stand on (MAPS.md §3)
		if p.large and not (str(p.id).begins_with("v3_old_foundation") or str(p.id) == "v3_rock_ridge"):
			large_set[p.cell] = true
		if str(p.id).begins_with("deco_tree_"):
			tree_set[p.cell] = true
		_check("prop_clearance", not all_road_set.has(p.cell) and not stairs_set.has(p.cell) and not blocked_set.has(p.cell) and (not river_set.has(p.cell) or str(p.id) == "deco_reeds"))

	for p: Dictionary in m.props:
		_check("prop_inside", _inside(p.cell, canvas, canvas))
	for p: Dictionary in m.apron_props:
		_check("prop_apron", not _inside(p.cell, canvas, canvas))

	# Buildable checks (only inside strip, >= 120, water cells in terrain.water ARE buildable)
	_check("buildable_unique", buildable_set.size() == m.buildable.size())
	_check("buildable_min_count", buildable_set.size() >= int(strip_cfg.min_buildable), str(buildable_set.size()))
	for c: Vector2i in buildable_set:
		_check("buildable_inside_strip", strip_rect.has_point(c))
		_check("buildable_valid_cell", not all_road_set.has(c) and not stairs_set.has(c) and not blocked_set.has(c) and not large_set.has(c))

	# Terrain water
	var water_list: Array = v3.terrain.water
	var water_set := _cells(water_list)
	_check("terrain_water_nonempty", not water_list.is_empty() and water_set.size() == water_list.size())
	for wc: Vector2i in water_list:
		_check("terrain_water_buildable", strip_rect.has_point(wc) and river_set.has(wc) and not bridges_set.has(wc) and buildable_set.has(wc))

	# Terrain forest_edge
	# camp dressing footprints (scripts/world/strip_net.gd) leave `buildable` after generation; v3.terrain keeps them
	var camp_cells: Dictionary = {}
	for camp in m.get("road_net", {}).get("camps", []):
		for cc in camp.get("cells", []): camp_cells[cc] = true
	var fe_list: Array = v3.terrain.forest_edge
	_check("terrain_forest_edge_nonempty", not fe_list.is_empty())
	for fc: Vector2i in fe_list:
		var adj_tree := false
		for d in DIRS:
			if tree_set.has(fc + d):
				adj_tree = true
				break
		_check("terrain_forest_edge_valid", (buildable_set.has(fc) or camp_cells.has(fc)) and not river_set.has(fc) and adj_tree)

	# Terrain crystal (0 or 2..3 connected cells)
	var crystal_list: Array = v3.terrain.crystal
	var ccfg: Dictionary = cfg.terrain.crystal_ridge
	_check("terrain_crystal_count", crystal_list.is_empty() or (crystal_list.size() >= int(ccfg.cells_min) and crystal_list.size() <= int(ccfg.cells_max)))
	if not crystal_list.is_empty():
		var cset := _cells(crystal_list)
		_check("terrain_crystal_connected", _components(cset).size() == 1 and cset.size() == crystal_list.size())
		for cc: Vector2i in crystal_list:
			_check("terrain_crystal_valid", strip_rect.has_point(cc) and not all_road_set.has(cc) and not river_set.has(cc) and not blocked_set.has(cc) and not buildable_set.has(cc))

	# Elements
	var elems: Array = v3.elements
	var ecount: Array = cfg.elements.count[expected_kind]
	_check("elements_count", elems.size() >= int(ecount[0]) and elems.size() <= int(ecount[1]), str(elems.size()))
	var seen_types := {}
	var seen_elem_cells := {}
	for elem: Dictionary in elems:
		var et := str(elem.get("type", ""))
		_check("element_valid_type", cfg.elements.types.has(et), et)
		_check("element_unique_type", not seen_types.has(et), et)
		seen_types[et] = true
		var cells: Array = elem.get("cells", [])
		if not cfg.elements.types.has(et):
			continue
		var espec: Dictionary = cfg.elements.types[et]
		_check("element_cell_count", cells.size() == int(espec.cells), "%s:%d" % [et, cells.size()])
		var eset := _cells(cells)
		_check("element_connected", _components(eset).size() == 1 and eset.size() == cells.size())
		var build_on := bool(espec.build_on)
		var any_adj_build := false
		var any_adj_road := false
		for ec: Vector2i in cells:
			_check("element_not_on_road", strip_rect.has_point(ec) and not all_road_set.has(ec) and not river_set.has(ec) and not blocked_set.has(ec) and not stairs_set.has(ec) and not raised.has(ec) and not seen_elem_cells.has(ec))
			seen_elem_cells[ec] = true
			if build_on:
				_check("element_build_on_buildable", buildable_set.has(ec))
			for d in DIRS:
				if buildable_set.has(ec + d):
					any_adj_build = true
				if all_road_set.has(ec + d):
					any_adj_road = true
		_check("element_reachable_for_building", build_on or any_adj_build)
		if et == "gate":
			_check("element_gate_beside_road", any_adj_road)


func _extract_segments(route: Array) -> Array[Dictionary]:
	var segs: Array[Dictionary] = []
	if route.size() < 2:
		return segs
	var start: Vector2i = route[0]
	var heading: Vector2i = route[1] - start
	for i in range(1, route.size()):
		var c: Vector2i = route[i]
		var nxt_step: Vector2i = (route[i + 1] - c) if i + 1 < route.size() else Vector2i.ZERO
		if nxt_step != heading:
			var horiz := heading.y == 0
			var lo := mini(start.x, c.x) if horiz else mini(start.y, c.y)
			var hi := maxi(start.x, c.x) if horiz else maxi(start.y, c.y)
			segs.append({
				"horizontal": horiz,
				"axis": start.y if horiz else start.x,
				"lo": lo,
				"hi": hi,
				"start": start,
				"end": c,
				"dir": heading,
			})
			start = c
			heading = nxt_step
	return segs


func _dedupe_segments(segs: Array[Dictionary]) -> Array[Dictionary]:
	# Merge collinear overlapping/touching segments so shared corridors are not compared against themselves.
	var groups: Dictionary = {}
	for s: Dictionary in segs:
		var key := "%d:%d" % [int(s.horizontal), int(s.axis)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(s)
	var out: Array[Dictionary] = []
	for key in groups:
		var lst: Array = groups[key]
		lst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.lo) < int(b.lo))
		var cur: Dictionary = lst[0].duplicate()
		for j in range(1, lst.size()):
			var nxt: Dictionary = lst[j]
			if int(nxt.lo) <= int(cur.hi):
				cur.hi = maxi(int(cur.hi), int(nxt.hi))
			else:
				out.append(cur)
				cur = nxt.duplicate()
		out.append(cur)
	return out


func _detect_ubends(segs: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(segs.size() - 2):
		var s1: Dictionary = segs[i]
		var s2: Dictionary = segs[i + 1]
		var s3: Dictionary = segs[i + 2]
		if s1.horizontal == s3.horizontal and s1.horizontal != s2.horizontal and s1.dir == -s3.dir:
			var a1: int = int(s1.axis)
			var a2: int = int(s3.axis)
			var span_lo := maxi(int(s1.lo), int(s3.lo))
			var span_hi := mini(int(s1.hi), int(s3.hi))
			if span_hi - span_lo >= 3:
				out.append({
					"parallel_horizontal": bool(s1.horizontal),
					"arm1": mini(a1, a2),
					"arm2": maxi(a1, a2),
					"span_lo": span_lo,
					"span_hi": span_hi,
				})
	return out


func _cell_inside_ubend_seeing_both(c: Vector2i, ub: Dictionary, reach: float) -> bool:
	var arm1: int = int(ub.arm1)
	var arm2: int = int(ub.arm2)
	var span_lo: int = int(ub.span_lo)
	var span_hi: int = int(ub.span_hi)
	if bool(ub.parallel_horizontal):
		if c.y <= arm1 or c.y >= arm2 or c.x < span_lo or c.x > span_hi:
			return false
		return float(c.y - arm1) <= reach + 0.01 and float(arm2 - c.y) <= reach + 0.01
	else:
		if c.x <= arm1 or c.x >= arm2 or c.y < span_lo or c.y > span_hi:
			return false
		return float(c.x - arm1) <= reach + 0.01 and float(arm2 - c.x) <= reach + 0.01


func _validate_tile(t: Dictionary) -> void:
	var id: String = str(t.id).trim_suffix("_b")
	_check("tile_ids", TILE_MASKS.has(id), id)
	if not TILE_MASKS.has(id):
		return
	_check("tile_rotation", int(t.rot) >= 0 and int(t.rot) < 4)
	if id.begins_with("path_") or id == "bridge_crossing":
		_check("tile_geometry", _rotate(TILE_MASKS[id], int(t.rot)) == int(t.mask))
	elif id.begins_with("river_"):
		_check("tile_geometry", _rotate(TILE_MASKS[id], int(t.rot)) == int(t.water))
	else:
		_check("tile_geometry", int(t.mask) == 0 and int(t.water) == 0)


func _tile_shape(t: Dictionary) -> bool:
	return t.has_all(["cell", "id", "rot", "mask", "water", "level"]) and t.cell is Vector2i and t.id is String and t.rot is int and t.mask is int and t.water is int and t.level is int


func _asset(folder: String, id: String) -> bool:
	var file := "res://assets/%s/%s.glb" % [folder, id]
	if not assets.has(file):
		assets[file] = FileAccess.file_exists(file)
	return assets[file]


func _rotate(mask: int, turns: int) -> int:
	var result := mask
	for _turn in range(turns):
		result = ((result >> 1) | ((result & 1) << 3)) & 15
	return result


func _cells(arr: Array) -> Dictionary:
	var out: Dictionary = {}
	for c: Vector2i in arr:
		out[c] = true
	return out


func _inside(c: Vector2i, w: int, h: int) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func _connected_steps(route: Array) -> bool:
	for j in range(1, route.size()):
		var delta: Vector2i = route[j] - route[j - 1]
		if absi(delta.x) + absi(delta.y) != 1:
			return false
	return true


func _components(cells: Dictionary) -> Array[Array]:
	var seen: Dictionary = {}
	var result: Array[Array] = []
	for start: Vector2i in cells:
		if seen.has(start):
			continue
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var head := 0
		while head < group.size():
			var c := group[head]
			head += 1
			for d in DIRS:
				var nxt := c + d
				if cells.has(nxt) and not seen.has(nxt):
					seen[nxt] = true
					group.append(nxt)
		result.append(group)
	return result


func _failure_total() -> int:
	var total := 0
	for v: int in failures.values():
		total += v
	return total


func _average(values: Array) -> float:
	var total := 0.0
	for v: float in values:
		total += v
	return total / float(values.size()) if not values.is_empty() else 0.0
