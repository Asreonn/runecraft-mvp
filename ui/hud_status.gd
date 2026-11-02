extends RefCounted
## Top-left counters, top-centre wave counter / speed buttons / next-wave row, toast and wave banner.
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


## Top left: two fixed-size stock counters, not bars (mana and stones have no maximum to fill). Each chip is sized
## for its largest shown value (mana 9 999 999, stones 999 999) so it never jumps as the number grows. Castle HP
## lives only in its bar above the castle (castle_bar.gd).
const COUNTER_MAX := {"mana": 9999999, "stone": 999999}


func _top_left() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(20, 18)
	v.add_theme_constant_override("separation", 8)
	hud.root.add_child(v)
	for k in ["mana", "stone"]:
		var chip := HW.chip()
		chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(HW.icon(k, 26))
		var big := S.label("0", 20, S.TRIM_LIGHT, "bold")
		var widest := str(COUNTER_MAX[k])
		var w: float = big.get_theme_font("font").get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		big.custom_minimum_size = Vector2(ceilf(w) + 2.0, 0)
		big.clip_text = true
		h.add_child(big)
		var small: Label = null
		if k == "mana":                                     # income rate, fixed width too ("+999.9/s")
			small = S.label("", 13, S.TEXT_MUTED, "bold")
			small.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var ws: float = small.get_theme_font("font").get_string_size("+999.9/s", HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			small.custom_minimum_size = Vector2(ceilf(ws) + 2.0, 0)
			h.add_child(small)
		chip.add_child(h)
		v.add_child(chip)
		hud.counters[k] = [big, small]
	hud.castle_bar = preload("res://ui/castle_bar.gd").new()
	hud.root.add_child(hud.castle_bar)
	hud.root.move_child(hud.castle_bar, 1)            # under the panels, above the world catcher
	hud.castle_bar.setup(hud.game)
	hud.graft_badges = preload("res://ui/graft_badges.gd").new()
	hud.root.add_child(hud.graft_badges)
	hud.root.move_child(hud.graft_badges, 1)          # world-anchored, under the panels
	hud.graft_badges.setup(hud.game)
	hud.bars["hp"] = hud.castle_bar.bar


## Live values (every frame; strings only change when the numbers change).
func update_counters(shown_mana: float, shown_stones: float) -> void:
	var g = hud.game
	var c: Dictionary = hud.counters
	HW.set_text(c.mana[0], "%d" % mini(roundi(shown_mana), COUNTER_MAX.mana))
	HW.set_text(c.mana[1], "+%.1f/s" % g.economy.mana_rate())
	HW.set_text(c.stone[0], "%d" % mini(roundi(shown_stones), COUNTER_MAX.stone))
	hud.castle_bar.refresh()


func _top_center() -> void:
	var h := HBoxContainer.new()
	h.name = "WaveRow"
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.anchor_left = 0.5; h.anchor_right = 0.5
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.offset_top = 10
	hud.root.add_child(h)
	hud.wave_lbl = S.label("W1", 44, S.TRIM_LIGHT, "head")
	hud.wave_lbl.add_theme_constant_override("shadow_offset_y", 3)
	hud.wave_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hud.wave_lbl.add_theme_constant_override("outline_size", 6)
	hud.wave_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.85))
	h.add_child(hud.wave_lbl)
	var chip := HW.chip()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 6)
	ch.add_child(HW.icon("enemy", 22))
	hud.left_lbl = S.label("0", 18, S.TEXT, "bold")
	hud.left_lbl.custom_minimum_size = Vector2(30, 0)
	ch.add_child(hud.left_lbl)
	chip.add_child(ch)
	h.add_child(chip)
	var sep := ColorRect.new()
	sep.color = Color(0.06, 0.06, 0.08, 0.5)
	sep.custom_minimum_size = Vector2(2, 30)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sep)
	var pause = HW.btn("", "coin", Vector2(42, 42), "pause", func(): hud.game.toggle_pause())
	pause.add_theme_constant_override("icon_max_width", 20)
	hud.ctrl_btns.append(pause)
	h.add_child(pause)
	for x in [1.0, 2.0, 3.0]:
		var b = HW.btn("%d×" % int(x), "coin", Vector2(42, 42), "", func(): hud.game.set_speed(x))
		b.add_theme_font_size_override("font_size", 15)
		hud.ctrl_btns.append(b)
		h.add_child(b)
	# between waves: remaining time + start now
	hud.next_row = HBoxContainer.new()
	hud.next_row.add_theme_constant_override("separation", 10)
	hud.next_row.anchor_left = 0.5; hud.next_row.anchor_right = 0.5
	hud.next_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud.next_row.offset_top = 68
	hud.root.add_child(hud.next_row)
	var rc := HW.chip()
	rc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	rh.add_child(HW.icon("hourglass", 20))
	hud.next_lbl = S.label(T.t("remaining", {"s": 20}), 14, S.TEXT, "bold")
	rh.add_child(hud.next_lbl)
	rc.add_child(rh)
	hud.next_row.add_child(rc)
	hud.start_btn = HW.btn(T.t("start_now"), "btn_rune", Vector2(124, 38), "", func(): hud.game.start_wave())
	hud.start_btn.add_theme_font_size_override("font_size", 14)
	hud.next_row.add_child(hud.start_btn)


func _toast() -> void:
	hud.toast = S.label("", 17, S.TEXT, "bold")
	# centred on the whole screen (as if the right panel were not there), narrow enough to clear the tower card
	hud.toast.anchor_left = 0.5; hud.toast.anchor_right = 0.5; hud.toast.anchor_top = 1.0; hud.toast.anchor_bottom = 1.0
	hud.toast.offset_top = -64; hud.toast.offset_bottom = -30; hud.toast.offset_left = -470; hud.toast.offset_right = 470
	hud.toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.toast.add_theme_constant_override("outline_size", 6)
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
