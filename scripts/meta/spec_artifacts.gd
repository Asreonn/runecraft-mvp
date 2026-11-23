extends RefCounted
## Specialization artifact nodes (F7, 2026-11-20). Python twin of the parameter rule: rules/python/artifacts.py
## `focus_scale` (UA05); effect ORDER (UA03/UA07) is player/run state shown in the Godot UI and only changes which effect
## runs first among the owned artifacts (Godot only).
##   UA01 lexicon     artifact tooltips show this run's event count (data artifacts_v1.json `counter`)
##   UA03 first order owned artifacts act in the order they were acquired (campaign.run.artifact_acquired)
##   UA05 focus       the head artifact's bonus-like params ×head, every other artifact's ×others. Bonus-like = the
##                    bonus part of `*_mult` keys, and `*_frac` / `*_bonus` / `*_pct` / `*discount*` keys; counts,
##                    lists and flags never scale. Head = campaign.run.ua05_head, else the first acquired.
##   UA07 slot flex   owned artifacts act in the player's priority list (campaign.run.ua07_order), unknown ones last

static func _fx(game) -> Object:
	return game.get("spec_fx") if game != null else null


static func _has(game, eff: String) -> bool:
	var fx = _fx(game)
	return fx != null and fx.has(eff)


static func acquired(game) -> Array:
	if game == null or game.get("campaign") == null:
		return []
	return game.campaign.run.get("artifact_acquired", [])


static func note_acquired(game, id: String) -> void:
	if game == null or game.get("campaign") == null:
		return
	var a: Array = game.campaign.run.get("artifact_acquired", [])
	a.erase(id)
	a.append(id)
	game.campaign.run["artifact_acquired"] = a


static func ordered(game, ids: Array) -> Array:
	var out := ids.duplicate()
	var prio: Array = []
	if _has(game, "artifact.slot_flex"):
		prio = game.campaign.run.get("ua07_order", [])
	elif _has(game, "artifact.first_order"):
		prio = acquired(game)
	if prio.is_empty():
		return out
	out.sort_custom(func(a, b):
		var ia := prio.find(a)
		var ib := prio.find(b)
		ia = ia if ia >= 0 else 1 << 20
		ib = ib if ib >= 0 else 1 << 20
		return ia < ib if ia != ib else ids.find(a) < ids.find(b))
	return out


static func head(game, ids: Array) -> String:
	var h := str(game.campaign.run.get("ua05_head", "")) if game.get("campaign") != null else ""
	if h != "" and h in ids:
		return h
	for id in acquired(game):
		if id in ids: return str(id)
	return str(ids[0]) if not ids.is_empty() else ""


static func scale_value(key: String, v: Variant, k: float) -> Variant:
	if not (v is float or v is int) or k == 1.0:
		return v
	if key.ends_with("_mult"):
		return 1.0 + (float(v) - 1.0) * k
	if key.ends_with("_frac") or key.ends_with("_bonus") or key.ends_with("_pct") or key.find("discount") >= 0:
		return float(v) * k
	return v


## UA05: an owned artifact's parameter after the focus rule.
## ST3 Relic Affinity / Full Collection: artifact_power scales the same bonus-like params on every owned relic.
static func scale(game, ids: Array, id: String, key: String, v: Variant) -> Variant:
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.any("artifact_power"):
		v = scale_value(key, v, bm.value("artifact_power", 1.0))
	if not _has(game, "artifact.focus"):
		return v
	var k: float = float(_fx(game).p("artifact.focus", "head", 1.2)) if id == head(game, ids) else float(_fx(game).p("artifact.focus", "others", 0.95))
	return scale_value(key, v, k)


## UA01: tooltip line with this run's event count for an artifact that has a counter.
static func lexicon_line(game, id: String, data: Dictionary) -> String:
	if not _has(game, "artifact.lexicon"):
		return ""
	var c := str(data.get("artifacts", {}).get(id, {}).get("counter", ""))
	if c == "":
		return ""
	return preload("res://ui/i18n.gd").t("artifact_lexicon", {"n": int(game.combat.stats.get(c, 0))})
