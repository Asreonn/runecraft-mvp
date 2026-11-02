extends "res://tools/graft_checkpoint_probe.gd"
## Final intervention: fill remaining allowance identically in graft arms; fixed-time telemetry.
var window_start: float = -1.0
var window_damage: float = 0.0
var window_hp: int = 0
var window_stats: Dictionary = {}
var window_obs: Dictionary = {}
var window_progress: Dictionary = {}
var pending_windows: Array = []
var captured_windows: Dictionary = {}

func _setup() -> void:
	super._setup()
	if failed: return
	if arm != "root":
		# The three donors cost less than 1600. Spend the remainder on the SAME
		# support-root upgrades in all recipe-shape arms; never upgrade the authored host.
		for iteration in 40:
			var candidates: Array = game.towers.duplicate()
			candidates.sort_custom(func(a,b): return int(a.rune.grade) < int(b.rune.grade) if int(a.rune.grade) != int(b.rune.grade) else int(a.tid) < int(b.tid))
			var upgraded: bool = false
			for t in candidates:
				if t == game.towers[target_index]: continue
				if _execute({"kind":"upgrade","tower":t.tid}):
					upgraded = true
					break
			if not upgraded: break
	setup_receipts = actions.duplicate(true)
	_require(spent-setup_start_spent <= control_cap+0.001,"final intervention cap")

func _hashes() -> Dictionary:
	var hashes: Dictionary = super._hashes()
	hashes["res://tools/graft_targeted_spend.gd"] = FileAccess.get_sha256("res://tools/graft_targeted_spend.gd")
	return hashes

func _observe_before() -> void:
	if window_start < 0:
		window_start = game.now
		window_damage = game.combat.damage_real
		window_hp = game.castle_hp
		window_stats = game.combat.stats.duplicate(true)
	var before: Dictionary = observation.duplicate()
	super._observe_before()
	for key in ["enemy_s","frozen_s","slowed_s","stunned_s","controlled_s","slow_only_s","speed_denial_s","wet_s"]:
		window_obs[key] = float(window_obs.get(key,0))+float(observation.get(key,0))-float(before.get(key,0))

func _window_progress(e) -> void:
	if not is_instance_valid(e): return
	var p: float = clampf(e.s/(game.wb.curve.get_baked_length()/2.0),0,1)
	window_progress[str(e.eid)] = maxf(p,float(window_progress.get(str(e.eid),0)))

func _observe_after() -> void:
	super._observe_after()
	window_obs["field_instance_s"] = float(window_obs.get("field_instance_s",0))+0.05*game.combat.fields.size()
	for e in observed_enemies: _window_progress(e)
	for e in game.enemies: _window_progress(e)
	var elapsed: float = game.now-window_start
	for seconds in [30,60,120]:
		if elapsed+0.000001 < seconds or captured_windows.has(str(seconds)): continue
		captured_windows[str(seconds)] = true
		var stats: Dictionary = {}
		for key in game.combat.stats: stats[key] = float(game.combat.stats[key])-float(window_stats.get(key,0))
		var total_progress: float = 0.0
		var late: int = 0
		for p in window_progress.values():
			total_progress += float(p)
			if float(p) >= 0.75: late += 1
		pending_windows.append({"seconds":seconds,"duration":elapsed,"real_damage":game.combat.damage_real-window_damage,"real_dps":(game.combat.damage_real-window_damage)/elapsed,"hp_lost":window_hp-game.castle_hp,"leaks":float(stats.get("leak",0)),"observation":window_obs.duplicate(),"combat_stats":stats,"observed_enemies":window_progress.size(),"late_path_enemies":late,"mean_max_progress":total_progress/maxi(1,window_progress.size())})

func _control_row(lost: bool, hp_before: int, damage_before: float, kills_before: float, leaks_before: float, time_before: float, stats_before: Dictionary) -> Dictionary:
	var row: Dictionary = super._control_row(lost,hp_before,damage_before,kills_before,leaks_before,time_before,stats_before)
	row["fixed_time_windows"] = pending_windows.duplicate(true)
	pending_windows.clear()
	return row
