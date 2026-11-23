extends RefCounted
## Shop and Menu tab pages (the Craft page is hud_craft_page.gd).
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
const Bar := preload("res://ui/bar.gd")
const CraftTable := preload("res://ui/craft_table.gd")
const RuneTree := preload("res://ui/rune_tree.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const SaveSystem := preload("res://scripts/save_system.gd")
const PANEL_X := 1464
const PANEL_W := 440
const PAD := 26

var hud


func _init(h) -> void:
	hud = h


func rune_shop() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	page.add_child(HW.title(T.t("runes"), 14))
	var grid := GridContainer.new()
	grid.name = "MerchantRunes7"
	grid.columns = 8                       # AV4: room for the runes still to come (user, 2026-11-05)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for rid in hud.game.spec.runes:
		if hud.game.unlocks != null and not hud.game.unlocks.rune_open(rid):
			continue                       # VN3-1b: locked rune families are not sold
		var button := preload("res://ui/rune_offer_v8.gd").new()
		button.hud = hud
		button.setup({"rune": rid, "grade": 1, "grafts": {}}, hud.game.rune_cost(rid))
		hud.shop_slots[rid] = button
		hud.shop_prices[rid] = button.price_label
		button.pressed.connect(func():
			var destination: int = hud.game.first_free_inv()
			if hud.game.buy_rune(rid):
				hud.animate_purchase(hud.game.inventory[destination], button))
		button.tooltip_fn = func(): return hud.tip_for(button.node)
		grid.add_child(button)
	page.add_child(grid)
	hud.shop_count = S.label("", 12)
	hud.shop_count.visible = false
	page.add_child(hud.shop_count)
	return page


func _menu_page(content: Rect2) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(RU.section_head(T.t("paused"), "", "prism", 20))
	var b_res := HW.btn(T.t("resume"), "btn_rune", Vector2(0, 46), "", func(): hud.close_menu())
	v.add_child(b_res)
	var b_set := HW.btn(T.t("settings"), "btn", Vector2(0, 44), "", func(): hud.settings_box.visible = not hud.settings_box.visible)
	v.add_child(b_set)
	var b_mm := HW.btn(T.t("mm_main_menu"), "btn", Vector2(0, 44), "", func(): hud.game.leave_to_menu())
	v.add_child(b_mm)
	hud.settings_box = VBoxContainer.new()
	hud.settings_box.add_theme_constant_override("separation", 10)
	hud.settings_box.visible = false
	# Opening/closing the settings block changes the menu's height: the modal re-hugs its content (round 2).
	hud.settings_box.visibility_changed.connect(func(): hud._layout_menu.call_deferred())
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", RU.flat_box(RU.FIELD, Color("#2E3245"), 8, Vector4(16, 12, 16, 12), 1))
	sp.add_child(hud.settings_box)
	v.add_child(sp)
	hud.settings_box.add_child(_toggle(T.t("set_numbers"), "numbers"))
	hud.settings_box.add_child(_toggle(T.t("set_fullscreen"), "fullscreen"))
	hud.settings_box.add_child(_toggle(T.t("set_edge_pan"), "edge_pan"))
	hud.settings_box.add_child(_toggle(T.t("set_camera_effects"), "camera_effects"))
	hud.settings_box.add_child(_toggle(T.t("set_reduced_motion"), "reduced_motion"))
	hud.settings_box.add_child(_toggle(T.t("set_show_fps"), "show_fps"))
	var fh := HBoxContainer.new()
	fh.add_child(S.label(T.t("set_max_fps"), 14, S.TEXT, "medium"))
	var fo := OptionButton.new()
	for k in hud.game.FPS_LIMITS:
		fo.add_item(T.t("fps_vsync") if k == "vsync" else (T.t("fps_unlimited") if k == "0" else k))
		fo.set_item_metadata(fo.item_count - 1, k)
		if str(hud.game.settings.get("max_fps", "vsync")) == k:
			fo.select(fo.item_count - 1)
	fo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fo.item_selected.connect(func(i): hud.game.apply_setting("max_fps", fo.get_item_metadata(i)))
	fh.add_child(fo)
	hud.settings_box.add_child(fh)
	var gh := HBoxContainer.new()
	gh.add_child(S.label(T.t("set_graphics"), 14, S.TEXT, "medium"))
	var go := OptionButton.new()
	for k in preload("res://scripts/graphics.gd").PRESETS:
		go.add_item(T.t("gfx_" + k))
		go.set_item_metadata(go.item_count - 1, k)
		if str(hud.game.settings.get("graphics", "high")) == k:
			go.select(go.item_count - 1)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.item_selected.connect(func(i): hud.game.apply_setting("graphics", go.get_item_metadata(i)))
	gh.add_child(go)
	hud.settings_box.add_child(gh)
	var sh := HBoxContainer.new()
	sh.add_child(S.label(T.t("set_cam_speed"), 14, S.TEXT, "medium"))
	var sl := HSlider.new()
	sl.min_value = 0.5; sl.max_value = 2.0; sl.step = 0.05
	sl.value = float(hud.game.settings.get("cam_speed", 1.0))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(160, 24)
	sl.value_changed.connect(func(x): hud.game.apply_setting("cam_speed", x))
	sh.add_child(sl)
	hud.settings_box.add_child(sh)
	# Autosave (user 2026-11-19): how many rolling after-wave backups to keep, 0 = off. The manual save and the
	# list in the menu below never change with this.
	var ah := HBoxContainer.new()
	ah.add_child(S.label(T.t("set_autosave"), 14, S.TEXT, "medium"))
	var ao := OptionButton.new()
	ao.name = "AutosaveKeep"
	for n in [0, 3, 5, 10]:
		ao.add_item(T.t("autosave_off") if n == 0 else str(n))
		ao.set_item_metadata(ao.item_count - 1, n)
		if int(hud.game.settings.get("autosave_keep", 5)) == n:
			ao.select(ao.item_count - 1)
	ao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ao.item_selected.connect(func(i): hud.game.apply_setting("autosave_keep", int(ao.get_item_metadata(i))))
	ah.add_child(ao)
	hud.settings_box.add_child(ah)
	var lh := HBoxContainer.new()
	lh.add_child(S.label(T.t("set_language"), 14, S.TEXT, "medium"))
	var lo := OptionButton.new()
	for k in [["en", "English"], ["tr", "Türkçe"]]:
		lo.add_item(k[1])
		lo.set_item_metadata(lo.item_count - 1, k[0])
		if str(hud.game.settings.get("lang", "en")) == k[0]:
			lo.select(lo.item_count - 1)
	lo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lo.tooltip_text = T.t("set_language_note")
	lo.item_selected.connect(func(i): hud.game.apply_setting("lang", lo.get_item_metadata(i)))
	lh.add_child(lo)
	hud.settings_box.add_child(lh)
	# Settings → Developer Mode (local preference): exposes the isolated Developer Test Map (scripts/dev/dev_session.gd).
	var dev_toggle := _toggle(T.t("set_dev_mode"), "dev_mode")
	dev_toggle.tooltip_text = T.t("set_dev_mode_note")
	hud.settings_box.add_child(dev_toggle)
	var dev_btn: Control = HW.btn(T.t("dev_exit") if hud.game.dev_map else T.t("dev_enter"), "btn", Vector2(0, 44), "gear",
		func(): hud.game.exit_dev_map() if hud.game.dev_map else hud.game.enter_dev_map())
	dev_btn.visible = bool(hud.game.settings.get("dev_mode", false)) or hud.game.dev_map
	dev_toggle.toggled.connect(func(on): dev_btn.visible = on or hud.game.dev_map)
	hud.settings_box.add_child(dev_btn)
	hud.save_btn = HW.btn(T.t("save_game"), "btn", Vector2(0, 44), "", func(): hud.game.save_game())
	v.add_child(hud.save_btn)
	var b_load := HW.btn(T.t("load_game"), "btn", Vector2(0, 44), "", func(): hud.game.load_game())
	v.add_child(b_load)
	# Rolling autosaves (user 2026-11-19): newest first, one stone row per file — map, wave and time, no
	# explanation lines. Clicking loads that state; the block is hidden when there is nothing to load.
	hud.autosave_box = VBoxContainer.new()
	hud.autosave_box.name = "AutosaveList"
	hud.autosave_box.add_theme_constant_override("separation", 6)
	v.add_child(hud.autosave_box)
	refresh_autosaves()
	var b_quit := HW.btn(T.t("quit"), "btn_bad", Vector2(0, 44), "", func(): hud.get_tree().quit())
	v.add_child(b_quit)
	var keys := S.label(T.t("controls_help"), 13, S.TEXT_MUTED)
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(keys)
	return v


## Rebuild the menu's autosave list from `user://autosave` (newest first; hud.open_menu calls this so the
## menu always shows what really exists). One row = one file: map + wave + local time, click = load. No scroll bar: the modal
## sizes itself to the rows up to the free screen height, then scrolls within that limit (hud._layout_menu).
func refresh_autosaves() -> void:
	if hud.autosave_box == null:
		return
	for old in hud.autosave_box.get_children():
		hud.autosave_box.remove_child(old)
		old.queue_free()
	var entries: Array[Dictionary] = SaveSystem.autosave_entries()
	if entries.is_empty():
		hud.autosave_box.visible = false
		return
	hud.autosave_box.visible = true
	hud.autosave_box.add_child(RU.section_head(T.t("menu_autosave"), "", "current", 14))
	for entry in entries:
		# File mtimes are UTC; show the player's current local timezone, without an extra caption line.
		var local_unix: int = int(entry.modified) + int(Time.get_time_zone_from_system().bias) * 60
		var stamp: String = Time.get_datetime_string_from_unix_time(local_unix, true).left(16)
		var path: String = entry.path
		var row := HW.btn(T.t("menu_autosave_row", {"m": entry.map, "w": entry.wave, "time": stamp}), "btn", Vector2(0, 40), "",
			func():
				if hud.game.load_game(path): hud.close_menu())
		row.set_meta("save_path", path)
		row.add_theme_font_size_override("font_size", 14)
		hud.autosave_box.add_child(row)
	hud._layout_menu.call_deferred()          # the modal re-hugs the fresh row count


func _toggle(text: String, key: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = bool(hud.game.settings.get(key, false))
	c.add_theme_color_override("font_color", S.TEXT)
	c.add_theme_color_override("font_hover_color", Color.WHITE)
	c.add_theme_color_override("font_pressed_color", S.TEXT)
	c.add_theme_font_size_override("font_size", 14)
	c.toggled.connect(func(on): hud.game.apply_setting(key, on))
	return c
