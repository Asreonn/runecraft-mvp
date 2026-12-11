| id | verdict | reason |
|---|---|---|
| ICE_K1 | CONFIRMED-OK | Slow pct scaled by `v3_slow_potency` in `mods_status_params`; filter `{status:slow}` matches the reader context; +3%/rank stacks via inc sum and reaches enemy speed. |
| ICE_K2 | CONFIRMED-OK | Freeze duration scaled in `freeze()` before `frozen_until` and the freeze VFX; ice/cold ops resolve to element `ice`, so the filter matches. |
| ICE_K3 | CONFIRMED-OK | `per_hit +1` for cold in `mods_status_params` feeds the cold stack increment; one ice3 hit reaches threshold 2 and freezes. |
| WATER_ROOT | CONFIRMED-OK | Start-open root; run-v3 unlocks apply `rune_family: water`, bazaar pool includes water, castle stall picks from open families. |
| WATER_K1 | CONFIRMED-OK | Wet duration scaled by `status_duration` filter `{status:wet}` in the utility-status branch; ×1.08–1.40, below the 2.5 cap. |
| WATER_K2 | CONFIRMED-OK | Direct water Damage ops get damage inc via `op_ctx {rune:water, dot:false}` in `mods_damage`; numbers reach `deal()` and damage numbers. |
| WATER_K3 | CONFIRMED-OK | Hydrostatic head amp scaled when a water HeadReader is present; amplified amount flows into `deal()` as `1+amp`. |
| WATER_N1 | CONFIRMED-OK | `area_radius` more ×1.4 applied to decompression radius and AreaImpact `P.r`; same scaled radius used for hit test and `vfx.area`. |
| WATER_KEY | CONFIRMED-OK | Flag reader wets the hit enemy and drops a conductive-trail field; companion damage entry is more −0.4 = ×0.6 for water ops. |
| ELECTRIC_ROOT | CONFIRMED-OK | Start-open root; run-v3 unlocks apply `rune_family: electric`, bazaar/castle pools include electric. |
| ELECTRIC_K1 | CONFIRMED-OK | Electric Damage/discharge ops get damage inc via `op_ctx {element:electric, dot:false}`; included in hit amount before `deal()`. |
| ELECTRIC_K2 | CONFIRMED-OK | Chain base power scaled by `v3_chain_hop_power` for electric chains (clamp 1.5 not reached by native .70–.78 ×1.20); hop damage uses `pow(base,k)`. |
| ELECTRIC_N1 | CONFIRMED-OK | First chain hop forks to `targets-1` extra picked targets with the same hop power, its own `vfx.link`, and a delivered payload. |
| AXIS_TICK_E1 | CONFIRMED-OK | Status-tick damage (burn/poison via `dot_tick`, bleed walk) calls `mods_damage(...,true)`; filter `{dot:true}` matches `op_ctx`. |
| AXIS_TICK_E2 | CONFIRMED-OK | DoT `dur` multiplied by `dot_duration` for every DOTS status with a duration param; ×1.05–1.25, below cap 3.0. |
| AXIS_CONTROL_E2 | CONFIRMED-OK | Same `v3_slow_potency` reader as ICE_K1; inc sums with ICE_K1 if both are owned. |
| AXIS_CONDUCT_E1 | CONFIRMED-OK | In `deal()`, electric damage on wet enemies is multiplied again by `v3_electric_vs_wet_damage` with ctx `{element:electric}`. |
| AXIS_CONDUCT_E2 | CONFIRMED-OK | Conductive duration scaled by `status_duration` filter `{status:conductive}` in the utility-status branch. |
| AXIS_CHAIN_E1 | CONFIRMED-OK | `v3_chain_pierce_power` multiplies every secondary bounce/pierce hit (chain hops, rune pierce, body bounce/bolt) by 1+0.04×rank. |
| AXIS_CHAIN_E2 | CONFIRMED-OK | Body half: `body_targets {mechanic:[pierce]}` adds to pierce-body `max_hits`/bolt. Rune half: `v3_rune_pierce_targets` flat adds to `pierce_v4` `max_n`, with a `vfx.link` per extra target. |
| BLOOD_M | CONFIRMED-OK | Mechanic node (not start-open) grants `rune_family: blood` into run-v3 unlocks; bazaar pool then includes blood. |
| BLOOD_K1 | CONFIRMED-OK | Bleed tick damage inc via `op_ctx {dot:true, status:bleed}` at both bleed tick call sites. |
| BLOOD_K2 | CONFIRMED-OK | `bleed_max_int` adds flat intensity (`{status:bleed}` matches); raised cap raises walk damage factor and intensify/rupture reach. |
| BLOOD_N1 | CONFIRMED-OK | Rupture threshold ×0.75 at all three Godot call sites (counter, intensity threshold, rupture-every); shipped integer thresholds 3/4/5/4 all decrease. |
| BLOOD_KEY | CONFIRMED-OK | Flag skips forced/stationary bleed steps in `_after_move`; companion damage more +1.0 = ×2 for bleed ticks. |

### ICE_K1
- Verdict: CONFIRMED-OK
- Evidence: Faith entries are built as `value = per_rank × rank` with the filter preserved (`game/scripts/meta/faith_tree.gd:145`, `game/scripts/meta/faith_tree.gd:146`). In run v3 they are added to the live build (`game/scripts/game.gd:2177`, `game/scripts/game.gd:2178`). The slow reader builds ctx `{status:s, element, rune, native, dot}` (`game/scripts/combat.gd:282`), so filter `{status:"slow"}` matches at `game/scripts/combat.gd:296` and `game/scripts/combat.gd:298`; build-mods `inc` sums into `(base+flat)×(1+inc)×more` (`game/scripts/meta/build_mods.gd:99`, `game/scripts/meta/build_mods.gd:102`), i.e. pct ×(1+0.03×rank), clamped only at 0.95 (`game/scripts/combat.gd:300`). The `slow_pct` branch uses ctx `{status:"slow"}` (`game/scripts/combat.gd:308`, `game/scripts/combat.gd:309`) and also matches. The stored pct drives enemy speed (`game/scripts/enemy.gd:739`, `game/scripts/enemy.gd:742`) and slow is one of the monitored status auras (`game/scripts/vfx/vfx_monitor.gd:3`). Godot test corroborates: ranks ICE_K1+AXIS_CONTROL_E2 raise slow pct (`game/tests/test_v3_stats.gd:246`, `game/tests/test_v3_stats.gd:250`).
- Fix: none required.

### ICE_K2
- Verdict: CONFIRMED-OK
- Evidence: `freeze()` reads `v3_freeze_duration` with ctx `{element:fel, rune, status:"frozen"}` (`game/scripts/combat_statuses.gd:515`, `game/scripts/combat_statuses.gd:519`), so filter `{element:"ice"}` matches when `fel` resolves to ice; for cold ops `fel` is forced to `ice` when params have no element but rune is ice or status is cold (`game/scripts/combat_statuses.gd:517`, `game/scripts/combat_statuses.gd:518`; cold op definition `game/data/rune_mechanics_v1.json:1174`). Scaling is inc 0.08×rank (×1.40 at rank 5) via `game/scripts/meta/build_mods.gd:99`; no cap entry applies to this stat (`game/scripts/meta/build_mods.gd:159`). The scaled `dur` then sets `frozen_until` (`game/scripts/combat_statuses.gd:531`) and is passed to `game.vfx.freeze(e, dur)` (`game/scripts/combat_statuses.gd:536`); the ice shell's lifetime is driven by `frozen_until` (`game/scripts/vfx.gd:2162`), so the longer freeze is visible. Enemy CC resistance/grace can still reduce or block a freeze (`game/scripts/combat_statuses.gd:553`, `game/scripts/combat_statuses.gd:561`), proportionally after the node multiplier.
- Fix: none required.

### ICE_K3
- Verdict: CONFIRMED-OK
- Evidence: In the cold branch, `per_hit` is increased by the flat entry: `q["per_hit"] = base_per + int(m.flat("v3_cold_stacks_per_hit", c))` (`game/scripts/combat.gd:314`, `game/scripts/combat.gd:315`), where `c` contains `status:"cold"` (`game/scripts/combat.gd:282`), matching filter `{status:"cold"}`. Flat entries scale as `per_rank × rank` (`game/scripts/meta/faith_tree.gd:145`) and `flat()` sums matching flat entries (`game/scripts/meta/build_mods.gd:116`), so rank 1 gives exactly +1. Application adds `p.per_hit` stacks (`game/scripts/combat_statuses.gd:123`) and freezes at threshold (`game/scripts/combat_statuses.gd:125`, `game/scripts/combat_statuses.gd:128`); ice3 has cold threshold 2 (`game/data/rune_mechanics_v1.json:1143`), so +1 makes one hit freeze, as checked at `game/tests/test_v3_stats.gd:259`.
- Fix: none required.

### WATER_ROOT
- Verdict: CONFIRMED-OK
- Evidence: Node is `start_open:true` with unlock water (`game/data/meta/faith_tree_v1.json:661`, `game/data/meta/faith_tree_v1.json:673`, `game/data/meta/faith_tree_v1.json:677`), and `rank()` returns 1 for start-open nodes (`game/scripts/meta/faith_tree.gd:51`). Run-v3 setup builds unlocks from the faith tree (`game/scripts/game.gd:398`, `game/scripts/game.gd:399`); `build_unlocks` applies `rune_family` unlocks (`game/scripts/meta/faith_tree.gd:174`) through `apply_unlock` (`game/scripts/unlocks.gd:124`). The bazaar rune pool is `spec.runes` filtered by `unlocks.filter("rune", …)` (`game/scripts/bazaar_v3.gd:943`, `game/scripts/bazaar_v3.gd:946`), castle rune picks come from that open list (`game/scripts/bazaar_v3.gd:665`, `game/scripts/bazaar_v3.gd:673`), and direct castle buying gates on that list in v3 (`game/scripts/game.gd:3284`, `game/scripts/game.gd:3285`). Note: water is also in the generic starting families (`game/data/unlocks_v1.json:8`), so this root is an anchor rather than a purchase; the claimed end state (water sold and usable in v3) still holds. Locks gate new content only; owned runes keep working (`game/scripts/unlocks.gd:7`).
- Fix: none required.

### WATER_K1
- Verdict: CONFIRMED-OK
- Evidence: Wet is a utility (non-DoT) status, so the else branch applies `status_duration` when `q.has("dur")` (`game/scripts/combat.gd:289`, `game/scripts/combat.gd:290`), with ctx containing `status:"wet"` (`game/scripts/combat.gd:282`), matching filter `{status:"wet"}`. Wet ops carry `dur` (`game/data/rune_mechanics_v1.json:2064`). Inc 0.08×rank gives ×1.08–×1.40 (`game/scripts/meta/build_mods.gd:99`); the `status_duration` cap is [0.5, 2.5] on the factor (`game/data/meta/progression_v1.json:141`), so rank 5 alone is not capped away. The resulting duration is stored as the wet record's `left` (`game/scripts/combat_statuses.gd:74`); wet also drives head accrual while active (`game/scripts/combat_statuses.gd:591`, `game/scripts/combat_statuses.gd:595`), and wet auras are monitored (`game/scripts/vfx/vfx_monitor.gd:3`).
- Fix: none required.

### WATER_K2
- Verdict: CONFIRMED-OK
- Evidence: Direct Damage goes through `mods_damage(o, ctx, false)` (`game/scripts/combat.gd:619`), whose ctx is built by `op_ctx` with `dot:false`, `rune` from the op, and `element` from params/ctx (`game/scripts/meta/build_mods.gd:169`, `game/scripts/meta/build_mods.gd:171`, `game/scripts/meta/build_mods.gd:172`). Filter `{rune:"water", dot:false}` therefore matches water Damage ops (water hit op element/amount at `game/data/rune_mechanics_v1.json:2059`). Inc 0.06×rank gives ×1.06–×1.30 on the damage factor; the `damage` cap is [0.1, 5.0] (`game/data/meta/progression_v1.json:149`), not engaged. The scaled amount reaches `deal()` and its `damage_number` call (`game/scripts/combat.gd:1097`, `game/scripts/combat.gd:1099`).
- Fix: none required.

### WATER_K3
- Verdict: CONFIRMED-OK
- Evidence: Head pressure is only computed for a direct, gen-0 hit on a wet enemy with a HeadReader in payload/carried (`game/scripts/combat.gd:580`, `game/scripts/combat.gd:584`); `head_amp = head_rate × wet_head` (`game/scripts/combat.gd:592`). The reader scales it with ctx `{rune: head_reader.rune}` defaulting to water (`game/scripts/combat.gd:593`, `game/scripts/combat.gd:594`), matching filter `{rune:"water"}`; head op is Water G3 (`game/data/rune_mechanics_v1.json:2070`, `game/data/rune_mechanics_v1.json:2172`). Inc 0.15×rank (×1.30 at rank 2) scales the amp component, applied in `deal()` as `amount *= 1.0 + head.amp` (`game/scripts/combat.gd:1005`). Wet head itself is capped at the spec cap while accruing (`game/scripts/combat_statuses.gd:595`, `game/scripts/combat_statuses.gd:599`), but the node multiplier applies after that cap. Godot test corroborates increased damage at wet_head 4 (`game/tests/test_v3_stats.gd:292`, `game/tests/test_v3_stats.gd:298`).
- Fix: none required.

### WATER_N1
- Verdict: CONFIRMED-OK
- Evidence: Two live readers, both with ctx containing `rune` (filter `{rune:"water"}` matches): propagator params via `mods_area_params` (`game/scripts/combat.gd:327`, `game/scripts/combat.gd:329`, `game/scripts/combat.gd:333`) called for every propagator (`game/scripts/combat_propagators.gd:29`), and decompression burst radius (`game/scripts/combat.gd:1113`, `game/scripts/combat.gd:1114`). Entry kind is `more` 0.4, rank 1, so factor = 1+0.4 = ×1.4 (`game/scripts/meta/build_mods.gd:100`); `area_radius` cap [0.5, 2.5] (`game/data/meta/progression_v1.json:125`) does not engage at ×1.4 (decompression radii are 0.7/1.2 at `game/data/rune_mechanics_v1.json:2048`, `game/data/rune_mechanics_v1.json:2054`). Gameplay and VFX use the same scaled value: decompression uses `dec_r` for `radius_squared` and `vfx.area(..., dec_r, ...)` (`game/scripts/combat.gd:1115`, `game/scripts/combat.gd:1118`); AreaImpact V4 uses `P.r` for both candidates and `vfx.area` (`game/scripts/combat_geometry.gd:159`, `game/scripts/combat_geometry.gd:162`, `game/scripts/combat_geometry.gd:167`).
- Fix: none required.

### WATER_KEY
- Verdict: CONFIRMED-OK
- Evidence: Flag entry (rank 1) becomes flat 1 with filter preserved (`game/scripts/meta/faith_tree.gd:148`, `game/scripts/meta/faith_tree.gd:150`). After every water Damage hit, `on_water_hit` is called (`game/scripts/combat.gd:652`, `game/scripts/combat.gd:653`); its guard checks rune water and `has_entry("v3_water_flood_trail", {"rune":"water"})` (`game/scripts/v3_artifacts.gd:604`), which matches `BuildMods._matches` semantics (`game/scripts/meta/build_mods.gd:59`). It applies a wet op to the living target (`game/scripts/v3_artifacts.gd:610`, `game/scripts/v3_artifacts.gd:611`) and drops a `conductive_trail` field at the target cell (`game/scripts/v3_artifacts.gd:614`, `game/scripts/v3_artifacts.gd:616`); new fields emit `vfx.field_start` (`game/scripts/combat_fields.gd:211`) with a dedicated conductive-trail mode (`game/scripts/vfx.gd:1405`), and same-cell repeats refresh instead of stacking (`game/scripts/combat_fields.gd:189`, `game/scripts/combat_fields.gd:196`). Companion damage entry is `more` −0.4 with filter `{rune:"water"}`, i.e. ×0.6 in `mods_damage` for water ops (`game/scripts/meta/build_mods.gd:100`, `game/scripts/combat.gd:619`). Godot test checks wet + field + counter (`game/tests/test_v3_stats.gd:305`).
- Fix: none required.

### ELECTRIC_ROOT
- Verdict: CONFIRMED-OK
- Evidence: Same chain as WATER_ROOT, with node start-open (`game/data/meta/faith_tree_v1.json:853`, `game/data/meta/faith_tree_v1.json:865`, `game/data/meta/faith_tree_v1.json:869`) and unlock value electric. Run-v3 unlock construction (`game/scripts/game.gd:398`, `game/scripts/game.gd:399`) applies it via `game/scripts/meta/faith_tree.gd:174` and `game/scripts/unlocks.gd:124`; bazaar pool filtering (`game/scripts/bazaar_v3.gd:943`, `game/scripts/bazaar_v3.gd:946`) and castle picks (`game/scripts/bazaar_v3.gd:665`) then include electric. Electric is also in the generic starting families (`game/data/unlocks_v1.json:9`), so the root is an anchor; the claimed v3 end state holds.
- Fix: none required.

### ELECTRIC_K1
- Verdict: CONFIRMED-OK
- Evidence: `op_ctx` supplies `element` from op params (fallback ctx element) and `dot:false` for direct hits (`game/scripts/meta/build_mods.gd:171`); electric hit ops carry `element:"electric"` (`game/data/rune_mechanics_v1.json:1476`), matching filter `{element:"electric", dot:false}` at `mods_damage` (`game/scripts/combat.gd:262`, `game/scripts/combat.gd:619`). The charge-discharge burst also goes through `mods_damage(o, ctx, false)` (`game/scripts/combat_statuses.gd:150`, `game/scripts/combat_statuses.gd:152`) with electric element on the charge op (`game/data/rune_mechanics_v1.json:1491`). Inc 0.06×rank gives ×1.06–×1.30, below the damage cap 5.0 (`game/data/meta/progression_v1.json:149`); scaled amount reaches damage numbers (`game/scripts/combat.gd:1099`).
- Fix: none required.

### ELECTRIC_K2
- Verdict: CONFIRMED-OK
- Evidence: In `_chain_transfer`, `fctx = {"element": el, "rune": p.rune}` (`game/scripts/combat_propagators.gd:141`); for native electric chains `el` comes from the carried electric Damage (`game/scripts/combat_propagators.gd:625`, `game/scripts/combat_propagators.gd:628`), matching filter `{element:"electric"}`. Base power is scaled and clamped: `base = clampf(value("v3_chain_hop_power", base, fctx), 0.05, 1.5)` (`game/scripts/combat_propagators.gd:150`, `game/scripts/combat_propagators.gd:151`). Native chain power is 0.70–0.78 (`game/data/rune_mechanics_v1.json:1451`, `game/data/rune_mechanics_v1.json:1470`), so ×(1+0.04×rank) ≤ ×1.20 stays under the 1.5 clamp. Hop damage then uses `pow(base, k)` in the child ctx power (`game/scripts/combat_propagators.gd:190`, `game/scripts/combat_propagators.gd:191`), and the hop link VFX is emitted per hop (`game/scripts/combat_propagators.gd:197`). Godot test corroborates increased first-hop damage (`game/tests/test_v3_stats.gd:322`).
- Fix: none required.

### ELECTRIC_N1
- Verdict: CONFIRMED-OK
- Evidence: Flag entry parameters are preserved through faith `mod_entries` (`game/scripts/meta/faith_tree.gd:147`) and read via `entry_params` (`game/scripts/meta/build_mods.gd:141`). At k==1, `_chain_transfer` checks `has_entry("v3_chain_first_fork", fctx)` with `fctx.element = el` (`game/scripts/combat_propagators.gd:141`, `game/scripts/combat_propagators.gd:214`); electric carry element matches filter `{element:"electric"}` (see ELECTRIC_K2 evidence). It reads `targets` (2) and loops `fork_n − 1` extra picks (`game/scripts/combat_propagators.gd:215`, `game/scripts/combat_propagators.gd:216`), each with hop power at k=1, its own `vfx.link(cur, fn, ...)` (`game/scripts/combat_propagators.gd:226`) and a delivered `transfer` (`game/scripts/combat_propagators.gd:227`). So the first bounce reaches two targets total when a second target is in range; the link VFX matches the delivered target. Godot test checks the fork counter (`game/tests/test_v3_stats.gd:348`).
- Fix: none required.

### AXIS_TICK_E1
- Verdict: CONFIRMED-OK
- Evidence: Status ticks call `mods_damage(op, root, true)` for burn/poison/imprint time ticks (`game/scripts/combat_statuses.gd:734`) and bleed walk ticks call `mods_damage(v.op, c, true)` (`game/scripts/combat.gd:1485`). `op_ctx(..., dot=true)` sets `dot:true` and status from params (`game/scripts/meta/build_mods.gd:171`), matching filter `{dot:true}`. Inc 0.04×rank gives ×1.04–×1.20 (`game/scripts/meta/build_mods.gd:99`), below damage cap 5.0 (`game/data/meta/progression_v1.json:149`). Tick damage flows to `deal()` damage numbers and the tick VFX call (`game/scripts/combat_statuses.gd:746`, `game/scripts/combat_statuses.gd:752`). Scope note: ground-field tick Damage ops run with dot=false contexts (`game/scripts/combat_fields.gd:370`), so this node boosts status ticks (the named burn/poison/bleed ticks), not field-hit damage — consistent with the filter design.
- Fix: none required.

### AXIS_TICK_E2
- Verdict: CONFIRMED-OK
- Evidence: For DOTS statuses, `mods_status_params` multiplies `dur` by `dot_duration` when present (`game/scripts/combat.gd:285`, `game/scripts/combat.gd:286`); the entry has no filter, so `_matches` passes for the reader ctx (`game/scripts/meta/build_mods.gd:95`). All three named DoTs carry a `dur` param: burn (`game/data/rune_mechanics_v1.json:818`), poison (`game/data/rune_mechanics_v1.json:1794`), bleed (`game/data/rune_mechanics_v1.json:2952`), inherited cumulatively by grade via `grade_stats` merging grades 1..g (`game/scripts/rune_lib.gd:387`, `game/scripts/rune_lib.gd:388`). Inc 0.05×rank gives ×1.05–×1.25; `dot_duration` cap is [0.5, 3.0] (`game/data/meta/progression_v1.json:137`). The extended dur becomes stack timers (`game/scripts/combat_statuses.gd:294`, `game/scripts/combat_statuses.gd:298`) and stack expiry is driven by those timers (`game/scripts/combat_statuses.gd:638`, `game/scripts/combat_statuses.gd:669`), so ticks (and tick VFX at `game/scripts/combat_statuses.gd:752`) continue longer.
- Fix: none required.

### AXIS_CONTROL_E2
- Verdict: CONFIRMED-OK
- Evidence: Identical stat/reader to ICE_K1: ctx contains `status:"slow"` (`game/scripts/combat.gd:282`), filter `{status:"slow"}` matches at `game/scripts/combat.gd:298`, inc 0.03×rank sums with any ICE_K1 entry in `value()` (`game/scripts/meta/build_mods.gd:99`, `game/scripts/meta/build_mods.gd:102`); the `slow_pct` branch at `game/scripts/combat.gd:308` also matches. Resulting pct drives speed (`game/scripts/enemy.gd:739`) and is clamp-limited only at 0.95 (`game/scripts/combat.gd:300`). Godot test sets ICE_K1 5 + AXIS_CONTROL_E2 5 together and checks pct increases (`game/tests/test_v3_stats.gd:246`, `game/tests/test_v3_stats.gd:250`).
- Fix: none required.

### AXIS_CONDUCT_E1
- Verdict: CONFIRMED-OK
- Evidence: In `deal()`, when `element == "electric"` and the enemy `has("wet")`, amount is multiplied by the wet-conduct base and then by `v3_electric_vs_wet_damage` with ctx `{"element": element}` (`game/scripts/combat.gd:982`, `game/scripts/combat.gd:985`, `game/scripts/combat.gd:986`), exactly matching filter `{element:"electric"}`. Inc 0.06×rank gives an extra ×1.06–×1.30 on wet electric hits (`game/scripts/meta/build_mods.gd:99`); this stat has no cap entry in the caps table (`game/data/meta/progression_v1.json:112`, `game/scripts/meta/build_mods.gd:159`). Scaled amount reaches shield/HP damage numbers (`game/scripts/combat.gd:1049`, `game/scripts/combat.gd:1099`). Godot test corroborates (`game/tests/test_v3_stats.gd:360`).
- Fix: none required.

### AXIS_CONDUCT_E2
- Verdict: CONFIRMED-OK
- Evidence: Conductive is a utility status, so the else branch in `mods_status_params` applies `status_duration` (`game/scripts/combat.gd:290`) with ctx `status:"conductive"` (`game/scripts/combat.gd:282`), matching filter `{status:"conductive"}`. Conductive ops carry `dur` from `conduct_dur` (3.0 at electric G3, inherited upward) (`game/data/rune_mechanics_v1.json:1486`, `game/data/rune_mechanics_v1.json:1457`). Inc 0.08×rank gives ×1.08–×1.40, below the status-duration cap 2.5 (`game/data/meta/progression_v1.json:141`); the record's `left` is the scaled dur (`game/scripts/combat_statuses.gd:74`), shown by the status monitor (`game/scripts/vfx/vfx_monitor.gd:3`).
- Fix: none required.

### AXIS_CHAIN_E1
- Verdict: CONFIRMED-OK
- Evidence: Entry has no filter, so all readers match. Chain: `cp_mult` from `v3_chain_pierce_power` (`game/scripts/combat_propagators.gd:154`) multiplies hop power (`game/scripts/combat_propagators.gd:190`). Rune pierce: same stat read at `game/scripts/combat_geometry.gd:223` and applied per pierced target (`game/scripts/combat_geometry.gd:240`). Body bounce: read at `game/scripts/bodies.gd:285`, applied to bounce hits (`game/scripts/bodies.gd:291`). Body pierce: read at `game/scripts/bodies.gd:307`, applied to bolt hits after the first (`game/scripts/bodies.gd:311`, `game/scripts/bodies.gd:619`). Scaling is inc 0.04×rank = ×1.04–×1.20 per secondary hit (`game/scripts/meta/build_mods.gd:99`), with no cap entry for the stat (`game/scripts/meta/build_mods.gd:159`). In Godot it is a per-secondary-hit damage multiplier (the primary hit is not boosted, by design of each call site above); damage numbers on those hits increase. Godot test corroborates chain damage increase (`game/tests/test_v3_stats.gd:330`).
- Fix: none required.

### AXIS_CHAIN_E2
- Verdict: CONFIRMED-OK
- Evidence: Two effects, both flat 1×rank (faith scaling `game/scripts/meta/faith_tree.gd:145`; `flat()` sums them `game/scripts/meta/build_mods.gd:116`). Body half: filter `{mechanic:["pierce"]}`; `_extra_targets` queries `flat("body_targets", {"mechanic": mech})` (`game/scripts/bodies.gd:326`, `game/scripts/bodies.gd:331`) — list filters match by membership (`game/scripts/meta/build_mods.gd:65`). Pierce bodies add it to `max_hits` (`game/scripts/bodies.gd:303`); the live bolt path stores `max_hits` (`game/scripts/bodies.gd:556`), stops at that count (`game/scripts/bodies.gd:611`), draws `vfx.pierce_bolt` (`game/scripts/bodies.gd:576`), and hits VFX per pierced enemy (`game/scripts/bodies.gd:636`). Pierce mechanic exists on the Piercer body (`game/data/tower_bodies_v2.json:213`, targets at `game/data/tower_bodies_v2.json:215`). Rune half: filterless `v3_rune_pierce_targets` adds `flat(...)` to `max_n` in `pierce_v4` (`game/scripts/combat_geometry.gd:218`, `game/scripts/combat_geometry.gd:219`), loop delivers that many targets (`game/scripts/combat_geometry.gd:224`) with a `vfx.link` per target (`game/scripts/combat_geometry.gd:243`). Godot test: rank 2 raises pierce hits 1→3 (`game/tests/test_v3_stats.gd:472`), i.e. +1 per rank on both halves.
- Fix: none required.

### BLOOD_M
- Verdict: CONFIRMED-OK
- Evidence: Node kind is `mechanic`, `start_open:false`, mechanic_cost 1 (`game/data/meta/faith_tree_v1.json:1386`, `game/data/meta/faith_tree_v1.json:1402`, `game/data/meta/faith_tree_v1.json:1406`), unlike the start-open roots. Purchase requires a mechanic right and respects the one-new-mechanic-per-run window (`game/scripts/meta/faith_tree.gd:84`, `game/scripts/meta/faith_tree.gd:86`), but once owned it enters `unlocks()` (`game/scripts/meta/faith_tree.gd:159`) and run-v3 `build_unlocks` applies `rune_family: blood` (`game/scripts/meta/faith_tree.gd:174` via `game/scripts/unlocks.gd:124`). Blood is not in the generic starting families (`game/data/unlocks_v1.json:6`), so this node is the actual gate; the bazaar pool then includes blood (`game/scripts/bazaar_v3.gd:943`, `game/scripts/bazaar_v3.gd:946`).
- Fix: none required.

### BLOOD_K1
- Verdict: CONFIRMED-OK
- Evidence: Bleed ticks reach `mods_damage(..., true)` at the time-tick site (`game/scripts/combat_statuses.gd:734`, applicable if a bleed record time-ticks) and at the walk-bleed site (`game/scripts/combat.gd:1485`). `op_ctx` with dot=true sets `status` from the op params (`game/scripts/meta/build_mods.gd:171`); bleed ops carry `status:"bleed"` (`game/data/rune_mechanics_v1.json:2949`), so filter `{dot:true, status:"bleed"}` matches exactly, while burn/poison ticks (`status` burn/poison) do not. Inc 0.06×rank gives ×1.06–×1.30 (`game/scripts/meta/build_mods.gd:99`), stacking additively-in-inc with AXIS_TICK_E1 per build-mods order (`game/scripts/meta/build_mods.gd:102`), below damage cap 5.0 (`game/data/meta/progression_v1.json:149`). Scaled bleed damage reaches `deal()` (`game/scripts/combat.gd:1492`) and damage numbers.
- Fix: none required.

### BLOOD_K2
- Verdict: CONFIRMED-OK
- Evidence: Reader ctx is exactly `{"status":"bleed"}` (`game/scripts/combat_statuses.gd:463`, `game/scripts/combat_statuses.gd:464`), matching filter `{status:"bleed"}`; flat scaling gives +1×rank (max +2) (`game/scripts/meta/faith_tree.gd:145`, `game/scripts/meta/build_mods.gd:116`). `bleed_max_int` is consumed by walk-bleed damage, where the intensity factor uses `effective(e, int, b_mi)` with `b_mi` including this node (`game/scripts/combat.gd:1483`, `game/scripts/combat.gd:1484`), and by `dot_intensify`, which raises `v.int` up to `mi` and can rupture (`game/scripts/combat_statuses.gd:470`, `game/scripts/combat_statuses.gd:478`, `game/scripts/combat_statuses.gd:485`); rupture emits `vfx.burst` (`game/scripts/combat_statuses.gd:501`). Godot test checks max intensity +2 at rank 2 (`game/tests/test_v3_stats.gd:374`).
- Fix: none required.

### BLOOD_N1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `more` −0.25, rank 1, so multiplier = 1+(−0.25) = ×0.75 (`game/scripts/meta/build_mods.gd:100`), filter `{rune:"blood"}`. Three Godot readers, each supplying `rune` from the blood/bleed op (default `"blood"`): ThresholdCounter rupture — `thr = maxi(2, floor(thr × rmult))` (`game/scripts/combat_statuses.gd:222`, `game/scripts/combat_statuses.gd:224`); intensity-threshold rupture — `rthr = maxi(2, floor(mi × rmult))` (`game/scripts/combat_statuses.gd:473`, `game/scripts/combat_statuses.gd:476`); rupture-every — `re = maxi(1, floor(rupture_every × rmult))` (`game/scripts/combat_statuses.gd:488`). Shipped values all decrease: graft counter threshold 3→2 (`game/data/rune_mechanics_v1.json:3128`), rupture_every 4→3 (`game/data/rune_mechanics_v1.json:3123`), native max_int 4→3 and 5→3 (`game/data/rune_mechanics_v1.json:2930`, `game/data/rune_mechanics_v1.json:2941`). Rupture bursts are emitted at the threshold (`game/scripts/combat_statuses.gd:235`, `game/scripts/combat_statuses.gd:501`). Godot test: threshold 4 ruptures on hit 3 only with the node (`game/tests/test_v3_stats.gd:392`). Integer flooring means small thresholds quantize (e.g. 5→3 is stronger than −25%), but no shipped threshold is left unchanged.
- Fix: none required.

### BLOOD_KEY
- Verdict: CONFIRMED-OK
- Evidence: Flag entry becomes flat 1 with filter `{status:"bleed"}` (`game/scripts/meta/faith_tree.gd:148`); `has_entry` with ctx `{"status":"bleed"}` matches (`game/scripts/combat.gd:1465`, `game/scripts/meta/build_mods.gd:132`). In the bleed walk branch, forced moves, non-positive distance, or zero speed factor now `continue` before any bleed damage/intensify (`game/scripts/combat.gd:1466`, `game/scripts/combat.gd:1467`) — baseline forced bleed damage exists without the node (Godot test `forced0 > 0`), and is zero with it while walk bleed more than doubles the baseline walk amount minus the ×2 node effect combined check (`game/tests/test_v3_stats.gd:401`, `game/tests/test_v3_stats.gd:414`). Companion damage entry is `more` +1.0 with filter `{dot:true, status:"bleed"}`: walk-bleed `mods_damage(...,true)` (`game/scripts/combat.gd:1485`) matches via `op_ctx` (`game/scripts/meta/build_mods.gd:171`), giving ×(1+1.0)=×2 on the bleed component before other inc entries. Damage numbers show the doubled walk ticks and the per-tile tick VFX fires in the acc loop (`game/scripts/combat.gd:1492`, `game/scripts/combat.gd:1500`).
- Fix: none required.

REPORT COMPLETE
