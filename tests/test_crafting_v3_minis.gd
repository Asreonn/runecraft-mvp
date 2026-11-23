extends RefCounted
## Crafting v3 selected summon-family abilities under Rune Kit vNext: the picked mechanic is grafted (not a mini copy
## of the donor summon) and the picked node's own subtree ({pick:[ice2:chill]}) is delivered by that mechanic.
##   wide_eruption → Volley (two element-inherited blobs), ground_slam → every 3rd host event a 0.7-tile slam,
##   brood → a helper beetle hatches on a kill (and never reproduces), swarm_focus → focus mark on the target.

const V := preload("res://scripts/dev/vnext_validation.gd")


func run(game, t) -> void:
	for case in [["volcano", "wide_eruption"], ["golem", "ground_slam"], ["hive", "brood"], ["hive", "swarm_focus"]]:
		game = await t.fresh_game()
		t.context = "crafting_v3_minis/" + case[1]
		var recipe := "fire5{fire_hit:[%s5:%s{%s:[ice2:chill]}]}" % [case[0], case[1], case[1]]
		var c: Dictionary = game.rl.compile_recipe(recipe)
		t.check(not c.has("error"), "%s compiles with its nested graft" % case[1])
		var grafted: Array = game.rl.walk(c.ops).filter(func(o): return int(o.depth) == 1)
		t.check(not grafted.any(func(o): return o.params.get("mini", 0)), "%s is its own mechanic, not a mini summon" % case[1])
		V.reset(game)
		var es: Array = V.enemies(game, 4, 6.0, 0.3)
		var cb = game.combat
		match case[1]:
			"wide_eruption":
				V.hit(game, recipe, es[0])
				t.check(cb.stats.get("volley.shot", 0) == 2, "two blobs per event")
				V.advance(game, 1.0, 0.1)
				t.check(cb.stats.get("prop.Volley.hit", 0) == 2 and es[0].has("slow"), "both blobs land and carry the nested chill")
			"ground_slam":
				# cadence comes from the spec (VN2 2026-11-18: every 3 -> 2)
				var every := int((game.rl.spec.runes.golem.abilities as Array).filter(func(a): return a.id == "ground_slam")[0].graft.ops.slam.every)
				for i in every - 1:
					V.hit(game, recipe, es[0])
				t.check(cb.stats.get("prop.AreaImpact.run", 0) == 0, "no slam before the %d. event" % every)
				V.hit(game, recipe, es[0])
				t.check(cb.stats.get("prop.AreaImpact.run", 0) == 1 and es[1].has("slow"), "the %d. event slams and the slam delivers the nested chill" % every)
			"brood":
				# V4 (K-V4-04): Mode A brood emits a single OnKill child host event to a nearby target (no helper beetle).
				es[0].hp = 1.0
				es[1].hp = 1e9
				V.hit(game, recipe, es[0])
				t.check(cb.stats.get("onkill.child_event", 0) == 1 and cb.stats.get("unit.spawn.helper", 0) == 0, "a kill emits one OnKill child host event without spawning a helper")
				t.check(es[1].has("slow") or es[2].has("slow"), "the OnKill child event carries the nested chill")
				t.check(cb.stats.get("onkill.child_event", 0) == 1, "the OnKill child event never chains infinitely")
			"swarm_focus":
				V.hit(game, recipe, es[0])
				t.check(es[0].has("focus") and es[0].has("slow"), "the target is focused and the focus mark delivers the nested chill")
		V.reset(game)
		await t.flush_summons()
		t.check(cb.minis.list.is_empty(), "cleanup")
	t.finish()
