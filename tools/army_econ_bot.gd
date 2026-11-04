extends "res://tools/econ_bot.gd"
## Same buying bot, seed, wallet and castle; only the test scheduler/spec profile differs.
func _create_game() -> Node:
	return load("res://tools/army_balance_game.gd").new()
