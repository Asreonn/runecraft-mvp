extends RefCounted
## Shop and Menu tab pages (the Craft page is hud_craft_page.gd).
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const AudioLabels := preload("res://scripts/audio/audio_labels.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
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
	# D21: the grade selector shares the title line (right-aligned), so the castle panel keeps its height
	var head := HBoxContainer.new()
	var title := HW.title(T.t("runes"), 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_grade_row())
	page.add_child(head)
	var grid := GridContainer.new()
	grid.name = "MerchantRunes7"
	grid.columns = 8                       # AV4: room for the runes still to come (user, 2026-11-05)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for rid in hud.game.spec.runes:
		if not hud.game.castle_rune_open(rid):
			continue                       # VN3-1b: locked rune families are not sold; v4: castle runes only
		var button := preload("res://ui/rune_offer_v8.gd").new()
		button.hud = hud
		button.setup({"rune": rid, "grade": hud.shop_grade, "grafts": {}}, hud.game.castle_rune_price(rid, hud.shop_grade))
		hud.shop_slots[rid] = button
		hud.shop_prices[rid] = button.price_label
		button.pressed.connect(func():
			var destination: int = hud.game.first_free_inv()
			if hud.game.buy_rune(rid, int(button.node.grade)):
				hud.animate_purchase(hud.game.inventory[destination], button))
		button.tooltip_fn = func(): return hud.tip_for(button.node)
		grid.add_child(button)
	page.add_child(grid)
	return page


## D21 grade selector (G1 … the account's rune grade cap): the castle shop sells every unlocked grade directly at its
## exact hand-assembly price. Small stone toggles on the title line; hidden while only G1 is open.
func _grade_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "ShopGrades"
	row.add_theme_constant_override("separation", 6)
	var cap: int = hud.game.shop_grade_cap()
	row.visible = cap > 1
	var group := ButtonGroup.new()
	for g in range(1, cap + 1):
		var b := HW.btn(T.t("grade_short", {"g": g}), "btn", Vector2(36, 28))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = g == hud.shop_grade
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): _set_shop_grade(g))
		row.add_child(b)
	return row


func _set_shop_grade(g: int) -> void:
	if g == hud.shop_grade:
		return
	hud.shop_grade = g
	for rid in hud.shop_slots:
		var button = hud.shop_slots[rid]
		button.set_grade(g, hud.game.castle_rune_price(rid, g))
		hud.shop_prices[rid] = button.price_label
	hud.refresh_ui.refresh()


func _menu_page(content: Rect2) -> Control:
	# 6 Dec overhaul: resume first, paired actions on one line (Save · Load, Main menu · Quit), the two exits ask once
	# ("Sure?" for 3 s); the control list moved to Settings › Controls; Settings opens the shared tabbed view.
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	var title_room := Control.new()                  # the panel's centred title sits here (ui/hud.gd place_title)
	title_room.custom_minimum_size = Vector2(0, 30)
	title_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title_room)
	var b_res := _key(T.t("resume"), "primary", 50, func(): hud.close_menu())
	b_res.name = "MenuResume"
	v.add_child(b_res)
	var b_set := _key(T.t("settings"), "secondary", 44, func(): hud.show_settings(true))
	b_set.name = "MenuSettings"
	v.add_child(b_set)
	var io := HBoxContainer.new()
	io.add_theme_constant_override("separation", 12)
	hud.save_btn = _key(T.t("save_game"), "secondary", 44, func(): hud.game.save_game())
	hud.save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	io.add_child(hud.save_btn)
	var b_load := _key(T.t("load_game"), "secondary", 44, func(): hud.game.load_game())
	b_load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	io.add_child(b_load)
	v.add_child(io)
	if hud.game.is_tutorial():
		io.hide()
	# Rolling autosaves (user 2026-11-19): newest first, one stone row per file — map, wave and time, no
	# explanation lines. Clicking loads that state; the block is hidden when there is nothing to load.
	hud.autosave_box = VBoxContainer.new()
	hud.autosave_box.name = "AutosaveList"
	hud.autosave_box.add_theme_constant_override("separation", 6)
	v.add_child(hud.autosave_box)
	refresh_autosaves()
	var exits := HBoxContainer.new()
	exits.name = "MenuExits"
	exits.add_theme_constant_override("separation", 12)
	var b_mm := _key(T.t("mm_main_menu"), "secondary", 44, func(): pass)
	b_mm.name = "MenuMainMenu"
	b_mm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_twice(b_mm, func(): hud.game.leave_to_menu())
	exits.add_child(b_mm)
	var b_quit := _key(T.t("quit"), "danger", 44, func(): pass)
	b_quit.name = "MenuQuit"
	b_quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_twice(b_quit, func(): hud.get_tree().quit())
	exits.add_child(b_quit)
	v.add_child(exits)
	return v


## The menu's keys are the hudv3 carved buttons (the same component as Settings; round-1 critique: two button faces).
func _key(text: String, kind: String, h: float, cb: Callable) -> Button:
	var b := preload("res://ui/hudv3_parts.gd").button(text, kind, Vector2(0, h))
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(cb)
	return b


## A leaving action asks once: the first click turns the label into "Sure?" for 3 s, the second click acts.
func _confirm_twice(b: Button, act: Callable) -> void:
	var text := b.text
	b.pressed.connect(func():
		if not bool(b.get_meta("armed", false)):
			b.set_meta("armed", true)
			b.text = T.t("confirm_sure")
			b.get_tree().create_timer(3.0, true).timeout.connect(func():
				if is_instance_valid(b):
					b.set_meta("armed", false)
					b.text = text)
			return
		act.call())


## Rebuild the menu's autosave list from `user://autosave` (newest first; hud.open_menu calls this so the
## menu always shows what really exists). One row = one file: map + wave + local time, click = load. No scroll bar: the modal
## sizes itself to the rows up to the free screen height, then scrolls within that limit (hud._layout_menu).
func refresh_autosaves() -> void:
	if hud.autosave_box == null:
		return
	if hud.game.is_tutorial():
		hud.autosave_box.hide()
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
		var row := _key(T.t("menu_autosave_row", {"m": entry.map, "w": entry.wave, "time": stamp}), "secondary", 40,
			func():
				if hud.game.load_game(path): hud.close_menu())
		row.set_meta("save_path", path)
		row.add_theme_font_size_override("font_size", 14)
		hud.autosave_box.add_child(row)
	hud._layout_menu.call_deferred()          # the modal re-hugs the fresh row count
