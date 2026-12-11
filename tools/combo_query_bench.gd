extends "res://tests/run_all.gd"
## Deterministic isolated summon query cost, independent of navigation and renderer time.
const World := preload("res://tests/fixtures/visual_world.gd")
var output: String = "res://tests/artifacts/combo_perf/query.json" # lint:ignore res_path

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in args.size() - 1:
		if args[i] == "--out": output = args[i + 1]
	_run.call_deferred()

func _stats(rows: Array) -> Dictionary:
	rows.sort()
	return {"p50": rows[rows.size() / 2], "p95": rows[int(rows.size() * 0.95)]}

func _run() -> void:
	if not output.is_absolute_path(): output = "res://".path_join(output)
	output = ProjectSettings.globalize_path(output).simplify_path()
	var artifact_root: String = ProjectSettings.globalize_path("res://tests/artifacts").simplify_path().trim_suffix("/")
	if not output.begins_with(artifact_root + "/"):
		push_error("COMBO_PERF: outputs must stay in tests/artifacts")
		quit(2)
		return
	var g = await fresh_game(true)
	World.freeze_tree(g)
	g.vfx.set_cosmetics(false)
	g.sandbox = true
	for i in 96:
		g._spawn("normal", 0.0)
		var e = g.enemies.back()
		e.global_position = Vector3(float(i % 12) * 0.24, 0, float(i / 12) * 0.24)
		e.st["focus|bench"] = {"left": 100.0} if i % 5 == 0 else {"left": 0.0}
		e.frozen_until = 1000.0
	World.freeze_tree(g)
	var units: Array = []
	for i in 80:
		units.append({"node": null, "pos": Vector3(float(i % 10) * 0.3, 0, float(i / 10) * 0.3), "incoming": [], "alive": true,
			"hp": 100.0, "max_hp": 100.0, "reaction_until": {0: 999.0} if i % 2 == 0 else {}})
	var nearest_ms: Array = []
	var defense_ms: Array = []
	var checksum: int = 0
	for frame in 330:
		var begin: int = Time.get_ticks_usec()
		for unit in units:
			var p: Vector2 = Vector2(unit.pos.x, unit.pos.z) * 0.5
			var e = g.combat.nearest(p, {}, 2.5, ["focus", "wet"])
			if e != null: checksum += e.eid
		var middle: int = Time.get_ticks_usec()
		for unit in units: g.combat.golem_defense.step(unit, 0.0, 1, 1.0)
		var end: int = Time.get_ticks_usec()
		if frame >= 30:
			nearest_ms.append(float(middle - begin) / 1000.0)
			defense_ms.append(float(end - middle) / 1000.0)
		await process_frame
	var report: Dictionary = {"enemies": 96, "units": 80, "samples": nearest_ms.size(), "nearest_ms": _stats(nearest_ms), "defense_ms": _stats(defense_ms), "checksum": checksum}
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var f: FileAccess = FileAccess.open(output, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t"))
	f.close()
	print("COMBO_QUERY_BENCH ", JSON.stringify(report))
	quit(0)
