extends "res://tools/graft_control.gd"
## v4: paid, paired recipe shapes; read-only 50-ms control/path observations.
var scenario: String = "ice5_chain"
var observation: Dictionary = {}
var progress_by_id: Dictionary = {}
var observed_enemies: Array = []
var base_ice_grade: int = 5
var target_index: int = 2
var root_slot_name: String = "ice_shards"
var donor_names: Array = ["electric3", "ice3", "water3"]
var donor_slots: Array = ["chain", "ice_hit"]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in range(0,args.size(),2):
		if i+1 >= args.size():
			_require(false,"missing argument")
			return
		match args[i]:
			"--arm": arm = args[i+1]
			"--scenario": scenario = args[i+1]
			"--origin-wave": origin_wave = int(args[i+1])
			"--checkpoint": checkpoint_path = args[i+1]
			"--budget-cap": control_cap = float(args[i+1])
			"--out": out = args[i+1]
			"--seed": bot_seed = int(args[i+1])
			"--waves": max_waves = int(args[i+1])
			"--world": pass
			_:
				_require(false,"unknown option")
				return
	if scenario == "ice4_chain": base_ice_grade = 4
	if scenario == "ice5_area":
		donor_names = ["meteor3","electric3","ice3"]
		donor_slots = ["meteor_area","chain"]
	if scenario.begins_with("mini_"):
		target_index = 1
		root_slot_name = "fire_hit"
		var kind: String = scenario.trim_prefix("mini_")
		donor_names = [kind+"3","electric3","ice3"]
		donor_slots = [{"golem":"golem_punch","hive":"beetle_bite","volcano":"lava_blob","meteor":"meteor_strike"}[kind],"chain"]
	if scenario == "control":
		target_index = 0
		root_slot_name = "chain"
		donor_names = ["water3","electric4","ice3"]
		donor_slots = ["push","chain"]
	if scenario == "fields":
		target_index = 1
		root_slot_name = "burn"
		donor_names = ["fire3","electric3","ice3"]
		donor_slots = ["fire_trail","chain"]
	policy.seed = bot_seed*1009+20261102
	persona = "targeted_"+scenario+"_"+arm
	_run.call_deferred()

func _shop() -> void:
	# Pay for the target Ice grade once the available defence has G2 roots.
	# New-wave stone income can delay the eighth tower past the intervention.
	super._shop()
	if game.towers.size() < 3: return
	for t in game.towers:
		if int(t.rune.grade) < 2: return
	while int(game.towers[2].rune.grade) < base_ice_grade:
		if not _execute({"kind":"upgrade","tower":game.towers[2].tid}): return
	if game.wave >= 10:
		for t in game.towers:
			while int(t.rune.grade) < 3:
				if not _execute({"kind":"upgrade","tower":t.tid}): return

func _recipe_for(_j: int) -> Dictionary:
	var host: Dictionary = game.towers[target_index].rune.duplicate(true)
	var a: Dictionary = game.rl.parse(str(donor_names[0]))
	var b: Dictionary = game.rl.parse(str(donor_names[1]))
	var c: Dictionary = game.rl.parse(str(donor_names[2]))
	if arm == "shallow":
		host.grafts[root_slot_name] = [a,b,c]
	elif arm == "depth2":
		a.grafts[str(donor_slots[0])] = [b,c]
		host.grafts[root_slot_name] = [a]
	else:
		b.grafts[str(donor_slots[1])] = [c]
		a.grafts[str(donor_slots[0])] = [b]
		host.grafts[root_slot_name] = [a]
	return host

func _setup() -> void:
	before_setup = _state()
	setup_start_spent = spent
	checkpoint_wallet = game.mana
	# A cap is never silently reduced: reject an underfunded checkpoint.
	_require(game.mana >= control_cap,"earned checkpoint wallet funds common cap")
	if failed: return
	budget = spent+control_cap
	if arm == "root":
		for iteration in 40:
			var candidates: Array = game.towers.duplicate()
			candidates.sort_custom(func(a,b): return int(a.rune.grade) < int(b.rune.grade) if int(a.rune.grade) != int(b.rune.grade) else int(a.tid) < int(b.tid))
			var upgraded: bool = false
			for t in candidates:
				if _execute({"kind":"upgrade","tower":t.tid}):
					upgraded = true
					break
			if not upgraded: break
	else:
		var plan: Dictionary = _recipe_for(target_index)
		var counters: Dictionary = game.economy.rune_buys.duplicate(true)
		var quote: float = _quote_tree(plan,counters)
		# Host already exists: quote only new donors and their actual craft fees.
		var bare: Dictionary = plan.duplicate(true)
		bare.grafts = {}
		quote -= _quote_tree(bare,game.economy.rune_buys.duplicate(true))
		_require(quote <= control_cap,"plan quote funds: "+str(quote))
		if failed: return
		_require(_open_slots(plan),"all authored abilities unlocked")
		if failed: return
		_install(target_index,plan)
	_require(spent-setup_start_spent <= control_cap+0.001,"budget cap")
	setup_receipts = actions.duplicate(true)
	for t in game.towers:
		for p in t.passives: _require(p == null,"no passives")

func _open_slots(node: Dictionary) -> bool:
	for ab in node.grafts:
		var unlocked: bool = false
		for ability in game.spec.runes[node.rune].abilities:
			if str(ability.id) == str(ab) and int(ability.grade) <= int(node.grade): unlocked = true
		if not unlocked: return false
		for donor in node.grafts[ab]:
			if not _open_slots(donor): return false
	return true

func _hashes() -> Dictionary:
	var hashes: Dictionary = super._hashes()
	hashes["res://tools/graft_targeted.gd"] = FileAccess.get_sha256("res://tools/graft_targeted.gd")
	return hashes

func _observe_before() -> void:
	observed_enemies = game.enemies.duplicate()
	for e in observed_enemies:
		if not e.alive or e.leaked: continue
		var frozen: float = clampf(e.frozen_until-game.now,0.0,0.05)
		var stunned: float = clampf(e.stun_until-game.now,0.0,0.05)
		var slow: float = 0.0
		var slow_left: float = 0.0
		for v in e.get_all("slow"):
			if float(v.pct) > slow and float(v.left) > 0:
				slow = float(v.pct)
				slow_left = float(v.left)
		var slowed: float = clampf(slow_left,0.0,0.05) if slow > 0 else 0.0
		for pair in [["enemy_s",0.05],["frozen_s",frozen],["stunned_s",stunned],["slowed_s",slowed],["controlled_s",maxf(maxf(frozen,stunned),slowed)],["slow_only_s",maxf(0,slowed-maxf(frozen,stunned))],["speed_denial_s",0.05*(1.0-e.speed_factor(game.now))],["wet_s",0.05 if e.has("wet") else 0.0]]:
			observation[pair[0]] = float(observation.get(pair[0],0))+float(pair[1])
		_observe_progress(e)

func _observe_progress(e) -> void:
	var length: float = game.wb.curve.get_baked_length()/2.0
	var p: float = clampf(e.s/length,0.0,1.0)
	progress_by_id[str(e.eid)] = maxf(p,float(progress_by_id.get(str(e.eid),0)))

func _observe_after() -> void:
	# Removed enemies remain valid until the next deferred frame; include death/leak position.
	for e in observed_enemies:
		if is_instance_valid(e): _observe_progress(e)
	for e in game.enemies: _observe_progress(e)
	observation["field_instance_s"] = float(observation.get("field_instance_s",0))+0.05*game.combat.fields.size()

func _control_row(lost: bool, hp_before: int, damage_before: float, kills_before: float, leaks_before: float, time_before: float, stats_before: Dictionary) -> Dictionary:
	var row: Dictionary = super._control_row(lost,hp_before,damage_before,kills_before,leaks_before,time_before,stats_before)
	var total: float = 0.0
	var late: int = 0
	var furthest: float = 0.0
	for p in progress_by_id.values():
		total += float(p)
		furthest = maxf(furthest,float(p))
		if float(p) >= 0.75: late += 1
	observation.merge({"observed_enemies":progress_by_id.size(),"late_path_enemies":late,"sum_max_progress":total,"mean_max_progress":total/maxi(1,progress_by_id.size()),"max_progress":furthest})
	row["observation"] = observation.duplicate(true)
	observation.clear()
	progress_by_id.clear()
	return row

func _run() -> void:
	hashes_at_start = _hashes()
	seed(bot_seed)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.set_process_unhandled_input(false)
	game.speed = 1.0
	_require(not game.sandbox, "expected a native campaign or classic map")
	if failed: return
	if arm != "baseline":
		var source = JSON.parse_string(FileAccess.get_file_as_string(checkpoint_path))
		if not source is Dictionary or not source.get("save") is Dictionary:
			_require(false, "checkpoint is missing or invalid: " + checkpoint_path)
			return
		if not game.restore(source.save):
			_require(false, "public save restore refused: " + checkpoint_path)
			return
		spent = float(source.spent)
		stone_spent = int(source.stones_spent)
		_require(game.wave == origin_wave and game.wave_state == "build","checkpoint boundary")
		_setup()
		if failed: return
	else:
		if not _capture_opening_wallet(): return
		if origin_wave < 1 or origin_wave >= game.camps.last_wave():
			_require(false, "checkpoint wave must precede the end of this map")
			return
		max_waves = origin_wave
	var path_receipt: Array = []
	for cell in game.map.path: path_receipt.append([cell.x,cell.y])
	map_path_sha256 = JSON.stringify(path_receipt).sha256_text()
	mini_spawn_mark = game.combat.minis.spawned.duplicate(true)
	rune_income_mark = game.economy.total_rune_income
	source_income_mark = game.economy.source_income.duplicate(true)
	var wave_mark: int = game.wave
	var hp_mark: int = game.castle_hp
	var damage_mark: float = game.combat.damage_real
	var kills_mark: float = float(game.combat.stats.get("kill",0))
	var leaks_mark: float = float(game.combat.stats.get("leak",0))
	var time_mark: float = game.now
	var stats_mark: Dictionary = game.combat.stats.duplicate(true)
	var wave_rows: Array = []
	while game.wave_state not in ["lost", "travel"]:
		if not _resolve_camp_decisions(): return
		if game.wave_state == "travel": break
		if failed: return
		if game.wave_state == "build":
			if game.wave > wave_mark:
				wave_rows.append(_control_row(false,hp_mark,damage_mark,kills_mark,leaks_mark,time_mark,stats_mark))
				wave_mark = game.wave
				hp_mark = game.castle_hp
				damage_mark = game.combat.damage_real
				kills_mark = float(game.combat.stats.get("kill",0))
				leaks_mark = float(game.combat.stats.get("leak",0))
				time_mark = game.now
				stats_mark = game.combat.stats.duplicate(true)
				if game.wave >= max_waves: break
			if arm == "baseline": _shop()
			if failed: return
			game.start_wave()
		_observe_before()
		game._process(0.05)
		_observe_after()
		game.vfx._process(0.05)
		_capture_damage()
		frame += 1
		if frame % 100 == 0: await process_frame
		if game.now > 12000.0:
			_require(false,"simulation timeout")
			return
	if game.wave_state in ["lost", "travel"] and game.wave > wave_mark:
		wave_rows.append(_control_row(game.wave_state == "lost",hp_mark,damage_mark,kills_mark,leaks_mark,time_mark,stats_mark))
	if arm == "baseline" and game.wave_state == "build":
		var checkpoint: FileAccess = FileAccess.open(checkpoint_path,FileAccess.WRITE)
		_require(checkpoint != null, "cannot write checkpoint: " + checkpoint_path)
		if failed: return
		checkpoint.store_string(JSON.stringify({"save":game.serialize(),"spent":spent,"stones_spent":stone_spent,"origin_wave":game.wave,"setup":_state(),"purchases":actions}))
		checkpoint.close()
	var hashes: Dictionary = _hashes()
	var result: Dictionary = {"schema":4,"scenario":scenario,"mini_spawned_total":game.combat.minis.spawned.duplicate(true),"hashes_at_start":hashes_at_start,"map_path_sha256":map_path_sha256,"mana_per_stone":game.spec.economy.mana_per_stone,"mana_source_income":game.economy.source_income.duplicate(true),"allowed_rune_pool":game.spec.runes.keys(),"kind":"graft_control","arm":arm,"seed":bot_seed,"world":game.world_kind,"checkpoint":checkpoint_path,"checkpoint_sha256":FileAccess.get_sha256(checkpoint_path) if FileAccess.file_exists(checkpoint_path) else "","origin_wave":origin_wave,"budget_cap":control_cap,"checkpoint_wallet":checkpoint_wallet,"setup_spent":spent-setup_start_spent,"budget_unspent":control_cap-(spent-setup_start_spent),"spent":spent,"stones_spent":stone_spent,"before_setup":before_setup,"setup":_state(),"setup_purchases":setup_receipts,"baseline_purchases":actions if arm == "baseline" else [],"waves":wave_rows,"completed":game.wave-(1 if game.wave_state == "lost" else 0),"lost_wave":game.wave if game.wave_state == "lost" else null,"hp":game.castle_hp,"final_stats":game.combat.stats,"wallet_end":game.mana,"rune_income":game.economy.total_rune_income,"hashes":hashes,"dt":0.05}
	var output: FileAccess = FileAccess.open(out,FileAccess.WRITE)
	_require(output != null, "cannot write result: " + out)
	if failed: return
	output.store_string(JSON.stringify(result,"  "))
	output.close()
	print("GRAFT_CONTROL arm=%s seed=%d completed=%d hp=%d setup=%.0f cap=%.0f wallet=%.0f" % [arm,bot_seed,result.completed,result.hp,result.setup_spent,control_cap,game.mana])
	root.remove_child(game)
	game.combat.minis.combat = null
	game.free()
	await process_frame
	quit()
