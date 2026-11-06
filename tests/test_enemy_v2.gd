extends RefCounted

const EnemyScript := preload("res://scripts/enemy.gd")
const EnemyAuras := preload("res://scripts/enemy_auras.gd")
const CampThreat := preload("res://scripts/camp_threat.gd")

func run(g, t) -> void:
	t.context = "enemy_system_v2"
	var original_spec: Dictionary = g.spec.duplicate(true)
	var original_now: float = g.now
	
	# -------------------------------------------------------------
	# 1. Aura no-stack, no buff on self/mage/boss, dies on mage death
	# -------------------------------------------------------------
	var mage1 := EnemyScript.new()
	mage1.kind = "mage"
	mage1.eid = 101
	mage1.aura = {"type": "haste", "radius": 3.0, "haste": 0.10}
	mage1.position = Vector3(0, 0, 0)
	
	var mage2 := EnemyScript.new()
	mage2.kind = "mage"
	mage2.eid = 102
	mage2.aura = {"type": "haste", "radius": 3.0, "haste": 0.15}
	mage2.position = Vector3(1.0, 0, 0) # within 3 tiles of ally
	
	var ally := EnemyScript.new()
	ally.kind = "normal"
	ally.eid = 201
	ally.base_speed = 1.0
	ally.position = Vector3(2.0, 0, 0) # within 3 tiles of both mages
	
	var boss := EnemyScript.new()
	boss.kind = "boss"
	boss.eid = 202
	boss.position = Vector3(1.5, 0, 0) # within 3 tiles
	
	var group := [mage1, mage2, ally, boss]
	EnemyAuras.update_auras(group)
	
	t.check(is_equal_approx(ally.haste, 0.15), "aura no-stack: strongest active haste aura only (0.15, not 0.25)")
	t.check(is_equal_approx(mage1.haste, 0.0) and is_equal_approx(mage2.haste, 0.0), "mage does not buff itself or other mages")
	t.check(is_equal_approx(boss.haste, 0.0), "mage does not buff bosses")
	
	# Speed formula: base * (1 + haste) * (1 - slow)
	t.check(is_equal_approx(ally.speed_factor(0.0), 1.15), "final speed haste boost: 1.0 * (1 + 0.15) = 1.15")
	ally.st["slow|test"] = {"pct": 0.20, "left": 5.0}
	t.check(is_equal_approx(ally.speed_factor(0.0), 0.80 * 1.15), "final speed combination: (1 - 0.20) * (1 + 0.15)")
	ally.st.clear()
	
	# Mage death immediately removes aura
	mage2.alive = false
	EnemyAuras.on_mage_death(mage2, group)
	t.check(is_equal_approx(ally.haste, 0.10), "mage death drops to next strongest active aura (0.10)")
	mage1.alive = false
	EnemyAuras.on_mage_death(mage1, group)
	t.check(is_equal_approx(ally.haste, 0.0), "all mages dead clears haste aura to 0")
	
	for e in group:
		e.free()
	
	# -------------------------------------------------------------
	# 2. Shielded: blocks negative statuses, separate shield_hit/hp_hit
	# -------------------------------------------------------------
	var shielded := EnemyScript.new()
	shielded.kind = "shielded"
	shielded.eid = 301
	shielded.hp = 100.0
	shielded.max_hp = 100.0
	shielded.shield = 50.0
	shielded.max_shield = 50.0
	shielded.armor = 0.0
	shielded.control_resist = 0.0
	g.add_child(shielded)
	
	var ctx: Dictionary = g.combat.ctx_new(0)
	g.combat.stats.clear()
	
	# Attempt to apply negative statuses while shield is up
	var burn_op := {"uid": "b1", "params": {"status": "burn", "dur": 5.0, "dps": 10.0}, "slots": {}}
	var slow_op := {"uid": "s1", "params": {"status": "slow", "dur": 5.0, "pct": 0.3}, "slots": {}}
	var poison_op := {"uid": "p1", "params": {"status": "poison", "dur": 5.0, "dps": 5.0}, "slots": {}}
	var wet_op := {"uid": "w1", "params": {"status": "wet", "dur": 5.0, "control_resist_down": 0.2}, "slots": {}}
	var push_op := {"uid": "f1", "params": {"dist": 2.0}, "slots": {}}
	
	g.combat.apply_status(shielded, burn_op, ctx)
	g.combat.apply_status(shielded, slow_op, ctx)
	g.combat.apply_status(shielded, poison_op, ctx)
	g.combat.apply_status(shielded, wet_op, ctx)
	g.combat.freeze(shielded, {}, 2.0, ctx, false)
	g.combat.push(shielded, push_op, ctx)
	
	t.check(shielded.st.is_empty(), "shield blocks negative statuses while shield is up")
	t.check(shielded.frozen_until < 0.0, "shield blocks freeze while shield is up")
	t.check(shielded.hp == 100.0, "shield prevents HP loss on blocked statuses")
	
	# Direct hit hitting shield only: shield_hit event, no HP loss
	g.combat.deal(shielded, 20.0, "physical", ctx)
	t.check(is_equal_approx(shielded.shield, 30.0), "damage hits shield directly: 50 -> 30")
	t.check(is_equal_approx(shielded.hp, 100.0), "HP does not drop while shield absorbs hit")
	t.check(int(g.combat.stats.get("shield_hit", 0)) == 1, "separate shield_hit event fired")
	t.check(int(g.combat.stats.get("hp_hit", 0)) == 0, "no hp_hit event when damage fully absorbed by shield")
	
	# -------------------------------------------------------------
	# 3. Overflow damage on break carries to HP & shield break fires once
	# -------------------------------------------------------------
	# Shield has 30 left. Deal 50 damage -> 30 breaks shield, 20 overflows to HP!
	g.combat.deal(shielded, 50.0, "physical", ctx)
	t.check(is_equal_approx(shielded.shield, 0.0), "shield breaks to 0.0")
	t.check(is_equal_approx(shielded.hp, 80.0), "overflow damage carries to HP: 100 - 20 = 80")
	t.check(int(g.combat.stats.get("shield_break", 0)) == 1, "shield break event fires once on break")
	t.check(int(g.combat.stats.get("hp_hit", 0)) == 1, "hp_hit event fires for the overflow portion")
	
	# Subsequent hit: shield is already broken, hits HP directly, break does not fire again
	g.combat.deal(shielded, 15.0, "physical", ctx)
	t.check(is_equal_approx(shielded.hp, 65.0), "subsequent hit reduces HP directly: 80 - 15 = 65")
	t.check(int(g.combat.stats.get("shield_break", 0)) == 1, "shield break does not fire repeatedly on subsequent hits")
	t.check(int(g.combat.stats.get("hp_hit", 0)) == 2, "second hit fires hp_hit directly")
	
	shielded.free()
	
	# -------------------------------------------------------------
	# 4. Budget stays within +-10% over many seeds
	# -------------------------------------------------------------
	var test_seeds := [3, 7, 11, 19, 23, 42, 101, 777, 9999, 54776]
	var budget_all_ok := true
	var min_observed_ratio := 1.0
	var max_observed_ratio := 1.0
	
	for s_val in test_seeds:
		for camp_i in 6:
			for w_in_c in range(1, 6):
				var g_wave: int = camp_i * 5 + w_in_c
				var wave_res: Dictionary = CampThreat.generate_wave(camp_i, w_in_c, g_wave, s_val, g.spec)
				var threat: float = float(wave_res.threat)
				var target: float = float(wave_res.target_budget)
				var ratio: float = threat / target
				min_observed_ratio = minf(min_observed_ratio, ratio)
				max_observed_ratio = maxf(max_observed_ratio, ratio)
				if ratio < 0.899 or ratio > 1.101:
					budget_all_ok = false
	
	t.check(budget_all_ok, "threat budget stays strictly within +-10%% across 10 seeds and 30 waves (min: %.3f, max: %.3f)" % [min_observed_ratio, max_observed_ratio])
	
	# -------------------------------------------------------------
	# 5. Caps respected and introduction order teaches alone
	# -------------------------------------------------------------
	var caps_all_ok := true
	var camp1_has_specials := false
	var camp2_has_shield_or_support := false
	var camp3_has_mage_or_support := false
	
	for s_val in test_seeds:
		for camp_i in 6:
			var templates: Array = CampThreat.get_camp_templates(g.spec)
			var templ: Dictionary = templates[camp_i % templates.size()]
			var caps: Dictionary = templ.caps
			
			for w_in_c in range(1, 6):
				var g_wave: int = camp_i * 5 + w_in_c
				var wave_res: Dictionary = CampThreat.generate_wave(camp_i, w_in_c, g_wave, s_val, g.spec)
				var counts: Dictionary = wave_res.special_counts
				
				for sp_kind in ["mage", "shielded", "support"]:
					if int(counts.get(sp_kind, 0)) > int(caps.get(sp_kind, 0)):
						caps_all_ok = false
				
				if camp_i == 0 and (counts.get("mage", 0) > 0 or counts.get("shielded", 0) > 0 or counts.get("support", 0) > 0):
					camp1_has_specials = true
				if camp_i == 1 and (counts.get("shielded", 0) > 0 or counts.get("support", 0) > 0):
					camp2_has_shield_or_support = true
				if camp_i == 2 and (counts.get("mage", 0) > 0 or counts.get("support", 0) > 0):
					camp3_has_mage_or_support = true
	
	t.check(caps_all_ok, "simultaneously active special unit caps strictly respected across all seeds")
	t.check(not camp1_has_specials, "Camp 1 has zero special units (fundamentals alone)")
	t.check(not camp2_has_shield_or_support, "Camp 2 introduces Mage alone without Shielded or Support")
	t.check(not camp3_has_mage_or_support, "Camp 3 introduces Shielded alone without Mage or Support")
	
	# Special units do NOT scale with normal count multiplier
	var schedule_res: Array = g.campaign.schedule(10, ["normal", "fast", "mage", "boss"], [0.2, 0.2, 0.2, 0.2])
	var scheduled_troops: Array = schedule_res[0]
	var mage_count := scheduled_troops.count("mage")
	var boss_count := scheduled_troops.count("boss")
	t.check(mage_count == 1 and boss_count == 1, "special units do NOT scale with count multiplier (mage count %d == 1)" % mage_count)
	
	# -------------------------------------------------------------
	# 6. Per-type scaling curves and per-axis caps
	# -------------------------------------------------------------
	var spec_v2: Dictionary = g.spec.duplicate(true)
	spec_v2["waves"]["scaling_mode"] = "per_type"
	
	var norm_w1 := EnemyScript.new()
	norm_w1.setup(1, "normal", 10.0, g.wb.curve, spec_v2, 1, 1)
	
	var norm_w6 := EnemyScript.new()
	norm_w6.setup(2, "normal", 10.0, g.wb.curve, spec_v2, 6, 1) # Camp 2, camp_idx = 1
	
	var expected_hp_w6: float = norm_w1.max_hp * (1.0 + 0.12 * 1.0)
	t.check(is_equal_approx(norm_w6.max_hp, expected_hp_w6), "per-type linear camp HP scaling: base * (1 + 0.12*1)")
	
	# Caps test: brute armor cap
	var brute_high := EnemyScript.new()
	brute_high.setup(3, "brute", 10.0, g.wb.curve, spec_v2, 30, 2) # high wave / map
	t.check(brute_high.armor <= brute_high.armor_cap, "armor strictly capped by armor_cap (%.2f <= %.2f)" % [brute_high.armor, brute_high.armor_cap])
	t.check(brute_high.control_resist <= brute_high.control_resist_cap, "control_resist strictly capped by control_resist_cap (%.2f <= %.2f)" % [brute_high.control_resist, brute_high.control_resist_cap])
	t.check(brute_high.base_speed <= brute_high.speed_cap, "speed strictly capped by speed_cap (%.2f <= %.2f)" % [brute_high.base_speed, brute_high.speed_cap])
	
	norm_w1.free()
	norm_w6.free()
	brute_high.free()
	
	g.spec = original_spec
	g.now = original_now
	t.finish()
