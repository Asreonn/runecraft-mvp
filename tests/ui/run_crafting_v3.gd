extends "res://tests/run_all.gd"
func _initialize() -> void:
	_craft_run.call_deferred()
func _craft_run() -> void:
	var g = await fresh_game()
	if g != null:
		await preload("res://tests/test_crafting_v3_ui.gd").new().run(g, self)
	check(completed, "test completed")
	if is_instance_valid(scene):
		root.remove_child(scene)
		scene.free()
	await process_frame
	print("%d/%d crafting v3 UI/store/save checks passed" % [passed, checks])
	quit(0 if failures.is_empty() and completed else 1)
