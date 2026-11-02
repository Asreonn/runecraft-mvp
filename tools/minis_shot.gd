extends SceneTree
## Captures grafted (mini) summons in play: towers with Volcano / Golem / Hive / Meteor donors on their hit.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/minis_shot.gd -- DIR

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	game.mana = 1e6
	game.stones = 999
	var free: Array = game.wb.buildable.keys().filter(func(c):
		for p in game.map.path:
			if absi(p.x - c.x) <= 1 and absi(p.y - c.y) <= 1:
				return true
		return false)
	var home: Vector2i = game.wb.world_to_cell(game.wb.castle_pos)
	free.sort_custom(func(p, q): return (p - home).length_squared() < (q - home).length_squared())      # where every enemy passes
	var donors := ["volcano", "golem", "hive", "meteor"]
	var picked: Array = []
	for c in free:
		if picked.size() == donors.size():
			break
		if picked.any(func(q): return (q - c).length() < 2.5):
			continue
		var i := picked.size()
		if game.try_build(c):
			picked.append(c)
			game.towers.back().set_rune({"rune": "fire", "grade": 3, "grafts": {"fire_hit": [{"rune": donors[i], "grade": 4, "grafts": {}}]}})
	game.start_wave()
	game.set_speed(2)
	var shots := 0
	var end := Time.get_ticks_msec() + 40000
	var seen := {}
	while shots < 3 and Time.get_ticks_msec() < end:
		await process_frame
		for m in game.combat.minis.list:
			if seen.has(m.kind) or m.left > float(m.P.life) - 0.8:
				continue
			seen[m.kind] = true
			game.cam_rig.focus(m.pos, 9.0)
			game.cam_rig.snap_now()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/minis_%d_%s.png" % [dir, shots, m.kind])
			shots += 1
			break
	print("MINIS spawned=", game.combat.minis.spawned, " towers=", game.towers.map(func(t): return [t.cell, game.rl.canonical(t.rune)]), " dmg=", game.dmg_log.keys().size())
	quit(0)
