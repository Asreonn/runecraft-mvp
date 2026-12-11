# Effects audit — chunk 06 (run v3 artifacts / faith tree)

| id | verdict | one-line reason |
|---|---|---|
| AXIS_CONDUCT_E1 | OK | combat.gd multiplies electric-on-wet damage by the faith inc |
| AXIS_CONDUCT_E2 | OK | mods_status_params extends non-DoT `conductive` duration |
| AXIS_CHAIN_E1 | OK | chain/pierce hop power multiplied in propagators, geometry and bodies |
| AXIS_CHAIN_E2 | OK | pierce body_targets and rune pierce targets both add their flat counts |
| BLOOD_M | OK | rune_family unlock reaches bazaar/rune pools via unlocks.filter |
| BLOOD_K1 | OK | damage inc via op_ctx(dot,status=bleed) on bleed ticks/walk |
| BLOOD_K2 | OK | bleed_max_int adds flat intensity under status=bleed |
| BLOOD_N1 | OK | rupture thresholds multiplied by 0.75 (integer/min-2 rounding) |
| BLOOD_KEY | OK | walk-only gate plus damage more ×2 in _after_move |
| POISON_M | OK | rune_family unlock reaches bazaar/rune pools via unlocks.filter |
| POISON_K1 | OK | damage inc via op_ctx(dot,status=poison) on poison ticks |
| POISON_K2 | OK | extra_max_stacks from flat dot_max_stacks under status=poison |
| POISON_N1 | FIXED-PENDING | faith flag lands in mods.flags, but game reads poison.plague only from spec_fx; pending diff fixes fx/fxp and _poison_death gating |
| POISON_KEY | OK | 0.02/stack armor shred via max() (no double count) and ×0.7 tick damage |
| VOLCANO_M | OK | rune_family unlock reaches bazaar/rune pools via unlocks.filter |
| VOLCANO_K1 | OK | field_duration under rune=volcano in make_field/_drop_trailing_strip (native scope = lava_pool, G4+) |
| VOLCANO_K2 | WEAK | main lava/splash damage boosted, but pool-field native ticks lose the rune tag in make_field so pool_dps is not boosted |
| VOLCANO_N1 | OK | +1 blob per call in tower and grafted minis, with a lava_blob VFX per blob |
| VOLCANO_KEY | WEAK | native tower volcano permanent ×2 period works; grafted minis volcano ignores both |
| METEOR_M | OK | rune_family unlock reaches bazaar/rune pools via unlocks.filter |

Shared wiring used below: faith ranks become build-mod entries with `value = per_rank * rank` (flags become flat 1 and keep params) at `game/scripts/meta/faith_tree.gd:136-152`; run-v3 sync adds them to `game.mods` at `game/scripts/game.gd:2148-2151`; filter matching requires every filter key present in the caller context at `game/scripts/meta/build_mods.gd:59-71`; final value is `(base+flat)*(1+inc)*more` then cap at `game/scripts/meta/build_mods.gd:84-107`. Caps relevant here (`damage` ≤5, `status_duration` ≤2.5, `field_duration` ≤3.0) do not remove any single node below: `game/data/meta/progression_v1.json:133-152`.

### AXIS_CONDUCT_E1
1. **Claim:** Electric hits vs wet enemies: damage +6% per rank (5 ranks = +30% multiplicative on that hit).
2. **Wiring:** Stat `v3_electric_vs_wet_damage`, inc, filter `{element: electric}`. Sole reader `game/scripts/combat.gd:978-982`: inside `if element == "electric" and e.has("wet")`, after the base wet-conducts ×1.5 (`game/data/rune_mechanics_v1.json:162-169`), it reads `bm_ew.value("v3_electric_vs_wet_damage", 1.0, {"element": element})`. The context always carries `element: electric` here, so the filter matches.
3. **Gameplay:** `amount *= (1 + 0.06*rank)`, applied to the live `amount` passed through `deal()` — i.e. a further ×1.30 at max rank on top of wet ×1.5. Correct direction, rank scaling, no discarded copy, no cap on this stat.
4. **Visual:** No area/size change promised; only damage numbers grow. No VFX size argument is involved.
5. **Verdict:** OK

### AXIS_CONDUCT_E2
1. **Claim:** Conductive status duration +8% per rank (5 ranks = ×1.40).
2. **Wiring:** Stat `status_duration`, inc, filter `{status: conductive}`. Reader `game/scripts/combat.gd:284-291` in `mods_status_params`: non-DoT branch (`conductive` is not in DOTS, `game/scripts/combat_statuses.gd:12-13`), context `c` built at `game/scripts/combat.gd:278-279` carries `status = s`, so `m.value("status_duration", 1.0, c)` matches only for conductive. Called from `apply_status` at `game/scripts/combat_statuses.gd:23`.
3. **Gameplay:** `q.dur = dur * f * Crit.status_dur_mult(...)` at `game/scripts/combat.gd:291`; the patched `p` is what is stored (`left = p.dur` at `game/scripts/combat_statuses.gd:74`) and what the link graph registers (`register_link_node(..., p.dur, ...)` at `game/scripts/combat_statuses.gd:84-85`). Length grows ×1.08/rank; cap 2.5 does not bite at ×1.40.
4. **Visual:** Status aura/link visuals are driven by the stored status `left`, so the longer duration is visible for the same longer time; no size argument to mismatch.
5. **Verdict:** OK

### AXIS_CHAIN_E1
1. **Claim:** All bounce and pierce power +4% per rank (5 ranks = ×1.20 per bounce/pierce hit).
2. **Wiring:** Stat `v3_chain_pierce_power`, inc, no filter (matches any context). Readers: chain hops `game/scripts/combat_propagators.gd:148,184` (context `{element, rune}` at :135); rune pierce `game/scripts/combat_geometry.gd:223,240` (context `{rune, element}` at :216); body bounce `game/scripts/bodies.gd:285,291` and body pierce `game/scripts/bodies.gd:305,309,617` (no ctx passed, `value(stat, 1.0)` default `{}` — still matches the empty filter).
3. **Gameplay:** Each reader computes `(1)*(1+0.04*rank)` and multiplies that hop's damage once (chain: `pow(base,k)*...*cp_mult` at propagators:184, not compounded per hop; body pierce/bolt: only hits after the first, `i>0`/`hit_idx>0`). Direction and scaling correct; no cap on this stat. Minor inconsistency: rune pierce (geometry:240) also boosts its first pierced target, body pierce does not — rune path is more generous, not weaker.
4. **Visual:** Damage per bounce/pierce rises; link/beam VFX endpoints and counts are unchanged, and no size/count promise is made. No mismatch.
5. **Verdict:** OK

### AXIS_CHAIN_E2
1. **Claim:** Piercing towers' bolt pierces +1 more target per rank (2 ranks); piercing rune hits pierce +1 more target per rank.
2. **Wiring:** (a) `body_targets` flat 1, filter `{mechanic: [pierce]}` — reader `game/scripts/bodies.gd:324-329` `_extra_targets(t, mech)` reads `flat("body_targets", {"mechanic": mech})`; called for bounce (:282), split (:296) and pierce (:301), and the pierce filter correctly excludes bounce/split. (b) `v3_rune_pierce_targets` flat 1, no filter — reader `game/scripts/combat_geometry.gd:217-219` adds `flat(...)` (context `{rune, element}` :216) to `max_n`.
3. **Gameplay:** Body pierce: `max_hits = targets + extra` (`game/scripts/bodies.gd:301`) then used by instant `_line(..., max_hits, ...)` (:307, :641-658) or stored on the bolt (:554) and enforced in `step_bolts` (:609, :636). Rune pierce: loop bound `range(1, max_n+1)` (:224) uses the increased `max_n`. +1/rank up to +2, applied to the live target-selection counts.
4. **Visual:** Rune pierce emits one `vfx.link` per hit (`game/scripts/combat_geometry.gd:243`) — count grows with hits. Body bolt: per-hit `vfx.hit` (:633-634) grows, but the beam itself (`vfx.pierce_bolt(from, to, dur, ...)` :573-574) takes no target-count argument and its reach is unchanged; the claim is about targets, not beam length, and each extra target still flashes. No mismatch.
5. **Verdict:** OK

### BLOOD_M
1. **Claim:** Unlocks the Blood rune: sold at the stall, usable in crafting.
2. **Wiring:** No effects; unlock `{type: rune_family, value: blood}`. `game/scripts/meta/faith_tree.gd:164-171` (`build_unlocks`) applies it via `u.apply_unlock("rune_family", v)` → `grant("rune_families", ...)` (`game/scripts/unlocks.gd:122-124`); run snapshot built at `game/scripts/game.gd:398-399`. Blood is not a start family (`game/data/unlocks_v1.json:6-11`).
3. **Gameplay:** Bazaar pools filter the spec rune list through `unlocks.filter("rune", pool)` (`game/scripts/bazaar_v3.gd:939-942`, feeding rune-merchant pools, packs :347-348/:356-367 and castle picks :661-671), which keeps a family iff `rune_open` (`game/scripts/unlocks.gd:181-184,279-284`). Once owned, no crafting gate re-checks `rune_open` (only sales do, e.g. `game/scripts/game.gd:3238-3241`), so a bought Blood rune is craftable. Caveat: the castle stall sells only the picked subset (`game/scripts/bazaar_v3.gd:661-671`), so Blood may come from rune merchants/packs rather than the castle shelf — still "sold at the stall" side of the bazaar.
4. **Visual:** None (content unlock).
5. **Verdict:** OK

### BLOOD_K1
1. **Claim:** Bleed tick damage +6% per rank (5 ranks = +30%).
2. **Wiring:** Stat `damage`, inc, filter `{dot: true, status: bleed}`. Reader `game/scripts/combat.gd:262-266` `mods_damage` → `BuildMods.op_ctx(op, ctx, dot)` (`game/scripts/meta/build_mods.gd:169-173`, dot=true ⇒ status = op params status). Callers: DoT tick `game/scripts/combat_statuses.gd:723` and bleed walk damage `game/scripts/combat.gd:1482`, both with `dot=true`.
3. **Gameplay:** For a bleed op the context is `{dot:true, status:"bleed", ...}` so inc sums to `0.06*rank` and tick/walk damage is multiplied by that. Rupture bursts are not ticks and use `dot=false` (`game/scripts/combat_statuses.gd:238`), so they correctly do not get this bonus. No cap issue (`damage` cap 5.0).
4. **Visual:** Damage numbers only; bleed tick VFX (`game/scripts/combat.gd:1497`) unchanged in size.
5. **Verdict:** OK

### BLOOD_K2
1. **Claim:** Bleed intensity +1 per rank (2 ranks = +2 max intensity).
2. **Wiring:** Stat `v3_bleed_intensity_add`, flat 1, filter `{status: bleed}`. Reader `game/scripts/combat_statuses.gd:449-455` `bleed_max_int`: `mi = max_int + flat("v3_bleed_intensity_add", {"status": "bleed"})` (itself guarded by `status == "bleed"` in the op params).
3. **Gameplay:** `mi` is the cap used by `dot_intensify` (`game/scripts/combat_statuses.gd:461,469`: `v.int = mini(mi, v.int+1)`) and by bleed walk damage via `effects.effective(e, int, b_mi)` (`game/scripts/combat.gd:1480-1481`). Higher `int` raises per-tile/tick damage through the `int_step` factor (`game/scripts/combat_statuses.gd:718`, `game/scripts/combat.gd:1481`). Native Blood max_int is 2–5 by grade (`game/data/rune_mechanics_v1.json:2917-2944`), so +2 is a real increase, live-read each intensify (not a stale copy).
4. **Visual:** Higher intensity is shown through the bleed status/stacks visuals driven by the record; no separate size call promises a bigger effect. No mismatch.
5. **Verdict:** OK

### BLOOD_N1
1. **Claim:** Rupture threshold −25% (1 rank).
2. **Wiring:** Stat `v3_rupture_threshold_mult`, more −0.25, filter `{rune: blood}`. Readers, all passing rune context: threshold counter `game/scripts/combat_statuses.gd:222-224` (`{"rune": o.rune or "blood"}`); DoT intensity `game/scripts/combat_statuses.gd:464-467` and rupture-every `game/scripts/combat_statuses.gd:478-479` (`{"rune": v.op.rune or "blood"}`). Non-blood runes are excluded by the filter (the `"blood"` default only applies when the op carries no rune key at all).
3. **Gameplay:** `value` = ×0.75, then integerised: `maxi(2, floori(thr*0.75))` (counter/intensity) or `maxi(1, floori(every*0.75))` (rupture_every). For native Blood G4 (max_int 4, rupture present) 4→3 is exactly −25%; G5 (max_int 5) 5→3 is −40%; a threshold of 2 stays 2 (min-2 floor). Direction correct and rank-1 only by design; rounding deviations are small-threshold artefacts, consistent with the test at threshold 4 (`game/tests/test_v3_stats.gd:378-392`).
4. **Visual:** Rupture burst VFX (`game/scripts/combat_statuses.gd:492`, fixed size 1.2) fires more often because the threshold is lower; size is not promised to change.
5. **Verdict:** OK

### BLOOD_KEY
1. **Claim:** Bleed only ticks while the enemy walks, but deals ×2 damage.
2. **Wiring:** (a) `v3_bleed_move_only` flag → flat 1 by `game/scripts/meta/faith_tree.gd:148-150`, filter `{status: bleed}`; reader `game/scripts/combat.gd:1460-1464` `has_entry("v3_bleed_move_only", {"status": "bleed"})` in `_after_move`. (b) `damage` more +1.0, filter `{dot: true, status: bleed}` via `mods_damage` (`game/scripts/combat.gd:1482`, `game/scripts/combat_statuses.gd:723`).
3. **Gameplay:** When owned, a bleed move segment is skipped entirely if the move was forced (push/pull) or `dist <= 0` or `speed_factor <= 0` (frozen/stunned/etc.) — `continue` at `game/scripts/combat.gd:1463-1464`, before damage, tick VFX and intensify. Natural walking segments pass and their damage is multiplied by `(1+1.0)=2.0` through mods_damage. That is exactly the claimed trade; note the time-based DoT tick path would also double if a bleed ever ticked in time, but bleed is movement-carried here.
4. **Visual:** Skipped segments also skip the per-step `vfx.tick` at `game/scripts/combat.gd:1497` (it sits after the gate), and walking segments keep the same per-tile tick cadence at double damage — visuals and gameplay agree.
5. **Verdict:** OK

### POISON_M
1. **Claim:** Unlocks the Poison rune: sold at the stall, usable in crafting.
2. **Wiring:** Unlock `{type: rune_family, value: poison}` → `game/scripts/meta/faith_tree.gd:164-171` → `game/scripts/unlocks.gd:122-124`; snapshot at `game/scripts/game.gd:398-399`. Poison is not a start family (`game/data/unlocks_v1.json:6-11`) and exists in the spec pool (`game/data/rune_mechanics_v1.json:1736`).
3. **Gameplay:** Same verified path as BLOOD_M: bazaar `_open_rune_families()` filters by `rune_open` (`game/scripts/bazaar_v3.gd:939-942`; `game/scripts/unlocks.gd:181-184,279-284`), feeding rune-merchant pools/packs/castle picks; owned runes face no further crafting gate. Castle-shelf subset caveat as for BLOOD_M (`game/scripts/bazaar_v3.gd:661-671`).
4. **Visual:** None (content unlock).
5. **Verdict:** OK

### POISON_K1
1. **Claim:** Poison tick damage +6% per rank (5 ranks = +30%).
2. **Wiring:** Stat `damage`, inc, filter `{dot: true, status: poison}`. Reader `game/scripts/combat.gd:262-266` via `op_ctx` (`game/scripts/meta/build_mods.gd:169-173`); tick caller `game/scripts/combat_statuses.gd:723` with `dot=true`.
3. **Gameplay:** Context `{dot:true, status:"poison"}` matches, inc = `0.06*rank`, tick damage multiplied accordingly, in the same single `value()` call that also combines POISON_KEY's ×0.7 more (no double application of this node). Cap 5.0 not binding.
4. **Visual:** Damage numbers only; poison tick VFX (`game/scripts/combat_statuses.gd:741`) size unchanged, none promised.
5. **Verdict:** OK

### POISON_K2
1. **Claim:** Poison max stacks +1 per rank (2 ranks = +2).
2. **Wiring:** Stat `dot_max_stacks`, flat 1, filter `{status: poison}`. Reader `game/scripts/combat.gd:283`: in `mods_status_params`, for DoT statuses, `q["extra_max_stacks"] += flat("dot_max_stacks", c)` where `c.status = s` (`game/scripts/combat.gd:278-283`).
3. **Gameplay:** Patched params reach `apply_dot`, where `max_st = dot_max_stacks(p) = max_stacks + extra_max_stacks` (`game/scripts/combat_statuses.gd:278,382-383`); the record stores `max_st` when it differs (:304), reapplication only grows it (:333-334), and tick damage caps stacks at `maxi(dot_max_stacks(p), max_st)` (:713). New applications genuinely stack higher; ranks scale linearly.
4. **Visual:** Extra stacks are visible as poison stack visuals driven by the record; no size argument. No mismatch.
5. **Verdict:** OK

### POISON_N1
1. **Claim:** A poisoned enemy that dies passes its Poison stacks to 2 nearby enemies (full stacks, per the underlying effect design).
2. **Wiring:** `effect_flag` `poison.plague`, params `{targets: 2}`. Faith conversion puts it in `BuildMods.flags` (`game/scripts/meta/faith_tree.gd:142-144`; `game/scripts/meta/build_mods.gd:43-45`), added at `game/scripts/game.gd:2149`. But the combat reader checks the *spec* effect set: `SpecCombat.fx(cb, "poison.plague")` reads only `game.spec_fx` (`game/scripts/meta/spec_combat.gd:9-19`), built at `game/scripts/game.gd:404` from `unlocks.spec_build` — the faith flag is never merged into `spec_fx.active` (no such merge exists; `game/scripts/meta/spec_effects.gd:44-71` only reads spec-tree/registry flags). Death call site gates on `_spec() != null` (`game/scripts/combat.gd:1224-1226`) — non-null in a live run, but `fx()` is still false.
3. **Gameplay:** In `./game` the spread never fires for a faith-tree-only player: `poison_death` returns at `game/scripts/meta/spec_combat.gd:128-130`. The spreading logic itself is correct if fed the flag — full stacks to `targets` nearest within 1.5 tiles, copies marked `no_spread` (`game/scripts/meta/spec_combat.gd:131-149`), with a `vfx.link` per target (:149). Hidden side-effect when it does fire: ticks ×0.8 via `tick_mult` (`game/scripts/combat_statuses.gd:724-725`), which the faith claim does not mention. **Fixed pending:** `pending/review_fixes.diff:1241-1254` makes `fx/fxp` also read `mods.flags`, and `pending/review_fixes.diff:377-378` un-gates `_poison_death` from `_spec()`; regression test at `pending/review_fixes.diff:2241-2246`.
4. **Visual:** When fed the flag, per-target `vfx.link` at `game/scripts/meta/spec_combat.gd:149` scales with the 2 targets. The fixed-size link is fine (targets, not size, are promised).
5. **Verdict:** FIXED-PENDING — apply the pending `spec_combat` fx/fxp + `_poison_death` changes, and disclose/decide the inherited ×0.8 tick penalty.

### POISON_KEY
1. **Claim:** Poison shreds armour by 0.02 per stack; poison damage ×0.7.
2. **Wiring:** (a) `v3_poison_acid_shred` flat 0.02, filter `{status: poison}` — readers `game/scripts/combat_statuses.gd:250-254` (`_dot_acid`, `flat(..., {"status":"poison"})`, stored on the record :300-301/:323-324) and live read in `game/scripts/enemy.gd:716-723` `effective_armor`. (b) `damage` more −0.3, filter `{dot:true, status:poison}` via `mods_damage` at `game/scripts/combat_statuses.gd:723`.
3. **Gameplay:** Armour: `acid += stacks * max(per_stack_poison, stored_acid_shred)` (`game/scripts/enemy.gd:721-723`) — the two sources are combined with `max`, not summed, so no double counting; result clamped to `[0, armor_cap]` (:724), so shred beyond 0 armour is wasted (expected). Damage: single `value()` call gives ×0.7 on poison ticks. Both halves match the claim (POISON_K1's inc combines in the same call).
4. **Visual:** Armour shred has no dedicated growing VFX (status skin/inspector reflect effective armour); tick VFX unchanged while damage numbers drop ×0.7 — no size/count promise broken.
5. **Verdict:** OK

### VOLCANO_M
1. **Claim:** Unlocks the Volcano rune: sold at the stall, usable in crafting.
2. **Wiring:** Unlock `{type: rune_family, value: volcano}` → `game/scripts/meta/faith_tree.gd:164-171` → `game/scripts/unlocks.gd:122-124`; snapshot at `game/scripts/game.gd:398-399`. Volcano is not a start family (`game/data/unlocks_v1.json:6-11`) and exists in the spec (`game/data/rune_mechanics_v1.json:3507`).
3. **Gameplay:** Same verified path as BLOOD_M: bazaar filter `game/scripts/bazaar_v3.gd:939-942` via `rune_open` (`game/scripts/unlocks.gd:181-184,279-284`); owned runes are craftable with no re-gate. Castle-shelf subset caveat as for BLOOD_M.
4. **Visual:** None (content unlock).
5. **Verdict:** OK

### VOLCANO_K1
1. **Claim:** Volcano runes' ground-field duration +6% per rank (5 ranks = ×1.30).
2. **Wiring:** Stat `field_duration`, inc, filter `{rune: volcano}`. Readers: `game/scripts/combat_fields.gd:150-153` `make_field` and `game/scripts/combat.gd:1356-1359` `_drop_trailing_strip`, both with context `{"rune": o.rune, "kind": p.kind}` — the rune key is present, so the filter matches volcano field ops.
3. **Gameplay:** `fdur *= (1 + 0.06*rank)` and the field is stored with `left = dur = fdur` (`game/scripts/combat_fields.gd:158`), so ticks run longer. Scope note: the native volcano kit's only ground field is the lava pool (`kind: lava_pool`, `dur: $pool_dur`, `game/data/rune_mechanics_v1.json:3578-3592`, grades 4+ per :3540-3545); below G4 there is no volcano ground field for the node to extend, which matches the claim's subject. Cap 3.0 not binding at ×1.30.
4. **Visual:** The lava_pool field node is built from the field record (`game/scripts/vfx.gd:1401-1402,1447-1448`) and its particles/fade use the field's `left/dur` (`game/scripts/vfx/vfx_monitor.gd:689-699`), so the longer-lived field is visible for the longer duration; radius is untouched (not claimed).
5. **Verdict:** OK

### VOLCANO_K2
1. **Claim:** Volcano runes' damage +6% per rank (5 ranks = +30%) — read broadly, all volcano damage.
2. **Wiring:** Stat `damage`, inc, filter `{rune: volcano}` via `mods_damage`/`op_ctx` (`game/scripts/combat.gd:262-266`; `game/scripts/meta/build_mods.gd:169-173`, rune = `op.rune`). Damage-payload caller `game/scripts/combat.gd:615`.
3. **Gameplay:** Main lava Damage ops and splash natives carry `rune: volcano` (propagator natives preserve it: `game/scripts/combat_propagators.gd:653`), so blob and splash damage get ×(1+0.06*rank). But pool-field ticks do not: `make_field` rebuilds native field ops as `{family, uid, params, slots}` with **no rune key** (`game/scripts/combat_fields.gd:142-145`), so `op_ctx.rune == ""`, the volcano filter fails, and `pool_dps` (G4+: `game/data/rune_mechanics_v1.json:3544,3585-3591`) is never boosted. Partial effect, not full-scope as claimed.
4. **Visual:** Boosted paths only change damage numbers; pool ticks look identical but also hit at the unboosted value — the mismatch is numeric, not a VFX size issue.
5. **Verdict:** WEAK — preserve `rune`/`grade` when rebuilding field natives in `combat_fields.gd` make_field (mirror `combat_propagators.gd:653`).

### VOLCANO_N1
1. **Claim:** Volcanoes throw 1 more lava splash per call.
2. **Wiring:** Stat `v3_volcano_extra_splash`, flat 1, filter `{rune: volcano}`. Readers: native tower `game/scripts/tower.gd:892` (`blobs = P.blobs + flat(..., {"rune":"volcano"})`) and grafted minis `game/scripts/minis.gd:232` (same context).
3. **Gameplay:** Tower loop runs `for i in blobs` (`game/scripts/tower.gd:897-906`), minis `for i in count` (`game/scripts/minis.gd:237-252`); extra blobs beyond the first also carry `extra_blobs` slot ops in addition to the base hits. Targets cycle `near[i % near.size()]`, so with one enemy in reach the extra splash re-hits it — still +1 splash of damage per call as claimed. Ranks = 1.
4. **Visual:** One `vfx.lava_blob` projectile per blob (`game/scripts/tower.gd:901`; `game/scripts/minis.gd:246`) plus one `vfx.eruption` per call (:889/:229) — the extra blob is visibly thrown. No mismatch.
5. **Verdict:** OK

### VOLCANO_KEY
1. **Claim:** Volcanoes become permanent; call interval ×2.
2. **Wiring:** Stat `v3_volcano_permanent`, flag→flat 1 with params `{period_mult: 2.0}`, filter `{rune: volcano}` (`game/scripts/meta/faith_tree.gd:145-150` keeps params; `entry_params` at `game/scripts/meta/build_mods.gd:141-148`). Native reader `game/scripts/tower.gd:863-884`: `has_entry(..., {"rune":"volcano"})`, period from `entry_params(...).period_mult`.
3. **Gameplay:** Native volcano tower: `entity.left` is not decremented and expiry is skipped when permanent (:865-868), and `entity.next = P.period * perm_mult / ...` with perm_mult 2.0 (:883-884) — permanent, interval ×2, exactly as claimed. **Grafted volcano summons are missed:** the minis path always decrements `m.left` and removes on expiry (`game/scripts/minis.gd:207-213`), and its interval at `game/scripts/minis.gd:219` never applies `period_mult`. A volcano grafted onto another host therefore neither becomes permanent nor slows its calls.
4. **Visual:** Native path matches: the summon node is never unsummoned (expiry branch skipped, `game/scripts/tower.gd:868-873`) and `vfx.eruption` (:889) fires at the doubled period. Grafted path shows the volcano expiring on schedule — visual/gameplay both contradict the claim there.
5. **Verdict:** WEAK — mirror the permanent + period_mult check in the `minis.gd` volcano branch (:208, :219).

### METEOR_M
1. **Claim:** Unlocks the Meteor rune: sold at the stall, usable in crafting.
2. **Wiring:** Unlock `{type: rune_family, value: meteor}` → `game/scripts/meta/faith_tree.gd:164-171` → `game/scripts/unlocks.gd:122-124`; snapshot at `game/scripts/game.gd:398-399`. Meteor is not a start family (`game/data/unlocks_v1.json:6-11`) and exists in the spec (`game/data/rune_mechanics_v1.json:3180`).
3. **Gameplay:** Same verified path as BLOOD_M: bazaar filter `game/scripts/bazaar_v3.gd:939-942` via `rune_open` (`game/scripts/unlocks.gd:181-184,279-284`) for rune merchants/packs/castle picks; owned Meteor runes are craftable with no re-gate. Castle-shelf subset caveat as for BLOOD_M.
4. **Visual:** None (content unlock).
5. **Verdict:** OK

REPORT COMPLETE
