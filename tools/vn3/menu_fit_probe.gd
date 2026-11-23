extends SceneTree
## Menu modal geometry probe (round 2, review #4): opens the real menu in a real headless run and dumps the
## modal rect, its content minimum, the scroll bar values and the ui rect, so the "hugs its content, centred,
## nothing hidden" contract can be checked outside the GPU suite.
##   tools/godot_sim_slot.sh godot --headless --path . --script res://tools/vn3/menu_fit_probe.gd -- --json PATH

var out := "tests/artifacts/vn3_polish/menu_fit_probe.json"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		if a[i] == "--json": out = a[i + 1]
	_run.call_deferred()


func _frames(n: int) -> void:
	for _f in n:
		await process_frame


func _run() -> void:
	var scene: Node = load("res://main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(5)
	var g = scene
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	# Restore what the probe touches: open_menu can persist the whole settings dict (panel collapse
	# persists), and a leaked keep once broke the next suite's default-5 checks.
	var keep_before: int = int(g.settings.get("autosave_keep", 5))
	var records: Array = []
	for keep in [0, 5, 10]:
		g.settings["autosave_keep"] = keep
		for w in range(1, keep + 1):
			g.wave = w
			g.saves.autosave(true)
		g.hud.open_menu()
		await _frames(4)
		var scroll: ScrollContainer = g.hud.menu_modal.get_child(0)
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		records.append({"keep": keep, "ui_rect": [g.hud.ui_rect().size.x, g.hud.ui_rect().size.y],
			"modal": [g.hud.menu_modal.position.x, g.hud.menu_modal.position.y, g.hud.menu_modal.size.x, g.hud.menu_modal.size.y],
			"content_min": [g.hud.pages.menu.get_combined_minimum_size().x, g.hud.pages.menu.get_combined_minimum_size().y],
			"scroll": {"max": bar.max_value, "page": bar.page, "visible": bar.visible},
			"rows": g.hud.autosave_box.get_children().filter(func(c): return c is Button).size(),
			"modal_rect": [g.hud.menu_modal.get_global_rect().position.x, g.hud.menu_modal.get_global_rect().position.y,
				g.hud.menu_modal.get_global_rect().size.x, g.hud.menu_modal.get_global_rect().size.y]})
		print("MENU_PROBE keep=%d modal=%s ui=%s scroll=%s/%s" % [keep, str(records.back().modal), str(records.back().ui_rect), str(bar.max_value), str(bar.page)])
		g.hud.close_menu()
		await _frames(2)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(records, "\t"))
	f.close()
	# leave the shared XDG autosave dir as we found it (the suites read it too)
	if DirAccess.dir_exists_absolute("user://autosave"):
		for file in DirAccess.get_files_at("user://autosave"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://autosave/" + str(file)))
	g.apply_setting("autosave_keep", keep_before)     # and the settings file too
	quit(0)
