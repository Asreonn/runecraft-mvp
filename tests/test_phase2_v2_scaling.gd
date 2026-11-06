extends RefCounted
const Enemy := preload("res://scripts/enemy.gd")
const Auras := preload("res://scripts/enemy_auras.gd")

func run(_g, t) -> void:
	t.context = "phase2_v2_scaling"
	var kind := {"hp": 2.0, "speed": 1.0, "armor": 0.1, "control_resist": 0.2, "shield": 1.5,
		"aura": {"radius": 3.0, "haste": 0.1}, "support": {"period": 4.0, "heal_fraction": 0.1},
		"scaling": {"hp": {"camp": 0.2, "wave": 0.1, "map": 2.0}, "shield": {"camp": 0.1, "wave": 0.2, "map": 3.0},
		"speed": {"camp": 0.1, "wave": 0.2, "map": 1.2, "cap": 4.0},
		"armor": {"camp": 0.02, "wave": 0.03, "map": 2.0, "cap": 0.8},
		"control_resist": {"camp": 0.1, "wave": 0.05, "map": 1.5, "cap": 0.7},
		"special": {"aura": {"haste": {"camp": 0.5, "cap": 0.2}}, "support": {"period": {"camp": -0.2, "min": 1.0}, "heal_fraction": {"wave": 0.5}}}}}
	var stats := Enemy.scaled_stats(kind, 100.0, {"waves": {"per_type_scaling": true}}, 8, 2)
	for axis in {"hp": 576.0, "shield": 1386.0, "speed": 1.848, "armor": 0.36, "control_resist": 0.6}:
		var expected: Dictionary = {"hp": 576.0, "shield": 1386.0, "speed": 1.848, "armor": 0.36, "control_resist": 0.6}
		t.check(absf(stats[axis] - expected[axis]) < 0.00001, axis + " full curve")
	t.check(is_equal_approx(stats.aura.haste, 0.15), "special haste curve")
	t.check(is_equal_approx(stats.support.period, 3.2), "support cadence curve")
	t.check(is_equal_approx(stats.support.heal_fraction, 0.2), "support effect curve")
	stats = Enemy.scaled_stats(kind, 100.0, {}, 100, 10)
	t.check(stats.hp == 200.0 and stats.shield == 300.0 and stats.speed == 1.0 and stats.armor == 0.1, "disabled preserves base stats")
	stats.support.period = 0.0
	t.check(kind.support.period == 4.0, "no mutation of source")
	kind.scaling.armor.cap = 1.0
	stats = Enemy.scaled_stats(kind, 100.0, {"waves": {"per_type_scaling": true, "waves_per_camp": 3}}, 300, 20)
	t.check(stats.armor == 0.95 and stats.control_resist == 0.7 and stats.speed == 4.0, "safe stat caps")
	t.check(stats.support.period == 1.0 and stats.aura.haste == 0.2, "special min and cap")
	var mage := Enemy.new()
	mage.kind = "mage"
	mage.aura = {"radius": 3.0, "haste": 0.2}
	mage.position = Vector3(-0.02, 0, 0)
	var near := Enemy.new()
	near.position = Vector3(-6.02, 0, 0)
	var outside := Enemy.new()
	outside.position = Vector3(6.1, 0, 0)
	Auras.update_auras([mage, near, outside])
	t.check(near.haste == 0.2 and outside.haste == 0.0 and mage.haste == 0.0, "tile boundary range and exclusion")
	mage.alive = false
	Auras.on_mage_death(mage, [mage, near, outside])
	t.check(near.haste == 0.0, "death removes aura immediately")
	mage.free()
	near.free()
	outside.free()

	t.finish()
