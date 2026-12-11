| id | verdict | reason |
|---|---|---|
| V3S_FLAME_CHAIN | CONFIRMED-OK | Chain hops call `on_chain_hit`, which applies exactly 1 burn stack (capped by the burn record cap, as for native burn). |
| V3S_THREE_OATH | CONFIRMED-OK | `tower_limit` set 3 is enforced on the v2-body placement path; `damage` more 0.8 reaches direct and tick damage via `mods_damage`. |
| V3S_CROWD | CONFIRMED-OK | Bazaar body price replaces the growth exponent with 1.08; the −0.15 damage mod reaches `mods_damage`. |
| V3S_POISON_MASTER | CONFIRMED-OK | `dot_max_stacks` filter `{status:poison}` matches the status context; poison-tick damage filter `{dot:true,status:poison}` matches the tick `op_ctx`. |
| V3S_STORM_SEED | CONFIRMED-OK | `chain_bounces` flat +3 reaches the ChainTransfer loop (only electric defines ChainTransfer); power-loss ×1.2 is applied to the hop base. |
| V3S_BLOOD_OATH | CONFIRMED-OK | Castle max is set (not added) to the param 12; `damage` more 0.3 reaches `mods_damage`. |
| V3S_TRADER | CONFIRMED-OK | Bazaar capacity +1 and first-3-free resident opens (counter persisted in the bazaar blob). |
| V3S_SUPPORT_RING | CONFIRMED-OK | Supporter bodies price 0 in bazaar and economy paths; placement of a third supporter is refused. |
| V3S_ASH_RITE | CONFIRMED-OK | Burn-kill attribution (tick `source_effect` / event statuses) pays +2 mana with a float-text VFX. |
| V3S_DEEP_ROOT | CONFIRMED-OK | `graft_check` allows donor depth up to limit+1; the check is also run inside `add_pending` via `graft_check`. |
| L02 | CONFIRMED-OK | `status_params` multiplies cold `per_hit` by `chill_cold_mult` (2), preserving fixed `artifact_stacks` transfers. |
| N25 | CONFIRMED-OK | Qualifying-family count (grade ≥ max(2, root−1)) × 0.08 capped at 0.40 is applied centrally in `deal()`. |
| XUE10 | CONFIRMED-OK | Registry params hops_add 2 / decay_after_2 0.15 reach `chain_mods`; decay compounds as 0.85^(k−2) per hop, with a `vfx.link` per hop. |
| XUF10 | CONFIRMED-OK | First-direct-fire ×0.8 opener and burn-kill ash field (r 1.0, 2 s, dps_frac 0.4) both implemented; ash field reaches `field_start` VFX. |
| XUP10 | CONFIRMED-OK | Full stacks copied to 2 nearest (1.5 tiles), copies flagged `no_spread`, poison ticks ×0.8; link VFX per copy. |
| XUT04 | PROBLEM (WEAK) | Segment intervals are cached per tower+route and never invalidated when `range_tiles()` changes (support range, range mods, events), so marks/bonus can use stale segments. |
| XUT15 | PROBLEM (WEAK) | ×1.08 reaches attacker rune power via `power_mult()`, but a supporter tower's support potency ignores `SpecTowers.power()` entirely. |
| XUT23 | PROBLEM (WEAK) | Same supporter gap: ×1.15/×0.9 spacing power never reaches support potency for supporter towers. |
| V3_FAST_TICK | CONFIRMED-OK | `dot_tick_rate` more 0.5 divides the tick interval (and bleed move-tick accumulation); tick VFX fires per tick. Note: per-tick damage is unchanged, so total DoT DPS also rises ×1.5. |
| V3_DEEP_WOUND | CONFIRMED-OK | `extra_max_stacks` +2 is added for every DoT status (`DOTS`) and summed in `dot_max_stacks`. |
| V3_POISON_TRAIL | CONFIRMED-OK | Poisoned enemies drop a 0.6-radius, 2 s poison strip whose radius drives both the tick area and the ribbon width. |
| V3_BLOOD_MOON | PROBLEM (WEAK) | Per-tile bleed damage is ×1.25, but the bleed-native rupture burst bypasses `mods_damage` in both rupture paths. |
| V3_BRITTLE_ICE | CONFIRMED-OK | First direct Damage op on a frozen enemy ×2, then `frozen_until` cleared (thaw); frozen VFX/movement react to `frozen_until`. |
| V3_BLIND_AIM | CONFIRMED-OK | Direct-hit scope (the `hit_mult` family is direct-hit by design): blinded targets ×1.25 on Damage ops. DoT ticks are out of scope for this family. |
| V3_GROUNDING | CONFIRMED-OK | Electric Damage ops on wet targets ×1.5 in `hit_mult`, stacking with the base wet-conducts interaction in `deal()`. |

### V3S_FLAME_CHAIN
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:617-628` (hook `flame_chain`). Read at `game/scripts/v3_artifacts.gd:620-630`: builds a burn op (fire grade dps, dur 3.0, max_stacks 3) and `apply_status(..., 1)`. Call sites are the chain loop `game/scripts/combat_propagators.gd:212` (and fork/echo hops at `:228`, `:245`), plus body-bounce hops `game/scripts/bodies.gd:292`; the chain `vfx.link` at `game/scripts/combat_propagators.gd:197` precedes it, and the burn status is shown by the status monitor. Burn stacking/cap goes through `game/scripts/combat_statuses.gd:48-49` and `:391-392`.
- Fix: None required.

### V3S_THREE_OATH
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:659-681`. Mods enter the live v3 build at `game/scripts/game.gd:2177-2180` (`sync_build`) and on artifact add at `game/scripts/artifacts.gd:108`. Limit: `game/scripts/game.gd:2510-2516` reads `tower_limit` (set wins, `game/scripts/meta/build_mods.gd:101-105`); enforced for v2 bodies at `game/scripts/game.gd:3563-3566` and in `try_build` at `:2485`. Damage: `game/scripts/combat.gd:262-264` (`mods_damage`, no filter) used for Damage ops (`:619`) and DoT ticks (`game/scripts/combat_statuses.gd:734`). Caveat: the blood rupture burst bypasses `mods_damage` (see V3_BLOOD_MOON); all hit/tick paths are scaled.
- Fix: None required for the claim; optionally route rupture through `mods_damage` for uniformity.

### V3S_CROWD
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:683-704` (params.growth 1.08; damage −0.15). Price path (live v3): `game/scripts/bazaar_v3.gd:874-877` replaces the run growth exponent (base 1.18 in `game/data/run_v3.json:295-298`) with 1.08, so successive body prices use `pow(1.08, tower_buys)`; the castle price charged is this bazaar price (`game/scripts/game.gd:2423-2427`, `:2447-2453`). Damage −0.15 has no filter and reaches `mods_damage` (`game/scripts/combat.gd:262-264`). The legacy `economy.tower_cost`/`try_build` path does not read this growth, but it has no live v3 UI caller (UNVERIFIED beyond the bazaar/armory path traced here).
- Fix: None required. Optionally mirror the growth into `economy.tower_cost` so bots/tools using `try_build` in a v3 run quote the same curve.

### V3S_POISON_MASTER
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:733-762`. Stacks: `game/scripts/combat.gd:285-287` adds `extra_max_stacks` for DoT statuses with context `{status:…}` (`:282-283`), and the filter `{status:poison}` matches there; summed at `game/scripts/combat_statuses.gd:391-392`. Tick damage: `game/scripts/combat.gd:262-264` with `game/scripts/meta/build_mods.gd:169-173` (`dot:true` ⇒ `status` from the op, poison for poison ticks); applied per tick at `game/scripts/combat_statuses.gd:734-736`. Direct poison-application hits are correctly not reduced (filter requires `dot:true`).
- Fix: None required.

### V3S_STORM_SEED
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:764-782`. Bounces: `game/scripts/meta/spec_combat.gd:248` (`bm.flat("chain_bounces")`, no filter) added to hops at `game/scripts/combat_propagators.gd:143-144`. Power loss: `game/scripts/combat_propagators.gd:152-153` sets `base = 1 − (1−base)×1.2` (floored at 0.05) before `pow(base, k)` at `:190`. Only electric defines ChainTransfer ops (`game/data/rune_mechanics_v1.json:1481-1485`), so the unfiltered code path is electric in practice. Each extra hop emits `vfx.link` (`game/scripts/combat_propagators.gd:197`), so the count change is visible.
- Fix: None required. Optional: add an explicit electric filter for clarity.

### V3S_BLOOD_OATH
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:807-828` (params.castle_hp 12; damage +0.3). Castle: `game/scripts/v3_artifacts.gd:159-164` sets base to 12 when owned (seal override applied before, then replaced); applied at run start (`:240-247`), on mid-run acquisition (`:277-280`), and via `_sync_castle` (`game/scripts/artifacts.gd:306-310`). Damage reaches `mods_damage` (`game/scripts/combat.gd:262-264`). Other castle bonuses (e.g. S04) add on top by design; alone the max is 12.
- Fix: None required.

### V3S_TRADER
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:830-842`. Capacity: `game/scripts/bazaar_v3.gd:693-702` adds +1 resident when owned (base `resident_capacity` 1 and `trader_free_opens` 3 in `game/data/merchants_v4.json:38-40`). Free opens: `_resident_price` returns 0 while `_free_opens_used < 3` (`game/scripts/bazaar_v3.gd:902-905`, `:705-706`), and `add_to_stall` increments the counter only on a 0-price add (`:774-776`); the counter is serialized (`:1181-1196`). Gated to live v3 by `_is_active()` (`:515-516`).
- Fix: None required.

### V3S_SUPPORT_RING
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:869-880`. Free cost: bazaar body price returns 0 for supporters (`game/scripts/bazaar_v3.gd:870-871`) and `economy.tower_cost` returns 0 for the supporter role (`game/scripts/economy.gd:159-160`); the charged castle price is the bazaar one (`game/scripts/game.gd:2423-2427`). Cap: `game/scripts/v3_artifacts.gd:193-205` counts placed supporters (targetting an existing supporter tower is exempt, so swaps/merges onto a supporter do not raise the count), enforced in `_v2_body_action` (`game/scripts/game.gd:3563-3566`).
- Fix: None required.

### V3S_ASH_RITE
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:882-896` (mana 2). Hook `game/scripts/v3_artifacts.gd:512-526` pays when a live burn record is attributed to the killing context (`game/scripts/combat.gd:1813-1816`) or the tick's `source_effect` is a burn key (set at `game/scripts/combat_statuses.gd:695`). Called on every death at `game/scripts/combat.gd:1233`. Payout `add_mana(2, …, "v3_ash_rite")` produces the `+2` float text via `game/scripts/game.gd:2226-2227`.
- Fix: None required.

### V3S_DEEP_ROOT
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:898-910`. Bonus: `game/scripts/v3_artifacts.gd:187-189` returns 1 when owned. Enforced at `game/scripts/game.gd:3439-3440`: a graft is refused when `node_depth(donor) > graft_depth_limit() + bonus`, with depth defined at `game/scripts/rune_lib.gd:375-382`; `craft_add` routes through `add_pending` → `graft_check` (`game/scripts/game.gd:3452-3455`).
- Fix: None required.

### L02
- Verdict: CONFIRMED-OK
- Evidence: v1 params `chill_cold_mult` 2 at `game/data/artifacts_v1.json:356-370`; v3 keep entry has empty params (`game/data/artifacts_v3.json:9-12`), so `param_override` is null and the v1 value is used (`game/scripts/artifact_effects.gd:34-41`). Applied in `status_params` at `game/scripts/artifact_effects.gd:60-62`: cold `per_hit` is multiplied, unless `artifact_stacks` is present (fixed-stack transfers set it at `:272`). This runs before build mods in `game/scripts/combat_statuses.gd:23`; cold stack/freeze VFX then follows the status.
- Fix: None required.

### N25
- Verdict: CONFIRMED-OK
- Evidence: v1 params 0.08 / 0.40 at `game/data/artifacts_v1.json:1118-1136`. Counting: `game/scripts/artifacts.gd:402-427` (grade ≥ max(2, root−1), distinct extra families, incl. nested grafts/root replacement) and cap at `:429-433`. Application: `game/scripts/artifact_effects.gd:289-297` → `effects.tower_damage_mult(ctx)` in the central `deal()` at `game/scripts/combat.gd:972-973`, so direct hits, ticks and rupture all receive it; the scaled amount is what `damage_number` displays (`game/scripts/combat.gd:1099`).
- Fix: None required.

### XUE10
- Verdict: CONFIRMED-OK
- Evidence: Grants `chain.storm_net` (`game/data/artifacts_v1.json:749-762`); registry params hops_add 2, decay_after_2 0.15 (`game/data/meta/meta_registry_v1.json:3619-3623`), filled into the locale text by `game/ui/i18n.gd:57-68` and into the live effect set by `game/scripts/meta/spec_effects.gd:87-96`. Read at `game/scripts/meta/spec_combat.gd:259-261`; hops added at `game/scripts/combat_propagators.gd:143-144`; decay applied as `pow(1−decay, k−2)` for k>2 at `:190`. Extra hops emit `vfx.link` (`:197`), so the count change is visible.
- Fix: None required.

### XUF10
- Verdict: CONFIRMED-OK
- Evidence: Grants `burn.ash_legacy` (`game/data/artifacts_v1.json:540-553`); registry params radius 1.0, dur 2.0, dps_frac 0.4, first_fire_hit 0.8 (`game/data/meta/meta_registry_v1.json:3056-3062`). Opener: `game/scripts/meta/spec_combat.gd:46-49` (direct-hit only, per-enemy meta, ×0.8), called for Damage ops at `game/scripts/combat.gd:619`. Ash: burn-kill attribution in `game/scripts/meta/spec_combat.gd:98-115` creates the field via `game/scripts/combat_fields.gd:264-268` (r 1.0, ticks every 1.0 s by default at `:324-325`); field creation reaches `vfx.field_start` (`game/scripts/combat_fields.gd:211`) with the field radius stored for the blob scale (`game/scripts/vfx.gd:1449-1450`).
- Fix: None required.

### XUP10
- Verdict: CONFIRMED-OK
- Evidence: Grants `poison.plague` (`game/data/artifacts_v1.json:823-836`); registry params targets 2, tick_mult 0.8 (`game/data/meta/meta_registry_v1.json:4192-4196`). Spread: `game/scripts/meta/spec_combat.gd:132-154` copies the full stack count to the 2 nearest enemies within 1.5 tiles, flags the copies `no_spread` (`:150-152`), and emits `vfx.link` per copy (`:154`); called on death at `game/scripts/combat.gd:1231`. Tick ×0.8: `game/scripts/combat_statuses.gd:735-736`. Copies are applied with the source tower's context (`game/scripts/meta/spec_combat.gd:149`), preserving credit.
- Fix: None required.

### XUT04
- Verdict: PROBLEM (WEAK)
- Evidence: Grants `tower.road_cutter`, hit 1.15 (`game/data/artifacts_v1.json:986-1000`; `game/data/meta/meta_registry_v1.json:5003-5006`). Marking/bonus logic is correct at first computation: `game/scripts/meta/spec_towers.gd:90-99` (segment 0 marks, later segments ×1.15), called via `game/scripts/meta/spec_combat.gd:160-167` from the Damage-op site `game/scripts/combat.gd:619`. However `segments()` caches intervals in tower meta keyed only by route (`game/scripts/meta/spec_towers.gd:128-145`) and is never invalidated, while `range_tiles()` is dynamic: it adds support range (`game/scripts/tower.gd:296-297`), range mods (`:294`), terrain (`:295`) and event ledger range (`:298`). Placing/removing a range-granting supporter (or a range event/faith node change) after the first hit therefore leaves the tower marking/bonusing against the old intervals. There is also no mark VFX — only the larger damage number in later segments.
- Fix: Store the range used with the cached segments and recompute when `range_tiles()` changes (or key the cache by the rounded range); optionally emit a small mark VFX when segment 0 marks an enemy.

### XUT15
- Verdict: PROBLEM (WEAK)
- Evidence: Grants `tower.combined_defense`, tiles 2 / power 1.08 (`game/data/artifacts_v1.json:912-926`; `game/data/meta/meta_registry_v1.json:5260-5264`). For attackers it works: `game/scripts/meta/spec_towers.gd:66-71` (different body within 2 tiles, break = no stacking) feeds `tower.power_mult()` (`game/scripts/tower.gd:477-481`) → root context (`:595-597`). But for a supporter tower the same `SpecTowers.power()` is never consulted: support strength is `support.potency()` = body potency × grade potency × `support_potency` mod only (`game/scripts/support/support_runtime.gd:95-101`), so a supporter next to a different body type shows and deals no ×1.08 support effect, contrary to the unqualified "a tower has ×power rune power" text.
- Fix: Multiply `support.potency()` by `SpecTowers.power(game, supporter)` (or add the spec-tower power into the supporter potency context), so both roles receive the placement bonus.

### XUT23
- Verdict: PROBLEM (WEAK)
- Evidence: Grants `tower.distributed_realm`, far_tiles 5 / far 1.15 / near_tiles 2 / near 0.9 (`game/data/artifacts_v1.json:942-955`; `game/data/meta/meta_registry_v1.json:5459-5465`). For attackers: `game/scripts/meta/spec_towers.gd:58-65` (nearest other tower ≤2 ⇒ ×0.9, ≥5 or none ⇒ ×1.15) via `power_mult()` as for XUT15. Supporter towers again bypass it entirely through `game/scripts/support/support_runtime.gd:95-101`, so neither the isolation bonus nor the crowding penalty applies to a supporter's rune (support) power.
- Fix: Same as XUT15: fold `SpecTowers.power()` into supporter potency so spacing modifiers apply to supporter towers too.

### V3_FAST_TICK
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:87-106` (dot_tick_rate more 0.5). Read at `game/scripts/combat.gd:251-256` (no filter; cap [0.25, 3.0] in `game/data/meta/progression_v1.json:121-124`, so 1.5× is inside). The rate divides the interval in `game/scripts/combat_statuses.gd:429-440` and is refreshed live on existing records (`:624-627`); bleed uses it for damage-per-tile and move-tick accumulation (`game/scripts/combat.gd:1484`, `:1495`). Each tick emits `vfx.tick` (`game/scripts/combat_statuses.gd:752`, `game/scripts/combat.gd:1500`), so the frequency change is visible. Note: per-tick damage is unchanged, so total DoT DPS rises ×1.5 as a consequence of the faster ticks — the claimed frequency itself is exact.
- Fix: None required.

### V3_DEEP_WOUND
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:107-126` (dot_max_stacks flat 2, no filter). `game/scripts/combat.gd:285-287` adds it as `extra_max_stacks` for every status in `DOTS` (`game/scripts/combat_statuses.gd:13`: burn, poison, bleed, imprint); the cap is `max_stacks + extra_max_stacks` (`:391-392`) and existing records adopt the larger cap on reapplication (`:342-343`). For bleed this raises the stack_left cap (bleed's separate intensity cap is a different stat). Side note: imprint also receives +2 although the text names only burn/poison/bleed.
- Fix: None required. Optionally add a `status` list filter if imprint should be excluded.

### V3_POISON_TRAIL
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:127-144` (trail_s 2.0, radius 0.6). Drop: `game/scripts/v3_artifacts.gd:423-450` builds a strip with `field_radius`/`field_duration` contexts `{rune:poison, kind:poison_trail}` (`:432-433`) matching the mods, trail-child ops flagged to prevent recursion (`:426`, `:440`). Call sites: first application and reapplication (`game/scripts/combat_statuses.gd:317-318`, `:325-328`), periodic while poisoned (`:617-620`), and on movement (`game/scripts/combat.gd:1507-1509`). Points expire after the duration (`game/scripts/combat_fields.gd:84-87`); the ribbon width derives from the same `f.r` (`game/scripts/vfx.gd:1501`), and ticks apply the parent poison op to followers (`game/scripts/combat_fields.gd:339-352`).
- Fix: None required.

### V3_BLOOD_MOON
- Verdict: PROBLEM (WEAK)
- Evidence: Data `game/data/artifacts_v3.json:145-168` (damage filter `{dot:true, status:bleed}`, more 0.25). The per-tile bleed path matches: `game/scripts/combat.gd:1484-1485` calls `mods_damage(op, c, true)` and `op_ctx` yields status bleed (`game/scripts/meta/build_mods.gd:169-173`). But bleed-native rupture damage bypasses `mods_damage` in both paths: `rupture()` deals `p.rupture × pressure_hit` directly (`game/scripts/combat_statuses.gd:494-505`, deal at `:502`), reached from `dot_intensify` (`:468-491`); and the threshold-counter rupture burst calls `mods_damage(o, ctx, false)` (`:238`), where `dot:false` makes the `{dot:true,status:bleed}` filter fail. So at Blood G4/G5 the rupture burst (a named part of bleed damage) is not ×1.25.
- Fix: In `rupture()`, multiply by `cb.mods_damage(op, ctx, true)`; in `threshold_counter`'s rupture burst, pass `dot=true` for bleed/rupture ops so the filter matches.

### V3_BRITTLE_ICE
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:229-245` (mult 2.0). `game/scripts/v3_artifacts.gd:93-96`: when `now < frozen_until` (freeze state is `frozen_until`, set at `game/scripts/combat_statuses.gd:531` with `vfx.freeze` at `:536`) the hit is ×2 and `frozen_until` is cleared, so the enemy thaws (movement/asset checks read `frozen_until`, `game/scripts/enemy.gd:732`). Called only for direct Damage ops at `game/scripts/combat.gd:640-647`, which is the "first hit" scope of the text; the first Damage op consumes the freeze, later ops in the same event see it cleared.
- Fix: None required.

### V3_BLIND_AIM
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:246-262` (mult 1.25). `game/scripts/v3_artifacts.gd:89`: ×1.25 when `e.has("blind")`, inside the direct-hit multiplier family (`:82-83` comment: "Direct-hit multiplier from target state…"). Call site is the Damage-op path `game/scripts/combat.gd:640-647`; DoT ticks go through `mods_damage` only (`game/scripts/combat_statuses.gd:734`) and are not part of this direct-hit family. Within that stated scope the number and condition match exactly.
- Fix: None required. If the text is meant to cover ticks as well, widen the wording or apply the blind multiplier in the tick path too.

### V3_GROUNDING
- Verdict: CONFIRMED-OK
- Evidence: Data `game/data/artifacts_v3.json:263-279` (mult 1.5). `game/scripts/v3_artifacts.gd:90`: element must be `electric` (the Damage op's element passed at `game/scripts/combat.gd:641`) and the target must carry `wet`; ×1.5 is applied to the hit before `deal()` (`game/scripts/combat.gd:647`), on top of the base wet-conducts electric multiplier in `deal()` (`game/scripts/combat.gd:982-986`). Chain-jump Damage ops go through the same run_event path, so wet chained targets also receive it.
- Fix: None required.

REPORT COMPLETE
