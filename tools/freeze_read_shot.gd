extends SceneTree
## T01 readability (user, 2026-11-02): is a freeze noticeable at 1× and 3× game speed? Two ice towers on the
## classic map fight a real wave; for every freeze episode this measures how long the enemy is shown frozen in REAL
## time (and frames), and saves a strip of frames around one freeze at each speed.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/freeze_read_shot.gd -- --world classic --seed 3 --shot DIR

const RECIPES := ["ice5", "ice4"]

var game
var shot := "tests/artifacts/freeze_read"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--shot" and i + 1 < a.size():
			shot = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	game.mana = 1e6
	game.stones = 999
	var path: Array = game.map.path
	var mid := Vector3.ZERO
	var built := 0
	for i in RECIPES.size():
		var p: Vector2i = path[mini(path.size() - 1, 6 + i * 3)]
		for c in [p + Vector2i(1, 0), p + Vector2i(-1, 0), p + Vector2i(0, 1), p + Vector2i(0, -1)]:
			if game.wb.buildable.has(c) and game.try_build(c):
				game.towers[game.towers.size() - 1].set_rune(game.rl.parse(RECIPES[i]))
				mid += game.cell_world(c)
				built += 1
				break
	game.cam_rig.focus(mid / maxf(1.0, built), 9.0)
	game.cam_rig.snap_now()
	DirAccess.make_dir_recursive_absolute(shot)
	var res := {}
	for speed in [1, 3]:
		game.wave = 7
		game.start_wave()
		game.set_speed(speed)
		res[str(speed)] = await _measure(speed, 20.0)
	print("FREEZE_READ " + JSON.stringify(res))
	FileAccess.open(shot + "/freeze_read.json", FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	quit(0)


## Real-time length of each freeze episode as the player sees it (enemy flagged frozen), plus one strip of frames.
func _measure(speed: int, secs: float) -> Dictionary:
	var since: Dictionary = {}          # enemy id -> [real start usec, frames]
	var real_ms: Array = []
	var frames: Array = []
	var strip := -1
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		var now := Time.get_ticks_usec()
		var frozen_now := {}
		for e in game.enemies:
			if is_instance_valid(e) and e.alive and game.now < float(e.frozen_until):
				frozen_now[e.eid] = e
		for id in frozen_now:
			if not since.has(id):
				since[id] = [now, 0]
				if strip < 0:
					strip = 0
					game.cam_rig.focus(frozen_now[id].global_position, 6.0)
					game.cam_rig.snap_now()
			since[id][1] += 1
		for id in since.keys():
			if not frozen_now.has(id):
				real_ms.append((now - int(since[id][0])) / 1000.0)
				frames.append(int(since[id][1]))
				since.erase(id)
		if strip >= 0 and strip < 8:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/speed%d_%02d.png" % [shot, speed, strip])
			strip += 1
	real_ms.sort()
	frames.sort()
	var n := real_ms.size()
	return {"episodes": n, "real_ms_median": real_ms[n / 2] if n > 0 else 0.0, "real_ms_min": real_ms[0] if n > 0 else 0.0,
		"real_ms_max": real_ms[n - 1] if n > 0 else 0.0, "frames_median": frames[n / 2] if n > 0 else 0}
