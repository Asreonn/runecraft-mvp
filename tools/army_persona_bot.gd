extends "res://tools/persona_bot.gd"
## Existing policy and real shop flow, with a measurement-only schedule profile.
func _create_game() -> Node:
	return load("res://tools/army_balance_game.gd").new()
