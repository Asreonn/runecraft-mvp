extends RefCounted
const Gen := preload("res://scripts/world/world_gen.gd")
const MapGen := preload("res://scripts/map_gen.gd")
const Invariants := preload("res://tests/world/road_invariants.gd")
const RoadRoute := preload("res://scripts/world/road_route.gd")
const CombatRoutes := preload("res://scripts/combat_routes.gd")
const Rules := preload("res://scripts/world/world_rules.gd")
const MODIFIERS := {"roads_v1": true, "layout_v4": true, "structure_spread_v1": true}


func run(_game, t) -> void:
	t.context = "roads/generator"
	for seed in [1, 7, 23]:
		var world := Gen.generate(seed, 64, 64, 6, true, MODIFIERS)
		if not t.check(not world.is_empty(), "seed %d generates" % seed):
			continue
		var failures := {}
		Invariants.validate(world, func(rule: String, ok: bool):
			if not ok: failures[rule] = int(failures.get(rule, 0)) + 1)
		t.check(failures.is_empty(), "seed %d invariants" % seed, str(failures))
		t.check(var_to_bytes(world) == var_to_bytes(Gen.generate(seed, 64, 64, 6, true, MODIFIERS)),
			"seed %d regenerates identical bytes" % seed)
	_legacy_fixtures(t)
	_approaches(t)

	t.fresh_roads = true
	t.fresh_layout_v4 = true
	var game = await t.fresh_game(true)
	t.fresh_roads = false
	t.fresh_layout_v4 = false
	if game == null or not t.check(game.map.has("road_net") and game.world_size == 64, "new run opts into roads"):
		t.finish()
		return
	_leaks(game, t)
	_shared_routes(game, t)
	await _campaign_round_trip(game, t)
	t.finish()


func _approaches(t) -> void:
	t.context = "roads/approaches"
	var stage_e := MODIFIERS.merged({"roads_rev": Rules.ROADS_STAGE_E})
	var approaches := MODIFIERS.merged({"roads_rev": Rules.ROADS_APPROACH})
	for index in range(1, 4):
		var seed := 7 + (index - 1) * 104729
		var base := Gen.generate(seed, 64, 64, 6, true, stage_e, index)
		var world := Gen.generate(seed, 64, 64, 6, true, approaches, index)
		if not t.check(not base.is_empty() and not world.is_empty(), "both revisions generate map %d" % index):
			continue
		var failures := {}
		Invariants.validate(world, func(rule: String, ok: bool):
			if not ok: failures[rule] = int(failures.get(rule, 0)) + 1, index, Rules.ROADS_APPROACH)
		t.check(failures.is_empty(), "map %d approaches connect without changing route endpoints" % index, str(failures))
		var masks: Dictionary = world.road_net.masks
		var changed := {}
		for road: Dictionary in world.road_net.roads:
			for cell: Vector2i in road.approach:
				changed[cell] = true
				if cell == road.gate:
					masks[cell] = base.road_net.masks[cell]
				else:
					masks.erase(cell)
			road.erase("approach")
		for i in world.tiles.size():
			if changed.has(world.tiles[i].cell):
				world.tiles[i] = base.tiles[i]
		t.check(changed.size() == 17 and var_to_bytes(world) == var_to_bytes(base),
			"map %d revision differs only in the 17 approach tiles and their road metadata" % index)


func _legacy_fixtures(t) -> void:
	t.context = "roads/flagless"
	var fixtures: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/decor_baseline.json"))
	for row: Dictionary in fixtures.rows:
		var seed := int(row.seed)
		var world := MapGen.generate(seed) if row.world == "classic" else Gen.generate(seed, 64, 64, 24)
		for key: String in row.hashes:
			t.check(JSON.stringify(world[key]).sha256_text() == row.hashes[key], "%s seed %d frozen bytes for %s" % [row.world, seed, key])
		if row.world == "large":
			var explicit_false := Gen.generate(seed, 64, 64, 24, true, {"roads_v1": false})
			t.check(var_to_bytes(world) == var_to_bytes(explicit_false), "roads opt-out retains the whole world")


func _spawn_from(game, id: int):
	game._spawn("normal", 0.0, 0, id)
	var e = game.enemies.back()
	e.lateral_offset = 0.0
	e.sync_position()
	return e

func _leaks(game, t) -> void:
	t.context = "roads/leaks"
	var gates: Dictionary = {}
	var actors: Array = []
	for road: int in game.camps.camps.map(func(c): return int(c.road)):
		if gates.has(game.map.road_net.roads[road].gate): continue
		var camp: Dictionary = game.camps.camps.filter(func(c): return c.road == road)[0]
		var e = _spawn_from(game, int(camp.id))
		var gate: Vector2i = game.map.road_net.roads[camp.road].gate
		t.check(e.cell() == camp.cell and e.path == game.wb.camp_curves[camp.route], "road %d uses its camp curve" % road)
		gates[gate] = true
		actors.append([e, gate])
	# Drive the shared live movement loop without advancing the wave director or placing towers.
	game.wave_state = "travel"
	var hp: int = game.castle_hp
	for _step in 1800:
		game._sim_step(1.0 / 60.0)
		if actors.all(func(row: Array) -> bool: return row[0].leaked):
			break
	for row: Array in actors:
		t.check(row[0].leaked and row[0].cell() == row[1], "enemy leaks at its own gate")
	t.check(gates.size() == 3 and game.castle_hp == hp - 3, "three unique gates each charge one leak")
	game._cleanup_dead()
	game.castle_hp = hp
	game.wave_state = "build"


func _shared_routes(game, t) -> void:
	t.context = "roads/crowd"
	var net: Dictionary = game.map.road_net
	var branch_id := -1
	var near_id := -1
	for road: Dictionary in net.roads:
		var ids: Array = net.camps.filter(func(camp: Dictionary) -> bool: return camp.road == road.id)
		for camp: Dictionary in ids:
			if camp.cell == road.branches[0][-1]:
				branch_id = int(camp.id)
		if branch_id >= 0:
			near_id = int(ids[0].id)
			break
	if not t.check(branch_id >= 0 and near_id >= 0, "shared trunk has a camp and branch route"): return
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(game.map.castle), 96.0))
	var a = _spawn_from(game, branch_id)
	var b = _spawn_from(game, near_id)
	a.s = float(a.path.point_count - 1) - 1.25
	b.s = float(b.path.point_count - 1) - 1.05
	a.sync_position()
	b.sync_position()
	game.lanes.begin_step()
	t.check(a.s != b.s and RoadRoute.progress(b) > RoadRoute.progress(a), "different local coordinates share gate-distance order")
	t.check(not game.lanes.clear_at(a, a.s + 0.20, 0.0), "same trunk blocks the occupied lane")
	var field := {"anchor_s": a.s, "route_id": CombatRoutes.route_of(a), "route_curve": a.path, "route_radius": 0.5}
	t.check(CombatRoutes.inside(field, b), "route field reaches a different camp on the shared trunk")
	game.lanes.end_step()
	a.s = 2.0
	b.s = 2.0
	a.sync_position()
	b.sync_position()
	game.lanes.begin_step()
	field.anchor_s = a.s
	t.check(game.lanes.clear_at(a, a.s, 0.0) and not CombatRoutes.inside(field, b), "equal local s on separate segments neither blocks nor hits")
	game.lanes.end_step()
	var before: float = a.s
	var ctx: Dictionary = game.combat.ctx_new(-1)
	CombatRoutes.capture(game.combat, a, a.tile_pos(), ctx)
	var moved: float = game.combat.move_route(a, -0.8, ctx)
	t.check(moved < 0.0 and a.s < before and is_equal_approx(b.s, 2.0), "branch push only moves the branch actor")
	t.check(a.position.distance_to(RoadRoute.point(a.path, a.s)) < 0.25, "push follows the branch curve")
	a.queue_free()
	b.queue_free()
	game.enemies.clear()


func _campaign_round_trip(game, t) -> void:
	t.context = "roads/campaign_save"
	var attacks := 0
	for ids: Array in game.camps.schedule: attacks += ids.size()
	var total := 0
	for camp: Dictionary in game.map.road_net.camps: total += int(camp.attacks_total)
	t.check(attacks == total and game.camps.last_wave() < total, "parallel schedule places every camp attack")
	var id := -1
	while id < 0 and game.wave < game.camps.last_wave():
		game.wave += 1
		game.camps.begin_directed(game.wave)
		for camp_id: int in game.camps.launched:
			if int(game.camps.camps[camp_id].attacks_left) == 1:
				game.camps.record_outcome(camp_id, "boss", false)
				id = camp_id
		game.camps.resolve_directed()
	if not t.check(id >= 0, "director reaches a champion"): return
	var first_boss: int = game.wave
	var camp: Dictionary = game.camps.camps[id]
	t.check(camp.status == "destroyed" and camp.cells.all(func(c): return not game.wb.buildable_all.has(c)),
		"destroyed camp footprint stays reserved")
	game.camps.preview(first_boss + 1)
	var map_bytes := var_to_bytes(game.map)
	var fog = game.world_rt.vis.serialize()
	var next: Array = game.wave_plan(first_boss + 1)
	var state = game.serialize()
	t.check(not state.artifacts.bosses.is_empty(), "save contains the new champion receipt")
	var path := "res://tests/artifacts/fixtures/roads_v1_roundtrip.json"
	t.check(game.save_game(path), "save between attacks")
	var restored = await t.fresh_game(true)
	if not t.check(restored != null and restored.load_game(path), "load into a flagless scene"): return
	t.check(restored.campaign.run.modifiers.get("roads_v1", false) and var_to_bytes(restored.map) == map_bytes,
		"load regenerates the exact flagged map")
	t.check(restored.wave == first_boss and restored.camps.camps[id].status == "destroyed"
		and restored.wave_plan(first_boss + 1) == next, "camp progress and next attack survive load")
	t.check(restored.world_rt.vis.serialize() == fog and restored.wb.buildable.keys().all(
		func(cell): return restored.world_rt.cell_visible(cell)), "exploration and lawful discovered cells survive load")
