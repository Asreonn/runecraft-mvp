# Effects audit — chunk 05 (run v3 artifacts / faith tree)

| id | verdict | one-line reason |
| --- | --- | --- |
| ICE_N1 | BROKEN | Works below ice G4, but at G4/G5 the native frozen-death shards fire as well: 6 shards instead of the claimed 3. |
| ICE_KEY | WEAK | Freeze duration is really halved, but the −3 cold threshold is floored back to the native 1–2 threshold, i.e. no change for native ice. |
| WATER_ROOT | OK | Water is a start-open root and in the starting rune families; bazaar/castle pools include it (limit 8 ≥ 4 starters). |
| WATER_K1 | OK | `status_duration` with filter `status=wet` is applied to wet's `dur` on the non-DoT status path, +8%/rank. |
| WATER_K2 | OK | `damage` inc with filter `rune=water, dot=false` matches native water Damage ops via `op_ctx`. |
| WATER_K3 | OK | Head-amp bonus is multiplied by 1.15/rank (max ×1.30 on the pressure component only). |
| WATER_N1 | OK | Decompression radius is multiplied by 1.4 and the same value picks targets and draws the splash ring. |
| WATER_KEY | OK | Every water Damage hit wets, drops a wet+conductive field, and all water-rune damage gets ×0.6. |
| ELECTRIC_ROOT | OK | Electric is a start-open root and in the starting rune families; pools include it like water. |
| ELECTRIC_K1 | OK | `damage` inc with filter `element=electric, dot=false` matches electric Damage ops via `op_ctx`. |
| ELECTRIC_K2 | OK | ChainTransfer falloff base gets +4%/rank inc (element=electric context, clamped 0.05–1.5). |
| ELECTRIC_K3 | WEAK | +1/rank works for rune ChainTransfer hops, but body-mechanic bounces (separate `body_targets`) get nothing. |
| ELECTRIC_N1 | OK | First chain hop really delivers to a second distinct target, with its own link VFX. |
| ELECTRIC_KEY | WEAK | Rune-chain bounces ×2 and falloff ×0.7 compound per hop; body bounce count doubles with no falloff penalty there. |
| AXIS_TICK_E1 | OK | Burn/poison time-DoT ticks and bleed movement ticks multiply by `mods_damage(..., dot=true)`. |
| AXIS_TICK_E2 | OK | All DoT (burn/poison/bleed/imprint) durations get ×(1+0.05/rank) at application. |
| AXIS_AREA_E1 | VFX-MISMATCH | Area/field radii grow in gameplay, but the persistent disc-field mesh is a fixed-size plane that does not track `f.r`. |
| AXIS_AREA_E2 | WEAK | Most disc/strip fields last longer, but route-flow fields bypass `field_duration` entirely. |
| AXIS_CONTROL_E1 | WEAK | Covers timed non-DoT statuses, but DoTs, freeze, cold/charge counters and direct stuns bypass `status_duration`. |
| AXIS_CONTROL_E2 | OK | Slow `pct` (and `slow_pct`) is multiplied by 1.03/rank under a `status=slow` context. |

Shared wiring used below: faith ranks become build-mod entries with `value = per_rank × rank`, flags converted to flat 1 with filter/params preserved (`game/scripts/meta/faith_tree.gd:145`, `game/scripts/meta/faith_tree.gd:146`, `game/scripts/meta/faith_tree.gd:148`); run v3 merges them in `sync_build` (`game/scripts/game.gd:2149`); `BuildMods.value` computes `(base+flat)×(1+Σinc)×Π(1+more)` then caps (`game/scripts/meta/build_mods.gd:100`, `game/scripts/meta/build_mods.gd:102`, `game/scripts/meta/build_mods.gd:105`), and a filter key missing from the caller context never matches (`game/scripts/meta/build_mods.gd:61`). Caps cited from `game/data/meta/progression_v1.json:125` (`area_radius` ≤2.5), `game/data/meta/progression_v1.json:129` (`field_radius` ≤2.0), `game/data/meta/progression_v1.json:133` (`field_duration` ≤3.0), `game/data/meta/progression_v1.json:137` (`dot_duration` ≤3.0), `game/data/meta/progression_v1.json:141` (`status_duration` ≤2.5), `game/data/meta/progression_v1.json:149` (`damage` ≤5.0). The pending diff contains no fix for any item in this chunk (the `v3_chain_bounces_mult` lines there are unchanged context in `bodies.gd`).

### ICE_N1
1. Claim: a frozen enemy that dies bursts into 3 shards, each hitting for half (the hit).
2. Wiring: stat `v3_frozen_death_shards`, kind flag, filter `element=ice`, params `count=3, hit_mult=0.5` (`game/data/meta/faith_tree_v1.json:604`). Read only in `on_frozen_death_shards` via `has_entry(..., {"element":"ice"})` and `entry_params` (`game/scripts/v3_artifacts.gd:524`, `game/scripts/v3_artifacts.gd:526`), called from `kill()` (`game/scripts/combat.gd:1229`). The hardcoded `{"element":"ice"}` context matches the filter. Gate: enemy must still be frozen at death, `now < e.frozen_until` (`game/scripts/v3_artifacts.gd:524`).
3. Gameplay: damage = first depth-0 Damage amount of the freezing tower (fallback: ice grade hit) × `event_power(owner)` × 0.5 (`game/scripts/v3_artifacts.gd:531`, `game/scripts/v3_artifacts.gd:538`), where `event_power` is pace × body power mult (`game/scripts/combat.gd:1908`). It is not half of the actual killing hit (no crit/`mods_damage`/artifact multipliers of that hit). It attempts exactly 3 targets within 1.5 tiles (`game/scripts/v3_artifacts.gd:542`); shards with no neighbour are wasted. Double application: at ice G4/G5 the cold op itself carries `shards=3` (`game/data/rune_mechanics_v1.json:1150`, cumulative grade merge `game/scripts/rune_lib.gd:387`), so the native frozen-death loop (`game/scripts/combat.gd:1179`, `game/scripts/combat.gd:1188`, damage `shard_dmg` at `game/scripts/combat.gd:1198`) fires **and** this hook fires — up to 6 shard hits, not 3.
4. Visual: matches gameplay shard-for-shard — one `vfx.shard` per attempt/target (`game/scripts/v3_artifacts.gd:545`, `game/scripts/v3_artifacts.gd:548`) and likewise the native burst (`game/scripts/combat.gd:1197`). No size argument exists; count is the loop count. The mismatch is against the claim (3), not between hitbox and VFX.
5. Verdict: BROKEN — suppress the native `frozen_by` shards when this entry is owned (or vice versa), so the total is 3.

### ICE_KEY
1. Claim: freeze needs 3 fewer Cold stacks; freezes last half as long.
2. Wiring: `threshold_reduce` flat 3, filter `status=cold` (`game/data/meta/faith_tree_v1.json:637`); read in `mods_threshold` with ctx `{status, element, rune}` (`game/scripts/combat.gd:339`), called from the cold branch of `mods_status_params` (`game/scripts/combat.gd:309`). `v3_freeze_duration` more −0.5, filter `element=ice` (`game/data/meta/faith_tree_v1.json:645`); read in `freeze()` with ctx `{element, rune, status=frozen}` (`game/scripts/combat_statuses.gd:510`). Both contexts match their filters.
3. Gameplay: duration part is exact: more −0.5 → ×0.5 (`game/scripts/meta/build_mods.gd:100`), applied before `frozen_until` is set (`game/scripts/combat_statuses.gd:522`). Threshold part is capped away for native ice: `lowered = mini(thr, maxi(thr−k, maxi(2, per_hit+1)))` (`game/scripts/combat.gd:342`), while native cold thresholds are 2 at G3 (`game/data/rune_mechanics_v1.json:1143`) and 1 at G5 (`game/data/rune_mechanics_v1.json:1156`) — so −3 changes nothing (a grafted threshold-3 cold only drops to 2, i.e. −1).
4. Visual: freeze VFX receives the halved duration: `vfx.freeze(e, dur)` after the modifier (`game/scripts/combat_statuses.gd:510`, `game/scripts/combat_statuses.gd:527`). Threshold stacks have no sized VFX call; no mismatch.
5. Verdict: WEAK — let this keystone lower the floor (e.g. floor 1 for this entry) or raise native cold thresholds so the −3 is reachable.

### WATER_ROOT
1. Claim: unlocks the Water rune — sold at the stall, usable in crafting.
2. Wiring: node `unlock {rune_family: water}`, `start_open: true`, cost 0 (`game/data/meta/faith_tree_v1.json:661`, `game/data/meta/faith_tree_v1.json:673`, `game/data/meta/faith_tree_v1.json:677`). `build_unlocks` starts from `starting()` then applies owned rune-family unlocks (`game/scripts/meta/faith_tree.gd:165`, `game/scripts/meta/faith_tree.gd:171`); `apply_unlock("rune_family")` grants into `rune_families` (`game/scripts/unlocks.gd:124`); pools filter via `rune_open` (`game/scripts/unlocks.gd:181`, `game/scripts/unlocks.gd:284`).
3. Gameplay: water is already in the legacy starting families (`game/data/unlocks_v1.json:8`), and the root is start-open, so the unlock is redundant in run v3 — but the promised state holds from run start. Bazaar `_open_rune_families` is the unlock-filtered pool (`game/scripts/bazaar_v3.gd:939`), castle picks are sliced to `rune_limit` 8 (`game/scripts/bazaar_v3.gd:671`, `game/data/merchants_v4.json:6`) so all 4 starters fit at run start; castle buying gates on that list in run v3 (`game/scripts/game.gd:3238`). Crafting uses owned runes; locks "only stop NEW content" (`game/scripts/unlocks.gd:7`).
4. Visual: none (no combat effect); nothing to mismatch.
5. Verdict: OK — claim true from run start (root + starting set are doubly redundant, harmless).

### WATER_K1
1. Claim: Wet duration +8%/rank (×1.40 at rank 5, additive inc).
2. Wiring: `status_duration` inc 0.08, filter `status=wet`. Read in `mods_status_params`: non-DoT branch computes `f = value("status_duration", 1.0, c)` with `c.status = s` and multiplies `q.dur` (`game/scripts/combat.gd:278`, `game/scripts/combat.gd:286`, `game/scripts/combat.gd:291`). Wet is not in `DOTS` (`game/scripts/combat_statuses.gd:13`), so it takes this branch; every status application passes through `apply_status` → `mods_status_params` (`game/scripts/combat_statuses.gd:23`), and the wet record stores the patched `p.dur` as `left` (`game/scripts/combat_statuses.gd:74`).
3. Gameplay: exactly ×(1+0.08·rank) on wet duration (cap 2.5 not reached by this node alone). Also applies to wet from Flood fields and wet-ground fields since they go through the same `apply_status`.
4. Visual: no sized VFX call at application; the wet status visual/badge is driven by the record's remaining `left` (`game/scripts/vfx/status_skin.gd:181`, `game/scripts/vfx/status_skin.gd:231`), so a longer wet visibly lasts longer. No mismatch.
5. Verdict: OK.

### WATER_K2
1. Claim: water runes' damage +6%/rank (×1.30 at rank 5), hits only (filter has `dot=false`).
2. Wiring: `damage` inc 0.06, filter `{rune: water, dot: false}`. Read in `mods_damage` via `BuildMods.op_ctx(op, ctx, dot)` (`game/scripts/combat.gd:262`, `game/scripts/combat.gd:266`); `op_ctx` supplies `dot`, `element`, `rune` from the op (`game/scripts/meta/build_mods.gd:169`). Caller is the Damage branch: `hit_amount *= mods_damage(o, ctx, false)` (`game/scripts/combat.gd:615`). Native water hit op has `rune` water / `element` water (`game/data/rune_mechanics_v1.json:2060`).
3. Gameplay: native water Damage ops (and water-rune grafted Damage ops wherever hosted) get ×(1+0.06·rank); DoT ticks call with `dot=true` and are excluded by the filter. Decompression splash damage is derived from the already-boosted hit amount, not re-multiplied.
4. Visual: damage numbers come from the boosted `amount` in `deal` (`game/scripts/combat.gd:1094`); no sized VFX is promised by a damage-% node. No mismatch.
5. Verdict: OK.

### WATER_K3
1. Claim: Water Pressure (hydrostatic head) damage +15%/rank (×1.30 at rank 2).
2. Wiring: `v3_hydrostatic_head_damage` inc 0.15, filter `rune=water`. Read at `game/scripts/combat.gd:590`: `value("v3_hydrostatic_head_damage", head_amp, {"rune": head_reader.rune})`, inside the direct-hit/gen-0/no-mini head-reader selection (`game/scripts/combat.gd:576`). Context matches when the HeadReader op is water's (native G3+ hydrostatic head, `game/data/rune_mechanics_v1.json:2042`).
3. Gameplay: only the head-amp **component** scales: `head_amp = head_rate × wet_head` becomes ×1.15/rank, then `amount *= 1+amp` in `deal` (`game/scripts/combat.gd:588`, `game/scripts/combat.gd:1001`). E.g. amp 0.20 → 0.26 at rank 2, i.e. total-hit multiplier 1.20 → 1.26, not +30% total damage. Below G3 (no HeadReader) or without wet_head it does nothing, which is inherent to the mechanic. It stacks multiplicatively with WATER_K2 because that is applied to `hit_amount` before `deal` (`game/scripts/combat.gd:615`).
4. Visual: no sized VFX; the effect shows only as larger damage numbers. No mismatch.
5. Verdict: OK — matches the claim if "Water Pressure damage" means the pressure bonus component, which is how the code defines it; note the smaller total-hit effect.

### WATER_N1
1. Claim: water discharge radius ×1.4.
2. Wiring: `area_radius` more +0.4, filter `rune=water`. Two readers: generic area families via `mods_area_params` ctx `{rune, family}` (`game/scripts/combat.gd:325`), and water's actual discharge — Decompression — in `_decompress`: `value("area_radius", dec_r, {"rune": burst.rune or "water", "family":"Decompression"})` (`game/scripts/combat.gd:1109`). Both contexts match `rune=water`.
3. Gameplay: `dec_r` is multiplied by 1.4 (cap 2.5 not hit: G4 0.7→0.98, G5 1.2→1.68 from `game/data/rune_mechanics_v1.json:2048`/`game/data/rune_mechanics_v1.json:2054`) and that same `dec_r` is the `radius_squared` used to pick decompression targets (`game/scripts/combat.gd:1110`, `game/scripts/combat.gd:1124`). Below G4 there is no decompression op, so the node is inert until the mechanic exists. With AXIS_AREA_E1 the factors multiply (more × inc), as designed by `BuildMods`.
4. Visual: matches — `vfx.area(..., dec_r, ...)` uses the identical variable (`game/scripts/combat.gd:1113`), and `vfx.area` scales its ring by `R = r×2` (`game/scripts/vfx.gd:792`, `game/scripts/vfx.gd:799`).
5. Verdict: OK.

### WATER_KEY
1. Claim: every water hit soaks and leaves a Conductive trail; water damage ×0.6.
2. Wiring: `v3_water_flood_trail` flag, filter `rune=water`, plus `damage` more −0.4, filter `rune=water`. Caller: Damage branch calls `on_water_hit` when `o.rune == "water"` (`game/scripts/combat.gd:648`), after `deal`. The hook re-checks `has_entry(..., {"rune":"water"})` (`game/scripts/v3_artifacts.gd:592`). The ×0.6 goes through `mods_damage`/`op_ctx` (`game/scripts/combat.gd:615`).
3. Gameplay: direct wet (dur 3.0, through `apply_status`, so duration nodes apply) on the hit enemy if alive (`game/scripts/v3_artifacts.gd:598`); a `conductive_trail` field is dropped at the enemy tile on **every** water Damage delivery, with `r = 0.6 × field_radius(rune=water, kind=conductive_trail)` and `dur = 3.0 × field_duration(...)` (`game/scripts/v3_artifacts.gd:600`, `game/scripts/v3_artifacts.gd:602`), ticking wet+conductive natives (`game/scripts/v3_artifacts.gd:594`); repeat hits in the same cell merge/refresh the field (`game/scripts/combat_fields.gd:189`). Damage penalty: ×0.6 on all water-rune Damage ops (and water-rune DoT ticks, since that filter has no `dot` key), exactly as data says. Kills still drop the trail because the field is added regardless of `e.alive` (`game/scripts/v3_artifacts.gd:598` vs `game/scripts/v3_artifacts.gd:602`).
4. Visual: the trail is a real ground field, drawn by `field_start` (`game/scripts/vfx.gd:1383`) with tick FX radius `R = f.r×2` (`game/scripts/vfx.gd:1380`). Caveat shared with AXIS_AREA_E1: the persistent disc mesh itself is a fixed 1.9-unit plane (`game/scripts/vfx.gd:1411`), so its size does not track `f.r` — the tick burst does. The trail is clearly visible; its exact radius is not faithfully drawn.
5. Verdict: OK — gameplay does exactly what is claimed; only the generic disc-field drawing caveat applies (scored under AXIS_AREA_E1).

### ELECTRIC_ROOT
1. Claim: unlocks the Electric rune — sold at the stall, usable in crafting.
2. Wiring: node `unlock {rune_family: electric}`, `start_open: true`, cost 0 (`game/data/meta/faith_tree_v1.json:853`, `game/data/meta/faith_tree_v1.json:865`, `game/data/meta/faith_tree_v1.json:869`). Same path as WATER_ROOT: `build_unlocks` (`game/scripts/meta/faith_tree.gd:165`, `game/scripts/meta/faith_tree.gd:171`) → `grant("rune_families", ...)` (`game/scripts/unlocks.gd:124`) → pool filters (`game/scripts/unlocks.gd:284`).
3. Gameplay: electric is in the starting families (`game/data/unlocks_v1.json:9`) and the root is start-open, so it is open from run start, redundant like WATER_ROOT. Bazaar open pool and castle limit 8 (`game/scripts/bazaar_v3.gd:939`, `game/data/merchants_v4.json:6`) include it among the 4 starters; castle purchase gates on the castle list in run v3 (`game/scripts/game.gd:3238`); owned runes remain craftable (`game/scripts/unlocks.gd:7`).
4. Visual: none.
5. Verdict: OK — promise holds from run start.

### ELECTRIC_K1
1. Claim: electric hits' damage +6%/rank (×1.30 at rank 5), hits only.
2. Wiring: `damage` inc 0.06, filter `{element: electric, dot: false}`. Read via `mods_damage` + `op_ctx` (`game/scripts/combat.gd:266`, `game/scripts/meta/build_mods.gd:171`): `element` comes from the Damage op's `params.element` (native electric hit: `game/data/rune_mechanics_v1.json:1478`) falling back to ctx element. Caller (`game/scripts/combat.gd:615`) passes `dot=false`; DoT ticks pass `true` and are excluded.
3. Gameplay: all electric-element Damage deliveries get the inc — including chain-hop deliveries, whose Damage ops are re-run through the Damage branch — on top of the chain falloff scaling. No cap issue (damage cap 5.0). Filter is by element, so a grafted non-electric op recolored to electric also benefits; that matches the "electric hits" wording.
4. Visual: damage numbers from boosted amount (`game/scripts/combat.gd:1094`); no sized VFX promised. No mismatch.
5. Verdict: OK.

### ELECTRIC_K2
1. Claim: electric bounces' power +4%/rank.
2. Wiring: `v3_chain_hop_power` inc 0.04, filter `element=electric`. Read in `_chain_transfer`: `base = clampf(value("v3_chain_hop_power", base, fctx), 0.05, 1.5)` with `fctx = {element: el, rune: p.rune}` (`game/scripts/combat_propagators.gd:135`, `game/scripts/combat_propagators.gd:144`). `el` is the carried Damage element (`game/scripts/combat_propagators.gd:619`), electric for native electric chains.
3. Gameplay: `base` is P.power, the per-hop falloff factor; hop damage uses `pow(base, k)` (`game/scripts/combat_propagators.gd:184`). So +20% at rank 5 on the falloff factor means hop 1 ×1.20, hop 2 ×1.44, hop 3 ×1.73 relative — compounding beyond"+4% per hop dealt" if read that way, but exact for the stat as coded. Body-mechanic bounces are a different system: their falloff `f` and `power×pow(f,k+1)` (`game/scripts/bodies.gd:280`, `game/scripts/bodies.gd:291`) never read this stat (only `v3_chain_pierce_power` there).
4. Visual: each hop draws a `vfx.link` (`game/scripts/combat_propagators.gd:191`); power itself has no size. The number of links is unchanged by power. No mismatch.
5. Verdict: OK for rune ChainTransfer (the stat's named system); body falloff is a separate mechanic and untouched.

### ELECTRIC_K3
1. Claim: all bounces +1 per rank (+2 at rank 2).
2. Wiring: `chain_bounces` flat 1, no filter. Read in `SpecCombat.chain_mods`: `hops_add += int(bm.flat("chain_bounces"))` with no context (`game/scripts/meta/spec_combat.gd:243`); empty filter matches everything (`game/scripts/meta/build_mods.gd:116`). Applied in `_chain_transfer` only when `hops > 0` (`game/scripts/combat_propagators.gd:137`).
3. Gameplay: rune chains with base hops ≥1 (electric G2+ `chain` 2–5, `game/data/rune_mechanics_v1.json:1450`) really get +1/rank, floored at `min_hops`. G1 electric has no chain op, so nothing to add to. Body-mechanic bounces do **not** read `chain_bounces`: they use `body_targets` filtered by mechanic (`game/scripts/bodies.gd:282`, `game/scripts/bodies.gd:329`), so a ricochet-body tower's bounces are unchanged despite "all bounces".
4. Visual: rune hops each spawn a link (`game/scripts/combat_propagators.gd:191`), so extra bounces are visible where they exist. Body bounces draw beams per bounce (`game/scripts/bodies.gd:290`) but their count does not grow — consistent with the missing gameplay, i.e. no visual/gameplay divergence, just missing coverage.
5. Verdict: WEAK — add `chain_bounces` to the body bounce count (or reword to "chain bounces").

### ELECTRIC_N1
1. Claim: electricity's first bounce forks into two targets.
2. Wiring: `v3_chain_first_fork` flag, filter `element=electric`, params `targets=2`. Read in `_chain_transfer` on hop `k==1` only: `has_entry(..., fctx)` and `entry_params(...).targets` (`game/scripts/combat_propagators.gd:208`), same `fctx {element: el, rune}` (`game/scripts/combat_propagators.gd:135`).
3. Gameplay: main first hop delivers as usual; then `fork_n − 1` (=1) extra targets are picked from the original source excluding visited (source, main hop) (`game/scripts/combat_propagators.gd:210`, `game/scripts/combat_propagators.gd:214`), delivered with the **same** hop power and jump payload (`game/scripts/combat_propagators.gd:217`, `game/scripts/combat_propagators.gd:221`). Total first-bounce targets = 2, exactly as claimed; the chain then continues from the main target only (`game/scripts/combat_propagators.gd:223`). If no second enemy is in chain range, the fork fizzles. Caveat: `el` comes from the carried Damage element (`game/scripts/combat_propagators.gd:621`), so a grafted electric chain carrying a non-electric element would miss the filter.
4. Visual: both arcs are drawn — main link (`game/scripts/combat_propagators.gd:191`) and fork link `"çatal ark"` (`game/scripts/combat_propagators.gd:220`). Count matches hits.
5. Verdict: OK.

### ELECTRIC_KEY
1. Claim: bounces ×2; each bounce loses 30% power.
2. Wiring: `v3_chain_bounces_mult` more +1.0 (→×2) and `v3_chain_hop_power` more −0.3 (→×0.7), both unfiltered. Rune chain: hops multiplied at `game/scripts/combat_propagators.gd:140`, hop power at `game/scripts/combat_propagators.gd:145` (clamp 0.05–1.5), with `fctx {element, rune}` — empty filters match. Body bounce: count multiplied at `game/scripts/bodies.gd:284` with no context.
3. Gameplay: rune path — hops are `(base + chain_bounces adds) × 2` because the +adds apply first (`game/scripts/combat_propagators.gd:137`), and falloff base ×0.7 (×0.84 if ELECTRIC_K2 maxed, inc and more multiply). Because hop damage is `pow(base,k)` (`game/scripts/combat_propagators.gd:184`), hop 1 loses 30%, hop 2 loses 51%, hop 3 loses ~66% versus no keystone — stronger than a flat "−30% per bounce" reading. Body path: bounce count doubles but falloff `f` is untouched (`game/scripts/bodies.gd:280`, `game/scripts/bodies.gd:291`), so body bounces get the extra bounces with **no** power penalty.
4. Visual: hop/beam count doubles visibly — rune links (`game/scripts/combat_propagators.gd:191`), body beams (`game/scripts/bodies.gd:290`). Power has no sized VFX. No visual mismatch; the divergence is the missing body-path penalty.
5. Verdict: WEAK — apply the ×0.7 falloff in the body bounce path too (and note the compounding on rune chains).

### AXIS_TICK_E1
1. Claim: all ticks (burn, poison, bleed) damage +4%/rank.
2. Wiring: `damage` inc 0.04, filter `dot=true`. Read in `mods_damage(op, ctx, true)` from both tick paths: time-DoT ticks (`game/scripts/combat_statuses.gd:723`) and bleed movement ticks (`game/scripts/combat.gd:1482`). `op_ctx` passes `dot=true` explicitly (`game/scripts/meta/build_mods.gd:171`), so the bool filter matches; direct hits pass `false` and are excluded.
3. Gameplay: burn/poison/imprint ticks and bleed per-tile ticks all scale ×(1+0.04·rank) (cap 5.0). Imprint also benefits (it is in `DOTS`, `game/scripts/combat_statuses.gd:13`) though the claim lists only burn/poison/bleed — a small extra. Bleed **rupture** bursts are not scaled: they `deal` directly without `mods_damage` (`game/scripts/combat_statuses.gd:493`).
4. Visual: one tick VFX per tick regardless of size (`game/scripts/combat_statuses.gd:741`); damage numbers reflect the boost. No mismatch.
5. Verdict: OK — the three named tick types are covered (rupture burst is a separate burst, not a tick).

### AXIS_TICK_E2
1. Claim: all tick durations +5%/rank.
2. Wiring: `dot_duration` inc 0.05, no filter. Read in the DoT branch of `mods_status_params`: `q.dur *= value("dot_duration", 1.0, c)` (`game/scripts/combat.gd:281`, `game/scripts/combat.gd:282`), where `c` carries status/element/rune/dot. Branch condition is `s in DOTS` = burn/poison/bleed/imprint (`game/scripts/combat_statuses.gd:13`).
3. Gameplay: every DoT application (direct, field-spawned, grafted — all via `apply_status`, `game/scripts/combat_statuses.gd:23`) stores the extended duration, ×(1+0.05·rank), cap 3.0 not reached alone. Non-DoT statuses correctly do not take this stat (they use `status_duration`).
4. Visual: tick VFX repeats for the longer-lived record (`game/scripts/combat_statuses.gd:741`) and the status badge ring reads remaining `left` (`game/scripts/vfx/status_skin.gd:231`). Duration on screen matches gameplay. No mismatch.
5. Verdict: OK.

### AXIS_AREA_E1
1. Claim: all area radius +4%/rank; all ground-field radius +4%/rank.
2. Wiring: `area_radius` inc 0.04 and `field_radius` inc 0.04, unfiltered. Area: `mods_area_params` ctx `{rune, family}` for `AREA_FAMILIES` (`game/scripts/combat.gd:317`, `game/scripts/combat.gd:325`), invoked for every propagator (`game/scripts/combat_propagators.gd:29`). Fields: `make_field` ctx `{rune, kind}` (`game/scripts/combat_fields.gd:151`), trailing strips (`game/scripts/combat.gd:1357`).
3. Gameplay: radius-bearing area families really scale the hit test — e.g. v4 AreaImpact uses `r = P.r` for both candidate filter and delivery (`game/scripts/combat_geometry.gd:159`, `game/scripts/combat_geometry.gd:167`), Ring likewise (`game/scripts/combat_propagators.gd:380`, `game/scripts/combat_propagators.gd:383`), ExpandingRing stores `max_r = P.r` (`game/scripts/combat_geometry.gd:25`). Gaps: route-flow fields bypass both field stats — `make_field` delegates before the mods (`game/scripts/combat_fields.gd:134`) and `CombatRoutes.make_field` uses raw `p.r`/`p.dur` (`game/scripts/combat_routes.gd:341`); Aura radius is not scaled (Aura not in `AREA_FAMILIES`, `game/scripts/combat.gd:317`; raw `r` at `game/scripts/combat_statuses.gd:1002`); TravelingWave length/width are not `r` and are unchanged (`game/scripts/combat_geometry.gd:56`).
4. Visual: VFX-MISMATCH on disc fields. Area bursts are correct (`vfx.area` with `P.r`, `game/scripts/combat_geometry.gd:162`; ring radius from `max_r`, `game/scripts/vfx/vfx_waves.gd:116`). But a disc field's persistent mesh is a fixed 1.9-unit plane (`game/scripts/vfx.gd:1411`) tweened to scale 1 (`game/scripts/vfx.gd:1420`); the per-frame grow factor is `f.r / base_r` (`game/scripts/vfx.gd:1920`) and `base_r` is initialized to the already-modified `f.r` (`game/scripts/combat_fields.gd:173`), so the factor is 1 and the puddle never reflects the +radius. Only the periodic tick burst uses `R = f.r×2` (`game/scripts/vfx.gd:1380`). Strip fields do scale (mesh half-width from `f.r`, `game/scripts/vfx.gd:1499`).
5. Verdict: VFX-MISMATCH — scale the disc field plane by `f.r` (e.g. against a fixed reference radius) in `field_start`.

### AXIS_AREA_E2
1. Claim: all ground-field duration +5%/rank.
2. Wiring: `field_duration` inc 0.05, unfiltered. Read alongside `field_radius` in `make_field` (`game/scripts/combat_fields.gd:152`, `game/scripts/combat_fields.gd:153`) and in trailing-strip creation (`game/scripts/combat.gd:1358`); manual v3 fields also query it (poison trail `game/scripts/v3_artifacts.gd:428`, flood trail `game/scripts/v3_artifacts.gd:601`).
3. Gameplay: disc and strip fields created through `make_field`/trailing/manual paths last ×(1+0.05·rank) (cap 3.0). Route-flow fields bypass it entirely: raw `p.dur` in `CombatRoutes.make_field` (`game/scripts/combat_routes.gd:343`), reached before the mods in `make_field` (`game/scripts/combat_fields.gd:134`). Merging refreshes `left` to at least the new duration (`game/scripts/combat_fields.gd:196`), which is consistent.
4. Visual: field fade/tick FX are driven by `f.left / f.dur` (`game/scripts/vfx.gd:1914`), so longer-lived fields visibly persist longer where the duration is actually extended. No size mismatch for this node; the route-flow subset simply never gets longer.
5. Verdict: WEAK — apply `field_duration` (and radius) inside `CombatRoutes.make_field`.

### AXIS_CONTROL_E1
1. Claim: all status durations +4%/rank.
2. Wiring: `status_duration` inc 0.04, unfiltered. Read only in the **non-DoT** branch of `mods_status_params` (`game/scripts/combat.gd:286`, `game/scripts/combat.gd:291`); DoTs take the `dot_duration` branch instead (`game/scripts/combat.gd:282`).
3. Gameplay: covered — wet, slow, shred, blind, lit, conductive, prime, focus/harvest and status-op stuns (record `left = p.dur` after patching, e.g. `game/scripts/combat_statuses.gd:74`, stun at `game/scripts/combat_statuses.gd:109`). Not covered despite "all": DoT durations (separate AXIS_TICK_E2 by design), freeze duration (separate `v3_freeze_duration`/`effects.duration` path, `game/scripts/combat_statuses.gd:511`), cold/charge counter lifetimes (hardcoded `effects.duration(4.0)`, `game/scripts/combat_statuses.gd:121`, `game/scripts/combat_statuses.gd:140` — not `p.dur`), and direct `stun_until` assignments that bypass ApplyStatus, e.g. Wave stun (`game/scripts/combat_propagators.gd:361`).
4. Visual: status badges fill from the (extended) remaining `left` (`game/scripts/vfx/status_skin.gd:231`), so covered statuses visibly last longer; uncovered ones (freeze/stun visuals) show no change, matching their unchanged gameplay. No hitbox/VFX divergence.
5. Verdict: WEAK — reword to "timed status durations" or route freeze/cold-counter/direct-stun durations through `status_duration`.

### AXIS_CONTROL_E2
1. Claim: slow strength +3%/rank (×1.15 at rank 5).
2. Wiring: `v3_slow_potency` inc 0.03, filter `status=slow`. Read in `mods_status_params` slow branch with ctx `c` whose `status` is the applied status (`game/scripts/combat.gd:292`, `game/scripts/combat.gd:294`) — matches. Second reader: `slow_pct` fields with ctx `{"status":"slow"}` (`game/scripts/combat.gd:304`, `game/scripts/combat.gd:305`) — also matches this node's filter.
3. Gameplay: slow `pct` is multiplied by (1+0.03·rank) at application and clamped to 0.95 (`game/scripts/combat.gd:296`), then stored in the slow record (`game/scripts/combat_statuses.gd:73`). Base slows 0.3–0.5 stay well under the clamp from this node alone. Aura-delivered slows go through ApplyStatus subs and are covered the same way.
4. Visual: no sized VFX call carries potency; the visible effect is slower enemy movement plus the slow status skin, both driven by the stored `pct`/record. No mismatch.
5. Verdict: OK.

REPORT COMPLETE
