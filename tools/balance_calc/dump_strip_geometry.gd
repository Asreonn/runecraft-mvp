extends SceneTree
## Run v3 strip-map geometry dump for the analytic balance calculator (tools/balance_calc/, Claude 2026-12-09).
## Pure data: calls the real map generator (scripts/world/world_gen.gd -> strip_gen.gd) for every run-v3 map index
## and seed, and writes each camp route, the buildable cells, the high-ground cells and the castle. Nothing is drawn,
## no game scene is created. The Python side (tools/balance_calc/geometry.py) turns it into coverage statistics.
##   godot --headless --path . --script res://tools/balance_calc/dump_strip_geometry.gd -- --seeds 40 \
##       --out tests/artifacts/balance_calc/strip_geometry_raw.json
const WorldGen := preload("res://scripts/world/world_gen.gd")
const RunV3 := preload("res://scripts/run_v3.gd")


func _init() -> void:
	call_deferred("_run")


func _cells(arr) -> Array:
	var out: Array = []
	for c in arr:
		if c is Vector2i:
			out.append([c.x, c.y])
	return out


func _run() -> void:
	var seeds := 40
	var out_path := "tests/artifacts/balance_calc/strip_geometry_raw.json"
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--seeds" and i + 1 < a.size(): seeds = int(a[i + 1])
		if a[i] == "--out" and i + 1 < a.size(): out_path = a[i + 1]
	if not out_path.begins_with("tests/artifacts/") or ".." in out_path.split("/"):
		printerr("--out must stay inside tests/artifacts/")
		quit(2)
		return
	var maps: Array = []
	for seed_val in range(1, seeds + 1):
		for mi in range(1, RunV3.map_count() + 1):
			var info := RunV3.map_info(mi)
			var camps: Array = (info.get("camps", []) as Array).duplicate()
			var mods := {"run_v3": true, "v3_map": {"kind": str(info.kind), "index": mi, "camps": camps}}
			var map_seed := posmod(seed_val + (mi - 1) * 104729, 2147483647)   # campaign.map_seed()
			var m: Dictionary = WorldGen.generate(map_seed, 48, 48, 8, true, mods, mi)
			var v3: Dictionary = m.get("v3", {})
			var routes: Array = []
			for c in v3.get("camps", []):
				routes.append({"id": str(c.get("id", "")), "route": _cells(c.get("route", []))})
			var high: Array = []
			for group in v3.get("terrain", {}).get("high", []):
				high.append_array(_cells(group))
			maps.append({"seed": seed_val, "map_index": mi, "kind": str(info.kind), "template": str(v3.get("template", "")),
				"castle": [int(m.castle.x), int(m.castle.y)], "path": _cells(m.get("path", [])), "routes": routes,
				"buildable": _cells(m.get("buildable", [])), "high": high,
				"water": _cells(v3.get("terrain", {}).get("water", []))})
	var f := FileAccess.open("res://" + out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema": "runecraft.balance_calc.strip_geometry_raw", "seeds": seeds, "maps": maps}))
	f.close()
	print("STRIP_GEOMETRY %d maps -> %s" % [maps.size(), out_path])
	quit(0)
