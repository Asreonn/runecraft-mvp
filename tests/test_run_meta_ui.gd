extends RefCounted
## User 2026-11-24: run XP / HRP visible during the run with a centre beat on a level-up or HRP gain; a Settings
## button on the main menu; Continue unusable once the run ended (castle fell / run ended / replaced).

const Prog := preload("res://scripts/meta/progression.gd")


func run(g, t) -> void:
	t.context = "run_meta/strip"
	g = await t.fresh_game(true)
	var rm = g.hud.run_meta
	t.check(rm.plaque != null and rm.beat != null, "the run strip and the centre beat exist in the HUD")
	if g.get("account") == null or g.get("campaign") == null:
		t.finish(); return
	rm.refresh(true)
	t.check(rm.plaque.visible, "a normal run shows the strip")
	var p0: Dictionary = rm.progress()
	var info: Dictionary = p0.info
	var kills0 := int(g.campaign.run.get("kills", 0))
	g.campaign.run["kills"] = kills0 + 3
	rm.refresh(false)
	var p1: Dictionary = rm.progress()
	t.check(int(p1.pending) == int(p0.pending) + 3 and rm.xp_lbl.text.contains(str(int(p1.pending))), "every kill shows as XP during the run (+%d)" % int(p1.pending))
	var need: int = int(info.need) - int(info.into)
	g.campaign.run["kills"] = int(g.campaign.run.kills) + need
	rm.refresh(false)
	t.check(int(rm.progress().info.level) > int(info.level) and not rm._queue.is_empty(), "crossing a level queues the centre beat")
	rm.step(0.01)
	t.check(rm.beat.visible and rm.beat_title.text != "", "the centre beat plays: " + rm.beat_title.text)
	rm._shown_hrp = int(rm.progress().hrp) - 2
	rm.refresh(false)
	t.check(rm._queue.any(func(b): return str(b.title).contains("2")), "a new HRP grant queues its own beat")
	g.campaign.run["kills"] = kills0

	t.context = "run_meta/menu"
	var Menu = load("res://ui/meta_menu.gd")
	Menu.autostart = false
	var menu = load("res://ui/meta_menu.tscn").instantiate()
	t.root.add_child(menu)
	t.check(menu._nav_btns.has("settings"), "the main menu has a Settings button")
	menu._open_settings()
	t.check(menu._settings_modal != null and menu._settings_modal.find_child("SettingsClose", true, false) != null
		and menu._settings_modal.find_child("Set_lang", true, false) != null, "Settings opens with the same settings as in game (language, graphics, …)")
	menu._close_settings()
	t.check(menu._settings_modal == null, "Settings closes")
	var rid := "test-ended-run-%d" % Time.get_ticks_usec()
	var blob := {"seed": 1, "version": 1, "run": {"run_id": rid, "kills": 0}}
	t.check(menu._run_playable(blob), "an open run can be continued")
	Prog.settle(menu.account, rid, 0, "lost")
	t.check(not menu._run_playable(blob), "a run that ended (castle fell) cannot be continued")
	t.check(not menu._run_playable({"seed": 1, "version": 1, "wave_state": "lost", "run": {}}), "a save marked lost cannot be continued")
	# User 30 Nov "I couldn't load my save": the manual save held the ended run while the live run existed only as
	# autosaves. Continue must resume the newest playable run.
	var manual_path: String = menu.SAVE_PATH
	var manual_old = FileAccess.get_file_as_string(manual_path) if FileAccess.file_exists(manual_path) else null
	var fm := FileAccess.open(manual_path, FileAccess.WRITE)
	fm.store_string(JSON.stringify(blob))
	fm.close()
	DirAccess.make_dir_recursive_absolute("user://autosave")
	var auto_path := "user://autosave/map97_wave001.json"
	var live := {"seed": 2, "version": 1, "run": {"run_id": rid + "-live", "kills": 0}}
	var fa := FileAccess.open(auto_path, FileAccess.WRITE)
	fa.store_string(JSON.stringify(live))
	fa.close()
	var picked = menu._saved_run()
	t.check(picked is Dictionary and str(picked.get("run", {}).get("run_id", "")) == rid + "-live",
		"Continue resumes the live run from its autosave when the manual save holds an ended run")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(auto_path))
	t.check(menu._saved_run() is Dictionary and not menu._run_playable(menu._saved_run()),
		"without a playable autosave Continue sees the ended manual save (so it stays disabled)")
	if manual_old == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(manual_path))
	else:
		var fr := FileAccess.open(manual_path, FileAccess.WRITE)
		fr.store_string(manual_old)
		fr.close()
	menu.account.data.progress.runs.erase(rid)
	menu.account.save()
	menu.queue_free()
	Menu.autostart = true
	t.finish()
