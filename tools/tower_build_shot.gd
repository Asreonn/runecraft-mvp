extends SceneTree
## Voxel build capture (Claude 2026-11-26): builds four towers next to each other in the real game and saves frames
## of the voxel-by-voxel build at fixed times (the build runs on real time; each frame pins its clock).
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/tower_build_shot.gd -- DIR [ZOOM]
## ZOOM = camera size (default 7.5 close-up; 24 = the game's opening zoom).

const VoxelBuild := preload("res://scripts/vfx/voxel_build.gd")
const BODIES := [["hunter", 1], ["bell", 3], ["sentinel", 2], ["prism", 5]]
const TIMES := [0.15, 0.35, 0.55, 0.75, 0.95, 1.1, 1.3, 1.5]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	seed(11)                                   # the same map for every capture (old/new comparisons)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.mana = 1e6
	game.stones = 9999
	var home: Vector2i = game.wb.world_to_cell(game.wb.castle_pos)
	var free: Array = game.wb.buildable.keys()
	free.sort_custom(func(p, q): return (p - home).length_squared() < (q - home).length_squared())
	var towers: Array = []
	for c in free:
		if towers.size() == BODIES.size():
			break
		if (c - home).length() < 5.0:             # clear of the castle walls
			continue
		if towers.any(func(t): return (t.cell - c).length() < 1.9 or (t.cell - c).length() > 6.0):
			continue
		if game.try_build(c):
			var t = game.towers.back()
			var b: Array = BODIES[towers.size()]
			t.configure_body(str(b[0]), int(b[1]))
			towers.append(t)
	var mid := Vector3.ZERO
	for t in towers:
		mid += t.position
	var zoom: float = float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 7.5
	game.cam_rig.focus(mid / maxf(1.0, towers.size()), zoom)
	game.cam_rig.snap_now()
	for k in TIMES.size():
		for _f in 3:
			for t in towers:
				t._build_t0 = Time.get_ticks_msec() * 0.001 - float(TIMES[k])
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/build_%d_%03d.png" % [dir, k, int(float(TIMES[k]) * 100.0)])
	print("TOWER_BUILD_SHOT_OK %d towers" % towers.size())
	quit()
