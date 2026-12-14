extends RefCounted
## Live HUD bindings over the factory's plaques and status ornaments.

const Motion := preload("res://ui/ui_motion.gd")
const Assets := preload("res://scripts/runtime_assets.gd")
const Kit := preload("res://ui/f2d.gd")
const Parts := preload("res://ui/f2d_controls.gd")
const Tokens := preload("res://ui/tokens.gd")
const V3H := preload("res://ui/hudv3_parts.gd")
const S := preload("res://ui/style.gd")
const RU := preload("res://ui/rune_ui.gd")
const T := preload("res://ui/i18n.gd")
const HW := preload("res://ui/hud_widgets.gd")

const COUNTER_MAX := {"mana": 9999999, "stone": 999999}
const REGION_GAP := 16.0
const NEXT_MIX_FIRST := ["boss", "shielded", "mage", "support"]
const SPEEDS := [1.0, 2.0, 3.0, 5.0]          # Model A (2026-12-01): no pause key — Esc opens the pause menu

var hud
var resources_plaque: Control
var stone_well: Control
var wave_plaque: Control
var speed_track: Control
var boss_pip: Control
var boss_skull: TextureRect
var boss_lbl: Label
var wave_medal: Control
var letter_box: VBoxContainer       # run v3 castle letters (K19): one row per waiting letter, each opens its panel
var _letters := {}                  # event id -> its row
const LETTER_X := 24.0
const LETTER_Y := 116.0
const LETTER_W := 330.0
var gate_btn: Button                # run v3 gate element: close it for the next wave
var double_btn: Button              # run v3 double wave: next two waves together, +25 % rewards
const DOUBLE_SIDE := 44.0
const DOUBLE_GAP := 6.0
var wave_ring: Control
var wave_total: Label
var _kinds_shown: Array = []
var _speed_shown := -1          # index of the stop the tempo rail's gem sits on (-1 = not laid out yet)
var boss_banner: Control
var boss_gems: Array = []
var boss_name: Label
var boss_hp: Label
var _boss_shown := -1.0
## 4 Dec (user: "several bosses can come at once — show all of them, a bit tighter"): two or more living bosses switch
## the big banner for stacked compact rows (factory hudv3.boss_banner_compact), one per boss, up to BOSS_ROWS.
const BOSS_ROWS := 3
const BOSS_ROW_STEP := 66.0
var _boss_rows: Array = []              # {meter, name, hp, shown}
var _last_mana_i := -1
var _last_stones_i := -1
var _banner_tw: Tween
var _toast_number := RegEx.create_from_string("[+−-]?[0-9]+(?:[ .‚,][0-9]+)*")


func _init(h) -> void:
	hud = h


func _top_left() -> void:
	## HUD v3 "keeper": a granite band (named for the existing layout audits) with two readout wells — mana + rate,
	## stones + the run's HRP (added by hud_run_meta) — and the hexagon level medallion over its left end.
	var V3 := preload("res://ui/hudv3_parts.gd")
	var plaque := V3.band("ResourcesPlaqueV8", Rect2(84, V3.BAND_Y, 268, V3.BAND_H))   # user 29 Nov: hug the readouts
	resources_plaque = plaque
	hud.root.add_child(plaque)
	# wells sit 12 px inside the band (clear of its groove; user 29 Nov: "mana bar overlaps the border")
	var mana_well := V3.well(Rect2(36, 12, 220, 24))
	plaque.add_child(mana_well)
	stone_well = V3.well(Rect2(36, 40, 220, 24))
	plaque.add_child(stone_well)
	var skin := preload("res://ui/skin.gd")
	for pair in [[mana_well, "rune/resource__icon__mana"], [stone_well, "rune/resource__icon__mana-stone"]]:
		var icon := Parts.picture(skin.tex(pair[1]), Vector2(18, 18))
		icon.position = Vector2(6, 3)
		pair[0].add_child(icon)
	var mana := Parts.label("0", "counter", "color.text.mana")
	mana.position = Vector2(28, 0)
	mana.size = Vector2(108, 24)
	mana.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mana.add_theme_font_size_override("font_size", 16)
	mana_well.add_child(mana)
	var rate := Parts.label("", "label_small", "color.text.secondary")
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rate.position = Vector2(138, 0)
	rate.size = Vector2(74, 24)
	rate.add_theme_font_size_override("font_size", 13)
	mana_well.add_child(rate)
	var stone := Parts.label("0", "counter", "color.text.manastone")
	stone.position = Vector2(28, 0)
	stone.size = Vector2(120, 24)
	stone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stone.add_theme_font_size_override("font_size", 16)
	stone_well.add_child(stone)
	hud.counters["mana"] = [mana, rate]
	hud.counters["stone"] = [stone, null]

	hud.castle_bar = preload("res://ui/castle_bar.gd").new()
	hud.root.add_child(hud.castle_bar)
	hud.root.move_child(hud.castle_bar, 1)
	hud.castle_bar.setup(hud.game)
	hud.bars["hp"] = hud.castle_bar.bar


func update_counters(shown_mana: float, shown_stones: float) -> void:
	var c: Dictionary = hud.counters
	var mana_i := mini(roundi(shown_mana), COUNTER_MAX.mana)
	var stones_i := mini(roundi(shown_stones), COUNTER_MAX.stone)
	if _last_mana_i >= 0 and absi(mana_i - _last_mana_i) >= 5:
		Motion.pulse(c.mana[0], RU.RUNE if mana_i > _last_mana_i else Color("#F5A698"))
	if _last_stones_i >= 0 and stones_i != _last_stones_i:
		Motion.pulse(c.stone[0], RU.GOLD if stones_i > _last_stones_i else Color("#F5A698"))
	_last_mana_i = mana_i
	_last_stones_i = stones_i
	_counter_value(c.mana[0], RU.fmt_int(mana_i))
	var rate_str := "+%s/%s" % [RU.fmt_dec(hud.game.economy.mana_rate(), 1), "sn" if T.lang == "tr" else "s"]
	_counter_value(c.mana[1], rate_str)
	_counter_value(c.stone[0], RU.fmt_int(stones_i))
	hud.castle_bar.refresh()


func _counter_value(label: Label, value: String) -> void:
	if label.text != value:
		label.text = value
		label.tooltip_text = value


var wave_medal_ref: Control
var _top_dx := 0.0
var _top_dy := 0.0


func _layout_wave_buttons() -> void:
	if hud == null or hud.next_row == null or not is_instance_valid(hud.next_row):
		return
	var center_x := 960.0 + _top_dx
	if wave_medal_ref != null and is_instance_valid(wave_medal_ref):
		center_x = wave_medal_ref.position.x + wave_medal_ref.size.x * 0.5
	var row_y := V3H.CY + V3H.BAND_H * 0.5 + 14.0 + _top_dy
	var row_w: float = hud.next_row.size.x
	var dbl_on: bool = double_btn != null and is_instance_valid(double_btn) and double_btn.visible
	var dbl_w: float = maxf(DOUBLE_SIDE, double_btn.size.x) if dbl_on else 0.0
	var group_w := row_w + (DOUBLE_GAP + dbl_w if dbl_on else 0.0)
	hud.next_row.position = Vector2(roundf(center_x - group_w * 0.5), row_y)
	if double_btn != null and is_instance_valid(double_btn):
		double_btn.position = Vector2(hud.next_row.position.x + row_w + DOUBLE_GAP, row_y)


func _top_center() -> void:
	## HUD v3 "wave crest": one granite band (WavePlaque, 700×76) centred on x = 960 — the joined speed control on its
	## left wing, the boss pip + up to three enemy cells on its right wing — the octagon wave medallion (number, "/ N",
	## wave progress along its border) over its centre, and Start wave hanging 16 px under it.
	var V3 := preload("res://ui/hudv3_parts.gd")
	wave_plaque = V3.band("WavePlaque", Rect2(610, V3.BAND_Y, 700, V3.BAND_H))
	hud.root.add_child(wave_plaque)
	# 11 Dec (user): the speeds are one joined control centred in the left wing (x 142, where the four keys sat).
	# Round 9 (user: "1x–5x much more distinct"): a tempo rail — groove lit up to a cyan gem on the chosen stop;
	# the 5x stop joins it once unlocked and the rail grows to fit.
	speed_track = V3.tempo_rail("SpeedTrack", ["1×", "2×", "3×", "5×"])
	wave_plaque.add_child(speed_track)
	for i in SPEEDS.size():
		var b: Button = speed_track.get_node("Stop%d" % i)
		b.pressed.connect(func(): hud.game.set_speed(SPEEDS[i]))
		b.name = ["Speed1", "Speed2", "Speed3", "Speed5"][i]
		if i == 3:
			b.visible = hud.game.speed5_open()
		hud.ctrl_btns.append(b)
	_fit_speed_track()
	# right wing: boss pip, then the enemy cells (hud.next_mix keeps only enemy cells: 1–3 children)
	boss_pip = Control.new()
	boss_pip.name = "BossPip"
	boss_pip.position = Vector2(446, 12)    # 30 Nov: the right wing ends 22 px inside the band (it touched the edge)
	boss_pip.size = Vector2(52, 52)
	boss_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_pip.add_child(Parts.picture(Kit.tex("hudv3.cell", "boss"), Vector2(52, 52)))
	boss_skull = Parts.picture(Kit.icon_tight("ui", "skull", Tokens.color("color.red.300")), Vector2(22, 22))
	boss_skull.position = Vector2(15, 6)
	boss_pip.add_child(boss_skull)
	boss_lbl = Parts.label("", "batch_d.type.number", "color.text.primary")
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_lbl.position = Vector2(0, 28)
	boss_lbl.size = Vector2(52, 22)
	boss_lbl.add_theme_font_size_override("font_size", 16)
	boss_pip.add_child(boss_lbl)
	wave_plaque.add_child(boss_pip)
	hud.next_mix = HBoxContainer.new()
	hud.next_mix.name = "NextWaveMix"
	hud.next_mix.add_theme_constant_override("separation", 8)
	hud.next_mix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.next_mix.position = Vector2(506, 12)
	hud.next_mix.size = Vector2(172, 52)
	wave_plaque.add_child(hud.next_mix)

	# wave medallion
	var spec: Dictionary = V3.MEDALLION.medallion_wave
	var side := float(spec.r) * 2.0 + 8.0
	wave_medal = Control.new()
	wave_medal.name = "WaveMedallion"
	wave_medal.position = Vector2(960 - side * 0.5, V3.CY - side * 0.5)
	wave_medal.size = Vector2(side, side)
	wave_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(wave_medal)
	wave_medal_ref = wave_medal
	wave_medal.add_child(V3.medallion("medallion_wave", Vector2(side, side) * 0.5))
	# castle letters (user 8 Dec; list since 13 Dec): one notice per waiting letter, stacked downward under the top-left
	# resource plaque in the toast's own look (hudv3.toast box, castle glyph); risky letters (a gamble, a curse, a castle
	# health cost) use the warning box and a red glyph. Each opens its own letter.
	letter_box = VBoxContainer.new()
	letter_box.name = "EventLetters"
	letter_box.add_theme_constant_override("separation", 6)
	letter_box.position = Vector2(LETTER_X, LETTER_Y)
	letter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(letter_box)
	gate_btn = HW.btn(T.t("v3_gate_close", {"n": 6}), "btn", Vector2(150, 34))
	gate_btn.name = "GateClose"
	gate_btn.position = Vector2(960 + side * 0.5 + 140, V3.CY - 17)
	gate_btn.visible = false
	gate_btn.focus_mode = Control.FOCUS_NONE
	gate_btn.pressed.connect(func(): hud.game.v3_close_gate())
	hud.root.add_child(gate_btn)
	# double wave (user 8 Dec): a small gold square right of Start wave; the two are centred together as one object
	# (update_wave). The label is a double chevron; the tooltip says what it does.
	double_btn = Button.new()
	double_btn.name = "DoubleWave"
	double_btn.text = "»"
	double_btn.tooltip_text = T.t("v3_double_wave_tip")
	double_btn.custom_minimum_size = Vector2(DOUBLE_SIDE, DOUBLE_SIDE)
	double_btn.size = Vector2(DOUBLE_SIDE, DOUBLE_SIDE)
	double_btn.visible = false
	double_btn.focus_mode = Control.FOCUS_NONE
	double_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	double_btn.pressed.connect(func(): hud.game.start_double_wave())
	V3H.set_button_kind(double_btn, "primary")
	double_btn.add_theme_font_override("font", Tokens.font("button"))
	double_btn.add_theme_font_size_override("font_size", 24)
	RU.attach_button_fx(double_btn)
	hud.root.add_child(double_btn)
	# user 8 Dec 2026: artifacts stay in the Craft tab's right panel as before (the run v3 bottom-left belt is removed)
	wave_ring = V3.PolyProgress.new(spec, Tokens.color("color.rune.cyan"))
	wave_medal.add_child(wave_ring)
	hud.wave_lbl = Parts.label("", "batch_d.type.heading", "color.text.number")
	hud.wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.wave_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.wave_lbl.position = Vector2(0, 12)
	hud.wave_lbl.size = Vector2(side, 44)
	hud.wave_lbl.add_theme_font_override("font", Tokens.font("panel_title"))
	hud.wave_lbl.add_theme_font_size_override("font_size", 30)
	wave_medal.add_child(hud.wave_lbl)
	wave_total = Parts.label("", "label_small", "color.text.primary")
	wave_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wave_total.position = Vector2(0, 61)
	wave_total.size = Vector2(side, 18)
	wave_total.add_theme_font_size_override("font_size", 13)
	wave_medal.add_child(wave_total)

	hud.next_row = Control.new()
	hud.next_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.next_row.position = Vector2(960 - 122, V3.CY + V3.BAND_H * 0.5 + 14)
	hud.next_row.size = Vector2(244, 44)
	hud.root.add_child(hud.next_row)
	hud.start_btn = Button.new()
	hud.start_btn.focus_mode = Control.FOCUS_NONE
	hud.start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hud.start_btn.text = T.t("v8_start_wave")
	RU.attach_button_fx(hud.start_btn)
	hud.start_btn.pressed.connect(func(): hud.game.start_wave())
	# 30 Nov (user: "the Start wave text still looks very ugly"): the gold v3 key, mixed case, token button type;
	# the early-call bonus shows a native-size factory mana glyph
	V3H.set_button_kind(hud.start_btn, "primary")
	hud.start_btn.add_theme_font_override("font", Tokens.font("button"))
	hud.start_btn.add_theme_font_size_override("font_size", 18)
	hud.start_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.start_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.start_btn.expand_icon = false
	hud.start_btn.add_theme_constant_override("h_separation", 6)
	hud.next_row.add_child(hud.start_btn)
	_boss_banner()


## HUD v3 boss war-banner (factory hudv3.boss_banner): shown under the crest while a boss is alive. The factory
## plate carries the spiked medallion, the red channel and the skull cap; the runtime clips the fill and the pale
## "recent damage" ghost, lights the phase gem and writes the name and HP.
func _boss_banner() -> void:
	var Meter := preload("res://ui/f2d_meter.gd")
	boss_banner = Meter.new("hudv3.boss_banner", Rect2(120, 58, 614, 26), true)
	boss_banner.name = "BossBanner"
	boss_banner.position = Vector2(564, 114)
	boss_banner.visible = false
	hud.root.add_child(boss_banner)
	var face := Parts.picture(preload("res://ui/skin.gd").tex("enemy_boss"), Vector2(64, 64))
	face.position = Vector2(28, 18)
	boss_banner.add_child(face)
	boss_gems = []
	for k in range(1, 4):
		var gem := Parts.picture(Kit.tex("hudv3.gem"), Vector2(16, 18))
		gem.position = Vector2(120 + 614.0 * k / 4.0 - 8.0, 49)
		boss_banner.add_child(gem)
		boss_gems.append(gem)
	var skull := Parts.picture(Kit.icon_tight("ui", "skull", Tokens.color("color.red.300")), Vector2(22, 22))
	skull.position = Vector2(747, 60)
	boss_banner.add_child(skull)
	boss_name = Parts.label("", "panel_title", "color.text.primary")
	boss_name.position = Vector2(122, 18)
	boss_name.size = Vector2(420, 32)
	boss_name.add_theme_font_size_override("font_size", 24)
	boss_banner.add_child(boss_name)
	boss_hp = Parts.label("", "batch_d.type.number", "color.red.300")
	boss_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boss_hp.position = Vector2(534, 18)
	boss_hp.size = Vector2(200, 32)
	boss_hp.add_theme_font_size_override("font_size", 22)
	boss_banner.add_child(boss_hp)


func _boss_row(i: int) -> Dictionary:
	while _boss_rows.size() <= i:
		var Meter := preload("res://ui/f2d_meter.gd")
		var m: Control = Meter.new("hudv3.boss_banner_compact", Rect2(75, 39, 470, 12), true)
		m.name = "BossRow%d" % _boss_rows.size()
		m.visible = false
		hud.root.add_child(m)
		var face := Parts.picture(preload("res://ui/skin.gd").tex("enemy_boss"), Vector2(36, 36))
		face.position = Vector2(16, 14)
		m.add_child(face)
		var nm := Parts.label("", "panel_title", "color.text.primary")
		nm.position = Vector2(76, 10)
		nm.size = Vector2(300, 26)
		nm.add_theme_font_size_override("font_size", 18)
		m.add_child(nm)
		var hp := Parts.label("", "batch_d.type.number", "color.red.300")
		hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hp.position = Vector2(386, 10)
		hp.size = Vector2(160, 26)
		hp.add_theme_font_size_override("font_size", 18)
		m.add_child(hp)
		_boss_rows.append({"meter": m, "name": nm, "hp": hp, "shown": -1.0})
	return _boss_rows[i]


func _boss_display_name(e) -> String:
	var key := str(e.get("display_name_key")) if e.get("display_name_key") != null else ""
	return T.t(key if not key.is_empty() else "enemy_boss_name")       # commanders carry their own name (ENEMIES_V3 §5)


func update_boss(dt: float) -> void:
	if boss_banner == null:
		return
	var bosses: Array = []
	for e in hud.game.enemies:
		if is_instance_valid(e) and str(e.get("kind")) == "boss" and float(e.hp) > 0.0:
			bosses.append(e)
	var multi := bosses.size() >= 2
	for i in _boss_rows.size():
		_boss_rows[i].meter.visible = multi and i < mini(bosses.size(), BOSS_ROWS)
	if multi:
		boss_banner.visible = false
		_boss_shown = -1.0
		for i in mini(bosses.size(), BOSS_ROWS):
			var b = bosses[i]
			var row := _boss_row(i)
			var m: Control = row.meter
			m.visible = true
			m.position = Vector2(boss_banner.position.x + 110.0, boss_banner.position.y + float(i) * BOSS_ROW_STEP)
			var fv := clampf(float(b.hp) / maxf(1.0, float(b.max_hp)), 0.0, 1.0)
			row.shown = fv if float(row.shown) < 0.0 else maxf(fv, lerpf(float(row.shown), fv, clampf(dt * 2.5, 0.0, 1.0)))
			m.set_progress(fv, float(row.shown) - fv)
			var nm := _boss_display_name(b)
			if row.name.text != nm: row.name.text = nm
			row.hp.text = RU.fmt_int(int(maxf(0.0, float(b.hp))))
		return
	for row in _boss_rows: row.shown = -1.0
	var boss = bosses[0] if not bosses.is_empty() else null
	boss_banner.visible = boss != null
	if boss == null:
		_boss_shown = -1.0
		return
	var v := clampf(float(boss.hp) / maxf(1.0, float(boss.max_hp)), 0.0, 1.0)
	if _boss_shown < 0.0:
		_boss_shown = v
	_boss_shown = maxf(v, lerpf(_boss_shown, v, clampf(dt * 2.5, 0.0, 1.0)))   # the ghost drains toward the live HP
	boss_banner.set_progress(v, _boss_shown - v)
	var name := _boss_display_name(boss)
	if boss_name.text != name:
		boss_name.text = name
	boss_hp.text = RU.fmt_int(int(maxf(0.0, float(boss.hp))))
	var phase := mini(3, int(floor((1.0 - v) * 4.0)))
	for k in boss_gems.size():
		var lit: bool = phase >= 1 and (k + 1) == 4 - phase
		boss_gems[k].texture = Kit.tex("hudv3.gem", "lit" if lit else "default")


func _letter_row(g, eid: String) -> Button:
	var risky: bool = g.events.has_method("risky") and g.events.risky(eid)
	var v: Dictionary = g.events.view(eid)
	var group := str(v.get("group", ""))
	var b := Button.new()
	b.name = "EventLetter_" + eid
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Duet 13 Dec (previews/mock_hud.png): the row badge is the letter's group seal, parchment when ordinary, red wax
	# when risky (`hudv3.letter_badge` <group>_<ordinary|risky>, 30×30); the row reads the letter's own title.
	var seal := "%s_%s" % [group, "risky" if risky else "ordinary"]
	b.icon = Kit.tex("hudv3.letter_badge", seal) if Kit.size("hudv3.letter_badge", seal) != Vector2.ZERO \
		else Kit.icon_tight("ui", "castle", Tokens.color("color.red.300" if risky else "color.gold.300"))
	b.expand_icon = false
	b.add_theme_constant_override("h_separation", 10)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, Kit.box("hudv3.toast", "warning" if st == "hover" else "info"))
	b.add_theme_font_override("font", Tokens.font("batch_c.type.message"))
	b.add_theme_font_size_override("font_size", Tokens.font_size("batch_c.type.message"))
	b.add_theme_color_override("font_color", Tokens.color("color.red.300" if risky else "color.text.primary"))
	b.add_theme_color_override("font_hover_color", Tokens.color("color.text.number"))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(LETTER_W, Kit.size("toast").y)
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.focus_mode = Control.FOCUS_NONE
	var title := str(v.get("title", ""))
	b.text = title if title != "" else T.t("ev3_letter")
	b.tooltip_text = title
	b.set_meta("risky", risky)
	b.pressed.connect(func(): hud.game.structures.open_event(eid))
	return b


## One row per waiting letter, oldest on top; new letters fade in.
func _sync_letters(g) -> void:
	var pending: Array = g.events.pending() if g.get("events") != null else []
	for eid in _letters.keys():
		if eid not in pending:
			(_letters[eid] as Button).queue_free()
			_letters.erase(eid)
	for i in pending.size():
		var eid := str(pending[i])
		if not _letters.has(eid):
			var row := _letter_row(g, eid)
			letter_box.add_child(row)
			_letters[eid] = row
			row.modulate.a = 0.0                      # the box lays rows out, so a new row fades in instead of sliding
			row.create_tween().tween_property(row, "modulate:a", 1.0, 0.28)
		letter_box.move_child(_letters[eid], i)
		var row_b: Button = _letters[eid]
		row_b.disabled = g.wave_state != "build"
		row_b.self_modulate.a = 1.0 if g.wave_state == "build" else 0.6
	letter_box.visible = not pending.is_empty()


## Wave text for the medallion: the number, "/ last wave of this map", boss-wave tint, waves-to-boss in the pip.
func update_wave(shown_wave: int, lost: bool) -> void:
	var g = hud.game
	if gate_btn != null:
		var has_gate: bool = g.has_method("v3_close_gate") and preload("res://scripts/run_v3.gd").active(g) and not preload("res://scripts/v3_terrain.gd")._cells(g, "gate").is_empty()
		gate_btn.visible = has_gate and g.wave_state == "build"
		gate_btn.disabled = int(g.v3_state().get("gate_wave", -1)) == g.wave + 1 if has_gate else true
	if double_btn != null:
		double_btn.visible = g.has_method("can_double_wave") and g.can_double_wave()
	_layout_wave_buttons()
	if letter_box != null:
		_sync_letters(g)
	var txt := "—" if lost else str(shown_wave)
	if hud.wave_lbl.text != txt:
		hud.wave_lbl.text = txt
	var last := int(g.camps.last_wave()) if g.get("camps") != null else 0
	var directed: bool = g.camps.roads_v1
	wave_total.text = ("/ %d" % last) if last > 0 and not directed else ""
	var boss_now: bool = "boss" in g.camps.wave_seen and g.wave_state in ["spawning", "fighting"] if directed else g.campaign.boss_wave(shown_wave)
	hud.wave_lbl.add_theme_color_override("font_color", Tokens.color("color.red.300") if boss_now else Tokens.color("color.text.number"))
	var per := 5
	var to_boss := 0 if boss_now else (per - posmod(shown_wave, per))
	boss_lbl.text = "" if boss_now else str(to_boss)
	boss_skull.position = Vector2(15, 15) if boss_now else Vector2(15, 6)
	boss_pip.visible = not directed
	var total := maxi(1, g.camps.wave_count if directed else g.wave_plan_count(maxi(g.wave, 1))) if g.wave_state != "build" else 1
	wave_ring.set_progress(0.0 if g.wave_state == "build" else 1.0 - float(g.remaining()) / float(total))


func update_speed() -> void:
	var active: int = SPEEDS.find(float(int(hud.game.speed))) if not is_equal_approx(hud.game.speed, 5.0) else 3
	var unlocked: bool = hud.game.speed5_open()
	if hud.ctrl_btns[3].visible != unlocked:
		hud.ctrl_btns[3].visible = unlocked
	if active != _speed_shown or speed_track.size.x != _rail_w(unlocked):
		_speed_shown = active
		_fit_speed_track()


func _rail_w(unlocked: bool) -> float:
	var V3 := preload("res://ui/hudv3_parts.gd")
	return ((4 if unlocked else 3) - 1) * V3.RAIL_GAP + V3.RAIL_KNOB


func _fit_speed_track() -> void:
	var V3 := preload("res://ui/hudv3_parts.gd")
	var active: int = maxi(0, _speed_shown)
	V3.layout_tempo_rail(speed_track, hud.ctrl_btns, active)
	for i in hud.ctrl_btns.size():
		hud.ctrl_btns[i].set_meta("hudv3_active", i == active)
	speed_track.position = Vector2(roundf(142.0 - speed_track.size.x * 0.5), roundf(38.0 - speed_track.size.y * 0.5))


func layout_top_bar(_vp_w: float) -> void:
	pass   # HUD v3: the crest has fixed geometry on the 1920×1080 logical grid (canvas_items stretch scales it)


func update_director_fronts(building: bool) -> void:
	var game = hud.game
	var directed: bool = game.camps.roads_v1
	# User 3 Dec: the next wave's roads are marked on the road in the 3D world (scripts/world/front_markers.gd), no
	# longer as arrow chips in the top bar.
	var markers: Node = game.get_node_or_null("FrontMarkers")
	if markers == null and directed:
		markers = preload("res://scripts/world/front_markers.gd").new()
		markers.setup(game)
		game.add_child(markers)
	if not directed:
		_kinds_shown = []
		hud.next_mix.position.x = 506.0
		if markers != null: markers.show_roads([])
		return
	var combat: bool = game.wave_state in ["spawning", "fighting"]
	var roads: Array = game.camps.front_roads(game.wave + int(building)) if building or combat else []
	markers.show_roads(roads, game.wave + int(building))
	hud.next_mix.position.x = 414.0
	if building:
		# User 13 Dec 2026: the top bar shows the next wave's enemy kinds with their counts (icon, count at its lower
		# right). Where they come from stays on the 3D road markers (user 3 Dec).
		var next := next_wave_troops(game, game.wave + 1)
		hud.next_mix.visible = not next.is_empty()
		if ["build"] + next != _kinds_shown:
			_kinds_shown = ["build"] + next
			fill_next_mix(next, true)
		return
	var seen: Array = game.camps.wave_seen if combat else []
	hud.next_mix.visible = combat and not seen.is_empty()
	if seen != _kinds_shown:
		_kinds_shown = seen.duplicate()
		fill_next_mix(seen.slice(maxi(0, seen.size() - 3)), false)


## Every troop of wave `n` (directed roads): regular kinds as they are, a camp's champion as `boss_<champion>` so it
## shows its own portrait.
static func next_wave_troops(game, n: int) -> Array:
	var out: Array = []
	var armies: Dictionary = game.camps.armies(n)
	for id in armies:
		var champ := ""
		var c: Dictionary = game.camps.camps[int(id)]
		var arch: Dictionary = game.camps.data.get("archetypes", {}).get(str(c.get("archetype", "")), {})
		if arch.has("champion"): champ = "boss_" + str(arch.champion)
		for k in armies[id].get("troops", []):
			out.append(champ if str(k) == "boss" and champ != "" else str(k))
	return out


func fill_next_mix(kinds: Array, show_counts := true) -> void:
	for c in hud.next_mix.get_children():
		hud.next_mix.remove_child(c)
		c.queue_free()
	var counts := {}
	for k in kinds:
		counts[str(k)] = int(counts.get(str(k), 0)) + 1
	var order: Array = counts.keys()
	order.sort_custom(func(a, b):
		var ra: int = 0 if str(a).begins_with("boss") else (NEXT_MIX_FIRST.find(a) if a in NEXT_MIX_FIRST else 99)
		var rb: int = 0 if str(b).begins_with("boss") else (NEXT_MIX_FIRST.find(b) if b in NEXT_MIX_FIRST else 99)
		return ra < rb if ra != rb else (counts[a] > counts[b] if counts[a] != counts[b] else a < b))
	for k in order.slice(0, 3):
		var cell := Parts.picture(Kit.tex("hudv3.cell", "boss" if str(k).begins_with("boss") else "default"), Vector2(52, 52))
		var portrait_id := str(k)
		if k == "boss":
			for actor in hud.game.enemies:
				if actor.alive and not actor.leaked and actor.kind == "boss":
					portrait_id = actor.portrait_id()
					break
		var path := "res://assets/ui/enemy_%s.png" % portrait_id
		var render: Texture2D = Kit.tex("render.enemy44", portrait_id) if Assets.exists(path) else preload("res://ui/skin.gd").tex("rune/resource__icon__enemy")
		var enemy := Parts.picture(render, Vector2(44, 44))     # published at 44 px: drawn 1:1
		enemy.position = Vector2(4, 1)
		cell.add_child(enemy)
		if show_counts:
			# Duet 13 Dec (previews/mock_hud.png): the count sits in `hudv3.count_badge` (22×16 nine-slice) at the cell's
			# lower right; boss gold, elite (shielded / mage / support) red, others dark.
			var tier := "boss" if str(k).begins_with("boss") else ("elite" if k in NEXT_MIX_FIRST else "default")
			var badge := Panel.new()
			badge.name = "CountBadge"
			badge.add_theme_stylebox_override("panel", Kit.box("hudv3.count_badge", tier))
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var amount := Parts.label(str(int(counts[k])), "batch_d.type.number", "color.text.primary")
			amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			amount.add_theme_font_size_override("font_size", 11)
			amount.set_meta("audit_allow_tight", true)        # a digit on the native 16 px count plate (user 14 Dec: badges too big)
			amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var bw := maxf(22.0, amount.get_minimum_size().x + 14.0)   # native 22×16 plate; its 7 px sides + air
			var bh := 16.0
			badge.size = Vector2(bw, bh)
			badge.position = Vector2(52.0 - bw - 1.0, 52.0 - bh - 1.0)
			amount.size = badge.size
			badge.add_child(amount)
			cell.add_child(badge)
		# 30 Nov (user: "enemy types, what the support does, weaknesses — each with its own small panel"): the cell
		# opens the HUD's rich tip with the type's card. Children stay mouse-transparent; the cell takes the hover.
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.set_meta("enemy_kind", k)
		cell.mouse_entered.connect(func(): hud.show_tip(enemy_tip(str(k)), cell))
		cell.mouse_exited.connect(func(): hud.hide_tip(cell))
		hud.next_mix.add_child(cell)


## Enemy type card (Claude's design, 30 Nov): name (+ role when it says more), one stat row with this wave's scaled
## numbers, then one plain sentence of what it does (user 6 Dec notes: no weak / strong lines, just what it does).
func enemy_tip(kind: String) -> String:
	var game = hud.game
	var shown_wave := int(game.wave) + (1 if game.wave_state == "build" else 0)
	var info: Dictionary = preload("res://scripts/enemy_info.gd").info(kind, game, -1, null, shown_wave)
	if info.is_empty():
		return ""
	var accent: String = Tokens.color("color.text.accent").to_html(false)
	var muted: String = Tokens.color("color.text.muted").to_html(false)
	var out := "[font_size=%d][b][i][color=#%s]%s[/color][/i][/b][/font_size]" % [Tokens.font_size("card_title"), accent, info.name]
	var st: Dictionary = info.stats
	var row: Array[String] = ["%s %s" % [T.t("inspect_l_hp"), RU.fmt_dec(float(st.hp), 0)]]
	if float(st.shield) > 0.0:
		row.append("%s %s" % [T.t("inspect_l_shield"), RU.fmt_dec(float(st.shield), 0)])
	if float(st.armor) > 0.0:
		row.append(T.t("inspect_armor", {"n": RU.fmt_dec(float(st.armor) * 100.0, 0)}))
	row.append("%s %s" % [T.t("inspect_l_speed"), RU.fmt_dec(float(st.speed), 1)])
	if float(st.control_resist) > 0.0:
		row.append(T.t("inspect_resist", {"n": RU.fmt_dec(float(st.control_resist) * 100.0, 0)}))
	out += "\n[color=#%s]%s[/color]" % [muted, "  ·  ".join(row)]
	out += "\n\n" + str(info.desc)
	return out


func _toast() -> void:
	hud.toast = RichTextLabel.new()
	hud.toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.toast.scroll_active = false
	hud.toast.add_theme_stylebox_override("normal", _toast_box("info"))   # HUD v3: kind accent, tiled 1:1
	var notice_icon := TextureRect.new()
	notice_icon.name = "NoticeIcon"
	notice_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED      # the glyph at its own pixels
	notice_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_icon.anchor_top = 0.5; notice_icon.anchor_bottom = 0.5
	notice_icon.offset_left = 20.0; notice_icon.offset_right = 50.0   # clear of the kind accent bar (user 13 Dec 2026)
	notice_icon.offset_top = -13.0; notice_icon.offset_bottom = 13.0
	hud.toast.add_child(notice_icon)
	hud.toast.add_theme_font_override("normal_font", Tokens.font("batch_c.type.message"))
	hud.toast.add_theme_font_size_override("normal_font_size", Tokens.font_size("batch_c.type.message"))
	hud.toast.add_theme_color_override("default_color", Tokens.color("color.text.primary"))
	hud.toast.anchor_left = 0.5
	hud.toast.anchor_right = 0.5
	hud.toast.anchor_top = 1.0
	hud.toast.anchor_bottom = 1.0
	var dimensions := Kit.size("toast")
	hud.toast.offset_left = -dimensions.x * 0.5
	hud.toast.offset_right = dimensions.x * 0.5
	hud.toast.offset_top = -28.0 - dimensions.y
	hud.toast.offset_bottom = -28.0
	hud.toast.hide()
	hud.root.add_child(hud.toast)


const NOTICE_ICON := {"info": ["info", "color.rune.cyan"], "blocked": ["blocked", "color.red.300"],
	"spent": ["spent", "color.gold.200"], "gain": ["gain", "color.text.mana"], "warning": ["warn", "color.gold.300"]}


func update_toast(message: String) -> void:
	hud.toast.visible = message != ""
	var kind: String = str(hud.game.get("message_kind")) if hud.game != null and hud.game.get("message_kind") != null else "info"
	if not NOTICE_ICON.has(kind):
		kind = "info"
	hud.toast.add_theme_stylebox_override("normal", _toast_box(kind))
	var icon: TextureRect = hud.toast.get_node_or_null("NoticeIcon")
	if icon != null:
		icon.texture = Kit.icon_tight("ui", NOTICE_ICON[kind][0], Tokens.color(NOTICE_ICON[kind][1]))
		# centred on the first text line, not on the box: the rich label draws its text from the content top, so a box
		# taller than the text left the glyph low (user 13 Dec 2026: "slightly low")
		var bx: StyleBox = hud.toast.get_theme_stylebox("normal")
		var line_h := Tokens.font("batch_c.type.message").get_height(Tokens.font_size("batch_c.type.message"))
		var mid := (bx.content_margin_top if bx != null else 10.0) + line_h * 0.5
		icon.anchor_top = 0.0; icon.anchor_bottom = 0.0
		icon.offset_top = roundf(mid - 13.0)
		icon.offset_bottom = icon.offset_top + 26.0
	hud.toast.set_meta("notice_kind", kind)
	hud.toast.clear()
	var offset := 0
	for amount in _toast_number.search_all(message):
		hud.toast.add_text(message.substr(offset, amount.get_start() - offset))
		hud.toast.push_color(Tokens.color("color.text.number"))
		hud.toast.push_font(Tokens.font("batch_c.type.number"), Tokens.font_size("batch_c.type.number"))
		hud.toast.add_text(amount.get_string())
		hud.toast.pop()
		hud.toast.pop()
		offset = amount.get_end()
	hud.toast.add_text(message.substr(offset))
	_fit_toast_width()
	hud.toast.offset_top = hud.toast.offset_bottom - maxf(Kit.size("toast").y, hud.toast.get_content_height() + 20)


## User 13 Dec 2026 ("the notices at the bottom look squeezed"): the glyph sat on the accent bar and the text touched
## it. The text starts after the glyph with room on both sides.
func _toast_box(kind: String) -> StyleBox:
	var bx: StyleBox = Kit.box("hudv3.toast", kind).duplicate()
	bx.content_margin_left = 66.0
	bx.content_margin_right = maxf(bx.content_margin_right, 18.0)
	return bx


## AU6: the toast sits in the free gap between the bottom-left card and the right panel; when the native width
## does not fit (small windows) it narrows and wraps instead of running under them (the band tiles, so no stretch).
func _fit_toast_width() -> void:
	var toast: Control = hud.toast
	var parent: Control = toast.get_parent_control()
	if parent == null:
		return
	var pw: float = parent.size.x
	var lo := 0.0
	var hi := pw
	var card: Control = hud.tower_card
	var panel: Control = hud.right_panel
	if is_instance_valid(card):
		lo = maxf(lo, card.get_global_rect().end.x - parent.global_position.x + 12.0)
	if is_instance_valid(panel) and panel.is_visible_in_tree() and panel.size.x > 0.0:
		hi = minf(hi, panel.get_global_rect().position.x - parent.global_position.x - 12.0)
	var width := minf(Kit.size("toast").x, maxf(160.0, hi - lo))
	var centre := clampf(pw * 0.5, lo + width * 0.5, maxf(lo + width * 0.5, hi - width * 0.5))
	toast.offset_left = centre - pw * 0.5 - width * 0.5
	toast.offset_right = toast.offset_left + width
	var rich: RichTextLabel = hud.toast
	var narrator: Rect2 = hud.anchor_rect("narrator")
	toast.offset_bottom = narrator.position.y - parent.size.y - 12.0 if narrator.has_area() else -28.0
	toast.offset_top = toast.offset_bottom - maxf(Kit.size("toast").y, rich.get_content_height() + 20)


## Wave herald (30 Nov, user: "the 'Wave 2' panel in the middle of the screen is very ugly"): a small granite band
## just under the top-centre group, the title in Eczar, corner studs — the HUD's own language; fades in and out.
const HERALD_Y := 176.0

func _banner() -> void:
	hud.banner = Label.new()
	hud.banner.name = "WaveHerald"
	var sb: StyleBox = Kit.box("hudv3.band").duplicate()
	for side in [SIDE_LEFT, SIDE_RIGHT]: sb.set_content_margin(side, 44.0)
	sb.set_content_margin(SIDE_TOP, 8.0); sb.set_content_margin(SIDE_BOTTOM, 10.0)
	hud.banner.add_theme_stylebox_override("normal", sb)
	hud.banner.add_theme_font_override("font", Tokens.font("panel_title"))
	hud.banner.add_theme_font_size_override("font_size", 28)
	hud.banner.anchor_left = 0.5; hud.banner.anchor_right = 0.5
	hud.banner.anchor_top = 0.0; hud.banner.anchor_bottom = 0.0
	hud.banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.banner.modulate.a = 0.0
	hud.root.add_child(hud.banner)
	preload("res://ui/hudv3_parts.gd").dress(hud.banner, false)


func show_banner(t: String, c := S.TRIM_LIGHT) -> void:
	if _banner_tw != null and _banner_tw.is_valid():
		_banner_tw.kill()
	hud.banner.text = t
	var color := Tokens.color("color.bone.50") if c == S.TRIM_LIGHT else c.lightened(0.15)
	hud.banner.add_theme_color_override("font_color", color)
	var font: Font = hud.banner.get_theme_font("font")
	var w := ceilf(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x) + 88.0
	hud.banner.offset_left = -w * 0.5
	hud.banner.offset_right = w * 0.5
	hud.banner.offset_top = HERALD_Y
	hud.banner.offset_bottom = HERALD_Y + 60.0
	Motion.open(hud.banner)
	var tw: Tween = hud.banner.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_banner_tw = tw
	tw.tween_interval(1.1)
	tw.tween_property(hud.banner, "modulate:a", 0.0, Motion.duration(Motion.CLOSE))


## The top-centre group (wave band, medallion, start key, boss banner) is designed on 1920 and sits truly centred on
## any canvas width (UI_RULES §4; user 30 Nov: "the top-mid panel is not centred" on 2560×1440).
## Below 1580 logical px the three top bands (resources 352 + wave crest 700 + keys 496) do not fit side by side at
## 1:1 (Neon UI sweep, 3 Dec). Claude design: the wave crest group (plaque, medallion, next-wave row, boss banner)
## drops to a second row and centres in the free width left of the right panel; wide screens keep the single row.
const TOP_ONE_ROW_W := 1580.0

func center_top(width: float) -> void:
	var dx := roundf(width * 0.5 - 960.0)
	var dy := 0.0
	var free_w := width - float(hud.PANEL_W) - 24.0 - 8.0
	if width < TOP_ONE_ROW_W and free_w >= 700.0:      # portrait (free < 700) keeps the single row
		dx = roundf(free_w * 0.5 - 960.0)
		dy = V3H.BAND_H + 8.0
	_top_dx = dx
	_top_dy = dy
	for n in [wave_plaque, wave_medal_ref, boss_banner, gate_btn]:
		if n == null or not is_instance_valid(n):
			continue
		if not n.has_meta("design_x"):
			n.set_meta("design_x", n.position.x)
			n.set_meta("design_y", n.position.y)
		n.position.x = float(n.get_meta("design_x")) + dx
		n.position.y = float(n.get_meta("design_y")) + dy
	_layout_wave_buttons()
