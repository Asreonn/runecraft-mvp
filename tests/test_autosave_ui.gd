extends RefCounted
## Autosave settings persistence, chronological load rows and actual row-click restore in the existing pause menu.
## tests/run.sh isolates user:// under tests/artifacts; preserve any settings / snapshots left by other tests.

const SaveSystem := preload("res://scripts/save_system.gd")
const T := preload("res://ui/i18n.gd")
const RU := preload("res://ui/rune_ui.gd")


func _write(path: String, contents: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(contents)
	file.close()


func _stamp(path: String, stamp: int) -> int:
	return OS.execute("python3", PackedStringArray(["-c", "import os,sys; t=int(sys.argv[2]); os.utime(sys.argv[1], (t,t))",
		ProjectSettings.globalize_path(path), str(stamp)]))


func _clear_files() -> void:
	for file in DirAccess.get_files_at(SaveSystem.AUTOSAVE_DIR):
		DirAccess.remove_absolute(SaveSystem.AUTOSAVE_DIR.path_join(file))


func run(g: Node, t: SceneTree) -> void:
	var old_lang: String = T.lang
	var settings_existed: bool = FileAccess.file_exists(g.SETTINGS_PATH)
	var settings_before: PackedByteArray = FileAccess.get_file_as_bytes(g.SETTINGS_PATH) if settings_existed else PackedByteArray()
	var manual_existed: bool = FileAccess.file_exists(g.SAVE_PATH)
	var manual_before: PackedByteArray = FileAccess.get_file_as_bytes(g.SAVE_PATH) if manual_existed else PackedByteArray()
	var previous_files: Dictionary = {}
	DirAccess.make_dir_recursive_absolute(SaveSystem.AUTOSAVE_DIR)
	for file in DirAccess.get_files_at(SaveSystem.AUTOSAVE_DIR):
		var path: String = SaveSystem.AUTOSAVE_DIR.path_join(file)
		previous_files[file] = {"bytes": FileAccess.get_file_as_bytes(path), "time": FileAccess.get_modified_time(path)}
	_clear_files()

	g.hud.open_menu()
	g.hud.show_settings(true)
	g.hud.settings_modal.select_tab("data")
	var selector: OptionButton = g.hud.settings_modal.find_child("Set_autosave_keep", true, false) as OptionButton
	if t.check(selector != null, "autosave selector exists in Settings"):
		var choices: Array = []
		for i in selector.item_count:
			choices.append(selector.get_item_metadata(i))
		t.check(choices == [0, 3, 5, 10], "Settings offers exactly Off / 3 / 5 / 10", str(choices))
		for i in selector.item_count:
			selector.select(i)
			selector.item_selected.emit(i)
			var expected: int = int(choices[i])
			var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(g.SETTINGS_PATH))
			t.check(saved is Dictionary and int(saved.autosave_keep) == expected, "selection %d is written to settings" % expected)
			g.settings.autosave_keep = -1
			g._load_settings()
			t.check(int(g.settings.autosave_keep) == expected, "selection %d survives settings reload" % expected)
	g = await t.fresh_game()
	t.check(int(g.settings.autosave_keep) == 10, "autosave count survives a new game instance")
	g.hud.open_menu()
	g.hud.show_settings(true)
	g.hud.settings_modal.select_tab("data")
	selector = g.hud.settings_modal.find_child("Set_autosave_keep", true, false) as OptionButton
	t.check(selector != null and int(selector.get_selected_metadata()) == 10, "reopened Settings shows the persisted choice")
	g.hud.close_menu()

	g.hud.open_menu()
	t.check(not g.hud.autosave_box.visible, "empty load list is hidden")
	g.hud.close_menu()
	var paths: Array[String] = []
	for wave in [2, 4, 6]:
		g.wave = wave
		g.mana = 120.0 + wave
		var path: String = "%s/map1_wave%03d.json" % [SaveSystem.AUTOSAVE_DIR, wave]
		paths.append(path)
		t.check(g.saves.autosave(true), "create load fixture for cleared wave %d" % wave)
	# A lower wave may be the most recently played save; filesystem time, not wave number, owns chronology.
	t.check(_stamp(paths[0], 1800000300) == 0 and _stamp(paths[1], 1800000100) == 0 and _stamp(paths[2], 1800000200) == 0,
		"fixture timestamps are deterministic")
	var entries: Array[Dictionary] = SaveSystem.autosave_entries()
	t.check(entries.map(func(e: Dictionary) -> String: return e.path) == [paths[0], paths[2], paths[1]], "list sorts newest time first, even after replaying an older wave")

	# Same-second saves at a map transition need numeric ordering; migration backups must never become load rows.
	var map9: String = SaveSystem.AUTOSAVE_DIR.path_join("map9_wave030.json")
	var map10: String = SaveSystem.AUTOSAVE_DIR.path_join("map10_wave001.json")
	_write(map9, FileAccess.get_file_as_bytes(paths[0]))
	_write(map10, FileAccess.get_file_as_bytes(paths[0]))
	t.check(_stamp(map9, 1800000300) == 0 and _stamp(map10, 1800000300) == 0, "map-transition fixtures share a timestamp")
	var backup: String = paths[0] + ".pre_v13.json"
	_write(backup, FileAccess.get_file_as_bytes(paths[0]))
	_write(paths[0] + ".tmp", "incomplete".to_utf8_buffer())
	_write(SaveSystem.AUTOSAVE_DIR.path_join("unrelated.json"), "{}".to_utf8_buffer())
	entries = SaveSystem.autosave_entries()
	t.check(entries.size() == 5 and entries[0].path == map10 and entries[1].path == map9, "numeric map order breaks timestamp ties; backup/tmp/unrelated files are excluded")
	DirAccess.remove_absolute(map9)
	DirAccess.remove_absolute(map10)

	for lang in ["en", "tr"]:
		T.load_lang(lang)
		g.hud.open_menu()
		await t.process_frame
		await t.process_frame
		var list: VBoxContainer = g.hud.autosave_box
		t.check(list.visible and list.get_child_count() == 4, "%s menu lists each autosave once" % lang)
		var first: Button = list.get_child(1) as Button
		var local_unix: int = 1800000300 + int(Time.get_time_zone_from_system().bias) * 60
		var expected_time: String = Time.get_datetime_string_from_unix_time(local_unix, true).left(16)
		t.check(first.text == T.t("menu_autosave_row", {"m": 1, "w": 2, "time": expected_time}), "%s load row shows map, wave and local time without a subtitle" % lang, first.text)
		t.check(first.get_meta("save_path") == paths[0], "%s first row points at the newest snapshot" % lang)
		g.hud.pages_ui.refresh_autosaves()
		t.check(list.get_child_count() == 4, "%s refreshing the list does not duplicate rows" % lang)
		g.hud.close_menu()

	# Click a middle row, not only the newest one: it must restore that exact snapshot, not the manual save.
	g.hud.open_menu()
	var chosen: Button = g.hud.autosave_box.get_child(2) as Button
	g.wave = 20
	g.mana = 999.0
	chosen.pressed.emit()
	t.check(g.wave == 6 and is_equal_approx(g.mana, 126.0) and g.wave_state == "build", "clicking a row restores that snapshot's wave and resources")
	t.check(not g.hud.menu_open and not g._pause_owners.has("menu"), "successful load closes the menu and releases its pause")
	t.check(FileAccess.file_exists(g.SAVE_PATH) == manual_existed and (not manual_existed or FileAccess.get_file_as_bytes(g.SAVE_PATH) == manual_before), "loading an autosave leaves the manual save untouched")

	# A file can disappear or become corrupt after the list was displayed. Failure must keep the modal/pause.
	g.hud.open_menu()
	chosen = g.hud.autosave_box.get_child(1) as Button
	_write(paths[0], "{broken".to_utf8_buffer())
	var before: Dictionary = t.snapshot(g)
	chosen.pressed.emit()
	t.check(g.hud.menu_open and g._pause_owners.has("menu") and t.snapshot(g) == before, "failed row load keeps the menu paused and preserves the run")
	g.hud.close_menu()

	# Retention uses the same ordering/filter: backups survive trimming, and Off preserves existing snapshots.
	g.settings.autosave_keep = 3
	g.wave = 8
	t.check(g.saves.autosave(true) and SaveSystem.autosave_entries().size() == 3, "retention trims to the selected three snapshots")
	t.check(FileAccess.file_exists(backup), "retention never removes a migration backup")
	g.settings.autosave_keep = 0
	g.wave = 9
	t.check(not g.saves.autosave(true) and SaveSystem.autosave_entries().size() == 3, "Off stops new autosaves and retains the existing load list")

	# The largest supported list and expanded Settings must stay inside the viewport; overflowing rows scroll.
	_clear_files()
	g.settings.autosave_keep = 10
	for wave in range(1, 11):
		g.wave = wave
		t.check(g.saves.autosave(true), "create maximum-list fixture %d" % wave)
	t.check(SaveSystem.autosave_entries().size() == 10, "all ten configured snapshots are retained")
	var original_size: Vector2i = t.root.size
	var original_scale_size: Vector2i = t.root.content_scale_size
	var original_motion: bool = RU.reduced_motion
	RU.reduced_motion = true
	for viewport in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.content_scale_size = viewport
		t.root.size = viewport
		for lang in ["en", "tr"]:
			T.load_lang(lang)
			g.hud.open_menu()
			await t.process_frame
			await t.process_frame
			g.hud._layout_menu()
			await t.process_frame
			var modal_rect: Rect2 = g.hud.menu_modal.get_global_rect()
			t.check(g.hud.ui_rect().encloses(modal_rect), "%s ten rows fit %s" % [lang, str(viewport)], str(modal_rect))
			var scroll: ScrollContainer = g.hud.menu_modal.get_child(0) as ScrollContainer
			var last: Control = g.hud.pages.menu.get_child(g.hud.pages.menu.get_child_count() - 1) as Control
			scroll.ensure_control_visible(last)
			await t.process_frame
			t.check(scroll.get_global_rect().intersects(last.get_global_rect()), "%s Quit stays reachable by scrolling at %s" % [lang, str(viewport)])
			g.hud.close_menu()
	t.root.size = original_size
	t.root.content_scale_size = original_scale_size
	RU.reduced_motion = original_motion

	for lang in ["en", "tr"]:
		var locale: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/locale/%s.json" % lang))
		for key in ["set_autosave", "autosave_off", "menu_autosave", "menu_autosave_row"]:
			t.check(locale.ui.has(key) and not str(locale.ui[key]).is_empty(), "%s has autosave text %s" % [lang, key])
		for token in ["{m}", "{w}", "{time}"]:
			t.check(str(locale.ui.menu_autosave_row).contains(token), "%s row translates placeholder %s" % [lang, token])

	_clear_files()
	for file in previous_files:
		var path: String = SaveSystem.AUTOSAVE_DIR.path_join(file)
		_write(path, previous_files[file].bytes)
		_stamp(path, int(previous_files[file].time))
	if settings_existed:
		_write(g.SETTINGS_PATH, settings_before)
	else:
		DirAccess.remove_absolute(g.SETTINGS_PATH)
	T.load_lang(old_lang if old_lang != "" else "en")    # the suite's language, not the shared settings file
	t.finish()
