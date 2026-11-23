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
	if kind == "head" and not _fonts.has(kind):
		var base: FontFile = Assets.font("res://fonts/Cinzel-Variable.ttf")   # OFL, carved-stone capitals
		var fv := FontVariation.new()
		fv.base_font = base
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
		_fonts[kind] = fv
	if kind == "story" and not _fonts.has(kind):
		# narrative voice (M03/QoL 2026-11-19): the serif display face, softly slanted — story text reads as
		# a tale, never as one more outcome line; the same runtime font cache rules as every other kind
		var tale: FontFile = Assets.font("res://fonts/NotoSerifDisplay-Bold.ttf")
		var sv := FontVariation.new()
		sv.base_font = tale
		sv.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.22, 1.0), Vector2.ZERO)
		_fonts[kind] = sv
	if not _fonts.has(kind):
		var path: String = {"head": "res://fonts/NotoSerifDisplay-Bold.ttf", "bold": "res://fonts/NotoSans-Bold.ttf",
			"medium": "res://fonts/NotoSans-Medium.ttf"}.get(kind, "res://fonts/NotoSans-Regular.ttf")
		var f: FontFile = Assets.font(path)   # runtime load: no editor import needed
		f.hinting = TextServer.HINTING_LIGHT
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_fonts[kind] = f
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


