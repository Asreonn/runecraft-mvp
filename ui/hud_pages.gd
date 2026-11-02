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
	preload("res://ui/hud_towers.gd").shop(hud, v)
	v.add_child(HW.title(T.t("build")))
	hud.build_btn = HW.btn(T.t("build_tower"), "btn_rune", Vector2(0, 56), "tower", func():
		hud.game.toggle_build()
		hud.close_merchant())
	hud.build_btn.toggle_mode = true
	hud.build_btn.add_theme_font_size_override("font_size", 17)
	v.add_child(hud.build_btn)
	var hint := S.label(T.t("build_hint"), 13, S.TEXT_MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 10); v.add_child(gap)
	v.add_child(HW.title(T.t("runes")))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	for rid in hud.game.spec.runes:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var sl = Slot.new(hud.game, "shop", -1, Vector2(84, 76))
		sl.set_node({"rune": rid, "grade": 1, "grafts": {}})
		hud.shop_slots[rid] = sl
		sl.on_click = func(_dbl):
			if not sl.dim and hud.game.buy_rune(rid):
				if Input.is_key_pressed(KEY_SHIFT):
					hud.game.buy_rune(rid)
				HW.pop(sl)
				hud.burst_at(sl.get_global_rect().get_center(), S.MANA)
		sl.tooltip_fn = func():
			var reason := "merchant_full" if hud.game.inv_free_slots() < 1 else ("merchant_mana" if hud.game.mana < hud.game.rune_cost(rid) else "")
			return "[b]%s[/b]  %s\n%s\n%s" % [hud.game.rl.rune_name(rid), T.t("merchant_price", {"n": hud.game.rune_cost(rid), "currency": T.t("merchant_currency_mana")}), hud.game.rl.rune_identity(rid), T.t(reason) if reason != "" else T.t("tip_shop")]
		cell.add_child(sl)
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.add_theme_constant_override("separation", 3)
		ch.add_child(HW.icon("mana", 14))
		var price = S.label(str(hud.game.rune_cost(rid)), 13, S.MANA.lightened(0.3), "bold")
		hud.shop_prices[rid] = price
		ch.add_child(price)
		cell.add_child(ch)
		grid.add_child(cell)
	v.add_child(grid)
	hud.shop_count = S.label("", 13, S.TEXT_DIM, "bold")
	v.add_child(hud.shop_count)
	return v


func _menu_page(content: Rect2) -> Control:
	var v = hud._page(content)
	v.add_child(HW.title(T.t("paused"), 22))
	v.add_child(HW.btn(T.t("resume"), "btn_rune", Vector2(0, 52), "play", func(): hud.select_tab("craft")))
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
