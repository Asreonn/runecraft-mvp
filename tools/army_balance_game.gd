extends "res://tools/econ_bot_game.gd"
## Measurement-only historical schedules. Never instantiated by gameplay.
## Classic-map comparisons isolate the AN9 cadence from its changed camp origin.
var measure_mode := OS.get_environment("RUNE_BALANCE_MODE")

func _ready() -> void:
	super._ready()
	# Full frozen spec for paired AP measurements (no gameplay entry point uses this subclass).
	var ap_spec := OS.get_environment("RUNE_AP_SPEC")
	if ap_spec != "":
		rl = load("res://scripts/rune_lib.gd").new(ap_spec)
		spec = rl.spec
		combat.minis.combat = null
		combat = load("res://scripts/combat.gd").new(self, spec)
	if measure_mode in ["pre_an9", "an9"]:
		lanes = load("res://tools/army_legacy_lanes.gd").new(self)
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/army_balance_before.json"))
	if measure_mode in ["pre_an9", "pre_an9_fixed", "an9", "ranks"]:
		for sp in [spec, rl.spec]:
			sp.coefficients["area_secondary_damage"] = 1.0
			# These constants are in the captured game SHA (the pre-AO6 curve was code).
			sp.waves["hp_base"] = 14.0
			sp.waves["hp_growth"] = 1.22
			sp.coefficients.depth_damage = old.depth_damage
			sp.coefficients.width_decay = old.width_decay
			for carrier in old.carriers: sp.carriers[carrier].coef = old.carriers[carrier]
	var area := OS.get_environment("RUNE_AREA_FACTOR")
	if area != "":
		for sp in [spec, rl.spec]: sp.coefficients["area_secondary_damage"] = float(area)
	var hp_growth := OS.get_environment("RUNE_HP_GROWTH")
	if hp_growth != "":
		for sp in [spec, rl.spec]: sp.waves["hp_growth"] = float(hp_growth)

func wave_schedule(n: int) -> Array:
	if measure_mode not in ["pre_an9", "pre_an9_fixed", "an9"]: return super.wave_schedule(n)
	var frozen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/army_balance_before.json"))
	var schedule: Array = frozen.schedules[str(n)].duplicate(true)
	if measure_mode == "an9": return schedule
	var rule: Array = spec.waves.packs[0]
	for r in spec.waves.packs:
		if n >= int(r[0]): rule = r
	var gaps := []
	var index := 0
	while index < schedule[0].size():
		var size := 1
		while index + size < schedule[0].size() and schedule[0][index + size] == schedule[0][index] and size < int(rule[1]): size += 1
		for j in size:
			gaps.append(float(rule[2]) if j < size - 1 else maxf(float(rule[2]), float(rule[3]) - float(rule[2]) * (size - 1)))
		index += size
	if schedule[0].back() == "boss": gaps[-1] = 0.85
	return [schedule[0], gaps]

func _waves(dt: float) -> void:
	if measure_mode not in ["pre_an9", "pre_an9_fixed", "an9"] or wave_state != "spawning":
		super._waves(dt)
		return
	spawn_timer -= dt
	if spawn_timer <= 0.0 and not to_spawn.is_empty():
		var entry: float = camps.spawn_s()
		var lane_id: int = lanes.admission(str(to_spawn[0]), entry)
		if lane_id != 99:
			_spawn(str(to_spawn.pop_front()), entry, lane_id)
			camps.sent()
			spawn_timer += float(spawn_gaps.pop_front())
		else: spawn_timer = 0.0
	if to_spawn.is_empty(): wave_state = "fighting"
