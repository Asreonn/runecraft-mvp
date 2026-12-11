extends SceneTree
## Opening-wave probe (user 6 Dec: "with fire, ice and poison wave 1 leaks, only electric holds"). A fresh real run
## (current new-run flags), one Sentinel tower with ONE rune next to the first attacking camp's road, wave 1 played
## headless; prints kills / leaks / castle HP per recipe. `--old` removes the director's opening ramp (before state).
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script res://tools/opening_wave_probe.gd -- \
##     [--recipes fire1,ice1,...] [--seeds 3,7] [--at 0.5] [--old] [--waves 1]

var recipes: Array = ["fire1", "ice1", "poison1", "electric1", "stone1", "light1", "wind1", "water1"]
var seeds: Array = [3, 7, 11]
var at := 0.5
var old := false
var waves := 1
var hp1 := -1.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		var v: String = a[i + 1] if i + 1 < a.size() else ""
		match a[i]:
			"--recipes": recipes = Array(v.split(","))
			"--seeds": seeds = Array(v.split(",")).map(func(s): return int(s))
			"--at": at = float(v)
			"--old": old = true
			"--waves": waves = int(v)
			"--hp1": hp1 = float(v)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n: await process_frame


func _cell_near(g, route: Curve3D, frac: float) -> Vector2i:
	# frac 0 = camp end, 1 = castle end. Nearest legal build cell to that point of the road.
	var p := route.sample_baked(route.get_baked_length() * frac)
	var best := Vector2i(-1, -1)
	var best_d := INF
	var centre: Vector2i = preload("res://scripts/world/grid_coords.gd").world_to_cell(p)
	for dx in range(-6, 7):
		for dz in range(-6, 7):
			var c := centre + Vector2i(dx, dz)
			if not g.wb.buildable.has(c) or g.structures.at_cell(c) != "" or g.merchants.at_cell(c) != "": continue
			var d := Vector2(g.cell_world(c).x - p.x, g.cell_world(c).z - p.z).length()
			if d < best_d:
				best_d = d
				best = c
	return best


func _run() -> void:
	var GameScript = load("res://scripts/game.gd")
	print("recipe\tseed\twave\tenemies\tkills\tleaks\tcastle\tdamage\tmap\tcell\trange\troad_dist")
	for recipe in recipes:
		for s in seeds:
			seed(int(s))
			var g = load("res://main.tscn").instantiate()
			root.add_child(g)
			await _frames(3)
			if g.intros != null: g.intros.cancel_all()
			if g.tutorial != null and g.tutorial.has_method("skip"): g.tutorial.skip()
			if old: g.camps.data.director.erase("opening")
			if hp1 > 0.0: g.spec.waves["initial_hp_mult"] = hp1
			g.camps.wave_armies.clear()
			var ids: Array = g.camps.plan(1)
			var route: Curve3D = g.camps.spawn_curve(int(ids[0]))
			var cell := _cell_near(g, route, at)
			var t = g.place_tower(cell, 0)
			t.configure_body("sentinel", 1)
			var compiled: Dictionary = g.rl.compile_recipe(recipe)
			t.set_rune(compiled.root)
			g.speed = 3.0
			for w in range(1, waves + 1):
				var hp0: int = g.castle_hp
				g.start_wave()
				var n: int = g.camps.wave_count
				var guard := 0
				while g.wave_state != "build" and g.wave_state != "lost" and guard < 60 * 240:
					await process_frame
					guard += 1
				var kills := 0
				var leaks := 0
				for id in g.camps.outcomes:
					kills += int(g.camps.outcomes[id].kills)
					leaks += int(g.camps.outcomes[id].leaks)
				var on_road: Array = g.camps.launched
				var dist := INF
				for id in on_road:
					var r: Curve3D = g.camps.spawn_curve(int(id))
					var q := r.get_closest_point(t.global_position)
					dist = minf(dist, Vector2(q.x - t.global_position.x, q.z - t.global_position.z).length() / 2.0)
				print("%s\t%d\t%d\t%d\t%d\t%d\t%d\t%.0f\t%d\t%s\t%.1f\t%.1f" % [recipe, s, w, n, kills, leaks, hp0 - g.castle_hp,
					float(g.damage_ledger.row(t.tid).get("total", 0.0)), g.seed_value, cell, t.range_tiles(), dist])
			root.remove_child(g)
			g.free()
			await _frames(2)
	quit(0)
