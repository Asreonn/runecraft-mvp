extends RefCounted
## Small HUD widget builders (texture rect, icon, Penpot button, chip, title, pop tween), shared by hud.gd and
## its page / card / tooltip parts. Split out of hud.gd (free-model review, finding 1 / 9).

const S := preload("res://ui/style.gd")
const UISkin := preload("res://ui/skin.gd")


static func tex_rect(name: String, sz: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = UISkin.tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.custom_minimum_size = sz
	t.size = sz
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func icon(name: String, px := 24) -> TextureRect:
	var t := tex_rect("icon_" + name, Vector2(px, px))
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


static func btn(text: String, kind := "btn", sz := Vector2(0, 44), icon := "", cb := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = sz
	preload("res://ui/style_v8.gd").skin_button(b, "gold" if kind in ["btn_gold", "btn_rune"] else ("danger" if kind == "btn_bad" else "stone"))
	b.add_theme_font_override("font", S.font("bold"))
	b.add_theme_font_size_override("font_size", 15)
	if icon != "":
		b.icon = UISkin.tex("icon_" + icon)
		b.expand_icon = true                     # scale the 2x icon to the button, never inflate its height
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_constant_override("h_separation", 8)
		if icon not in ["mana", "stone"]:
			# monochrome glyphs (icons_v8 "ui/*") take the button's ink colour, like its text (AF11);
			# the currencies keep their own colour
			for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
				b.add_theme_color_override(k, Color("#1E1D24") if kind != "btn_bad" else Color("#2A1214"))
			b.add_theme_color_override("icon_disabled_color", Color("#3E3C44"))
	var style = preload("res://ui/style_v8.gd")
	if sz == Vector2(40, 40):
		style.skin_screen_button(b, "speed_penpot", "speed_pressed_penpot")
	elif sz == Vector2(46, 46):
		style.skin_screen_button(b, "menu_penpot")
	elif sz == Vector2(196, 48) and kind == "btn_gold":
		style.skin_screen_button(b, "start_penpot")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if cb.is_valid():
		b.pressed.connect(cb)
	preload("res://ui/rune_ui.gd").attach_button_fx(b)
	return b


static func chip(edge := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UISkin.box("chip" + edge, Vector4(-1, -1, -1, -1), Vector4(10, 4, 12, 4)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Section heading (inventory, merchant, menu…). User 2026-11-19: "the headings are not nice, not readable" → at least
## 16 px, the light trim colour and a thin dark outline so they read on every panel texture.
static func title(t: String, size := 16, col := Color("#ECE6D6")) -> Label:
	var l := S.label(t, maxi(size, 16), col, "head")
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.85))
	return l


static func pop(c: Control, sc := 1.15) -> void:
	preload("res://ui/ui_motion.gd").pop(c, sc - 1.0)


## Live labels should not invalidate text layout while their displayed value is unchanged.
static func set_text(control, value: String) -> void:
	if control.text != value:
		control.text = value
