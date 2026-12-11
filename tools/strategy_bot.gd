extends SceneTree
## Strategy-oriented, non-cheating automated player runner for Gameplay V2.
##
## Uses strictly fair `PlayerObservation` (`tools/player_obs.gd`) and `PolicyBrain`
## (`tools/policy_brain.gd`) through `game.can_act()` in prep ONLY (Model A compliant).
##
## Usage:
##   godot --headless --path . --script res://tools/strategy_bot.gd -- \
##     --policy adaptive_generalist --tier advanced --seed 3 --maps 1 --roads 1 \
##     --out tests/artifacts/policy_runs/run.json [--trace tests/artifacts/policy_runs/run.jsonl]

const PlayerObs := preload("res://tools/player_obs.gd")
const PolicyBrain := preload("res://tools/policy_brain.gd")
const Bodies := preload("res://scripts/bodies.gd")

var policy_id := "adaptive_generalist"
var tier := "advanced"
var run_seed := 3
var map_limit := 1
var use_roads := true
var max_waves := 25
var out_path := ""
var trace_path := ""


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
	_run.call_deferred()


func _run() -> void:
	var GameScript = load("res://scripts/game.gd")
	GameScript.new_runs_roads = use_roads
	GameScript.new_runs_layout_v4 = true
	GameScript.new_runs_all_unlocked = true
	GameScript.new_runs_supporters = true
	seed(run_seed)

	var scene: Node = load("res://main.tscn").instantiate()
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

	var omniscient := (tier == "omniscient_upper_bound")
	var trace_lines: PackedStringArray = []
	var prev_telemetry := {}
	var prev_mana_by_tid := {}
	var total_actions := 0
	var total_grafts := 0
	var total_scouts := 0
	var total_pois := 0
	var total_leaks := 0
	var wave_logs: Array[Dictionary] = []
	var outcome := "wave_limit"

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
			if int(g.campaign.run.map_index) >= map_limit:
				outcome = "cleared"
				break
			var travel_frames := 0
			while g.wave_state == "travel" and travel_frames < 1200:
				await process_frame
				travel_frames += 1
			if g.wave_state == "travel":
				outcome = "stalled"
				break
			prev_telemetry = {}
			prev_mana_by_tid = {}
			continue
		if g.wave_state == "resolve" or g.structures.is_open():
			_resolve_modals(g, prev_telemetry, omniscient, trace_lines)
			continue

		# PREP PHASE (unlimited prep, Model A lawful actions only)
		var prep_steps := 0
		while prep_steps < 48 and g.wave_state == "build" and g.can_act():
			if g.structures.is_open():
				_resolve_modals(g, prev_telemetry, omniscient, trace_lines)
				continue
			var obs := PlayerObs.observe(g, prev_telemetry, omniscient)
			var act := PolicyBrain.plan_prep_step(g, obs, policy_id, tier)
			if str(act.get("action", "done")) == "done":
				break
			var ok := _execute_action(g, act)
			if trace_path != "":
				trace_lines.append(JSON.stringify({
					"wave": int(g.wave) + 1, "phase": "prep", "ok": ok,
					"action": str(act.action), "reason": str(act.get("reason", "")),
					"mana": snappedf(float(g.mana), 0.1), "stones": int(g.stones),
				}))
			if not ok:
				break
			total_actions += 1
			if str(act.action) == "graft_tower":
				total_grafts += 1
			elif str(act.action) == "scout":
				total_scouts += 1
			elif str(act.action) == "interact_poi":
				total_pois += 1
			prep_steps += 1

		# Start wave manually (Model A)
		var hp_before := int(g.castle_hp)
		var wave_num := int(g.wave) + 1
		g.start_wave()
		if g.wave_state == "build":
			outcome = "cleared" if (g.camps != null and g.camps.last_wave() <= int(g.wave)) else "stalled"
			break

		# Simulate combat automatically (zero player actions during combat — Model A!)
		var step_count := 0
		while g.wave_state in ["spawning", "fighting"] and step_count < 7200:
			g._sim_step(0.05)
			g._cleanup_dead()
			step_count += 1
			if g.wave_state == "lost" or int(g.castle_hp) <= 0:
				break

		# Collect fair post-wave telemetry (only visible post-wave stats!)
		prev_telemetry = _collect_telemetry(g, prev_mana_by_tid)
		var wave_leaks := maxi(0, hp_before - int(g.castle_hp))
		total_leaks += wave_leaks
		waves_run += 1
		wave_logs.append({
			"map": int(g.campaign.run.map_index),
			"wave": wave_num,
			"castle_hp": int(g.castle_hp),
			"leaks": wave_leaks,
			"towers": g.towers.size(),
			"mana_end": snappedf(float(g.mana), 0.1),
			"stones_end": int(g.stones),
			"artifacts": g.artifacts.ids().size(),
		})

		# Resolve any camp victory modals queued at wave end
		var modal_guard := 0
		while (g.wave_state == "resolve" or g.structures.is_open()) and modal_guard < 16:
			_resolve_modals(g, prev_telemetry, omniscient, trace_lines)
			modal_guard += 1

		if g.wave_state == "travel" and int(g.campaign.run.map_index) >= map_limit:
			outcome = "cleared"
			break
		if g.wave_state == "lost" or int(g.castle_hp) <= 0:
			outcome = "castle_lost"
			break

	var families_used: Dictionary = {}
	var supporter_count := 0
	for t in g.towers:
		if str(t.role()) == "supporter":
			supporter_count += 1
		if t.rune is Dictionary:
			var fams: Array[String] = []
			PlayerObs._collect_families(t.rune, fams)
			for f in fams:
				families_used[f] = true

	var summary := {
		"policy": policy_id,
		"tier": tier,
		"is_omniscient": omniscient,
		"seed": run_seed,
		"roads_v1": use_roads,
		"outcome": outcome,
		"cleared": outcome == "cleared",
		"map_reached": int(g.campaign.run.map_index),
		"waves_cleared": int(g.wave),
		"castle_hp": int(g.castle_hp),
		"total_leaks": total_leaks,
		"towers_final": g.towers.size(),
		"supporters_final": supporter_count,
		"families_used": families_used.keys(),
		"distinct_families": families_used.size(),
		"total_actions": total_actions,
		"total_grafts": total_grafts,
		"total_scouts": total_scouts,
		"total_pois": total_pois,
		"artifacts": g.artifacts.ids(),
		"mana_end": snappedf(float(g.mana), 0.1),
		"stones_end": int(g.stones),
		"rune_income_total": snappedf(float(g.economy.total_rune_income), 0.1),
		"wave_logs": wave_logs,
	}

	if out_path != "":
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(summary, "  "))
			f.close()
	if trace_path != "":
		DirAccess.make_dir_recursive_absolute(trace_path.get_base_dir())
		var tf := FileAccess.open(trace_path, FileAccess.WRITE)
		if tf != null:
			tf.store_string("\n".join(trace_lines) + "\n")
			tf.close()

	print("STRATEGY_BOT policy=%s tier=%s seed=%d outcome=%s wave=%d hp=%d towers=%d grafts=%d families=%d" % [
		policy_id, tier, run_seed, outcome, int(g.wave), int(g.castle_hp), g.towers.size(), total_grafts, families_used.size()
	])
	quit(0)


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
			# Find the newly bought rune in inventory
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
	var host_recipe: String = g.rl.canonical(t.rune)
	var host_family: String = str(t.rune.get("rune", ""))
	if not g.buy_rune(str(act.donor_family), int(act.donor_grade)):
		return false
	var donor_slot := _find_bought_rune(g, str(act.donor_family), int(act.donor_grade))
	if donor_slot < 0:
		return false
	if not g.unsocket(t):
		return false
	# Find the unsocketed host (exact recipe first, then matching family != donor_slot)
	var host_slot := -1
	for i in g.inventory.size():
		if i == donor_slot or g.inventory[i] == null:
			continue
		if g.rl.canonical(g.inventory[i]) == host_recipe:
			host_slot = i
			break
	if host_slot < 0:
		for i in g.inventory.size():
			if i == donor_slot or g.inventory[i] == null:
				continue
			if str(g.inventory[i].get("rune", "")) == host_family:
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


func _resolve_modals(g, prev_telemetry: Dictionary, omniscient: bool, trace_lines: PackedStringArray) -> void:
	if not g.structures.is_open():
		if g.wave_state == "resolve":
			g._continue_director_resolve()
		return
	var d: Dictionary = g.structures.meta().decision
	var mode := str(d.get("mode", ""))
	if mode == "receipt":
		if not g.structures.choose(0):
			g.structures.cancel()
		return
	if mode == "artifact":
		var phase := str(d.get("phase", "pick"))
		if phase == "replace":
			var rep: int = maxi(0, int(g.artifacts.lowest_rarity_slot()))
			if not g.structures.choose(rep):
				g.structures.cancel()
			return
		var ids: Array = d.get("ids", [])
		var obs := PlayerObs.observe(g, prev_telemetry, omniscient)
		var pick := PolicyBrain.choose_artifact(g, obs, ids, policy_id, tier)
		var chosen_id := str(pick.id)
		var idx: int = ids.find(chosen_id)
		if idx < 0:
			idx = 0
		if not g.structures.choose(idx):
			g.structures.cancel()
		if trace_path != "":
			trace_lines.append(JSON.stringify({"wave": int(g.wave), "phase": "resolve", "mode": "artifact", "picked": chosen_id, "reason": str(pick.reason)}))
		return
	var view: Dictionary = g.structures.decision_view()
	var opts: Array = view.get("options", [])
	for i in opts.size():
		if not bool(opts[i].get("disabled", false)):
			if g.structures.choose(i):
				return
	g.structures.cancel()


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
