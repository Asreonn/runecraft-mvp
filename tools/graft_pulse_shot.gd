extends SceneTree
## Readability check of the graft trigger cue (badges above the tower's rune, ui/graft_badges.gd): four towers with
## many grafts on the classic map fight a real wave; captures frames while several towers show badges.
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
		if game.combat.graft_recent.size() < 2:
			continue                              # capture while at least two towers show graft badges
		var mid := Vector3.ZERO
		for c in built:
			mid += game.cell_world(c)
		game.cam_rig.focus(mid / maxf(1.0, built.size()), 12.0)
		game.cam_rig.snap_now()
		await process_frame
		var k := taken
		taken += 1
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/badges_%d.png" % [shot, k])
		for _f in 12:
			await process_frame
	# dense fight: how much of the time does each tower show badges, how many icons, any overlapping plates?
	var gb = game.hud.graft_badges
	var on := {}
	var icons := 0.0
	var overlaps := 0
	var n_frames := 0
	var t3 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t3 < 20000:
		await process_frame
		n_frames += 1
		var plates: Array = gb.last_plates
		for p in plates:
			on[p.tid] = int(on.get(p.tid, 0)) + 1
			icons += float(p.shown)
		for i in plates.size():
			for j in range(i + 1, plates.size()):
				if plates[i].rect.intersects(plates[j].rect):
					overlaps += 1
	var duty := {}
	for k in on:
		duty[k] = snappedf(float(on[k]) / maxf(1.0, n_frames), 0.01)
	print("BADGE_DUTY frames=%d duty_per_tower=%s mean_icons_when_shown=%.2f overlapping_plate_frames=%d" % [n_frames, duty, icons / maxf(1.0, float(on.values().reduce(func(a, b): return a + b, 0))), overlaps])
	# ground fields (fire trail, lava pool) under walking enemies: do the cell highlights hide the enemies?
	var fields := 0
	var t2 := Time.get_ticks_msec()
	while fields < 3 and Time.get_ticks_msec() - t2 < 30000:
		await process_frame
		if game.vfx.field_nodes.is_empty():
			continue
		var fn: Dictionary = game.vfx.field_nodes.values()[0]
		game.cam_rig.focus(fn.node.position, 7.0)
		game.cam_rig.snap_now()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/fields_%d.png" % [shot, fields])
		fields += 1
		for _f in 20:
			await process_frame
	print("GRAFT_BADGES towers=%d graft_triggers=%d bursts=%d shots=%d field_shots=%d" % [built.size(), int(game.combat.stats.get("graft_trigger", 0)), int(game.combat.stats.get("graft_burst", 0)), taken, fields])
	quit(0)

