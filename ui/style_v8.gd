extends RefCounted
## v8 tokens and Penpot texture skins. Coordinates are 1×, exports are 2×.
const Assets := preload("res://scripts/runtime_assets.gd")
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
const PANEL_WIDTH := 472.0
## Every top HUD element shares one visible top edge (y=16, height 44+6, panel top y=76; summary_r8_3_olcek_lejant.png).
const TOP_EDGE := 16.0
const TOP_AIR := {"plaque": 0.0, "button": 0.0, "tab": 0.0}
const PANEL_TOP := 76.0
const EDGE := 24.0
const PAD := 23.0

static func tex(key: String) -> Texture2D:
	return UI.tex(key)

static func box(key: String, margins: float = 24.0) -> StyleBox:
	return UI.box(key, Vector4(margins, margins, margins, margins))

## Every button is ONE stone brick (Penpot rcui / btn13_*, user 2026-11-04: "the button itself like a brick"; "make
## their width adjustable"): nine-slice margins 14 with a flat face centre, so any width works.
static func skin_button(button: Button, kind: String = "stone") -> void:
	var family: String = kind if kind in ["stone", "gold", "danger"] else "stone"
	button.focus_mode = Control.FOCUS_NONE          # mouse UI: no keyboard focus that could swallow Space / Enter (AO8)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var suffix: String = {"hover_pressed": "pressed", "focus": "hover"}.get(state, state)
		var rk: String = "rune/button__%s__%s" % [{"stone": "secondary", "gold": "primary", "danger": "danger"}[family], {"hover_pressed": "pressed"}.get(state, state)]
		var key: String = rk if Assets.exists("res://assets/ui/%s.png" % rk) else ("btn13_disabled" if state == "disabled" else "btn13_%s_%s" % [family, suffix])
		var sb = UI.box(key, Vector4(26, 18, 26, 22), Vector4(14, 5, 14, 5)) if key.begins_with("rune/") else UI.box(key, Vector4(14, 14, 14, 14), Vector4(12, 6, 12, 6))
		if key.begins_with("rune/"):
			# Penpot stone buttons (184x61 @1x = 8 pad + 40 face + 5 3D stone depth + 8 pad):
			# hang the 5px depth lip cleanly below the control rect so text centers dead-on the stone face.
			sb.expand = Vector4(8, 8, 8, 13)
			sb.tile_center_x = true
		button.add_theme_stylebox_override(state, sb)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
		button.add_theme_color_override(key, Color("#3A240A") if family == "gold" else (Color("#FFF1E6") if family == "danger" else Color("#26222C")))
	# btn8_disabled is light stone: a dark muted ink stays readable (MUTED vanished on it)
	button.add_theme_color_override("font_disabled_color", Color("#5C5662"))
	button.add_theme_color_override("icon_disabled_color", Color("#5C5662"))
	button.add_theme_font_override("font", S.font("head"))
	button.add_theme_font_size_override("font_size", 14)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	preload("res://ui/ui_primitives.gd").attach_button_fx(button)


## Exact artwork already used on the Penpot screen, kept at its designed dimensions.
## State feedback changes tint only; the face is never rebuilt from a generic tile.
## The screen buttons (Craft, Cancel, Start wave, menu, speed) use the same stone brick as every other button now
## (AN3: one adjustable family instead of fixed-size pictures); `key` still names their role for tests and tools.
static func skin_screen_button(button: Button, key: String, pressed_key := "") -> void:
	var kind := "gold" if key in ["craft_penpot", "start_penpot"] else "stone"
	skin_button(button, kind)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.set_meta("penpot_face", key)
