extends "res://tests/run_all.gd"

func _run() -> void:
	var fixture: Node = await fresh_game()
	await load("res://tests/test_crafting_v3_minis.gd").new().run(fixture, self)
	if is_instance_valid(scene):
		root.remove_child(scene)
		scene.free()
	await process_frame
	print("Crafting selected mini payloads: %d/%d passed" % [passed, checks])
	quit(0 if passed == checks and completed else 1)
