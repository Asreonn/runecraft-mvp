extends RefCounted
## Merchant skin seam. Every picture is an existing Penpot export; replace this helper when dedicated art lands.
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
const T := preload("res://ui/i18n.gd")
const QUALITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const LIGHTS := [Color("#8B909C"), Color("#58C153"), Color("#3B95EA"), Color("#A35EE9"), Color("#E9A12B")]
const STONE := Color("#C69CFF")
const WIDTH := 440.0
const SLIDE_SECONDS := 0.26

static func colour(quality: String) -> Color:
	return LIGHTS[maxi(0, QUALITIES.find(quality))]

static func pack_name(pack: Dictionary) -> String:
	return T.t("pack_name", {"quality": T.t("rarity_" + str(pack.quality)), "size": T.t("pack_size_" + str(pack.size)), "kind": T.t("pack_kind_" + str(pack.kind))})

static func body_name(item: Dictionary) -> String:
	return T.t("body_name", {"quality": T.t("rarity_" + str(item.rarity)), "class": T.t("class_" + str(item.tower))})

static func body_tip(item: Dictionary) -> String:
	return "[b]%s[/b]\n%s\n%s" % [body_name(item), T.t("body_stats", {"a": "%.2f" % float(item.rolls.attack), "p": "%.2f" % float(item.rolls.power), "r": "%+.2f" % float(item.rolls.range_add)}), T.t("body_use")]

## Penpot "Merchant / panel": block stone frame, moss on top, glowing rune stones in the corners (sheet merchant8).
static func panel_box() -> StyleBox:
	return UI.box("merchant_panel", Vector4(44, 44, 44, 44), Vector4(30, 34, 30, 30))

## Penpot "Merchant / header": a stone bar with rune stone end caps behind the merchant name.
static func header_box() -> StyleBox:
	return UI.box("merchant_header", Vector4(40, 14, 40, 14), Vector4(40, 6, 12, 6))

## A section title over the Penpot "Merchant / divider" (thin gold line, centre diamond).
static func section(text: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var l := S.label(text, 16, Color("#B9B5BD"), "head")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var d := TextureRect.new()
	d.texture = UI.tex("merchant_divider")
	d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d.stretch_mode = TextureRect.STRETCH_SCALE
	d.custom_minimum_size = Vector2(0, 14)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	return v
