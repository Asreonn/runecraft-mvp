extends SceneTree
const Probe := preload("res://tools/camp_wave_probe.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var g = load("res://scripts/game.gd").new()
	root.add_child(g)
	g.paused = true
	var rows := []
	for n in range(1, 36):
		rows.append(Probe.measure(g, n))
	var args := OS.get_cmdline_user_args()
	var label: String = args[0] if not args.is_empty() else "after"
	var f := FileAccess.open("res://tests/artifacts/camp-waves-%s.json" % label, FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	print("CAMP_WAVES measured %d waves: %s" % [rows.size(), label])
	root.remove_child(g); g.free()
	quit()
