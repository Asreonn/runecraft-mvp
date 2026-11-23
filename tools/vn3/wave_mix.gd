extends SceneTree
## VN3-7a: what the waves actually contain. Dumps the real wave plans (game.wave_plan, the same schedule the game
## spawns) for every map of the campaign and waves 1..N: enemy kinds per wave, their share, and when each threat
## (fast, armored/shielded, healer/support, swarm count, control-resistant, boss) first appears and how often.
## Read-only; no gameplay change.
##   godot --headless --path . --script res://tools/vn3/wave_mix.gd -- --maps 3 --waves 30 --seeds 3 --out tests/artifacts/vn3_wave_mix.json

var out := "tests/artifacts/vn3_wave_mix.json"
var maps := 3
var waves := 30
var seeds := 3


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--out": out = a[i + 1]
			"--maps": maps = int(a[i + 1])
			"--waves": waves = int(a[i + 1])
			"--seeds": seeds = int(a[i + 1])
	_run.call_deferred()


func _run() -> void:
	var rows: Array = []
	for sd in seeds:
		seed(100 + sd)
		var scene: Node = load("res://main.tscn").instantiate()
		root.add_child(scene)
		await process_frame
		var g = scene
		for m in range(1, maps + 1):
			g.campaign.run.map_index = m
			for n in range(1, waves + 1):
				var plan: Array = g.wave_plan(n)
				var kinds := {}
				for k in plan:
					kinds[str(k)] = int(kinds.get(str(k), 0)) + 1
				rows.append({"seed": sd, "map": m, "wave": n, "count": plan.size(), "kinds": kinds})
		root.remove_child(scene)
		scene.free()
		await process_frame
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"rows": rows}, " "))
	f.close()
	print("WAVE_MIX rows=%d -> %s" % [rows.size(), out])
	quit(0)
