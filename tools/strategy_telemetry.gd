extends SceneTree
## Generic telemetry-instrumented campaign runner for Gameplay V2 fair bots.
##
## Legacy mode reproduces the Stage G policy and action executor. The progression driver
## adds legal accounts, an updated policy, and per-wave economy and decision records.
##
## Usage:
##   godot --headless --path . --script res://tools/strategy_telemetry.gd -- \
##     --policy adaptive_generalist --tier advanced --seed 7 --maps 3 --roads 1 --max-waves 60 \
##     --out tests/artifacts/stage_g/run.json [--trace tests/artifacts/stage_g/run.jsonl]

const PlayerObs := preload("res://tools/player_obs.gd")
const PolicyBrain := preload("res://tools/policy_brain.gd")
const Bodies := preload("res://scripts/bodies.gd")
const Account := preload("res://scripts/meta/account.gd")
const Plans := preload("res://tools/progression/account_plan.gd")
const Planner := preload("res://tools/progression/policy.gd")
const Ledger := preload("res://tools/progression/ledger.gd")
const Advisor := preload("res://tools/craft_advisor.gd")
const Quotes := preload("res://tools/progression/quotes.gd")

var policy_id := "adaptive_generalist"
var tier := "advanced"
var run_seed := 3
var map_limit := 1
var use_roads := true
var max_waves := 60
var out_path := ""
var trace_path := ""
var policy_version := "legacy"
var account_state := ""
var account_file := ""
var spending := "balanced"
var run_number := 1
var ledger := Ledger.new()
var declined_pois := {}
var trace_file: FileAccess
var rejected_actions := {}



func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size():
			continue
		match a[i]:
			"--policy": policy_id = a[i + 1]
			"--tier": tier = a[i + 1]
			"--seed": run_seed = int(a[i + 1])
			"--maps": map_limit = int(a[i + 1])
			"--roads": use_roads = int(a[i + 1]) != 0
			"--max-waves": max_waves = int(a[i + 1])
			"--out": out_path = a[i + 1]
			"--trace": trace_path = a[i + 1]
			"--policy-version": policy_version = a[i + 1]
			"--account-state": account_state = a[i + 1]
			"--account-file": account_file = a[i + 1]
			"--spending": spending = a[i + 1]
			"--run-number": run_number = int(a[i + 1])
	_run.call_deferred()


func _run() -> void:
	var started := Time.get_ticks_usec()
	if not _prepare_account():
		quit(2)
		return
	if trace_path != "":
		DirAccess.make_dir_recursive_absolute(trace_path.get_base_dir())
		trace_file = FileAccess.open(trace_path, FileAccess.WRITE)
		if trace_file == null:
			push_error("Cannot open decision trace: " + trace_path)
			quit(2)
			return
	var planner := Planner.new()
	var GameScript = load("res://scripts/game.gd")
	GameScript.new_runs_roads = use_roads
	GameScript.new_runs_layout_v4 = true
	GameScript.new_runs_all_unlocked = account_state in ["", "diagnostic"]
	GameScript.new_runs_supporters = true
	seed(run_seed)

	var scene: Node = load("res://main.tscn").instantiate()
	if account_state != "":
		scene.measurement_run_id = "progression-%d-%d" % [run_seed, run_number]
	root.add_child(scene)
	scene.set_process(false)
	scene.set_physics_process(false)
	current_scene = scene
	await process_frame
	var g = scene
	g.spec.waves["manual_start"] = true
	g.spec.waves["combat_lock"] = true
	g.spec.economy["passive_mana"] = false
	g.paused = false
	var account_before := Plans.snapshot(g.account)
	var run_unlocks := PlayerObs._observe_unlocks(g)
	var front_scouts := 0
	var biome_camps := {}
	var total_sim_seconds := 0.0
	var combat_accum := 0.0

	var omniscient := (tier == "omniscient_upper_bound")
	var prev_telemetry := {}
	var prev_mana_by_tid := {}
	var total_actions := 0
	var total_grafts := 0
	var total_scouts := 0
	var total_pois := 0
	var total_merchant_buys := 0
	var total_castle_damage := 0
	var total_enemy_leaks := 0
	var wave_logs: Array[Dictionary] = []
	var outcome := "wave_limit"

	# Passive telemetry accumulators
	var start_mana := float(g.mana)
	var start_stones := int(g.stones)
	var total_mana_earned := 0.0
	var total_mana_spent := 0.0
	var total_stones_earned := 0
	var total_stones_spent := 0
	var cumulative_rune_income := 0.0
	var map_rune_income_prev := 0.0

	var map1_cleared := false
	var maps_cleared: Array[int] = []
	var total_waves_attempted := 0
	var total_waves_cleared := 0
	var death_wave := -1
	var death_map := -1

	var towers_bought_total := 0
	var max_towers_bought_in_map := 0
	var tower_buy_events: Array[Dictionary] = []
	var cap_bound_any_buy := false
	var cap_bound_next_quote := false

	var champion_leaks: Array[Dictionary] = []
	var champion_leaks_damage := 0
	var non_champion_leaks_count := 0
	var non_champion_leaks_damage := 0
	var leaks_by_front := {}
	var castle_damage_by_front := {}
	var all_families_used := {}

	var shop_cfg: Dictionary = g.economy._shop()
	var live_price_model := Quotes.model(g)
	var tower_cost_base := float(live_price_model.base)
	var tower_cost_growth := float(live_price_model.growth)
	var tower_price_max_mult := float(live_price_model.max_mult)
	var tower_body_price_mult := float(shop_cfg.get("tower_body_price_mult", 1.0))

	var waves_run := 0
	var outer_guard := 0
	while waves_run < max_waves and outer_guard < max_waves * 12:
		outer_guard += 1
		if g.wave_state == "lost" or int(g.castle_hp) <= 0:
			outcome = "castle_lost"
			break
		if int(g.campaign.run.map_index) > map_limit:
			outcome = "cleared"
			break
		if g.wave_state == "travel":
			var finished_map := int(g.campaign.run.map_index)
			if finished_map not in maps_cleared:
				maps_cleared.append(finished_map)
			if finished_map == 1:
				map1_cleared = true
			if int(g.economy.tower_buys) > max_towers_bought_in_map:
				max_towers_bought_in_map = int(g.economy.tower_buys)
			if _price_cap_bound(g, live_price_model):
				cap_bound_next_quote = true
			for t in g.towers:
				if t.rune is Dictionary:
					var fams_m: Array[String] = []
					PlayerObs._collect_families(t.rune, fams_m)
					for f in fams_m:
						all_families_used[f] = true
			if finished_map >= map_limit:
				outcome = "cleared"
				break
			# complete_map() already queued _next_map.call_deferred(); await frames until the new map enters "build"
			var travel_frames := 0
			while g.wave_state == "travel" and travel_frames < 1200:
				await process_frame
				travel_frames += 1
			if g.wave_state == "travel":
				outcome = "stalled"
				break
			prev_telemetry = {}
			prev_mana_by_tid = {}
			map_rune_income_prev = 0.0
			declined_pois.clear()
			continue
		if g.wave_state == "resolve" or g.structures.is_open():
			var rm_before := float(g.mana)
			var rs_before := int(g.stones)
			_resolve_modals(g, prev_telemetry, omniscient)
			var rdm := float(g.mana) - rm_before
			var rds := int(g.stones) - rs_before
			if rdm > 0.0: total_mana_earned += rdm
			elif rdm < 0.0: total_mana_spent += -rdm
			if rds > 0: total_stones_earned += rds
			elif rds < 0: total_stones_spent += -rds
			continue

		var cur_map := int(g.campaign.run.map_index)
		var wave_num := int(g.wave) + 1
		var w_mana_start := float(g.mana)
		var w_stones_start := int(g.stones)
		var w_mana_earned := 0.0
		var w_mana_spent := 0.0
		var w_stones_earned := 0
		var w_stones_spent := 0
		var w_actions := 0
		var w_grafts := 0
		var event_start := ledger.events.size()
		var prep_wall_started := Time.get_ticks_usec()
		front_scouts = 0
		rejected_actions.clear()

		# PREP PHASE (unlimited prep, Model A lawful actions only)
		var prep_steps := 0
		var prep_limit := 48 if policy_version == "improved" else 24
		while prep_steps < prep_limit and g.wave_state == "build" and g.can_act():
			if g.structures.is_open():
				prep_steps += 1
				var pm_b := float(g.mana)
				var ps_b := int(g.stones)
				_resolve_modals(g, prev_telemetry, omniscient)
				var pdm := float(g.mana) - pm_b
				var pds := int(g.stones) - ps_b
				if pdm > 0.0: w_mana_earned += pdm
				elif pdm < 0.0: w_mana_spent += -pdm
				if pds > 0: w_stones_earned += pds
				elif pds < 0: w_stones_spent += -pds
				continue
			var improved := policy_version == "improved"
			var obs := PlayerObs.observe(g, prev_telemetry, omniscient, improved)
			var act: Dictionary
			if improved:
				ledger.observe_merchant_artifacts(obs, wave_num)
				obs["scouts_this_prep"] = front_scouts
				obs["discovered_pois"] = obs.discovered_pois.filter(func(p): return not declined_pois.has(p.id))
				obs["rejected_actions"] = rejected_actions
				act = planner.decide(g, obs, policy_id, tier)
			else:
				act = PolicyBrain.plan_prep_step(g, obs, policy_id, tier)
			if str(act.action) == "done":
				_trace_decision(g, wave_num, obs, act, planner, improved, null)
				break
			var m_before := float(g.mana)
			var s_before := int(g.stones)
			var tb_before := int(g.economy.tower_buys)
			var role := Bodies.role(str(act.get("body_id", "")))
			var role_count := Quotes.role_buys(g, role)
			var base_quote := Quotes.base_quote(g, role)
			var before := ledger.snapshot(g)
			var ok := _execute_campaign_action(g, act) if improved else _execute_action(g, act)
			ledger.action(g, before, act, wave_num, ok)
			var dm := float(g.mana) - m_before
			var ds := int(g.stones) - s_before
			if dm > 0.0: w_mana_earned += dm
			elif dm < 0.0: w_mana_spent += -dm
			if ds > 0: w_stones_earned += ds
			elif ds < 0: w_stones_spent += -ds

			if int(g.economy.tower_buys) > tb_before:
				var buys_delta := int(g.economy.tower_buys) - tb_before
				towers_bought_total += buys_delta
				if int(g.economy.tower_buys) > max_towers_bought_in_map:
					max_towers_bought_in_map = int(g.economy.tower_buys)
				var raw_mult := Quotes.uncapped_multiplier(g, live_price_model, role, role_count)
				var bound := raw_mult >= tower_price_max_mult - 1e-6
				if bound:
					cap_bound_any_buy = true
				tower_buy_events.append({
					"map": cur_map,
					"wave": wave_num,
					"n_before": tb_before,
					"n_after": int(g.economy.tower_buys),
					"role": role, "role_n_before": role_count, "role_n_after": Quotes.role_buys(g, role),
					"body_id": str(act.get("body_id", "")),
					"grade": int(act.get("grade", 1)),
					"stones_paid": maxi(0, s_before - int(g.stones)),
					"undiscounted_base_cost": base_quote,
					"raw_growth_mult": snappedf(raw_mult, 0.0001),
					"max_mult": tower_price_max_mult,
					"cap_bound": bound,
				})

			_trace_decision(g, wave_num, obs, act, planner, improved, ok)
			if not ok:
				if not improved:
					break
				rejected_actions[Planner.action_key(act)] = true
				prep_steps += 1
				continue
			total_actions += 1
			w_actions += 1
			if str(act.action) == "graft_tower":
				total_grafts += 1
				w_grafts += 1
			elif str(act.action) == "scout":
				total_scouts += 1
				front_scouts += 1
			elif str(act.action) == "interact_poi":
				total_pois += 1
			elif str(act.action) == "buy_merchant":
				total_merchant_buys += 1
			prep_steps += 1

		var prep_wall_seconds := (Time.get_ticks_usec() - prep_wall_started) / 1e6
		var board_before := ledger.wave_board(g, cur_map, wave_num,
			PlayerObs.observe(g).next_wave_fronts, "prep")
		if prep_steps >= prep_limit:
			_trace({"map": cur_map, "wave": wave_num, "phase": "prep", "chosen": {"action": "done", "reason": "prep_action_limit"}})

		# Snapshot board families after prep
		for t in g.towers:
			if t.rune is Dictionary:
				var fams_p: Array[String] = []
				PlayerObs._collect_families(t.rune, fams_p)
				for f in fams_p:
					all_families_used[f] = true

		# Start wave manually (Model A)
		var hp_before := int(g.castle_hp)
		var m_pre_start := float(g.mana)
		var s_pre_start := int(g.stones)
		g.start_wave()
		if g.wave_state == "build":
			outcome = "cleared" if (g.camps != null and g.camps.last_wave() <= int(g.wave)) else "stalled"
			break
		total_waves_attempted += 1
		var dm_st := float(g.mana) - m_pre_start
		if dm_st > 0.0: w_mana_earned += dm_st
		elif dm_st < 0.0: w_mana_spent += -dm_st
		var ds_st := int(g.stones) - s_pre_start
		if ds_st > 0: w_stones_earned += ds_st
		elif ds_st < 0: w_stones_spent += -ds_st

		var active_fronts: Array[int] = []
		if g.camps != null and g.camps.roads_v1:
			for cid in g.camps.launched:
				var r_id := int(g.camps.camps[int(cid)].road)
				if r_id not in active_fronts:
					active_fronts.append(r_id)
			active_fronts.sort()

		# Simulate combat automatically (zero player actions during combat — Model A!)
		var w_enemy_leaks := 0
		var w_champ_leaks := 0
		var w_champ_dmg := 0
		var w_leaks_by_front := {}
		var w_dmg_by_front := {}
		var step_count := 0
		var combat_wall_started := Time.get_ticks_usec()
		while g.wave_state in ["spawning", "fighting"] and step_count < 7200:
			var step_m_b := float(g.mana)
			var step_s_b := int(g.stones)
			var step_hp_b := int(g.castle_hp)
			g._sim_step(0.05)
			ledger.simulated_seconds += 0.05

			var step_m_d := float(g.mana) - step_m_b
			if step_m_d > 0.0: w_mana_earned += step_m_d
			elif step_m_d < 0.0: w_mana_spent += -step_m_d
			var step_s_d := int(g.stones) - step_s_b
			if step_s_d > 0: w_stones_earned += step_s_d
			elif step_s_d < 0: w_stones_spent += -step_s_d

			var step_hp_lost := maxi(0, step_hp_b - int(g.castle_hp))
			for e in g.enemies:
				if not e.alive and not e.leaked and e.kind == "boss":
					ledger.champions_defeated.append({"map": cur_map, "wave": wave_num, "camp_id": int(e.camp_id)})
				if e.leaked:
					w_enemy_leaks += 1
					total_enemy_leaks += 1
					var cid := int(e.camp_id)
					var road_id := -1
					var arch_name := ""
					var champ_type := ""
					if g.camps != null and g.camps.roads_v1 and cid >= 0 and cid < g.camps.camps.size():
						var cdict: Dictionary = g.camps.camps[cid]
						road_id = int(cdict.get("road", -1))
						arch_name = str(cdict.get("archetype", ""))
						champ_type = str(g.camps.data.get("archetypes", {}).get(arch_name, {}).get("champion", ""))
					var rkey := str(road_id)
					w_leaks_by_front[rkey] = int(w_leaks_by_front.get(rkey, 0)) + 1
					leaks_by_front[rkey] = int(leaks_by_front.get(rkey, 0)) + 1
					var nom_dmg := 1
					if str(e.kind) == "boss":
						nom_dmg = int(g.camps.champion_castle_damage(cid)) if (g.camps != null and g.camps.roads_v1) else 2
						w_champ_leaks += 1
						w_champ_dmg += nom_dmg
						champion_leaks_damage += nom_dmg
						champion_leaks.append({
							"map": cur_map,
							"wave": wave_num,
							"camp_id": cid,
							"road": road_id,
							"archetype": arch_name,
							"champion_type": champ_type,
							"nominal_castle_damage": nom_dmg,
							"step_hp_lost": step_hp_lost,
						})
					else:
						non_champion_leaks_count += 1
						non_champion_leaks_damage += nom_dmg
					w_dmg_by_front[rkey] = int(w_dmg_by_front.get(rkey, 0)) + nom_dmg
					castle_damage_by_front[rkey] = int(castle_damage_by_front.get(rkey, 0)) + nom_dmg

			g._cleanup_dead()
			step_count += 1
			if g.wave_state == "lost" or int(g.castle_hp) <= 0:
				break

		combat_accum += (Time.get_ticks_usec() - combat_wall_started) / 1e6
		total_sim_seconds += step_count * 0.05
		if g.wave_state in ["spawning", "fighting"]:
			outcome = "stalled"
			break

		# Collect fair post-wave telemetry (identical to strategy_bot.gd!)
		prev_telemetry = _collect_telemetry(g, prev_mana_by_tid)
		var wave_hp_lost := maxi(0, hp_before - int(g.castle_hp))
		total_castle_damage += wave_hp_lost
		var map_rune_inc_now := float(g.economy.total_rune_income)
		var w_rune_mana := maxf(0.0, map_rune_inc_now - map_rune_income_prev)
		map_rune_income_prev = map_rune_inc_now
		cumulative_rune_income += w_rune_mana
		waves_run += 1

		# Resolve any camp victory modals queued at wave end
		var modal_guard := 0
		while (g.wave_state == "resolve" or g.structures.is_open()) and modal_guard < 16:
			var mm_b := float(g.mana)
			var ms_b := int(g.stones)
			_resolve_modals(g, prev_telemetry, omniscient)
			var mdm := float(g.mana) - mm_b
			var mds := int(g.stones) - ms_b
			if mdm > 0.0: w_mana_earned += mdm
			elif mdm < 0.0: w_mana_spent += -mdm
			if mds > 0: w_stones_earned += mds
			elif mds < 0: w_stones_spent += -mds
			modal_guard += 1

		total_mana_earned += w_mana_earned
		total_mana_spent += w_mana_spent
		total_stones_earned += w_stones_earned
		total_stones_spent += w_stones_spent

		var wave_fell: bool = (g.wave_state == "lost" or int(g.castle_hp) <= 0)
		if not wave_fell:
			total_waves_cleared += 1
		else:
			death_wave = wave_num
			death_map = cur_map

		var camp_counts := {"destroyed": 0, "routed": 0, "standing": 0}
		if g.camps != null and g.camps.roads_v1:
			for camp in g.camps.camps:
				var status: String = camp.status
				var category := status if status in ["destroyed", "routed"] else "standing"
				camp_counts[category] += 1
		biome_camps[cur_map] = camp_counts
		var board_after := ledger.wave_board(g, cur_map, wave_num, active_fronts, "resolve")
		wave_logs.append({
			"map": cur_map,
			"wave": wave_num,
			"board_prep": board_before, "board_end": board_after,
			"economy_actions": ledger.events.slice(event_start),
			"prep_wall_seconds": prep_wall_seconds,
			"combat_seconds": step_count * 0.05,
			"castle_hp_start": hp_before,
			"castle_hp": int(g.castle_hp),
			"leaks": wave_hp_lost,
			"enemy_leaks": w_enemy_leaks,
			"champion_leaks": w_champ_leaks,
			"champion_castle_damage": w_champ_dmg,
			"leaks_by_front": w_leaks_by_front,
			"castle_damage_by_front": w_dmg_by_front,
			"active_fronts": active_fronts,
			"towers": g.towers.size(),
			"towers_bought_map": int(g.economy.tower_buys),
			"grafts_this_wave": w_grafts,
			"actions_this_wave": w_actions,
			"mana_start": snappedf(w_mana_start, 0.1),
			"mana_earned": snappedf(w_mana_earned, 0.1),
			"rune_mana_earned": snappedf(w_rune_mana, 0.1),
			"mana_spent": snappedf(w_mana_spent, 0.1),
			"mana_end": snappedf(float(g.mana), 0.1),
			"stones_start": w_stones_start,
			"stones_earned": w_stones_earned,
			"stones_spent": w_stones_spent,
			"stones_end": int(g.stones),
			"artifacts": g.artifacts.ids().size(),
		})

		if g.wave_state == "travel":
			if cur_map not in maps_cleared:
				maps_cleared.append(cur_map)
			if cur_map == 1:
				map1_cleared = true
			if cur_map >= map_limit:
				outcome = "cleared"
				break
		if wave_fell:
			outcome = "castle_lost"
			break

	if int(g.economy.tower_buys) > max_towers_bought_in_map:
		max_towers_bought_in_map = int(g.economy.tower_buys)
	if _price_cap_bound(g, live_price_model):
		cap_bound_next_quote = true

	var families_used: Dictionary = {}
	var supporter_count := 0
	var final_grafts_on_board := 0
	for t in g.towers:
		if str(t.role()) == "supporter":
			supporter_count += 1
		if t.rune is Dictionary:
			final_grafts_on_board += PlayerObs._count_grafts(t.rune)
			var fams: Array[String] = []
			PlayerObs._collect_families(t.rune, fams)
			for f in fams:
				families_used[f] = true
				all_families_used[f] = true

	var camps_destroyed := 0
	var camps_routed := 0
	var camps_standing := 0
	if g.camps != null and g.camps.roads_v1:
		for c: Dictionary in g.camps.camps:
			match str(c.get("status", "")):
				"destroyed": camps_destroyed += 1
				"routed": camps_routed += 1
				_: camps_standing += 1

	var last_buy: Dictionary = tower_buy_events.back() if not tower_buy_events.is_empty() else {}
	var max_tower_price := 0
	for ev in tower_buy_events:
		max_tower_price = maxi(max_tower_price, int(ev.stones_paid))

	var most_leaked_front_count := -1
	var best_cnt := 0
	for rk in leaks_by_front.keys():
		if int(leaks_by_front[rk]) > best_cnt:
			best_cnt = int(leaks_by_front[rk])
			most_leaked_front_count = int(rk)

	var most_leaked_front_dmg := -1
	var best_dmg := 0
	for rk in castle_damage_by_front.keys():
		if int(castle_damage_by_front[rk]) > best_dmg:
			best_dmg = int(castle_damage_by_front[rk])
			most_leaked_front_dmg = int(rk)

	var completed_campaign := outcome == "cleared" and map_limit == 3 and maps_cleared.size() == 3
	var purchased := {}
	var settlement: Dictionary = g.last_settlement.duplicate(true)
	if completed_campaign:
		if g.meta != null:
			g.meta.on_map_completed()
		# The live game currently travels beyond map three. Use its final settlement
		# reason for ending a surviving run at this diagnostic campaign boundary.
		settlement = g.settle_run("abandoned")
	if account_state != "" and account_state != "diagnostic" and outcome in ["castle_lost", "cleared"] and not settlement.is_empty():
		purchased = Plans.spend(g.account, spending)
	var account_after := Plans.snapshot(g.account)
	var metrics := ledger.summary(wave_logs)
	var elapsed := (Time.get_ticks_usec() - started) / 1e6
	var summary := {
		"policy_version": policy_version, "account_state": account_state if account_state != "" else "diagnostic",
		"run_number": run_number, "spending": spending, "account_before": account_before, "account_after": account_after,
		"unlocks_bought": purchased, "run_unlocks": run_unlocks, "settlement": settlement, "campaign_completed": completed_campaign,
		"xp_earned": int(account_after.xp) - int(account_before.xp),
		"grace_points_earned": int(account_after.grace_earned) - int(account_before.grace_earned),
		"specialization_points_earned": int(account_after.spec_budget) - int(account_before.spec_budget),
		"hrp_earned": int(account_after.hrp_earned) - int(account_before.hrp_earned),
		"meta_rewards": g.meta.run_summary() if g.meta != null else {},
		"wall_seconds": elapsed, "combat_wall_seconds": combat_accum, "combat_seconds": total_sim_seconds,
		"xp_per_combat_hour": 3600.0 * (int(account_after.xp) - int(account_before.xp)) / maxf(0.001, total_sim_seconds + ledger.scout_seconds),
		"economy_telemetry": metrics, "camps_by_biome": biome_camps,
		"champion_first_leaks": champion_leaks.duplicate(),
		"north_star": [int(g.campaign.run.map_index), total_waves_cleared, maps_cleared.size()],
		"policy": policy_id,
		"tier": tier,
		"is_omniscient": omniscient,
		"seed": run_seed,
		"roads_v1": use_roads,
		"map_limit": map_limit,
		"override_file": OS.get_environment("RUNECRAFT_BALANCE_OVERRIDE"),
		"economy_params": {
			"tower_price": live_price_model,
			"tower_cost_base": tower_cost_base,
			"tower_cost_growth": tower_cost_growth,
			"tower_price_max_mult": tower_price_max_mult,
			"tower_body_price_mult": tower_body_price_mult,
		},
		"outcome": outcome,
		"cleared": outcome == "cleared",
		"map1_cleared": map1_cleared,
		"maps_cleared": maps_cleared,
		"map_reached": int(g.campaign.run.map_index),
		"waves_cleared": int(g.wave),
		"death_map": death_map,
		"death_wave": death_wave,
		"total_waves_attempted": total_waves_attempted,
		"total_waves_cleared": total_waves_cleared,
		"castle_hp": int(g.castle_hp),
		"total_leaks": total_castle_damage,
		"total_enemy_leaks": total_enemy_leaks,
		"towers_final": g.towers.size(),
		"supporters_final": supporter_count,
		"towers_bought_total": towers_bought_total,
		"towers_bought_last_map": int(g.economy.tower_buys),
		"max_towers_bought_in_map": max_towers_bought_in_map,
		"last_tower_stone_price": int(last_buy.get("stones_paid", 0)),
		"max_tower_stone_price": max_tower_price,
		"next_tower_cost_at_end": int(g.economy.tower_cost()),
		"tower_price_cap_bound_any_buy": cap_bound_any_buy,
		"tower_price_cap_bound_next_quote": cap_bound_next_quote,
		"last_tower_buy_event": last_buy,
		"tower_buy_events": tower_buy_events,
		"families_used": families_used.keys(),
		"all_families_used": all_families_used.keys(),
		"distinct_families": families_used.size(),
		"distinct_families_all": all_families_used.size(),
		"total_actions": total_actions,
		"total_grafts": total_grafts,
		"final_grafts_on_board": final_grafts_on_board,
		"total_scouts": total_scouts,
		"total_pois": total_pois,
		"total_merchant_buys": total_merchant_buys,
		"artifacts": g.artifacts.ids(),
		"champion_leaks_count": champion_leaks.size(),
		"champion_leaks_castle_damage": champion_leaks_damage,
		"non_champion_leaks_count": non_champion_leaks_count,
		"non_champion_leaks_castle_damage": non_champion_leaks_damage,
		"champion_leaks": champion_leaks,
		"leaks_by_front": leaks_by_front,
		"castle_damage_by_front": castle_damage_by_front,
		"most_leaked_front_by_count": most_leaked_front_count,
		"most_leaked_front_by_damage": most_leaked_front_dmg,
		"camps_last_map": {
			"destroyed": camps_destroyed,
			"routed": camps_routed,
			"standing": camps_standing,
		},
		"start_mana": snappedf(start_mana, 0.1),
		"start_stones": start_stones,
		"mana_end": snappedf(float(g.mana), 0.1),
		"stones_end": int(g.stones),
		"total_mana_earned": snappedf(total_mana_earned, 0.1),
		"total_mana_spent": snappedf(total_mana_spent, 0.1),
		"total_stones_earned": total_stones_earned,
		"total_stones_spent": total_stones_spent,
		"rune_income_total": snappedf(cumulative_rune_income, 0.1),
		"wave_logs": wave_logs,
	}

	if out_path != "":
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("Cannot write campaign result: " + out_path)
			quit(2)
			return
		f.store_string(JSON.stringify(summary, "  "))
		f.close()
	if trace_file != null:
		trace_file.close()

	print("STRATEGY_TELEMETRY policy=%s tier=%s seed=%d map=%d wave=%d outcome=%s map1=%s bought=%d last_price=%d cap_bound=%s champ_leaks=%d/%d grafts=%d fams=%d" % [
		policy_id, tier, run_seed, int(g.campaign.run.map_index), int(g.wave), outcome, str(map1_cleared),
		towers_bought_total, int(last_buy.get("stones_paid", 0)), str(cap_bound_any_buy),
		champion_leaks.size(), champion_leaks_damage, total_grafts, families_used.size(),
	])
	root.remove_child(scene)
	scene.free()
	await process_frame
	quit(3 if outcome == "stalled" else 0)


func _price_cap_bound(g, price_model: Dictionary) -> bool:
	for role in ["attacker", "supporter"]:
		var n := Quotes.role_buys(g, role)
		if Quotes.uncapped_multiplier(g, price_model, role, n) >= float(price_model.max_mult) - 1e-6:
			return true
	return false


func _prepare_account() -> bool:
	if policy_version not in ["legacy", "improved"] or tier not in PolicyBrain.TIERS or spending not in Plans.DIRECTIONS:
		push_error("Invalid policy version, competence, or spending direction")
		return false
	if policy_id not in PolicyBrain.POLICIES and not (policy_id == "deliberate_loss" and policy_version == "improved"):
		push_error("Unknown policy: " + policy_id)
		return false
	if account_state == "":
		return true
	if tier == "omniscient_upper_bound" and account_state != "diagnostic":
		push_error("Omniscient runs are diagnostic only")
		return false
	if not use_roads or map_limit != 3:
		push_error("Campaign account modes require roads_v1 and three maps")
		return false
	var directory := ProjectSettings.globalize_path("res://tests/artifacts/progression").simplify_path() + "/"
	if not OS.get_user_data_dir().simplify_path().begins_with(directory):
		push_error("Run campaign simulations with project-local XDG directories")
		return false
	var fixtures: Variant = JSON.parse_string(FileAccess.get_file_as_string(Plans.STATES))
	if account_state != "diagnostic" and (not fixtures is Dictionary or not fixtures.states.has(account_state)):
		push_error("Unknown controlled account: " + account_state)
		return false
	if account_file != "":
		var path := ProjectSettings.globalize_path(account_file).simplify_path()
		if not path.begins_with(directory) or not path.ends_with("/account.json") or account_state == "diagnostic":
			push_error("Account file must be a campaign-local account.json")
			return false
		Account.shared_path_override = path
		Account.reset_shared()
	var account = Account.shared()
	if account_state != "diagnostic" and run_number == 1:
		if not Plans.replay(account, fixtures.states[account_state]):
			push_error("Controlled account could not be replayed")
			return false
	elif account_state != "diagnostic":
		if not account.persistent() or preload("res://scripts/meta/progression.gd").active_run(account) != "":
			push_error("Continuation needs a settled persistent account")
			return false
		var current_id := "progression-%d-%d" % [run_seed, run_number]
		if account.data.progress.runs.has(current_id):
			push_error("Run ID already settled: " + current_id)
			return false
	return true


func _trace(row: Dictionary) -> void:
	if trace_file != null:
		trace_file.store_line(JSON.stringify(row))


func _trace_decision(g, wave: int, obs: Dictionary, act: Dictionary, planner, improved: bool, ok) -> void:
	if trace_file == null:
		return
	var row := {"map": int(g.campaign.run.map_index), "wave": wave, "phase": "prep", "ok": ok,
		"wallet": obs.wallet, "wallet_after": {"mana": float(g.mana), "stones": int(g.stones)},
		"chosen": act, "next_wave_fronts": obs.next_wave_fronts}
	if ok == false:
		row["engine_message"] = str(g.message)
	if improved:
		row["candidates"] = planner.candidates
	elif act.action == "done" or ok == false:
		var fair := PlayerObs.observe(g, obs.last_wave, false, true)
		row["counterfactual_state"] = "after_rejected_action" if ok == false else "same_state"
		row["counterfactual"] = planner.decide(g, fair, policy_id, tier)
		row["counterfactual_candidates"] = planner.candidates
	_trace(row)


func _execute_campaign_action(g, act: Dictionary) -> bool:
	match str(act.action):
		"recruit_merchant":
			return g.merchants.recruit(str(act.merchant_id))
		"combine_armory":
			return g.combine_bodies_cross_type(int(act.a), int(act.b))
		"combine_tower_rune":
			return _combine_tower_rune(g, act)
		"buy_and_socket":
			var tower = _tower_by_tid(g, int(act.tid))
			var slot: int = g.first_free_inv()
			return tower != null and slot >= 0 and g.buy_rune(str(act.family), int(act.grade)) and g.socket(tower, slot)
		"buy_and_place_body":
			var slot: int = g.armory.find(null)
			return slot >= 0 and g.buy_body(str(act.body_id), int(act.grade)) and g.use_tower_body(slot, act.cell)
		"graft_tower", "upgrade_rune_root_replace":
			return _craft_campaign_rune(g, act)
		"buy_merchant":
			var ok: bool = g.merchants.buy_offer(str(act.merchant_id), str(act.offer_id))
			if ok and not g.merchants.pending.is_empty():
				_claim_pack(g, act)
			return ok
		"scout":
			var old_pos: Vector2 = g.world_rt.probe.pos
			var ok := _execute_action(g, act)
			ledger.scout_seconds += old_pos.distance_to(g.world_rt.probe.pos) / float(g.world_rt.probe.speed)
			return ok and old_pos != g.world_rt.probe.pos
		_:
			return _execute_action(g, act)


func _combine_tower_rune(g, act: Dictionary) -> bool:
	var tower = _tower_by_tid(g, int(act.tid))
	if tower == null or tower.rune == null:
		return false
	var donor_slot: int = act.inv_slot
	if donor_slot < 0:
		donor_slot = g.first_free_inv()
		act["purchase_cost"] = Quotes.rune(g, str(act.family), int(act.grade))
		if donor_slot < 0 or not g.buy_rune(str(act.family), int(act.grade)):
			act["purchase_cost"] = 0
			return false
	var host_slot: int = g.first_free_inv()
	if host_slot < 0 or not g.unsocket(tower):
		return false
	var combined: bool = g.combine(host_slot, donor_slot)
	return g.socket(tower, host_slot) and combined


func _craft_campaign_rune(g, act: Dictionary) -> bool:
	var tower = _tower_by_tid(g, int(act.tid))
	if tower == null or tower.rune == null:
		return false
	var root_replace: bool = act.action == "upgrade_rune_root_replace"
	var other_slot: int = act.inv_slot
	if other_slot < 0:
		var family := str(act.family if root_replace else act.donor_family)
		var grade := int(act.grade if root_replace else act.donor_grade)
		other_slot = g.first_free_inv()
		act["purchase_cost"] = Quotes.rune(g, family, grade)
		if other_slot < 0 or not g.buy_rune(family, grade):
			act["purchase_cost"] = 0
			return false
	var host_recipe: String = g.runlog.recipe(tower.rune)
	var host_slot: int = g.first_free_inv()
	if host_slot < 0 or not g.unsocket(tower):
		return false
	var base_slot := other_slot if root_replace else host_slot
	var ok: bool = g.craft_set_base(base_slot)
	if ok:
		ok = g.craft_set_root_replacement(host_slot) if root_replace else g.craft_add(str(act.slot), other_slot, str(act.pick))
	if ok and g.do_craft():
		return g.socket_output(tower)
	g.craft_clear()
	for i in g.inventory.size():
		if g.inventory[i] != null and g.runlog.recipe(g.inventory[i]) == host_recipe:
			g.socket(tower, i)
			break
	return false


func _claim_pack(g, act: Dictionary) -> void:
	var options: Array = g.merchants.pending.options
	var order := range(options.size())
	order.sort_custom(func(a, b): return _pack_score(options[a]) > _pack_score(options[b]))
	order = order.slice(0, int(g.merchants.pending.kept))
	act["awarded_bodies"] = []
	if g.merchants.confirm_pack(order):
		for i in order:
			if options[i].has("tower"):
				act.awarded_bodies.append(options[i])


func _pack_score(item: Dictionary) -> float:
	var value := float(item.get("grade", 1)) * 10.0
	if item.has("tower") and Bodies.role(str(item.tower)) == "supporter":
		value += 5.0 if policy_id == "support_architect" else -5.0
	return value


func _execute_action(g, act: Dictionary) -> bool:
	if not g.can_act():
		return false
	match str(act.get("action", "")):
		"combine_inv":
			return g.store.combine(int(act.a), int(act.b))
		"socket_inv":
			var t = _tower_by_tid(g, int(act.tid))
			return t != null and g.socket(t, int(act.inv_slot))
		"buy_and_socket":
			var t = _tower_by_tid(g, int(act.tid))
			if t == null:
				return false
			var free_i: int = g.inventory.find(null)
			if free_i < 0 or not g.buy_rune(str(act.family), int(act.grade)):
				return false
			var slot := _find_bought_rune(g, str(act.family), int(act.grade))
			return slot >= 0 and g.socket(t, slot)
		"place_armory":
			return g.use_tower_body(int(act.armory_slot), act.cell)
		"buy_and_place_body":
			var bid := str(act.body_id)
			var bgrade := int(act.get("grade", 1))
			if not g.buy_body(bid, bgrade):
				return false
			var aslot := _find_armory_body(g, bid, bgrade)
			return aslot >= 0 and g.use_tower_body(aslot, act.cell)
		"upgrade_rune_direct":
			var t = _tower_by_tid(g, int(act.tid))
			if t == null or g.store.free_slots() < 2:
				return false
			if not g.buy_rune(str(act.family), int(act.grade)):
				return false
			var slot := _find_bought_rune(g, str(act.family), int(act.grade))
			if slot < 0:
				return false
			if not g.unsocket(t):
				return false
			return g.socket(t, slot)
		"upgrade_rune_root_replace":
			return _do_root_replace(g, act)
		"graft_tower":
			return _do_graft_tower(g, act)
		"buy_merchant":
			return g.merchants.buy_offer(str(act.merchant_id), str(act.offer_id))
		"interact_poi":
			if not g.structures.interact(str(act.poi_id)):
				return false
			return true
		"scout":
			if g.world_rt == null:
				return false
			g.world_rt.send_probe(act.cell)
			var guard := 0
			while g.world_rt.probe.moving() and guard < 200:
				g.world_rt.process(0.1, 0.1)
				guard += 1
			return true
	return false


func _do_root_replace(g, act: Dictionary) -> bool:
	var t = _tower_by_tid(g, int(act.tid))
	if t == null or t.rune == null or g.store.free_slots() < 2:
		return false
	var old_recipe: String = g.rl.canonical(t.rune)
	if not g.buy_rune(str(act.family), int(act.grade)):
		return false
	var carrier_slot := _find_bought_rune(g, str(act.family), int(act.grade))
	if carrier_slot < 0:
		return false
	if not g.unsocket(t):
		return false
	var old_slot := -1
	for i in g.inventory.size():
		if i != carrier_slot and g.inventory[i] != null and g.rl.canonical(g.inventory[i]) == old_recipe:
			old_slot = i
			break
	if old_slot < 0:
		return false
	if not g.craft_set_base(carrier_slot):
		g.socket(t, old_slot)
		return false
	if not g.craft_set_root_replacement(old_slot):
		g.craft_clear()
		g.socket(t, old_slot)
		return false
	if not g.do_craft():
		g.craft_clear()
		g.socket(t, old_slot)
		return false
	return g.socket_output(t)


func _do_graft_tower(g, act: Dictionary) -> bool:
	var t = _tower_by_tid(g, int(act.tid))
	if t == null or t.rune == null or g.store.free_slots() < 2:
		return false
	if not g.buy_rune(str(act.donor_family), int(act.donor_grade)):
		return false
	var donor_slot := _find_bought_rune(g, str(act.donor_family), int(act.donor_grade))
	if donor_slot < 0:
		return false
	if not g.unsocket(t):
		return false
	var host_slot := -1
	for i in g.inventory.size():
		if i == donor_slot or g.inventory[i] == null:
			continue
		if str(g.inventory[i].get("rune", "")) == str(t.rune.get("rune", "")) if t.rune is Dictionary else true:
			host_slot = i
			break
	if host_slot < 0:
		for i in g.inventory.size():
			if i != donor_slot and g.inventory[i] != null:
				host_slot = i
				break
	if host_slot < 0:
		return false
	if not g.craft_set_base(host_slot):
		return false
	if not g.craft_add(str(act.slot), donor_slot, str(act.get("pick", ""))):
		g.craft_clear()
		g.socket(t, host_slot)
		return false
	if not g.do_craft():
		g.craft_clear()
		g.socket(t, host_slot)
		return false
	return g.socket_output(t)


func _resolve_modals(g, prev_telemetry: Dictionary, omniscient: bool) -> void:
	if not g.structures.is_open():
		if g.wave_state == "resolve":
			g._continue_director_resolve()
		return
	var d: Dictionary = g.structures.meta().decision
	var mode := str(d.get("mode", ""))
	var before := ledger.snapshot(g)
	var resolving_wave := int(g.wave) if g.wave_state == "resolve" else int(g.wave) + 1
	var detail := {"action": "resolve", "reason": mode}
	if mode == "receipt":
		if not g.structures.choose(0):
			g.structures.cancel()
		return
	if mode == "artifact":
		var phase := str(d.get("phase", "pick"))
		if phase == "replace":
			var rep: int = maxi(0, int(g.artifacts.lowest_rarity_slot()))
			var replaced: bool = g.structures.choose(rep)
			if not replaced:
				g.structures.cancel()
			ledger.action(g, before, detail, resolving_wave, replaced)
			return
		var ids: Array = d.get("ids", [])
		var obs := PlayerObs.observe(g, prev_telemetry, omniscient)
		var visible_ids: Array = ids.duplicate()
		if policy_version == "improved" and d.has("boss"):
			# A player can flip each offered card before selecting Take.
			var public_view: Dictionary = g.structures.decision_view()
			for option in public_view.options:
				g.structures.reveal_boss_relic(str(option.id))
			visible_ids = g.structures.decision_view().revealed_ids
		if policy_version == "improved" and d.has("merchant"):
			var public_view: Dictionary = g.structures.decision_view()
			visible_ids = []
			for i in ids.size():
				if not public_view.options[i].get("disabled", false):
					visible_ids.append(ids[i])
		var pick := PolicyBrain.choose_artifact(g, obs, visible_ids, policy_id, tier)
		var chosen_id := str(pick.id)
		var idx: int = ids.find(chosen_id)
		if idx < 0:
			idx = 0
		var take := not visible_ids.is_empty()
		if take and policy_version == "improved" and g.artifacts.is_full():
			var lowest := INF
			for aid in obs.artifacts:
				lowest = minf(lowest, Advisor.score_artifact(g, obs, str(aid), policy_id))
			take = float(pick.score) > lowest
		var accepted: bool = take and g.structures.choose(idx)
		if not accepted:
			g.structures.cancel()
		var offer := {"map": int(g.campaign.run.map_index), "wave": resolving_wave, "phase": "resolve",
			"source": str(d.get("source", "")), "offered": visible_ids, "chosen": chosen_id if accepted else "",
			"scores": visible_ids.map(func(id): return {"id": id, "score": Advisor.score_artifact(g, obs, str(id), policy_id)}),
			"reason": str(pick.reason)}
		ledger.artifact_offers.append(offer)
		ledger.action(g, before, detail, resolving_wave, accepted)
		_trace(offer)
		return
	var view: Dictionary = g.structures.decision_view()
	var opts: Array = view.get("options", [])
	var poi_kind := str(view.get("poi_kind", ""))
	detail["poi_kind"] = poi_kind
	var option_order := range(opts.size())
	if policy_version == "improved":
		option_order.sort_custom(func(a, b): return _structure_score(g, poi_kind, opts[a]) > _structure_score(g, poi_kind, opts[b]))
	for i in option_order:
		if bool(opts[i].get("disabled", false)):
			continue
		if policy_version == "improved" and _structure_score(g, poi_kind, opts[i]) < 0.0:
			continue
		if g.structures.choose(i):
			detail["option"] = opts[i].get("action", opts[i].get("label", ""))
			_trace_modal(g, resolving_wave, mode, opts, i)
			ledger.action(g, before, detail, resolving_wave, true)
			return
	if d.has("poi"):
		declined_pois[str(d.poi)] = true
	g.structures.cancel()
	_trace_modal(g, resolving_wave, mode, opts, -1)
	ledger.action(g, before, detail, resolving_wave, false)


func _trace_modal(g, wave: int, mode: String, options: Array, chosen: int) -> void:
	if trace_file == null:
		return
	var public_options := options.map(func(opt): return {
		"label": opt.get("label", ""), "availability": not opt.get("disabled", false),
		"mana": opt.get("cost_mana", 0), "stones": opt.get("cost_stones", 0),
	})
	_trace({"map": int(g.campaign.run.map_index), "wave": wave, "phase": "resolve",
		"mode": mode, "options": public_options, "chosen_index": chosen})


func _structure_score(g, kind: String, option: Dictionary) -> float:
	if kind == "" and option.has("kind"):
		var visible_kind := str(option.kind)
		if visible_kind == "runestone":
			return 50.0
		if visible_kind == "caravan" or visible_kind == "cave":
			return 55.0 if policy_id == "artifact_adapter" else 30.0
	if kind == "forge":
		var tower = _tower_by_tid(g, int(option.get("tid", -1)))
		if tower == null:
			return -1.0
		if tower.rune == null:
			return 60.0
		var row: Dictionary = g.damage_ledger.last.get(int(tower.tid), {})
		return 8.0 if not row.is_empty() and float(row.get("real", 0.0)) == 0.0 else -1.0
	if bool(option.get("hrp", false)):
		return 65.0 if g.towers.size() >= 2 else 15.0
	if str(option.get("action", "")) == "supply":
		return 50.0 if g.stones < g.tower_cost() else 25.0
	return 20.0


func _collect_telemetry(g, prev_mana_by_tid: Dictionary) -> Dictionary:
	var leaked_by_road := {}
	var seen_by_road := {}
	if g.camps != null and g.camps.roads_v1:
		for cid in g.camps.outcomes.keys():
			var c: Dictionary = g.camps.camps[int(cid)]
			var r: int = int(c.road)
			leaked_by_road[r] = int(leaked_by_road.get(r, 0)) + int(g.camps.outcomes[cid].get("leaks", 0))
			if bool(c.get("discovered", false)):
				var arr: Array = seen_by_road.get(r, [])
				for sk in c.get("seen_kinds", []):
					if sk not in arr:
						arr.append(sk)
				seen_by_road[r] = arr

	var tower_dmg := {}
	var last_ledger: Dictionary = g.damage_ledger.last if g.damage_ledger != null else {}
	for tid in last_ledger.keys():
		var row: Dictionary = last_ledger[tid]
		tower_dmg[int(tid)] = {
			"real": float(row.get("real", 0.0)),
			"overkill": float(row.get("overkill", 0.0)),
			"kills": int(row.get("kills", 0)),
		}

	var mana_delta := {}
	if g.economy != null:
		for skey in g.economy.source_income.keys():
			var s := str(skey)
			var parts := s.split(":")
			if parts.size() >= 1 and parts[0].is_valid_int():
				var tid := int(parts[0])
				var cur := float(g.economy.source_income[skey])
				var prev := float(prev_mana_by_tid.get(tid, 0.0))
				mana_delta[tid] = float(mana_delta.get(tid, 0.0)) + maxf(0.0, cur - prev)
				prev_mana_by_tid[tid] = cur

	return {
		"leaked_by_road": leaked_by_road,
		"seen_kinds_by_road": seen_by_road,
		"tower_damage": tower_dmg,
		"mana_earned_by_tower": mana_delta,
	}


func _tower_by_tid(g, tid: int):
	for t in g.towers:
		if is_instance_valid(t) and int(t.tid) == tid:
			return t
	return null


func _find_bought_rune(g, family: String, grade: int) -> int:
	for i in range(g.inventory.size() - 1, -1, -1):
		var item = g.inventory[i]
		if item is Dictionary and str(item.get("rune", "")) == family and int(item.get("grade", 0)) == grade and item.get("grafts", {}).is_empty():
			return i
	return -1


func _find_armory_body(g, bid: String, grade: int) -> int:
	for i in range(g.armory.size() - 1, -1, -1):
		var item = g.armory[i]
		if item is Dictionary and str(item.get("tower", "")) == bid and int(item.get("grade", 0)) == grade:
			return i
	return -1
