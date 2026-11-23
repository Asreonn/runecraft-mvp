extends SceneTree
## Captures the main menu (ui/meta_menu.tscn) with a demo memory account, for review.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
##     --script res://tools/meta/menu_shot.gd -- --out tests/artifacts/meta_menu --lang tr

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := "res://tests/artifacts/meta_menu"
	var lang := "tr"
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size(): out = args[i + 1]
		if args[i] == "--lang" and i + 1 < args.size(): lang = args[i + 1]
	var dir := ProjectSettings.globalize_path(out) if out.begins_with("res://") else out
	DirAccess.make_dir_recursive_absolute(dir)
	var Account = load("res://scripts/meta/account.gd")
	var a = Account.shared()                 # memory in --script runs
	a.earn("demo:1", 1, "camp_boss")
	a.earn("demo:2", 1, "poi_runestone")
	a.earn("demo:3", 2, "camp_boss")
	a.stat_add("families_used_in_combat", ["fire", "ice", "poison"])
	a.stat_add("bodies_used_in_combat", ["hunter", "piercer"])
	a.stat_count("camp_bosses_defeated", 4)
	a.create_profile()
	var T = load("res://ui/i18n.gd")
	T.load_lang(lang)
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	Menu.lang_override = lang
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	root.add_child(menu)
	for i in 8:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(dir.path_join("menu_%s.png" % lang))
	print("saved ", dir.path_join("menu_%s.png" % lang))
	quit(0)
