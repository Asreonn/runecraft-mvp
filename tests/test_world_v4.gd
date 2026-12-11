extends RefCounted
## World composition v4 (2026-11-27 final polish): aperiodic broad-bend rivers, composite L / U / stepped
## two-level plateaus with shape-driven sparse vegetation, and non-repeating camp module compositions.
## Opt-in behind `layout_v4` (implies v2 + v3); v1/v2/v3 maps and saves remain byte-identical.
const Gen := preload("res://scripts/world/world_gen.gd")
const Camp := preload("res://scripts/camp_dressing.gd")
const Snap := preload("res://scripts/voxel_snap.gd")
const TerrainProof := preload("res://tests/test_terrain_gpu.gd")
const V1 := {}
const V2 := {"layout_v2": true, "structure_spread_v1": true}
const V3 := {"layout_v2": true, "layout_v3": true, "structure_spread_v1": true}
const V4 := {"layout_v2": true, "layout_v3": true, "layout_v4": true, "structure_spread_v1": true}


static func _river_segments(river: Array) -> Dictionary:
	var rset := {}
	for c: Vector2i in river: rset[c] = true
	var seen := {}
	var max_span := 0
	var total_turns := 0
	var longest_straight := 0
	var h_segs: Array[int] = []
	for start: Vector2i in river:
		if seen.has(start): continue
		# Find north endpoint of this component
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var head := 0
		var north: Vector2i = start
		while head < group.size():
			var cur := group[head]; head += 1
			if cur.y > north.y: north = cur
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				var nxt: Vector2i = cur + d
				if rset.has(nxt) and not seen.has(nxt):
					seen[nxt] = true
					group.append(nxt)
		# Trace ordered route from north endpoint
		var ordered: Array[Vector2i] = [north]
		var visited := {north: true}
		while true:
			var cur := ordered[-1]
			var found := false
			for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
				var nxt := cur + d
				if rset.has(nxt) and not visited.has(nxt):
					visited[nxt] = true
					ordered.append(nxt)
					found = true
					break
			if not found: break
		var min_x := 999999
		var max_x := -999999
		for c in ordered:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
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
					if cur_dir.x != 0: h_segs.append(cur_len)
					cur_dir = d
					cur_len = 1
			longest_straight = maxi(longest_straight, cur_len)
			if cur_dir.x != 0: h_segs.append(cur_len)
	return {"max_span": max_span, "turns": total_turns, "longest_straight": longest_straight, "h_segs": h_segs}


static func _multiset_key(props: Array) -> String:
	var names: Array[String] = []
	for p in props: names.append(str(p))
	names.sort()
	return "|".join(names)


func run(g, t) -> void:
	t.context = "world_v4"
	t.check(not g.campaign.run.modifiers.has("layout_v4"), "invariant runner games stay off layout_v4")
	var shapes_seen := {}
	var stepped_maps := 0
	var broad_rivers := 0
	var compact_trees := 0
	var total_plateau_trees := 0
	var total_plateaus := 0
	for seed_val in [1, 3, 7, 11, 17, 23, 31, 42]:
		# 1. Byte-identical preservation of v1, v2, and v3 (64x64 and 52x52) when layout_v4 is absent/false
		var m3_a := Gen.generate(seed_val, 52, 52, 6, true, V3)
		var m3_b := Gen.generate(seed_val, 52, 52, 6, true, {"layout_v2": true, "layout_v3": true, "structure_spread_v1": true, "layout_v4": false})
		t.check(var_to_str(m3_a) == var_to_str(m3_b), "seed %d: layout_v4=false keeps v3 52x52 byte-identical" % seed_val)
		var m2_a := Gen.generate(seed_val, 64, 64, 6, true, V2)
		var m2_b := Gen.generate(seed_val, 64, 64, 6, true, {"layout_v2": true, "structure_spread_v1": true, "layout_v4": false})
		t.check(var_to_str(m2_a) == var_to_str(m2_b), "seed %d: layout_v4=false keeps v2 64x64 byte-identical" % seed_val)
		# 2. Determinism & implied v2+v3 behaviour when only layout_v4=true is set
		var m4 := Gen.generate(seed_val, 52, 52, 6, true, V4)
		var m4_only := Gen.generate(seed_val, 52, 52, 6, true, {"layout_v4": true, "structure_spread_v1": true})
		t.check(not m4.is_empty() and var_to_str(m4) == var_to_str(m4_only), "seed %d: layout_v4 alone implies v2+v3 deterministically" % seed_val)
		if m4.is_empty(): continue
		# 3. Rivers: broad irregular sweeps (few turns, meaningful span, no micro-wiggle staircases)
		var rs := _river_segments(m4.river)
		if int(rs.max_span) >= 6 and int(rs.turns) <= 14:
			broad_rivers += 1
		# 4. Composite plateaus: L, U, stepped two-level with full 4-neighbor support & sparse trees
		var tile_lvl := {}
		for tl: Dictionary in m4.tiles: tile_lvl[tl.cell] = int(tl.level)
		var tree_cells := {}
		for pr: Dictionary in m4.props:
			if str(pr.id).begins_with("deco_tree_"): tree_cells[pr.cell] = true
		var has_stepped := false
		for p: Dictionary in m4.plateaus:
			total_plateaus += 1
			var sh := str(p.get("shape", ""))
			shapes_seen[sh] = int(shapes_seen.get(sh, 0)) + 1
			var p_cells: Array = p.get("cells", [])
			var p_set := {}
			for wc: Vector2i in p_cells: p_set[wc] = true
			if sh == "stepped" and not p.get("upper_cells", []).is_empty():
				has_stepped = true
				var support_ok := true
				for uc: Vector2i in p.upper_cells:
					support_ok = support_ok and tile_lvl.get(uc, 0) == 2
					for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
						support_ok = support_ok and p_set.has(uc + d)
				t.check(support_ok, "seed %d: stepped level-2 summit cells have full 4-neighbour L1+ support" % seed_val)
				if p.has("upper_stairs"):
					var us: Vector2i = p.upper_stairs
					var us_ok: bool = tile_lvl.get(us, 0) == 1
					for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
						us_ok = us_ok and p_set.has(us + d)
					t.check(us_ok, "seed %d: stepped 1->2 stair has full 4-neighbour L1+ support" % seed_val)
			var p_trees := 0
			for wc: Vector2i in p_cells:
				if tree_cells.has(wc): p_trees += 1
			total_plateau_trees += p_trees
			if sh == "compact":
				compact_trees += p_trees
		if has_stepped: stepped_maps += 1
	t.check(broad_rivers >= 7, "v4 rivers use broad irregular bends across seeds (%d/8)" % broad_rivers)
	t.check(stepped_maps >= 7, "stepped two-level plateaus appear across seeds (%d/8)" % stepped_maps)
	t.check(shapes_seen.has("stepped") and shapes_seen.has("L") and shapes_seen.has("U"), "composite plateau mix includes stepped, L and U shapes: %s" % str(shapes_seen))
	t.check(compact_trees == 0, "compact bluffs stay free of random on-top trees (%d)" % compact_trees)
	t.check(float(total_plateau_trees) / maxf(1.0, float(total_plateaus)) <= 1.8, "plateau trees remain sparse (%.2f/plateau)" % (float(total_plateau_trees) / maxf(1.0, float(total_plateaus))))

	# 5. Live v4 world: camp composition variety, voxel snapping, terrain face-certificate proof on L2 plateaus, fog & save/load!
	t.fresh_layout_v2 = true
	t.fresh_layout_v3 = true
	t.fresh_structure_spread = true
	t.fresh_compact_world = true
	var live = await t.fresh_game()
	t.fresh_compact_world = false
	t.fresh_structure_spread = false
	t.fresh_layout_v3 = false
	t.fresh_layout_v2 = false
	if live == null:
		t.finish()
		return
	live.campaign.run.modifiers["layout_v4"] = true
	live.rebuild_map()
	live.paused = true
	await t.process_frame
	# Camp diversity checks on the live 6-camp map
	var camp_sets: Array[String] = []
	var camp_counts: Array[int] = []
	var cmd_tents := 0
	var snap_ok := true
	for i in live.camps.nodes.size():
		var cn: Node3D = live.camps.nodes[i]
		var spec := Camp.v4_camp_spec(int(live.seed_value), i, Camp._v3_archetype(live, i, live.camps.camps[i].cell), live.camps.camps[i].cell)
		var mods: Array[String] = [str(spec.gate)]
		for row: Array in spec.rows:
			mods.append(str(row[1]))
			if str(row[1]).contains("camp4_command_tent"):
				cmd_tents += 1
		camp_sets.append(_multiset_key(mods))
		camp_counts.append(spec.rows.size())
		for child: Node3D in cn.get_children():
			var b := Snap.world_bounds(child)
			snap_ok = snap_ok and is_equal_approx(child.rotation.y, Snap.quarter(child.rotation.y))
			snap_ok = snap_ok and is_equal_approx(b.position.x, Snap.snap_scalar(b.position.x)) and is_equal_approx(b.position.z, Snap.snap_scalar(b.position.z))
	var unique_sets := {}
	for k in camp_sets: unique_sets[k] = true
	var adj_same := 0
	for i in range(camp_sets.size() - 1):
		if camp_sets[i] == camp_sets[i + 1]: adj_same += 1
	t.check(adj_same == 0 and unique_sets.size() == camp_sets.size(), "all %d live v4 camps have distinct module sets and 0 adjacent repeats (%d unique)" % [camp_sets.size(), unique_sets.size()])
	t.check(cmd_tents <= 2, "red command tent stays a rare landmark (<= 2/6 camps, got %d)" % cmd_tents)
	t.check(camp_counts.min() < camp_counts.max(), "camp piece counts vary across camps (%s)" % str(camp_counts))
	t.check(snap_ok, "all v4 camp pieces sit on the 0.04 voxel lattice with quarter turns")
	# Level-2 fog clearance & terrain GPU face-certificate proof on the live v4 world
	var has_l2 := false
	for tl: Dictionary in live.map.tiles:
		if int(tl.level) >= 2:
			has_l2 = true; break
	if has_l2:
		t.check(live.world_rt.fog._top > 1.92, "fog slab clears stepped level-2 plateau top (%.2f > 1.92)" % live.world_rt.fog._top)
	var proof := TerrainProof.new()
	proof.prove(live.wb.terrain, t, "v4 initial fog")
	var vis = live.world_rt.vis
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x):
			vis.explore(Vector2i(x, y))
	live.wb.terrain.process_terrain()
	proof.prove(live.wb.terrain, t, "v4 fully explored")
	# Save/load roundtrip preserves layout_v4 and exact map
	var saved: Dictionary = live.serialize()
	var orig_river: Array = live.map.river.duplicate()
	var orig_plateaus: String = var_to_str(live.map.plateaus)
	t.check(bool(saved.run.modifiers.get("layout_v4", false)) and live.saves.check(saved) == "", "save carries layout_v4 and validates")
	t.check(live.restore(saved) and live.map.river == orig_river and var_to_str(live.map.plateaus) == orig_plateaus, "save/load reproduces exact v4 rivers and composite plateaus")
	t.finish()
