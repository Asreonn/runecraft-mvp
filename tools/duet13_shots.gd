extends SceneTree
## Duet 13 Dec wiring captures (Claude): the v3 loading screen v2 with a bar part-way. Faith tree: tools/faith_tree_shot.gd.
##   RC_FORCE_LOADING=1 gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tools/duet13_shots.gd -- DIR

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ProjectSettings.globalize_path("res://tests/artifacts/duet13_shots") if args.is_empty() else str(args[0])
	DirAccess.make_dir_recursive_absolute(out)
	var tr := preload("res://scripts/run_v3.gd")
	var ls = preload("res://ui/v3_transition.gd").open_root(self, 2, {}, tr.biome_def("glacier"))
	for i in 20:
		await process_frame
	if ls != null:
		ls.set_progress(0.62, preload("res://ui/i18n.gd").t("v3_loading_stage_build"))
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("loading_v2.png"))
	print("duet13_shots: saved ", out)
	quit()
