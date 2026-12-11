extends SceneTree
## Camp kit v6 review (4 Dec): the nearest road camp standing, then destroyed (ruin pieces), in the game camera.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --audio-driver Dummy --path . --resolution 1920x1080 --script res://tools/camp_ruin_shot.gd -- --out DIR
var out := "res://tests/artifacts/camp_ruin_shot"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
	_run.call_deferred()
func _frames(n: int) -> void:
	for _i in n: await process_frame
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("SHOT ", name)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await _frames(20)
	g.intros.normal_enabled = false
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem: n.visible = false
	g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(Vector2(g.map.castle), 30.0), false)
	await _frames(20)
	var best := -1
	var bd := INF
	for id in g.camps.camps.size():
		var c: Dictionary = g.camps.camps[id]
		var cc = c.cell
		var cell: Vector2i = cc if cc is Vector2i else Vector2i(int(cc[0]), int(cc[1]))
		var d: float = Vector2(cell - g.map.castle).length()
		if g.cell_visible(cell) and d < bd:
			bd = d
			best = id
	var cc2 = g.camps.camps[best].cell
	var pos: Vector3 = g.cell_world(cc2 if cc2 is Vector2i else Vector2i(int(cc2[0]), int(cc2[1])))
	g.cam_rig.focus(pos, 12.0)
	g.cam_rig.snap_now()
	await _frames(60)
	await _shot("camp_standing")
	g.camps._destroy(best)
	await _frames(90)
	await _shot("camp_ruin")
	quit(0)
