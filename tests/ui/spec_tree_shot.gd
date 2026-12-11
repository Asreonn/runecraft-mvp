extends SceneTree
## Skill trees v3 review capture (ST3, Claude 2026-11-23): the one-composition tree page (Specialization up, Grace down)
## with a partly progressed account: level from settled kills, some Grace unlocks, a crit build with a keystone.
## Shots: fitted view, the Specialization half with a selected keystone card, the Grace half with a selected node.
##   gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tests/ui/spec_tree_shot.gd -- --out DIR [--lang tr|en]

const Account := preload("res://scripts/meta/account.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")
const Prog := preload("res://scripts/meta/progression.gd")


func _init() -> void:
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(path)


func _run() -> void:
	var out := "tests/artifacts/spec_tree"
	var lang := "tr"
	var a := OS.get_cmdline_user_args()
	for i in a.size():
		if a[i] == "--out" and i + 1 < a.size(): out = a[i + 1]
		if a[i] == "--lang" and i + 1 < a.size(): lang = a[i + 1]
	DirAccess.make_dir_recursive_absolute(out)
	var acc = Account.memory()
	acc.earn("shot", 34, "test")
	Prog.settle(acc, "shot-run", 9000, "lost")
	for id in ["GR_poison", "GR_stone", "GT_piercer", "GA_first", "GA_slot3", "GF_targeting", "GM_gambler", "GR_meteor"]:
		STree.grace_purchase(acc, id)
	for id in ["SC1", "SC2", "SC3", "SC4", "SC5", "SC8", "ST1", "ST2", "SD1", "SD2", "SD3"]:
		STree.allocate(acc, "", id)
	Account._shared = acc
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	Menu.lang_override = lang
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	root.add_child(menu)
	for f in 10: await process_frame
	menu._show("spec")
	for f in 6: await process_frame
	var tv = menu._spec_view
	tv.fit_view()
	for f in 6: await process_frame
	await _shot(out + "/trees_fit_%s.png" % lang)
	tv.focus_half("spec")
	tv._select("s:SC8")
	for f in 6: await process_frame
	await _shot(out + "/trees_spec_%s.png" % lang)
	tv._select("s:SC9")
	for f in 4: await process_frame
	await _shot(out + "/trees_spec_conflict_%s.png" % lang)
	tv.set_zoom(0.85, tv._to_screen(tv._pos["s:SC4"]))
	tv.pan += tv.web_canvas.size * 0.5 - tv._to_screen(tv._pos["s:SC4"])     # V5: centre the crit region
	tv._select("s:SC6")
	for f in 4: await process_frame
	await _shot(out + "/trees_spec_zoom_%s.png" % lang)
	tv.focus_half("grace")
	tv._select("g:GR_wind")
	for f in 6: await process_frame
	await _shot(out + "/trees_grace_%s.png" % lang)
	print("tree shots in ", out)
	quit(0)
