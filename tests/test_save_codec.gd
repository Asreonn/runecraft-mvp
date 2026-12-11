extends RefCounted

const SaveSystem := preload("res://scripts/save_system.gd")


func run(game, t) -> void:
	var blob: Dictionary = game.serialize()
	blob.version = 4
	var deep: Dictionary = {"rune": "fire", "grade": 1.0, "grafts": {}}
	for i in 2048:
		deep = {"rune": "fire", "grade": 1.0, "grafts": {"fire_hit": [deep]}}
	blob.inventory[0] = deep
	blob["extension"] = {"grade": 1.25, "amount": 2.5, "cell": [1.5, 2.5]}
	t.check(game.saves.check(blob) == "", "validates a 2048-depth legacy graft tree")
	var decoded: Dictionary = SaveSystem.ints(blob)
	var node: Dictionary = decoded.inventory[0]
	var traversed := 0
	var integer_grades := true
	while true:
		integer_grades = integer_grades and node.grade is int
		if node.grafts.is_empty():
			break
		node = node.grafts.fire_hit[0]
		traversed += 1
	t.check(traversed == 2048 and integer_grades and deep.grade is float, "normalizes every grade on a copy")
	var migration := SaveSystem.migration_report(decoded)
	t.check(migration.grafts == 2048 and migration.legacy == 2048, "counts deep pickless grafts during migration")
	t.check(decoded.extension == blob.extension, "extension keys do not inherit save-field coercions")
	var cyclic := {"rune": "fire", "grade": 1, "grafts": {}}
	cyclic.grafts.fire_hit = [cyclic]
	blob.inventory[0] = cyclic
	t.check(game.saves.check(blob) != "", "rejects a cyclic graft graph")
	cyclic.grafts.clear()
	t.finish()
