extends RefCounted
const Director := preload("res://scripts/world/wave_director.gd")
const Gen := preload("res://scripts/world/world_gen.gd")
const T := preload("res://ui/i18n.gd")
const PlayerSession := preload("res://tools/player_session.gd")
const MODIFIERS := {"roads_v1": true, "roads_rev": 2, "layout_v4": true}


class SaveProbe extends "res://scripts/save_system.gd":
	var moments: Array = []

	func autosave(_force := false) -> bool:
		moments.append({"wave": game.wave, "state": game.wave_state, "pending": game.structures.is_open()})
		return save("res://tests/artifacts/fixtures/director-autosave-%d.json" % game.wave, true)


func run(_game, t) -> void:
	_planner(t)
	var game = await t.fresh_director()
	if game == null:
		t.finish()
		return
	game.paused = false
	game.campaign.run.modifiers["boss_reveal"] = false
	var probe := SaveProbe.new(game)
	game.saves = probe
	_information(game, t)
	_roundtrip_before_retry(game, t)
	_interim_migration(game, t)
	_parallel_retry(game, probe, t)
	t.finish()


func _planner(t) -> void:
	t.context = "director/planner"
	var data := Director.config()
	for m in range(1, 4):
		var seed := 19 + 104729 * (m - 1)
		var world := Gen.generate(seed, 64, 64, 6, true, MODIFIERS, m)
		var camps: Array = world.road_net.camps
		var schedule := Director.plan(camps, seed, m, 0, [], data)
		var replay := camps.duplicate(true)
		var okay := not schedule.is_empty()
		for i in schedule.size():
			var fronts := {}
			var finals := 0
			for id: int in schedule[i]:
				var c: Dictionary = replay[id]
				fronts[c.road] = true
				finals += int(c.attacks_left == 1)
				okay = okay and c.attacks_left > 0 and i + 1 >= int(data.compositions[c.composition].get("first_wave", 1))
				okay = okay and (i >= 2 or (schedule[i].size() == 1 and Director.is_opening_camp(c)))
				Director.resolve_attack(c, true)
			okay = okay and not fronts.is_empty() and fronts.size() <= Director.cap(i + 1, data.director) and (i >= 5 or finals <= 1)
		t.check(okay and replay.all(Director.is_terminal), "map %d places all attacks under the launch constraints" % m)
		t.check(schedule == Director.plan(camps, seed, m, 0, [], data), "map %d schedule is deterministic" % m)

	var camps := [
		{"road": 0, "archetype": "camp", "attacks_total": 3, "attacks_left": 2, "threat_class": 1.0},
		{"road": 0, "archetype": "outpost", "attacks_total": 2, "attacks_left": 1, "threat_class": 0.75},
		{"road": 1, "archetype": "town", "attacks_total": 4, "attacks_left": 4, "threat_class": 1.3}]
	var budgets := Director.budgets(camps, [0, 1, 2], 15, 1, data, 8.0, 58.0, 1.08, 14.0)
	var wave_t := Director._wave_threat(15, 15, 1.0, 8.0, 58.0, data.director)
	var base := wave_t * pow(2.0, -0.6)
	t.check(is_equal_approx(budgets[0].regular, base * 0.5 * 1.12) and is_equal_approx(budgets[1].regular, base * 0.375 * 1.12)
		and is_equal_approx(budgets[1].total - budgets[1].regular, 14.0 * float(data.champions.light.factor))
		and is_equal_approx(budgets[2].regular, 1.3 * base), "D18 splits one trunk's weighted share and adds the scaled champion")

	var tight := []
	for road: int in [0, 0, 1, 2, 3]:
		tight.append({"id": tight.size(), "road": road, "rank_on_road": int(tight.size() == 1),
			"archetype": "outpost", "composition": "swarm", "attacks_left": 1, "attacks_total": 2,
			"status": "waiting", "retries": 0})
	var tail := Director.plan(tight, 19, 1, 14, [], data)
	var active: Array = tail[0].map(func(id): return tight[id].road)
	# 4 Dec (user): a rear camp never attacks while the camp ahead on its road still stands
	var w0 := -1
	var w1 := -1
	for i in tail.size():
		if 0 in tail[i]: w0 = i
		if 1 in tail[i]: w1 = i
	t.check(active.count(0) == 1 and w1 > w0,
		"the rear camp on a road waits until the front camp there is finished", str(tail))


	var guarded := [
		{"id": 0, "road": 0, "rank_on_road": 0, "archetype": "outpost", "composition": "swarm",
			"attacks_left": 1, "attacks_total": 2, "status": "waiting", "retries": 0},
		{"id": 1, "road": 1, "rank_on_road": 0, "archetype": "camp", "composition": "raiders",
			"attacks_left": 2, "attacks_total": 3, "status": "waiting", "retries": 0}]
	var unguarded := data.duplicate(true)
	unguarded.director.front_exhaustion_weight = 1.0
	var recent := [[1], [1]]
	t.check(Director.plan(guarded, 19, 1, 5, recent, data)[0] == [1]
		and Director.plan(guarded, 19, 1, 5, recent, unguarded)[0] == [0],
		"early exhaustion weighting can defer the final attack while another front remains")

	var forced := data.duplicate(true)
	forced.director.coordinated_same_road_chance = 1.0
	var touches := false
	for seed_value in range(19, 25):
		var net := Gen.generate(seed_value, 64, 64, 6, true, MODIFIERS)
		var trace := []
		var plan := Director.plan(net.road_net.camps, seed_value, 1, 0, [], forced, trace)
		var i := trace.find("intentional")
		if i < 0: continue
		var roads: Array = plan[i].map(func(id): return net.road_net.camps[id].road)
		touches = i >= 4 and roads.size() > 1 and roads.any(func(road): return roads.count(road) > 1)
		if touches: break
	t.check(not touches, "no wave sends two camps down one road while the front one stands (user 4 Dec)")

func _information(game, t) -> void:
	t.context = "director/information"
	game._waves(600.0)
	game.set_menu_pause(true)
	game.start_wave()
	t.check(game.wave == 0 and game.wave_state == "build" and not game.can_act("build"),
		"prep is unlimited and the menu pause blocks a manual launch")
	game.set_menu_pause(false)
	game.hud._update_live(0.0)
	var fronts: Array = game.camps.front_roads(1)
	# User 3 Dec: no gate chips in the top bar (the road is marked in the 3D world); user 13 Dec: the top bar shows the
	# next wave's enemy kinds with their counts — cells with a count badge, no road / gate information
	var cells: Array = game.hud.next_mix.get_children()
	t.check(game.hud.next_mix.visible and not cells.is_empty() and cells.all(func(c): return c.get_node_or_null("CountBadge") != null)
		and fronts.size() == 1, "prep shows the next wave's kinds with counts, no gate chip")
	var markers: Node = game.get_node_or_null("FrontMarkers")
	t.check(markers != null and markers._marks.size() == fronts.size(), "the scheduled road gets one in-world front marker")
	var road: int = fronts[0]
	var line: Array = game.map.road_net.roads[road].principal
	var last := -1
	for i in line.size():
		if game.cell_visible(line[i]): last = i
		else: break
	var mark: Dictionary = markers._marks[0] if markers != null and not markers._marks.is_empty() else {}
	t.check(not mark.is_empty() and last >= 0 and (mark.root as Node3D).global_position.is_equal_approx(game.cell_world(line[last])),
		"the marker stands on the road where it leaves the explored area")
	var Kit := preload("res://ui/f2d.gd")
	t.check(not mark.is_empty() and int(mark.rank) >= 0 and int(mark.rank) <= 4
		and (mark.badge as Sprite3D).billboard == BaseMaterial3D.BILLBOARD_ENABLED and (mark.badge as Sprite3D).no_depth_test
		and (mark.badge as Sprite3D).texture == Kit.tex("hudv3.threat", markers.RANK_STATE[int(mark.rank)]),
		"one billboard rank badge from the 2D Factory, never depth-hidden")
	t.check(not mark.is_empty() and int(mark.rank) == markers.rank_for(road, 1) and markers.rank_for(road, 1) <= 1,
		"the opening wave reads as a raid / warband rank (one camp, no champion)")
	t.check(not markers._arrows.is_empty() and markers._arrows.keys().all(func(c):
		return game.cell_visible(c) and game.cell_visible(c + markers._arrows[c])),
		"next-wave arrows join only explored cells")
	game.hud._update_live(0.0)
	t.check(markers != null and markers._marks.size() == fronts.size(), "refreshing the HUD keeps the same markers")
	var active_route: Array = game.map.road_net.routes[game.camps.camps[game.camps.plan(1)[0]].route]
	t.check(game.world_rt.shown_fronts == fronts and markers._arrows.keys().all(func(c):
		var i := active_route.find(c)
		return i >= 0 and i + 1 < active_route.size() and active_route[i + 1] == c + markers._arrows[c]),
		"arrows follow the scheduled camp branch toward the castle")
	var opening: Array = game.wave_plan(1) + game.wave_plan(2)
	t.check(not opening.is_empty() and opening.all(func(kind): return kind in ["normal", "fast", "brute"]),
		"the first two armies have no mage, heavy specials or champion")
	var hidden: Dictionary = game.camps.camps.filter(func(c): return not c.discovered)[0]
	t.check(game.camps.inspect(hidden.id).is_empty(), "undiscovered camp has no public card")
	var session := PlayerSession.new(game.get_tree())
	session.game = game
	var observation := session.observation()
	t.check(not observation.hud.has("camp") and not observation.hud.has("boss_next")
		and observation.hud.fronts.size() == fronts.size()
		and not observation.map.pois.any(func(p): return p.id == "camp_%d" % hidden.id),
		"player inspection exposes fronts and keeps the hidden camp out of its map and preview")
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(hidden.cell), 0.0))
	game.select_camp(hidden.id)
	game.hud.camp_inspector.refresh()
	var card: Dictionary = game.camps.inspect(hidden.id)
	var text: String = game.hud.camp_inspector._labels.state.text
	t.check(card.get("attacks_left") == hidden.attacks_total and card.get("status") == "standing"
		and T.has("director_attacks_left") and text.contains(T.t("director_attacks_left", {"n": hidden.attacks_total}))
		and not card.has("wave") and not card.has("next"),
		"discovered card displays the remaining opportunities and no future wave numbers")
	game.start_wave()
	game._waves(0.05)
	game.hud._update_live(0.0)
	t.check(game.world_rt.shown_fronts.is_empty() and markers._arrows.is_empty() and markers._pins.is_empty() and game.hud.next_mix.visible
		and game.hud.next_mix.get_child_count() > 0, "world indicators sink and combat shows spawned enemy kinds")
	_clear_streams(game)
	game._waves(0.0)


func _roundtrip_before_retry(game, t) -> void:
	t.context = "director/save"
	var saved: Dictionary = game.serialize()
	var remaining: Array = game.camps.schedule.duplicate(true)
	var camps: Array = saved.camps.states.duplicate(true)
	t.check(int(saved.wave) == 1 and camps.any(func(c): return not c.seen_kinds.is_empty()), "first clear saves encountered kinds", "%s w%d %s" % [game.wave_state, game.wave, str(game.camps.streams.map(func(s): return [s.id, s.timer, s.troops]))])
	t.check(game.saves.restore(preload("res://scripts/save_codec.gd").parse_json(JSON.stringify(saved).to_utf8_buffer())),
		"v14 prep snapshot accepted")
	t.check(game.camps.schedule == remaining and game.serialize().camps.states == camps, "same schedule and seen kinds after JSON reload")
	var broken: Dictionary = saved.duplicate(true)
	broken.camps.states[0].attacks_left = 100
	t.check(not game.saves.restore(broken), "invalid camp progress is rejected before restore")


func _parallel_retry(game, probe, t) -> void:
	t.context = "director/runtime"
	var camps: Array = game.camps.camps
	var a: int = camps[0].id
	var b: int = camps[1].id
	var c: int = camps.filter(func(row): return row.road != camps[a].road)[0].id
	var spare: int = camps.filter(func(row): return row.id not in [a, b, c])[0].id
	for row: Dictionary in camps:
		row.status = "destroyed"
		row.attacks_left = 0
	for id: int in [a, b, c, spare]:
		camps[id].attacks_left = 1
		camps[id].status = "waiting"
	for archetype in game.camps.data.archetypes.values(): archetype.reward.relic = 1.0
	game.wave = 8
	game.wave_state = "build"
	game.camps.completed_wave = 8
	game.camps.recent = [[c], [spare]]
	var ids := [a, b, c]
	game.camps.schedule = [ids, [spare]]
	game.camps.wave_armies.clear()
	game.start_wave()
	t.check(game.camps.streams.size() == 3 and game.camps.front_roads(game.wave).size() == 2, "three streams converge into two fronts")
	var actors := {}
	for step in 120:
		game._sim_step(0.05)
		for e in game.enemies:
			if not actors.has(e.camp_id): actors[e.camp_id] = e
		if actors.size() == 3: break
	t.check(actors.size() == 3 and ids.all(func(id): return actors.has(id) and actors[id].path == game.wb.camp_curves[camps[id].route]),
		"each stream emits onto its own route and records its camp", "%s %s" % [str(actors.keys()), str(ids)])
	if actors.size() == 3:
		var first = actors[a]
		var second = actors[b]
		first.s = float(first.path.point_count - 1) - 1.25
		second.s = float(second.path.point_count - 1) - 1.05
		first.lateral_offset = 0
		second.lateral_offset = 0
		first.sync_position()
		second.sync_position()
		game.lanes.begin_step()
		t.check(not game.lanes.clear_at(first, first.s + 0.20, 0.0) and first.path.get_meta("road") == second.path.get_meta("road"),
			"streams on the same road contend for trunk space")
		game.lanes.end_step()
	game.castle_hp = 30
	game.castle_max = 30
	var hp_before: int = game.castle_hp
	_clear_streams(game, c)
	var expected_boss_dmg: int = game.camps.champion_castle_damage(c)
	t.check(hp_before - game.castle_hp == expected_boss_dmg and expected_boss_dmg >= 4,
		"leaked camp champion deals heavy archetype-scaled castle damage", "lost=%d expected=%d" % [hp_before - game.castle_hp, expected_boss_dmg])
	t.check(game.wave_state == "fighting" and game.remaining() == 0, "all streams and actors finish before resolve", "%s %s" % [game.wave_state, str(game.camps.streams.map(func(s): return [s.id, s.timer, s.troops.slice(0, 3)]))])
	var count: int = probe.moments.size()
	var mana: float = game.mana
	var stone: int = game.stones
	game._waves(0.0)
	t.check(game.camps.outcomes[c].leaks == 1 and not game.camps.outcomes[c].champion_dead
		and game.camps.outcomes[a].champion_dead and game.camps.outcomes[b].champion_dead, "champion death and leak are booked per camp")
	for id: int in [a, b]:
		if not camps[id].discovered:
			t.check(not game.camps.nodes[id].has_meta("collapse") and game.camps.inspect(id).is_empty(),
				"hidden camp destruction emits no collapse or public location")
	t.check(game.camps.camps[c].status == "routed" and game.camps.camps[c].attacks_left == 0 and game.camps.plan(10) == [spare],
		"first champion leak immediately routs the camp without retry or extra schedule wave")
	t.check(is_equal_approx(game.mana - mana, game.wave_clear_reward(9))
		and game.stones - stone == int(game.camps.data.archetypes[camps[a].archetype].reward.stones) + int(game.camps.data.archetypes[camps[b].archetype].reward.stones),
		"exactly one global wave reward plus stones for the two defeated camps (zero for routed camp)")
	t.check(game.wave_state == "resolve" and game.structures.is_open() and game.structures.meta().decision.get("boss") == "camp_%d" % a
		and probe.moments.size() == count and not game.saves.save("res://tests/artifacts/fixtures/director-resolve.json"),
		"first relic is shown by camp ID and saving is blocked")
	game.structures.cancel()
	game._waves(0.0)
	t.check(game.structures.is_open() and game.structures.meta().decision.get("boss") == "camp_%d" % b
		and probe.moments.size() == count, "second relic opens after the first without autosaving")
	game.structures.cancel()
	game._waves(0.0)
	var auto: Variant = preload("res://scripts/save_codec.gd").parse_json(FileAccess.get_file_as_bytes("res://tests/artifacts/fixtures/director-autosave-9.json"))
	t.check(game.wave_state == "build" and probe.moments.size() == count + 1 and not probe.moments.back().pending
		and auto is Dictionary and auto.world.content._structures.decision.is_empty() and int(auto.wave) == 9,
		"resolve completes before the single autosave")
	var saved: Dictionary = game.serialize()
	var remaining: Array = game.camps.schedule.duplicate(true)
	t.check(game.saves.restore(JSON.parse_string(JSON.stringify(saved))) and game.camps.schedule == remaining
		and game.serialize().camps.states == saved.camps.states, "routed state and seen kinds survive reload")
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(game.camps.camps[a].cell), 1.0))
	var card: Dictionary = game.camps.inspect(a)
	t.check(card.get("status") == "defeated" and card.get("attacks_left") == 0 and "boss" in card.seen_kinds,
		"on discovery a defeated camp shows zero remaining attacks and seen kinds")
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(game.camps.camps[c].cell), 1.0))
	t.check(game.camps.inspect(c).status == "routed" and game.camps.inspect(c).attacks_left == 0,
		"a discovered routed camp has distinct status and zero attacks")
	game.paused = false
	game.castle_hp = 30
	game.start_wave()
	_clear_streams(game, spare)
	stone = game.stones
	game._waves(0.0)
	t.check(game.camps.camps[spare].status == "routed" and game.stones == stone and game.wave_state == "travel" and game.camps.schedule.is_empty() and game.camps.completed_wave == game.wave,
		"last camp routing on first champion leak gives no reward and wins immediately without an empty wave")


func _clear_streams(game, leak_camp := -1) -> void:
	for _step in 2400:
		if game.wave_state == "spawning":
			game._waves(0.05)
		elif game.enemies.is_empty():
			break
		for enemy in game.enemies.duplicate():
			if enemy.camp_id == leak_camp and enemy.kind == "boss":
				game._leak(enemy)
			else:
				game.combat.kill(enemy, game.combat.ctx_new(-1))
		game._cleanup_dead()


func _interim_migration(game, t) -> void:
	t.context = "director/migration"
	var original: Dictionary = game.serialize()
	var save: Dictionary = original.duplicate(true)
	save.version = 13
	save.wave = 5
	save.camps = {"completed_wave": 5, "next_wave": 6}
	var raw := JSON.stringify(save)
	var path: String = t.write_fixture("director-v13-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()], raw)
	if not t.check(game.load_game(path), "Stage B save is accepted by the transactional loader"): return
	t.check(FileAccess.get_file_as_string(path + ".pre_v14.json") == raw,
		"migration retains the original v13 bytes separately from v12 backups")
	var used: int = game.camps.camps.reduce(func(total, c): return total + int(c.attacks_total) - int(c.attacks_left), 0)
	t.check(game.campaign.run.modifiers.has("director_interim_layout") and game.camps.camps.size() == 7 and used == 5
		and game.mana == save.mana and game.stones == save.stones, "Stage B keeps its camp geometry, spent attacks and wallet")
	t.check(game.saves.restore(original), "Stage C map reloads after migrating the Stage B fixture")
