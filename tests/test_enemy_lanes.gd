extends RefCounted
const LegacyWater := preload("res://tests/fixtures/legacy_water.gd")
const PreBA18 := preload("res://tests/fixtures/pre_ba18.gd")
const Probe := preload("res://tools/enemy_lane_probe.gd")
const Enemy := preload("res://scripts/enemy.gd")

## Base-wave contract: run with the campaign ramp neutral (as test_army_waves.gd); the ramp has its own test_campaign.gd.
func run(g, t) -> void:
	var legacy: Dictionary = PreBA18.use(g) # historical-army regression (BA18 locked data has its own contracts)
	var ramp: Dictionary = g.campaign.cfg.ramp.duplicate(true)
	for section in ["per_wave", "per_camp", "per_map"]:
		for axis in g.campaign.cfg.ramp[section]: g.campaign.cfg.ramp[section][axis] = 1.0
	g.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}
	await _run_base(g, t)
	g.campaign.cfg.ramp = ramp
	PreBA18.restore(g, legacy)


func _run_base(g, t) -> void:
	t.context = "enemy_lanes"
	# Every corner and lane: sweep footprints against the union of path tiles, not just the centreline.
	var bounded := true
	var smooth := true
	for offset in [-g.lanes.OFFSET, 0.0, g.lanes.OFFSET]:
		for c in g.lanes.corners:
			var last: Vector3 = g.lanes.position_at(float(c.s) - 0.4, offset)
			for j in 81:
				var s: float = float(c.s) - 0.4 + j * 0.01
				var p: Vector3 = g.lanes.position_at(s, offset)
				smooth = smooth and last.distance_to(p) < 0.04
				last = p
				for a in 8:
					var q := p + Vector3(cos(a * TAU / 8.0), 0, sin(a * TAU / 8.0)) * 0.126
					var cell := Vector2i(roundi(q.x * 0.5), roundi(-q.z * 0.5))
					bounded = bounded and g.wb.path_set.has(cell)
	t.check(bounded, "lane model footprints stay on path tiles through every corner")
	t.check(smooth, "corner lane positions continuous without snaps")
	var results := []
	var historical: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/army_feel_before.json"))
	var live_count: float = g.spec.scale.enemy_count
	for n in [1, 5, 11, 20]:
		var expected_live: int = roundi(mini(6 + n * 2, 34) * live_count) + (1 if n % 5 == 0 else 0)
		t.check(g.wave_plan_count(n) == expected_live, "wave %d live W01 count follows shared pace spec" % n)
		# The old schedule is frozen at its historical pace. Normalize the live
		# schedule to that same count while comparing formation/AoE geometry;
		# AP tests separately measure the denser army's threat and live counts.
		g.spec.scale.enemy_count = float(historical.scale.enemy_count)
		var before := Probe.measure(g, n, false, true)
		var after := Probe.measure(g, n, false)
		results.append({"before": before, "after": after})
		t.check(before.complete and after.complete, "wave %d probe finishes" % n)
		t.check(after.spawned == before.spawned and after.spawned == g.wave_plan_count(n), "wave %d totals conserved at frozen baseline pace" % n)
		t.check(after.seconds < 300.0 and after.maximum_offset_tiles <= 0.2821, "wave %d nonblocking flow finishes within 300s and stays inside lane envelope" % n, str(after.minimum_gap_tiles))
		g.spec.scale.enemy_count = live_count
		print("LANE_MEASURE " + JSON.stringify(results.back()))
	# Aggregate hit-weighted comparison uses the same waves and every shipped area radius.
	for j in Probe.RADII.size():
		var before := 0.0
		var after := 0.0
		var before_attacks := 0
		var after_attacks := 0
		for r in results:
			before += float(r.before.targets_per_hit[j]) * int(r.before.attacks)
			after += float(r.after.targets_per_hit[j]) * int(r.after.attacks)
			before_attacks += int(r.before.attacks)
			after_attacks += int(r.after.attacks)
		var ratio := (after / after_attacks) / (before / before_attacks)
		t.check(is_finite(ratio) and ratio > 0.0, "AoE radius %.2f measured under AN9 army distribution" % Probe.RADII[j], str(ratio))
		print("ARMY_AOE_CHANGE radius=%.2f ratio=%.4f" % [Probe.RADII[j], ratio])
	var f := FileAccess.open("res://tests/artifacts/enemy-lanes-measure.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(results, "  ")); f.close()
	await _combat_and_bars(g, t)
	g.camps.preview(g.wave + 1)
	t.finish()

func _combat_and_bars(g, t) -> void:
	Probe.clear(g)
	# Deliberately align screen billboards and check all four fixed diagonal views.
	for i in 12:
		g._spawn("normal", 8.0 + i * 0.22, [-1, 0, 1, 0][i % 4])
		var e = g.enemies.back()
		e.hp = e.max_hp * 0.5
		e.visible = true
		e.refresh_visual(g.now, 0.0)
	var old_size: float = g.cam.size
	var old_transform: Transform3D = g.cam.global_transform
	var bars_ok := true
	var nearest := INF
	for zoom in [8.0, 24.0, 40.0]:
		g.cam.size = zoom
		for corner in 4:
			var angle := PI * 0.25 + corner * PI * 0.5
			var centre: Vector3 = g.path_point(9.0)
			g.cam.global_position = centre + Vector3(cos(angle), 1.0, sin(angle)).normalized() * 50.0
			# Horizontal / vertical lengths equal => 45° pitch.
			g.cam.global_position.y = centre.y + 50.0 / sqrt(2.0)
			g.cam.look_at(centre)
			g.hud._process(0.0)
			for e in g.enemies:
				for other in g.enemies:
					if e == other: continue
					bars_ok = bars_ok and not e.bar_screen_rect.intersects(other.bar_screen_rect)
					nearest = minf(nearest, e.bar_screen_rect.get_center().distance_to(other.bar_screen_rect.get_center()))
	t.check(bars_ok, "paused HUD health bars do not overlap at 4 camera corners / 3 zooms", str(nearest))
	g.cam.size = old_size; g.cam.global_transform = old_transform
	Probe.clear(g)
	g._spawn("normal", 10.0, 1)
	var target = g.enemies.back()
	target.hp = 1000000.0; target.armor = 0.0
	var op: Dictionary = {}
	for effect in LegacyWater.compiler(g).compile_recipe("water3{push:[blood3]}").ops:
		if effect.family == "ForceMove": op = effect
	var old_s: float = target.s
	g.combat.run_event([op], target, target.tile_pos(), g.combat.ctx_new(808))
	t.check(target.s < old_s and target.hp < 1000000.0 and target.lateral_offset != 0.0, "water push and first-move bleed preserve lateral lane")
	t.check(target.position.distance_to(target.world_pos()) < 0.0001, "forced move position synchronous for fields / chains")
	# Packed rear cannot truncate displacement or the corresponding bleed distance.
	Probe.clear(g)
	g._spawn("normal", 9.5, 1)
	g._spawn("normal", 10.0, 1); target = g.enemies.back()
	target.hp = 1000000.0; target.armor = 0.0
	g.combat.run_event([op], target, target.tile_pos(), g.combat.ctx_new(809))
	var previous_hp: float = target.hp
	var previous_s: float = target.s
	var bleed: Dictionary = target.get_all("bleed")[0]
	var per_tile: float = bleed.op.params.per_tile * g.combat.tick_rate(int(bleed.tower), bleed.op) * (1.0 + float(bleed.op.params.get("int_step", 0.25)) * (g.combat.effects.effective(target, int(bleed.int), int(bleed.op.params.get("max_int", 1))) - 1))
	g.combat.move(target, 0.5, true)
	t.check(is_equal_approx(target.s, previous_s - 0.5), "packed rear does not truncate full 0.5-tile push")
	t.check(is_equal_approx(previous_hp - target.hp, per_tile * 0.5), "forced bleed damage counts exactly the full 0.5 tiles", str(previous_hp - target.hp))
	previous_s = target.s; previous_hp = target.hp
	g.combat.move(target, previous_s + 2.0, true)
	t.check(target.s == 0.0 and is_equal_approx(previous_hp - target.hp, per_tile * previous_s), "route start clamps displacement and bleed to actual distance")
	# Castle damage still uses progress, independently of lane.
	var hp: int = g.castle_hp
	g._leak(target)
	t.check(target.leaked and g.castle_hp == hp - 1, "lateral enemy leaks once for unchanged castle damage")
	Probe.clear(g)
