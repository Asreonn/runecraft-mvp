extends RefCounted
## World composition v3 (2026-11-27 CONTRACT §4): meandering rivers (no parallel canals), natural woodland massifs,
## mountain-anchored highland plateaus, and distinct camp archetype silhouettes. Opt-in for NEW runs only; flagless
## v1/v2 saves and 64x64 legacy saves regenerate identically.
const Gen := preload("res://scripts/world/world_gen.gd")
const Camp := preload("res://scripts/camp_dressing.gd")
const V2 := {"layout_v2": true, "structure_spread_v1": true}
const V3 := {"layout_v2": true, "layout_v3": true, "structure_spread_v1": true}


static func _river_span_and_bends(river: Array) -> Dictionary:
	var seen := {}
	var max_span := 0
	var total_bends := 0
	var components := 0
	var rset := {}
	for c: Vector2i in river: rset[c] = true
	for start: Vector2i in river:
		if seen.has(start): continue
		components += 1
		var min_x := 999999
		var max_x := -999999
		var group: Array[Vector2i] = [start]
		seen[start] = true
		var head := 0
		while head < group.size():
			var cur := group[head]; head += 1
			min_x = mini(min_x, cur.x)
			max_x = maxi(max_x, cur.x)
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
				var nxt: Vector2i = cur + d
				if rset.has(nxt) and not seen.has(nxt):
					seen[nxt] = true
					group.append(nxt)
		max_span = maxi(max_span, max_x - min_x)
		# Count corner cells (adjacent on both X and Y axes)
		for c: Vector2i in group:
			var has_x := rset.has(c + Vector2i.LEFT) or rset.has(c + Vector2i.RIGHT)
			var has_y := rset.has(c + Vector2i.UP) or rset.has(c + Vector2i.DOWN)
			if has_x and has_y:
				total_bends += 1
	return {"components": components, "max_span": max_span, "bends": total_bends}


func run(g, t) -> void:
	t.context = "layout_v3"
	t.check(not g.campaign.run.modifiers.has("layout_v3"), "invariant runner games stay off layout_v3")
	var meandering_ok := 0
	var anchored_plateaus := 0
	var total_plateaus := 0
	var path_ratios: Array[float] = []
	var build_ratios: Array[float] = []
	for seed_val in [3, 7, 17, 42, 101, 205, 311, 419]:
		var m2 := Gen.generate(seed_val, 52, 52, 6, true, V2)
		var m3 := Gen.generate(seed_val, 52, 52, 6, true, V3)
		var m3_again := Gen.generate(seed_val, 52, 52, 6, true, V3)
		t.check(not m3.is_empty() and var_to_str(m3) == var_to_str(m3_again), "seed %d: v3 generates deterministically at 52x52" % seed_val)
		if m3.is_empty() or m2.is_empty(): continue
		# Legacy 64x64 v2 stays completely untouched when layout_v3 is absent/false
		var leg64 := Gen.generate(seed_val, 64, 64, 6, true, V2)
		var leg64_off := Gen.generate(seed_val, 64, 64, 6, true, {"layout_v2": true, "structure_spread_v1": true, "layout_v3": false})
		t.check(var_to_str(leg64) == var_to_str(leg64_off), "seed %d: layout_v3=false matches legacy 64x64 v2 bit-for-bit" % seed_val)
		# River meanders organically (real X span & bends, never dead-straight ruler canal)
		var rs := _river_span_and_bends(m3.river)
		if rs.max_span >= 4 and rs.bends >= 2:
			meandering_ok += 1
		# Path length and buildable cells remain balanced vs v2
		path_ratios.append(float(m3.path.size()) / maxf(1.0, float(m2.path.size())))
		build_ratios.append(float(m3.buildable.size()) / maxf(1.0, float(m2.buildable.size())))
		# Mountain clusters anchor plateau flanks
		var mset := {}
		for mc: Vector2i in m3.mountains: mset[mc] = true
		for p: Dictionary in m3.plateaus:
			total_plateaus += 1
			var r: Rect2i = p.rect.grow(1)
			for mc: Vector2i in mset:
				if r.has_point(mc) and not p.rect.has_point(mc):
					anchored_plateaus += 1
					break
	t.check(meandering_ok >= 7, "rivers meander with bends across seeds (%d/8)" % meandering_ok)
	t.check(anchored_plateaus >= 8, "plateaus anchored to mountain rock flanks (%d/%d)" % [anchored_plateaus, total_plateaus])
	t.check(path_ratios.all(func(v): return v >= 0.72 and v <= 1.38), "path lengths stay balanced vs v2: %s" % str(path_ratios))
	t.check(build_ratios.all(func(v): return v >= 0.78 and v <= 1.25), "buildable ground stays balanced vs v2: %s" % str(build_ratios))

	# Live new run with v3 + compact 52x52 + spread: check flags, camp archetypes, save/load determinism.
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
	t.check(bool(live.campaign.run.modifiers.get("layout_v3", false)) and live.map.size == Vector2i(52, 52), "new run sets layout_v3 on 52x52 compact world")
	# Distinct camp archetypes across the 6 camps (Raider -> Fortified -> Siege)
	var arch_seen := {}
	for i in live.camps.nodes.size():
		arch_seen[Camp._v3_archetype(live, i, live.camps.camps[i].cell)] = true
	t.check(arch_seen.size() == 3, "all 3 distinct camp archetypes (Raider/Fortified/Siege) appear on a 6-camp map")
	# Verify Raider camp has zero watchtowers while Fortified has multiple and Siege has catapults
	var raider_has_tower := false
	var fort_towers := 0
	var siege_engines := 0
	for row in Camp.V3_LAYOUTS[0]:
		if str(row[1]).contains("camp4_tower"): raider_has_tower = true
	for row in Camp.V3_LAYOUTS[1]:
		if str(row[1]).contains("camp4_tower"): fort_towers += 1
	for row in Camp.V3_LAYOUTS[2]:
		if str(row[1]).contains("camp4_siege"): siege_engines += 1
	t.check(not raider_has_tower and fort_towers >= 3 and siege_engines >= 2, "archetypes have distinct silhouettes (raider no towers, fortified %d towers, siege %d engines)" % [fort_towers, siege_engines])
	# Save / load roundtrip preserves layout_v3 and exact map
	var saved: Dictionary = live.serialize()
	var orig_river: Array = live.map.river.duplicate()
	var orig_path: Array = live.map.path.duplicate()
	t.check(bool(saved.run.modifiers.get("layout_v3", false)) and live.saves.check(saved) == "", "save carries layout_v3 and validates")
	t.check(live.restore(saved) and live.map.river == orig_river and live.map.path == orig_path, "save/load reproduces exact v3 rivers and path")
	live.paused = true
	t.finish()
