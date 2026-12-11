extends SceneTree
## One review frame per 4 Dec playtest fix, in the real game with the HUD: structure intro panels over discovered
## structures, baked shadows of structures/camps, the front badge over a revealed camp, stacked boss rows.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/playtest_fix_shot.gd -- --out DIR

var out := "res://tests/artifacts/playtest_fix_shot"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("SHOT ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await _frames(20)
	g.intros.normal_enabled = true
	g.settings["introductions"] = true
	# reveal a wide disc around the castle: structures get their world panels, camps become visible
	var cells = g.world_rt.vis.reveal_disk(Vector2(g.map.castle), 22.0)
	g.world_rt._on_revealed(cells, false)
	await _frames(40)
	var tags: Array = g.intros.tags.values()
	print("TAGS ", g.intros.tags.keys())
	if not tags.is_empty():
		g.cam_rig.focus((tags[0] as Control).world_pos, 24.0)
		g.cam_rig.snap_now()
		await _frames(30)
		await _shot("structure_tag")
	# camps + badge + shadows
	var camp_id := -1
	for id in g.camps.camps.size():
		var c: Dictionary = g.camps.camps[id]
		if c.has("cell") and g.cell_visible(c.cell if c.cell is Vector2i else Vector2i(int(c.cell[0]), int(c.cell[1]))):
			camp_id = id
			break
	print("CAMP ", camp_id)
	var roads: Array = g.camps.front_roads(g.wave + 1) if g.camps.has_method("front_roads") else []
	var markers = g.get_node_or_null("FrontMarkers")
	if markers != null:
		markers.show_roads(roads, g.wave + 1)
	await _frames(30)
	if camp_id >= 0:
		var cc = g.camps.camps[camp_id].cell
		g.cam_rig.focus(g.cell_world(cc if cc is Vector2i else Vector2i(int(cc[0]), int(cc[1]))), 24.0)
		g.cam_rig.snap_now()
		await _frames(60)
		await _shot("camp_badge_shadows")
	# several bosses (no boss intro over the HUD for this frame)
	g.intros.cancel_all()
	g.intros.normal_enabled = false
	g._spawn("boss")
	g._spawn("boss")
	await _frames(10)
	g.hud.status.update_boss(0.1)
	await _frames(5)
	await _shot("boss_rows")
	quit(0)
