extends Control
## "All towers" damage report (QoL, user 2026-11-19): the bottom-left panel's click target. A centred stone panel
## — like every centre panel it opens without darkening the screen, exactly in the middle, sized to its content
## and never overlapping the right panel — listing EVERY tower with its damage THIS WAVE and its map TOTAL
## (past waves + this one), plus kills; earlier maps fold into one closing line. A row click selects that tower.
## Reads scripts/damage_ledger.gd only. Art: existing Penpot skin (hud8_tower frame, well boxes, bar textures).

const Motion := preload("res://ui/ui_motion.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const RU := preload("res://ui/rune_ui.gd")
const UISkin := preload("res://ui/skin.gd")
const HW := preload("res://ui/hud_widgets.gd")
const Bar := preload("res://ui/bar.gd")
const T := preload("res://ui/i18n.gd")
const Bodies := preload("res://scripts/bodies.gd")
const W := 760.0                   # width; the height hugs the rows

var hud
var title: Label
var close_btn: Button
var head_wave: Label
var head_run: Label
var rows_box: VBoxContainer
var card: PanelContainer
var _sig := ""


func setup(h) -> void:
	hud = h
	name = "DamageReport"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var catcher := Control.new()              # transparent: a click outside closes; the world stays fully visible
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: close())
	add_child(catcher)
	card = PanelContainer.new()
	card.name = "DamageReportCard"
	card.add_theme_stylebox_override("panel", preload("res://ui/hudv3_parts.gd").body_like(V8.box("hud8_tower")))
	card.custom_minimum_size = Vector2(W, 0)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	var V3 := preload("res://ui/hudv3_parts.gd")
	V3.dress(card)   # HUD v3 modal: rune channel, corner keystones, side pips
	close_btn = V3.place_close(card, close, T.t("details_close"))
	var m := MarginContainer.new()
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 34)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 26)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	v.add_child(head)
	title = S.label(T.t("dmg_report_title"), 30, S.TRIM_LIGHT, "head")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	# column heads for the two bars and the kill count (data labels, not helper text)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)
	var name_pad := Control.new()
	name_pad.custom_minimum_size = Vector2(212, 18)
	name_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(name_pad)
	var wave_pad := Control.new()
	wave_pad.custom_minimum_size = Vector2(26, 18)
	wave_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(wave_pad)
	head_wave = S.label(T.t("dmg_report_wave"), 16, S.TRIM_LIGHT, "bold")
	head_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cols.add_child(head_wave)
	head_run = S.label(T.t("dmg_report_run"), 16, S.TRIM_LIGHT, "bold")
	head_run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_run.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cols.add_child(head_run)
	var kill_pad := S.label(T.t("details_kills"), 16, S.TRIM_LIGHT, "bold")
	kill_pad.custom_minimum_size = Vector2(96, 22)
	kill_pad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kill_pad.clip_text = true
	kill_pad.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kill_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(kill_pad)
	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", 6)
	v.add_child(rows_box)


func _unhandled_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	Motion.restore(self)
	var was_open := visible
	_sig = ""
	visible = true
	refresh()
	_place()
	if not was_open and card != null:
		Motion.open(card)



func close() -> void:
	Motion.close(self)


## Exactly in the screen centre; narrower when the right panel is open so it never overlaps it.
## The project's proven centring (structure_decision, menu): position the sized card on the ui design rect —
## an anchor-point + grow trick would leave the card growing right/down from the centre instead.
func _place() -> void:
	var vp: Vector2 = hud.ui_rect().size
	card.custom_minimum_size.x = minf(W, 2.0 * preload("res://ui/pack_stage.gd").free_half_width(hud, vp.x))
	card.reset_size()
	var cs: Vector2 = card.get_combined_minimum_size()
	card.size = Vector2(maxf(cs.x, card.custom_minimum_size.x), cs.y)
	card.pivot_offset = card.size * 0.5
	card.position = ((vp - card.size) * 0.5).round()


static func _n(x) -> String:
	var f := float(x)
	if f >= 100000.0: return RU.fmt_dec(f / 1000.0, 0) + "k"
	if f >= 10000.0: return RU.fmt_dec(f / 1000.0, 1) + "k"
	return str(roundi(f))


## D9 (H10): "Delici · Zehir G3" (body name + socketed rune & grade).
func tower_label(t) -> String:
	var bname: String = str(preload("res://ui/hud_towers.gd").body_name(str(t.body_id))) if str(t.get("body_id")) != "" else str(t.display_name())
	if t.rune != null and t.rune is Dictionary and t.rune.has("rune"):
		return "%s · %s G%d" % [bname, T.rune_name(str(t.rune.rune)), int(t.rune.get("grade", 1))]
	return bname


func _icon_of(t) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(30, 30)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rarity: String = Bodies.rarity(t.body_id) if t.body_id != "" else t.rarity
	var key: String = str(Bodies.def(t.body_id).get("icon", "icon_cl_" + str(t.tower_class))) if t.body_id != "" else "icon_cl_" + str(t.tower_class)
	icon.texture = UISkin.tex(key)
	icon.modulate = V8.RARITY.get(rarity, S.TEXT).lightened(0.15)
	return icon


func refresh() -> void:
	if hud == null or hud.game == null or hud.game.damage_ledger == null:
		close()
		return
	var g = hud.game
	var rows: Array = []
	for t in g.towers:
		rows.append([t, g.damage_ledger.row(t.tid, "wave"), g.damage_ledger.row(t.tid, "run")])
	rows.sort_custom(func(a, b): return float(a[2].total) > float(b[2].total))
	var past: Dictionary = g.damage_ledger.past
	var sig := str(rows.map(func(r): return [r[0].tid, roundi(float(r[1].total)), roundi(float(r[2].total)), int(r[2].kills)])) + str([roundi(float(past.total)), int(past.kills)])
	if sig == _sig:
		return
	_sig = sig
	for c in rows_box.get_children():
		rows_box.remove_child(c)
		c.queue_free()
	var best_run := 1.0
	var best_wave := 1.0
	for r in rows:
		best_run = maxf(best_run, float(r[2].total))
		best_wave = maxf(best_wave, float(r[1].total))
	for idx in rows.size():
		var r = rows[idx]
		var t = r[0]
		var row := Button.new()
		RU.attach_button_fx(row, false)
		row.focus_mode = Control.FOCUS_NONE
		row.custom_minimum_size = Vector2(0, 44)
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var bg_col := RU.FIELD if idx % 2 == 0 else RU.FIELD_LIT
		var row_sb := RU.flat_box(bg_col, Color(0, 0, 0, 0), 4, Vector4(8, 4, 8, 4), 0)
		var hover_sb := RU.flat_box(bg_col.lightened(0.08), RU.GOLD_DIM, 4, Vector4(8, 4, 8, 4), 1)
		row.add_theme_stylebox_override("normal", row_sb)
		row.add_theme_stylebox_override("hover", hover_sb)
		row.add_theme_stylebox_override("pressed", hover_sb)
		row.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		row.mouse_entered.connect(func(): if is_instance_valid(t): t.spotlight(true))
		row.mouse_exited.connect(func(): if is_instance_valid(t): t.spotlight(false))
		row.tree_exiting.connect(func(): if is_instance_valid(t): t.spotlight(false))
		row.pressed.connect(func():
			close()
			g.select_tower(t))
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 12)
		row.add_child(hb)
		hb.add_child(_icon_of(t))
		var name_l := S.label(tower_label(t), 17, S.TEXT, "bold")
		name_l.custom_minimum_size.x = 170
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.clip_text = true
		hb.add_child(name_l)
		var wave_bar := Bar.new("wave", Vector2(0, 30))
		wave_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wave_bar.font_size = 15
		wave_bar.value = float(r[1].total) / best_wave
		wave_bar.text = _n(float(r[1].total)) if float(r[1].total) > 0.0 else ""
		wave_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(wave_bar)
		var run_bar := Bar.new("stone", Vector2(0, 30))
		run_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		run_bar.font_size = 15
		run_bar.value = float(r[2].total) / best_run
		run_bar.text = _n(float(r[2].total)) if float(r[2].total) > 0.0 else ""
		run_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(run_bar)
		var kills := S.label("%d" % int(r[2].kills), 17, S.GOLD, "bold")
		kills.custom_minimum_size.x = 96
		kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		kills.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kills.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(kills)
		rows_box.add_child(row)
	if rows.is_empty():
		rows_box.add_child(S.label(T.t("dmg_none"), 18, S.TEXT_DIM, "bold"))
	if float(past.get("total", 0.0)) > 0.0 or int(past.get("kills", 0)) > 0:
		var past_row := HBoxContainer.new()
		past_row.add_theme_constant_override("separation", 12)
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(212, 24)
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		past_row.add_child(spacer)
		var label := S.label(T.t("dmg_report_past"), 15, S.TEXT_MUTED, "bold")
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		past_row.add_child(label)
		var value := S.label("%s  ·  %d" % [_n(float(past.total)), int(past.kills)], 15, S.TEXT_DIM, "bold")
		past_row.add_child(value)
		rows_box.add_child(past_row)
	_place.call_deferred()               # the card re-hugs its new content
