extends "res://tools/craft_target.gd"
## Paired counter fixtures, real paid crafting and native camp combat; no balance writes.
class CounterGame extends CampGame:
	func wave_schedule(n: int) -> Array:
		var scheduled: Array = super.wave_schedule(n)
		if str(case_cfg.get("mix", "")) == "support":
			# Interleave healers inside the admitted army, rather than append a distant group.
			for i in scheduled[0].size():
				if str(scheduled[0][i]) == "boss": continue
				scheduled[0][i] = "support" if i % 5 == 2 else "brute"
		return scheduled

func _write(result: Dictionary) -> void:
	result.metadata["probe_sha256"] = FileAccess.get_sha256("res://tools/phase2_counter_probe.gd")
	result.metadata["base_probe_sha256"] = FileAccess.get_sha256("res://tools/craft_target.gd")
	super._write(result)

func _create_counter_game():
	return CounterGame.new()

func _rung(c: Dictionary, mult: float) -> Dictionary:
	seed(int(c.seed))
	game = _create_counter_game()
	game.case_cfg = c
	game.hp_mult = mult
	game.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(game)
	game.set_process(false); game.hud.set_process(false); game.vfx.set_process(false)
	game.speed = 1.0; game.sandbox = false; game.countdown = 0.0
	game.combat.minis.combat = null
	game.combat = load("res://tools/balance_trace_combat.gd").new(game, game.spec)
	game.combat.intent_measure = true
	game.mana = float(c.mana_budget); game.stones = int(c.stone_budget)
	game.wave = int(c.start_wave) - 1; game.wave_state = "build"
	# The same explored corridor for every layout: no visibility advantage.
	var revealed: Array[Vector2i] = []
	var entry: int = floori(float(game.camps.camps[game.camps.owner(int(c.start_wave))].s))
	for path_index in range(maxi(0, entry), game.map.path.size()):
		var p: Vector2i = game.map.path[path_index]
		for dy in range(-8, 9):
			for dx in range(-8, 9):
				var cell := Vector2i(p) + Vector2i(dx, dy)
				if game.world_rt.vis.explore(cell): revealed.append(cell)
	game.world_rt._on_revealed(revealed)
	game.camps.preview(int(c.start_wave))
	spend = {"runes": 0.0, "combine": 0.0, "grafts": 0.0, "towers": 0, "fill": 0.0}
	receipts = []
	coverage = {}
	overlap = {}
	var rung: Dictionary = await _fight(c, mult)
	game.combat.minis.combat = null
	root.remove_child(game)
	game.free()
	await process_frame
	return rung

func _fight(c: Dictionary, mult: float) -> Dictionary:
	var row: Dictionary = await super._fight(c, mult)
	row["combat_stats"] = game.combat.stats.duplicate(true)
	row["support_healed"] = float(game.combat.stats.get("support.healed", 0.0))
	row["support_heal_suppressed"] = float(game.combat.stats.get("support.heal_suppressed", 0.0))
	row["support_casts"] = float(game.combat.stats.get("support.casts", 0.0))
	return row
