extends RefCounted
## Top-left counters, top-centre wave counter / speed buttons / next-wave row, toast and wave banner.
## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use
## them), this file holds the code that builds / updates them through `hud`.

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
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


## Top left: both currencies on the single 214×116 Penpot resources plaque. Values keep fixed boxes,
## with smaller type for long totals so growing resources never shift the HUD. Castle HP stays above the castle.
const COUNTER_MAX := {"mana": 9999999, "stone": 999999}


func _top_left() -> void:
	var plaque := Panel.new()
	plaque.name = "ResourcesPlaqueV8"
	plaque.position = Vector2(24, V8.TOP_EDGE - V8.TOP_AIR.plaque)
	plaque.size = Vector2(214, 116)
	plaque.add_theme_stylebox_override("panel", UISkin.box("hud8_resources", Vector4(24, 24, 24, 24)))
	preload("res://ui/stone_decor.gd").attach(plaque, "moss", "resources")
	hud.root.add_child(plaque)
	for k in ["mana", "stone"]:
		var y := 28.0 if k == "mana" else 62.0      # more air above and below the two rows (user, 2026-11-03)
		var icon := HW.icon(k, 26)
		icon.position = Vector2(24, y + 0.5)
		plaque.add_child(icon)
		var big := S.label("0", 22, S.TRIM_LIGHT, "bold")
		big.clip_text = true
		big.position = Vector2(60, y)
		big.size = Vector2(57 if k == "mana" else 112, 27)
		plaque.add_child(big)
		var small: Label = null
		if k == "mana":
			small = S.label("", 13, S.TEXT_DIM, "bold")
			small.clip_text = true
			small.position = Vector2(128, y + 5.5)
			small.size = Vector2(56, 20)
			plaque.add_child(small)
		hud.counters[k] = [big, small]
	hud.castle_bar = preload("res://ui/castle_bar.gd").new()
	hud.root.add_child(hud.castle_bar)
	hud.root.move_child(hud.castle_bar, 1)            # under the panels, above the world catcher
	hud.castle_bar.setup(hud.game)
	hud.bars["hp"] = hud.castle_bar.bar


## Live values (every frame; strings only change when the numbers change).
func update_counters(shown_mana: float, shown_stones: float) -> void:
	var g = hud.game
	var c: Dictionary = hud.counters
	_counter_value(c.mana[0], "%d" % mini(roundi(shown_mana), COUNTER_MAX.mana), 22)
	_counter_value(c.mana[1], "+%.1f/s" % g.economy.mana_rate(), 13)
	_counter_value(c.stone[0], "%d" % mini(roundi(shown_stones), COUNTER_MAX.stone), 22)
	hud.castle_bar.refresh()


func _counter_value(label: Label, value: String, font_size: int) -> void:
	if label.text == value:
		return
	label.text = value
	label.tooltip_text = value
	var font := label.get_theme_font("font")
	while font_size > 10 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > label.size.x:
		font_size -= 1
	label.add_theme_font_size_override("font_size", font_size)


func _top_center() -> void:
	var plaque := PanelContainer.new()
	plaque.name = "WavePlaque"
	plaque.anchor_left = 0.5
	plaque.anchor_right = 0.5
	plaque.offset_left = -272
	plaque.offset_right = 272
	plaque.offset_top = V8.TOP_EDGE - V8.TOP_AIR.plaque
	plaque.offset_bottom = plaque.offset_top + 84
	plaque.add_theme_stylebox_override("panel", UISkin.box("hud8_wave", Vector4(24, 24, 24, 24), Vector4(32, 20, 34, 20)))   # content clears the stone rim, with air left and right
	preload("res://ui/stone_decor.gd").attach(plaque, "moss", "wave_bar")
	hud.root.add_child(plaque)
	var row := HBoxContainer.new()
	row.name = "WaveRow"
	row.add_theme_constant_override("separation", 6)
	plaque.add_child(row)
	hud.wave_lbl = S.label("", 22, S.TRIM_LIGHT, "head")
	hud.wave_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hud.wave_lbl)
	row.add_child(HW.icon("enemy", 20))
	hud.left_lbl = S.label("0", 16, S.TEXT, "bold")
	hud.left_lbl.custom_minimum_size.x = 30   # BA18 armies reach 3-digit counts; width taken from next_lbl
	hud.left_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hud.left_lbl)
	hud.next_lbl = S.label("", 12, S.TEXT_DIM, "bold")
	hud.next_lbl.custom_minimum_size.x = 40
	hud.next_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.next_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hud.next_lbl)
	var pause: Button = HW.btn("", "btn", Vector2(40, 40), "pause", func(): hud.game.toggle_pause())
	pause.add_theme_constant_override("icon_max_width", 20)
	hud.ctrl_btns.append(pause)
	row.add_child(pause)
	for speed: float in [1.0, 2.0, 3.0]:
		var button: Button = HW.btn("%d×" % int(speed), "btn", Vector2(40, 40), "", func(): hud.game.set_speed(speed))
		button.add_theme_font_size_override("font_size", 13)
		hud.ctrl_btns.append(button)
		row.add_child(button)
	hud.next_row = Control.new()
	hud.next_row.anchor_left = 0.5
	hud.next_row.anchor_right = 0.5
	hud.next_row.offset_left = -98
	hud.next_row.offset_right = 98
	hud.next_row.offset_top = V8.TOP_EDGE - V8.TOP_AIR.plaque + 92   # 8 px under the wave bar
	hud.next_row.offset_bottom = 164
	hud.next_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(hud.next_row)
	hud.start_btn = HW.btn(T.t("v8_start_wave"), "btn_gold", Vector2(196, 48), "", func(): hud.game.start_wave())
	hud.start_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.next_row.add_child(hud.start_btn)


func _toast() -> void:
	hud.toast = S.label("", 17, S.TEXT, "bold")
	# AU6: centred between the bottom-left tower card (24..356) and the right panel, wrapped inside that room, so a
	# long hint never runs under either; a thin outline (the old 6 px one doubled the glyphs at 0.8 design scale)
	hud.toast.anchor_left = 0.0; hud.toast.anchor_right = 1.0; hud.toast.anchor_top = 1.0; hud.toast.anchor_bottom = 1.0
	hud.toast.offset_left = 356 + 32; hud.toast.offset_right = -hud.PANEL_W - 24 - 32
	hud.toast.offset_top = -92; hud.toast.offset_bottom = -30
	hud.toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.toast.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hud.toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.toast.add_theme_constant_override("outline_size", 3)
	hud.toast.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.9))
	hud.root.add_child(hud.toast)


func _banner() -> void:
	hud.banner = S.label("", 60, S.TRIM_LIGHT, "head")
	# the exact centre of the screen, ignoring the right panel (user, 2026-11-01)
	hud.banner.anchor_left = 0.0; hud.banner.anchor_right = 1.0; hud.banner.anchor_top = 0.5; hud.banner.anchor_bottom = 0.5
	hud.banner.offset_top = -45; hud.banner.offset_bottom = 45
	hud.banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.banner.add_theme_constant_override("outline_size", 10)
	hud.banner.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.85))
	hud.banner.modulate.a = 0.0
	hud.root.add_child(hud.banner)


func show_banner(t: String, c := S.TRIM_LIGHT) -> void:
	hud.banner.text = t
	hud.banner.add_theme_color_override("font_color", c)
	hud.banner.pivot_offset = Vector2(hud.banner.size.x * 0.5, 45)
	hud.banner.scale = Vector2(0.85, 0.85)
	var tw = hud.create_tween().set_parallel(true)
	tw.tween_property(hud.banner, "modulate:a", 1.0, 0.25)
	tw.tween_property(hud.banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.9)
	tw.chain().tween_property(hud.banner, "modulate:a", 0.0, 0.5)
