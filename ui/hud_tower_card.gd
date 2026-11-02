extends RefCounted
## Selected-tower card (bottom left): socket, name, DPS / mana. Remove / Sell and passive slots live below
## the selected tower; the full rune inspector remains available by right-clicking its socket.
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


func _tower_card() -> void:
	# bottom-left card: socket on its grade light · name (ellipsis when long) · DPS / mana row.
	# Everything sits in containers inside the 9-slice, so long names or big numbers never leave the card.
	hud.tower_card = Control.new()
	hud.tower_card.anchor_top = 1.0; hud.tower_card.anchor_bottom = 1.0
	hud.tower_card.offset_left = 16; hud.tower_card.offset_right = 456; hud.tower_card.offset_top = -196; hud.tower_card.offset_bottom = -16
	hud.root.add_child(hud.tower_card)
	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", UISkin.box("card_tower", Vector4(34, 34, 34, 34)))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.tower_card.add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 24)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tower_card.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	m.add_child(h)
	hud.sock_slot = Slot.new(hud.game, "socket", -1, Vector2(80, 80))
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
	h.add_child(hud.sock_slot)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	hud.tower_name = S.label("", 20, S.TRIM_LIGHT, "head")
	hud.tower_name.clip_text = true
	hud.tower_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud.tower_name.custom_minimum_size = Vector2(120, 0)
	v.add_child(hud.tower_name)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 14)
	hud.tower_dps = S.label("", 14, S.GOLD, "bold")
	hud.tower_mana = S.label("", 14, S.MANA.lightened(0.25), "bold")
	sh.add_child(hud.tower_dps); sh.add_child(hud.tower_mana)
	v.add_child(sh)
	hud.tower_info = S.label("", 12, S.TEXT_MUTED)
	hud.tower_info.clip_text = false
	hud.tower_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud.tower_info.custom_minimum_size = Vector2(200, 0)
	hud.tower_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.tower_info.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.tower_info.mouse_entered.connect(func():
		var t = hud.game.selected_tower
		if t != null: hud.show_tip(_tower_tip(t), hud.tower_info))
	hud.tower_info.mouse_exited.connect(func(): hud.hide_tip(hud.tower_info))
	hud.tower_card.visibility_changed.connect(func():
		if not hud.tower_card.visible: hud.hide_tip(hud.tower_info))
	v.add_child(hud.tower_info)
	h.add_child(v)


func refresh(t) -> void:
	hud.tower_info.text = "%s · %s\n%s" % [T.t("class_" + t.tower_class), T.t("rarity_" + t.rarity), preload("res://ui/merchant_skin.gd").body_stats({"rolls": t.rolls})]
	hud.tower_info.visible = true
	hud.tower_info.tooltip_text = ""
	if hud.tip_owner == hud.tower_info:
		hud.show_tip(_tower_tip(t), hud.tower_info)

func _tower_tip(t) -> String:
	var text: String = preload("res://ui/merchant_skin.gd").body_stats({"rolls": t.rolls}) + "\n" + T.t("class_desc_" + t.tower_class)
	if t.kind in ["volcano", "golem", "hive", "meteor"]:
		text += "\n" + T.t("summon_class_note")
	return text
