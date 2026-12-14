extends RefCounted
## Run v3 artifacts (İP 7; docs/design/run_v3/ARTIFACTS.md, data/artifacts_v3.json). Catalogue merge, the v3 offer pool,
## build-mod entries of owned artifacts, and the combat / economy hooks of the new ids. Old runs never see any of it.

const PATH := "res://data/artifacts_v3.json"
const RunV3 := preload("res://scripts/run_v3.gd")
static var _cfg: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cfg = parsed if parsed is Dictionary else {}
	return _cfg


## Catalogue rows for the v3-only ids, in artifacts_v1 shape (merged by scripts/artifacts.gd data()).
static func catalogue_rows() -> Dictionary:
	var out := {}
	for group in ["new", "start"]:
		for id: String in cfg().get(group, {}):
			var a: Dictionary = cfg()[group][id]
			out[id] = {"rarity": str(a.get("rarity", "epic" if group == "start" else "common")), "kind": str(a.get("axis", "")),
				"name_key": "artifact_%s_name" % id, "desc_key": "artifact_%s_desc" % id, "params": (a.get("params", {}) as Dictionary).duplicate(true),
				"icon": str(a.get("icon", "icon_ar_C01")), "sources": ["v3_start"] if group == "start" else ["v3"], "v3_only": true}
	return out


static func pool() -> Array:
	var ids: Array = cfg().get("keep", {}).keys() + cfg().get("new", {}).keys()
	ids.sort()
	return ids


static func start_pool() -> Array:
	var ids: Array = cfg().get("start", {}).keys()
	ids.sort()
	return ids


## Rune families this run can field: the castle runes (plus any a resident rune merchant added) and every rune held in
## the inventory or socketed in a tower, grafts included.
static func runes_in_play(game) -> Array:
	var out: Array = []
	if game == null:
		return out
	if game.get("merchants") != null and game.merchants.has_method("v3_castle_runes"):
		for r in game.merchants.v3_castle_runes():
			if str(r) not in out: out.append(str(r))
	var nodes: Array = []
	for n in game.get("inventory") if game.get("inventory") is Array else []:
		if n is Dictionary: nodes.append(n)
	for t in game.get("towers") if game.get("towers") is Array else []:
		if is_instance_valid(t) and t.get("rune") is Dictionary: nodes.append(t.rune)
	while not nodes.is_empty():
		var n: Dictionary = nodes.pop_back()
		var fam := str(n.get("rune", ""))
		if fam != "" and fam not in out: out.append(fam)
		var grafts = n.get("grafts", {})                # {slot: node | [nodes]}
		for g in (grafts.values() if grafts is Dictionary else grafts if grafts is Array else []):
			for c in (g if g is Array else [g]):
				if c is Dictionary: nodes.append(c)
	return out


## True when the artifact helps a rune this run can field (user 13 Dec 2026: "I have no poison or summon rune but
## their artifacts come"). `runes` in data: a list of alternatives, each a family id or a list that needs every family
## in it; no `runes` = a general artifact that always fits.
static func fits(game, id: String, in_play = null) -> bool:
	var need = entry(id).get("runes", null)
	if not need is Array or (need as Array).is_empty():
		return true
	var have: Array = in_play if in_play is Array else runes_in_play(game)
	if have.is_empty():
		return true                                   # nothing known yet (tests, empty runs): do not starve the pool
	for alt in need:
		if alt is Array:
			if (alt as Array).all(func(f): return str(f) in have): return true
		elif str(alt) in have:
			return true
	return false


static func entry(id: String) -> Dictionary:
	for group in ["keep", "new", "start"]:
		if cfg().get(group, {}).has(id): return cfg()[group][id]
	return {}


## v3 parameter override of a kept artifact (null when none).
static func param_override(id: String, key: String):
	var keep: Dictionary = cfg().get("keep", {}).get(id, {})
	return keep.get("params", {}).get(key)


static func rarity(id: String, fallback: String) -> String:
	return str(entry(id).get("rarity", fallback))


## Build-mod entries contributed by the owned artifacts (merged into game.mods by game.sync_build).
static func mod_entries(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var artifact := entry(str(id))
		for mod: Dictionary in artifact.get("mods", []):
			var m := mod.duplicate(false)
			if m.has("value_param"):
				m.value = float(artifact.params[m.value_param]) - float(m.get("value_base", 0.0))
			out.append(m)
	return out


static func _owned(game) -> Array:
	return game.artifacts.ids() if game != null and game.get("artifacts") != null else []


static func has(game, id: String) -> bool:
	return id in _owned(game)


static func _p(id: String, key: String, fallback: float) -> float:
	return float(entry(id).get("params", {}).get(key, fallback))


static func param(id: String, key: String, fallback: float = 0.0) -> float:
	return _p(id, key, fallback)


## Combined multiplier for callers pricing a direct hit outside the damage pipeline.
static func hit_mult(cb, e, ctx: Dictionary, element: String) -> float:
	return damage_mult(cb, e, ctx) * direct_hit_mult(cb, e, element)


## Hit-triggered effects are evaluated only on direct payloads.
static func direct_hit_mult(cb, e, element: String) -> float:
	var game = cb.game
	var owned := _owned(game)
	if owned.is_empty(): return 1.0
	var m := 1.0
	if "V3_BLIND_AIM" in owned and e.has("blind"): m *= _p("V3_BLIND_AIM", "mult", 1.25)
	if "V3_GROUNDING" in owned and element == "electric" and e.has("wet"): m *= _p("V3_GROUNDING", "mult", 1.5)
	if "V3_BRITTLE_ICE" in owned and (cb.game.now < float(e.frozen_until) or e.has("frozen")):
		m *= _p("V3_BRITTLE_ICE", "mult", 2.0)
		e.frozen_until = -1.0
		e.st.erase(_status_key(e, "frozen"))          # the first hit shatters the freeze
	return m


## These modifiers describe all damage, including ticks, rupture and threshold bursts.
static func damage_mult(cb, e, ctx: Dictionary) -> float:
	var game = cb.game
	var owned := _owned(game)
	if owned.is_empty(): return 1.0
	var m := 1.0
	if "V3_BARE_TARGET" in owned and float(e.effective_armor()) <= 0.001: m *= _p("V3_BARE_TARGET", "mult", 1.25)
	if "V3_HOT_GROUND" in owned and _in_field(cb, e): m *= _p("V3_HOT_GROUND", "mult", 1.2)
	if not ("V3_HIGH_TOWER" in owned or "V3_DOCK_MASTER" in owned): return m
	var t = cb.tower_owner(int(ctx.get("tower", -1)))
	if t != null:
		if "V3_HIGH_TOWER" in owned and (int(game.cell_level(t.cell)) > 0 or preload("res://scripts/v3_terrain.gd").on_high(game, t.cell)):
			m *= _p("V3_HIGH_TOWER", "mult", 1.2)
		if "V3_DOCK_MASTER" in owned and preload("res://scripts/v3_terrain.gd").on_water(game, t.cell):
			m *= _p("V3_DOCK_MASTER", "mult", 1.1)
	return m


static func _status_key(e, s: String) -> String:
	for k in e.st:
		if str(k).begins_with(s + "|") or str(k) == s: return str(k)
	return s


static func _in_field(cb, e) -> bool:
	var CF = preload("res://scripts/combat_fields.gd")
	for f in cb.fields:
		if f is Dictionary and CF.inside_field(f, e):
			return true
	return false


## Graft fee multiplier (Usta Aşıcı x v3_graft_fee).
static func fee_mult(game) -> float:
	var m := _p("V3_MASTER_GRAFTER", "mult", 0.7) if "V3_MASTER_GRAFTER" in _owned(game) else 1.0
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.any("v3_graft_fee"):
		m *= maxf(0.0, bm.value("v3_graft_fee", 1.0))
	return m


## Rune combine fee multiplier (Usta Aşıcı x v3_combine_fee).
static func combine_fee_mult(game) -> float:
	var m := _p("V3_MASTER_GRAFTER", "mult", 0.7) if "V3_MASTER_GRAFTER" in _owned(game) else 1.0
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.any("v3_combine_fee"):
		m *= maxf(0.0, bm.value("v3_combine_fee", 1.0))
	return m


## Body combine fee multiplier (Usta Aşıcı x v3_body_combine_fee).
static func body_combine_fee_mult(game) -> float:
	var m := _p("V3_MASTER_GRAFTER", "mult", 0.7) if "V3_MASTER_GRAFTER" in _owned(game) else 1.0
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.any("v3_body_combine_fee"):
		m *= maxf(0.0, bm.value("v3_body_combine_fee", 1.0))
	return m


## Champion money multiplier (Savaş Ganimeti).
static func spoils_mult(game) -> float:
	return _p("V3_SPOILS", "mult", 2.0) if "V3_SPOILS" in _owned(game) else 1.0


## Champion artifact offer count (base 3 + v3_champion_artifact_choices).
static func champion_offer_count(game) -> int:
	var bm = game.get("mods") if game != null else null
	var seal := int(game.v3_state().get("seal_relic_choices", 0)) if game != null and game.has_method("v3_state") else 0   # doom seal
	return 3 + seal + (int(bm.flat("v3_champion_artifact_choices")) if bm != null and bm.any("v3_champion_artifact_choices") else 0)


## Run v3 castle max HP: Blood Oath (12) or seal override or run_v3 base (20) + v3_castle_max_hp.
static func castle_max_hp(game) -> int:
	var base := float(RunV3.cfg().run.castle_hp)
	if game != null and game.get("campaign") != null and game.campaign.run.get("v3") is Dictionary:
		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)
	if has(game, "V3S_BLOOD_OATH"):
		base = _p("V3S_BLOOD_OATH", "castle_hp", 12.0)
	var bm = game.get("mods") if game != null else null
	var bonus := int(bm.flat("v3_castle_max_hp")) if bm != null and bm.any("v3_castle_max_hp") else 0
	var v: Dictionary = game.campaign.run.get("v3", {}) if game != null and game.get("campaign") != null else {}
	for entry: Dictionary in v.get("ledger", []):
		var params: Dictionary = entry.get("params", {})
		if not bool(params.get("starts_next_map", false)) and (entry.type == "castle_max_hp_run" or params.get("axis") in ["castle_max_temp", "castle_max_hp"]):
			bonus += int(params.get("delta", 0))
	return maxi(1, roundi(base) + bonus)


static func start_mana(game) -> float:
	var base := float(RunV3.cfg().economy.start.mana)
	var bm = game.get("mods") if game != null else null
	return base + (bm.flat("v3_start_mana") if bm != null and bm.any("v3_start_mana") else 0.0)


static func start_stones(game) -> int:
	var base := int(RunV3.cfg().economy.start.stones)
	var bm = game.get("mods") if game != null else null
	return base + (int(bm.flat("v3_start_stones")) if bm != null and bm.any("v3_start_stones") else 0)


## Extra graft depth allowed by V3S_DEEP_ROOT (+1 above cap).
static func graft_depth_bonus(game) -> int:
	return int(_p("V3S_DEEP_ROOT", "depth_add", 1.0)) if has(game, "V3S_DEEP_ROOT") else 0


## V3S_SUPPORT_RING: at most 2 supporter towers placed on the map.
static func support_cap_reached(game, body_id: String, target_tower = null) -> bool:
	if not has(game, "V3S_SUPPORT_RING"):
		return false
	var Bodies = load("res://scripts/bodies.gd")
	if Bodies.role(body_id) != "supporter":
		return false
	if target_tower != null and is_instance_valid(target_tower) and target_tower.role() == "supporter":
		return false
	var count := 0
	for t in game.towers:
		if is_instance_valid(t) and t.role() == "supporter":
			count += 1
	return count >= int(_p("V3S_SUPPORT_RING", "support_limit", 2.0))


## Extra beetles per hive from v3_hive_beetles_add + V3_QUEEN_BEE.
static func hive_beetle_bonus(game) -> int:
	var add := 0
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.any("v3_hive_beetles_add"):
		add += int(bm.flat("v3_hive_beetles_add", {"rune": "hive"}))
	if has(game, "V3_QUEEN_BEE"):
		add += int(_p("V3_QUEEN_BEE", "add", 2.0))
	return add


## Golem max HP multiplier from v3_golem_hp x V3_STONE_GIANT.
static func golem_hp_mult(game) -> float:
	var m := 1.0
	var bm = game.get("mods") if game != null else null
	if bm != null and bm.any("v3_golem_hp"):
		m *= bm.value("v3_golem_hp", 1.0, {"rune": "golem"})
	if has(game, "V3_STONE_GIANT"):
		m *= _p("V3_STONE_GIANT", "hp_mult", 1.5)
	return m


## Strip-map modifier patch: extra mana crystal (V3S_CRYSTAL_HEART) and +2 high-ground cells (V3S_HEIGHTS).
static func patch_map_modifier(game, mod: Dictionary) -> Dictionary:
	if has(game, "V3S_CRYSTAL_HEART"):
		mod["extra_mana_crystals"] = int(mod.get("extra_mana_crystals", 0)) + int(_p("V3S_CRYSTAL_HEART", "extra_crystals", 1.0))
	if has(game, "V3S_HEIGHTS"):
		mod["extra_high_cells"] = int(mod.get("extra_high_cells", 0)) + int(_p("V3S_HEIGHTS", "high_cells", 2.0))
	return mod


## Run-start hook (called once for fresh Run v3 start in game.gd).
static func on_run_start(game) -> void:
	if game == null or not RunV3.active(game):
		return
	game.mana = start_mana(game)
	game.stones = start_stones(game)
	game.castle_max = castle_max_hp(game)
	game.castle_hp = game.castle_max
	on_map_start(game)


## Map-start hook (called on run start and on artifacts.on_new_map).
static func on_map_start(game) -> void:
	if game == null:
		return
	if has(game, "V3S_WET_GROUND"):
		apply_wet_ground(game)
	if has(game, "V3S_METEOR_CALLER"):
		grant_meteor_caller(game)
	if has(game, "V3S_CRYSTAL_HEART"):
		ensure_extra_crystal(game)
	if has(game, "V3S_HEIGHTS"):
		ensure_extra_high_cells(game)


## Artifact-added hook (called by artifacts.add when a run/start artifact is acquired mid-map, e.g. Neow modal).
static func on_artifact_added(game, id: String) -> void:
	if game == null:
		return
	match id:
		"V3S_WET_GROUND":
			apply_wet_ground(game)
		"V3S_METEOR_CALLER":
			grant_meteor_caller(game)
		"V3S_CRYSTAL_HEART":
			ensure_extra_crystal(game)
		"V3S_HEIGHTS":
			ensure_extra_high_cells(game)
		"V3S_BLOOD_OATH":
			if RunV3.active(game):
				game.castle_max = castle_max_hp(game)
				game.castle_hp = mini(game.castle_hp, game.castle_max)


## V3S_WET_GROUND: first N road tiles are a permanent wet field.
static func apply_wet_ground(game) -> void:
	if game == null or game.get("combat") == null or game.get("wb") == null:
		return
	var cb = game.combat
	var tiles := maxi(1, int(_p("V3S_WET_GROUND", "tiles", 8.0)))
	var cells: Array[Vector2i] = []
	var seen := {}
	var curves: Array = []
	if game.wb.get("camp_curves") is Array and not (game.wb.camp_curves as Array).is_empty():
		curves = game.wb.camp_curves
	elif game.wb.get("curve") != null:
		curves = [game.wb.curve]
	for curve in curves:
		var length := float(curve.get_baked_length()) * 0.5
		var s := 0.25
		var taken := 0
		while s < length and taken < tiles:
			var wp: Vector3 = curve.sample_baked(s * 2.0)
			var c := Vector2i(roundi(wp.x * 0.5), roundi(-wp.z * 0.5))
			if not seen.has(c):
				seen[c] = true
				cells.append(c)
				taken += 1
			s += 0.5
	var wet_op := {"family": "ApplyStatus", "uid": "v3s.wet_ground", "rune": "water", "grade": 1, "depth": 0,
		"params": {"status": "wet", "dur": 2.0, "element": "water"}, "slots": {}}
	for c in cells:
		var pos := Vector2(float(c.x), -float(c.y))
		var exists := false
		for f in cb.fields:
			if str(f.get("kind", "")) == "v3_wet_ground" and f.get("pos", Vector2.INF) == pos:
				exists = true
				break
		if exists:
			continue
		cb.add_field({"pos": pos, "r": 0.65, "left": 1e9, "dur": 1e9, "native": [wet_op], "subs": [], "gen": 0,
			"kind": "v3_wet_ground", "element": "water", "tower": -1, "expand": 0.65,
			"next_tick": game.now + 0.1, "tick_interval": 0.5, "picked": false, "source": "v3s.wet_ground",
			"power": 1.0, "artifact_child": true})
	cb.count("v3.wet_ground")


## V3S_METEOR_CALLER: once per map, place one G2 meteor rune in the inventory.
static func grant_meteor_caller(game) -> void:
	if game == null or game.get("artifacts") == null or game.get("store") == null:
		return
	if bool(game.artifacts.map_state.get("meteor_caller_given", false)):
		return
	if game.store.put({"rune": "meteor", "grade": int(_p("V3S_METEOR_CALLER", "grade", 2.0)), "grafts": {}}):
		game.artifacts.map_state["meteor_caller_given"] = true


## Fall back to unused buildable cells for crystals the strip generator could not place.
static func ensure_extra_crystal(game) -> void:
	if game == null or game.get("map") == null or not (game.map.get("v3") is Dictionary) or game.get("wb") == null:
		return
	var v3m: Dictionary = game.map.v3
	var applied := maxi(0, int(v3m.get("extra_mana_crystals_applied", 0)))
	var wanted := int(_p("V3S_CRYSTAL_HEART", "extra_crystals", 1.0))
	if applied >= wanted:
		return
	var used := {}
	for el in v3m.get("elements", []):
		for c in el.get("cells", []):
			used[Vector2i(c)] = true
	var saved: Array = game.artifacts.map_state.get("crystal_heart_cells", [])
	var candidates: Array = []
	for coord in saved:
		if coord is Array and coord.size() == 2:
			candidates.append(Vector2i(int(coord[0]), int(coord[1])))
	candidates.append_array(game.wb.buildable.keys())
	var cells: Array = []
	for pick: Vector2i in candidates:
		if used.has(pick) or not game.wb.buildable.has(pick) or Vector2(pick - game.map.castle).length() <= 5.0:
			continue
		if not v3m.has("elements"):
			v3m["elements"] = []
		v3m.elements.append({"type": "mana_crystal", "cells": [pick]})
		used[pick] = true
		game.map.buildable.erase(pick)
		game.wb.buildable.erase(pick)
		game.wb.buildable_all.erase(pick)
		var foot := Vector2i(38, 38)
		var prop := {"cell": pick, "id": "v3_mana_crystal", "rot": 0, "anchor": (Vector2i(50, 50) - foot) / 2,
			"foot": foot, "level": int(game.cell_level(pick)), "large": true}
		game.map.props.append(prop)
		if game.wb.terrain != null and game.wb.terrain.ready_for_play:
			game.wb.terrain._add_prop(prop)
		cells.append([pick.x, pick.y])
		applied += 1
		if applied >= wanted:
			break
	v3m["extra_mana_crystals_applied"] = applied
	if not cells.is_empty():
		game.artifacts.map_state["crystal_heart_cells"] = cells


## V3S_HEIGHTS: add 2 extra high-ground cells to map.v3.terrain.high if strip_gen did not already add them.
static func ensure_extra_high_cells(game) -> void:
	if game == null or game.get("map") == null or not (game.map.get("v3") is Dictionary):
		return
	if game.get("artifacts") != null and bool(game.artifacts.map_state.get("heights_added", false)):
		return
	var v3m: Dictionary = game.map.v3
	var high_cells := int(_p("V3S_HEIGHTS", "high_cells", 2.0))
	if int(v3m.get("extra_high_cells_applied", 0)) >= high_cells:
		if game.get("artifacts") != null:
			game.artifacts.map_state["heights_added"] = true
		return
	var added: Array = []
	if game.get("wb") != null and game.wb.get("buildable") is Dictionary:
		for c in game.wb.buildable:
			var cv := Vector2i(c)
			if int(game.cell_level(cv)) == 0:
				added.append(cv)
				if added.size() + int(v3m.get("extra_high_cells_applied", 0)) >= high_cells:
					break
	if not added.is_empty():
		if not v3m.has("terrain") or not (v3m.terrain is Dictionary):
			v3m["terrain"] = {}
		if not v3m.terrain.has("high") or not (v3m.terrain.high is Array):
			v3m.terrain["high"] = []
		v3m.terrain.high.append(added)
		v3m["extra_high_cells_applied"] = int(v3m.get("extra_high_cells_applied", 0)) + added.size()
		if game.get("artifacts") != null:
			game.artifacts.map_state["heights_added"] = true


## V3S_EARLY_MASTER: consume G2 body upgrade for the map's first placed tower.
static func consume_early_master_body(game, tower) -> bool:
	if game == null or tower == null or game.get("artifacts") == null or not has(game, "V3S_EARLY_MASTER"):
		return false
	var ms: Dictionary = game.artifacts.map_state
	if int(ms.get("early_master_tid", -1)) != int(tower.tid) or bool(ms.get("early_master_body_done", false)):
		return false
	ms["early_master_body_done"] = true
	return true


## V3S_EARLY_MASTER: consume G2 rune upgrade for the map's first placed tower.
static func consume_early_master_rune(game, tower) -> bool:
	if game == null or tower == null or game.get("artifacts") == null or not has(game, "V3S_EARLY_MASTER"):
		return false
	var ms: Dictionary = game.artifacts.map_state
	if int(ms.get("early_master_tid", -1)) != int(tower.tid) or bool(ms.get("early_master_rune_done", false)):
		return false
	ms["early_master_rune_done"] = true
	return true


# ------------------------------------------------------------------ combat hooks (v3 stats + pending artifacts)

## V3_POISON_TRAIL: poisoned enemies leave a continuous 2 s, 0.6-tile ungrafted poison strip.
## G1: poison applied by a trail (`params.v3_trail_child = true`) never drops a new trail; trail op keeps the parent uid.
static func drop_poison_trail(cb, e, v: Dictionary, event_budget = null) -> void:
	if not has(cb.game, "V3_POISON_TRAIL"):
		return
	if bool(v.op.params.get("v3_trail_child", false)):
		return
	var r := _p("V3_POISON_TRAIL", "radius", 0.6)
	var dur := _p("V3_POISON_TRAIL", "trail_s", 2.0)
	var factors := preload("res://scripts/combat_fields.gd").field_factors(cb, {"tower": v.tower}, "poison", "poison_trail")
	r *= factors.x
	dur *= factors.y
	var parent_uid := str(v.op.get("uid", "poison"))
	while parent_uid.ends_with(".v3_trail"):
		parent_uid = parent_uid.left(parent_uid.length() - 9)
	var op: Dictionary = v.op.duplicate(false)
	op.slots = {}
	op.params = (v.op.params as Dictionary).duplicate(false)
	op.params["v3_trail_child"] = true
	op.uid = parent_uid
	v["v3_poison_drop_pos"] = e.tile_pos()
	v["v3_poison_drop_t"] = cb.game.now
	var strip_key := "poison_trail|%d|%d|%s" % [int(v.get("tower", -1)), int(e.eid), parent_uid]
	preload("res://scripts/combat_fields.gd").drop_strip(cb, strip_key, e.tile_pos(), r, dur, {
		"native": [op], "subs": [], "gen": int(v.get("gen", 0)),
		"kind": "poison_trail", "element": "poison", "tower": int(v.get("tower", -1)), "artifact_child": true,
		"source": parent_uid, "next_tick": cb.game.now + 0.4, "tick_interval": 0.5,
	}, event_budget)
	cb.count("v3.poison_trail")


## V3_STEAM: fire hit on wet enemy consumes wet -> 1-tile steam burst (x1 hit) + 1 burn stack.
static func on_fire_hit_wet(cb, e, o: Dictionary, hit_amount: float, ctx: Dictionary) -> void:
	if not has(cb.game, "V3_STEAM") or bool(ctx.get("v3_steam_burst", false)) or not e.has("wet"):
		return
	for k in e.st.keys():
		if str(k).begins_with("wet|"):
			e.st.erase(k)
	e.wet_head = 0
	e.wet_head_acc = 0.0
	var r := _p("V3_STEAM", "radius", 1.0)
	var bm = cb.game.get("mods")
	if bm != null and bm.any("area_radius"):
		r *= bm.value("area_radius", 1.0, {"rune": str(o.get("rune", "fire")), "family": "AreaImpact"})
	var g := str(clampi(int(o.get("grade", 1)), 1, 5))
	var fire_grades: Dictionary = cb.game.spec.get("runes", {}).get("fire", {}).get("grades", {})
	var burn_dps := float(fire_grades.get(g, {}).get("burn_dps", maxf(4.0, hit_amount * 0.25)))
	var burn_op := {"family": "ApplyStatus", "uid": "v3.steam.burn", "rune": "fire", "grade": int(o.get("grade", 1)), "depth": 0,
		"params": {"status": "burn", "element": "fire", "dps": burn_dps, "dur": 3.0, "max_stacks": 3}, "slots": {}}
	var center: Vector2 = e.tile_pos()
	if cb.game.get("vfx") != null:
		cb.game.vfx.area(e.global_position, r, "fire", int(o.get("grade", 1)))
		cb.game.vfx.puff(e.global_position, Color(0.92, 0.96, 1.0), cb.game.vfx.hit_height(e))
	var sc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, 1.0)
	sc["v3_steam_burst"] = true
	cb.count("v3.steam")
	for n in cb.alive():
		if (n.tile_pos() - center).length() <= r:
			cb.deal(n, hit_amount, "fire", sc)
			if n.alive:
				cb.apply_status(n, burn_op, sc, int(_p("V3_STEAM", "burn_stacks", 1.0)))


## FIRE_N1 (v3_burn_death_splash): burning death applies `stacks` burn within `radius_tiles`.
static func on_burn_death_splash(cb, e, ctx: Dictionary) -> void:
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm == null or not bm.has_entry("v3_burn_death_splash", {"status": "burn"}) or bool(ctx.get("v3_burn_splash", false)):
		return
	var best = null
	for k in e.st.keys():
		if str(k).begins_with("burn|") and float(e.st[k].get("left", 0.0)) > 0.0 and e.st[k].has("op"):
			if best == null or float(e.st[k].get("dps", 0.0)) > float(best.get("dps", 0.0)):
				best = e.st[k]
	if best == null:
		return
	var p: Dictionary = bm.entry_params("v3_burn_death_splash", {"status": "burn"})
	var r := float(p.get("radius_tiles", 1.0))
	var stacks := maxi(1, int(p.get("stacks", 2)))
	var center: Vector2 = e.tile_pos()
	var sc: Dictionary = cb.ctx_new(int(best.get("tower", ctx.get("tower", -1))), 0, null, 1.0, "fire")
	sc["v3_burn_splash"] = true
	# the splash itself is seen (effect audit 11 Dec 2026, FIRE_N1: only the spread burn stacks showed)
	if cb.game.get("vfx") != null:
		cb.game.vfx.area(Vector3(center.x * 2.0, 0.05, center.y * 2.0), r, "fire", 1)
	for n in cb.alive():
		if n != e and (n.tile_pos() - center).length() <= r:
			cb.apply_status(n, best.op, sc, stacks)
			cb.count("v3.burn_death_splash")


## V3S_ASH_RITE: enemies killed by burn grant +2 mana.
static func on_ash_rite_kill(cb, e, ctx: Dictionary) -> void:
	if not has(cb.game, "V3S_ASH_RITE"):
		return
	var burn_kill := false
	for k in e.st.keys():
		if str(k).begins_with("burn|") and float(e.st[k].get("left", 0.0)) > 0.0:
			if cb._attributed(str(k), e.st[k], ctx) or str(ctx.get("source_effect", "")).begins_with("burn|"):
				burn_kill = true
				break
	if not burn_kill:
		return
	var mana := _p("V3S_ASH_RITE", "mana", 2.0)
	cb.game.add_mana(mana, e.global_position, "v3_ash_rite")
	cb.count("v3.ash_rite", mana)


## ICE_N1 (v3_frozen_death_shards): frozen enemy death spawns 3 shards at x0.5 hit.
static func on_frozen_death_shards(cb, e, ctx: Dictionary) -> void:
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm == null or cb.game.now >= float(e.frozen_until) or not bm.has_entry("v3_frozen_death_shards", {"element": "ice"}):
		return
	# The freezing op already shatters natively (ice G4+, combat.gd on_death): the node brings that shatter to lower
	# grades, it does not add a second burst (effect audit 11 Dec 2026: 6 shards instead of the claimed 3).
	if e.frozen_by is Dictionary and float((e.frozen_by as Dictionary).get("params", {}).get("shards", 0)) > 0:
		return
	var p: Dictionary = bm.entry_params("v3_frozen_death_shards", {"element": "ice"})
	var count := maxi(1, int(p.get("count", 3)))
	var mult := float(p.get("hit_mult", 0.5))
	var owner_tid := int(e.frozen_tower) if int(e.frozen_tower) >= 0 else int(ctx.get("tower", -1))
	var grade := str(clampi(int(e.frozen_by.get("grade", 1)) if e.frozen_by is Dictionary else 1, 1, 5))
	var base_hit := float(cb.game.spec.get("runes", {}).get("ice", {}).get("grades", {}).get(grade, {}).get("hit", 8.0))
	var owner = cb.tower_owner(owner_tid)
	if owner != null:
		for ho in owner.hit_ops:
			if str(ho.get("family", "")) == "Damage" and int(ho.get("depth", 0)) == 0:
				base_hit = float(ho.params.amount)
				break
	var dmg: float = base_hit * float(cb.event_power(owner_tid)) * mult
	var root: Dictionary = cb.ctx_new(owner_tid, 1, null, 1.0, "ice")
	var hit := {e.eid: true}
	for i in count:
		var tgt = cb.nearest(e.tile_pos(), hit, 1.5)
		cb.count("v3.frozen_death_shards")
		if tgt == null:
			if cb.game.get("vfx") != null: cb.game.vfx.shard(e.global_position, null, i)
			continue
		hit[tgt.eid] = true
		if cb.game.get("vfx") != null: cb.game.vfx.shard(e.global_position, tgt, i)
		cb.deal(tgt, dmg, "ice", root)


## STONE_KEY (v3_stone_hit_stun) & STONE_N1 (v3_stone_fracture_arc).
static func on_stone_hit(cb, e, o: Dictionary, hit_amount: float, ctx: Dictionary) -> void:
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm == null or str(o.get("rune", "")) != "stone":
		return
	var fctx := {"rune": "stone"}
	if e.alive and bm.has_entry("v3_stone_hit_stun", fctx):
		var sp: Dictionary = bm.entry_params("v3_stone_hit_stun", fctx)
		var sd: float = cb.stun_dur(e, float(sp.get("stun_s", 0.4)), o, ctx)
		if sd > 0.0:
			e.stun_until = maxf(e.stun_until, cb.game.now + sd)
			if cb.game.get("vfx") != null: cb.game.vfx.stun(e)
			cb.count("v3.stone_hit_stun")
			cb.ledger.cc(int(ctx.tower), "stun", sd, str(o.get("uid", "")))
	if not bool(ctx.get("v3_fracture_arc", false)) and bm.has_entry("v3_stone_fracture_arc", fctx) and e.has("shred"):
		var fp: Dictionary = bm.entry_params("v3_stone_fracture_arc", fctx)
		var mult := float(fp.get("hit_mult", 0.5))
		var best = null
		var bd := 2.5
		for other in cb.alive():
			if other != e and other.has("shred"):
				var d: float = (other.tile_pos() - e.tile_pos()).length()
				if d <= bd:
					bd = d
					best = other
		if best != null:
			var fc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, 1.0)
			fc["v3_fracture_arc"] = true
			if cb.game.get("vfx") != null: cb.game.vfx.link(e.global_position, best.global_position, "physical", "çatlak")
			var a: Vector2 = e.tile_pos()
			var b: Vector2 = best.tile_pos()
			for n in cb.alive():
				if n != e and (n == best or cb._seg_dist(n.tile_pos(), a, b) <= 0.4):
					cb.deal(n, hit_amount * mult, str(o.params.get("element", "physical")), fc)
					cb.count("v3.stone_fracture_arc")


## WATER_KEY (v3_water_flood_trail): every water hit wets and leaves a conductive trail.
static func on_water_hit(cb, e, o: Dictionary, ctx: Dictionary) -> void:
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm == null or str(o.get("rune", "")) != "water" or not bm.has_entry("v3_water_flood_trail", {"rune": "water"}):
		return
	var wet_op := {"family": "ApplyStatus", "uid": "v3.flood_wet", "rune": "water", "grade": int(o.get("grade", 1)), "depth": 0,
		"params": {"status": "wet", "dur": 3.0, "element": "water"}, "slots": {}}
	var cond_op := {"family": "ApplyStatus", "uid": "v3.flood_cond", "rune": "water", "grade": int(o.get("grade", 1)), "depth": 0,
		"params": {"status": "conductive", "dur": 3.0, "element": "water"}, "slots": {}}
	if e.alive:
		cb.apply_status(e, wet_op, ctx)
	var factors := preload("res://scripts/combat_fields.gd").field_factors(cb, ctx, "water", "conductive_trail")
	var r := 0.6 * factors.x
	var dur := 3.0 * factors.y
	cb.add_field({"pos": e.tile_pos(), "r": r, "left": dur, "dur": dur, "native": [wet_op, cond_op], "subs": [],
		"gen": int(ctx.gen), "kind": "conductive_trail", "element": "water", "tower": int(ctx.tower),
		"expand": r, "vis_base_r": 0.6, "next_tick": cb.game.now + 0.4, "tick_interval": 0.5, "artifact_child": true}, ctx.budget)
	cb.count("v3.water_flood_trail")


## V3S_FLAME_CHAIN: chain hits apply 1 burn stack.
static func on_chain_hit(cb, n, p: Dictionary, ctx: Dictionary) -> void:
	if n == null or not n.alive or not has(cb.game, "V3S_FLAME_CHAIN"):
		return
	var g := str(clampi(int(p.get("grade", 1)), 1, 5))
	var fire_grades: Dictionary = cb.game.spec.get("runes", {}).get("fire", {}).get("grades", {})
	var dps := float(fire_grades.get(g, {}).get("burn_dps", 4.0))
	var burn_op := {"family": "ApplyStatus", "uid": "v3s.flame_chain.burn", "rune": "fire", "grade": int(p.get("grade", 1)), "depth": 0,
		"params": {"status": "burn", "element": "fire", "dps": dps, "dur": 3.0, "max_stacks": 3}, "slots": {}}
	cb.apply_status(n, burn_op, ctx, int(_p("V3S_FLAME_CHAIN", "burn_stacks", 1.0)))
	cb.count("v3.flame_chain")


## Meteor aim uses the same density ranking for native, grafted and Legion impacts.
static func meteor_target(cb, fallback, pos: Vector2, candidates: Array = []):
	var bm = cb.game.get("mods")
	if bm == null or not bm.has_entry("v3_meteor_densest_target", {"rune": "meteor"}):
		return fallback
	var enemies: Array = cb.alive()
	var best = null
	var best_count := -1
	var options := candidates if not candidates.is_empty() else enemies.filter(func(e): return e.tile_pos().distance_to(pos) <= 4.0)
	for candidate in options:
		var crowd := 0
		for other in enemies:
			if other.tile_pos().distance_to(candidate.tile_pos()) <= 1.2:
				crowd += 1
		if crowd > best_count:
			best = candidate
			best_count = crowd
	if best != null:
		cb.count("v3.meteor_densest_target")
	return best if best != null else fallback


## METEOR_N1: schedule the aftershock from the meteor's own compiled impact damage.
static func on_meteor_impact(cb, at: Vector2, ops: Array, ctx: Dictionary, tower_id: int) -> void:
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm == null or not bm.has_entry("v3_meteor_aftershock_ring", {"rune": "meteor"}):
		return
	var p: Dictionary = bm.entry_params("v3_meteor_aftershock_ring", {"rune": "meteor"})
	var delay_s := float(p.get("delay_s", 1.0))
	var mult := float(p.get("dmg_mult", 0.5))
	var dmg := 0.0
	var r := 1.0
	for o in ops:
		if str(o.get("rune", "")) != "meteor":
			continue
		if str(o.family) == "Damage":
			dmg = maxf(dmg, float(o.params.amount) * cb.mods_damage(o, ctx, false))
		elif str(o.family) == "AreaImpact" and o.params.has("r"):
			r = float(o.params.r)
	if dmg <= 0.0:
		return
	if bm.any("area_radius"):
		r *= bm.value("area_radius", 1.0, {"rune": "meteor", "family": "Ring"})
	var final_dmg := dmg * float(ctx.get("power", 1.0)) * mult
	var epoch: int = cb._epoch(tower_id)
	var rc: Dictionary = cb.child_ctx(ctx, int(ctx.gen) + 1, 1.0)
	cb.schedule(delay_s, func():
		if cb._epoch(tower_id) != epoch:
			return
		if cb.game.get("vfx") != null:
			cb.game.vfx.area(Vector3(at.x * 2.0, 0.05, at.y * 2.0), r, "impact", 1)
		cb.count("v3.meteor_aftershock_ring")
		for e in cb.alive():
			if (e.tile_pos() - at).length() <= r:
				cb.deal(e, final_dmg, "impact", rc)
	)


## GOLEM_N1 (v3_golem_quake_step): every 3rd step slows enemies in 1.2-tile radius.
static func on_golem_step(cb, unit: Dictionary, pos: Vector2, tower_id: int, steps_added: int = 1) -> void:
	var bm = cb.game.get("mods") if cb.game != null else null
	if bm == null or steps_added <= 0 or not bm.has_entry("v3_golem_quake_step", {"rune": "golem"}):
		return
	var p: Dictionary = bm.entry_params("v3_golem_quake_step", {"rune": "golem"})
	var every := maxi(1, int(p.get("every_steps", 3)))
	var r := float(p.get("radius_tiles", 1.2))
	var prev := int(unit.get("v3_quake_steps", 0))
	var cur := prev + steps_added
	unit["v3_quake_steps"] = cur
	if floori(float(cur) / float(every)) <= floori(float(prev) / float(every)):
		return
	var slow_op := {"family": "ApplyStatus", "uid": "v3.golem_quake_step", "rune": "golem", "grade": 1, "depth": 0,
		"params": {"status": "slow", "pct": 0.3, "dur": 1.5, "element": "physical"}, "slots": {}}
	var ctx: Dictionary = cb.ctx_new(tower_id, 0, null, 1.0, "physical")
	cb.count("v3.golem_quake_step")
	if cb.game.get("vfx") != null:
		cb.game.vfx.area(Vector3(pos.x * 2.0, 0.05, pos.y * 2.0), r, "physical", 1)
	for e in cb.alive():
		if (e.tile_pos() - pos).length() <= r:
			cb.apply_status(e, slow_op, ctx)


static func on_siege_hit(cb, e, ctx: Dictionary) -> void:
	var owner = cb.tower_owner(int(ctx.tower))
	if owner == null:
		return
	var config: Dictionary = cb.game.mods.entry_params("v3_siege_tremor_slow", {"body": str(owner.body_id)})
	if config.is_empty():
		return
	var op := {"family": "ApplyStatus", "uid": "v3.siege_tremor", "slots": {},
		"params": {"status": "slow", "pct": float(config.get("slow_pct", 0.3)), "dur": float(config.get("dur_s", 0.3))}}
	cb.apply_status(e, op, ctx)
	cb.count("v3.siege_tremor_slow")


## V3_HEAVY_HAMMER: every 3rd siege-body attack stuns enemies within 1 tile for 0.5 s.
const SIEGE_BODIES := ["sentinel", "bell", "trapper", "resonance"]
static func on_heavy_hammer(cb, t, e, ctx: Dictionary) -> void:
	if t == null or e == null or not has(cb.game, "V3_HEAVY_HAMMER") or not (str(t.body_id) in SIEGE_BODIES):
		return
	if bool(ctx.get("body_echo", false)) or bool(ctx.get("body_secondary", false)):
		return
	var every := maxi(1, int(_p("V3_HEAVY_HAMMER", "every", 3.0)))
	var attack_number := int(ctx.get("body_attack_number", 0))
	if attack_number <= 0 or attack_number % every != 0:
		return
	var stun_s := _p("V3_HEAVY_HAMMER", "stun_s", 0.5)
	var r := _p("V3_HEAVY_HAMMER", "radius", 1.0)
	var center: Vector2 = e.tile_pos()
	if cb.game.get("vfx") != null:
		cb.game.vfx.area(e.global_position, r, "physical", 1)
	cb.count("v3.heavy_hammer")
	for n in cb.alive():
		if (n.tile_pos() - center).length() <= r:
			var sd: float = cb.stun_dur(n, stun_s, {}, ctx)
			if sd > 0.0:
				n.stun_until = maxf(n.stun_until, cb.game.now + sd)
				if cb.game.get("vfx") != null: cb.game.vfx.stun(n)
				cb.ledger.cc(int(t.tid), "stun", sd, "v3.heavy_hammer")


const ARM_AXIS := {"fire": "tick", "poison": "tick", "blood": "tick", "ice": "control", "stone": "control", "golem": "summon",
	"water": "conduct", "wind": "conduct", "electric": "chain", "light": "chain", "meteor": "summon", "volcano": "summon",
	"hive": "summon", "mana": "economy"}


## The account's strongest build axis: faith ranks per rune arm, mapped to artifact axes ("" when nothing bought).
static func build_axis(account) -> String:
	var FT = load("res://scripts/meta/faith_tree.gd")
	var score := {}
	for n: Dictionary in FT.nodes():
		var arm := str(n.get("arm", ""))
		var key := ""
		for fam in ARM_AXIS:
			if arm.begins_with(fam): key = ARM_AXIS[fam]
		if key == "": continue
		score[key] = int(score.get(key, 0)) + int(FT.state(account).ranks.get(str(n.id), 0))
	var best := ""
	for k in score:
		if int(score[k]) > 0 and (best == "" or int(score[k]) > int(score[best])): best = k
	return best


## Three start artifacts (K5): one fits the build axis when there is one, seeded per run and reroll.
static func start_offers(game, reroll: int = 0) -> Array:
	var have := runes_in_play(game)
	var pool := start_pool().filter(func(id): return fits(game, str(id), have))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(game.campaign.run.seed), "start_relic", reroll])
	var out: Array = []
	var axis := build_axis(game.account)
	if axis != "":
		var fit := pool.filter(func(id): return str(entry(id).get("axis", "")) == axis)
		if not fit.is_empty(): out.append(fit[rng.randi_range(0, fit.size() - 1)])
	var rest := pool.filter(func(id): return not id in out)
	while out.size() < 3 and not rest.is_empty():
		out.append(rest.pop_at(rng.randi_range(0, rest.size() - 1)))
	return out


## Three offers for a champion of `archetype` (K18): rarity by data weights, never an owned id, seeded per run + serial.
static func roll(game, archetype: String, count: int = 3) -> Array:
	var base_weights: Dictionary = cfg().get("weights", {}).get(archetype, cfg().weights.camp)
	var owned := _owned(game)
	var cat: Dictionary = preload("res://scripts/artifacts.gd").data().artifacts
	var by_rarity := {}
	var have := runes_in_play(game)
	for id: String in pool():
		if id in owned or not cat.has(id) or not game.artifacts.legendary_room(id) or not fits(game, id, have): continue
		var r := rarity(id, str(cat[id].rarity))
		if not by_rarity.has(r): by_rarity[r] = []
		by_rarity[r].append(id)
	var available_weights := {}
	for r in base_weights:
		if by_rarity.has(r):
			available_weights[r] = base_weights[r]
	var weights: Dictionary = preload("res://scripts/artifacts.gd").shift_rarity_weights(available_weights, maxf(0.0, game.v3_seal_reward_mult() - 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(game.campaign.run.seed), int(game.campaign.run.map_index), int(game.v3_state().get("relic_serial", 0)), archetype])
	game.v3_state()["relic_serial"] = int(game.v3_state().get("relic_serial", 0)) + 1
	var out: Array = []
	var guard := 0
	while out.size() < count and guard < 200:
		guard += 1
		var total := 0.0
		for r in weights:
			if by_rarity.has(r) and not (by_rarity[r] as Array).is_empty(): total += float(weights[r])
		if total <= 0.0: break
		var x := rng.randf() * total
		for r in weights:
			if not by_rarity.has(r) or (by_rarity[r] as Array).is_empty(): continue
			x -= float(weights[r])
			if x <= 0.0:
				var lst: Array = by_rarity[r]
				out.append(lst.pop_at(rng.randi_range(0, lst.size() - 1)))
				break
	return out
