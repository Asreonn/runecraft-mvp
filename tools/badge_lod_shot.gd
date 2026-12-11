extends SceneTree
## Status badge zoom LOD capture (quality pass 2026-11-27, contract §7): a mixed group of enemies on the path, each
## with 1-4 statuses, plus a boss and one selected enemy, captured at the opening zoom 24, a middle zoom 36 and the
## max zoom-out 52. Also times the frames (render CPU/GPU from RenderingServer) at each zoom.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/badge_lod_shot.gd -- DIR

const KINDS := ["normal", "fast", "brute", "normal", "shielded", "fast", "normal", "mage", "brute", "normal", "fast", "support"]
const STATUS_SETS := [["burn"], ["burn", "poison"], ["wet", "slow", "burn"], ["burn", "poison", "wet", "slow"]]
const EL := {"burn": "fire", "poison": "poison", "wet": "water", "slow": "ice"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	seed(11)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.paused = true
	var path_len: float = game.wb.curve.get_baked_length() * 0.5
	var at: float = path_len - 16.0             # inside the revealed area around the castle
	var es: Array = []
	for i in 36:
		game._spawn(str(KINDS[i % KINDS.size()]), at + 0.3 * i, i % 3)
		es.append(game.enemies.back())
	game._spawn("boss", at + 5.0, 1)
	es.append(game.enemies.back())
	for i in es.size():
		var e = es[i]
		e.visible = true
		e.sync_position()
		if game.world_rt != null: game.world_rt.update_enemy(e)
		var set: Array = STATUS_SETS[i % STATUS_SETS.size()] if e.kind != "boss" else STATUS_SETS[3]
		for s in set:
			e.st["%s|shot" % s] = {"left": 6.0, "stacks": 1, "element": EL[s]}
		game.vfx.monitor._statuses(e, game.now, 0.12)
	game.selected_enemy = es[5]
	var mid := Vector3.ZERO
	for e in es: mid += e.global_position
	mid /= es.size()
	var report := {}
	for z in [24.0, 36.0, 52.0]:
		game.cam_rig.focus(mid, z)
		game.cam_rig.snap_now()
		for _f in 6:
			game.vfx.monitor.step(0.0)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/badges_z%d.png" % [dir, int(z)])
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for e in es:
			var sp: Vector2 = game.cam.unproject_position(e.global_position)
			lo = lo.min(sp); hi = hi.max(sp)
		report["crop_%d" % int(z)] = [lo.x, lo.y, hi.x, hi.y]
		var vp_rid: RID = root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp_rid, true)
		var cpu := 0.0
		var gpu := 0.0
		for _f in 60:
			await process_frame
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
		report[str(int(z))] = {"render_cpu_ms": snappedf(cpu / 60.0, 0.01), "render_gpu_ms": snappedf(gpu / 60.0, 0.01), "far_lod": snappedf(game.vfx.monitor.skin.far_lod, 0.01)}
	var f := FileAccess.open("%s/badge_lod_times.json" % dir, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, " "))
	f.close()
	print("BADGE_LOD_SHOT_OK ", JSON.stringify(report))
	quit()
