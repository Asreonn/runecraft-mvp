extends RefCounted
## VN3 (user 2026-11-19): an autosave after every cleared wave, keeping the newest `settings.autosave_keep` (default 5)
## files in user://autosave; 0 turns it off; the manual save is never touched; a lost run writes a run record.
const SaveSystem := preload("res://scripts/save_system.gd")
const T := preload("res://ui/i18n.gd")


func _files() -> Array:
	var out: Array = []
	if DirAccess.dir_exists_absolute(SaveSystem.AUTOSAVE_DIR):
		for f in DirAccess.get_files_at(SaveSystem.AUTOSAVE_DIR):
			if f.ends_with(".json"): out.append(f)
	out.sort()
	return out


func _find_text(root: Node, text: String, type: String) -> Control:
	if type == "Button" and root is Button and (root as Button).text == text:
		return root
	if type == "Label" and root is Label and (root as Label).text == text:
		return root
	for child in root.get_children():
		var found := _find_text(child, text, type)
		if found != null:
			return found
	return null


func run(g, t) -> void:
	g = await t.fresh_game()
	for f in _files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSystem.AUTOSAVE_DIR + "/" + f))
	var manual_before := FileAccess.file_exists(g.SAVE_PATH)
	var manual_time := FileAccess.get_modified_time(g.SAVE_PATH) if manual_before else 0
	t.check(not g.saves.autosave(), "script runs (tests, bots) never autosave on their own")
	g.settings.erase("autosave_keep")
	t.check(g.settings.get("autosave_keep", 5) == 5, "autosave default remains five when the setting is absent")
	g.settings["autosave_keep"] = 5
	for w in range(1, 8):
		g.wave = w
		t.check(g.saves.autosave(true), "autosave after wave %d" % w)
	var files := _files()
	t.check(files.size() == 5, "only the newest five autosaves are kept", str(files))
	t.check(files.has("map1_wave007.json") and files.has("map1_wave003.json") and not files.has("map1_wave002.json"), "the oldest ones are dropped", str(files))
	t.check(g.saves.read(SaveSystem.AUTOSAVE_DIR + "/map1_wave007.json") != null, "an autosave is a valid, loadable save")
	t.check(FileAccess.file_exists(g.SAVE_PATH) == manual_before and (not manual_before or FileAccess.get_modified_time(g.SAVE_PATH) == manual_time), "the manual save is untouched")
	g.settings["autosave_keep"] = 0
	g.wave = 8
	t.check(not g.saves.autosave(true) and not _files().has("map1_wave008.json"), "autosave_keep 0 turns it off")
	for f in _files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSystem.AUTOSAVE_DIR + "/" + f))
	g.settings["autosave_keep"] = 10
	for w in range(1, 11):
		g.wave = w
		t.check(g.saves.autosave(true), "ten-row menu setup writes autosave wave %d" % w)
	g.hud.open_menu()
	for _frame in 4:
		await t.process_frame
	var modal: Control = g.hud.menu_modal
	var scroll: ScrollContainer = modal.get_child(0)
	var mbar: VScrollBar = scroll.get_v_scroll_bar()
	t.check(mbar.max_value <= mbar.page + 0.5, "ten autosave rows fit the menu without vertical scrolling", "max %.1f page %.1f" % [mbar.max_value, mbar.page])
	var quit := _find_text(g.hud.pages.menu, T.t("quit"), "Button")
	var controls_help := _find_text(g.hud.pages.menu, T.t("controls_help"), "Label")
	t.check(quit != null and modal.get_global_rect().encloses(quit.get_global_rect()), "quit button stays inside the ten-row menu modal")
	t.check(controls_help != null and modal.get_global_rect().encloses(controls_help.get_global_rect()), "controls help stays inside the ten-row menu modal")
	var row_buttons := 0
	for child in g.hud.autosave_box.get_children():
		if child is Button:
			row_buttons += 1
	t.check(row_buttons == 10, "autosave list contains ten load buttons", str(row_buttons))
	g.hud.close_menu()
	t.check(not g.hud.menu_open and not modal.visible, "the ten-row menu closes normally")
	for f in _files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSystem.AUTOSAVE_DIR + "/" + f))
	g.settings["autosave_keep"] = 5
	t.check(g.saves.write_run_record("user://test_last_run.json"), "a run record can be written")
	var rec = JSON.parse_string(FileAccess.get_file_as_string("user://test_last_run.json"))
	t.check(rec is Dictionary and rec.get("record", {}).get("kind") == "run_record" and rec.record.builds is Array, "the run record carries the builds and the ledger")
	for f in _files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSystem.AUTOSAVE_DIR + "/" + f))
	t.finish()
