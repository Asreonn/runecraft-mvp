extends RefCounted
## v8 tokens and Penpot texture skins. Coordinates are 1×, exports are 2×.
const UI := preload("res://ui/skin.gd")
const S := preload("res://ui/style.gd")
const INK := Color("#ECE6D6")
const MANA_INK := Color("#9FD6FF")
const STONE_INK := Color("#E2C8FF")
const SOLD_INK := Color("#7A2A30")
const BLOCKED_INK := Color("#FFB3B8")
const SCRIM := Color("#1A1820")
const WELL := Color("#2A2830")
const DIM := Color("#B9B2C4")
const MUTED := Color("#8C8590")
const GOLD := Color("#F2C14E")
const FACE := Color("#3B3842")
const DEEP := Color("#2B2930")
const MAGIC := Color("#D6C9A0")
const LINK := Color("#E2B26A")
const GROOVE := Color("#1A1820")
const RARITY := {"common": Color("#8B909C"), "uncommon": Color("#58C153"), "rare": Color("#3B95EA"), "epic": Color("#A35EE9"), "legendary": Color("#E9A12B")}
const PANEL_WIDTH := 604.0
## Every top HUD element shares one visible top edge (user, 2026-11-04: "align the top edges, a bit higher"). The
## Penpot plaques carry 4.5 px of transparent air above their stone rim (resources, wave bar), the menu button 1 px
## and the tabs none, so each offset subtracts its own air.
const TOP_EDGE := 16.0
const TOP_AIR := {"plaque": 4.0, "button": 1.0, "tab": 0.0}
const PANEL_TOP := 68.0
const EDGE := 24.0
const PAD := 26.0

static func tex(key: String) -> Texture2D:
	return UI.tex(key)

static func box(key: String, margins: float = 24.0) -> StyleBox:
	return UI.box(key, Vector4(margins, margins, margins, margins))

static func skin_button(button: Button, kind: String = "stone") -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var suffix: String = "pressed" if state == "hover_pressed" else state
		var key := "btn10_%s_%s" % [kind, suffix]
		button.add_theme_stylebox_override(state, UI.box(key, Vector4(16, 14, 16, 14), Vector4(12, 6, 12, 6)))
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		button.add_theme_color_override(key, Color("#3A2A0A") if kind == "gold" else Color("#2B2730"))
	# btn8_disabled is light stone: a dark muted ink stays readable (MUTED vanished on it)
	button.add_theme_color_override("font_disabled_color", Color("#5C5662"))
	button.add_theme_color_override("icon_disabled_color", Color("#5C5662"))
	button.add_theme_font_override("font", S.font("bold"))
	button.add_theme_font_size_override("font_size", 15)


## Exact artwork already used on the Penpot screen, kept at its designed dimensions.
## State feedback changes tint only; the face is never rebuilt from a generic tile.
static func skin_screen_button(button: Button, key: String, pressed_key := "") -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var source: String = pressed_key if state in ["pressed", "hover_pressed"] and pressed_key != "" else key
		var face = UI.TexBox.new().setup(tex(source), Vector4.ZERO, Vector4(10, 4, 10, 4))
		if state == "hover": face.modulate = Color(1.06, 1.06, 1.06)
		if state in ["pressed", "hover_pressed"]: face.modulate = Color(0.94, 0.94, 0.94)
		if state == "disabled": face.modulate = Color(0.72, 0.72, 0.72)
		button.add_theme_stylebox_override(state, face)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.set_meta("penpot_face", key)
