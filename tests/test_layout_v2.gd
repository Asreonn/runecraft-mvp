extends RefCounted
## Map layout v2 (TODO BE G01/G02/G04/G06, user 2026-11-09): new runs use it, saves without the flag keep v1.
const Gen := preload("res://scripts/world/world_gen.gd")
const MapGen := preload("res://scripts/map_gen.gd")
const V2 := {"layout_v2": true}


func run(g, t) -> void:
	t.context = "layout_v2"
	t.check(not g.campaign.run.modifiers.has("layout_v2"), "the invariant runner's games stay on the v1 fixtures")
	var lengths := {}
	var groves := 0
	var lone := 0
	var open_share := []
	var buildable_ratio := []
	for seed_value in [3, 7, 42, 54776, 90001]:
		var m := Gen.generate(seed_value, 64, 64, 24, true, V2)
		var old := Gen.generate(seed_value, 64, 64, 24)
		t.check(not m.is_empty() and m == Gen.generate(seed_value, 64, 64, 24, true, V2), "seed %d: v2 generates and is deterministic" % seed_value)
		if m.is_empty(): continue
		t.check(m.path != old.path, "seed %d: the v2 road differs from v1" % seed_value)
		# G02: straights of many lengths, still a grid road of single steps
		var run := 1
		var steps_ok := true
		for i in range(1, m.path.size()):
			var d: Vector2i = m.path[i] - m.path[i - 1]
			steps_ok = steps_ok and absi(d.x) + absi(d.y) == 1
			if i >= 2 and d == m.path[i - 1] - m.path[i - 2]: run += 1
			elif i >= 2:
				lengths[run] = true
				run = 1
		t.check(steps_ok, "seed %d: road moves one grid step at a time" % seed_value)
		# G01: trees form woods and separate groves; a few stand alone
		var trees := {}
		for p in m.props:
			if str(p.id).begins_with("deco_tree_"): trees[p.cell] = true
		var seen := {}
		for c: Vector2i in trees:
			if seen.has(c): continue
			var size := 0
			var queue: Array[Vector2i] = [c]
			seen[c] = true
			while not queue.is_empty():
				var q: Vector2i = queue.pop_back()
				size += 1
				for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if trees.has(q + n) and not seen.has(q + n):
						seen[q + n] = true
						queue.append(q + n)
			if size >= 3 and size <= 7: groves += 1
			elif size == 1: lone += 1
		# G06/G12: small decor gathers in patches, open lawn stays open
		var decorated := {}
		for p in m.props:
			if not p.large: decorated[p.cell] = true
		var grass := 0
		var bare := 0
		for tile in m.tiles:
			if str(tile.id).begins_with("grass"):
				grass += 1
				if not decorated.has(tile.cell): bare += 1
		open_share.append(float(bare) / maxf(1.0, grass))
		buildable_ratio.append(float(m.buildable.size()) / maxf(1.0, old.buildable.size()))
		# G04: every plateau has rocks or bushes on ground cells around it
		var dressed := 0
		for plateau in m.plateaus:
			var rect: Rect2i = plateau.rect.grow(1)
			for p in m.props:
				if p.large and not str(p.id).begins_with("deco_tree_") and rect.has_point(p.cell) and not plateau.rect.has_point(p.cell):
					dressed += 1
					break
		t.check(dressed >= m.plateaus.size() - 1, "seed %d: hills dressed with rocks/bushes (%d/%d)" % [seed_value, dressed, m.plateaus.size()])
	t.check(lengths.size() >= 8, "road straights come in many lengths (%d distinct)" % lengths.size())
	t.check(groves >= 15 and lone >= 3, "trees in 3–7 groves (%d) and some lone trees (%d)" % [groves, lone])
	t.check(open_share.all(func(v): return v >= 0.55), "open lawn left on purpose: bare grass share %s" % str(open_share))
	t.check(buildable_ratio.all(func(v): return v >= 0.85 and v <= 1.3), "buildable ground stays comparable to v1: %s" % str(buildable_ratio))
	# a real new run on a v2 map: the flag is set, the world builds, a wave spawns and walks the new road
	t.fresh_layout_v2 = true
	var live = await t.fresh_game()
	t.fresh_layout_v2 = false
	if live == null:
		t.finish()
		return
	t.check(bool(live.campaign.run.modifiers.get("layout_v2", false)), "a new run uses the v2 layout")
	var expected := Gen.generate(int(live.seed_value), int(live.world_size), int(live.world_size), int(live.world_rt.apron), true, live.campaign.run.modifiers)
	t.check(live.map.path == expected.path and live.map.pois.size() == expected.pois.size(), "the live map is the v2 map of its seed")
	live.paused = false
	live.wave = 0; live.wave_state = "build"; live.start_wave()
	var spawned := 0
	var furthest := 0.0
	var start := {}
	for _i in 400:
		live._waves(0.05)
		for e in live.enemies:
			if not start.has(e.get_instance_id()): start[e.get_instance_id()] = float(e.s)
			live.combat.move(e, 0.05 * 1.2, false)
			furthest = maxf(furthest, absf(float(e.s) - float(start[e.get_instance_id()])))
		spawned = maxi(spawned, live.enemies.size())
	t.check(spawned > 0 and furthest > 3.0, "a v2 wave spawns and walks the road (%d enemies, %.1f tiles)" % [spawned, furthest])
	# saves: the layout rides in campaign.run.modifiers, so a v2 run reloads the same map and a flagless save stays v1
	var saved: Dictionary = live.serialize()
	t.check(bool(saved.run.modifiers.get("layout_v2", false)) and live.saves.check(saved) == "", "the save carries the layout flag and validates")
	live.paused = true
	t.finish()
