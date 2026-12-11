extends SceneTree
## Run v3 meta screens (Claude, 9 Dec 2026, user round 2): main menu with the keeper band, the account page with save
## slots, and the faith tree (keeper + reset band, rank beads, keystone back plates). Memory account with faith.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --audio-driver Dummy --resolution 1920x1080 --script res://tools/meta_v3_shots.gd -- DIR
const FT = preload("res://scripts/meta/faith_tree.gd")
const RunV3 = preload("res://scripts/run_v3.gd")
const Account = preload("res://scripts/meta/account.gd")

var dir := "tests/artifacts/meta_v3"


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func():
		print("SHOTS_TIMEOUT")
		quit(1))
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s/%s.png" % [dir, name]))
	print("SHOT ", name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: dir = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + dir))
	preload("res://scripts/game.gd").new_runs_v3 = true
	var acc = Account.memory()
	RunV3.earn_faith(acc, 2600.0)
	for id in ["FIRE_K1", "FIRE_K1", "FIRE_K1", "ICE_K1", "CRAFT_L1", "EV_K1"]:
		FT.buy(acc, id)
	acc.data.v3["maps_won"] = 4
	acc.data.v3["max_tier"] = 3
	Account._shared = acc
	var menu = preload("res://ui/meta_menu.gd").new()
	menu.autostart = false
	menu.lang_override = "tr"
	root.add_child(menu)
	await create_timer(0.6).timeout
	await _shot("01_menu")
	menu._show("account")
	await create_timer(0.3).timeout
	await _shot("02_account")
	menu._show("grace")
	await create_timer(0.3).timeout
	await _shot("03_tree")
	var v = menu._spec_view
	v._zoom = 0.62
	v._user_moved = true
	var n := FT.node("FIRE_K1")
	v._pan = Vector2(960, 560) - Vector2(n.pos[0], n.pos[1]) * v._zoom
	v.queue_redraw()
	await _shot("04_tree_zoom")
	var sp: Vector2 = v._to_screen(Vector2(n.pos[0], n.pos[1]))
	v._hover = "FIRE_K1"
	v._show_tip("FIRE_K1", sp)
	await _shot("05_tree_tip")
	# keystones up close
	for k in FT.nodes():
		if str(k.kind) == "keystone":
			v._zoom = 1.0
			v._pan = Vector2(960, 560) - Vector2(k.pos[0], k.pos[1]) * v._zoom
			v._hover = ""
			v._tip_box.visible = false
			v.queue_redraw()
			await _shot("06_keystone")
			break
	quit(0)
