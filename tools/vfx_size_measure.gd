extends SceneTree
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var g = load("res://scripts/game.gd").new()
	root.add_child(g); g.paused = true
	var args := OS.get_cmdline_user_args()
	var source = load("res://scripts/vfx.gd")
	if args.size() > 1:
		# Read-only optional baseline script. Never modify or import into the reference copy.
		source = GDScript.new()
		source.source_code = FileAccess.get_file_as_string(args[1])
		if source.reload() != OK: quit(1); return
	var rows: Array = load("res://tools/vfx_size_probe.gd").measure(g, source)
	var label: String = args[0] if not args.is_empty() else "after"
	var f := FileAccess.open("res://tests/artifacts/vfx-sizes-%s.json" % label, FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	print("VFX_SIZES %d effect/body pairs: %s" % [rows.size(), label])
	root.remove_child(g); g.free(); quit()
