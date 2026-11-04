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

## Every button is ONE stone brick (Penpot rcui / btn13_*, user 2026-11-04: "the button itself like a brick"; "make
## their width adjustable"): nine-slice margins 14 with a flat face centre, so any width works; seeded hairline cracks
## are laid over it by ui/stone_decor.gd (every button cracks differently).
static func skin_button(button: Button, kind: String = "stone") -> void:
	var family: String = kind if kind in ["stone", "gold", "danger"] else "stone"
	button.focus_mode = Control.FOCUS_NONE          # mouse UI: no keyboard focus that could swallow Space / Enter (AO8)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var suffix: String = {"hover_pressed": "pressed", "focus": "hover"}.get(state, state)
		var key: String = "btn13_disabled" if state == "disabled" else "btn13_%s_%s" % [family, suffix]
		button.add_theme_stylebox_override(state, UI.box(key, Vector4(14, 14, 14, 14), Vector4(12, 6, 12, 8)))
	if not button.has_meta("no_cracks"):
		preload("res://ui/stone_decor.gd").attach(button, "cracks", str(button.name) + ":" + family + ":" + str(button.get_instance_id() % 7))
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		button.add_theme_color_override(key, Color("#3A2A0A") if kind == "gold" else Color("#2B2730"))
	# btn8_disabled is light stone: a dark muted ink stays readable (MUTED vanished on it)
	button.add_theme_color_override("font_disabled_color", Color("#5C5662"))
	button.add_theme_color_override("icon_disabled_color", Color("#5C5662"))
	button.add_theme_font_override("font", S.font("bold"))
	button.add_theme_font_size_override("font_size", 15)


## Exact artwork already used on the Penpot screen, kept at its designed dimensions.
## State feedback changes tint only; the face is never rebuilt from a generic tile.
## The screen buttons (Craft, Cancel, Start wave, menu, speed) use the same stone brick as every other button now
## (AN3: one adjustable family instead of fixed-size pictures); `key` still names their role for tests and tools.
static func skin_screen_button(button: Button, key: String, pressed_key := "") -> void:
	var kind := "gold" if key in ["craft_penpot", "start_penpot"] else "stone"
	skin_button(button, kind)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if key in ["speed_penpot", "menu_penpot"]:
		button.set_meta("no_cracks", true)                # tiny square buttons: no room for a crack
		var decor := button.get_node_or_null("StoneDecor")
		if decor != null: decor.queue_free()
	button.set_meta("penpot_face", key)
