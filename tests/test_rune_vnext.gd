extends RefCounted
## Rune Kit vNext acceptance (user spec RUNECRAFT_RUNE_KIT_VNEXT.md §8.1, T01-T16) on the real compiler + combat
## runtime: exact event / instance counts, host-status transforms, no gameplay caps, lineage, determinism, legacy
## recipes. The same scenarios back the in-game Developer Mode validation suite (scripts/dev/vnext_validation.gd).

const V := preload("res://scripts/dev/vnext_validation.gd")


func run(game, t) -> void:
	t.context = "rune_vnext/definitions"
	var rl = game.rl
	var total := 0
	for rid in rl.spec.runes:
		var r: Dictionary = rl.spec.runes[rid]
		var grades: Array = r.abilities.map(func(a): return int(a.grade))
		t.check(grades == [1, 2, 3, 4, 5], "%s has one distinct ability per grade G1-G5" % rid, str(grades))
		for a in r.abilities:
			total += 1
			t.check(a.has("graft") and str(a.graft.get("mode", "")) in ["add", "transform", "native_attack"], "%s.%s has a graft definition" % [rid, a.id])
			t.check(a.has("vnext") and not str(a.vnext.get("verb", "")).is_empty(), "%s.%s has a verb" % [rid, a.id])
			t.check(not rl.ability_name(rid, a.id).is_empty(), "%s.%s has an English name" % [rid, a.id])
			# unlock legality: picking above the donor grade is refused, at the grade it compiles
			if int(a.grade) > 1:
				var low: Dictionary = rl.parse("%s%d:%s" % [rid, int(a.grade) - 1, a.id])
				t.check(low.has("error"), "%s.%s cannot be picked below G%d" % [rid, a.id, int(a.grade)])
			var ok: Dictionary = rl.compile_recipe("fire5{fire_hit:[%s%d:%s]}" % [rid, int(a.grade), a.id])
			t.check(not ok.has("error"), "%s.%s compiles as a single picked graft at G%d" % [rid, a.id, int(a.grade)])
	t.check(total == rl.spec.runes.size() * 5, "five ability definitions per registered family", str(total))

	for scenario in V.SCENARIOS:
		t.context = "rune_vnext/" + scenario
		var fresh = await t.fresh_game()
		var result: Dictionary = await V.run_one(fresh, scenario)
		for row in result.checks:
			t.check(bool(row.ok), str(row.name), "expected %s, got %s" % [str(row.expected), str(row.actual)])

	t.context = "rune_vnext/T14 determinism"
	var a = await t.fresh_game()
	var first: Dictionary = await V.run_one(a, "T14")
	var b = await t.fresh_game()
	var second: Dictionary = await V.run_one(b, "T14")
	t.check(first.counts == second.counts, "same seed, same logical event counts", "%s vs %s" % [str(first.counts), str(second.counts)])
	t.finish()
