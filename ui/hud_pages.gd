extends RefCounted
## Shop and Menu tab pages (the Craft page is hud_craft_page.gd).
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
const Bar := preload("res://ui/bar.gd")
const CraftTable := preload("res://ui/craft_table.gd")
const RuneTree := preload("res://ui/rune_tree.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const PANEL_X := 1464
const PANEL_W := 440
const PAD := 26

var hud


func _init(h) -> void:
	hud = h


func _shop_page(content: Rect2) -> Control:
	var v = hud._page(content)
	v.add_child(rune_shop())
	return v


func rune_shop() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	page.add_child(HW.title(T.t("runes"), 14))
	var grid := GridContainer.new()
	grid.name = "MerchantRunes7"
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for rid in hud.game.spec.runes:
		var button := preload("res://ui/rune_offer_v8.gd").new()
		button.hud = hud
		button.setup({"rune": rid, "grade": 1, "grafts": {}}, hud.game.rune_cost(rid))
		hud.shop_slots[rid] = button
		hud.shop_prices[rid] = button.price_label
		button.pressed.connect(func():
			var destination: int = hud.game.inventory.find(null)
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
	v.add_theme_constant_override("separation", 8)
	v.add_child(HW.title(T.t("paused"), 22))
	v.add_child(HW.btn(T.t("resume"), "btn_rune", Vector2(0, 52), "play", func(): hud.close_menu()))
	v.add_child(HW.btn(T.t("settings"), "btn", Vector2(0, 52), "gear", func(): hud.settings_box.visible = not hud.settings_box.visible))
	hud.settings_box = VBoxContainer.new()
	hud.settings_box.add_theme_constant_override("separation", 6)
	hud.settings_box.visible = false
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", UISkin.box("chip", Vector4(-1, -1, -1, -1), Vector4(14, 10, 14, 10)))
	sp.add_child(hud.settings_box)
	v.add_child(sp)
	hud.settings_box.add_child(_toggle(T.t("set_numbers"), "numbers"))
	hud.settings_box.add_child(_toggle(T.t("set_fullscreen"), "fullscreen"))
	hud.settings_box.add_child(_toggle(T.t("set_edge_pan"), "edge_pan"))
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
	var scale_row := HBoxContainer.new()
	scale_row.name = "UIScaleSetting"
	scale_row.add_child(S.label(T.t("set_ui_scale"), 14, S.TEXT, "medium"))
	var scale_value := S.label("%d%%" % roundi(float(hud.game.settings.get("ui_scale", 1.0)) * 100), 14, S.TEXT, "bold")
	scale_value.custom_minimum_size.x = 42
	var scale_slider := HSlider.new()
	scale_slider.name = "UIScaleSlider"
	scale_slider.min_value = 0.8
	scale_slider.max_value = 1.0
	scale_slider.step = 0.05
	scale_slider.value = float(hud.game.settings.get("ui_scale", 1.0))
	scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_slider.custom_minimum_size = Vector2(110, 24)
	scale_slider.tooltip_text = T.t("set_ui_scale_note")
	scale_slider.value_changed.connect(func(value):
		scale_value.text = "%d%%" % roundi(value * 100)
		hud.game.apply_setting("ui_scale", value))
	scale_row.add_child(scale_slider)
	scale_row.add_child(scale_value)
	hud.settings_box.add_child(scale_row)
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
	hud.save_btn = HW.btn(T.t("save_game"), "btn", Vector2(0, 52), "save", func(): hud.game.save_game())
	v.add_child(hud.save_btn)
	v.add_child(HW.btn(T.t("load_game"), "btn", Vector2(0, 52), "load", func(): hud.game.load_game()))
	v.add_child(HW.btn(T.t("quit"), "btn_bad", Vector2(0, 52), "exit", func(): hud.get_tree().quit()))
	var keys := S.label(T.t("controls_help"), 13, S.TEXT_MUTED)
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(keys)
	return v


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
