extends RefCounted
const Enemy := preload("res://scripts/enemy.gd")

func run(g, t) -> void:
	t.context = "phase2_counters"
	var enemy := Enemy.new()
	enemy.control_resist = 0.7
	enemy.st = {
		"wet|one": {"control_resist_down": 0.2},
		"blind|two": {"control_resist_down": 0.2, "slow_pct": 0.05},
	}
	t.check(is_equal_approx(enemy.effective_control_resist(), 0.5), "strongest wet/blind reduction wins")
	t.check(is_equal_approx(enemy.speed_factor(0.0), 0.975), "blind slow uses effective resistance")
	enemy.st["buff|one"] = {"control_resist_up": 0.15, "armor_up": 0.2}
	enemy.st["buff|two"] = {"control_resist_up": 0.1, "armor_up": 0.1}
	t.check(is_equal_approx(enemy.effective_control_resist(), 0.65), "strongest buff adds before reduction")
	enemy.armor = 0.5
	enemy.st["shred|one"] = {"pct": 0.15}
	t.check(is_equal_approx(enemy.effective_armor(), 0.55), "shred counters support armour")
	enemy.control_resist = 0.9
	enemy.st["buff|one"].control_resist_up = 0.5
	t.check(is_equal_approx(enemy.effective_control_resist(), 1.0), "clamp combined resistance")
	enemy.st["wet|one"].control_resist_down = 2.0
	t.check(is_equal_approx(enemy.effective_control_resist(), 0.0), "clamp negative resistance")
	enemy.free()
	var rl = preload("res://scripts/rune_lib.gd").new("res://data/rune_mechanics_v1.json")
	var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/phase2_counters_override.json"))
	rl.spec = preload("res://scripts/data_override.gd").merge(rl.spec, patch["data/rune_mechanics_v1.json"])
	for recipe in ["water2", "light2", "poison1"]:
		var status: String = {"water2": "wet", "light2": "blind", "poison1": "poison"}[recipe]
		var op := _status(rl, recipe, status)
		var parameter: String = "armor_bypass" if status == "poison" else "control_resist_down"
		t.check(is_equal_approx(float(op.params.get(parameter, 0.0)), 0.5 if status == "poison" else 0.2), "native compiled counter " + status)
	var exported := _status(rl, "fire3{fire_hit:[light2:dazzle]}", "blind")
	# vNext: control numbers are never normalized by depth or pressure (control saturation happens on the target).
	t.check(is_equal_approx(float(exported.params.get("control_resist_down", 0.0)), 0.2), "exported counter keeps its strength")
	g._spawn("normal")
	var victim = g.enemies.back()
	victim.hp = 100000.0
	victim.max_hp = victim.hp
	victim.armor = 0.6
	victim.control_resist = 0.0
	var ctx: Dictionary = g.combat.ctx_new(0)
	var poison := _status(rl, "poison1", "poison")
	g.combat.apply_status(victim, poison, ctx)
	var before: float = victim.hp
	g.combat.tick_statuses(victim, 1.0)
	t.check(is_equal_approx(before - victim.hp, float(poison.params.dps) * 0.7), "poison tick bypasses half armour")
	before = victim.hp
	g.combat.deal(victim, 10.0, "poison", ctx)
	t.check(is_equal_approx(before - victim.hp, 4.0), "direct poison damage retains full armour")
	victim.st.clear()
	var blind := _status(rl, "light2", "blind")
	g.combat.apply_status(victim, blind, ctx)
	t.check(is_equal_approx(victim.speed_factor(g.now), 0.95), "applied blind slows")
	g.combat.tick_statuses(victim, float(blind.params.dur) + 0.01)
	t.check(not victim.has("blind") and is_equal_approx(victim.speed_factor(g.now), 1.0), "blind expires without persistent reduction")
	g.enemies.erase(victim)
	victim.free()
	t.finish()

func _status(rl, recipe: String, status: String) -> Dictionary:
	for op in rl.walk(rl.compile_recipe(recipe).ops):
		if op.params.get("status", "") == status:
			return op
	return {}
