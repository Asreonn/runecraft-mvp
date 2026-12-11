extends "res://scripts/game.gd"
## Same game and startup, with explicit tool-owned seed/language instead of desktop CLI/settings.
var player_seed: int = 3
var player_lang: String = "en"
var notification_serial: int = 0
func _parse_args(_args: PackedStringArray) -> Dictionary:
	return {"seed": str(player_seed), "lang": player_lang}

func notify(text: String, kind := "info") -> void:
	notification_serial += 1
	super.notify(text, kind)

# The ordinary game schedules travel with call_deferred. A serving process must never
# rebuild a world while idle (outside the shared Godot lock). Advance it at the next turn.
func _next_map() -> void:
	pass

func resume_map_transition() -> void:
	await super._next_map()
