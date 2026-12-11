extends "res://tools/persona_bot.gd"
## Controlled real-purchase intervention; no runtime overrides or resource grants.
var arm: String = "baseline"
var hashes_at_start: Dictionary = {}
var map_path_sha256: String = ""
var mini_spawn_mark: Dictionary = {}
var rune_income_mark: float = 0.0
var source_income_mark: Dictionary = {}
var checkpoint_path: String = ""
var control_cap: float = 1600.0
var origin_wave: int = 10
var setup_start_spent: float = 0.0
var checkpoint_wallet: float = 0.0
var before_setup: Array = []
var setup_receipts: Array = []

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var i: int = 0
	while i < args.size():
		if i+1 >= args.size():
			_require(false,"missing option")
			return
		match args[i]:
			"--arm": arm = args[i+1]
			"--checkpoint": checkpoint_path = args[i+1]
			"--budget-cap": control_cap = float(args[i+1])
			"--out": out = args[i+1]
			"--seed": bot_seed = int(args[i+1])
			"--waves": max_waves = int(args[i+1])
			"--origin-wave": origin_wave = int(args[i+1])
			"--world": pass
			_:
				_require(false,"unknown option")
				return
		i += 2
	policy.seed = bot_seed*1009+20261102
	persona = "controlled_"+arm
	_run.call_deferred()

func _shop() -> void:
	for step in 30:
		var n: int = game.towers.size()
		if n < 8:
			var rid: String = ["electric","fire","ice","poison","electric","water","light","hive"][n]
			var cls: String = ["volley","sharpshooter","volley","volley","sharpshooter","volley","sharpshooter","volley"][n]
			if _execute({"kind":"build","rune":rid,"class":cls,"mana_position":-1}): continue
		var done: bool = true
		for t in game.towers:
			if int(t.rune.grade) < 2:
				done = false
				if not _execute({"kind":"upgrade","tower":t.tid}): return
				break
		if done: return

func _state() -> Array:
	var result: Array = []
	for t in game.towers:
		result.append({"id":t.tid,"cell":[t.cell.x,t.cell.y],"class":t.tower_class,"rarity":t.rarity,"rolls":t.rolls.duplicate(true),"rune":t.rune.duplicate(true),"recipe":game.rl.canonical(t.rune),"depth":_depth(t.rune),"passives":t.passives.duplicate(true)})
	return result

func _recipe_for(j: int) -> Dictionary:
	var node: Dictionary = game.towers[j].rune.duplicate(true)
	var names: Array = [["ice3","water2","volcano2"],["electric2","ice3","mana2"],["electric2","water2","volcano2"]][j]
	var ab: String = str(game.spec.runes[node.rune].abilities[0].id)
	if arm == "shallow":
		node.grafts[ab] = []
		for r in names: node.grafts[ab].append(game.rl.parse(str(r)))
	else:
		var branch: Dictionary = game.rl.parse(str(names[2]))
		for k in [1,0]:
			var parent: Dictionary = game.rl.parse(str(names[k]))
			var parent_ab: String = str(game.spec.runes[parent.rune].abilities[0].id)
			parent.grafts[parent_ab] = [branch]
			branch = parent
		node.grafts[ab] = [branch]
	return node

func _intent_pick(donor: Dictionary) -> String:
	# The planned branch must travel on its own ability. Leaves use the native default.
	if donor.grafts.size() == 1:
		return str(donor.grafts.keys()[0])
	return str(donor.get("pick", ""))

func _install(j: int, node: Dictionary) -> void:
	var t = game.towers[j]
	var root_slot: int = game.inventory.find(null)
	_require(game.unsocket(t),"unsocket existing paid root")
	for ab in node.grafts:
		for donor in node.grafts[ab]:
			var donor_slot: int = _make_recipe(donor,1)
			_require(game.craft_set_base(root_slot) and game.craft_add(str(ab),donor_slot,_intent_pick(donor)),"legal table")
			var wallet: float = game.mana
			_require(game.do_craft(),"paid graft")
			graft_depth = 1
			_record("graft",wallet,game.stones,str(ab))
			graft_depth = 0
			root_slot = game.inventory.find(null)
			_require(game.output_to_slot(root_slot),"legal output")
	_require(game.socket(t,root_slot),"legal socket")

func _make_recipe(node: Dictionary, depth: int) -> int:
	graft_depth = depth
	var host_i: int = _make(str(node.rune),int(node.grade))
	for ab in node.grafts:
		for donor in node.grafts[ab]:
			var donor_i: int = _make_recipe(donor,depth+1)
			_require(game.craft_set_base(host_i) and game.craft_add(str(ab),donor_i,_intent_pick(donor)),"nested table")
			var wallet: float = game.mana
			_require(game.do_craft(),"nested paid craft")
			graft_depth = depth+1
			_record("graft",wallet,game.stones,str(ab))
			host_i = game.inventory.find(null)
			_require(game.output_to_slot(host_i),"nested output")
	graft_depth = depth
	return host_i

func _setup() -> void:
	before_setup = _state()
	setup_start_spent = spent
	checkpoint_wallet = game.mana
	control_cap = minf(control_cap,checkpoint_wallet)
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
		var plans: Array = []
		var quote: float = 0.0
		var counters: Dictionary = game.economy.rune_buys.duplicate(true)
		for j in 3:
			var node: Dictionary = _recipe_for(j)
			plans.append(node)
			var size: int = 1
			for ab in node.grafts:
				for donor in node.grafts[ab]:
					quote += _quote_tree(donor,counters)
					size += game.rl.node_size(donor)
					quote += roundi(game.rl.graft_fee(size))
		_require(quote <= control_cap,"shared cap funds plan; quote="+str(quote)+" cap="+str(control_cap))
		if failed: return
		for j in 3: _install(j,plans[j])
	_require(spent-setup_start_spent <= control_cap+0.001,"budget cap")
	setup_receipts = actions.duplicate(true)
	for t in game.towers:
		for p in t.passives: _require(p == null,"no passives")

func _hashes() -> Dictionary:
	var result: Dictionary = {}
	for path in ["res://tools/graft_control.gd", "res://tools/persona_bot.gd", "res://tools/econ_bot.gd", "res://main.tscn", "res://project.godot", "res://scripts/camera_rig.gd", "res://scripts/combat.gd", "res://scripts/dev/session_modes.gd", "res://scripts/economy.gd", "res://scripts/enemy.gd", "res://scripts/field_membership.gd", "res://scripts/game.gd", "res://scripts/glb.gd", "res://scripts/grid_overlay.gd", "res://scripts/map_gen.gd", "res://scripts/minis.gd", "res://scripts/rune_lib.gd", "res://scripts/rune_store.gd", "res://scripts/save_system.gd", "res://scripts/tower.gd", "res://scripts/towers.gd", "res://scripts/vfx.gd", "res://scripts/world/fog_view.gd", "res://scripts/world/probe.gd", "res://scripts/world/terrain_view.gd", "res://scripts/world/visibility.gd", "res://scripts/world/world_gen.gd", "res://scripts/world/world_rules.gd", "res://scripts/world/world_runtime.gd", "res://scripts/world_builder.gd", "res://data/prop_meta.json", "res://data/rune_colors_v4.json", "res://data/rune_mechanics_v1.json", "res://data/towers_v1.json", "res://data/world_v1.json", "res://ui/bar.gd", "res://ui/castle_bar.gd", "res://ui/craft_table.gd", "res://ui/drag_preview.gd", "res://ui/fps_label.gd", "res://ui/hud.gd", "res://ui/hud_craft_page.gd", "res://ui/hud_pages.gd", "res://ui/hud_refresh.gd", "res://ui/hud_status.gd", "res://ui/hud_tooltip.gd", "res://ui/hud_tower_card.gd", "res://ui/hud_towers.gd", "res://ui/hud_widgets.gd", "res://ui/i18n.gd", "res://ui/rune_icon.gd", "res://ui/rune_inspector.gd", "res://ui/rune_tree.gd", "res://ui/rune_view.gd", "res://ui/skin.gd", "res://ui/slot.gd", "res://ui/style.gd", "res://ui/tex_box.gd", "res://ui/widgets.gd", "res://ui/world_input.gd"]:
		result[path] = FileAccess.get_sha256(path)
	return result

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
		if arm == "baseline": _shop()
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
			game.start_wave()
		game._process(0.05)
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
	var result: Dictionary = {"schema":3,"mini_spawned_total":game.combat.minis.spawned.duplicate(true),"hashes_at_start":hashes_at_start,"map_path_sha256":map_path_sha256,"mana_per_stone":game.spec.economy.mana_per_stone,"mana_source_income":game.economy.source_income.duplicate(true),"allowed_rune_pool":["electric","fire","ice","poison","water","light","hive","volcano","mana"],"kind":"graft_control","arm":arm,"seed":bot_seed,"world":game.world_kind,"checkpoint":checkpoint_path,"checkpoint_sha256":FileAccess.get_sha256(checkpoint_path) if FileAccess.file_exists(checkpoint_path) else "","origin_wave":origin_wave,"budget_cap":control_cap,"checkpoint_wallet":checkpoint_wallet,"setup_spent":spent-setup_start_spent,"budget_unspent":control_cap-(spent-setup_start_spent),"spent":spent,"stones_spent":stone_spent,"before_setup":before_setup,"setup":_state(),"setup_purchases":setup_receipts,"baseline_purchases":actions if arm == "baseline" else [],"waves":wave_rows,"completed":game.wave-(1 if game.wave_state == "lost" else 0),"lost_wave":game.wave if game.wave_state == "lost" else null,"hp":game.castle_hp,"final_stats":game.combat.stats,"wallet_end":game.mana,"rune_income":game.economy.total_rune_income,"hashes":hashes,"dt":0.05}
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

func _control_row(lost: bool, hp_before: int, damage_before: float, kills_before: float, leaks_before: float, time_before: float, stats_before: Dictionary) -> Dictionary:
	var stats: Dictionary = {}
	for key in game.combat.stats: stats[key] = float(game.combat.stats[key])-float(stats_before.get(key,0))
	var mini_delta: Dictionary = {}
	for kind in ["volcano","hive","golem","meteor"]:
		mini_delta[kind] = int(game.combat.minis.spawned.get(kind,0))-int(mini_spawn_mark.get(kind,0))
		stats["tool.mini_spawn."+kind] = mini_delta[kind]
	mini_spawn_mark = game.combat.minis.spawned.duplicate(true)
	var paid_mana: float = game.economy.total_rune_income-rune_income_mark
	rune_income_mark = game.economy.total_rune_income
	var income_by_source: Dictionary = {}
	for src in game.economy.source_income:
		income_by_source[src] = float(game.economy.source_income[src])-float(source_income_mark.get(src,0))
	source_income_mark = game.economy.source_income.duplicate(true)
	var damage: float = game.combat.damage_real-damage_before
	var duration: float = game.now-time_before
	var by_tower: Dictionary = {}
	for tid in damage_by_tower:
		by_tower[tid] = float(damage_by_tower[tid])-float(wave_damage_by_tower.get(tid,0))
	wave_damage_by_tower = damage_by_tower.duplicate(true)
	var row: Dictionary = {"mini_spawned":mini_delta,"conversion_paid_mana":paid_mana,"conversion_paid_by_source":income_by_source,"damage_by_tower":by_tower,"wave":game.wave,"lost":lost,"hp":game.castle_hp,"hp_lost":hp_before-game.castle_hp,"real_damage":damage,"duration":duration,"real_dps":damage/maxf(0.05,duration),"dps_per_mana_spent":damage/maxf(0.05,duration)/maxf(1.0,spent),"dps_per_mana_budget":damage/maxf(0.05,duration)/maxf(1.0,setup_start_spent+control_cap),"kills":float(game.combat.stats.get("kill",0))-kills_before,"leaks":float(game.combat.stats.get("leak",0))-leaks_before,"combat_stats":stats,"setup":_state()}
	_reconcile_tower_damage(row)
	return row
