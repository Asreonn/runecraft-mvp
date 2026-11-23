extends RefCounted
## Bottom-left Selected Tower Card (440x320, kit_v1.py:bl_tower & summary_r8_1_zanaat.png / summary_r8_8_kule_mimari.png):
## - Positioned at (24, 1080 - 24 - 8 - 320 = 728), face 440x320 + 8px bottom stone depth -> bottom edge 1056.
## - Left column: 96x96 hero octagonal tower emblem in rarity color + grade beads, Cinzel 22 tower name,
##   colored rarity subtitle, clean 2-column stats (Damage/Rune x, Attacks/s, Range/Real).
## - Right side: Live mini nested radial rune tree connected via golden elbow line from hero emblem to
##   interactive sock_slot (center) + grafted donor octagonal sockets around the dark carved ring + compact unsocket/policy bar.
## - Bottom row: two crisp full-width Rune Language buttons: DETAYLAR (188x40) + SAT · N (188x40).

const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const Slot := preload("res://ui/slot.gd")
const Icon := preload("res://ui/rune_icon.gd")
const RU := preload("res://ui/rune_ui.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const DamagePanel := preload("res://ui/damage_panel.gd")

const CARD_W := RU.BL_W
const CARD_H := RU.BL_H
const LEFT_W := 190.0
const NAME_MAX_FONT := 21
const NAME_MIN_FONT := 14
const Fx := preload("res://ui/ui_fx.gd")

var hud
var content: Control
var margin: MarginContainer
var _hero_slot: Control
var class_label: Label
var rarity_label: Label
var _stat_rows: Array = []          # [[key_lbl, val_lbl], ...]
var _mini_tree: Control
var remove_btn: Button
var details_btn: Button
var sell_btn: Button
var policy_btn: Button


class HeroTowerSlot extends Control:
	var game
	var item = null

	func _init(g) -> void:
		game = g
		custom_minimum_size = Vector2(88, 88)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_item(n) -> void:
		item = n
		queue_redraw()

	func _draw() -> void:
		if item == null or size.x < 8.0 or size.y < 8.0:
			return
		var r := Rect2(Vector2.ZERO, size.round())
		Icon.draw(self, Icon.slot_well_rect(r), item, game, false, 0.0, Callable(), r)


class MiniRuneRing extends Control:
	var game
	var tower = null
	var hub_center := Vector2(102, 92)

	func _init(g) -> void:
		game = g
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := hub_center
		var r := 54.0
		# Golden connector elbow from the left 88px tower emblem to the mini rune tree (kit_v1.py:3193)
		var elbow := PackedVector2Array([Vector2(-114, 44), Vector2(14, 44), Vector2(c.x - 24.0, c.y - 24.0)])
		draw_polyline(elbow, Color("#141520"), 7.0, true)
		draw_polyline(elbow, Color("#F2C14E"), 2.2, true)
		# Dark carved ritual ring + inner groove
		draw_arc(c, r, 0.0, TAU, 56, Color("#141520"), 14.0, true)
		draw_arc(c, r, 0.0, TAU, 56, Color("#1B1D2A"), 10.0, true)
		draw_arc(c, 32.0, 0.0, TAU, 36, Color("#4A4655", 0.65), 1.4, true)
		for i in 8:
			var a := deg_to_rad(float(i) * 45.0 + 22.5)
			var dp := c + Vector2.from_angle(a) * 32.0
			draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -2.0), dp + Vector2(2.0, 0), dp + Vector2(0, 2.0), dp + Vector2(-2.0, 0)]), Color("#7FE3F0", 0.75))
		var rune = tower.rune if tower != null and is_instance_valid(tower) else null
		if rune == null or not game.spec.runes.has(rune.rune):
			return
		var abilities: Array = game.spec.runes[rune.rune].abilities
		var n := abilities.size()
		for i in n:
			var ab: Dictionary = abilities[i]
			var locked: bool = int(ab.grade) > int(rune.grade)
			var ang := -PI * 0.5 + TAU * float(i) / float(n)
			var pt := c + Vector2.from_angle(ang) * r
			var donors: Array = rune.get("grafts", {}).get(ab.id, [])
			var scol: Color = Color("#4A4655") if locked else (Color(S.FAMILY_TINT.get(str(donors.back().rune), RU.RUNE)) if not donors.is_empty() else Color("#7FE3F0", 0.85))
			var dir := Vector2.from_angle(ang)
			draw_line(c + dir * 28.0, pt - dir * 16.0, Color("#141520"), 4.5, true)
			draw_line(c + dir * 28.0, pt - dir * 16.0, scol, 1.8, true)
			var sr := 14.0 if locked else 18.0
			var out_r := Rect2(pt - Vector2(sr + 1.5, sr + 1.5), Vector2((sr + 1.5) * 2.0, (sr + 1.5) * 2.0))
			var col_r := Rect2(pt - Vector2(sr, sr), Vector2(sr * 2.0, sr * 2.0))
			RU.draw_oct_poly(self, out_r, out_r.size.x * Icon.OUTER_CHAMFER, Color("#141520"))
			RU.draw_oct_poly(self, col_r, col_r.size.x * Icon.OUTER_CHAMFER, RU.FIELD_ALT if locked else RU.FIELD_LIT)
			if not donors.is_empty():
				var d = donors.back()
				var sock := Rect2(pt - Vector2(13, 13), Vector2(26, 26))
				Icon.draw_rune_socket(self, sock, d, false, 0.0, Icon.RUNE_ICON_RATIO, false)
			else:
				# User 2026-11-22: the mechanic icons were gone — every socket shows its ability's own glyph again (family
				# tint when open, muted when locked, with a small lock pip) instead of a generic "+" / lock.
				var glyph := UISkin.tex("icon_ab_" + str(ab.id))
				var fam := Color(S.FAMILY_TINT.get(str(rune.rune), RU.RUNE))
				if not locked:
					RU.draw_oct_poly(self, Rect2(pt - Vector2(12, 12), Vector2(24, 24)), 24.0 * Icon.WELL_CHAMFER, RU.WELL, Color(fam, 0.75), 1.4)
				var gs := 14.0 if locked else 18.0
				draw_texture_rect(glyph, Rect2(pt - Vector2(gs, gs) * 0.5, Vector2(gs, gs)), false, Color(S.TEXT_MUTED, 0.45) if locked else fam)
				if locked:
					RU.draw_sigil(self, "lock", pt + Vector2(4, 4), 8.0, Color("#B8B2C4"), Color("#141520"), 1.8)


func _init(h) -> void:
	hud = h


func _tower_card() -> void:
	hud.tower_card = Control.new()
	hud.tower_card.name = "TowerCardPanel"
	hud.tower_card.set_meta("audit_rim", RU.PANEL_RIM.hud)
	hud.tower_card.anchor_top = 1.0; hud.tower_card.anchor_bottom = 1.0
	hud.tower_card.offset_left = RU.EDGE
	hud.tower_card.offset_right = RU.EDGE + CARD_W
	hud.tower_card.offset_top = -RU.EDGE - CARD_H
	hud.tower_card.offset_bottom = -RU.EDGE
	# Shrink toward the bottom-left corner (RU.BL_SCALE). The camp / enemy inspectors change the card height, so the
	# pivot follows every resize — a fixed pivot pushed a shorter card's bottom edge off screen.
	hud.tower_card.pivot_offset = Vector2(0, CARD_H)
	hud.tower_card.scale = Vector2.ONE * RU.BL_SCALE
	var card: Control = hud.tower_card
	card.resized.connect(func(): card.pivot_offset = Vector2(0, card.size.y))
	hud.root.add_child(hud.tower_card)

	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", V8.box("hud8_tower"))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.tower_card.add_child(bg)

	# Real stone-rim insets: 12px side/top rim + 12px padding = 24; 24px bottom rim+3D depth + 12px padding = 36
	# so footer buttons (+5px 3D stone depth lip) always have clear dark-well breathing room above the bottom rim.
	var m := MarginContainer.new()
	margin = m
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right", "margin_top"]:
		m.add_theme_constant_override(k, 24)
	m.add_theme_constant_override("margin_bottom", 36)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tower_card.add_child(m)

	var root_box := VBoxContainer.new()
	content = root_box
	root_box.add_theme_constant_override("separation", 0)
	m.add_child(root_box)

	# Region 1: Body split (Left: Identity + Stats; Right: Mini Rune Wheel + Utility Bar)
	var top_split := HBoxContainer.new()
	top_split.name = "TowerBodyRegion"
	top_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_split.add_theme_constant_override("separation", 14)
	root_box.add_child(top_split)

	# Left identity + 2-column stats (190px wide, clean vertical hierarchy)
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(LEFT_W, 0)
	left_col.add_theme_constant_override("separation", 2)
	top_split.add_child(left_col)

	# 88x88 Hero octagonal tower slot (unified RuneIcon renderer — no baked placeholder glyph overlap or double beads)
	_hero_slot = HeroTowerSlot.new(hud.game)
	_bind_tip(_hero_slot, func(t): return _tower_tip(t))
	left_col.add_child(_hero_slot)
	var hero_gap := Control.new()
	hero_gap.custom_minimum_size = Vector2(0, 10)
	hero_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(hero_gap)

	class_label = S.label("", NAME_MAX_FONT, RU.INK, "head")
	class_label.custom_minimum_size = Vector2(LEFT_W, 26)
	class_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bind_tip(class_label, func(t): return _tower_tip(t))
	left_col.add_child(class_label)

	rarity_label = S.label("", 13, RU.GOOD, "head")
	rarity_label.visible = true
	left_col.add_child(rarity_label)
	# Thin carved divider separates identity from numbers (clear hierarchy, 8px air above & below)
	var div := ColorRect.new()
	div.color = Color("#4A4655", 0.55)
	div.custom_minimum_size = Vector2(LEFT_W, 1)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var div_wrap := MarginContainer.new()
	div_wrap.add_theme_constant_override("margin_top", 8)
	div_wrap.add_theme_constant_override("margin_bottom", 8)
	div_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_wrap.add_child(div)
	left_col.add_child(div_wrap)

	# Clean 2-column stats rows (Hasar / Saldırı/sn / Menzil — kit_v1.py:3187)
	var stats_box := VBoxContainer.new()
	stats_box.name = "TowerStats2Col"
	stats_box.add_theme_constant_override("separation", 6)
	stats_box.mouse_filter = Control.MOUSE_FILTER_STOP
	stats_box.mouse_entered.connect(func():
		var t = hud.game.selected_tower
		if t != null: hud.show_tip(_tower_tip(t), stats_box))
	stats_box.mouse_exited.connect(func(): hud.hide_tip(stats_box))
	for i in 3:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		r.custom_minimum_size = Vector2(0, 22)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kl := S.label("", 14, RU.TEXT_DIM, "medium")
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vl := S.label("", 14, RU.GOLD if i == 0 else RU.INK, "bold")
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(kl)
		r.add_child(vl)
		stats_box.add_child(r)
		_stat_rows.append([kl, vl])
	left_col.add_child(stats_box)

	# Keep hidden tower_info / tower_dps / tower_mana labels alive for tests & tooltips
	hud.tower_info = S.label("", 13, RU.TEXT_DIM, "medium")
	hud.tower_info.visible = false
	left_col.add_child(hud.tower_info)
	hud.tower_dps = S.label("", 12, RU.GOLD, "bold")
	hud.tower_dps.visible = false
	left_col.add_child(hud.tower_dps)
	hud.tower_mana = S.label("", 12, S.MANA.lightened(0.25), "bold")
	hud.tower_mana.visible = false
	left_col.add_child(hud.tower_mana)
	hud.tower_card.visibility_changed.connect(func():
		if not hud.tower_card.visible: hud.hide_tip(stats_box))

	# Right column: VBox separating the mini radial rune wheel from the carved utility bar (no arbitrary y offsets)
	var right_col := VBoxContainer.new()
	right_col.name = "TowerRightCol"
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 10)
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_split.add_child(right_col)

	var right_area := Control.new()
	right_area.name = "MiniRuneArea"
	right_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(right_area)

	_mini_tree = MiniRuneRing.new(hud.game)
	_mini_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	right_area.add_child(_mini_tree)

	hud.sock_slot = Slot.new(hud.game, "socket", -1, Vector2(54, 54))
	hud.sock_slot.hint = "+"
	hud.sock_slot.position = _mini_tree.hub_center - Vector2(27, 27)
	hud.sock_slot.size = Vector2(54, 54)
	hud.sock_slot.on_click = func(_dbl): hud.show_structure_of("tower")
	hud.sock_slot.can_drop = func(d):
		var t = hud.game.selected_tower
		if t == null: return false
		if d.src == "armory": return d.node.has("tower") and hud.game.can_use_tower_body(int(d.idx), t.cell)
		return d.src in ["inv", "output"] and d.node.has("rune")
	hud.sock_slot.on_drop = func(d):
		if d.src == "armory":
			var t = hud.game.selected_tower
			if d.node.has("tower"): hud.game.use_tower_body(int(d.idx), t.cell)
			return
		if d.src == "output":
			hud.game.socket_output(hud.game.selected_tower)
			HW.pop(hud.sock_slot)
			Fx.land(hud.fx_layer, hud.sock_slot.get_global_rect().get_center(), RU.RUNE, 58.0)
			return
		hud.game.socket(hud.game.selected_tower, d.idx)
		HW.pop(hud.sock_slot)
		var rcol: Color = S.FAMILY_TINT.get(str(d.node.get("rune", "")), RU.RUNE)
		Fx.land(hud.fx_layer, hud.sock_slot.get_global_rect().get_center(), rcol, 58.0)
	hud.sock_slot.drop_hint = func(d):
		if d.node.has("tower"): return T.t("body_place_hint")
		return T.t("drop_socket") if hud.game.selected_tower and hud.game.selected_tower.rune == null else T.t("drop_swap")
	hud.sock_slot.tooltip_fn = func(): return hud.tips.tip_for(hud.game.selected_tower.rune if hud.game.selected_tower else null)
	right_area.add_child(hud.sock_slot)

	# Clean recessed utility bar (flat mini controls with zero 3D-lip overhang inside the pill!)
	var tool_pill := PanelContainer.new()
	tool_pill.name = "TowerUtilityPill"
	tool_pill.custom_minimum_size = Vector2(0, 34)
	tool_pill.add_theme_stylebox_override("panel", RU.flat_box(RU.WELL, Color("#3A3D52", 0.72), 6, Vector4(8, 4, 6, 4), 1))
	right_col.add_child(tool_pill)

	var mini_tools := HBoxContainer.new()
	mini_tools.name = "TowerUtilityRow"
	mini_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	mini_tools.add_theme_constant_override("separation", 6)
	tool_pill.add_child(mini_tools)

	hud.tower_name = S.label("", 12, RU.TEXT_DIM, "bold")
	hud.tower_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.tower_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud.tower_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.tower_name.clip_text = true
	hud.tower_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mini_tools.add_child(hud.tower_name)

	remove_btn = _mini_pill_button(func(t):
		if hud.game.unsocket(t):
			Fx.pop(hud.sock_slot, 0.10), func(_t): return T.t("remove"), Vector2(26, 24))
	remove_btn.name = "RemoveRuneBtn"
	var rem_ic := RU.sigil_icon("minus", 13.0, RU.INK, RU.GROOVE, 2.8)
	rem_ic.set_anchors_preset(Control.PRESET_CENTER)
	rem_ic.offset_left = -6.5; rem_ic.offset_right = 6.5
	rem_ic.offset_top = -6.5; rem_ic.offset_bottom = 6.5
	remove_btn.add_child(rem_ic)
	mini_tools.add_child(remove_btn)

	policy_btn = _mini_pill_button(func(t): _policy_click(t), func(t): return _policy_tip(t), Vector2(68, 24))
	policy_btn.name = "PolicyBtn"
	policy_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	policy_btn.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	policy_btn.add_theme_font_size_override("font_size", 11)
	mini_tools.add_child(policy_btn)

	# Region 2: Dedicated Footer Container with clear top spacing & full dark-well containment
	var footer := MarginContainer.new()
	footer.name = "TowerFooter"
	footer.add_theme_constant_override("margin_top", 14)
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(footer)

	details_btn = _action("", "stone", func(t): hud.tower_details.open(t), func(_t): return T.t("details_open"))
	details_btn.name = "TowerDetailsBtn"
	sell_btn = _action("", "danger", func(t): hud.game.sell_tower(t), func(t): return T.t("sell_refund", {"n": hud.game.economy.tower_refund(t)}))
	sell_btn.name = "TowerSellBtn"

	var actions := HBoxContainer.new()
	actions.name = "TowerFooterActions"
	actions.add_theme_constant_override("separation", 14)
	footer.add_child(actions)

	details_btn.text = RU.upper_tr(T.t("details_short"))
	details_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_btn.custom_minimum_size = Vector2(176, 40)
	details_btn.add_theme_font_size_override("font_size", 14)
	actions.add_child(details_btn)

	sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_btn.custom_minimum_size = Vector2(176, 40)
	sell_btn.add_theme_font_size_override("font_size", 14)
	actions.add_child(sell_btn)


## Crisp flat carved mini-button for compact utility rows (no 3D brick overhang past its recessed pill).
func _mini_pill_button(act: Callable, tip: Callable, sz: Vector2) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb_n := RU.flat_box(RU.FIELD_LIT, Color("#5A607A", 0.9), 4, Vector4(6, 2, 6, 2), 1)
	var sb_h := RU.flat_box(RU.FIELD_LIT.lightened(0.10), RU.GOLD_DIM, 4, Vector4(6, 2, 6, 2), 1)
	var sb_p := RU.flat_box(RU.WELL, RU.GOLD, 4, Vector4(6, 2, 6, 2), 1)
	var sb_d := RU.flat_box(Color("#222433", 0.7), Color("#3A3D50", 0.55), 4, Vector4(6, 2, 6, 2), 1)
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("hover_pressed", sb_p)
	b.add_theme_stylebox_override("disabled", sb_d)
	b.add_theme_stylebox_override("focus", sb_n)
	for ck in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(ck, RU.INK)
	b.add_theme_color_override("font_disabled_color", RU.TEXT_MUTED)
	b.add_theme_font_override("font", S.font("head"))
	b.add_theme_font_size_override("font_size", 11)
	RU.attach_button_fx(b, false)
	b.pressed.connect(func():
		var t = hud.game.selected_tower
		if t != null and is_instance_valid(t): act.call(t))
	b.mouse_entered.connect(func():
		var t = hud.game.selected_tower
		if t != null: hud.show_tip(tip.call(t), b))
	b.mouse_exited.connect(func(): hud.hide_tip(b))
	return b


func _action(icon: String, kind: String, act: Callable, tip: Callable) -> Button:
	var b := Button.new()
	V8.skin_button(b, kind)
	b.custom_minimum_size = Vector2(36, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if icon != "":
		b.icon = UISkin.tex(icon)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 18)
	b.add_theme_font_override("font", S.font("head"))
	b.add_theme_font_size_override("font_size", 14)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		var t = hud.game.selected_tower
		if t != null and is_instance_valid(t): act.call(t))
	b.mouse_entered.connect(func():
		var t = hud.game.selected_tower
		if t != null: hud.show_tip(tip.call(t), b))
	b.mouse_exited.connect(func(): hud.hide_tip(b))
	return b


func refresh(t) -> void:
	var Bodies := preload("res://scripts/bodies.gd")
	var HT := preload("res://ui/hud_towers.gd")
	var rarity: String = Bodies.rarity(t.body_id) if t.body_id != "" else t.rarity
	var item: Dictionary = {"tower": t.body_id, "grade": clampi(int(t.body_grade), 1, 5)} if t.body_id != "" else {"tower": t.tower_class, "rarity": rarity}
	_hero_slot.set_item(item)
	class_label.text = RU.upper_tr(HT.body_name(t.body_id)) if t.body_id != "" else RU.upper_tr(T.t("class_" + t.tower_class))
	_fit_label(class_label, NAME_MAX_FONT, NAME_MIN_FONT, LEFT_W)
	rarity_label.text = RU.upper_tr(T.t("rarity_" + rarity))
	rarity_label.add_theme_color_override("font_color", V8.RARITY.get(rarity, S.TEXT))
	if t.body_id != "":
		var row: Dictionary = hud.game.damage_ledger.row(t.tid, "wave")
		var dmg_val: String = DamagePanel._num(float(row.total))
		var aps_val: String = RU.fmt_dec(Bodies.aps(t.body_id, t.body_grade), 2)
		var rng_val: String = RU.fmt_dec(t.range_tiles(), 1)
		_stat_rows[0][0].text = T.t("v8_stat_damage")
		_stat_rows[0][1].text = dmg_val
		_stat_rows[1][0].text = T.t("v8_stat_aps")
		_stat_rows[1][1].text = aps_val
		_stat_rows[2][0].text = T.t("v8_stat_range")
		_stat_rows[2][1].text = rng_val
		hud.tower_info.text = "%s %s\n%s %s\n%s %s · %s %s" % [
			T.t("v8_stat_rune_power"), RU.fmt_dec(Bodies.rune_mult(t.body_id, t.body_grade), 2),
			T.t("v8_stat_aps"), aps_val,
			T.t("v8_stat_damage"), dmg_val,
			T.t("v8_stat_real"), DamagePanel._num(float(row.real))]
	else:
		var cls: Dictionary = preload("res://scripts/towers.gd").data().classes.get(t.tower_class, {})
		var atk_val := RU.fmt_dec(float(t.rolls.get("attack", 1.0)) * float(cls.get("attack", 1.0)), 2) + "×"
		var pwr_val := RU.fmt_dec(float(t.rolls.get("power", 1.0)) * float(cls.get("power", 1.0)), 2) + "×"
		var rng_val := RU.fmt_dec(t.range_tiles(), 1)
		_stat_rows[0][0].text = T.t("v8_stat_attack")
		_stat_rows[0][1].text = atk_val
		_stat_rows[1][0].text = T.t("v8_stat_power")
		_stat_rows[1][1].text = pwr_val
		_stat_rows[2][0].text = T.t("v8_stat_range")
		_stat_rows[2][1].text = rng_val
		hud.tower_info.text = "%s %s\n%s %s\n%s %s" % [
			T.t("v8_stat_attack"), atk_val,
			T.t("v8_stat_power"), pwr_val,
			T.t("v8_stat_range"), rng_val]
	remove_btn.disabled = t.rune == null
	policy_btn.visible = hud.game.policies_open() or t.role() == "supporter"
	# Supporter: the same button switches Dost/Düşman (the player's only choice; targets are automatic)
	policy_btn.text = T.t("support_mode_" + str(t.support_mode)) if t.role() == "supporter" else T.t("target_policy_" + str(t.target_policy))
	_fit_button(policy_btn, 11, 9)
	sell_btn.text = "%s · %d" % [RU.upper_tr(T.t("sell")), hud.game.economy.tower_refund(t)]
	_mini_tree.tower = t
	_mini_tree.queue_redraw()


func _policy_click(t) -> void:
	var g = hud.game
	if t.role() == "supporter":
		var ms: Array = preload("res://scripts/support/support_data.gd").modes()
		g.set_support_mode(t, ms[(ms.find(str(t.support_mode)) + 1) % ms.size()])
		Fx.pop(policy_btn, 0.08)
		if hud.tip_owner == policy_btn:
			hud.show_tip(_policy_tip(t), policy_btn)
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		g.set_run_policy(str(t.target_policy))
		return
	var pols: Array = g.tower_policies(t)
	var next: String = pols[(pols.find(str(t.target_policy)) + 1) % pols.size()]
	if Input.is_key_pressed(KEY_SHIFT) and g.bulk_policy_ready():
		g.bulk_set_policy(next)
	else:
		g.set_tower_policy(t, next)
	Fx.pop(policy_btn, 0.08)
	if hud.tip_owner == policy_btn:
		hud.show_tip(_policy_tip(t), policy_btn)


func _policy_tip(t) -> String:
	var g = hud.game
	if t.role() == "supporter":
		return T.t("support_mode_tip", {"p": T.t("support_mode_" + str(t.support_mode))})
	var lines: Array = [T.t("target_policy_tip", {"p": T.t("target_policy_" + str(t.target_policy))})]
	if g.spec_fx != null and g.spec_fx.has("target.run_default"):
		lines.append(T.t("target_policy_tip_default"))
	if g.bulk_policy_ready():
		lines.append(T.t("target_policy_tip_bulk"))
	return "\n".join(lines)


func _tower_tip(t) -> String:
	if t.body_id != "":
		return preload("res://ui/merchant_skin.gd").body_tip({"tower": t.body_id, "grade": t.body_grade})
	return preload("res://ui/merchant_skin.gd").body_tip({"tower": t.tower_class, "rarity": t.rarity, "rolls": t.rolls}, t.tower_class == "sharpshooter" and t.rolls.is_empty())


func _bind_tip(control: Control, describe: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.mouse_entered.connect(func():
		var tower = hud.game.selected_tower
		if is_instance_valid(tower): hud.show_tip(describe.call(tower), control))
	control.mouse_exited.connect(func(): hud.hide_tip(control))


## Shrinks a label from max_fs toward min_fs until it fits `w` with the real font; past min_fs it wraps (full name stays in the tooltip).
static func _fit_label(l: Label, max_fs: int, min_fs: int, w: float) -> void:
	var f: Font = l.get_theme_font("font")
	var fs := max_fs
	while fs > min_fs and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		fs -= 1
	l.add_theme_font_size_override("font_size", fs)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w else TextServer.AUTOWRAP_OFF


## Fits a short button label cleanly inside the utility pill without pushing siblings out.
static func _fit_button(b: Button, max_fs: int, min_fs: int) -> void:
	var f: Font = b.get_theme_font("font")
	var fs := max_fs
	while fs > min_fs and f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 56.0:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
	b.custom_minimum_size.x = clampf(ceilf(f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 16.0, 62.0, 82.0)
