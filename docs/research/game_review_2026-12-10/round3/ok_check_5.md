| id | verdict | reason |
|---|---|---|
| WIND_N1 | CONFIRMED-OK | Flag entry reaches `combat_routes.gather` with `{"rune":"wind"}` ctx; wet 1.0 s applied to moved enemies only |
| WIND_KEY | CONFIRMED-OK | Gather `more` +1.0 doubles `gather_dist`; wind `damage` `more` -0.5 halves via `mods_damage` |
| MANA_K2 | CONFIRMED-OK | `damage` inc 0.06/rank ×5 in `op_ctx` (rune=mana) through `mods_damage` |
| MANA_N1 | CONFIRMED-OK | Flat 3, `{"status":"mana_mark"}` ctx matches kill-site ctx; `add_mana` shows +3 floater |
| MANA_KEY | PROBLEM (WEAK) | ×2/spend-5 holds only when wallet ≥5; below that code silently halves hit (net ×1), text unconditional |
| LIGHT_K1 | CONFIRMED-OK | `damage` inc 0.06/rank ×5, rune=light in `op_ctx`, through `mods_damage` |
| LIGHT_K2 | CONFIRMED-OK | `status_duration` inc 0.1/rank ×5, ctx status=blind built in `mods_status_params`, cap 2.5 not hit alone |
| LIGHT_N1 | CONFIRMED-OK | Every 4th root light event: 2 extra `vfx.beam` + full `run_event` = 3 beams total |
| MERCH_K1 | CONFIRMED-OK | Flat +1 `resident_capacity` read by bazaar `capacity()`, enforced in `add_to_stall` |
| MERCH_K2 | CONFIRMED-OK | `trade_open_price` inc -0.05/rank ×5 = ×0.75 in resident `_price` (integer-stone rounding may hide rank 1 on 6-cost types) |
| MERCH_K4 | CONFIRMED-OK | Same flat +1 `resident_capacity` as MERCH_K1, stacks in `flat()` sum |
| MERCH_N1 | CONFIRMED-OK | Flat +1 `extra_merchant` added to visitor count in `on_map_start` (bounded by open non-resident types) |
| MERCH_K6 | CONFIRMED-OK | Same flat +1 `resident_capacity` as MERCH_K1/K4 |
| TOWER_ROOT | CONFIRMED-OK | `start_open` root, `body_group` sentinel+hunter applied by `build_unlocks` |
| TW_MARK_K1 | CONFIRMED-OK | Flat crit_chance 0.01/rank ×5 with body-list ctx in `Crit.values`, crit roll live in fresh runs |
| TW_MARK_M1 | CONFIRMED-OK | `body: piercer` unlock enters `_open_bodies` pool for castle catalogue and merchants |
| TW_MARK_K2 | CONFIRMED-OK | Flat crit_mult 0.05/rank ×5 with body-list ctx in `Crit.values`, snapshot applied to native hits |
| TW_MULTI_M1 | CONFIRMED-OK | `body: ricochet` unlock enters `_open_bodies` pool |
| TW_MULTI_M2 | CONFIRMED-OK | `body: prism` unlock enters `_open_bodies` pool |
| TW_MULTI_M3 | CONFIRMED-OK | `body: current` unlock enters `_open_bodies` pool |
| TW_MULTI_N1 | CONFIRMED-OK | Per-landing stacks to 5, `speed_mult` ×(1+0.05·stacks) while 3 s window live |
| TW_SIEGE_K1 | CONFIRMED-OK | `rune_power` inc 0.02/rank ×5, body-list ctx in `tower._mod` → `power_mult` → `root_ctx` |
| TW_SIEGE_M1 | CONFIRMED-OK | `body: bell` unlock enters `_open_bodies` pool |
| TW_SIEGE_M2 | CONFIRMED-OK | `body: trapper` unlock enters `_open_bodies` pool |
| TW_SIEGE_K2 | CONFIRMED-OK | Same `rune_power` inc as K1; inc sums across both nodes |

### WIND_N1
- Verdict: CONFIRMED-OK
- Evidence: Data `v3_wind_gather_wet` flag, params `wet_s 1.0`, filter rune=wind (`game/data/meta/faith_tree_v1.json:2622-2633`). `faith_tree.mod_entries` converts flag to flat 1 keeping params (`game/scripts/meta/faith_tree.gd:148-151`), injected only in run v3 (`game/scripts/game.gd:2177-2178`). Reader builds `wctx={"rune": op.rune}` defaulting wind (`game/scripts/combat_routes.gd:212`), checks `has_entry` after a successful move (`game/scripts/combat_routes.gd:237-248`), applies wet status with `dur=wet_s`. Wind's own gather op is PathGather (`game/data/rune_mechanics_v1.json:4898-4906`), gather base dist exists from G2 (`game/data/rune_mechanics_v1.json:4851-4855`). Wet is a monitored status aura (`game/scripts/vfx/vfx_monitor.gd:2-6`), so the 1 s wet reaches the screen; the route_gather VFX itself is unchanged in size, the moved position + wet status are the visible change.
- Fix: none.

### WIND_KEY
- Verdict: CONFIRMED-OK
- Evidence: Data two `more` entries: gather_strength +1.0 and damage -0.5, both filter rune=wind (`game/data/meta/faith_tree_v1.json:2654-2670`). Build order `(base+Σflat)×(1+Σinc)×Π(1+more)` (`game/scripts/meta/build_mods.gd:102`) gives gather ×2 and damage ×0.5. Gather reader: `bm.value("v3_wind_gather_strength", gather_dist, wctx)` (`game/scripts/combat_routes.gd:216-218`), applied as the distance cap `minf(|anchor-row|, gather_dist)` (`game/scripts/combat_routes.gd:228`) — cap not in progression caps (`game/data/meta/progression_v1.json:112-189` has no such stat), so ×2 survives. Damage reader: `mods_damage` uses `BuildMods.op_ctx` whose rune is the op's rune (`game/scripts/combat.gd:262-264`, `game/scripts/meta/build_mods.gd:169-173`); wind hit Damage op carries element wind from the same op table (`game/data/rune_mechanics_v1.json:4893-4897`). Damage cap floor is 0.1 (`game/data/meta/progression_v1.json:149-152`), ×0.5 unaffected.
- Fix: none.

### MANA_K2
- Verdict: CONFIRMED-OK
- Evidence: Data `damage` inc 0.06/rank, ranks 5, filter rune=mana (`game/data/meta/faith_tree_v1.json:2753-2761`); scaling `per_rank*r` (`game/scripts/meta/faith_tree.gd:145`) → +30% at rank 5. Read in `mods_damage` with `op_ctx` rune = op rune (`game/scripts/combat.gd:262-264`, `game/scripts/meta/build_mods.gd:171-173`), multiplied into every Damage hit amount (`game/scripts/combat.gd:619`). Damage numbers/accent intensity scale with amount (`game/scripts/vfx.gd:1796-1799`).
- Fix: none.

### MANA_N1
- Verdict: CONFIRMED-OK
- Evidence: Data flat 3 filter status=mana_mark (`game/data/meta/faith_tree_v1.json:2784-2790`). Kill path in `kill()` checks `km_bm.any(...)` and `e.has("mana_mark")`, then `flat(..., {"status":"mana_mark"})` — the exact ctx the filter needs (`game/scripts/combat.gd:1235-1240`); statuses are still iterated in the same death block (`game/scripts/combat.gd:1212-1228`). `e.has` is evaluated before spreads in the same function. Payout goes through `game.add_mana` which emits a `+3` floater for amounts ≥1 (`game/scripts/game.gd:2220-2227`), so the bonus is visible at the corpse. Rank is 1, value 3 matches text.
- Fix: none.

### MANA_KEY
- Verdict: PROBLEM (WEAK)
- Evidence: Data flag `mana_per_hit 5` + `damage` more +1.0 filter rune=mana (`game/data/meta/faith_tree_v1.json:2811-2830`); player text is unconditional: "Mana runes spend 5 mana per hit and deal ×2 damage" (`game/scripts/locale/en.json:3623`). Code: hit amount already includes the ×2 via `mods_damage` (`game/scripts/combat.gd:619`), then the spend branch (`game/scripts/combat.gd:622-629`) deducts 5 if `game.mana >= mcost`, else `hit_amount *= 0.5` — net ×1 damage and no spend when the wallet is below 5. This fallback is intentional and asserted by the test ("halves when empty", `game/tests/test_v3_stats.gd:546-547`), but the in-game description never mentions it, so a broke player sees the node do nothing like its text while it silently attacks at ×1.
- Fix: Amend both locale descriptions to state the condition (e.g. "…×2 damage; halved if you have less than 5 mana"), keeping the tested fallback. No code change needed.

### LIGHT_K1
- Verdict: CONFIRMED-OK
- Evidence: Data `damage` inc 0.06/rank ×5 filter rune=light (`game/data/meta/faith_tree_v1.json:2881-2889`) → +30% at max rank via `faith_tree.gd:145` scaling. Same reader as MANA_K2: `mods_damage` with `op_ctx` rune=light (`game/scripts/combat.gd:262-264`), applied in hit amount (`game/scripts/combat.gd:619`). Light's native Damage op is element light (`game/data/rune_mechanics_v1.json:2634-2638`). No cap issue: damage cap [0.1, 5.0] (`game/data/meta/progression_v1.json:149-152`).
- Fix: none.

### LIGHT_K2
- Verdict: CONFIRMED-OK
- Evidence: Data `status_duration` inc 0.1/rank ×5 filter status=blind (`game/data/meta/faith_tree_v1.json:2916-2924`) → ×1.5 at rank 5. `mods_status_params` builds ctx `{status, element, rune, native, dot}` and for non-DoT statuses with `dur` multiplies `q.dur` by `m.value("status_duration", 1.0, c)` (`game/scripts/combat.gd:282-295`); blind is in the non-DoT branch and not in DOTS (`game/scripts/combat_statuses.gd:12-13,64-83`), and every status application flows through it (`game/scripts/combat_statuses.gd:23`). Light blind op carries `dur` (`game/data/rune_mechanics_v1.json:2639-2647`). Status-duration cap is [0.5, 2.5] (`game/data/meta/progression_v1.json:141-144`), ×1.5 from this node alone is below it. Blind status is drawn by the monitor (`game/scripts/vfx/vfx_monitor.gd:2-6`).
- Fix: none. (Note: owning LIGHT_KEY disables blind entirely — separate keystone interaction, out of this node's isolated claim.)

### LIGHT_N1
- Verdict: CONFIRMED-OK
- Evidence: Data flag params `every 4, beams 3` filter rune=light (`game/data/meta/faith_tree_v1.json:2945-2957`). Reader in `run_event` requires gen 0, no recursion flag, a native (depth 0) light Damage op in payload, ctx `{"rune":"light"}` (`game/scripts/combat.gd:500-503`); per-tower counter increments then fires when `% every == 0` (`game/scripts/combat.gd:506-508`). Extra targets: `range(beams-1)` = 2 nearest in tower range, each gets `vfx.beam(owner._muzzle(), hit_point(extra), "light")` then a full `run_event` (`game/scripts/combat.gd:513-523`); the original beam is fired by the body hit path (`game/scripts/bodies.gd:365-368`), total 3 visible beams (`game/scripts/vfx.gd:613-628`). Recursion blocked by `v3_prism_split` flag (`game/scripts/combat.gd:518`).
- Fix: none.

### MERCH_K1
- Verdict: CONFIRMED-OK
- Evidence: Data flat `resident_capacity` +1, ranks 1 (`game/data/meta/faith_tree_v1.json:3035-3040`). Bazaar `capacity()` = base config 1 (`game/data/merchants_v4.json:36-40`) + `maxi(0, _flat("resident_capacity"))` (`game/scripts/bazaar_v3.gd:693-702`); `_flat` reads `game.mods.flat` (`game/scripts/bazaar_v3.gd:713-714`), and faith flat entries sum in `build_mods.flat` (`game/scripts/meta/build_mods.gd:111-118`). Enforced at `add_to_stall`: residents ≥ capacity → `need_replace` refusal (`game/scripts/bazaar_v3.gd:766-767`).
- Fix: none.

### MERCH_K2
- Verdict: CONFIRMED-OK
- Evidence: Data `trade_open_price` inc -0.05/rank ×5 (`game/data/meta/faith_tree_v1.json:3091-3096`) → value ×0.75 at rank 5 (build order `game/scripts/meta/build_mods.gd:102`). Applied only to kind "resident" in `_price`: `mult *= mods.value("trade_open_price", 1.0)` (`game/scripts/bazaar_v3.gd:892-894`), reached from `_resident_price` (`game/scripts/bazaar_v3.gd:902-905`) which is the price charged in `add_to_stall` (`game/scripts/bazaar_v3.gd:770-776`). No cap entry for this stat, and floor `maxi(1, ...)` (`game/scripts/bazaar_v3.gd:899`) does not bind at resident costs 6–16 (`game/data/merchants_v4.json:44,52,59,69,81,87,97`). Caveat: final price rounds to whole stones (`game/scripts/artifacts.gd:324-327`), so rank 1 on a 6-stone profession can show no integer change even though the −5% formula applied.
- Fix: none required; optionally show exact quote before rounding.

### MERCH_K4
- Verdict: CONFIRMED-OK
- Evidence: Identical data to MERCH_K1 (`game/data/meta/faith_tree_v1.json:3171-3176`): flat `resident_capacity` +1. Each owned node appends its own entry (`game/scripts/meta/faith_tree.gd:141-151`) and `flat()` sums all matching entries (`game/scripts/meta/build_mods.gd:114-118`), so K1+K4+K6 stack to +3 over base capacity 1 (`game/scripts/bazaar_v3.gd:693-702`), enforced at `game/scripts/bazaar_v3.gd:766-767`.
- Fix: none.

### MERCH_N1
- Verdict: CONFIRMED-OK
- Evidence: Data flat `extra_merchant` +1, ranks 1 (`game/data/meta/faith_tree_v1.json:3221-3226`). `_extra_merchant_count()` adds `game.mods.flat("extra_merchant")` (`game/scripts/bazaar_v3.gd:606-607`); `on_map_start` spawns `mini(open.size(), base_count + _extra_merchant_count())` visitors (`game/scripts/bazaar_v3.gd:1070-1073`) with base_count 1 (`game/data/merchants_v4.json:36-38`). The `mini` bound is the available-type pool: the node is reached via MERCH_M3 money_changer (`game/data/meta/faith_tree_v1.json:3213-3215`, unlock at `game/data/meta/faith_tree_v1.json:3197-3201`), so in the reachable state at least tower_merchant + money_changer are open types (`game/scripts/bazaar_v3.gd:949-965`) and the extra slot is usable unless all but one type are already residents.
- Fix: none.

### MERCH_K6
- Verdict: CONFIRMED-OK
- Evidence: Identical flat `resident_capacity` +1 data (`game/data/meta/faith_tree_v1.json:3281-3286`); same reader/enforcement as MERCH_K1 (`game/scripts/bazaar_v3.gd:693-702,766-767`), stacks with K1/K4 via `flat()` sum (`game/scripts/meta/build_mods.gd:114-118`).
- Fix: none.

### TOWER_ROOT
- Verdict: CONFIRMED-OK
- Evidence: Data root, ranks 1, `start_open: true`, unlock `body_group [sentinel, hunter]` (`game/data/meta/faith_tree_v1.json:3296-3315`). `rank()` returns 1 for start_open regardless of stored ranks (`game/scripts/meta/faith_tree.gd:48-52`), so the node is always owned in run v3. `build_unlocks` additionally hardcodes `u.bodies=["sentinel","hunter"]` before applying owned unlocks (`game/scripts/meta/faith_tree.gd:164-177`), and body_group entries apply per body (`game/scripts/meta/faith_tree.gd:176-177`, `game/scripts/unlocks.gd:122-125`). Both bodies exist as common/uncommon attacker bodies (`game/data/tower_bodies_v2.json:33-37,373-377`).
- Fix: none. (Hardcode makes the unlock redundant but not false.)

### TW_MARK_K1
- Verdict: CONFIRMED-OK
- Evidence: Data flat `crit_chance` 0.01/rank ×5, body filter hunter/piercer/executioner (`game/data/meta/faith_tree_v1.json:3339-3351`) → +0.05 at rank 5. `Crit.values` builds ctx `{body, mechanic}` and calls `mods.value("crit_chance", chance, ctx)` (`game/scripts/crit.gd:42-51`); list filter matches any-of (`game/scripts/meta/build_mods.gd:65-66`). Bases are non-zero for all three bodies (`game/data/tower_bodies_v2.json:66-67,225-226,558-559`). Roll happens once per attack in `_begin_attack` (`game/scripts/tower.gd:501-503`) gated by `crit_on` (`game/scripts/crit.gd:28-29`), which fresh runs set via `crit_v1` (`game/scripts/game.gd:342-343`, default true at `game/scripts/game.gd:215`, refreshed in `sync_build` at `game/scripts/game.gd:2181`). Chance cap [0,1] (`game/data/meta/progression_v1.json:113-116`) not approached.
- Fix: none.

### TW_MARK_M1
- Verdict: CONFIRMED-OK
- Evidence: Data mechanic unlock `body: piercer` (`game/data/meta/faith_tree_v1.json:3372-3376`). Owned unlocks flow: `faith_tree.unlocks` (`game/scripts/meta/faith_tree.gd:156-160`) → `build_unlocks` applies `body` (`game/scripts/meta/faith_tree.gd:174-177`) → `grant("bodies", ...)` (`game/scripts/unlocks.gd:122-125`). Pools read it through `body_open` (body in list + rarity access) (`game/scripts/unlocks.gd:221-224`): bazaar `_open_bodies` (`game/scripts/bazaar_v3.gd:937-940`) feeds castle catalogue (`game/scripts/bazaar_v3.gd:717-722`) and merchant instance pools (`game/scripts/bazaar_v3.gd:973-976`, restock slices at `game/scripts/bazaar_v3.gd:1008-1012`). Piercer exists, uncommon (`game/data/tower_bodies_v2.json:191-195`), rarity access starts common–epic (`game/data/unlocks_v1.json:20-25`) plus legendary grant is irrelevant here. Note the starting snapshot's bodies are overwritten to sentinel+hunter in v3 (`game/scripts/meta/faith_tree.gd:166`), so piercer is not open without this node.
- Fix: none.

### TW_MARK_K2
- Verdict: CONFIRMED-OK
- Evidence: Data flat `crit_mult` 0.05/rank ×5, same body filter (`game/data/meta/faith_tree_v1.json:3402-3414`) → +0.25 multiplier at rank 5. `Crit.values` applies `mods.value("crit_mult", mult, ctx)` with the same body ctx (`game/scripts/crit.gd:48-51`), snapshot stored at roll (`game/scripts/crit.gd:64-65`), applied to native ops in `hit_mult` (`game/scripts/crit.gd:82-90`) and multiplied into final hit (`game/scripts/combat.gd:637-647`). Crit hits pass `is_crit` to `damage_number` (`game/scripts/combat.gd:1099`), which plays crit accent layers at fixed intensity 1.15 (`game/scripts/vfx.gd:1800-1804`) — the visible change is crit frequency (K1) and larger crit numbers (K2), not a scaled sprite. Mult cap [1,6] (`game/data/meta/progression_v1.json:117-120`) far above bases 1.6–1.8.
- Fix: none.

### TW_MULTI_M1
- Verdict: CONFIRMED-OK
- Evidence: Data unlock `body: ricochet` (`game/data/meta/faith_tree_v1.json:3535-3539`). Same unlock chain as TW_MARK_M1: `game/scripts/meta/faith_tree.gd:174-177` → `game/scripts/unlocks.gd:122-125` → `body_open` (`game/scripts/unlocks.gd:221-224`) → bazaar pools (`game/scripts/bazaar_v3.gd:937-940,717-722,1008-1012`). Ricochet exists, rare, mechanic bounce (`game/data/tower_bodies_v2.json:69-73,91-102`); note the classic starting snapshot lists ricochet (`game/data/unlocks_v1.json:12-17`) but v3 `build_unlocks` overwrites bodies to sentinel+hunter (`game/scripts/meta/faith_tree.gd:166`), so in run v3 this node is the gate.
- Fix: none.

### TW_MULTI_M2
- Verdict: CONFIRMED-OK
- Evidence: Data unlock `body: prism` (`game/data/meta/faith_tree_v1.json:3559-3563`). Same chain (`game/scripts/meta/faith_tree.gd:174-177`, `game/scripts/unlocks.gd:122-125,221-224`, `game/scripts/bazaar_v3.gd:937-940,717-722,1008-1012`). Prism exists, rare, mechanic split (`game/data/tower_bodies_v2.json:106-110,128-144`). As with ricochet, v3 build_unlocks removes it from the classic starting list (`game/data/unlocks_v1.json:12-17` vs `game/scripts/meta/faith_tree.gd:166`).
- Fix: none.

### TW_MULTI_M3
- Verdict: CONFIRMED-OK
- Evidence: Data unlock `body: current` (`game/data/meta/faith_tree_v1.json:3622-3626`). Same chain as above. Current exists, common, mechanic slow_tile (`game/data/tower_bodies_v2.json:444-448,466-477`); common rarity is in starting rarity_access (`game/data/unlocks_v1.json:20-25`), so `body_open` passes once granted.
- Fix: none.

### TW_MULTI_N1
- Verdict: CONFIRMED-OK
- Evidence: Data flag params `per_stack 0.05, max_stacks 5`, body filter ricochet/prism/current (`game/data/meta/faith_tree_v1.json:3646-3662`). Stacking: each body landing (`_on_land`) increments `v3_flow_stacks` capped by `maxi(1, max_stacks)` and sets a 3 s window (`game/scripts/bodies.gd:379-385`). Speed: `Bodies.speed_mult` multiplies by `1 + stacks*per_stack` while the window is live, ctx `{"body": t.body_id}` (`game/scripts/bodies.gd:210-213`), reached via `tower.attack_speed` for body towers (`game/scripts/tower.gd:464-465`) and used in `period` (`game/scripts/bodies.gd:217-220`). Cap is the stack cap itself (max ×1.25); no build-mods `attack_speed` cap is applied on this path, and none is needed. Visible effect is faster attack cadence/projectile rate, no dedicated aura VFX is promised by the text.
- Fix: none.

### TW_SIEGE_K1
- Verdict: CONFIRMED-OK
- Evidence: Data `rune_power` inc 0.02/rank ×5, body filter sentinel/bell/trapper/resonance (`game/data/meta/faith_tree_v1.json:3689-3702`) → ×1.10 at rank 5. Reader: `tower.power_mult()` multiplies `_mod("rune_power")` (`game/scripts/tower.gd:477-481`); `_mod` builds ctx `{body, mechanic, rune}` (`game/scripts/tower.gd:485-489`) which satisfies the body-list filter. `power_mult` feeds `root_ctx` power (`game/scripts/tower.gd:595-598`) and thus every hit amount; larger damage numbers are the visible result. Rune-power cap [0.1, 5.0] (`game/data/meta/progression_v1.json:153-156`) not hit. All four bodies exist (`game/data/tower_bodies_v2.json:148-152,264-268,336-340,373-377`).
- Fix: none.

### TW_SIEGE_M1
- Verdict: CONFIRMED-OK
- Evidence: Data unlock `body: bell` (`game/data/meta/faith_tree_v1.json:3723-3727`). Same unlock chain (`game/scripts/meta/faith_tree.gd:174-177`, `game/scripts/unlocks.gd:122-125,221-224`, `game/scripts/bazaar_v3.gd:937-940,717-722,1008-1012`). Bell exists, epic (`game/data/tower_bodies_v2.json:148-155`); epic is in starting rarity_access (`game/data/unlocks_v1.json:20-25`), so the only gate is this node's body grant.
- Fix: none.

### TW_SIEGE_M2
- Verdict: CONFIRMED-OK
- Evidence: Data unlock `body: trapper` (`game/data/meta/faith_tree_v1.json:3747-3751`). Same chain as TW_SIEGE_M1. Trapper exists, uncommon, mechanic traps (`game/data/tower_bodies_v2.json:336-340,358-369`).
- Fix: none.

### TW_SIEGE_K2
- Verdict: CONFIRMED-OK
- Evidence: Data identical to K1: `rune_power` inc 0.02/rank ×5, same four-body filter (`game/data/meta/faith_tree_v1.json:3777-3791`). `build_mods.value` sums `inc` across all matching entries (`game/scripts/meta/build_mods.gd:94-102`), so K1+K2 at max rank give ×1.20 total, each node contributing its claimed +2%/rank. Same reader chain as K1 (`game/scripts/tower.gd:477-489,595-598`), cap [0.1, 5.0] not approached.
- Fix: none.

REPORT COMPLETE
