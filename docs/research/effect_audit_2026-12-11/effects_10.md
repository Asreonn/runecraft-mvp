# Effects audit — chunk 10 (run v3 ARTIFACTS / FAITH-TREE)

| id | verdict | one-line reason |
|---|---|---|
| TW_SIEGE_K2 | OK | `rune_power` inc summed per rank and applied via `Tower._mod` with matching `body` filter to hit + DoT power |
| TW_SIEGE_M3 | WEAK | Resonance (epic) enters merchant/pack pools, but the common-only castle stall/shelf never lists it |
| TW_SIEGE_N1 | OK | Siege-body landings apply `slow` 0.3 s via `_on_hit_effects` with matching body filter |
| TW_SPEC_K1 | VFX-MISMATCH | `range_tiles()` +0.5 used for targeting/placed overlay, but build-ghost preview uses unmodified `body_range()` |
| TW_SPEC_M1 | OK | Marker is common: castle shelf + merchant/pack pools all pass it through unlock filter |
| TW_SPEC_M2 | OK | Rhythm is common: castle shelf + merchant/pack pools all pass it through unlock filter |
| TW_SPEC_K2 | OK | `rune_power` inc filtered to the four Special bodies, applied in `power_mult()` |
| TW_SPEC_M3 | WEAK | Harvest (uncommon) reaches merchants/packs, not the common-only castle stall |
| TW_SPEC_M4 | WEAK | Disruptor (rare) reaches merchants/packs, not the common-only castle stall |
| TW_SUP_M1 | WEAK | Core/Pulse work after unlock, but bazaar pack fallback leaks all common supporters before any support mechanic is bought |
| TW_SUP_K1 | OK | `support_potency` inc applied in `support_runtime.potency()` with `{"body": ...}` context |
| TW_SUP_M2 | WEAK | Horizon/Lodestone leak via the same pre-unlock pack fallback; Ring Seal (uncommon) is merchant/pack-only, not stall |
| TW_SUP_K2 | OK | Second `support_potency` node stacks additively in inc sum with TW_SUP_K1 (max +20% combined) |
| TW_SUP_M3 | WEAK | Accumulator/Field Resonator/Twins (all uncommon) reach merchants/packs, not the common-only castle stall |
| TW_SUP_N1 | OK | `damage_factor` multiplies ×1.15 when ≥2 distinct supporter sources feed the attacker |
| TW_SUP_M4 | WEAK | Crossing/Tracker/Weaver (rare) reach merchants/packs, not the common-only castle stall |
| TW_SUP_M5 | FIXED-PENDING | Constellation (legendary) is rarity-gated out in ./game; pending diff grants `legendary` rarity_access in `build_unlocks` |
| EVENT_ROOT | OK | `open_list(account,"map_element")` feeds strip-gen `elements_open`; rune_spring/mana_crystal both placeable and active |
| EV_K1 | OK | `v3_start_mana` flat 25 added to base in `V3Artifacts.start_mana`, applied once on fresh v3 run start |
| EV_K2 | OK | `v3_castle_max_hp` flat +1/rank (max +2) added to base in `castle_max_hp`, set on run start and seal apply |

Shared wiring used below (opened): faith entries become build mods in `game/scripts/meta/faith_tree.gd:136-152` (`value = per_rank * rank`, flag→flat 1.0, filter/params preserved), merged only for run-v3 in `game/scripts/game.gd:2145-2151` `sync_build()`; filter matching (missing ctx key = no match, list = any-of) in `game/scripts/meta/build_mods.gd:59-71`, value formula `(base+flat)*(1+inc)*more` then cap in `game/scripts/meta/build_mods.gd:84-107`. Unlocks: `game/scripts/meta/faith_tree.gd:156-180` (`body`/`body_group` → `Unlocks.apply_unlock("body", …)`, `map_element` deferred to `open_list` :183-190), run-v3 snapshot built at `game/scripts/game.gd:398-405`.

### TW_SIEGE_K2
1. Claim: Sentinel, Bell, Trapper, Resonance rune power +2% per rank, 5 ranks (max +10% for this node), `{"stat":"rune_power","kind":"inc","per_rank":0.02,"filter":{"body":[...]}}`.
2. Wiring: Faith entry via `faith_tree.gd:145-146` (value 0.02×rank, filter body list) → `game.gd:2149` `mods.add_entries`. Read at `game/scripts/tower.gd:477` `power_mult()`: `SpecTowers.power * _mod("rune_power") * V3Terrain.power_mult`, and `_mod` at `tower.gd:484-488` passes `{"body": body_id, "mechanic": …, "rune": …}` — the `body` filter key matches exactly. Cap `rune_power [0.1,5.0]` at `game/data/meta/progression_v1.json:153-156` does not bind at 1.10.
3. Gameplay: `power_mult()` feeds `root_ctx()` power (`tower.gd:594-596`) and DoT/event power (`game/scripts/combat.gd:1901-1910`), so rune hits and DoT ticks of those four bodies scale ×(1+0.02×rank). Result not discarded; no copy-only path. Size matches claim.
4. Visual: No area/count/size change promised. Projectile/beam VFX calls carry no power size (`bodies.gd:365` beam, `bodies.gd:369` projectile) — damage-only effect, no mismatch.
5. Verdict: OK

### TW_SIEGE_M3
1. Claim: Unlocks Resonance tower; it appears at the stall and merchants. Mechanic node, `unlock {"type":"body","value":"resonance"}`, rarity epic (`game/data/tower_bodies_v2.json:266-299`).
2. Wiring: `faith_tree.gd:172` body unlock → `unlocks.gd:125,221-224` `body_open(id, rarity)` requires id in bodies AND rarity in `rarity_access`; starting snapshot includes epic (`game/data/unlocks_v1.json:20-25`), and run-v3 `build_unlocks` starts from `starting()` (`faith_tree.gd:164-167`) so epic passes. Pools: bazaar `_open_bodies()` filter `game/scripts/bazaar_v3.gd:933-936`, pack rolls `game/scripts/packs.gd:43`, placement gate `game.gd:2390` (seen via grep; body_open definition opened at `unlocks.gd:221-224`).
3. Gameplay: After buying, resonance is in merchant/pack pools at epic band. But the castle stall is `Bodies.castle_shelf` (`game/ui/hud_towers.gd:20-34` shop = shelf) which is common-only: slots/rarity config `tower_bodies_v2.json:17-22`, selection `bodies.gd:89-105` (want=common; non-common only as min_attackers fallback, and hunter/uncommon fills that before epic). So "appears at the stall" is false for this epic body; merchants/packs part works.
4. Visual: N/A — pool availability only; body model/icon appear via normal shop slots (`hud_towers.gd:28-34`) when listed.
5. Verdict: WEAK — restrict stall to common bodies or add epic shelf slot; fix suggestion: make castle shelf include one unlocked non-common slot.

### TW_SIEGE_N1
1. Claim: Siege tower hits Slow for 0.3 s. Notable flag `v3_siege_tremor_slow`, filter body ∈ {sentinel,bell,trapper,resonance}, params `dur_s 0.3`.
2. Wiring: Flag converted to flat 1.0 with filter+params preserved (`faith_tree.gd:145-150`). Read at `game/scripts/bodies.gd:425-429` `_on_hit_effects`: `bm_s.has_entry("v3_siege_tremor_slow", {"body": bid})` and `entry_params(..., {"body": bid}).get("dur_s", 0.3)` — caller passes exactly the filter key. Called from `_on_land` `bodies.gd:388-392` when target still alive.
3. Gameplay: On every landed body/rune hit (including Bell echo via `attack→_hit→_on_land`, and Trapper trap springs via `_hit` at `bodies.gd:513`), applies `_status_op("slow", {"pct":0.3, "dur": dur_s}, "v3.siege_tremor")` (`bodies.gd:432-435` builder). Duration is the claimed 0.3 s before generic control-resist/duration scaling in status application; pct 0.3 is hardcoded (not in claim/data). Dead targets skipped correctly.
4. Visual: No dedicated tremor VFX call; the applied `slow` status gets the generic slow skin — `slow` mode/colour at `game/scripts/vfx/status_skin.gd:16` and `:148-149`, so the visual follows the status actually applied. No size/count to mismatch.
5. Verdict: OK

### TW_SPEC_K1
1. Claim: Special towers (Marker, Rhythm, Harvest, Disruptor) range +0.5 tiles. Small, 1 rank, `{"stat":"range","kind":"flat","per_rank":0.5,"filter":{"body":[...]}}`.
2. Wiring: `range_tiles()` for attackers applies `_mod("range", r)` (`tower.gd:293-294`) with ctx `{"body": body_id, …}` (`tower.gd:488`) — filter matches. Note supporters early-return at `tower.gd:290-292`, but all four listed bodies are attackers, so unaffected.
3. Gameplay: `value()` flat adds exactly +0.5 (`build_mods.gd:98,102`). That radius is the targeting radius: `in_range()` uses `range_tiles()+0.01` (`tower.gd:549-563`), impact recheck `tower.gd:773-776`, Harvest death-wave range `bodies.gd:461`. Size matches claim in play.
4. Visual: Placed/selected overlay does use it: `game.gd:2708` `show_circles([[show.cell, show.range_tiles()]], …)`, coverage circles `game.gd:2694`, cast ring `game/scripts/vfx/vfx_monitor.gd:639` `"R": float(t.range_tiles())*2.0`. BUT the build-drag ghost/preview uses `body_range()` (`game.gd:2677` show_circles with `body_range(...)`; `body_range` at `game.gd:2353-2357` returns plain `tower_range(cell_level(c))` with comment "bodies carry no range modifiers" — it does not call `_mod("range")`). Player sees 0.5 tiles less while placing than the tower actually gets.
5. Verdict: VFX-MISMATCH — make `game.gd body_range()` add `mods.value("range", 0, {"body": item.tower})` for v2 bodies.

### TW_SPEC_M1
1. Claim: Unlocks Marker tower at stall and merchants. Body `marker`, rarity common, mechanic mark (`tower_bodies_v2.json:228-263`).
2. Wiring: `faith_tree.gd:172` → `unlocks.gd:125` bodies grant; `body_open` common ∈ starting `rarity_access` (`unlocks_v1.json:20-25`). Pools: packs `packs.gd:43` filter, bazaar `bazaar_v3.gd:933-936` filter, castle shelf `bodies.gd:78` filter over `pool_ids` then common selection (`bodies.gd:91-104`).
3. Gameplay: Appears on castle stall shelf (common, eligible for the 4 slots / min_attackers) and in merchant/pack pools. Before unlock, filter excludes it. Matches claim.
4. Visual: N/A pool availability; shop slot rendering `hud_towers.gd:28-34`.
5. Verdict: OK

### TW_SPEC_M2
1. Claim: Unlocks Rhythm tower at stall and merchants. Body `rhythm`, rarity common, mechanic rhythm (`tower_bodies_v2.json:408-443`).
2. Wiring: Same chain as TW_SPEC_M1: `faith_tree.gd:172` body unlock, `unlocks.gd:221-224` body_open with common rarity pass, shelf `bodies.gd:78,91-104`, packs `packs.gd:43`, bazaar `bazaar_v3.gd:933-936`.
3. Gameplay: Common attacker/mechanic body is shelf-eligible and merchant/pack-eligible after purchase; excluded before. Matches claim.
4. Visual: N/A pool availability; `hud_towers.gd:28-34`.
5. Verdict: OK

### TW_SPEC_K2
1. Claim: Special towers (Marker, Rhythm, Harvest, Disruptor) rune power +2% per rank, 5 ranks. `rune_power` inc 0.02 with body filter.
2. Wiring: Identical read path to TW_SIEGE_K2 — `tower.gd:477` `power_mult()` × `_mod("rune_power")`, ctx `{"body": body_id,…}` at `tower.gd:488`; filter bodies are disjoint from siege list so no double-count with TW_SIEGE_K2. Cap [0.1,5.0] (`progression_v1.json:153-156`) not binding.
3. Gameplay: Hit and DoT power of those four bodies scale ×(1+0.02×rank) via `root_ctx` (`tower.gd:594-596`) and `combat.gd:1901-1910`. Marker/Rhythm/etc. all attack through body `_hit` which builds ctx from `root_ctx` (`bodies.gd:349-350`). Size matches.
4. Visual: Damage-only; no size/count VFX promised (`bodies.gd:365,369` carry no size). No mismatch.
5. Verdict: OK

### TW_SPEC_M3
1. Claim: Unlocks Harvest tower at stall and merchants. Body `harvest`, rarity uncommon, mechanic death_wave (`tower_bodies_v2.json:300-335`).
2. Wiring: `faith_tree.gd:172` body grant; uncommon ∈ starting rarity_access (`unlocks_v1.json:20-25`) so `body_open` (`unlocks.gd:221-224`) passes; merchant/pack filters `packs.gd:43`, `bazaar_v3.gd:933-936`.
3. Gameplay: Enters merchant/pack pools after purchase. Castle stall shelf is common-only (`tower_bodies_v2.json:17-22`; `bodies.gd:89-105` rest slots common-only, non-common only for min_attackers fallback) — Harvest (uncommon attacker) will not normally sit on the stall. Half the claim ("stall") does not happen.
4. Visual: N/A pool availability.
5. Verdict: WEAK — stall is common-only by design; fix suggestion: drop "stall" wording for non-common bodies or widen shelf rarity.

### TW_SPEC_M4
1. Claim: Unlocks Disruptor tower at stall and merchants. Body `disruptor`, rarity rare, mechanic disrupt (`tower_bodies_v2.json:481-507`).
2. Wiring: `faith_tree.gd:172` body grant; rare ∈ starting rarity_access (`unlocks_v1.json:20-25`), `body_open` (`unlocks.gd:221-224`) passes; pools `packs.gd:43`, `bazaar_v3.gd:933-936`.
3. Gameplay: Merchant/pack pools gain Disruptor after purchase (rare band). Common-only castle shelf (`bodies.gd:89-105`) does not list rare bodies except tiny min_attackers fallback which lower rarities fill first. "Stall" part false.
4. Visual: N/A pool availability.
5. Verdict: WEAK — same shelf restriction as TW_SPEC_M3; merchant/pack part OK.

### TW_SUP_M1
1. Claim: Unlocks towers Core, Pulse (`support_core`, `support_pulse` both common, `game/data/supporter_bodies_v1.json:7-34`). Mechanic node, `body_group` unlock.
2. Wiring: `faith_tree.gd:173-174` body_group loops `apply_unlock("body", b)` → `unlocks.gd:125`. Supporters enter random pools only on `supporters_v1` runs (`bodies.gd:114-116` `pool_ids`), set for new runs at `game.gd:344-345` (old saves without the modifier never roll supporters via packs/merchants). Filters: packs `packs.gd:43`, bazaar `_open_bodies` `bazaar_v3.gd:933-936` and `_open_supporters` `bazaar_v3.gd:1285-1293`, shelf `bodies.gd:78`.
3. Gameplay: After purchase both pass `body_open` (common pass) and appear on shelf/packs. BUT exclusivity is broken in run-v3 bazaar packs: `_open_supporters()` (`bazaar_v3.gd:1289-1293`) returns ALL common supporters as fallback when the unlock filter is empty, and `_band_bodies` (`bazaar_v3.gd:274-284`) merges that into role "any"/"supporter" packs. So before buying any support mechanic, Core/Pulse (and the other common supporters) can already roll from bazaar packs. The node still works, but is not the gate it claims.
4. Visual: N/A pool availability (supporter coverage visuals are driven by support runtime, unchanged by unlock).
5. Verdict: WEAK — remove the common-supporter fallback in `_open_supporters()` when run-v3 unlocks are authoritative.

### TW_SUP_K1
1. Claim: Support tower potency +2% per rank, 5 ranks. `{"stat":"support_potency","kind":"inc","per_rank":0.02}` no filter.
2. Wiring: Read at `game/scripts/support/support_runtime.gd:95-101` `potency(s)`: `k = body.potency * grade_potency`, then `m.value("support_potency", k, {"body": s.body_id})` guarded by `m.any(...)`. Entry has no filter, so ctx always matches (`build_mods.gd:59-71` vacuous filter). No cap entry for `support_potency` in `progression_v1.json` caps seen at :140-189, so `_cap` passes through (`build_mods.gd:159-163`).
3. Gameplay: `potency()` result `k` is the refresh multiplier at `support_runtime.gd:216` feeding `_apply_ally`/`_apply_enemy` (:223-227); ally branch scales amp/speed etc. by `kk = k * _scale(b)` (`support_runtime.gd:264-267`). So every supporter buff magnitude scales ×(1+0.02×rank). Not discarded, no copy issue. Size matches (± the per-branch caps like amp cap at :447 apply downstream for all sources equally).
4. Visual: No size/count change promised; buff strength is numeric (damage numbers). No VFX size argument to check.
5. Verdict: OK

### TW_SUP_M2
1. Claim: Unlocks Horizon, Lodestone, Ring Seal (`support_horizon` common, `support_director` common, `support_annulus` uncommon — `supporter_bodies_v1.json:14-48`).
2. Wiring: `faith_tree.gd:173-174` body_group grant; common/uncommon pass starting rarity_access. Pools as TW_SUP_M1 (`bodies.gd:114-116` supporters_v1 gate on new runs, `packs.gd:43`, `bazaar_v3.gd:933-936,1285-1293`, shelf `bodies.gd:78,89-105`).
3. Gameplay: After respective purchase all three enter pools. Two caveats: (a) before ANY supporter mechanic is bought, the `_open_supporters` fallback (`bazaar_v3.gd:1289-1293`) already leaks the common two (Horizon/Lodestone) into bazaar packs — node not exclusive for them; (b) Ring Seal uncommon is merchant/pack-only, never on common-only castle shelf (`tower_bodies_v2.json:17-22`). Annulus part of "unlocks" works via merchants.
4. Visual: N/A pool availability.
5. Verdict: WEAK — remove `_open_supporters` common fallback; shelf wording over-promises for Ring Seal.

### TW_SUP_K2
1. Claim: Support tower potency +2% per rank, 5 ranks (second potency node on same arm). Same data as TW_SUP_K1.
2. Wiring: Same single read `support_runtime.gd:99-100` `value("support_potency", k, {"body": s.body_id})`. `value()` sums all matching `inc` entries (`build_mods.gd:94-102`), so TW_SUP_K1 + TW_SUP_K2 cumulate: 0.02·(r1+r2), max +20% when both maxed — correct per-node reading, no double application inside one call.
3. Gameplay: Scales supporter potency exactly as TW_SUP_K1 via refresh path `support_runtime.gd:216,223-227,264-267`. Claim per node/rank matches; combined total is the sum of both nodes, as the tree presents.
4. Visual: Numeric buff magnitude only; no VFX size/count promised.
5. Verdict: OK

### TW_SUP_M3
1. Claim: Unlocks towers Accumulator, Field Resonator, Twins (`support_accumulator`, `support_resonator`, `support_twins`, all uncommon — `supporter_bodies_v1.json:35-62`).
2. Wiring: `faith_tree.gd:173-174` body_group loops `apply_unlock("body", b)`; uncommon ∈ starting `rarity_access` (`unlocks_v1.json:20-25`) so `body_open` (`unlocks.gd:221-224`) passes unlock-filtered pools: packs `packs.gd:43` (supporters only on `supporters_v1` new runs, `bodies.gd:114-116`, `game.gd:344-345`), bazaar `bazaar_v3.gd:933-936,1285-1293`, shelf filter `bodies.gd:78` then common-only selection `bodies.gd:89-105`.
3. Gameplay: After purchase all three uncommon supporters enter merchant/pack pools — and unlike TW_SUP_M1/M2 they are NOT leaked by the `_open_supporters` common fallback (`bazaar_v3.gd:1289-1293` returns commons only). But the castle stall is the common-only shelf (`tower_bodies_v2.json:17-22`; `bodies.gd:101-104` rest slots common-only), so none of the three appear at the stall; acquisition is merchant/pack-only. The "unlocks towers" core claim holds via merchants.
4. Visual: N/A pool availability; supporter coverage visuals come from the support runtime once placed, unchanged by the unlock.
5. Verdict: WEAK — merchant/pack-only in practice; stall is common-only.

### TW_SUP_N1
1. Claim: Attacker fed by two Support towers deals ×1.15 damage. Notable flag `v3_support_dual_bond`, params `dmg_mult 1.15`, no filter.
2. Wiring: Flag→flat with params (`faith_tree.gd:145-150`). Read at `game/scripts/support/support_runtime.gd:457-461` `damage_factor`: requires `ally.has(tid)`, `(ally[tid].src).size() >= 2`, `bm.has_entry("v3_support_dual_bond")` (no ctx — entry has no filter, matches), then `entry_params(...).get("dmg_mult", 1.15)`. `src[s.tid]=true` is set in `_apply_ally` (`support_runtime.gd:258`) for each Coverage-selected ally-mode target (`support_runtime.gd:215,223-225`). Called from combat deal path `game/scripts/combat.gd:966-967`.
3. Gameplay: `f = (1+amp)*(1+vul)*dual_mult` (`support_runtime.gd:464`) and early-return bypass at :462-463 means ×1.15 applies even with zero amp/vuln that hit — exactly "two supporters feeding ⇒ ×1.15". Minor semantic note: `src` counts selected ally targets whose branch 0 is always eligible (`support_runtime.gd:239-241`), so "fed" = coverage-selected by two distinct supporters, even if a given hit's tags match no amp branch. That is a fair reading of the claim. No cap clamps dual_mult (amp/vuln caps at :447,453 do not include it).
4. Visual: Damage numeric only; no VFX size/count promised. Added-share crediting (:467-471) attributes only amp/vuln shares, dual-only bonus is unattributed in ledger but damage is still dealt.
5. Verdict: OK

### TW_SUP_M4
1. Claim: Unlocks Crossing, Tracker, Weaver (`support_crossing/tracker/weaver`, all rare — `supporter_bodies_v1.json:63-83`).
2. Wiring: `faith_tree.gd:173-174` body_group; rare ∈ starting rarity_access (`unlocks_v1.json:20-25`) so `body_open` passes for pools `packs.gd:43`, `bazaar_v3.gd:933-936`, shelf filter `bodies.gd:78` then common-only selection `bodies.gd:89-105`.
3. Gameplay: Merchant/pack pools gain all three rare supporters after purchase (subject to new-run `supporters_v1` gate `bodies.gd:114-116`, `game.gd:344-345`). Castle stall (common-only shelf) never lists rare supporters. Claim batch "unlocks towers" holds for merchant/pack acquisition; stall implication does not.
4. Visual: N/A pool availability.
5. Verdict: WEAK — merchant/pack-only in practice; shelf is common-only.

### TW_SUP_M5
1. Claim: Unlocks Threshold, Sacrifice Monolith, Constellation — epic, epic, legendary (`supporter_bodies_v1.json:84-104`).
2. Wiring: `faith_tree.gd:173-174` adds all three ids to unlock bodies, but every pool filter passes `Bodies.rarity` into `body_open` (`unlocks.gd:221-224`: id ∈ bodies AND rarity ∈ rarity_access). `build_unlocks` starts from `starting()` (`faith_tree.gd:164-167`) whose rarity_access is common/uncommon/rare/epic only (`unlocks_v1.json:20-25`); no faith node grants `legendary` rarity (grep of `faith_tree_v1.json` for "legendary": no matches — opened via grep). So Threshold/Sacrifice pass, Constellation is filtered out everywhere (packs `packs.gd:43`, bazaar `bazaar_v3.gd:936,1289`, shelf `bodies.gd:78`).
3. Gameplay: In ./game: two of three unlocks work (merchant/pack pools; stall common-only so neither epic appears on shelf). Constellation: NO-EFFECT despite body id grant, because rarity gate never matches. Pending `pending/review_fixes.diff` fixes exactly this: in `scripts/meta/faith_tree.gd build_unlocks` it adds `u.grant("rarity_access", "legendary")` with comment "Body mechanics still gate the IDs, including the legendary bodies" (diff lines 1189-1190 of the diff as opened), plus a second grant site at diff line 1388. With that patch Constellation passes the filter (body id still gated per-node).
4. Visual: N/A pool availability.
5. Verdict: FIXED-PENDING — apply the pending legendary rarity grant; in ./game Constellation itself is NO-EFFECT.

### EVENT_ROOT
1. Claim: Can appear on maps: rune spring, mana crystal. Root mechanic, `unlock {"type":"map_element","value":["rune_spring","mana_crystal"]}`.
2. Wiring: Deferred by `build_unlocks` (`faith_tree.gd:178-179` pass) and read live via `open_list(account,"map_element")` (`faith_tree.gd:184-190`) at `game.gd:1416` in `v3_map_modifier`, placed into `"elements_open"` (:1427). Strip gen filters types by that list (`game/scripts/world/strip_gen.gd:1475-1484`); both types exist in config (`game/data/map_v3.json:106-121`). Effects: rune spring `game/scripts/v3_terrain.gd:52-54`, mana crystal `v3_terrain.gd:91-94`, reading placed `map.v3.elements` (:32-36).
3. Gameplay: When owned, open_types ∩ {spring, crystal} can be placed: per-map count 1–2 normal / 1 boss (`map_v3.json:100-103`), shuffled pool, at most one instance per type per map (`strip_gen.gd:1491-1524`). Effects once placed: towers within 2.0 tiles of a spring get ×1.2 rune power (`v3_terrain.gd:7-8,52-54`); kills within 2.5 tiles of a crystal pay ×1.5 kill mana (`v3_terrain.gd:9-10,91-94`). Matches "can appear" (not guaranteed every map — other unlocked element types compete in the same pool).
4. Visual: Props placed from element spec models (`strip_gen.gd:1454-1461`, models `map_v3.json:112,120`), so appearance matches the elements whose hitbox/effect cells are used by `v3_terrain`. No size mismatch: effect radius uses same placed cells.
5. Verdict: OK

### EV_K1
1. Claim: Start every run with +25 mana. Small, 1 rank, `{"stat":"v3_start_mana","kind":"flat","per_rank":25}`.
2. Wiring: Faith flat entry (25×1) via `faith_tree.gd:145`; read at `game/scripts/v3_artifacts.gd:170-173` `start_mana()`: base + `bm.flat("v3_start_mana")` (flat() sums matching flat entries, `build_mods.gd:111-118`, no filter). Applied in `on_run_start` `v3_artifacts.gd:238` `game.mana = start_mana(game)`, called for fresh run-v3 runs at `game.gd:426-427` (after `sync_build` at `game.gd:405`, so mods exist).
3. Gameplay: Fresh v3 run starts with exactly +25 mana over base. Loaded saves do not re-run `on_run_start` (restore branch `game.gd:423-427`), so no double-count on load; per-run start claim holds.
4. Visual: Wallet number only; no VFX.
5. Verdict: OK

### EV_K2
1. Claim: Castle starts every run with +1 HP (per rank, 2 ranks ⇒ max +2). `{"stat":"v3_castle_max_hp","kind":"flat","per_rank":1}`.
2. Wiring: Faith flat value = 1×rank (`faith_tree.gd:145`) → `v3_artifacts.gd:159-167` `castle_max_hp()`: run-v3 base (or seal override / Blood Oath) + `bm.flat("v3_castle_max_hp")`, `maxi(1, …)`. Applied at `v3_artifacts.gd:240-241` (max and current) on run start, and recomputed idempotently on seal apply `game.gd:1566`. Mods present via `sync_build` `game.gd:2148-2149` before run start.
3. Gameplay: Exactly +1 per owned rank to castle max (and starting current HP), every fresh v3 run; recomputation from base means seal/map transitions don't stack it repeatedly. Pending diff only *adds* event-ledger castle bonuses on top of this same function (diff lines 1813-1818) — EV_K2 itself already works in ./game and is unchanged by that.
4. Visual: Castle HP gauge/readout reflects `castle_max`/`castle_hp` fields set above; no separate VFX size argument.
5. Verdict: OK

REPORT COMPLETE
