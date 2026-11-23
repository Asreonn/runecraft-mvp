extends SceneTree
## Map composition shots (TODO BE, G01–G16): the generated world without HUD, at three zooms, for before/after
## comparisons of decor layout, paths, ground tones and the fog border.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/map_overview_shot.gd -- --out DIR [--seed N] [--reveal all|start]
## `--seed` is read by the game itself (game.gd command line). `--reveal all` opens the whole map (layout); `start` keeps the game's opening fog (fog border).
## Output: DIR/<seed>_far.png, _mid.png, _near.png.

var out := "tests/artifacts/map_overview"
var seed_value := 7
var reveal := "all"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if i + 1 >= a.size(): break
		match a[i]:
			"--out": out = a[i + 1]
			"--seed": seed_value = int(a[i + 1])
			"--reveal": reveal = a[i + 1]
	_run.call_deferred()


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	var g = scene
	DirAccess.make_dir_recursive_absolute(out)
	var size: Vector2i = g.map.size
	var centre := Vector2(size) * 0.5
	if reveal == "all":
		g.world_rt._on_revealed(g.world_rt.vis.reveal_disk(centre, size.length()))
	for _i in 30:
		await process_frame
	g.hud.visible = false
	for n in g.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	var castle: Vector2i = g.map.castle
	var route: Array = g.map.path
	var mid: Vector2i = route[route.size() / 2]
	var shots := {
		"far": [Vector3(centre.x * 2.0, 0.0, -centre.y * 2.0), 150.0] if reveal == "all" else [g.cell_world(castle), 70.0],
		"mid": [g.cell_world(mid) if reveal == "all" else g.cell_world(castle), 56.0],
		"near": [g.cell_world(route[maxi(0, route.size() - 8)]), 26.0],
	}
	for key in shots:
		g.cam_rig.focus(shots[key][0], shots[key][1])
		g.cam_rig.snap_now()
		for _i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%d_%s.png" % [out, seed_value, key])
	print("MAP_OVERVIEW_SHOT seed=%d map_seed=%d size=%s" % [seed_value, int(g.seed_value), size])
	quit(0)
