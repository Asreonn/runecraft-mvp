extends SceneTree
## Loading screen review (4 Dec): opens the cover like the main menu does, loads the game, captures the cover and the
## first playable frame. Needs RC_FORCE_LOADING=1 (script runs normally skip the loading screen).
var out := "res://tests/artifacts/loading_shot"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
	_run.call_deferred()
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("SHOT ", name)
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var ls = load("res://ui/loading_screen.gd").open(self)
	for i in 3: await process_frame
	await _shot("cover")
	var t0 := Time.get_ticks_msec()
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	while is_instance_valid(root.get_node_or_null("LoadingScreen")) and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	print("COVER_MS ", Time.get_ticks_msec() - t0)
	for i in 10: await process_frame
	await _shot("after")
	quit(0)
