extends "res://tests/run_all.gd"
## Re-run the passive probes without executing unrelated suites; the normal runner discovers them too.
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_dir))
	var fresh: Node = await fresh_game()
	var probe: RefCounted = load("res://tests/test_passive_v1.gd").new()
	await probe.run(fresh, self)
	check(completed, "test completed")
	root.remove_child(scene)
	scene.free()
	await process_frame
	print("%d/%d checks passed" % [passed, checks])
	quit(0 if passed == checks else 1)
