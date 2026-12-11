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
	if is_equal_approx(value, roundf(value)):
		var i := roundi(value)
		return ("%+d" % i) if signed else ("%d" % i)
	var text := (("%+.2f" if signed else "%.2f") % value).rstrip("0").rstrip(".")
	return text.replace(".", ",") if T.lang == "tr" else text

static func exact_number(value: float) -> String:
	var text := ("%.4f" % value).rstrip("0").rstrip(".")
	if text == "" or text == "-0":
		text = "0"
	return text.replace(".", ",") if T.lang == "tr" else text


static func body_range_tiles(id: String) -> float:
	var Bodies := preload("res://scripts/bodies.gd")
	var d: Dictionary = Bodies.def(id)
	if Bodies.role(id) == "supporter":
		var cv: Dictionary = d.get("coverage", {})
		for k in ["r", "link_r", "partner_r"]:
			if cv.has(k):
				return float(cv[k])
		return 3.0
	if d.has("range"):
		return float(d.range)
	return 3.5 + float(d.get("range_add", 0.0))


## Concrete single-sentence description of what a v2 body does, populated from its real grade values (D6 / K-İpucu).
static func body_mechanic_line(id: String, grade: int) -> String:
	var Bodies := preload("res://scripts/bodies.gd")
	var g := clampi(grade, 1, 5)
	if Bodies.role(id) == "supporter":
		return _support_text(id)
	var mech := str(Bodies.mechanic(id))
	var v := {}
	match mech:
		"focus":
			v = {"n": str(int(Bodies.value(id, "focus_stacks", g, 2))), "pct": exact_number(float(Bodies.value(id, "per_stack", g, 0.1)) * 100.0)}
		"bounce":
			v = {"n": str(int(Bodies.value(id, "bounces", g, 1))), "r": exact_number(float(Bodies.value(id, "range", g, 1.8))),
				"drop": exact_number((1.0 - float(Bodies.value(id, "falloff", g, 0.7))) * 100.0)}
		"split":
			v = {"n": str(int(Bodies.value(id, "targets", g, 2))), "pct": exact_number(float(Bodies.value(id, "split_power", g, 0.6)) * 100.0)}
		"echo":
			v = {"n": str(int(Bodies.value(id, "every", g, 6))), "delay": exact_number(float(Bodies.value(id, "delay", g, 0.5))),
				"pct": exact_number(float(Bodies.value(id, "echo_power", g, 0.35)) * 100.0)}
		"pierce":
			v = {"n": str(int(Bodies.value(id, "targets", g, 2))), "drop": exact_number((1.0 - float(Bodies.value(id, "falloff", g, 0.8))) * 100.0)}
		"mark":
			v = {"dur": exact_number(float(Bodies.value(id, "dur", g, 3.0))), "pct": exact_number(float(Bodies.value(id, "taken", g, 0.04)) * 100.0)}
		"aura":
			v = {"r": exact_number(float(Bodies.value(id, "radius", g, 2.5))), "pct": exact_number(float(Bodies.value(id, "aps_aura", g, 0.04)) * 100.0)}
		"death_wave":
			v = {"r": exact_number(float(Bodies.value(id, "radius", g, 1.2))), "pct": exact_number(float(Bodies.value(id, "wave_frac", g, 0.15)) * 100.0)}
		"traps":
			v = {"n": str(int(Bodies.value(id, "traps", g, 1))), "dur": exact_number(float(Bodies.value(id, "life", g, 8.0))),
				"pct": exact_number(float(Bodies.value(id, "trap_power", g, 1.5)) * 100.0)}
		"proximity":
			v = {"pct": exact_number(float(Bodies.value(id, "near_bonus", g, 0.1)) * 100.0)}
		"rhythm":
			v = {"n": str(int(Bodies.value(id, "every", g, 4))), "mult": exact_number(float(Bodies.value(id, "mult", g, 1.6)))}
		"slow_tile":
			v = {"dur": exact_number(float(Bodies.value(id, "dur", g, 2.0))), "pct": exact_number(float(Bodies.value(id, "slow", g, 0.05)) * 100.0),
				"cap": exact_number(float(Bodies.value(id, "slow_cap", g, 0.35)) * 100.0)}
		"disrupt":
			v = {"dur": exact_number(float(Bodies.value(id, "dur", g, 3.0))), "heal": exact_number(float(Bodies.value(id, "heal_cut", g, 0.15)) * 100.0),
				"armor": exact_number(float(Bodies.value(id, "armor_break", g, 0.03)) * 100.0)}
		"execute":
			v = {"thr": exact_number(float(Bodies.value(id, "threshold", g, 0.4)) * 100.0),
				"pct": exact_number((float(Bodies.value(id, "mult", g, 1.15)) - 1.0) * 100.0),
				"cap": exact_number((float(Bodies.value(id, "boss_mult_cap", g, 1.25)) - 1.0) * 100.0)}
	return T.t("body_mechanic_" + mech, v)


static func body_stats(item: Dictionary) -> String:
	if preload("res://scripts/towers.gd").is_v2_body(item):
		var Bodies := preload("res://scripts/bodies.gd")
		var id := str(item.tower)
		if Bodies.role(id) == "supporter":
			var potency: float = float(Bodies.def(id).get("potency", 1.0)) * preload("res://scripts/support/support_data.gd").grade_potency(int(item.grade))
			return T.t("body_stats_support", {"p": exact_number(potency)})
		return T.t("body_stats_v2", {"d": number(Bodies.rune_mult(id, int(item.grade))), "a": number(Bodies.aps(id, int(item.grade)))})
	var rolls: Dictionary = item.get("rolls", {})
	return T.t("body_stats", {"a": number(float(rolls.get("attack", 1.0))), "p": number(float(rolls.get("power", 1.0))), "r": number(float(rolls.get("range_add", 0.0)), true)})

## One body description for shop cards, armory slots and the tower card (D6 / K-İpucu: concrete, numbered, no advice/helper lines).
static func body_tip(item: Dictionary, legacy := false) -> String:
	var Towers := preload("res://scripts/towers.gd")
	if Towers.is_v2_body(item):
		var Bodies := preload("res://scripts/bodies.gd")
		var id := str(item.tower)
		var grade := clampi(int(item.grade), 1, 5)
		var text := "[b]%s[/b] · %s · G%d\n" % [body_name(item), T.t("rarity_" + Bodies.rarity(id)), grade]
		text += body_stats(item) + " · " + T.t("body_stat_range") + " " + T.t("body_stat_tiles", {"n": exact_number(body_range_tiles(id))})
		text += "\n" + body_mechanic_line(id, grade)
		return text
	var cls: Dictionary = {"shape": "single"} if legacy else Towers.data().classes[str(item.tower)]
	var rolls: Dictionary = item.get("rolls", {})
	var values := {}
	for key in cls:
		if cls[key] is int or cls[key] is float:
			values[key] = exact_number(float(cls[key]))
	var text := "[b]%s[/b]\n%s" % [body_name(item), T.t("class_effect_" + str(cls.shape), values)]
	text += "\n" + body_stats(item)
	text += "\n" + T.t("body_total_stats", {"a": exact_number(float(cls.get("attack", 1.0)) * float(rolls.get("attack", 1.0))), "p": exact_number(float(cls.get("power", 1.0)) * float(rolls.get("power", 1.0))), "r": number(float(cls.get("range_add", 0.0)) + float(rolls.get("range_add", 0.0)), true), "m": number(float(cls.get("range_mult", 1.0)))})
	return text

## Supporter coverage/clock text comes from the same body data the runtime selects with.
static func _support_text(id: String) -> String:
	var d: Dictionary = preload("res://scripts/bodies.gd").def(id)
	var cv: Dictionary = d.get("coverage", {})
	var provider := str(cv.get("provider", "circle"))
	var v := {}
	match provider:
		"annulus":
			v = {"inner": exact_number(float(cv.get("r_in", 0.0))), "outer": exact_number(float(cv.get("r", 0.0)))}
		"cone":
			v = {"r": exact_number(float(cv.get("r", 0.0)))}
		"attacker_area", "graph":
			v = {"r": exact_number(float(cv.get("link_r", 0.0)))}
		"overlap":
			v = {"n": str(int(cv.get("min_overlap", 2))), "r": exact_number(float(cv.get("r", 0.0)))}
		"triangle":
			v = {"r": exact_number(float(cv.get("partner_r", 0.0)))}
		_:
			v = {"r": exact_number(float(cv.get("r", 0.0)))}
	var text := T.t("support_coverage_" + provider, v)
	var clock: Dictionary = d.get("clock", {})
	var kind := str(clock.get("kind", "always"))
	if kind != "always":
		match kind:
			"pulse":
				v = {"period": exact_number(float(clock.get("period_s", 0.0))), "window": exact_number(float(clock.get("window_s", 0.0)))}
			"dwell":
				v = {
					"start": exact_number(float(clock.get("start", 0.0))),
					"max": exact_number(float(clock.get("max", 0.0))),
					"ramp": exact_number(float(clock.get("ramp_s", 0.0))),
				}
			"threshold":
				v = {"pct": exact_number(float(clock.get("hp_below", 0.0)) * 100.0)}
		text += "\n" + T.t("support_clock_" + kind, v)
	return text


## Penpot "Merchant / panel": block stone frame, moss on top, glowing rune stones in the corners (sheet merchant8).
static func panel_box() -> StyleBox:
	return V8.box("panel8", 24)

## A section title over the Penpot "Merchant / divider" (thin gold line, centre diamond).
static func section(text: String) -> Control:
	var label := S.label(text, 16, V8.INK, "head")
	label.custom_minimum_size = Vector2(0, 22)
	return label
