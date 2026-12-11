| id | verdict | reason |
|---|---|---|
| TW_SIEGE_N1 | PROBLEM (WEAK) | 0.3 s slow fires on projectile/beam body-hit landings only; meteor/volcano/golem/hive deliveries and mini summons from the same siege body never call the hook, text is unconditional |
| TW_SPEC_M1 | CONFIRMED-OK | `body: marker` enters `_open_bodies` pool feeding castle catalogue and merchant restocks |
| TW_SPEC_M2 | CONFIRMED-OK | `body: rhythm` same unlock chain into `_open_bodies` pool |
| TW_SPEC_K2 | CONFIRMED-OK | `rune_power` inc 0.02/rank x5, body-list ctx in `tower._mod` -> `power_mult` -> `root_ctx` |
| TW_SUP_K1 | CONFIRMED-OK | `support_potency` inc 0.02/rank x5 applied in `support_runtime.potency()` to every supporter's k |
| TW_SUP_K2 | CONFIRMED-OK | Same `support_potency` inc; inc sums across K1+K2 in `build_mods.value` |
| TW_SUP_N1 | CONFIRMED-OK | Flag reaches `damage_factor`: ally `src` size >=2 gives x1.15 on every `deal()` hit of that attacker |
| EVENT_ROOT | CONFIRMED-OK | `start_open` root, `map_element [rune_spring, mana_crystal]` passes via `open_list` into strip-gen `elements_open` |
| EV_K1 | CONFIRMED-OK | Flat `v3_start_mana` 25 read by `V3Artifacts.start_mana` in `on_run_start` (fresh v3 runs only) |
| EV_K2 | CONFIRMED-OK | Flat `v3_castle_max_hp` 1/rank x2 read by `V3Artifacts.castle_max_hp`, set in `on_run_start` and `_sync_castle` |
| EV_M1 | CONFIRMED-OK | `map_element [old_foundation, rock_ridge]` enters `elements_open`; both types placed by strip-gen and read by terrain |
| EV_K3 | CONFIRMED-OK | Flat `v3_start_stones` 2/rank x2 read by `V3Artifacts.start_stones` in `on_run_start` |
| EV_M2 | CONFIRMED-OK | `event_group: temple` lands in `unlocked_event_groups`; `events.pick` admits temple group via `_group_open` |
| EV_K4 | CONFIRMED-OK | Flat `v3_event_extra_choice` 1 appends one gather-resources card to `panel_view`; choosing it pays mana+stones |
| EV_M3 | CONFIRMED-OK | `map_element [gate, current_stone]` enters `elements_open`; gate/current-stone readers live in v3 terrain/combat |
| EV_K5 | CONFIRMED-OK | Second flat `v3_start_mana` 25 entry; `flat()` sums both nodes to +50 |
| EV_M4 | CONFIRMED-OK | `event_group [mine, blood]` both land in `unlocked_event_groups`; `_group_open` admits either group in `pick` |
| EV_N1 | PROBLEM (WEAK) | Offer count 3->4 generated and all 4 cards built/mouse-clickable, but pick-phase keyboard selection is capped at KEY_1..KEY_3, so the extra card is keyboard-unreachable |
| EV_K6 | CONFIRMED-OK | Second `v3_castle_max_hp` node, 1/rank x2; `flat()` sums with EV_K2 to +4 max |
| EV_K7 | CONFIRMED-OK | Flat `v3_start_artifact_rerolls` 1 makes start rerolls 1+1=2; reroll button consumes and regenerates offers |

### TW_SIEGE_N1
- Verdict: PROBLEM (WEAK)
- Evidence: Data flag `v3_siege_tremor_slow`, params `dur_s 0.3`, filter body sentinel/bell/trapper/resonance (`game/data/meta/faith_tree_v1.json:3835-3852`). Flag converts to flat 1 keeping params (`game/scripts/meta/faith_tree.gd:148-150`), injected only in run v3 (`game/scripts/game.gd:2177-2178`). Reader in `bodies._on_hit_effects` matches ctx `{"body": bid}` exactly (`game/scripts/bodies.gd:427-431`) and applies slow `pct 0.3, dur dur_s` under fixed uid `v3.siege_tremor`; slow stores `left=dur` in the enemy record (`game/scripts/combat_statuses.gd:64-83`), duration may be scaled by `status_duration`/crit (`game/scripts/combat.gd:288-295`) but is 0.3 s unmodded. Slow is a monitored status: the monitor re-checks kinds and applies the skin on change (`game/scripts/vfx/vfx_monitor.gd:141-170`), slow uses the cold/slow skin colours (`game/scripts/vfx/status_skin.gd:148-149`), so the 0.3 s status is visible for projectile/beam landings. Scope defect: the hook runs only from a body-hit landing (`game/scripts/bodies.gd:390-393`), and body attacks exist only for projectile/beam runes (`game/scripts/bodies.gd:234-235`; `game/scripts/tower.gd:635-640`). A siege body socketed with a meteor/volcano/golem/hive rune uses native delivery instead (`game/scripts/tower.gd:667-678`) and mini summons hit through minis, neither of which calls `_on_hit_effects` — the text "Siege tower hits Slow for 0.3 s." (`game/scripts/locale/en.json:3657`) is unconditional.
- Fix: Either amend both locale descriptions to the body-hit scope (e.g. "Siege tower projectile/beam hits Slow for 0.3 s"), or apply the tremor slow from the native-delivery hit paths in `tower.gd` (meteor/volcano) and minis. No change needed for the projectile/beam path itself.

### TW_SPEC_M1
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `body: marker` (`game/data/meta/faith_tree_v1.json:3909-3912`). Chain: `faith_tree.build_unlocks` applies owned `body` unlocks (`game/scripts/meta/faith_tree.gd:164-177`) -> `grant("bodies", ...)` (`game/scripts/unlocks.gd:122-125`), snapshot taken only for run v3 (`game/scripts/game.gd:398-401`, bazaar active only when `RunV3.active` `game/scripts/bazaar_v3.gd:515-516`). Pools gate on `body_open` = body listed + rarity access (`game/scripts/unlocks.gd:221-224`, filter `game/scripts/unlocks.gd:279-287`): bazaar `_open_bodies` (`game/scripts/bazaar_v3.gd:937-940`) feeds the castle catalogue (`game/scripts/bazaar_v3.gd:717-722`) and merchant instance pools/restock (`game/scripts/bazaar_v3.gd:973-976`, `game/scripts/bazaar_v3.gd:1008-1012`). Marker exists, common attacker (`game/data/tower_bodies_v2.json:228-232`); common is in starting rarity access (`game/data/unlocks_v1.json:20-25`), and v3 bodies start overwritten to sentinel+hunter (`game/scripts/meta/faith_tree.gd:166`), so this node is the gate. As with every body unlock this is pool eligibility through the stall slice (`tower_start` 4, `game/data/merchants_v4.json:8`) and merchant pool (6, `game/data/merchants_v4.json:43-50`), not a guaranteed slot.
- Fix: none.

### TW_SPEC_M2
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `body: rhythm` (`game/data/meta/faith_tree_v1.json:3933-3936`). Identical chain: `game/scripts/meta/faith_tree.gd:174-177` -> `game/scripts/unlocks.gd:122-125` -> `body_open` (`game/scripts/unlocks.gd:221-224`) -> bazaar `_open_bodies`/catalogue/merchants (`game/scripts/bazaar_v3.gd:937-940,717-722,1008-1012`). Rhythm exists, common attacker, mechanic rhythm (`game/data/tower_bodies_v2.json:408-412,430-440`); v3 starting bodies are only sentinel+hunter (`game/scripts/meta/faith_tree.gd:166`), so the node is required in run v3.
- Fix: none.

### TW_SPEC_K2
- Verdict: CONFIRMED-OK
- Evidence: Data `rune_power` inc 0.02/rank, ranks 5, filter body marker/rhythm/harvest/disruptor (`game/data/meta/faith_tree_v1.json:3947,3962-3975`) -> inc 0.10 at rank 5 via per-rank scaling (`game/scripts/meta/faith_tree.gd:145`) and build order `(base+sum flat)(1+sum inc)` (`game/scripts/meta/build_mods.gd:94-102`). Reader: `tower.power_mult()` multiplies `_mod("rune_power")` (`game/scripts/tower.gd:477-481`); `_mod` builds ctx `{body, mechanic, rune}` (`game/scripts/tower.gd:485-489`), satisfying the body-list filter by any-of (`game/scripts/meta/build_mods.gd:65-66`). Power feeds every attack event's `ctx.power` in `root_ctx` (`game/scripts/tower.gd:595-598`), so the changed amount reaches the damage number call (`game/scripts/combat.gd:1099`). Cap `rune_power [0.1, 5.0]` (`game/data/meta/progression_v1.json:153-156`) is not approached by +10% alone. All four filtered bodies exist (`game/data/tower_bodies_v2.json:228-232,300-304,408-412,481-485`).
- Fix: none.

### TW_SUP_K1
- Verdict: CONFIRMED-OK
- Evidence: Data `support_potency` inc 0.02/rank, ranks 5, no filter (`game/data/meta/faith_tree_v1.json:4062,4077-4082`) -> inc 0.10 at rank 5 (`game/scripts/meta/faith_tree.gd:145`). Reader: `support_runtime.potency()` computes base k from body potency x grade potency, then `m.value("support_potency", k, {"body": s.body_id})` (`game/scripts/support/support_runtime.gd:95-101`); empty filter matches any ctx (`game/scripts/meta/build_mods.gd:59-71`). k is used at refresh (`game/scripts/support/support_runtime.gd:216,224-227`) and scaled per branch as `kk` (`game/scripts/support/support_runtime.gd:266-269`); the resulting amp reaches `damage_factor` in `combat.deal` (`game/scripts/combat.gd:970-971`) and the damage number (`game/scripts/combat.gd:1099`). No cap entry for `support_potency` in the caps table (`game/data/meta/progression_v1.json:112-189`); downstream branch caps exist (speed `minf(...,0.5)` `game/scripts/support/support_runtime.gd:271`, patch `minf(kk,2.0)` `:277`, amp cap `:450`) and integer extend adds floor (`:291`), so a single rank can be invisible on a capped/floored branch, but the potency value itself scales everywhere `kk` is used. All supporter bodies have potency > 0 (e.g. `game/data/supporter_bodies_v1.json:11,18,25`, full list `game/data/supporter_bodies_v1.json:11-102`).
- Fix: none required; optionally note the downstream caps in the node text.

### TW_SUP_K2
- Verdict: CONFIRMED-OK
- Evidence: Identical data to K1 (`game/data/meta/faith_tree_v1.json:4122,4137-4142`): `support_potency` inc 0.02/rank x5. `build_mods.value` sums `inc` across all matching entries (`game/scripts/meta/build_mods.gd:94-102`), so K1+K2 at max rank give x1.20 total potency, each node contributing its claimed +2%/rank. Same reader chain as K1 (`game/scripts/support/support_runtime.gd:95-101,216-227`), no `support_potency` cap (`game/data/meta/progression_v1.json:112-189`).
- Fix: none.

### TW_SUP_N1
- Verdict: CONFIRMED-OK
- Evidence: Data flag `v3_support_dual_bond`, params `dmg_mult 1.15`, ranks 1 (`game/data/meta/faith_tree_v1.json:4180-4199`); flag converts to flat 1 keeping params (`game/scripts/meta/faith_tree.gd:148-150`). "Fed by" is recorded at refresh: ally-mode targets get `rec.src[s.tid] = true` in `_apply_ally` (`game/scripts/support/support_runtime.gd:254-258`), called for coverage-selected targets (`game/scripts/support/support_runtime.gd:224-225`); ally records are rebuilt each refresh (`game/scripts/support/support_runtime.gd:150-154`). Reader: `damage_factor` applies `dual_mult` when `ally[tid].src` size >= 2 and the flag entry exists (`game/scripts/support/support_runtime.gd:460-464`), folded into the factor `(1+amp)(1+vuln) x dual_mult` (`game/scripts/support/support_runtime.gd:465-467`), reached from every `combat.deal` while support is active (`game/scripts/combat.gd:970-971`) and visible in the damage number (`game/scripts/combat.gd:1099`). Note the runtime definition: `src` counts ally-mode selection, and the multiplier applies whether or not that hit's tags matched an amp branch — that is the implemented reading of "fed by two Support towers" in the text.
- Fix: none.

### EVENT_ROOT
- Verdict: CONFIRMED-OK
- Evidence: Data root, ranks 1, `start_open: true`, unlock `map_element [rune_spring, mana_crystal]` (`game/data/meta/faith_tree_v1.json:4265-4284`); `rank()` returns 1 for start_open regardless of stored ranks (`game/scripts/meta/faith_tree.gd:48-52`), so it is always owned in run v3. `open_list(account,"map_element")` collects both values (`game/scripts/meta/faith_tree.gd:189-195`) and `game.v3_map_modifier` passes them as `elements_open` (`game/scripts/game.gd:1425-1438`), refreshed per map (`game/scripts/game.gd:1362`). Strip-gen intersects `elements_open` with its type table (`game/scripts/world/strip_gen.gd:1475-1484`), places 1-2 elements on normal / 1 on boss maps (`game/data/map_v3.json:100-103`, `game/scripts/world/strip_gen.gd:1489-1493`), unique types, skipping a type whose cells cannot be found (`game/scripts/world/strip_gen.gd:1511-1517`) and all elements under `no_terrain` (`game/scripts/world/strip_gen.gd:297-301`) — consistent with the hedged text "Can appear on maps". Both types exist (`game/data/map_v3.json:106-121`) and do something when placed: rune spring power x1.2 near it (`game/scripts/v3_terrain.gd:52-54`, used in `game/scripts/tower.gd:478`), mana crystal kill-mana x1.5 (`game/scripts/v3_terrain.gd:91-94`, used in `game/scripts/game.gd:2209`).
- Fix: none.

### EV_K1
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_start_mana` 25, ranks 1 (`game/data/meta/faith_tree_v1.json:4291-4310`). Faith entries enter `game.mods` only in run v3 (`game/scripts/game.gd:2177-2178`); `V3Artifacts.start_mana` = run-v3 base + `flat("v3_start_mana")` (`game/scripts/v3_artifacts.gd:175-178`), base 150 (`game/data/run_v3.json:279-281`). Applied once at fresh run start in `on_run_start` (`game/scripts/v3_artifacts.gd:240-246`), called from the fresh-run v3 branch (`game/scripts/game.gd:426-427`) after `sync_build` (`game/scripts/game.gd:405`); loaded saves restore their saved wallet instead of re-adding. `flat()` sums matching entries with no cap (`game/scripts/meta/build_mods.gd:111-118`). Visible as the starting mana counter (150 -> 175 with this node alone).
- Fix: none.

### EV_K2
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_castle_max_hp` 1/rank, ranks 2 (`game/data/meta/faith_tree_v1.json:4321,4334-4339`) -> +2 at max rank. `V3Artifacts.castle_max_hp` = run-v3 base (20, `game/data/run_v3.json:55`, with seal/Blood-Oath overrides) + `flat("v3_castle_max_hp")`, floored at 1 (`game/scripts/v3_artifacts.gd:158-172`); applied at fresh run start (`game/scripts/v3_artifacts.gd:245-246`, caller `game/scripts/game.gd:426-427`) and re-applied whenever artifacts sync the castle (`game/scripts/artifacts.gd:306-310`, with curse multiplier default 1.0 `game/scripts/structures.gd:621-626`). Seal changes recompute the same function (`game/scripts/game.gd:1584`). Visible as castle max/current HP at run start.
- Fix: none.

### EV_M1
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `map_element [old_foundation, rock_ridge]` (`game/data/meta/faith_tree_v1.json:4359-4366`). Same `open_list` -> `elements_open` chain as EVENT_ROOT (`game/scripts/meta/faith_tree.gd:189-195`, `game/scripts/game.gd:1425-1438`); strip-gen admits only listed types (`game/scripts/world/strip_gen.gd:1475-1484`) within the 1-2-per-map count (`game/data/map_v3.json:100-103`), placing props for placed cells (`game/scripts/world/strip_gen.gd:1433-1461`). Both types exist (`game/data/map_v3.json:122-141`) and act: old foundation halves build stone cost on its cells (`game/scripts/v3_terrain.gd:97-100`, charged at `game/scripts/game.gd:2487`), rock ridge grants +1 range and high-ground status (`game/scripts/v3_terrain.gd:57-63,82`).
- Fix: none.

### EV_K3
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_start_stones` 2/rank, ranks 2 (`game/data/meta/faith_tree_v1.json:4377,4389-4394`) -> +4 at max rank. `V3Artifacts.start_stones` = run-v3 base 20 (`game/data/run_v3.json:279-281`) + int `flat("v3_start_stones")` (`game/scripts/v3_artifacts.gd:181-184`), applied at fresh run start (`game/scripts/v3_artifacts.gd:243-244`, caller `game/scripts/game.gd:426-427`); `flat()` is uncapped (`game/scripts/meta/build_mods.gd:111-118`). Visible as the starting stones counter (20 -> 24 at max rank).
- Fix: none.

### EV_M2
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `event_group: temple` (`game/data/meta/faith_tree_v1.json:4415-4420`). `open_list(account,"event_group")` returns `["temple"]` (`game/scripts/meta/faith_tree.gd:189-195`) and fresh v3 runs store it in `v3_state["unlocked_event_groups"]` (`game/scripts/game.gd:400`); the events engine exists only in run v3 (`game/scripts/game.gd:442-446`, schedule `game/scripts/events.gd:69-89`). Gate: `_group_open` checks start_open groups, then the stored list (`game/scripts/events.gd:1047-1062`); temple is `start_open: false` (`game/data/events_v1.json:42-45`), so this node is exactly its gate. `pick()` skips closed groups (`game/scripts/events.gd:228-229`) and queues the letter on scheduled waves (`game/scripts/events.gd:93-111`) — weighted/conditional arrival, matching "letters start to arrive"; temple events exist (`game/data/events_v1.json:953,1007,1056`).
- Fix: none.

### EV_K4
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_event_extra_choice` 1, ranks 1 (`game/data/meta/faith_tree_v1.json:4441-4446`). Reader (live path): `structures._event_view` returns `events.panel_view` when non-empty (`game/scripts/structures.gd:321-324`), and `panel_view` appends `flat(...)` extra options labelled gather-resources paying 30xmoney_mult mana + 2x stones (`game/scripts/events.gd:1461-1469`); the structures fallback view appends the same card but is not reached when `panel_view` succeeds, so it is +1, not +2 (`game/scripts/structures.gd:352-360`). Choosing it resolves the letter and pays out (`game/scripts/structures.gd:938-953`). Keyboard 1-9 selection covers the extra index (`game/ui/structure_decision.gd:796-809`). Injected only in run v3 (`game/scripts/game.gd:2177-2178`).
- Fix: none.

### EV_M3
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `map_element [gate, current_stone]` (`game/data/meta/faith_tree_v1.json:4467-4474`). Same `open_list` -> `elements_open` chain (`game/scripts/meta/faith_tree.gd:189-195`, `game/scripts/game.gd:1425-1438`, `game/scripts/world/strip_gen.gd:1475-1484`); gate gets its road-straddling prop placement (`game/scripts/world/strip_gen.gd:1440-1453`). Both types exist (`game/data/map_v3.json:142-159`) and act: gate road cells are slowed when the paid close-gate is armed (`game/scripts/game.gd:1541-1547,1711`, cells from `game/scripts/v3_terrain.gd:104-111`), current stone x1.3 electric-on-wet hits near it (`game/scripts/v3_terrain.gd:119-122`, applied `game/scripts/combat.gd:642-644`).
- Fix: none.

### EV_K5
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_start_mana` 25, ranks 1 (`game/data/meta/faith_tree_v1.json:4496-4501`), identical stat to EV_K1. Each owned node appends its own entry (`game/scripts/meta/faith_tree.gd:141-151`) and `flat()` sums all matching entries (`game/scripts/meta/build_mods.gd:114-118`), so EV_K1+EV_K5 give +50 over base 150 (`game/data/run_v3.json:279-281`) via `V3Artifacts.start_mana` (`game/scripts/v3_artifacts.gd:175-178`) applied in `on_run_start` (`game/scripts/v3_artifacts.gd:240-246`).
- Fix: none.

### EV_M4
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `event_group [mine, blood]` (`game/data/meta/faith_tree_v1.json:4522-4529`). `open_list` iterates array values and appends both (`game/scripts/meta/faith_tree.gd:193-194`); stored at fresh v3 run start (`game/scripts/game.gd:400`). `_group_open` admits a group present in the stored list (`game/scripts/events.gd:1051-1053`); mine and blood are both `start_open: false` (`game/data/events_v1.json:46-53`), so this array unlock is their gate in run v3. `pick()` then admits either group subject to weighting/conditions (`game/scripts/events.gd:228-239`); mine events exist (`game/data/events_v1.json:1202,1327,1370`) and blood events exist (`game/data/events_v1.json:1549-1552,1664-1667`).
- Fix: none.

### EV_N1
- Verdict: PROBLEM (WEAK)
- Evidence: Data flat `v3_champion_artifact_choices` 1, ranks 1 (`game/data/meta/faith_tree_v1.json:4549-4554`). Count generation is correct: `champion_offer_count` = 3 + flat (`game/scripts/v3_artifacts.gd:152-155`), `roll(game, archetype, count)` fills to count (`game/scripts/v3_artifacts.gd:753-781`), called only on the live v3 champion path (`game/scripts/enemy_camps.gd:406-415`); the offer becomes `v3_ids` (`game/scripts/structures.gd:454-464`) and the decision view loops all ids with no slice (`game/scripts/structures.gd:1356-1361`). Display also builds every card and binds mouse selection per index (`game/ui/relic_reward.gd:139-150`). Defect: keyboard pick in the pick phase is hard-capped `KEY_1..KEY_3` (`game/ui/relic_reward.gd:307-309`), so with EV_N1 owned the 4th card is displayed and clickable but not keyboard-selectable, while the text promises one more card in the offer.
- Fix: In `game/ui/relic_reward.gd:307`, allow `KEY_1..KEY_9` in the pick phase as well (the existing `k - KEY_1 < cards.size()` guard already bounds it), or drop the phase distinction.

### EV_K6
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_castle_max_hp` 1/rank, ranks 2 (`game/data/meta/faith_tree_v1.json:4593,4605-4610`), identical stat to EV_K2. `flat()` sums both nodes' entries (`game/scripts/meta/build_mods.gd:114-118`), so EV_K2+EV_K6 give +4 max over the run-v3 base, read by `V3Artifacts.castle_max_hp` (`game/scripts/v3_artifacts.gd:158-172`) at run start (`game/scripts/v3_artifacts.gd:245-246`) and on artifact castle syncs (`game/scripts/artifacts.gd:306-310`).
- Fix: none.

### EV_K7
- Verdict: CONFIRMED-OK
- Evidence: Data flat `v3_start_artifact_rerolls` 1, ranks 1 (`game/data/meta/faith_tree_v1.json:4633-4638`). Gate: `structures.open_start_artifact` initializes `start_rerolls = 1 + flat(...)` first time the pick opens (`game/scripts/structures.gd:240-247`), reached at fresh v3 run start via the deferred call (`game/scripts/game.gd:449-450`) after `sync_build` (`game/scripts/game.gd:405`). The view exposes the count, disables reroll at 0, and sets `reroll_index = options.size()` (`game/scripts/structures.gd:259-264`); the UI shows the button with that count/disabled state (`game/ui/structure_decision.gd:607-614`) and keys 1-9 / reroll-at-index handling reach it (`game/ui/structure_decision.gd:796-817`). Choosing reroll decrements and regenerates offers with a new seed (`game/scripts/structures.gd:917-923`, `game/scripts/v3_artifacts.gd:737-749`). So EV_K7 makes it 2 total rerolls, matching "+1 reroll".
- Fix: none.

REPORT COMPLETE
