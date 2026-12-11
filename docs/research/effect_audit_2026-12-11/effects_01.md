# Effects audit — chunk 01 (run v3 artifacts + kept artifacts L01–L04)

| id | verdict | one-line reason |
|---|---|---|
| V3S_FLAME_CHAIN | OK | Chain hops and body bounces call `on_chain_hit`, applying 1 burn stack via the normal status path. |
| V3S_WET_GROUND | FIXED-PENDING | Map-start hook runs before the new map is built and fields are then cleared; pending diff moves it after `rebuild_map`. |
| V3S_EARLY_MASTER | WEAK | First tower does upgrade, but the upgraded rune/body items leak back into inventory/armory at full G2. |
| V3S_THREE_OATH | OK | `tower_limit` set 3 is enforced on build/place paths; unfiltered damage `more` 0.8 gives ×1.8 through `mods_damage`. |
| V3S_CROWD | OK | Bazaar body price replaces growth with 1.08 per purchase; damage `more` −0.15 gives ×0.85. |
| V3S_ICE_HEART | WEAK | Threshold −2 works (floored); cold ×2 duration is computed into a `dur` the cold handler discards (cold ops have no `dur`, lifetime is hard-coded 4 s). |
| V3S_POISON_MASTER | OK | `dot_max_stacks` flat +4 with `status=poison` context and tick damage ×0.8 with `{dot,status}` context both match their callers. |
| V3S_STORM_SEED | OK | Rune chains get +3 hops and retention loss ×1.2; extra hops draw extra links. Body-mechanic bounces are not covered. |
| V3S_METEOR_CALLER | FIXED-PENDING | G2 meteor grant on maps 2+ is cleared with the old inventory by the pre-build hook timing; pending diff moves it after rebuild. Native meteor period ×0.8 itself works. |
| V3S_BLOOD_OATH | OK | Castle max forced to 12 over the base 20; unfiltered damage ×1.3. |
| V3S_TRADER | OK | Capacity base 1 +1, and first 3 resident adds price 0 and increment the persisted free-open counter. |
| V3S_CRYSTAL_HEART | WEAK | Strip-gen extra placement works normally, but its "applied" flag can be set without placing the extra, silently skipping the fallback. |
| V3S_HEIGHTS | WEAK | Extra plateaus and +2 range work on placed towers, but the build-preview ring (`body_range`) ignores the +2 and fallback cells are not drawn raised. |
| V3S_SUPPORT_RING | OK | Supporter price is 0 in both economy and bazaar; placement of a 3rd supporter is refused. |
| V3S_ASH_RITE | OK | Burn-attributed kills (incl. burn ticks via `source_effect`) grant exactly +2 mana with a float text. |
| V3S_DEEP_ROOT | OK | The single graft gate adds `graft_depth_bonus` 1 to the depth limit. |
| L01 | WEAK | Poison cap +2, threshold +1 and per-stack chill all wire through, but several stacks added by one hit collapse to one chill (cold contact dedup). |
| L02 | OK | Cold `per_hit` ×2 in `status_params`; fixed-stack transfers bypass it by construction. |
| L03 | WEAK | Groups of 3 at ×0.67/×0.85 and the 24-cap work for main units, but hive child beetles can overshoot the cap and helper/offspring beetles are unscaled. |
| L04 | WEAK | Shared-stack counting works for thresholds/ticks, but bleed *intensity* is not added on top of bleed stacks, and the tick cap double-adds the L01 poison bonus. |

### V3S_FLAME_CHAIN
1. Claim: Chain hits apply 1 burn stack (items/chunk_01.md:4). No strength/duration is promised.
2. Wiring: Hook `flame_chain` (game/data/artifacts_v3.json:619) → `V3Artifacts.on_chain_hit` game/scripts/v3_artifacts.gd:609-618, requiring ownership and a live target, applying a fire-grade burn op (`dps` from the fire grade table, `dur` 3.0, `max_stacks` 3) with `stacks=1`. Callers: rune chain hops game/scripts/combat_propagators.gd:206 (plus fork 222 and echo-arc 239), and body-mechanic bounces game/scripts/bodies.gd:292 (with body grade). The first (direct) target is not a chain hit and gets no burn — matches the claim's wording.
3. Gameplay: Each hop target gains exactly 1 burn stack through the normal `apply_status` path game/scripts/combat_statuses.gd:18, so caps, duration mods and the status skin all apply uniformly. No size mismatch.
4. Visual: No size/count argument is passed by the hook itself, but the burn is a real status record, so the status monitor skins every enemy with active statuses game/scripts/vfx/vfx_monitor.gd:78 and applies the skin at game/scripts/vfx/vfx_monitor.gd:367; chained targets also draw the chain link at game/scripts/combat_propagators.gd:191. No VFX-MISMATCH.
5. Verdict: OK.

### V3S_WET_GROUND
1. Claim: The first 8 road tiles are a permanent wet field (items/chunk_01.md:9; `tiles: 8` game/data/artifacts_v3.json:634).
2. Wiring: `on_map_start` game/scripts/v3_artifacts.gd:249-250 and `on_artifact_added` game/scripts/v3_artifacts.gd:264-265 → `apply_wet_ground` game/scripts/v3_artifacts.gd:279-318: samples each road curve, collects up to `tiles` unique cells per curve, then `cb.add_field` with `r=0.65`, `left/dur=1e9`, native wet op (`dur` 2.0, tick 0.5 s). Live timing bug: map transition calls `artifacts.on_new_map()` (which calls `on_map_start`, game/scripts/artifacts.gd:485-488) at game/scripts/game.gd:1364, *before* generation/rebuild at game/scripts/game.gd:1383; `_clear_run` then ends and clears all fields game/scripts/game.gd:3107-3113. The fields are added to the old map's curves/combat and discarded. Fresh run-start (game/scripts/game.gd:427) and mid-map acquisition work.
3. Gameplay: When it runs, wet is reapplied every 0.5 s to enemies inside r=0.65-tile fields with a 2 s wet duration — effectively permanent. Two lesser deviations: the 8-tile budget resets per road curve (game/scripts/v3_artifacts.gd:291-301), so multi-road v3 maps can get 8 per road; sampling steps 0.5 tile from s=0.25, so the covered set is the first ~8 tiles of each curve as intended.
4. Visual: Field creation calls `vfx.field_start(f)` game/scripts/combat_fields.gd:211, and `v3_wet_ground` gets the water field mode game/scripts/vfx.gd:1405-1406 — but the quad is a fixed `Vector2(1.9, 1.9)` plane game/scripts/vfx.gd:1411 regardless of the field's `r=0.65`, so the drawn patch (~0.95 tile) is smaller than the 1.3-tile-diameter hitbox. VFX-MISMATCH (minor, shared by all disk fields).
5. Verdict: FIXED-PENDING — pending/review_fixes.diff removes the `on_map_start` call from `artifacts.on_new_map` (diff:110) and calls it after `rebuild_map` in game.gd (diff:766) and after save restore (diff:1391); also make the tile budget global across curves and scale the field plane by `f.r`.

### V3S_EARLY_MASTER
1. Claim: Each map, the first tower starts with a G2 body and a G2 rune (items/chunk_01.md:14).
2. Wiring: `artifacts.tower_placed` records `early_master_tid` for the first placed tower game/scripts/artifacts.gd:467-473 (called from `place_tower` game/scripts/game.gd:2502). Body: `configure_body` consumes `consume_early_master_body` and forces grade 2 game/scripts/tower.gd:415-418. Rune: `set_rune` consumes `consume_early_master_rune` and sets `rune["grade"]=2` before compiling game/scripts/tower.gd:322-324. Both consumers live in game/scripts/v3_artifacts.gd:393-411 and only fire for that tid, once each.
3. Gameplay: Placement order is correct on both live paths (try_build game/scripts/game.gd:2452-2454, armory place game/scripts/game.gd:3536-3543 — `place_tower` precedes `configure_body`). The upgrade leaks, though: the rune dict is mutated in place (tower.gd:323) and socketing passes the inventory dict by reference game/scripts/rune_store.gd:231-234; unsocketing returns the same, now-G2, dict game/scripts/rune_store.gd:265. Likewise a later body swap returns the tower's current body grade as an armory item game/scripts/game.gd:3548. So the free G2 can be harvested and reused on any tower, every map.
4. Visual: Correct — the G2 body model is built for grade 2 game/scripts/tower.gd:434 and the rune model is created after the upgrade with the new grade game/scripts/tower.gd:330.
5. Verdict: WEAK — duplicate the rune dict before upgrading and record the pre-upgrade body grade for swap-back, so the bonus stays tower-local.

### V3S_THREE_OATH
1. Claim: At most 3 towers; each deals ×1.8 (items/chunk_01.md:19; `damage more 0.8`, no filter, game/data/artifacts_v3.json:668-671).
2. Wiring: Mods enter the run build via `sync_build` game/scripts/game.gd:2148-2151 (and re-sync on artifact change game/scripts/artifacts.gd:108). `tower_limit` set-entry: `mods.value("tower_limit", 99.0)` under the lowest-wins set rule game/scripts/meta/build_mods.gd:101-105, read in `tower_cap_reached` game/scripts/game.gd:2469-2471 with an empty context — the entry has no filter, so it matches. Damage: `mods_damage` game/scripts/combat.gd:262-266 → `BuildMods.op_ctx` game/scripts/meta/build_mods.gd:169-173; the unfiltered `more` 0.8 multiplies every Damage op (game/scripts/combat.gd:615) and DoT tick, then the damage cap [0.1, 5.0] (game/data/meta/progression_v1.json:149-152) does not bind at 1.8.
3. Gameplay: Cap is enforced on the legacy build path game/scripts/game.gd:2444 and on armory placement game/scripts/game.gd:3517 (`tower_cap_reached(false)`); merges/swaps don't add towers. ×1.8 is exact for tower damage delivered as Damage ops/DoT ticks (body basic attacks included, since they run rune events); direct `cb.deal` side-effects from other artifacts bypass `mods_damage`, as with all damage mods — acceptable reading of "each deals".
4. Visual: No size/count effect; the cap rejection notifies `msg_tower_cap` with the number game/scripts/game.gd:2474.
5. Verdict: OK.

### V3S_CROWD
1. Claim: Tower prices grow ×1.08; towers deal ×0.85 (items/chunk_01.md:24; `growth: 1.08` game/data/artifacts_v3.json:687, damage `more` −0.15).
2. Wiring: Price: bazaar body pricing replaces the growth factor when owned — `growth = entry("V3S_CROWD").params.growth`, base × growth^tower_buys game/scripts/bazaar_v3.gd:871-874. This is the price charged in run v3 (castle catalogue and armory charge both read `_price`, game/scripts/bazaar_v3.gd:725-727; merchant body lines too, game/scripts/bazaar_v3.gd:859). Damage: unfiltered `more` −0.15 through `mods_damage` game/scripts/combat.gd:262-266.
3. Gameplay: Per map the purchase counter resets game/scripts/game.gd:1359 and bazaar_v3.gd:1052, so growth is 1.08^n within a map as claimed. The legacy `try_build`/economy path (game/scripts/economy.gd:158-167) does not apply the 1.08 — but in run v3 towers are bought as body items through the bazaar, so the live path is covered. Damage ×0.85 exact (cap [0.1, 5] not binding).
4. Visual: No size effect; prices shown are the charged prices (same `_price` call).
5. Verdict: OK.

### V3S_ICE_HEART
1. Claim: Freeze threshold −2; cold lasts twice as long (items/chunk_01.md:29; entries game/data/artifacts_v3.json:710-721).
2. Wiring: `threshold_reduce` flat 2, no filter → `mods_threshold` game/scripts/combat.gd:335-344, called for cold at game/scripts/combat.gd:309 with context `{status:"cold", element, rune}` — matches (empty filter). `status_duration` `more` 1.0 with filter `{status:"cold"}` → multiplied into `q.dur` in `mods_status_params` game/scripts/combat.gd:285-291 with context `{status: s, …}` game/scripts/combat.gd:278-279 — the context matches, but the cold handler then discards `p.dur`: cold records are created/refreshed with a hard-coded `effects.duration(4.0)` game/scripts/combat_statuses.gd:121-124, and authored cold ops carry no `dur` at all (game/data/rune_mechanics_v1.json:1174-1183). Freeze duration likewise comes from `p.freeze` via `effects.duration` (R02 only) game/scripts/combat_statuses.gd:511, never from `status_duration`. The duration cap [0.5, 2.5] (game/data/meta/progression_v1.json:141-144) would have allowed ×2.
3. Gameplay: Threshold: −2 subject to the universal floor `maxi(2, per_hit+1)` game/scripts/combat.gd:342, so it is a full −2 except when the threshold is already near the floor. Cold duration: no effect whatsoever — stacks still expire after the same 4 s (subject only to R02), and freeze length is unchanged.
4. Visual: Freeze VFX receives the unchanged duration game/scripts/combat_statuses.gd:527 (`vfx.freeze(e, dur)`), consistent with the (missing) gameplay change; cold stack badges show the real stack count. The promised "twice as long" is invisible because it does not happen.
5. Verdict: WEAK — apply the cold `status_duration` factor to the cold record lifetime (`cur.left = duration(4.0) * factor`) or to `p.freeze` in `freeze()`.

### V3S_POISON_MASTER
1. Claim: Poison +4 stacks; poison ticks ×0.8 (items/chunk_01.md:34; filters game/data/artifacts_v3.json:740-751).
2. Wiring: Stacks: `flat("dot_max_stacks", c)` in `mods_status_params` game/scripts/combat.gd:283 with `c.status = s` ("poison") and poison ∈ DOTS (game/scripts/combat_statuses.gd:13) → becomes `extra_max_stacks`, summed in `dot_max_stacks` game/scripts/combat_statuses.gd:382-383; reapplication to an existing record raises `max_st` game/scripts/combat_statuses.gd:333-334. Damage: filter `{dot:true, status:"poison"}` vs `op_ctx` game/scripts/meta/build_mods.gd:171-172 — tick calls pass `dot=true` and the poison op's `status` (game/scripts/combat_statuses.gd:723, op is the stored status op whose params carry `status:"poison"`), so it matches; the direct poison hit (`dot=false`, status "") is intentionally not reduced.
3. Gameplay: Exactly +4 cap and ×0.8 per poison tick (more −0.2 → factor 0.8; damage cap [0.1, 5] not binding). Cap grows even for a record created before acquiring the artifact, on next application.
4. Visual: No size effect; poison stack badges reflect the real (higher) stack count via the status monitor game/scripts/vfx/vfx_monitor.gd:78.
5. Verdict: OK.

### V3S_STORM_SEED
1. Claim: Electric +3 bounces; bounce power loss ×1.2 (items/chunk_01.md:39).
2. Wiring: `chain_bounces` flat 3 (no filter) read in `SpecCombat.chain_mods` game/scripts/meta/spec_combat.gd:243 (`bm.flat("chain_bounces")`, empty context matches) → hops added game/scripts/combat_propagators.gd:137-138, only when the chain op has hops and is not a reaction (tower −1 suppresses build mods game/scripts/combat_propagators.gd:133). Power loss: hook code game/scripts/combat_propagators.gd:146-147: `base = maxf(0.05, 1.0 - (1.0-base)*1.2)`, applied to every ChainTransfer family (no element filter), then hop power `pow(base, k)` game/scripts/combat_propagators.gd:184.
3. Gameplay: Rune electric chains gain exactly +3 hops (subject to available targets), and per-hop retention drops from `base` to `1−1.2·(1−base)` — i.e. the loss portion is multiplied by 1.2, as claimed. Two scope notes: light/other chain families also get both effects (broader than "Electric"), and the bounce *body mechanic* (game/scripts/bodies.gd:282) reads `body_targets`, not `chain_bounces`, so body bounces gain nothing.
4. Visual: Each hop draws a link game/scripts/combat_propagators.gd:191, so the +3 hops are visible as extra arcs; power loss has no visual counterpart (not required).
5. Verdict: OK.

### V3S_METEOR_CALLER
1. Claim: Each map starts with a G2 meteor rune; meteors fall every ×0.8 time (items/chunk_01.md:44; `attack_speed more 0.25`, filter `{rune:"meteor"}`, game/data/artifacts_v3.json:789-794).
2. Wiring: Grant: `grant_meteor_caller` puts `{rune:"meteor", grade:2}` in inventory once per map game/scripts/v3_artifacts.gd:322-328, called from `on_map_start` game/scripts/v3_artifacts.gd:251-252. Timing is broken the same way as Wet Ground: on map transition the hook runs pre-generation (game/scripts/game.gd:1364, 1383), the rune is put into the old inventory, then `_clear_run` wipes inventory game/scripts/game.gd:3114-3115 while `meteor_caller_given` stays true — maps 2+ never receive it. Speed: `tower.attack_speed()` multiplies `_mod("attack_speed")` game/scripts/tower.gd:457-459, whose context carries `rune` = the socketed rune id game/scripts/tower.gd:488 — matches the filter. Native meteor period divides by it game/scripts/tower.gd:674, and legion meteor timers game/scripts/tower.gd:1133.
3. Gameplay: Where the rune is granted (map 1, mid-map acquisition), it works: period ×1/1.25 = ×0.8 exactly (attack_speed cap [0.3, 3] not binding). Grafted meteor minis are not sped up — their fall delay is scheduled raw game/scripts/minis.gd:125-126 — but the native meteor rune, which is what the grant gives, is.
4. Visual: Native meteors call `vfx.meteor(lead, P.delay)` game/scripts/tower.gd:832 per fall; falling more often is visible as a higher meteor frequency, with unchanged per-meteor size (correct — only the period changes).
5. Verdict: FIXED-PENDING — same pending-diff move of `on_map_start` after `rebuild_map` (diff:766) restores the per-map grant; optionally also divide grafted meteor delay by the meteor attack-speed factor.

### V3S_BLOOD_OATH
1. Claim: Castle 12 HP; all damage ×1.3 (items/chunk_01.md:49; `castle_hp: 12` game/data/artifacts_v3.json:811, damage `more` 0.3 unfiltered).
2. Wiring: HP: `castle_max_hp` overrides the run-v3 base (20, game/data/run_v3.json:55) with the param 12 when owned game/scripts/v3_artifacts.gd:163-164 (plus any faithful flat bonus, game/scripts/v3_artifacts.gd:166-167), applied at run start game/scripts/v3_artifacts.gd:240-241 and on mid-map acquisition (clamped to the new max) game/scripts/v3_artifacts.gd:272-275. Damage: unfiltered `more` 0.3 via `mods_damage` game/scripts/combat.gd:262-266.
3. Gameplay: Max HP is exactly 12 (seal `castle_hp` override is superseded by the artifact branch). Damage ×1.3 on all Damage-op delivery and DoT ticks; cap [0.1, 5] not binding.
4. Visual: No size effect; castle HP reads from `castle_max` (set from this function), so the HUD/medallion agree.
5. Verdict: OK.

### V3S_TRADER
1. Claim: +1 merchant can live in the castle; adding the first 3 merchants is free (items/chunk_01.md:54).
2. Wiring: Capacity: base `resident_capacity` 1 (game/data/merchants_v4.json:38) + 1 when owned game/scripts/bazaar_v3.gd:691-700; enforced in `add_to_stall` (refuses without a free resident slot or replacement) game/scripts/bazaar_v3.gd:764-765. Free opens: `trader_free_opens` 3 (game/data/merchants_v4.json:40); `_resident_price` returns 0 while owned and `_free_opens_used < 3` game/scripts/bazaar_v3.gd:898-901; a successful add at price 0 increments the counter game/scripts/bazaar_v3.gd:772-773, persisted in the bazaar blob game/scripts/bazaar_v3.gd:1169 and restored game/scripts/bazaar_v3.gd:1178.
3. Gameplay: Exactly +1 resident slot and the first 3 resident adds cost 0 stones (replacements also consume a free open, since price is computed before the swap — a minor reading difference, still "adding"). Counter survives map transitions via the carried blob and only runs out after 3 paid-price-0 adds.
4. Visual: No VFX effect; the merchant price shown is `_resident_price`, i.e. 0 during the free opens.
5. Verdict: OK.

### V3S_CRYSTAL_HEART
1. Claim: One extra mana crystal on every map (items/chunk_01.md:59).
2. Wiring: Two mechanisms. Primary: `patch_map_modifier` adds `extra_mana_crystals +1` game/scripts/v3_artifacts.gd:227-228, injected into the strip-gen request game/scripts/game.gd:1422-1430; strip-gen places that many extra `mana_crystal` elements game/scripts/world/strip_gen.gd:1526-1539. Fallback: `ensure_extra_crystal` appends an element if the generator reported none applied game/scripts/v3_artifacts.gd:332-341. Effect: kills near a crystal cell multiply mana ×1.5 within 2.5 tiles game/scripts/v3_terrain.gd:91-94, read in `on_enemy_killed` game/scripts/game.gd:2179.
3. Gameplay: The primary path delivers the extra crystal (and removes its cell from buildable, strip_gen.gd:1537-1538). Defect in the accounting: strip-gen sets `extra_mana_crystals_applied` to the *wanted* count whenever *any* mana_crystal element exists game/scripts/world/strip_gen.gd:380 — if the extra placement loop finds no cells (break at strip_gen.gd:1532-1533) but a base crystal was placed, the flag still reads 1 and the fallback is skipped, silently losing the bonus. The post-build fallback also appends to `map.v3.elements` without unbuilding the cell or placing a prop, so it would be an invisible, buildable-on crystal.
4. Visual: Generator-placed crystals get props via `_place_element_props` game/scripts/world/strip_gen.gd:1454-1461; the fallback crystal (above) gets none. Normally matched.
5. Verdict: WEAK — set `extra_mana_crystals_applied` to the number actually appended in the extra loop, so the fallback fires when placement fails.

### V3S_HEIGHTS
1. Claim: +2 high-ground cells per map; +2 range on high ground (items/chunk_01.md:64).
2. Wiring: Cells: `patch_map_modifier` adds `extra_high_cells +2` game/scripts/v3_artifacts.gd:229-230; strip-gen raises that many plateau cells and records them in `terrain.high` game/scripts/world/strip_gen.gd:189-206 and 341-347, with an `ensure_extra_high_cells` fallback game/scripts/v3_artifacts.gd:363-389. Range: `V3Terrain.range_add` adds flat 2.0 when owned and the tower stands on high ground (cell level > 0 or `on_high`) game/scripts/v3_terrain.gd:67-76, added in `range_tiles()` game/scripts/tower.gd:295. `on_high` accepts the fallback's grouped array game/scripts/v3_terrain.gd:60-63.
3. Gameplay: Placed towers get exactly +2 range on any high ground, and targeting uses the same `range_tiles()` (game/scripts/tower.gd:550). Mismatches: (a) the build-preview ring uses `body_range`, which for v2 bodies returns only `tower_range(cell_level)` game/scripts/game.gd:2356-2357 — the preview at game/scripts/game.gd:2677 under-shows the placed range by 2; (b) fallback-added cells have no raised tile/visual plateau (only the strip path raises tiles, strip_gen.gd:218), though the range bonus still applies via `on_high`.
4. Visual: Placed-tower ring and coverage use `range_tiles()` game/scripts/game.gd:2694 and 2708 — correct. Build preview ring (above) is a VFX-MISMATCH by −2 tiles; fallback cells are visually flat.
5. Verdict: WEAK — include `V3Terrain.range_add` (and mods range) in `body_range` for v2 bodies so the preview matches the placed ring.

### V3S_SUPPORT_RING
1. Claim: Support bodies cost no stones; at most 2 supports (items/chunk_01.md:69).
2. Wiring: Price 0 in both systems: economy `tower_cost` returns 0 for supporter role when owned game/scripts/economy.gd:159-160, and bazaar `_price("body", …)` returns 0 for a supporter body game/scripts/bazaar_v3.gd:868-869 (castle charges go through this, game/scripts/bazaar_v3.gd:725-727). Cap: `support_cap_reached` counts placed supporter towers and blocks at ≥2 game/scripts/v3_artifacts.gd:188-200, checked in `_v2_body_action` game/scripts/game.gd:3515, which gates both preview and `use_tower_body` placement/merge/swap.
3. Gameplay: Supporter bodies are free to buy/place (refund also computes from the 0 rebuild cost, economy.gd:172-174, so no refund exploit). A third supporter cannot be placed, merged or swapped in; swapping/merging the body of an already-placed supporter is exempt (v3_artifacts.gd:194-195), which is correct since the count does not change.
4. Visual: No size effect expected.
5. Verdict: OK.

### V3S_ASH_RITE
1. Claim: Enemies killed by burn give +2 mana (items/chunk_01.md:74; `mana: 2` game/data/artifacts_v3.json:886).
2. Wiring: Called on every death from the kill path game/scripts/combat.gd:1228 → `on_ash_rite_kill` game/scripts/v3_artifacts.gd:505-518: requires ownership, a live burn record, and attribution — `_attributed` (same `source_effect` key or event status uid, game/scripts/combat.gd:1810-1813) or a `burn|` source effect. Burn ticks set `source_effect`/hit ids on their root ctx game/scripts/combat_statuses.gd:682-684, so tick kills attribute correctly. Pays `add_mana(2.0, …, "v3_ash_rite")` game/scripts/v3_artifacts.gd:516-517.
3. Gameplay: Exactly +2 mana per burn-attributed kill, and nothing for kills while merely burning (physical/team kills correctly excluded by the attribution check).
4. Visual: `add_mana` with a non-"kill" reason emits a "+2" float text game/scripts/game.gd:2194-2195 — the player sees the payout.
5. Verdict: OK.

### V3S_DEEP_ROOT
1. Claim: Graft depth goes 1 above your cap this run (items/chunk_01.md:79).
2. Wiring: `graft_depth_bonus` returns 1 when owned game/scripts/v3_artifacts.gd:183-184. The only depth gate is `game.graft_check`: `node_depth(donor) > graft_depth_limit() + bonus` refuses game/scripts/game.gd:3394-3395 (`node_depth` game/scripts/rune_lib.gd:375-382; limit from unlocks game/scripts/unlocks.gd:270-271). `rune_store.add_pending` enforces via `graft_check` game/scripts/rune_store.gd:514-517; no other depth check exists in the craft path.
3. Gameplay: A donor one layer deeper than the cap is accepted exactly when owned; existing deeper runes were already usable, so the gate is the whole effect and it is +1 as claimed. Minor: the graft result cache key (game/scripts/game.gd:3399) excludes the bonus, but depth failures return before caching (game/scripts/game.gd:3394-3395), so acquiring the artifact re-evaluates correctly; only discarding it mid-staging could leave a stale pass.
4. Visual: None expected.
5. Verdict: OK.

### L01
1. Claim: Every new Poison stack also adds 1 Cold; base cold threshold 4, Freeze 1.0 s; poison holds +2 stacks; all Freeze thresholds +1 (items/chunk_01.md:84; params game/data/artifacts_v1.json:342-346; v3 keep entry has no param override, game/data/artifacts_v3.json:5-8).
2. Wiring: (a) Poison cap: `status_params` adds `poison_cap_bonus` to `max_stacks` game/scripts/artifact_effects.gd:63, flowing through `mods_status_params` into `dot_max_stacks` game/scripts/combat_statuses.gd:382-383. (b) Threshold: cold `threshold += freeze_threshold_bonus` game/scripts/artifact_effects.gd:62, used at game/scripts/combat_statuses.gd:125-126 (the chill op's own threshold is therefore effectively 4+1=5, consistent with "base 4, all thresholds +1"). (c) Chill per stack: `applied()` computes newly added stacks vs the pre-application count and calls `apply_status` with a cold op (`per_hit` 1, threshold 4, `freeze` 1.0) once per added stack game/scripts/artifact_effects.gd:93-102, invoked at the end of every `apply_status` game/scripts/combat_statuses.gd:166. Freeze duration then goes through `freeze()` (R02/control scaling) game/scripts/combat_statuses.gd:511-515.
3. Gameplay: Cap +2 and threshold +1 apply exactly (cap even grows on a pre-existing record, combat_statuses.gd:333-334). Defect: when one application adds >1 poison stacks, the loop reuses the same ctx/hit uid and the same chill op key, so the cold contact dedup game/scripts/combat_statuses.gd:33-35 (receipts game/scripts/combat_statuses.gd:195-204) admits only the first chill — "every new stack" under-delivers for multi-stack poison applications (normal 1-stack hits are unaffected).
4. Visual: Freeze VFX receives the real (post-scaling) duration game/scripts/combat_statuses.gd:527, and cold stacks show via the status monitor; no size mismatch beyond the dedup shortfall.
5. Verdict: WEAK — give each loop iteration a fresh hit uid in ctx (or pass `stacks=added` in one cold application) so multi-stack poison adds that many cold.

### L02
1. Claim: Cold effects add ×2 stacks, except fixed-stack transfers (items/chunk_01.md:90; `chill_cold_mult: 2` game/data/artifacts_v1.json:362).
2. Wiring: `status_params` sets cold `per_hit = artifact_stacks or per_hit × chill_cold_mult` game/scripts/artifact_effects.gd:60-61, applied to every cold `apply_status` via game/scripts/combat_statuses.gd:23; stacks are added from `p.per_hit` game/scripts/combat_statuses.gd:123. Transfers bypass `status_params`: death contagion copies the record directly game/scripts/combat_statuses.gd:800-838, and the artifact mirage transfer stamps explicit `artifact_stacks` game/scripts/artifact_effects.gd:272, which line 61 honors unmultiplied — matching the stated exception.
3. Gameplay: Every ordinary cold application adds 2× stacks (threshold reached proportionally sooner); fixed-count transfers keep their count. Note the interaction: L01's chill (per_hit 1) is also doubled when both are owned — consistent with the claim as written.
4. Visual: Cold stack count shown by the status monitor reflects the doubled stacks; freeze VFX unchanged.
5. Verdict: OK.

### L03
1. Claim: Summons (native and grafted) come in groups of 3, each ×0.85 size and ×0.67 damage; the group appears only if all 3 fit the tower's 24-unit cap (items/chunk_01.md:96; params game/data/artifacts_v1.json:377-380).
2. Wiring: Grouping: `minis.spawn` loops `effects.summon_units()` game/scripts/minis.gd:58-61 (3 when owned, else fallback 1, game/scripts/artifact_effects.gd:280-281); native summons are routed through the same mini runtime by `_legion_step` game/scripts/tower.gd:1116-1131, gated by `can_spawn` game/scripts/tower.gd:1124. Quota: `can_spawn` = active + 3 ≤ 24 game/scripts/minis.gd:50-52, active counting pending meteors, each unit and its children game/scripts/minis.gd:40-47. Damage: `source_power *= summon_damage()` (0.67) game/scripts/minis.gd:109-110. Scale: `visual_scale` 0.85 (native-legion corrected by 1/SCALE) game/scripts/minis.gd:111.
3. Gameplay: Main units (golem/volcano/hive bodies, meteors) match the claim. Deviations: (a) a hive group also spawns its beetle children game/scripts/minis.gd:153-157, so "active + 3 ≤ 24" can admit 1 hive + N beetles and overshoot 24; reproduction beetles are added with no quota check at all game/scripts/minis.gd:366-370. (b) Hive-helper summons (`spawn_helper`) are neither grouped nor damage/scale adjusted game/scripts/minis.gd:167-179.
4. Visual: Main bodies pass the scaled value to the VFX: `_node` → `vfx.summon(rel, at, sc)` game/scripts/minis.gd:63-67 with `sc` including `visual_scale` game/scripts/minis.gd:138 and 142 — matched. But extra/offspring beetles are spawned at unscaled `0.8 * SCALE` game/scripts/minis.gd:186 (and helpers at `0.7 * SCALE`, minis.gd:178) while their damage inherits the scaled hive power — a partial VFX-MISMATCH for children.
5. Verdict: WEAK — count a hive's full beetle brood in the admission check (and gate reproduction), and pass `visual_scale` through `_add_beetle`/`spawn_helper`.

### L04
1. Claim: Burn/Poison/Cold/Charge/Bleed count the target's other active stacks (and Bleed intensity) for damage/threshold checks; an effect still needs ≥1 own stack and keeps its own cap (items/chunk_01.md:102).
2. Wiring: `effective(e, actual, cap)` returns the shared total when owned and `actual > 0`, capped if `cap > 0` game/scripts/artifact_effects.gd:74-77; `shared_total` sums `real(v)` over all status records game/scripts/artifact_effects.gd:69-72, where `real` uses `stacks` if present else `int` game/scripts/artifact_effects.gd:66-67. Call sites: cold freeze check game/scripts/combat_statuses.gd:126, charge discharge game/scripts/combat_statuses.gd:144, DoT threshold game/scripts/combat_statuses.gd:314 and 375, bleed intensify game/scripts/combat_statuses.gd:470, DoT tick damage game/scripts/combat_statuses.gd:717-718, bleed per-tile game/scripts/combat.gd:1481.
3. Gameplay: Shared counting works at all listed checks, and the `actual <= 0` guard preserves "needs its own stack". Two deviations: (a) bleed records carry both `stacks` and `int` (game/scripts/combat_statuses.gd:292-294), so `real()` returns stacks and *intensity is never added on top* — at the intensify check (combat_statuses.gd:470) the total can be less than intensity + other stacks as claimed. (b) The tick cap adds the L01 poison bonus on top of the record's stored `max_st` (which already includes it via `status_params`), game/scripts/combat_statuses.gd:713-717 — with L01+L04 the effective cap is base+4 while the record cap is base+2, breaking "still uses its own cap" in that combination.
4. Visual: No size/count VFX of its own; tick/status visuals use the real stack counts, so shared-count damage ticks look normal.
5. Verdict: WEAK — make `real()` sum bleed `stacks + int − 1` (or store intensity separately) and drop the extra L01 bonus at combat_statuses.gd:717 when the record already carries it.

REPORT COMPLETE
