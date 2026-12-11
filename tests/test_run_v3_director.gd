extends RefCounted
## Run v3 İP 3 helpers (docs/design/run_v3/BALANCE.md §3-4): fixed schedule, bestiary states, intro kind, openings.

const RunV3 = preload("res://scripts/run_v3.gd")


func run(game, t) -> void:
	t.check(RunV3.plan_ids(1) == [[0], [1], [0, 1], [0], [1]], "normal map plan A B A+B A* B*", str(RunV3.plan_ids(1)))
	t.check(RunV3.plan_ids(2) == [[0], [1], [0, 1], [0], [1], [1]], "boss map plan A K A+K A* K K*", str(RunV3.plan_ids(2)))
	t.check(RunV3.plan_ids(2, 1) == [[0], [0], [0], [0], [0], [0]], "legacy 1-camp boss map plan K x6", str(RunV3.plan_ids(2, 1)))
	t.check(RunV3.attacks_of(1, 0) == 3 and RunV3.attacks_of(1, 1) == 3 and RunV3.attacks_of(2, 0) == 3 and RunV3.attacks_of(2, 1) == 4 and RunV3.attacks_of(2, 0, 1) == 6, "attacks per camp", "")
	var best := {}
	t.check(RunV3.kind_state(best, "normal") == "known", "normal is always known", "")
	t.check(RunV3.kind_state(best, "fast") == "unseen", "fresh bestiary: fast unseen", "")
	t.check(RunV3.allowed_kinds(best, 1) == ["normal"], "fresh account: only normals drawn freely", str(RunV3.allowed_kinds(best, 1)))
	t.check(RunV3.intro_kind(best, 1, 0) == "fast", "first introduction is the next kind in the curriculum", RunV3.intro_kind(best, 1, 0))
	t.check(RunV3.intro_kind(best, 1, 2) == "", "at most two introductions per run", "")
	RunV3.note_seen(best, "fast")
	t.check(RunV3.kind_state(best, "fast") == "introduced", "seen once -> introduced", "")
	t.check("fast" in RunV3.allowed_kinds(best, 1), "introduced kinds join the pool", "")
	t.check(RunV3.intro_kind(best, 1, 0) == "brute", "next introduction moves on", RunV3.intro_kind(best, 1, 0))
	for i in 10: RunV3.note_kill(best, "fast")
	t.check(RunV3.kind_state(best, "fast") == "known", "10 kills -> known", str(best.fast))
	RunV3.note_seen(best, "piper")
	t.check(not "piper" in RunV3.allowed_kinds(best, 1) and "piper" in RunV3.allowed_kinds(best, 5), "late kinds wait for their earliest map", "")
	t.check(RunV3.opening_weights(best, 1, 7, 1, true).keys().has("normal"), "first run opens soft", str(RunV3.opening_weights(best, 1, 7, 1, true)))
	t.check(RunV3.opening_weights(best, 2, 7, 1, false).is_empty(), "boss maps have no opening template", "")
	t.check(RunV3.opening_weights(best, 1, 7, 3, false).is_empty(), "openings cover waves 1-2 only", "")
	var o := RunV3.opening_weights({}, 1, 11, 1, false)
	t.check(o.keys().all(func(k): return k == "normal"), "openings only draw known kinds", str(o))
	# faith (K4)
	var acc = preload("res://scripts/meta/account.gd").memory()
	t.check(RunV3.faith_of("brute", 1) == 2.0 and is_equal_approx(RunV3.faith_of("brute", 3), 3.0), "faith = kind weight x tier growth", "")
	RunV3.earn_faith(acc, 230.0)
	t.check(RunV3.faith_level(float(RunV3.faith_store(acc).total)) == 2 and RunV3.mechanic_rights(acc) == 2, "230 faith -> level 2, two mechanic rights", "")
	RunV3.faith_store(acc).rights_used = 1
	t.check(RunV3.mechanic_rights(acc) == 1, "spent rights are subtracted", "")
	t.finish()
