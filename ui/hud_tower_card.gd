extends RefCounted
## Selected-tower card (bottom left): socket, name, DPS / mana, passive slots and the tower actions Remove rune / Sell
## (user, 2026-11-04: actions belong in this inspect panel, not in the world under the tower); the full rune inspector
## remains available by right-clicking its socket.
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
var content: VBoxContainer
var margin: MarginContainer
var class_icon: TextureRect
var class_label: Label
var rarity_label: Label
var passive_slots: Array = []
var remove_btn: Button
var sell_btn: Button


func _init(h) -> void:
	hud = h


func _tower_card() -> void:
	# bottom-left card: socket on its grade light · name (ellipsis when long) · DPS / mana row.
	# Everything sits in containers inside the 9-slice, so long names or big numbers never leave the card.
	hud.tower_card = Control.new()
	hud.tower_card.anchor_top = 1.0; hud.tower_card.anchor_bottom = 1.0
	hud.tower_card.offset_left = 24; hud.tower_card.offset_right = 356; hud.tower_card.offset_top = -206; hud.tower_card.offset_bottom = -24
	hud.root.add_child(hud.tower_card)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", preload("res://ui/style_v8.gd").box("hud8_tower"))
	preload("res://ui/stone_decor.gd").attach(bg, "moss", "tower_card")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.tower_card.add_child(bg)
	var m := MarginContainer.new()
	margin = m
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 26)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tower_card.add_child(m)
	var layout := VBoxContainer.new()
	content = layout
	layout.add_theme_constant_override("separation", 9) # Godot display font line is 3 px taller than Penpot's header
	m.add_child(layout)
	var class_row := HBoxContainer.new()
	class_row.add_theme_constant_override("separation", 10)
	class_icon = HW.icon("tower", 28)
	_bind_tip(class_icon, func(t): return _tower_tip(t))
	class_row.add_child(class_icon)
	class_label = S.label("", 22, S.TRIM_LIGHT, "head")
	class_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_label.clip_text = true
	class_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bind_tip(class_label, func(t): return _tower_tip(t))
	class_row.add_child(class_label)
	layout.add_child(class_row)
	rarity_label = S.label("", 12)
	rarity_label.visible = false
	class_row.add_child(rarity_label)
	remove_btn = _action("icon_act_remove", "stone", func(t): hud.game.unsocket(t), func(_t): return T.t("remove"))
	class_row.add_child(remove_btn)
	sell_btn = _action("icon_act_sell", "danger", func(t): hud.game.sell_tower(t), func(t): return T.t("sell_refund", {"n": hud.game.economy.tower_refund(t)}))
	sell_btn.custom_minimum_size = Vector2(70, 30)
	sell_btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT          # icon + refund text side by side (centred icon hides text)
	sell_btn.add_theme_constant_override("h_separation", 4)
	sell_btn.add_theme_font_size_override("font_size", 13)
	class_row.add_child(sell_btn)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	layout.add_child(h)
	var socket_column := VBoxContainer.new()
	socket_column.add_theme_constant_override("separation", 4)
	h.add_child(socket_column)
	hud.sock_slot = Slot.new(hud.game, "socket", -1, Vector2(72, 72))
	hud.sock_slot.hint = "+"
	hud.sock_slot.on_click = func(_dbl): hud.show_structure_of("tower")
	hud.sock_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud.sock_slot.can_drop = func(d):
		var t = hud.game.selected_tower
		if t == null:
			return false
		if d.src == "armory":
			return hud.game.can_use_tower_body(int(d.idx), t.cell) if d.node.has("tower") else preload("res://ui/hud_armory.gd").passive_slot(t) >= 0
		return d.src in ["inv", "output"] and d.node.has("rune")
	hud.sock_slot.on_drop = func(d):
		if d.src == "armory":
			var t = hud.game.selected_tower
			if d.node.has("tower"):
				hud.game.use_tower_body(int(d.idx), t.cell)
			else:
				hud.game.equip_passive(t, preload("res://ui/hud_armory.gd").passive_slot(t), int(d.idx))
			return
		if d.src == "output":
			hud.game.socket_output(hud.game.selected_tower)
			return
		hud.game.socket(hud.game.selected_tower, d.idx)
		HW.pop(hud.sock_slot)
	hud.sock_slot.drop_hint = func(d):
		if d.node.has("tower"):
			return T.t("body_place_hint")
		if d.node.has("passive"):
			return T.t("passive_equip")
		return T.t("drop_socket") if hud.game.selected_tower and hud.game.selected_tower.rune == null else T.t("drop_swap")
	hud.sock_slot.tooltip_fn = func(): return hud.tips.tip_for(hud.game.selected_tower.rune if hud.game.selected_tower else null)
	socket_column.add_child(hud.sock_slot)
	hud.tower_name = S.label("", 12, S.TRIM_LIGHT, "medium")
	hud.tower_name.clip_text = true
	hud.tower_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud.tower_name.custom_minimum_size = Vector2(72, 16)
	hud.tower_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	socket_column.add_child(hud.tower_name)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	hud.tower_info = S.label("", 12, S.TEXT_DIM)
	hud.tower_info.clip_text = true
	hud.tower_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud.tower_info.custom_minimum_size = Vector2(124, 0)
	# explicit lines, no autowrap: an autowrapped Label in this VBox collapses to 1 px and the stats vanish
	hud.tower_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud.tower_info.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.tower_info.mouse_entered.connect(func():
		var t = hud.game.selected_tower
		if t != null: hud.show_tip(_tower_tip(t), hud.tower_info))
	hud.tower_info.mouse_exited.connect(func(): hud.hide_tip(hud.tower_info))
	hud.tower_card.visibility_changed.connect(func():
		if not hud.tower_card.visible: hud.hide_tip(hud.tower_info))
	v.add_child(hud.tower_info)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 14)
	hud.tower_dps = S.label("", 14, S.GOLD, "bold")
	hud.tower_dps.clip_text = true
	hud.tower_dps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.tower_mana = S.label("", 14, S.MANA.lightened(0.25), "bold")
	hud.tower_mana.clip_text = true
	hud.tower_mana.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bind_tip(hud.tower_dps, func(_t): return T.t("inspect_dps_help"))
	_bind_tip(hud.tower_mana, func(_t): return T.t("inspect_mana_help"))
	sh.add_child(hud.tower_dps); sh.add_child(hud.tower_mana)
	v.add_child(sh)

	var passives := VBoxContainer.new()
	passives.add_theme_constant_override("separation", 6)
	for i in 2:
		var slot := Slot.new(hud.game, "passive", i, Vector2(44, 44))
		slot.hint = "+"
		slot.can_drop = func(d): return hud.game.selected_tower != null and i < hud.game.selected_tower.passives.size() and d.src == "armory" and preload("res://scripts/towers.gd").passive_ok(d.node)
		slot.on_drop = func(d): hud.game.equip_passive(hud.game.selected_tower, i, int(d.idx))
		slot.tooltip_fn = func(): return hud.tips.tip_for(hud.game.selected_tower.passives[i], hud.game.selected_tower) if hud.game.selected_tower != null and i < hud.game.selected_tower.passives.size() and hud.game.selected_tower.passives[i] != null else T.t("passive_empty")
		passives.add_child(slot)
		passive_slots.append(slot)
	h.add_child(passives)


func _action(icon: String, kind: String, act: Callable, tip: Callable) -> Button:
	var b := Button.new()
	preload("res://ui/style_v8.gd").skin_button(b, kind)
	b.custom_minimum_size = Vector2(30, 30)                      # no taller than the title row: the card never overflows
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.icon = UISkin.tex(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 16)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		var t = hud.game.selected_tower
		if t != null and is_instance_valid(t):
			act.call(t))
	b.mouse_entered.connect(func():
		var t = hud.game.selected_tower
		if t != null: hud.show_tip(tip.call(t), b))
	b.mouse_exited.connect(func(): hud.hide_tip(b))
	return b


func refresh(t) -> void:
	class_icon.texture = UISkin.tex("icon_cl_" + str(t.tower_class))
	class_label.text = T.t("class_" + t.tower_class)
	rarity_label.text = T.t("rarity_" + t.rarity)
	rarity_label.add_theme_color_override("font_color", preload("res://ui/style_v8.gd").RARITY.get(t.rarity, S.TEXT))
	class_icon.modulate = preload("res://ui/style_v8.gd").RARITY.get(t.rarity, S.TEXT).lightened(0.15)
	var cls: Dictionary = preload("res://scripts/towers.gd").data().classes.get(t.tower_class, {})
	hud.tower_info.text = "%s %.2f×\n%s %.2f×\n%s %.2f" % [T.t("v8_stat_attack"), float(t.rolls.get("attack", 1.0)) * float(cls.get("attack", 1.0)), T.t("v8_stat_power"), float(t.rolls.get("power", 1.0)) * float(cls.get("power", 1.0)), T.t("v8_stat_range"), t.range_tiles()]
	for i in passive_slots.size():
		passive_slots[i].locked = i >= t.passives.size()
		passive_slots[i].set_node(t.passives[i] if i < t.passives.size() else null)
	remove_btn.disabled = t.rune == null
	sell_btn.text = "+%d" % hud.game.economy.tower_refund(t)
	hud.tower_info.visible = true
	hud.tower_info.tooltip_text = ""
	if hud.tip_owner == hud.tower_info:
		hud.show_tip(_tower_tip(t), hud.tower_info)

func _tower_tip(t) -> String:
	return preload("res://ui/merchant_skin.gd").body_tip({"tower": t.tower_class, "rarity": t.rarity, "rolls": t.rolls}, t.tower_class == "sharpshooter" and t.rolls.is_empty())

func _bind_tip(control: Control, describe: Callable) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_STOP
	control.mouse_entered.connect(func():
		var tower = hud.game.selected_tower
		if is_instance_valid(tower): hud.show_tip(describe.call(tower), control))
	control.mouse_exited.connect(func(): hud.hide_tip(control))
