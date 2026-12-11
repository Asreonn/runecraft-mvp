# Trail: RuneCraft POI structures audit
session `ses_d9fb8ace6fferAY0XeuF1A2Ihv`, about 46.3 M tokens read; no report was written.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303
- READ `game/docs/CODEMAP.md` lines 304-617
- GREP `{"pattern": "CURSES-V1|STRUCTURES|structure|chest|merchant v4|Merchant v4|MERCHANTS", "path": "game/docs/DECISIONS.md", "limit": 120}`

```
Found 38 matches
game/docs/DECISIONS.md:
  Line 31: | 8 | **Roguelike scope** is the long-term goal, not built now: tower chassis / variety, global artifacts, local tower modifiers, post-wave rewards, map exploration + fog, chests / merchants / finds, multiple biomes, three castles / stages, god powers, run-based progression, the Demon God story and rebirth cycle. Nothing here is cancelled. | future |

  Line 36: | 13 | **Large world** (user brief 2026-11-01): 64×64 deterministic world (configurable, `data/world_v1.json`), castle near one edge, one long precomputed route (2.6–4.2 × width), 1–2 rivers with bridges, 4–9 plateaus, mountains, forests, explorable side regions and future content points (merchant / chest / event ids). The **classic 22×14 map stays available** (`--world classic`; old v1/v2 saves load on it). | decided (brief); implemented, 300/300 seeds valid |

  Line 42: | 19 | **Closed and pending mechanics** (user, 2026-11-02): **M02 is cancelled for good** — a frozen death never starts a new root event by itself; chains stay limited by the recipe structure and the event budget (do not ask again). **T02 is closed**: the proposal to lower Poison G5's max stacks (5 → 3) is rejected; the cap keeps its pre-pace base 5, which decision 17's stack scaling (×1.5) makes **8** in data (reconciled in decision 20). **T01 waits**: the old ice numbers are not applied; first measure the real trigger rates and freeze durations of ice combos under the current pace (threshold 4) and M01. **M09 is approved** as infrastructure: field enter/exit events usable by future rune abilities; existing fire/ice/other fields are not rewired to it; no new rune or UI. **Tower class icons**: one Penpot icon per class showing its attack character. **Economy v2 values are kept**: one Mana investment ×1.64 is inside the wanted ×1.5–2 band; three investments need not reach ×2.5; before any new numbers, study net return, lost defence and affordable builds. No new numbers for economy, ice or combat scale without test results. |

  Line 48: **Implemented as infrastructure, with Godot/Python tests.** Every active ground-field instance

  Line 53: admission uses `budgets.field_reentry_icd_s` (1 s, infrastructure default); an ICD-denied visit

  Line 811: `campaign.run.modifiers[feature] = true` / `structures.feature_enabled(feature)`;

  Line 818: **Uygulama; bütün yeni sayılar geçici:** `data/structures_v1.json` ve

  Line 949: (`rune_mechanics_v1`, `world_v1`, `merchants_v1`, `structures_v1`); kilit öncesi veri `tests/fixtures/pre_ba18/`.

  Line 1074: `structures.artifacts.enabled` **false** kalır. Bu çalışma yalnız başsız kabul

  Line 1399:   (`clear_decor`) → hiçbir model suya, kendi karesi dışına ya da dekora değmez (`test_vn3_structure_clearance`).

  Line 1749: - **Uygulama:** yeni koşunun kaydedilen `structure_spread_v1` bayrağı kampın iki tarafında aynı düzeni açar

  Line 2347: - **Kullanılmış yapı:** düz gri yerine modelin kendi renkleri doygunluğu düşük + ışık sönük (`shaders/structure_spent.gdshader`).

  Line 2362: - **3D/voksel hattı değişmez** (`work/tower_forge`, `structure_forge`, `production/tools`); 2D fabrika yalnız onun mimari

  Line 2457:     - the 3D chest render for packs (by quality; tower packs use the tower chest);

… (47 more lines)
```
- READ `game/TODO.md` lines 1-152
- READ `game/docs/DECISIONS.md` lines 790-919
- READ `game/docs/DECISIONS.md` lines 2700-2899
- READ `game/docs/DECISIONS.md` lines 3040-3116
- READ `game/docs/design/CURSES_V1.md` lines 1-72
- READ `game/scripts/structures.gd` lines 1-1117
- READ `game/scripts/structures.gd` lines 1118-1718
- READ `game/data/structures_v1.json` lines 1-713
- READ `game/docs/gameplay_v2/ARTIFACTS_STRUCTURES_V2B.md` lines 1-73
- READ `game/docs/design/MERCHANTS_V4.md` lines 1-167
- READ `game/docs/design/run_v3/PLAYTEST_2026-12-09.md` lines 1-214
- READ `game/ui/structure_decision.gd` lines 1-700
- READ `game/ui/structure_decision.gd` lines 701-1400
- READ `game/ui/structure_decision.gd` lines 1401-2100
- READ `game/ui/structure_decision.gd` lines 2101-2589
- GREP `{"pattern": "poi|structures|per_map|placement|merchant", "path": "game/scripts/world/world_gen.gd", "limit": 120}`

```
Found 66 matches
game/scripts/world/world_gen.gd:
  Line 13: static func generate(seed: int, w: int = 64, h: int = 64, apron: int = 6, structures_enabled: bool = true, modifiers: Dictionary = {}, map_index := 1) -> Dictionary:

  Line 20: 		return _generate(seed, w, h, apron, structures_enabled, modifiers, map_index)

  Line 26: 		var result := _generate(seed, span, span, apron, structures_enabled, flags, map_index)

  Line 31: static func _generate(seed: int, w: int, h: int, apron: int, structures_enabled: bool, modifiers: Dictionary, map_index: int) -> Dictionary:

  Line 62: 	var road_pois: Array[Dictionary] = []

  Line 70: 			content_cfg = {"kinds": {"runestone": content_cfg.kinds.runestone}, "merchant": content_cfg.merchant}

  Line 71: 			for entry: Dictionary in [content_cfg.kinds.runestone, content_cfg.merchant]:

  Line 72: 				entry.placement = {"anchor": "roadside", "dist_min": 5, "dist_max": 8, "per_map": 1, "road": int(tutorial.camps[0].road)}

  Line 108: 			road_pois = Spread.place_content(net, content_cfg, unavailable, Vector2i(w, h), seed, structures_enabled) if v5 else RoadNet.place_content(net, content_cfg, unavailable, Vector2i(w, h), seed, structures_enabled)

  Line 111: 			if not tutorial.is_empty() and road_pois.size() != (2 if structures_enabled else 1):

  Line 113: 			if tutorial.is_empty() and not interim and not RoadNet.content_complete(net, content_cfg, road_pois, structures_enabled):

  Line 174: 		for poi: Dictionary in road_pois:

  Line 175: 			blocked_set.merge(MapGen._cell_set(poi.cells))

  Line 176: 		RoadNet.finish_graph(net, road_pois)

… (103 more lines)
```
- READ `game/scripts/world/world_gen.gd` lines 1-130
- READ `game/scripts/world/world_gen.gd` lines 1940-2014
- READ `game/scripts/world/world_gen.gd` lines 370-429
- READ `game/scripts/world/world_gen.gd` lines 2015-2038
- GREP `{"limit": 80, "path": "game/scripts/world/road_net.gd", "pattern": "place_content|content_config|content_complete|structures|merchant"}`

```
Found 10 matches
game/scripts/world/road_net.gd:
  Line 294: static func content_config(revision: int) -> Dictionary:

  Line 295: 	var cfg: Dictionary = preload("res://scripts/data_override.gd").load_json("res://data/structures_v1.json")

  Line 302: static func place_content(net: Dictionary, cfg: Dictionary, unavailable: Dictionary,

  Line 303: 		size: Vector2i, seed: int, structures_enabled: bool) -> Array[Dictionary]:

  Line 304: 	var entries: Dictionary = cfg.kinds.duplicate() if structures_enabled else {}

  Line 305: 	entries["merchant"] = cfg.merchant

  Line 319: 	if structures_enabled and net.has("peaceful_road"):

  Line 350: static func content_complete(net: Dictionary, cfg: Dictionary, pois: Array[Dictionary], enabled: bool) -> bool:

  Line 353: 	if int(counts.get("merchant", 0)) < int(cfg.merchant.placement.per_map): return false

  Line 358: 	return pois.any(func(p): return p.kind != "merchant" and (p.approach in quiet.principal
```
- READ `game/scripts/world/road_net.gd` lines 240-369
- GREP `{"limit": 80, "path": "game/scripts/world/strip_gen.gd", "pattern": "poi|structures|merchant|content"}`

```
Found 15 matches
game/scripts/world/strip_gen.gd:
  Line 246: 		var in_strip := strip_rect.has_point(cell)

  Line 388: 		"pois": [],

  Line 720: 			if road_set.has(c) or blocked_set.has(c) or u_pocket.has_point(c):

  Line 890: 						return pocket.has_point(o.cell) and not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))

  Line 924: 						return strip_rect.has_point(o.cell) and not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))

  Line 945: 		return strip_rect.has_point(o.cell) and not camp_halo.has(o.cell) and not MapGen._near(o.cell, forbidden, 1) and not MapGen._near(o.cell, stairs, 1))

  Line 994: 	if not MapGen._inside(c, canvas, canvas) or strip_rect.has_point(c):

  Line 1023: 		elif not strip_rect.has_point(c):

  Line 1087: 		if not strip_rect.has_point(c) and d >= 4 and MapGen.patch_value(seed_value + 307, c, 3.0) > 0.84:

  Line 1235: 		if not strip_rect.has_point(c):

  Line 1237: 		var rd := _point_min_dist(c, road_cells)

  Line 1416: 		if not strip_rect.has_point(c):

  Line 1444: 		var rd := _point_min_dist(c, road_cells)

  Line 1448: 			var wd := _point_min_dist(c, water_buildable)

… (1 more lines)
```
- READ `game/scripts/world/strip_gen.gd` lines 330-409
- GREP `{"limit": 60, "path": "game/scripts/game.gd", "pattern": "run_v3|structures\\.|structure_run|open_run_start|open_seal"}`

```
Found 35 matches
game/scripts/game.gd:
  Line 73: var structure_run: Dictionary = {"curses": [], "artifact_tokens": []}

  Line 224: ## unless they set it themselves or pass `run_v3`; saves keep their own flag.

  Line 226: const RunV3 = preload("res://scripts/run_v3.gd")

  Line 346: 	if loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3")):

  Line 347: 		campaign.run.modifiers["run_v3"] = true      # run v3: strip maps (world_gen.gd branches to strip_gen.gd)

  Line 355: 		and not campaign.run.modifiers.has("run_v3")

  Line 361: 	if loaded == null and new_runs_compact_world and not campaign.run.modifiers.has("roads_v1") and not campaign.run.modifiers.has("run_v3"):

  Line 414: 	structures = preload("res://scripts/structures.gd").new(self)

  Line 416: 	structures.setup()

  Line 450: 		structures.open_run_start.call_deferred()

  Line 1162: 				countdown = 15.0 * structures.modifier("countdown")

  Line 1177: 				var deciding: bool = structures.after_camp(wave)

  Line 1290: 	if structures.is_open(): return

  Line 1293: 		if structures.open_camp_resolution(offer): return

… (41 more lines)
```
- READ `game/scripts/game.gd` lines 340-469
- GREP `{"limit": 80, "path": "game/scripts/artifacts.gd", "pattern": "curse|cursed"}`

```
Found 9 matches
game/scripts/artifacts.gd:
  Line 47: 	return _ids.size() + game.structure_run.curses.size()

  Line 50: 	return _ids + game.structure_run.curses

  Line 53: 	var curses: Array = game.structure_run.curses

  Line 56: 	while slots.size() < usable - curses.size():

  Line 58: 	slots.append_array(curses)

  Line 172: 	if game.structures != null and game.structures.meta().decision.get("mode") == "curse_replace": return false

  Line 186: func on_curses_changed() -> void:

  Line 307: 	var curse_mult: float = game.structures.modifier("castle") if game.structures != null else 1.0

  Line 309: 	game.castle_max = maxi(1, roundi(base_hp * curse_mult) + castle_bonus())
```
- READ `game/scripts/artifacts.gd` lines 30-209
- GREP `{"limit": 60, "path": "game/ui/hud_armory.gd", "pattern": "curse|belt|discard|relic"}`

```
Found 47 matches
game/ui/hud_armory.gd:
  Line 67: 		var sl := _belt_slot(hud, i)

  Line 75: static func _belt_slot(hud, index: int, interactive := true) -> Control:

  Line 87: 		return hud.game.structures.curse_tooltip(id) if sl.get_meta("cursed", false) else hud.game.artifacts.tooltip(id)

  Line 88: 	if interactive: sl.on_click = func(_double): relic_menu(hud, sl)

  Line 91: static func _show_belt_item(hud, slot: Control, id: String, locked: bool) -> void:

  Line 92: 	var cursed: bool = hud.game.structures.is_curse(id)

  Line 93: 	var relic: Dictionary = Artifacts.data().artifacts.get(id, {})

  Line 94: 	slot.set_meta("cursed", cursed)

  Line 96: 	slot.locked = locked or cursed

  Line 98: 	slot.glyph = UISkin.tex(str(relic.icon)) if not relic.is_empty() else null

  Line 99: 	slot.rarity = str(relic.get("rarity", ""))

  Line 102: 	(slot.get_node("ArtifactName") as Label).text = hud.game.structures.curse_title(id) if cursed else (Artifacts.text(id, "name") if not id.is_empty() else "")

  Line 106: static func belt_summary(hud, ids: Array) -> Control:

  Line 111: 		var slot := _belt_slot(hud, i, false)

… (65 more lines)
```
- GREP `{"limit": 100, "path": "game", "pattern": "structures\\.modifier|structures\\.offset|structures\\.locked_slots|structures\\.is_curse|structures\\.curse_"}`

```
Found 37 matches
game/ui/reward_fly.gd:
  Line 242: 		if game.structures.is_curse(str(change.item)):

  Line 243: 			rewards.append({"kind": "curse", "curse": change.item, "name": game.structures.curse_title(str(change.item))})

  Line 654: 			caption = game.structures.curse_title(str(r.curse)) if rs.cursed else str(r.get("name", RU.upper_tr(T.t("structure_reward_artifact_token"))))


game/tools/phase2_altar_probe.gd:
  Line 20:   return {"rune_g1_mana":rune_cost("electric"), "next_graft_fee":roundi(rl.graft_fee(5)*structures.modifier("graft")),


game/ui/hud_armory.gd:
  Line 87: 		return hud.game.structures.curse_tooltip(id) if sl.get_meta("cursed", false) else hud.game.artifacts.tooltip(id)

  Line 92: 	var cursed: bool = hud.game.structures.is_curse(id)

  Line 102: 	(slot.get_node("ArtifactName") as Label).text = hud.game.structures.curse_title(id) if cursed else (Artifacts.text(id, "name") if not id.is_empty() else "")


game/tools/player_session.gd:
  Line 405: 	return {"schema": 1, "structures": structures, "structure_choice": game.structures.decision_view(), "curses": game.structure_run.curses.map(func(id): return game.structures.curse_name(str(id))), "artifact_tokens": game.structure_run.artifact_tokens.map(func(_token): return T.t("structure_reward_artifact_token")), "language": lang, "decision": stop, "simulated_seconds": elapsed, "hud": hud, "map": {"size": [game.map.size.x, game.map.size.y], "cells": cells, "pois": pois}, "shop": shop, "merchants": merchants, "inventory": inventory, "armory": armory, "towers": placed, "craft": craft, "pack_choice": pending, "keywords": keywords, "last_wave": last_wave, "message": game.message, "results": results, "actions": action_list(build_cells)}


game/tools/profile_bot.gd:
  Line 135: 				var native_fee: int=roundi(game.rl.graft_fee(game.rl.node_size(tower.rune)+game.rl.node_size(donor))*game.structures.modifier("graft"))

  Line 606: 			total+=roundi(game.rl.graft_fee(size)*game.structures.modifier("graft"))

… (79 more lines)
```
- GREP `{"limit": 60, "path": "game", "pattern": "wave_clear_mana|enemy_speed|curse_roads_mult"}`

```
Found 44 matches
game/tools/balance_dump.gd:
  Line 40: 			result.waves.append({"map": m, "wave": n, "camp": g.camps.owner(n) + 1, "boss_wave": g.campaign.boss_wave(n), "count": schedule[0].size(), "counts": counts, "hp": hp, "speed": speed, "kill_income": reward, "wave_clear_mana": g.wave_clear_reward(n), "spawn_spacing": schedule[1]})


game/tools/balance_audit.py:
  Line 137:         out.append(f"| {w['map']} | {w['camp']} | {w['wave']} | {w['count']} | {w['hp']['normal']:.3f} | {w['hp']['brute']:.3f} | {w['hp']['boss']:.3f} | {w['wave_clear_mana']} |")


game/data/structures_v1.json:
  Line 263:       "roads_axis": "wave_clear_mana",

  Line 270:       "roads_axis": "enemy_speed",


game/data/rune_mechanics_v1.json:
  Line 639:   "wave_clear_mana": {


game/data/merchants_v3.json:
  Line 272:         "axis": "wave_clear_mana",


game/data/events_v1.json:
  Line 83:       "axis": "wave_clear_mana",


game/tests/test_events_v3.gd:
  Line 293: 	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 0.8), "map 1 curse wave_clear_mana is 0.8")

… (121 more lines)
```
- READ `game/scripts/game.gd` lines 1630-1699
- GREP `{"limit": 40, "path": "game/scripts", "pattern": "wave_clear_reward|RunV3\\.wave_clear_mana|_roads_curse_mult|short_fuse"}`

```
Found 12 matches
game/scripts/game.gd:
  Line 1020: 	var curse_speed_mult: float = _roads_curse_mult("short_fuse")

  Line 1174: 				var reward := wave_clear_reward(wave)

  Line 1279: 		reward += wave_clear_reward(w)

  Line 1662: func wave_clear_reward(n: int) -> float:

  Line 1669: 		total *= _roads_curse_mult("dry_spring")

  Line 1675: func _roads_curse_mult(id: String) -> float:


game/scripts/locale/tr.json:
  Line 1462:     "structure_curse_short_fuse_name": "Kısa Fitil",

  Line 1463:     "structure_curse_short_fuse_effect": "Hazırlık süresi −%{n}",

  Line 1464:     "structure_curse_short_fuse_effect_roads": "Düşmanlar +%{n} daha hızlı",


game/scripts/locale/en.json:
  Line 1462:     "structure_curse_short_fuse_name": "Short Fuse",

  Line 1463:     "structure_curse_short_fuse_effect": "Build countdown −{n}%",

  Line 1464:     "structure_curse_short_fuse_effect_roads": "Enemies move +{n}% faster",
```
- READ `game/scripts/game.gd` lines 990-1069
- READ `game/scripts/game.gd` lines 1145-1189
- READ `game/scripts/game.gd` lines 1385-1434
- GREP `{"limit": 40, "path": "game/scripts/game.gd", "pattern": "countdown"}`

```
Found 17 matches
game/scripts/game.gd:
  Line 105: var countdown := 20.0

  Line 895: ## D2: waves start only on the player's command (no countdown, no early-call bonus).

  Line 981: 	# Passive income (old loop only, D6): preparation income ends with the countdown, early calls pay its unused part.

  Line 983: 		mana += effective_mana_regen() * (minf(dt, maxf(0.0, countdown)) if wave_state == "build" else dt)

  Line 1137: 			countdown -= dt

  Line 1138: 			if countdown > 0.0 and countdown <= 3.0 and ceili(countdown) != ceili(countdown + dt):

  Line 1139: 				audio.play("wave.countdown_tick")

  Line 1140: 			if countdown <= 0.0:

  Line 1162: 				countdown = 15.0 * structures.modifier("countdown")

  Line 1295: 	countdown = 0.0

  Line 1403: 	countdown = 20.0 * structures.modifier("countdown")

  Line 1673: ## Stage E: roads_v1 retargets two curses (Model A has no passive mana / countdown): data/structures_v1.json

  Line 1717: 	countdown = 0.0

  Line 3163: ## Mana an early wave call pays now: the preparation income of the countdown it skips (artifact multipliers included).

… (5 more lines)
```
- READ `game/scripts/game.gd` lines 1128-1157
- READ `game/scripts/game.gd` lines 888-912
- READ `game/scripts/artifacts.gd` lines 295-339
- GLOB `{"pattern": "tests/**/*{structure,curse,poi,seraph}*.gd", "path": "game"}`

```
game/tests/test_vn3_structure_clearance.gd
game/tests/test_structures_qa.gd
game/tests/test_structures.gd
game/tests/test_structure_world.gd
game/tests/test_structure_scale.gd
game/tests/test_structure_modal.gd
game/tests/test_meta_poison.gd
game/tests/test_curses.gd
```
- GLOB `{"pattern": "tests/**/*{structure,curse,merchant}*", "path": "game"}`

```
game/tests/test_curses.gd
game/tests/python/test_structure_value.py
game/tests/test_vn3_structure_clearance.gd
game/tests/test_vn3_merchants_v2.gd
game/tests/test_vn3_merchant_offers.gd
game/tests/test_structures_qa.gd
game/tests/test_structures.gd
game/tests/test_structure_world.gd
game/tests/test_structure_scale.gd
game/tests/test_structure_modal.gd
game/tests/test_meta_merchant.gd
game/tests/test_merchants.gd
game/tests/test_merchant_pools.gd
game/tests/test_merchant_categories.gd
```
- READ `game/tests/test_curses.gd` lines 1-206
- READ `game/tests/test_structures.gd` lines 1-303
- READ `game/scripts/structure_dressing.gd` lines 1-199
- READ `game/ui/structure_tag.gd` lines 1-78
- GREP `{"limit": 60, "path": "game/scripts/intro_director.gd", "pattern": "structure|seen|intro"}`

```
Found 54 matches
game/scripts/intro_director.gd:
  Line 3: ## 4 Dec (user: "the intros pass far too fast, I cannot read them — wait for a key and pause the game"): an enemy /

  Line 4: ## tower intro pauses the simulation (HOLD 0) and stays until Space / Esc / a click; structures get no cinematic —

  Line 5: ## a world-anchored panel over the structure (ui/structure_tag.gd) that the X closes (tutorial keeps its cards).

  Line 6: const Card := preload("res://ui/intro_card.gd")

  Line 7: const Tag := preload("res://ui/structure_tag.gd")

  Line 19: var seen: Dictionary

  Line 25: var tags: Dictionary = {}            # structure kind -> open ui/structure_tag.gd

  Line 33: 	seen = {"enemies": {}, "structures": {}, "bodies": {}}

  Line 35: 		var stored = game.account.data.get("seen_intros", {})

  Line 37: 			for kind in seen:

  Line 39: 					seen[kind] = stored[kind].duplicate()

  Line 46: 	seen["enemies"] = {}

  Line 52: 		if row is Dictionary and bool(row.get("seen", false)):

  Line 53: 			seen.enemies[str(kind)] = true

… (79 more lines)
```
- READ `game/scripts/intro_director.gd` lines 60-139
- GREP `{"limit": 120, "path": "game/scripts/locale/en.json", "pattern": "\"(structure_|intro_(altar|cave|caravan|tribe|runestone|watchtower|forge|merchant))"}`

```
Found 120 matches
game/scripts/locale/en.json:
  Line 1156:     "structure_empty": "Select a rune — the table's base, the output or one in the inventory — to see what it is made of.",

  Line 1312:     "structure_chest_supply": "Supply Chest",

  Line 1313:     "structure_chest_merchant": "Merchant Case",

  Line 1314:     "structure_chest_sealed": "Sealed Coffer",

  Line 1315:     "structure_depth_label": "Depth",

  Line 1316:     "structure_bag_title": "Carried loot",

  Line 1317:     "structure_cave_descend": "Descend deeper",

  Line 1318:     "structure_cave_exit": "Exit",

  Line 1319:     "structure_cave_leave": "Exit & claim",

  Line 1320:     "structure_seraph_confirm": "Accept risk",

  Line 1321:     "structure_altar_confirm": "Bless",

  Line 1322:     "structure_altar_curse_chip": "1 random curse",

  Line 1323:     "structure_altar_targets": "Runes",

  Line 1324:     "structure_caravan_open": "Open chest",

… (214 more lines)
```
- GREP `{"limit": 40, "path": "game/tests", "pattern": "locale.*parity|parity.*locale|missing.*tr|missing.*en"}`

```
Found 40 matches
game/tests/test_camp_spread.gd:
  Line 83: 		t.check(old == disabled, "seed %d: missing and disabled spread flags regenerate the same legacy map" % seed_value)


game/tests/visual/vfx_showcase.gd:
  Line 1003: 				push_error("VFX capture missing actual fixture emission: " + str(c.name))


game/tests/test_artifacts_v2.gd:
  Line 261: 	for kind in ["missing", "reference", "joined", "price", "duplicate", "double_sale"]:

  Line 265: 			"missing": bad.world.content._structures.decision.merchant = "missing"


game/tests/test_audio_director.gd:
  Line 132: 	var missing: Dictionary = audio.events["ui.click"].merged({"files": [missing_path]}, true)

  Line 134: 	t.check(not audio.play("audio.missing_test"), "missing asset silently skips real playback")


game/tests/run_all.gd:
  Line 36: 			check(false, (label + " " + str(method)).strip_edges(), "missing API: " + str(method))

  Line 49: 			check(false, method + " signature", "missing API: %s accepting %d arguments (has %d..%d)" % [method, argc, minimum, maximum])

  Line 149: 	if not check(inv is Array and inv.size() > 2, "inventory fixture", "missing API: inventory Array"):

  Line 195: 		check(false, "fixture tower created", "missing tower after try_build")

… (98 more lines)
```
- GLOB `{"path": "game", "pattern": "tests/**/*locale*.gd"}`

```
game/tests/test_locale.gd
```
- READ `game/scripts/locale/en.json` lines 1440-1519
- READ `game/ui/i18n.gd` lines 1-77
- GREP `{"limit": 60, "path": "game/scripts/locale/tr.json", "pattern": "\"structure_(line_|watchtower|forge|tribe_v2|runestone_curated|cave|seraph|used|full|pending|cleanse|curse_risk|reward_cursed)"}`

```
Found 42 matches
game/scripts/locale/tr.json:
  Line 1317:     "structure_cave_descend": "Daha derine in",

  Line 1318:     "structure_cave_exit": "Çık",

  Line 1319:     "structure_cave_leave": "Çık ve al",

  Line 1320:     "structure_seraph_confirm": "Riski al",

  Line 1335:     "structure_seraph_title": "Seraph",

  Line 1341:     "structure_cave": "Gizemli Mağara",

  Line 1345:     "structure_line_tribe": "Mana taşı ödeyerek gizli bir yapının yerini öğren.",

  Line 1346:     "structure_line_altar": "Bir rünü ×{mult} kutsa; rastgele bir lanet al.",

  Line 1347:     "structure_line_caravan": "Ganimet ara; tuzak mana kaybettirebilir.",

  Line 1348:     "structure_line_cave": "İnmek için öde veya ganimetinle ayrıl.",

  Line 1349:     "structure_line_runestone": "Ödülünü seç.",

  Line 1350:     "structure_seraph": "Seraph — yapı kaybolabilir veya iki ödül verebilir.",

  Line 1352:     "structure_seraph_loss": "Yapı kayboldu.",

  Line 1353:     "structure_used": "Bu yapı zaten kullanıldı.",

… (55 more lines)
```
- GREP `{"limit": 40, "path": "game/ui/reward_fly.gd", "pattern": "func snapshot_slots|func play_rewards|func play_relic_changes|\"relic\""}`

```
Found 18 matches
game/ui/reward_fly.gd:
  Line 36: func snapshot_slots() -> Dictionary:

  Line 43: 	return {"rune": game.inventory.duplicate(), "body": game.armory.duplicate(), "relic": game.artifacts.belt_slots()}

  Line 54: 			if kind == "relic" and item == "":

  Line 56: 			var old = prev[i] if i < prev.size() else ("" if kind == "relic" else null)

  Line 59: 				if kind == "relic" and old in after[kind]: old = ""

  Line 69: 		kind = "relic"

  Line 80: 		elif kind == "relic" and reward.get("curse", reward.get("artifact")) != change.item:

  Line 97: 			return change.previous if change.index == index else ("" if kind == "relic" else null)

  Line 121: 	var slots: Array = hud.get_meta("artifact_slots", []) if change.kind == "relic" else (hud.armory_slots if change.kind == "body" else hud.inv_slots)

  Line 174: func play_rewards(rewards: Array, opts := {}) -> void:

  Line 231: func play_relic_changes(before: Dictionary, origin: Vector2) -> void:

  Line 237: 		if change.kind != "relic":

  Line 240: 		if change.item in before.get("relic", []):

  Line 248: 		rewards.append({"kind": "relic", "rarity": item.rarity, "icon": item.icon, "artifact": change.item,

… (7 more lines)
```
- GREP `{"limit": 30, "path": "game/ui/pack_stage.gd", "pattern": "flush_deferred|structures"}`

```
Found 2 matches
game/ui/pack_stage.gd:
  Line 186: 		if hud != null and hud.game != null and hud.game.structures != null and hud.game.structures.has_method("flush_deferred"):

  Line 187: 			hud.game.structures.flush_deferred()
```
- GREP `{"limit": 30, "path": "game", "pattern": "flush_deferred"}`

```
Found 4 matches
game/ui/pack_stage.gd:
  Line 186: 		if hud != null and hud.game != null and hud.game.structures != null and hud.game.structures.has_method("flush_deferred"):

  Line 187: 			hud.game.structures.flush_deferred()


game/scripts/structures.gd:
  Line 197: func flush_deferred() -> void:


game/TODO.md:
  Line 15: - [x] **Ekran ortası paneller tek:** structure kararları birbirini kapatır (tek karar durumu, vardı); sandık/paket paneli açıkken Esc ile kapanmıyor (yalnız kendi Tut/Vazgeç akışı çözer) ve structure kararı sandık arkasında bekleyip sandık çözülünce açılıyor (`structures.gd` `_deferred_decision` + `flush_deferred`, `pack_stage.gd` kapanış kancası). İkinci sandık zaten backend'de açılamaz (pending escrow tek).
```
- GREP `{"limit": 60, "path": "game/scripts", "pattern": "func can_save|func save\\(|save_allowed|saving is only|is_open\\(\\).*save|save.*is_open"}`

```
Found 2 matches
game/scripts/save_system.gd:
  Line 263: func save(path: String, quiet := false) -> bool:


game/scripts/meta/account.gd:
  Line 261: func save() -> bool:
```
- READ `game/scripts/save_system.gd` lines 230-339
- READ `game/scripts/game.gd` lines 1285-1344
- GREP `{"limit": 40, "path": "game/scripts/game.gd", "pattern": "autosave|saves\\.save|save_game"}`

```
Found 6 matches
game/scripts/game.gd:
  Line 238: 	"reduced_motion": false, "max_fps": FramePacing.DEFAULT, "show_fps": false, "panel_collapsed": true, "graphics": "high", "upscale": "off", "autosave_keep": 5,

  Line 1193: 				saves.autosave()                  # user 2026-11-19: every cleared wave, rolling backups

  Line 1299: 	saves.autosave()

  Line 3009: func save_game(path := "") -> bool:

  Line 3015: 	var ok: bool = saves.save(path)

  Line 3073: 		save_game()
```
- GREP `{"limit": 40, "path": "game/ui/hud.gd", "pattern": "autosave|saves\\.save|save_game"}`

```
Found 3 matches
game/ui/hud.gd:
  Line 94: var autosave_box: VBoxContainer             # menu's rolling-autosave load list (hud_pages.refresh_autosaves)

  Line 1140: ## The menu hugs its content up to the free screen height; ten autosaves + expanded Settings scroll within it.

  Line 1217: 	pages_ui.refresh_autosaves()             # the list shows what really exists, newest first…
```
- READ `game/scripts/game.gd` lines 1186-1215
- READ `game/scripts/game.gd` lines 3000-3029
- GREP `{"limit": 60, "path": "game/scripts", "pattern": "\\.pois|\"pois\"|pois\\.append"}`

```
Found 39 matches
game/scripts/damage_ledger.gd:
  Line 10: ##   it) · node (graft source path, e.g. "r.burn0.poison3") · overkill (amount past the remaining HP).

  Line 47: ## Rune family and graft node of an op uid ("r.fire3.burn" → fire / "r"; "r.burn0.poison3.poison" → poison /

  Line 48: ## "r.burn0.poison3"). Body hits and unknown uids give ["", ""].

  Line 91: 			if dot: row.poison_tick += amount

  Line 92: 			else: row.poison_hit += amount

  Line 245: 	# 5) Rune / grafted ability uid ("r.fire3.burn", "r.burn0.poison3.poison")


game/scripts/v3_artifacts.gd:
  Line 445: 	cb.count("v3.poison_trail")


game/scripts/combat_statuses.gd:
  Line 163: 		cb.intent_actor(e).poison_cap = true


game/scripts/tutorial_world.gd:
  Line 25: 	for poi: Dictionary in map.pois:


game/scripts/tutorial.gd:
  Line 177: 			for poi: Dictionary in game.map.pois:

… (93 more lines)
```
- GREP `{"limit": 60, "path": "game/docs/design/run_v3", "pattern": "structure|POI|poi|yapı"}`

```
Found 8 matches
game/docs/design/run_v3/PLAYTEST_2026-12-09.md:
  Line 121: Panel görünüm sözleşmesi: `game.events.panel_view(event_id)` doğrudan karar paneli sözlüğünü döndürür (structures


game/docs/design/run_v3/MAPS.md:
  Line 13: | K29 | Harita sistemini yapıyoruz |

  Line 120: Bütün modeller voksel kurallarıyla yapılır: 0,04 birim ızgara, çeyrek dönüş (`production/specs/voxel_scale.json`).

  Line 192:    - Düşman ve VFX ısınması yalnız koşu başında bir kez yapılır (`_loading_warmup`).

  Line 193: 5. **Gölge pişirme** küçük haritada artımlı yapılır; ölçümle karar verilir.


game/docs/design/run_v3/ARTIFACTS.md:
  Line 5: **Kullanıcı (K8, K30):** "Eserler yeni oynanış döngüsüne göre tamamen baştan yapılacak; her eser gerçekten


game/docs/design/run_v3/EVENTS.md:
  Line 7: rahipler adak istiyor." Olaylar yeni oynanış döngüsüne göre tamamen baştan yapılır.

  Line 41: `ui/structure_decision.gd` arketiplerinden türetilir.
```
- GREP `{"limit": 40, "path": "game/scripts/v3_artifacts.gd", "pattern": "func start_offers|start_pool|func catalogue_rows|func entry"}`

```
Found 5 matches
game/scripts/v3_artifacts.gd:
  Line 18: static func catalogue_rows() -> Dictionary:

  Line 35: static func start_pool() -> Array:

  Line 41: static func entry(id: String) -> Dictionary:

  Line 725: static func start_offers(game, reroll: int = 0) -> Array:

  Line 726: 	var pool := start_pool()
```
- READ `game/scripts/v3_artifacts.gd` lines 700-770
- READ `game/scripts/v3_artifacts.gd` lines 1-75
- GREP `{"limit": 30, "path": "game/data/artifacts_v3.json", "pattern": "\"start\"|\"rarity\""}`

```
Found 30 matches
game/data/artifacts_v3.json:
  Line 35:       "rarity": "common",

  Line 42:       "rarity": "common",

  Line 88:       "rarity": "rare",

  Line 108:       "rarity": "common",

  Line 128:       "rarity": "rare",

  Line 146:       "rarity": "common",

  Line 170:       "rarity": "rare",

  Line 195:       "rarity": "epic",

  Line 213:       "rarity": "rare",

  Line 230:       "rarity": "rare",

  Line 247:       "rarity": "common",

  Line 264:       "rarity": "rare",

  Line 281:       "rarity": "common",

  Line 304:       "rarity": "epic",

… (31 more lines)
```
- READ `game/data/artifacts_v3.json` lines 616-695
- GREP `{"limit": 50, "path": "game", "pattern": "artifact_tokens"}`

```
Found 14 matches
game/scripts/structures.gd:
  Line 1615: 	if not run is Dictionary or not run.get("curses") is Array or not run.get("artifact_tokens") is Array: return "damaged structure run"

  Line 1618: 	for token in run.artifact_tokens:


game/scripts/save_codec.gd:
  Line 41: ## structure_run.artifact_tokens.*.{map_seed,depth}   |

  Line 522: 	"structure_run": {"artifact_tokens": {"*": {"map_seed": "int", "depth": "int"}}},

  Line 630: 		"structure_run": d.structure_run if version >= 9 else {"curses": [], "artifact_tokens": []},


game/scripts/game.gd:
  Line 73: var structure_run: Dictionary = {"curses": [], "artifact_tokens": []}


game/tests/test_artifacts_rewards.gd:
  Line 110: 	t.check(g.structure_run.artifact_tokens.is_empty(), "artifacts on: token never lands in placeholder token list")


game/tests/test_structures_qa.gd:
  Line 82: 	var loot_tokens: Array = g.structure_run.artifact_tokens.duplicate(true)

  Line 87: 	t.check(g.inventory == loot_inventory and g.armory == loot_armory and g.structure_run.artifact_tokens == loot_tokens, "qa cave actual loot survives save/load")


game/tests/test_structures.gd:
… (11 more lines)
```
- READ `game/scripts/save_codec.gd` lines 480-559
- GREP `{"limit": 40, "path": "game/ui/relic_reward.gd", "pattern": "class Blocker|func _input|mouse_filter|_gui_input"}`

```
Found 14 matches
game/ui/relic_reward.gd:
  Line 67: 	mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 72: 	panel.mouse_filter = Control.MOUSE_FILTER_STOP

  Line 109: 	_banner_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 303: func _input(event: InputEvent) -> void:

  Line 329: class Blocker extends Control:

  Line 333: 		mouse_filter = Control.MOUSE_FILTER_STOP

  Line 381: 		mouse_filter = Control.MOUSE_FILTER_STOP

  Line 389: 		face.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 416: 		t.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 442: 		f.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 474: 		well.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 483: 		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 510: 		b.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 628: 	func _gui_input(event: InputEvent) -> void:
```
- READ `game/ui/relic_reward.gd` lines 325-364
- READ `game/scripts/game.gd` lines 1495-1534
- READ `game/scripts/game.gd` lines 2825-2854
- GREP `{"limit": 60, "path": "game/ui/hud_craft_page.gd", "pattern": "gate|can_act|is_open|socket|drop"}`

```
Found 21 matches
game/ui/hud_craft_page.gd:
  Line 2: ## Craft tab page: crafting table, rune structure (compact tree + caption), inventory grid and its drag / drop.

  Line 118: 		slot.can_drop = func(d): return hud.game.inv_open(i) and _can_drop_on_inv(d)

  Line 119: 		slot.on_drop = func(d): _drop_on_inv(i, d)

  Line 121: 		slot.drop_hint = func(d): return _inv_hint(i, d)

  Line 131: func _can_drop_on_inv(d: Dictionary) -> bool:

  Line 135: 		"inv", "output", "socket":

  Line 155: func _drop_on_inv(i: int, d: Dictionary) -> void:

  Line 156: 	if not _can_drop_on_inv(d):

  Line 174: 		"socket":

  Line 175: 			hud.game.unsocket(hud.game.selected_tower)

  Line 194: 			out += "\n[b][color=%s]%s[/color][/b]" % [col, T.t("drop_combine", {"g": int(here.grade) + 1, "n": fee})]

  Line 205: 					return {"text": T.t("drop_max_grade"), "ok": false}

  Line 207: 				var raw: String = T.t("drop_combine", {"g": int(a.grade) + 1, "n": fee})

  Line 210: 			return T.t("drop_swap") if here != null else T.t("drop_move")

… (13 more lines)
```
- GREP `{"limit": 30, "path": "game/scripts/game.gd", "pattern": "func set_menu_pause|menu_pause"}`

```
Found 4 matches
game/scripts/game.gd:
  Line 156: ## see can_act) or a structure decision ("structure"). Each modal holds its own claim (set_menu_pause(on, owner)),

  Line 2940: func set_menu_pause(on: bool, owner := "menu") -> void:

  Line 3048: 	set_menu_pause(false, "menu")

  Line 3074: 	set_menu_pause(false, "menu")
```
- READ `game/scripts/game.gd` lines 2930-2959
- GREP `{"limit": 40, "path": "game/scripts", "pattern": "seal_pick|seal_chosen_for|seal_add|seal_mods"}`

```
Found 35 matches
game/scripts/enemy_camps.gd:
  Line 229: 	var seal_mods: Array = v3.get("seal_mods", []) if v3.get("seal_mods") is Array else []

  Line 230: 	var has_fast_swarm := RunV3.seal_has(seal_mods, "fast_swarm")

  Line 231: 	var has_shield_escort := RunV3.seal_has(seal_mods, "shield_escort")

  Line 232: 	var has_double_champ := RunV3.seal_has(seal_mods, "double_champion")

  Line 233: 	var fast_mult := RunV3.seal_value(seal_mods, "fast_weight_mult", 2.0) if has_fast_swarm else 1.0

  Line 234: 	var escort_kind := RunV3.seal_string(seal_mods, "escort_kind", "shielded") if has_shield_escort else ""

  Line 235: 	var escort_count := int(RunV3.seal_value(seal_mods, "escort_count", 2.0)) if has_shield_escort else 0

  Line 236: 	var champ_target := maxi(1, int(RunV3.seal_value(seal_mods, "champion_count", 2.0))) if has_double_champ else 1

  Line 256: 	var opening := RunV3.seal_opening_weights(seal_mods, best, index, n)


game/scripts/v3_terrain.gd:
  Line 81: 		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal


game/scripts/v3_artifacts.gd:
  Line 162: 		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)


game/scripts/structures.gd:
… (53 more lines)
```
- READ `game/scripts/game.gd` lines 1538-1582
- GREP `{"limit": 30, "path": "game/scripts/run_v3.gd", "pattern": "func roll_seals|seals"}`

```
Found 9 matches
game/scripts/run_v3.gd:
  Line 2: ## Run v3 rules (Claude, 2026-12-07; docs/design/RUN_V3_MASTER_PLAN.md): six small maps, tiers, seals, the v3 economy.

  Line 282: # ------------------------------------------------------------------ seals (K2, master plan §10)

  Line 284: ## Two seals for the next map: the first never has modifiers or a tier step; the second draws a tier step and 0-3

  Line 286: static func roll_seals(seed: int, next_index: int) -> Array:

  Line 287: 	var s: Dictionary = cfg().seals

  Line 289: 	rng.seed = hash([seed, next_index, "seals"])

  Line 317: 	var s: Dictionary = cfg().seals

  Line 325: 		var m: Dictionary = cfg().seals.modifiers.get(str(id), {})

  Line 339: 		var m: Dictionary = cfg().seals.modifiers.get(str(id), {})
```
- READ `game/scripts/run_v3.gd` lines 282-341
- GREP `{"limit": 20, "path": "game/scripts/game.gd", "pattern": "v3_apply_seal|v3_pick_seal"}`

```
Found 4 matches
game/scripts/game.gd:
  Line 1347: 	var seal: Dictionary = v3_pick_seal() if RunV3.active(self) else {}

  Line 1351: 		v3_apply_seal(seal)                            # the chosen seal sets tier step, modifiers and reward

  Line 1552: func v3_pick_seal() -> Dictionary:

  Line 1559: func v3_apply_seal(seal: Dictionary) -> void:
```
- READ `game/scripts/game.gd` lines 1344-1383
- GREP `{"limit": 60, "path": "game/data/run_v3.json", "pattern": "\"seals\"|\"modifiers\"|\"status\"|\"max_mods\"|\"tier_add_weights\""}`

```
Found 4 matches
game/data/run_v3.json:
  Line 325:   "seals": {

  Line 327:     "tier_add_weights": {

  Line 337:     "max_mods": 3,

  Line 338:     "modifiers": {
```
- READ `game/data/run_v3.json` lines 325-378
- GREP `{"limit": 80, "path": "game/scripts/locale/en.json", "pattern": "\"v3_seal"}`

```
Found 30 matches
game/scripts/locale/en.json:
  Line 3173:     "v3_seal_title": "Next Map",

  Line 3174:     "v3_seal_line": "Pick a seal for map {n}.",

  Line 3175:     "v3_seal_plain": "Plain Seal",

  Line 3176:     "v3_seal_tier": "Tier +{n}",

  Line 3177:     "v3_seal_reward": "Reward +{n}%",

  Line 3178:     "v3_seal_hp30": "Enemy HP +30%",

  Line 3179:     "v3_seal_castle15": "Fragile Castle",

  Line 3180:     "v3_seal_bazaar_closed": "Closed Bazaar",

  Line 3181:     "v3_seal_night": "Night",

  Line 3182:     "v3_seal_fast_swarm": "Fast Swarm",

  Line 3183:     "v3_seal_shield_escort": "Shielded Escort",

  Line 3184:     "v3_seal_double_champion": "Double Champion",

  Line 3185:     "v3_seal_two_entries": "Two Entries",

  Line 3186:     "v3_seal_no_terrain": "Barren Ground",

… (31 more lines)
```
- GREP `{"limit": 30, "path": "game", "pattern": "bazaar_closed"}`

```
Found 9 matches
game/ui/structure_decision.gd:
  Line 1056: 		"shop", "bazaar_closed": tex = Kit.icon_tight("ui", "scales", tint, 1)


game/ui/keyword_text.gd:
  Line 151: 	"seal_bazaar_closed": {


game/data/run_v3.json:
  Line 365:       "bazaar_closed": {

  Line 367:         "flag": "bazaar_closed"


game/tests/test_playtest_1209_ui.gd:
  Line 63: 	for kid in ["tier", "seal_fast_swarm", "seal_shield_escort", "seal_double_champion", "seal_no_terrain", "seal_night", "seal_bazaar_closed", "seal_castle15", "faith"]:


game/scripts/locale/tr.json:
  Line 3180:     "v3_seal_bazaar_closed": "Kapalı Çarşı",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Kapalı Çarşı: kale tezgâhı ve gezgin tüccar kapalı.",


game/scripts/locale/en.json:
  Line 3180:     "v3_seal_bazaar_closed": "Closed Bazaar",

  Line 3731:     "v3_seal_desc_bazaar_closed": "Closed Bazaar: castle stall and travelling merchants are closed.",
```
- GREP `{"limit": 40, "path": "game/data/artifacts_v1.json", "pattern": "\"sources\"|\"cave\"|\"caravan\"|\"altar\"|\"offers\"|\"reward_weight\""}`

```
Found 40 matches
game/data/artifacts_v1.json:
  Line 38:       "sources": [

  Line 40:         "caravan",

  Line 56:       "sources": [

  Line 58:         "caravan",

  Line 72:       "sources": [

  Line 74:         "caravan",

  Line 75:         "cave",

  Line 89:       "sources": [

  Line 91:         "caravan",

  Line 92:         "cave",

  Line 107:       "sources": [

  Line 110:         "altar",

  Line 112:         "caravan"

  Line 124:       "sources": [

… (54 more lines)
```
- GREP `{"limit": 50, "path": "game/data/artifacts_v1.json", "pattern": "\"source_config\"|\"cave\": \\{|\"caravan\": \\{|\"offers\": [0-9]"}`

```
Found 9 matches
game/data/artifacts_v1.json:
  Line 1156:       "offers": 3,

  Line 1199:       "offers": 3,

  Line 1211:     "caravan": {

  Line 1212:       "offers": 1,

  Line 1221:     "cave": {

  Line 1222:       "offers": 1,

  Line 1247:       "offers": 3,

  Line 1254:       "offers": 3,

  Line 1261:       "offers": 3,
```
- READ `game/data/artifacts_v1.json` lines 1140-1269
- GREP `{"limit": 60, "path": "game/scripts", "pattern": "keeper"}`

```
Found 60 matches
game/scripts/merchants.gd:
  Line 16: ## artifact keeper unchanged (one artifact, then it leaves).

  Line 18: const V2_ARCHETYPE := {"rune_trader": "runesmith", "tower_architect": "tower_smith", "relic_dealer": "artifact_keeper", "gambler": "pack_trader"}

  Line 110: 	if archetype_id == "artifact_keeper": return stock

  Line 126: func is_keeper(id: String) -> bool:

  Line 127: 	return str(traveling.get(id, {}).get("archetype", "")) == "artifact_keeper"

  Line 130: 	if not is_keeper(id) or bool(traveling[id].get("departed", false)): return false

  Line 148: 	if is_keeper(id): return "merchant_keeper_no_join"

  Line 267: 		return Pools.roll(game, id, "artifact_keeper")

  Line 321: 		elif is_keeper(str(id)) and remaining_waves(str(id)) == 0:

  Line 346: 	if is_keeper(id) and (bool(m.get("departed", false)) or remaining_waves(id) <= 0): return false

  Line 511: func _royal_keeper_offer(key: String, m: Dictionary, rng: RandomNumberGenerator) -> Dictionary:

  Line 524: 	var prices: Dictionary = Pools.definition("artifact_keeper").get("prices", {})

  Line 525: 	var weights_by_rarity: Dictionary = game.artifacts.rarity_weights("keeper")

  Line 534: 		if not ("keeper" in row.get("sources", [])): return false

… (112 more lines)
```
- READ `game/scripts/structures.gd` lines 1196-1245
- GREP `{"limit": 40, "path": "game/scripts/structures.gd", "pattern": "stones_quote"}`

```
Found 6 matches
game/scripts/structures.gd:
  Line 102: 		elif reward_kind == "stones_quote":

  Line 714: 			# lower open rarity) — the removed passive reward pays its shop value instead (kind "stones_quote").

  Line 718: 		"stones_quote":

  Line 738: 	# VN3-2b: the passive reward is gone; its replacement ("stones_quote") needs no armory cell.

  Line 817: 			return T.t("structure_reward_stones_quote", {"n": Packs.removed_value(r.item, game.economy.tower_cost(0, false))})

  Line 1685: 				if kind in ["mana", "stones", "trap", "stones_quote"] and not _integer(reward.get("amount")): return "damaged structure amount"
```
- GREP `{"limit": 40, "path": "game/tests", "pattern": "stones_quote"}`

```
Found 5 matches
game/tests/test_structure_scale.gd:
  Line 32: 	cfg.rewards.stones_quote.tier = 1

  Line 37: 		"stones_quote": {"tier": {"per_map": 1.0}},

  Line 41: 	t.check(c.reward_config("rune").grade == 2 and c.reward_config("stones_quote").tier == 2, "rune grade and quoted-value tier scale from progress")

  Line 45: 	t.check(c.reward_config("rune").grade == 5 and c.reward_config("stones_quote").tier == 5 and c.reward_config("body").rarity == Towers.data().rarities.keys().back(), "all item progression respects supported rank cap")

  Line 60: 	t.check(c.expected_rewards("stones_quote").stones == float(c._quote_stones(c.reward_config("stones_quote"))), "stones-quote expectation equals its shop value at the scaled tier")
```
- GREP `{"limit": 20, "path": "game/scripts/game.gd", "pattern": "func armory_free_slots|func inv_free_slots|func inventory_limit"}`

```
Found 3 matches
game/scripts/game.gd:
  Line 3145: func armory_free_slots(kind: String = "") -> int:

  Line 3149: func inv_free_slots() -> int:

  Line 3184: func inventory_limit() -> int:
```
- READ `game/scripts/game.gd` lines 3140-3189
- GREP `{"limit": 60, "path": "game/scripts/events.gd", "pattern": "curse"}`

```
Found 43 matches
game/scripts/events.gd:
  Line 24: 	"curse",

  Line 58: static func curses_data() -> Dictionary:

  Line 59: 	return data().get("curses", {})

  Line 332: ## Product of all active multiplicative modifiers for `axis` (map_buff, next_map_mult, curses, faith).

  Line 397: func active_curses() -> Array:

  Line 400: 		if raw is Dictionary and str((raw as Dictionary).get("type", "")) == "curse":

  Line 455: 			"has_curse":

  Line 456: 				var has_any := not active_curses().is_empty() or _legacy_curse_count() > 0

  Line 575: 			"curse_remove":

  Line 576: 				if active_curses().is_empty() and _legacy_curse_count() == 0:

  Line 577: 					return T.t("ev3_reason_no_curse")

  Line 718: 		"curse_remove":

  Line 719: 			return _apply_curse_remove(eff, source, extra)

  Line 720: 		"curse":

… (57 more lines)
```
- GREP `{"limit": 40, "path": "game/data/events_v1.json", "pattern": "curse"}`

```
Found 34 matches
game/data/events_v1.json:
  Line 59:   "curses": {

  Line 64:       "name_key": "ev3_curse_greed_name",

  Line 65:       "effect_key": "ev3_curse_greed_effect"

  Line 71:       "name_key": "ev3_curse_heavy_magic_name",

  Line 72:       "effect_key": "ev3_curse_heavy_magic_effect"

  Line 78:       "name_key": "ev3_curse_fragile_throne_name",

  Line 79:       "effect_key": "ev3_curse_fragile_throne_effect"

  Line 85:       "name_key": "ev3_curse_dry_spring_name",

  Line 86:       "effect_key": "ev3_curse_dry_spring_effect"

  Line 92:       "name_key": "ev3_curse_hungry_crown_name",

  Line 93:       "effect_key": "ev3_curse_hungry_crown_effect"

  Line 99:       "name_key": "ev3_curse_thin_stock_name",

  Line 100:       "effect_key": "ev3_curse_thin_stock_effect"

  Line 106:       "name_key": "ev3_curse_night_blindness_name",

… (39 more lines)
```
- GREP `{"limit": 60, "path": "game", "pattern": "ledger_mult"}`

```
Found 18 matches
game/tests/test_events_v3.gd:
  Line 229: 	t.check(is_equal_approx(ev.ledger_mult("upgraded_rune_tower_speed"), 0.85), "unstable_rune recorded tower speed debuff")

  Line 244: 	t.check(is_equal_approx(ev.ledger_mult("kill_mana"), 1.3), "ledger_mult returns 1.3 for kill_mana")

  Line 249: 	t.check(is_equal_approx(ev.ledger_mult("faith_gain"), 1.2), "prayer faith_gain mult active on current map")

  Line 292: 	t.check(is_equal_approx(ev.ledger_mult("kill_mana"), 1.3), "map 1 kill_mana is 1.3")

  Line 293: 	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 0.8), "map 1 curse wave_clear_mana is 0.8")

  Line 294: 	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 1.0), "map 1 next_map_mult mana_gain is dormant")

  Line 298: 	t.check(is_equal_approx(ev.ledger_mult("kill_mana"), 1.0), "map 2 festival expired")

  Line 299: 	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 0.8), "map 2 curse still active (maps_left=1)")

  Line 300: 	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 0.9), "map 2 next_map_mult mana_gain now 0.9")

  Line 304: 	t.check(is_equal_approx(ev.ledger_mult("wave_clear_mana"), 1.0), "map 3 curse expired after 2 maps")

  Line 305: 	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 1.0), "map 3 next_map_mult expired")

  Line 403: 	t.check(is_equal_approx(ev.ledger_mult("mana_gain"), 0.9), "expire_all applied market_fire silence (next map mana 0.9)")

  Line 442: 	t.check(is_equal_approx(ev2.ledger_mult("graft_fee"), 1.25), "curse multiplier preserved after restore")


game/scripts/events.gd:
… (11 more lines)
```
- READ `game/scripts/events.gd` lines 700-769
- READ `game/scripts/events.gd` lines 890-939
- GREP `{"limit": 60, "path": "game/scripts/game.gd", "pattern": "ledger|events\\."}`

```
Found 21 matches
game/scripts/game.gd:
  Line 36: const DamageLedger := preload("res://scripts/damage_ledger.gd")

  Line 228: var events = null                         # run v3 castle events (scripts/events.gd); null on other runs

  Line 230: var damage_ledger = DamageLedger.new()   # VN3-5c/5d: per-tower damage for the HUD panel and Extra Details (display)

  Line 443: 		events = preload("res://scripts/events.gd").new(self)

  Line 445: 		if eb is Dictionary and not eb.is_empty(): events.from_blob(eb)

  Line 446: 		else: events.schedule(str(RunV3.map_info(int(campaign.run.map_index)).kind), int(campaign.run.map_index), campaign.map_seed())

  Line 1170: 				if events != null: events.on_wave_cleared(wave)      # run v3: castle letters (K19)

  Line 1276: 		if events != null: events.on_wave_cleared(w)

  Line 1334: 		events.expire_all()

  Line 1335: 		events.on_map_end()

  Line 1359: 		if events != null: events.schedule(str(info.kind), int(campaign.run.map_index), campaign.map_seed())

  Line 1364: 	damage_ledger.new_map()

  Line 1439: ## Run v3 run state (campaign.run["v3"]): seal / start tier, introduced kinds, pending events. Created on demand.

  Line 1567: ## Run v3 graft coupon (bazaar / events ledger): the next graft costs half. Consumed by do_craft when a fee was paid.

… (13 more lines)
```
- GREP `{"limit": 40, "path": "game/scripts", "pattern": "night_blindness|bloody_road|ev3_curse"}`

```
Found 35 matches
game/scripts/events.gd:
  Line 1286: 	rng.seed = hash(["ev3_curse", _run_seed(), _current_map_index(), source, card_idx])


game/scripts/bazaar_v3.gd:
  Line 425: 		"name_key": "ev3_curse_%s_name" % cid,

  Line 426: 		"effect_key": "ev3_curse_%s_effect" % cid,


game/scripts/locale/tr.json:
  Line 3226:     "ev3_curse_greed_name": "Açgözlülük",

  Line 3227:     "ev3_curse_greed_effect": "Çarşı ve tüccar fiyatı ×1,2",

  Line 3228:     "ev3_curse_heavy_magic_name": "Ağır büyü",

  Line 3229:     "ev3_curse_heavy_magic_effect": "Aşı ücreti ×1,25",

  Line 3230:     "ev3_curse_fragile_throne_name": "Kırılgan taht",

  Line 3231:     "ev3_curse_fragile_throne_effect": "Kale azami canı −4",

  Line 3232:     "ev3_curse_dry_spring_name": "Kuru pınar",

  Line 3233:     "ev3_curse_dry_spring_effect": "Dalga temizleme manası ×0,8",

  Line 3234:     "ev3_curse_hungry_crown_name": "Aç taç",

… (47 more lines)
```
- GREP `{"limit": 50, "path": "game/scripts/bazaar_v3.gd", "pattern": "curse|ledger"}`

```
Found 48 matches
game/scripts/bazaar_v3.gd:
  Line 103: func apply_pack_curse(curse_data: Dictionary) -> void:

  Line 104: 	if not _is_active() or curse_data.is_empty():

  Line 106: 	var cid := str(curse_data.get("id", ""))

  Line 109: 	var cdef: Dictionary = cfg().pack_curses.curses.get(cid, {})

  Line 110: 	var maps_left := int(curse_data.get("maps_left", cdef.get("maps", cfg().pack_curses.maps_left)))

  Line 113: 		"axis": str(curse_data.get("axis", cdef.get("axis", ""))),

  Line 115: 	if curse_data.has("mult"):

  Line 116: 		params["mult"] = float(curse_data.mult)

  Line 119: 	if curse_data.has("delta"):

  Line 120: 		params["delta"] = float(curse_data.delta)

  Line 123: 	_ledger().append({

  Line 124: 		"type": "curse",

  Line 130: 		game.runlog.add("pack_curse_taken", {"curse": cid, "maps_left": maps_left})

  Line 159: 	# Pack curse rule (BALANCE.md §6): large and mega packs have 0.20 chance that 1 shown card is cursed

… (67 more lines)
```
- READ `game/data/events_v1.json` lines 55-124
- GREP `{"limit": 30, "path": "game/scripts/v3_artifacts.gd", "pattern": "func fee_mult|ledger|graft"}`

```
Found 10 matches
game/scripts/v3_artifacts.gd:
  Line 120: ## Graft fee multiplier (Usta Aşıcı x v3_graft_fee).

  Line 121: static func fee_mult(game) -> float:

  Line 124: 	if bm != null and bm.any("v3_graft_fee"):

  Line 125: 		m *= maxf(0.0, bm.value("v3_graft_fee", 1.0))

  Line 182: ## Extra graft depth allowed by V3S_DEEP_ROOT (+1 above cap).

  Line 183: static func graft_depth_bonus(game) -> int:

  Line 327: 	if game.store.put({"rune": "meteor", "grade": 2, "grafts": {}}):

  Line 416: ## V3_POISON_TRAIL: poisoned enemies leave a continuous 2 s, 0.6-tile ungrafted poison strip.

  Line 565: 			cb.ledger.cc(int(ctx.tower), "stun", sd, str(o.get("uid", "")))

  Line 699: 				cb.ledger.cc(int(t.tid), "stun", sd, "v3.heavy_hammer")
```
- GREP `{"limit": 80, "path": "game/ui/pack_stage.gd", "pattern": "^func |^##"}`

```
Found 47 matches
game/ui/pack_stage.gd:
  Line 4: ## Paid packs remain backend escrow until an explicit selection or confirmed keep-nothing.

  Line 17: ## The ritual plays inside one centred framed panel, like the structure decisions (user 2026-11-19: "the pack UI must

  Line 18: ## not cover the whole screen; open it as a panel in the middle"; then "bigger, drop needless art like the pack

  Line 19: ## picture, no grey screen — open like any panel"). Positions below are fractions of FRAME.

  Line 22: ## card row centre (fraction of the frame height); the opened-pack picture is gone, the cards own the panel

  Line 27: ## Loot feel v1: idle time before held rare+ cards turn by themselves, and the charge before each flip per rank.

  Line 53: func setup(h) -> void:

  Line 141: ## The frame hugs its cards (user 2026-11-19: "smaller, too much empty space") and sits exactly in the screen centre

  Line 142: ## ("make sure the centre panels are truly centred and overlap nothing"): when the right panel is open the frame (and

  Line 143: ## its cards) shrink until it fits between the centre line and that panel.

  Line 151: func _place_frame(options: Array) -> void:

  Line 166: func sync() -> void:

  Line 300: ## A gambler blank (user 2026-11-19): the bet opens like every pack — the seal cracks — but the inside is empty.

  Line 301: ## One dust beat, the result line, a single gold Continue. Nothing is delivered: the transaction already

… (65 more lines)
```
- READ `game/docs/DECISIONS.md` lines 2436-2545
- GREP `{"limit": 10, "path": "game/ui/rune_ui.gd", "pattern": "BANNER_H"}`

```
Found 2 matches
game/ui/rune_ui.gd:
  Line 279: const BANNER_H := 36.0   # HUD v3 (30 Nov): the in-panel title height (hudv3_parts.title), never resized

  Line 283: static func title_banner(title: String, kind := "defeat", width := 520.0, _height := BANNER_H) -> Control:
```
- GREP `{"limit": 10, "path": "game/ui/hudv3_parts.gd", "pattern": "func title|BANNER"}`

```
Found 1 matches
game/ui/hudv3_parts.gd:
  Line 316: static func title(text: String, tone := "stone") -> Control:
```
- READ `game/docs/DECISIONS.md` lines 2990-3069
- GREP `{"limit": 100, "path": "game/TODO.md", "pattern": "yapı|lanet|sandık|sunak|mağara|kervan|kabile|rün taşı|tüccar"}`

```
Found 100 matches
game/TODO.md:
  Line 4: Durumlar: `[ ]` yapılacak · `[~]` sürüyor · `[x]` bitti (doğrulandı) · `[!]` sorun/karar bekliyor.

  Line 10: - [x] **Oyun kıran hata — kale kuleleri SATILDI:** kök neden işaret uyuşmazlığı: backend sınırsızı `stock: -1` gönderir, UI `stock <= 0`'ı satıldı sayardı → hepsi kilitli görünürdü. Düzeltme: yalnız `stock == 0` satıldı (`ui/merchant_panel.gd`, sandık + döviz satırları dahil). Backend alımı zaten çalışıyordu.

  Line 11: - [~] **Kale 3D + yerleşim:** yeni structure modelleri reddedildi (aşağıdaki kalem); kale eski castle2 ile çizilir, tüccar tezgâhları eski stall modelleriyle kale kapısı yanında (avlu köşkleri eski stall'lara düştü). Tapınak/maden kanatları castle5 modelleri reddedildiği için kurulmuyor; kale sınırlarını büyütme yeni model işi olurdu, eski model kararıyla yapılmadı.

  Line 12: - [x] **Eski modeller:** sandıklar hariç bütün yeni structure GLB'leri oyundan alındı: `assets/props/v2/` HEAD sürümlerine döndü (castle2/camp4 ana parçaları/eski stall'lar/`_idle` katmanları), HEAD'de olmayan 84 yeni GLB `work/rejected_models_2026-12-10/props_v2/` altına "başarısız aday" olarak taşındı (+README). Silinmiş eski `assets/props/` modelleri HEAD'den geri yüklendi. Kod yedekleri: kale castle5/castle4 yoksa castle2; kamp parçaları eski camp4 eşlemesi (`camp_dressing.gd` OLD_FALLBACK); avlu tezgâhları eski stall'lar; seraph standardı yoksa konmaz. `deco_*` optimize yeniden dışa aktarımları korundu (aynı eski modeller). Sandıklar aynen kaldı.

  Line 13: - [x] **Kullanıcı (10 Ara): "en eski modellere dönülmüş, o kadar eskiye değil bir öncekine dönecekti; senin son yaptığını geri alacaktık"** → `assets/props` (sandıklar hariç) 9 Ara 22:41 ağacına (`work/merchants_v4/repo_base`, Claude'un referans çizimlerinden önce: 8 Ara onaylı castle5 + biyom varyantları, avlu parçaları, camp4 varyantları + `_ruin`, eski meslek tezgâhları, hareketli parçalar) eşitlendi: 99 dosya geri, HEAD'den getirilmiş 20 eski dosya `work/rejected_models_2026-12-10/head_restored/` altına; `structures_meta.json` da o anki hâli. Tek istisna: kullanıcının onayladığı referans tapınak ("güzel oldu", kâseler boş, alev parçası yok). Geri alınan son iş: ref_court/ref_world/ref_stalls/ref_camp + castle5_v3/biomes_v2. Kod yedekleri koşullu olduğundan model varken asıl yollar çalışır. Çekim: menü arka planında castle5_canyon.

  Line 15: - [x] **Ekran ortası paneller tek:** structure kararları birbirini kapatır (tek karar durumu, vardı); sandık/paket paneli açıkken Esc ile kapanmıyor (yalnız kendi Tut/Vazgeç akışı çözer) ve structure kararı sandık arkasında bekleyip sandık çözülünce açılıyor (`structures.gd` `_deferred_decision` + `flush_deferred`, `pack_stage.gd` kapanış kancası). İkinci sandık zaten backend'de açılamaz (pending escrow tek).

  Line 21:   - [x] Altyapı: `tools/oc_cage.sh` (bwrap + `--standalone`), `tools/struct_review_shots.gd` (modül başına oyun içi iki köşe görünüm), `tools/glb_vox.py` (kurulu GLB ↔ voksel; yüz renkleri korunur, gidip-dönüş oyunda birebir; kaynak .vox'u kayıp yapılar için şart), `tools/voxedit.py` (kutu/oy/boya/taşı, bileşenler = havada duran parça tespiti, koordinatlı önizleme), `tools/struct_review.py` (4 alan × 3 model = 12 eleştiri/modül, birleştirme yalnız ≥2 eleştirmenin ortak gördüğü sorunları alır), `tools/struct_apply.py` (Muse Ember düzenler; %30'dan fazla değişen reddedilir).

  Line 22:   - [~] 4 alan × 3 model düzeniyle 63 inceleme yazıldı, sonra opencode'un ortak bedava kotası doldu (Nemotron/Hy4/Subq/DeepSeek/Seaglass "Free usage limit"); yalnız opencode-go Muse Ember + Subq Savant açık. Kullanıcı: "bu iki model direkt yapsın, her modül için 2 genel inceleme olsun" → `struct_review.py general` (tek istemde körlemesine tahmin + anlaşılırlık/anlatım/tutarlılık/kalite), 41 modül × 2 arka planda; birleştirme adımı yok, Muse Ember iki incelemeyi okuyup yalnız ortak ya da önizlemede doğrulanan sorunları uygular. Maden Muse Ember (opencode-go) ile sıfırdan yapılıyor (ilk taslak: çerçeveli ağız, kristal/altın vagonu, kaya kütlesi, mavi çatılı vinç).

  Line 34:     - Tüccar tezgâhları: arka yüze tezgâh renginde asılı tabela (rün / kule / mücevher / zar); rün malları koyu taş; mimarın mavi tepsisi çizimli plan; kopuk tente basamakları birleşti; tabela braketi; çimdeki kırıntılar silindi. Kale tezgâhı: pencere ahşap pervazı, mallar (mavi kumaş, sandık, altın), üç duvara mavi-altın sancak.

  Line 43: - [ ] Kabul: tam test takımı + Python + sandbox + import + layout; GPU çekimlerinde başlangıç eseri hover/Yenile, kale tüccarı (SATILDI yasağı), yuvarlak köşeler incelenecek.

  Line 47: - [x] **P1 Kullanıcı:** "Paketler şu anda nasıl, nadirlik dengesi?" → ölçüldü: ekonomi tersti (küçük 1,8–2,5×, mega 1,0–1,6× değer), kart garantisi zorlanmıyordu (büyükte %30 common, başta megada %100 alt nadirlik), derece nadirliğe yapışıktı. Kullanıcı: "common ile rare aynı paketten çıkmasın, karar zorlaşsın" → `merchants_v3.json packs.*.rarity_weights` (küçük common/uncommon, büyük uncommon/rare, mega rare/epic/legendary) + ayrı `grade_weights`; bandında açık gövde yoksa sandık satılmaz, şampiyon ödülü bir küçüğe iner. Ölçüm: değer küçük 1,28×, büyük 1,43×, mega 1,65× (orta oyun). Test: test_pack_bands (11), tüccar/paket 1338 yeşil.

  Line 48: - [x] **P3 Kullanıcı:** "Paketlerden eser paketleri de olacak, ayarla ve uygula; paket açılışını cilala, açılışı ve seçimi GIF olarak at" + "kule/rün paketi G5'e kadar; eser paketi normalden ucuz, nadirliğe göre ve seçenek sayısına göre artsın (biraz kumar)" → eser sandıkları (`artifact_packs`: küçük common, büyük rare, mega epic/legendary; 2–4 kart, fiyat = tek eser × 0,6/0,75/0,9; Eser Bekçisi getirir; eser yuvası doluysa satılmaz), altıgen kabartmalı Fabrika sandığı, `card_v8` eser yüzü, `merchants.confirm_pack` eser teslimi; kule/rün sandıkları G5'e kadar ve ağaç derece sınırını aşabilir; açılış cilası (yelpaze dağıtım + dönüş, kenardan açılan kart, süzülme, üstüne gelince kalkıp eğilme, seçili kart havada); GIF'ler `tools/pack_gif.gd` + `tools/pack_gif.py` ile çekilip gönderildi. Testler: test_pack_bands 13, tüccar/paket 1337.

  Line 49: - [x] **P4 Kullanıcı:** "'Tüm rünlerle uyumlu' yazısı ve ilk ikisinin baştan açık olması iyi değil; 9 sandık (kule/rün/eser × 3) 3D render; sandıklar birbirinin üst seviyesi gibi hissettirmiyor; kapak ve gövde hareketli 3D açılış; otomatik seçim olmasın, Tut biri seçilene kadar pasif; GIF olarak birkaç varyant" → etiket kalktı, bütün kartlar kapalı gelir (oyuncu açar, Boşluk hepsini), tıklama yalnız seçer + Tut düğmesi alır, ön seçim yok; `chests_v4.py` tek parametrik sandık (aile = biçim + renk, kademe = boy + süs: küçük sade, büyük köşe kaplaması/çerçeveli amblem, mega altın bant/taç/köşe taşı); render 56/72/128 (boyut farkı görünür), tüccar kartlarında 3D render; `ui/chest3d.gd` + paket ritüelinde menteşeli kapakla 3D açılış; 5 GIF varyantı gönderildi. Testler 1339 yeşil.

  Line 51: - [x] **P4 Kullanıcı (referanslar):** yapı/tileset istemleri `docs/research/reference_prompts/`; kullanıcının 5 referans sayfası `production/references/sheets/`, `tools/ref_crop.py` ile 53 parçaya kesildi; `tools/model_loop.py` referans modu (eleştirmen ref|şimdiki, 3 kodlayıcı paralel, 2 hakem REF|A|B, hakem gerekçeleri sonraki tura, ölçek kuralı: referansın boyu yanlış, oyunun ölçeği korunur); dünya yapıları + tezgâhlar döngüye eklendi (28 parça); `model_loop4` çalışıyor. Test verisi: zehir F035/F036 Aşındırma'ya güncellendi (crafting_v4 2154/2154).

… (174 more lines)
```
- GREP `{"limit": 30, "path": "game/ui/hudv3_parts.gd", "pattern": "func place_close|func set_close_visible|func close_button"}`

```
Found 3 matches
game/ui/hudv3_parts.gd:
  Line 359: static func close_button(on_close: Callable, tip_text := "") -> Button:

  Line 371: static func place_close(panel: Control, on_close: Callable, tip_text := "", top_offset := 8.0) -> Button:

  Line 405: static func set_close_visible(panel: Control, show: bool) -> void:
```
- READ `game/ui/hudv3_parts.gd` lines 355-414
- READ `game/scripts/meta/meta_rewards.gd` lines 120-249
- GREP `{"limit": 30, "path": "game", "pattern": "expected_rewards"}`

```
Found 16 matches
game/scripts/structures.gd:
  Line 90: func expected_rewards(kind: String, depth: int = 0) -> Dictionary:


game/docs/CODEMAP.md:
  Line 126:   API: data, curated_builds, scaled_value, progress, costs, reward_config, reward_pool, expected_rewards, feature_active, feature_enabled, is_seraph, setup, dispose, meta …


game/tests/test_structure_scale.gd:
  Line 57: 	t.check(is_equal_approx(c.expected_rewards("caravan").mana, 50.0 / (2.0 + w)) and is_equal_approx(c.expected_rewards("caravan").trap, 1.0 / (2.0 + w)), "weighted expectation subtracts trap mana without converting stones")

  Line 58: 	t.check(c.expected_rewards("stones").stones == 8.0, "selected runestone reward has deterministic public expected amount")

  Line 60: 	t.check(c.expected_rewards("stones_quote").stones == float(c._quote_stones(c.reward_config("stones_quote"))), "stones-quote expectation equals its shop value at the scaled tier")


game/tests/python/test_phase2_policy.py:
  Line 105:         self.assertIn('game.structures.expected_rewards(kind,depth)', function('_structure_evaluation'))


game/docs/gameplay_v2/STAGE_D1_TASK.md:
  Line 18:    - Hard-tested invariant: ordinary policies NEVER read `game.wave_plan()`, future director schedules, undiscovered camps/POIs, `expected_rewards()`, or unpaid pack options.


game/docs/gameplay_v2/PLAYER_POLICY_SPEC.md:
  Line 17: | `discovered_camps`: `{id, cell, road, archetype, attacks_left, status, seen_kinds}` (per 2026-12-02 §3.3!) | Undiscovered POI locations or hidden structure EVs (`expected_rewards`, `reward_pool`) |


game/docs/gameplay_v2/PLAYER_POLICY_AUDIT.md:
… (23 more lines)
```
- GREP `{"limit": 30, "path": "game/scripts/game.gd", "pattern": "func gate|func guide_gate"}`

```
Found 2 matches
game/scripts/game.gd:
  Line 916: func gate(action: String, details: Dictionary = {}) -> bool:

  Line 927: func guide_gate(action: String, details: Dictionary = {}, notify := true) -> bool:
```
- READ `game/scripts/game.gd` lines 913-952
- GREP `{"limit": 30, "path": "game/scripts", "pattern": "v3_ids"}`

```
Found 3 matches
game/scripts/enemy_camps.gd:
  Line 411: 					"v3_ids": preload("res://scripts/v3_artifacts.gd").roll(game, str(c.archetype), preload("res://scripts/v3_artifacts.gd").champion_offer_count(game))})


game/scripts/structures.gd:
  Line 447: 	if entry.has("v3_ids"):                         # run v3: the champion's 3-of choice, no reveal structures

  Line 448: 		ids = entry.v3_ids
```
- READ `game/scripts/enemy_camps.gd` lines 390-429
- GREP `{"limit": 50, "path": "game/scripts/bazaar_v3.gd", "pattern": "on_champion_killed|showcase|chest_kind|champion"}`

```
Found 30 matches
game/scripts/bazaar_v3.gd:
  Line 29: var _showcase: Array = []

  Line 34: var _showcase_serial := 0

  Line 57: func showcase() -> Array:

  Line 62: 	for entry in _showcase:

  Line 63: 		out.append(_showcase_view(entry))

  Line 67: func buy_showcase(i: int) -> Dictionary:

  Line 73: 	if i < 0 or i >= _showcase.size():

  Line 75: 	var entry: Dictionary = _showcase[i]

  Line 81: 	var price := _showcase_price(entry)

  Line 88: 	var opened := _open_v3_pack(item, "showcase", str(entry.id), price)

  Line 93: 	_after_tx("showcase_buy", {"id": str(entry.id), "size": str(entry.size), "price": price})

  Line 96: 		"pack": _showcase_view(entry),

  Line 494: func _showcase_view(entry: Dictionary) -> Dictionary:

  Line 507: 		"price": _showcase_price(entry),

… (31 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 1084-1133
- GREP `{"limit": 30, "path": "game/scripts", "pattern": "check_blob"}`

```
Found 14 matches
game/scripts/unlocks.gd:
  Line 348: static func check_blob(blob) -> String:


game/scripts/merchants.gd:
  Line 1183: static func check_blob(blob, inventory: Array) -> String:


game/scripts/structures.gd:
  Line 1614: static func check_blob(run: Variant, world: Variant) -> String:


game/scripts/artifacts.gd:
  Line 634: static func check_blob(blob: Variant, roads_v1 := false) -> bool:


game/scripts/save_system.gd:
  Line 75: 		"check_unlocks": preload("res://scripts/unlocks.gd").check_blob,

  Line 76: 		"check_artifacts": preload("res://scripts/artifacts.gd").check_blob,

  Line 77: 		"check_structures": preload("res://scripts/structures.gd").check_blob,

  Line 78: 		"check_campaign": preload("res://scripts/world/campaign.gd").check_blob,

  Line 79: 		"check_world": preload("res://scripts/world/world_runtime.gd").check_blob,

  Line 80: 		"check_merchants": preload("res://scripts/merchants.gd").check_blob,

… (13 more lines)
```
- GREP `{"limit": 40, "path": "game", "pattern": "save_game\\(|quick_save|quicksave|autosave\\(\\)"}`

```
Found 29 matches
game/ui/hud_pages.gd:
  Line 111: 	hud.save_btn = _key(T.t("save_game"), "secondary", 44, func(): hud.game.save_game())


game/tests/test_artifacts.gd:
  Line 194: 	t.check(g.save_game(path) and g.load_game(path), "actual artifact save file round-trip")


game/tests/player_smoke.gd:
  Line 150: 			check(s.game.save_game("res://tests/artifacts/player-smoke-native.json"), "real save at third wave")

  Line 170: 	check(s.game.save_game("res://tests/artifacts/player-smoke-final-native.json"), "real save after smoke")


game/tests/README.md:
  Line 101:   `save_game(path)` / `load_game(path)` paths point to `res://tests/fixtures/`.


game/tools/play_turn.gd:
  Line 159: 		var wrote: bool = player.game.save_game(output_dir.path_join("native-save.json"))


game/tests/test_crafting_v4.gd:
  Line 260: 	t.check(game.save_game(path), "writes a current save")


game/tests/ui/run_ui.gd:
  Line 589: 	g.save_game(path)

… (71 more lines)
```
- READ `game/scripts/game.gd` lines 3036-3085
- GREP `{"limit": 20, "path": "game", "pattern": "WM_CLOSE_REQUEST|auto_accept_quit"}`

```
No matches found
```
- READ `game/scripts/world/world_rules.gd` lines 1-60
- GREP `{"limit": 20, "path": "game/scripts/rune_store.gd", "pattern": "func free_armory_slots|func free_slots|func put_armory"}`

```
Found 3 matches
game/scripts/rune_store.gd:
  Line 82: func free_slots(source := -1) -> int:

  Line 111: func free_armory_slots(_kind: String = "") -> int:

  Line 121: func put_armory(item) -> bool:
```
- READ `game/scripts/rune_store.gd` lines 70-149
- GREP `{"limit": 30, "path": "game/ui/pack_stage.gd", "pattern": "visible ="}`

```
Found 8 matches
game/ui/pack_stage.gd:
  Line 59: 	visible = false

  Line 197: 	visible = true

  Line 219: 	_pack_art.visible = false

  Line 311: 	visible = true

  Line 777: 		keep_button.visible = not selected.is_empty()

  Line 780: 		keep_button.visible = true

  Line 784: 	keep_button.visible = keep_button.visible and revealed >= cards.size()

  Line 785: 	confirm.visible = revealed >= cards.size()
```
- READ `game/ui/pack_stage.gd` lines 166-225
- READ `game/ui/pack_stage.gd` lines 800-844
- GREP `{"limit": 100, "path": "game/scripts/locale/en.json", "pattern": "\"story_"}`

```
Found 44 matches
game/scripts/locale/en.json:
  Line 841:     "story_charge": "Discharge at {n} electric contacts on one enemy",

  Line 842:     "story_cold": "Freeze at {n} Cold stacks",

  Line 843:     "story_poison": "Poison reaches {n} stacks",

  Line 844:     "story_bleed": "Bleed reaches {n} intensity",

  Line 845:     "story_target_SpawnFragments": "Each fragment that reaches an enemy",

  Line 846:     "story_target_ChainTransfer": "Each Chain jump that lands",

  Line 847:     "story_target_Pierce": "Each additional enemy pierced",

  Line 848:     "story_target": "On each extra target:",

  Line 849:     "story_no_call": "Only {ability} is added from {rune}. Meteor Call is excluded.",

  Line 850:     "story_no_summon": "Only {ability} is added from {rune}. Its summon is excluded.",

  Line 851:     "story_locked": "{rune} unlocks {ability} at G{grade}.",

  Line 852:     "story_effect": "{source}: {effect}",

  Line 858:     "story_unpicked": "{ability} is selected. {excluded} is excluded.",

  Line 861:     "story_immediate": "Also on the triggering target: {effect}",

… (59 more lines)
```
- GREP `{"limit": 60, "path": "game/scripts/locale/en.json", "pattern": "\"intro_(name|merchant)_"}`

```
Found 18 matches
game/scripts/locale/en.json:
  Line 2715:     "intro_merchant_rune_trader_line": "Sells runes. Look for one that fits your towers.",

  Line 2716:     "intro_merchant_tower_architect_line": "Sells tower bodies. Look for one suited to the road you defend.",

  Line 2717:     "intro_merchant_relic_dealer_line": "Sells relics. Choose one that supports your build.",

  Line 2718:     "intro_merchant_gambler_line": "Sells a chance at a prize. Only roll if you can afford to lose.",

  Line 2719:     "intro_merchant_runesmith_line": "Sells runes. Look for a family that fits your towers.",

  Line 2720:     "intro_merchant_tower_smith_line": "Sells tower bodies. Browse for one that suits the road.",

  Line 2721:     "intro_merchant_charm_seller_line": "Sells single runes and packs. Look for one that fits your towers.",

  Line 2722:     "intro_merchant_pack_trader_line": "Sells packs. Check how many items you can keep.",

  Line 2723:     "intro_merchant_artifact_keeper_line": "Sells one relic. Pick one that fits your build before leaving.",

  Line 2769:     "intro_name_rune_trader": "Rune Trader",

  Line 2770:     "intro_name_tower_architect": "Tower Architect",

  Line 2771:     "intro_name_relic_dealer": "Relic Dealer",

  Line 2772:     "intro_name_gambler": "Gambler",

  Line 2773:     "intro_name_runesmith": "Runesmith",

… (7 more lines)
```
- GLOB `{"path": "game/assets/ui", "pattern": "structure_*.png"}`

```

```
- READ `game` entries 1-13
- GREP `{"limit": 80, "path": "game/scripts/bazaar_v3.gd", "pattern": "castle_runes|castle_towers|category|resident_capacity|price_scale|income_scale|exchange"}`

```
Found 56 matches
game/scripts/bazaar_v3.gd:
  Line 24: var _castle_runes: Array = []

  Line 25: var _castle_towers: Array = []

  Line 618: static func income_scale(map_index: int) -> float:

  Line 619: 	return 1.0 + float(config().price_scale_per_map) * maxi(0, map_index - 1)

  Line 633: func choose_category(category: String) -> bool:

  Line 634: 	if category not in rune_categories() or _state().has("castle_rune_category"):

  Line 636: 	_state()["castle_rune_category"] = category

  Line 637: 	_pick_castle_runes(category)

  Line 647: func castle_runes() -> Array:

  Line 651: 	return _castle_runes + _added_runes

  Line 654: func castle_towers() -> Array:

  Line 658: 	return _castle_towers.duplicate()

  Line 661: func _pick_castle_runes(category: String) -> void:

  Line 664: 	var rng := _rng(["castle_runes", category])

… (83 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 1024-1093
- READ `game/scripts/bazaar_v3.gd` lines 610-689
- GREP `{"limit": 15, "path": "game/scripts/bazaar_v3.gd", "pattern": "func _rng|_run_seed"}`

```
Found 4 matches
game/scripts/bazaar_v3.gd:
  Line 147: 	rng.seed = hash([_run_seed(), _map_index, _pack_serial, "bz3_pack", kind, size, str(item.get("role", "")), str(item.get("family", ""))])

  Line 518: func _run_seed() -> int:

  Line 925: func _rng(salt: Array) -> RandomNumberGenerator:

  Line 927: 	rng.seed = hash([_run_seed(), salt])
```
- GREP `{"limit": 30, "path": "game/data/merchants_v4.json", "pattern": "chest_weights|price_scale_per_map|tower_start|tower_limit|rune_limit|category_count|resident_capacity"}`

```
Found 7 matches
game/data/merchants_v4.json:
  Line 3:   "price_scale_per_map": 0.12,

  Line 6:     "rune_limit": 8,

  Line 7:     "category_count": 4,

  Line 8:     "tower_start": 4,

  Line 9:     "tower_limit": 8,

  Line 30:     "chest_weights": {

  Line 38:     "resident_capacity": 1,
```
- READ `game/data/merchants_v4.json` lines 1-60
- READ `game/ui/reward_fly.gd` lines 640-759
- GREP `{"limit": 30, "path": "game", "pattern": "open_event"}`

```
Found 5 matches
game/ui/hud_status.gd:
  Line 240: 		if g.get("events") != null and not g.events.pending().is_empty(): g.structures.open_event(str(g.events.pending()[0])))


game/tests/ui/capture_playtest_1209.gd:
  Line 117: 		game.structures.open_event("guild_offer")

  Line 128: 		game.structures.open_event("rune_master")


game/scripts/structures.gd:
  Line 306: func open_event(event_id: String) -> bool:


game/tests/v3_run_smoke.gd:
  Line 93: 		if s.game.structures.open_event(str(id)): await _decisions()
```
- GREP `{"limit": 20, "path": "game/scripts/events.gd", "pattern": "func panel_view|func view\\("}`

```
Found 2 matches
game/scripts/events.gd:
  Line 139: func view(event_id: String) -> Dictionary:

  Line 1406: func panel_view(event_id: String) -> Dictionary:
```
- READ `game/scripts/events.gd` lines 139-238
- READ `game/scripts/events.gd` lines 1406-1495
- READ `game/scripts/bazaar_v3.gd` lines 406-435
- GREP `{"limit": 60, "path": "game/scripts", "pattern": "\\.ledger|ledger\\("}`

```
Found 59 matches
game/scripts/v3_artifacts.gd:
  Line 565: 			cb.ledger.cc(int(ctx.tower), "stun", sd, str(o.get("uid", "")))

  Line 699: 				cb.ledger.cc(int(t.tid), "stun", sd, "v3.heavy_hammer")


game/scripts/minis.gd:
  Line 382: 		combat.ledger.cc(tower, "stun", d, uid)            # VN3 audit C4: the golem's hold is the tower's control

  Line 383: 		combat.ledger.cc(tower, "slow", 1.0, uid)

  Line 407: 					combat.ledger.cc(int(ctx.tower), "stun", qd, quake_uid)


game/scripts/summon_runtime.gd:
  Line 136: 				cb.ledger.cc(int(ctx.tower), "stun", admitted, str(summon.uid))


game/scripts/combat_statuses.gd:
  Line 46: 		cb.ledger.cc(int(ctx.tower), s, app_dur, str(o.get("uid", "")))

  Line 115: 				cb.ledger.cc(int(ctx.tower), "stun", sd, str(o.get("uid", "")))

  Line 158: 						cb.ledger.cc(int(ctx.tower), "stun", dsd, str(o.get("uid", "")))

  Line 519: 	cb.ledger.cc(int(ctx.tower), "freeze", dur, str(o.get("uid", "")))

  Line 1140: 					cb.ledger.cc(int(ward.tower), "stun", duration, str(ward.uid))

… (109 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 588-612
- READ `game/scripts/bazaar_v3.gd` lines 690-709
- GREP `{"limit": 30, "path": "game/scripts/game.gd", "pattern": "^var paused|paused =|func time_mult|_pause_owners"}`

```
Found 9 matches
game/scripts/game.gd:
  Line 161: var _pause_owners: Dictionary = {}

  Line 162: var paused: bool:

  Line 163: 	get: return _tool_freeze or not _pause_owners.is_empty()

  Line 887: func time_mult() -> float:

  Line 2925: 	if _pause_owners.is_empty():

  Line 2936: 	return _pause_owners.has("menu")

  Line 2942: 		_pause_owners[owner] = true

  Line 2944: 		_pause_owners.erase(owner)

  Line 3075: 	get_tree().paused = false
```
- READ `game/scripts/world/world_spread.gd` lines 110-189
- READ `game/scripts/world/world_spread.gd` lines 1-60
- READ `game/scripts/castle_court.gd` lines 1-259
- GREP `{"limit": 30, "path": "game/scripts/game.gd", "pattern": "_setup_court|func _setup_court"}`

```
Found 3 matches
game/scripts/game.gd:
  Line 413: 	_setup_court(loaded == null)

  Line 1654: 	_setup_court(true)

  Line 3472: func _setup_court(animate: bool) -> void:
```
- READ `game/scripts/game.gd` lines 3465-3494
- GREP `{"limit": 20, "path": "game/ui/structure_decision.gd", "pattern": "default_option"}`

```
No matches found
```
- GREP `{"limit": 20, "path": "game", "pattern": "default_option"}`

```
Found 4 matches
game/tools/econ_bot.gd:
  Line 201: 		var resolved: bool = game.structures.cancel() if view.get("cancel", false) else game.structures.choose(int(view.get("default_option", 0)))


game/tools/profile_bot.gd:
  Line 811: 		var choice: int=int(view.get("default_option",-1))

  Line 1049: 			var choice: int=int(view.get("default_option",0 if mode == "receipt" else -1))


game/scripts/structures.gd:
  Line 1298: 		out.default_option = game.artifacts.lowest_rarity_slot()
```
- READ `game/scripts/merchants.gd` lines 570-609
- GREP `{"limit": 40, "path": "game/scripts/bazaar_v3.gd", "pattern": "catalogue_line|catalogue_capacity|_flat\\(|mods\\."}`

```
Found 8 matches
game/scripts/bazaar_v3.gd:
  Line 449: 	if game != null and game.get("mods") != null and game.mods.any("shop_price"):

  Line 450: 		m *= float(game.mods.value("shop_price", 1.0))

  Line 605: 		extra += int(game.mods.flat("extra_merchant")) + int(game.mods.flat("travelling_merchants"))

  Line 694: 	var extra := maxi(0, _flat("resident_capacity"))

  Line 711: func _flat(stat: String) -> int:

  Line 712: 	return int(game.mods.flat(stat)) if game.get("mods") != null else 0

  Line 889: 			mult *= float(game.mods.value("trade_open_price", 1.0)) if game.get("mods") != null else 1.0

  Line 1096: 	for i in 1 + maxi(0, _flat("showcase_extra")):
```
- READ `game/tests/test_structures_qa.gd` lines 1-120
- GREP `{"limit": 10, "path": "game/tests/test_structures_qa.gd", "pattern": "func _test_curses|func _test_altar_tower|func _test_tribe_empty|func _test_modal_wave|func _test_guards|func _test_corrupt"}`

```
Found 6 matches
game/tests/test_structures_qa.gd:
  Line 157: func _test_altar_tower(t) -> void:

  Line 203: func _test_tribe_empty(t) -> void:

  Line 231: func _test_curses(t) -> void:

  Line 316: func _test_modal_wave(t) -> void:

  Line 344: func _test_corrupt(t) -> void:

  Line 390: func _test_guards(g, t) -> void:
```
- READ `game/tests/test_structures_qa.gd` lines 157-336
- GREP `{"limit": 20, "path": "game/scripts/events.gd", "pattern": "func can_open|func offer|func pending"}`

```
Found 3 matches
game/scripts/events.gd:
  Line 116: func offer(event_id: String) -> bool:

  Line 126: func pending() -> Array:

  Line 131: func can_open() -> bool:
```
- READ `game/scripts/events.gd` lines 110-139
- GREP `{"limit": 20, "path": "game/data/events_v1.json", "pattern": "castle_rune_category"}`

```
Found 6 matches
game/data/events_v1.json:
  Line 2549:     "castle_rune_category": {

  Line 2552:       "title_key": "ev3_ev_castle_rune_category_title",

  Line 2553:       "story_key": "ev3_ev_castle_rune_category_story",

  Line 2554:       "line_key": "ev3_ev_castle_rune_category_story",

  Line 2564:           "label_key": "ev3_ev_castle_rune_category_c0",

  Line 2575:           "label_key": "ev3_ev_castle_rune_category_c1",
```
- READ `game/data/events_v1.json` lines 2549-2588
- READ `game/scripts/game.gd` lines 1437-1466
- READ `game/scripts/world/world_runtime.gd` lines 95-214
- READ `game/scripts/world/world_runtime.gd` lines 1-95
- READ `game/scripts/world/road_net.gd` lines 120-239
- READ `game/scripts/world/road_net.gd` lines 369-407
- GREP `{"limit": 10, "path": "game/scripts/unlocks.gd", "pattern": "func artifacts_open|func rune_open|func filter\\(|func cap_rune|func rune_grade_cap|func body_grade_cap"}`

```
Found 6 matches
game/scripts/unlocks.gd:
  Line 181: func rune_open(family: String) -> bool:

  Line 227: func artifacts_open() -> bool:

  Line 232: func rune_grade_cap() -> int:

  Line 236: func body_grade_cap() -> int:

  Line 240: func cap_rune(grade: int) -> int:

  Line 279: func filter(kind: String, ids: Array, body_rarity_of: Callable = Callable()) -> Array:
```