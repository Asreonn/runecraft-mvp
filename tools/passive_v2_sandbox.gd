extends "res://tools/sandbox.gd"
## Finite sandbox A/B using the existing real-wave/stream runner unchanged.
const ProbeCombat = preload("res://tools/passive_v2_combat.gd")

func _place_towers(list: Array) -> Array:
	assert(game.combat.damage_real == 0.0 and game.combat.fields.is_empty())
	game.combat = ProbeCombat.new(game, game.spec)
	game.combat.penalty_removed = str(exp_cfg.get("fracture_arm", "A")) == "B"
	var placed := super._place_towers(list)
	for tower: Node in placed:
		ProbeCombat.annotate_caps(tower.compiled, game.rl.compile_recipe(tower.rune))
	return placed
