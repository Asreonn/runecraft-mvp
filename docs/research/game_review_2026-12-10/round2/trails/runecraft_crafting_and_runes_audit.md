# Trail: RuneCraft crafting and runes audit
session `ses_d9fcba5d7ffeVuZnME20EpgsE6`, about 61.5 M tokens read; no report was written.


**REASONING:**

Let me start by exploring the game directory structure and reading the key files.


**TEXT:**

I'll start by reading the entry documents, then dig into the crafting/rune code paths.

- READ `game/CLAUDE.md` lines 1-67
- READ `game/docs/CODEMAP.md` lines 1-303

**REASONING:**

Let me continue reading the CODEMAP and then the key files. The task is an audit. I need to investigate thoroughly. Let me read DECISIONS.md, RUNE_MECHANICS.md, CRAFTING_V3.md, the data file, rune_lib.gd, combat.gd, minis.gd, Python resolver/sim, TODO.md.

Let me first finish reading CODEMAP (offset 304) and then look at the directory structure.

- READ `game/docs/CODEMAP.md` lines 304-617
- READ `game/TODO.md` lines 1-152

**REASONING:**

The TODO is huge. Let me focus. I need to read the design docs relevant to crafting/rune mechanics: docs/RUNE_MECHANICS.md, CRAFTING_V3.md, DECISIONS.md sections. Let me check file structure first.


**TEXT:**

Now let me survey the relevant files and docs.

- GLOB `{"pattern": "docs/*.md", "path": "game"}`

```
game/docs/PLAN_BALANCE_V1.md
game/docs/tartisma.md
game/docs/WORLD_FOG.md
game/docs/VFX_VISUAL_GUIDE.md
game/docs/PERF.md
game/docs/PACKS.md
game/docs/NAMES_PROPOSALS_gpt6luna.md
game/docs/MECHANICS_V2.md
game/docs/ECONOMY_STACKING.md
game/docs/DECISIONS.md
game/docs/CRAFTING_V3.md
game/docs/CODE_REVIEW_2026-11-01.md
game/docs/CODEMAP.md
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
… (3 more lines)
```
- GLOB `{"pattern": "data/*rune*", "path": "game"}`

```
game/data/rune_colors_v4.json
game/data/rune_mechanics_v1.json
```
- GLOB `{"pattern": "tests/*craft*", "path": "game"}`

```
game/tests/test_crafting_v3_runtime.gd
game/tests/test_crafting_v3_minis.gd
game/tests/test_crafting_v3_legacy.gd
game/tests/test_crafting_v3_compiler.gd
game/tests/test_craft_explain.gd
game/tests/test_craft.gd
game/tests/test_crafting_v4_130_matrix.gd
game/tests/test_crafting_v4.gd
game/tests/test_crafting_v3_ui.gd
game/tests/test_meta_craft.gd
```
- GLOB `{"pattern": "tests/*rune*", "path": "game"}`

```
game/tests/test_curated_runestone.gd
game/tests/test_rune_inspector_graph.gd
game/tests/test_rune_vnext.gd
game/tests/test_rune_vnext_pairs.gd
game/tests/test_wind_rune.gd
```

**REASONING:**

Let me read the design docs on crafting/rune mechanics. Start with RUNE_MECHANICS.md and CRAFTING_V3.md, and grep DECISIONS for relevant sections.

- READ `game/docs/RUNE_MECHANICS.md` lines 1-355
- READ `game/docs/CRAFTING_V3.md` lines 1-110

**REASONING:**

Now let's look at DECISIONS.md for relevant sections: 'Crafting Engine V4', 'Rune Kit vNext', poison/water sections. It's probably big. Let me grep.

- GREP `{"pattern": "Crafting Engine V4|Rune Kit vNext|Zehir|zehir|Poison|poison|Su |Water|water", "path": "game/docs/DECISIONS.md", "limit": 80}`

```
Found 71 matches
game/docs/DECISIONS.md:
  Line 30: | 7 | **Light / Fog of War**, **Golem defence** and **Poison heal suppression** stay in the design. Fog of War and exploration are now built (decisions 13–15); light runes extending sight (`probe.sight_radius`, the reserved "currently visible" state) are prepared, not built. Golem defence now receives enemy contact damage (BD/D6 below); heal suppression gains meaning through healer enemies. Nothing here is removed. | fog: implemented (v1); light sight: future; golem defence: BD/D6 implemented, headless acceptance below; heal suppression: support enemies |

  Line 33: | 10 | **Status stacking and credit:** damage-over-time statuses (**burn, poison, bleed**) are **one instance per tower** — two towers with the same recipe each burn the enemy with their own clock and credit. Utility statuses (**slow, wet, armor shred, blind, lit**) stay one instance per recipe node and the strongest wins, so they never multiply. Economy v2 keeps **mana mark** ownership per tower + recipe node to arbitrate competing converters, while each HP removal still converts once (decision 18). Death effects (**poison contagion, frozen-death shards, crystal grafts**) are credited to the tower that owns the effect, never to the killer. | decided; implemented in Godot and the Python reference, tested |

  Line 40: | 17 | **Faster, more crowded pace** (user, 2026-11-02: "more enemies, faster towers, higher stack requirements, the same balance, more to look at"). In data `scale`: tower attack ×2, power of each attack ×0.40, enemies per wave ×1.5, enemy HP ×0.67. Thresholds ×1.5, except Ice: Ice cold threshold 3 → **4** (the research's 5 broke freeze combos); Electric charge 3 → 5; Poison stacks and Blood intensity ×1.5. Burn, poison and bleed damage per second are compensated. The W01 kind order remains; **AM9 makes every release lane-admitted; AN9 removes the long pack gaps for a continuous army** (see below). Research: `docs/research/scale_v1/REPORT.md`, 1,984 waves. Balance stays close on average (kill rate within 3.8 points), not per setup. Frame rate in the late-game stress test: iGPU 65 → 45 fps (accepted "for now"), NVIDIA 260 → 287 fps. The Python reference does not model `scale`; it is a Godot runtime layer. | decided by the user; implemented; tested |

  Line 42: | 19 | **Closed and pending mechanics** (user, 2026-11-02): **M02 is cancelled for good** — a frozen death never starts a new root event by itself; chains stay limited by the recipe structure and the event budget (do not ask again). **T02 is closed**: the proposal to lower Poison G5's max stacks (5 → 3) is rejected; the cap keeps its pre-pace base 5, which decision 17's stack scaling (×1.5) makes **8** in data (reconciled in decision 20). **T01 waits**: the old ice numbers are not applied; first measure the real trigger rates and freeze durations of ice combos under the current pace (threshold 4) and M01. **M09 is approved** as infrastructure: field enter/exit events usable by future rune abilities; existing fire/ice/other fields are not rewired to it; no new rune or UI. **Tower class icons**: one Penpot icon per class showing its attack character. **Economy v2 values are kept**: one Mana investment ×1.64 is inside the wanted ×1.5–2 band; three investments need not reach ×2.5; before any new numbers, study net return, lost defence and affordable builds. No new numbers for economy, ice or combat scale without test results. |

  Line 43: | 20 | **Passive decisions and the Poison G5 cap** (user, 2026-11-02, from `docs/research/passive_v2/REPORT.md`). **Echo T3** alternates 5 / 4 attacks (twice in 9); T1 / T2 / T4 / T5 stay 6 / 5 / 4 / 3 (`echo.cycle` in `data/towers_v1.json`). The rhythm is deterministic from the tower's attack count, which saves now store (older saves start at 0, so a load never gives an early Echo). **Echo on damage-over-time** no longer keeps a doubled program for the status' life: burn / poison / bleed store the canonical program, and an Echo application leaves **one** deferred right for the next natural tick (bleed: the next walked tile; fire trail: the next trail's first field delivery). The right lives until that application's own end, is not stacked or extended by another Echo or by refreshes, and ICD / budget rejections use it up; immediate events of the Echo application (threshold, rupture) still repeat at once. **Breaking Point on poison** lowers only the threshold (`stack_threshold`); the stack cap stays the compiled `max_stacks` (cold / charge / bleed unchanged: their cap is their threshold). **Poison G5 max stacks = 8** is kept: decision 17 scaled the base 5 by ×1.5; T02 was the rejected 5 → 3 cut and is not reopened. Threshold and cap are separate numbers: never change both by accident. Tests: `tests/test_passive_v2.gd` (Echo rhythm and save, Echo-DoT acceptance N / E 3 / 4 / 5 → 4 / 5, ten seconds 11 grafts, Breaking Point G1 … G5). | decided by the user; implemented in Godot (the Python reference has no tower passives); tested |

  Line 183: clock is distance-based; Fracture's lower poison cap can reduce sustained damage. These

  Line 208: parametreleri ve davranışı korunur. Zehir ihracı temel mevcut G1 yığılmasını taşır;

  Line 706:   Ateş/zehir/kan ve alan süre/hasarları ortak spec'te; saniyelik tik, kanın

  Line 707:   mesafe saati, nesil/olay/alan bütçeleri korunur. Zehir G5 tavanı hâlâ 8.

  Line 792: yerine çalı/taş aileleri de kullanılır. Su kıyısının sazları mevcut bantlarında,

  Line 897: Yeni kontrol gücü aşıdaki mevcut derinlik/katsayı cezasına tabidir. Zehirin yalnız

  Line 898: DoT tikleri `armor_bypass` kadar zırhı aşar; doğrudan Zehir öğeli hasar bu ayrıcalığı

  Line 1026: - L04 gerçek poison/cold/charge/bleed kayıtlarını toplar; hasar için veri tavanı,

  Line 1246: G3/W11 ve G5/W21 Taş Deri→Zehir G4→Buz G2; normal/iri kalabalık, temas DPS'i

… (113 more lines)
```
- READ `game/docs/DECISIONS.md` lines 1-80

**REASONING:**

This is a large task. Let me read the key sections of DECISIONS.md around Crafting Engine V4 (1620+) and Rune Kit vNext (1306+), and the poison/water section (3068+). Also read the data spec. Let me do multiple reads in parallel.

- READ `game/docs/DECISIONS.md` lines 1300-1439
- READ `game/docs/DECISIONS.md` lines 1615-1734
- READ `game/docs/DECISIONS.md` lines 3060-3116

**REASONING:**

Now let's read the data spec and the key scripts. The data file is likely huge. Let me check its size and structure first.

- EXECUTE `{"code": "const out = await tools.shell ? null : null;\nreturn 'no shell';"}`

```
no shell
```
- READ `game/data/rune_mechanics_v1.json` lines 1-120
- READ `game/scripts/rune_lib.gd` lines 1-180

**REASONING:**

This is a huge codebase. I need to be efficient but thorough. Let me think about what the audit area covers:

- Runes as data (data/rune_mechanics_v1.json)
- scripts/rune_lib.gd (recipes, compile)
- scripts/combat.gd run_event (payload/propagator families)
- scripts/minis.gd (grafted summons)
- grades, grafts, combine = grade
- craft UI
- parity with Python resolver.py, sim.py
- Design: RUNE_MECHANICS.md, CRAFTING_V3.md, DECISIONS 'Crafting Engine V4', 'Rune Kit vNext', poison/water sections

I need to follow real code paths and data. Given the size, I'll strategically read key functions and compare against Python. Let me use grep to find key functions in rune_lib.gd and combat.gd, then read those regions.

Let me get an overview of function definitions in rune_lib.gd and resolver.py.

- GREP `{"pattern": "^func |^static func ", "path": "game/scripts/rune_lib.gd", "limit": 120}`

```
Found 107 matches
game/scripts/rune_lib.gd:
  Line 25: func _init(spec_path: String = "") -> void:

  Line 47: func _index_rune(rid: String, r: Dictionary) -> void:

  Line 58: func register_rune(rune_id: String, rune_def: Dictionary, locale_entry: Dictionary = {}) -> Array[String]:

  Line 73: func unregister_rune(rune_id: String) -> void:

  Line 84: func _default_rune_locale(rune_id: String, r: Dictionary) -> Dictionary:

  Line 92: func validate_rune_def(rune_id: String, r: Dictionary) -> Array[String]:

  Line 114: static func _check_families(value: Variant, path: String, errors: Array[String]) -> void:

  Line 129: static func _catalog_errors(rid: String, r: Dictionary) -> Array[String]:

  Line 149: func validate_spec() -> Array[String]:

  Line 155: func _error(code: String, message: String) -> Dictionary:

  Line 158: func _repr(value: Variant) -> String:

  Line 185: func parse(text: String) -> Dictionary:

  Line 201: func _peek(ctx: Dictionary) -> Variant:

  Line 204: func _take(ctx: Dictionary, expect: Variant = null) -> Variant:

… (185 more lines)
```
- GREP `{"pattern": "^def |^class ", "path": "game/rules/python/resolver.py", "limit": 160}`

```
Found 75 matches
game/rules/python/resolver.py:
  Line 40: class RecipeError(ValueError):

  Line 46: def _check_families(value, path, errors):

  Line 60: def catalog_errors(rune_id, rune):

  Line 79: def load_spec(path: Path = SPEC_PATH) -> dict:

  Line 98: class Node:

  Line 143: def parse(text: str, spec: dict = SPEC) -> Node:

  Line 210: def validate(n: Node, spec: dict = SPEC) -> None:

  Line 254: def canonical(n: Node, spec: dict = SPEC) -> str:

  Line 271: def sorted_kids(kids, spec: dict = SPEC):

  Line 278: class Op:

  Line 302: class Rejection:

  Line 310: class Compiled:

  Line 323: def grade_stats(rune: dict, g: int) -> dict:

  Line 330: def _resolve(v, stats):

… (121 more lines)
```
- GREP `{"pattern": "^ \"[a-z_]+\":|^  \"[a-z_]+\": \\{", "path": "game/data/rune_mechanics_v1.json", "limit": 200}`

```
Found 135 matches
game/data/rune_mechanics_v1.json:
  Line 2:  "schema": "runecraft.rune_mechanics",

  Line 3:  "version": 2,

  Line 4:  "date": "2026-11-22",

  Line 5:  "status": "Crafting Engine V4 (70 abilities, 3 craft modes, K-V4-01..K-V4-10; Wind provisional)",

  Line 6:  "sources": {

  Line 11:  "principles": [

  Line 16:  "reference": {

  Line 22:   "wave": {

  Line 33:  "coefficients": {

  Line 75:   "width_params": {

  Line 147:   "graft_event_power": {

  Line 154:  "budgets": {

  Line 160:  "interactions": [

  Line 247:  "carriers": {

… (241 more lines)
```

**TEXT:**

I'll read the core rune compiler in full, then compare it against the Python resolver.

- READ `game/scripts/rune_lib.gd` lines 181-660
- READ `game/scripts/rune_lib.gd` lines 661-1220
- READ `game/scripts/rune_lib.gd` lines 1221-1582

**TEXT:**

Now the Python resolver, to compare against the Godot compiler.

- READ `game/rules/python/resolver.py` lines 1-360
- READ `game/rules/python/resolver.py` lines 361-920
- READ `game/rules/python/resolver.py` lines 921-1200
- GREP `{"pattern": "PathGather", "path": "game/data/rune_mechanics_v1.json", "limit": 60}`

```
Found 4 matches
game/data/rune_mechanics_v1.json:
  Line 531:   "PathGather": "yolda yakınsama",

  Line 4899:      "family": "PathGather",

  Line 5025:       "operator": "PathGather",

  Line 5034:         "family": "PathGather",
```
- GREP `{"pattern": "\"route_flow\"", "path": "game/data/rune_mechanics_v1.json", "limit": 60}`

```
Found 4 matches
game/data/rune_mechanics_v1.json:
  Line 4917:      "route_flow": {

  Line 4944:      "route_flow": {

  Line 5092:         "route_flow": {

  Line 5199:         "route_flow": {
```
- READ `game/data/rune_mechanics_v1.json` lines 4832-5214
- GREP `{"pattern": "^func |^static func |^const |^var ", "path": "game/scripts/combat.gd", "limit": 200}`

```
Found 200 matches
game/scripts/combat.gd:
  Line 7: const V3Terrain := preload("res://scripts/v3_terrain.gd")

  Line 8: const V3Artifacts := preload("res://scripts/v3_artifacts.gd")

  Line 9: const CombatFields := preload("res://scripts/combat_fields.gd")

  Line 10: const CombatPropagators := preload("res://scripts/combat_propagators.gd")

  Line 11: const CombatStatuses := preload("res://scripts/combat_statuses.gd")

  Line 12: const CombatRoutes := preload("res://scripts/combat_routes.gd")

  Line 13: const CombatGeometry := preload("res://scripts/combat_geometry.gd")

  Line 14: const SummonRuntime := preload("res://scripts/summon_runtime.gd")

  Line 15: const SpecCombat := preload("res://scripts/meta/spec_combat.gd")

  Line 16: const Bodies := preload("res://scripts/bodies.gd")

  Line 17: const Artifact := preload("res://scripts/artifact_effects.gd")

  Line 18: const Towers := preload("res://scripts/towers.gd")

  Line 19: const Crit := preload("res://scripts/crit.gd")

  Line 20: const BuildMods := preload("res://scripts/meta/build_mods.gd")

… (374 more lines)
```
- GREP `{"pattern": "^func |^    def |^class |^PAYLOAD|^PROPAGATORS|^SUMMONS", "path": "game/rules/python/sim.py", "limit": 250}`

```
Found 167 matches
game/rules/python/sim.py:
  Line 36: PAYLOAD = resolver.RUNTIME_PAYLOAD

  Line 37: PROPAGATORS = resolver.RUNTIME_PROPAGATORS

  Line 44: class Enemy:

  Line 91:     def __post_init__(self):

  Line 95:     def strongest_status_value(self, parameter):

  Line 98:     def effective_control_resist(self) -> float:

  Line 101:     def effective_armor(self) -> float:

  Line 116:     def control_factor(self) -> float:

  Line 119:     def has(self, status: str) -> bool:

  Line 122:     def get(self, status: str):

  Line 127: class Field:

  Line 176:     def __post_init__(self):

  Line 182: class Ctx:

  Line 245: class World(CombatStatuses):

… (305 more lines)
```
- READ `game/scripts/combat.gd` lines 352-561
- READ `game/rules/python/sim.py` lines 1222-1341
- READ `game/rules/python/sim.py` lines 182-311
- READ `game/scripts/combat.gd` lines 121-355
- READ `game/data/rune_mechanics_v1.json` lines 554-753
- READ `game/data/rune_mechanics_v1.json` lines 5651-5750
- READ `game/data/rune_mechanics_v1.json` lines 6274-6415
- READ `game/scripts/economy.gd` lines 1-271
- GREP `{"pattern": "func combine_fee|combine_fee\\(", "path": "game/scripts", "limit": 40}`

```
Found 9 matches
game/scripts/economy.gd:
  Line 68: ## combine fee on the way (fee = combine_fee(input grade): G2 +10, G3 +40, G4 +110, G5 +260). Buying advances the

  Line 85: func combine_fees(grade: int) -> int:

  Line 88: 		fees = 2 * fees + game.combine_fee(g - 1)


game/scripts/v3_artifacts.gd:
  Line 130: static func combine_fee_mult(game) -> float:


game/scripts/rune_store.gd:
  Line 155: func body_combine_fee(grade: int) -> int:

  Line 176: 	var bfee := body_combine_fee(int(ra.grade))

  Line 300: 	var fee: int = game.combine_fee(int(ra.grade))

  Line 356: 	var fee: int = game.combine_fee(int(t.rune.grade))


game/scripts/game.gd:
  Line 3286: func combine_fee(grade: int) -> int:
```
- GREP `{"pattern": "\"economy\"|tower_price|rune_price", "path": "game/data/camps_v2.json", "limit": 40}`

```
Found 3 matches
game/data/camps_v2.json:
  Line 297:   "economy": {

  Line 302:     "tower_price_max_mult": 12.0,

  Line 303:     "tower_price": {
```
- READ `game/scripts/game.gd` lines 3270-3309
- READ `game/data/camps_v2.json` lines 290-329
- READ `game/scripts/rune_store.gd` lines 1-738
- READ `game/ui/craft_table.gd` lines 1-852
- GREP `{"pattern": "^func (craft|do_craft|graft_check|craft_fee|take_output|craft_clear|craft_remove|combine|socket|add_pending|remove_pending|ungraft)", "path": "game/scripts/game.gd", "limit": 60}`

```
Found 18 matches
game/scripts/game.gd:
  Line 2413: func combine_bodies_cross_type(target_slot: int, donor_slot: int) -> bool:

  Line 3286: func combine_fee(grade: int) -> int:

  Line 3290: func combine(a: int, b: int) -> bool:

  Line 3309: func socket(t, idx: int, combine_same := true) -> bool:

  Line 3323: func combine_on_tower(t, idx: int) -> bool:

  Line 3334: func socket_output(t) -> bool:

  Line 3362: func craft_set_base(idx: int) -> bool:

  Line 3368: func craft_clear() -> bool:

  Line 3382: func graft_check(ability: String, donor) -> Array:

  Line 3402: func craft_add(ability: String, idx: int, pick := "") -> bool:

  Line 3408: func craft_remove_pending(ability: String, i: int) -> bool:

  Line 3413: func craft_ungraft(ability: String, i: int) -> bool:

  Line 3423: func craft_set_root_replacement(idx: int) -> bool:

  Line 3428: func craft_remove_root_replacement() -> bool:

… (7 more lines)
```
- READ `game/scripts/game.gd` lines 3309-3488
- GREP `{"pattern": "\\.cost\\(|craft_fee\\(|graft_fee\\(", "path": "game", "include": "*.gd", "limit": 80}`

```
Found 70 matches
game/scripts/rune_store.gd:
  Line 690: 	var fee: int = game.craft_fee()


game/ui/hud_refresh.gd:
  Line 69: 		craft_fee = g.craft_fee()


game/ui/craft_table.gd:
  Line 362: 	var fee: int = game.craft_fee()


game/scripts/rune_lib.gd:
  Line 1415: func graft_fee(n: int) -> float:

  Line 1430: 		fees += graft_fee(size)

  Line 1438: 			fees += graft_fee(size)


game/ui/craft_graph_expanded.gd:
  Line 534: 	var fee: int = game.craft_fee()


game/tests/test_artifacts_transactions.gd:
  Line 64: 	t.check(g.hud.refresh_ui.craft_fee == g.craft_fee(), "R01 boss progress refreshes cached HUD craft fee")

  Line 66: 	var fee: int = g.craft_fee()

… (185 more lines)
```
- READ `game/tests/test_crafting_v4.gd` lines 360-499
- READ `game/scripts/rune_modes.gd` lines 1-278
- READ `game/rules/python/rune_modes.py` lines 1-260
- READ `game/scripts/rune_slot_migrations.gd` lines 1-67
- READ `game/ui/graft_ring.gd` lines 1-430
- READ `game/scripts/minis.gd` lines 1-536
- READ `game/rules/python/sim.py` lines 1343-1612
- READ `game/scripts/summon_runtime.gd` lines 1-141
- READ `game/data/rune_mechanics_v1.json` lines 1736-2020
- READ `game/data/rune_mechanics_v1.json` lines 2018-2309
- GREP `{"pattern": "\"poison_tick\"|\"toxic_stack\"|\"corrosion\"|\"contagion\"|\"resistant_toxin\"|\"hydrostatic_head\"|\"decompression\"|\"pressure_wave\"", "path": "game/scripts/locale/tr.json", "limit": 80}`

```
Found 8 matches
game/scripts/locale/tr.json:
  Line 179:         "poison_tick": {

  Line 185:         "toxic_stack": {

  Line 191:         "corrosion": {

  Line 197:         "contagion": {

  Line 203:         "resistant_toxin": {

  Line 227:         "hydrostatic_head": {

  Line 233:         "decompression": {

  Line 239:         "pressure_wave": {
```
- GREP `{"pattern": "\"poison_tick\"|\"toxic_stack\"|\"corrosion\"|\"contagion\"|\"resistant_toxin\"|\"hydrostatic_head\"|\"decompression\"|\"pressure_wave\"", "path": "game/scripts/locale/en.json", "limit": 80}`

```
Found 8 matches
game/scripts/locale/en.json:
  Line 179:         "poison_tick": {

  Line 185:         "toxic_stack": {

  Line 191:         "corrosion": {

  Line 197:         "contagion": {

  Line 203:         "resistant_toxin": {

  Line 227:         "hydrostatic_head": {

  Line 233:         "decompression": {

  Line 239:         "pressure_wave": {
```
- READ `game/scripts/locale/tr.json` lines 120-279
- READ `game/scripts/locale/en.json` lines 120-279
- READ `game/scripts/combat.gd` lines 955-1274
- READ `game/rules/python/sim.py` lines 2045-2234
- GREP `{"pattern": "\"\\$[a-z_]+\"", "path": "game/data/rune_mechanics_v1.json", "limit": 300}`

```
Found 216 matches
game/data/rune_mechanics_v1.json:
  Line 811:      "amount": "$hit"

  Line 817:      "dps": "$burn_dps",

  Line 818:      "dur": "$burn_dur",

  Line 820:      "trail_dps": "$trail_dps",

  Line 821:      "trail_dur": "$trail_dur",

  Line 822:      "trail_r": "$trail_r"

  Line 830:      "every": "$ember_every",

  Line 840:        "amount": "$ember_dmg"

  Line 850:      "every": "$heat_ticks",

  Line 852:      "r": "$heat_r",

  Line 858:        "amount": "$heat_dmg"

  Line 902:         "amount": "$hit"

  Line 946:         "dps": "$burn_dps",

  Line 947:         "dur": "$burn_dur",

… (403 more lines)
```
- READ `game/data/rune_mechanics_v1.json` lines 756-1120
- READ `game/scripts/combat.gd` lines 1275-1404
- READ `game/scripts/locale/en.json` lines 60-121
- GREP `{"pattern": "_burn_drop_trail|drop_trail|trail_dps", "path": "game/scripts/combat_statuses.gd", "limit": 40}`

```
Found 4 matches
game/scripts/combat_statuses.gd:
  Line 309: 		if s == "burn" and float(p.get("trail_dps", 0)) > 0:

  Line 310: 			cb._burn_drop_trail(e, cur, p)           # user 2026-11-24: the trail starts at ignition, no walk needed

  Line 603: 			if float(bp.get("trail_dps", 0)) > 0 and v.get("last_drop_t", null) != null and v.left > 0.0 \

  Line 605: 				cb._burn_drop_trail(e, v, bp)
```
- GREP `{"pattern": "_burn_drop_trail|trail_dps", "path": "game/rules/python/sim.py", "limit": 40}`

```
Found 4 matches
game/rules/python/sim.py:
  Line 2347:         """Continuous Fire Trail strip under a burning enemy (Godot combat._burn_drop_trail, G2 / H14)."""

  Line 2361:                 [_dmg_op(float(bp["trail_dps"]), str(v.get("element", "fire")), "trail")],

  Line 2409:                 if float(bp.get("trail_dps", 0)) > 0 and self.t - float(v.get("last_drop_t", -1e9)) >= min(0.35, float(bp.get("trail_dur", 1.0)) * 0.25):

  Line 2587:                 if float(bp.get("trail_dps", 0)) > 0 and abs(e.x - float(v["last_drop"])) >= 0.18:
```
- READ `game/docs/RUNES_REPORT.md` lines 1-120
- GREP `{"pattern": "skip|SKIP|xfail|todo", "path": "game/tests", "include": "test_craft*.gd", "limit": 60}`

```
No matches found
```
- GLOB `{"pattern": "tests/python/*.py", "path": "game"}`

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
- GLOB `{"pattern": "tests/test_*.gd", "path": "game", "limit": 200}`

```
game/tests/test_craft_explain.gd
game/tests/test_craft.gd
game/tests/test_castle_court.gd
game/tests/test_castle5.gd
game/tests/test_card_slots.gd
game/tests/test_campaign.gd
game/tests/test_camp_spread.gd
game/tests/test_camp_spacing.gd
game/tests/test_camera.gd
game/tests/test_bot_front_coverage.gd
game/tests/test_boss_rows.gd
game/tests/test_boss_relic_reward.gd
game/tests/test_bazaar_v3.gd
game/tests/test_bazaar_ui_v3.gd
game/tests/test_autosave_ui.gd
game/tests/test_audio_director.gd
game/tests/test_artifacts_v2b.gd
game/tests/test_artifacts_v2.gd
game/tests/test_artifacts_transactions.gd
game/tests/test_artifacts_rewards.gd
game/tests/test_artifacts_combat.gd
game/tests/test_artifacts.gd
game/tests/test_artifact_texts.gd
game/tests/test_army_waves.gd
game/tests/test_army_ranks.gd
game/tests/test_army_feel.gd
game/tests/test_army_balance.gd
game/tests/test_armory.gd
game/tests/test_api.gd
game/tests/test_altar_blessing.gd
… (172 more lines)
```
- READ `game/tests/python/compiler_parity.py` lines 1-176
- READ `game/scripts/combat_propagators.gd` lines 1-741
- READ `game/rules/python/sim.py` lines 2960-3479
- READ `game/rules/python/sim.py` lines 883-1032
- READ `game/scripts/combat.gd` lines 1629-1748
- GREP `{"pattern": "func chain_mods", "path": "game/scripts/meta/spec_combat.gd"}`

```
Found 1 matches
game/scripts/meta/spec_combat.gd:
  Line 238: static func chain_mods(cb, tower: int) -> Dictionary:
```
- READ `game/scripts/meta/spec_combat.gd` lines 225-301
- GREP `{"pattern": "v3_chain_pierce_power|chain_range|v3_chain_first_fork|V3_ECHO_ARC|v3_chain_bounces_mult", "path": "game/data", "limit": 40}`

```
Found 9 matches
game/data/artifacts_v3.json:
  Line 382:     "V3_ECHO_ARC": {


game/data/meta/spec_v3.json:
  Line 2041:      "stat": "chain_range",

  Line 2171:      "stat": "chain_range",


game/data/meta/progression_v1.json:
  Line 184:    "chain_range": [


game/data/rune_mechanics_v1.json:
  Line 155:   "chain_range_tiles": 1.5,

  Line 167:     "chain_range_mult": 1.5,


game/data/meta/faith_tree_v1.json:
  Line 989:      "stat": "v3_chain_first_fork",

  Line 1021:      "stat": "v3_chain_bounces_mult",

  Line 1334:      "stat": "v3_chain_pierce_power",
```
- READ `game/data/meta/faith_tree_v1.json` lines 975-1034
- READ `game/data/meta/faith_tree_v1.json` lines 1320-1349
- READ `game/data/artifacts_v3.json` lines 375-404
- GREP `{"pattern": "static func same_item|static func same_body|static func is_v2_body|static func v2_body_ok", "path": "game/scripts/towers.gd"}`

```
Found 3 matches
game/scripts/towers.gd:
  Line 65: static func same_item(a, b) -> bool:

  Line 95: static func is_v2_body(item) -> bool:

  Line 99: static func v2_body_ok(item) -> bool:
```
- READ `game/scripts/towers.gd` lines 55-114
- GREP `{"pattern": "^static func |^func ", "path": "game/scripts/rune_describe.gd", "limit": 80}`

```
Found 40 matches
game/scripts/rune_describe.gd:
  Line 24: static func op_text(rl, o: Dictionary) -> String:

  Line 28: static func _op_limits(rl, p: Dictionary) -> String:

  Line 42: static func effect_name(rl, o: Dictionary) -> String:

  Line 67: static func _summon_features(rl, o: Dictionary) -> String:

  Line 92: static func _inline_text(rl, o: Dictionary, slot: String) -> String:

  Line 102: static func _native_effects(rl, o: Dictionary) -> String:

  Line 111: static func _transform_text(rl, o: Dictionary) -> String:

  Line 152: static func _status_op_text(rl, p: Dictionary) -> String:

  Line 225: static func _op_text(rl, o: Dictionary) -> String:

  Line 350: static func _power_pct(rl, p: Dictionary) -> String:

  Line 354: static func describe(rl, text_or_compiled: Variant) -> String:

  Line 391: static func _kid_lines(rl, n: Dictionary, a: Dictionary, path: String, depth: int,

  Line 429: static func _first_sentences(text: String, keep: int) -> String:

  Line 437: static func _delivery_note(rl, a: Dictionary, ops: Array) -> String:

… (51 more lines)
```
- READ `game/scripts/rune_describe.gd` lines 744-911
- READ `game/data/rune_mechanics_v1.json` lines 1117-1736
- READ `game/data/rune_mechanics_v1.json` lines 2307-3181
- READ `game/data/rune_mechanics_v1.json` lines 3180-4039
- GREP `{"pattern": "\"under\": \\[", "path": "game/data/rune_mechanics_v1.json", "limit": 40}`

```
Found 3 matches
game/data/rune_mechanics_v1.json:
  Line 826:      "under": [

  Line 846:      "under": [

  Line 1501:      "under": [
```
- GREP `{"pattern": "acid_shred|corrosion|heal_supp", "path": "game/scripts", "limit": 80}`

```
Found 34 matches
game/scripts/combat_statuses.gd:
  Line 248: ## Armor removed per DoT stack: the Corrosion transform (op param `acid_shred`, any DoT host) or, on poison, the run-v3

  Line 251: 	var acid := float(p.get("acid_shred", 0.0))

  Line 252: 	if s == "poison" and bm_dot != null and bm_dot.any("v3_poison_acid_shred"):

  Line 253: 		acid = maxf(acid, float(bm_dot.flat("v3_poison_acid_shred", {"status": "poison"})))

  Line 301: 		if acid > 0.0: cur["acid_shred"] = acid           # Corrosion (poison G3, any DoT host) and/or the v3 acid modifier

  Line 324: 	if acid_r > float(cur.get("acid_shred", 0.0)): cur["acid_shred"] = acid_r


game/scripts/enemy_v3_runtime.gd:
  Line 73: 	var actual := minf(missing, amount * (1.0 - Support.heal_suppression(e, combat.game.now)))

  Line 76: 	combat.count("support.heal_suppressed", minf(missing, amount) - actual)


game/scripts/enemy_support.gd:
  Line 41: 		var actual := minf(missing, heal * (1.0 - heal_suppression(ally, now)))

  Line 44: 		stats["support.heal_suppressed"] = float(stats.get("support.heal_suppressed", 0.0)) + minf(missing, heal) - actual

  Line 68: static func heal_suppression(ally, now := -1.0) -> float:

  Line 77: 		suppression = maxf(suppression, float(params.get("heal_supp", 0.0)))

… (53 more lines)
```
- GREP `{"pattern": "acid_shred|heal_supp", "path": "game/rules/python", "limit": 80}`

```
Found 19 matches
game/rules/python/enemy_v3.py:
  Line 155:     from enemy_support import heal_suppression

  Line 162:         actual = min(missing, amount * (1 - heal_suppression(enemy)))

  Line 166:             stats["support.heal_suppressed"] = stats.get("support.heal_suppressed", 0.) + min(missing, amount) - actual


game/rules/python/sim_statuses.py:
  Line 225:         acid_shred = 0.0

  Line 226:         if s == "poison" and bm is not None and bm.any("v3_poison_acid_shred"):

  Line 227:             acid_shred = float(bm.flat("v3_poison_acid_shred", {"status": "poison"}))

  Line 228:         acid_shred = max(acid_shred, float(p.get("acid_shred", 0.0) or 0.0))   # Corrosion (poison G3) on any DoT host

  Line 241:                 "acid_shred": acid_shred,

  Line 258:         cur["acid_shred"] = max(float(cur.get("acid_shred", 0.0)), acid_shred)


game/rules/python/enemy_support.py:
  Line 10: def heal_suppression(ally):

  Line 18:         suppression = max(suppression, params.get('heal_supp', 0.0))

  Line 60:         actual = min(missing, heal * (1 - heal_suppression(ally)))

… (17 more lines)
```
- READ `game/scripts/enemy.gd` lines 690-759
- READ `game/rules/python/sim.py` lines 91-130
- GREP `{"pattern": "\"stacks\"", "path": "game/scripts/combat_statuses.gd", "limit": 40}`

```
Found 5 matches
game/scripts/combat_statuses.gd:
  Line 42: 	var artifact_before: int = int(cur.get("stacks", cur.get("int", 0))) if cur else 0

  Line 121: 				cur = {"op": o, "stacks": 0, "left": cb.effects.duration(4.0)}

  Line 140: 				cur = {"op": o, "stacks": 0, "left": cb.effects.duration(4.0)}

  Line 294: 			"stacks": n, "left": dur, "int": 1, "rate": cb.tick_rate(int(ctx.tower), o), "gen": int(ctx.gen), "tower": int(ctx.tower),

  Line 833: 	if record.has("stacks") and fresh:
```
- GREP `{"pattern": "\"stacks\"", "path": "game/rules/python/sim_statuses.py", "limit": 40}`

```
Found 14 matches
game/rules/python/sim_statuses.py:
  Line 87:                 current["stacks"] = len(current["stack_left"])

  Line 98:         if "stacks" in record and fresh:

  Line 99:             record["stacks"] = 1

  Line 146:         interval *= accel ** max(0, int(v.get("stacks", 1)) - 1)

  Line 236:                 "stack_left": timers, "stack_mult": [sm] * n, "stacks": n, "left": dur, "int": 1, "rate": self.tick_rate(ctx.tower, o),

  Line 291:         cur["stacks"] = len(cur["stack_left"])

  Line 293:         if max_st > 1 and was < max_st and self.effects.effective(e, int(cur["stacks"])) >= max_st:

  Line 368:                 cur = {"op": o, "stacks": 0}

  Line 379:         artifact_before = cur.get("stacks", cur.get("int", 0)) if cur else 0

  Line 436:             cur["stacks"] += int(p.get("per_hit", 1)) if s == "cold" else 1

  Line 451:         if float(p.get("freeze", 0.0)) <= 0 or self.effects.effective(e, int(cur["stacks"])) < threshold:

  Line 453:         cur["stacks"] = 0

  Line 465:         if self.effects.effective(e, int(cur["stacks"])) < int(p.get("max", 3)):

  Line 467:         cur["stacks"] = 0
```
- GREP `{"pattern": "head", "path": "game/scripts/combat_statuses.gd", "limit": 80}`

```
Found 18 matches
game/scripts/combat_statuses.gd:
  Line 80: 			if s == "wet" and float(rec.left) > 0.0 and (int(e.wet_head) == 0 or not wet_active(e)):

  Line 81: 				e.wet_head = 1

  Line 82: 				e.wet_head_acc = 0.0

  Line 270: 		if e.wet_head > 0:

  Line 271: 			cb.count("water.head_douse_reset")

  Line 272: 		e.wet_head = 0

  Line 273: 		e.wet_head_acc = 0.0

  Line 570: static func spread_wet_head(e, amount: int, cap: int) -> bool:

  Line 571: 	if e.wet_head <= 0 or e.wet_head >= cap or not wet_active(e):

  Line 573: 	e.wet_head = mini(cap, e.wet_head + amount)

  Line 580: 	if e.wet_head > 0:

  Line 582: 			e.wet_head = 0

  Line 583: 			e.wet_head_acc = 0.0

  Line 584: 		elif e.wet_head < cb.wet_head_cap:

… (7 more lines)
```
- GREP `{"pattern": "head", "path": "game/rules/python/sim_statuses.py", "limit": 80}`

```
Found 10 matches
game/rules/python/sim_statuses.py:
  Line 29:     def spread_wet_head(self, e: Enemy, amount: int) -> bool:

  Line 30:         if not 0 < e.wet_head < self.wet_head_cap or not self.wet_active(e):

  Line 32:         e.wet_head = min(self.wet_head_cap, e.wet_head + amount)

  Line 213:             if e.wet_head > 0:

  Line 214:                 self.stats["water.head_douse_reset"] = self.stats.get("water.head_douse_reset", 0) + 1

  Line 215:             e.wet_head = 0

  Line 216:             e.wet_head_acc = 0.0

  Line 401:             if s == "wet" and rec["left"] > 0 and (not e.wet_head or not self.wet_active(e)):

  Line 402:                 e.wet_head = 1

  Line 403:                 e.wet_head_acc = 0.0
```
- GREP `{"pattern": "wet_head", "path": "game/rules/python", "limit": 60}`

```
Found 27 matches
game/rules/python/sim_statuses.py:
  Line 29:     def spread_wet_head(self, e: Enemy, amount: int) -> bool:

  Line 30:         if not 0 < e.wet_head < self.wet_head_cap or not self.wet_active(e):

  Line 32:         e.wet_head = min(self.wet_head_cap, e.wet_head + amount)

  Line 213:             if e.wet_head > 0:

  Line 215:             e.wet_head = 0

  Line 216:             e.wet_head_acc = 0.0

  Line 401:             if s == "wet" and rec["left"] > 0 and (not e.wet_head or not self.wet_active(e)):

  Line 402:                 e.wet_head = 1

  Line 403:                 e.wet_head_acc = 0.0


game/rules/python/sim.py:
  Line 52:     wet_head: int = 0

  Line 53:     wet_head_acc: float = 0.0

  Line 246:     wet_head_cap = int(SPEC["statuses"]["wet"].get("head", {}).get("cap", 5))

  Line 247:     wet_head_step = float(SPEC["statuses"]["wet"].get("head", {}).get("step_s", 0.5))

… (27 more lines)
```
- READ `game/scripts/combat_statuses.gd` lines 555-614
- READ `game/rules/python/sim.py` lines 2380-2409
- READ `game/rules/python/sim.py` lines 1754-1953
- READ `game/scripts/combat.gd` lines 546-775
- READ `game/rules/python/sim.py` lines 1608-1667
- READ `game/ui/hud_craft_page.gd` lines 1-345
- GREP `{"pattern": "pending|skip|disabled|NOT_IMPLEMENTED|expected_fail|xfail", "path": "game/tests", "include": "test_crafting_v4*.gd", "limit": 40}`

```
Found 25 matches
game/tests/test_crafting_v4.gd:
  Line 222: 	game.craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}

  Line 233: 		game.craft.pending = {row[1]: [game.rl.parse("water2:wet")]}

  Line 235: 		game.craft.pending.clear()

  Line 243: 	game.craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}

  Line 257: 	game.craft = {"base": game.rl.parse("meteor4"), "pending": {}, "output": null, "root_replacement": staged}

  Line 308: 	var draft := {"base": game.rl.parse("fire2"), "root_replacement": game.rl.parse("fire1"), "pending": {}}

  Line 310: 	for patch in [{"base": null}, {"base": null, "root_replacement": null, "pending": {"fire_hit": [donor]}},

  Line 312: 			{"pending": []}, {"pending": {"fire_hit": donor}}, {"pending": {"missing": [donor]}},

  Line 313: 			{"pending": {"burn": [donor]}}, {"pending": {"fire_hit": ["rune"]}}]:

  Line 318: 	var missing_pending: Dictionary = saved.duplicate(true)

  Line 319: 	missing_pending.craft.erase("pending")

  Line 320: 	t.check(not game.restore(missing_pending), "rejects a craft table without its pending dictionary")

  Line 364: 		"pending": {}, "output": null, "root_replacement": null}

  Line 384: 		t.check(ring.root_transfer_btn.disabled and ring.root_transfer_btn.tooltip_text == expected, "button explains exact grade rejection")

… (21 more lines)
```
- GREP `{"pattern": "test_crafting|test_craft|test_rune|test_mechanics|test_graft|test_meta_craft|test_meta_poison|test_wind_rune|test_summon", "path": "game/tests/run_all.gd", "limit": 80}`

```
No matches found
```
- READ `game/data/rune_mechanics_v1.json` lines 4040-4839
- GREP `{"pattern": "mother_speed", "path": "game", "limit": 40}`

```
Found 28 matches
game/tools/vnext/locale_vnext.py:
  Line 257:                            'While the hive stands, its beetles bite {mother_speed_pct}% faster.',

  Line 258:                            'Beetles bite {mother_speed_pct}% faster')}),

  Line 528:                            'Kovan ayakta kaldıkça böcekleri %{mother_speed_pct} daha hızlı ısırır.',

  Line 529:                            'Böcekler %{mother_speed_pct} daha hızlı ısırır')}),


game/tools/vnext/build_spec.py:
  Line 545:         "5": {"life": 16, "bite": 25.0, "beetles": 5, "initial_beetles": 2, "bite_s": 0.5, "mother": 0.85, "mother_speed": 0.15},


game/scripts/locale/tr.json:
  Line 493:           "desc": "Kovan ayakta kaldıkça böcekleri %{mother_speed_pct} daha hızlı ısırır.",

  Line 494:           "short": "Böcekler %{mother_speed_pct} daha hızlı ısırır",


game/data/rune_mechanics_v1.json:
  Line 4253:      "mother_speed": 0.15


game/scripts/locale/en.json:
  Line 493:           "desc": "While the hive stands, its beetles bite {mother_speed_pct}% faster.",

  Line 494:           "short": "Beetles bite {mother_speed_pct}% faster",

… (47 more lines)
```
- GREP `{"pattern": "initial_beetles", "path": "game", "limit": 40}`

```
Found 37 matches
game/tools/vnext/locale_vnext.py:
  Line 241:                            'A hive’s health drains away over {decay_s} s. Its first {initial_beetles} beetles leave '

  Line 513:                            'Kovanın canı {decay_s} sn içinde azalır. Önce {initial_beetles} böcek birlikte çıkar, '


game/tools/vnext/build_spec.py:
  Line 534:         "initial_beetles": "$initial_beetles", "bite_s": "$bite_s",

  Line 541:         "1": {"life": 10, "bite": 4.2, "beetles": 2, "initial_beetles": 2, "bite_s": 1.0},

  Line 542:         "2": {"life": 11, "bite": 8.2, "brood": 1, "initial_beetles": 2, "bite_s": 1.0},

  Line 543:         "3": {"life": 12, "bite": 11.6, "beetles": 3, "initial_beetles": 2, "bite_s": 1.0, "focus": 1},

  Line 544:         "4": {"life": 14, "bite": 16.5, "beetles": 4, "initial_beetles": 2, "bite_s": 1.0, "relay": 1},

  Line 545:         "5": {"life": 16, "bite": 25.0, "beetles": 5, "initial_beetles": 2, "bite_s": 0.5, "mother": 0.85, "mother_speed": 0.15},

  Line 551:                                                         "spawn_s": 1.5, "initial_beetles": "$initial_beetles",


game/tests/python/test_mechanics_v3.py:
  Line 242:         self.assertEqual(tower.summon.params["initial_beetles"], 2)


game/data/rune_mechanics_v1.json:
  Line 4220:      "initial_beetles": 2,

… (77 more lines)
```
- GREP `{"pattern": "apply_aura|ally_only|a\\.mult|aura_interval", "path": "game/scripts/combat_statuses.gd", "limit": 60}`

```
Found 3 matches
game/scripts/combat_statuses.gd:
  Line 1000: static func apply_aura(cb, o: Dictionary, pos: Vector2, ctx: Dictionary) -> void:

  Line 1003: 	var anchor := ally_anchor(cb, int(ctx.tower), pos, r) if p.get("ally_only", false) else {"pos": pos}

  Line 1007: 		"tower_fallback": bool(p.get("ally_only", false)) and not anchor.has("unit"),
```
- GREP `{"pattern": "apply_aura|add_aura|ally_only", "path": "game/rules/python/sim.py", "limit": 40}`

```
Found 4 matches
game/rules/python/sim.py:
  Line 1646:             if not a.get("ally_only") and a["tower"] == tower and abs(e.x - a["pos"]) <= a["r"] and float(a["mult"]) > 0.0:

  Line 1698:         ally_only = bool(P.get("ally_only", False))

  Line 1700:                             all_allies=ally_only, reactions=o.slots.get("defense", [])):

  Line 3455:             self.add_aura(p, pos, ctx)
```
- READ `game/scripts/combat_statuses.gd` lines 995-1044
- GREP `{"pattern": "def add_aura|def aura_", "path": "game/rules/python/sim.py"}`

```
Found 2 matches
game/rules/python/sim.py:
  Line 1628:     def aura_interval(self, tower: int, x: float, unit=None, tower_body=False) -> float:

  Line 1644:     def aura_power(self, e, tower: int) -> float:
```
- GREP `{"pattern": "def add_aura|add_aura", "path": "game/rules/python", "limit": 20}`

```
Found 2 matches
game/rules/python/sim_statuses.py:
  Line 633:     def add_aura(self, o, pos, ctx):


game/rules/python/sim.py:
  Line 3455:             self.add_aura(p, pos, ctx)
```
- GREP `{"pattern": "mother_speed|mother", "path": "game/rules/python/sim.py", "limit": 40}`

```
Found 4 matches
game/rules/python/sim.py:
  Line 1506:                 mother = float(P.get("mother", 0.0))

  Line 1510:                     every = float(P.get("bite_s", 1.0)) * (mother if mother > 0.0 else 1.0)

  Line 3799:                 mother = float(P.get("mother", 0.0))

  Line 3800:                 b["cd"] = float(P["bite_s"]) * (mother if mother > 0.0 else 1.0)
```
- READ `game/scripts/combat.gd` lines 1749-1818
- GREP `{"pattern": "mother", "path": "game/scripts/tower.gd", "limit": 40}`

```
Found 2 matches
game/scripts/tower.gd:
  Line 1056: 				var mother := float(P.get("mother", 0.0))

  Line 1057: 				b.cd = float(P.bite_s) * (mother if mother > 0.0 else 1.0) / (game.pace("attack_speed") * attack_speed()) * game.combat.aura_interval(tid, b.pos) + carry(b.cd, attack_dt)
```
- READ `game/rules/python/sim.py` lines 3752-3831
- GREP `{"pattern": "func first_free_inv|func inv_open|func inv_free_slots|func inventory_limit", "path": "game/scripts/game.gd"}`

```
Found 4 matches
game/scripts/game.gd:
  Line 3149: func inv_free_slots() -> int:

  Line 3184: func inventory_limit() -> int:

  Line 3189: func inv_open(i: int) -> bool:

  Line 3193: func first_free_inv() -> int:
```
- READ `game/scripts/game.gd` lines 3140-3204
- READ `game/scripts/combat_statuses.gd` lines 1-360
- READ `game/scripts/combat_statuses.gd` lines 360-559
- READ `game/rules/python/sim_statuses.py` lines 55-314
- READ `game/rules/python/sim_statuses.py` lines 315-494
- GREP `{"pattern": "threshold_modified", "path": "game", "limit": 40}`

```
Found 5 matches
game/tools/passive_v2_combat.gd:
  Line 32: 		fire = (threshold > 1 and was < threshold and cur.stacks >= threshold) or (threshold == 1 and p.get("threshold_modified", false))

  Line 36: 		fire = p.get("threshold_modified", false) and mini(cap, stacks) >= threshold

  Line 63: 		if o.family == "ApplyStatus" and o.params.get("status", "") == "poison" and o.params.get("threshold_modified", false):


game/rules/python/sim_statuses.py:
  Line 249:             if (max_st > 1 and self.effects.effective(e, n) >= max_st) or (max_st == 1 and p.get("threshold_modified", False)) or (self.effects.has("L04") and self.effects.effective(e, n) >= max_st and max_st > 1):

  Line 295:         elif max_st == 1 and p.get("threshold_modified", False):
```
- GREP `{"pattern": "v3_burn_single_stack", "path": "game/data", "limit": 20}`

```
Found 1 matches
game/data/meta/faith_tree_v1.json:
  Line 439:      "stat": "v3_burn_single_stack",
```
- READ `game/data/meta/faith_tree_v1.json` lines 425-454
- READ `game/rules/python/sim.py` lines 2310-2339
- GREP `{"pattern": "v3_bleed_intensity_add|v3_rupture_threshold_mult", "path": "game/data/meta/faith_tree_v1.json", "limit": 20}`

```
Found 2 matches
game/data/meta/faith_tree_v1.json:
  Line 1462:      "stat": "v3_bleed_intensity_add",

  Line 1491:      "stat": "v3_rupture_threshold_mult",
```
- READ `game/data/meta/faith_tree_v1.json` lines 1455-1504
- GREP `{"pattern": "\"owner\":|\"owner_slot\":", "path": "game/data/rune_mechanics_v1.json", "limit": 40}`

```
Found 9 matches
game/data/rune_mechanics_v1.json:
  Line 1374:       "owner": "watch.then.0"

  Line 3317:       "owner": "meteor",

  Line 3318:       "owner_slot": "impact"

  Line 3647:       "owner": "summon",

  Line 3648:       "owner_slot": "attack"

  Line 3988:       "owner": "summon",

  Line 3989:       "owner_slot": "attack"

  Line 4330:       "owner": "summon",

  Line 4331:       "owner_slot": "attack"
```
- READ `game/tests/test_craft_explain.gd` lines 1-128
- READ `game/tests/python/test_water_rework.py` lines 1-160
- READ `game/tests/python/test_meta_poison.py` lines 1-120
- READ `game/scripts/combat.gd` lines 776-955
- READ `game/scripts/combat.gd` lines 1405-1634
- READ `game/rules/python/sim.py` lines 2529-2648
- GREP `{"pattern": "TODO|FIXME|HACK|hack|legacy|Legacy|compat|Compat|old |Old ", "path": "game/scripts/rune_lib.gd", "limit": 60}`

```
Found 3 matches
game/scripts/rune_lib.gd:
  Line 411: ## its picked ability (an unpicked legacy donor runs each open ability as its own pick). Graft ops inherit the host

  Line 1287: 		reasons.append(_t("graft_reason", {"prefix": _t("incompatible_prefix") if not donor_found else "", "reason": x.reason}))

  Line 1289: 		reasons.append(_t("incompatible_word"))
```
- GREP `{"pattern": "TODO|FIXME|HACK|hack|legacy|Legacy|compat|Compat", "path": "game/scripts/rune_store.gd", "limit": 60}`

```
Found 8 matches
game/scripts/rune_store.gd:
  Line 15: # Compatibility cursor: only the exact last delivered object can satisfy old output callers.

  Line 110: ## system; `kind` stays for call compatibility and counts body items).

  Line 454: 	_strip_legacy(kept, back)

  Line 458: func _strip_legacy(n: Dictionary, back: Array) -> void:

  Line 463: 				_strip_legacy(c, back)

  Line 516: 		game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": str(res[1][0]) if res[1].size() > 0 else T.t("incompatible")}))

  Line 578: 		game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": str(check.get("reason", T.t("incompatible")))}))

  Line 628: 	game.notify_key("msg_graft_rejected", T.t("msg_graft_rejected", {"why": T.t("incompatible")}))
```
- GREP `{"pattern": "TODO|FIXME|HACK|hack|legacy|Legacy|compat|Compat", "path": "game/scripts/combat.gd", "limit": 80}`

```
Found 2 matches
game/scripts/combat.gd:
  Line 935: 		siphons = [ctx.converter] # compatibility for explicit direct-damage callers

  Line 1899: ## damage too — its ticks scale with the body's rune_mult like the hit does. Legacy class towers keep 1.0 (their
```
- EXECUTE `{"code": "const r = await tools.search({query: 'shell command run bash terminal'});\nreturn r;"}`

```
{"items":[{"path":"tools.automation.create","description":"Create an automation that runs a prompt, a Code Mode script, or a shell command once at a set time, on an interval, on a cron, or when an MCP server sends an event.","signature":"tools.automation.create({\n  /** A short label shown in lists. @minLength 1 */\n  name: string,\n  /**\n   * When it runs: { type: \"at\", at: \"in 20 minutes\" | \"2026-10-27T09:00\" }, { type: \"every\", every: \"1 hour\" } or { type: \"cron\", cron: \"0 9 * * 1-5\" }, each with an optional tz. Or { type: \"event\", server, event, args? } for a connected MCP server advertising push delivery.\n   */\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  /**\n   * What it does: { type: \"prompt\", prompt, to? } sends a prompt; { type: \"code\", code, args? } runs Code Mode; { type: \"shell\", command } runs a fixed shell command.\n   */\n  action: {\n      type: \"prompt\",\n      /**\n       * The message the target Session receives, with enough context to act on it without this conversation.\n       * @minLength 1\n       */\n      prompt: string,\n      to?: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      /**\n       * Code Mode JavaScript run on each trigger with no model (32 KB output cap). Call tools statically as tools.<ns>.<tool>(...) or tools[\"ns-name\"].tool(...); each is authorized once at creation to run unattended. Receives input = { state, now, runs, args } (also globals): state starts null, now is epoch ms, runs counts earlier runs. Event triggers also receive input.event = { id, timestamp, data }; data follows the event type's payloadSchema. Return nothing, or { state?, done?, send? }. JSON state is kept for the next run; done: true stops. lastOutput shows the delivery target and any logs. Return at most one send per run. { send: { prompt } } steers the creating session; { send: { prompt, to: { subagent } } } starts a permitted child that does not report back. No session IDs. Omit send to stay quiet. A rejected send commits neither state nor done. Example code string: if (runs < 2) return; return { done: true, send: { prompt: \"Three checks elapsed. Review the build.\" } }\n       * @minLength 1\n       */\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** The fixed shell command to run on each trigger without a model. @minLength 1 */\n      command: string,\n    },\n  expires?: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"},{"path":"tools.automation.pause","description":"Pause an automation. It keeps its settings and does not run until resumed.","signature":"tools.automation.pause({\n  /** Automation id from automation.list. @pattern ^aut_ */\n  id: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"},{"path":"tools.automation.list","description":"List this project's automations with their status and next run, and the current time.","signature":"tools.automation.list(): Promise<{\n  /** The current time, in UTC. */\n  now: string,\n  automations: Array<{\n      /** @pattern ^aut_ */\n      id: string,\n      name: string,\n      trigger: {\n          type: \"at\",\n          /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n          at: string,\n          tz?: string,\n        } | {\n          type: \"every\",\n          /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n          every: string,\n          tz?: string,\n        } | {\n          type: \"cron\",\n          cron: string,\n          tz?: string,\n        } | {\n          type: \"event\",\n          /** @minLength 1 */\n          server: string,\n          /** @minLength 1 */\n          event: string,\n          args?: {},\n        },\n      tz: string,\n      status: \"active\" | \"paused\" | \"done\",\n      nextDueAt?: string,\n      expires?: string,\n      runCount: number,\n      lastRunAt?: string,\n      lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n      action: {\n          type: \"prompt\",\n          prompt: string,\n          to: {\n              /** @pattern ^ses */\n              session: string,\n              subagent?: unknown,\n            } | {\n              subagent: string,\n              session?: unknown,\n            },\n        } | {\n          type: \"code\",\n          code: string,\n          args?: unknown,\n        } | {\n          type: \"shell\",\n          /** @minLength 1 */\n          command: string,\n        },\n      lastOutput?: string,\n      state?: unknown,\n    }>,\n}>"},{"path":"tools.automation.resume","description":"Resume a paused automation. A missed `at` runs once; repeating timers resume at their next slot. Event watches request replay from their saved cursor.","signature":"tools.automation.resume({\n  /** Automation id from automation.list. @pattern ^aut_ */\n  id: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  name: string,\n  trigger: {\n      type: \"at\",\n      /** An instant with an offset, a wall-clock time in tz such as \"2026-10-27T09:00\", or \"in 10 minutes\". */\n      at: string,\n      tz?: string,\n    } | {\n      type: \"every\",\n      /** A duration such as \"90 seconds\", \"5 minutes\" or \"2 hours\". */\n      every: string,\n      tz?: string,\n    } | {\n      type: \"cron\",\n      cron: string,\n      tz?: string,\n    } | {\n      type: \"event\",\n      /** @minLength 1 */\n      server: string,\n      /** @minLength 1 */\n      event: string,\n      args?: {},\n    },\n  tz: string,\n  status: \"active\" | \"paused\" | \"done\",\n  nextDueAt?: string,\n  expires?: string,\n  runCount: number,\n  lastRunAt?: string,\n  lastOutcome?: \"fired\" | \"late\" | \"skipped\" | \"disabled\" | \"failed\" | \"expired\",\n  action: {\n      type: \"prompt\",\n      prompt: string,\n      to: {\n          /** @pattern ^ses */\n          session: string,\n          subagent?: unknown,\n        } | {\n          subagent: string,\n          session?: unknown,\n        },\n    } | {\n      type: \"code\",\n      code: string,\n      args?: unknown,\n    } | {\n      type: \"shell\",\n      /** @minLength 1 */\n      command: string,\n    },\n  lastOutput?: string,\n  state?: unknown,\n}>"},{"path":"tools.opencode.session.move","description":"Move a session to another directory, or omit sessionID to move the current session. The current session moves at the next safe boundary; do not run destination-dependent tools in the same execute call.","signature":"tools.opencode.session.move({\n  /** Omit to move the current session. @pattern ^ses */\n  sessionID?: string,\n  /** Destination directory, relative to the target session's directory or absolute. Supports ~. @minLength 1 */\n  directory: string,\n}): Promise<{\n  /** @pattern ^ses */\n  sessionID: string,\n  directory: string,\n}>"},{"path":"tools.automation.delete","description":"Delete an automation for good.","signature":"tools.automation.delete({\n  /** Automation id from automation.list. @pattern ^aut_ */\n  id: string,\n}): Promise<{\n  /** @pattern ^aut_ */\n  id: string,\n  removed: boolean,\n}>"}],"remaining":0,"next":null}
```
- EXECUTE `{"code": "try {\n  const r = await fetch('file://game/data/rune_mechanics_v1.json');\n  return {ok: r.ok, status: r.status, text: (await r.text()).slice(0, 120)};\n} catch (e) {\n  return {error: String(e)};\n}"}`

```
{"error":"Error: fetch cannot be used for filesystem access."}
```
- GREP `{"pattern": "validate_root_replacement|root_replacement", "path": "game/scripts/save_codec.gd", "limit": 40}`

```
Found 10 matches
game/scripts/save_codec.gd:
  Line 22: ## item.grafts.*.* / item.root_replacement            | Same item rules at every depth; absent pick is a legacy bundle.

  Line 24: ## craft.{base,output,root_replacement,pending.*.*},   | Absent craft is empty; absent staged replacement is null.

  Line 354: 	var prepared = c.get("root_replacement")

  Line 363: 		if not RuneModes.validate_root_replacement(ctx.spec, base, prepared).is_empty():

  Line 365: 		host = {"rune": base.rune, "grade": base.grade, "grafts": {}, "root_replacement": prepared}

  Line 391: 		var prepared = n.get("root_replacement") if n is Dictionary else null

  Line 394: 			if prepared != null and not RuneModes.validate_root_replacement(ctx.spec, n, prepared).is_empty():

  Line 487: 	"grafts": {"*": {"*": "item"}}, "root_replacement": "item"}

  Line 518: 	"craft": {"base": "item", "output": "item", "root_replacement": "item", "pending": {"*": {"*": "item"}}},

  Line 639: 			"root_replacement": c.get("root_replacement")},
```
- GREP `{"pattern": "root_replacement", "path": "game/scripts/game.gd", "limit": 60}`

```
Found 9 matches
game/scripts/game.gd:
  Line 146: var craft := {"base": null, "pending": {}, "output": null, "root_replacement": null}

  Line 3115: 	craft = {"base": null, "pending": {}, "output": null, "root_replacement": null}

  Line 3423: func craft_set_root_replacement(idx: int) -> bool:

  Line 3424: 	if not guide_gate("craft_set_root_replacement"): return false

  Line 3425: 	return _done(store.set_root_replacement(idx))

  Line 3428: func craft_remove_root_replacement() -> bool:

  Line 3429: 	if not guide_gate("craft_remove_root_replacement"): return false

  Line 3430: 	return _done(store.remove_root_replacement())

  Line 3434: 	return craft_fee_for(craft.base, craft.get("root_replacement"), craft.pending)
```
- READ `game/scripts/save_codec.gd` lines 320-429
- GREP `{"pattern": "rune_grade_cost|on_rune_bought|castle_rune_price|buy_rune", "path": "game", "include": "*.gd", "limit": 80}`

```
Found 80 matches
game/scripts/economy.gd:
  Line 62: func on_rune_bought(rid: String, count := 1) -> void:

  Line 70: func rune_grade_cost(rid: String, grade: int) -> int:

  Line 76: 		on_rune_bought(rid)


game/tools/balance_metrics.gd:
  Line 48: 		if empty < 0 or not game.buy_rune(rid): return -1


game/scripts/tutorial.gd:
  Line 46: 		"buy_rune":

  Line 125: 		"buy_body", "buy_rune":


game/tools/econ_bot.gd:
  Line 225: 		_require(game.buy_rune(rid))


game/tools/craft_advisor.gd:
  Line 272: 	var buy_cost: float = 0.0 if already_owned else float(game.rune_grade_cost(donor_fam, donor_grade))

  Line 320: 	var cost: float = maxf(20.0, float(game.rune_grade_cost(family, grade)))

  Line 528: 		var castle_mana_equiv: float = float(game.rune_grade_cost(rid, rgrade))

… (192 more lines)
```
- READ `game/scripts/game.gd` lines 3205-3264
- READ `game/scripts/merchants.gd` lines 880-919
- GREP `{"pattern": "\\?|eksik|missing|uyarı|hata", "path": "game/docs/RUNES_REPORT.md", "limit": 80}`

```
Found 1 matches
game/docs/RUNES_REPORT.md:
  Line 97: - **wet_freezes_faster:** Islak hedef bir eksik soğukla donar.
```
- GREP `{"pattern": "^### |^## |Zehir|Su \\(", "path": "game/docs/RUNES_REPORT.md", "limit": 80}`

```
Found 27 matches
game/docs/RUNES_REPORT.md:
  Line 5: ## İçindekiler

  Line 9: ## 1. Genel mekanikler

  Line 11: ### 1.1 Model (tek cümle)

  Line 23: ### 1.2 Olaylar / taşıyıcılar

  Line 47: ### 1.3 Aşı kuralları (Rune Kit vNext)

  Line 57: ### 1.4 Evrensel adaptörler

  Line 67: ### 1.5 Durumlar

  Line 95: ### 1.6 Rünler arası etkileşimler

  Line 105: ### 1.7 Craft ekonomisi

  Line 117: ## 2. Rünler

  Line 124: | 4 | Zehir (`poison`) | projectile | zehir | dot | Zehir tiki → yığılma → iyileşme baskısı → bulaşma → dirençli toksin. |

  Line 125: | 5 | Su (`water`) | projectile | su | control | Su darbesi → ıslatma → geri itiş → geri akış → gelgit. |

  Line 135: ### 2.1 Ateş (`fire`)

  Line 173: ### 2.2 Buz (`ice`)

… (25 more lines)
```
- READ `game/docs/RUNES_REPORT.md` lines 243-312
- READ `game/ui/arena_slot_v8.gd` lines 1-104
- GLOB `{"pattern": "docs/reports/**/*.md", "path": "game"}`

```
game/docs/reports/rune_cards.md
game/docs/reports/mechanics_v2_measure.md
game/docs/reports/mechanics_scenarios.md
game/docs/reports/mechanics_balance.md
game/docs/reports/mana_economy.md
game/docs/reports/enemy_lanes.md
game/docs/reports/camps_vfx.md
game/docs/reports/TOWER_REDESIGN_SUMMARY.md
game/docs/reports/SKILL_TREES_V3.md
game/docs/reports/REFACTOR_PLAN_2026-11-29.md
game/docs/reports/ORCH_2026-11-22.md
game/docs/reports/BUILD_ANALYSIS_2026-11-30.md
game/docs/reports/parity/PARITY_RERUN_d2d3af1.md
game/docs/reports/parity/PARITY_RERUN_SUMMARY.md
game/docs/reports/parity/PARITY_RERUN_5065a12.md
game/docs/reports/parity/PARITY_RERUN_20e959d.md
game/docs/reports/parity/PARITY_REPORT.md
game/docs/reports/tileset/FINAL_REPORT.md
game/docs/reports/agents/TEXT_V2_TEXT_REVIEW.md
game/docs/reports/agents/TEXT_V2_C1_REPORT.md
game/docs/reports/agents/REFACTOR_LOAD_C1_REPORT.md
game/docs/reports/agents/QOL_R_C1_REPORT.md
game/docs/reports/agents/QOL_N_C2_REPORT.md
game/docs/reports/agents/QOL_N8_prices.md
game/docs/reports/tileset/mv_automation/LIMITATION.md
game/docs/reports/2026-11-25_27/09_acik_isler.md
game/docs/reports/2026-11-25_27/08_yapi_arayuzleri.md
game/docs/reports/2026-11-25_27/07_modeller_kurulum.md
game/docs/reports/2026-11-25_27/06_artefakt_sistemi.md
game/docs/reports/2026-11-25_27/05_kule_insa_animasyonu.md
… (5 more lines)
```
- GREP `{"pattern": "craft|rune|graft|poison|zehir|water|su ", "path": "game/docs/REFACTORING_AUDIT.md", "limit": 60}`

```
Found 17 matches
game/docs/REFACTORING_AUDIT.md:
  Line 16: | `scripts/rune_lib.gd` lines | 1,722 | 1,221 | **-501 (-29.1%)** |

  Line 17: | `ui/rune_ui.gd` lines | 759 | 560 | **-199 (-26.2%)** |

  Line 32: | 1–5 | `ui/skin.gd` ↔ `ui/tex_box.gd` ↔ `ui/rune_ui.gd` ↔ `ui/style_v8.gd` ↔ `ui/stone_decor.gd` | Extracted zero-dependency leaf `ui/ui_primitives.gd` (sigils, octagons, button FX, soft glow, `reduced_motion`). `tex_box.gd` and `style_v8.gd` now depend only on `ui_primitives.gd`; `rune_ui.gd` delegates cleanly. |

  Line 34: | 8–9 | `scripts/meta/account.gd` ↔ `scripts/meta/spec_web.gd` ↔ `scripts/meta/grace_tree.gd` ↔ `scripts/unlocks.gd` | `scripts/meta/account.gd` caches oath origins from `res://data/meta/specialization_v1.json` and starting rune families from `res://data/unlocks_v1.json` directly instead of preloading `spec_web.gd` or `unlocks.gd`. |

  Line 38: All four newly extracted combat/rune subsystems (`scripts/rune_describe.gd`, `scripts/combat_fields.gd`, `scripts/combat_propagators.gd`, `scripts/meta/spec_combat.gd`) are implemented as **stateless `static func` modules**, guaranteeing zero `preload` cycles AND zero `RefCounted` memory-reference cycles at shutdown.

  Line 54:   - `scripts/rune_lib.gd`: `grade_unlock_text`, `picked_slot`.

  Line 56: - **Accumulated obsolete historical test/probe artifacts in `tests/artifacts/`:** 394 stale historical output directories/files from Nov 2–20 (`balance_p2/`, `tower_body_shot/`, stale `balance_v15/` runs outside `ttk-smoke/`, `graft_v4_raw/`, `balance_bd3/`, `balance_bd_task/`, `lookdev_vn2/`, `craft_target/`, `ui_repair/`, `identity/`, `q1/`, `vfx_showcase/`, `map_overview/`, `vfx_bench/`, `model_sheet/`, `verify_v2_raw/`, `verify_v3_raw/`, `argon_ui/`, `craft_fx/`, `w4/`, `hud_shots/`, `crafting_v3_codex/`, `vn3_ui_shot2/`, `vn3_ui_shot3/`, `penpot_audit/`, `ui-badges/`, `ui-icons/`, `poi_game_shot/`, etc.) — **5,719.4 MB reclaimed**.

  Line 59: - Deduplicated `graft.delayed_warning` logic between `_late_graft` and `_meteor_fall` into `SpecCombat.late_graft()`.

  Line 66:   - `scripts/meta/spec_combat.gd` (296 lines): F7 Specialization fire/poison/craft/chain/tower combat modifiers (matches existing `spec_towers.gd` / `spec_artifacts.gd` convention).

  Line 68: - **Decomposed `scripts/rune_lib.gd` (1,722 → 1,221 lines):**

  Line 69:   - `scripts/rune_describe.gd` (612 lines): player-facing op/status/transform formatting, graft-tree storytelling, tooltips, and export previews; `rune_lib.gd` stays focused on parsing, validation, vNext pressure math, compilation, and event-phase planning.

  Line 78: - **Active test/rendered inputs in `tests/artifacts/`:** `.gdignore`, `visual_v1/` (including `visual_v1/baseline/vfx.gd` read by `tests/fixtures/visual_world.gd`), `balance_v15/ttk-smoke/` (read by `tests/python/test_phase15_metrics.py`), `inventory_grades/`, `rune_icons/`, `craft_fixtures/`, `neon_ui_shots/`, `refactor_audit/`, `xdg-*`, `fixtures/`, and acceptance logs.

  Line 89: - `rules/python/`: Unchanged to preserve 100% compiler and simulation parity with `data/rune_mechanics_v1.json`.

  Line 98: 1. **New Runes (`data/rune_mechanics_v1.json` + runtime `rl.register_rune(id, def, locale)`):**

… (5 more lines)
```
- READ `game/docs/reports/parity/PARITY_RERUN_SUMMARY.md` lines 1-28
- READ `game/tests/test_locale.gd` lines 1-54
- GREP `{"pattern": "root_replacement|Mode C|M-ROOT|=(", "path": "game/tests/test_crafting_v4_130_matrix.gd", "limit": 40}`

```

```
- GREP `{"pattern": "root_replacement|Mode C|M-ROOT|=\\(", "path": "game/tests/python/test_crafting_v4_130_matrix.py", "limit": 40}`

```
No matches found
```
- GREP `{"pattern": "root_replacement|M-ROOT|mode_c|Mode C", "path": "game/tests/python/test_crafting_v4.py", "limit": 40}`

```
Found 1 matches
game/tests/python/test_crafting_v4.py:
  Line 106:         error = rune_modes.validate_root_replacement(resolver.SPEC, carrier, prepared)
```
- GREP `{"pattern": "root_replacement|Mode C|M-ROOT", "path": "game/tests/test_crafting_v4_130_matrix.gd", "limit": 40}`

```
No matches found
```
- GREP `{"pattern": "root_replacement|Mode C|M-ROOT", "path": "game/tests/test_crafting_v4.gd", "limit": 60}`

```
Found 58 matches
game/tests/test_crafting_v4.gd:
  Line 110: 	t.context = "crafting_v4/M-ROOT-001"

  Line 115: 			and game.rl.to_json(full).ops == game.rl.to_json(prepared).ops, "Mode C replaces the complete root without a second root")

  Line 133: 		and not descriptions.contains(game.rl._t("no_contribution")), "two-hop Mode C compiles and describes intermediate graft")

  Line 137: 		"Mode B preserves and describes the intermediate Mode C graft")

  Line 160: 	var cycle := {"rune": "meteor", "grade": 3, "grafts": {}, "root_replacement": game.craft.base}

  Line 164: 	t.check(not game.craft_set_root_replacement(2) and t.snapshot(game) == before_rejected,

  Line 166: 	t.check(game.craft_set_root_replacement(1) and game.inventory[1] == null

  Line 167: 		and game.craft.get("root_replacement") == source, "stages the whole prepared rune")

  Line 168: 	t.check(game.craft_remove_root_replacement() and game.craft.get("root_replacement") == null

  Line 170: 	t.check(game.craft_set_root_replacement(game.inventory.find(source)), "restages returned root")

  Line 175: 	t.check(not game.craft_remove_root_replacement() and game.craft == prepared_state and game.inventory == full_inventory,

  Line 185: 	t.check(made.get("root_replacement") == source and made.get("grafts", {}).is_empty()

  Line 188: 	t.check(game.inventory.slice(2) == full_inventory.slice(2) and game.craft.base == null and game.craft.get("root_replacement") == null,

  Line 190: 	if made.has("root_replacement"):

… (87 more lines)
```
- READ `game/scripts/tower.gd` lines 985-1133
- READ `game/scripts/combat_fields.gd` lines 1-390
- READ `game/rules/python/sim.py` lines 2762-2971
- READ `game/scripts/field_membership.gd` lines 1-244
- GREP `{"pattern": "\"prime\"|\"imprint\"|\"conductive\"|\"focus\"|\"harvest\"|\"death_watch\"|\"held\"", "path": "game/scripts/locale/tr.json", "limit": 60}`

```
Found 9 matches
game/scripts/locale/tr.json:
  Line 155:         "conductive": {

  Line 509:         "harvest": {

  Line 608:     "prime": "hazırlık",

  Line 624:     "conductive": "iletken",

  Line 625:     "focus": "sürü odağı",

  Line 626:     "harvest": "hasat izi",

  Line 627:     "imprint": "iz",

  Line 629:     "held": "tutulma",

  Line 630:     "death_watch": "ölüm izleme"
```
- GREP `{"pattern": "\"prime\"|\"imprint\"|\"conductive\"|\"focus\"|\"harvest\"|\"death_watch\"|\"held\"", "path": "game/scripts/locale/en.json", "limit": 60}`

```
Found 12 matches
game/scripts/locale/en.json:
  Line 155:         "conductive": {

  Line 509:         "harvest": {

  Line 608:     "prime": "primed",

  Line 624:     "conductive": "conductive",

  Line 625:     "focus": "swarm focus",

  Line 626:     "harvest": "harvest mark",

  Line 627:     "imprint": "imprint",

  Line 629:     "held": "held",

  Line 630:     "death_watch": "death watch"

  Line 1865:     "inspect_status_conductive": "conductive",

  Line 2525:     "inspect_status_imprint": "imprint",

  Line 2529:     "inspect_status_held": "held",
```
- READ `game/data/rune_colors_v4.json` lines 1-91
- GREP `{"pattern": "func rune_colors|rune_colors\\(", "path": "game/scripts/game.gd", "limit": 20}`

```
Found 2 matches
game/scripts/game.gd:
  Line 860: func rune_colors(rune_id: String) -> Dictionary:

  Line 869: 	var c: Dictionary = rune_colors(rid)
```
- GREP `{"pattern": "rune_colors_v4|rune_colors", "path": "game/scripts", "limit": 40}`

```
Found 7 matches
game/scripts/vfx.gd:
  Line 1107: 	if game != null and game.has_method("rune_colors"):

  Line 1108: 		return Color(str(game.rune_colors(rid).glow))


game/scripts/tower.gd:
  Line 198: 	return Color(game.rune_colors(rune.rune).glow) if rune != null and game != null else Color(0.85, 0.8, 0.7)

  Line 447: 		BodyView.set_rune_color(model, Color(game.rune_colors(rune.rune).glow) if rune != null else Color(0.85, 0.8, 0.7))


game/scripts/game.gd:
  Line 280: 	colors = JSON.parse_string(FileAccess.get_file_as_string("res://data/rune_colors_v4.json")).runes

  Line 860: func rune_colors(rune_id: String) -> Dictionary:

  Line 869: 	var c: Dictionary = rune_colors(rid)
```
- READ `game/scripts/game.gd` lines 850-884
- READ `game/scripts/game.gd` lines 270-299
- GREP `{"pattern": "COLOR_ID|ELEMENT_RUNE", "path": "game/scripts/game.gd", "limit": 30}`

```
Found 4 matches
game/scripts/game.gd:
  Line 39: const COLOR_ID := {"fire": "ates", "ice": "buz", "electric": "elektrik", "poison": "zehir", "water": "su",

  Line 42: const ELEMENT_RUNE := {"fire": "fire", "ice": "ice", "electric": "electric", "poison": "poison", "water": "water",

  Line 857: 	return COLOR_ID.get(rune_id, rune_id if colors.has(rune_id) else "mana")

  Line 868: 	var rid: String = ELEMENT_RUNE.get(el, el if spec.get("runes", {}).has(el) else "mana")
```
- READ `game/scripts/game.gd` lines 36-53
- GREP `{"pattern": "graft_fees_mana|total_mana|\\.cost\\(", "path": "game/tests", "include": "*.py", "limit": 40}`

```
Found 4 matches
game/tests/python/test_altar_blessing.py:
  Line 29:                 self.assertEqual(r.cost(text), r.cost(text + '!'))


game/tests/python/test_mechanics.py:
  Line 181:     c = resolver.cost("fire3{burn:[electric3{chain:[ice1]}]}")

  Line 182:     check("cost example 200+200+40+46=486 mana", c["total_mana"] == 486, str(c))


game/tests/python/test_crafting_v3.py:
  Line 22:         self.assertEqual(r.cost(picked), r.cost(legacy))
```
- GREP `{"pattern": "describe|op_text|rune_summary", "path": "game/tests/python", "limit": 40}`

```
Found 6 matches
game/tests/python/test_crafting_v4.py:
  Line 434:                     self.assertIn(picked["tr"], resolver.describe(compiled, spec))


game/tests/python/test_crafting_v3.py:
  Line 23:         text = r.describe('fire5:burn')


game/tests/python/test_mechanics.py:
  Line 183:     # 7. every rune G1..G5 compiles, describes, simulates

  Line 187:                 resolver.describe(f"{rid}{g}")

  Line 191:     check("all 60 runes compile/describe/simulate", True)


game/tests/python/test_altar_blessing.py:
  Line 80:         self.assertIn(r.op_text(compiled.ops[0]), r.describe(compiled))
```
- READ `game/ui/rune_view.gd` lines 1-174
- GREP `{"pattern": "pending_meteors|kind == \"meteor\"|\"meteor\"", "path": "game/rules/python/sim.py", "limit": 40}`

```
Found 16 matches
game/rules/python/sim.py:
  Line 305:         self.pending_meteors = {}

  Line 588:         if bm is None or not bm.has_entry("v3_meteor_aftershock_ring", {"rune": "meteor"}):

  Line 590:         mp = bm.entry_params("v3_meteor_aftershock_ring", {"rune": "meteor"})

  Line 601:             r = bm.value("area_radius", r, {"rune": "meteor", "family": "Ring"})

  Line 1217:         ctx.direct_hit = SPEC["runes"][rune_modes.effective_root(c.root).rune]["kind"] in ("projectile", "beam", "meteor")

  Line 1332:         n = self.pending_meteors.get(tower, 0)

  Line 1359:         kind = {"SummonVolcano": "volcano", "SummonGolem": "golem", "SummonHive": "hive", "MeteorCall": "meteor"}[o.family]

  Line 1412:         self.pending_meteors.pop(tower, None)

  Line 3084:         if self.mods.has_entry("v3_meteor_densest_target", {"rune": "meteor"}):

  Line 3105:                 lc = self.contact_ctx(mc, victim.id if victim is not None else -1, "meteor")

  Line 3591:         return Ctx(gen=0, budget={"left": UNLIMITED}, tag=tag, tower=self.id, direct_hit=self.kind in ("projectile","beam","meteor"), lineage=set(), crit=snap)

  Line 3618:         elif self.kind == "meteor":

  Line 3622:                 if tg and w.mods.has_entry("v3_meteor_densest_target", {"rune": "meteor"}):

  Line 3630:                         period = w.mods.value("v3_summon_period", period, {"rune": "meteor"})

… (3 more lines)
```
- GREP `{"pattern": "pending_meteors", "path": "game/scripts", "limit": 40}`

```
Found 7 matches
game/scripts/minis.gd:
  Line 23: var pending_meteors: Dictionary = {}

  Line 41: 	var n := int(pending_meteors.get(tower, 0))

  Line 118: 		pending_meteors[tower] = int(pending_meteors.get(tower, 0)) + 1

  Line 128: 			pending_meteors[tower] = maxi(0, int(pending_meteors.get(tower, 0)) - 1)

  Line 479: 	pending_meteors.erase(tower)

  Line 504: 	for tower in pending_meteors.keys():

  Line 511: 	pending_meteors.clear()
```
- GREP `{"pattern": "L03|legion", "path": "game/rules/python/sim.py", "limit": 30}`

```
Found 5 matches
game/rules/python/sim.py:
  Line 1339:         if not self.effects.has("L03"):

  Line 1341:         return self.active_units(tower) + self.effects.summon_units() <= self.effects.param("L03", "active_units_per_tower")

  Line 1356:         if self.effects.has("L03"):

  Line 3600:         if w.effects.has('L03') and self.kind in ('volcano','golem','hive','meteor'):

  Line 3605:                     op.params.update(picked=1, native_legion=True)
```
- READ `game/rules/python/sim.py` lines 3587-3661
- READ `game/rules/python/sim.py` lines 1960-2019
- GREP `{"pattern": "def harvest_next_damage|harvest_next_damage", "path": "game/rules/python", "limit": 20}`

```
Found 2 matches
game/rules/python/sim_statuses.py:
  Line 511:     def harvest_next_damage(self, e, ctx):


game/rules/python/sim.py:
  Line 2210:         self.harvest_next_damage(e, ctx)
```
- READ `game/rules/python/sim_statuses.py` lines 495-634
- READ `game/tests/python/test_crafting_v4.py` lines 1-160
- GREP `{"pattern": "currencies|mana_regen_per_s|mana_per_kill|wave_clear_mana", "path": "game/scripts", "limit": 50}`

```
Found 8 matches
game/scripts/enemy.gd:
  Line 404: 	mana_reward = float(t.get("mana", spec.get("economy", {}).get("mana_per_kill", 8.0)))


game/scripts/run_v3.gd:
  Line 85: static func wave_clear_mana(wave_in_map: int, k: int) -> float:


game/scripts/artifacts.gd:
  Line 315: func wave_clear_mana_mult() -> float:


game/scripts/meta/faith_tree.gd:
  Line 2: ## Run v3 faith tree engine (İP 8; docs/design/run_v3/TREE.md, data/meta/faith_tree_v1.json). One tree, two currencies:


game/scripts/game.gd:
  Line 290: 	mana_regen = float(e.mana_regen_per_s)

  Line 1663: 	var reward: Dictionary = spec.economy.wave_clear_mana

  Line 1664: 	var folded := 0.0 if passive_mana() else float(spec.economy.mana_regen_per_s) * float(reward.get("regen_equivalent_s", 0.0))

  Line 1668: 			total *= artifacts.wave_clear_mana_mult()
```
- READ `game/scripts/enemy.gd` lines 385-414
- GREP `{"pattern": "\"mana\":", "path": "game/data", "limit": 40}`

```
Found 40 matches
game/data/merchants_v4.json:
  Line 93:       "mana": 30,


game/data/keywords_v1.json:
  Line 745:     "mana": {


game/data/events_v1.json:
  Line 135:             "mana": 40

  Line 201:             "mana": 30

  Line 222:             "mana": 10

  Line 300:             "mana": 50

  Line 315:             "mana": 20

  Line 386:             "mana": 30

  Line 548:             "mana": 30

  Line 646:             "mana": 40

  Line 693:             "mana": 30

  Line 804:             "mana": 20

… (70 more lines)
```
- GLOB `{"pattern": "data/*.json", "path": "game"}`

```
game/data/merchants_v3.json
game/data/world_v1.json
game/data/merchants_v1.json
game/data/vfx_styles_v1.json
game/data/map_v3.json
game/data/vfx_packfx_v1.json
game/data/keywords_v1.json
game/data/vfx_flipbooks_v1.json
game/data/events_v1.json
game/data/vfx_coverage_v1.json
game/data/unlocks_v1.json
game/data/curated_builds_v1.json
game/data/tutorial_v1.json
game/data/camps_v2.json
game/data/towers_v1.json
game/data/tower_bodies_v2.json
game/data/biomes_v3.json
game/data/supporter_bodies_v1.json
game/data/artifacts_v3.json
game/data/support_projections_v1.json
game/data/artifacts_v1.json
game/data/structures_v1.json
game/data/shop_v1.json
game/data/rune_mechanics_v1.json
game/data/run_v3.json
game/data/rune_colors_v4.json
game/data/quality_v1.json
game/data/prop_meta.json
game/data/merchants_v4.json
```
- GREP `{"pattern": "mana_reward", "path": "game/scripts", "limit": 30}`

```
Found 3 matches
game/scripts/enemy.gd:
  Line 156: var mana_reward: float = 8.0

  Line 404: 	mana_reward = float(t.get("mana", spec.get("economy", {}).get("mana_per_kill", 8.0)))


game/scripts/game.gd:
  Line 2176: 	add_mana(float(e.mana_reward) * reward_mult * (mods.value("kill_mana", 1.0) if mods != null else 1.0) * V3Terrain.kill_mana_mult(self, e.global_position), e.global_position, "kill")
```
- GREP `{"pattern": "func setup|var t :=|var t: Dictionary|spec.enemies|enemy_type", "path": "game/scripts/enemy.gd", "limit": 40}`

```
Found 5 matches
game/scripts/enemy.gd:
  Line 117: 	# keyed on the spec AND the content of its enemy rows: tests / Developer Mode change spec.enemies in place

  Line 298: 	var t: Dictionary = types.get(type, DEFAULT_TYPES.normal)

  Line 373: func setup(id: int, type: String, hp_base: float, curve: Curve3D, spec: Dictionary = {}, wave: int = 1, map_index: int = 1, batch: EnemyBatch = null, appearance: Dictionary = {}) -> void:

  Line 377: 	var t: Dictionary = types_map[type]

  Line 753: 	var t := now - jolt_t0
```
- READ `game/scripts/enemy.gd` lines 285-329
- READ `game/scripts/enemy.gd` lines 95-174
- READ `game/ui/slot.gd` lines 1-361
- GREP `{"pattern": "rune_grade_cap|graft_depth_limit|max_rune_grade", "path": "game/data/unlocks_v1.json", "limit": 30}`

```
Found 2 matches
game/data/unlocks_v1.json:
  Line 28:     "max_rune_grade": 3,

  Line 42:     "max_rune_grade",
```
- GREP `{"pattern": "func rune_grade_cap|func graft_depth_limit", "path": "game/scripts/unlocks.gd"}`

```
Found 2 matches
game/scripts/unlocks.gd:
  Line 232: func rune_grade_cap() -> int:

  Line 270: func graft_depth_limit() -> int:
```
- READ `game/scripts/unlocks.gd` lines 225-284
- READ `game/data/unlocks_v1.json` lines 1-53
- GREP `{"pattern": "_patch_status|_host_status|_host_summon|check_graft|_build_cost|rune_value", "path": "game", "include": "*.gd", "limit": 60}`

```
Found 29 matches
game/tools/profile_bot.gd:
  Line 944: 	var rune_value: float=0.0

  Line 946: 	for rid in game.spec.runes: rune_value+=_quote(str(rid),grade)

  Line 947: 	rune_value/=maxi(1,game.spec.runes.size())

  Line 950: 	return float(expected.get("mana",0.0))+float(expected.get("stones",0.0))*_stone_value()+float(expected.get("rune",0.0))*rune_value+float(expected.get("body",0.0))*support_value+float(expected.get("passive",0.0))*support_value*(0.5 if has_socket else 0.0)


game/scripts/rune_lib.gd:
  Line 756: func _host_status(ops: Array, depth: int) -> Variant:

  Line 766: func _host_summon(ops: Array, depth: int, family: String = "") -> Variant:

  Line 773: func _patch_status(op: Dictionary, patch: Dictionary) -> float:

  Line 825: 		out.status = _host_status(node_ops, depth)

  Line 829: 		out.summon = _host_summon(node_ops, depth)

  Line 1254: func check_graft(host_recipe: String, ability: String, donor_recipe: String) -> Array:

  Line 1408: func rune_value(rune_id: String, grade: int) -> float:

  Line 1419: func _build_cost(n: Dictionary) -> Array:

  Line 1420: 	var runes := rune_value(n.rune, n.grade)

… (47 more lines)
```
- GREP `{"pattern": "_patch_status", "path": "game/rules/python", "limit": 20}`

```
Found 1 matches
game/rules/python/resolver.py:
  Line 691: def _patch_status(op: Op, patch: dict, spec: dict) -> float:
```
- READ `game/tests/test_water_rework.gd` lines 1-190
- GREP `{"pattern": "nova|reapply|freeze_immunity|freeze\\.reapply", "path": "game/tests", "include": "*.gd", "limit": 60}`

```
Found 23 matches
game/tests/visual/vfx_showcase.gd:
  Line 363: 	_add("area", "frost ring", func(i): _stage_ring("ice5:frost_nova", "ice", i))

  Line 599: 		game.towers.back().configure(["sharpshooter", "volley", "siege", "nova", "focus", "trapper"][built % 6], "rare", {})


game/tests/test_crafting_v3_ui.gd:
  Line 11: 	t.check(not picker.open_for("frost_nova", 0), "locked host slot rejected")


game/tests/test_descriptions_current.gd:
  Line 17: 			t.check(text.contains(g.rl._f(stats.cold_threshold)) and text.contains(g.rl._f(stats.freeze)) and text.contains(g.rl._f(g.spec.statuses.cold.reapply_immunity_s)), "%s ice G%d uses running thresholds, duration and immunity" % [lang, grade])


game/tests/test_crafting_v4.gd:
  Line 11: const PREPARED := "meteor3{meteor_area:[ice5:frost_nova],meteor_fragments:[poison1:poison_tick]}"

  Line 17: 	["poison1{poison_tick:[ice5:frost_nova]}", "ExpandingRing", {"carry_status": true}, "op_expanding_ring"],

  Line 123: 	var normal: Dictionary = game.rl.compile_recipe("electric2{chain:[meteor3:meteor_strike{meteor_area:[ice5:frost_nova]}]}")

  Line 125: 	var selected: Dictionary = game.rl.compile_recipe("electric2{chain:[meteor3:meteor_area{meteor_area:[ice5:frost_nova]}]}")


game/tests/test_family_identity.gd:
  Line 32: 	t.check(e.frozen_until == end and cb.stats.get("freeze.reapply_denied", 0) == 1, "freeze window does not refresh during immunity")


game/tests/test_vfx_area_composition.gd:
… (37 more lines)
```
- GREP `{"pattern": "nova|reapply|freeze_immunity", "path": "game/tests/python", "limit": 60}`

```
Found 10 matches
game/tests/python/test_family_identity.py:
  Line 1: """Family ratios, shared curve, DoT weights and cold reapply semantics."""

  Line 41:     def test_reapply_immunity_does_not_refresh_frozen_window(self):

  Line 52:         w.t = end + float(r.SPEC['statuses']['cold']['reapply_immunity_s']) + 0.01


game/tests/python/test_crafting_v3.py:
  Line 66:             ('ice','ice_shards'): [('OnDeath',None)], ('ice','frost_nova'): [('ExpandingRing',None)],

  Line 80:         self.assertFalse({'shards','shard_dmg','nova_r'} & cold.keys())


game/tests/python/test_crafting_v4.py:
  Line 29: PREPARED_METEOR = "meteor3{meteor_area:[ice5:frost_nova],meteor_fragments:[poison1:poison_tick]}"

  Line 102:         prepared = resolver.parse("meteor5{meteor_area:[ice5:frost_nova]}")

  Line 109:             resolver.compile_recipe("meteor4=(meteor5{meteor_area:[ice5:frost_nova]})")

  Line 573:     def test_control_reapply_and_saturation_only_admit_real_freezes(self):


game/tests/python/test_graft_modes.py:
  Line 68:         'fire5{fire_hit:[ice5:freeze,ice5:frost_nova,ice1:ice_hit]}',
```
- READ `game/tests/python/test_crafting_v4.py` lines 560-619
- READ `game/tests/python/test_graft_modes.py` lines 1-100
- GLOB `{"pattern": "tests/fixtures/**/*v4*", "path": "game"}`

```
No files found
```
- READ `game/tests/test_crafting_v4_130_matrix.gd` lines 1-100
- GREP `{"pattern": "hive|frost_nova|every|meteor|wet|poison", "path": "game/tests/fixtures/crafting_v4/scenarios_130.json", "limit": 80}`

```

```
- GLOB `{"pattern": "tests/fixtures/crafting_v4/*", "path": "game"}`

```
No files found
```
- GREP `{"pattern": "scenarios_130", "path": "game", "limit": 20}`

```
Found 3 matches
game/tools/crafting_v4/build_130_fixtures.py:
  Line 13: FIXTURE = ROOT / "tests/fixtures/crafting_v4/scenarios_130.json"


game/tests/test_crafting_v4_130_matrix.gd:
  Line 5: const MATRIX := "res://tests/fixtures/crafting_v4/scenarios_130.json"


game/tests/fixtures/crafting_v4/archive/README.md:
  Line 3: `scenarios_130.json` is the byte-for-byte historical 130-scenario matrix before Water's G3–G5 slots migrated. The active matrix keeps the original case IDs and updates only cases involving those slots. It is regenerated by `tools/crafting_v4/build_130_fixtures.py`.
```
- GLOB `{"pattern": "tests/fixtures/**", "path": "game", "limit": 100}`

```
game/tests/fixtures/visual_world.gd
game/tests/fixtures/visual_scenarios.gd
game/tests/fixtures/visual_scale.gd
game/tests/fixtures/validate_recipes.gd
game/tests/fixtures/pre_ba18.gd
game/tests/fixtures/phase2_quote_probe.gd
game/tests/fixtures/phase2_policy_v7_probe.gd
game/tests/fixtures/phase2_policy_v6_probe.gd
game/tests/fixtures/phase2_policy_v5_probe.gd
game/tests/fixtures/phase2_interactions.gd
game/tests/fixtures/legacy_water.gd
game/tests/fixtures/crowd_scan_lanes.gd
game/tests/fixtures/wind/archive/README.md
game/tests/fixtures/penpot/README.md
game/tests/fixtures/crafting_v4/archive/README.md
game/tests/fixtures/craft_explain/archive/README.md
```
- READ `game/tools/crafting_v4/build_130_fixtures.py` lines 1-80
- READ `game/tests/fixtures/crafting_v4/archive/README.md` lines 1-3
- GLOB `{"pattern": "docs/design/crafting_v4/*", "path": "game"}`

```
game/docs/design/crafting_v4/GAP_ANALYSIS_AND_DECISIONS.md
game/docs/design/crafting_v4/RuneCraft_Crafting_Engine_V4_Uygulama_Mimarisi.md
game/docs/design/crafting_v4/RuneCraft_130_Fuzyon_Senaryosu_QA_v2.csv
game/docs/design/crafting_v4/RuneCraft_65_Yetenek_130_Fuzyon_QA_v2.md
game/docs/design/crafting_v4/RuneCraft_130_Fuzyon_Kalite_Denetimi.md
game/docs/design/crafting_v4/RuneCraft_130_Fuzyon_Senaryosu_QA_v2.json
```
- READ `game/tests/python/test_crafting_v4_130_matrix.py` lines 1-80
- GREP `{"pattern": "def read_matrix|FIXTURE|build\\(|write_text", "path": "game/tests/python/test_crafting_v4_130_matrix.py", "limit": 40}`

```
Found 2 matches
game/tests/python/test_crafting_v4_130_matrix.py:
  Line 166: def read_matrix():

  Line 169:     rows = fixtures.read_json(fixtures.FIXTURE)
```
- READ `game/tests/python/test_crafting_v4_130_matrix.py` lines 150-239
- READ `game/tools/crafting_v4/build_130_fixtures.py` lines 80-230
- GREP `{"pattern": "cap_item|cap_rune|cap_body", "path": "game/scripts", "limit": 30}`

```
Found 12 matches
game/scripts/unlocks.gd:
  Line 240: func cap_rune(grade: int) -> int:

  Line 244: func cap_body(grade: int) -> int:

  Line 249: func cap_item(item: Dictionary) -> Dictionary:

  Line 251: 		if item.has("rune"): item.grade = cap_rune(int(item.grade))

  Line 252: 		elif item.has("tower"): item.grade = cap_body(int(item.grade))


game/scripts/packs.gd:
  Line 45: 	if game.unlocks != null: grade = game.unlocks.cap_body(grade)      # F4: body grade cap (Grace DT10/DT11)


game/scripts/merchant_pools.gd:
  Line 97: 			offer["item"] = {"rune": str(runes[rng.randi_range(0, runes.size() - 1)]), "grade": rank + 1 if game.unlocks == null else game.unlocks.cap_rune(rank + 1), "grafts": {}}


game/scripts/bazaar_v3.gd:
  Line 1307: 		grade = game.unlocks.cap_body(grade)


game/scripts/merchant_offers.gd:
  Line 172: 		it.grade = game.unlocks.cap_rune(int(it.grade)) if unit == "rune" else game.unlocks.cap_body(int(it.grade))


game/scripts/structures.gd:
… (7 more lines)
```
- GREP `{"pattern": "func graft_price|func merchant_price|func fee_mult", "path": "game/scripts/artifacts.gd"}`

```
Found 2 matches
game/scripts/artifacts.gd:
  Line 324: func merchant_price(base: float, is_castle := false) -> int:

  Line 450: func graft_price(base: float) -> int:
```
- GREP `{"pattern": "func graft_price|func merchant_price", "path": "game/scripts/v3_artifacts.gd"}`

```
No matches found
```
- READ `game/scripts/artifacts.gd` lines 318-347
- READ `game/scripts/artifacts.gd` lines 444-463