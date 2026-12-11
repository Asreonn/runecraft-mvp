extends RefCounted
## Playtest 9 Dec (Neon B5) regression tests:
## G1 Poison Trail non-recursion & single ledger child entry,
## G2 Continuous strip fields (poison trail, fire trail, trailing),
## G3 Growing Field radius + membership + VFX scale,
## G4 Piercer visible piercing bolt hitting enemies at pass time with falloff,
## G5 Camera bounds reaching every camp + 3 tiles across all 6 Run v3 maps,
## G7 Enemy intros in Run v3 using RunV3.bestiary(account) seen flags,
## B2 Legacy pre-change Run v3 boss save loading with its old 1-camp fortress layout.

const V := preload("res://scripts/dev/vnext_validation.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Account := preload("res://scripts/meta/account.gd")


func _step(g, steps: int, dt: float = 0.05) -> void:
	for _i in steps:
		g.now += dt
		for e in g.enemies.duplicate():
			if is_instance_valid(e) and e.alive and not e.leaked:
				g.combat.tick_statuses(e, dt)
				var sf: float = e.speed_factor(g.now)
				var spd: float = e.base_speed * sf
				if spd > 0.0:
					g.combat.move(e, spd * dt, false)
		g.combat.update_fields(dt)
		g.combat.step_scheduled(dt)
		if g.vfx != null and g.vfx.has_method("_process_inner"):
			g.vfx._process_inner(dt)


func run(_initial, t) -> void:
	t.context = "playtest_1209"
	var g = await t.fresh_game(true)
	if g == null:
		t.check(false, "fresh_game", "")
		t.finish()
		return
	var saved_account: Dictionary = g.account.data.duplicate(true)

	_test_g1_poison_trail_no_recursion(g, t)
	_test_g2_continuous_strips(g, t)
	_test_g3_growing_field_hits_and_vfx(g, t)
	_test_g4_piercer_bolt_pass_time(g, t)
	_test_g5_v3_camera_bounds_all_6_maps(g, t)
	_test_g7_v3_bestiary_intros(g, t)
	_test_b2_legacy_v3_boss_save(g, t)

	g.account.data = saved_account
	t.finish()


func _clear_artifacts(g) -> void:
	for aid in g.artifacts.ids():
		g.artifacts.remove(aid)


func _test_g1_poison_trail_no_recursion(g, t) -> void:
	V.reset(g)
	g.campaign.run.modifiers["run_v3"] = true
	_clear_artifacts(g)
	g.artifacts.add("V3_POISON_TRAIL")
	g.damage_ledger.start_wave(1)
	var tw = t.build(g)
	tw.set_rune(g.rl.parse("poison3"))
	var es: Array = V.enemies(g, 2, 1.0, 1.2, 1e6)
	es[0].base_speed = 1.2
	es[1].base_speed = 1.2
	# Poison only leader enemy 1 (s=2.2) directly; follower enemy 0 (s=1.0) walks behind into enemy 1's trail.
	var c: Dictionary = g.rl.compile_recipe("poison3")
	var ctx: Dictionary = g.combat.ctx_new(tw.tid, 0, null, 1.0)
	ctx["direct_hit"] = true
	g.combat.run_event(c.ops, es[1], es[1].tile_pos(), ctx)
	# Walk for 10 seconds (200 steps at 0.05s)
	_step(g, 200, 0.05)

	var double_uid := false
	for e in es:
		for k in e.st.keys():
			if str(k).count("v3_trail") >= 2:
				double_uid = true
	var row: Dictionary = g.damage_ledger.row(tw.tid, "wave")
	var by_ab: Dictionary = row.get("by_ability", {})
	var trail_keys: Array = []
	for ab in by_ab.keys():
		if str(ab).count("v3_trail") >= 2:
			double_uid = true
		if str(ab).contains("v3_trail"):
			trail_keys.append(str(ab))
	t.check(not double_uid, "G1: no status or ledger uid contains two v3_trail suffixes", str(by_ab.keys()))
	t.check(g.combat.fields.size() <= 2, "G1: trail field count bounded (one strip per directly poisoned enemy)", "fields=%d" % g.combat.fields.size())
	t.check(trail_keys.size() == 1, "G1: ledger has exactly one single child v3_trail entry", str(trail_keys))
	# Verify follower enemy 0 (which walked into the trail) got poisoned by the trail and dropped NO trail of its own.
	var follower_strips: Array = g.combat.fields.filter(func(f): return str(f.get("strip_key", "")).get_slice("|", 2) == str(int(es[0].eid)))
	t.check(es[0].hp < 1e6, "G1: follower walking through poison strip takes trail poison damage", "hp=%.1f" % es[0].hp)
	t.check(follower_strips.is_empty(), "G1: trail-applied poison on follower never drops a new trail", "follower_strips=%d" % follower_strips.size())
	_clear_artifacts(g)


func _test_g2_continuous_strips(g, t) -> void:
	V.reset(g)
	_clear_artifacts(g)
	var tw = t.build(g)
	# 1. Fire trail from fire3 burn (es[1] is ahead at s=1.9; es[0] follows behind at s=1.0)
	var es: Array = V.enemies(g, 2, 1.0, 0.9, 1e6)
	es[0].base_speed = 1.5
	es[1].base_speed = 1.5
	var c_fire: Dictionary = g.rl.compile_recipe("fire3")
	g.combat.run_event(c_fire.ops, es[1], es[1].tile_pos(), g.combat.ctx_new(tw.tid, 0, null, 1.0))
	_step(g, 30, 0.05)  # 1.5s walk
	var fire_strips: Array = g.combat.fields.filter(func(f): return str(f.kind) == "fire_trail" and bool(f.get("strip", false)))
	t.check(fire_strips.size() == 1, "G2: fire3 burn creates one continuous fire_trail strip", "count=%d" % fire_strips.size())
	t.check(fire_strips.size() == 1 and (fire_strips[0].points as Array).size() >= 4,
		"G2: fire_trail strip accumulates continuous polyline points", str(fire_strips[0].points.size() if fire_strips.size() == 1 else 0))
	t.check(es[0].hp < 1e6, "G2: trailing enemy takes damage from continuous fire_trail strip", "hp=%.1f" % es[0].hp)

	# 2. Trailing from grafted fire3:fire_trail
	V.reset(g)
	es = V.enemies(g, 2, 1.0, 0.9, 1e6)
	es[0].base_speed = 1.5
	es[1].base_speed = 1.5
	var c_tr: Dictionary = g.rl.compile_recipe("electric3{chain:[fire3:fire_trail]}")
	g.combat.run_event(c_tr.ops, es[0], es[0].tile_pos(), g.combat.ctx_new(tw.tid, 0, null, 1.0))
	_step(g, 30, 0.05)
	var trailing_strips: Array = g.combat.fields.filter(func(f): return bool(f.get("strip", false)))
	t.check(trailing_strips.size() >= 1 and trailing_strips.size() <= 2, "G2: trailing creates one strip per trailing status", "strips=%d" % trailing_strips.size())


func _test_g3_growing_field_hits_and_vfx(g, t) -> void:
	V.reset(g)
	g.campaign.run.modifiers["run_v3"] = true
	_clear_artifacts(g)
	g.artifacts.add("V3_GROWING_FIELD")
	var tw = t.build(g)
	var center := Vector2(float(tw.cell.x), -float(tw.cell.y))
	var base_r := 0.8
	var dmg_op := {"family": "Damage", "uid": "test.grow.dmg", "params": {"amount": 20.0, "element": "fire"}, "slots": {}}
	g.combat.add_field({
		"pos": center, "r": base_r, "base_r": base_r, "left": 8.0, "dur": 8.0,
		"native": [dmg_op], "subs": [], "gen": 0, "kind": "fire_field", "element": "fire",
		"tower": tw.tid, "expand": 0.0, "next_tick": g.now + 4.2, "tick_interval": 1.0,
	})
	var f: Dictionary = g.combat.fields[0]
	var fid := int(f.fid)
	# Place enemy outside initial radius (0.8) but inside grown radius (0.8 * 1.6 = 1.28) at distance 1.15 tiles
	var es: Array = V.enemies(g, 1, 1.0, 0.5, 1000.0)
	es[0].navigation = null
	es[0].base_speed = 0.0
	es[0].global_position = Vector3((center.x + 1.15) * 2.0, 0.0, center.y * 2.0)
	g.combat.membership.moved(es[0], false)
	t.check(not f.members.has(es[0].eid), "G3: edge enemy starts outside initial field radius")

	# Advance 4.0 seconds (80 steps of 0.05s)
	_step(g, 80, 0.05)
	t.check(is_equal_approx(float(f.r), base_r * 1.6), "G3: field radius grows to base x 1.6 after 4 s", "r=%.3f want=%.3f" % [float(f.r), base_r * 1.6])
	t.check(f.members.has(es[0].eid), "G3: membership includes edge enemy after growth")
	var vfx_scale := float(g.vfx.field_nodes[fid].node.scale.x) if g.vfx.field_nodes.has(fid) else 0.0
	t.check(is_equal_approx(vfx_scale, 1.6), "G3: VFX field visual scale matches grown radius (1.6x)", "scale=%.3f" % vfx_scale)

	# Advance 0.3s so the tick at t=4.2 fires and hits the edge enemy
	_step(g, 6, 0.05)
	t.check(es[0].hp < 1000.0, "G3: edge enemy takes tick damage after field grows", "hp=%.1f" % es[0].hp)
	_clear_artifacts(g)


func _test_g4_piercer_bolt_pass_time(g, t) -> void:
	V.reset(g)
	_clear_artifacts(g)
	var prev_instant: bool = Bodies.instant
	Bodies.instant = false
	var tw = t.build(g)
	tw.body_id = "piercer"
	tw.body_grade = 2  # G2 piercer hits up to 3 targets, falloff 0.8
	tw.set_rune(g.rl.parse("fire1"))
	var origin := Vector2(float(tw.cell.x), -float(tw.cell.y))
	var es: Array = V.enemies(g, 3, 1.0, 0.5, 10000.0)
	for i in 3:
		es[i].navigation = null
		es[i].base_speed = 0.0
		var dist_tiles := 1.2 + float(i) * 1.5
		es[i].global_position = Vector3((origin.x + dist_tiles) * 2.0, 0.0, origin.y * 2.0)
		V.reveal(g, es[i].cell(), 5.0)
	Bodies.attack(tw, es[0], false, 1.0)
	t.check(g.combat.active_bolts.size() == 1, "G4: piercer launches an active piercing bolt")
	t.check(es[0].hp == 10000.0 and es[1].hp == 10000.0 and es[2].hp == 10000.0, "G4: bolt does not deal instant damage at t=0")
	var movers_pierce: Array = g.vfx.movers.filter(func(m): return str(m.get("kind", "")) == "pierce_bolt")
	t.check(movers_pierce.size() == 1, "G4: piercer spawns a visible pierce_bolt VFX mover")

	# Step until bolt passes enemy 0 (~0.15s) but before enemy 1 (~0.30s)
	_step(g, 4, 0.05)  # 0.20s -> dist 1.8 tiles (past 1.2, before 2.7)
	t.check(es[0].hp < 10000.0 and es[1].hp == 10000.0 and es[2].hp == 10000.0,
		"G4: bolt hits enemy 0 as it passes, before reaching enemy 1", "hps=%.1f/%.1f/%.1f" % [es[0].hp, es[1].hp, es[2].hp])

	# Step until bolt finishes range (~0.8s more)
	_step(g, 20, 0.05)
	var d0: float = 10000.0 - es[0].hp
	var d1: float = 10000.0 - es[1].hp
	var d2: float = 10000.0 - es[2].hp
	t.check(d0 > 0.0 and d1 > 0.0 and d2 > 0.0, "G4: bolt pierces all 3 enemies in line", "dmgs=%.2f/%.2f/%.2f" % [d0, d1, d2])
	t.check(is_equal_approx(d1 / d0, 0.8) and is_equal_approx(d2 / d0, 0.64),
		"G4: pierce falloff 0.8^k preserved across pass-time hits", "ratios=%.3f, %.3f" % [d1 / maxf(0.01, d0), d2 / maxf(0.01, d0)])
	Bodies.instant = prev_instant


func _test_g5_v3_camera_bounds_all_6_maps(g, t) -> void:
	for idx in range(1, 7):
		g.campaign.run.modifiers["run_v3"] = true
		g.campaign.run.modifiers.erase("roads_v1")
		g.campaign.run.modifiers.erase("layout_v5")
		g.campaign.run.map_index = idx
		g.campaign.run.modifiers["v3_map"] = g.v3_map_modifier(idx)
		g.seed_value = g.campaign.map_seed()
		g.rebuild_map()
		g.paused = true
		var all_ok := true
		var worst := ""
		for c in g.camps.camps:
			var cp: Vector3 = g.cell_world(Vector2i(c.cell))
			for off in [Vector3.ZERO, Vector3(6.0, 0, 0), Vector3(-6.0, 0, 0), Vector3(0, 0, 6.0), Vector3(0, 0, -6.0)]:
				var want: Vector3 = cp + off
				g.cam_rig.focus(want, 24.0)
				g.cam_rig.snap_now()
				if g.cam_rig._target.distance_to(want) > 0.05:
					all_ok = false
					worst = "map=%d camp=%s want=%s got=%s" % [idx, str(c.cell), str(want), str(g.cam_rig._target)]
					break
			if not all_ok:
				break
		t.check(all_ok, "G5: map %d (%s) camera bounds reach every camp + 3 tiles" % [idx, str(RunV3.map_info(idx).kind)], worst)


func _test_g7_v3_bestiary_intros(g, t) -> void:
	# Legacy account has ALL enemies marked seen in legacy seen_intros.enemies,
	# while v3 bestiary only has normal/fast/brute seen.
	var acc = Account.memory()
	acc.data["seen_intros"] = {"enemies": {"normal": true, "fast": true, "brute": true, "shielded": true, "mage": true}, "structures": {}, "bodies": {}}
	var best: Dictionary = RunV3.bestiary(acc)
	RunV3.note_seen(best, "normal")
	RunV3.note_seen(best, "fast")
	RunV3.note_seen(best, "brute")
	var prev_acc = g.account
	var prev_sandbox: bool = g.sandbox
	g.sandbox = false
	g.account = acc
	g.campaign.run.modifiers["run_v3"] = true
	var dir = preload("res://scripts/intro_director.gd").new()
	g.add_child(dir)
	dir.setup(g)
	dir.normal_enabled = true
	g.settings.introductions = true
	dir._offer("enemies", "fast", g.wb.castle_pos)
	t.check(dir.queue.is_empty(), "G7: v3 intro skips enemy already seen in RunV3.bestiary")
	dir._offer("enemies", "shielded", g.wb.castle_pos)
	t.check(dir.queue.size() == 1 and str(dir.queue[0].id) == "shielded",
		"G7: v3 intro queues bestiary-unseen enemy even when legacy seen_intros has it true", str(dir.queue))
	# Non-v3 run still respects legacy seen_intros.enemies unchanged.
	g.campaign.run.modifiers.erase("run_v3")
	var dir_old = preload("res://scripts/intro_director.gd").new()
	g.add_child(dir_old)
	dir_old.setup(g)
	dir_old.normal_enabled = true
	dir_old._offer("enemies", "shielded", g.wb.castle_pos)
	t.check(dir_old.queue.is_empty(), "G7: non-v3 run still uses legacy seen_intros.enemies")
	dir.queue_free()
	dir_old.queue_free()
	g.account = prev_acc
	g.sandbox = prev_sandbox


func _test_b2_legacy_v3_boss_save(g, t) -> void:
	# Simulate a Run v3 save made BEFORE the 2-camp boss map change (v3_map lacks "camps").
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run.modifiers.erase("roads_v1")
	g.campaign.run.modifiers.erase("layout_v5")
	g.campaign.run.map_index = 2
	g.campaign.run.modifiers["v3_map"] = {"kind": "boss", "index": 2}
	g.seed_value = g.campaign.map_seed()
	g.rebuild_map()
	t.check(g.camps.camps.size() == 1 and str(g.camps.camps[0].archetype) == "fortress" and int(g.camps.camps[0].attacks_total) == 6,
		"B2 save compat: pre-change v3 boss save loads with its old 1-camp fortress layout",
		"camps=%d arch=%s attacks=%d" % [g.camps.camps.size(), str(g.camps.camps[0].archetype), int(g.camps.camps[0].attacks_total)])
	var blob: Dictionary = JSON.parse_string(JSON.stringify(g.serialize()))
	t.check(g.saves.check(blob) == "", "B2 save compat: pre-change v3 boss save passes validator", g.saves.check(blob))

	# New v3 boss map gets 2 camps ["camp", "fortress"] and keeps double wave off.
	g.campaign.run.modifiers["v3_map"] = g.v3_map_modifier(2)
	g.rebuild_map()
	t.check(g.camps.camps.size() == 2 and str(g.camps.camps[0].archetype) == "camp" and str(g.camps.camps[1].archetype) == "fortress",
		"B2: new v3 boss map generates [camp, fortress]", str(g.camps.camps.map(func(c): return c.archetype)))
	t.check(not g.can_double_wave(), "B2: double wave stays disabled on 2-camp boss map")
