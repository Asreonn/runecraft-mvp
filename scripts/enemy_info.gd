extends RefCounted
## Localized enemy type information for the current wave, independent of any spawned actor or panel.
const Enemy := preload("res://scripts/enemy.gd")
const T := preload("res://ui/i18n.gd")
const Data := preload("res://scripts/data_override.gd")


static func info(kind: String, game_or_null, camp_id := -1, actor = null, preview_wave := -1) -> Dictionary:
	var game = game_or_null
	var spec: Dictionary = game.spec if game != null else Data.load_json("res://data/rune_mechanics_v1.json")
	var types := Enemy.get_types(spec)
	if not types.has(kind) or not T.has("enemy_%s_desc" % kind):
		return {}
	var wave: int = maxi(1, preview_wave) if preview_wave >= 0 else (maxi(1, int(game.wave)) if game != null else 1)
	var campaign = game.campaign if game != null else null
	var map_index: int = game.enemy_map_index() if game != null and game.has_method("enemy_map_index") else (int(campaign.run.map_index) if campaign != null else 1)
	var hp_base: float = game.wave_hp(wave) if game != null else (
		float(spec.waves.hp_base) * float(spec.waves.get("initial_hp_mult", 1.0)) * float(spec.get("scale", {}).get("enemy_hp", 1.0)))
	if campaign != null and not game.camps.roads_v1:
		hp_base *= campaign.multiplier(wave, "hp", kind == "boss")
	var hp_ratio: float = game.enemy_hp_ratio(kind) if game != null and game.has_method("enemy_hp_ratio") else -1.0
	var scaled := Enemy.scaled_stats(types[kind], hp_base, spec, wave, map_index, hp_ratio)
	var stats := {"hp": scaled.hp, "speed": float(scaled.speed) * float(spec.reference.wave.speed_tiles_s),
		"armor": scaled.armor, "control_resist": scaled.control_resist, "shield": scaled.shield}
	if actor != null:
		stats.hp = actor.max_hp
		stats.armor = actor.armor
		stats.shield = actor.max_shield
	elif game != null and game.camps.roads_v1:
		if kind == "boss" and camp_id >= 0:
			stats.hp *= float(game.camps.champion_info(camp_id).get("factor", 1.0))
		if preload("res://scripts/run_v3.gd").active(game):
			stats.armor = minf(float(scaled.armor_cap), float(stats.armor) + preload("res://scripts/run_v3.gd").armor_add(game.v3_tier()))
	var traits: Array[Dictionary] = []
	var params := {"shield": _number(stats.shield), "armor": _number(stats.armor * 100.0),
		"control": _number(stats.control_resist * 100.0)}
	var support: Dictionary = scaled.support
	var behavior: Dictionary = types[kind].duplicate(true)
	behavior.merge(scaled, true)
	if actor != null:
		behavior.merge(actor.behavior, true)
		support = actor.support
	# Scaling and inspection read exactly the behavior dictionaries used by runtime setup.
	if not support.is_empty():
		traits.append({"id": "support_aura", "params": support})
		params.merge({"radius": _number(float(support.get("radius", 0.0))),
			"regen": _number(float(support.get("hp_regen", 0.0)) * 100.0),
			"armor": _number(float(support.get("armor_up", 0.0)) * 100.0),
			"speed": _number(float(support.get("speed_up", 0.0)) * 100.0),
			"control": _number(float(support.get("control_resist_up", 0.0)) * 100.0)}, true)
	var child: Dictionary = behavior.get("on_death_children", {})
	if not child.is_empty():
		params["count"] = str(child.get("count", 0))
		var child_type: Dictionary = types.get(str(child.get("kind", "")), {})
		var child_scaled := Enemy.scaled_stats(child_type, hp_base, spec, wave, map_index) if not child_type.is_empty() else {}
		params["child_count"] = str(child_scaled.get("on_death_children", child_type.get("on_death_children", {})).get("count", 0))
	if behavior.has("summon"):
		var summon: Dictionary = behavior.summon
		params.merge({"every": _number(float(summon.get("every", 0.0))), "pause": _number(float(summon.get("pause", 0.0))),
			"count": str(summon.get("count", 0)), "ahead": _number(float(summon.get("ahead", 0.3)))}, true)
	if behavior.has("on_death_portal"):
		params.merge({"ahead": _number(float(behavior.on_death_portal.get("ahead", 0.0))),
			"duration": _number(float(behavior.on_death_portal.get("duration", 0.0)))}, true)
	if behavior.has("tower_pulse"):
		var pulse: Dictionary = behavior.tower_pulse
		params.merge({"every": _number(float(pulse.get("every", 0.0))), "radius": _number(float(pulse.get("radius", 0.0))),
			"duration": _number(float(pulse.get("duration", 0.0)))}, true)
	if behavior.has("tower_aura"):
		var tower_aura: Dictionary = behavior.tower_aura
		params.merge({"radius": _number(float(tower_aura.get("radius", 0.0))),
			"slow": _number(float(tower_aura.get("value", 0.0)) * 100.0)}, true)
	if behavior.has("on_first_hit"):
		params.merge({"haste": _number(float(behavior.on_first_hit.get("haste", 0.0)) * 100.0),
			"duration": _number(float(behavior.on_first_hit.get("duration", 0.0)) )}, true)
	if behavior.has("on_death_zone"):
		var zone: Dictionary = behavior.on_death_zone
		params.merge({"radius": _number(float(zone.get("radius", 0.0))),
			"haste": _number(float(zone.get("value", 0.0)) * 100.0),
			"duration": _number(float(zone.get("duration", 0.0)))}, true)
	if stats.shield > 0.0:
		traits.append({"id": "shield", "params": {"hp": stats.shield}})
	var prefix := "enemy_%s_" % kind
	var name_key := prefix + "name"
	if actor != null and not str(actor.display_name_key).is_empty():
		name_key = str(actor.display_name_key)
	elif kind == "boss" and game != null and game.camps.roads_v1:
		if camp_id >= 0:
			name_key = str(game.camps.champion_info(camp_id).get("name_key", name_key))
		else:
			# The HUD displays seen kinds during combat: use the commander on screen.
			for enemy in game.enemies:
				if enemy.alive and not enemy.leaked and enemy.kind == "boss":
					if not str(enemy.display_name_key).is_empty(): name_key = str(enemy.display_name_key)
					break
	return {"name": T.t(name_key), "role": T.t(prefix + "role"), "desc": T.t(prefix + "desc", params),
		"weak": T.t(prefix + "weak", params), "strong": T.t(prefix + "strong", params),
		"stats": stats, "traits": traits}


static func _number(value: float) -> String:
	var out := ("%.3f" % value).rstrip("0").rstrip(".")
	return out.replace(".", ",") if T.lang == "tr" else out
