extends "res://scripts/game.gd"
## Observe native reward payments for the economy/persona ledgers.

var kill_income := 0.0
var wave_clear_income := 0.0
var harvest_income := 0.0

func add_mana(amount: float, at: Vector3, why := "") -> void:
	super.add_mana(amount, at, why)
	match why:
		"kill": kill_income += amount
		"wave_clear": wave_clear_income += amount
		"harvest": harvest_income += amount
