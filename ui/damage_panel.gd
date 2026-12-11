extends Control
## Bottom-left live damage panel (summary_r8_2_tuccar.png): this wave's top 4 towers with small octagonal tower slots,
## names, segmented gold damage bars and right-aligned numbers. User 2026-11-22: "it takes too much room — smaller, not
## more cramped": 320 px wide, the height hugs the rows, the all-towers report opens from a small header button (and
## from any row / the panel itself) instead of a full-width footer button.

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const RU := preload("res://ui/rune_ui.gd")
const Icon := preload("res://ui/rune_icon.gd")
const T := preload("res://ui/i18n.gd")
const Bodies := preload("res://scripts/bodies.gd")

const ROWS := 4
## HUD v3 compact panel (critic rounds 1–2: "the table reads as a dashboard"): 300 wide on a granite band, no title row,
## a close key + the all-towers report key in the top-right corner, rows = tower socket + bar + number (the tower's
## name stays in the row for tooltips/tests but is hidden; hovering a row spotlights the tower in the world).
## Hidden by default: the bottom-left damage key opens it (hud.set_damage_open).
const W := 300.0
const ROW_H := 40.0
const ROW_GAP := 10.0
const PAD := Vector4(16, 12, 16, 16)
const HEAD_H := 28.0


class MiniTowerSlot extends Control:
	var game
	var item: Dictionary = {}

	func _init(g, node: Dictionary) -> void:
		game = g
		item = node
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if item.is_empty() or size.x < 8.0 or size.y < 8.0:
			return
		var r := Rect2(Vector2.ZERO, size.round())
		Icon.draw(self, Icon.slot_well_rect(r), item, game, false, 0.0, Callable(), r)

var hud
var rows_box: VBoxContainer
var title: Label
var _head
var _sig := ""
var _row_order := ""
var _row_bars: Array = []
var _row_vals: Array = []


func setup(h) -> void:
	hud = h
	name = "DamagePanel"
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = RU.EDGE
	offset_right = RU.EDGE + W
	offset_bottom = -RU.EDGE
	_fit_height(ROWS)
	set_meta("audit_rim", RU.PANEL_RIM.hud)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := Panel.new()
	bg.add_theme_stylebox_override("panel", preload("res://ui/f2d.gd").box("hudv3.band"))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bg.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hud.damage_report.open())
	add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", int(PAD.x))
	m.add_theme_constant_override("margin_top", int(PAD.y))
	m.add_theme_constant_override("margin_right", int(PAD.z))
	m.add_theme_constant_override("margin_bottom", int(PAD.w))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	var head_row := HBoxContainer.new()
	head_row.custom_minimum_size = Vector2(0, HEAD_H)
	head_row.add_theme_constant_override("separation", 8)
	v.add_child(head_row)
	_head = Control.new()   # v3: no visible title; the scope text lives in `title` (hidden) for tests and tooltips
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.set_meta("scope_text", "")
	head_row.add_child(_head)
	var V3 := preload("res://ui/hudv3_parts.gd")
	var open_btn := V3.key(Rect2(0, 0, 32, 32), "", "expand")
	open_btn.name = "DamageReportOpen"
	open_btn.add_theme_constant_override("icon_max_width", 16)
	open_btn.tooltip_text = T.t("dmg_report_open")
	open_btn.pressed.connect(func(): hud.damage_report.open())
	head_row.add_child(open_btn)
	var close_btn := V3.close_button(func(): hud.set_damage_open(false), T.t("close"))
	close_btn.name = "DamagePanelClose"
	head_row.add_child(close_btn)
	title = S.label(T.t("dmg_panel_title_wave"), 16, S.TRIM_LIGHT, "head")
	title.visible = false
	v.add_child(title)

	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", int(ROW_GAP))
	rows_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rows_box)


## The panel hugs its rows: header + n rows, anchored to the bottom-left corner.
func _fit_height(n: int) -> void:
	var rows := maxi(1, n)
	var h := PAD.y + HEAD_H + 8.0 + rows * ROW_H + (rows - 1) * ROW_GAP + PAD.w
	offset_top = -RU.EDGE - h


## D9 (H10): "Delici · Zehir G3" (body name + socketed rune & grade).
func tower_label(t) -> String:
	var bname: String = str(preload("res://ui/hud_towers.gd").body_name(str(t.body_id))) if str(t.get("body_id")) != "" else str(t.display_name())
	if t.rune != null and t.rune is Dictionary and t.rune.has("rune"):
		return "%s · %s G%d" % [bname, T.rune_name(str(t.rune.rune)), int(t.rune.get("grade", 1))]
	return bname


func refresh(force := false) -> void:
	if hud == null or hud.game == null or hud.game.damage_ledger == null:
		return
	if hud.run_end != null and hud.run_end.visible:
		visible = false
		return
	var g = hud.game
	var alive: Array = g.towers.map(func(t): return t.tid)
	var top: Array = g.damage_ledger.top(ROWS, "wave", alive)
	# final polish 2026-11-27 (user): before this wave's first hit the panel is not empty — it keeps the last wave's
	# towers (then the run totals after a load), and the header says which
	var scope := "wave"
	if top.is_empty():
		top = g.damage_ledger.top(ROWS, "last", alive)
		scope = "last"
	if top.is_empty():
		top = g.damage_ledger.top(ROWS, "run", alive)
		scope = "run" if not top.is_empty() else "wave"
	if title != null:
		title.text = T.t({"wave": "dmg_panel_title_wave", "last": "dmg_panel_title_last", "run": "dmg_panel_title_run"}[scope])
		tooltip_text = title.text
	var sig := scope + str(top.map(func(r): return [r[0], roundi(float(r[1].total))]))
	if sig == _sig and not force:
		return
	_sig = sig
	var order := str(top.map(func(r): return int(r[0])))
	# When the top-tower ordering hasn't changed, update bar ratios & labels in place so SegmentedBar glides smoothly!
	if not force and not top.is_empty() and order == _row_order and _row_bars.size() == top.size():
		var best_u := float(top[0][1].total)
		var all_valid := true
		for i in top.size():
			if not is_instance_valid(_row_bars[i]) or not is_instance_valid(_row_vals[i]):
				all_valid = false
				break
		if all_valid:
			for i in top.size():
				_row_bars[i].ratio = float(top[i][1].total) / maxf(1.0, best_u)
				_row_vals[i].text = _num(float(top[i][1].total))
			return
	var order_changed := order != _row_order
	_row_order = order
	_row_bars.clear()
	_row_vals.clear()
	for c in rows_box.get_children():
		rows_box.remove_child(c)              # old rows leave the layout now, not at frame end (no one-frame jump)
		c.queue_free()
	if top.is_empty():
		_fit_height(1)
		var empty := S.label(T.t("dmg_none"), 13, RU.TEXT_DIM, "medium")
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows_box.add_child(empty)
		return
	_fit_height(top.size())
	var best := float(top[0][1].total)
	var btn_norm := StyleBoxEmpty.new()
	var btn_hov := RU.flat_box(Color("#38364A", 0.55), Color("#5A5670", 0.6), 6, Vector4(4, 2, 4, 2), 1)
	for r in top:
		var t_arr = g.towers.filter(func(x): return x.tid == int(r[0]))
		if t_arr.is_empty():
			continue
		var tw = t_arr[0]
		var btn := Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, ROW_H)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_stylebox_override("normal", btn_norm)
		btn.add_theme_stylebox_override("hover", btn_hov)
		btn.add_theme_stylebox_override("pressed", btn_hov)
		btn.add_theme_stylebox_override("focus", btn_norm)
		btn.pressed.connect(func(): hud.damage_report.open())
		# final polish 2026-11-27 (user): hovering a row shows WHICH tower it is in the world (glow pulse + marker)
		btn.mouse_entered.connect(func(): if is_instance_valid(tw) and tw.has_method("spotlight"): tw.spotlight(true))
		btn.mouse_exited.connect(func(): if is_instance_valid(tw) and tw.has_method("spotlight"): tw.spotlight(false))
		btn.tree_exiting.connect(func(): if is_instance_valid(tw) and tw.has_method("spotlight"): tw.spotlight(false))

		# Child 0: mid column (get_child(0).get_child(0) is the tower body name Label)
		var mid := VBoxContainer.new()
		mid.set_anchors_preset(Control.PRESET_FULL_RECT)
		mid.offset_left = 48
		mid.offset_right = -62
		mid.offset_top = 2
		mid.offset_bottom = -2
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_theme_constant_override("separation", 3)
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_l := S.label(tower_label(tw), 13, RU.INK, "bold")
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.visible = false
		btn.tooltip_text = name_l.text
		mid.add_child(name_l)
		var bar := RU.segmented_bar(float(r[1].total) / maxf(1.0, best), RU.GOLD, 5, Vector2(160, 10))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_child(bar)
		btn.add_child(mid)

		# Child 1: Tower miniature octagonal emblem on the left (unified RuneIcon renderer — zero baked glyph overlap)
		var rarity: String = Bodies.rarity(tw.body_id) if tw.body_id != "" else str(tw.rarity)
		var item: Dictionary = {"tower": tw.body_id, "grade": clampi(int(tw.body_grade), 1, 5)} if tw.body_id != "" else {"tower": tw.tower_class, "rarity": rarity}
		var slot_box := MiniTowerSlot.new(hud.game, item)
		slot_box.position = Vector2(0, 0)
		slot_box.size = Vector2(40, 40)
		btn.add_child(slot_box)

		# Child 2: Right-aligned damage number
		var val := S.label(_num(float(r[1].total)), 17, Color("#F2C14E"), "bold")
		val.anchor_left = 1.0
		val.anchor_right = 1.0
		val.anchor_top = 0.0
		val.anchor_bottom = 1.0
		val.offset_left = -60
		val.offset_right = -2
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(val)
		_row_bars.append(bar)
		_row_vals.append(val)
		rows_box.add_child(btn)
		RU.attach_button_fx(btn, false)
		if order_changed: Motion.open(btn)


static func _num(x: float) -> String:
	if x >= 10000.0:
		return RU.fmt_dec(x / 1000.0, 1) + "k"
	return RU.fmt_int(roundi(x))
