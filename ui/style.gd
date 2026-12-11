extends RefCounted
## Shared UI palette, runtime font cache and label factory for the Penpot-based HUD.
const Assets := preload("res://scripts/runtime_assets.gd")

const BEVEL_DARK := Color("#141418")
const TRIM_LIGHT := Color("#ECE6D6")
const TRIM_DARK := Color("#5A5A62")
const RUNE := Color("#7FE3F0")           # glowing groove / rune light
const TEXT := Color("#F1EBDD")
const TEXT_DIM := Color("#C4BEB0")
const TEXT_MUTED := Color("#8C877D")
const MANA := Color("#5CB9FF")
const GOOD := Color("#8ED45E")
const BAD := Color("#F06A5A")
const GOLD := Color("#F2C14E")
## Icon tint per rune family = Penpot tokens rune.* (rc.core). Icons are single-colour glyphs; the family colour makes
## them recognisable (user, 2026-11-02). Non-rune icons stay bone (icon.fg).
const FAMILY_TINT := {"fire": Color("#FF9A3C"), "ice": Color("#A6E2F7"), "electric": Color("#B79BFF"), "poison": Color("#A6E35C"),
	"water": Color("#5AA8F0"), "stone": Color("#C9B796"), "light": Color("#F6E08A"), "blood": Color("#E4505E"),
	"meteor": Color("#FF74DA"), "volcano": Color("#FF6A1A"), "golem": Color("#6FF0D0"), "hive": Color("#F7C452"), "mana": Color("#D6FFF4"), "wind": Color("#B7D9C1")}
const ICON_FG := Color("#ECE6D6")


static func family_tint(rune_id: String, fallback: Color = ICON_FG) -> Color:
	return FAMILY_TINT.get(rune_id, fallback)


static var _fonts: Dictionary = {}


static func font(kind := "body") -> Font:
	## One type system (user 30 Nov: "the fonts are inconsistent between panels"): every old role maps onto the
	## HUD v3 token fonts — display / titles / story in Eczar, everything else in Nunito.
	if not _fonts.has(kind):
		var Tokens := preload("res://ui/tokens.gd")
		var role: String = {"head": "panel_title", "display": "panel_title", "story": "story", "bold": "body_strong",
			"black": "button", "medium": "body"}.get(kind, "body")
		_fonts[kind] = Tokens.font(role)
	return _fonts[kind]


static func label(text: String, size := 16, c := TEXT, kind := "body") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


