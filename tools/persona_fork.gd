extends "res://tools/persona_bot.gd"
## Frozen continuation of an actually purchased, public-save-API checkpoint.
## The only intervention is removing paid passives via the real inventory API.
var checkpoint_path := ""
var remove_id := ""
var source: Dictionary = {}
var origin := 0
var fork_start_stats: Dictionary = {}
var plan_path := ""
var topup_receipt: Array = []
var export_checkpoint := ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		if i+1 >= args.size():
			_require(false,"missing argument")
			return
		match args[i]:
			"--checkpoint": checkpoint_path = args[i+1]
			"--remove-passive": remove_id = args[i+1]
			"--out": out = args[i+1]
			"--waves": max_waves = int(args[i+1])
			"--plan": plan_path = args[i+1]
			"--export-checkpoint": export_checkpoint = args[i+1]
			"--seed": bot_seed = int(args[i+1])
			"--world": pass
			_:
				_require(false,"unknown fork option")
				return
		i += 2
	source = JSON.parse_string(FileAccess.get_file_as_string(checkpoint_path))
	persona = str(source.persona)
	origin = int(source.origin_wave)
	policy.seed = bot_seed * 1009 + 20261102
	_run.call_deferred()

func _run() -> void:
	seed(bot_seed)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.vfx.set_process(false)
	game.set_process_unhandled_input(false)
	game.speed = 1.0
	_require(game.world_kind == "classic" and game.seed_value == int(source.save.seed),"fork seed/world")
	_require(game.restore(source.save),"public save restore")
	if failed: return
	spent = float(source.spent)
	stone_spent = int(source.stones_spent)
	if plan_path != "":
		var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(plan_path))
		for c in plan.commands:
			_require(_execute(c),"equal-spend paid topup")
			if failed: return
		_require(absf(spent-float(plan.target_spending)) < 0.00001,"exact equal spending")
		if failed: return
		topup_receipt = actions.duplicate(true)
		source.spent = spent
		source.stones_spent = stone_spent
	var removed: Array = []
	for t in game.towers:
		for slot in t.passives.size():
			var p = t.passives[slot]
			if p != null and (remove_id == "all" or str(p.passive) == remove_id):
				removed.append({"tower":t.tid,"slot":slot,"item":p.duplicate(true)})
				_require(game.remove_passive(t,slot),"fork remove passive")
	last_hp = game.castle_hp
	var wave_before := origin
	var hp_before: int = game.castle_hp
	var damage_before := 0.0
	var kills_before := 0.0
	var leaks_before := 0.0
	var time_before := 0.0
	var attacks_before: Dictionary = {}
	var fork_rows: Array = []
	var wallet_start: float = game.mana
	var early_paid := 0.0
	while game.wave_state != "lost":
		if game.wave_state == "build":
			if game.wave > wave_before:
				fork_rows.append(_fork_row(false,hp_before,damage_before,kills_before,leaks_before,time_before,attacks_before))
				wave_before = game.wave
				hp_before = game.castle_hp
				damage_before = game.combat.damage_real
				kills_before = float(game.combat.stats.get("kill",0))
				leaks_before = float(game.combat.stats.get("leak",0))
				time_before = game.now
				attacks_before = game.combat.stats.duplicate(true)
				if game.wave >= max_waves: break
			var wallet_before: float = game.mana
			game.start_wave()
			early_paid += game.mana-wallet_before
		game._process(0.05)
		game.vfx._process(0.05)
		_capture_damage()
		frame += 1
		if frame % 100 == 0: await process_frame
		if game.now > 12000.0:
			_require(false,"fork timeout")
			return
	if game.wave_state == "lost": fork_rows.append(_fork_row(true,hp_before,damage_before,kills_before,leaks_before,time_before,attacks_before))
	var clear_paid := 0.0
	for row in fork_rows:
		if not row.lost: clear_paid += game.wave_clear_reward(int(row.wave))
	var harvest_paid: float = game.mana-wallet_start-game.now*game.mana_regen-early_paid-clear_paid-float(game.combat.stats.get("kill",0))*float(game.spec.economy.mana_per_kill)-game.economy.total_rune_income
	if export_checkpoint != "" and game.wave_state == "build":
		var checkpoint := FileAccess.open(export_checkpoint,FileAccess.WRITE)
		checkpoint.store_string(JSON.stringify({"save":game.serialize(),"spent":source.spent,"stones_spent":source.stones_spent,"persona":persona,"origin_wave":game.wave,"source_checkpoint_sha256":FileAccess.get_sha256(checkpoint_path)}))
		checkpoint.close()
	var result := {"schema":2,"kind":"frozen_fork","checkpoint":checkpoint_path,"checkpoint_sha256":FileAccess.get_sha256(checkpoint_path),
		"seed":bot_seed,"persona":persona,"origin_wave":origin,"remove_passive":remove_id,"removed":removed,"topup_receipt":topup_receipt,"plan":plan_path,
		"spent":source.spent,"stones_spent":source.stones_spent,"hp":game.castle_hp,
		"completed":game.wave - (1 if game.wave_state == "lost" else 0),"lost_wave":game.wave if game.wave_state == "lost" else null,
		"waves":fork_rows,"final_stats":game.combat.stats,"damage_by_tower":damage_by_tower,
		"rune_income":game.economy.total_rune_income,"harvest_income":harvest_paid,"wallet_start":wallet_start,"wallet_end":game.mana}
	var f := FileAccess.open(out,FileAccess.WRITE)
	_require(f != null,"fork write")
	if failed: return
	f.store_string(JSON.stringify(result,"  "))
	f.close()
	print("PERSONA_FORK completed=%d hp=%d spend=%.0f" % [result.completed,game.castle_hp,float(source.spent)])
	root.remove_child(game)
	game.combat.minis.combat = null
	game.free()
	await process_frame
	quit()

func _fork_row(lost: bool, hp_before: int, damage_before: float, kills_before: float, leaks_before: float, time_before: float, attacks_before: Dictionary) -> Dictionary:
	var stats: Dictionary = {}
	for key in game.combat.stats: stats[key] = float(game.combat.stats[key])-float(attacks_before.get(key,0))
	var row := {"wave":game.wave,"lost":lost,"hp":game.castle_hp,"hp_lost":hp_before-game.castle_hp,
		"real_damage":game.combat.damage_real-damage_before,"duration":game.now-time_before,
		"real_dps":(game.combat.damage_real-damage_before)/maxf(0.05,game.now-time_before),
		"kills":float(game.combat.stats.get("kill",0))-kills_before,"leaks":float(game.combat.stats.get("leak",0))-leaks_before,
		"cumulative_spending":source.spent,"combat_stats":stats,"damage_by_tower":{}}
	for tid in damage_by_tower:
		row.damage_by_tower[tid] = float(damage_by_tower[tid])-float(wave_damage_by_tower.get(tid,0))
	row["tower_damage_residual"] = float(row.real_damage)-row.damage_by_tower.values().reduce(func(a,b): return a+b,0.0)
	wave_damage_by_tower = damage_by_tower.duplicate(true)
	return row
