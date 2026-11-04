extends SceneTree
const Probe := preload("res://tools/army_formation_probe.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var g = load("res://scripts/game.gd").new()
	root.add_child(g); g.paused = true
	var rows := []
	for n in range(1, 36):
		# Bulk envelope sweep at the existing bots' 50-ms step; invariants test at 60 Hz.
		rows.append(Probe.measure(g, n, 0.05))
		print("ARMY_FORMATION " + JSON.stringify(rows.back()))
	var f := FileAccess.open("res://tests/artifacts/army-formation.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  ")); f.close()
	root.remove_child(g); g.free(); quit()
