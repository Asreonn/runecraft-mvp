extends "res://tests/run_all.gd"
func _initialize() -> void:
	_run_runtime.call_deferred()
func _run_runtime() -> void:
	var g = await fresh_game()
	if g != null:
		await preload("res://tests/test_crafting_v3_runtime.gd").new().run(g, self)
	check(completed, "runtime test completed")
	if is_instance_valid(scene):
		root.remove_child(scene)
		scene.free()
	await process_frame
	print("%d/%d crafting v3 runtime checks passed" % [passed, checks])
	quit(0 if failures.is_empty() else 1)
