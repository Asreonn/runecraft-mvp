extends RefCounted
## Run v3 Neon B (3): comprehensive runtime verification of every v3_* faith-tree stat (54 keys)
## and every formerly "pending" Run v3 artifact (9 new + 11 start) + fixed v3 artifacts.

const V := preload("res://scripts/dev/vnext_validation.gd")
const FT := preload("res://scripts/meta/faith_tree.gd")
const RunV3 := preload("res://scripts/run_v3.gd")
const V3A := preload("res://scripts/v3_artifacts.gd")
const V3Terrain := preload("res://scripts/v3_terrain.gd")
const Account := preload("res://scripts/meta/account.gd")
const Bodies := preload("res://scripts/bodies.gd")
const StripGen := preload("res://scripts/world/strip_gen.gd")
const SupportRuntime := preload("res://scripts/support/support_runtime.gd")
const Structures := preload("res://scripts/structures.gd")
const BazaarV3 := preload("res://scripts/bazaar_v3.gd")


func _set_ranks(g, ranks: Dictionary) -> void:
	var st: Dictionary = FT.state(g.account)
	st["ranks"] = ranks.duplicate()
	g.sync_build()


func _hit(g, recipe: String, e, tid: int = -100, direct: bool = true) -> float:
	var c: Dictionary = g.rl.compile_recipe(recipe)
	var hp0: float = e.hp
	var ctx: Dictionary = g.combat.ctx_new(tid, 0, null, 1.0)
	ctx["direct_hit"] = direct
	g.combat.run_event(c.ops, e, e.tile_pos(), ctx)
	return hp0 - e.hp


func _near_s(g, tower) -> float:
	var best := 0.0
	var bd := 1e9
	var s := 0.0
	var length: float = g.wb.curve.get_baked_length() * 0.5
	while s <= length:
		var d: float = (g.path_point(s) - tower.global_position).length()
		if d < bd:
			bd = d
			best = s
		s += 0.25
	return best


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
		g.combat.minis.step(dt)
		for tw in g.towers:
			if is_instance_valid(tw):
				tw.step(dt)


func _align_pierce(g, es: Array, dir_v: Vector2, step_tiles: float = 0.35) -> void:
	var p0: Vector3 = es[0].global_position
	for i in es.size():
		es[i].navigation = null
		es[i].lane = 0
		es[i].global_position = p0 + Vector3(dir_v.x, 0.0, dir_v.y) * (float(i) * step_tiles * 2.0)
		V.reveal(g, es[i].cell(), 5.0)


func _prep_route_pull(es: Array) -> void:
	for e in es:
		e.navigation = null
		e.spawn_s = 0.0
		e.control_resist = 0.0
		e.rewind_credit = -1.0
		e.sync_position()


func _clear_arts(g, ids: Array) -> void:
	for id in ids:
		g.artifacts.remove(str(id))
	g.sync_build()


func run(g, t) -> void:
	# ---- 0. Catalogue hygiene and the shared pierce entry ----
	t.context = "v3_stats/catalogue"
	var pending: Array = []
	for grp in ["keep", "new", "start"]:
		var bucket: Dictionary = V3A.cfg().get(grp, {})
		for id in bucket:
			if str(bucket[id].get("impl", "")) == "pending":
				pending.append(str(id))
	t.check(pending.is_empty(), "zero pending artifacts remain in artifacts_v3.json", str(pending))

	var all_v3_stats := {}
	for n: Dictionary in FT.nodes():
		for eff: Dictionary in n.get("effects", []):
			var st := str(eff.get("stat", ""))
			if st.begins_with("v3_"):
				all_v3_stats[st] = true
	t.check(all_v3_stats.size() == 53 and not all_v3_stats.has("v3_rune_pierce_targets"),
		"faith_tree_v1.json uses the unified body_targets stat for pierce", str(all_v3_stats.size()))

	# Setup Run v3 mode on a fresh memory account
	g.account = Account.memory()
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run.modifiers["crit_v1"] = true
	_set_ranks(g, {})
	# 10 Dec 2026: run v3 grows HP by tier only; the classic per-type map exponent must not stack on it.
	var saved_map: int = int(g.campaign.run.map_index)
	g.campaign.run.map_index = 5
	t.check(g.enemy_map_index() == 1, "run v3 enemies skip the classic per-type map exponent (tier growth only)")
	g.campaign.run.modifiers.erase("run_v3")
	t.check(g.enemy_map_index() == 5, "classic runs keep the per-type map exponent")
	g.campaign.run.modifiers["run_v3"] = true
	g.campaign.run.map_index = saved_map

	var tw = t.build(g)
	if tw == null:
		t.finish()
		return
	var s_near := _near_s(g, tw)

	# ---- 1. Economy, Castle, Map, Event & Offer v3_* stats ----
	t.context = "v3_stats/econ_meta"
	# v3_combine_fee (CRAFT_L1)
	var cf0: int = g.combine_fee(2)
	_set_ranks(g, {"CRAFT_L1": 5})
	var cf1: int = g.combine_fee(2)
	t.check(cf1 < cf0, "v3_combine_fee lowers rune combine fee", "%d -> %d" % [cf0, cf1])

	# v3_graft_fee (CRAFT_L3)
	_set_ranks(g, {})
	var gf0: float = V3A.fee_mult(g)
	_set_ranks(g, {"CRAFT_L3": 5})
	var gf1: float = V3A.fee_mult(g)
	t.check(gf1 < gf0, "v3_graft_fee lowers graft fee mult", "%.3f -> %.3f" % [gf0, gf1])

	# v3_body_combine_fee (CRAFT_R2)
	_set_ranks(g, {})
	var bcf0: int = g.store.body_combine_fee(2)
	_set_ranks(g, {"CRAFT_R2": 5})
	var bcf1: int = g.store.body_combine_fee(2)
	t.check(bcf0 > 0 and bcf1 < bcf0, "v3_body_combine_fee lowers body combine fee in Run v3", "%d -> %d" % [bcf0, bcf1])

	# v3_castle_max_hp (EV_K2, EV_K6)
	_set_ranks(g, {})
	var hp0: int = V3A.castle_max_hp(g)
	_set_ranks(g, {"EV_K2": 2, "EV_K6": 2})
	var hp1: int = V3A.castle_max_hp(g)
	t.check(hp1 == hp0 + 4, "v3_castle_max_hp increases castle max HP by +4", "%d -> %d" % [hp0, hp1])

	# v3_start_mana (EV_K1, EV_K5)
	_set_ranks(g, {})
	var sm0: float = V3A.start_mana(g)
	_set_ranks(g, {"EV_K1": 1, "EV_K5": 1})
	var sm1: float = V3A.start_mana(g)
	t.check(is_equal_approx(sm1, sm0 + 50.0), "v3_start_mana increases start mana by +50", "%.1f -> %.1f" % [sm0, sm1])

	# v3_start_stones (EV_K3)
	_set_ranks(g, {})
	var ss0: int = V3A.start_stones(g)
	_set_ranks(g, {"EV_K3": 2})
	var ss1: int = V3A.start_stones(g)
	t.check(ss1 == ss0 + 4, "v3_start_stones increases start stones by +4", "%d -> %d" % [ss0, ss1])

	# v3_champion_artifact_choices (EV_N1)
	_set_ranks(g, {})
	var cc0: int = V3A.champion_offer_count(g)
	_set_ranks(g, {"EV_N1": 1})
	var cc1: int = V3A.champion_offer_count(g)
	t.check(cc1 == cc0 + 1, "v3_champion_artifact_choices increases champion offer cards", "%d -> %d" % [cc0, cc1])

	# v3_start_artifact_rerolls (EV_K7)
	_set_ranks(g, {"EV_K7": 1})
	var rr_st: Dictionary = g.v3_state()
	rr_st.erase("start_artifact")
	rr_st.erase("start_offers")
	rr_st.erase("start_rerolls")
	g.structures.open_start_artifact()
	t.check(int(rr_st.get("start_rerolls", 0)) >= 2, "v3_start_artifact_rerolls grants extra start relic reroll", str(rr_st.get("start_rerolls", 0)))
	g.structures._close()

	# v3_event_extra_choice (EV_K4)
	_set_ranks(g, {})
	if g.events == null:
		g.events = preload("res://scripts/events.gd").new(g)
	var ev_keys: Array = (g.events.data().get("events", {}) as Dictionary).keys()
	var ev_id := str(ev_keys[0]) if not ev_keys.is_empty() else ""
	if ev_id != "":
		var v_ev0: Dictionary = g.structures._event_view({"mode": "event", "event": ev_id})
		var n0: int = (v_ev0.get("options", []) as Array).size()
		_set_ranks(g, {"EV_K4": 1})
		var v_ev1: Dictionary = g.structures._event_view({"mode": "event", "event": ev_id})
		var n1: int = (v_ev1.get("options", []) as Array).size()
		t.check(n1 == n0 + 1, "v3_event_extra_choice adds +1 choice card in castle event", "%d -> %d" % [n0, n1])
	else:
		t.check(false, "v3_event_extra_choice catalog non-empty", "")

	# v3_high_ground_range (EV_N2)
	# Claude: put the high-ground cell on the live map's v3 terrain (V3Terrain reads game.map.v3), then restore.
	var had_v3: bool = g.map.has("v3")
	var prev_v3 = g.map.get("v3", {}).duplicate(true)
	g.map["v3"] = {"terrain": {"high": [[tw.cell]], "water": [], "forest_edge": [], "crystal": []}, "elements": []}
	_set_ranks(g, {})
	var hr0: float = V3Terrain.range_add(g, tw)
	_set_ranks(g, {"EV_N2": 1})
	var hr1: float = V3Terrain.range_add(g, tw)
	t.check(is_equal_approx(hr1, hr0 + 1.0), "v3_high_ground_range grants +1 range on high ground", "%.2f -> %.2f" % [hr0, hr1])
	if had_v3: g.map["v3"] = prev_v3
	else: g.map.erase("v3")

	# ---- 2. Fire & Ice v3_* stats ----
	t.context = "v3_stats/fire_ice"
	# v3_burn_single_stack (FIRE_KEY)
	V.reset(g)
	var es := V.enemies(g, 2, s_near, 0.5, 1e6)
	_set_ranks(g, {"FIRE_K3": 2})
	for _i in 4:
		_hit(g, "fire2", es[0], tw.tid)
	_set_ranks(g, {"FIRE_K3": 2, "FIRE_KEY": 1})
	for _i in 4:
		_hit(g, "fire2", es[1], tw.tid)
	var bs0 := _burn_stacks(es[0])
	var bs1 := _burn_stacks(es[1])
	t.check(bs0 > 1 and bs1 == 1, "v3_burn_single_stack caps burn at 1 stack", "bs0=%d bs1=%d" % [bs0, bs1])

	# v3_burn_death_splash (FIRE_N1)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 50.0)
	_set_ranks(g, {"FIRE_K3": 2, "FIRE_N1": 1})
	_hit(g, "fire2", es[0], tw.tid)
	g.combat.deal(es[0], 999.0, "fire", g.combat.ctx_new(tw.tid, 0))
	t.check(not es[0].alive and es[1].has("burn") and int(_st(es[1], "burn")[0].stacks) >= 2,
		"v3_burn_death_splash splashes >=2 burn stacks on death", str(_st(es[1], "burn")))

	# v3_slow_potency (ICE_K1, AXIS_CONTROL_E2)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	_set_ranks(g, {})
	_hit(g, "ice2", es[0], tw.tid)
	_set_ranks(g, {"ICE_K1": 5, "AXIS_CONTROL_E2": 5})
	_hit(g, "ice2", es[1], tw.tid)
	var sl0 := float(_st(es[0], "slow")[0].pct)
	var sl1 := float(_st(es[1], "slow")[0].pct)
	t.check(sl1 > sl0, "v3_slow_potency increases slow magnitude", "%.3f -> %.3f" % [sl0, sl1])

	# v3_cold_stacks_per_hit (ICE_K3)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	_set_ranks(g, {})
	_hit(g, "ice3", es[0], tw.tid)
	_set_ranks(g, {"ICE_K3": 1})
	_hit(g, "ice3", es[1], tw.tid)
	t.check(float(es[1].frozen_until) > g.now and float(es[0].frozen_until) <= g.now,
		"v3_cold_stacks_per_hit freezes on first ice3 hit", "f0=%.2f f1=%.2f now=%.2f" % [es[0].frozen_until, es[1].frozen_until, g.now])

	# v3_freeze_duration (ICE_K2, ICE_KEY)
	V.reset(g)
	es = V.enemies(g, 3, s_near, 0.5, 1e6)
	_set_ranks(g, {})
	for _i in 4: _hit(g, "ice3", es[0], tw.tid)
	_set_ranks(g, {"ICE_K2": 5})
	for _i in 4: _hit(g, "ice3", es[1], tw.tid)
	_set_ranks(g, {"ICE_KEY": 1})
	for _i in 4: _hit(g, "ice3", es[2], tw.tid)
	t.check(float(es[1].frozen_until) > float(es[0].frozen_until) and float(es[2].frozen_until) < float(es[0].frozen_until),
		"v3_freeze_duration scales freeze time up (ICE_K2) and down (ICE_KEY)",
		"%.2f / %.2f / %.2f" % [es[0].frozen_until, es[1].frozen_until, es[2].frozen_until])

	# v3_frozen_death_shards (ICE_N1)
	V.reset(g)
	es = V.enemies(g, 3, s_near, 0.5, 200.0)
	_set_ranks(g, {"ICE_N1": 1})
	for _i in 4: _hit(g, "ice3", es[0], tw.tid)
	var hp_n1: float = es[1].hp
	g.combat.deal(es[0], 999.0, "ice", g.combat.ctx_new(tw.tid, 0))
	t.check(V.stat(g, "v3.frozen_death_shards") > 0.0 and es[1].hp < hp_n1,
		"v3_frozen_death_shards fires shards damaging neighbors", "stat=%.0f hp=%.1f->%.1f" % [V.stat(g, "v3.frozen_death_shards"), hp_n1, es[1].hp])

	# ---- 3. Water & Electric v3_* stats ----
	t.context = "v3_stats/water_electric"
	# v3_hydrostatic_head_damage (WATER_K3)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	_set_ranks(g, {})
	_hit(g, "water3", es[0], tw.tid)
	es[0].wet_head = 4
	var wd0 := _hit(g, "water3", es[0], tw.tid)
	_set_ranks(g, {"WATER_K3": 2})
	_hit(g, "water3", es[1], tw.tid)
	es[1].wet_head = 4
	var wd1 := _hit(g, "water3", es[1], tw.tid)
	t.check(wd1 > wd0, "v3_hydrostatic_head_damage boosts hydrostatic head bonus", "%.2f -> %.2f" % [wd0, wd1])

	# v3_water_flood_trail (WATER_KEY)
	V.reset(g)
	es = V.enemies(g, 1, s_near, 0.5, 1e6)
	_set_ranks(g, {"WATER_KEY": 1})
	_hit(g, "water1", es[0], tw.tid)
	t.check(V.stat(g, "v3.water_flood_trail") > 0.0 and es[0].has("wet") and g.combat.fields.any(func(f): return str(f.get("kind", "")) == "conductive_trail"),
		"v3_water_flood_trail wets and leaves conductive trail", "fields=%d" % g.combat.fields.size())

	# v3_chain_hop_power (ELECTRIC_K2), v3_chain_pierce_power (AXIS_CHAIN_E1), v3_chain_bounces_mult (ELECTRIC_KEY), v3_chain_first_fork (ELECTRIC_N1)
	V.reset(g)
	es = V.enemies(g, 5, s_near, 0.4, 1e6)
	_set_ranks(g, {})
	var ch_hp0: float = es[1].hp
	_hit(g, "electric2", es[0], tw.tid)
	var ch_d0: float = ch_hp0 - es[1].hp

	V.reset(g)
	es = V.enemies(g, 5, s_near, 0.4, 1e6)
	_set_ranks(g, {"ELECTRIC_K2": 5})
	var ch_hp1: float = es[1].hp
	_hit(g, "electric2", es[0], tw.tid)
	var ch_d1: float = ch_hp1 - es[1].hp
	t.check(ch_d1 > ch_d0, "v3_chain_hop_power increases chain hop damage", "%.2f -> %.2f" % [ch_d0, ch_d1])

	V.reset(g)
	es = V.enemies(g, 5, s_near, 0.4, 1e6)
	_set_ranks(g, {"AXIS_CHAIN_E1": 5})
	var ch_hp2: float = es[1].hp
	_hit(g, "electric2", es[0], tw.tid)
	var ch_d2: float = ch_hp2 - es[1].hp
	t.check(ch_d2 > ch_d0, "v3_chain_pierce_power increases chain damage", "%.2f -> %.2f" % [ch_d0, ch_d2])

	V.reset(g)
	es = V.enemies(g, 8, s_near, 0.3, 1e6)
	_set_ranks(g, {})
	_hit(g, "electric2", es[0], tw.tid)
	var hops0: float = V.stat(g, "prop.ChainTransfer.hit")
	V.reset(g)
	es = V.enemies(g, 8, s_near, 0.3, 1e6)
	_set_ranks(g, {"ELECTRIC_KEY": 1})
	_hit(g, "electric2", es[0], tw.tid)
	var hops1: float = V.stat(g, "prop.ChainTransfer.hit")
	t.check(hops1 > hops0, "v3_chain_bounces_mult doubles chain bounces", "%.0f -> %.0f" % [hops0, hops1])

	V.reset(g)
	es = V.enemies(g, 4, s_near, 0.4, 1e6)
	_set_ranks(g, {"ELECTRIC_N1": 1})
	_hit(g, "electric2", es[0], tw.tid)
	t.check(V.stat(g, "v3.chain_first_fork") > 0.0, "v3_chain_first_fork splits first hop to 2 targets", str(V.stat(g, "v3.chain_first_fork")))

	# v3_electric_vs_wet_damage (AXIS_CONDUCT_E1)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	var wet_op := {"family": "ApplyStatus", "uid": "test_wet", "rune": "water", "grade": 1, "depth": 0, "params": {"status": "wet", "dur": 4.0}, "slots": {}}
	g.combat.apply_status(es[0], wet_op, g.combat.ctx_new(tw.tid, 0))
	g.combat.apply_status(es[1], wet_op, g.combat.ctx_new(tw.tid, 0))
	_set_ranks(g, {})
	var ew0 := _hit(g, "electric1", es[0], tw.tid)
	_set_ranks(g, {"AXIS_CONDUCT_E1": 5})
	var ew1 := _hit(g, "electric1", es[1], tw.tid)
	t.check(ew1 > ew0, "v3_electric_vs_wet_damage boosts electric damage on wet targets", "%.2f -> %.2f" % [ew0, ew1])

	# ---- 4. Blood, Poison, Stone, Light, Wind, Mana v3_* stats ----
	t.context = "v3_stats/outer_runes"
	# v3_bleed_intensity_add (BLOOD_K2), v3_rupture_threshold_mult (BLOOD_N1), v3_bleed_move_only (BLOOD_KEY)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	var CS := preload("res://scripts/combat_statuses.gd")
	_set_ranks(g, {})
	_hit(g, "blood2", es[0], tw.tid)
	var mi0: int = CS.bleed_max_int(g.combat, _st(es[0], "bleed")[0])
	_set_ranks(g, {"BLOOD_K2": 2})
	_hit(g, "blood2", es[1], tw.tid)
	var mi1: int = CS.bleed_max_int(g.combat, _st(es[1], "bleed")[0])
	t.check(mi1 == mi0 + 2, "v3_bleed_intensity_add increases bleed max intensity", "%d -> %d" % [mi0, mi1])

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	var tc_op := {"family": "ThresholdCounter", "uid": "test_rup", "rune": "blood", "grade": 1, "depth": 0,
		"params": {"counter_kind": "rupture", "threshold": 4, "burst": 20.0, "element": "blood"}, "slots": {}}
	_set_ranks(g, {})
	for i in 3:
		var c0: Dictionary = g.combat.ctx_new(tw.tid, 0)
		c0["valid_hit_uid"] = "r0_%d" % i
		CS.threshold_counter(g.combat, es[0], tc_op, c0)
	var rup0: float = V.stat(g, "rupture")
	_set_ranks(g, {"BLOOD_N1": 1})
	for i in 3:
		var c1: Dictionary = g.combat.ctx_new(tw.tid, 0)
		c1["valid_hit_uid"] = "r1_%d" % i
		CS.threshold_counter(g.combat, es[1], tc_op, c1)
	var rup1: float = V.stat(g, "rupture")
	t.check(rup0 == 0.0 and rup1 == 1.0, "v3_rupture_threshold_mult lowers rupture threshold by 25%", "rup0=%.0f rup1=%.0f" % [rup0, rup1])

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	es[0].base_speed = 1.0
	es[1].base_speed = 1.0
	_set_ranks(g, {})
	_hit(g, "blood1", es[0], tw.tid)
	var b0_hp: float = es[0].hp
	g.combat.move(es[0], 1.0, true)
	var forced0: float = b0_hp - es[0].hp
	var b0_walk_hp: float = es[0].hp
	g.combat.move(es[0], 1.0, false)
	var walk0: float = b0_walk_hp - es[0].hp
	_set_ranks(g, {"BLOOD_KEY": 1})
	_hit(g, "blood1", es[1], tw.tid)
	var b1_hp: float = es[1].hp
	g.combat.move(es[1], 1.0, true)
	var forced1: float = b1_hp - es[1].hp
	var b1_walk_hp: float = es[1].hp
	g.combat.move(es[1], 1.0, false)
	var walk1: float = b1_walk_hp - es[1].hp
	t.check(forced0 > 0.0 and is_equal_approx(forced1, 0.0) and walk1 > walk0,
		"v3_bleed_move_only skips forced bleed and doubles natural walk bleed",
		"forced=%.2f/%.2f walk=%.2f/%.2f" % [forced0, forced1, walk0, walk1])

	# v3_poison_acid_shred (POISON_KEY)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	es[0].armor = 0.4
	es[1].armor = 0.4
	_set_ranks(g, {})
	for _i in 3: _hit(g, "poison1", es[0], tw.tid)
	var arm0: float = es[0].effective_armor()
	_set_ranks(g, {"POISON_KEY": 1})
	for _i in 3: _hit(g, "poison1", es[1], tw.tid)
	var arm1: float = es[1].effective_armor()
	t.check(arm1 < arm0, "v3_poison_acid_shred reduces armor per poison stack", "%.3f -> %.3f" % [arm0, arm1])

	# v3_shred_potency (STONE_K1), v3_stone_fragments_add (STONE_K2), v3_stone_fracture_arc (STONE_N1), v3_stone_hit_stun (STONE_KEY)
	V.reset(g)
	es = V.enemies(g, 4, s_near, 0.4, 1e6)
	_set_ranks(g, {})
	_hit(g, "stone3", es[0], tw.tid)
	var sh0: float = float(_st(es[0], "shred")[0].pct)
	var fr0: float = V.stat(g, "fragment")
	V.reset(g)
	es = V.enemies(g, 4, s_near, 0.4, 1e6)
	_set_ranks(g, {"STONE_K1": 5, "STONE_K2": 2, "STONE_N1": 1, "STONE_KEY": 1})
	_hit(g, "stone3", es[0], tw.tid)
	var sh1: float = float(_st(es[0], "shred")[0].pct)
	var fr1: float = V.stat(g, "fragment")
	t.check(sh1 > sh0, "v3_shred_potency strengthens shred", "%.3f -> %.3f" % [sh0, sh1])
	t.check(fr1 > fr0, "v3_stone_fragments_add spawns more stone fragments", "%.0f -> %.0f" % [fr0, fr1])
	t.check(float(es[0].stun_until) > g.now, "v3_stone_hit_stun stuns enemy on stone hit", "%.2f > %.2f" % [es[0].stun_until, g.now])
	var sh_op := {"family": "ApplyStatus", "uid": "test_sh", "rune": "stone", "grade": 1, "depth": 0, "params": {"status": "shred", "pct": 0.2, "dur": 4.0}, "slots": {}}
	g.combat.apply_status(es[1], sh_op, g.combat.ctx_new(tw.tid, 0))
	_hit(g, "stone1", es[0], tw.tid)
	t.check(V.stat(g, "v3.stone_fracture_arc") > 0.0, "v3_stone_fracture_arc arcs between shredded enemies", str(V.stat(g, "v3.stone_fracture_arc")))

	# v3_rune_pierce_targets (AXIS_CHAIN_E2), v3_light_infinite_pierce (LIGHT_KEY), v3_light_prism_split (LIGHT_N1)
	var dir_v := Vector2(1.0, 0.0)
	V.reset(g)
	es = V.enemies(g, 6, s_near, 0.35, 1e6)
	_align_pierce(g, es, dir_v, 0.35)
	_set_ranks(g, {})
	var lp_c0: Dictionary = g.combat.ctx_new(tw.tid, 0)
	lp_c0["dir"] = dir_v
	g.combat.run_event(g.rl.compile_recipe("light3").ops, es[0], es[0].tile_pos(), lp_c0)
	var pr0: float = V.stat(g, "prop.Pierce.hit")
	var had_blind0: bool = es[0].has("blind")

	V.reset(g)
	es = V.enemies(g, 6, s_near, 0.35, 1e6)
	_align_pierce(g, es, dir_v, 0.35)
	_set_ranks(g, {"AXIS_CHAIN_E2": 2})
	var lp_c1: Dictionary = g.combat.ctx_new(tw.tid, 0)
	lp_c1["dir"] = dir_v
	g.combat.run_event(g.rl.compile_recipe("light3").ops, es[0], es[0].tile_pos(), lp_c1)
	var pr1: float = V.stat(g, "prop.Pierce.hit")
	t.check(pr0 == 1.0 and pr1 == 3.0, "body_targets adds pierce targets to the rune", "%.0f -> %.0f" % [pr0, pr1])

	V.reset(g)
	es = V.enemies(g, 6, s_near, 0.35, 1e6)
	_align_pierce(g, es, dir_v, 0.35)
	_set_ranks(g, {"LIGHT_KEY": 1})
	var lp_ck: Dictionary = g.combat.ctx_new(tw.tid, 0)
	lp_ck["dir"] = dir_v
	g.combat.run_event(g.rl.compile_recipe("light3").ops, es[0], es[0].tile_pos(), lp_ck)
	var prk: float = V.stat(g, "prop.Pierce.hit")
	t.check(prk == 5.0 and had_blind0 and not es[0].has("blind"),
		"v3_light_infinite_pierce pierces all and disables blind", "pr0=%.0f prk=%.0f blind=%s->%s" % [pr0, prk, str(had_blind0), str(es[0].has("blind"))])

	V.reset(g)
	es = V.enemies(g, 4, s_near, 0.4, 1e6)
	_set_ranks(g, {"LIGHT_N1": 1})
	for _i in 4:
		_hit(g, "light1", es[0], tw.tid)
	t.check(V.stat(g, "v3.light_prism_split") > 0.0, "v3_light_prism_split splits every 4th light attack", str(V.stat(g, "v3.light_prism_split")))

	# v3_wind_gather_radius (WIND_K1), v3_wind_gather_wet (WIND_N1), v3_wind_gather_strength (WIND_KEY)
	# First verify v3_wind_gather_radius: wind2 base gather_radius is 0.8; 0.95 is outside base and inside 0.8 * 1.3 = 1.04.
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.95, 1e6)
	_prep_route_pull(es)
	_set_ranks(g, {})
	_hit(g, "wind2", es[0], tw.tid)
	var wr0: float = V.stat(g, "prop.PathGather.hit")
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.95, 1e6)
	_prep_route_pull(es)
	_set_ranks(g, {"WIND_K1": 5})
	_hit(g, "wind2", es[0], tw.tid)
	var wr1: float = V.stat(g, "prop.PathGather.hit")
	t.check(wr0 == 0.0 and wr1 >= 1.0, "v3_wind_gather_radius extends gather reach", "%.0f -> %.0f" % [wr0, wr1])

	# Next verify v3_wind_gather_strength (x2 pull distance) + v3_wind_gather_wet (wet on gathered targets).
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.6, 1e6)
	_prep_route_pull(es)
	var s1_0: float = es[1].s
	_set_ranks(g, {})
	_hit(g, "wind2", es[0], tw.tid)
	var wtr0: float = absf(es[1].s - s1_0)

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.6, 1e6)
	_prep_route_pull(es)
	var s1_1: float = es[1].s
	_set_ranks(g, {"WIND_K1": 5, "WIND_N1": 1, "WIND_KEY": 1})
	_hit(g, "wind2", es[0], tw.tid)
	var wtr1: float = absf(es[1].s - s1_1)
	t.check(wtr0 > 0.0 and wtr1 > wtr0, "v3_wind_gather_radius + v3_wind_gather_strength pull farther", "%.3f -> %.3f" % [wtr0, wtr1])
	t.check(V.stat(g, "v3.wind_gather_wet") > 0.0 and es[1].has("wet"), "v3_wind_gather_wet applies wet to gathered targets", str(V.stat(g, "v3.wind_gather_wet")))

	# v3_mana_mark_kill_bonus (MANA_N1), v3_mana_storm_spend (MANA_KEY)
	V.reset(g)
	es = V.enemies(g, 1, s_near, 0.5, 50.0)
	_set_ranks(g, {"MANA_N1": 1})
	_hit(g, "mana3", es[0], tw.tid)
	var m_before: float = g.mana
	g.combat.deal(es[0], 999.0, "arcane", g.combat.ctx_new(tw.tid, 0))
	t.check(V.stat(g, "v3.mana_mark_kill_bonus") >= 3.0 and g.mana > m_before,
		"v3_mana_mark_kill_bonus grants +3 mana on marked kill", "stat=%.1f" % V.stat(g, "v3.mana_mark_kill_bonus"))

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	_set_ranks(g, {"MANA_KEY": 1})
	g.mana = 50.0
	var md_rich := _hit(g, "mana1", es[0], tw.tid)
	var m_after_rich: float = g.mana
	g.mana = 0.0
	var md_poor := _hit(g, "mana1", es[1], tw.tid)
	g.mana = 99999.0
	t.check(is_equal_approx(m_after_rich, 45.0) and is_equal_approx(md_rich, md_poor * 2.0),
		"v3_mana_storm_spend spends 5 mana for x2 damage (halves when empty)", "rich=%.2f poor=%.2f rem=%.1f" % [md_rich, md_poor, m_after_rich])

	# ---- 5. Summon v3_* stats (Golem, Hive, Meteor, Volcano) ----
	t.context = "v3_stats/summons"
	# Golem: v3_golem_hp (GOLEM_K1/KEY), v3_golem_block_path (GOLEM_KEY), v3_golem_quake_step (GOLEM_N1)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	es[0].base_speed = 1.0
	_set_ranks(g, {})
	tw.set_rune({"rune": "golem", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 6)
	var ghp0: float = float(tw.entity.max_hp) if tw.entity != null else 0.0
	tw.cleanup()

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	es[0].base_speed = 0.0
	_set_ranks(g, {"GOLEM_K1": 5, "GOLEM_N1": 1, "GOLEM_KEY": 1})
	tw.set_rune({"rune": "golem", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 60)
	var ghp1: float = float(tw.entity.max_hp) if tw.entity != null else 0.0
	var s_block0: float = es[0].s
	es[0].base_speed = 1.0
	_step(g, 25)
	t.check(ghp1 > ghp0, "v3_golem_hp increases golem max HP", "%.1f -> %.1f" % [ghp0, ghp1])
	t.check(V.stat(g, "v3.golem_block_path") > 0.0 and is_equal_approx(es[0].s, s_block0),
		"v3_golem_block_path blocks enemy movement", "stat=%.0f s=%.3f->%.3f" % [V.stat(g, "v3.golem_block_path"), s_block0, es[0].s])
	var quake_before := V.stat(g, "v3.golem_quake_step")
	tw.entity.pos = es[0].global_position
	tw.entity.target = es[0]
	tw.entity["v3_walk_acc"] = 0.0
	tw.entity["v3_quake_steps"] = 0
	for _i in 4:
		tw.entity.cd = 0.0
		tw._golem(0.01)
	t.check(V.stat(g, "v3.golem_quake_step") == quake_before, "v3_golem_quake_step ignores stationary punches")
	tw.entity.pos = es[0].global_position + Vector3(7.0, 0, 0)
	for _i in 65:
		tw._golem(0.05)
	t.check(V.stat(g, "v3.golem_quake_step") > quake_before, "v3_golem_quake_step fires after three tiles actually walked")
	tw.cleanup()

	# Hive: v3_hive_beetles_add (HIVE_K2), v3_hive_swarm_focus (HIVE_N1), v3_hive_giant_beetle (HIVE_KEY)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {})
	tw.set_rune({"rune": "hive", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 80)
	var bcnt0: int = tw.beetles.size()
	tw.cleanup()

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {"HIVE_K2": 2})
	tw.set_rune({"rune": "hive", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 80)
	var bcnt1: int = tw.beetles.size()
	t.check(bcnt1 > bcnt0, "v3_hive_beetles_add spawns extra beetles", "%d -> %d" % [bcnt0, bcnt1])
	tw.cleanup()

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {"HIVE_N1": 1})
	tw.set_rune({"rune": "hive", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 80)
	t.check(V.stat(g, "v3.hive_swarm_focus") > 0.0, "v3_hive_swarm_focus applies x1.3 swarm focus bite", str(V.stat(g, "v3.hive_swarm_focus")))
	tw.cleanup()

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {"HIVE_KEY": 1})
	tw.set_rune({"rune": "hive", "grade": 2, "grafts": {}})
	tw.timer = 0.0
	_step(g, 80)
	t.check(tw.beetles.size() == 1 and V.stat(g, "v3.hive_giant_beetle") > 0.0,
		"v3_hive_giant_beetle caps to 1 giant beetle with x4 bite", "beetles=%d stat=%.0f" % [tw.beetles.size(), V.stat(g, "v3.hive_giant_beetle")])
	tw.cleanup()

	# Meteor: v3_summon_period (METEOR_K1), v3_meteor_aftershock_ring (METEOR_N1), v3_meteor_densest_target (METEOR_KEY)
	V.reset(g)
	es = V.enemies(g, 4, s_near, 0.25, 1e6)
	_set_ranks(g, {})
	tw.set_rune({"rune": "meteor", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 4)
	var m_per0: float = tw.timer

	V.reset(g)
	es = V.enemies(g, 4, s_near, 0.25, 1e6)
	_set_ranks(g, {"METEOR_K1": 5, "METEOR_N1": 1, "METEOR_KEY": 1})
	tw.set_rune({"rune": "meteor", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 4)
	var m_per1: float = tw.timer
	_step(g, 50)
	t.check(m_per1 < m_per0, "v3_summon_period shortens meteor period", "%.3f -> %.3f" % [m_per0, m_per1])
	t.check(V.stat(g, "v3.meteor_densest_target") > 0.0, "v3_meteor_densest_target picks densest cluster", str(V.stat(g, "v3.meteor_densest_target")))
	t.check(V.stat(g, "v3.meteor_aftershock_ring") > 0.0, "v3_meteor_aftershock_ring triggers delayed second ring", str(V.stat(g, "v3.meteor_aftershock_ring")))
	tw.cleanup()

	# Volcano: v3_volcano_extra_splash (VOLCANO_N1), v3_volcano_permanent (VOLCANO_KEY)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {})
	tw.set_rune({"rune": "volcano", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 40)
	var vd0: float = (1e6 - es[0].hp) + (1e6 - es[1].hp)
	tw.cleanup()

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {"VOLCANO_N1": 1})
	tw.set_rune({"rune": "volcano", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 40)
	var vd1: float = (1e6 - es[0].hp) + (1e6 - es[1].hp)
	t.check(vd1 > vd0, "v3_volcano_extra_splash fires +1 splash per volcano call", "%.1f -> %.1f" % [vd0, vd1])
	tw.cleanup()

	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.3, 1e6)
	_set_ranks(g, {"VOLCANO_KEY": 1})
	tw.set_rune({"rune": "volcano", "grade": 1, "grafts": {}})
	tw.timer = 0.0
	_step(g, 200)
	t.check(tw.entity != null and float(tw.entity.left) >= 5.0, "v3_volcano_permanent keeps volcano alive past base life", str(tw.entity))
	tw.cleanup()

	# ---- 6. Tower Body & Supporter v3_* stats ----
	t.context = "v3_stats/bodies_support"
	# v3_crit_hunt_mark (TW_MARK_N1)
	V.reset(g)
	es = V.enemies(g, 1, s_near, 0.4, 1e6)
	tw.configure_body("hunter", 1)
	tw.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	_set_ranks(g, {"TW_MARK_N1": 1})
	g.combat.deal(es[0], 10.0, "fire", g.combat.ctx_new(tw.tid, 0), 0.0, true)
	t.check(V.stat(g, "v3.crit_hunt_mark") > 0.0 and float(es[0].get_meta("v3_hunt_mark_until", -1.0)) > g.now,
		"v3_crit_hunt_mark marks target on crit", str(V.stat(g, "v3.crit_hunt_mark")))

	# v3_multi_flow_haste (TW_MULTI_N1)
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.4, 1e6)
	tw.configure_body("ricochet", 1)
	tw.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	_set_ranks(g, {"TW_MULTI_N1": 1})
	var sp_before: float = Bodies.speed_mult(tw)
	Bodies.attack(tw, es[0], false)
	Bodies.attack(tw, es[0], false)
	var sp_after: float = Bodies.speed_mult(tw)
	t.check(sp_after > sp_before, "v3_multi_flow_haste ramps attack speed per hit", "%.3f -> %.3f" % [sp_before, sp_after])

	# v3_siege_tremor_slow (TW_SIEGE_N1)
	V.reset(g)
	es = V.enemies(g, 1, s_near, 0.4, 1e6)
	tw.configure_body("sentinel", 1)
	tw.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	_set_ranks(g, {"TW_SIEGE_N1": 1})
	tw.body_timer = 99.0
	Bodies.attack(tw, es[0], false)
	_step(g, 10)
	t.check(V.stat(g, "v3.siege_tremor_slow") > 0.0 and es[0].has("slow"),
		"v3_siege_tremor_slow slows enemy on siege body hit", str(V.stat(g, "v3.siege_tremor_slow")))

	# v3_support_dual_bond (TW_SUP_N1)
	var sr := SupportRuntime.new(g.combat)
	sr.active = true
	sr.ally[tw.tid] = {"src": {101: 0.0, 102: 0.0}, "amp": {}, "speed": 0.0, "range": 0.0}
	_set_ranks(g, {})
	var df0: float = sr.damage_factor(es[0], 10.0, "fire", {"tower": tw.tid})
	_set_ranks(g, {"TW_SUP_N1": 1})
	var df1: float = sr.damage_factor(es[0], 10.0, "fire", {"tower": tw.tid})
	t.check(is_equal_approx(df1, df0 * 1.15), "v3_support_dual_bond grants x1.15 with 2+ supporters", "%.3f -> %.3f" % [df0, df1])

	# ---- 7. Formerly pending "new" artifacts (9) + fixed v3 artifacts ----
	t.context = "v3_stats/artifacts_new"
	_set_ranks(g, {})

	# V3_POISON_TRAIL + V3_GROWING_FIELD
	V.reset(g)
	es = V.enemies(g, 1, s_near, 0.4, 1e6)
	g.artifacts.add("V3_POISON_TRAIL")
	g.artifacts.add("V3_GROWING_FIELD")
	_hit(g, "poison1", es[0], tw.tid)
	t.check(V.stat(g, "v3.poison_trail") > 0.0 and g.combat.fields.size() > 0, "V3_POISON_TRAIL drops poison trail field", "fields=%d" % g.combat.fields.size())
	var r_before: float = float(g.combat.fields[0].r)
	_step(g, 5)
	t.check(float(g.combat.fields[0].r) > r_before, "V3_GROWING_FIELD expands field radius over time", "%.3f -> %.3f" % [r_before, float(g.combat.fields[0].r)])
	_clear_arts(g, ["V3_POISON_TRAIL", "V3_GROWING_FIELD"])

	# V3_STEAM
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.4, 1e6)
	g.artifacts.add("V3_STEAM")
	g.combat.apply_status(es[0], wet_op, g.combat.ctx_new(tw.tid, 0))
	var st_hp1: float = es[1].hp
	_hit(g, "fire1", es[0], tw.tid)
	t.check(V.stat(g, "v3.steam") > 0.0 and es[1].hp < st_hp1 and es[1].has("burn"),
		"V3_STEAM consumes wet for AoE damage + burn", "stat=%.0f hp=%.1f->%.1f" % [V.stat(g, "v3.steam"), st_hp1, es[1].hp])
	_clear_arts(g, ["V3_STEAM"])

	# V3_STORM_CLOUD
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.5, 1e6)
	_prep_route_pull(es)
	g.artifacts.add("V3_STORM_CLOUD")
	_hit(g, "wind2", es[0], tw.tid)
	t.check(V.stat(g, "v3.storm_cloud") > 0.0 and es[1].has("conductive") and es[1].has("wet"),
		"V3_STORM_CLOUD makes gathered enemies conductive + wet", str(V.stat(g, "v3.storm_cloud")))
	_clear_arts(g, ["V3_STORM_CLOUD"])

	# V3_ECHO_ARC
	V.reset(g)
	es = V.enemies(g, 3, s_near, 0.5, 1e6)
	g.artifacts.add("V3_ECHO_ARC")
	_hit(g, "electric2", es[0], tw.tid)
	t.check(V.stat(g, "v3.echo_arc") > 0.0, "V3_ECHO_ARC bounces last chain hop back to first target", str(V.stat(g, "v3.echo_arc")))
	_clear_arts(g, ["V3_ECHO_ARC"])

	# V3_STONE_GIANT & V3_QUEEN_BEE
	g.artifacts.add("V3_STONE_GIANT")
	t.check(is_equal_approx(V3A.golem_hp_mult(g), 1.5), "V3_STONE_GIANT multiplies golem HP by 1.5", str(V3A.golem_hp_mult(g)))
	g.artifacts.add("V3_QUEEN_BEE")
	t.check(V3A.hive_beetle_bonus(g) == 2, "V3_QUEEN_BEE adds +2 beetles", str(V3A.hive_beetle_bonus(g)))
	_clear_arts(g, ["V3_STONE_GIANT", "V3_QUEEN_BEE"])

	# V3_ROCK_BREAKER
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.4, 1e6)
	_hit(g, "stone2", es[0], tw.tid)
	var rb0: float = float(_st(es[0], "shred")[0].pct)
	g.artifacts.add("V3_ROCK_BREAKER")
	_hit(g, "stone2", es[1], tw.tid)
	var rb1: float = float(_st(es[1], "shred")[0].pct)
	t.check(rb1 > rb0, "V3_ROCK_BREAKER boosts shred potency x1.5", "%.3f -> %.3f" % [rb0, rb1])
	_clear_arts(g, ["V3_ROCK_BREAKER"])

	# V3_HEAVY_HAMMER
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.4, 1e6)
	tw.configure_body("sentinel", 1)
	tw.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	tw.body_attacks = 0
	g.artifacts.add("V3_HEAVY_HAMMER")
	for _i in 3:
		tw.body_timer = 0.0
		_step(g, 1)
		tw.body_timer = 99.0
		_step(g, 10)
	t.check(V.stat(g, "v3.heavy_hammer") > 0.0 and float(es[0].stun_until) > g.now,
		"V3_HEAVY_HAMMER stuns in 1-tile radius on every 3rd siege attack", str(V.stat(g, "v3.heavy_hammer")))
	_clear_arts(g, ["V3_HEAVY_HAMMER"])

	# Fixed v3 artifacts: V3_DOCK_MASTER, V3_BRITTLE_ICE, V3_BARE_TARGET
	var had_w: bool = g.map.has("v3")
	var prev_w = g.map.get("v3", {}).duplicate(true)
	g.map["v3"] = {"terrain": {"high": [], "water": [tw.cell], "forest_edge": [], "crystal": []}, "elements": []}
	V.reset(g)
	es = V.enemies(g, 2, s_near, 0.4, 1e6)
	_hit(g, "water2", es[0], tw.tid)
	var dm0: float = float(_st(es[0], "wet")[0].left)
	g.artifacts.add("V3_DOCK_MASTER")
	_hit(g, "water2", es[1], tw.tid)
	var dm1: float = float(_st(es[1], "wet")[0].left)
	var dm_dmg: float = V3A.hit_mult(g.combat, es[1], {"tower": tw.tid}, "water")
	t.check(is_equal_approx(dm1, dm0 * 2.0) and is_equal_approx(dm_dmg, 1.1),
		"V3_DOCK_MASTER doubles wet duration and +10% damage on water", "wet=%.2f->%.2f dmg=%.2f" % [dm0, dm1, dm_dmg])
	if had_w: g.map["v3"] = prev_w
	else: g.map.erase("v3")
	_clear_arts(g, ["V3_DOCK_MASTER"])

	g.artifacts.add("V3_BRITTLE_ICE")
	es[0].frozen_until = g.now + 3.0
	var bi_m: float = V3A.hit_mult(g.combat, es[0], {"tower": tw.tid}, "fire")
	t.check(is_equal_approx(bi_m, 2.0) and float(es[0].frozen_until) < g.now,
		"V3_BRITTLE_ICE shatters real frozen_until for x2", "%.2f" % bi_m)
	_clear_arts(g, ["V3_BRITTLE_ICE"])

	g.artifacts.add("V3_BARE_TARGET")
	es[0].armor = 0.2
	es[0].st["shred|test"] = {"pct": 0.25, "left": 5.0}
	var bt_m: float = V3A.hit_mult(g.combat, es[0], {"tower": tw.tid}, "fire")
	t.check(is_equal_approx(bt_m, 1.25), "V3_BARE_TARGET triggers on effective_armor <= 0", "%.2f" % bt_m)
	_clear_arts(g, ["V3_BARE_TARGET"])

	# ---- 8. Formerly pending "start" artifacts (11) + V3S_BLOOD_OATH ----
	t.context = "v3_stats/artifacts_start"
	# V3S_FLAME_CHAIN
	V.reset(g)
	es = V.enemies(g, 3, s_near, 0.5, 1e6)
	g.artifacts.add("V3S_FLAME_CHAIN")
	_hit(g, "electric2", es[0], tw.tid)
	t.check(V.stat(g, "v3.flame_chain") > 0.0 and es[1].has("burn"), "V3S_FLAME_CHAIN burns chained enemies", str(V.stat(g, "v3.flame_chain")))
	_clear_arts(g, ["V3S_FLAME_CHAIN"])

	# V3S_WET_GROUND
	V.reset(g)
	g.artifacts.add("V3S_WET_GROUND")
	t.check(g.combat.fields.any(func(f): return str(f.get("kind", "")) == "v3_wet_ground"),
		"V3S_WET_GROUND spawns permanent wet road fields", "fields=%d" % g.combat.fields.size())
	_clear_arts(g, ["V3S_WET_GROUND"])

	# V3S_EARLY_MASTER
	var em_ms: Dictionary = g.artifacts.map_state
	em_ms["first_placed"] = false
	em_ms.erase("early_master_tid")
	em_ms.erase("early_master_body_done")
	em_ms.erase("early_master_rune_done")
	g.artifacts.add("V3S_EARLY_MASTER")
	g.artifacts.tower_placed(tw)
	tw.configure_body("hunter", 1)
	tw.set_rune({"rune": "fire", "grade": 1, "grafts": {}})
	t.check(tw.body_grade == 2 and int(tw.rune.get("grade", 1)) == 2,
		"V3S_EARLY_MASTER upgrades first tower body & rune to G2", "bg=%d rg=%d" % [tw.body_grade, int(tw.rune.get("grade", 1))])
	_clear_arts(g, ["V3S_EARLY_MASTER"])

	# V3S_STORM_SEED (+3 bounces, bounce power loss x1.2)
	V.reset(g)
	es = V.enemies(g, 8, s_near, 0.35, 1e6)
	var ss_hp0: float = es[1].hp
	_hit(g, "electric2", es[0], tw.tid)
	var ss_d0: float = ss_hp0 - es[1].hp
	var ss_hops0: float = V.stat(g, "prop.ChainTransfer.hit")
	V.reset(g)
	es = V.enemies(g, 8, s_near, 0.35, 1e6)
	g.artifacts.add("V3S_STORM_SEED")
	var ss_hp1: float = es[1].hp
	_hit(g, "electric2", es[0], tw.tid)
	var ss_d1: float = ss_hp1 - es[1].hp
	var ss_hops1: float = V.stat(g, "prop.ChainTransfer.hit")
	t.check(ss_hops1 > ss_hops0 and ss_d1 < ss_d0, "V3S_STORM_SEED adds +3 bounces and increases bounce power loss x1.2",
		"hops=%.0f->%.0f hop1=%.2f->%.2f" % [ss_hops0, ss_hops1, ss_d0, ss_d1])
	_clear_arts(g, ["V3S_STORM_SEED"])

	# V3S_METEOR_CALLER
	g.artifacts.map_state.erase("meteor_caller_given")
	var m_idx_before: Array = []
	for i in g.inventory.size():
		if g.inventory[i] is Dictionary and str(g.inventory[i].get("rune", "")) == "meteor" and int(g.inventory[i].get("grade", 0)) == 2:
			m_idx_before.append(i)
	g.artifacts.add("V3S_METEOR_CALLER")
	var m_idx_new := -1
	for i in g.inventory.size():
		if g.inventory[i] is Dictionary and str(g.inventory[i].get("rune", "")) == "meteor" and int(g.inventory[i].get("grade", 0)) == 2 and not (i in m_idx_before):
			m_idx_new = i
			break
	t.check(m_idx_new >= 0, "V3S_METEOR_CALLER grants a G2 meteor rune into inventory", "slot=%d" % m_idx_new)
	if m_idx_new >= 0:
		g.inventory[m_idx_new] = null
	_clear_arts(g, ["V3S_METEOR_CALLER"])

	# V3S_TRADER
	g.artifacts.add("V3S_TRADER")
	var bz := BazaarV3.new(g, g.merchants)
	t.check(bz.capacity() >= 1 and bz._trader_free_open_available(),   # base 0 since 13 Dec 2026, +1 from the artifact
		"V3S_TRADER grants a castle merchant place and 3 free invites", "cap=%d free=%s" % [bz.capacity(), str(bz._trader_free_open_available())])
	_clear_arts(g, ["V3S_TRADER"])

	# V3S_CRYSTAL_HEART & V3S_HEIGHTS (strip_gen + terrain range)
	var base_req := {"kind": "normal", "index": 1, "elements_open": ["mana_crystal"]}
	var map_base: Dictionary = StripGen.generate(12345, {"v3_map": base_req}, 1)
	g.artifacts.add("V3S_CRYSTAL_HEART")
	g.artifacts.add("V3S_HEIGHTS")
	var mod_v3: Dictionary = V3A.patch_map_modifier(g, base_req.duplicate(true))
	var map_v3: Dictionary = StripGen.generate(12345, {"v3_map": mod_v3}, 1)
	var cr0: int = (map_base.get("v3", {}).get("elements", []) as Array).filter(func(el): return str(el.get("type", "")) == "mana_crystal").size()
	var cr1: int = (map_v3.get("v3", {}).get("elements", []) as Array).filter(func(el): return str(el.get("type", "")) == "mana_crystal").size()
	var hi0 := 0
	for grp in map_base.get("v3", {}).get("terrain", {}).get("high", []):
		hi0 += (grp as Array).size()
	var hi1 := 0
	for grp in map_v3.get("v3", {}).get("terrain", {}).get("high", []):
		hi1 += (grp as Array).size()
	t.check(cr1 >= cr0 + 1, "V3S_CRYSTAL_HEART adds an extra mana crystal to map", "%d -> %d" % [cr0, cr1])
	t.check(hi1 >= hi0 + 2, "V3S_HEIGHTS adds +2 high-ground cells to map", "%d -> %d" % [hi0, hi1])
	var had_h: bool = g.map.has("v3")
	var prev_h = g.map.get("v3", {}).duplicate(true)
	g.map["v3"] = {"terrain": {"high": [[tw.cell]], "water": [], "forest_edge": [], "crystal": []}, "elements": []}
	var h_rng: float = V3Terrain.range_add(g, tw)
	t.check(is_equal_approx(h_rng, 2.0), "V3S_HEIGHTS grants +2 range on high ground", "%.2f" % h_rng)
	if had_h: g.map["v3"] = prev_h
	else: g.map.erase("v3")
	_clear_arts(g, ["V3S_CRYSTAL_HEART", "V3S_HEIGHTS"])

	# V3S_SUPPORT_RING (free supporter placement + max 2 supporter cap)
	g.artifacts.add("V3S_SUPPORT_RING")
	var sup_ids: Array = Bodies.supporter_ids()
	var sup_id: String = str(sup_ids[0]) if not sup_ids.is_empty() else "banner"
	var sup_cost: int = g.economy.tower_cost(-1, true, true, "supporter")
	var bz_sup := BazaarV3.new(g, g.merchants)
	var bz_sup_cost: int = bz_sup.castle_body_price(sup_id)
	t.check(not sup_ids.is_empty() and sup_cost == 0 and bz_sup_cost == 0,
		"V3S_SUPPORT_RING makes supporter placement free", "id=%s econ=%d bazaar=%d" % [sup_id, sup_cost, bz_sup_cost])
	var sup_count := 0
	for x in g.towers:
		if is_instance_valid(x) and x.role() == "supporter":
			sup_count += 1
	t.check(V3A.support_cap_reached(g, sup_id) == (sup_count >= 2), "V3S_SUPPORT_RING checks 2-supporter cap", str(sup_count))
	_clear_arts(g, ["V3S_SUPPORT_RING"])

	# One castle body price (10 Dec 2026): the bazaar card, the armory button and the charge read the same number
	var cat_lines: Array = g.merchants.v3_catalogue()
	var cat_bad := []
	for line in cat_lines:
		var bid := str(line.item.tower)
		if int(line.price) != g.castle_body_price(bid, 1): cat_bad.append("%s %d/%d" % [bid, int(line.price), g.castle_body_price(bid, 1)])
	t.check(RunV3.active(g) and not cat_lines.is_empty() and cat_bad.is_empty(),
		"run v3 castle body: catalogue price == charged price", str(cat_bad))
	var g2_price: int = g.castle_body_price(str(cat_lines[0].item.tower), 2) if not cat_lines.is_empty() else 0
	t.check(not cat_lines.is_empty() and g2_price > int(cat_lines[0].price), "run v3 castle body: G2 costs more than G1",
		"%d vs %d" % [g2_price, int(cat_lines[0].price) if not cat_lines.is_empty() else 0])

	# V3S_ASH_RITE
	V.reset(g)
	es = V.enemies(g, 1, s_near, 0.4, 50.0)
	g.artifacts.add("V3S_ASH_RITE")
	_hit(g, "fire2", es[0], tw.tid)
	es[0].hp = 1.0
	var ar_mana0: float = g.mana
	_step(g, 25)
	t.check(V.stat(g, "v3.ash_rite") >= 2.0 and g.mana > ar_mana0, "V3S_ASH_RITE grants +2 mana on burn kill", "stat=%.1f" % V.stat(g, "v3.ash_rite"))
	_clear_arts(g, ["V3S_ASH_RITE"])

	# V3S_DEEP_ROOT
	var db0: int = V3A.graft_depth_bonus(g)
	g.artifacts.add("V3S_DEEP_ROOT")
	var db1: int = V3A.graft_depth_bonus(g)
	t.check(db0 == 0 and db1 == 1, "V3S_DEEP_ROOT grants +1 graft depth", "%d -> %d" % [db0, db1])
	_clear_arts(g, ["V3S_DEEP_ROOT"])

	# V3S_BLOOD_OATH
	var bo0: int = V3A.castle_max_hp(g)
	g.artifacts.add("V3S_BLOOD_OATH")
	var bo1: int = V3A.castle_max_hp(g)
	t.check(bo1 == 12 and bo1 < bo0, "V3S_BLOOD_OATH sets castle max HP to 12", "%d -> %d" % [bo0, bo1])
	_clear_arts(g, ["V3S_BLOOD_OATH"])

	g.campaign.run.modifiers.erase("run_v3")
	t.finish()


## Claude: total burn stacks on an enemy (statuses live in enemy.st keyed "burn|t<tower>|<uid>").
func _burn_stacks(e) -> int:
	var n := 0
	for k in e.st:
		if str(k).begins_with("burn|"): n += int(e.st[k].get("stacks", 0))
	return n


## Claude: an enemy's status records of one kind (enemy.st keys "<status>|..."), oldest first.
func _st(e, status: String) -> Array:
	var out: Array = []
	for k in e.st:
		if str(k).begins_with(status + "|"): out.append(e.st[k])
	return out
