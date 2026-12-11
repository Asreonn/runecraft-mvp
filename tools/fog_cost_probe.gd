extends "res://tools/perf_ablation.gd"
## What the fog costs (user, 2026-11-04: "for performance, what if the fog's shading goes and its render is simpler").
## Mid-game picture: only a disk around the castle explored (long border, most of the map under fog), wave paused,
## camera zoomed out (worst case) and at the start zoom. A/B interleaved: fog shown vs hidden, vsync off.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/fog_cost_probe.gd -- [--out FILE.json] [--shot DIR]


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	game = scene
	var castle: Vector2i = game.map.path.back()
	game.world_rt._on_revealed(game.world_rt.vis.reveal_disk(Vector2(castle), 12.0))
	for _i in 12:
		game.world_rt.process(0.1, 0.0)
		await process_frame
	game.paused = true                  # tool freeze (there is no player pause any more)
	var rows := []
	for view in ["start", "far"]:
		game.cam_rig.focus(game.wb.castle_pos, game.cam_rig.max_size if view == "far" else 24.0)
		game.cam_rig.snap_now()
		await _frames(30)
		if shot != "":
			DirAccess.make_dir_recursive_absolute(shot)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/fog_%s.png" % [shot, view])
		var base_ms: Array = []
		var hid_ms: Array = []
		var r := {}
		var b := {}
		for rep in 5:
			b = await _measure(1.0)
			base_ms.append(b.ms)
			game.world_rt.fog.visible = false
			await _frames(8)
			r = await _measure(1.0)
			hid_ms.append(r.ms)
			game.world_rt.fog.visible = true
			await _frames(8)
		base_ms.sort()
		hid_ms.sort()
		var row := {"view": view, "fog_ms": base_ms[2], "no_fog_ms": hid_ms[2], "fog_cost_ms": snappedf(base_ms[2] - hid_ms[2], 0.01),
			"fog_instances": game.world_rt.fog.instance_count, "draws": b.draws, "prims": b.prims, "prims_no_fog": r.prims}
		rows.append(row)
		print("FOG %s" % JSON.stringify(row))
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify(rows, " "))
	quit(0)
