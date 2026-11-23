extends SceneTree
## In-game review of the placed structures (VN3): a real new run (layout v2), everything revealed, the camera on each
## POI structure, each enemy camp and each merchant stall in turn; HUD hidden.
##   gamescope --backend headless -w 1600 -h 900 -- godot --path . --resolution 1600x900 --script res://tools/poi_game_shot.gd -- --out DIR [--seed N]

var out := "tests/artifacts/poi_game_shot"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		if a[i] == "--out": out = a[i + 1]
	_run.call_deferred()


func _shot(g, at: Vector3, name: String, zoom := 5.0) -> void:
	g.cam_rig.focus(at, zoom)
	for _f in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("POI_GAME %s" % name)


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem: n.visible = false
	if g.world_rt != null:
		var cells: Array[Vector2i] = []
		var r: Rect2i = g.world_rt.rect()
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if g.world_rt.vis.explore(Vector2i(x, y)): cells.append(Vector2i(x, y))
		g.world_rt._on_revealed(cells)
	for _f in 10:
		await process_frame
	g.structures.dressing.refresh()
	var k := 0
	for id in g.structures.dressing.holders:
		var h: Node3D = g.structures.dressing.holders[id]
		await _shot(g, h.global_position, "poi_%d_%s" % [k, g.structures.dressing._pois[id].kind])
		k += 1
	for i in mini(2, g.camps.nodes.size()):
		g.camps.nodes[i].visible = true
		await _shot(g, g.camps.nodes[i].global_position, "camp_%d" % i, 6.5)
	quit(0)
