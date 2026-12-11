extends RefCounted
## Layout v5 save opt-in, frozen maps and multi-biome content/spacing regression checks.
const Gen := preload("res://scripts/world/world_gen.gd")
const Invariants := preload("res://tests/world/road_invariants.gd")
const Rules := preload("res://scripts/world/world_rules.gd")


func run(_g, t) -> void:
	t.context = "world/spread"
	for flags in [{}, {"layout_v2": true}, {"layout_v4": true},
			{"layout_v4": true, "roads_v1": true, "roads_rev": 3, "structure_spread_v1": true}]:
		var original := Gen.generate(3, 64, 64, 6, true, flags)
		var disabled := Gen.generate(3, 64, 64, 6, true, flags.merged({"layout_v5": false}))
		t.check(not original.is_empty() and var_to_bytes(original) == var_to_bytes(disabled), "v5=false preserves layout %s" % str(flags))
	t.check(not Gen.generate(216, 64, 64, 24, true, {"layout_v5": true}).is_empty(), "seed 216 advances to a fresh deterministic stream when the smaller candidate cannot fit")
	for index in range(1, 4):
		var seed_value := 3 + (index - 1) * 104729
		var world := Gen.generate(seed_value, 64, 64, 6, true, {"layout_v5": true}, index)
		if not t.check(not world.is_empty(), "biome %d generates full v5 world" % index): continue
		var failures := {}
		var record := func(rule: String, ok: bool):
			if not ok: failures[rule] = int(failures.get(rule, 0)) + 1
		Invariants.validate(world, record, index, Rules.ROADS_APPROACH)
		t.check(failures.is_empty(), "biome %d invariants" % index, str(failures))
		t.check(var_to_bytes(world) == var_to_bytes(Gen.generate(seed_value, world.size.x, world.size.y, 6, true, {"layout_v5": true}, index)),
			"biome %d saved grown size regenerates identical bytes" % index)
	t.fresh_layout_v5 = true
	var game = await t.fresh_director()
	t.fresh_layout_v5 = false
	if game == null:
		t.finish()
		return
	t.check(game.campaign.run.modifiers.get("layout_v5", false) and game.map.get("layout_v5", false), "new road run opts into v5")
	t.check(game.world_size == game.map.size.x and game.world_rt.size == game.map.size.x
		and game.world_rt.vis.rect == game.world_rt.rect(), "grown size reaches runtime, fog and serialization")
	for poi: Dictionary in game.map.pois:
		if poi.kind == "merchant":
			t.check(is_equal_approx(game.merchants._stall_yaw(poi.id, poi.cell), atan2(float(poi.front.y), float(poi.front.x))), "merchant counter faces its road")
		else:
			var holder: Node3D = game.structures.dressing.holders[poi.id]
			t.check(is_equal_approx(holder.rotation.y, atan2(float(poi.front.x), float(-poi.front.y))), "structure front faces its road")
	var before := var_to_bytes(game.map).hex_encode().sha256_text()
	var snapshot: Dictionary = game.serialize()
	t.check(game.saves.check(snapshot) == "", "v5 snapshot passes save validation")
	t.check(game.saves.restore(snapshot) and var_to_bytes(game.map).hex_encode().sha256_text() == before, "v5 restore retains the generated map")
	game.get_script().pending_load = JSON.parse_string(JSON.stringify(snapshot))
	var booted = await t.fresh_game(true)
	t.check(booted != null and booted.campaign.run.modifiers.get("layout_v5", false)
		and booted.world_size == int(snapshot.world.size) and booted.world_rt.size == booted.map.size.x
		and var_to_bytes(booted.map).hex_encode().sha256_text() == before,
		"continue-menu bootstrap regenerates the grown v5 map with its saved flag and size")
	t.finish()
