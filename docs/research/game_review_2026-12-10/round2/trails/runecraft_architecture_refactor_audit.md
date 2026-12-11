# Trail: RuneCraft architecture refactor audit
session `ses_d9f7e33f5ffeAfgTZ1XeAPSvRn`, about 7.0 M tokens read; no report was written.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303
- READ `game/docs/CODEMAP.md` lines 304-503
- READ `game/TODO.md` lines 1-152
- EXECUTE `{"code": "const fs = await import('node:fs');\n"}`

```
Error: Cannot import "node:fs": this runtime doesn't provide it. (line 1, col 18)
```
- READ `game/docs` entries 1-42
- GLOB `{"pattern": "game/docs/*.md"}`

```
game/docs/tartisma.md
game/docs/WORLD_FOG.md
game/docs/VFX_VISUAL_GUIDE.md
game/docs/VFX_TOOLCHAIN.md
game/docs/VFX_PERFORMANCE.md
game/docs/VFX_IMPLEMENTATION_REPORT.md
game/docs/VFX_COVERAGE_MATRIX.md
game/docs/VFX_ARCHITECTURE.md
game/docs/UI_RULES.md
game/docs/UI_REVIEW.md
game/docs/UI_OVERHAUL.md
game/docs/TOWERS_AND_PASSIVES.md
game/docs/SANDBOX.md
game/docs/RuneCraft_Gameplay_Overhaul_v2.md
game/docs/RuneCraft_Gameplay_Overhaul_v1.md
game/docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md
game/docs/RUNE_VNEXT_DEV_MODE_GUIDE.md
game/docs/RUNE_MECHANICS.md
game/docs/RUNES_REPORT.md
game/docs/REFACTORING_AUDIT.md
game/docs/PROJECT_OVERVIEW.md
game/docs/PLAYER_GUIDE.md
game/docs/PLAN_BALANCE_V1.md
game/docs/PERF.md
game/docs/PACKS.md
game/docs/NAMES_PROPOSALS_gpt6luna.md
game/docs/MECHANICS_V2.md
game/docs/ECONOMY_STACKING.md
game/docs/DECISIONS.md
game/docs/CRAFTING_V3.md
… (3 more lines)
```
- READ `game/docs/DECISIONS.md` lines 1-400
- READ `game/docs/REFACTORING_AUDIT.md` lines 1-108
- READ `game/docs/CODE_REVIEW_2026-11-01.md` lines 1-72
- READ `game/scripts` entries 1-80
- READ `game/scripts/game.gd` lines 1-1102
- READ `game/scripts/game.gd` lines 1103-2258
- READ `game/scripts/game.gd` lines 2259-3563
- READ `game/scripts/game.gd` lines 3564-3672
- GREP `{"pattern": "legacy|pre-v[0-9]|pre-VN3|old save|older save|migrat", "path": "game/scripts", "include": "*.gd", "limit": 250}`

```
Found 250 matches
game/scripts/camp_dressing.gd:
  Line 511: 			prop.set_meta("cell", c)            # hidden if an older save already has a tower here (enemy_camps._sync_props)


game/scripts/map_gen.gd:
  Line 624: 			p.anchor = Vector2i((at - Vector2(foot) * 0.5).round())  # legacy data shape


game/scripts/vfx.gd:
  Line 372: ## Local enemy-contact cosmetics through the legacy emitter, bounded by the smallest drawn body + margin.

  Line 384: ## combine / unsocket… Returns false when the kit is off so the caller can draw its legacy fallback.

  Line 1356: ## the legacy R13 field look; the VFX v3 ability styles authored for them (`abilities.fire_trail`, `lava_pool`, …) were

  Line 2358: ## -1 / -2: the legacy vertex-colour material (soft / additive core) when no kit exists.


game/scripts/bodies.gd:
  Line 26: ## Measurement only (tools/vn3/recovered_build_probe.gd --legacy): the pre-2026-11-19 model — a body payload on every

  Line 28: static var legacy_body_hit := false

  Line 57: ## "attacker" (every body of tower_bodies_v2.json, and the neutral legacy tower) or "supporter".

  Line 113: ## the supporters_v1 modifier, so old saves and frozen fixtures regenerate the same offers.

  Line 169: 	if d.is_empty() or legacy_body_hit:

… (554 more lines)
```
- GREP `{"pattern": "TODO|FIXME|HACK|XXX|unused|dead code|no longer used|removed", "path": "game/scripts", "include": "*.gd", "limit": 250}`

```
Found 97 matches
game/scripts/world_builder.gd:
  Line 25: var small_props: Dictionary = {}      # Vector2i -> Array[Node3D] (removed when building)


game/scripts/field_membership.gd:
  Line 216: 					target = null # escaped/removed actors cannot receive single-target payloads


game/scripts/meta/tree_engine.gd:
  Line 14: ## Invalid changes are refused with a reason; nothing is ever removed silently. Changes are atomic (all or nothing) and


game/scripts/dev/wave_lab.gd:
  Line 206: func on_enemy_removed(e, leaked: bool) -> void:


game/scripts/vfx.gd:
  Line 433: 	var unused_roll := randf()

  Line 1870: 			monitor.waves.step()  # paused fronts retain position; removed/disabled fronts still release

  Line 2172: 					f.age = f.life                      # removed below, this frame


game/scripts/events.gd:
  Line 589: 	var _unused := event_id

  Line 635: 		var removed: Array = []

… (213 more lines)
```
- READ `game/tests` entries 1-243
- READ `game/scripts/save_system.gd` lines 1-120
- READ `game/scripts/towers.gd` lines 1-131
- READ `game/scripts/save_codec.gd` lines 1-120
- READ `game/scripts/run_v3.gd` lines 1-120
- READ `game/rules/python` entries 1-24
- READ `game/tests/python` entries 1-65
- GREP `{"include": "*.gd", "limit": 150, "path": "game/scripts", "pattern": "twin|parity|mirror|same contract|reference simulation|Python reference"}`

```
Found 39 matches
game/scripts/combat.gd:
  Line 2: ## Generic effect runtime — GDScript twin of runes/mechanics/sim.py, on the real map.

  Line 389: ## Generations a propagator may run below (twin of sim.gen_limit). v2: authored nesting consumes one generation per

  Line 1176: 	# contagion of one death still share ONE application budget, like the reference (parity R3).

  Line 1900: ## power never applied to DoTs; frozen fixtures stay identical). Runtime-only: the Python reference has no bodies.


game/scripts/map_gen.gd:
  Line 381: 		var parity := rng.randi_range(0, 1)

  Line 387: 			if posmod(y, 2) != parity or last_row - y < 2:


game/scripts/vfx.gd:
  Line 556: 			card.set_instance_shader_parameter("mirror", 1.0)

  Line 1022: 		sigil.set_instance_shader_parameter("mirror", 1.0)


game/scripts/v3_terrain.gd:
  Line 5: ## 1D Python reference does not model them (docs/DECISIONS.md, run v3).


game/scripts/camp_dressing.gd:
  Line 114: ##   2 = Siege Vanguard (dark iron bastion gate + twin siege catapults + warlord command tent + heavy double barricades)

… (93 more lines)
```
- GREP `{"include": "*.py", "limit": 120, "path": "game/rules/python", "pattern": "twin|matching scripts|Godot|mirror"}`

```
Found 37 matches
game/rules/python/enemy_support.py:
  Line 1: """Ally-only support pulses matching scripts/enemy_support.gd.


game/rules/python/v3_mods.py:
  Line 1: """Run v3 build modifiers, faith-tree entries and v3 artifact combat hooks (Python twin of

  Line 92:     """Generic modifier engine matching scripts/meta/build_mods.gd."""


game/rules/python/enemy_scaling.py:
  Line 1: """Pure per-type spawn stats; runtime world-unit conversion stays in Godot."""


game/rules/python/summon_decay.py:
  Line 1: """HP wear shared by native/event-born golems and hives; twin of SummonRuntime."""


game/rules/python/crit.py:
  Line 1: """Critical hits — Python twin of scripts/crit.gd (ST3, 2026-11-23). Same contract (data/meta/progression_v1.json


game/rules/python/camp_threat.py:
  Line 1: """Camp threat budget and seeded random army composition (v2) matching scripts/camp_threat.gd.

  Line 124:     """Multi-front draw matching Godot, including champion power and wave-wide S kinds."""


game/rules/python/sim_routes.py:
… (71 more lines)
```
- READ `game/tests/README.md` lines 1-150
- READ `game/tests/run_all.gd` lines 1-150
- GREP `{"limit": 100, "path": "game/scripts/game.gd", "pattern": "preload\\(\"res://"}`

```
Found 100 matches
game/scripts/game.gd:
  Line 3: const AudioDirector := preload("res://scripts/audio/audio_director.gd")

  Line 4: const Merchants := preload("res://scripts/merchants.gd")

  Line 5: const Packs := preload("res://scripts/packs.gd")

  Line 6: const Towers := preload("res://scripts/towers.gd")

  Line 7: const T := preload("res://ui/i18n.gd")

  Line 12: const MapGen := preload("res://scripts/map_gen.gd")

  Line 13: const Graphics := preload("res://scripts/graphics.gd")

  Line 14: const WorldBuilder := preload("res://scripts/world_builder.gd")

  Line 15: const Combat := preload("res://scripts/combat.gd")

  Line 16: const RoadRoute := preload("res://scripts/world/road_route.gd")

  Line 17: const EnemyScript := preload("res://scripts/enemy.gd")

  Line 18: const EnemyV3 := preload("res://scripts/enemy_v3_runtime.gd")

  Line 19: const TowerScript := preload("res://scripts/tower.gd")

  Line 20: const VfxScript := preload("res://scripts/vfx.gd")

… (174 more lines)
```
- GREP `{"limit": 80, "path": "game/scripts/structures.gd", "pattern": "game\\.[a-z_]+"}`

```
Found 80 matches
game/scripts/structures.gd:
  Line 28: 	return game != null and game.get("camps") != null and bool(game.camps.roads_v1) and (

  Line 29: 		int(game.campaign.run.modifiers.get("roads_rev", 0)) >= preload("res://scripts/world/world_rules.gd").ROADS_STAGE_E)

  Line 39: 	var wave: int = maxi(1, int(game.wave) + (1 if game.wave_state == "build" else 0))

  Line 40: 	return {"map": int(game.campaign.run.map_index), "camp": int(game.camps.owner(wave)) + 1}

  Line 70: 	if kind == "rune" and cfg.has("grade") and game.unlocks != null and int(cfg.grade) > game.unlocks.rune_grade_cap():

  Line 71: 		cfg.grade = game.unlocks.rune_grade_cap()        # F4: rune grade cap (Grace DR13/DR14)

  Line 84: 	if kind == "caravan" and game.unlocks != null and not game.unlocks.artifacts_open(): return pool   # VN3-1b: relics locked

  Line 123: 	return feature_active(feature, game.campaign.run.get("modifiers", {}))

  Line 126: 	var saved: Dictionary = game.world_rt.content.get(str(p.id), {}) if game.world_rt != null else {}

  Line 137: 	for p in game.map.get("pois", []):

  Line 142: 	if is_open(): game.set_menu_pause(false, "structure")

  Line 146: 	if game.world_rt == null: return local_meta

  Line 147: 	if not game.world_rt.content.has("_structures"):

  Line 148: 		game.world_rt.content["_structures"] = {"bosses": {}, "shown": [], "decision": {}}

… (134 more lines)
```
- GREP `{"limit": 100, "path": "game", "pattern": "try_build\\(|buy_base_tower|is_passive\\(|passive_ok\\(|test_legacy_rebuild|legacy_body_hit|no_spread_gen"}`

```
Found 100 matches
game/tools/clean_world_shot.gd:
  Line 32: 		if built < 3 and g.try_build(cell):


game/tests/visual/vfx_stage.gd:
  Line 51: 		if game.try_build(c):


game/tools/capture_inventory_grades.gd:
  Line 54: 			if g.try_build(c):


game/tests/visual/vfx_showcase.gd:
  Line 168: 		if game.try_build(c):

  Line 598: 		if not game.try_build(c): continue


game/tools/craft_target.gd:
  Line 203: 		if not _ok(cell != null and game.try_build(cell), "legal paid map placement"): return row


game/tools/crafting_v3_example.gd:
  Line 44: 			if built == null and game.wb.buildable.has(c) and game.cell_visible(c) and game.try_build(c):


game/tools/freeze_read_shot.gd:
  Line 38: 			if game.wb.buildable.has(c) and game.try_build(c):

… (292 more lines)
```
- GREP `{"limit": 60, "path": "game", "pattern": "no_spread_gen|chosen_class"}`

```
Found 42 matches
game/tests/test_armory.gd:
  Line 54: 	g.chosen_class = "trapper"


game/tools/craft_value_v2.gd:
  Line 213: 		game.chosen_class="sharpshooter"


game/tools/craft_value_ab.gd:
  Line 139: 			game.chosen_class = "sharpshooter"


game/tools/craft_target.gd:
  Line 200: 		game.chosen_class = "sharpshooter"


game/tools/econ_bot.gd:
  Line 279: 			game.chosen_class = class_order[n]


game/tools/persona_crafter_v2.gd:
  Line 192: 		game.chosen_class = str(c["class"])

  Line 198: 		_record("tower",game.mana,before_stones,str(game.towers.back().tid)+":"+game.chosen_class)


game/tools/persona_bot.gd:
  Line 292: 			game.chosen_class = "sharpshooter" if str(c["class"]) == substitute_class else str(c["class"])

… (107 more lines)
```
- GREP `{"limit": 80, "path": "game/ui", "pattern": "game\\.[a-z_]+"}`

```
Found 80 matches
game/ui/hud_tooltip.gd:
  Line 5: ## Part of the HUD, split out of hud.gd: hud.gd keeps every public member (tests, game.gd and the inspector use

  Line 90: 	if node.has("artifact") and hud.game.get("artifacts") != null:

  Line 91: 		return Keywords.format(hud.game.artifacts.tooltip(str(node.artifact)))

  Line 92: 	var rl = hud.game.rl


game/ui/world_input.gd:
  Line 14: 		var c = game.mouse_cell_at(get_global_transform_with_canvas() * ev.position)

  Line 15: 		var id: String = game.structures.at_cell(c) if c != null and game.structures != null else ""

  Line 18: 			var poi: Dictionary = game.structures.poi(id)

  Line 20: 			if game.structures.is_seraph(poi): tooltip_text += "\n" + game.structures.seraph_text()

  Line 22: 		game.world_click(ev.button_index, get_global_transform_with_canvas() * ev.position)

  Line 31: 		var target = game.tower_under(at)

  Line 32: 		var cell = target.cell if target != null else game.mouse_cell_at(at)

  Line 33: 		var valid: bool = data.src == "armory" and cell != null and game.can_use_tower_body(int(data.idx), cell)

  Line 34: 		game.hud.set_drag_hint(self, T.t("body_place_hint"), valid)

… (152 more lines)
```
- GREP `{"limit": 120, "path": "game/docs/DECISIONS.md", "pattern": "Run v3|run_v3|refactor|save version|format version|legacy|god object|game\\.gd"}`

```
Found 18 matches
game/docs/DECISIONS.md:
  Line 44: | 21 | **Crafting v3: graft ONE chosen donor ability** (user, 2026-11-02; design `docs/CRAFTING_V3.md`, implementation notes in the section "Crafting v3 — tek seçilmiş donör yeteneği" below). A new graft node carries `pick` (recipe `donor<grade>:<ability>`); only that ability's export and its own branch travel. **Legacy rule:** pickless nodes (v1–v4 saves) keep their all-ability export where they already are, but never enter a new graft that way: every new graft carries a pick (callers without a picker, i.e. bots / dev sessions / tests, get the donor's highest open ability), and inside the picked branch every pickless node returns to the inventory with its subtree, like an unpicked branch. Returns are checked against inventory capacity and the whole graft is refused atomically when they do not fit. Fees, 0.72 and every number are unchanged; measured difference against the legacy graft in `docs/research/crafting_v3/REPORT.md` (same fee, less power per graft). Save v5. | decided by the user; implemented in Godot and Python (parity 2185 legacy + 171 picked + 29 field); tested |

  Line 196: işlem atomik olarak reddedilir. Kayıt sürümü v5; v1–v4 düğümler seçimsiz/legacy kalır.

  Line 581: ve paketçi stoğunda hiç kule/rün teklifi yoksa `legacy_single: rune` kuralı tek

  Line 1574:   golem5, chain4+frags (3 yapıdan sonra), deep volcano (7 yapıdan sonra) PASS; `--legacy-carry` eski davranışı yeniden

  Line 1834:   Python ikizi (`rules/python/crit.py`). Hesap v1 → v2 göçü: eski Lütuf alımları `legacy` olarak bedava sahip, eski

  Line 2340:   katmanlı + tohumlu karışık dağılır (`game.gd mix_meet_points`); `at` v1 yedeği. Sayı/tür/hız/HP/ödül aynı.

  Line 2637: - Tüccar ekonomi probu güncel V2 stok üretimini, yerel teklif fonksiyonunu ve gerçek paket adetlerini kullanır. V1 karşılaştırması açık `--legacy` seçeneğidir.

  Line 2674: - **Refactor planı uygulaması (30 Kas, kullanıcı: "refactor planını Codex'lerle uygula, önemli kısımları sen yap"):**

  Line 2734:   `game.gd` duraklatma bütçesi. **Hepsi onaysızdı ve geri alındı** (kopyayla birebir karşılaştırma; başka dosya yok).

  Line 2765: - **Rüzgâr ortam sesi kaldırıldı (kullanıcı, 2 Ara):** `scripts/game.gd` içindeki sürekli `audio.bed("amb.wind", true)` çağrısı kaldırıldı (`false` olarak kapalı); ayrıca varsayılan açık olan `data/audio/audio_candidates_dev.json` dosyasında eksik kalan `Ambience` (−6 → −18 dB) ve `UI` (−3 → −13 dB) bus düşüşleri `audio_events_v1.json` ile eşitlendi.

  Line 2813:   counters shared|split, supporter_growth, supporter_base_mult}`; without the block the legacy flat keys apply.

  Line 3003: - **Plan:** `docs/design/RUN_V3_MASTER_PLAN.md`, katalogları `docs/design/run_v3/` altında (BALANCE, TREE, ARTIFACTS,

  Line 3005:   `campaign.run.modifiers.run_v3` taşıyan koşularda. Bayraksız kayıtlar ve testler eski kurallarla kalır.

  Line 3015: - **Sayılar:** `data/run_v3.json` (tek ayar dosyası; kullanıcı oynayarak test eder, uzun bot ölçümü yok, K32).

… (7 more lines)
```
- GREP `{"limit": 40, "path": "game/scripts/merchants.gd", "pattern": "Bazaar|bazaar|v3_"}`

```
Found 40 matches
game/scripts/merchants.gd:
  Line 13: const BazaarV3 := preload("res://scripts/bazaar_v3.gd")

  Line 314: 		_bazaar_v3().on_wave_cleared()

  Line 645: 	if v3_reroll():

  Line 654: func v3_reroll() -> bool:

  Line 669: 	if not v3_reroll() or not traveling.has(id) or not traveling[id].has("v2"):

  Line 676: 	return int(game.mods.flat("shop_offer_lock")) if game.mods != null and v3_reroll() else 0

  Line 1010: 			_bazaar_v3().apply_pack_curse(curse_data)

  Line 1110: 		out["bazaar_v3"] = v3_to_blob()

  Line 1123: 	if blob.get("bazaar_v3") is Dictionary:

  Line 1124: 		v3_from_blob(blob.bazaar_v3)

  Line 1373: # ------------------------------------------------------------------ Run v3 bazaar (scripts/bazaar_v3.gd)

  Line 1375: func _bazaar_v3():

  Line 1377: 		_v3 = BazaarV3.new(game, self)

  Line 1381: func v3_catalogue() -> Array:

… (54 more lines)
```
- READ `game/docs/DECISIONS.md` lines 2650-2799
- READ `game/docs/DECISIONS.md` lines 2990-3116
- GREP `{"limit": 120, "path": "game/ui", "pattern": "pow\\(|1\\.08|1\\.2\\b|1\\.3\\b|graft_fee|\\* 1\\.|price|fee"}`

```
Found 120 matches
game/ui/world_input.gd:
  Line 45: 		game.hud.set_drag_hint(self, T.t("drop_combine", {"g": int(t.rune.grade) + 1, "n": game.combine_fee(int(t.rune.grade))}), true)


game/ui/v3_transition.gd:
  Line 228: 	draw_circle(kp, sc * 1.3, CASTLE)


game/ui/ui_fx.gd:
  Line 2: ## Short-lived UI light shared by the craft table, purchases and slot feedback. Only Penpot VFX textures

  Line 93: 	var flash := sprite(holder, "rune/vfx__core-flash", at, Vector2.ONE * extent * 1.4, Color(col, 0.7))

  Line 103: 	tween.tween_property(ring, "scale", Vector2.ONE * 1.25, Motion.LIGHT)

  Line 112: ## Loot feel v1 (docs/design/LOOT_FEEL_V1.md): a burst of additive spark dots flying out with a little gravity.

  Line 126: 			var e := 1.0 - pow(1.0 - t, 3.0)

  Line 129: 			dot.modulate.a = clampf((1.0 - t) * 1.6, 0.0, 1.0),

  Line 134: ## Loot feel v1: a soft full-screen wash in a rarity colour (legendary reveals). Light only, never blocks input.


game/ui/hud_refresh.gd:
  Line 21: var craft_fee := 0

  Line 22: var prices := {}

… (256 more lines)
```
- GREP `{"limit": 120, "path": "game/scripts/game.gd", "pattern": "RunV3\\.active|roads_v1|merchants\\.v2|world_kind =="}`

```
Found 71 matches
game/scripts/game.gd:
  Line 346: 	if loaded == null and world_kind == "large" and not dev_map and not training and (new_runs_v3 or args.has("run_v3")):

  Line 354: 	if (loaded == null and world_kind == "large" and not dev_map

  Line 358: 		campaign.run.modifiers["roads_v1"] = true

  Line 361: 	if loaded == null and new_runs_compact_world and not campaign.run.modifiers.has("roads_v1") and not campaign.run.modifiers.has("run_v3"):

  Line 377: 	if loaded == null and RunV3.active(self):            # run v3: the faith tree decides the open map elements

  Line 389: 	if camps.roads_v1:

  Line 398: 	elif RunV3.active(self):

  Line 410: 	merchants.v2 = training or loaded == null and new_runs_merchants_v2      # a save restores its own flag

  Line 412: 	if RunV3.active(self) and loaded == null: merchants.v3_on_map_start(int(campaign.run.map_index))   # run v3 bazaar (İP 5)

  Line 426: 	elif RunV3.active(self):

  Line 428: 	elif camps != null and camps.roads_v1 and camps.data.has("economy"):

  Line 442: 	if RunV3.active(self):                             # run v3 castle events (K19)

  Line 449: 	if RunV3.active(self) and loaded == null:            # run v3 (K5): pick the start relic before the first wave

  Line 489: 	var is_v3 := RunV3.active(self)

… (113 more lines)
```
- READ `game/data` entries 1-32
- READ `game/rules/python/v3_mods.py` lines 1-80
- READ `game/scripts/run_v3.gd` lines 120-239
- READ `game/scripts/structures.gd` lines 1690-1701
- READ `game/scripts/events.gd` lines 1598-1609
- READ `game/scripts/combat.gd` lines 1905-1910
- READ `game/scripts/vfx.gd` lines 2425-2430
- GREP `{"limit": 150, "path": "game/scripts", "pattern": "campaign\\.run\\."}`

```
Found 150 matches
game/scripts/v3_terrain.gd:
  Line 80: 	if game.has_method("v3_state") and game.campaign != null and game.campaign.run.get("v3") is Dictionary:

  Line 81: 		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal


game/scripts/v3_artifacts.gd:
  Line 161: 	if game != null and game.get("campaign") != null and game.campaign.run.get("v3") is Dictionary:

  Line 162: 		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)

  Line 728: 	rng.seed = hash([int(game.campaign.run.seed), "start_relic", reroll])

  Line 752: 	rng.seed = hash([int(game.campaign.run.seed), int(game.campaign.run.map_index), int(game.v3_state().get("relic_serial", 0)), archetype])


game/scripts/tower.gd:
  Line 46: 			var rng := Towers.rng_for(int(game.campaign.run.seed), tid, 315)


game/scripts/enemy_info.gd:
  Line 16: 	var map_index: int = game.enemy_map_index() if game != null and game.has_method("enemy_map_index") else (int(campaign.run.map_index) if campaign != null else 1)


game/scripts/merchants.gd:
  Line 257: 	var ident: Dictionary = Offers.identity(rng, type, int(game.campaign.run.map_index) if game.campaign != null else 1)

  Line 390: 	var map_idx := int(game.campaign.run.map_index) if game.get("campaign") != null else 1

… (314 more lines)
```
- GREP `{"limit": 50, "path": "game/tests", "pattern": "salvage|_v3_salvage"}`

```
Found 10 matches
game/tests/test_run_v3_flow.gd:
  Line 2: ## Run v3 İP 0–1 (docs/design/RUN_V3_MASTER_PLAN.md): data helpers, open slots, map-end salvage, price reset rule.

  Line 25: 	var s := RunV3.salvage(100.0, 10.0)

  Line 26: 	t.check(s.mana == 60.0 and s.stones == 6, "salvage 60 %", str(s))

  Line 35: 	# --- salvage: a tower with a G2 fire rune and an inventory rune come back as mana and stones

  Line 55: 		game._v3_salvage()

  Line 60: 		t.check(is_equal_approx(game.mana - m0, want_mana), "salvage mana = 60 % of every rune's value + bonus", "got %.1f want %.1f" % [game.mana - m0, want_mana])

  Line 61: 		t.check(game.stones - st0 == want_stones, "salvage stones = 60 % of body prices + bonus", "got %d want %d" % [game.stones - st0, want_stones])


game/tests/python/test_balance_calc.py:
  Line 224:     def test_salvage_rune_value_priced_at_current_counter(self):

  Line 228:         self.assertEqual(M.salvage_rune_value("fire", grades, 2, 5.0), expect)


game/tests/v3_run_smoke.gd:
  Line 4: ## it proves the v3 loop runs (maps, transitions, salvage, events, bazaar, champions) without script errors.
```
- READ `game/tests/test_run_v3_flow.gd` lines 20-89
- GREP `{"limit": 60, "path": "game/docs/design", "pattern": "map_bonus|salvage|söküm"}`

```
Found 7 matches
game/docs/design/RUN_V3_MASTER_PLAN.md:
  Line 74: | K41 | **Harita sonu söküm animasyonu:** geçişte kuleler ve rünler mana ve mana taşına dönüşür; kule kurma animasyonunun tersi. |

  Line 194:   - Harita sonu söküm % 60 + zafer bonusu 80 + 8.

  Line 404: | 1 | Koşu akışı: 6 harita, geçiş, taşıma, söküm, fiyat sıfırlama, yuvalar açık | Claude | `scripts/game.gd` (`_next_map`, `_clear_run`), `scripts/world/campaign.gd` | Taşıma, söküm, kayıt testleri |


game/docs/design/run_v3/BALANCE.md:
  Line 135: | **Harita sonu söküm** | Kulelere ödenen mana ve taşın % 60'ı geri döner | — | "Yalnız mana ve taş taşınır" kuralının doğal sonucu. Soğuk başlangıcı önler; tarif taşımaz |

  Line 151: | Kule satışı | Ödenenin % 60'ı | % 50 → % 60, harita sonu sökümüyle aynı |

  Line 262: | `economy.salvage` (0,60) | Harita sonu söküm oranı |

  Line 263: | `economy.map_bonus` | Harita zafer bonusu |
```
- GREP `{"limit": 80, "path": "game/scripts", "pattern": "RunV3\\.tier\\(|v3_tier\\(\\)"}`

```
Found 13 matches
game/scripts/enemy_camps.gd:
  Line 226: 	var k: int = game.v3_tier()

  Line 366: 		var fa := RunV3.faith_of(kind, game.v3_tier(), float(game.v3_state().get("seal_mult", 1.0)))

  Line 367: 		if elite: fa = float(RunV3.cfg().wave.elite.faith) * RunV3.faith_mult(game.v3_tier()) * float(game.v3_state().get("seal_mult", 1.0))

  Line 405: 				var mm := RunV3.money_mult(game.v3_tier()) * preload("res://scripts/v3_artifacts.gd").spoils_mult(game)


game/scripts/structures.gd:
  Line 281: 		var total_tier := RunV3.tier(next_idx, cur_add + t_add, start_tier)

  Line 348: 		var mm := preload("res://scripts/run_v3.gd").money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0


game/scripts/game.gd:
  Line 1449: func v3_tier() -> int:

  Line 1451: 	return RunV3.tier(int(campaign.run.map_index), int(v.seal_add), int(v.start_tier))

  Line 1478: 	var k := v3_tier()

  Line 1608: 	var k := RunV3.tier(int(campaign.run.map_index))

  Line 1962: 		return RunV3.hp_mult(v3_tier(), n) * RunV3.seal_value(v3_state().get("seal_mods", []), "hp_mult", 1.0)   # run v3 (BALANCE §3.3) x seal


game/scripts/events.gd:
… (3 more lines)
```
- GREP `{"limit": 60, "path": "game", "pattern": "wave_plan_count|wave_plan\\("}`

```
Found 60 matches
game/tools/army_damage_measure.gd:
  Line 49: 			var row := {"mode": mode, "archetype": archetype, "wave": n, "total": game.wave_plan_count(n),


game/tools/army_cpu_probe.gd:
  Line 74: 				"total": game.wave_plan_count(n), "killed": stats.get("kill",0), "leaked": stats.get("leak",0),

  Line 75: 				"complete": game.to_spawn.is_empty() and game.enemies.is_empty() and int(stats.get("kill", 0) + stats.get("leak", 0)) == game.wave_plan_count(n), "simulation_seconds": elapsed,


game/tools/craft_value_v2.gd:
  Line 255: 		for kind in game.wave_plan(game.wave):composition[kind]=int(composition.get(kind,0))+1


game/tools/army_feel_probe.gd:
  Line 69: 				"total": game.wave_plan_count(n), "killed": stats.get("kill",0), "leaked": stats.get("leak",0),


game/tools/enemy_lane_probe.gd:
  Line 8: 	var kinds: Array = game.wave_plan(n)


game/tools/crowd_cpu_probe.gd:
  Line 108: 				var row := {"build":build.id,"wave":wave,"speed":speed,"steps":steps,"recipes":recipes,"total":game.wave_plan_count(wave),


game/tools/vn3/wave_mix.gd:
  Line 36: 				var plan: Array = g.wave_plan(n)

… (150 more lines)
```
- READ `game/scripts/combat.gd` lines 1-120
- READ `game/scripts/combat.gd` lines 380-419
- READ `game/rules/python/sim.py` lines 3465-3479
- GREP `{"limit": 40, "path": "game/rules/python", "pattern": "no_spread_gen"}`

```
Found 1 matches
game/rules/python/sim.py:
  Line 3472: def no_spread_gen() -> int:
```
- GREP `{"limit": 80, "path": "game", "pattern": "cap_item\\(|reset_catalog\\(|reset_data\\("}`

```
Found 5 matches
game/scripts/artifacts.gd:
  Line 34: static func reset_catalog() -> void:


game/scripts/unlocks.gd:
  Line 249: func cap_item(item: Dictionary) -> Dictionary:


game/scripts/events.gd:
  Line 54: static func reset_data() -> void:


game/docs/REFACTORING_AUDIT.md:
  Line 77: - **Legacy save & parity compatibility hooks:** `combat.no_spread_gen()` and `camp_threat.threat_of_army()` (Python parity); `unlocks.cap_item()`, `artifacts.reset_catalog()`, `packs.reset_data()` (public API); `game.gd` pre-VN3 save migration keys (`passive_pack_serial`, `armory` overflow).


game/docs/reports/2026-11-25_27/04_kod_denetimi_ve_performans.md:
  Line 91: ##### D2 — `structures.reset_data()` has no caller (maintainability)
```
- READ `game/docs/reports/2026-11-25_27/04_kod_denetimi_ve_performans.md` lines 1-200
- READ `game/tests/python/run.sh` 
- READ `game/tests/python/compiler_parity.py` lines 1-100
- GLOB `{"pattern": "game/tests/**/run.sh"}`

```
No files found
```
- GLOB `{"pattern": "game/tests/python/run*"}`

```
No files found
```
- READ `game` entries 1-13
- READ `game/scripts/world_builder.gd` lines 1-100
- READ `game/scripts/world/campaign.gd` lines 1-90