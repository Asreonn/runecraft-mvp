extends RefCounted
const PreBA18 := preload("res://tests/fixtures/pre_ba18.gd")
const Probe := preload("res://tools/camp_wave_probe.gd")

func run(g, t) -> void:
	var legacy: Dictionary = PreBA18.use(g) # historical-army regression (BA18 locked data has its own contracts)
	t.context = "army_waves"
	# AN9 baseline is a composition/cadence contract; campaign threat is tested separately.
	var ramp: Dictionary = g.campaign.cfg.ramp.duplicate(true)
	for section in ["per_wave", "per_camp", "per_map"]:
		for axis in g.campaign.cfg.ramp[section]: g.campaign.cfg.ramp[section][axis] = 1.0
	g.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}
	var baseline: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/camp_wave_baseline.json"))
	# Frozen AN9 transport regression runs at its original troop profile.
	# AP's live count/threat contract is tested in test_army_feel.gd.
	var live_scale: Dictionary = g.spec.scale.duplicate(true)
	var live_initial_hp: float = g.spec.waves.get("initial_hp_mult", 1.0)
	g.spec.scale.enemy_count = 1.5
	g.spec.scale.enemy_hp = 0.67
	g.spec.waves.initial_hp_mult = 1.0
	var rows := []
	for before in baseline:
		var n := int(before.wave)
		# JSON numbers decode as floats; troop dictionaries deliberately hold integer counts.
		for kind in before.counts: before.counts[kind] = int(before.counts[kind])
		var after := Probe.measure(g, n)
		rows.append(after)
		for key in ["counts", "total", "stones", "speed_by_kind"]:
			t.check(after[key] == before[key], "wave %d unchanged %s" % [n, key])
		t.check(is_equal_approx(float(after.hp_total), float(before.hp_total)), "wave %d unchanged total HP" % n)
		t.check(after.complete and after.groups_over_0_6s <= 3 and after.maximum_gap_seconds <= 0.75 + 0.00001, "wave %d continuous army: <=3 groups, X=0.75s unblocked admission" % n, str(after.maximum_gap_seconds))
		var origin: float = g.camps.camps[g.camps.owner(n)].s
		var same_camp := true
		# enemy_feel (2026-11-26): each spawn is staggered up to 0.12 behind the camp edge along its lane (rank_stagger_for)
		for s in after.origins: same_camp = same_camp and float(s) >= origin - 0.0001 and float(s) <= origin + 0.12 + 0.05
		t.check(same_camp, "wave %d wholly from its one camp" % n)
	var f := FileAccess.open("res://tests/artifacts/camp-waves-after.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	g.spec.scale = live_scale
	g.spec.waves.initial_hp_mult = live_initial_hp
	g.camps.preview(g.wave + 1)
	g.campaign.cfg.ramp = ramp
	PreBA18.restore(g, legacy)
	t.finish()
