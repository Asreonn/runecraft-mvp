extends SceneTree
## T01 readability (user, 2026-11-02): is a freeze noticeable at 1× and 3× game speed? Two ice towers on the
## classic map fight a real wave; for every freeze episode this measures how long the enemy is shown frozen in REAL
## time (and frames), and saves a strip of frames around one freeze at each speed.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/freeze_read_shot.gd -- --world classic --seed 3 --speed 1|3 --shot DIR

const RECIPES := ["ice5", "ice4"]

var game
var shot := "tests/artifacts/freeze_read"
var speed := 1


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--shot" and i + 1 < a.size():
			shot = a[i + 1]
		if a[i] == "--speed" and i + 1 < a.size():
			speed = int(a[i + 1])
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
	game.wave = 7
	game.start_wave()
	game.set_speed(speed)
	var res := await _measure(speed, 40.0)
	print("FREEZE_READ " + JSON.stringify(res))
	FileAccess.open("%s/freeze_read_speed%d.json" % [shot, speed], FileAccess.WRITE).store_string(JSON.stringify(res, " "))
	quit(0)


## Same seed, towers and wave at either speed; measured over the same SIMULATED span. Per freeze episode (enemy goes
## frozen -> not frozen): simulated and real length, how often it was extended while frozen (merged freezes), and
## whether it started within 0.5 sim s of the previous thaw of that enemy (re-freeze).
func _measure(spd: int, sim_span: float) -> Dictionary:
	var open := {}            # eid -> {t0 sim, r0 usec, until, ext, refreeze}
	var last_end := {}        # eid -> sim time of the last thaw
	var eps: Array = []
	var frozen_frames := 0
	var settled_frames := 0                     # frozen and the shell back at rest (snap finished)
	var strip := -1
	var t_start: float = game.now
	while game.now - t_start < sim_span:
		await process_frame
		var r := Time.get_ticks_usec()
		var seen := {}
		for e in game.enemies:
			if not is_instance_valid(e) or not e.alive:
				continue
			var fu := float(e.frozen_until)
			if game.now < fu:
				seen[e.eid] = true
				frozen_frames += 1
				var rec = e.get_meta("ice_shell") if e.has_meta("ice_shell") else null
				if rec != null and is_instance_valid(rec.node) and rec.node.scale.x < 1.05:
					settled_frames += 1
				if not open.has(e.eid):
					open[e.eid] = {"t0": game.now, "r0": r, "until": fu, "ext": 0,
						"refreeze": last_end.has(e.eid) and game.now - float(last_end[e.eid]) < 0.5}
					if strip < 0:
						strip = 0
						game.cam_rig.focus(e.global_position, 6.0)
						game.cam_rig.snap_now()
				elif fu > float(open[e.eid].until) + 1e-6:
					open[e.eid].ext += 1
					open[e.eid].until = fu
		for id in open.keys():
			if not seen.has(id):
				var o: Dictionary = open[id]
				eps.append({"sim": game.now - float(o.t0), "real": (r - int(o.r0)) / 1e6, "ext": int(o.ext), "refreeze": bool(o.refreeze)})
				last_end[id] = game.now
				open.erase(id)
		if strip >= 0 and strip < 8:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/speed%d_%02d.png" % [shot, spd, strip])
			strip += 1
	var out := {"speed": spd, "sim_span": sim_span, "episodes": eps.size(), "frozen_frames": frozen_frames,
		"settled_share": snappedf(float(settled_frames) / maxf(1.0, frozen_frames), 0.01)}
	for cls in ["single", "merged", "refreeze"]:
		var sub := eps.filter(func(x): return (cls == "single" and x.ext == 0 and not x.refreeze) or (cls == "merged" and x.ext > 0) or (cls == "refreeze" and x.refreeze))
		var sims: Array = sub.map(func(x): return x.sim)
		var reals: Array = sub.map(func(x): return x.real)
		sims.sort()
		reals.sort()
		var n := sims.size()
		out[cls] = {"n": n, "sim_median": snappedf(sims[n / 2], 0.01) if n > 0 else 0.0, "real_median": snappedf(reals[n / 2], 0.01) if n > 0 else 0.0,
			"real_min": snappedf(reals[0], 0.01) if n > 0 else 0.0}
	return out
