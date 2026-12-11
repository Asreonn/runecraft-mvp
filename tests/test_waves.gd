extends RefCounted
const PreBA18 := preload("res://tests/fixtures/pre_ba18.gd")
## W01 composition is conserved; AM9 admits each troop only into a clear lane.

func run(game, t) -> void:
	var legacy: Dictionary = PreBA18.use(game) # historical-army regression (BA18 locked data has its own contracts)
	t.context = "waves"
	# Validate the shared BASE composition independently of the campaign layer.
	var ramp: Dictionary = game.campaign.cfg.ramp.duplicate(true)
	for section in ["per_wave", "per_camp", "per_map"]:
		for axis in game.campaign.cfg.ramp[section]: game.campaign.cfg.ramp[section][axis] = 1.0
	game.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}
	var enemy_types: Dictionary = preload("res://scripts/enemy.gd").TYPES
	for kind in {"normal": [1.0, 1.0, 1], "fast": [0.55, 1.45, 1], "brute": [2.6, 0.84, 3], "boss": [12.0, 0.72, 10]}:
		var expected: Array = {"normal": [1.0, 1.0, 1], "fast": [0.55, 1.45, 1], "brute": [2.6, 0.84, 3], "boss": [12.0, 0.72, 10]}[kind]
		t.check([enemy_types[kind].hp, enemy_types[kind].speed, enemy_types[kind].stones] == expected, "unchanged HP/speed/stones: " + kind)
	for n in range(1, 26):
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
		var positive := true
		for gap in gaps:
			positive = positive and float(gap) > 0.0
		t.check(positive, "wave %d: positive lane-admitted cadence" % n)
		var continuous := true
		for gap in gaps: continuous = continuous and float(gap) <= game.ARMY_MAX_GAP
		t.check(continuous, "wave %d: authored stream has no long pack gaps" % n)
	game.campaign.cfg.ramp = ramp
	PreBA18.restore(game, legacy)
	t.finish()
