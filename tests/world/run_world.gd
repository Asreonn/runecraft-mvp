extends "res://tests/run_all.gd"
## Large world + exploration checks, with a real renderer and window size (also runs --headless for logic):
##   gamescope --backend headless -w W -h H -- godot --path . --resolution WxH --script res://tests/world/run_world.gd -- [--shots DIR] [--cam 45|30|dynamic]
## Covers: start area explored, the camera never explores, nothing of unexplored cells is drawn (terrain, props,
## enemies, camps), fog covers every unexplored cell, entries do not move with exploration, the scout wisp
## explores (over water and plateaus), towers never target fogged enemies, mouse → cell mapping at this aspect,
## camera view stays inside the world, save / load of exploration (v3), v2 saves load on the classic map,
## corrupt exploration data is rejected.

var shots := ""
var _shot_n := 0
var _last := Vector2.ZERO


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--shots" and i + 1 < a.size():
			shots = a[i + 1]
	_world_run.call_deferred()


func _world_run() -> void:
	var g = await fresh_game()
	if g == null:
		_done()
		return
	var ws: Vector2i = DisplayServer.window_get_size()
	context = "world[%dx%d]" % [ws.x, ws.y]
	if shots != "":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots) if shots.begins_with("res://") else shots)
	var rt = g.world_rt
	if not check(rt != null and g.world_kind == "large", "large world is the default"):
		_done()
		return
	await _wait(0.6)
	await _shot("castle_start")
	if OS.get_cmdline_user_args().has("--anim") and shots != "":
		# close-up of the fog border at the start area, 2.4 s
		var c: Vector2i = g.map.castle
		var edge := c
		for r in range(1, 12):
			if not rt.vis.is_explored(c + Vector2i(-r, 0)):
				edge = c + Vector2i(-r, 0)
				break
		g.cam_rig.focus(g.cell_world(edge) + Vector3(3.0, 0, 0), 11.0)
		g.cam_rig.snap_now()
		for i in 20:
			rt.process(0.12, 0.0)
			await _wait(0.12)
			await _shot("border_%02d" % i)
		g.cam_rig.focus(g.wb.castle_pos, 24.0)
		g.cam_rig.snap_now()
	_start_checks(g, rt)
	await _camera_checks(g, rt)
	_leak_checks(g, rt)
	await _mouse_checks(g)
	_entry_checks(g, rt)
	await _probe_checks(g, rt)
	_leak_checks(g, rt)
	await _target_checks(g, rt)
	await _save_checks(g, rt)
	if shots != "":
		await _wave_shots()
		g = await fresh_game()
		await preload("res://tests/fixtures/visual_world.gd").captures(g, self, _shot)
	_done()


## Captures only: the wisp explores the wave-1 entry, then enemies depart the camp and walk the explored route.
func _wave_shots() -> void:
	var g = await fresh_game()
	var rt = g.world_rt
	var ec: Vector2i = rt.entry_cell(1)
	rt.send_probe(ec)
	await _sim(g, 30.0)
	for _i in 12:
		rt.process(0.1, 0.0)
		await process_frame
	check(g.camps.nodes[0].visible, "camp visible once its entry cell is explored")
	g.cam_rig.focus(g.cell_world(ec), 18.0)
	g.cam_rig.snap_now()
	g.paused = false
	g.start_wave()
	await _wait(0.6)
	await _shot("camp_departure")
	check(not g.enemies.is_empty() and g.enemies[0].visible, "enemies at an explored entry are drawn from the start")
	await _wait(2.5)
	await _shot("enemies_on_route")
	g.paused = true


func _done() -> void:
	print("%d/%d checks passed" % [passed, checks])
	for f in failures:
		print(f)
	quit(0 if passed == checks else 1)


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	_shot_n += 1
	check(root.get_texture().get_image().save_png("%s/%02d_%s.png" % [ProjectSettings.globalize_path(shots), _shot_n, name]) == OK, "capture saved: " + name)


func _sim(g, seconds: float, step := 0.1) -> void:
	var n := int(ceil(seconds / step))
	for i in n:
		g.world_rt.process(step, step)
		if i % 4 == 0:
			await process_frame


# ------------------------------------------------------------------ checks

func _start_checks(g, rt) -> void:
	var castle: Vector2i = g.map.castle
	check(rt.vis.is_explored(castle), "castle cell explored at start")
	check(rt.vis.is_explored(castle + Vector2i(3, 0)) or rt.vis.is_explored(castle + Vector2i(-3, 0)), "castle surroundings explored")
	check(not rt.vis.is_explored(g.map.spawn), "far route start unexplored at start")
	check(g.map.size == Vector2i(64, 64), "world is 64×64", str(g.map.size))
	var pois: Array = g.map.get("pois", [])
	check(pois.size() >= 6, "future content points generated", str(pois.size()))
	var ids := {}
	for p in pois:
		ids[p.id] = true
	check(ids.size() == pois.size(), "content point ids unique")
	for c in g.wb.buildable:
		if not rt.vis.is_explored(c):
			check(false, "buildable cells are explored", str(c))
			return
	check(true, "buildable cells are explored")


func _camera_checks(g, rt) -> void:
	var before: int = rt.vis.explored_count
	var b: Rect2 = g.wb.bounds
	for p in [Vector3(b.position.x, 0, b.position.y), Vector3(b.end.x, 0, b.end.y), Vector3(b.position.x, 0, b.end.y),
			Vector3(b.end.x, 0, b.position.y), g.cell_world(g.map.spawn)]:
		g.cam_rig.focus(p, g.cam_rig.max_size)
		g.cam_rig.snap_now()
		for _i in 3:
			await process_frame
		g.world_rt.process(0.1, 0.1)
	check(rt.vis.explored_count == before, "camera movement never explores", "%d → %d" % [before, rt.vis.explored_count])
	await _shot("overview_far")
	# the view never leaves the world (map + 24-tile apron), yet at the default zoom the camera can go so far that
	# neither the castle nor any path cell is on screen (user, 2026-11-02)
	var vp: Vector2 = g.get_viewport().get_visible_rect().size
	var inside := true
	var gone_screen := 0               # W / A / S / D pans (screen directions)
	var gone_axes := 0                 # two keys at once (screen diagonals = world axes)
	for zoom in [g.cam_rig.min_size, 24.0, g.cam_rig.max_size]:
		var rx: Vector3 = g.cam.global_transform.basis.x
		var fz: Vector3 = -g.cam.global_transform.basis.z
		rx.y = 0.0
		fz.y = 0.0
		var dirs := [rx.normalized(), -rx.normalized(), fz.normalized(), -fz.normalized(),
			Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 0, 1)]
		for i in dirs.size():
			g.cam_rig.focus(g.wb.castle_pos + dirs[i] * 1000.0, zoom)
			g.cam_rig.snap_now()
			await process_frame
			for s in [Vector2.ZERO, Vector2(vp.x, 0), Vector2(0, vp.y), vp]:
				var hit = g.cam_rig.screen_to_ground(s)
				if hit != null and not b.grow(0.05).has_point(Vector2(hit.x, hit.z)):
					inside = false
			if zoom == 24.0:
				var seen := Rect2(Vector2.ZERO, vp).has_point(g.cam.unproject_position(g.wb.castle_pos))
				for c in g.map.path:
					seen = seen or Rect2(Vector2.ZERO, vp).has_point(g.cam.unproject_position(g.cell_world(c)))
				if not seen:
					if i < 4:
						gone_screen += 1
					else:
						gone_axes += 1
	check(inside, "camera view stays inside the world at min / default / max zoom")
	check(gone_screen == 4, "at the default zoom W / A / S / D panning takes castle and path off screen on every side", str(gone_screen))
	# the 24-tile apron (user: "24 stays for now") covers screen diagonals up to 16:9; 21:9 is reported, not failed
	var wide: bool = vp.x / vp.y > 16.0 / 9.0 + 0.01
	if wide:
		print("INFO %s: diagonal pans that hide castle and path: %d / 4 (24-tile apron, ultrawide)" % [context, gone_axes])
	else:
		check(gone_axes == 4, "diagonal pans (two keys) also take castle and path off screen", str(gone_axes))
	# back at the default zoom first: at the max zoom (52 since the camera zoom-out) the view nearly fills map + apron,
	# so strict bounds rightly keep the castle off-centre there
	g.cam_rig.focus(g.wb.castle_pos, 24.0)
	g.cam_rig.snap_now()
	g.center_on_castle()
	g.cam_rig.snap_now()
	await process_frame
	var cs: Vector2 = g.cam.unproject_position(g.wb.castle_pos)
	check(cs.distance_to(vp * 0.5) < vp.y * 0.05, "C / Home centres the castle on screen", str(cs))
	g.cam_rig.focus(g.wb.castle_pos, 24.0)
	g.cam_rig.snap_now()
	await process_frame


## Nothing of an unexplored cell is in the scene: terrain / prop instances, enemies, the rift. Fog covers it.
func _leak_checks(g, rt) -> void:
	var leaked := 0
	var where := ""
	var border_tiles := 0
	for chunk in g.wb.terrain.get_children():
		for mmi in chunk.get_children():
			var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
			var tile: bool = mmi.get_meta("tile", false)
			for i in mm.instance_count:
				var o: Vector3 = mm.get_instance_transform(i).origin
				var c := Vector2i(roundi(o.x / 2.0), roundi(-o.z / 2.0))
				if rt.vis.is_explored(c):
					continue
				if tile and rt.vis.explored_neighbours(c) > 0:
					border_tiles += 1            # ground under the moving fog border (requested), never props
				else:
					leaked += 1
					where = str(c)
	check(leaked == 0, "nothing of a deep-fog cell and no prop of any unexplored cell is drawn", "%d instances, e.g. %s" % [leaked, where])
	check(border_tiles > 0, "ground tiles are drawn under the fog border")
	var uncovered := 0
	for y in range(rt.vis.rect.position.y, rt.vis.rect.end.y):
		for x in range(rt.vis.rect.position.x, rt.vis.rect.end.x):
			var c := Vector2i(x, y)
			if not rt.vis.is_explored(c) and not rt.fog.covers(c):
				uncovered += 1
	check(uncovered == 0, "fog covers every unexplored cell", str(uncovered))
	for camp in g.camps.camps:
		check(g.camps.nodes[int(camp.id)].visible == rt.vis.is_explored(camp.cell), "camp drawn only when its cell is explored: %d" % camp.id)


func _mouse_checks(g) -> void:
	var cam: Camera3D = g.cam
	var vp: Vector2 = g.get_viewport().get_visible_rect().size
	var ok := 0
	var tried := 0
	var castle: Vector2i = g.map.castle
	for dy in range(-4, 5, 2):
		for dx in range(-6, 3, 2):
			var c: Vector2i = castle + Vector2i(dx, dy)
			if not g.in_map(c):
				continue
			var sp: Vector2 = cam.unproject_position(g.cell_world(c))
			if sp.x < 4 or sp.y < 4 or sp.x > vp.x * 0.7 or sp.y > vp.y - 4:
				continue
			tried += 1
			if g.mouse_cell_at(sp) == c:
				ok += 1
		await process_frame
	check(tried >= 6 and ok == tried, "mouse → cell mapping at this aspect", "%d/%d" % [ok, tried])
	# the real player path: a right-click pushed through the viewport (HUD world catcher → game.world_click)
	var rt = g.world_rt
	var fogged = null
	var cands := []
	for dy in range(-12, 13):
		for dx in range(-12, 13):
			var c: Vector2i = castle + Vector2i(dx, dy)
			if g.in_map(c) and not rt.vis.is_explored(c):
				var p: Vector2 = cam.unproject_position(g.cell_world(c))
				if p.x > 8 and p.y > 8 and p.x < vp.x * 0.65 and p.y < vp.y - 8:
					cands.append(c)
	for c in cands:                      # the point must reach the world, not a HUD button above it (wave row)
		var m := InputEventMouseMotion.new()
		m.position = cam.unproject_position(g.cell_world(c))
		m.global_position = m.position
		root.push_input(m, true)
		await process_frame
		if root.gui_get_hovered_control() == g.hud.world_input:
			fogged = c
			break
	if check(fogged != null, "a fogged cell is on screen for the click test"):
		g.selected_body = -1
		g.select_tower(null)
		var sp: Vector2 = cam.unproject_position(g.cell_world(fogged))
		for pressed in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_RIGHT
			b.pressed = pressed
			b.position = sp
			b.global_position = sp
			root.push_input(b, true)
			await process_frame
		check(Vector2i(rt.probe.target) == fogged, "right-click on the fog sends the scout wisp (real input path)", "target %s, clicked %s" % [rt.probe.target, fogged])
		rt.probe.target = rt.probe.pos


func _entry_checks(g, rt) -> void:
	var before := []
	for n in [1, 4, 10, 20]:
		before.append([rt.entry_cell(n), rt.entry_s(n)])
	check(rt.entry_s(1) > 0.0 and g.map.path.size() - 1 - rt.entry_s(1) <= 30, "wave 1 enters close to the castle", str(g.map.path.size() - 1 - rt.entry_s(1)))
	check(rt.entry_s(20) < rt.entry_s(1), "later stages enter further out")
	# explore a big disk around the whole route: entries must not move
	var copy = preload("res://scripts/world/visibility.gd").new()
	copy.setup(rt.vis.rect)
	copy.deserialize(rt.vis.serialize())
	for c in g.map.path:
		rt.vis.explore(c)
	var after := []
	for n in [1, 4, 10, 20]:
		after.append([rt.entry_cell(n), rt.entry_s(n)])
	check(before == after, "exploring never moves the enemy entries")
	rt.vis.deserialize(copy.serialize())       # back to the real exploration
	for _i in 8:
		rt.fog.process_fog(0.0)
		rt.game.wb.terrain.process_terrain()
	g.wb.buildable.clear()
	for c in g.wb.buildable_all:
		if rt.vis.is_explored(c) and g.tower_at_cell(c) == null:
			g.wb.buildable[c] = true


func _probe_checks(g, rt) -> void:
	var before: int = rt.vis.explored_count
	# fly across a river and a plateau if the map has them: target the first river cell, then a plateau
	var tgt: Vector2i = g.map.river[g.map.river.size() / 2] if not g.map.river.is_empty() else g.map.spawn
	rt.send_probe(tgt)
	await _shot("probe_sent")
	await _sim(g, 40.0)
	check(not rt.probe.moving(), "scout wisp arrives")
	check(rt.vis.is_explored(tgt), "wisp explores its target (over water)", str(tgt))
	check(rt.vis.explored_count > before, "wisp explores new cells", "%d → %d" % [before, rt.vis.explored_count])
	if not g.map.plateaus.is_empty():
		var r: Rect2i = g.map.plateaus[0].rect
		rt.send_probe(r.position)
		await _sim(g, 40.0)
		check(rt.vis.is_explored(r.position), "wisp explores a plateau")
	for _i in 12:
		rt.process(0.1, 0.0)
		await process_frame
	g.cam_rig.focus(g.cell_world(Vector2i(rt.probe.pos)), 22.0)
	g.cam_rig.snap_now()
	await _wait(0.4)
	await _shot("probe_explored")
	var cnt: int = rt.vis.explored_count
	var kept := true
	for i in 30:
		rt.process(0.1, 0.1)
		if rt.vis.explored_count < cnt:
			kept = false
	check(kept, "exploration is permanent")


func _target_checks(g, rt) -> void:
	var tower = build(g)
	if tower == null:
		return
	tower.set_rune(node("fire", 1))
	g.start_wave()
	g._spawn("normal")
	var e = g.enemies.back()
	# put the enemy right next to the tower but on an unexplored cell, then on an explored one
	var fogged = null
	var clear = null
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(0, -2)]:
		var c: Vector2i = tower.cell + d
		if clear == null and rt.vis.is_explored(c):
			clear = c
	# make a fogged neighbour artificially by testing the rule on an unexplored cell in range, if any
	for y in range(-3, 4):
		for x in range(-3, 4):
			var c: Vector2i = tower.cell + Vector2i(x, y)
			if fogged == null and rt.vis.has_cell(c) and not rt.vis.is_explored(c) and Vector2(x, y).length() <= tower.range_tiles():
				fogged = c
	if clear != null:
		e.global_position = g.cell_world(clear)
		check(tower.in_range().has(e), "tower targets an enemy on explored ground")
	if fogged != null:
		e.global_position = g.cell_world(fogged)
		check(not tower.in_range().has(e), "tower never targets an enemy under fog")
		rt.update_enemy(e)
		check(not e.visible, "enemy under fog is not drawn")
	else:
		check(not g.cell_visible(g.map.spawn), "fog rule exercised via the far route start")


func _save_checks(g, rt) -> void:
	g.wave_state = "build"
	for en in g.enemies:
		en.queue_free()
	g.enemies.clear()
	g.to_spawn.clear()
	var d: Dictionary = g.serialize()
	check(int(d.version) == g.SAVE_VERSION and d.world.kind == "large", "current save carries the world")
	var cnt: int = rt.vis.explored_count
	var path := write_fixture("world_save.json", JSON.stringify(d))
	var g2 = await fresh_game()
	if g2 == null:
		return
	var rd = g2.saves.read(path)
	check(rd != null, "v3 save reads back")
	if rd != null:
		g2._clear_run()
		g2.saves.restore(rd)
		check(g2.world_rt.vis.explored_count == cnt, "explored cells restored", "%d vs %d" % [g2.world_rt.vis.explored_count, cnt])
		var all_ok := true
		for c in g2.wb.buildable:
			if not g2.world_rt.vis.is_explored(c):
				all_ok = false
		check(all_ok, "restored buildable cells are explored")
	# corrupt exploration data is rejected
	var bad: Dictionary = d.duplicate(true)
	bad.world.explored.runs = [1, 2, 3]
	check(g2.saves.check(bad) != "", "corrupt exploration data is rejected")
	var bad2: Dictionary = d.duplicate(true)
	bad2.world.kind = "moon"
	check(g2.saves.check(bad2) != "", "unknown world kind is rejected")
	# a v2 save (no world block) is valid and belongs to the classic map
	var v2: Dictionary = d.duplicate(true)
	v2.erase("world")
	v2.version = 2
	check(g2.saves.check(v2) == "", "v2 save still loads (classic map)")
