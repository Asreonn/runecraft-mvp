extends RefCounted

const WorldRules := preload("res://scripts/world/world_rules.gd")
const Vis := preload("res://scripts/world/visibility.gd")
const FIXTURES := "res://tests/fixtures/roads_legacy/"
# Full map bytes from an unmodified revision-2 run (seed 83244, map 1, layout_v4).
const STAGE_E_HASH := "027a43a51a817fc87dcd5bfb1da0d35a0e833b52ea81db1e227c05655be577e4"
# Frozen from the historical reconstruction, cross-checked with the save anchors.
const EXPECTED := {
	13: {"revision": 0, "radius": 7, "reveal": 12.0,
		"map_hash": "3a73610536530cbc664f6a6bd647ded1235795d1fc2c8ebc087323c2bd704c83"},
	14: {"revision": 1, "radius": 5, "reveal": 10.5,
		"map_hash": "861befcb891f145753a5a92ac0ad199bdbedb0c1f6843595d2c66178455ea9ed"},
}


func run(_game, t) -> void:
	var game = await t.fresh_director()
	t.context = "roads/legacy_disk"
	t.check(game.campaign.run.modifiers.get("roads_rev") == WorldRules.ROADS_APPROACH
		and game.map.road_net.compound.size() == 121, "new run opts into castle approaches and the approved small compound")
	var initial_view := Vis.new()
	initial_view.setup(game.world_rt.rect())
	initial_view.reveal_disk(Vector2(game.map.castle), 10.5)
	t.check(initial_view.serialize() == game.world_rt.vis.serialize(), "new road map starts with reveal radius 10.5")
	var new_save: Dictionary = game.serialize()
	var new_map_hash := _map_hash(game.map)
	for invalid_revision in [0, 2.5, 4, "3"]:
		var invalid := new_save.duplicate(true)
		invalid.run.modifiers["roads_rev"] = invalid_revision
		t.check(game.saves.check(invalid) == "damaged campaign", "invalid road revision %s is rejected" % var_to_str(invalid_revision))
	for version in EXPECTED:
		var basename := "pre-stage-e-v%d.json" % version
		var raw := FileAccess.get_file_as_string(FIXTURES + basename)
		var save: Dictionary = JSON.parse_string(raw)
		var path: String = t.write_fixture("roads-frozen-%d-%d.json" % [version, Time.get_ticks_usec()], raw)
		var why: String = game.saves.check(save)
		if not t.check(why == "", "v%d real untagged save passes check()" % version, why):
			continue
		if not t.check(game.load_game(path), "v%d real untagged save loads from disk" % version):
			continue
		_check_restored(game, save, int(version), t)
		if version == 13:
			t.check(FileAccess.get_file_as_string(path + ".pre_v14.json") == raw, "v13 original bytes retained in migration backup")
		var roundtrip_path: String = t.fixture_dir.path_join("roads-frozen-resaved-%d.json" % version)
		if not t.check(game.saves.save(roundtrip_path, true), "v%d loaded run can be saved again" % version):
			continue
		t.check(game.load_game(roundtrip_path) and _map_hash(game.map) == EXPECTED[version].map_hash,
			"v%d resave loads the same map again" % version)
		if version == 14:
			var invalid := save.duplicate(true)
			invalid.merchants.traveling.values()[0].cell[0] += 1
			t.check(game.saves.check(invalid) == "merchant absent from saved road layout",
				"legacy layout inference rejects a conflicting recorded merchant anchor")
	t.check(game.saves.restore(new_save) and game.campaign.run.modifiers.get("roads_rev") == WorldRules.ROADS_APPROACH
		and _map_hash(game.map) == new_map_hash, "the live scene restores the new revision and its map")
	var stage_e := new_save.duplicate(true)
	stage_e.run.modifiers["roads_rev"] = WorldRules.ROADS_STAGE_E
	var stage_e_path: String = t.write_fixture("roads-stage-e-rev2.json", JSON.stringify(stage_e))
	t.check(game.load_game(stage_e_path) and game.campaign.run.modifiers.get("roads_rev") == WorldRules.ROADS_STAGE_E
		and _map_hash(game.map) == STAGE_E_HASH, "a tagged revision-2 save regenerates the frozen map bytes")
	stage_e.run.modifiers.erase("roads_rev")
	var untagged_path: String = t.write_fixture("roads-stage-e-before-revision.json", JSON.stringify(stage_e))
	t.check(game.load_game(untagged_path) and game.campaign.run.modifiers.get("roads_rev") == WorldRules.ROADS_STAGE_E
		and _map_hash(game.map) == STAGE_E_HASH, "pre-flag Stage E saves regenerate the same frozen map bytes")
	game.get_script().pending_load = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "pre-stage-e-v13.json"))
	var booted = await t.fresh_game(true)
	t.check(booted != null and int(booted.wave) == 5 and _map_hash(booted.map) == EXPECTED[13].map_hash,
		"the continue-menu bootstrap keeps the original v13 map")
	t.finish()


func _check_restored(game, save: Dictionary, version: int, t) -> void:
	var expected: Dictionary = EXPECTED[version]
	var mods: Dictionary = game.campaign.run.modifiers
	t.check(int(mods.get("roads_rev", 0)) == expected.revision, "v%d resolves the historical road revision" % version)
	t.check(game.map.road_net.compound.size() == (2 * int(expected.radius) + 1) ** 2
		and WorldRules.start_reveal_radius(game.world_rt.cfg, true, mods) == expected.reveal,
		"v%d keeps its original compound and reveal radii" % version)
	t.check(_map_hash(game.map) == expected.map_hash, "v%d frozen road, camp and POI coordinates match" % version, _map_hash(game.map))
	var live: Dictionary = JSON.parse_string(JSON.stringify(game.serialize()))
	t.check(live.wave == save.wave and live.mana == save.mana and live.stones == save.stones and live.castle_hp == save.castle_hp,
		"v%d wallet, castle and wave are preserved" % version)
	t.check(live.world.explored == save.world.explored and live.world.probe == save.world.probe,
		"v%d fog and scout state are preserved" % version)
	var structures: Array = save.world.content.keys().filter(func(id): return save.world.content[id].has("seraph_result"))
	var expected_structures: Array = game.map.pois.filter(func(p): return p.kind != "merchant").map(func(p): return p.id)
	t.check(structures.size() == 7 and structures == expected_structures
		and structures.all(func(id): return live.world.content.get(id) == save.world.content[id]),
		"v%d keeps all seven historical structure entries, rights and discovery data" % version)
	var castle: Array = save.merchants.castle.cell
	t.check(live.merchants.castle == save.merchants.castle
		and game.merchants.stalls.castle.get_meta("cell") == Vector2i(int(castle[0]), int(castle[1])),
		"v%d castle merchant retains its stock and original physical cell" % version)
	t.check(live.merchants.traveling == save.merchants.traveling and save.merchants.traveling.keys().all(func(id):
		var cell: Array = save.merchants.traveling[id].cell
		return game.map.pois.any(func(p): return p.kind == "merchant" and p.id == id and p.cell == Vector2i(int(cell[0]), int(cell[1])))),
		"v%d traveling merchants keep stock and match their generated POI anchor" % version)
	if version == 14:
		var live_camps: Dictionary = live.camps.duplicate(true)
		live_camps.erase("wave_armies")        # 4 Dec (enemies v3): new saves also keep the reserved next army
		t.check(live_camps == save.camps, "v14 retains each saved camp state and recent launch")
	else:
		var consumed: int = game.camps.camps.reduce(func(total, c): return total + int(c.attacks_total) - int(c.attacks_left), 0)
		t.check(mods.get("director_interim_layout") and game.camps.camps.size() == 7 and consumed == int(save.wave),
			"v13 retains interim camp coordinates and replays the five completed attacks")


func _map_hash(map: Dictionary) -> String:
	return var_to_bytes(map).hex_encode().sha256_text()
