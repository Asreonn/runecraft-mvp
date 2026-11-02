extends SceneTree
## Late-game load: the whole large world explored, 14 towers with G5 runes and nested grafts (summons included),
## wave 14 at 3× speed. Reports frame time and the share spent in game logic.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/stress_probe.gd -- [--out FILE.json] [--shot DIR]
## Headless (`godot --headless ...`) gives the CPU-only cost.

var game: Node
var out := ""
var shot := ""
const RUNES := ["fire", "volcano", "electric", "ice", "hive", "meteor", "golem", "poison", "light", "stone", "water", "blood", "mana", "fire"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
		if a[i] == "--shot" and i + 1 < a.size():
			shot = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	var vis = game.world_rt.vis
	var cells: Array[Vector2i] = []
	for y in range(vis.rect.position.y, vis.rect.end.y):
		for x in range(vis.rect.position.x, vis.rect.end.x):
			if vis.explore(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	game.world_rt._on_revealed(cells)
	for _i in 12:
		game.world_rt.process(0.1, 0.0)
		await process_frame
	game.mana = 1e6
	game.stones = 999
	var free: Array = game.wb.buildable.keys().filter(func(c):
		for p in game.map.path:
			if absi(p.x - c.x) <= 1 and absi(p.y - c.y) <= 1:
				return true
		return false)
	free.sort_custom(func(p, q): return p.y < q.y if p.y != q.y else p.x < q.x)
	var built := 0
	for i in RUNES.size():
		var c: Vector2i = free[(i * free.size()) / RUNES.size()]
		if not game.try_build(c):
			continue
		game.towers[game.towers.size() - 1].set_rune(_recipe(RUNES[i]))
		built += 1
	game.wave = 13
	game.start_wave()
	game.set_speed(3)
	await _wait(4.0)
	var s := await _sample(10.0)
	s["towers"] = built
	s["enemies_peak"] = game.enemies.size()
	s["recipe_nodes"] = game.rl.node_size(game.towers[0].rune)
	if shot != "":
		DirAccess.make_dir_recursive_absolute(shot)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shot + "/stress.png")
	print("STRESS " + JSON.stringify(s))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(s, " "))
	quit(0)


## G5 main rune; its first two abilities each get a nested donor chain and a plain donor (7 nodes).
func _recipe(rid: String) -> Dictionary:
	var abil: Array = game.spec.runes[rid].abilities
	var grafts := {}
	for k in mini(2, abil.size()):
		grafts[abil[k].id] = [
			{"rune": "electric", "grade": 3, "grafts": {"chain": [{"rune": "ice", "grade": 2, "grafts": {}}]}},
			{"rune": ["poison", "fire"][k], "grade": 3, "grafts": {}}]
	return {"rune": rid, "grade": 5, "grafts": grafts}


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _sample(sec: float) -> Dictionary:
	var frames: Array[float] = []
	var proc := 0.0
	var peak := 0
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		peak = maxi(peak, game.enemies.size())
	var n := maxf(1.0, frames.size())
	var sorted := frames.duplicate()
	sorted.sort()
	var avg := 0.0
	for f in frames:
		avg += f
	avg /= n
	return {"frames": frames.size(), "fps": snappedf(1000.0 / avg, 0.1), "frame_ms_avg": snappedf(avg, 0.01),
		"frame_ms_p95": snappedf(sorted[int(n * 0.95) - 1], 0.01), "frame_ms_max": snappedf(sorted[sorted.size() - 1], 0.01),
		"process_ms": snappedf(proc / n, 0.01), "enemies_max": peak,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))}
