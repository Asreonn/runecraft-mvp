extends RefCounted


func _drop_body(game, target: int, donor: int) -> void:
	var slot = game.hud.armory_slots[target]
	var drag := {"src": "armory", "idx": donor, "node": game.armory[donor], "from": game.hud.armory_slots[donor]}
	slot._drop_data(Vector2.ZERO, drag)


func run(_game, t) -> void:
	var game = await t.fresh_director()
	t.context = "neon_ancient_drop"
	game.paused = false
	var hunter := {"tower": "hunter", "grade": 1, "paid": 7}
	var ricochet := {"tower": "ricochet", "grade": 1, "paid": 8}
	game.armory[0] = hunter
	game.armory[1] = ricochet
	_drop_body(game, 0, 1)
	t.check(game.armory[0] == ricochet and game.armory[1] == hunter, "different bodies swap without Ancient Foundation")
	t.check(game.artifacts.add("N15"), "equip Ancient Foundation")
	_drop_body(game, 1, 0)
	t.check(game.armory[1] == {"tower": "hunter", "grade": 2, "paid": 15} and game.armory[0] == null,
		"drop with Ancient Foundation upgrades the target into the same slot")
	if game.armory[1] == null:
		t.finish()
		return
	game.armory[0] = ricochet
	_drop_body(game, 1, 0)
	t.check(game.armory[1] == ricochet and int(game.armory[0].grade) == 2, "different grades still swap")
	t.finish()
