extends Control
## One Settings screen for the main menu and the in-game menu (user 6 Dec: "kapsamlı UI overhaul — layoutlar,
## menüler, ayarlar; QoL özellikleri ekle, daha görsel ve kullanılabilir"). Claude's design:
##   granite modal (hudv3 body + dress, title in the channel gap), a fixed 1000×640 frame so switching tabs never
##   jumps; a tab rail on the left (Game · Display · Audio · Controls · Data), grouped rows on the right — one label
##   column and one control column, sliders show their value, toggles sit on the control column's right edge;
##   footer: "Restore defaults" (this tab only) and "Close". Esc closes (or cancels a key capture).
## The host passes `get_fn(key) -> value` and `set_fn(key, value)`; both hosts write the same settings file.
## Controls: every shortcut in scripts/keybinds.gd is rebound by clicking its key cap and pressing a key; a key that
## another action held swaps over, so two actions never share one key.

signal closed

const S := preload("res://ui/style.gd")
const RU := preload("res://ui/rune_ui.gd")
const Parts := preload("res://ui/hudv3_parts.gd")
const Kit := preload("res://ui/f2d.gd")
const Tokens := preload("res://ui/tokens.gd")
const T := preload("res://ui/i18n.gd")
const Keybinds := preload("res://scripts/keybinds.gd")
const AudioLabels := preload("res://scripts/audio/audio_labels.gd")
const AudioDirector := preload("res://scripts/audio/audio_director.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FramePacing := preload("res://scripts/frame_pacing.gd")

const W := 1000.0
const H := 640.0
const RAIL_W := 216.0
const LABEL_W := 300.0
const CTRL_W := 340.0
const ROW_H := 44.0

## Every setting this screen shows, with its default (Restore defaults uses these).
const DEFAULTS := {"lang": "en", "numbers": true, "fullscreen": false, "cam_speed": 1.0, "edge_pan": false,
	"camera_effects": true, "reduced_motion": false, "max_fps": FramePacing.DEFAULT, "show_fps": false,
	"graphics": "high", "upscale": "off", "autosave_keep": 5,
	"vol_master": 100, "vol_music": 100, "vol_sfx": 100, "vol_ui": 100, "vol_ambience": 100, "mute": false,
	"mute_unfocused": true, "pause_unfocused": false, "audio_candidates": AudioDirector.DEFAULT_CANDIDATES,
	"game_log": true, "introductions": true, "dev_mode": false, "keys": {}}
## [id, label key, sigil]
const TABS := [["game", "set_tab_game", "play"], ["display", "set_tab_display", "eye_on"], ["audio", "set_tab_audio", "sound"],
	["controls", "set_tab_controls", "menu"], ["data", "set_tab_data", "save"]]
const TAB_KEYS := {
	"game": ["lang", "numbers", "introductions", "pause_unfocused", "cam_speed", "edge_pan", "camera_effects"],
	"display": ["fullscreen", "max_fps", "show_fps", "graphics", "upscale", "reduced_motion"],
	"audio": ["vol_master", "vol_music", "vol_sfx", "vol_ui", "vol_ambience", "mute", "mute_unfocused"],
	"controls": ["keys"],
	"data": ["autosave_keep", "game_log", "audio_candidates"],
}

var context := "menu"            # "menu" | "game"
var get_fn: Callable
var set_fn: Callable
var extra := {}                  # optional: dev_mode (bool show), dev_btn (Callable, label), tutorial (bool), reset_profile (Callable)
var tab := "game"
var persistent := false          # the in-game view hides on close (the HUD keeps it); the menu's frees itself
var panel: PanelContainer
var _rail: VBoxContainer
var _page: VBoxContainer
var _tab_btns := {}
var _capture_id := ""            # the action waiting for a key ("" = none)
var _capture_btn: Button
var _content_h := 0.0


func setup(ctx: String, getter: Callable, setter: Callable, opts := {}) -> void:
	context = ctx
	get_fn = getter
	set_fn = setter
	extra = opts
	name = "SettingsView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Keybinds.load_from({"keys": _val("keys")})
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	panel = PanelContainer.new()
	panel.name = "SettingsPanel"
	var sb: StyleBox = Kit.box("hudv3.band").duplicate()
	for side in [SIDE_LEFT, SIDE_RIGHT]: sb.set_content_margin(side, 28.0)
	sb.set_content_margin(SIDE_TOP, Parts.TITLE_CONTENT_TOP)
	sb.set_content_margin(SIDE_BOTTOM, 26.0)
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	v.add_child(body)
	_rail = VBoxContainer.new()
	_rail.custom_minimum_size.x = RAIL_W
	_rail.add_theme_constant_override("separation", 8)
	body.add_child(_rail)
	for t in TABS:
		var id: String = t[0]
		var b := Parts.button(T.t(t[1]), "secondary", Vector2(RAIL_W, 48))
		b.name = "Tab_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", 12)
		b.icon = Kit.icon_tight("ui", t[2], Tokens.color("color.ink.800"), 2)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
		b.set_meta("icon_name", t[2])
		b.pressed.connect(func(): select_tab(id))
		_rail.add_child(b)
		_tab_btns[id] = b
	var groove := ColorRect.new()
	groove.color = Color("#4A4655", 0.6)
	groove.custom_minimum_size = Vector2(2, 0)
	body.add_child(groove)
	_page = VBoxContainer.new()
	_page.name = "SettingsPage"
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 6)
	body.add_child(_page)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	var reset := Parts.button(T.t("set_defaults"), "secondary", Vector2(RAIL_W, 44))
	reset.name = "SettingsDefaults"
	reset.pressed.connect(_restore_tab)
	foot.add_child(reset)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)
	Parts.dress(panel)
	Parts.place_title(panel, T.t("settings"))
	var close_btn := Parts.place_close(panel, func(): close_view(), T.t("close"))
	close_btn.name = "SettingsClose"
	get_viewport().size_changed.connect(_fit)
	# the frame hugs the tallest tab (round-1 critique: a fixed 640 px left a dead band under short tabs) and stays
	# that size, so switching tabs never jumps
	_content_h = 0.0
	var first := tab
	for t in TABS:
		select_tab(t[0])
		_content_h = maxf(_content_h, _page.get_combined_minimum_size().y)
	select_tab(first)
	_fit()


func _fit() -> void:
	if panel == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	var top := 116.0 if context == "game" else 40.0           # UI_RULES §2: modals stay below the top HUD
	var want := _content_h + Parts.TITLE_CONTENT_TOP + 26.0 + 18.0 + 44.0 + 8.0 if _content_h > 0.0 else H
	var h := minf(maxf(want, 420.0), vp.y - top - 24.0)
	panel.size = Vector2(minf(W, vp.x - 32.0), h)
	panel.position = Vector2(roundf((vp.x - panel.size.x) * 0.5), roundf(maxf(top, (vp.y - h) * 0.5)))


func _val(key: String):
	var v = get_fn.call(key) if get_fn.is_valid() else null
	return DEFAULTS.get(key) if v == null else v


func _put(key: String, value) -> void:
	if set_fn.is_valid():
		set_fn.call(key, value)


func select_tab(id: String) -> void:
	tab = id
	_cancel_capture()
	for k in _tab_btns:
		Parts.set_button_kind(_tab_btns[k], "primary" if k == id else "secondary")
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			_tab_btns[k].add_theme_color_override(c, Color.WHITE)
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	match id:
		"game": _build_game()
		"display": _build_display()
		"audio": _build_audio()
		"controls": _build_controls()
		"data": _build_data()


func tabs() -> Array:
	return TABS.map(func(t): return t[0])


func close_view() -> void:
	_cancel_capture()
	if persistent:
		closed.emit()
		return
	AudioDirector.emit_at(self, "ui.close")
	closed.emit()
	queue_free()


func _restore_tab() -> void:
	for key in TAB_KEYS.get(tab, []):
		if key == "keys":
			_put("keys", Keybinds.reset())
		elif key == "lang":
			continue                            # the language is a choice, not a default
		elif _val(key) != DEFAULTS[key]:
			_put(key, DEFAULTS[key])
	AudioDirector.emit_at(self, "ui.confirm")
	select_tab(tab)


# ------------------------------------------------------------------ pages

func _build_game() -> void:
	_section(T.t("set_sec_play"), "prism")
	_row_option("set_language", "lang", [["en", "English"], ["tr", "Türkçe"]])
	_row_toggle("set_numbers", "numbers")
	_row_toggle("set_introductions", "introductions")
	_row_toggle("set_pause_unfocused", "pause_unfocused")
	_section(T.t("set_sec_camera"), "prism")
	_row_slider("set_cam_speed", "cam_speed", 0.5, 2.0, 0.05, func(x): return RU.fmt_dec(x, 2) + "×")
	_row_toggle("set_edge_pan", "edge_pan")
	_row_toggle("set_camera_effects", "camera_effects")


func _build_display() -> void:
	_section(T.t("set_sec_screen"), "prism")
	_row_toggle("set_fullscreen", "fullscreen")
	_row_option("set_max_fps", "max_fps", FramePacing.LIMITS.map(func(k): return [k, T.t("fps_vsync") if k == "vsync" else k]),
		FramePacing.normalized(_val("max_fps")))
	_row_toggle("set_show_fps", "show_fps")
	_section(T.t("set_sec_graphics"), "prism")
	_row_option("set_graphics", "graphics", Graphics.PRESETS.map(func(k): return [k, T.t("gfx_" + k)]))
	_row_option("set_upscale", "upscale", Graphics.UPSCALE.map(func(k): return [k, T.t("upscale_" + k)]))
	_row_toggle("set_reduced_motion", "reduced_motion")


func _build_audio() -> void:
	var tr: bool = T.lang == "tr"
	_section(T.t("set_sec_volume"), "prism")
	for key in AudioLabels.VOLUME:
		_row_slider_text(AudioLabels.text(key, tr), key, 0.0, 100.0, 1.0, func(x): return "%d%%" % int(x))
	_section(T.t("set_sec_sound"), "prism")
	_row_toggle_text(AudioLabels.text("mute", tr), "mute")
	_row_toggle("set_mute_unfocused", "mute_unfocused")


func _build_controls() -> void:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	_page.add_child(cols)
	var groups := {"camera": [], "game": [], "panels": []}
	for a in Keybinds.ACTIONS:
		groups[a[3]].append(a)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
	_key_group(left, T.t("set_sec_camera"), "eye", groups.camera)
	_fixed_key(left, T.t("key_inspect"), "Alt")
	_key_group(right, T.t("set_sec_play"), "play", groups.game)
	_key_group(right, T.t("set_sec_panels"), "grid", groups.panels)
	_fixed_key(right, T.t("key_menu"), "Esc")


func _build_data() -> void:
	var tr: bool = T.lang == "tr"
	_section(T.t("set_sec_saves"), "prism")
	_row_option("set_autosave", "autosave_keep", [[0, T.t("autosave_off")], [3, "3"], [5, "5"], [10, "10"]])
	_row_toggle("set_game_log", "game_log")
	_section(T.t("set_sec_dev"), "prism")
	_row_toggle_text(AudioLabels.text("audio_candidates", tr), "audio_candidates")
	if context == "game" and not bool(extra.get("tutorial", false)):
		var dev := _row_toggle("set_dev_mode", "dev_mode")
		if extra.has("dev_btn"):
			var b := Parts.button(str(extra.get("dev_label", T.t("dev_enter"))), "secondary", Vector2(CTRL_W, 40))
			b.name = "DevMapButton"
			b.pressed.connect(extra.dev_btn)
			b.visible = bool(_val("dev_mode")) or bool(extra.get("dev_active", false))
			dev.toggled.connect(func(on): b.visible = on or bool(extra.get("dev_active", false)))
			_page.add_child(_row_shell("", b))
	if context == "menu" and extra.has("reset_profile"):
		_section(T.t("set_sec_profile"), "prism")
		var reset := Parts.button(T.t("set_reset_profile"), "danger", Vector2(CTRL_W, 40))
		reset.name = "SettingsResetProfile"
		reset.pressed.connect(func():
			if not bool(reset.get_meta("armed", false)):
				reset.set_meta("armed", true)
				reset.text = T.t("set_reset_profile_confirm")
				get_tree().create_timer(4.0).timeout.connect(func():
					if is_instance_valid(reset):
						reset.set_meta("armed", false)
						reset.text = T.t("set_reset_profile"))
				return
			extra.reset_profile.call())
		_page.add_child(_row_shell(T.t("set_reset_profile_row"), reset))


# ------------------------------------------------------------------ factory controls (6 Dec: hudv3.switch / slider_*)

## Carved switch: a dark granite well, a lightstone octagon knob (off) that slides right and turns gold (on).
static func skin_switch(c: CheckButton) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		c.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var faces := func(hover: bool) -> void:
		c.add_theme_icon_override("unchecked", Kit.tex("hudv3.switch", "off_hover" if hover else "default"))
		c.add_theme_icon_override("checked", Kit.tex("hudv3.switch", "on_hover" if hover else "on"))
	faces.call(false)
	c.add_theme_icon_override("unchecked_disabled", Kit.tex("hudv3.switch", "off_disabled"))
	c.add_theme_icon_override("checked_disabled", Kit.tex("hudv3.switch", "on_disabled"))
	c.mouse_entered.connect(func(): faces.call(true))
	c.mouse_exited.connect(func(): faces.call(false))
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## Slider: granite track, gold fill up to the knob, lightstone octagon knob with a gold gem.
static func skin_slider(sl: HSlider) -> void:
	for pair in [["slider", "hudv3.slider_track"], ["grabber_area", "hudv3.slider_fill"], ["grabber_area_highlight", "hudv3.slider_fill"]]:
		var sb: StyleBox = Kit.box(pair[1])
		if sb != null:
			sb = sb.duplicate()
			sb.content_margin_top = 7.0          # HSlider draws the track at the box's minimum height: 14 px
			sb.content_margin_bottom = 7.0
			sl.add_theme_stylebox_override(pair[0], sb)
	sl.add_theme_icon_override("grabber", Kit.tex("hudv3.slider_knob"))
	sl.add_theme_icon_override("grabber_highlight", Kit.tex("hudv3.slider_knob", "hover"))
	sl.add_theme_icon_override("grabber_disabled", Kit.tex("hudv3.slider_knob", "disabled"))
	sl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## Select: the carved hudv3 key as the box, a bone chevron, the granite well as its list.
static func skin_select(o: OptionButton) -> void:
	for pair in [["normal", "default"], ["hover", "hover"], ["pressed", "pressed"], ["focus", "default"], ["disabled", "default"],
			["hover_pressed", "pressed"]]:
		var sb: StyleBox = Kit.box("hudv3.key", pair[1])
		if sb != null:
			sb = sb.duplicate()
			sb.content_margin_left = 14.0
			sb.content_margin_right = 36.0
			o.add_theme_stylebox_override(pair[0], sb)
	var bone := Tokens.color("color.bone.50")
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		o.add_theme_color_override(c, bone)
	o.add_theme_icon_override("arrow", Kit.icon_tight("ui", "chev_d", bone, 2))
	o.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pop := o.get_popup()
	var well: StyleBox = Kit.box("hudv3.well")
	if well != null:
		well = well.duplicate()
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]: well.set_content_margin(side, 8.0)
		pop.add_theme_stylebox_override("panel", well)
	var hov: StyleBox = Kit.box("hudv3.key", "hover")
	if hov != null: pop.add_theme_stylebox_override("hover", hov)
	pop.add_theme_color_override("font_color", bone)
	pop.add_theme_color_override("font_hover_color", Color.WHITE)
	pop.add_theme_font_override("font", S.font("medium"))
	pop.add_theme_font_size_override("font_size", 16)
	pop.add_theme_constant_override("v_separation", 10)


# ------------------------------------------------------------------ rows

func _section(text: String, glyph: String) -> void:
	if _page.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 10
		_page.add_child(gap)
	_page.add_child(RU.section_head(text, "", glyph, 15))


## One row: label column + control column, the control right-aligned in its column.
func _row_shell(text: String, ctrl: Control, value: Control = null) -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = ROW_H
	h.add_theme_constant_override("separation", 12)
	var l := S.label(text, 16, S.TEXT, "medium")
	l.custom_minimum_size.x = LABEL_W
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	var col := HBoxContainer.new()
	col.custom_minimum_size.x = CTRL_W + (68.0 if value != null else 0.0)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 12)
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(ctrl)
	if value != null:
		col.add_child(value)
	h.add_child(col)
	return h


func _row_toggle(label_key: String, key: String) -> CheckButton:
	return _row_toggle_text(T.t(label_key), key)


func _row_toggle_text(text: String, key: String) -> CheckButton:
	var c := CheckButton.new()
	c.name = "Set_" + key
	c.button_pressed = bool(_val(key))
	c.focus_mode = Control.FOCUS_ALL
	skin_switch(c)
	c.toggled.connect(func(on): _put(key, on))
	AudioDirector.bind_button(c)
	_page.add_child(_row_shell(text, c))
	return c


func _row_option(label_key: String, key: String, items: Array, current = null) -> OptionButton:
	var o := OptionButton.new()
	o.name = "Set_" + key
	o.custom_minimum_size = Vector2(CTRL_W, 40)
	o.add_theme_font_override("font", S.font("medium"))
	o.add_theme_font_size_override("font_size", 16)
	skin_select(o)
	var cur = _val(key) if current == null else current
	for it in items:
		o.add_item(str(it[1]))
		o.set_item_metadata(o.item_count - 1, it[0])
		if _same(it[0], cur):
			o.select(o.item_count - 1)
	o.item_selected.connect(func(i): _put(key, o.get_item_metadata(i)))
	_page.add_child(_row_shell(T.t(label_key), o))
	return o


## JSON hands numbers back as floats (10 → 10.0): compare numbers by value, everything else as text.
static func _same(a, b) -> bool:
	if typeof(a) in [TYPE_INT, TYPE_FLOAT] and typeof(b) in [TYPE_INT, TYPE_FLOAT]:
		return is_equal_approx(float(a), float(b))
	return str(a) == str(b)


func _row_slider(label_key: String, key: String, lo: float, hi: float, step: float, fmt: Callable) -> HSlider:
	return _row_slider_text(T.t(label_key), key, lo, hi, step, fmt)


func _row_slider_text(text: String, key: String, lo: float, hi: float, step: float, fmt: Callable) -> HSlider:
	var sl := HSlider.new()
	sl.name = "Set_" + key
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = float(_val(key))
	sl.custom_minimum_size = Vector2(CTRL_W, 26)
	skin_slider(sl)
	var val := S.label(fmt.call(sl.value), 16, RU.GOLD, "bold")
	val.custom_minimum_size.x = 56
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sl.value_changed.connect(func(x):
		val.text = fmt.call(x)
		_put(key, x))
	_page.add_child(_row_shell(text, sl, val))
	return sl


func _key_group(host: VBoxContainer, title: String, glyph: String, actions: Array) -> void:
	if host.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = 8
		host.add_child(gap)
	host.add_child(RU.section_head(title, "", "prism", 15))
	for a in actions:
		var id: String = a[0]
		var cap := Parts.key(Rect2(0, 0, 128, 38), Keybinds.label(Keybinds.code(id)))
		cap.name = "Key_" + id
		cap.focus_mode = Control.FOCUS_ALL
		cap.pressed.connect(func(): _begin_capture(id, cap))
		host.add_child(_key_row(T.t(a[2]), cap))


func _fixed_key(host: VBoxContainer, text: String, cap_text: String) -> void:
	var cap := Parts.key(Rect2(0, 0, 128, 38), cap_text)
	cap.disabled = true
	cap.modulate = Color(1, 1, 1, 0.78)        # fixed keys: readable but clearly not rebindable (round-2 critique)
	host.add_child(_key_row(text, cap))


func _key_row(text: String, cap: Button) -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 40
	var l := S.label(text, 15, S.TEXT, "medium")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cap)
	return h


func _begin_capture(id: String, cap: Button) -> void:
	_cancel_capture()
	_capture_id = id
	_capture_btn = cap
	cap.text = "…"
	Parts.set_active(cap, true)
	AudioDirector.emit_at(self, "ui.open")


func _cancel_capture() -> void:
	if _capture_btn != null and is_instance_valid(_capture_btn):
		Parts.set_active(_capture_btn, false)
		_capture_btn.text = Keybinds.label(Keybinds.code(_capture_id))
	_capture_id = ""
	_capture_btn = null


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if _capture_id != "":
		var code := k.physical_keycode if k.physical_keycode != 0 else k.keycode
		if code != KEY_ESCAPE and code not in Keybinds.RESERVED:
			_put("keys", Keybinds.assign(_capture_id, code))
			AudioDirector.emit_at(self, "ui.confirm")
			_capture_btn = null
			_capture_id = ""
			select_tab("controls")        # every cap re-reads its key (a swap changes two)
		else:
			_cancel_capture()
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close_view()
