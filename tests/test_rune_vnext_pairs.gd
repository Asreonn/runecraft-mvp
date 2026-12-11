extends RefCounted
## Rune Kit vNext: every host ability × every donor ability = family_count² × 25 recipes (G5 fixtures so every ability
## is open) must compile to a real contribution of the picked donor mechanic and run one event through the real
## combat runtime without errors. Plus deeper subtree graphs. One check per host ability keeps the log readable;
## the failing pairs are listed in its detail.

const V := preload("res://scripts/dev/vnext_validation.gd")


func run(game, t) -> void:
	var rl = game.rl
	var abilities: Array = []
	for rid in rl.spec.runes:
		for a in rl.spec.runes[rid].abilities:
			abilities.append([rid, str(a.id)])
	t.context = "rune_vnext_pairs"
	t.check(abilities.size() == rl.spec.runes.size() * 5, "all registered host and donor abilities", str(abilities.size()))
	V.reset(game)
	var enemies: Array = V.enemies(game, 8, 6.0, 0.3)
	var cb = game.combat
	var compiled := 0
	var rejected_explicit := 0
	var ran := 0
	var start := Time.get_ticks_msec()
	for h in abilities:
		var bad: Array = []
		for d in abilities:
			var recipe := "%s5{%s:[%s5:%s]}" % [h[0], h[1], d[0], d[1]]
			var c: Dictionary = rl.compile_recipe(recipe)
			if c.has("error"):
				bad.append(recipe + " (" + str(c.error.code) + ")")
				continue
			var by_path: Dictionary = rl.presentation_index(c.ops)
			if by_path.get("r.%s0" % h[1], []).is_empty():
				# V4 (T-19): explicit carrier incompatibility rejections carry a reason (e.g. Replay on death/crystal-only carriers).
				if not c.rejected.is_empty() and c.rejected.all(func(r): return not str(r.get("reason", "")).is_empty()):
					rejected_explicit += 1
					continue
				bad.append(recipe + " (no donor contribution)")
				continue
			compiled += 1
			# one real event + one second of follow-up (ticks, scheduled meteors/replays, units)
			for e in enemies:
				e.st.clear()
				e.hp = 1e9
				e.alive = true
				e.frozen_until = -1.0
				e.stun_until = -1.0
			cb.run_event(c.ops, enemies[0], enemies[0].tile_pos(), cb.ctx_new(-100, 0, null, 1.0))
			V.advance(game, 1.0, 0.5, true)
			cb.minis.clear()
			cb.scheduled.clear()
			cb.route_streams.clear()
			for f in cb.fields:
				game.vfx.field_end(f)
			cb.fields.clear()
			cb.auras.clear()
			ran += 1
		t.check(bad.is_empty(), "host %s.%s accepts every compatible donor mechanic" % h, ", ".join(bad.slice(0, 6)))
	t.check(compiled + rejected_explicit == abilities.size() * abilities.size() and ran == compiled and rejected_explicit == 0, "all ability pairs checked; no explicit V4 carrier rejections remain (the three were Water backflow Replay on death/crystal carriers, retired 2026-12-02)", "%d compiled, %d explicit rejections, %d ran in %d ms" % [compiled, rejected_explicit, ran, Time.get_ticks_msec() - start])
	# deeper graphs: subtrees travel with the picked node only, lineage keeps them finite
	for recipe in ["fire2{burn:[ice3:freeze{freeze:[electric2:chain{chain:[volcano1:lava_blob]}]}]}",
			"fire2{burn:[poison2:toxic_stack{toxic_stack:[blood4:rupture{rupture:[meteor5:meteor_shower]}]}]}",
			"electric5{chain:[meteor3:meteor_fragments{meteor_fragments:[stone4:fracture_line{fracture_line:[water4:backflow]}]}]}",
			"hive5{beetle_bite:[golem5:golem_punch{golem_punch:[golem3:ground_slam,hive2:brood]}]}",
			"water4{backflow:[water4:backflow{backflow:[water4:backflow]}]}"]:
		var c: Dictionary = rl.compile_recipe(recipe)
		t.check(not c.has("error"), "deep graph compiles: " + recipe)
		if c.has("error"):
			continue
		cb.stats.clear()
		for e in enemies:
			e.st.clear()
			e.hp = 1e9
		cb.run_event(c.ops, enemies[0], enemies[0].tile_pos(), cb.ctx_new(-100, 0, null, 1.0))
		V.advance(game, 6.0, 0.25, true)
		t.check(cb.stats.size() > 0, "deep graph runs finitely: " + recipe, str(cb.stats.get("lineage.blocked", 0)))
	V.reset(game)
	t.finish()
