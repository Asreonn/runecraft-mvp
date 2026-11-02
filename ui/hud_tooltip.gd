extends RefCounted
## Short loot-style tooltip for runes; never covers its slot, hidden while the inspector is open.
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


func _tooltip() -> void:
	hud.tip = PanelContainer.new()
	hud.tip.add_theme_stylebox_override("panel", UISkin.box("plaque", Vector4(22, 22, 22, 22), Vector4(18, 14, 18, 14)))
	hud.tip.custom_minimum_size = Vector2(348, 0)
	hud.tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tip.visible = false
	hud.tip_text = RichTextLabel.new()
	hud.tip_text.bbcode_enabled = true
	hud.tip_text.fit_content = true
	hud.tip_text.custom_minimum_size = Vector2(312, 0)
	hud.tip_text.add_theme_font_override("normal_font", S.font("body"))
	hud.tip_text.add_theme_font_override("bold_font", S.font("bold"))
	hud.tip_text.add_theme_font_size_override("normal_font_size", 14)
	hud.tip_text.add_theme_font_size_override("bold_font_size", 16)
	hud.tip_text.add_theme_color_override("default_color", S.TEXT_DIM)
	hud.tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.tip.add_child(hud.tip_text)
	hud.root.add_child(hud.tip)


func tip_for(node) -> String:
	if node == null:
		return ""
	if node.has("tower"):
		return preload("res://ui/merchant_skin.gd").body_tip(node)
	if node.has("passive"):
		return preload("res://ui/hud_towers.gd").passive_tip(node)
	var rl = hud.game.rl
	var g := int(node.grade)
	var out := "[b][color=#%s]%s[/color][/b]\n" % [RV.grade_color(g).lerp(S.TRIM_LIGHT, 0.4).to_html(false), rl.node_label(node)]
	out += "[color=#8C877D]%s[/color]" % rl.rune_identity(node.rune)
	var lines := []
	var locked := []
	for a in hud.game.spec.runes[node.rune].abilities:
		if int(a.grade) > g:
			locked.append(T.t("grade_short", {"g": int(a.grade)}))
			continue
		var kids: Array = node.grafts.get(a.id, [])
		if kids.is_empty():
			continue
		var names := []
		for k in rl.sorted_kids(kids):
			names.append(rl.node_label(k))
		lines.append("[color=#7FE3F0]◆[/color] %s [color=#8C877D]←[/color] [color=#9FD3FF]%s[/color]" % [rl.ability_name(node.rune, a.id), ", ".join(names)] + "\n[color=#C4BEB0]%s[/color]" % rl.slot_trigger(node.rune, a.id))
	if not lines.is_empty():
		out += "\n" + "\n".join(lines.slice(0, 4))
		if lines.size() > 4:
			out += "\n[color=#8C877D]%s[/color]" % T.t("tip_more", {"n": lines.size() - 4})
	if not locked.is_empty():
		out += "\n[color=#6E6A78]◇ %s[/color]" % T.t("tip_locked", {"list": ", ".join(locked)})
	out += "\n[color=#7FE3F0]%s[/color]" % T.t("tip_inspect")
	return out


func show_tip(text: String, owner: Control) -> void:
	if text == "" or hud.inspector.visible:
		return
	hud.tip_owner = owner
	hud.tip_text.text = text
	hud.tip.visible = true
	hud.tip.modulate.a = 0.0
	hud.create_tween().tween_property(hud.tip, "modulate:a", 1.0, 0.12)
	var vp: Vector2 = hud.root.get_viewport_rect().size
	# never taller than the screen: the text scrolls inside (it is short by construction anyway)
	hud.tip_text.custom_minimum_size = Vector2(312, 0)
	hud.tip.reset_size()
	var max_h := vp.y * 0.6
	if hud.tip.size.y > max_h:
		hud.tip_text.fit_content = false
		hud.tip_text.custom_minimum_size = Vector2(312, max_h - 28)
		hud.tip.size = Vector2(hud.tip.size.x, max_h)
	else:
		hud.tip_text.fit_content = true
	var r := owner.get_global_rect()
	var p = Vector2(r.position.x - hud.tip.size.x - 12, r.position.y)
	if p.x < 8:
		p.x = r.end.x + 12
	if p.x + hud.tip.size.x > vp.x - 8:
		p.x = vp.x - 8 - hud.tip.size.x
	p.y = clampf(p.y, 8, maxf(8.0, vp.y - hud.tip.size.y - 8))
	hud.tip.position = p.round()


func hide_tip(owner: Control) -> void:
	if hud.tip_owner == owner:
		hud.tip.visible = false
		hud.tip_owner = null
