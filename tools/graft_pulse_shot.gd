extends SceneTree
## Readability check of the in-game graft trigger cue (mechanics v3): four towers with many grafts on the classic
## map fight a real wave; captures a burst of frames at the normal camera so many pulses at once can be judged.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/graft_pulse_shot.gd -- --world classic --seed 3 --shot DIR

const RECIPES := ["fire5{fire_hit:[electric3, ice3], burn:[poison3]}", "electric5{electric_hit:[water2], chain:[ice3, fire3]}",
	"ice5{freeze:[mana3], ice_shards:[electric3{chain:[ice3]}]}", "fire3{fire_hit:[golem3{golem_punch:[ice3]}]}"]

var game
var shot := "tests/artifacts/graft_pulse"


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
	var built := []
	for i in RECIPES.size():
		var p: Vector2i = path[mini(path.size() - 1, 3 + i * 2)]
		for c in [p + Vector2i(1, 0), p + Vector2i(-1, 0), p + Vector2i(0, 1), p + Vector2i(0, -1), p + Vector2i(1, 1), p + Vector2i(-1, -1)]:
			if game.wb.buildable.has(c) and game.try_build(c):
				game.towers[game.towers.size() - 1].set_rune(game.rl.parse(RECIPES[i]))
				built.append(c)
				break
	if not built.is_empty():
		var mid := Vector3.ZERO
		for c in built:
			mid += game.cell_world(c)
		game.cam_rig.focus(mid / built.size(), 11.0)
		game.cam_rig.snap_now()
	game.wave = 7
	game.start_wave()
	game.set_speed(1)
	DirAccess.make_dir_recursive_absolute(shot)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 26000 and int(game.combat.stats.get("graft_trigger", 0)) < 400:
		await process_frame
	var taken := 0
	var t1 := Time.get_ticks_msec()
	while taken < 6 and Time.get_ticks_msec() - t1 < 40000:
		await process_frame
		var live := 0
		for r in game.vfx.graft_pool:
			if float(r.age) < 0.1:
				live += 1
		if live == 0:
			continue                              # capture only frames that show a fresh trigger cue
		var at: Vector3 = Vector3.ZERO
		for r in game.vfx.graft_pool:
			if float(r.age) < 0.1:
				at = r.node.position
		var cell: Vector2i = game.wb.world_to_cell(at)
		print("PULSE_AT cell=%s on_path=%s" % [cell, cell in game.map.path])
		game.cam_rig.focus(at, 10.0)
		game.cam_rig.snap_now()
		await process_frame
		var k := taken
		taken += 1
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/pulse_%d.png" % [shot, k])
		for _f in 4:
			await process_frame
	print("GRAFT_PULSE towers=%d graft_triggers=%d pulses_pool=%d" % [built.size(), int(game.combat.stats.get("graft_trigger", 0)), game.vfx.graft_pool.size()])
	quit(0)

