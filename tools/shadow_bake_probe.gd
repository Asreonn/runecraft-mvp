extends SceneTree
## How often the baked-shadow mask is rebuilt while waves run, and what one poll / one rebuild costs (6 Dec: the
## user's play logs show ~70–150 ms frames during waves that no script section explains).
##   godot --headless --path . --script res://tools/shadow_bake_probe.gd -- [--seconds 60]

var seconds := 60.0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--seconds" and i + 1 < a.size(): seconds = float(a[i + 1])
	_run.call_deferred()


func _run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for _i in 20: await process_frame
	preload("res://scripts/graphics.gd").baked = true
	g.sync_shadow_mode()
	var bs = g.baked_shadows
	if g.intros != null: g.intros.cancel_all()
	# reveal a wide area like a mid-game map so camps / structures exist
	var cells = g.world_rt.vis.reveal_disk(Vector2(g.map.castle), 26.0) if g.world_rt != null else []
	if g.world_rt != null: g.world_rt._on_revealed(cells, false)
	for _i in 30: await process_frame
	var t0 := Time.get_ticks_usec()
	var casters: Array = bs._casters()
	var t_cast := Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	var sig: String = bs._signature(casters)
	var t_sig := Time.get_ticks_usec() - t0
	t0 = Time.get_ticks_usec()
	bs._rebuild(casters)
	var t_reb := Time.get_ticks_usec() - t0
	print("CASTERS %d  poll(find) %.2f ms  signature %.2f ms  rebuild %.2f ms" % [casters.size(), t_cast / 1000.0, t_sig / 1000.0, t_reb / 1000.0])
	var b0: int = bs.bakes
	var changed := {}
	var last := sig
	g.set_speed(3.0)
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	var waves := 0
	while Time.get_ticks_msec() < end:
		if g.wave_state in ["build", "countdown"]:
			g.start_wave()
			waves += 1
		await process_frame
		if bs.bakes != b0 + changed.size():
			# which caster moved? compare per-node positions with the previous poll
			changed[bs.bakes] = g.wave
	print("BAKES during %.0f s of waves (%d started): %d" % [seconds, waves, bs.bakes - b0])
	# find movers among casters
	var before := {}
	for c in bs._casters(): before[c.get_instance_id()] = [c.get_path(), (c as Node3D).global_position]
	for _i in 60: await process_frame
	var moved := []
	for c in bs._casters():
		var id: int = c.get_instance_id()
		if before.has(id) and not (before[id][1] as Vector3).is_equal_approx((c as Node3D).global_position):
			moved.append(str(before[id][0]))
	var now_ids: Array = bs._casters().map(func(c): return c.get_instance_id())
	print("MOVED casters in 1 s: %d %s" % [moved.size(), str(moved.slice(0, 8))])
	print("APPEARED/GONE: +%d -%d" % [now_ids.filter(func(i): return not before.has(i)).size(), before.keys().filter(func(i): return not i in now_ids).size()])
	quit(0)
