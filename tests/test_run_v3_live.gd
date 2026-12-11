extends RefCounted
## Run v3 integration (İP 1-4): a real strip map with its road_net adapter, camps, fixed schedule, armies and HP.

const RunV3 = preload("res://scripts/run_v3.gd")


func run(game, t) -> void:
	var live = await t.fresh_game(true)
	if live == null:
		t.check(false, "fresh game", "")
		t.finish()
		return
	for kind_index in [[1, "normal"], [2, "boss"]]:
		var idx: int = kind_index[0]
		live.campaign.run.modifiers["run_v3"] = true
		live.campaign.run.modifiers.erase("roads_v1")
		live.campaign.run.modifiers.erase("layout_v5")
		live.campaign.run.map_index = idx
		live.campaign.run.modifiers["v3_map"] = live.v3_map_modifier(idx)
		live.seed_value = live.campaign.map_seed()      # as _next_map does
		live.wave = 0
		live.rebuild_map()
		live.paused = true
		var tag: String = kind_index[1]
		t.check(live.map.has("road_net") and live.map.road_net.get("strip_v3", false), tag + ": strip map carries the road_net adapter", "")
		t.check(live.camps.roads_v1, tag + ": roads director active", "")
		var want_camps := 2
		t.check(live.camps.camps.size() == want_camps, tag + ": camp count", str(live.camps.camps.size()))
		if tag == "boss":
			t.check(str(live.camps.camps[0].archetype) == "camp" and str(live.camps.camps[1].archetype) == "fortress",
				"boss: two camps [camp, fortress]", str(live.camps.camps.map(func(c): return c.archetype)))
			t.check(live.camps.plan(1) == [0] and live.camps.plan(2) == [1] and live.camps.plan(3) == [0, 1]
				and live.camps.plan(4) == [0] and live.camps.plan(5) == [1] and live.camps.plan(6) == [1],
				"boss: schedule A, K, A+K, A*, K, K*", str(live.camps.schedule))
		t.check(live.camps.last_wave() == RunV3.waves_in_map(idx), tag + ": last wave = schedule length", "%d vs %d" % [live.camps.last_wave(), RunV3.waves_in_map(idx)])
		t.check(live.camps.plan(1) == RunV3.plan_ids(idx)[0], tag + ": wave 1 plan", str(live.camps.plan(1)))
		var army: Dictionary = live.camps.armies(1)
		var troops := 0
		for id in army: troops += (army[id].troops as Array).size()
		t.check(troops >= 6, tag + ": wave 1 has a crowd", str(troops))
		t.check(is_equal_approx(live.hp_curve(1), RunV3.hp_mult(live.v3_tier(), 1)), tag + ": v3 HP curve", "")
		var final_wave := RunV3.waves_in_map(idx)
		t.check(live.camps.is_final_attack(final_wave), tag + ": last wave is a champion attack", "")
		if tag == "normal":
			t.check(live.camps.is_final_attack(4) and live.camps.plan(3).size() == 2, "normal: W3 both camps, W4 A's champion", str(live.camps.plan(3)))
		# a v3 save of this map passes the whole validator (run blob with v3_map + v3 state, strip world, 1-2 camps)
		live.v3_state()["probe"] = true
		var d: Dictionary = live.serialize()
		var err: String = live.saves.check(JSON.parse_string(JSON.stringify(d)))
		t.check(err == "", tag + ": v3 save validates", err)
		live.artifacts.on_boss_defeated(1, 0)          # a destroyed camp records its boss key (save regression, Neon A4)
		var err2: String = live.saves.check(JSON.parse_string(JSON.stringify(live.serialize())))
		t.check(err2 == "", tag + ": v3 save validates after a camp fell", err2)
		# K15 (8 Dec): the strip is open from the start, no scout wisp
		var rt = live.world_rt
		t.check(rt != null and rt.no_scout, tag + ": v3 map has no scout wisp", "")
		if rt != null:
			var sr: Rect2i = live.map.v3.strip_rect
			var closed := 0
			for y in range(sr.position.y, sr.end.y):
				for x in range(sr.position.x, sr.end.x):
					if rt.vis.has_cell(Vector2i(x, y)) and not rt.vis.is_explored(Vector2i(x, y)): closed += 1
			t.check(closed == 0, tag + ": whole strip explored at start", str(closed))
			rt.send_probe(sr.position)
			t.check(not rt.probe.moving() and not rt.probe.visible, tag + ": right-click sends no wisp", "")
		# high ground: gold range ring edge
		var high := Vector2i(-1, -1)
		for c in live.wb.buildable.keys():
			if preload("res://scripts/v3_terrain.gd").on_high(live, c): high = c; break
		if high.x >= 0:
			t.check(live._range_edge(high, Color.WHITE) == live.HIGH_RING_EDGE, tag + ": high ground range ring is gold", str(high))
		# double wave (8 Dec): normal map W1+W2 together (disjoint camps), +25 %; never on the boss map
		live.paused = false
		if tag == "boss":
			t.check(not live.can_double_wave(), "boss: no double wave", "")
		else:
			live.wave = 0
			live.wave_state = "build"
			t.check(live.can_double_wave(), "normal: W1+W2 can march together", "")
			var a1: Dictionary = live.camps.armies(1)
			var a2: Dictionary = live.camps.armies(2)
			var want := 0
			for id in a1: want += (a1[id].troops as Array).size()
			for id in a2: want += (a2[id].troops as Array).size()
			live.start_double_wave()
			t.check(live.wave == 2 and live.wave_state == "spawning", "normal: double wave starts W1+W2", "%d %s" % [live.wave, live.wave_state])
			t.check(live.camps.launched.size() == 2 and live.camps.wave_count == want, "normal: both camps' armies launched", "%s %d/%d" % [str(live.camps.launched), live.camps.wave_count, want])
			t.check(is_equal_approx(live.v3_double_mult(), 1.25), "normal: double wave pays +25 %", "")
			live.paused = true
			var m0: float = live.mana
			var clear: float = (live.wave_clear_reward(1) + live.wave_clear_reward(2)) * 1.25
			live._resolve_directed_wave()
			t.check(live.mana - m0 >= clear - 0.01, "normal: wave clear for both waves x1.25", "%.1f vs %.1f" % [live.mana - m0, clear])
			t.check(not live.v3_double and live.camps.completed_wave == 2, "normal: double flag cleared, W2 completed", str(live.camps.completed_wave))
			t.check(not live.can_double_wave(), "normal: W3+W4 share camp A -> no double", "")
		live.paused = true
	t.finish()
