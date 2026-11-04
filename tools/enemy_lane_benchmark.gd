extends "res://tools/sandbox.gd"
## Same real sandbox, with towers placed relative to the existing wave-one entry.
func _place_towers(list: Array) -> Array:
	var adjusted := list.duplicate(true)
	var entry: float = game.world_rt.entry_s(1) if game.world_rt != null else 0.0
	for tower in adjusted:
		tower.at = float(tower.get("at", 6.0)) + entry
	return super._place_towers(adjusted)
