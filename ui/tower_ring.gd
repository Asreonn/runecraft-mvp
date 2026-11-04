extends Control
## Selected tower actions live below its base in screen space. The automatic bottom-left card carries
## the tower identity; this strip only contains Remove rune, Sell and the existing passive drop targets.

const Towers := preload("res://scripts/towers.gd")
const Slot := preload("res://ui/slot.gd")
const HT := preload("res://ui/hud_towers.gd")
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const COIN := 48.0
const ARC := [Vector2(-82, 0), Vector2(34, 0), Vector2(-24, 0)]

var hud
var game
var buttons: Array[Button] = []
var sell_lbl: Label
var passive_slots: Array = []
var _tower = null
var _hover := -1


func setup(h) -> void:
	hud = h
	game = h.game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	var defs := [["remove", func(): game.unsocket(_tower)],
		["sell", func(): game.sell_tower(_tower)],
		["bag", func(): hud.select_tab("craft", false)]]
	for i in defs.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(COIN, COIN)
		b.size = Vector2(COIN, COIN)
		preload("res://ui/style_v8.gd").skin_button(b, "danger" if i == 1 else "stone")
		b.icon = UISkin.tex("icon_link" if i == 2 else "icon_act_" + defs[i][0])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 24)
		b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))
		b.focus_mode = Control.FOCUS_NONE
		var cb: Callable = defs[i][1]
		b.pressed.connect(func():
			if _tower != null and is_instance_valid(_tower):
				cb.call())
		var k := i
		b.mouse_entered.connect(func():
			_hover = k
			HW.pop(b, 1.08)
			hud.show_tip(T.t("remove") if k == 0 else (T.t("passive_equip") if k == 2 else T.t("sell_refund", {"n": game.economy.tower_refund(_tower)})), b))
		b.mouse_exited.connect(func():
			if _hover == k:
				_hover = -1
				hud.hide_tip(b))
		add_child(b)
		buttons.append(b)
	sell_lbl = S.label("", 12, Color.WHITE, "bold")
	sell_lbl.add_theme_color_override("font_outline_color", Color("#100F14"))
	sell_lbl.add_theme_constant_override("outline_size", 5)
	sell_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := HW.tex_rect("badge8", Vector2(58, 24))
	badge.position = Vector2(-5, 40)
	buttons[1].add_child(badge)
	buttons[1].add_child(sell_lbl)
	visible = false


## Called by the HUD on every refresh (selection, rune, money changed).
func refresh() -> void:
	var t = game.selected_tower
	if t != _tower:
		_tower = t
		_hover = -1
		if t != null:
			_pop_in()
	visible = t != null
	if t == null:
		return
	buttons[0].disabled = t.rune == null
	_passives()
	sell_lbl.text = "+%d" % game.economy.tower_refund(t)


func _pop_in() -> void:
	for i in buttons.size():
		var b := buttons[i]
		b.pivot_offset = Vector2(COIN, COIN) * 0.5
		b.scale = Vector2(0.3, 0.3)
		b.modulate.a = 0.0
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "scale", Vector2.ONE, 0.22).set_delay(0.03 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.12).set_delay(0.03 * i)


func _process(_dt: float) -> void:
	if not visible:
		return
	if _tower == null or not is_instance_valid(_tower) or game.cam == null:
		visible = false
		return
	# Anchor to the foot of the tower, so neither rune nor silhouette is covered.
	var a: Vector2 = hud.viewport_to_ui(game.cam.unproject_position(_tower.global_position)) + Vector2(0, 18)
	var vp: Vector2 = hud.ui_rect().size
	var free_right: float = vp.x - (32.0 if hud.panel_collapsed else hud.PANEL_W + 16.0)
	var half_w := maxf(84, float(passive_slots.size()) * 25)
	a.x = clampf(a.x, half_w + 8, maxf(half_w + 8, free_right - half_w - 8))
	var strip_h := 106.0 if not passive_slots.is_empty() else COIN
	a.y = clampf(a.y, 110, vp.y - strip_h - 8)
	var strip := Rect2(a - Vector2(half_w, 0), Vector2(half_w * 2, strip_h))
	if hud.tower_card != null and hud.tower_card.visible and strip.intersects(hud.tower_card.get_global_rect()):
		a.x = minf(free_right - half_w - 8, hud.tower_card.get_global_rect().end.x + half_w + 8)
	for i in buttons.size():
		buttons[i].position = (a + ARC[i]).round()
	for i in passive_slots.size():
		passive_slots[i].position = (a + Vector2((float(i) - float(passive_slots.size() - 1) * 0.5) * 50 - 22, 62)).round()
	sell_lbl.position = Vector2((COIN - sell_lbl.size.x) * 0.5, 42)


func _passives() -> void:
	if passive_slots.size() != _tower.passives.size():
		for sl in passive_slots:
			sl.queue_free()
		passive_slots.clear()
		for i in _tower.passives.size():
			var sl := Slot.new(game, "passive", i, Vector2(44, 44))
			sl.size = Vector2(44, 44)
			sl.hint = "+"
			sl.can_drop = func(d): return d.src == "armory" and Towers.passive_ok(d.node)
			sl.on_drop = func(d): game.equip_passive(_tower, i, int(d.idx))
			sl.drop_hint = func(_d): return T.t("passive_equip")
			sl.tooltip_fn = func(): return HT.passive_tip(_tower.passives[i], _tower) if _tower.passives[i] != null else T.t("passive_empty")
			add_child(sl)
			passive_slots.append(sl)
	var source: Dictionary = game.rl.compile_recipe(_tower.rune) if _tower.rune != null else {}
	for i in passive_slots.size():
		var item = _tower.passives[i]
		passive_slots[i].set_node(item)
		passive_slots[i].no_effect = item != null and not Towers.has_effect(source, item)
