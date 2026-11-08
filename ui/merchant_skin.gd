extends RefCounted
## Merchant skin seam. Every picture is an existing Penpot export; replace this helper when dedicated art lands.
const S := preload("res://ui/style.gd")
const UI := preload("res://ui/skin.gd")
const V8 := preload("res://ui/style_v8.gd")
const T := preload("res://ui/i18n.gd")
const QUALITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const LIGHTS := [V8.RARITY.common, V8.RARITY.uncommon, V8.RARITY.rare, V8.RARITY.epic, V8.RARITY.legendary]
const STONE := V8.STONE_INK
const WIDTH := 604.0
const SLIDE_SECONDS := 0.26

static func colour(quality: String) -> Color:
	return LIGHTS[maxi(0, QUALITIES.find(quality))]

static func type_colour(_kind: String) -> Color:
	return V8.DIM

static func pack_name(pack: Dictionary) -> String:
	return T.t("pack_name", {"quality": T.t("rarity_" + str(pack.quality)), "size": T.t("pack_size_" + str(pack.size)), "kind": T.t("pack_kind_" + str(pack.kind))})

static func body_name(item: Dictionary) -> String:
	return T.t("body_name", {"quality": T.t("rarity_" + str(item.rarity)), "class": T.t("class_" + str(item.tower))})

static func number(value: float, signed := false) -> String:
	var text := ("%+.2f" if signed else "%.2f") % value
	return text.replace(".", ",") if T.lang == "tr" else text

static func exact_number(value: float) -> String:
	var text := ("%.4f" % value).rstrip("0").rstrip(".")
	return text.replace(".", ",") if T.lang == "tr" else text

static func body_stats(item: Dictionary) -> String:
	var rolls: Dictionary = item.get("rolls", {})
	return T.t("body_stats", {"a": number(float(rolls.get("attack", 1.0))), "p": number(float(rolls.get("power", 1.0))), "r": number(float(rolls.get("range_add", 0.0)), true)})

static func body_tip(item: Dictionary, legacy := false) -> String:
	var towers = preload("res://scripts/towers.gd")
	var cls: Dictionary = {"shape": "single"} if legacy else towers.data().classes[str(item.tower)]
	var rolls: Dictionary = item.get("rolls", {})
	var values := {}
	for key in cls:
		if cls[key] is int or cls[key] is float:
			values[key] = exact_number(float(cls[key]))
	var text := "[b]%s[/b]\n%s" % [body_name(item), T.t("class_effect_" + str(cls.shape), values)]
	text += "\n" + T.t("body_class_stats", {"a": number(float(cls.get("attack", 1.0))), "p": number(float(cls.get("power", 1.0))), "r": number(float(cls.get("range_add", 0.0)), true), "m": number(float(cls.get("range_mult", 1.0)))})
	text += "\n" + T.t("body_roll_stats") + "\n" + body_stats(item)
	text += "\n" + T.t("body_total_stats", {"a": exact_number(float(cls.get("attack", 1.0)) * float(rolls.get("attack", 1.0))), "p": exact_number(float(cls.get("power", 1.0)) * float(rolls.get("power", 1.0))), "r": number(float(cls.get("range_add", 0.0)) + float(rolls.get("range_add", 0.0)), true), "m": number(float(cls.get("range_mult", 1.0)))})
	text += "\n" + T.t("body_passive_slots", {"n": int(towers.data().rarities[str(item.rarity)].slots)})
	text += "\n" + T.t("body_grafts") + "\n" + T.t("summon_class_note") + "\n" + T.t("body_use")
	return text

static func offer_box() -> StyleBox:
	return V8.box("panel8", 24)

## Penpot "Merchant / panel": block stone frame, moss on top, glowing rune stones in the corners (sheet merchant8).
static func panel_box() -> StyleBox:
	return V8.box("panel8", 24)

## Penpot "Merchant / header": a stone bar with rune stone end caps behind the merchant name.
static func header_box() -> StyleBox:
	return StyleBoxEmpty.new()

## A section title over the Penpot "Merchant / divider" (thin gold line, centre diamond).
static func section(text: String) -> Control:
	var label := S.label(text, 16, V8.INK, "head")
	label.custom_minimum_size = Vector2(0, 22)
	return label
