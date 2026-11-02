extends Control
## Options of the selected tower, shown in the game world around the tower itself (user, 2026-11-01): a name plate
## above it and three carved stone medallions in an arc — Inspect, Remove rune, Sell (Penpot "Kit v6 · world tower
## actions": rcui / act_*, icon_act_*, act_plate). It follows the tower on screen
## every frame (pan, zoom, Q/E turns) and stays inside the free part of the screen. Hovering a button names the
## action on the plate. The bottom-left tower card stays (rune socket drop target, details).

const Towers := preload("res://scripts/towers.gd")
const Slot := preload("res://ui/slot.gd")
const HT := preload("res://ui/hud_towers.gd")
const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")
const RV := preload("res://ui/rune_view.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")
const COIN := 56.0
const ARC := [Vector2(-68, 14), Vector2(0, 0), Vector2(68, 14)]     # inspect · remove · sell, above the rune

var hud
var game
var plate: PanelContainer
var plate_lbl: Label
var plate_icon: TextureRect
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
	plate = PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UISkin.box("act_plate", Vector4(14, 10, 14, 12), Vector4(16, 5, 16, 9)))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_lbl = S.label("", 15, S.TRIM_LIGHT, "bold")
	plate_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate_row := HBoxContainer.new()
	plate_row.add_theme_constant_override("separation", 6)
	plate_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_icon = TextureRect.new()             # the tower's class (Penpot rcui / icon_class_*)
	plate_icon.custom_minimum_size = Vector2(20, 20)
	plate_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_row.add_child(plate_icon)
	plate_row.add_child(plate_lbl)
	plate.add_child(plate_row)
	add_child(plate)
	var defs := [["inspect", func(): hud.inspect(_tower.rune, {"kind": "tower", "tower": _tower})],
		["remove", func(): game.unsocket(_tower)],
		["sell", func(): game.sell_tower(_tower)]]
	for i in defs.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(COIN, COIN)
		b.size = Vector2(COIN, COIN)
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, UISkin.box("act_" + st, Vector4(16, 16, 16, 16)))
		b.add_theme_stylebox_override("hover_pressed", UISkin.box("act_pressed", Vector4(16, 16, 16, 16)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.icon = UISkin.tex("icon_act_" + defs[i][0])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 38)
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
			_label())
		b.mouse_exited.connect(func():
			if _hover == k:
				_hover = -1
				_label())
		add_child(b)
		buttons.append(b)
	sell_lbl = S.label("", 12, Color.WHITE, "bold")
	sell_lbl.add_theme_color_override("font_outline_color", Color("#100F14"))
	sell_lbl.add_theme_constant_override("outline_size", 5)
	sell_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons[2].add_child(sell_lbl)
	visible = false


func _label() -> void:
	if _tower == null:
		return
	if _hover >= 0:
		plate_icon.visible = false
		plate_lbl.text = [T.t("inspect"), T.t("remove"), T.t("sell_refund", {"n": game.economy.tower_refund(_tower)})][_hover]
		plate_lbl.add_theme_color_override("font_color", S.TRIM_LIGHT)
		return
	plate_icon.visible = true
	plate_icon.texture = UISkin.tex("icon_class_" + _tower.tower_class)
	plate_lbl.text = "%s · %s" % [T.t("class_" + _tower.tower_class), T.t("rarity_" + _tower.rarity)]
	plate_lbl.add_theme_color_override("font_color", RV.grade_color(int(Towers.data().rarities[_tower.rarity].grade)).lerp(S.TRIM_LIGHT, 0.45))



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
	buttons[1].disabled = t.rune == null
	_passives()
	sell_lbl.text = "+%d" % game.economy.tower_refund(t)
	_label()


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
	# anchor: just above the rune; keep the whole ring inside the free screen (left of the right panel)
	var a: Vector2 = game.cam.unproject_position(_tower.global_position + Vector3(0, _tower.RUNE_Y + 0.75, 0))
	var vp := get_viewport_rect().size
	var free_right: float = vp.x - (32.0 if hud.panel_collapsed else hud.PANEL_W + 16.0)             # left edge of the right panel
	a.x = clampf(a.x, 110.0, free_right - 110.0)
	a.y = clampf(a.y, 150.0, vp.y - 74.0)
	for i in buttons.size():
		buttons[i].position = a + ARC[i] - Vector2(COIN, COIN) * 0.5 - Vector2(0, COIN * 0.5)
	for i in passive_slots.size():
		passive_slots[i].position = a + Vector2((float(i) - float(passive_slots.size() - 1) * 0.5) * 50.0 - 22.0, 24.0)
	sell_lbl.position = Vector2(COIN - sell_lbl.size.x - 2, COIN - 14)
	plate.reset_size()
	plate.position = a - Vector2(plate.size.x * 0.5, COIN + 34)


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
