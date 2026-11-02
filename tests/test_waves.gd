extends RefCounted
## Wave timing (research W01): the wave's enemies (× the global enemy_count pace), delivered in packs of one kind
## with short gaps inside.

func run(game, t) -> void:
	t.context = "waves"
	for n in [1, 2, 3, 5, 7, 10, 11, 15, 20]:
		var sched: Array = game.wave_schedule(n)
		var kinds: Array = sched[0]
		var gaps: Array = sched[1]
		t.check(kinds.size() == game.wave_plan_count(n) and gaps.size() == kinds.size(), "wave %d: same enemy count as before, one gap per enemy" % n)
		var old := {"normal": 0, "fast": 0, "brute": 0}
		for i in roundi(mini(6 + n * 2, 34) * game.pace("enemy_count")):   # the same mix, at the global enemy count
			var k := "normal"
			if n >= 2 and i % 3 == 2:
				k = "fast"
			if n >= 3 and i % 5 == 4:
				k = "brute"
			old[k] += 1
		var now := {"normal": 0, "fast": 0, "brute": 0}
		for k in kinds:
			if now.has(k):
				now[k] += 1
		t.check(now == old, "wave %d: same kinds mix" % n, "%s vs %s" % [now, old])
		t.check((n % 5 == 0) == (kinds.back() == "boss"), "wave %d: boss last on every fifth wave" % n)
		var rule: Array = game.spec.waves.packs[0]
		for r in game.spec.waves.packs:
			if n >= int(r[0]):
				rule = r
		var run_len := 1
		var longest := 1
		for i in range(1, kinds.size()):
			run_len = run_len + 1 if absf(float(gaps[i - 1]) - float(rule[2])) < 1e-6 else 1
			longest = maxi(longest, run_len)
		t.check(longest <= int(rule[1]) and longest >= mini(int(rule[1]), 2), "wave %d: packs of up to %d enemies" % [n, int(rule[1])], str(longest))
	t.finish()
