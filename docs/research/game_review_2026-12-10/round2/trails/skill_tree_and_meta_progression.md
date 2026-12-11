# Trail: Skill tree and meta progression
session `ses_d9f9369b6ffe62cWx8dzWKx2SI`, about 21.2 M tokens read; no report was written.


**TEXT:**

I'll start by reading the required orientation documents, then dig into the meta/skill-tree code.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303
- READ `game/docs/CODEMAP.md` lines 304-617
- READ `game/scripts/meta/account.gd` lines 1-563
- READ `game/scripts/meta/progression.gd` lines 1-168
- READ `game/scripts/meta/tree_engine.gd` lines 1-478
- READ `game/scripts/meta/faith_tree.gd` lines 1-221
- READ `game/scripts/meta/build_mods.gd` lines 1-173
- READ `game/scripts/meta/slots.gd` lines 1-157
- READ `game/data/meta/progression_v1.json` lines 1-226
- READ `game/data/meta/meta_rules_v1.json` lines 1-303
- READ `game/data/meta/grace_v3.json` lines 1-80
- READ `game/data/meta/spec_v3.json` lines 1-80
- READ `game/data/meta/faith_tree_v1.json` lines 1-100
- GREP `{"path": "game/docs/DECISIONS.md", "pattern": "[İi]nanç|skill tree|Skill tree|Lütuf|Grace|level curve|Level curve|profil|Profil|faith", "limit": 120}`

```
Found 53 matches
game/docs/DECISIONS.md:
  Line 854:   tekrar kullanılır; `enemy.gd` yavaşlatma döngüsü dizi kurmaz. 12 dalgalık ortalama profil

  Line 859:   +%4,0. Bu yüzden 1/30 ve 1/20 (`profile_bot --dt`) çok tohumlu keşif içindir; kabul ve

  Line 863: - **Paralel profil koşusu.** `tools/profile_bot.py --jobs N` (≤ 4): yuva 1 ortak Godot kilidi,

  Line 1386:   her şey açık yüklenir. Lütuf Ağacı ilerleme ekonomisi tasarlanmadı.

  Line 1444: - **Merkezi önkoşul kuralı (20 Kas):** Lütuf önkoşulları tek kuralla değerlendirilir (`policy.channel`): geliştirmede

  Line 1450: - **Ana menü (20 Kas):** oyun `ui/meta_menu.tscn` ile açılır (Devam Et / Yeni Koşu / Hesap ve Profil / Çıkış); oyun

  Line 1453: - **Lütuf → kilitler (F4, 20 Kas):** yeni koşunun kilit anlık görüntüsü hesaptan kurulur (`Unlocks.from_account`:

  Line 1454:   `data/unlocks_v1.json` başlangıcı + sahip olunan her Lütuf düğümünün registry `effect_id`'si). Başlangıç: 4 aile,

  Line 1458:   (ana menü → Lütuf Ağacı); süren/kayıtlı koşu kendi anlık görüntüsünü korur. F4 öncesi anlık görüntüler ve eski

  Line 1466: - **Uzmanlık motoru (F6, 20 Kas):** `scripts/meta/spec_web.gd`. Profil = yemin + aktif düğümler (ekleme sırası) +

  Line 1470:   (`meta_rules_v1.json` → `spec.ready_effects`; F7 her etkiyi testi geçince ekler). Geçersiz profil `needs_review` olur,

  Line 1473: - **Hedefleme politikası (F7, 20 Kas; Lütuf DT15 → `unlock.flag:targeting_policies`):** kule başına önde / arkada /

  Line 1815: - **Uzmanlık Ağacı v2 (23 Kas 2026, kullanıcı: "skill tree anlaşılır, basit, gelişim hissi veren, yoğun olmayan; çoğu şey

  Line 1819:   Python `World.sync_artifact_effects`). Eski profiller: v1 kimlikleri düşer, puan iade, U00 köken. Lütuf ağacı değişmedi.

… (77 more lines)
```
- GLOB `{"path": "game/docs", "pattern": "**/*.md"}`

```
game/docs/tartisma.md
game/docs/PLAYER_GUIDE.md
game/docs/WORLD_FOG.md
game/docs/PLAN_BALANCE_V1.md
game/docs/VFX_VISUAL_GUIDE.md
game/docs/PERF.md
game/docs/VFX_TOOLCHAIN.md
game/docs/PACKS.md
game/docs/VFX_PERFORMANCE.md
game/docs/NAMES_PROPOSALS_gpt6luna.md
game/docs/VFX_IMPLEMENTATION_REPORT.md
game/docs/MECHANICS_V2.md
game/docs/VFX_COVERAGE_MATRIX.md
game/docs/ECONOMY_STACKING.md
game/docs/VFX_ARCHITECTURE.md
game/docs/DECISIONS.md
game/docs/UI_RULES.md
game/docs/CRAFTING_V3.md
game/docs/UI_REVIEW.md
game/docs/CODE_REVIEW_2026-11-01.md
game/docs/UI_OVERHAUL.md
game/docs/CODEMAP.md
game/docs/TOWERS_AND_PASSIVES.md
game/docs/SANDBOX.md
game/docs/RuneCraft_Gameplay_Overhaul_v2.md
game/docs/RuneCraft_Gameplay_Overhaul_v1.md
game/docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md
game/docs/RUNE_VNEXT_DEV_MODE_GUIDE.md
game/docs/RUNE_MECHANICS.md
game/docs/RUNES_REPORT.md
… (72 more lines)
```
- READ `game/docs/DECISIONS.md` lines 1805-1924
- READ `game/docs/DECISIONS.md` lines 2190-2349
- READ `game/docs/DECISIONS.md` lines 2860-2969
- READ `game/docs/DECISIONS.md` lines 2970-3099
- READ `game/docs/design/run_v3/TREE.md` lines 1-177
- GLOB `{"path": "game/docs/design", "pattern": "**/*.md"}`

```
game/docs/design/wind_rune.md
game/docs/design/vfx_pack_map.md
game/docs/design/skill_trees_v3_nodes.md
game/docs/design/skill_tree_v2.md
game/docs/design/TUTORIAL_V1.md
game/docs/design/TOWER_BODY_STYLE.md
game/docs/design/STRUCTURE_DIRECTION.md
game/docs/design/SKILL_TREE_V4.md
game/docs/design/RUN_V3_MASTER_PLAN.md
game/docs/design/REWORK_PLAN_2026-12-06.md
game/docs/design/MERCHANTS_V4.md
game/docs/design/MERCHANTS_V2.md
game/docs/design/LOOT_FEEL_V1.md
game/docs/design/KENNEY_REMAKE_MAP.md
game/docs/design/ENEMIES_V3.md
game/docs/design/CURSES_V1.md
game/docs/design/vn3/VN3_PLAN.md
game/docs/design/vn3/VN3_BACKLOG.md
game/docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md
game/docs/design/vn3/RuneCraft_Kule_Govdeleri_Kodeksi_V2.md
game/docs/design/vfx/VFX_V3_3D.md
game/docs/design/vfx/VFX_PER_ABILITY_V1.md
game/docs/design/vfx/GATEKEEPER_BLEND_PLAN.md
game/docs/design/vfx/reports/VFX_V3_PHASE_C_NEON.md
game/docs/design/vfx/reports/VFX_V3_PHASE_B_NEON.md
game/docs/design/vfx/reports/VFX_V3_PHASE_A_NEON.md
game/docs/design/vfx/reports/ENEMY_VFX_C2.md
game/docs/design/supporter/SUPPORTER_V1.md
game/docs/design/supporter/SUPPORTER_MATRIX.md
game/docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md
… (13 more lines)
```
- READ `game/scripts/run_v3.gd` lines 1-422
- READ `game/scripts/meta/tree_text.gd` lines 1-151
- READ `game/ui/faith_tree_view.gd` lines 1-557
- GREP `{"path": "game", "pattern": "faith_tree|FaithTree|faith_store|mechanic_rights|Progression\\.|progression\\.gd|begin_run|settle\\(|take_level_notice|run_build\\(", "include": "*.gd", "limit": 150}`

```
Found 150 matches
game/scripts/v3_artifacts.gd:
  Line 709: 	var FT = load("res://scripts/meta/faith_tree.gd")


game/scripts/unlocks.gd:
  Line 111: 	var ids: Array = STree.run_build(account, p) if not p.is_empty() else [STree.root("spec")]


game/tests/test_castle_court.gd:
  Line 6: const FT := preload("res://scripts/meta/faith_tree.gd")


game/tools/lookdev.gd:
  Line 125: 				await Scenes.settle(self)

  Line 145: 				await Scenes.settle(self)


game/tools/court_shot.gd:
  Line 6: const FT = preload("res://scripts/meta/faith_tree.gd")

  Line 40: 	var f: Dictionary = RunV3.faith_store(acc)


game/ui/run_end.gd:
  Line 344: 	var f: Dictionary = RunV3.faith_store(game.account)

  Line 352: 	row.add_child(S.label(T.t("ft_rights", {"n": RunV3.mechanic_rights(game.account)}), 18, RU.INK))

… (356 more lines)
```
- READ `game/scripts/game.gd` lines 330-449
- READ `game/scripts/game.gd` lines 2090-2199
- GREP `{"include": "*.gd", "limit": 60, "path": "game", "pattern": "earn_faith|faith_of\\(|rights_used|faith_level"}`

```
Found 36 matches
game/tools/court_shot.gd:
  Line 39: 	RunV3.earn_faith(acc, 20000.0)


game/scripts/run_v3.gd:
  Line 119: static func faith_level(total: float) -> int:

  Line 255: ## Account faith store: {"faith": spendable, "total": earned ever, "rights_used": mechanics bought}.

  Line 260: 	if not d.v3.get("faith") is Dictionary: d.v3["faith"] = {"faith": 0.0, "total": 0.0, "rights_used": 0}

  Line 265: static func faith_of(kind: String, k: int, seal_mult: float = 1.0) -> float:

  Line 269: static func earn_faith(account, amount: float) -> void:

  Line 279: 	return 0 if f.is_empty() else maxi(0, faith_level(float(f.total)) - int(f.rights_used))


game/tools/faith_tree_shot.gd:
  Line 26: 	RunV3.earn_faith(acc, 900.0)


game/tools/meta_v3_shots.gd:
  Line 32: 	RunV3.earn_faith(acc, 2600.0)


game/scripts/enemy_camps.gd:
  Line 366: 		var fa := RunV3.faith_of(kind, game.v3_tier(), float(game.v3_state().get("seal_mult", 1.0)))

… (71 more lines)
```
- READ `game/scripts/unlocks.gd` lines 60-239
- READ `game/scripts/enemy_camps.gd` lines 340-389
- READ `game/ui/meta_menu.gd` lines 1000-1239
- READ `game/ui/meta_menu.gd` lines 1240-1421
- READ `game/ui/meta_menu.gd` lines 1-360
- READ `game/data/meta/faith_tree_v1.json` lines 100-799
- GREP `{"limit": 100, "path": "game/data/meta/faith_tree_v1.json", "pattern": "\"value\"|\"per_rank\"|\"stat\"|\"kind\"|\"type\"|\"start_open\"|\"ranks\"|\"mechanic_cost\"|\"cost\""}`

```
Found 100 matches
game/data/meta/faith_tree_v1.json:
  Line 18:    "kind": "root",

  Line 19:    "ranks": 1,

  Line 20:    "cost": 0,

  Line 28:     "type": "cap",

  Line 29:     "value": {

  Line 34:    "start_open": true,

  Line 42:    "kind": "small",

  Line 43:    "ranks": 5,

  Line 44:    "cost": [

  Line 60:      "stat": "v3_combine_fee",

  Line 61:      "kind": "inc",

  Line 62:      "per_rank": -0.04

  Line 66:    "start_open": false,

  Line 74:    "kind": "mechanic",

… (174 more lines)
```
- READ `game/data/meta/faith_tree_v1.json` lines 800-2799
- READ `game/data/meta/faith_tree_v1.json` lines 2800-4745
- GREP `{"limit": 80, "path": "game/data/run_v3.json", "pattern": "\"faith\"|max_new_mechanics|level_threshold|\"a\"|\"b\"|faith_growth"}`

```
Found 8 matches
game/data/run_v3.json:
  Line 70:     "faith_growth": 0.25

  Line 177:       "faith": 4

  Line 211:     "faith": {

  Line 301:   "faith": {

  Line 302:     "level_threshold": {

  Line 303:       "a": 100,

  Line 304:       "b": 10

  Line 319:     "max_new_mechanics_between_runs": 1
```
- READ `game/data/run_v3.json` lines 160-299
- READ `game/data/run_v3.json` lines 280-339
- GREP `{"include": "*.gd", "limit": 80, "path": "game", "pattern": "Slots\\.at|slots\\.gd|SAVE_PATH|AUTOSAVE|last_run"}`

```
Found 64 matches
game/scripts/save_system.gd:
  Line 193: const RUN_RECORD_PATH := "user://runecraft_last_run.json"

  Line 194: const AUTOSAVE_DIR := "user://autosave"

  Line 195: const Slots := preload("res://scripts/meta/slots.gd")

  Line 202: 	var dir := Slots.at(AUTOSAVE_DIR)

  Line 231: 	var dir := Slots.at(AUTOSAVE_DIR)

  Line 242: 		path = Slots.at(RUN_RECORD_PATH)


game/tools/vn3/early_craft_probe.gd:
  Line 49: func _last_rune_idx(rid: String) -> int:

  Line 69: 				game.socket(t, _last_rune_idx(fam))

  Line 95: 	var ok_check: Array = game.graft_check(ability, game.inventory[_last_rune_idx(donor_fam)])

  Line 97: 	if not game.craft_add(ability, _last_rune_idx(donor_fam)): return {"error": "craft_add"}


game/scripts/meta/slots.gd:
  Line 86: ## A `user://<file>` path of the selected slot. Legacy constants (game.SAVE_PATH, Account.DEFAULT_PATH, …) go through


game/scripts/meta/account.gd:
… (125 more lines)
```
- READ `game/scripts/save_system.gd` lines 185-274
- READ `game/ui/meta_keeper.gd` lines 1-126
- READ `game/ui/meta_trees_view.gd` lines 1-996
- GREP `{"limit": 40, "path": "game/scripts/game.gd", "pattern": "new_runs_v3|settle_run\\(|begin_run|last_settlement|active_run"}`

```
Found 7 matches
game/scripts/game.gd:
  Line 225: static var new_runs_v3 := not OS.get_cmdline_args().has("--script")

  Line 346: 	if loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3")):

  Line 408: 		preload("res://scripts/meta/progression.gd").begin_run(account, str(campaign.run.get("run_id", "")))   # ST3 tree lock

  Line 1126: 		settle_run("lost")

  Line 2127: var last_settlement: Dictionary = {}

  Line 2129: func settle_run(reason: String) -> Dictionary:

  Line 2138: 	last_settlement = r
```
- READ `game/ui/meta_menu.gd` lines 540-609
- READ `game/tests/test_faith_tree_v3.gd` lines 1-51
- READ `game/tests/test_faith_view.gd` lines 1-44
- READ `game/tests/test_profile_slots.gd` lines 1-55
- GLOB `{"path": "game/tests/python", "pattern": "*.py"}`

```
game/tests/python/test_wind.py
game/tests/python/test_water_rework.py
game/tests/python/test_vnext_sim.py
game/tests/python/test_vn3_odds.py
game/tests/python/test_vfx_status_atlas.py
game/tests/python/test_vfx_sheets.py
game/tests/python/test_vfx_kits.py
game/tests/python/test_vfx_clock_runtime.py
game/tests/python/test_vfx_cli_selection.py
game/tests/python/test_vfx_capture.py
game/tests/python/test_v4_geometry.py
game/tests/python/test_v3_stats.py
game/tests/python/test_unity_mesh_to_obj.py
game/tests/python/test_trees_v3.py
game/tests/python/test_summon_decay.py
game/tests/python/test_structure_value.py
game/tests/python/test_profile_bot.py
game/tests/python/test_profile15.py
game/tests/python/test_playtest_1209.py
game/tests/python/test_player_transport.py
game/tests/python/test_phase2_v2_scaling.py
game/tests/python/test_phase2_shield_events.py
game/tests/python/test_phase2_runner.py
game/tests/python/test_phase2_policy.py
game/tests/python/test_phase2_interactions.py
game/tests/python/test_phase2_craft.py
game/tests/python/test_phase2_counters.py
game/tests/python/test_phase2_counter_tools.py
game/tests/python/test_phase2_counter_deliveries.py
game/tests/python/test_phase2_control.py
… (35 more lines)
```
- READ `game/tests/python/test_trees_v3.py` lines 1-183
- GREP `{"include": "*.gd", "limit": 200, "path": "game/scripts", "pattern": "mods\\.(value|flat|has_entry|entry_params|values|any|has_flag)\\("}`

```
Found 33 matches
game/scripts/tower.gd:
  Line 673: 					var mp_mult: float = game.mods.value("v3_summon_period", 1.0, {"rune": "meteor"}) if game.get("mods") != null and game.mods.any("v3_summon_period") else 1.0

  Line 1132: 	var lp_mult: float = game.mods.value("v3_summon_period", 1.0, {"rune": "meteor"}) if kind == "meteor" and game.get("mods") != null and game.mods.any("v3_summon_period") else 1.0


game/scripts/structures.gd:
  Line 238: 		game.v3_state()["start_rerolls"] = 1 + (int(game.mods.flat("v3_start_artifact_rerolls")) if game.mods != null else 0)

  Line 346: 	var extra_c := int(game.mods.flat("v3_event_extra_choice")) if game.get("mods") != null and game.mods.any("v3_event_extra_choice") else 0


game/scripts/enemy.gd:
  Line 716: 	if p_parent != null and p_parent.get("mods") != null and p_parent.mods.any("v3_poison_acid_shred"):

  Line 717: 		per_stack = p_parent.mods.flat("v3_poison_acid_shred", {"status": "poison"})


game/scripts/bazaar_v3.gd:
  Line 449: 	if game != null and game.get("mods") != null and game.mods.any("shop_price"):

  Line 450: 		m *= float(game.mods.value("shop_price", 1.0))

  Line 605: 		extra += int(game.mods.flat("extra_merchant")) + int(game.mods.flat("travelling_merchants"))

  Line 712: 	return int(game.mods.flat(stat)) if game.get("mods") != null else 0

  Line 889: 			mult *= float(game.mods.value("trade_open_price", 1.0)) if game.get("mods") != null else 1.0

… (53 more lines)
```
- GREP `{"include": "*.gd", "limit": 250, "path": "game/scripts", "pattern": "\"v3_[a-z_]+\""}`

```
Found 223 matches
game/scripts/vfx.gd:
  Line 1405: 	elif f.kind in ["v3_wet_ground", "conductive_trail"]:

  Line 1714: 		"crater": "impact", "poison_trail": "poison", "v3_wet_ground": "water", "conductive_trail": "water"}.get(kind, "arcane")


game/scripts/v3_terrain.gd:
  Line 73: 		if bm != null and bm.any("v3_high_ground_range"):

  Line 74: 			bonus += bm.flat("v3_high_ground_range")

  Line 80: 	if game.has_method("v3_state") and game.campaign != null and game.campaign.run.get("v3") is Dictionary:

  Line 133: 		_wet_op = {"uid": "v3_water_tile", "op": "ApplyStatus", "params": {"status": "wet", "dur": WATER_WET_S, "pct": 0.0},


game/scripts/events.gd:
  Line 1451: 	var extra_c := int(game.mods.flat("v3_event_extra_choice")) if game != null and game.get("mods") != null and game.mods.any("v3_event_extra_choice") else 0

  Line 1453: 		var mm := RunV3.money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0

  Line 1457: 			"rarity": "common", "cost": "", "cost_lines": [], "v3_extra": true, "mana": bm, "stones": bs,


game/scripts/combat_geometry.gd:
  Line 218: 	if bm != null and bm.any("v3_rune_pierce_targets"):

  Line 219: 		max_n += int(bm.flat("v3_rune_pierce_targets", fctx))

… (463 more lines)
```
- GREP `{"include": "*.gd", "limit": 150, "path": "game/scripts", "pattern": "threshold_reduce|chain_bounces|body_targets|resident_capacity|showcase_extra|mana_income|support_potency|\"range\"|rune_power|attack_speed|field_radius|field_duration|dot_duration|dot_max_stacks|status_duration"}`

```
Found 93 matches
game/scripts/economy.gd:
  Line 198: 	if bm != null and bm.any("mana_income"):          # ST3 Mana Flow / Spring / Economy (before the per-second budget)

  Line 199: 		amount *= bm.value("mana_income", 1.0)

  Line 220: 	var shared := strongest * pow(total / strongest, float(game.spec.economy.mana_income.global_cap_exponent))


game/scripts/minis.gd:
  Line 522: 	return owner.attack_speed() if owner != null else 1.0


game/scripts/v3_artifacts.gd:
  Line 427: 		r *= bm.value("field_radius", 1.0, {"rune": "poison", "kind": "poison_trail"})

  Line 428: 		dur *= bm.value("field_duration", 1.0, {"rune": "poison", "kind": "poison_trail"})

  Line 600: 	var r: float = 0.6 * float(bm.value("field_radius", 1.0, {"rune": "water", "kind": "conductive_trail"}))

  Line 601: 	var dur: float = 3.0 * float(bm.value("field_duration", 1.0, {"rune": "water", "kind": "conductive_trail"}))


game/scripts/bodies.gd:
  Line 5: ## body's damage stat becomes `rune_mult` (data rune_power). Rules:

  Line 166: ## Multiplier on the rune's hit power for this body and grade (data rune_power; provisional, see DECISIONS).

  Line 171: 	var rp: Dictionary = data().get("rune_power", {})

… (197 more lines)
```
- READ `game/scripts/meta/spec_effects.gd` lines 1-104
- READ `game/scripts/meta/spec_combat.gd` lines 180-299
- GREP `{"include": "*.gd", "limit": 100, "path": "game", "pattern": "\\.flags|flags\\[|spec_fx\\.active|spec_fx\\.has"}`

```
Found 24 matches
game/scripts/unlocks.gd:
  Line 117: 		"grace_flags": (pay.flags as Dictionary).duplicate(true)}


game/scripts/merchants.gd:
  Line 647: 	return game.spec_fx != null and game.spec_fx.has("merchant.inspect") and traveling.has(id) and traveling[id].has("v2") \

  Line 726: 	if game.spec_fx == null or not game.spec_fx.has("merchant.offer_tag"):

  Line 782: 	var has_discount: bool = (game.spec_fx != null and game.spec_fx.has("merchant.price_memory")) or (game.mods != null and game.mods.any("shop_first_discount"))


game/scripts/world/terrain_draw_cache.gd:
  Line 137: 		if flags[group.cells[i]] & group.mode:

  Line 160: 		flags[ci] = 1

  Line 162: 			if not t._removed_small.has(chunk.cells[ci]): flags[ci] |= 2

  Line 163: 			if not t._removed_large.has(chunk.cells[ci]): flags[ci] |= 4

  Line 209: 				if flags[ci] & 1: mask &= masks[ci]


game/ui/hud_tower_card.gd:
  Line 389: 	if g.spec_fx != null and g.spec_fx.has("target.run_default"):


game/tests/test_meta_targeting.gd:
… (37 more lines)
```
- GREP `{"limit": 40, "path": "game/data/meta/faith_tree_v1.json", "pattern": "\"effect_flag\"|\"kind\": \"flag\""}`

```
Found 25 matches
game/data/meta/faith_tree_v1.json:
  Line 407:      "kind": "flag",

  Line 440:      "kind": "flag",

  Line 605:      "kind": "flag",

  Line 830:      "kind": "flag",

  Line 990:      "kind": "flag",

  Line 1521:      "kind": "flag",

  Line 1650:      "stat": "effect_flag",

  Line 1651:      "kind": "flag",

  Line 1842:      "kind": "flag",

  Line 1968:      "kind": "flag",

  Line 2001:      "kind": "flag",

  Line 2132:      "kind": "flag",

  Line 2165:      "kind": "flag",

  Line 2301:      "kind": "flag",

… (21 more lines)
```
- GREP `{"include": "*.gd", "limit": 80, "path": "game/scripts", "pattern": "poison\\.plague|\"poison\\.plague\""}`

```
Found 5 matches
game/scripts/combat_statuses.gd:
  Line 724: 	if s == "poison" and cb._fx("poison.plague"):

  Line 725: 		dmg *= cb._fxp("poison.plague", "tick_mult", 0.8)


game/scripts/meta/spec_combat.gd:
  Line 128: 	var plague := fx(cb, "poison.plague")

  Line 131: 	var n := int(fxp(cb, "poison.plague", "targets", 2)) if plague else 1

  Line 148: 			cb.count("poison.plague" if plague else "poison.contagious_end")
```
- READ `game/scripts/v3_artifacts.gd` lines 680-759
- GREP `{"limit": 20, "path": "game/scripts/combat.gd", "pattern": "func _fx|func _fxp"}`

```
Found 2 matches
game/scripts/combat.gd:
  Line 1623: func _fx(effect_id: String) -> bool:

  Line 1626: func _fxp(effect_id: String, key: String, default: float) -> float:
```
- READ `game/scripts/combat.gd` lines 1618-1633
- READ `game/rules/python/v3_mods.py` lines 1-234
- READ `game/tests/python/test_faith_tree.py` lines 1-312
- GREP `{"limit": 30, "path": "game/scripts/tower.gd", "pattern": "func _mod|func _tower_interval"}`

```
Found 2 matches
game/scripts/tower.gd:
  Line 484: func _mod(stat: String, base := 1.0) -> float:

  Line 613: func _tower_interval() -> float:
```
- READ `game/scripts/tower.gd` lines 280-319
- READ `game/scripts/tower.gd` lines 480-499
- READ `game/scripts/game.gd` lines 1405-1449
- GREP `{"include": "*.gd", "limit": 40, "path": "game/scripts", "pattern": "unlocked_event_groups|open_merchants|unlocked_map|map_elements"}`

```
Found 6 matches
game/scripts/bazaar_v3.gd:
  Line 947: 	var declared: Array = _state().get("open_merchants", [])

  Line 1210: 	var open: Array = _state().get("open_merchants", [])

  Line 1211: 	_state()["open_merchants"] = open.map(func(type): return LEGACY_TYPES.get(type, type))


game/scripts/game.gd:
  Line 400: 		v3_state()["unlocked_event_groups"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "event_group")

  Line 401: 		v3_state()["open_merchants"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "merchant")


game/scripts/events.gd:
  Line 1042: 	if group in v3.get("unlocked_event_groups", []):
```
- GREP `{"include": "*.gd", "limit": 40, "path": "game/scripts", "pattern": "elements_open|elemental_terrain|event_group"}`

```
Found 10 matches
game/scripts/game.gd:
  Line 400: 		v3_state()["unlocked_event_groups"] = preload("res://scripts/meta/faith_tree.gd").open_list(account, "event_group")

  Line 1426: 		"elements_open": open,


game/scripts/events.gd:
  Line 1042: 	if group in v3.get("unlocked_event_groups", []):

  Line 1049: 	if bool(u.flag("event_group_" + group, false)) or bool(u.feature("event_group_" + group)):

  Line 1051: 	var flag_groups: Variant = u.flag("event_groups", [])


game/scripts/world/strip_gen.gd:
  Line 283: 	# 9. Map elements (1..2 on normal, 1 on boss; never on road; reachable for building; unique types; only from elements_open; omitted under `no_terrain` seal).

  Line 1336: 	if v3_req.has("elements_open") and v3_req.elements_open is Array:

  Line 1338: 		for item in v3_req.elements_open:


game/scripts/meta/faith_tree.gd:
  Line 178: 			"map_element", "event_group":

  Line 183: ## Open map elements / event groups / merchants from the tree (type = "map_element" | "event_group" | "merchant").
```
- GREP `{"limit": 30, "path": "game/data/map_v3.json", "pattern": "\"types\"|rune_spring|mana_crystal|old_foundation|rock_ridge|\"gate\"|current_stone|ash_ground|elemental_terrain"}`

```
Found 14 matches
game/data/map_v3.json:
  Line 95:     "types": {

  Line 96:       "rune_spring": {

  Line 102:         "model": "v3_rune_spring"

  Line 104:       "mana_crystal": {

  Line 110:         "model": "v3_mana_crystal"

  Line 112:       "old_foundation": {

  Line 119:           "v3_old_foundation_a",

  Line 120:           "v3_old_foundation_b",

  Line 121:           "v3_old_foundation_c"

  Line 124:       "rock_ridge": {

  Line 130:         "model": "v3_rock_ridge"

  Line 132:       "gate": {

  Line 141:       "current_stone": {

  Line 148:         "model": "v3_current_stone"
```
- GREP `{"include": "*.gd", "limit": 40, "path": "game", "pattern": "settle_run\\(|settle_saved_blob\\("}`

```
Found 15 matches
game/tools/strategy_telemetry.gd:
  Line 571: 		settlement = g.settle_run("abandoned")


game/scripts/game.gd:
  Line 1126: 		settle_run("lost")

  Line 2129: func settle_run(reason: String) -> Dictionary:


game/scripts/meta/progression.gd:
  Line 146: static func settle_saved_blob(account, blob, reason: String) -> Dictionary:


game/ui/meta_trees_view.gd:
  Line 452: 		Prog.settle_saved_blob(account, d, "abandoned")


game/ui/meta_menu.gd:
  Line 568: 			preload("res://scripts/meta/progression.gd").settle_saved_blob(account, old, "replaced")


game/tests/test_progression_sim.gd:
  Line 56: 	var settled: Dictionary = g.settle_run("lost")


game/tests/test_tutorial_v1.gd:
  Line 87: 	s.check(g.settle_run("lost").is_empty(), "settlement bypasses tutorial")

… (15 more lines)
```
- READ `game/scripts/game.gd` lines 1090-1169
- GREP `{"include": "*.gd", "limit": 80, "path": "game/scripts", "pattern": "victory|campaign_complete|campaign_finished|run_complete|map_completed|all_maps|last_map"}`

```
Found 9 matches
game/scripts/enemy_camps.gd:
  Line 81: ## it took from `buildable`; reserve and victory logic have no model dependency.


game/scripts/structures.gd:
  Line 1311: 		# victory banner, face-down cards revealed by player selection, the effect on the card; Take or Skip.


game/scripts/world/campaign.gd:
  Line 85: 	# v1-v7 saves retain every item/currency on their existing map; only a future victory clears it.


game/scripts/game.gd:
  Line 1318: 		if meta != null: meta.on_map_completed()

  Line 1330: ## A short victory beat, then release the old map before allocating the next one.

  Line 1332: 	if meta != null: meta.on_map_completed()

  Line 1365: 	# One CPU worker computes pure map data while the main thread keeps the victory HUD responsive.

  Line 1588: ## of what it cost (data/run_v3.json economy.salvage), plus the map-victory bonus. The dissolve animation is view only.


game/scripts/meta/meta_rewards.gd:
  Line 220: func on_map_completed() -> void:
```
- READ `game/scripts/game.gd` lines 1290-1369
- GREP `{"include": "*.gd", "limit": 40, "path": "game", "pattern": "RunEnd|run_end\\.gd|show_end"}`

```
Found 15 matches
game/tools/ui_baseline/capture.gd:
  Line 826: 	await shot("run_end", "defeat", hud.run_end, ["ui/run_end.gd", "ui/hud.gd"])

  Line 829: 	hud.run_end.show_end(true)

  Line 830: 	await shot("run_end", "victory_overlay_helper", hud.run_end, ["ui/run_end.gd"])


game/scripts/game.gd:
  Line 1312: 		if hud != null: hud.run_end.show_end(true)

  Line 1319: 		if hud != null and hud.get("run_end") != null: hud.run_end.show_end(true)


game/tools/ui_text_audit.gd:
  Line 19: const MODAL_NAMES := ["MenuModal", "PackStage", "StructureDecision", "RuneInspector", "CraftExpanded", "TowerDetails", "DamageReport", "RunEnd", "IntroCard"]


game/tools/ui_boundary_audit.gd:
  Line 22: 	"GraceDetailPanel", "SpecCanvasFrame", "RunEndPanel", "MenuModal", "DetailsCard",

  Line 101: 			"GraceDetailPanel", "SpecCanvasFrame", "RunEndPanel", "Runes8x3", "TowerCells",


game/tests/test_meta_run_end.gd:
  Line 47: 	var end_source := FileAccess.get_file_as_string("res://ui/run_end.gd")


game/ui/hud.gd:
… (13 more lines)
```
- READ `game/ui/run_end.gd` lines 1-120
- READ `game/ui/run_end.gd` lines 300-353
- READ `game/ui/run_end.gd` lines 240-319
- GREP `{"limit": 10, "path": "game/scripts/game.gd", "pattern": "func end_run"}`

```
Found 1 matches
game/scripts/game.gd:
  Line 3047: func end_run(kind: String) -> void:
```
- READ `game/scripts/game.gd` lines 2985-3044
- READ `game/scripts/game.gd` lines 3044-3103
- GREP `{"include": "*.gd", "limit": 40, "path": "game", "pattern": "run_won|\"run_won\"|victory"}`

```
Found 31 matches
game/tools/craft_value_ab.gd:
  Line 6: 	# instead of rebuilding a new map after its native victory. Combat is native.


game/scripts/structures.gd:
  Line 1311: 		# victory banner, face-down cards revealed by player selection, the effect on the card; Take or Skip.


game/tools/ui_baseline/capture.gd:
  Line 830: 	await shot("run_end", "victory_overlay_helper", hud.run_end, ["ui/run_end.gd"])

  Line 832: 	# The normal game's victory route is a toast and staged transition.

  Line 837: 	await shot("map_transition", "victory_beat", hud.root, ["scripts/game.gd", "ui/hud.gd"], 12)


game/tools/strategy_telemetry.gd:
  Line 437: 		# Resolve any camp victory modals queued at wave end


game/tools/strategy_bot.gd:
  Line 164: 		# Resolve any camp victory modals queued at wave end


game/scripts/game.gd:
  Line 1316: 		wave_state = "run_won"                         # run v3: the sixth map ends the run (K24)

  Line 1330: ## A short victory beat, then release the old map before allocating the next one.

… (61 more lines)
```
- GREP `{"include": "*.gd", "limit": 40, "path": "game/scripts", "pattern": "active_run"}`

```
Found 13 matches
game/scripts/meta/tree_engine.gd:
  Line 228: 	return "st3_err_run_active" if Progression.active_run(account) != "" else ""


game/scripts/meta/progression.gd:
  Line 118: 	if account.data.get("active_run", {}).get("run_id", "") == run_id and bool(rec.final):

  Line 119: 		account.data.active_run = {}

  Line 132: 	var cur: Dictionary = account.data.get("active_run", {}) if account.data.get("active_run") is Dictionary else {}

  Line 135: 	account.data["active_run"] = {"run_id": run_id, "t": Time.get_unix_time_from_system()}

  Line 139: static func active_run(account) -> String:

  Line 140: 	var cur = account.data.get("active_run", {})

  Line 154: 	if active_run(account) == rid:

  Line 155: 		account.data.active_run = {}


game/scripts/meta/faith_tree.gd:
  Line 94: ## A run is in progress (account.active_run, set at run start, cleared when the run is settled / abandoned).

  Line 96: 	return account != null and account.get("data") is Dictionary and preload("res://scripts/meta/progression.gd").active_run(account) != ""


game/scripts/meta/account.gd:
… (3 more lines)
```
- GREP `{"include": "*.gd", "limit": 60, "path": "game", "pattern": "spec_capacity|buy_spec_capacity|spec_budget|points_cap"}`

```
Found 27 matches
game/ui/meta_trees_view.gd:
  Line 217: 	_hrp_lbl.text = T.t("st3_hrp_budget", {"a": STree.spec_used(ids), "b": STree.spec_budget(account), "earned": account.earned()})


game/tools/strategy_telemetry.gd:
  Line 583: 		"specialization_points_earned": int(account_after.spec_budget) - int(account_before.spec_budget),


game/ui/meta_menu.gd:
  Line 784: 	gr_info.add_child(S.label("%d / %d" % [STree.spec_used(ids_sel), STree.spec_budget(account)], 26, RU.INK, "bold"))

  Line 879: 	var cap_pts: int = STree.spec_budget(account)


game/tools/progression/account_plan.gd:
  Line 120: 		"hrp_earned": account.earned(), "spec_budget": Trees.spec_budget(account),


game/scripts/meta/tree_engine.gd:
  Line 9: ## Specialization (Uzmanlık, up): HRP allocation (budget = min(HRP earned, spec.points_cap)). State = the profile's

  Line 215: static func spec_budget(account) -> int:

  Line 216: 	return mini(account.earned(), int(rules().spec.points_cap))

  Line 263: 		"excluded_tags": excluded, "allowed_runes": allowed, "used": spec_used(ids), "budget": spec_budget(account),


game/tests/test_progression_sim.gd:
… (41 more lines)
```
- GREP `{"limit": 20, "path": "game/scripts/game.gd", "pattern": "new_runs_meta_rewards|new_runs_v3"}`

```
Found 4 matches
game/scripts/game.gd:
  Line 203: static var new_runs_meta_rewards := true

  Line 225: static var new_runs_v3 := not OS.get_cmdline_args().has("--script")

  Line 346: 	if loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3")):

  Line 415: 	meta = MetaRewards.new(self, account) if new_runs_meta_rewards and not training else null
```
- READ `game/scripts/meta/meta_rewards.gd` lines 1-120
- GREP `{"limit": 20, "path": "game/scripts/locale/en.json", "pattern": "\"ft_(POISON_N1|FIRE_K1|ROOT|EV_M2|TW_SPEC_M1)_desc\""}`

```
Found 5 matches
game/scripts/locale/en.json:
  Line 3533:     "ft_ROOT_desc": "Runes combine up to G3, graft depth 1. The tree's root: everything grows from here.",

  Line 3543:     "ft_FIRE_K1_desc": "Burn tick damage +6⁠%.",

  Line 3584:     "ft_POISON_N1_desc": "A poisoned enemy that dies passes its Poison stacks to 2 nearby enemies.",

  Line 3656:     "ft_TW_SPEC_M1_desc": "Unlocks the Marker tower: it appears at the stall and merchants.",

  Line 3674:     "ft_EV_M2_desc": "Temple letters start to arrive.",
```
- GREP `{"limit": 20, "path": "game/scripts/locale/tr.json", "pattern": "\"ft_(POISON_N1|FIRE_K1|ROOT|EV_M2|TW_SPEC_M1)_desc\""}`

```
Found 5 matches
game/scripts/locale/tr.json:
  Line 3533:     "ft_ROOT_desc": "Rünler G3'e kadar birleşir, aşı derinliği 1 kat. Ağacın kökü: her şey buradan büyür.",

  Line 3543:     "ft_FIRE_K1_desc": "Yanma tikinin hasarı +⁠%⁠6.",

  Line 3584:     "ft_POISON_N1_desc": "Zehirli düşman ölünce Zehir yığınları yakındaki 2 düşmana geçer.",

  Line 3656:     "ft_TW_SPEC_M1_desc": "İşaretçi kulesi açılır: tezgâhta ve tüccarlarda çıkar.",

  Line 3674:     "ft_EV_M2_desc": "Tapınak mektupları gelmeye başlar.",
```
- READ `game/scripts/crit.gd` lines 1-112
- GLOB `{"path": "game/tools", "pattern": "**/faith_tree*"}`

```
game/tools/faith_tree_shot.gd
game/tools/faith_tree_build.py
game/tools/faith_tree_text_v3.py
```
- GLOB `{"path": "game/tools", "pattern": "**/tree_layout_check.py"}`

```
game/tools/tree_layout_check.py
```
- READ `game/tools/faith_tree_text_v3.py` lines 1-120
- GREP `{"limit": 80, "path": "game/tools/tree_layout_check.py", "pattern": "cost|ranks|effects|start_open|keystone|reachable|edge"}`

```
Found 71 matches
game/tools/tree_layout_check.py:
  Line 2: """Planarity, overlap, connectivity, region, keystone and cost checker for Run v3 Faith Tree.

  Line 9:   - Node-disc overlaps (radius 22) and non-incident edges passing through a node disc.

  Line 10:   - Label-box overlaps (120 x 18 under each node): label-label, label-disc, label-non-incident-edge.

  Line 11:   - Disconnected nodes (every node must be reachable from the centre root).

  Line 13:   - At most one keystone per family arm.

  Line 14:   - Costs matching BALANCE.md §7 (small ranks [25,35,45,55,65][:ranks], notable 150, keystone 250, mechanic 300, root 0).

  Line 36:     "keystone": 250,

  Line 231: def node_total_cost(node: dict[str, Any]) -> int:

  Line 232:     c = node.get("cost", 0)

  Line 246:         "edge_crossings": [],

  Line 251:         "keystones": [],

  Line 252:         "costs": [],

  Line 278:     # Build undirected edge list and adjacency

  Line 279:     edges: list[tuple[str, str]] = []

… (113 more lines)
```
- READ `game/tools/faith_tree_text_v3.py` lines 120-268
- GREP `{"limit": 300, "path": "game/data/meta/grace_v3.json", "pattern": "\"stat\":"}`

```
Found 83 matches
game/data/meta/grace_v3.json:
  Line 77:      "stat": "unlock",

  Line 128:      "stat": "unlock",

  Line 179:      "stat": "unlock",

  Line 230:      "stat": "unlock",

  Line 281:      "stat": "unlock",

  Line 320:      "stat": "unlock",

  Line 359:      "stat": "unlock",

  Line 398:      "stat": "unlock",

  Line 437:      "stat": "unlock",

  Line 476:      "stat": "unlock",

  Line 515:      "stat": "unlock",

  Line 554:      "stat": "unlock",

  Line 593:      "stat": "unlock",

  Line 632:      "stat": "unlock",

… (137 more lines)
```
- GREP `{"include": "*.gd", "limit": 120, "path": "game/scripts", "pattern": "shop_quality|artifact_common_weight|artifact_luck|artifact_power|support_radius|shop_rerolls|shop_offer_lock|shop_first_discount|chain_range|crit_dot|crit_status|graft_crit|tower_limit"}`

```
Found 31 matches
game/scripts/bazaar_v3.gd:
  Line 1044: 	var expected := mini(int(config().castle.tower_limit), int(config().castle.tower_start) + _map_index - 1)

  Line 1209: 		_castle_towers = bodies.slice(0, int(config().castle.tower_limit))


game/scripts/crit.gd:
  Line 11: ##   never use the snapshot unless the build has `graft_crit` (Specialization "Total Crit"); they still never roll.

  Line 72: ## Is `op` allowed to use the attack's snapshot? (native always; graft only with graft_crit)

  Line 78: 	return mods != null and mods.has_flag("graft_crit")

  Line 99: 	var extra: float = mods.flat("crit_dot") if mods != null else 0.0

  Line 110: 	var inc: float = mods.value("crit_status", 1.0) if mods != null else 1.0


game/scripts/artifacts.gd:
  Line 218: 	var luck_v: float = rarity_luck + (bm.flat("artifact_luck") if bm != null else 0.0)      # ST3 Lucky Dig / Select Archive

  Line 225: 	if bm != null and bm.any("artifact_common_weight") and out.has("common") and tiers.size() > 1:

  Line 226: 		out.common = float(out.common) * bm.value("artifact_common_weight", 1.0)      # ST3 Select Archive


game/scripts/tower.gd:
  Line 292: 		return SupportData.reach(body_id) + (float(bm.flat("support_radius")) if bm != null and bm.any("support_radius") else 0.0)

… (57 more lines)
```
- GREP `{"limit": 40, "path": "game/data/meta/spec_v3.json", "pattern": "\"stat\": \"(graft_crit|crit_dot|crit_status|tower_limit|shop_quality|artifact_common_weight)\""}`

```
Found 7 matches
game/data/meta/spec_v3.json:
  Line 1447:      "stat": "crit_dot",

  Line 1483:      "stat": "crit_status",

  Line 1520:      "stat": "graft_crit",

  Line 1952:      "stat": "tower_limit",

  Line 2782:      "stat": "shop_quality",

  Line 2821:      "stat": "shop_quality",

  Line 3112:      "stat": "artifact_common_weight",
```
- READ `game/data/meta/spec_v3.json` lines 1435-1474
- READ `game/data/meta/spec_v3.json` lines 1510-1534
- GREP `{"limit": 40, "path": "game/ui/settings_view.gd", "pattern": "reset_profile|reset|Reset"}`

```
Found 20 matches
game/ui/settings_view.gd:
  Line 54: var extra := {}                  # optional: dev_mode (bool show), dev_btn (Callable, label), tutorial (bool), reset_profile (Callable)

  Line 72: 	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

  Line 77: 	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

  Line 125: 	var reset := Parts.button(T.t("set_defaults"), "secondary", Vector2(RAIL_W, 44))

  Line 126: 	reset.name = "SettingsDefaults"

  Line 127: 	reset.pressed.connect(_restore_tab)

  Line 128: 	foot.add_child(reset)

  Line 204: 			_put("keys", Keybinds.reset())

  Line 287: 	if context == "menu" and extra.has("reset_profile"):

  Line 289: 		var reset := Parts.button(T.t("set_reset_profile"), "danger", Vector2(CTRL_W, 40))

  Line 290: 		reset.name = "SettingsResetProfile"

  Line 291: 		reset.pressed.connect(func():

  Line 292: 			if not bool(reset.get_meta("armed", false)):

  Line 293: 				reset.set_meta("armed", true)

… (11 more lines)
```
- GREP `{"include": "*.gd", "limit": 40, "path": "game", "pattern": "\\), T\\.t\\("}`

```
Found 40 matches
game/ui/tower_details.gd:
  Line 298: 		_tile(_n(total), T.t("details_total"), S.GOLD)

  Line 299: 		_tile(_n(r.real), T.t("details_real"), S.TEXT)

  Line 300: 		_tile(str(int(r.kills)), T.t("details_kills"), S.TEXT)

  Line 301: 		_tile(_n(r.overkill), T.t("details_overkill"), S.TEXT_DIM)


game/ui/hud_tooltip.gd:
  Line 169: 				info.add_child(_stat_pair(T.t("body_stat_aps"), T.t("body_stat_aps_val", {"n": M.number(Bodies.aps(id, grade))})))

  Line 170: 			info.add_child(_stat_pair(T.t("body_stat_range"), T.t("body_stat_tiles", {"n": M.exact_number(M.body_range_tiles(id))})))


game/ui/structure_tag.gd:
  Line 42: 		queue_free(), T.t("close"))


game/ui/hud_armory.gd:
  Line 276: 	var trash := RU.glyph_button("trash", "danger", Vector2(40, 36), Callable(), T.t("relic_discard"))


game/ui/graft_ring.gd:
  Line 289: 	var t := "[b][color=#ECE6D6]%s[/color][/b]  [color=#8C877D]%s[/color]\n" % [game.rl.ability_name(donor.rune, pick), T.t("grade_short", {"g": grade})]


game/ui/structure_decision.gd:
… (78 more lines)
```
- GLOB `{"path": "game/tests", "pattern": "artifacts/**/*.log"}`

```
No files found
```
- GREP `{"include": "*.gd", "limit": 100, "path": "game/scripts", "pattern": "account\\.save\\(\\)|\\.save\\(\\)"}`

```
Found 24 matches
game/scripts/tutorial.gd:
  Line 86: 		account.save()


game/scripts/intro_director.gd:
  Line 251: 			game.account.save()

  Line 272: 	game.account.save()


game/scripts/castle_court.gd:
  Line 141: 		if game.account.persistent(): game.account.save()


game/scripts/game.gd:
  Line 1616: 		if account.persistent(): account.save()


game/scripts/meta/tree_engine.gd:
  Line 169: 	account.save()

  Line 374: 	account.save()

  Line 438: 	account.save()

  Line 451: 	account.save()


game/scripts/meta/progression.gd:
… (33 more lines)
```
- READ `game/scripts/game.gd` lines 1590-1629
- GREP `{"include": "*.gd", "limit": 60, "path": "game", "pattern": "autosave_entries|refresh_autosaves|load_game\\("}`

```
Found 51 matches
game/scripts/save_system.gd:
  Line 200: static func autosave_entries() -> Array[Dictionary]:

  Line 236: 	for entry in autosave_entries().slice(keep):


game/scripts/game.gd:
  Line 3022: func load_game(path := "") -> bool:


game/ui/meta_menu.gd:
  Line 507: 	for e in preload("res://scripts/save_system.gd").autosave_entries():

  Line 523: 	for e in preload("res://scripts/save_system.gd").autosave_entries():


game/scripts/dev/session_modes.gd:
  Line 150: 	game.load_game()


game/tests/test_artifacts_v2b.gd:
  Line 197: 	t.check(g.load_game(path), "L06: reload from disk")

  Line 385: 	t.check(g.saves.save(path, true) and g.load_game(path), "N10: save/load round-trip")

  Line 467: 	t.check(g.saves.save(path, true) and g.load_game(path), "N15: mid-run save/load succeeds")


game/tests/test_artifacts.gd:
… (119 more lines)
```
- READ `game/ui/hud_run_meta.gd` lines 1-214
- GREP `{"limit": 10, "path": "game/ui/meta_menu.gd", "pattern": "func _show"}`

```
Found 2 matches
game/ui/meta_menu.gd:
  Line 605: func _show_level_notice() -> int:

  Line 631: func _show(which: String) -> void:
```
- READ `game/ui/meta_menu.gd` lines 920-989
- READ `game/ui/meta_menu.gd` lines 631-720
- READ `game/ui/meta_menu.gd` lines 717-766
- GLOB `{"path": "game", "pattern": "**/skill_trees_v3*"}`

```
game/docs/design/skill_trees_v3_nodes.md
```
- GLOB `{"path": "game", "pattern": "**/RuneCraft_Iki_Skill_Tree*"}`

```
No files found
```
- GREP `{"include": "*.gd", "limit": 100, "path": "game/scripts", "pattern": "tower\\.long_aim|tower\\.no_empty_shot|tower\\.first_threat|tower\\.command_post|merchant\\.see_missing|merchant\\.narrow_specialty|merchant\\.offer_tag|artifact\\.focus|target\\.run_default|target\\.bulk_change|target\\.poison_modes"}`

```
Found 19 matches
game/scripts/merchants.gd:
  Line 726: 	if game.spec_fx == null or not game.spec_fx.has("merchant.offer_tag"):

  Line 770: 			game.combat.count("merchant.offer_tag")


game/scripts/tower.gd:
  Line 758: 	if fx != null and fx.has("tower.no_empty_shot") and not _in_range_at_impact(t):

  Line 765: 	_bolt(_muzzle(), t, el, ops, ctx, g, fx != null and fx.has("tower.long_aim"))


game/scripts/merchant_offers.gd:
  Line 56: 	if fx == null or not (fx.has("merchant.see_missing") or fx.has("merchant.narrow_specialty")):

  Line 59: 	var tags: Array = specialty_tags(game, owned) if fx.has("merchant.narrow_specialty") else []

  Line 63: 		if fx.has("merchant.see_missing") and not owned.has(r): w *= float(fx.p("merchant.see_missing", "weight", 1.5))

  Line 64: 		if r in tags: w *= float(fx.p("merchant.narrow_specialty", "weight", 1.6))

  Line 84: 		return chosen.slice(0, int(game.spec_fx.p("merchant.narrow_specialty", "tags", 2)))

  Line 87: 	return fams.slice(0, int(game.spec_fx.p("merchant.narrow_specialty", "tags", 2)))


game/scripts/meta/spec_towers.gd:
  Line 208: 	return _p(game, "tower.command_post", "aura_add_tiles", 1.0) if _has(game, "tower.command_post") else 0.0

… (19 more lines)
```
- READ `game/data/meta/grace_v3.json` lines 60-129
- READ `game/data/unlocks_v1.json` lines 1-40
- GLOB `{"path": "game/tools/meta", "pattern": "*"}`

```
game/tools/meta/wave_kill_probe.gd
game/tools/meta/revisions.py
game/tools/meta/trees_v3_locale.py
game/tools/meta/registry_src.py
game/tools/meta/trees_v3_doc.py
game/tools/meta/menu_shot.gd
game/tools/meta/trees_v3.py
game/tools/meta/level_sim.py
game/tools/meta/tr_terms.py
game/tools/meta/spec_artifacts_v2.py
game/tools/meta/hrp_sim.py
game/tools/meta/build_telemetry.py
```
- READ `game/tools/meta/level_sim.py` lines 1-161
- GREP `{"limit": 20, "path": "game/data/meta/grace_v3.json", "pattern": "implementation_status|status"}`

```
No matches found
```
- GREP `{"limit": 20, "path": "game/data/meta/spec_v3.json", "pattern": "implementation_status"}`

```
No matches found
```
- GREP `{"include": "*.gd", "limit": 20, "path": "game/scripts/meta", "pattern": "policy|waive|implementation_status"}`

```
Found 1 matches
game/scripts/meta/account.gd:
  Line 15: ##   (a sandbox copy) use one, so development waivers and test grants can never reach the player's real account.
```
- GREP `{"include": "*.gd", "limit": 30, "path": "game", "pattern": "record_bonus|double_wave_bonus|v3_double_mult"}`

```
Found 7 matches
game/scripts/enemy_camps.gd:
  Line 368: 		fa *= game.v3_double_mult()                        # double wave: +25 % Faith


game/scripts/game.gd:
  Line 1280: 	reward *= v3_double_mult()

  Line 1500: func v3_double_mult() -> float:

  Line 2175: 	reward_mult *= v3_double_mult()


game/scripts/events.gd:
  Line 1626: 			if float(eff.get("double_wave_bonus_add", 0.0)) > 0.0:

  Line 1627: 				wl.append({"text": T.t("ev3_fx_double_bonus", {"p": _pct(1.0 + float(eff.double_wave_bonus_add))}), "tone": "gain", "icon": icon})


game/tests/test_run_v3_live.gd:
  Line 87: 			t.check(is_equal_approx(live.v3_double_mult(), 1.25), "normal: double wave pays +25 %", "")
```
- GREP `{"limit": 10, "path": "game/scripts/game.gd", "pattern": "func v3_double_mult"}`

```
Found 1 matches
game/scripts/game.gd:
  Line 1500: func v3_double_mult() -> float:
```
- READ `game/scripts/game.gd` lines 1488-1527
- GREP `{"include": "*.gd", "limit": 30, "path": "game", "pattern": "faith_run"}`

```
Found 2 matches
game/scripts/enemy_camps.gd:
  Line 370: 		game.v3_state()["faith_run"] = float(game.v3_state().get("faith_run", 0.0)) + fa


game/ui/run_end.gd:
  Line 349: 	var run_faith := roundi(float(game.v3_state().get("faith_run", 0.0)))
```
- READ `game/tests/test_trees_v3.gd` lines 150-259
- READ `game/ui/meta_menu.gd` lines 495-544
- GREP `{"limit": 10, "path": "game/scripts/locale/tr.json", "pattern": "\"st3_more\"|\"st3_level\"|\"st3_grace_points\"|\"st3_completion\"|\"st3_hrp_budget\""}`

```
Found 5 matches
game/scripts/locale/tr.json:
  Line 2240:     "st3_level": "Seviye {n}",

  Line 2248:     "st3_grace_points": "Lütuf puanı: {n}",

  Line 2249:     "st3_completion": "Lütuf %{n} tamam",

  Line 2250:     "st3_hrp_budget": "KRP {a} / {b} (kazanılan {earned})",

  Line 2272:     "st3_more": "{v} (çarpan)",
```
- GREP `{"limit": 10, "path": "game/scripts/locale/en.json", "pattern": "\"st3_more\"|\"st3_level\"|\"st3_grace_points\"|\"st3_completion\"|\"st3_hrp_budget\""}`

```
Found 5 matches
game/scripts/locale/en.json:
  Line 2240:     "st3_level": "Level {n}",

  Line 2248:     "st3_grace_points": "Grace points: {n}",

  Line 2249:     "st3_completion": "Grace {n}% complete",

  Line 2250:     "st3_hrp_budget": "HRP {a} / {b} (earned {earned})",

  Line 2272:     "st3_more": "{v} (multiplicative)",
```
- GREP `{"limit": 10, "path": "game/ui/meta_menu.gd", "pattern": "func _attach_grace_badge"}`

```
Found 1 matches
game/ui/meta_menu.gd:
  Line 416: func _attach_grace_badge() -> void:
```
- READ `game/ui/meta_menu.gd` lines 385-424
- GREP `{"limit": 30, "path": "game/data/meta/grace_v3.json", "pattern": "\"id\": \"GR_(fire|water|electric|ice|poison|golem)\""}`

```
Found 6 matches
game/data/meta/grace_v3.json:
  Line 61:    "id": "GR_fire",

  Line 112:    "id": "GR_water",

  Line 163:    "id": "GR_electric",

  Line 214:    "id": "GR_ice",

  Line 265:    "id": "GR_poison",

  Line 577:    "id": "GR_golem",
```
- READ `game/data/meta/grace_v3.json` lines 265-314
- GREP `{"include": "*.gd", "limit": 60, "path": "game/tests", "pattern": "new_runs_v3|run_v3"}`

```
Found 60 matches
game/tests/test_castle5.gd:
  Line 28: 		live.campaign.run.modifiers["run_v3"] = true


game/tests/test_events_v3.gd:
  Line 2: ## Run v3 castle events engine tests (docs/design/run_v3/EVENTS.md, BALANCE.md §6).


game/tests/test_bazaar_v3.gd:
  Line 6: const RunV3 := preload("res://scripts/run_v3.gd")

  Line 14: 	g.campaign.run.modifiers["run_v3"] = true

  Line 47: 	g.campaign.run.modifiers.erase("run_v3")

  Line 53: 	g.campaign.run.modifiers.erase("run_v3")


game/tests/test_bazaar_ui_v3.gd:
  Line 5: 	game.campaign.run.modifiers["run_v3"] = true

  Line 9: 		game.campaign.run.modifiers.erase("run_v3")

  Line 19: 	game.campaign.run.modifiers.erase("run_v3")


game/tests/world/validate_strip.gd:
  Line 80: 			var mods := {"run_v3": true, "v3_map": {"kind": kind, "index": map_index}}

… (130 more lines)
```