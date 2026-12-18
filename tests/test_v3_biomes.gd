extends RefCounted
## Run v3 biomes & tilesets tests (data/biomes_v3.json, RunV3 biome picker, StripGen, TerrainView, save/load).

const RunV3 := preload("res://scripts/run_v3.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const GLB := preload("res://scripts/glb.gd")
const TerrainView := preload("res://scripts/world/terrain_view.gd")
const WorldBuilder := preload("res://scripts/world_builder.gd")

const REQUIRED_TILES := [
	"grass", "path_straight", "path_straight_specks", "path_corner", "path_t", "path_cross", "path_end",
	"river_straight", "river_corner", "river_t", "river_cross", "river_end",
	"bridge_crossing", "plateau_grass_l1", "stairs_stone",
]


func run(_g, t) -> void:
	t.context = "v3_biomes"

	# 1. Registry & assets exist and load for all 5 biomes.
	var ids := RunV3.biome_ids()
	t.check(ids.size() == 5, "five biomes registered", str(ids))
	for expected in ["meadow", "mountain", "glacier", "canyon", "volcanic"]:
		t.check(expected in ids and RunV3.has_biome(expected), "biome %s present" % expected)

	for bid: String in ids:
		var bdef := RunV3.biome_def(bid)
		var t_pref := str(bdef.get("tiles_prefix", "tiles/"))
		var p_pref := str(bdef.get("props_prefix", "props/"))
		var tiles_ok := true
		for tid: String in REQUIRED_TILES:
			var rel := "%s%s.glb" % [t_pref, tid]
			if not FileAccess.file_exists("res://assets/" + rel):
				tiles_ok = false
				break
			var node := GLB.instance(rel)
			var meshes := node.find_children("*", "MeshInstance3D", true, false)
			if meshes.is_empty() or (meshes[0] as MeshInstance3D).mesh == null:
				tiles_ok = false
			node.free()
			if not tiles_ok:
				break
		t.check(tiles_ok, "biome %s loads all 15 tiles" % bid)

		var decor: Dictionary = bdef.get("decor", {})
		var prop_ids := {}
		for key in ["mountains", "trees_small", "trees_medium", "trees_big", "companion_trees",
				"understory_bushes", "rocks", "hill_bushes", "small", "tiny", "flora", "forest_accents"]:
			for pid in decor.get(key, []):
				prop_ids[str(pid)] = true
		for key in ["reeds", "tuft", "bank_stone"]:
			if decor.has(key):
				prop_ids[str(decor[key])] = true
		var props_ok := not prop_ids.is_empty()
		for pid: String in prop_ids:
			var rel := "%s%s.glb" % [p_pref, pid]
			if not FileAccess.file_exists("res://assets/" + rel):
				props_ok = false
				break
			var node := GLB.instance(rel)
			var meshes := node.find_children("*", "MeshInstance3D", true, false)
			if meshes.is_empty() or (meshes[0] as MeshInstance3D).mesh == null:
				props_ok = false
			node.free()
			if not props_ok:
				break
		t.check(props_ok, "biome %s loads all %d decor props" % [bid, prop_ids.size()])

	# 2. Seeded run draws 3 distinct biomes, deterministic, maps 1-2 / 3-4 / 5-6 match slots 0 / 1 / 2.
	var seen_any := {}
	var distinct_ok := true
	for s in range(1, 51):
		var pick := RunV3.pick_run_biomes(s)
		if pick.size() != 3 or pick[0] == pick[1] or pick[1] == pick[2] or pick[0] == pick[2]:
			distinct_ok = false
		if pick != RunV3.pick_run_biomes(s):
			distinct_ok = false
		for b: String in pick:
			seen_any[b] = true
	t.check(distinct_ok, "seeded run picks 3 distinct biomes deterministically across 50 seeds")
	t.check(seen_any.size() == 5, "all 5 biomes appear across seeded runs", str(seen_any.keys()))

	var sample := RunV3.pick_run_biomes(42)
	t.check(
		RunV3.biome_for_map(sample, 1) == sample[0]
		and RunV3.biome_for_map(sample, 2) == sample[0]
		and RunV3.biome_for_map(sample, 3) == sample[1]
		and RunV3.biome_for_map(sample, 4) == sample[1]
		and RunV3.biome_for_map(sample, 5) == sample[2]
		and RunV3.biome_for_map(sample, 6) == sample[2],
		"maps 1-2 / 3-4 / 5-6 map to biome slots 0 / 1 / 2", str(sample)
	)
	t.check(RunV3.biome_for_map([], 1) == "meadow" and RunV3.biome_for_map(null, 3) == "meadow",
		"empty/missing run biome list falls back to meadow")

	# 3. Live build for every biome id (normal + boss) + material reuse check.
	var live = await t.fresh_game(true)
	if live == null:
		t.finish()
		return
	t.check(live.wb.terrain.biome_id == "meadow", "legacy non-v3 fresh game stays on meadow")

	live.campaign.run.modifiers["run_v3"] = true
	live.campaign.run.modifiers.erase("roads_v1")
	live.campaign.run.modifiers.erase("layout_v5")

	for bid: String in ids:
		live.v3_state()["biomes"] = [bid, bid, bid]
		live.campaign.run.map_index = 1
		live.campaign.run.modifiers["v3_map"] = live.v3_map_modifier(1)
		live.rebuild_map()
		live.paused = true
		await t.process_frame
		t.check(str(live.map.v3.biome) == bid and live.wb.terrain.biome_id == bid,
			"live normal map builds biome %s" % bid, "map=%s tv=%s" % [str(live.map.v3.biome), live.wb.terrain.biome_id])
		var expected_wm := int(RunV3.biome_def(bid).shader.water_mode)
		t.check(int(TerrainView.GROUND_MAT.get_shader_parameter("water_mode")) == expected_wm,
			"biome %s applies water_mode=%d on shared GROUND_MAT" % [bid, expected_wm])
		var bc := int(TerrainView.GROUND_MAT.get_shader_parameter("bridge_count"))
		if expected_wm == 2:
			t.check(bc == 0, "volcanic lava disables bridge foam (bridge_count == 0)", "got %d" % bc)
		elif not (live.map.get("bridges", []) as Array).is_empty():
			t.check(bc > 0, "biome %s keeps bridge foam active (bridge_count > 0)" % bid, "got %d" % bc)
		var want_castle := "props/v2/castle5.glb" if bid == "meadow" else "props/v2/castle5_%s.glb" % bid
		t.check(live.wb.castle_node != null and str(live.wb.castle_node.get_meta("model_rel", "")) == want_castle,
			"biome %s loads %s" % [bid, want_castle],
			"got=%s" % str(live.wb.castle_node.get_meta("model_rel", "") if live.wb.castle_node != null else "null"))
		t.check(live.wb.castle_node != null and live.wb.castle_node.get_meta("duet_file", "") == ("props/duet/structures/castle5.glb" if bid == "meadow" else "props/duet/structures/castle5_%s.glb" % bid),
			"biome %s uses the delivered castle5 model" % bid)          # per-biome plinth variants (user 18 Dec)
		var bdef_check := RunV3.biome_def(bid)
		t.check(bdef_check.has("water_base") and bdef_check.has("water_collar") and bdef_check.has("castle_moss"),
			"biome %s defines water_base, water_collar, and castle_moss" % bid)

	var skirt_mats_before := WorldBuilder._skirt_mats.size()
	live.v3_state()["biomes"] = ["volcanic", "glacier", "canyon"]
	live.campaign.run.map_index = 2
	live.campaign.run.modifiers["v3_map"] = live.v3_map_modifier(2)
	live.rebuild_map()
	live.paused = true
	await t.process_frame
	t.check(str(live.map.v3.kind) == "boss" and str(live.map.v3.biome) == "volcanic",
		"boss map 2 inherits biome slot 0 (volcanic)")
	t.check(WorldBuilder._skirt_mats.size() == skirt_mats_before,
		"rebuilding existing biome reuses cached skirt StandardMaterial3D without creating new ones")

	# 4. Save -> load preserves biome across round-trip.
	live.v3_state()["biomes"] = ["glacier", "canyon", "volcanic"]
	live.campaign.run.map_index = 3
	live.seed_value = live.campaign.map_seed()
	live.campaign.run.modifiers["v3_map"] = live.v3_map_modifier(3)
	live.rebuild_map()
	live.paused = true
	await t.process_frame
	t.check(str(live.map.v3.biome) == "canyon" and live.wb.terrain.biome_id == "canyon",
		"map 3 uses biome slot 1 (canyon)")
	var saved: Dictionary = live.saves.serialize()
	var err_check: String = live.saves.check(saved)
	t.check(err_check == "", "v3 biome save passes SaveSystem.check()", err_check)

	# Switch live to a completely different biome, then restore the saved JSON snapshot.
	live.v3_state()["biomes"] = ["meadow", "meadow", "meadow"]
	live.campaign.run.map_index = 1
	live.seed_value = live.campaign.map_seed()
	live.campaign.run.modifiers["v3_map"] = live.v3_map_modifier(1)
	live.rebuild_map()
	await t.process_frame
	t.check(live.wb.terrain.biome_id == "meadow", "switched temporarily to meadow before restore")

	var json_roundtrip = JSON.parse_string(JSON.stringify(saved))
	var ok_restore: bool = live.saves.restore(json_roundtrip)
	await t.process_frame
	t.check(ok_restore, "SaveSystem.restore() succeeds on v3 biome save")
	t.check(live.v3_biome(3) == "canyon" and str(live.map.v3.biome) == "canyon" and live.wb.terrain.biome_id == "canyon",
		"save -> load restores canyon biome on map 3", "v3_biome=%s map=%s tv=%s" % [live.v3_biome(3), str(live.map.v3.biome), live.wb.terrain.biome_id])
	t.check(live.v3_biome(1) == "glacier" and live.v3_biome(5) == "volcanic",
		"save -> load preserves full 3-biome run sequence")

	# 5. Old v3 save without `biomes` / `v3_map.biome` restores on green meadow set.
	var old_v3: Dictionary = JSON.parse_string(JSON.stringify(saved))
	old_v3.run.v3.erase("biomes")
	old_v3.run.modifiers.v3_map.erase("biome")
	t.check(live.saves.check(old_v3) == "", "pre-biome v3 save passes SaveSystem.check()", live.saves.check(old_v3))
	var ok_old: bool = live.saves.restore(old_v3)
	await t.process_frame
	t.check(ok_old and live.v3_biome(3) == "meadow" and str(live.map.v3.biome) == "meadow" and live.wb.terrain.biome_id == "meadow",
		"old v3 save without biome fields falls back to green meadow set")

	t.finish()
