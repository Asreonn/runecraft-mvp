extends RefCounted
## Top-left resource plaque (272×44 single row), top-centre wave plaque (520×44) + speed buttons + Start Wave button,
## toast and wave banner — exact 1:1 Rune Language proportions (summary_r8_1..3).

const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const S := preload("res://ui/style.gd")
const V8 := preload("res://ui/style_v8.gd")
const UISkin := preload("res://ui/skin.gd")
const RU := preload("res://ui/rune_ui.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")

const COUNTER_MAX := {"mana": 9999999, "stone": 999999}
const REGION_GAP := 16.0

## User 2026-11-22: the top bar looked cramped — wider plaques, more air inside the rims and between items.
const RES_MIN_W := 324.0
const WAVE_W := 568.0
const PLAQUE_PAD := 24.0

var hud
var resources_plaque: PanelContainer
var wave_plaque: PanelContainer
var _wave_row: HBoxContainer
var _speed_box: HBoxContainer
var _last_mana_i := -1
var _last_stones_i := -1
var _banner_tw: Tween = null


func _init(h) -> void:
	hud = h


func _top_left() -> void:
	var plaque := PanelContainer.new()
	resources_plaque = plaque
	plaque.name = "ResourcesPlaqueV8"
	plaque.position = Vector2(RU.EDGE, RU.TOP)
	plaque.custom_minimum_size = Vector2(RES_MIN_W, RU.BAR_H)
	plaque.size = Vector2(RES_MIN_W, RU.BAR_H)
	plaque.add_theme_stylebox_override("panel", UISkin.box("hud8_resources", Vector4(18, 16, 18, 26), Vector4(PLAQUE_PAD, 8, PLAQUE_PAD, 8)))
	hud.root.add_child(plaque)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER      # the wider plaque keeps its air on both sides, not all on the right
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_child(row)

	var mana_ic := RU.tex_rect("rune/resource__icon__mana", Vector2(22, 22))
	mana_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mana_ic)

	var mana_big := S.label("0", 17, RU.INK, "bold")
	mana_big.custom_minimum_size = Vector2(44, 24)
	mana_big.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mana_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(mana_big)

	var mana_rate := S.label("+0,0/sn", 13, RU.GOOD, "bold")
	mana_rate.custom_minimum_size = Vector2(54, 22)
	mana_rate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mana_rate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(mana_rate)

	# Carved vertical groove + lit lip separator (kit_v1.py:2813)
	var sep_wrap := HBoxContainer.new()
	sep_wrap.add_theme_constant_override("separation", 0)
	sep_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sep_groove := ColorRect.new()
	sep_groove.color = RU.GROOVE
	sep_groove.custom_minimum_size = Vector2(2, 22)
	sep_groove.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sep_lip := ColorRect.new()
	sep_lip.color = RU.RULE_HI
	sep_lip.custom_minimum_size = Vector2(1, 22)
	sep_lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep_wrap.add_child(sep_groove)
	sep_wrap.add_child(sep_lip)
	var sep_pad := MarginContainer.new()
	sep_pad.add_theme_constant_override("margin_left", 8)
	sep_pad.add_theme_constant_override("margin_right", 8)
	sep_pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep_pad.add_child(sep_wrap)
	row.add_child(sep_pad)

	var stone_ic := RU.tex_rect("rune/resource__icon__mana-stone", Vector2(22, 22))
	stone_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stone_ic)

	var stone_big := S.label("0", 17, RU.INK, "bold")
	stone_big.custom_minimum_size = Vector2(32, 24)
	stone_big.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stone_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(stone_big)

	hud.counters["mana"] = [mana_big, mana_rate]
	hud.counters["stone"] = [stone_big, null]

	hud.castle_bar = preload("res://ui/castle_bar.gd").new()
	hud.root.add_child(hud.castle_bar)
	hud.root.move_child(hud.castle_bar, 1)
	hud.castle_bar.setup(hud.game)
	hud.bars["hp"] = hud.castle_bar.bar


func update_counters(shown_mana: float, shown_stones: float) -> void:
	var g = hud.game
	var c: Dictionary = hud.counters
	var mana_i := mini(roundi(shown_mana), COUNTER_MAX.mana)
	var stones_i := mini(roundi(shown_stones), COUNTER_MAX.stone)
	if _last_mana_i >= 0 and absi(mana_i - _last_mana_i) >= 5:
		_pulse_counter(c.mana[0], RU.RUNE if mana_i > _last_mana_i else Color("#F5A698"))
	if _last_stones_i >= 0 and stones_i != _last_stones_i:
		_pulse_counter(c.stone[0], RU.GOLD if stones_i > _last_stones_i else Color("#F5A698"))
	_last_mana_i = mana_i
	_last_stones_i = stones_i
	_counter_value(c.mana[0], RU.fmt_int(mana_i), 17)
	var rate_str := "+%s/%s" % [RU.fmt_dec(g.economy.mana_rate(), 1), "sn" if T.lang == "tr" else "s"]
	_counter_value(c.mana[1], rate_str, 13)
	_counter_value(c.stone[0], RU.fmt_int(stones_i), 17)
	if resources_plaque != null:
		var need_w := maxf(RES_MIN_W, resources_plaque.get_combined_minimum_size().x)
		if absf(resources_plaque.size.x - need_w) > 1.0:
			resources_plaque.size = Vector2(need_w, RU.BAR_H)
			layout_top_bar(hud.ui_rect().size.x)
	hud.castle_bar.refresh()


func _pulse_counter(label: Label, flash_col: Color) -> void:
	Motion.pulse(label, flash_col)


func _counter_value(label: Label, value: String, font_size: int) -> void:
	if label.text == value:
		return
	label.text = value
	label.tooltip_text = value
	label.add_theme_font_size_override("font_size", font_size)


func _top_center() -> void:
	var plaque := PanelContainer.new()
	wave_plaque = plaque
	plaque.name = "WavePlaque"
	plaque.anchor_left = 0.0
	plaque.anchor_right = 0.0
	plaque.custom_minimum_size = Vector2(460, RU.BAR_H)
	plaque.offset_left = 700
	plaque.offset_right = 1220
	plaque.offset_top = RU.TOP
	plaque.offset_bottom = RU.TOP + RU.BAR_H
	plaque.add_theme_stylebox_override("panel", UISkin.box("hud8_wave", Vector4(18, 16, 18, 26), Vector4(PLAQUE_PAD, 8, PLAQUE_PAD, 8)))
	hud.root.add_child(plaque)

	var row := HBoxContainer.new()
	_wave_row = row
	row.name = "WaveRow"
	row.add_theme_constant_override("separation", 14)
	plaque.add_child(row)

	var wave_ic := RU.tex_rect("rune/resource__icon__wave", Vector2(20, 20))
	wave_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(wave_ic)

	hud.wave_lbl = S.label("", 17, RU.INK, "head")
	hud.wave_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud.wave_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.wave_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(hud.wave_lbl)

	var enemy_group := HBoxContainer.new()
	enemy_group.name = "EnemyCounterGroup"
	enemy_group.add_theme_constant_override("separation", 7)
	enemy_group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	enemy_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(enemy_group)

	var enemy_ic := RU.tex_rect("rune/resource__icon__enemy", Vector2(18, 18))
	enemy_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	enemy_group.add_child(enemy_ic)

	hud.left_lbl = S.label("0", 17, RU.INK, "bold")
	hud.left_lbl.custom_minimum_size = Vector2(28, 22)
	hud.left_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud.left_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	enemy_group.add_child(hud.left_lbl)

	hud.next_lbl = S.label("", 12, RU.TEXT_DIM, "bold")
	hud.next_lbl.custom_minimum_size.x = 0
	hud.next_lbl.visible = false
	hud.next_lbl.clip_text = true
	row.add_child(hud.next_lbl)

	var speed_box := HBoxContainer.new()
	_speed_box = speed_box
	speed_box.name = "SpeedButtons"
	speed_box.add_theme_constant_override("separation", 5)
	speed_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(speed_box)

	var pause := Button.new()
	pause.name = "SpeedPause"
	pause.custom_minimum_size = Vector2(34, 26)
	pause.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	RU.skin_speed_button(pause, "pause", false)
	pause.pressed.connect(func(): hud.game.toggle_pause())
	hud.ctrl_btns.append(pause)
	speed_box.add_child(pause)

	for i in 3:
		var spd := float(i + 1)
		var b := Button.new()
		b.name = "Speed%d" % (i + 1)
		b.custom_minimum_size = Vector2(34, 26)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		RU.skin_speed_button(b, "speed%d" % (i + 1), i == 0)
		b.pressed.connect(func(): hud.game.set_speed(spd))
		hud.ctrl_btns.append(b)
		speed_box.add_child(b)
	# ST3 Grace "5x Speed": the 3x stone frame (Penpot) + a 5× label until a dedicated Penpot icon exists
	var b5 := Button.new()
	b5.name = "Speed5"
	b5.custom_minimum_size = Vector2(34, 26)
	b5.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	RU.skin_speed_button(b5, "speed3", false)
	var l5 := Label.new()
	l5.text = "5×"
	l5.add_theme_font_size_override("font_size", 11)
	l5.add_theme_color_override("font_color", Color("#F4E6C4"))
	l5.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	l5.offset_left = -18
	l5.offset_top = -15
	l5.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b5.add_child(l5)
	b5.pressed.connect(func(): hud.game.set_speed(5.0))
	b5.visible = hud.game.speed5_open()
	hud.ctrl_btns.append(b5)
	speed_box.add_child(b5)

	hud.next_row = Control.new()
	hud.next_row.anchor_left = 0.0
	hud.next_row.anchor_right = 0.0
	hud.next_row.offset_left = 862
	hud.next_row.offset_right = 1058
	hud.next_row.offset_top = RU.PANEL_TOP
	hud.next_row.offset_bottom = RU.PANEL_TOP + 40
	hud.next_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(hud.next_row)

	hud.start_btn = HW.btn(RU.upper_tr(T.t("v8_start_wave")), "btn_gold", Vector2(196, 40), "", func(): hud.game.start_wave())
	hud.start_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.start_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.start_btn.expand_icon = true
	hud.start_btn.add_theme_constant_override("icon_max_width", 18)
	hud.start_btn.add_theme_constant_override("h_separation", 6)
	hud.start_btn.add_theme_font_override("font", S.font("head"))
	hud.start_btn.add_theme_font_size_override("font_size", 14)
	hud.next_row.add_child(hud.start_btn)

	hud.next_mix = HBoxContainer.new()
	hud.next_mix.name = "NextWaveMix"
	hud.next_mix.anchor_left = 0.0
	hud.next_mix.anchor_right = 0.0
	hud.next_mix.offset_left = 840
	hud.next_mix.offset_right = 1080
	hud.next_mix.offset_top = RU.PANEL_TOP + 50
	hud.next_mix.offset_bottom = RU.PANEL_TOP + 78
	hud.next_mix.alignment = BoxContainer.ALIGNMENT_CENTER
	hud.next_mix.add_theme_constant_override("separation", 10)
	hud.next_mix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(hud.next_mix)


## Explicit 3-region Top HUD Layout Budget (Left: ResourcesPlaqueV8, Center: WavePlaque + Start Wave,
## Right: Tab_craft + Tab_shop + MenuButton). Guarantees >=16px inter-region separation and zero overflow
## across 1280x720..2560x1440, long localized labels, and maximum 7-digit counters.
func layout_top_bar(vp_w: float) -> void:
	if wave_plaque == null or resources_plaque == null:
		return
	var right_start := vp_w - RU.EDGE - RU.RP_W
	# Deliberate responsive rule: keep mana_rate visible whenever center has >= 420px; hide rate gracefully only on extreme crunch.
	var mana_rate: Label = hud.counters.get("mana", [null, null])[1]
	if mana_rate != null:
		mana_rate.visible = true
	var res_w := maxf(RES_MIN_W, resources_plaque.get_combined_minimum_size().x)
	var free_center := right_start - (RU.EDGE + res_w + REGION_GAP * 2.0)
	if free_center < 400.0 and mana_rate != null:
		mana_rate.visible = false
		res_w = maxf(212.0, resources_plaque.get_combined_minimum_size().x)
		free_center = right_start - (RU.EDGE + res_w + REGION_GAP * 2.0)
	resources_plaque.position = Vector2(RU.EDGE, RU.TOP)
	resources_plaque.size = Vector2(res_w, RU.BAR_H)

	var min_x := RU.EDGE + res_w + REGION_GAP
	var max_x := right_start - REGION_GAP
	var avail_center := maxf(340.0, max_x - min_x)
	var compact := avail_center < 480.0
	var btn_w := 30.0 if compact else 34.0
	var spd_sep := 4 if compact else 5
	if _speed_box != null:
		_speed_box.add_theme_constant_override("separation", spd_sep)
	for b in hud.ctrl_btns:
		if is_instance_valid(b):
			b.custom_minimum_size = Vector2(btn_w, 26)
	# Keep nominal 520px WavePlaque artwork unstretched on normal and campaign boss waves (test_campaign checks <=544 & text <=170);
	# auto-fit wave_lbl down to 11px cleanly, and only expand up to 620px if an ultra-long string still exceeds 170px at 11px.
	var wave_f: Font = hud.wave_lbl.get_theme_font("font")
	var fixed_inner: float = PLAQUE_PAD * 2.0 + 20.0 + 18.0 + maxf(28.0, hud.left_lbl.get_combined_minimum_size().x) + 4.0 * btn_w + 3.0 * float(spd_sep) + 4.0 * 14.0 + 7.0
	var base_w := clampf(WAVE_W, 360.0, minf(WAVE_W, avail_center))
	var base_lbl := minf(170.0, maxf(110.0, base_w - fixed_inner))
	var wfs := 17
	while wfs > 11 and wave_f.get_string_size(hud.wave_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs).x > base_lbl:
		wfs -= 1
	var text_w := wave_f.get_string_size(hud.wave_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs).x
	var want_w := base_w
	if text_w > base_lbl:
		want_w = clampf(ceilf(fixed_inner + text_w + 14.0), base_w, minf(620.0, avail_center))
		var avail_lbl := maxf(110.0, want_w - fixed_inner)
		while wfs > 10 and wave_f.get_string_size(hud.wave_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs).x > avail_lbl:
			wfs -= 1
	hud.wave_lbl.add_theme_font_size_override("font_size", wfs)

	var cx := vp_w * 0.5
	var x0 := clampf(cx - want_w * 0.5, min_x, maxf(min_x, max_x - want_w))
	wave_plaque.custom_minimum_size = Vector2(want_w, RU.BAR_H)
	wave_plaque.offset_left = roundf(x0)
	wave_plaque.offset_right = roundf(x0 + want_w)
	wave_plaque.offset_top = RU.TOP
	wave_plaque.offset_bottom = RU.TOP + RU.BAR_H
	var wcx := roundf(x0 + want_w * 0.5)
	if hud.next_row != null and hud.start_btn != null:
		var f: Font = hud.start_btn.get_theme_font("font")
		var sw := maxf(196.0, ceilf(f.get_string_size(hud.start_btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + (64.0 if hud.start_btn.icon != null else 42.0))
		sw = minf(sw, want_w)
		hud.next_row.offset_left = roundf(wcx - sw * 0.5)
		hud.next_row.offset_right = roundf(wcx + sw * 0.5)
		hud.next_row.offset_top = RU.PANEL_TOP
		hud.next_row.offset_bottom = RU.PANEL_TOP + 40
	if hud.next_mix != null:
		hud.next_mix.offset_left = roundf(wcx - 120.0)
		hud.next_mix.offset_right = roundf(wcx + 120.0)
		hud.next_mix.offset_top = RU.PANEL_TOP + 50
		hud.next_mix.offset_bottom = RU.PANEL_TOP + 78


const NEXT_MIX_FIRST := ["boss", "shielded", "mage", "support"]


func fill_next_mix(kinds: Array) -> void:
	for c in hud.next_mix.get_children():
		hud.next_mix.remove_child(c)
		c.queue_free()
	var counts := {}
	for k in kinds:
		counts[str(k)] = int(counts.get(str(k), 0)) + 1
	var order: Array = counts.keys()
	order.sort_custom(func(a, b):
		var ra: int = NEXT_MIX_FIRST.find(a) if a in NEXT_MIX_FIRST else 99
		var rb: int = NEXT_MIX_FIRST.find(b) if b in NEXT_MIX_FIRST else 99
		return ra < rb if ra != rb else (counts[a] > counts[b] if counts[a] != counts[b] else a < b))
	for k in order.slice(0, 3):
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key: String = "enemy_" + k if Assets.exists("res://assets/ui/enemy_%s.png" % k) else "rune/resource__icon__enemy"
		cell.add_child(HW.tex_rect(key, Vector2(24, 24)))
		var n := S.label("×%d" % int(counts[k]), 13, S.TRIM_LIGHT if k in NEXT_MIX_FIRST else S.TEXT, "bold")
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.add_theme_constant_override("outline_size", 3)
		n.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.9))
		cell.add_child(n)
		hud.next_mix.add_child(cell)


func _toast() -> void:
	hud.toast = S.label("", 15, S.TEXT, "bold")
	hud.toast.anchor_left = 0.0; hud.toast.anchor_right = 1.0; hud.toast.anchor_top = 1.0; hud.toast.anchor_bottom = 1.0
	hud.toast.offset_left = 24 + preload("res://ui/hud_tower_card.gd").CARD_W * RU.BL_SCALE + 24
	hud.toast.offset_right = -hud.PANEL_W - 24 - 24
	hud.toast.offset_top = -84; hud.toast.offset_bottom = -28
	hud.toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.toast.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hud.toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.toast.add_theme_constant_override("outline_size", 3)
	hud.toast.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.9))
	hud.root.add_child(hud.toast)


func _banner() -> void:
	hud.banner = S.label("", 54, S.TRIM_LIGHT, "head")
	hud.banner.anchor_left = 0.0; hud.banner.anchor_right = 1.0; hud.banner.anchor_top = 0.5; hud.banner.anchor_bottom = 0.5
	hud.banner.offset_top = -42; hud.banner.offset_bottom = 42
	hud.banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.banner.add_theme_constant_override("outline_size", 10)
	hud.banner.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.08, 0.85))
	hud.banner.modulate.a = 0.0
	hud.root.add_child(hud.banner)


func show_banner(t: String, c := S.TRIM_LIGHT) -> void:
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	hud.banner.text = t
	hud.banner.add_theme_color_override("font_color", c)
	Motion.open(hud.banner)
	var tw: Tween = hud.banner.create_tween()
	_banner_tw = tw
	tw.tween_interval(1.1)
	tw.tween_property(hud.banner, "modulate:a", 0.0, Motion.duration(Motion.CLOSE))
