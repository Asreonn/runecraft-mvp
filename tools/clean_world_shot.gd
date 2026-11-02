extends SceneTree
## A HUD-free 1920x1080 world frame (towers, enemies on the road) used as the backdrop of the Penpot screen
## mock-ups (TODO AG11, page "05 Screens").
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tools/clean_world_shot.gd -- --out DIR

var out := "tests/artifacts/clean_world"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size():
			out = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	g.stones = 999
	# two towers beside the road near the castle, one with a rune
	var built := 0
	var cells: Array = g.wb.buildable.keys().filter(func(c): return g.cell_visible(c))
	var castle: Vector2i = g.map.path.back() if g.map.path.size() > 0 else Vector2i.ZERO
	var road: Array = g.map.path.slice(maxi(0, g.map.path.size() - 14), g.map.path.size() - 3)
	cells.sort_custom(func(a, b): return _road_dist(a, road) < _road_dist(b, road))
	for cell in cells:
		if built < 3 and g.try_build(cell):
			built += 1
			if built == 1:
				g.towers.back().set_rune(g.rl.parse("fire3"))
	g.start_wave()
	for _i in 420:
		await process_frame
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/world.png" % out)
	print("CLEAN_WORLD_SHOT built=%d" % built)
	quit(0)


func _road_dist(c: Vector2i, road: Array) -> float:
	var best := 1e9
	for r in road:
		best = minf(best, Vector2(c - r).length())
	return best
