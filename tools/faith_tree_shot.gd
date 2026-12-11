extends SceneTree
## Faith tree captures (Claude 2026-12-08): the run v3 tree view (ui/faith_tree_view.gd) on a memory account with some
## faith and a few owned ranks — whole tree (default zoom) and a close-up with labels. For review / sending to the user.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tools/faith_tree_shot.gd -- DIR [--lang tr]
const FT = preload("res://scripts/meta/faith_tree.gd")
const RunV3 = preload("res://scripts/run_v3.gd")


func _initialize() -> void:
	_run.call_deferred()


func _shot(dir: String, name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "tests/artifacts/faith_tree"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + dir) if not dir.begins_with("/") else dir)
	var li := args.find("--lang")
	if li >= 0 and li + 1 < args.size(): preload("res://ui/i18n.gd").load_lang(args[li + 1])
	var acc = preload("res://scripts/meta/account.gd").memory()
	RunV3.earn_faith(acc, 900.0)
	for id in ["FIRE_K1", "FIRE_K1", "FIRE_K1", "ICE_K1", "CRAFT_L1", "EV_K1"]:
		FT.buy(acc, id)
	var v = preload("res://ui/faith_tree_view.gd").new()
	root.add_child(v)
	v.size = Vector2(1920, 1080)
	v.setup(acc)
	v.focus_half()
	for n: Dictionary in FT.nodes():                 # every non-rune node must resolve its icon
		var spec := str(n.get("icon", ""))
		if not spec.begins_with("rune:") and v._icon_tex(spec, Color.WHITE) == null: print("FAITH_ICON_MISSING ", n.id, " ", spec)
	await _shot(dir, "faith_tree_full")
	v._zoom = 0.62
	v._user_moved = true
	var n := FT.node("FIRE_K1")
	v._pan = Vector2(960, 540) - Vector2(n.pos[0], n.pos[1]) * v._zoom
	v.queue_redraw()
	await _shot(dir, "faith_tree_close")
	# v3 (2026-12-09): centre row, merchant + event root clusters, a tooltip, and the run lock
	for spot in [["ROOT", "faith_tree_centre"], ["MERCH_M2", "faith_tree_merchant"], ["EV_M2", "faith_tree_events"], ["TW_SPEC_M1", "faith_tree_towers"]]:
		var m := FT.node(str(spot[0]))
		v._pan = Vector2(960, 540) - Vector2(m.pos[0], m.pos[1]) * v._zoom
		v.queue_redraw()
		await _shot(dir, str(spot[1]))
	var t := FT.node("AXIS_TICK_E1")
	v._pan = Vector2(760, 440) - Vector2(t.pos[0], t.pos[1]) * v._zoom
	var tp := v._to_screen(Vector2(t.pos[0], t.pos[1]))
	v._hover = "AXIS_TICK_E1"
	v._show_tip("AXIS_TICK_E1", tp)
	v.queue_redraw()
	await _shot(dir, "faith_tree_tip")
	acc.data["active_run"] = {"run_id": "shot-run", "t": 0}
	v.refresh()
	v._show_tip("FIRE_K1", v._to_screen(Vector2(FT.node("FIRE_K1").pos[0], FT.node("FIRE_K1").pos[1])))
	await _shot(dir, "faith_tree_locked")
	quit(0)
