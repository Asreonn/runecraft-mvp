extends RefCounted
## Text of a skill-tree node, generated from its effect data (ST3, 2026-11-23) — the same entries the runtime reads
## (build_mods.gd / unlocks.gd), so a tooltip can never promise something else than the game does. Numbers are shown
## as the modifier contributes them (+6 %, ×1.25 tick speed, +1 stack …); the "now → after" preview of a build is
## BuildMods.value() itself (meta_trees_view.gd).

const T := preload("res://ui/i18n.gd")
const STree := preload("res://scripts/meta/tree_engine.gd")

const ICONS := {
	"dot": "icon_st_burn", "area": "icon_ab_meteor_strike", "control": "icon_st_slow", "crit": "icon_cl_sharpshooter",
	"towers": "icon_tower", "chain": "icon_ab_chain", "graft": "icon_ab_confluence", "mana": "icon_mana",
	"merchant": "icon_shop", "artifacts": "icon_ar_S01", "core": "icon_play",
	"runes": "icon_ab_fire_hit", "merchants": "icon_shop", "features": "icon_gear",
}


static func name_of(id: String) -> String:
	return T.t("st3_" + id)


static func _dec(v: float, decimals := 2, signed := false) -> String:
	var pattern := ("%+" if signed else "%") + "." + str(decimals) + "f"     # the unsigned form lost its "%" (3 Dec fix)
	var s := pattern % v
	return s.replace(".", ",") if T.lang == "tr" else s


static func _pct(v: float) -> String:
	var p := v * 100.0
	var decimals := 0 if absf(p - roundf(p)) < 0.05 else 1
	if T.lang == "tr":
		var sign := "+" if p > 0.0 else ("-" if p < 0.0 else "")
		return sign + "%" + _dec(absf(p), decimals)
	return _dec(p, decimals, true) + "%"


static func _word(k: String, v: Variant) -> String:
	var key := "st3_w_%s_%s" % [k, str(v)]
	return T.t(key) if T.has(key) else str(v)


## "(Yanma)" / "(Ateş rünü)" … filter of an effect as a short qualifier ("" = applies to everything).
static func filter_text(f: Dictionary) -> String:
	var parts: Array = []
	for k in ["status", "element", "rune", "unit", "mechanic"]:
		if f.has(k):
			var vs: Array = f[k] if f[k] is Array else [f[k]]
			parts.append(", ".join(vs.map(func(x): return _word(k, x))))
	if f.has("dot"): parts.append(T.t("st3_w_dot") if bool(f.dot) else T.t("st3_w_hit"))
	if f.has("native"): parts.append(T.t("st3_w_native") if bool(f.native) else T.t("st3_w_graft"))
	if f.has("summon") and bool(f.summon): parts.append(T.t("st3_w_summon"))
	return "" if parts.is_empty() else " (" + ", ".join(parts) + ")"


## One line per effect.
static func effect_line(e: Dictionary) -> String:
	var stat := str(e.stat)
	var f := filter_text(e.get("filter", {}))
	match str(e.get("kind", "")):
		"unlock":
			return T.t("st3_un_" + str(e.category), {"v": _word(str(e.category), e.value)})
		"flag":
			if stat == "effect_flag":
				return T.t("st3_flag_" + str(e.value).replace(".", "_"))
			if stat == "rune_pool_exclude":
				return T.t("st3_fx_rune_pool_exclude", {"v": _word("tag", e.value)})
			return T.t("st3_fx_" + stat)
		"set":
			return T.t("st3_fx_%s_set" % stat, {"v": str(e.value)}) + f
		"flat":
			var v := float(e.value)
			if stat == "threshold_reduce":
				return T.t("st3_fx_" + stat, {"v": str(int(absf(v)))}) + f
			if stat in ["crit_chance", "shop_first_discount"]:
				return T.t("st3_fx_" + stat, {"v": _pct(v)}) + f
			var n := ("%+d" % roundi(v)) if absf(v - roundf(v)) < 0.001 else _dec(v, 2, true)
			return T.t("st3_fx_" + stat, {"v": n}) + f
		"inc", "more":
			var s := _pct(float(e.value))
			if str(e.kind) == "more":
				s = T.t("st3_more", {"v": s})
			return T.t("st3_fx_" + stat, {"v": s}) + f
	return stat


static func lines(tree: String, id: String) -> Array:
	var n: Dictionary = STree.node(tree, id)
	var out: Array = []
	for e in n.get("effects", []):
		var l := effect_line(e)
		if l != "" and not l in out: out.append(l)
	return out


## What an unlock node's prize actually does, in plain words (user 6 Dec notes: "skill tree'de alt taraftakiler
## anlaşılır değil"; written from the game's own data, tools/desc_rewrite.py tree_explain). "" when the node has none.
static func explain(id: String) -> String:
	var key := "st3_x_" + id
	return T.t(key) if T.has(key) else ""


## Requirement / eligibility lines ("Gerekir: Pazar Yenileme" …).
static func requirement_lines(tree: String, id: String) -> Array:
	var n: Dictionary = STree.node(tree, id)
	var out: Array = []
	var el: Dictionary = n.get("eligibility", {})
	if el.has("requires_feature"): out.append(T.t("st3_req_feature", {"v": _word("feature", el.requires_feature)}))
	if el.has("requires_rune"): out.append(T.t("st3_req_rune", {"v": _word("rune", el.requires_rune)}))
	if el.has("requires_pool_tag"): out.append(T.t("st3_req_pool_tag", {"v": _word("tag", el.requires_pool_tag)}))
	if el.has("requires_grace"): out.append(T.t("st3_req_grace", {"v": name_of(str(el.requires_grace))}))
	for k in el.get("requires_derived", {}):
		out.append(T.t("st3_req_derived_" + str(k), {"v": int(el.requires_derived[k])}))
	for r in n.get("requirements", []):
		out.append(T.t("st3_req_stat", {"stat": T.t("stat_" + str(r.stat)), "v": int(r.min)}))
	if str(n.get("excludes", "")) != "":
		var others: Array = STree.nodes(tree).filter(func(m): return str(m.get("excludes", "")) == str(n.excludes) and str(m.id) != id)
		out.append(T.t("st3_req_excludes", {"v": ", ".join(others.map(func(m): return name_of(str(m.id))))}))
	return out


## Human text of a refusal reason (engine reason key + args).
static func reason(key: String, args: Dictionary = {}) -> String:
	if key == "":
		return ""
	var a := {}
	for k in args:
		a[k] = args[k]
	if args.has("other"): a["other"] = name_of(str(args.other))
	if args.has("node") and str(args.node) != "": a["node"] = name_of(str(args.node))
	if args.has("nodes"): a["nodes"] = ", ".join((args.nodes as Array).map(func(x): return name_of(str(x))))
	if args.has("feature"): a["feature"] = _word("feature", args.feature)
	if args.has("rune"): a["rune"] = _word("rune", args.rune)
	if args.has("tag"): a["tag"] = _word("tag", args.tag)
	if args.has("stat"): a["stat"] = T.t("st3_d_" + str(args.stat)) if T.has("st3_d_" + str(args.stat)) else str(args.stat)
	if args.has("missing"):
		a["missing"] = ", ".join((args.missing as Array).map(func(m): return "%s %d/%d" % [T.t("stat_" + str(m.stat)), int(m.have), int(m.min)]))
	return T.t(key, a)


static func icon(tree: String, id: String) -> String:
	var n: Dictionary = STree.node(tree, id)
	var ic := str(n.get("ui", {}).get("icon", ""))
	if ic.begins_with("rune:"):
		return "rune_%s_g1" % ic.trim_prefix("rune:")
	if ic.begins_with("body:"):
		return "icon_tw_" + ic.trim_prefix("body:")
	var tags: Array = n.get("tags", [])
	for t in tags:
		if str(t) in ["fire", "ice", "electric", "poison", "water", "stone", "light", "blood", "meteor", "volcano", "golem", "hive", "mana", "wind"]:
			return "rune_%s_g1" % str(t)
	return ICONS.get(str(n.get("branch", "")), "icon_play")
