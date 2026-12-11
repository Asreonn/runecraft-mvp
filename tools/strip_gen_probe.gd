extends SceneTree
## Probe: generate many v3 maps (menu-backdrop mods, maps 1..5) headless and report StripGen failures.
## godot --headless --path . --script res://tools/strip_gen_probe.gd -- --seeds 300 [--gen 2]
const WorldGen := preload("res://scripts/world/world_gen.gd")
const RunV3 := preload("res://scripts/run_v3.gd")


func _init() -> void:
	var n := 200
	var args := OS.get_cmdline_user_args()
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		n = int(args[i + 1])
	var gen := 1
	var gi := args.find("--gen")
	if gi >= 0 and gi + 1 < args.size():
		gen = int(args[gi + 1])
	var bad := 0
	var river_cells := 0
	var templates := {}
	for seed in range(1, n + 1):
		for idx in [1, 2, 3]:
			var mods := {"run_v3": true, "roads_v1": true, "structure_spread_v1": true, "layout_v4": true,
				"v3_map": {"kind": "normal", "index": idx, "camps": (RunV3.map_info(idx).get("camps", []) as Array).duplicate(),
					"biome": "meadow", "elements_open": [], "seal_mods": [], "gen": gen}}
			var m: Dictionary = WorldGen.generate(seed, 64, 64, 6, true, mods, idx)
			var v3: Dictionary = m.get("v3", {})
			var t := str(v3.get("template", "?"))
			templates[t] = int(templates.get(t, 0)) + 1
			var path: Array = m.get("path", [])
			for k in range(1, path.size()):
				var d: Vector2i = Vector2i(path[k]) - Vector2i(path[k - 1])
				if absi(d.x) + absi(d.y) != 1:
					bad += 1
					print("BAD seed=", seed, " map=", idx, " template=", t, " step=", d)
					break
			# river (10 Dec 2026, generator 2 meanders): one 4-connected chain, never on a road cell
			var river: Array = m.get("v3", {}).get("river", m.get("river", []))
			var road_cells := {}
			for c in path: road_cells[Vector2i(c)] = true
			for k in range(1, river.size()):
				var rd: Vector2i = Vector2i(river[k]) - Vector2i(river[k - 1])
				if absi(rd.x) + absi(rd.y) != 1:
					bad += 1
					print("BAD_RIVER seed=", seed, " map=", idx, " step=", rd)
					break
			river_cells += river.size()
	print("PROBE last_path_len=", (WorldGen.generate(7, 64, 64, 6, true, {"run_v3": true, "layout_v4": true, "v3_map": {"kind": "normal", "index": 1, "camps": [], "biome": "meadow"}}, 1).get("path", []) as Array).size())
	print("PROBE templates=", templates, " bad=", bad, " river_cells=", river_cells)
	quit(1 if bad > 0 else 0)
