extends "res://scripts/game.gd"
## Same game and startup, with explicit tool-owned seed/language instead of desktop CLI/settings.
var player_seed: int = 3
var player_lang: String = "en"
var notification_serial: int = 0
func _parse_args(_args: PackedStringArray) -> Dictionary:
	return {"seed": str(player_seed), "lang": player_lang}

func notify(text: String) -> void:
	notification_serial += 1
	super.notify(text)
