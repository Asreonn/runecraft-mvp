extends RefCounted
## BA18: waves.hp_curve modes (exponential default, "power", "table" multiplier; map_mult).
func run(g, t) -> void:
	t.context = "hp_curve"
	var saved: Dictionary = g.spec.duplicate(true)
	var growth: float = float(g.spec.waves.get("hp_growth", 1.22))
	g.spec.waves.erase("hp_curve")
	t.check(is_equal_approx(g.hp_curve(7), pow(growth, 6)), "no hp_curve keeps the exponential growth")
	g.spec.waves["hp_curve"] = {"mode": "table", "mult": [1.0, 2.0, 3.0]}
	t.check(is_equal_approx(g.hp_curve(2), 2.0 * growth), "table multiplies the exponential at wave n")
	t.check(is_equal_approx(g.hp_curve(9), 3.0 * pow(growth, 8)), "beyond the table the last value holds")
	g.spec.waves["hp_curve"] = {"mode": "power", "power": 3.0, "k": 5.0}
	t.check(is_equal_approx(g.hp_curve(6), 8.0), "power curve (1 + (n-1)/k)^p replaces the exponential")
	g.spec.waves["hp_curve"] = {"mode": "table", "mult": [1.0], "map_mult": [1.0, 4.0]}
	var m: int = int(g.campaign.run.map_index)
	g.campaign.run.map_index = 2
	t.check(is_equal_approx(g.hp_curve(3), 4.0 * pow(growth, 2)), "map_mult scales only its own map")
	g.campaign.run.map_index = m
	g.spec = saved
	var locked: Dictionary = g.spec.waves.get("hp_curve", {})
	t.check(str(locked.get("mode", "")) == "table" and locked.mult.size() == 30 and float(locked.mult[0]) == 1.0, "locked BA18 table: 30 waves, W1 unchanged")
	t.finish()
