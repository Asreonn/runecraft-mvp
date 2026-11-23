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

static func pack_name(pack: Dictionary) -> String:
	# QoL tur 3: a storefront die names itself ("Kule zarı"), not "Sıradan Zar · Herhangi kule Paketi" —
	# the gamble is the die, and its reward stays hidden by design.
	if str(pack.get("size", "")) == "die":
		return T.t("v8_die_name_rune" if str(pack.kind) == "rune_any" else "v8_die_name_tower")
	return T.t("pack_name", {"quality": T.t("rarity_" + str(pack.quality)), "size": T.t("pack_size_" + str(pack.size)), "kind": T.t("pack_kind_" + str(pack.kind))})

static func body_name(item: Dictionary) -> String:
	# VN3-2b: a v2 body names itself from the body data; legacy class items keep the class word.
	if preload("res://scripts/towers.gd").is_v2_body(item):
		var id := str(item.tower)
		var d: Dictionary = preload("res://scripts/bodies.gd").def(id)
		return str(d.get(T.lang, d.get("en", id))) if not d.is_empty() else id
	return T.t("body_name", {"quality": T.t("rarity_" + str(item.rarity)), "class": T.t("class_" + str(item.tower))})

static func number(value: float, signed := false) -> String:
	var text := ("%+.2f" if signed else "%.2f") % value
	return text.replace(".", ",") if T.lang == "tr" else text

static func exact_number(value: float) -> String:
	var text := ("%.4f" % value).rstrip("0").rstrip(".")
	return text.replace(".", ",") if T.lang == "tr" else text

static func body_stats(item: Dictionary) -> String:
	if preload("res://scripts/towers.gd").is_v2_body(item):
		var Bodies := preload("res://scripts/bodies.gd")
		return T.t("body_stats_v2", {"d": number(Bodies.rune_mult(str(item.tower), int(item.grade))), "a": number(Bodies.aps(str(item.tower), int(item.grade)))})
	var rolls: Dictionary = item.get("rolls", {})
	return T.t("body_stats", {"a": number(float(rolls.get("attack", 1.0))), "p": number(float(rolls.get("power", 1.0))), "r": number(float(rolls.get("range_add", 0.0)), true)})

## One body description for shop cards, armory slots and the tower card. A v2 body reads its own data
## (fixed rarity, grade, damage, APS, mechanic); only a legacy class item describes class multipliers.
static func body_tip(item: Dictionary, legacy := false) -> String:
	var Towers := preload("res://scripts/towers.gd")
	if Towers.is_v2_body(item):
		var Bodies := preload("res://scripts/bodies.gd")
		var id := str(item.tower)
		var grade := clampi(int(item.grade), 1, 5)
		var text := "[b]%s[/b] · %s · G%d\n" % [body_name(item), T.t("rarity_" + Bodies.rarity(id)), grade]
		text += T.t("body_stats_v2", {"d": number(Bodies.rune_mult(id, grade)), "a": number(Bodies.aps(id, grade))})
		text += "\n" + T.t("body_mechanic_" + str(Bodies.mechanic(id)))
		text += "\n" + T.t("body_use")
		return text
	var cls: Dictionary = {"shape": "single"} if legacy else Towers.data().classes[str(item.tower)]
	var rolls: Dictionary = item.get("rolls", {})
	var values := {}
	for key in cls:
		if cls[key] is int or cls[key] is float:
			values[key] = exact_number(float(cls[key]))
	var text := "[b]%s[/b]\n%s" % [body_name(item), T.t("class_effect_" + str(cls.shape), values)]
	text += "\n" + T.t("body_class_stats", {"a": number(float(cls.get("attack", 1.0))), "p": number(float(cls.get("power", 1.0))), "r": number(float(cls.get("range_add", 0.0)), true), "m": number(float(cls.get("range_mult", 1.0)))})
	text += "\n" + T.t("body_roll_stats") + "\n" + body_stats(item)
	text += "\n" + T.t("body_total_stats", {"a": exact_number(float(cls.get("attack", 1.0)) * float(rolls.get("attack", 1.0))), "p": exact_number(float(cls.get("power", 1.0)) * float(rolls.get("power", 1.0))), "r": number(float(cls.get("range_add", 0.0)) + float(rolls.get("range_add", 0.0)), true), "m": number(float(cls.get("range_mult", 1.0)))})
	text += "\n" + T.t("body_grafts") + "\n" + T.t("summon_class_note") + "\n" + T.t("body_use")
	return text

## Penpot "Merchant / panel": block stone frame, moss on top, glowing rune stones in the corners (sheet merchant8).
static func panel_box() -> StyleBox:
	return V8.box("panel8", 24)

## A section title over the Penpot "Merchant / divider" (thin gold line, centre diamond).
static func section(text: String) -> Control:
	var label := S.label(text, 16, V8.INK, "head")
	label.custom_minimum_size = Vector2(0, 22)
	return label
