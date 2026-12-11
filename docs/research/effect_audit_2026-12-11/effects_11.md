| id | verdict | one-line reason |
|---|---|---|
| EV_M1 | OK | Both element types are in the strip-gen config and reach placement; foundation halves stone cost, ridge gives range. |
| EV_K3 | OK | `v3_start_stones` flat 2/rank (max +4) is added to the run-start stone assignment. |
| EV_M2 | OK | `temple` event group is opened via `unlocked_event_groups` and passes the event picker. |
| EV_K4 | OK | +1 gather-resources card is appended once (panel_view path) and pays out on choose. |
| EV_M3 | OK | `gate` and `current_stone` are defined element types with placement and combat effects. |
| EV_K5 | OK | `v3_start_mana` flat +25 is added to the run-start mana assignment. |
| EV_M4 | OK | `mine` and `blood` event groups are opened via `unlocked_event_groups` and pass the picker. |
| EV_N1 | OK | Champion offer count is base 3 + `v3_champion_artifact_choices` (+1 = 4 cards). |
| EV_M5 | BROKEN | `ash_ground` / `elemental_terrain` exist in no element-type config, so the generator can never place them. |
| EV_K6 | OK | `v3_castle_max_hp` flat +1/rank (max +2) is added to castle max HP at run start and per seal. |
| EV_K7 | OK | Start rerolls = 1 base + `v3_start_artifact_rerolls` flat (+1). |
| EV_N2 | VFX-MISMATCH | Gameplay +1 range on high ground is correct, but the build-preview ring (`body_range`) omits it. |
| MERCH_M4 | WEAK | Gambler can visit, but so can he without the node: `merchant_open` is always true for the v3 snapshot. |
| MERCH_M5 | WEAK | Priest can visit, but the pool is already open to him without the node (same broken gate). |
| MERCH_M6 | WEAK | Blacksmith can visit, but the pool is already open to him without the node (same broken gate). |

### EV_M1
1. **Claim:** Mechanic node (1 rank): "Can appear on maps: old foundation, rock ridge" — no numbers beyond both types becoming placeable.
2. **Wiring:** Unlock `{type: "map_element", value: ["old_foundation", "rock_ridge"]}` at `game/data/meta/faith_tree_v1.json:4359-4365`. Owned unlocks are collected by `FaithTree.unlocks` (`game/scripts/meta/faith_tree.gd:156-160`) and `open_list(account, "map_element")` (`game/scripts/meta/faith_tree.gd:184-190`). `game.v3_map_modifier` passes that list as `elements_open` (`game/scripts/game.gd:1416`, `game/scripts/game.gd:1427`), set on fresh runs (`game/scripts/game.gd:377-378`) and next maps (`game/scripts/game.gd:1353`). Strip-gen reads `v3_map` (`game/scripts/world/strip_gen.gd:42`), calls `_place_elements` (`game/scripts/world/strip_gen.gd:300`) which intersects `elements_open` with the configured types (`game/scripts/world/strip_gen.gd:1470-1482`). Both types are defined in `elements.types` (`game/data/map_v3.json:122-141`). No filter/context: the match is the exact type string, and both strings match.
3. **Gameplay:** Placement is 1–2 elements per map (`game/data/map_v3.json:100-103`, want-count at `game/scripts/world/strip_gen.gd:1489-1491`, unique shuffled types `game/scripts/world/strip_gen.gd:1495-1501`), so "can appear" is accurate but not guaranteed on every map; a failed cell search is skipped (`game/scripts/world/strip_gen.gd:1516-1517`). Old foundation: stone cost ×0.5 (`game/scripts/v3_terrain.gd:98-100`), applied to the placement charge (`game/scripts/game.gd:2446`) and refunded on armory placement (`game/scripts/game.gd:3537-3541`). Rock ridge: counts as high ground (`game/scripts/v3_terrain.gd:57-59`) and adds +1 range (`game/scripts/v3_terrain.gd:82`).
4. **Visual:** Element props are placed for every placed element (`game/scripts/world/strip_gen.gd:301`; models branch `game/scripts/world/strip_gen.gd:1454-1457`). A tower built on either type is raised onto the model (`game/scripts/tower.gd:146-151`). No size mismatch: the visible model is the element itself.
5. **Verdict:** OK.

### EV_K3
1. **Claim:** Small node, 2 ranks: "Start every run with +2 stones" per rank, i.e. +4 at rank 2.
2. **Wiring:** Effect `{stat: "v3_start_stones", kind: "flat", per_rank: 2}` (`game/data/meta/faith_tree_v1.json:4388-4393`, ranks 2 at `game/data/meta/faith_tree_v1.json:4376`). `FaithTree.mod_entries` scales `value = per_rank * rank` and adds a filter only if the data has one (`game/scripts/meta/faith_tree.gd:145-146`); this entry has none. `game.sync_build` adds faith entries when `RunV3.active` (`game/scripts/game.gd:2148-2149`). Reader: `V3Artifacts.start_stones` returns base + `bm.flat("v3_start_stones")` (`game/scripts/v3_artifacts.gd:176-179`), guarded by `any(...)`. The caller passes no context (`{}`), which matches the empty filter: `_matches` over an empty filter is always true and `flat` sums matching entries (`game/scripts/meta/build_mods.gd:59-71`, `game/scripts/meta/build_mods.gd:111-118`).
3. **Gameplay:** `on_run_start` assigns (not adds) `game.stones = start_stones(game)` (`game/scripts/v3_artifacts.gd:238-239`), called for fresh run-v3 runs after `sync_build` (`game/scripts/game.gd:405`, `game/scripts/game.gd:426-427`). Assignment means repeated syncs cannot double-apply. No cap applies: `flat()` does not clamp, and `progression_v1.json` caps contain no `v3_start_stones` entry (`game/data/meta/progression_v1.json:112-189`). Size matches: +2 per rank, +4 maximum.
4. **Visual:** No combat VFX is promised; the HUD wallet is initialised to the assigned values (`game/scripts/game.gd:458-460`). No VFX size argument exists to mismatch.
5. **Verdict:** OK.

### EV_M2
1. **Claim:** Mechanic node (1 rank): "Temple letters start to arrive."
2. **Wiring:** Unlock `{type: "event_group", value: "temple"}` (`game/data/meta/faith_tree_v1.json:4415-4418`). On a fresh run-v3 start the owned event groups are stored as `unlocked_event_groups` (`game/scripts/game.gd:400`). `Events._group_open` returns true when the group string is in that list (`game/scripts/events.gd:1042-1043`); the temple group is otherwise closed (`start_open: false` at `game/data/events_v1.json:42-45`). The picker skips events whose group is closed (`game/scripts/events.gd:229-230`) and queues picked letters (`game/scripts/events.gd:106-111`). The caller passes the event's own `group` field, which is exactly `"temple"` for temple events, so the filter matches.
3. **Gameplay:** Temple events become eligible in the weighted pick (subject to the normal conditions/seen exclusions at `game/scripts/events.gd:226-237`); nothing else about cadence changes. This matches "start to arrive" (eligible, not guaranteed every wave).
4. **Visual:** The letter itself is the display: `open_event` opens the pending letter in the decision panel (`game/scripts/structures.gd:306-310`). No size/count VFX is involved.
5. **Verdict:** OK.

### EV_K4
1. **Claim:** Small node, 1 rank: "+1 extra choice in castle letters: gather resources."
2. **Wiring:** Effect `{stat: "v3_event_extra_choice", kind: "flat", per_rank: 1}` (`game/data/meta/faith_tree_v1.json:4441-4445`), reaching `game.mods` via `sync_build` (`game/scripts/game.gd:2148-2149`) with no filter (see EV_K3 for `mod_entries`/`flat` matching). Readers: `Events.panel_view` appends one `v3_extra` option per flat point (`game/scripts/events.gd:1451-1459`), and `Structures._event_view` has a fallback that does the same (`game/scripts/structures.gd:346-354`). The fallback is not a second application: `_event_view` returns `panel_view` whenever it is non-empty (`game/scripts/structures.gd:315-318`), so exactly one extra card appears. Choose path: `Structures._choose` handles `v3_extra` options (`game/scripts/structures.gd:922-937`).
3. **Gameplay:** +1 card on every castle letter (rank 1). Choosing it resolves the letter and pays the card's amounts: `30 * money_mult(tier)` mana and `max(1, round(2 * money_mult))` stones (`game/scripts/events.gd:1453-1455`, paid at `game/scripts/structures.gd:934-935`). The claim gives no amounts; the card is labelled with the amounts it pays (`game/scripts/events.gd:1456-1459`).
4. **Visual:** The extra card is a UI option ("Gather resources"); no combat VFX. Its label and gain lines show the same numbers that are paid.
5. **Verdict:** OK.

### EV_M3
1. **Claim:** Mechanic node (1 rank): "Can appear on maps: gate, current stone."
2. **Wiring:** Unlock `{type: "map_element", value: ["gate", "current_stone"]}` (`game/data/meta/faith_tree_v1.json:4467-4473`), flowing through the same `open_list("map_element")` → `elements_open` → `_place_elements` intersection path as EV_M1 (`game/scripts/game.gd:1416`, `game/scripts/world/strip_gen.gd:1470-1482`). Both types are defined in config (`game/data/map_v3.json:142-159`: gate build_on false, road distance exactly 1; current stone build_on false, near water). String match is exact for both.
3. **Gameplay:** Gate: placement requires orthogonal road adjacency (`game/scripts/world/strip_gen.gd:1574-1583`). `gate_road` collects road cells within 2.0 of gate cells (`game/scripts/v3_terrain.gd:104-111`, radius const `game/scripts/v3_terrain.gd:23`). The player closes it for 6 stones for the next wave (`game/scripts/game.gd:1531-1541`); on wave start those cells become `gate_cells` (`game/scripts/game.gd:1692`) and enemies there move at ×0.6 (`game/scripts/enemy.gd:746-747`). Current stone: electric hits on wet enemies from a tower within 2.0 tiles deal ×1.3 (`game/scripts/v3_terrain.gd:119-122`), applied in the damage path when v3 terrain data exists (`game/scripts/combat.gd:638-640`). Both are "can appear" (1–2 elements/map), as claimed.
4. **Visual:** Gate prop is placed with the closed model and road-facing rotation (`game/scripts/world/strip_gen.gd:1440-1453`, model `v3_gate_closed` in `game/data/map_v3.json:148`); `model_open` (`game/data/map_v3.json:149`) is never swapped in by any script found, so open/closed state is not visually distinct — cosmetic only, the appearance claim itself holds. Current stone uses the generic element-prop placement (`game/scripts/world/strip_gen.gd:1458-1461`) with model `v3_current_stone` (`game/data/map_v3.json:158`). The ×1.3 is a pure damage number with no promised visual size.
5. **Verdict:** OK.

### EV_K5
1. **Claim:** Small node, 1 rank: "Start every run with +25 mana."
2. **Wiring:** Effect `{stat: "v3_start_mana", kind: "flat", per_rank: 25}` (`game/data/meta/faith_tree_v1.json:4495-4500`); no filter. Reader: `V3Artifacts.start_mana` = base + `bm.flat("v3_start_mana")` (`game/scripts/v3_artifacts.gd:170-173`), reached via `sync_build` (`game/scripts/game.gd:2148-2149`); `flat` with default `{}` context matches the empty filter (`game/scripts/meta/build_mods.gd:111-118`).
3. **Gameplay:** `on_run_start` assigns `game.mana = start_mana(game)` (`game/scripts/v3_artifacts.gd:238`), fresh run-v3 runs only (`game/scripts/game.gd:426-427`), after `sync_build` (`game/scripts/game.gd:405`). Assignment prevents double application. Note EV_K1 is a separate node with the same stat (`game/data/meta/faith_tree_v1.json:4303-4308`), so buying both legitimately stacks to +50; this node's own contribution is exactly +25. No cap entry exists for this stat (`game/data/meta/progression_v1.json:112-189`) and `flat` does not clamp.
4. **Visual:** No VFX promised; HUD shown values are synced to the assigned wallet (`game/scripts/game.gd:458-460`).
5. **Verdict:** OK.

### EV_M4
1. **Claim:** Mechanic node (1 rank): "Mine and Blood letters start to arrive."
2. **Wiring:** Unlock `{type: "event_group", value: ["mine", "blood"]}` (`game/data/meta/faith_tree_v1.json:4522-4528`). `open_list` expands array values element by element (`game/scripts/meta/faith_tree.gd:188-189`), so both strings land in `unlocked_event_groups` (`game/scripts/game.gd:400`). `_group_open` checks list membership (`game/scripts/events.gd:1042-1043`); both groups are otherwise closed (`game/data/events_v1.json:46-53`). The picker filters by the event's exact `group` string (`game/scripts/events.gd:229-230`) and queues arrivals (`game/scripts/events.gd:106-111`).
3. **Gameplay:** Mine and Blood events become eligible in the weighted pick, subject to the usual conditions/seen rules (`game/scripts/events.gd:226-237`). Matches "start to arrive".
4. **Visual:** Letters appear through the same pending-letter decision panel as EV_M2 (`game/scripts/structures.gd:306-310`); no VFX size involved.
5. **Verdict:** OK.

### EV_N1
1. **Claim:** Notable node, 1 rank: "One more card in the champion's artifact offer."
2. **Wiring:** Effect `{stat: "v3_champion_artifact_choices", kind: "flat", per_rank: 1}` (`game/data/meta/faith_tree_v1.json:4548-4553`), no filter. Reader: `V3Artifacts.champion_offer_count` = 3 + `int(bm.flat(...))` (`game/scripts/v3_artifacts.gd:152-155`). Caller: the run-v3 champion reward branch passes that count to `V3Artifacts.roll` (`game/scripts/enemy_camps.gd:410-411`, inside the `RunV3.active` branch at `game/scripts/enemy_camps.gd:403`); `roll` fills up to `count` (`game/scripts/v3_artifacts.gd:741`, loop at `game/scripts/v3_artifacts.gd:756`).
3. **Gameplay:** Offer size goes 3 → 4. `roll` stops early only if the weighted pool is empty (`game/scripts/v3_artifacts.gd:760-761`) or the 200-iteration guard hits — pool exhaustion, not a wiring failure. The rolled ids are used verbatim as the offer (`game/scripts/structures.gd:447-457`).
4. **Visual:** The cards are the UI offer built from those ids (`game/scripts/structures.gd:452`); count on screen equals the rolled count. No combat VFX.
5. **Verdict:** OK.

### EV_M5
1. **Claim:** Mechanic node (1 rank): "Can appear on maps: ash ground, elemental terrain."
2. **Wiring:** Unlock `{type: "map_element", value: ["ash_ground", "elemental_terrain"]}` (`game/data/meta/faith_tree_v1.json:4575-4581`). The strings do reach `elements_open` via `open_list`/`v3_map_modifier` (`game/scripts/game.gd:1416`, `game/scripts/game.gd:1427`), but `_place_elements` builds the candidate pool strictly as the intersection of `elements_open` with the keys of the configured `elements.types` (`game/scripts/world/strip_gen.gd:1470-1482`). That config lists only `rune_spring`, `mana_crystal`, `old_foundation`, `rock_ridge`, `gate`, `current_stone` (`game/data/map_v3.json:105-160`). Neither promised string is among them, and no script under `game/scripts/` reads `ash_ground` or `elemental_terrain` (only the node data and locale-building tools mention them). `pending/review_fixes.diff` contains no fix for these types (its `build_unlocks` changes at `pending/review_fixes.diff:1175-1191` touch caps/rarity only).
3. **Gameplay:** Zero probability of appearance: the types never enter `open_types`, never reach placement (`game/scripts/world/strip_gen.gd:1511-1524`), and there is no terrain effect for them in `v3_terrain.gd` (its element readers are the specific types at `game/scripts/v3_terrain.gd:59`, `:82`, `:100`, `:106`, `:122`). The node changes nothing in play.
4. **Visual:** No prop is ever created: `_place_element_props` only runs for placed elements (`game/scripts/world/strip_gen.gd:301`). No model exists because no placement happens.
5. **Verdict:** BROKEN. Fix: add `ash_ground` and `elemental_terrain` to `elements.types` in `game/data/map_v3.json` (cells/build_on/distances/models) plus any intended terrain effects, or change the unlock values to existing types.

### EV_K6
1. **Claim:** Small node, 2 ranks: "The castle starts every run with +1 HP" per rank, i.e. +2 at rank 2.
2. **Wiring:** Effect `{stat: "v3_castle_max_hp", kind: "flat", per_rank: 1}` (`game/data/meta/faith_tree_v1.json:4604-4609`, ranks 2 at `game/data/meta/faith_tree_v1.json:4592`), no filter. Reader: `V3Artifacts.castle_max_hp` computes seal/Blood-Oath base then adds `int(bm.flat("v3_castle_max_hp"))` (`game/scripts/v3_artifacts.gd:159-167`), via `sync_build` entries (`game/scripts/game.gd:2148-2149`); `flat` with `{}` matches the empty filter (`game/scripts/meta/build_mods.gd:111-118`).
3. **Gameplay:** Applied by assignment: `on_run_start` sets `castle_max` and `castle_hp = castle_max` (`game/scripts/v3_artifacts.gd:240-241`) for fresh runs (`game/scripts/game.gd:426-427`); re-applied when a seal is chosen (`game/scripts/game.gd:1566`) and by the artifact castle sync in run v3 (`game/scripts/artifacts.gd:308-310`). Blood Oath replaces the base only (`game/scripts/v3_artifacts.gd:163-164`); the faith bonus is still added afterwards, so it is not removed. No cap entry for the stat (`game/data/meta/progression_v1.json:112-189`). EV_K2 is a separate node with the same stat stacking legitimately.
4. **Visual:** No combat VFX; the castle HP bar/number reads the assigned max, and HP starts full.
5. **Verdict:** OK.

### EV_K7
1. **Claim:** Small node, 1 rank: "+1 reroll at the starting-artifact pick."
2. **Wiring:** Effect `{stat: "v3_start_artifact_rerolls", kind: "flat", per_rank: 1}` (`game/data/meta/faith_tree_v1.json:4632-4637`), no filter. Reader: `open_start_artifact` sets `start_rerolls = 1 + flat(...)` (`game/scripts/structures.gd:238`) — base 1 reroll plus this node's +1. `flat` returns 0 when the stat is absent, so the missing `any()` guard here is harmless (`game/scripts/meta/build_mods.gd:111-118`). The start pick opens for fresh run-v3 runs (`game/scripts/game.gd:449-450`).
3. **Gameplay:** The view exposes the remaining count and disables reroll at zero (`game/scripts/structures.gd:252-256`); choosing reroll decrements and re-rolls offers seeded by reroll number (`game/scripts/structures.gd:901-906`). With the node: 2 rerolls instead of 1, exactly as claimed.
4. **Visual:** Pure UI counter/label (`game/scripts/structures.gd:253`); no VFX.
5. **Verdict:** OK.

### EV_N2
1. **Claim:** Notable node, 1 rank: "Towers on high ground gain +1 range."
2. **Wiring:** Effect `{stat: "v3_high_ground_range", kind: "flat", per_rank: 1}` (`game/data/meta/faith_tree_v1.json:4659-4663`), no filter. Reader: `V3Terrain.range_add` adds `bm.flat("v3_high_ground_range")` only when the tower is high — plateau level > 0 or `on_high` (terrain high cells or rock ridge) (`game/scripts/v3_terrain.gd:57-63`, `game/scripts/v3_terrain.gd:70-74`). Caller: `Tower.range_tiles` adds `range_add` to the tower range (`game/scripts/tower.gd:293-295`). Filter/context matches: the stat is unfiltered, and the high-ground condition is the claim's own condition.
3. **Gameplay:** The node's contribution is exactly +1.0 tile, and it is the targeting radius: `in_range` uses `range_tiles() + 0.01` (`game/scripts/tower.gd:549-550`), as does the impact check (`game/scripts/tower.gd:776`). It stacks with pre-existing separate bonuses (plateau +1 in `tower_range`, `game/scripts/game.gd:822-823`; rock-ridge inherent +1, `game/scripts/v3_terrain.gd:82`), which are not this node. Rank 1 only, so no scaling question.
4. **Visual:** Placed-tower ring and cast ring are correct: the selection range circle uses `range_tiles()` (`game/scripts/game.gd:2708`) and the nova cast-ring VFX sizes itself by `range_tiles() * 2.0` (`game/scripts/vfx/vfx_monitor.gd:639`). **But the build-preview ring is wrong:** it draws `body_range(...)` (`game/scripts/game.gd:2677`), and for v2 bodies `body_range` returns only `tower_range(cell_level(c))` (`game/scripts/game.gd:2356-2357`), omitting `V3Terrain.range_add` entirely — so while placing on high ground the preview circle is 1 tile smaller than the real hitbox this node grants.
5. **Verdict:** VFX-MISMATCH. Fix: add the cell-based high-ground bonus (node + rock ridge, i.e. `range_add` for the hovered cell) inside `body_range` so the build-preview circle matches `range_tiles()`.

### MERCH_M4
1. **Claim:** Mechanic node (1 rank): "The Gambler can visit on maps."
2. **Wiring:** Unlock `{type: "merchant", value: "gambler"}` (`game/data/meta/faith_tree_v1.json:4685-4688`). Two paths should carry it: `FaithTree.build_unlocks` applies it as a merchant unlock (`game/scripts/meta/faith_tree.gd:177`), and the fresh-run setup stores `open_list(account, "merchant")` as `open_merchants` (`game/scripts/game.gd:401`). `BazaarV3._open_types` includes a profession if it is declared **or** `unlocks.merchant_open(type)` passes (`game/scripts/bazaar_v3.gd:949-957`); `gambler` is a configured profession (`game/data/merchants_v4.json:80-85`). The bug: `merchant_open` returns `all_open or not v3 or type in merchants` (`game/scripts/unlocks.gd:196-197`), and the `build_unlocks` snapshot is built from `starting()` (`game/scripts/meta/faith_tree.gd:165`) whose `v3` flag is false because the start data has no `v3` key (`game/data/unlocks_v1.json:5-32`; flag set at `game/scripts/unlocks.gd:87`). So `merchant_open` is true for every profession regardless of this node. `pending/review_fixes.diff` does not fix this (its `build_unlocks` hunk at `pending/review_fixes.diff:1175-1191` never sets `v3`).
3. **Gameplay:** The Gambler can indeed visit (arrival pool at `game/scripts/bazaar_v3.gd:1058-1061`, base count 1 per `game/data/merchants_v4.json:37`, shuffled — "can", not guaranteed), and his stock works: gamble product restocks as pack lines (`game/scripts/bazaar_v3.gd:1010-1013`) openable via the gamble branch (`game/scripts/bazaar_v3.gd:1155-1156`). But he could visit before buying this node, so the node's incremental effect is nil — the gate it claims to open was never closed.
4. **Visual:** A visiting gambler gets a booth via the court mapping (`game/scripts/castle_court.gd:36-38`); visitor creation is at `game/scripts/bazaar_v3.gd:1079-1081`. Visuals match the (already-open) pool.
5. **Verdict:** WEAK. Fix: set `u.v3 = true` in `FaithTree.build_unlocks` so `merchant_open` actually checks the granted merchant list.

### MERCH_M5
1. **Claim:** Mechanic node (1 rank): "The Priest can visit on maps."
2. **Wiring:** Unlock `{type: "merchant", value: "priest"}` (`game/data/meta/faith_tree_v1.json:4709-4712`), carried by the same two paths as MERCH_M4 (`game/scripts/meta/faith_tree.gd:177`; `game/scripts/game.gd:401`) into `_open_types` (`game/scripts/bazaar_v3.gd:949-957`). `priest` is a configured profession (`game/data/merchants_v4.json:86-95`). Same defect: `merchant_open` is unconditionally true for this snapshot because `v3` is false (`game/scripts/unlocks.gd:196-197`, `game/scripts/unlocks.gd:87`, `game/data/unlocks_v1.json:5-32`), so the declared-list check is redundant.
3. **Gameplay:** The Priest can visit (pool at `game/scripts/bazaar_v3.gd:1058-1061`) and functions: heal amount rolled at creation (`game/scripts/bazaar_v3.gd:975-976`), heal line restocked (`game/scripts/bazaar_v3.gd:1014-1016`), buying heals the castle capped at max (`game/scripts/bazaar_v3.gd:818-819`, `game/scripts/bazaar_v3.gd:836-837`). But he was already in the pool without the node; the node adds nothing.
4. **Visual:** Booth mapping exists (`game/scripts/castle_court.gd:36-38`); arrival visual matches the open pool.
5. **Verdict:** WEAK. Fix: set `u.v3 = true` in `FaithTree.build_unlocks` so the priest unlock actually gates his visits.

### MERCH_M6
1. **Claim:** Mechanic node (1 rank): "The Blacksmith can visit on maps."
2. **Wiring:** Unlock `{type: "merchant", value: "blacksmith"}` (`game/data/meta/faith_tree_v1.json:4733-4736`), carried by `build_unlocks` (`game/scripts/meta/faith_tree.gd:177`) and `open_merchants` (`game/scripts/game.gd:401`) into `_open_types` (`game/scripts/bazaar_v3.gd:949-957`). `blacksmith` is a configured profession (`game/data/merchants_v4.json:96-101`). Same defect as MERCH_M4/M5: `merchant_open` short-circuits true because the snapshot's `v3` flag is false (`game/scripts/unlocks.gd:196-197`, `game/scripts/unlocks.gd:87`).
3. **Gameplay:** The Blacksmith can visit (pool at `game/scripts/bazaar_v3.gd:1058-1061`) and functions: dismantle line restocked (`game/scripts/bazaar_v3.gd:1017-1018`), buying recovers the selected tower (`game/scripts/bazaar_v3.gd:820-828`). Without the node he was already visitable, so this unlock has no incremental effect.
4. **Visual:** Booth mapping `blacksmith -> smith` (`game/scripts/castle_court.gd:36`); matches the visiting merchant.
5. **Verdict:** WEAK. Fix: set `u.v3 = true` in `FaithTree.build_unlocks` so merchant unlocks gate the visit pool as claimed.

REPORT COMPLETE
