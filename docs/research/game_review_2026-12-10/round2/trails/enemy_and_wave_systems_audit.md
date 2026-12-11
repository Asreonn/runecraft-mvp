# Trail: Enemy and wave systems audit
session `ses_d9fd37fc2ffeGfTC4MomaG3vl2`, about 52.1 M tokens read; no report was written.


**REASONING:**

Let me start by exploring the game directory structure and reading the required files.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303

**REASONING:**

Let me explore the game directory structure, especially the enemy-related files. Let me start reading DECISIONS.md and the relevant data files.

Let me plan this carefully. This is a big audit task focused on enemies, camps, armies, waves. I need to:
1. Read DECISIONS.md (binding design record) - focus on Enemies v3, Düşman hissi, run v3 sections.
2. Read data enemy files.
3. Read scripts: enemy.gd, enemy_camps.gd, enemy_v3_runtime.gd, wave_director.gd, camp_threat.gd, enemy_auras.gd, enemy_support.gd, enemy_lanes.gd, enemy_info.gd, enemy_selection.gd.
4. Trace game.gd wave composition/release.
5. Check Python reference simulator rules/python.
6. Check tests.

Then write report to reports/enemies__subq.md.

I have a lot of tools. I can use subagents to parallelize exploration, but I must verify claims myself with file:line. Let me do the reading myself, using grep/read.

Let me first look at the directory structure and DECISIONS.md size.

- READ `game/docs/DECISIONS.md` lines 1-100
- GLOB `{"pattern": "game/data/*enemy*"}`

```
No files found
```
- GLOB `{"pattern": "game/scripts/enemy*.gd"}`

```
game/scripts/enemy_v3_runtime.gd
game/scripts/enemy_support.gd
game/scripts/enemy_selection.gd
game/scripts/enemy_lanes.gd
game/scripts/enemy_info.gd
game/scripts/enemy_camps.gd
game/scripts/enemy_auras.gd
game/scripts/enemy.gd
```

**REASONING:**

Let me search for the relevant sections in DECISIONS.md and find enemy data files.

- GREP `{"pattern": "Enemies v3|Düşman hissi|düşman canı|tek ölçek|Run v3", "path": "game/docs/DECISIONS.md"}`

```
Found 4 matches
game/docs/DECISIONS.md:
  Line 2239: ## Düşman hissi, hız aralığı ve daha kompakt harita (26 Kasım 2026)

  Line 2990: ## Enemies v3 in the game (2026-12-04)

  Line 3106: ## Run v3 düşman canı: tek ölçek (10 Aralık 2026)

  Line 3108: - **Hata düzeltildi (uygulandı):** run v3'te düşman canı hem kademe büyümesiyle (`RunV3.hp_mult`, `wave_hp`) hem de
```
- GLOB `{"pattern": "game/data/**/*enem*"}`

```
No files found
```
- GLOB `{"pattern": "game/data/*.json"}`

```
game/data/world_v1.json
game/data/vfx_styles_v1.json
game/data/vfx_packfx_v1.json
game/data/vfx_flipbooks_v1.json
game/data/vfx_coverage_v1.json
game/data/unlocks_v1.json
game/data/tutorial_v1.json
game/data/towers_v1.json
game/data/tower_bodies_v2.json
game/data/supporter_bodies_v1.json
game/data/support_projections_v1.json
game/data/structures_v1.json
game/data/shop_v1.json
game/data/rune_mechanics_v1.json
game/data/rune_colors_v4.json
game/data/run_v3.json
game/data/quality_v1.json
game/data/prop_meta.json
game/data/merchants_v4.json
game/data/merchants_v3.json
game/data/merchants_v1.json
game/data/map_v3.json
game/data/keywords_v1.json
game/data/events_v1.json
game/data/curated_builds_v1.json
game/data/camps_v2.json
game/data/biomes_v3.json
game/data/artifacts_v3.json
game/data/artifacts_v1.json
```
- READ `game/docs/DECISIONS.md` lines 2239-2378
- READ `game/docs/DECISIONS.md` lines 2990-3116

**REASONING:**

Now let me look at the design documents under docs/design for enemies v3, camp, wave director etc. Also read the data files camps_v2.json, run_v3.json, map_v3.json, biomes_v3.json, and the mechanics spec's enemy section.

Let me find design docs.

- GLOB `{"pattern": "game/docs/design/**/*"}`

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
… (15 more lines)
```
- READ `game/data/camps_v2.json` lines 1-390

**REASONING:**

Let me read the ENEMIES_V3.md design doc, and the RUN_V3_MASTER_PLAN enemy sections, and run_v3.json.

- READ `game/docs/design/ENEMIES_V3.md` lines 1-123
- READ `game/data/run_v3.json` lines 1-378

**REASONING:**

This is a huge area. Let me get organized. Key files to read fully:

- scripts/enemy.gd (1121 lines)
- scripts/enemy_camps.gd (652)
- scripts/enemy_v3_runtime.gd (223)
- scripts/enemy_auras.gd (33)
- scripts/enemy_support.gd (83)
- scripts/enemy_info.gd (93)
- scripts/enemy_selection.gd (35)
- scripts/enemy_lanes.gd (1003) - big; navigation
- scripts/camp_threat.gd (337)
- scripts/world/wave_director.gd (356)
- scripts/world/world_rules.gd (61)
- scripts/world/campaign.gd (91)
- scripts/run_v3.gd (423)
- game.gd relevant wave sections (3627 lines) - grep for wave composition/spawn.
- data/rune_mechanics_v1.json enemies section
- data/camps_v2.json (read)
- data/run_v3.json (read)
- data/biomes_v3.json
- data/map_v3.json
- rules/python enemy_scaling.py, maybe sim.py
- tests/test_*.gd related to enemies/waves/camps.

Let me read the core scripts first. I'll read enemy.gd fully.

- READ `game/scripts/enemy.gd` lines 1-1069

**REASONING:**

Let me continue reading enemy.gd from 1070.

- READ `game/scripts/enemy.gd` lines 1070-1121

**REASONING:**

Now the mechanics JSON enemy section. Let me grep for "enemies" in rune_mechanics_v1.json and read that section. Also "waves".

- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"enemies\"|\"waves\"|\"scale\"|\"enemy_hp\"|\"hp_base\"|\"stones_per_kill\"|\"per_type_scaling\""}`

```
Found 18 matches
game/data/rune_mechanics_v1.json:
  Line 598:   "stones_per_kill": {

  Line 5233:  "waves": {

  Line 5278:   "hp_base": 22.4,

  Line 5373:   "per_type_scaling": true,

  Line 5651:  "scale": {

  Line 5656:   "enemy_hp": 0.446666666666667

  Line 5734:  "enemies": {

  Line 5848:    "scale": 1.0,

  Line 5953:    "scale": 1.0,

  Line 5988:    "scale": 1.0,

  Line 6023:    "scale": 1.0,

  Line 6051:    "scale": 1.0,

  Line 6086:    "scale": 1.0,

  Line 6114:    "scale": 1.0,

… (7 more lines)
```
- READ `game/scripts/enemy_v3_runtime.gd` lines 1-222

**REASONING:**

Now let's read the mechanics JSON sections: waves (5233-5373), scale (5651-), enemies (5734-...). Let me read those ranges.

- READ `game/data/rune_mechanics_v1.json` lines 5233-5412

**REASONING:**

Long. Let me continue reading waves section around 5413-5650 and then scale/enemies.

- READ `game/data/rune_mechanics_v1.json` lines 5413-5672

**REASONING:**

Now the enemies section 5734 onward. Let me read it fully (5734-6300).

- READ `game/data/rune_mechanics_v1.json` lines 5734-6313

**REASONING:**

Interesting: The mechanics JSON enemies table only has some kinds, and the "new" v3 kinds (splitter etc) are there, but not "mudling"? yes mudling/mudlet are there. Not "rattle", yes there. No "boss" variants? boss is there.

Note the data has normal scaling map 2.2 etc. The DECISIONS "Run v3 düşman canı" says game.enemy_map_index() returns 1 in run v3 so map exponent is disabled. Need to verify in game.gd.

Also note per_type_scaling true: camp = (wave-1)/waves_per_camp, within = (wave-1)%waves_per_camp.

Now read enemy_camps.gd fully.

- READ `game/scripts/enemy_camps.gd` lines 1-651

**REASONING:**

Now wave_director.gd, camp_threat.gd, run_v3.gd, world_rules.gd.

- READ `game/scripts/world/wave_director.gd` lines 1-355
- READ `game/scripts/camp_threat.gd` lines 1-336
- READ `game/scripts/run_v3.gd` lines 1-422
- GREP `{"path": "game/scripts/game.gd", "pattern": "func .*enemy|enemy_map_index|spawn_enemy|func v3_|double_wave|order_wave|wave_gaps|mix_release|wave_plan|hp_mult|enemy_hp"}`

```
Found 41 matches
game/scripts/game.gd:
  Line 253: func _prewarm_enemy_models() -> void:

  Line 1414: func v3_map_modifier(index: int) -> Dictionary:

  Line 1432: func v3_biome(index: int = -1) -> String:

  Line 1440: func v3_state() -> Dictionary:

  Line 1449: func v3_tier() -> int:

  Line 1500: func v3_double_mult() -> float:

  Line 1508: func can_double_wave() -> bool:

  Line 1522: func start_double_wave() -> void:

  Line 1523: 	if not can_double_wave(): return

  Line 1529: func v3_close_gate() -> bool:

  Line 1544: func v3_seal_offers() -> Array:

  Line 1552: func v3_pick_seal() -> Dictionary:

  Line 1559: func v3_apply_seal(seal: Dictionary) -> void:

  Line 1568: func v3_coupon_mult() -> float:

… (53 more lines)
```
- READ `game/scripts/game.gd` lines 1410-1569
- READ `game/scripts/game.gd` lines 1640-2199
- GREP `{"path": "game/scripts/game.gd", "pattern": "leak|enemies|EnemyV3|spawn_stream|streams|enemy_v3|castle_damage|contact", "limit": 120}`

```
Found 72 matches
game/scripts/game.gd:
  Line 18: const EnemyV3 := preload("res://scripts/enemy_v3_runtime.gd")

  Line 119: var enemies: Array = []

  Line 120: var sandbox := false                     # tools/sandbox.gd: endless enemies, unkillable castle, no economy

  Line 121: var castle_leak_debt := 0.0

  Line 127: var step_once := false                   # dev lab "Step": advance one simulation frame while paused               # fractional leak cost under a Stone Skin castle ward (vNext)

  Line 132: var enemy_v3_zones: Array = []

  Line 133: var enemy_v3_portals: Array = []

  Line 134: var enemy_v3_zone_seq := 0

  Line 555: 	# the dying enemy's own contact-shadow node (the batch draws it as a MultiMesh, a different pipeline)

  Line 557: 	EnemyScript._init_contact_shadow()

  Line 576: 	# world events load their packs on first use (rendered probe 4 Dec: the first castle leak cost 136 ms) — play each

  Line 582: 		for ev in ["castle_leak", "camp_cleared", "camp_collapse", "death_wave", "tower_build", "tower_sell", "rune_socket"]:

  Line 804: ## Cells whose centre lies within r tiles of c (a grid disk). Towers target enemies standing in these cells.

  Line 882: ## Game speed only scales the simulation (enemies, towers, combat, world VFX). Engine.time_scale stays 1,

… (115 more lines)
```
- READ `game/scripts/game.gd` lines 960-1289
- READ `game/scripts/game.gd` lines 1289-1408
- GLOB `{"pattern": "game/rules/python/*"}`

```
game/rules/python/v3_mods.py
game/rules/python/summon_decay.py
game/rules/python/sim_statuses.py
game/rules/python/sim_routes.py
game/rules/python/sim_geometry.py
game/rules/python/sim.py
game/rules/python/scenarios.json
game/rules/python/rune_modes.py
game/rules/python/resolver.py
game/rules/python/report.py
game/rules/python/quality.py
game/rules/python/measure_v2.py
game/rules/python/mana_economy_report.py
game/rules/python/golem_defense.py
game/rules/python/enemy_v3.py
game/rules/python/enemy_support.py
game/rules/python/enemy_scaling.py
game/rules/python/enemy_auras.py
game/rules/python/data_override.py
game/rules/python/crit.py
game/rules/python/camp_threat.py
game/rules/python/balance.py
game/rules/python/artifacts.py
```
- GREP `{"path": "game/rules/python", "pattern": "def scaled_stats|on_death_children|summon|tower_pulse|portal|armadillo|first_hit"}`

```
Found 100 matches
game/rules/python/v3_mods.py:
  Line 177:     summon = mini or bool(getattr(ctx, "summon_attack", False))

  Line 185:         "summon": summon,


game/rules/python/golem_defense.py:
  Line 7: import summon_decay

  Line 31:     hp = params['hp'] * world.summon_hp_scale * v3_mods.golem_hp_mult(world)

  Line 37:     summon_decay.start(state, SPEC, params['life'])

  Line 43:     alive = summon_decay.step(state, dt)

  Line 59:     radius = SPEC['summon_defense']['contact_radius_tiles']

  Line 65:     contact_window = max(0.01, float(SPEC['summon_defense'].get('contact_window_s', 1.0)))

  Line 71:             dps = SPEC['enemies'].get(e.kind, {}).get('contact_dps', 0) * world.summon_hp_scale

  Line 94:         window = max(.01, float(SPEC['summon_defense'].get('contact_window_s', 1.0)))


game/rules/python/summon_decay.py:
  Line 5:     return life * float(spec['summon_decay']['stretch'])

  Line 10:     hp = float(state.get('max_hp', spec['summon_decay']['hive_hp']))

… (192 more lines)
```
- READ `game/rules/python/enemy_scaling.py` lines 1-47
- READ `game/rules/python/enemy_v3.py` lines 1-218
- GREP `{"path": "game/docs/design/run_v3/BALANCE.md", "pattern": "^#|düşman|enemy|Enemy|dalga|wave|tier|kademe|hp|HP"}`

```
Found 53 matches
game/docs/design/run_v3/BALANCE.md:
  Line 1: # Koşu v3 — denge ve sayılar (Claude, 7 Aralık 2026)

  Line 9: - İnanç Ağacı güç verdiği için düşmanlar ve dalgalar bugünden zordur. Koşu erken bitebilir.

  Line 14: ## 1. Referans gerçekler (veriden)

  Line 19: | Düşman taban hızı | 1 karo/sn | `reference.wave.speed_tiles_s` |

  Line 20: | Dalga canı tabanı | 22,4 × 1,09 (ilk dalga), dalga başına ×1,1761 | `waves.hp_base / hp_growth / initial_hp_mult` |

  Line 26: | Dalga temizleme | 50 + 5 × dalga + 100 (katlanmış geri sayım geliri) | `economy.wave_clear_mana` |

  Line 31: ## 2. Koşu ve harita sayıları

  Line 41: - **Normal harita:** 2 kamp, 5 dalga. Sıra: A · B · A+B · A★ · B★ (★ = kampın şampiyonu).

  Line 42: - **Boss haritası:** 1 kale, 6 dalga. Sıra: K · K · K · K · K · K★ (savaş beyi).

  Line 43: - Toplam 33 dalga, hedef ≈ 35–45 dk.

  Line 48: ## 3. Düşmanlar

  Line 50: ### 3.1 Türler

  Line 51: Oranlar `normal` türe göredir. Can mutlak değil: dalga canı × tür oranı.

  Line 69: ### 3.2 Elit ve şampiyon

… (77 more lines)
```
- GREP `{"path": "game/docs/design/RUN_V3_MASTER_PLAN.md", "pattern": "^#|düşman|enemy|Enemy|dalga|wave|kamp|camp"}`

```
Found 51 matches
game/docs/design/RUN_V3_MASTER_PLAN.md:
  Line 1: # RuneCraft Koşu v3 — ana plan (Claude, 7 Aralık 2026, revizyon 2)

  Line 9: | `docs/design/run_v3/BALANCE.md` | Bütün sayılar: düşmanlar, dalgalar, kademe, ekonomi, lanetler, İnanç; tek dosyada ayar anahtarları |

  Line 25: ## 0. Kullanıcı kararları

  Line 27: ### 6 Aralık

  Line 36: | K7 | Açılış dalgaları **tohumlu şablonlardan**. |

  Line 42: ### 7 Aralık

  Line 51: | K18 | Her kamp şampiyonu **2 ödül** verir: mana/taş + eser. |

  Line 69: | K36 | Ağaç güç verdiği için **düşmanlar, dalgalar, oyun zorlaşır**; koşular hızlı bitebilir. Ağaçla hızlı ilerlenebilmeli. |

  Line 75: | K42 | **Düşman sayısı artar** ("oyunda çok az"): dalga bütçeleri × 1,6, düşman başına can × 0,8 (`BALANCE.md` § 4). |

  Line 83: Model A (2 Ara) aynen sürer: sınırsız hazırlık, elle dalga başlatma, savaş otomatik, taktik duraklatma yok.

  Line 88: ## 1. Tasarım ilkeleri

  Line 94: 3. **Bir seferde tek yenilik.** İki koşu arasında en çok 1 yeni mekanik açılır; haritada en çok 1 yeni düşman.

  Line 103: ## 2. Koşu iskeleti

  Line 122:   arazi, öğeler, kamp türleri, varsa yeni düşman.

… (73 more lines)
```
- READ `game/docs/design/run_v3/BALANCE.md` lines 1-125
- GREP `{"path": "game/scripts", "pattern": "RunV3\\.champion|champion_leak|hp_override|bestiary\\.hp|\\.champions"}`

```
Found 12 matches
game/scripts/enemy_camps.gd:
  Line 216: 			outcomes[primary].champions_expected = int(outcomes[primary].champions_expected) + int(outcomes[id].champions_expected)

  Line 266: 		var champion: Dictionary = data.champions[data.archetypes[c.archetype].champion]

  Line 383: 			if int(target.champions_killed) >= expected and int(target.get("champions_leaked", 0)) == 0:

  Line 404: 				var ch := RunV3.champion(str(c.archetype))

  Line 410: 				offers.append({"id": id, "champion": data.champions[data.archetypes[c.archetype].champion], "relic": true,

  Line 419: 			offers.append({"id": id, "champion": data.champions[data.archetypes[c.archetype].champion],


game/scripts/run_v3.gd:
  Line 95: 	return cfg().champions.get(camp_type, cfg().champions.camp)

  Line 99: static func champion_leak(camp_type: String, hp_left_frac: float) -> int:


game/scripts/bazaar_v3.gd:
  Line 1095: 	var size := str(cfg().showcase.champion_pack.get(archetype, RunV3.champion(archetype).get("pack", "small")))


game/scripts/game.gd:
  Line 1106: 		cost = float(RunV3.champion_leak(arch, float(e.hp) / maxf(1.0, float(e.max_hp))))

  Line 2073: 			var champion: Dictionary = camps.data.champions[champion_type]

… (3 more lines)
```
- GREP `{"path": "game/tests", "pattern": "v3_stats|enemy|wave|camp|champion", "include": "*.gd", "limit": 100}`

```
Found 100 matches
game/tests/player_smoke.gd:
  Line 9: var wave_three: Dictionary = {}

  Line 58: func finish_camp_decisions() -> void:

  Line 63: 	check(s.stop != "structure_choice", "all campaign decisions resolve")

  Line 108: 	for row in result.results: check(row.ok, "first-wave setup " + str(row.action))

  Line 110: 	check(s.game.wave == 1 and s.game.wave_state == "build" and s.game.castle_hp > 0, "first wave completed alive")

  Line 111: 	print("SMOKE_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " mana=", s.game.mana)

  Line 115: 	for wave in range(2, 7):

  Line 116: 		match wave:

  Line 143: 		await finish_camp_decisions()

  Line 144: 		check(s.game.wave == wave and s.game.wave_state == "build" and s.game.castle_hp > 0, "wave %d completed alive" % wave)

  Line 146: 		print("SMOKE_WAVE ", s.game.wave, " hp=", s.game.castle_hp, " mana=", s.game.mana, " stones=", s.game.stones)

  Line 147: 		if wave == 3:

  Line 148: 			wave_three = s.game.serialize()

  Line 150: 			check(s.game.save_game("res://tests/artifacts/player-smoke-native.json"), "real save at third wave")

… (186 more lines)
```
- GLOB `{"pattern": "game/tests/**/*v3*"}`

```
game/tests/test_crafting_v3_ui.gd
game/tests/test_crafting_v3_runtime.gd
game/tests/test_crafting_v3_minis.gd
game/tests/test_crafting_v3_legacy.gd
game/tests/test_crafting_v3_compiler.gd
game/tests/test_bazaar_v3.gd
game/tests/test_bazaar_ui_v3.gd
game/tests/test_events_v3.gd
game/tests/test_enemies_v3_director.gd
game/tests/test_enemies_v3.gd
game/tests/test_crit_v3.gd
game/tests/test_layout_v3.gd
game/tests/test_faith_tree_v3.gd
game/tests/test_mechanics_v3.gd
game/tests/test_v3_artifacts.gd
game/tests/test_trees_v3.gd
game/tests/test_spec_v3_effects.gd
game/tests/test_run_v3_live.gd
game/tests/test_run_v3_flow.gd
game/tests/test_run_v3_director.gd
game/tests/test_v3_seals.gd
game/tests/test_v3_models.gd
game/tests/test_v3_biomes.gd
game/tests/test_v3_stats.gd
game/tests/test_v3_terrain.gd
game/tests/test_vfx_v3_batch.gd
game/tests/test_vfx_v3_all.gd
game/tests/test_vfx_v3_fire.gd
game/tests/ui/run_crafting_v3.gd
game/tests/manual/run_crafting_v3_runtime.gd
… (9 more lines)
```
- GLOB `{"pattern": "game/tests/**/*enem*"}`

```
game/tests/test_enemy_flow.gd
game/tests/test_enemy_feel.gd
game/tests/test_enemy_camps.gd
game/tests/test_enemy_batch.gd
game/tests/test_enemies_v3_director.gd
game/tests/test_enemies_v3.gd
game/tests/test_enemy_lanes.gd
game/tests/test_enemy_info.gd
game/tests/test_enemy_fx.gd
game/tests/test_enemy_support.gd
game/tests/test_enemy_v2.gd
game/tests/python/test_enemies_v3.py
game/tests/python/test_enemy_v2.py
game/tests/python/test_enemy_support.py
```
- GLOB `{"pattern": "game/tests/**/*camp*"}`

```
game/tests/python/test_phase2_camp_contract.py
game/tests/test_campaign.gd
game/tests/test_phase2_camp_contract.gd
game/tests/test_enemy_camps.gd
game/tests/test_camp_spread.gd
game/tests/test_camp_spacing.gd
```
- GLOB `{"pattern": "game/tests/**/*wave*"}`

```
game/tests/test_waves.gd
game/tests/test_army_waves.gd
```
- READ `game/tests/test_v3_stats.gd` lines 1-983
- READ `game/tests/test_enemies_v3.gd` lines 1-229
- READ `game/tests/test_enemies_v3_director.gd` lines 1-128
- READ `game/tests/test_run_v3_director.gd` lines 1-38
- READ `game/tests/test_v3_seals.gd` lines 1-513
- READ `game/tests/test_run_v3_live.gd` lines 1-96
- GREP `{"path": "game/scripts/world/road_net.gd", "pattern": "attacks_total|threat_class|composition|archetype|rank_on_road|linked_camp|attack"}`

```
Found 20 matches
game/scripts/world/road_net.gd:
  Line 120: 			_add_director_camp(net, road, net.roads[road].principal.slice(0, int(row.length)), str(row.archetype), data)

  Line 121: 			net.camps[-1].merge({"rank_on_road": 0, "retries": 0, "seen_kinds": [], "composition": row.profile})

  Line 161: 			var archetype := "camp" if branch_route.size() * 2 <= principal.size() else "town"

  Line 162: 			_add_interim_camp(net, road.id, branch_route, archetype, cfg, rng)

  Line 192: static func _add_director_camp(net: Dictionary, road: int, route: Array[Vector2i], archetype: String, data: Dictionary) -> void:

  Line 194: 	var rules: Dictionary = data.archetypes[archetype]

  Line 197: 	net.camps.append({"id": id, "cell": route[0], "road": road, "route": id, "archetype": archetype,

  Line 198: 		"attacks_total": int(rules.attacks), "attacks_left": int(rules.attacks), "local_attack": 0,

  Line 199: 		"threat_class": float(rules.threat), "discovered": false, "status": "waiting"})

  Line 212: 			camps[rank]["rank_on_road"] = rank

  Line 217: 			var na: int = data.archetypes[a.archetype].profiles.size()

  Line 218: 			var nb: int = data.archetypes[b.archetype].profiles.size()

  Line 222: 			var pool: Array = data.archetypes[camp.archetype].profiles.duplicate()

  Line 226: 			for i in camps.size(): camps[i].composition = choices[i][0]

… (11 more lines)
```
- READ `game/scripts/world/strip_net.gd` lines 1-89
- GREP `{"path": "game/scripts", "pattern": "escort"}`

```
Found 25 matches
game/scripts/camp_threat.gd:
  Line 136: 	return _draw(template, float(attack.total), champion, attack.champion.get("escorts", []),

  Line 140: static func _draw(template: Dictionary, target_budget: float, champion: float, escorts: Array,

  Line 170: 		for escort: String in escorts:

  Line 171: 			troops.append(escort)

  Line 172: 			current_threat += float(threat_values[escort])

  Line 173: 			if special_counts.has(escort): special_counts[escort] += 1

  Line 174: 			if str(tiers.get(escort, "")) == "S": s_kinds[escort] = true

  Line 175: 			if str(tiers.get(escort, "")) in ["S", "A"]: sa_power += float(threat_values[escort])

  Line 319: 		for escort: String in escorts: troops.erase(escort)

  Line 322: 		for escort: String in escorts:

  Line 323: 			troops.insert(at, escort)


game/scripts/enemy_camps.gd:
  Line 223: ## active seal modifiers (fast_swarm, shield_escort, double_champion, two_entries).

  Line 231: 	var has_shield_escort := RunV3.seal_has(seal_mods, "shield_escort")

… (29 more lines)
```
- GREP `{"path": "game/tests", "pattern": "escort|champion.*hp|\\.hp.*champion", "include": "*.gd"}`

```
Found 28 matches
game/tests/test_enemy_lanes.gd:
  Line 13: 	g.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}


game/tests/test_enemies_v3_director.gd:
  Line 27: 						"champion": {"escorts": ["brute", "brute"]}}

  Line 48: 	t.check(valid_composition, "director limits distinct S kinds across camps and S/A actual power, including escorts")

  Line 118: 						"champion": {"escorts": ["brute", "brute"]}}


game/tests/test_enemies_v3.gd:
  Line 207: 			var attack := {"total": 50.0, "regular": 50.0, "champion": {"escorts": []}, "index": 2}


game/tests/test_director_v1.gd:
  Line 246: 		"leaked camp champion deals heavy archetype-scaled castle damage", "lost=%d expected=%d" % [hp_before - game.castle_hp, expected_boss_dmg])


game/tests/test_army_waves.gd:
  Line 12: 	g.campaign.cfg.ramp.boss = {"hp": 1.0, "escort": 1.0}


game/tests/ui/capture_playtest_1209.gd:
  Line 181: 	tr_ui.open(2, {"tier_add": 1, "mods": ["fast_swarm", "shield_escort"]}, RunV3.biome_def("mountain"))


game/tests/test_army_ranks.gd:
… (47 more lines)
```
- READ `game/scripts/enemy_auras.gd` lines 1-32
- READ `game/scripts/enemy_support.gd` lines 1-82
- READ `game/scripts/enemy_info.gd` lines 1-92
- READ `game/scripts/enemy_selection.gd` lines 1-34
- READ `game/scripts/world/campaign.gd` lines 1-90
- READ `game/scripts/world/world_rules.gd` lines 1-60
- GREP `{"path": "game/scripts/enemy_lanes.gd", "pattern": "^func |^static func |^const |^var |^##"}`

```
Found 100 matches
game/scripts/enemy_lanes.gd:
  Line 2: ## Runtime navigation only. `s` remains centre-route distance in tiles, including forced moves.

  Line 3: ## One-tile paths fit three 0.16-tile-spaced lanes; model footprints stay within the tile union.

  Line 4: const RoadRoute := preload("res://scripts/world/road_route.gd")

  Line 5: const PerfS := preload("res://scripts/perf_sections.gd")

  Line 6: const COUNT := 3

  Line 7: const OFFSET := 0.16

  Line 8: const MIN_GAP := 0.16

  Line 9: const MODEL_SCALE := 0.28

  Line 10: const CORNER_RADIUS := 0.4

  Line 11: const RADII := {"normal": 0.062, "fast": 0.053, "brute": 0.088, "boss": 0.126}

  Line 12: const STEERING_PER_BUCKET := 12

  Line 13: const CORE_RATIO := 0.65 # 35% of each radius may interpenetrate, never the centres

  Line 14: const MAX_OFFSET := 0.282 # existing largest rank envelope, inside the one-tile path

  Line 15: const CORE_CELL := 0.4 # world units; swept local grid bounds dense work

… (174 more lines)
```
- READ `game/scripts/enemy_lanes.gd` lines 1-240
- READ `game/scripts/enemy_lanes.gd` lines 241-350
- GREP `{"path": "game/scripts/combat.gd", "pattern": "walking_distance|after_move|force_advance|func move|bleed|first_hit"}`

```
Found 23 matches
game/scripts/combat.gd:
  Line 31: const DOTS := ["burn", "poison", "bleed", "imprint"]

  Line 706: 	# a Mana Siphon on an effect event that deals no damage (status applied, threshold, push, bleed step — host

  Line 849: ## applied, a mark, a stun, a threshold discharge, a freeze, a bleed step, a push) carries the effect that fired it,

  Line 1040: 		if shield_dmg > 0.0 and game.has_method("on_enemy_first_hit"): game.on_enemy_first_hit(e)

  Line 1078: 	if real > 0.0 and game.has_method("on_enemy_first_hit"): game.on_enemy_first_hit(e)

  Line 1405: func move(e, dist: float, forced: bool, event_budget = null) -> void:

  Line 1408: 		dist = preload("res://scripts/enemy_v3_runtime.gd").walking_distance(game, e, dist)

  Line 1428: 		if forced and e.navigation.has_method("force_advance"):

  Line 1429: 			dist = e.navigation.force_advance(e, -dist)

  Line 1440: 	_after_move(e, dist, forced, event_budget)

  Line 1442: 		preload("res://scripts/enemy_v3_runtime.gd").after_move(game, e, start_s)

  Line 1445: func move_route(e, delta_s: float, ctx: Dictionary) -> float:

  Line 1449: func _after_move(e, dist: float, forced: bool, event_budget = null, route_ctx: Dictionary = {}) -> void:

  Line 1460: 		if key.begins_with("bleed|"):

… (17 more lines)
```
- READ `game/scripts/combat.gd` lines 1390-1519
- GREP `{"path": "game/scripts/vfx/enemy_fx.gd", "pattern": "func enemy_aura|func enemy_aura_stop|func aura_mark|func zone|func portal|func cast_pose|func raise|func split_burst|func first_hit_curl|func tower_slow|func tower_stop|_auras|aura"}`

```
Found 54 matches
game/scripts/vfx/enemy_fx.gd:
  Line 25: var _auras: Dictionary = {}       # enemy instance id -> {enemy, kind, radius, band, decal}

  Line 44: func enemy_aura(enemy: Node3D, status: String, radius_tiles: float = -1.0) -> bool:

  Line 48: 	var radius := _aura_radius(enemy, radius_tiles)

  Line 49: 	var current: Dictionary = _auras.get(id, {})

  Line 53: 			_resize_aura(current, radius)

  Line 56: 		_drop_aura(id)

  Line 70: 	var decal: MeshInstance3D = kit.take("plane", kit.aura_mat(color, 0.13, 48.0, 0.012))

  Line 76: 	_auras[id] = {"enemy": enemy, "kind": status, "radius": radius, "band": band, "decal": decal}

  Line 85: func enemy_aura_stop(enemy: Node3D) -> void:

  Line 88: 	_drop_aura(int(enemy.get_instance_id()))

  Line 95: func aura_mark(enemy: Node3D, status: String, on: bool) -> bool:

  Line 120: func zone(at: Vector3, zone_type: String, radius_tiles: float, dur: float) -> bool:

  Line 127: func portal_pair(a: Vector3, b: Vector3, dur: float) -> int:

  Line 148: func portal_close(id: int) -> void:

… (79 more lines)
```
- GREP `{"path": "game/scripts/combat.gd", "pattern": "on_enemy_killed|func kill|alive = false|e\\.alive"}`

```
Found 16 matches
game/scripts/combat.gd:
  Line 353: 	return game.enemies.filter(func(e): return e.alive and not e.leaked)

  Line 369: 		if not e.alive or e.leaked or exclude.has(e.eid):

  Line 549: 	if not e.alive and float(ctx.event_damage) <= 0.0 and not has_positional and not killed_here:

  Line 570: 	var was_alive: bool = e.alive

  Line 598: 		if not e.alive and o.family not in ["ManaSiphon", "OnKill", "Link"] and not _target_independent(o, ctx):

  Line 668: 					if str(o.params.get("tick_slot", "")) == "trail" and e.alive:

  Line 719: 		if o.family == "OnKill" and (was_alive or int(ctx.get("killed_target", -1)) == int(e.eid)) and not e.alive:

  Line 956: 	if not e.alive or amount <= 0.0:

  Line 1159: func kill(e, ctx: Dictionary) -> void:

  Line 1161: 	e.alive = false

  Line 1171: 	game.on_enemy_killed(e)

  Line 1457: 		if not e.alive or not e.st.has(key):

  Line 1493: 			while v.acc >= 1.0 and e.alive and e.st.has(key):

  Line 1541: 	if not e.alive:

… (3 more lines)
```
- READ `game/scripts/combat.gd` lines 1130-1199
- GREP `{"path": "game", "pattern": "hp_override"}`

```
Found 1 matches
game/data/run_v3.json:
  Line 230:     "hp_override": {
```
- GREP `{"path": "game", "pattern": "max_new_per_map|intro_budget_keep|known_after_kills|double_wave_bonus|stones_per_kill_scale"}`

```
Found 17 matches
game/tools/events_v2_build.py:
  Line 122:         [("Haritayı incele", "Study the map", {}, [{"type": "wave_preview", "waves": 2, "double_wave_bonus_add": 0.1}], [], {}),


game/scripts/run_v3.gd:
  Line 199: 	if int(row.get("kills", 0)) >= int(cfg().wave.known_after_kills): return "known"


game/docs/research/BALANCE_CALC_V1.md:
  Line 46:   (+ şampiyon boss/refakatçileri). Tanıtım dalgası (2. dalga) bütçesi ×0,7 (`intro_budget_keep`),

  Line 142:   (`RunV3.wave_clear_mana/kill_mana`, `stones_per_kill_scale`) çağıranı bulunamadı.


game/tools/balance_calc/model.py:
  Line 314:     the intro wave budget is x intro_budget_keep with the intro kind swapped

  Line 324:         total_budget *= float(RUN["wave"]["intro_budget_keep"])

  Line 921:       wave_clear (45+10n) x money_mult, stones x stones_per_kill_scale (0.5)."""

  Line 935:         stones = demand["stones_from_kills"] * e.get("stones_per_kill_scale", 1.0)


game/scripts/events.gd:
  Line 1626: 			if float(eff.get("double_wave_bonus_add", 0.0)) > 0.0:

  Line 1627: 				wl.append({"text": T.t("ev3_fx_double_bonus", {"p": _pct(1.0 + float(eff.double_wave_bonus_add))}), "tone": "gain", "icon": icon})

… (19 more lines)
```
- READ `game/scripts/events.gd` lines 1600-1645
- GREP `{"path": "game/scripts", "pattern": "double_wave_bonus_add|double_wave_bonus"}`

```
Found 2 matches
game/scripts/events.gd:
  Line 1626: 			if float(eff.get("double_wave_bonus_add", 0.0)) > 0.0:

  Line 1627: 				wl.append({"text": T.t("ev3_fx_double_bonus", {"p": _pct(1.0 + float(eff.double_wave_bonus_add))}), "tone": "gain", "icon": icon})
```
- GREP `{"path": "game/scripts/world_builder.gd", "pattern": "camp_curves|entry_s|castle_pos|curve"}`

```
Found 27 matches
game/scripts/world_builder.gd:
  Line 3: ## voxel-grid props, castle, path curve and the decorative apron around the map.

  Line 21: var curve := Curve3D.new()

  Line 22: var camp_curves: Array[Curve3D] = []

  Line 23: var road_curves: Array[Curve3D] = []

  Line 30: var castle_pos := Vector3.ZERO

  Line 103: ## Build the logical grid and curve without constructing presentation nodes.

  Line 113: 			camp_curves.append(RoadRoute.create(m.road_net.routes[camp.route], camp.road))

  Line 117: 			road_curves.append(RoadRoute.create(route, road.id))

  Line 118: 		curve = road_curves[0]

  Line 129: 		_build_curve(m.path)

  Line 132: 			curve.add_point(cell_to_world(c))

  Line 133: 		curve.bake_interval = 0.1

  Line 211: func _build_curve(path: Array) -> void:

  Line 212: 	curve.clear_points()

… (25 more lines)
```
- GREP `{"path": "game/scripts/world/world_runtime.gd", "pattern": "entry_s|entry_cell|func entry"}`

```
Found 3 matches
game/scripts/world/world_runtime.gd:
  Line 145: func entry_s(n: int) -> float:

  Line 149: func entry_cell(n: int) -> Vector2i:

  Line 165: 	var c := entry_cell(n)
```
- READ `game/scripts/world/road_route.gd` lines 1-56
- READ `game/scripts/world/world_runtime.gd` lines 130-174
- GREP `{"path": "game/scripts", "pattern": "RoadRoute\\.progress"}`

```
Found 7 matches
game/scripts/tower.gd:
  Line 567: 			var sa := Targeting.RoadRoute.progress(a)

  Line 568: 			var sb := Targeting.RoadRoute.progress(b)


game/scripts/game.gd:
  Line 1008: 				keys[i] = [-RoadRoute.progress(movers[i]), int(movers[i].eid), i]


game/scripts/targeting.gd:
  Line 45: 				var at := RoadRoute.progress(e)

  Line 46: 				var best_at := RoadRoute.progress(best)


game/scripts/support/support_coverage.gd:
  Line 195: 			var sa: float = float(a[0].attacks) if mode == "ally" else RoadRoute.progress(a[0])

  Line 196: 			var sb: float = float(b[0].attacks) if mode == "ally" else RoadRoute.progress(b[0])
```
- GREP `{"path": "game/scripts/world/strip_gen.gd", "pattern": "two_entries|K2|camp_archetypes|camps|id.*K|linked"}`

```
Found 26 matches
game/scripts/world/strip_gen.gd:
  Line 63: 	var two_entries: bool = kind == "boss" and _has_seal(seal_mods, "two_entries")

  Line 64: 	var req_camps: Array = v3_req.get("camps", []) if v3_req.get("camps") is Array else []

  Line 65: 	var boss_two_camps: bool = kind == "boss" and req_camps.size() >= 2

  Line 73: 	# B2 save compatibility: legacy boss saves without `v3_map.camps` keep the 1-camp boss topology (`_build_boss_topology`);

  Line 74: 	# new v3 boss runs pass `camps: ["camp", "fortress"]` and get the two-camp boss layout.

  Line 77: 		if two_entries:

  Line 78: 			topo = _build_boss_two_entries_topology(sw, sh, template, rng, false)

  Line 79: 		elif boss_two_camps:

  Line 80: 			topo = _build_boss_two_entries_topology(sw, sh, template, rng, true)

  Line 105: 	var camps: Array[Dictionary] = []

  Line 108: 	for raw_camp: Dictionary in topo.camps:

  Line 116: 		camps.append({"id": str(raw_camp.id), "cell": route[0], "route": route})

  Line 118: 	var path: Array[Vector2i] = camps[0].route.duplicate()

  Line 169: 	for camp: Dictionary in camps:

… (23 more lines)
```
- GREP `{"path": "game/scripts", "pattern": "attacks_total"}`

```
Found 16 matches
game/scripts/enemy_camps.gd:
  Line 44: 			camp["waves_left"] = camp.attacks_total

  Line 127: 	var number := int(camps[id].attacks_total) - int(camps[id].attacks_left) + camp_waves[id].find(n) + 1

  Line 128: 	return {"camp": id, "number": number, "final": number == int(camps[id].attacks_total)}

  Line 270: 			"index": int(c.attacks_total) - int(c.attacks_left) + 1}

  Line 616: 			camps[id].local_attack = int(camps[id].attacks_total) - int(camps[id].attacks_left)


game/scripts/telemetry.gd:
  Line 287: 				"attacks_left": int(c.get("attacks_left", 0)), "attacks_total": int(c.get("attacks_total", 0)),


game/scripts/artifacts.gd:
  Line 499: 			var att := int(game.camps.camps[camp_id].get("attacks_total", 1))


game/scripts/save_system.gd:
  Line 175: 			if int(states[id].attacks_left) > int(camps[id].attacks_total): return {"error": "director attack count mismatch"}


game/scripts/run_v3.gd:
  Line 178: ## How many times each camp attacks on this map (its attacks_total).


game/scripts/world/front_markers.gd:
… (19 more lines)
```
- GREP `{"path": "game/tests", "pattern": "attacks_total"}`

```
Found 17 matches
game/tests/world/road_invariants.gd:
  Line 111: 		check.call("roads_camp_state", camp.attacks_total in [2, 3, 4, 5] and camp.attacks_left == camp.attacks_total


game/tests/test_director_v1.gd:
  Line 59: 		{"road": 0, "archetype": "camp", "attacks_total": 3, "attacks_left": 2, "threat_class": 1.0},

  Line 60: 		{"road": 0, "archetype": "outpost", "attacks_total": 2, "attacks_left": 1, "threat_class": 0.75},

  Line 61: 		{"road": 1, "archetype": "town", "attacks_total": 4, "attacks_left": 4, "threat_class": 1.3}]

  Line 72: 			"archetype": "outpost", "composition": "swarm", "attacks_left": 1, "attacks_total": 2,

  Line 88: 			"attacks_left": 1, "attacks_total": 2, "status": "waiting", "retries": 0},

  Line 90: 			"attacks_left": 2, "attacks_total": 3, "status": "waiting", "retries": 0}]

  Line 169: 	t.check(card.get("attacks_left") == hidden.attacks_total and card.get("status") == "standing"

  Line 170: 		and T.has("director_attacks_left") and text.contains(T.t("director_attacks_left", {"n": hidden.attacks_total}))

  Line 323: 	var used: int = game.camps.camps.reduce(func(total, c): return total + int(c.attacks_total) - int(c.attacks_left), 0)


game/tests/test_roads_v1.gd:
  Line 169: 	for camp: Dictionary in game.map.road_net.camps: total += int(camp.attacks_total)


game/tests/test_gameplay_v2_stage_e.gd:
… (17 more lines)
```
- READ `game/tests/test_roads_v1.gd` lines 140-200
- READ `game/tests/test_playtest_1209_gameplay.gd` lines 250-291
- GREP `{"path": "game/scripts", "pattern": "enemy_slow_attack|enemy_slow_until|enemy_stopped_until"}`

```
Found 13 matches
game/scripts/tower.gd:
  Line 59: var enemy_slow_attack := 0.0

  Line 60: var enemy_slow_until := -1.0

  Line 61: var enemy_stopped_until := -1.0

  Line 469: 	if game != null and game.now < enemy_stopped_until:

  Line 471: 	if game != null and game.now < enemy_slow_until and enemy_slow_attack > 0.0:

  Line 624: 	if game.now < enemy_stopped_until:

  Line 628: 	var attack_dt := dt * (1.0 - clampf(enemy_slow_attack, 0.0, 0.95))


game/scripts/enemy_v3_runtime.gd:
  Line 15: 		tower.enemy_slow_attack = 0.0

  Line 16: 		tower.enemy_slow_until = -1.0

  Line 26: 			var on := float(tower.enemy_slow_attack) > 0.0

  Line 84: 		tower.enemy_slow_attack = maxf(float(tower.enemy_slow_attack), float(cfg.get("value", 0.0)))

  Line 85: 		tower.enemy_slow_until = game.now + dt

  Line 128: 			tower.enemy_stopped_until = maxf(float(tower.enemy_stopped_until), game.now + float(cfg.get("duration", 1.2)))
```
- GREP `{"path": "game/scripts/tower.gd", "pattern": "enemy_slow|enemy_stopped|enemy_status_icon"}`

```
Found 8 matches
game/scripts/tower.gd:
  Line 59: var enemy_slow_attack := 0.0

  Line 60: var enemy_slow_until := -1.0

  Line 61: var enemy_stopped_until := -1.0

  Line 468: func enemy_status_icon_id() -> String:

  Line 469: 	if game != null and game.now < enemy_stopped_until:

  Line 471: 	if game != null and game.now < enemy_slow_until and enemy_slow_attack > 0.0:

  Line 624: 	if game.now < enemy_stopped_until:

  Line 628: 	var attack_dt := dt * (1.0 - clampf(enemy_slow_attack, 0.0, 0.95))
```
- READ `game/scripts/tower.gd` lines 455-499
- READ `game/scripts/tower.gd` lines 610-654
- GREP `{"path": "game/scripts", "pattern": "armor_add|RunV3\\.hp_mult|RunV3\\.count_mult|RunV3\\.tier\\("}`

```
Found 9 matches
game/scripts/enemy_camps.gd:
  Line 244: 	var total := RunV3.budget(index, n) * RunV3.count_mult(k) * (float(w.intro_budget_keep) if intro_now else 1.0)


game/scripts/structures.gd:
  Line 281: 		var total_tier := RunV3.tier(next_idx, cur_add + t_add, start_tier)


game/scripts/run_v3.gd:
  Line 53: static func armor_add(k: int) -> float:

  Line 55: 	return minf(float(t.armor_add) * (k - 1), float(t.armor_cap))


game/scripts/game.gd:
  Line 1451: 	return RunV3.tier(int(campaign.run.map_index), int(v.seal_add), int(v.start_tier))

  Line 1608: 	var k := RunV3.tier(int(campaign.run.map_index))

  Line 1935: ## by tier in wave_hp() (RunV3.hp_mult), so its per-type map exponent stays at map 1 — before 10 Dec 2026 both applied

  Line 1962: 		return RunV3.hp_mult(v3_tier(), n) * RunV3.seal_value(v3_state().get("seal_mods", []), "hp_mult", 1.0)   # run v3 (BALANCE §3.3) x seal


game/scripts/events.gd:
  Line 1034: 	return RunV3.tier(_current_map_index(), int(v3.get("seal_tier_add", 0)), int(v3.get("start_tier", 0)))
```
- GREP `{"path": "game/scripts", "pattern": "armor.*tier|tier.*armor|v3_armor|armor_mult"}`

```
No matches found
```
- GREP `{"path": "game/tests", "pattern": "armor_add|armor.*tier|tier.*armor"}`

```
Found 8 matches
game/tests/test_save.gd:
  Line 189: 	bad.armory[0] = {"passive": "unknown", "tier": 1}


game/tests/test_vn3_body_items.gd:
  Line 85: 	d.armory[pi] = {"passive": "momentum", "tier": 1}


game/tests/test_towers.gd:
  Line 180: 	legacy_shape.armory[2] = {"passive": "chain_master", "tier": 4}

  Line 186: 		"tier": func(b): b.armory[2].tier = 6,

  Line 187: 		"fractional tier": func(b): b.armory[2].tier = 2.5,


game/tests/python/test_balance_calc.py:
  Line 42:     def test_armor_add_variant_increases_ehp(self):

  Line 44:         padded = M.enemy_ehp("brute", M.wave_hp_base(6, 1), 1, 6, "actual", with_armor_add=True)

  Line 46:         self.assertGreater(M.armor_add_v3(7), M.armor_add_v3(1))
```
- GREP `{"path": "game/scripts/save_system.gd", "pattern": "camps|director|wave_armies|completed_wave"}`

```
Found 20 matches
game/scripts/save_system.gd:
  Line 62: 		"camps": game.camps.serialize(game.wave - 1 if mid_wave else game.wave),

  Line 170: 	if generated.has("road_net") and d.get("camps", {}).has("states"):

  Line 171: 		var states: Array = d.camps.states

  Line 172: 		var camps: Array = generated.road_net.camps

  Line 173: 		if states.size() != camps.size(): return {"error": "director camp map mismatch"}

  Line 174: 		for id in camps.size():

  Line 175: 			if int(states[id].attacks_left) > int(camps[id].attacks_total): return {"error": "director attack count mismatch"}

  Line 446: 	var camps: Array

  Line 453: 		camps = []

  Line 465: 		camps = []

  Line 466: 		for entry in preload("res://scripts/enemy_camps.gd").placement_entries(preview):

  Line 469: 			var reserved := preload("res://scripts/camp_dressing.gd").build(preview, null, float(entry.s), cell, camps.size())

  Line 470: 			camps.append({"cells": reserved})

  Line 474: 		camps = game.camps.camps

… (11 more lines)
```
- READ `game/rules/python/camp_threat.py` lines 1-280
- GREP `{"path": "game/scripts/intro_director.gd", "pattern": "func enemy|bestiary|seen_intros|_offer|RunV3"}`

```
Found 16 matches
game/scripts/intro_director.gd:
  Line 9: const RunV3 := preload("res://scripts/run_v3.gd")

  Line 35: 		var stored = game.account.data.get("seen_intros", {})

  Line 40: 		if RunV3.active(game):

  Line 49: 	var best: Dictionary = RunV3.bestiary(game.account)

  Line 70: func enemy(e) -> void:

  Line 72: 		_offer("enemies", str(e.kind), e.global_position, e)

  Line 75: 	_offer("bodies", str(t.body_id), t.global_position, t)

  Line 101: 			_offer("structures", kind, center)

  Line 129: func _offer(group: String, id: String, pos: Vector3, subject: Node3D = null) -> void:

  Line 130: 	if group == "enemies" and not _v3_enemies_synced and not game.is_tutorial() and RunV3.active(game):

  Line 249: 		if RunV3.active(game) and row.group == "enemies":

  Line 250: 			RunV3.note_seen(RunV3.bestiary(game.account), str(row.id))

  Line 266: 	if RunV3.active(game):

  Line 267: 		var saved: Dictionary = game.account.data.get("seen_intros", {}).duplicate(true) if game.account.data.get("seen_intros") is Dictionary else {}

… (3 more lines)
```
- READ `game/scripts/intro_director.gd` lines 25-144
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "\"enemy_"}`

```
Found 90 matches
game/scripts/locale/en.json:
  Line 996:     "enemy_shield_broken": "Shield broken",

  Line 2548:     "enemy_normal_name": "Bob",

  Line 2549:     "enemy_normal_role": "Plain · Many",

  Line 2550:     "enemy_normal_desc": "Walks to the castle. No special ability.",

  Line 2551:     "enemy_normal_weak": "Slow increases the time it spends in tower range.",

  Line 2552:     "enemy_normal_strong": "Armor reduces damage from any element that does not bypass it.",

  Line 2553:     "enemy_fast_name": "Pip",

  Line 2554:     "enemy_fast_role": "Fast · Fragile",

  Line 2555:     "enemy_fast_desc": "Runs fast but has little health.",

  Line 2556:     "enemy_fast_weak": "Slow and push give towers more time to hit it.",

  Line 2557:     "enemy_fast_strong": "High speed limits exposure to short-range attacks and fields.",

  Line 2558:     "enemy_brute_name": "Gorm",

  Line 2559:     "enemy_brute_role": "Slow · Armoured",

  Line 2560:     "enemy_brute_desc": "Walks slowly. High health; armor cuts the damage it takes by {armor}%.",

… (151 more lines)
```
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "\"enemy_"}`

```
Found 90 matches
game/scripts/locale/tr.json:
  Line 996:     "enemy_shield_broken": "Kalkan kırıldı",

  Line 2548:     "enemy_normal_name": "Bob",

  Line 2549:     "enemy_normal_role": "Sıradan · Kalabalık",

  Line 2550:     "enemy_normal_desc": "Kaleye doğru yürür. Özel bir yeteneği yoktur.",

  Line 2551:     "enemy_normal_weak": "Yavaşlatma kule menzilinde daha uzun kalmasını sağlar.",

  Line 2552:     "enemy_normal_strong": "Zırh, zırhı aşmayan her elementin hasarını azaltır.",

  Line 2553:     "enemy_fast_name": "Pip",

  Line 2554:     "enemy_fast_role": "Hızlı · Kırılgan",

  Line 2555:     "enemy_fast_desc": "Hızlı koşar ama canı azdır.",

  Line 2556:     "enemy_fast_weak": "Yavaşlatma ve itiş, kulelere vurmak için daha fazla süre kazandırır.",

  Line 2557:     "enemy_fast_strong": "Yüksek hızı kısa menzilli saldırılara ve alanlara maruz kaldığı süreyi kısaltır.",

  Line 2558:     "enemy_brute_name": "Gorm",

  Line 2559:     "enemy_brute_role": "Yavaş · Zırhlı",

  Line 2560:     "enemy_brute_desc": "Yavaş yürür. Canı yüksektir; zırhı aldığı hasarı %{armor} azaltır.",

… (151 more lines)
```
- READ `game/ui/camp_inspector.gd` lines 1-417
- GREP `{"path": "game", "pattern": "enemy_info|Info\\.info"}`

```
Found 23 matches
game/ui/intro_card.gd:
  Line 111: 		role.text = T.t("intro_role_" + id) if T.has("intro_role_" + id) else preload("res://scripts/enemy_info.gd").info(id, hud.game).role

  Line 129: 	description.text = preload("res://scripts/enemy_info.gd").info(id, hud.game).desc if enemy else T.t("intro_" + id + "_line")


game/ui/hud_status.gd:
  Line 572: 	var info: Dictionary = preload("res://scripts/enemy_info.gd").info(kind, hud.game)


game/ui/camp_inspector.gd:
  Line 226: 	# Same name as the next-wave card (enemy_info); the short inspect_ key stays for old kinds without a card.

  Line 275: 	var info := preload("res://scripts/enemy_info.gd").info(str(e.kind), game, -1, e)


game/tests/test_enemies_v3_director.gd:
  Line 5: const Info := preload("res://scripts/enemy_info.gd")

  Line 65: 			var info := Info.info(str(kind), g)


game/tests/test_enemy_info.gd:
  Line 3: const Info := preload("res://scripts/enemy_info.gd")

  Line 16: 			var row := Info.info(kind, g)

  Line 27: 		var support := Info.info("support", g)

… (35 more lines)
```
- GREP `{"path": "game/scripts/game.gd", "pattern": "enemy_v3_zones|enemy_v3_portals|func serialize|func restore|check_blob"}`

```
Found 6 matches
game/scripts/game.gd:
  Line 132: var enemy_v3_zones: Array = []

  Line 133: var enemy_v3_portals: Array = []

  Line 3000: func serialize() -> Dictionary:

  Line 3005: func restore(d: Dictionary) -> bool:

  Line 3093: 	enemy_v3_zones.clear()

  Line 3094: 	enemy_v3_portals.clear()
```
- READ `game/scripts/save_system.gd` lines 30-89
- GREP `{"path": "game/scripts/save_system.gd", "pattern": "func save|can_save|wave_state|build|autosave"}`

```
Found 43 matches
game/scripts/save_system.gd:
  Line 9: ## seed. Saving is only allowed between waves (build phase), so a load always resumes at a clean "next wave"

  Line 49: 	var mid_wave: bool = game.wave_state in ["spawning", "fighting"]

  Line 183: 	return {"data": data, "map": generated, "rebuild": not _can_reuse_map(d)}

  Line 190: ## A record of the run as it ended (castle fell): the full game state plus a per-tower build summary and the damage

  Line 192: ## "the game could not be saved after the castle fell — keep it so the builds can be inspected").

  Line 194: const AUTOSAVE_DIR := "user://autosave"

  Line 200: static func autosave_entries() -> Array[Dictionary]:

  Line 221: ## Autosave after every cleared wave (user 2026-11-19): `user://autosave/map<M>_wave<NNN>.json`, keeping the newest

  Line 222: ## `settings.autosave_keep` files (default 5; 0 turns it off). Never in the developer sandbox or in script runs

  Line 224: func autosave(force := false) -> bool:

  Line 228: 	var keep := int(game.settings.get("autosave_keep", 5))

  Line 236: 	for entry in autosave_entries().slice(keep):

  Line 244: 	var builds: Array = []

  Line 247: 		builds.append({"tid": t.tid, "cell": [t.cell.x, t.cell.y], "body": t.body_id, "grade": t.body_grade,

… (57 more lines)
```
- GREP `{"path": "game/scripts/game.gd", "pattern": "func save_game|saves\\.save|autosave|can_save"}`

```
Found 5 matches
game/scripts/game.gd:
  Line 238: 	"reduced_motion": false, "max_fps": FramePacing.DEFAULT, "show_fps": false, "panel_collapsed": true, "graphics": "high", "upscale": "off", "autosave_keep": 5,

  Line 1193: 				saves.autosave()                  # user 2026-11-19: every cleared wave, rolling backups

  Line 1299: 	saves.autosave()

  Line 3009: func save_game(path := "") -> bool:

  Line 3015: 	var ok: bool = saves.save(path)
```
- READ `game/scripts/world/front_markers.gd` lines 55-124
- GREP `{"path": "game", "pattern": "camps\\.attack\\(|\\.attack\\(wave|attack\\(n\\)|local_attack"}`

```
Found 10 matches
game/scripts/enemy_camps.gd:
  Line 211: 		camps[id].local_attack = row.budget.index

  Line 616: 			camps[id].local_attack = int(camps[id].attacks_total) - int(camps[id].attacks_left)


game/scripts/world/strip_net.gd:
  Line 56: 			"attacks_total": attacks, "attacks_left": attacks, "local_attack": 0, "threat_class": float(rules.threat),


game/scripts/game.gd:
  Line 1514: 	if camps.is_final_attack(n) or camps.is_final_attack(n + 1): return false


game/scripts/world/road_net.gd:
  Line 198: 		"attacks_total": int(rules.attacks), "attacks_left": int(rules.attacks), "local_attack": 0,

  Line 247: 		"attacks_total": int(rules.attacks), "attacks_left": int(rules.attacks), "local_attack": 0,


game/docs/gameplay_v2/GAMEPLAY_V2_DESIGN.md:
  Line 87: **D13. Independent camps.** A camp has `{id, archetype, road, route, attacks_total, attacks_left, local_attack,


game/scripts/world/campaign.gd:
  Line 23: 		return game.camps.is_final_attack(n)


game/tests/world/road_invariants.gd:
… (5 more lines)
```
- READ `game/scripts/world/front_markers.gd` lines 1-55
- READ `game/data/rune_mechanics_v1.json` lines 585-629
- GREP `{"path": "game", "pattern": "kill_mana"}`

```
Found 51 matches
game/tools/vnext/vn2_targets.py:
  Line 66:     print("  ", k, {a: r.get(a) for a in ("kill_mana", "rune_mana", "kills", "leaks", "time") if a in r})


game/tools/events_v2_build.py:
  Line 60:         [("Şenliği düzenle", "Hold the feast", M(50), [buff("kill_mana", 1.3)], [], {}),


game/tools/vnext/balance_sims.gd:
  Line 352: 			"kills": kills, "kill_mana": kills * float(game.spec.economy.mana_per_kill), "real_damage": 0.0, "real_dps": 0.0, "cost": 0,


game/tools/vnext/balance_report.py:
  Line 65:         tot = r["rune_mana"] + r["kill_mana"]

  Line 66:         ratio = tot / max(1e-6, base["rune_mana"] + base["kill_mana"]) if base else 0

  Line 67:         out.append(f"| {r['build']} | `{r['recipe']}` | {r['rune_mana']:.0f} | {r['kills']} | {r['kill_mana']:.0f} | {tot:.0f} | {ratio:.2f}× |")


game/tools/balance_calc/model.py:
  Line 36: full stones/kill) and "run_v3 data" (kill_mana / wave_clear / stones scale

  Line 926:         kill_mana = SPEC["economy"].get("mana_per_kill", 6) * count

  Line 933:         kill_mana = e["kill_mana"] * mm * count

  Line 942:     return {"kill_mana": kill_mana, "wave_clear_mana": wc,

… (129 more lines)
```
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "\"wave_clear_mana\""}`

```
Found 1 matches
game/data/rune_mechanics_v1.json:
  Line 639:   "wave_clear_mana": {
```
- READ `game/data/rune_mechanics_v1.json` lines 560-584
- READ `game/data/rune_mechanics_v1.json` lines 630-659
- GREP `{"path": "game/TODO.md", "pattern": "düşman canı|tek ölçek|Düşman|düşman|kamp|şampiyon|dalga bütçe|kill_mana|wave_clear"}`

```
Found 100 matches
game/TODO.md:
  Line 12: - [x] **Eski modeller:** sandıklar hariç bütün yeni structure GLB'leri oyundan alındı: `assets/props/v2/` HEAD sürümlerine döndü (castle2/camp4 ana parçaları/eski stall'lar/`_idle` katmanları), HEAD'de olmayan 84 yeni GLB `work/rejected_models_2026-12-10/props_v2/` altına "başarısız aday" olarak taşındı (+README). Silinmiş eski `assets/props/` modelleri HEAD'den geri yüklendi. Kod yedekleri: kale castle5/castle4 yoksa castle2; kamp parçaları eski camp4 eşlemesi (`camp_dressing.gd` OLD_FALLBACK); avlu tezgâhları eski stall'lar; seraph standardı yoksa konmaz. `deco_*` optimize yeniden dışa aktarımları korundu (aynı eski modeller). Sandıklar aynen kaldı.

  Line 18: - [~] **Kullanıcı (10 Ara): "Balance ajanını opencode'un beleş ajanları olarak yap, sen çalışma"** → Claude yalnız kafesi kurdu: `work/balance_free/` (izole kopya, kendi git'i; `run.sh` bubblewrap: yalnız `repo/` yazılabilir, ev klasörü ve proje gizli, MCP yok, `--standalone` — varsayılan `opencode run` kafes DIŞINDAKİ arka plan servisine bağlanıyordu). Muse Ember 1.1 kurdu: `tools/balance_calc/`, 16 test, `BALANCE_CALC_V1.md`, `DONE.md` (iddia: run v3'te düşman canı hem kademe hem harita üssüyle ölçekleniyor, ×236 — doğrulanmadı). İnceleme modeli (particle-1) kalkmıştı → 2. tur: DeepSeek v4.1 Flash + Nemotron Ultra inceler, Muse Ember düzeltir (`review_fix.sh`). Sonuç oyuna Claude incelemesinden sonra girer.

  Line 47: - [x] **P1 Kullanıcı:** "Paketler şu anda nasıl, nadirlik dengesi?" → ölçüldü: ekonomi tersti (küçük 1,8–2,5×, mega 1,0–1,6× değer), kart garantisi zorlanmıyordu (büyükte %30 common, başta megada %100 alt nadirlik), derece nadirliğe yapışıktı. Kullanıcı: "common ile rare aynı paketten çıkmasın, karar zorlaşsın" → `merchants_v3.json packs.*.rarity_weights` (küçük common/uncommon, büyük uncommon/rare, mega rare/epic/legendary) + ayrı `grade_weights`; bandında açık gövde yoksa sandık satılmaz, şampiyon ödülü bir küçüğe iner. Ölçüm: değer küçük 1,28×, büyük 1,43×, mega 1,65× (orta oyun). Test: test_pack_bands (11), tüccar/paket 1338 yeşil.

  Line 55: - [~] **P4 Kullanıcı (derece gösterimi, ilk denemeler):** "C iyi; nadirlik ve derece renkleri ayrı, derecede ışığın gücü artsın renk değişmesin; oyunun rün yuvalarıyla yap" → derece artık yuvayı renklendirmiyor, rünün kendi rengindeki ışık derece ile güçleniyor (rünün hemen arkasında). Dış hale + G5 huzmeleri ve üst rütbe şeritleri denendi, kullanıcı beğenmedi → kaldırıldı, boncuklar geçici olarak geri. Sıradaki: her derece için ayrı çerçeve (factory bileşeni, renk değil biçim/malzeme ile). Model döngüsü kullanıcı isteğiyle durduruldu (tur 6; kamp parçalarında kimlik kaybeden 10 kabul geri alındı, hakem istemine kimlik kuralı eklendi).

  Line 58: - [~] **L1 Kullanıcı:** "Bütün 3D modelleri (kale, kamp modülleri, yapılar) opencode'un bedava modellerine ver, bir süre döngüde iterasyonla devam etsin; çok daha düzgün olabilir." → `tools/model_loop.py`: parça başına görsel eleştirmen + kodlayıcı (yalnız metin, dosya erişimi yok), sforge/forge denetimi, puan artmazsa geri al; sonuçları Claude inceler ve kurar.

  Line 84:   - Yapılanlar: `scripts/meta/slots.gd` (profil = bütün kayıt; ilk yuva eski dosyalar), v3 hesap sayfası (İnanç / ilerleme / deneyim / koşular / yuva kartları, silme iki basış), `ui/meta_keeper.gd` (oyundaki seviye madalyonu + İnanç/profil bantları, menü ve ağaçta sabit), v3'te kamp bossu KRP vermez, Cinzel "RUNECRAFT" yazısı, ağaç: ad yok / derece boncukları / kırpılmış büyük ikonlar / kilit taşı 8 köşeli ışınlı yıldız + önemli taş 4 köşeli yıldız, kuleye aynı rün bırakınca yerinde birleştirme (`rune_store.combine_on_tower`), `scripts/castle_court.gd`, tüccarlar 1. haritadan (`merchants_v3.json start_map 1`). Testler: test_profile_slots, test_tower_combine, test_castle_court.

  Line 95:   - [x] H7 Sonraki Harita (Mühür): daha açık yazılsın, Alt ile anahtar kelimeler incelensin ("can +%30" kimin, "Hızlı sürüler" ne, "Kademe +0" ne); 1. haritada 2 kamp varken daha zor olması gereken 2. haritada 1 kamp.

  Line 96:   - [x] H8 Düşmanlar tanıtılmadı (profil sıfırlanmadı mı?).

  Line 100:   - [x] H12 Kamera düşman kamplarına kadar gidemiyor; kamera sınırları ayarlansın.

  Line 115:     - [x] Araştırma + tasarım kararları: `docs/design/run_v3/PLAYTEST_2026-12-09.md` (kayıt ölçümleri, H1–H25 için D1–D13, G1–G7, B1–B2 sayıları). Bulgular: kale 3 haritada hiç hasar almadı, 3.276 mana + 276 taş + 2.181 İnanç harcanmadan kaldı; Zehir İzi eseri kendini besliyor (`v3_trail` 7 kat iç içe, son haritadaki hasarın %62'si); düşman tanıtımı eski hesabın `seen_intros` bayrakları yüzünden atlandı (profil sıfırlanmamış; v3 bestiyerine bakılacak); Delici hattı anında vuruyor, görünür delici mermi yok; boss haritası tek kamplı.

  Line 120:     - [x] Neon B5 + A8 bitti (kota sonrası 06:00'da kendiliğinden devam), Claude inceledi. B5: Zehir İzi özyinelemesi kapandı; ateş/zehir/trailing izleri kesintisiz şerit (hasar eski modelle −%1,3 / −%0,4, alan sayısı −%87/−%94); Büyüyen Alan hem vuruşa hem görsele yansıyor; Delici artık hattı geçerken vuran görünür mermi; kamera bütün kamplara + 3 karo; düşman tanıtımı v3 bestiyerinden; can yenileme kalktı (kayıtta taş iadesi), `v3_add_to_stall`; zorluk tabloları + 2 kamplı boss haritası (eski kayıtlar eski kamplarla). A8: dalga grubu ortalı, sekmeler, tüccar baştan (kart yüzü, boş yuvalar, sandık sanatı 2D Fabrika, gezgin tüccarda Al/Tezgâha ekle, yerinde değiştirme, takas satırı), kule ipucu = satın alma kartı, olay paneli (hikâye, tonlu sonuç satırları, rün rozeti), Mühür paneli + Kademe anahtar kelimesi, hasar dökümünde ham kimlik yok, tek yükleme ekranı (donmaz), ana menü arka planı v3 haritası rastgele tohum/biyom, tek "İnanç Ağacı" düğmesi, tek kapatma mekaniği (denetim tablosu `work/run_v3_neon_a8/CHANGES.md`). Claude düzeltmeleri: Fabrika token dışa aktarımı + v3 mühür testi, "Tezgâha ekle · Ücretsiz", layout yanlış alarmı.

  Line 128:   - [~] 2 VFX/kare optimizasyonu. Kullanıcının gerçek oyun kayıtları (4–5 Ara): dalgalarda ~1 sn'de bir 60–150 ms kare, script bölümleri açıklamıyordu. `tools/hitch_probe.gd` (kullanıcının kaydı, 2560×1440, GPU) kareyi process/script/render/geri kalan diye ayırdı: takılmaların çoğu RENDER tarafında, her birinde 2–3 "surface pipeline" derlemesi; `--verbose`: oyun sırasında StandardMaterial3D varyant shader'ları sürekli yeniden kuruluyor. Nedenler ve düzeltmeler (görsel aynı): düşman vuruş parlaması/donma tonu `emission_enabled` açıp kapatarak shader varyantı değiştiriyordu → emisyon hep açık, siyah, enerji 0 (`enemy.gd prime_material`); ölüm solmasının şeffaf varyantı son ölen düşmanla birlikte serbest kalıp her ölümde yeniden kuruluyordu → `scripts/material_keep.gd` her çalışma anı varyantından bir kopyayı canlı tutar; ölen düşmanın modeli havuza döner; yükleme ekranında parlama/solma/temas gölgesi varyantları bir kez çizilir. Ölçüm (aynı kayıt, 120 sn, VFX açık): >50 ms kare 41–44 → 16. Gölge pişirme suçsuz (60 sn'de 6 kez, ~1 ms). FSR2 etkisiz. Kalan: ilk kullanım script sıçramaları (sim.towers/vfx_movers/cleanup ilk dalgada) ve az sayıda shader yeniden kurulumu.

  Line 129:   - [x] 3 Notlar uygulandı: düşman açıklamaları sade (zayıf/güçlü satırları kalktı); geliş yönü rozeti artık her saldıran kampın kendi rotasında (dallanma doğru, aynı hücreye düşenler tek rozet); kamp yıkılınca "…kampı yıkıldı!" bildirimi (sis altındayken de); düşman ikonları 21 türün yeni modelleriyle yeniden çizildi (`tools/render_enemy_icons.gd` artık klasördeki tüm modelleri bulur); kule yörüngesi: aşılı rünün etrafında kendi kopyası dönmüyor, uydu yalnız gerçek 3. derinlik aşısı (onun küçük modeli); yetenek ağacında her kilit açan düğüme "ne işe yarar" satırı (`st3_x_*`, oyun verisinden); Alt basılıyken dünyada kulenin üstünde → rünün tam ipucu açılır ve kilitlenir. Belirsiz kalan not: "alanları biraz ileri alınır, artefaktı asılları değil" — anlamı kullanıcıya soruldu.

  Line 130:   - [x] Düşman rolleri (6 Ara, kullanıcı: "adları değiştirmiştik, piyade değildi"): iş unvanları (Piyade, Ağır Piyade, Asker, Büyücü…) her yerde kısa özellik etiketlerine çevrildi (17 tür, `intro_role_*`/`enemy_*_role`, EN/TR); tanıtım kartı portreleri (`render.enemy72`) yeni modellerle 21 tür için yeniden yayınlandı.

… (174 more lines)
```
- GREP `{"path": "game/docs/research/BALANCE_CALC_V1.md", "pattern": "zırh|armor|eşleş|actual|oyun|bulgu|hata|eksik"}`

```
Found 19 matches
game/docs/research/BALANCE_CALC_V1.md:
  Line 1: # BALANCE_CALC_V1 — Run v3 için oyunsuz analitik denge hesabı

  Line 4: güç dengesi, zorluk artışı — ve **oyunu çalıştırmadan** çalışan hesap yöntemleri geliştir. Rastgelelik çok

  Line 13: > inceleme turunda (`REVIEW_1/2` bulgularının tek tek doğrulanmasıyla) yeniden denetlendi; talep

  Line 69: **Kritik ayrım — iki varyant sonuçları boyunca taşınır:**

  Line 75: Tür EHP'si: `EHP = can/(1−zırh) + kalkan` (kalkan zırhsız emilir; şampiyon faktörü kalkanı çarpmaz,

  Line 77: boss 0,25; hız 0,0 …) ve tür ölçeğiyle eklemeli büyür. Not: `data/run_v3.json` `tier.armor_add=0,02` ve

  Line 78: `RunV3.armor_add()` (`scripts/run_v3.gd:53`) **hiçbir yerden çağrılmıyor** — canlı kod yolunda yok (bkz. Öneri 4).

  Line 292: - **Gerçek kod yolunda ilk duvar 3. harita 3. dalga** (oran 1,98); 4. harita boyunca 6–14,

  Line 293:   6. harita sonunda 496'ya çıkar. Bu, oyunun bugün gerçekten istediği duvarın tasarlanandan çok daha erken geldiğini gösterir (§8 Öneri 1).

  Line 363: ## 7. Doğrulama ve hata

  Line 370: 70 rün-derecenin **medyan oranı 0,9849, medyan mutlak hata %2,93, p90 %50,1**. Kalabalık model ortalamada

  Line 381: | Büyüme | Medyan oran (tahmin/kayıt) | p10–p90 | Medyan mutlak hata | Harita medyanları |

  Line 393: ortalama çarpanları. Bunlar §1.4'teki kod yollarından türetilmiştir; V1 hatası bu çevrim hatalarını içermez.

  Line 396: (3.3) daha erken duvara çarpar; yani gövde/rün seçimi erken oyunda oranı ~±%30 oynatır, geç oyundaki katlanmayı değiştirmez.

… (9 more lines)
```
- READ `game/docs/research/BALANCE_CALC_V1.md` lines 404-473
- READ `game/ui/intro_card.gd` lines 60-149
- GLOB `{"pattern": "game/assets/ui/enemy*"}`

```
No files found
```
- GLOB `{"pattern": "game/assets/units/enemy*"}`

```
No files found
```
- READ `game` entries 1-13
- READ `game/data/map_v3.json` lines 1-152
- READ `game/data/biomes_v3.json` lines 1-291
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "waves_per_camp"}`

```
No matches found
```
- GREP `{"path": "game/scripts", "pattern": "waves_per_camp"}`

```
Found 1 matches
game/scripts/enemy.gd:
  Line 346: 	var per_camp: int = maxi(1, int(waves.get("waves_per_camp", 5)))
```
- READ `game/scripts/game.gd` lines 245-309
- GREP `{"path": "game/scripts", "pattern": "seal_value|seal_string|seal_has"}`

```
Found 15 matches
game/scripts/enemy_camps.gd:
  Line 230: 	var has_fast_swarm := RunV3.seal_has(seal_mods, "fast_swarm")

  Line 231: 	var has_shield_escort := RunV3.seal_has(seal_mods, "shield_escort")

  Line 232: 	var has_double_champ := RunV3.seal_has(seal_mods, "double_champion")

  Line 233: 	var fast_mult := RunV3.seal_value(seal_mods, "fast_weight_mult", 2.0) if has_fast_swarm else 1.0

  Line 234: 	var escort_kind := RunV3.seal_string(seal_mods, "escort_kind", "shielded") if has_shield_escort else ""

  Line 235: 	var escort_count := int(RunV3.seal_value(seal_mods, "escort_count", 2.0)) if has_shield_escort else 0

  Line 236: 	var champ_target := maxi(1, int(RunV3.seal_value(seal_mods, "champion_count", 2.0))) if has_double_champ else 1


game/scripts/v3_terrain.gd:
  Line 81: 		night = preload("res://scripts/run_v3.gd").seal_value(game.campaign.run.v3.get("seal_mods", []), "range_add", 0.0)   # "Gece" seal


game/scripts/v3_artifacts.gd:
  Line 162: 		base = RunV3.seal_value(game.campaign.run.v3.get("seal_mods", []), "castle_hp", base)


game/scripts/run_v3.gd:
  Line 323: static func seal_value(mods: Array, key: String, fallback: float) -> float:

  Line 330: static func seal_has(mods: Array, id: String) -> bool:

… (9 more lines)
```
- GREP `{"include": "*.gd", "path": "game/tests", "pattern": "enemy_auras|update_auras|\\.aura\\b|haste"}`

```
Found 44 matches
game/tests/test_enemy_v2.gd:
  Line 4: const EnemyAuras := preload("res://scripts/enemy_auras.gd")

  Line 18: 	mage1.aura = {"type": "haste", "radius": 3.0, "haste": 0.10}

  Line 24: 	mage2.aura = {"type": "haste", "radius": 3.0, "haste": 0.15}

  Line 39: 	EnemyAuras.update_auras(group)

  Line 41: 	t.check(is_equal_approx(ally.haste, 0.15), "aura no-stack: strongest active haste aura only (0.15, not 0.25)")

  Line 42: 	t.check(is_equal_approx(mage1.haste, 0.0) and is_equal_approx(mage2.haste, 0.0), "mage does not buff itself or other mages")

  Line 43: 	t.check(is_equal_approx(boss.haste, 0.0), "mage does not buff bosses")

  Line 45: 	# Speed formula: base * (1 + haste) * (1 - slow)

  Line 46: 	t.check(is_equal_approx(ally.speed_factor(0.0), 1.15), "final speed haste boost: 1.0 * (1 + 0.15) = 1.15")

  Line 54: 	t.check(is_equal_approx(ally.haste, 0.10), "mage death drops to next strongest active aura (0.10)")

  Line 57: 	t.check(is_equal_approx(ally.haste, 0.0), "all mages dead clears haste aura to 0")


game/tests/test_enemy_info.gd:
  Line 36: 		t.check(mage.traits[0].id == "support_aura" and float(mage.traits[0].params.get("speed_up", 0.0)) > 0.0, "%s: Tobias's aura hastens allies" % lang)


game/tests/visual/vfx_showcase.gd:
… (79 more lines)
```
- READ `game/tests/test_enemy_v2.gd` lines 1-215
- READ `game/tests/test_enemy_camps.gd` lines 1-120
- READ `game/tests/test_waves.gd` lines 1-45
- READ `game/tests/test_army_waves.gd` lines 1-44
- READ `game/rules/python/enemy_support.py` lines 1-81
- READ `game/rules/python/enemy_auras.py` lines 1-29
- GREP `{"path": "game/rules/python/sim.py", "pattern": "enemy_map|enemy_wave|enemy_base_hp|apply_kind|spawn_enemy|map_index"}`

```
Found 5 matches
game/rules/python/sim.py:
  Line 269:     def __init__(self, recipes, hp=None, count=None, tower_xs=None, seconds=None, artifacts=None, wave=1, map_index=1, enemy_kinds=None, faith_ranks=None, mods=None):

  Line 270:         self.summon_hp_scale = golem_defense.hp_scale(SPEC, wave, map_index)

  Line 289:         self.enemy_spec, self.enemy_wave, self.enemy_map = SPEC, wave, map_index

  Line 290:         self.enemy_base_hp = float(hp)

  Line 296:                 enemy_v3.apply_kind(enemy, kind, hp, SPEC, wave, map_index)
```
- GREP `{"path": "game/docs/DECISIONS.md", "pattern": "şampiyon|kaçış|elit|çift dalga|double wave|kamp boss|champion"}`

```
Found 25 matches
game/docs/DECISIONS.md:
  Line 37: | 14 | **Enemy entries:** the whole route is precomputed. **BD/D1** places six permanent camps at equal route intervals, first 24 tiles from the castle and last at path[0] (far start). **Exploration never moves an entry.** Enemies under fog are simulated but not drawn. One camp owns five consecutive waves, nearest castle first; **AQ4** ends the map after the final champion (no refill). The earlier fixed 24/34/46/60/76/96 schedule is historical. | implemented; BD/D1 headless acceptance below |

  Line 647: şampiyon dövüşüdür. Son kamp yıkılınca aynı karo seti ve üreticiyle başka haritaya

  Line 660: adet ×1,02; harita başına HP ×1,60 / adet ×1,08; şampiyon HP ×1,20 /

  Line 664: bitmeden kamp yıkılmaz. Kaçan şampiyonun son dalgası aynı kamp üzerinden yeniden

  Line 939: Aura0,20sn üyelik yenilemesi dünya X/Z karo kovalarını kullanır; en güçlü aktif kaynak kazanır; kendisi/mage/boss dışlanır, ölüm/kaçışta anında yenilenir. Son hareket taban×(1+haste)×(1−slow), hız sınırı sonucun üstündedir. Python1B sürekli mesafe kullanır; Godot2B hücre/rota/trafik ve runtime pace katmanları referansta hâlâ yoktur. Referansın saf tip ölçekleme yardımcısı aynı eğrileri hesaplar; normal Python rune-wave senaryosu kampanya üretmez.

  Line 1089: hattında güncellenir. Ölüm/kaçış/free/load veya görünmezlik seçimi temizler.

  Line 1434:   büyücüler sona alınır (diğerlerinin sırası korunur, şampiyon önde), destek hızı 1,05 → 0,95 (normalden yavaş).

  Line 1440:   `data/meta/meta_rules_v1.json`): kamp bossu (harita tablosu, hesabın ilk bossu garanti, 3 boşta sonra pity, Hücum ×2

  Line 1463:   KRP'si boss/yapı ayrımıyla, kamp bossları); Ana menü / Yeni Koşu / Tekrar Oyna (aynı tohum, yeni koşu kimliği →

  Line 1481:   menzildeki bossu alır; ilk kule `campaign.run.first_tower_tid`), UT13 İlk Tehdit (dalganın ilk görülen elitine —

  Line 1570:   çağrılarını taşır) bir sonraki simde düştü; (4) `enemy.gd` yana kaçış yönünü `eid % 2` ile seçiyor → kayan eid sayacı

  Line 1809: sonucu alındı (60 öldürme, 0 kaçış, 35,52 gerçek DPS). Komutlar ve ayrıntılı

  Line 1824:   5× hız). Puan = oyuncu seviyesi; seviye = koşularda kesinleşmiş gerçek öldürme toplamı (1 XP/öldürme, elit/boss bonusu

  Line 2271: S01 tek cephanelik eseri kalır; S02 Tılsım Çantası = her kamp bossu, açık rün ailelerinden rastgele bir G1 rünü (hesap

… (21 more lines)
```
- READ `game/docs/DECISIONS.md` lines 2760-2799
- READ `game/docs/DECISIONS.md` lines 2948-2972
- READ `game/docs/DECISIONS.md` lines 2968-2991
- READ `game/scripts/v3_artifacts.gd` lines 140-184
- GREP `{"path": "game/scripts", "pattern": "maps_won"}`

```
Found 4 matches
game/scripts/enemy_camps.gd:
  Line 258: 		opening = RunV3.opening_weights(best, index, game.seed_value, n, int(game.account.data.get("v3", {}).get("maps_won", 0)) == 0 if game.account != null else true)


game/scripts/game.gd:
  Line 1615: 		account.data.v3["maps_won"] = int(account.data.v3.get("maps_won", 0)) + 1


game/scripts/locale/tr.json:
  Line 3749:     "acc_maps_won": "Kazanılan harita",


game/scripts/locale/en.json:
  Line 3749:     "acc_maps_won": "Maps won",
```
- READ `game/scripts/enemy_lanes.gd` lines 451-630
- GREP `{"path": "game/scripts/enemy_lanes.gd", "pattern": "func advance"}`

```
Found 1 matches
game/scripts/enemy_lanes.gd:
  Line 686: func advance(e, distance: float) -> float:
```
- READ `game/scripts/enemy_lanes.gd` lines 630-719
- GREP `{"path": "game/data/rune_mechanics_v1.json", "pattern": "speed_tiles_s|\"reference\""}`

```
Found 2 matches
game/data/rune_mechanics_v1.json:
  Line 16:  "reference": {

  Line 25:    "speed_tiles_s": 1.0,
```
- READ `game/tests/python/test_enemies_v3.py` lines 1-447
- READ `game/ui/hud_status.gd` lines 545-619
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "director_archetype|director_camp_|director_attacks_left|champion_"}`

```
Found 16 matches
game/scripts/locale/en.json:
  Line 987:     "director_archetype_outpost": "Outpost",

  Line 988:     "director_archetype_camp": "Camp",

  Line 989:     "director_archetype_town": "Town",

  Line 990:     "director_archetype_fortress": "Fortress",

  Line 991:     "director_camp_standing": "Still standing",

  Line 992:     "director_camp_defeated": "Defeated",

  Line 993:     "director_camp_routed": "Routed",

  Line 994:     "director_attacks_left": "{n} attacks remaining",

  Line 995:     "director_camp_fell": "A camp fell",

  Line 2697:     "tut_champion_title": "Stop the champion",

  Line 2698:     "tut_champion_body": "Stop champions before they reach the castle. If one gets through, it hits hard and its camp scatters without a reward.",

  Line 2829:     "champion_fenwick_name": "Old Fenwick",

  Line 2830:     "champion_morwen_name": "Lady Morwen",

  Line 2831:     "champion_grimbald_name": "Sir Grimbald",

… (3 more lines)
```
- GREP `{"path": "game/scripts/locale/tr.json", "pattern": "director_archetype|director_camp_|director_attacks_left|champion_"}`

```
Found 16 matches
game/scripts/locale/tr.json:
  Line 987:     "director_archetype_outpost": "Karakol",

  Line 988:     "director_archetype_camp": "Kamp",

  Line 989:     "director_archetype_town": "Kasaba",

  Line 990:     "director_archetype_fortress": "Hisar",

  Line 991:     "director_camp_standing": "Ayakta",

  Line 992:     "director_camp_defeated": "Yenildi",

  Line 993:     "director_camp_routed": "Dağıldı",

  Line 994:     "director_attacks_left": "{n} saldırı kaldı",

  Line 995:     "director_camp_fell": "Bir kamp düştü",

  Line 2697:     "tut_champion_title": "Şampiyonu durdur",

  Line 2698:     "tut_champion_body": "Şampiyonu kaleye varmadan durdur. Geçerse kaleye ağır vurur, kampı ödülsüz dağılır.",

  Line 2829:     "champion_fenwick_name": "Yaşlı Fenwick",

  Line 2830:     "champion_morwen_name": "Leydi Morwen",

  Line 2831:     "champion_grimbald_name": "Sir Grimbald",

… (3 more lines)
```
- GREP `{"path": "game/scripts/locale/en.json", "pattern": "intro_role_"}`

```
Found 21 matches
game/scripts/locale/en.json:
  Line 2758:     "intro_role_fast": "Fast · Fragile",

  Line 2759:     "intro_role_normal": "Plain · Many",

  Line 2760:     "intro_role_brute": "Slow · Armoured",

  Line 2761:     "intro_role_boss": "Camp champion · Hits hard",

  Line 2762:     "intro_role_mage": "Drum · Hastens allies",

  Line 2763:     "intro_role_shielded": "Shield first",

  Line 2764:     "intro_role_support": "Heals allies",

  Line 2765:     "intro_role_merchant": "Merchant",

  Line 2766:     "intro_role_structure": "Structure",

  Line 2767:     "intro_role_attacker": "Attacker",

  Line 2768:     "intro_role_supporter": "Supporter",

  Line 2953:     "intro_role_splitter": "Splits on death",

  Line 2954:     "intro_role_mudling": "Fast · Splits once more",

  Line 2955:     "intro_role_mudlet": "Small · Fast",

… (13 more lines)
```
- READ `game/tests/test_playtest_1209_gameplay.gd` lines 200-269
- GREP `{"path": "game/rules/python/sim.py", "pattern": "def cur_speed|speed_up|strongest_status_value|haste"}`

```
Found 8 matches
game/rules/python/sim.py:
  Line 69:     haste: float = 0.0

  Line 95:     def strongest_status_value(self, parameter):

  Line 99:         return min(self.control_resist_cap, max(0.0, self.control_resist + self.strongest_status_value("control_resist_up") - self.strongest_status_value("control_resist_down")))

  Line 114:         return min(self.armor_cap, max(0.0, base_armor + self.strongest_status_value("armor_up") - shred - acid))

  Line 668:     def cur_speed(self, e) -> float:

  Line 669:         """Tiles per second this step (freeze/stun, slow, haste, cap)."""

  Line 676:         speed_up = e.strongest_status_value("speed_up")

  Line 677:         spd *= max(0.2, 1.0 - slow * e.control_factor()) * (1.0 + getattr(e, 'haste', 0.0) + speed_up)
```
- READ `game/rules/python/sim.py` lines 660-689
- GREP `{"path": "game/scripts/camp_dressing.gd", "pattern": "^func |^static func "}`

```
Found 14 matches
game/scripts/camp_dressing.gd:
  Line 403: static func _camp_index(n: Node3D) -> int:

  Line 410: static func _variant_index(idx: int, at: Vector2i) -> int:

  Line 422: static func _v3_archetype(game, idx: int, at: Vector2i) -> int:

  Line 439: static func v4_camp_spec(seed_val: int, camp_idx: int, archetype: int, at: Vector2i) -> Dictionary:

  Line 457: static func road_spec(seed: int, camp: Dictionary, roads_cfg: Dictionary) -> Dictionary:

  Line 463: static func build(game, n: Node3D, s: float, cell: Vector2i, planning_index := -1, road_camp: Dictionary = {}) -> Array:

  Line 536: static func ruin(n: Node3D) -> void:

  Line 556: static func release(game, cells: Array) -> void:

  Line 562: static func _free(game, c: Vector2i, camp: Vector2i) -> bool:

  Line 569: static func _gate_spot(game, s: float, cell: Vector2i) -> Array:

  Line 587: static func _forward(game, s: float) -> Vector2i:

  Line 600: static func _camera_side(dir: Vector2i, c: Vector2i) -> Vector2i:

  Line 606: static func _w(c: Vector2i) -> Vector3:

  Line 611: static func _orient(node: Node3D, dir: Vector2i, extra: float) -> void:
```
- GREP `{"path": "game/scripts", "pattern": "retries"}`

```
Found 19 matches
game/scripts/enemy_camps.gd:
  Line 589: 			"status": "waiting" if c.status == "attacking" else c.status, "retries": c.retries, "seen_kinds": c.seen_kinds.duplicate()})

  Line 611: 			for key: String in ["attacks_left", "status", "retries", "seen_kinds"]:


game/scripts/save_codec.gd:
  Line 508: 		"states": {"*": {"attacks_left": "int", "retries": "int"}}, "recent": {"*": {"*": "int"}},

  Line 590: 		if not state is Dictionary or not _integer(state.get("attacks_left"), 0) or not _integer(state.get("retries"), 0): return false

  Line 591: 		if state.attacks_left > max_attacks or state.retries > 1 or not state.get("seen_kinds") is Array: return false

  Line 594: 				if state.attacks_left < 1 or (state.retries == 1 and state.attacks_left != 1): return false


game/scripts/world/road_net.gd:
  Line 121: 			net.camps[-1].merge({"rank_on_road": 0, "retries": 0, "seen_kinds": [], "composition": row.profile})

  Line 213: 			camps[rank]["retries"] = 0


game/scripts/world/wave_director.gd:
  Line 78: 	var retries: Array[Dictionary] = []

  Line 100: 			"score": urgency, "repeat": repeat, "tie": hash([seed, w, c.id]), "retry": int(c.retries) > 0}

  Line 101: 		(retries if row.retry else candidates).append(row)

… (17 more lines)
```
- GREP `{"path": "game/scripts", "pattern": "\\.TYPES|get_types\\("}`

```
Found 14 matches
game/scripts/dev/wave_lab.gd:
  Line 47: 	var types: Dictionary = Enemy.get_types(game.spec)


game/scripts/merchants.gd:
  Line 1205: 		if m.has("v2") and (not m.v2 is Dictionary or not str(m.v2.get("type", "")) in Offers.TYPES or not _integer(m.v2.get("level"))


game/scripts/enemy_info.gd:
  Line 11: 	var types := Enemy.get_types(spec)


game/scripts/golem_defense.gd:
  Line 16: 	var normal: Dictionary = Enemy.get_types(spec).normal


game/scripts/enemy.gd:
  Line 112: static func get_types(spec: Dictionary = {}) -> Dictionary:

  Line 133: static var TYPES: Dictionary = get_types()

  Line 297: 	var types: Dictionary = get_types(spec) if not spec.is_empty() else TYPES

  Line 376: 	var types_map: Dictionary = get_types(spec) if not spec.is_empty() else TYPES


game/scripts/game.gd:
  Line 257: 	for kind in EnemyScript.get_types(spec):

… (9 more lines)
```
- READ `game/scripts/game.gd` lines 500-544
- GREP `{"path": "game/scripts", "pattern": "TODO|FIXME|HACK|legacy|dead|unused|no longer|historical", "include": "enemy*.gd"}`

```
Found 31 matches
game/scripts/enemy_lanes.gd:
  Line 876: 			# inside already (a tolerated legacy overlap): only an outward step is allowed


game/scripts/enemy_camps.gd:
  Line 16: var boss_dead: bool = false

  Line 208: 		outcomes[id] = {"kills": 0, "leaks": 0, "champion_dead": false,

  Line 379: 			target.champion_dead = false

  Line 384: 				target.champion_dead = true

  Line 394: 			Director.resolve_attack(c, bool(outcomes.get(primary, outcomes[id]).champion_dead))

  Line 398: 		Director.resolve_attack(c, bool(outcomes[id].champion_dead))

  Line 437: 		if not boss_dead: return false

  Line 445: 	if is_final_attack(current_wave): boss_dead = true

  Line 464: 	boss_dead = false


game/scripts/enemy_auras.gd:
  Line 31: static func on_mage_death(_dead_mage, enemies: Array) -> void:


game/scripts/vfx/enemy_fx.gd:
… (39 more lines)
```
- GREP `{"path": "game/scripts", "pattern": "EnemyV3\\."}`

```
Found 3 matches
game/scripts/game.gd:
  Line 993: 	EnemyV3.step(self, dt)

  Line 2164: 	EnemyV3.on_death(self, e)

  Line 2183: 	EnemyV3.on_first_hit(self, e)
```
- GREP `{"path": "game/scripts", "pattern": "front_markers|show_roads"}`

```
Found 1 matches
game/scripts/world/front_markers.gd:
  Line 38: func show_roads(roads: Array, wave := -1) -> void:
```
- GREP `{"path": "game", "pattern": "show_roads|FrontMarkers|front_markers"}`

```
Found 26 matches
game/TODO.md:
  Line 208:   - [x] Rütbe rozeti (2D Factory `hudv3.threat` v1.1, 5 kademe): renkler kırmızıdan siyaha (kullanıcı, v1.3): R0 akın (parlak kırmızı, 1 altın şerit) · R1 büyük akın (koyu kırmızı, 2) · R2 birden fazla kamp (kızıl, 3, altın kenar) · R3 boss (koyu kızıl, altın yan çıkıntılar, kafatası) · R4 iki+ boss (siyah, altın taç ve kenar, iki kafatası); ok sayıları aynı kaldı; R2+ arkasında rütbe renginde nefes alan ışık; rütbe büyüdükçe rozet büyür. Kademe kampların sayısı, saldırı numarası ve son saldırı (şampiyon) bilgisinden (`front_markers.rank_for`). Yoldaki oklar kaldırıldı. v1.1: kenar taşmaları (yan çıkıntılar, alt gölge) ve dengesiz iç çizgi/şerit boşlukları düzeltildi; 5 kademede kenar pikseli taşması 0 (otomatik kontrol).

  Line 210: - [~] **Kullanıcı (3 Ara ~16:55): "Bu arada nereden geleceği top bar'da gözükmesin; yolda, 3D dünyada bir UI elementi ile yola bir işaret konsun."** → [x] Üst banttaki kapı okları kaldırıldı; `scripts/world/front_markers.gd`: sonraki dalganın her yolunda, yolun keşfedilmiş alandan çıktığı yerde (sis kenarı) süzülen kırmızı tehlike plakası (boss hücresi + kafatası, ağaçların arkasında kaybolmaz, her yakınlaştırmada aynı ekran boyu) + yolun üstünde kaleye doğru sırayla parlayan üç ok. GPU çekimi `tests/artifacts/front_marker_shot/`; `director_v1` 54/54 (yeni işaret kontrolleriyle).


game/tools/front_marker_shot.gd:
  Line 2: ## GPU captures of the in-world front markers (scripts/world/front_markers.gd) and the boss loot burst

  Line 38: 	var markers: Node = game.get_node_or_null("FrontMarkers")


game/tools/enemy_model_shot.gd:
  Line 41: 	var markers: Node = g.get_node_or_null("FrontMarkers")


game/tools/playtest_fix_shot.gd:
  Line 54: 	var markers = g.get_node_or_null("FrontMarkers")

  Line 56: 		markers.show_roads(roads, g.wave + 1)


game/scripts/telemetry.gd:
  Line 255: 	var markers = game.get_node_or_null("FrontMarkers")


game/ui/hud_status.gd:
  Line 479: 	# User 3 Dec: the next wave's roads are marked on the road in the 3D world (scripts/world/front_markers.gd), no

… (49 more lines)
```
- READ `game/ui/hud_status.gd` lines 425-544
- GREP `{"path": "game/ui/hud_status.gd", "pattern": "boss_lbl|boss_pip|boss_skull"}`

```
Found 22 matches
game/ui/hud_status.gd:
  Line 24: var boss_pip: Control

  Line 25: var boss_skull: TextureRect

  Line 26: var boss_lbl: Label

  Line 170: 	boss_pip = Control.new()

  Line 171: 	boss_pip.name = "BossPip"

  Line 172: 	boss_pip.position = Vector2(446, 12)    # 30 Nov: the right wing ends 22 px inside the band (it touched the edge)

  Line 173: 	boss_pip.size = Vector2(52, 52)

  Line 174: 	boss_pip.mouse_filter = Control.MOUSE_FILTER_IGNORE

  Line 175: 	boss_pip.add_child(Parts.picture(Kit.tex("hudv3.cell", "boss"), Vector2(52, 52)))

  Line 176: 	boss_skull = Parts.picture(Kit.icon_tight("ui", "skull", Tokens.color("color.red.300")), Vector2(22, 22))

  Line 177: 	boss_skull.position = Vector2(15, 6)

  Line 178: 	boss_pip.add_child(boss_skull)

  Line 179: 	boss_lbl = Parts.label("", "batch_d.type.number", "color.text.primary")

  Line 180: 	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

… (15 more lines)
```
- GREP `{"path": "game", "pattern": "fill_next_mix"}`

```
Found 6 matches
game/ui/hud.gd:
  Line 856: 			status.fill_next_mix(game.wave_plan(mix_wave))


game/TODO.md:
  Line 1795: - [x] VN3-7a Dalga kompozisyonu analizi (P2 · 2a,8) — ölçüldü: `docs/research/vn3_waves/REPORT.md` (`tools/vn3/wave_mix.gd`, 270 dalga): normal/hızlı/iri ~%96; kalkanlı, büyücü, destek her biri %1–2; haritalar arası fark yok → uzman tehdit build çeşitliliğini zorlamıyor. Öneri: kamp tehdit temaları + biyom ağırlığı + sonraki dalga önizlemesi (uygulanmadı, denge ölçümü ister). — hızlı/zırhlı/şifacı/sürü/kontrol dirençli/boss oran ve zamanlaması; sade sonraki dalga önizlemesi (ikon + sayı); yeni düşman yok. **20 Kas:** sade sonraki dalga önizlemesi eklendi — hazırlık evresinde başlat butonunun altında en çok 3 düşman türü (portre ikonu + "×n"; boss/kalkanlı/büyücü/destek önce, sonra sayıya göre), açıklama satırı yok (`ui/hud_status.gd fill_next_mix`, `hud.next_mix`); UI testi 5 görünümde ekran içinde, sağ panel/menü/başlat butonuyla çakışmıyor. Kamp tehdit teması ve biyom ağırlığı önerileri **uygulanmadı**: dalga üreteci (`scripts/camp_threat.gd`) tehdit bütçesi ve uzman türlerin tanıtım sırasını yapıyor, tema yok; bu bir denge değişikliği olduğu için ölçümle ayrı ele alınacak (açık öneri). *(22 Kas triyaj: tamamlanmış — kanıt `docs/research/orch/OPEN_TODOS.md`)*


game/ui/hud_status.gd:
  Line 529: 		fill_next_mix(seen.slice(maxi(0, seen.size() - 3)), false)

  Line 532: func fill_next_mix(kinds: Array, show_counts := true) -> void:


game/tests/test_enemy_info.gd:
  Line 50: 			g.hud.status.fill_next_mix(["normal", "normal", "support", "boss"])


game/docs/CODEMAP.md:
  Line 322:   API: update_counters, update_boss, update_wave, update_speed, layout_top_bar, update_director_fronts, fill_next_mix, enemy_tip, update_toast, show_banner, center_top
```
- READ `game/ui/hud.gd` lines 830-869
- READ `game/scripts/camp_dressing.gd` lines 536-580
- READ `game/scripts/camp_dressing.gd` lines 457-536
- GREP `{"path": "game/scripts", "pattern": "\\.biomes\\b|\"biomes\"|pick_run_biomes"}`

```
Found 6 matches
game/scripts/run_v3.gd:
  Line 387: 	var biomes: Dictionary = biomes_data().get("biomes", {})

  Line 397: 	var biomes: Dictionary = biomes_data().get("biomes", {})

  Line 403: static func pick_run_biomes(seed: int, count: int = 3) -> Array[String]:


game/scripts/game.gd:
  Line 350: 			v3_state()["biomes"] = [forced_biome, forced_biome, forced_biome]

  Line 352: 			v3_state()["biomes"] = RunV3.pick_run_biomes(int(campaign.run.seed))

  Line 1436: 	return RunV3.biome_for_map(campaign.run.v3.get("biomes", []), m_idx)
```
- GREP `{"path": "game/data/world_v1.json", "pattern": "entry|stages|placement|minimum_distance"}`

```
Found 5 matches
game/data/world_v1.json:
  Line 15:   "entry": {

  Line 16:     "note": "Permanent camps: equal route partition from minimum_distance tiles before castle to map.path[0]. Stage distances retained only as historical fallback. Exploration never moves a camp.",

  Line 17:     "stages": [

  Line 43:     "placement": "equal_route",

  Line 44:     "minimum_distance": 24
```
- READ `game/data/world_v1.json` lines 10-49
- READ `game/scripts/save_codec.gd` lines 580-619
- READ `game/scripts/save_system.gd` lines 194-268
- READ `game/scripts/save_system.gd` lines 269-323
- GREP `{"path": "game/scripts/game.gd", "pattern": "func _run_blob"}`

```
No matches found
```
- GREP `{"path": "game/scripts/save_system.gd", "pattern": "_run_blob"}`

```
Found 2 matches
game/scripts/save_system.gd:
  Line 51: 		"run": _run_blob(), "artifacts": game.artifacts.serialize(), "structure_run": game.structure_run.duplicate(true),

  Line 746: func _run_blob() -> Dictionary:
```
- READ `game/scripts/save_system.gd` lines 740-749
- GREP `{"path": "game/scripts/combat.gd", "pattern": "func push|move\\(e|move\\(target|force_move"}`

```
Found 8 matches
game/scripts/combat.gd:
  Line 1405: func move(e, dist: float, forced: bool, event_budget = null) -> void:

  Line 1440: 	_after_move(e, dist, forced, event_budget)

  Line 1449: func _after_move(e, dist: float, forced: bool, event_budget = null, route_ctx: Dictionary = {}) -> void:

  Line 1532: func push(e, o: Dictionary, ctx: Dictionary) -> void:

  Line 1537: 	var pre := phase_ops(subs, "before_force_move", true)

  Line 1539: 		count("phase.before_force_move", pre.size())

  Line 1560: 	move(e, d, true, ctx.budget)

  Line 1561: 	var post := phase_ops(subs, "before_force_move", false)
```
- READ `game/scripts/combat.gd` lines 1528-1567
- READ `game/scripts/v3_terrain.gd` lines 1-137
- READ `game/scripts/golem_defense.gd` lines 1-128
- READ `game/scripts/save_system.gd` lines 620-664
- READ `game/tests/test_run_v3_flow.gd` lines 1-103
- READ `game/scripts/save_codec.gd` lines 619-648
- READ `game/scripts/combat.gd` lines 1015-1084
- GREP `{"path": "game", "pattern": "enemy_boss_name|champion_fenwick_name"}`

```
Found 8 matches
game/data/camps_v2.json:
  Line 267:       "name_key": "champion_fenwick_name"


game/tests/test_enemies_v3.gd:
  Line 220: 		"enemy_clockwright_name", "enemy_piper_name", "enemy_armadillo_name", "enemy_oiler_name", "champion_fenwick_name", "champion_morwen_name",


game/ui/hud_status.gd:
  Line 371: 	return T.t(key if not key.is_empty() else "enemy_boss_name")       # commanders carry their own name (ENEMIES_V3 §5)


game/tests/test_ui_inspect.gd:
  Line 16: 	t.check(panel.title.text == T.t("camp_name", {"n": 1}) and panel.text().contains(T.t("enemy_boss_name")), "camp number, boss and army shown")   # names, not jobs (ENEMIES_V3)


game/scripts/locale/tr.json:
  Line 2563:     "enemy_boss_name": "Baron Karaçalı",

  Line 2829:     "champion_fenwick_name": "Yaşlı Fenwick",


game/scripts/locale/en.json:
  Line 2563:     "enemy_boss_name": "Baron Blackthorn",

  Line 2829:     "champion_fenwick_name": "Old Fenwick",
```
- READ `game/ui/hud_status.gd` lines 340-389
- READ `game/scripts/intro_director.gd` lines 235-284
- GREP `{"path": "game/scripts/game.gd", "pattern": "^func .*wave|^func .*spawn|^func .*camp|^func .*boss"}`

```
Found 19 matches
game/scripts/game.gd:
  Line 1132: func _waves(dt: float) -> void:

  Line 1209: func _spawn_rank(stream: Dictionary, dt: float, start: float) -> void:

  Line 1269: func _resolve_directed_wave() -> void:

  Line 1508: func can_double_wave() -> bool:

  Line 1522: func start_double_wave() -> void:

  Line 1662: func wave_clear_reward(n: int) -> float:

  Line 1681: func start_wave() -> void:

  Line 1723: func wave_plan(n: int) -> Array:

  Line 1744: func _wave_schedule_v2(n: int) -> Array:

  Line 1753: func order_wave(troops: Array, n: int, camp_id := -1) -> Array:

  Line 1765: func wave_gaps(n: int, size: int) -> Array:

  Line 1885: func wave_schedule(n: int) -> Array:

  Line 1943: func wave_hp(n: int) -> float:

  Line 2016: func wave_plan_count(n: int) -> int:

… (9 more lines)
```
- READ `game/tests/test_enemy_info.gd` lines 1-56
- GREP `{"path": "game/scripts/game.gd", "pattern": "func notify_key|func notify\\("}`

```
Found 2 matches
game/scripts/game.gd:
  Line 2251: func notify_key(key: String, t: String) -> void:

  Line 2257: func notify(t: String, kind := "info") -> void:
```
- READ `game/scripts/game.gd` lines 2251-2280
- GREP `{"path": "game/scripts", "pattern": "earn_faith"}`

```
Found 3 matches
game/scripts/enemy_camps.gd:
  Line 369: 		RunV3.earn_faith(game.account, fa)                 # K4: every kill pays faith, harder content pays more


game/scripts/run_v3.gd:
  Line 269: static func earn_faith(account, amount: float) -> void:


game/scripts/meta/faith_tree.gd:
  Line 206: 		RunV3.earn_faith(account, a * old_level + b * old_level * (old_level - 1))
```
- GREP `{"path": "game/scripts/save_codec.gd", "pattern": "completed_wave|next_wave"}`

```
Found 6 matches
game/scripts/save_codec.gd:
  Line 12: ## camps.{completed_wave,next_wave,states,recent}     | Stage C states and recent launches; older roads replay progress.

  Line 138: 		if not d.camps is Dictionary or not _integer(d.camps.get("completed_wave"), 0) or not _integer(d.camps.get("next_wave"), 1):

  Line 140: 		if int(d.camps.completed_wave) != int(d.wave) or int(d.camps.next_wave) != int(d.wave) + 1:

  Line 507: 	"camps": {"completed_wave": "int", "next_wave": "int",

  Line 600: 	if recent.size() != mini(2, int(blob.completed_wave)): return false

  Line 608: 		if not str(wave_key).is_valid_int() or int(wave_key) <= int(blob.completed_wave): return false
```
- GREP `{"path": "game/tests", "pattern": "rank_for|front_marker|show_roads"}`

```
Found 1 matches
game/tests/test_director_v1.gd:
  Line 143: 	t.check(not mark.is_empty() and int(mark.rank) == markers.rank_for(road, 1) and markers.rank_for(road, 1) <= 1,
```
- READ `game/tests/test_director_v1.gd` lines 115-174
- READ `game/tests/test_director_v1.gd` lines 210-279
- GREP `{"path": "game", "pattern": "try_spawn\\("}`

```
Found 4 matches
game/tools/army_combo_probe.gd:
  Line 170: 			if game.enemies.size() >= 96 or not game.try_spawn("normal", 2.0): break


game/tools/golem_defense_probe.gd:
  Line 64: 				if game.try_spawn(kind, 4.0): count += 1


game/tools/sandbox.gd:
  Line 209: 			if not game.try_spawn(q[1], start_s):


game/scripts/game.gd:
  Line 2044: func try_spawn(kind: String, entry := -1.0) -> bool:
```
- GREP `{"path": "game/tools/balance_calc/model.py", "pattern": "def armor_add_v3|armor_add|with_armor_add"}`

```
Found 7 matches
game/tools/balance_calc/model.py:
  Line 111: def armor_add_v3(tier: int) -> float:

  Line 112:     """RunV3.armor_add -- declared in data/run_v3.json; no caller found in GDScript."""

  Line 114:     return min(t["armor_add"] * (tier - 1), t["armor_cap"])

  Line 187:               variant: str = "actual", with_armor_add: bool = False,

  Line 191:     with_armor_add adds the declared-but-uncalled RunV3.armor_add on top.

  Line 195:     if with_armor_add:

  Line 196:         armor = clamp(armor + armor_add_v3(tier_of(map_index)), 0.0, 0.95)
```
- GREP `{"path": "game/scripts", "pattern": "money_mult"}`

```
Found 8 matches
game/scripts/game.gd:
  Line 1610: 	mana += back.mana + float(bonus.mana) * RunV3.money_mult(k)

  Line 1611: 	stones += int(back.stones) + roundi(float(bonus.stones) * RunV3.money_mult(k))


game/scripts/events.gd:
  Line 1453: 		var mm := RunV3.money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0


game/scripts/structures.gd:
  Line 348: 		var mm := preload("res://scripts/run_v3.gd").money_mult(game.v3_tier()) if game.has_method("v3_tier") else 1.0


game/scripts/enemy_camps.gd:
  Line 405: 				var mm := RunV3.money_mult(game.v3_tier()) * preload("res://scripts/v3_artifacts.gd").spoils_mult(game)


game/scripts/run_v3.gd:
  Line 63: static func money_mult(k: int) -> float:

  Line 87: 	return (float(e.base) + float(e.per_wave) * wave_in_map) * money_mult(k)

  Line 91: 	return float(cfg().economy.kill_mana) * money_mult(k)
```
- GREP `{"path": "game/scripts", "pattern": "RunV3\\.tower_price|tower_buys|reset_each_map"}`

```
Found 15 matches
game/scripts/economy.gd:
  Line 14: var tower_buys := 0                     # towers bought this run; never decreases on a sale

  Line 15: var supporter_buys := 0                 # of tower_buys, supporter bodies (split-counter price model); -1 = older save

  Line 147: 		return tower_buys

  Line 149: 	return sup if role == "supporter" else maxi(0, tower_buys - sup)

  Line 153: 	tower_buys += 1

  Line 263: 	return {"rune_buys": rune_buys.duplicate(), "tower_buys": tower_buys, "supporter_buys": maxi(0, supporter_buys)}

  Line 267: 	tower_buys = int(d.get("tower_buys", -1))      # -1: older save, set from its tower count after the towers load


game/scripts/save_codec.gd:
  Line 17: ## unlocked.{inv,tower,passive}, economy.tower_buys    | Catalog capacities; absent purchases infer from placed towers.

  Line 294: 	if not data is Dictionary or not _integer(data.get("tower_buys", -1), -1):

  Line 516: 	"economy": {"tower_buys": "int", "supporter_buys": "int"},


game/scripts/save_system.gd:
  Line 621: 	if game.economy.tower_buys < 0:                  # saves before tower_buys existed: one purchase per tower

  Line 622: 		game.economy.tower_buys = game.towers.size()

… (9 more lines)
```
- READ `game/scripts/bazaar_v3.gd` lines 855-884
- READ `game/scripts/game.gd` lines 1598-1619
- READ `game/tests/test_enemy_flow.gd` lines 1-60
- READ `game/tests/test_enemy_feel.gd` lines 1-60
- READ `game/tests/test_enemy_support.gd` lines 1-60
- READ `game/scripts/vfx/enemy_fx.gd` lines 425-489
- READ `game/scripts/vfx/enemy_fx.gd` lines 160-204
- GREP `{"path": "game/scripts/combat_statuses.gd", "pattern": "\\[\"op\"\\]|op =|\\\"op\\\""}`

```
Found 9 matches
game/scripts/combat_statuses.gd:
  Line 53: 				"op": o,

  Line 72: 				"op": o,

  Line 90: 			e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower), "power": float(ctx.power), "element": cb.visual_element(o, ctx)}

  Line 102: 				e.st[key] = {"op": o, "left": float(p.dur), "tower": int(ctx.tower), "element": cb.visual_element(o, ctx, "arcane")}

  Line 121: 				cur = {"op": o, "stacks": 0, "left": cb.effects.duration(4.0)}

  Line 140: 				cur = {"op": o, "stacks": 0, "left": cb.effects.duration(4.0)}

  Line 293: 			"op": o, "dps": float(p.get("dps", 0.0)), "per_tile": float(p.get("per_tile", 0.0)), "stack_left": timers,

  Line 320: 		cur.op = o

  Line 954: 			"tower": tw, "op": o, "element": cb.visual_element(o, ctx),
```
- GREP `{"path": "game/docs/design/run_v3/PLAYTEST_2026-12-09.md", "pattern": "düşman|şampiyon|kamp|dalga|B1|B2|G[0-9]"}`

```
Found 38 matches
game/docs/design/run_v3/PLAYTEST_2026-12-09.md:
  Line 17: | Hasar dağılımı | 3. harita 5. dalga: tek Delici 8.722 hasar; bunun **%62'si `v3_trail` zinciri** (`…v3_trail.v3_trail…` 7 kat iç içe) |

  Line 18: | Tanıtım | Bu koşuda yalnız gövdeler tanıtıldı; düşman tanıtımı hiç başlamadı |

  Line 23:    `.v3_trail` eklenir. Gücün çoğu bu hatadan geliyor (G1).

  Line 24: 2. Para harcanacak yer yok: çarşı küçük ve cazip değil, paketler bir glif; mana birikiyor (D4, B1).

  Line 25: 3. Boss haritası tek kamplı ve bütçesi normal haritaya yakın; kademe artışı (×1,40) tek kuleli build'i durdurmuyor (B2).

  Line 27:    ise yeni (G8). Profil sıfırlanmadı; sıfırlamaya gerek yok, v3 tanıtımı v3 bestiyerine bakmalı.

  Line 52: **D1 — Dalga düğme grubu (H1).** "Dalgayı başlat" + çift dalga karesi tek bir dikdörtgen sayılır: grubun genişliği =

  Line 53: iki düğme + 6 px aralık; grubun yatay merkezi = üst çubuğun yatay merkezi (dalga numarası altıgeninin merkeziyle aynı

  Line 54: x). Çift dalga kapalıyken (boss haritası, yalnız tek kamp) grup yalnız Başlat'tır ve yine ortalanır.

  Line 66: | **Kale Tezgâhı** | çarşı satırı (catalogue line, 8/8) | Kalenin her dalga yeniden dolan rafları. Boş kapasite **boş kart yuvası** olarak görünür (metin sayacı yok, sayı bölüm başlığının sağında "6 / 8"). |

  Line 99: tek cümle anahtar kelimeli (ör. **Delici:** "Mermisi hattaki en çok 3 düşmanı delip geçer, her delişte %20 zayıflar.").

  Line 116:    ("2 dalga sonra: −50 mana"), **şans** mor + zar ikonu ("%40: Nadir eser"). Satır metinleri motor tarafından

  Line 131: - "Düşman gücü: Kademe 3" (anahtar kelime **Kademe**, Alt: "Düşmanların güç basamağı. Her kademe düşman canını

  Line 133: - Değiştiriciler: "Düşmanların canı %30 fazla", "**Hızlı Sürü:** açılış dalgalarında koşucular 2 kat", "**Arazisiz:**

… (47 more lines)
```
- READ `game/docs/design/run_v3/PLAYTEST_2026-12-09.md` lines 192-214