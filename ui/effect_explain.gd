extends RefCounted
## Presentation compares the real passive transform; no independent eligibility rules.
const Towers := preload("res://scripts/towers.gd")
const T := preload("res://ui/i18n.gd")


static func _number(value: Variant, lang: String) -> String:
	var number := float(value)
	var text := str(int(number)) if is_equal_approx(number, roundf(number)) else ("%.3f" % number).rstrip("0").rstrip(".")
	return text.replace(".", ",") if lang == "tr" else text


static func _display(value: float, field: String, lang: String) -> String:
	if field == "pct":
		return _number(value * 100.0, lang) + "%"
	var text := _number(value, lang)
	if field in ["power", "tick_rate"]:
		return "×" + text
	if field in ["dur", "freeze", "stun", "life", "icd"]:
		return text + (" sn" if lang == "tr" else " s")
	if field in ["r", "trail_r", "dist"]:
		return text + (" karo" if lang == "tr" else " tiles")
	return text


static func _source(op: Dictionary, rl) -> String:
	var abilities: Array = op.get("abilities", [])
	if not abilities.is_empty():
		return rl.ability_name(op.rune, abilities[0])
	return rl.family_name(op.family)


static func _key_value(params: Dictionary, key: String) -> float:
	# These are absent until a passive creates them; the runtime uses these defaults.
	if key == "tick_rate":
		return float(params.get(key, 1.0))
	if key == "stack_threshold":
		return float(params.get(key, params.get("max_stacks", 1)))
	return float(params.get(key, 0.0))


static func _native_effects(owner: Dictionary) -> Array:
	var out: Array = []
	for payload in owner.params.get("native", []):
		var op: Dictionary = owner.duplicate(false)
		op["family"] = payload.family
		op["params"] = payload
		out.append(op)
		out.append_array(_native_effects(op))
	return out


static func _effects(ops: Array) -> Array:
	var out: Array = []
	for op in Towers.walk(ops):
		out.append(op)
		out.append_array(_native_effects(op))
	return out


static func passive_context(item: Dictionary, compiled: Dictionary, rl,
		passives: Array = [], tower_class: String = "sharpshooter") -> String:
	if not Towers.passive_ok(item):
		return ""
	var others: Array = passives.duplicate(true)
	# Equipped items show their contribution; an inventory item previews adding it.
	for index in range(passives.size()):
		if is_same(passives[index], item):
			others.remove_at(index)
			break
	var with_item: Array = others.duplicate(true)
	with_item.append(item)
	var before: Dictionary = Towers.apply(compiled, others, tower_class)
	var after: Dictionary = Towers.apply(compiled, with_item, tower_class)
	var old_ops: Array = _effects(before.get("ops", []))
	var new_ops: Array = _effects(after.get("ops", []))
	var fields: Array[String] = ["hops", "n", "shards", "r", "trail_r", "power", "pct", "dur", "freeze", "stun", "dist", "tick_rate", "threshold", "max", "stack_threshold", "max_int", "burst", "rupture", "shard_dmg", "amount", "life", "icd"]
	var changes: Array[String] = []
	var unchanged_bounces: Array[String] = []
	var unchanged_shards: Array[String] = []
	var unique_grafts: Dictionary = {}
	for index in range(new_ops.size()):
		var op: Dictionary = new_ops[index]
		var previous: Dictionary = old_ops[index]
		var p: Dictionary = op.params
		var old: Dictionary = previous.params
		if int(op.get("depth", 0)) > 0:
			unique_grafts[op.get("uid", str(index))] = true
		for key in fields:
			if not p.has(key) or is_equal_approx(_key_value(old, key), _key_value(p, key)):
				continue
			var field_key: String = "passive_field_" + key
			if key == "n":
				field_key = "passive_field_fragments" if op.family == "SpawnFragments" else "passive_field_pierce"
			var source: String = _source(op, rl)
			var field: String = T.t(field_key)
			var line := T.t("passive_context_change_short" if source.to_lower() == field.to_lower() else "passive_context_change", {"source": source, "field": field,
				"a": _display(_key_value(old, key), key, rl.locale_id), "b": _display(_key_value(p, key), key, rl.locale_id)})
			if not changes.has(line):
				changes.append(line)
		if op.family == "ChainTransfer" and p.hops == old.hops:
			var value := _number(p.hops, rl.locale_id)
			if not unchanged_bounces.has(value):
				unchanged_bounces.append(value)
		if op.family == "ApplyStatus" and p.get("status", "") == "cold" and int(p.get("shards", 0)) > 0 and p.get("shards", 0) == old.get("shards", 0):
			var value := _number(p.shards, rl.locale_id)
			if not unchanged_shards.has(value):
				unchanged_shards.append(value)
	var lines: Array[String] = []
	var eligible := Towers.has_effect(compiled, item)
	var current_tiers: Dictionary = Towers.effective(others)
	if current_tiers.get(item.passive, 0) >= int(item.tier):
		lines.append(T.t("passive_context_same"))
	elif not eligible:
		lines.append(T.t("passive_context_none_area" if Towers.data().passives[item.passive].kind == "area" else "passive_no_effect"))
	elif not changes.is_empty():
		for index in range(mini(6, changes.size())):
			lines.append(changes[index])
		if changes.size() > 6:
			lines.append(T.t("passive_context_more", {"n": changes.size() - 6}))
	elif str(item.passive) == "echo":
		lines.append(T.t("passive_context_echo", {"n": unique_grafts.size()}))
	else:
		lines.append(T.t("passive_context_active"))
	if Towers.data().passives[item.passive].kind == "area":
		if not unchanged_bounces.is_empty():
			lines.append(T.t("passive_context_bounces", {"n": ", ".join(unchanged_bounces)}))
		if not unchanged_shards.is_empty():
			lines.append(T.t("passive_context_shards", {"n": ", ".join(unchanged_shards)}))
	return T.t("passive_context") + "\n" + "\n".join(lines)
