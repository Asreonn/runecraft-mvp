extends SceneTree
## Review frames of the out-of-game menus (main menu home / account / trees / settings) and the in-game pause menu
## + settings, for the 6 Dec menu/settings layout overhaul.
##   XDG_DATA_HOME=$PWD/tests/artifacts/xdg-menu gamescope --backend headless -w 1920 -h 1080 -- \
##     godot --audio-driver Dummy --path . --resolution 1920x1080 --script res://tools/menu_shots.gd -- --out DIR --lang tr

var out := "res://tests/artifacts/menu_shots"
var lang := "tr"
var only_menu := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
		if a[i] == "--lang" and i + 1 < a.size(): lang = a[i + 1]
		if a[i] == "--menu-only": only_menu = true
	_run.call_deferred()


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _shot(name: String) -> void:
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, name, lang])
	print("SHOT ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	Menu.lang_override = lang
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	root.add_child(menu)
	await _wait(0.5)
	await _shot("menu_home")
	for page in ["account", "grace"]:
		menu._show(page)
		await _shot("menu_" + page)
	for node in ["g:GT_prism", "g:GR_D2", "g:GF_targeting"]:
		menu._spec_view._select(node)
		await _shot("tree_" + node.substr(2))
	menu._show("home")
	menu._open_settings()
	await _shot("menu_settings")
	if menu.has_method("settings_tab"):
		for tab in menu.settings_tabs():
			menu.settings_tab(tab)
			await _shot("menu_settings_" + tab)
	menu._close_settings()
	if menu.has_method("_confirm_quit"):
		menu._confirm_quit()
		await _shot("menu_quit_confirm")
	menu.queue_free()
	Menu.autostart = true
	Menu.lang_override = ""
	await _wait(0.2)
	if only_menu:
		quit(0)
		return
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await _wait(1.5)
	if g.intros != null:
		g.intros.cancel_all()
	g.hud.open_menu()
	await _shot("game_pause")
	g.hud.show_settings(true)
	await _shot("game_settings")
	quit(0)
