| id | verdict | one-line reason |
| --- | --- | --- |
| WIND_K1 | VFX-MISMATCH | Gather radius really grows (up to x1.30), but the route_gather VFX call receives no radius/size at all. |
| WIND_K2 | OK | Wind-rune Damage ops get damage inc +6%/rank (x1.30 at rank 5) via mods_damage with rune=wind context. |
| WIND_N1 | OK | Successfully gathered enemies get wet for exactly 1.0 s; wet status skin shows it automatically. |
| WIND_KEY | OK | Gather distance more x2.0 and wind damage more x0.5 via BuildMods; pull streak VFX follows actual displacement. |
| MANA_M | WEAK | Mana enters the open rune pool, but the castle stall picks at most 8 families by category, so a stall sale is not guaranteed. |
| MANA_K1 | WEAK | mana_income only multiplies converter (siphon/mark) income, before per-node and shared caps that can saturate; kill/wave mana unaffected. |
| MANA_K2 | OK | Mana-rune Damage ops get damage inc +6%/rank (x1.30 at rank 5) via mods_damage with rune=mana context. |
| MANA_N1 | OK | Death with a mana_mark status pays flat +3 mana via add_mana (visible +3 float text). |
| MANA_KEY | OK | Mana Damage ops spend 5 mana and deal x2 when paid; when broke the doubled damage is halved back to baseline. |
| LIGHT_M | WEAK | Light enters the open rune pool, but the castle stall picks at most 8 families by category, so a stall sale is not guaranteed. |
| LIGHT_K1 | OK | Light-rune Damage ops get damage inc +6%/rank (x1.30 at rank 5) via mods_damage with rune=light context. |
| LIGHT_K2 | OK | Non-DoT status_duration inc +10%/rank applies to blind (x1.50 at rank 5, under the 2.5 cap); blind skin lasts longer. |
| LIGHT_N1 | OK | Every 4th native light root attack reruns the full ops on up to 2 extra nearest targets, with a beam VFX per extra target. |
| LIGHT_KEY | WEAK | Infinite pierce only raises the count of an existing Pierce op to 999 within its unchanged 2.5 range / 0.35 width; G1-G2 light gains no pierce. Blind disable works. |
| MERCHANT_ROOT | WEAK | Free start-open root, and bazaar_v3 hard-codes tower_merchant open anyway; the merchant visits at baseline regardless of this node. |
| MERCH_K1 | OK | resident_capacity flat +1 raises bazaar capacity from 1 to 2 and gates the second castle resident. |
| MERCH_M1 | NO-EFFECT | Paid mechanic, but merchant_open() is always true in run v3 (build_unlocks never sets v3=true), so rune_merchant is already in the visitor pool without buying it. |
| MERCH_K2 | OK | trade_open_price inc -5%/rank lowers the resident-open price multiplier to x0.75 at rank 5. |
| MERCH_M2 | NO-EFFECT | Paid mechanic, but merchant_open() is always true in run v3, so packer is already in the visitor pool without buying it. |
| MERCH_K3 | FIXED-PENDING | +1 chest loop works, but the mega-size fallback can create an unbuyable rune/mega chest in ./game; pending diff fixes the fallback size. |

### WIND_K1
1. Claim: Wind runes' gather radius +6% per rank, 5 ranks. Data: stat `v3_wind_gather_radius`, kind inc, per_rank 0.06, filter {"rune": "wind"}.
2. Wiring: Faith entries are built in `game/scripts/meta/faith_tree.gd:145` (value = per_rank x rank = 0.06 x 5 = 0.30 at max) and added in run v3 by `game/scripts/game.gd:2148-2149`. The only reader is `game/scripts/combat_routes.gd:212-215`: context `wctx = {"rune": str(op.get("rune", "wind"))}`, then `gather_r = bm.value("v3_wind_gather_radius", gather_r, wctx)`. BuildMods computes `(base+flat) x (1+inc) x more` at `game/scripts/meta/build_mods.gd:102`. The filter matches because compiled ops carry the defining rune id at `game/scripts/rune_lib.gd:683`.
3. Gameplay: The modified radius is the one used for target selection: `game/scripts/combat_routes.gd:219` passes `gather_r` to `snapshot(...)`, which keeps enemies with `abs(s - anchor) <= radius` at `game/scripts/combat_routes.gd:88-99`. Wind gathers use op param `route_radius` ($gather_radius) at `game/data/rune_mechanics_v1.json:4898-4906`. Size matches claim: e.g. base 0.8 becomes 0.8 x 1.30 = 1.04 at rank 5. No cap for this stat in the caps table I read, and ranks scale linearly.
4. Visual: VFX-MISMATCH. The per-enemy effect call at `game/scripts/combat_routes.gd:243` is `vfx.event("route_gather", e.world_pos(), element)` with no radius/size argument; `game/scripts/vfx.gd:393-395` forwards only name/position/element to the monitor, and `game/scripts/vfx/vfx_monitor.gd:245-250` only plays a displacement streak between sampled s values. Enemies newly inside the enlarged radius do streak, but no ring/area is drawn at the enlarged gather radius.
5. Verdict: VFX-MISMATCH — pass `gather_r` (times tile-to-world scale) into the route_gather VFX call and draw a sized gather ring/area.

### WIND_K2
1. Claim: Wind runes' damage +6% per rank, 5 ranks. Data: stat `damage`, kind inc, per_rank 0.06, filter {"rune": "wind"}.
2. Wiring: Entry value 0.06 x rank via `game/scripts/meta/faith_tree.gd:145`; added in run v3 at `game/scripts/game.gd:2148-2149`. Reader: `mods_damage` at `game/scripts/combat.gd:262-266` calls `m.value("damage", 1.0, BuildMods.op_ctx(op, ctx, dot))`; `op_ctx` sets `"rune": str(op.get("rune", ""))` at `game/scripts/meta/build_mods.gd:169-173`. It is applied to direct Damage hits at `game/scripts/combat.gd:615`. Filter matches for wind Damage ops because ops carry `"rune": n.rune` at `game/scripts/rune_lib.gd:683`.
3. Gameplay: Wind native/grafted Damage ops get x1.06 per rank (x1.30 at rank 5), once per target delivery; non-wind ops in the same recipe do not match the filter. Damage cap is [0.1, 5.0] at `game/data/meta/progression_v1.json:149-152`, so this node alone is far below the cap. No double application found: the same op delivered by a propagator to a new target is a separate hit, not a second multiplier on one hit.
4. Visual: No size/count change promised; damage numbers/ledger only. No VFX size argument is expected.
5. Verdict: OK.

### WIND_N1
1. Claim: Enemies gathered by wind count as Wet for 1 s. Data: stat `v3_wind_gather_wet`, kind flag, filter {"rune": "wind"}, params {"wet_s": 1.0}.
2. Wiring: Faith flag entries become flat 1.0 entries with params preserved at `game/scripts/meta/faith_tree.gd:145-150`. Reader: `game/scripts/combat_routes.gd:244-247` checks `bm.has_entry("v3_wind_gather_wet", wctx)` with `wctx = {"rune": op.rune}` from `game/scripts/combat_routes.gd:212`, reads `wet_s` from `entry_params`, and applies a wet ApplyStatus op with that duration. `has_entry`/`entry_params` matching is at `game/scripts/meta/build_mods.gd:129-148`.
3. Gameplay: Wet is applied only after a successful forced move: `game/scripts/combat_routes.gd:229-248` skips rejected/no-move enemies, and shield delivery can still block statuses in the shared status path. A successfully gathered, alive, unshielded enemy gets wet for 1.0 s, after which the normal wet record expiry removes it (`game/scripts/combat_statuses.gd:659-663`). This matches "gathered" rather than merely "in radius".
4. Visual: Wet has a status skin mode 3 and is in the skin priority order at `game/scripts/vfx/status_skin.gd:16-23`; the monitor drives status visuals from live enemy statuses at `game/scripts/vfx/vfx_monitor.gd:272-286`. No extra size argument is needed because the existing wet visual is status-driven.
5. Verdict: OK.

### WIND_KEY
1. Claim: Gather strength x2; wind damage x0.5. Data: `v3_wind_gather_strength` kind more per_rank 1.0 filter {"rune": "wind"}; `damage` kind more per_rank -0.5 filter {"rune": "wind"}.
2. Wiring: Strength reader is `game/scripts/combat_routes.gd:217-218` with the same wind wctx as WIND_K1 (`game/scripts/combat_routes.gd:212`). Damage reader is `game/scripts/combat.gd:262-266` via `op_ctx` rune at `game/scripts/meta/build_mods.gd:169-173`, applied at `game/scripts/combat.gd:615`. BuildMods `more` multiplies by `(1 + value)` at `game/scripts/meta/build_mods.gd:100`, so more 1.0 gives x2.0 and more -0.5 gives x0.5.
3. Gameplay: Requested gather distance is doubled before target selection/movement at `game/scripts/combat_routes.gd:216-228`; actual movement is then still clamped by the pre-existing power/control/rewind-credit rules in `planned_delta` at `game/scripts/combat_routes.gd:126-139`, so a close or credit-exhausted enemy may move less than exactly 2x in absolute tiles. Wind Damage ops are halved once per hit delivery. Combined with WIND_K2 the engine order is `(1+inc) x more`, i.e. x1.30 x0.5 = x0.65 at both maxed, which is the documented order at `game/scripts/meta/build_mods.gd:10-11`.
4. Visual: The route_gather streak is derived from actual before/after route positions: `game/scripts/vfx/vfx_monitor.gd:216-224` builds points from start to finish with a count scaled by displacement, and `game/scripts/vfx/vfx_monitor.gd:248-250` samples the enemy s before/after. A stronger successful pull therefore draws a longer streak automatically; halved damage has no promised size change.
5. Verdict: OK.

### MANA_M
1. Claim: Unlocks the Mana rune: sold at the stall, usable in crafting. Data: mechanic, effects [], unlock {"type": "rune_family", "value": "mana"}.
2. Wiring: Owned unlocks are collected by `game/scripts/meta/faith_tree.gd:156-160` and applied in `build_unlocks` at `game/scripts/meta/faith_tree.gd:171` via `u.apply_unlock("rune_family", v)`, which grants into `rune_families` at `game/scripts/unlocks.gd:124`. Run v3 uses that snapshot at `game/scripts/game.gd:398-399`. Readers: `rune_open` at `game/scripts/unlocks.gd:181-184` (family must be in the list), bazaar `_open_rune_families` at `game/scripts/bazaar_v3.gd:939-942`, and castle sale gate `buy_rune`/`castle_rune_open` at `game/scripts/game.gd:3214-3218` and `game/scripts/game.gd:3238-3241`.
3. Gameplay: Without MANA_M, "mana" is not in the starting families (fire/water/electric/ice only, `game/data/unlocks_v1.json:6-11`) and is filtered out of stall/merchant/reward pools; with MANA_M it enters those pools. However, in run v3 the castle stall is not "every unlocked family": `castle_rune_open` checks membership in the castle rune picks at `game/scripts/game.gd:3238-3241`, and the bazaar picks at most `rune_limit` (8) families with a categoryCount slice at `game/scripts/bazaar_v3.gd:661-671`. So unlocking mana makes it eligible for the stall and rune-merchant pools, not a guaranteed stall slot. Crafting an already-owned mana rune is not separately re-checked against rune_open in the paths I read; the module contract says locks stop new content while owned runes keep working at `game/scripts/unlocks.gd:7`.
4. Visual: No combat visual change; stall/pool membership is UI/economy state.
5. Verdict: WEAK — reserve/guarantee a castle stall slot (or category pick including mana) for a newly unlocked family, or reword the claim to "enters stall and merchant pools".

### MANA_K1
1. Claim: Mana income +8% per rank, 5 ranks. Data: stat `mana_income`, kind inc, per_rank 0.08, no filter.
2. Wiring: Entry value 0.08 x rank (x1.40 at rank 5) via `game/scripts/meta/faith_tree.gd:145`. Reader: `game/scripts/economy.gd:197-199` in `rune_income`, with no context, so the unfiltered entry matches. `rune_income` is the converter income path called for siphon/mark conversion at `game/scripts/combat.gd:947`.
3. Gameplay: Size does not match a blanket "mana income" reading. The multiplier is applied to the raw converter amount BEFORE the per-node exponential budget at `game/scripts/economy.gd:204-207` and before the shared global cap at `game/scripts/economy.gd:220-224`; near saturation the extra raw amount mostly fills budgets that are already capped. Separately, general `add_mana` at `game/scripts/game.gd:2189-2195` does not apply `mana_income`, so kill mana, wave-clear mana and other direct add_mana gains are not boosted by this node. Cap for the stat itself is [0.2, 4.0] at `game/data/meta/progression_v1.json:169-172`, not binding alone.
4. Visual: No VFX size/count promised; the +mana float text exists in add_mana at `game/scripts/game.gd:2194-2195` but only for the converter amount that survives caps.
5. Verdict: WEAK — if the claim means all mana gain, apply mana_income in add_mana or after converter caps; otherwise reword to "rune converter income".

### MANA_K2
1. Claim: Mana runes' damage +6% per rank, 5 ranks. Data: stat `damage`, kind inc, per_rank 0.06, filter {"rune": "mana"}.
2. Wiring: Same damage path as WIND_K2: entry from `game/scripts/meta/faith_tree.gd:145`, added at `game/scripts/game.gd:2148-2149`, read by `mods_damage` at `game/scripts/combat.gd:262-266` with `op_ctx` rune from `game/scripts/meta/build_mods.gd:169-173`, applied to Damage hits at `game/scripts/combat.gd:615`.
3. Gameplay: Mana Damage ops (op.rune = "mana" from `game/scripts/rune_lib.gd:683`) get x1.06 per rank, x1.30 at rank 5, including grafted mana Damage ops whose defining rune is mana. Non-mana ops do not match. One application per hit delivery; damage cap [0.1, 5.0] at `game/data/meta/progression_v1.json:149-152` is not binding for this node alone.
4. Visual: No size/count change promised.
5. Verdict: OK.

### MANA_N1
1. Claim: +3 mana when a Mana Marked enemy dies. Data: stat `v3_mana_mark_kill_bonus`, kind flat, per_rank 3, filter {"status": "mana_mark"}.
2. Wiring: Flat entry value 3 x rank 1 via `game/scripts/meta/faith_tree.gd:145`. Reader in the kill path at `game/scripts/combat.gd:1230-1235`: requires `km_bm.any("v3_mana_mark_kill_bonus")` and `e.has("mana_mark")`, then reads `flat("v3_mana_mark_kill_bonus", {"status": "mana_mark"})`. The filter context matches the explicit status context, and BuildMods flat sums only matching flat entries at `game/scripts/meta/build_mods.gd:111-118`.
3. Gameplay: On death, exactly the flat sum (3 at rank 1) is passed to `game.add_mana` at `game/scripts/combat.gd:1234`, before normal kill rewards are a separate call in `game/scripts/game.gd:2179`. Caveat: `e.has` is key-presence only at `game/scripts/enemy.gd:682-686`; expired statuses are normally erased at `game/scripts/combat_statuses.gd:659-663`, so a same-frame expiry race before that erase is not proven either way from the code I opened. The intended marked-death case works.
4. Visual: `add_mana` shows a float text for non-kill gains >= 1 at `game/scripts/game.gd:2194-2195`; the why tag is "v3_mana_mark_kill" at `game/scripts/combat.gd:1234`, so the +3 is visible.
5. Verdict: OK.

### MANA_KEY
1. Claim: Mana runes spend 5 mana per hit and deal x2 damage. Data: `v3_mana_storm_spend` flag filter {"rune": "mana"} params {"mana_per_hit": 5}; `damage` more per_rank 1.0 filter {"rune": "mana"}.
2. Wiring: Flag entry (flat 1.0 + params) via `game/scripts/meta/faith_tree.gd:145-150`; damage more via the same entry builder. Damage multiplier reader: `game/scripts/combat.gd:262-266` with rune=mana context, applied at `game/scripts/combat.gd:615`. Spend reader: `game/scripts/combat.gd:616-625`, gated on `orune == "mana"` and `has_entry("v3_mana_storm_spend", {"rune": "mana"})`, reading `mana_per_hit` from entry_params.
3. Gameplay: A mana Damage op first computes hit_amount including the x2 more multiplier at `game/scripts/combat.gd:615`; then if `game.mana >= 5` it deducts 5 at `game/scripts/combat.gd:621-623`, otherwise it multiplies hit_amount by 0.5 at `game/scripts/combat.gd:625`, cancelling the x2 back to baseline. Charge is per Damage-op delivery (so per enemy hit through propagators), not once per tower attack volley. The claim is accurate for the paid case; the unpaid fallback is baseline damage rather than x0.5 below baseline, which the claim does not mention.
4. Visual: No distinct sized VFX is promised by this node; the spend itself has no dedicated VFX call in the opened spend block (`game/scripts/combat.gd:621-625` only deducts/counts).
5. Verdict: OK.

### LIGHT_M
1. Claim: Unlocks the Light rune: sold at the stall, usable in crafting. Data: mechanic, effects [], unlock {"type": "rune_family", "value": "light"}.
2. Wiring: Same unlock path as MANA_M: `game/scripts/meta/faith_tree.gd:171` applies rune_family, `game/scripts/unlocks.gd:124` grants it, `game/scripts/unlocks.gd:181-184` gates pools, bazaar open families at `game/scripts/bazaar_v3.gd:939-942`, castle sale gate at `game/scripts/game.gd:3238-3241`.
3. Gameplay: Light becomes eligible for stall/merchant/reward pools once bought, and is filtered out before that. But run v3 castle sale is limited to the picked castle runes (`game/scripts/game.gd:3238-3241`) chosen under an 8-family limit with a category slice (`game/scripts/bazaar_v3.gd:661-671`), so "sold at the stall" is eligibility, not a guarantee. Owned light runes keep working/crafting regardless, per the locks-stop-new-content contract at `game/scripts/unlocks.gd:7`.
4. Visual: No combat visual change; pool membership only.
5. Verdict: WEAK — guarantee a stall slot for newly unlocked families or reword to "enters stall and merchant pools".

### LIGHT_K1
1. Claim: Light runes' damage +6% per rank, 5 ranks. Data: stat `damage`, kind inc, per_rank 0.06, filter {"rune": "light"}.
2. Wiring: Entry via `game/scripts/meta/faith_tree.gd:145`, run v3 add at `game/scripts/game.gd:2148-2149`, reader `mods_damage` at `game/scripts/combat.gd:262-266` with op_ctx rune at `game/scripts/meta/build_mods.gd:169-173`, applied at `game/scripts/combat.gd:615`.
3. Gameplay: Light Damage ops (op.rune = "light" from `game/scripts/rune_lib.gd:683`), including the same carried op delivered to pierced targets, get x1.06 per rank once per target hit (x1.30 at rank 5). Other runes' ops in the recipe do not match. Damage cap [0.1, 5.0] at `game/data/meta/progression_v1.json:149-152` is not binding alone.
4. Visual: No size/count change promised; pierce/beam VFX are governed by LIGHT_KEY/LIGHT_N1, not by this damage node.
5. Verdict: OK.

### LIGHT_K2
1. Claim: Blind duration +10% per rank, 5 ranks. Data: stat `status_duration`, kind inc, per_rank 0.10, filter {"status": "blind"}.
2. Wiring: Entry value 0.10 x rank via `game/scripts/meta/faith_tree.gd:145`. Reader: `mods_status_params` at `game/scripts/combat.gd:278-291` builds context `c` with `"status": s` and, for non-DoT statuses with dur, multiplies `q.dur` by `m.value("status_duration", 1.0, c)`. Blind is a non-DoT slow/wet/shred/blind-branch status whose record uses `float(p.dur)` as left at `game/scripts/combat_statuses.gd:71-83`. Filter {"status": "blind"} matches `c["status"] == "blind"`.
3. Gameplay: Blind duration is multiplied by x1.10 per rank, x1.50 at rank 5; the status_duration cap is [0.5, 2.5] at `game/data/meta/progression_v1.json:141-144`, so this node alone (1.50) is under the cap, though other status_duration sources stack before the same cap. Interaction: if LIGHT_KEY is also owned, blind from light ops is disabled entirely (see LIGHT_KEY), making this node moot in that combination; standalone it works for any blind source because the filter has no rune restriction.
4. Visual: Blind is a status-skin mode at `game/scripts/vfx/status_skin.gd:16-23` and status visuals are driven by live records at `game/scripts/vfx/vfx_monitor.gd:272-286`, so the blind visual/badge remains for the extended left duration automatically.
5. Verdict: OK.

### LIGHT_N1
1. Claim: Every 4th attack the beam splits into 3. Data: stat `v3_light_prism_split`, kind flag, filter {"rune": "light"}, params {"every": 4, "beams": 3}.
2. Wiring: Flag+params entry via `game/scripts/meta/faith_tree.gd:145-150`. Reader at the end of `run_event`: `game/scripts/combat.gd:495-519` requires gen 0, not already prism-split, a target, `has_entry(..., {"rune": "light"})`, and a native light Damage op in the payload. It increments a per-tower counter at `game/scripts/combat.gd:502-504`, and on every 4th it fans out to `beams - 1` extra targets at `game/scripts/combat.gd:509-519`.
3. Gameplay: Extra targets are the nearest enemies to the tower origin within tower range, excluding the primary and each other (`game/scripts/combat.gd:506-512`, alive-only nearest at `game/scripts/combat.gd:362-384`), and the FULL ops are rerun on each via `run_event(ops, extra, ...)` at `game/scripts/combat.gd:519` with `v3_prism_split` set to prevent recursion at `game/scripts/combat.gd:513-515`. So the split is 1 primary + up to 2 extra full attacks = 3 beams when targets exist; with fewer targets it is a no-op for the missing beams. Extra contexts are fresh `ctx_new` at `game/scripts/combat.gd:513`, so they do not carry the original crit snapshot/budget, but the core split count works.
4. Visual: Each extra beam draws `game.vfx.beam(owner._muzzle(), hit_point(extra), "light")` at `game/scripts/combat.gd:516-517`, matching the extra-target count; the primary beam is drawn by the normal beam attack path (e.g. immediate beam branch at `game/scripts/bodies.gd:363-366`).
5. Verdict: OK.

### LIGHT_KEY
1. Claim: The beam pierces endlessly through one line; no more Blind. Data: stat `v3_light_infinite_pierce`, kind flag, filter {"rune": "light"}, params {"disable_blind": true}.
2. Wiring: Two readers. (a) Pierce count: `game/scripts/combat_geometry.gd:216-222` builds `fctx = {"rune": p.rune, "element": el}` and sets `max_n = 999` when `has_entry("v3_light_infinite_pierce", fctx)`. Pierce dispatch is live via `game/scripts/combat_propagators.gd:73-74`. (b) Blind disable: `game/scripts/combat_statuses.gd:64-70` returns before creating a blind record when the applying op's rune matches and `disable_blind` is true.
3. Gameplay: Blind part works for light-rune blind ops: no blind record is created (the ledger CC line earlier in apply_status still counts before the branch, but the enemy status is not applied). Pierce part is weaker than the wording: it only raises the count of an EXISTING Pierce op. The candidate set is still limited to `proj <= range` and `|cross| <= width` at `game/scripts/combat_geometry.gd:201-209`, with the light pierce op's range 2.5 / width 0.35 at `game/data/rune_mechanics_v1.json:2648-2655`. Native light only has that pierce op from grade 3 (`game/data/rune_mechanics_v1.json:2619-2622`), so a G1-G2 light beam gains no pierce from this keystone, and even G3+ pierce stops at the same 2.5-tile range/0.35 width.
4. Visual: Each pierced target draws a link segment at `game/scripts/combat_geometry.gd:240-245`, so within the existing range the extra pierce hits are visible as chained beam segments; the unchanged range/width are not visualized as enlarged.
5. Verdict: WEAK — add a Pierce propagator to native light attacks lacking one (or extend range) when this keystone is owned, not only raise max_n on an existing Pierce op.

### MERCHANT_ROOT
1. Claim: The Tower Merchant can visit on maps. Data: kind root, effects [], unlock {"type": "merchant", "value": "tower_merchant"}, start_open true in the tree data I read at `game/data/meta/faith_tree_v1.json:2998-3018`.
2. Wiring: Start-open nodes return rank 1 at `game/scripts/meta/faith_tree.gd:48-52`; owned merchant unlocks are exposed via `open_list(account, "merchant")` at `game/scripts/meta/faith_tree.gd:184-190` and stored as declared open merchants at `game/scripts/game.gd:400-401`. Bazaar `_open_types` at `game/scripts/bazaar_v3.gd:945-958` includes a type if it is tower_merchant OR declared OR `merchant_open(type)`. Visitors are then drawn from _open_types at `game/scripts/bazaar_v3.gd:1058-1067`; tower_merchant is a real profession at `game/data/merchants_v4.json:43-50`.
3. Gameplay: The merchant does visit, but this node is not the operative gate: it is free/start-open, the bazaar hard-codes `type == "tower_merchant"` as open at `game/scripts/bazaar_v3.gd:955`, and `merchant_open` returns true for every type in run v3 because build_unlocks never sets `v3 = true` on the snapshot (`game/scripts/meta/faith_tree.gd:164-167` sets bodies/merchants only; `game/scripts/unlocks.gd:196-197` returns true when `not v3`). Removing/ignoring this root would not change tower_merchant visits in the current code.
4. Visual: Merchant presence is a castle/visitor UI and court state, not a combat VFX size issue; visitors are created through `_arrive` from the open list at `game/scripts/bazaar_v3.gd:1060-1067`.
5. Verdict: WEAK — remove the hard-coded tower_merchant bypass and set the snapshot v3 flag so the declared/root unlock is the real gate.

### MERCH_K1
1. Claim: +1 merchant can live in the castle. Data: stat `resident_capacity`, kind flat, per_rank 1, ranks 1, no filter.
2. Wiring: Flat entry value 1 via `game/scripts/meta/faith_tree.gd:145`. Reader: bazaar `capacity()` at `game/scripts/bazaar_v3.gd:691-700` adds `maxi(0, _flat("resident_capacity"))` (mods.flat at `game/scripts/bazaar_v3.gd:711-712`) to the base config capacity. Base capacity is 1 at `game/data/merchants_v4.json:36-41`.
3. Gameplay: Capacity becomes 2. The gate is enforced in `add_to_stall` at `game/scripts/bazaar_v3.gd:764-765`: with `_residents.size() >= capacity()` a new resident is refused with need_replace unless replacing. So the second merchant can live in the castle without replacing the first, exactly as claimed. (Event ledger resident_capacity entries add separately at `game/scripts/bazaar_v3.gd:695-697`; that is a different source stacking, not double-counting this node.)
4. Visual: On a successful stall add, `game.court.arrive(false)` is called at `game/scripts/bazaar_v3.gd:782-783`.
5. Verdict: OK.

### MERCH_M1
1. Claim: The Rune Merchant can visit on maps. Data: mechanic, effects [], unlock {"type": "merchant", "value": "rune_merchant"}.
2. Wiring: Intended path: faith unlock -> `build_unlocks` merchant grant at `game/scripts/meta/faith_tree.gd:177` -> `merchants` list at `game/scripts/unlocks.gd:136-139` -> declared open merchants at `game/scripts/game.gd:400-401` -> bazaar `_open_types` at `game/scripts/bazaar_v3.gd:955-957`. Rune_merchant is a real profession at `game/data/merchants_v4.json:51-56`.
3. Gameplay: The gate never closes. `build_unlocks` starts from `starting()` and sets bodies/merchants but never sets `u.v3 = true` (`game/scripts/meta/faith_tree.gd:164-167`); `merchant_open` is `all_open or not v3 or type in merchants` at `game/scripts/unlocks.gd:196-197`, i.e. true for every type in a run-v3 snapshot. Therefore `_open_types` includes rune_merchant even when MERCH_M1 is not owned (declared list is an OR branch, but merchant_open alone already passes), and visitors are drawn from that always-open list at `game/scripts/bazaar_v3.gd:1058-1067`. Buying this paid mechanic changes nothing. The pending diff's build_unlocks hunk (`pending/review_fixes.diff:1175-1191`) adds caps/rarity grants but still does not set v3=true, so this is not fixed pending.
4. Visual: N/A; the issue is pool gating, not a sized effect. (Rune merchant arrival itself would use the normal visitor creation at `game/scripts/bazaar_v3.gd:1079-1081`.)
5. Verdict: NO-EFFECT — set `u.v3 = true` in faith `build_unlocks` so `merchant_open` actually enforces the merchants list.

### MERCH_K2
1. Claim: Adding a merchant to the castle costs -5% per rank, 5 ranks. Data: stat `trade_open_price`, kind inc, per_rank -0.05, no filter.
2. Wiring: Entry inc sum -0.05 x rank via `game/scripts/meta/faith_tree.gd:145` (BuildMods inc formula at `game/scripts/meta/build_mods.gd:99-102`). Reader: bazaar `_price` resident branch at `game/scripts/bazaar_v3.gd:889-891` multiplies by `game.mods.value("trade_open_price", 1.0)` with no context (node has no filter, so it matches), and `_resident_price` at `game/scripts/bazaar_v3.gd:898-901` calls that branch for castle additions.
3. Gameplay: At rank 5 the multiplier is 1.0 x (1 - 0.25) = 0.75 applied proportionally inside the quote at `game/scripts/bazaar_v3.gd:892-895` (before the separate traveling-merchant multiplier for non-castle quotes). Per-rank effect is additive inc (-5 percentage points of the base multiplier per rank), consistent with the engine's inc semantics. No cap entry for trade_open_price in the caps I read, and -0.25 is far from any clamp concern. Free Trader opens returning price 0 at `game/scripts/bazaar_v3.gd:898-900` bypass the discount because the price is already zero.
4. Visual: Price number in the merchant/stall UI only; no sized VFX.
5. Verdict: OK.

### MERCH_M2
1. Claim: The Packer travelling merchant can visit. Data: mechanic, effects [], unlock {"type": "merchant", "value": "packer"}, edge from MERCH_M1 in tree data I read at `game/data/meta/faith_tree_v1.json:3104-3127`.
2. Wiring: Intended path identical to MERCH_M1: `game/scripts/meta/faith_tree.gd:177` merchant grant, `game/scripts/unlocks.gd:136-139` list append, declared list at `game/scripts/game.gd:400-401`, `_open_types` OR-gate at `game/scripts/bazaar_v3.gd:955-957`. Packer is a real profession at `game/data/merchants_v4.json:68-79`.
3. Gameplay: Same broken gate as MERCH_M1: the run-v3 snapshot from `build_unlocks` never gets `v3 = true` (`game/scripts/meta/faith_tree.gd:164-167`), so `merchant_open` at `game/scripts/unlocks.gd:196-197` is true for packer regardless of ownership, and packer is already eligible in the visitor draw at `game/scripts/bazaar_v3.gd:1058-1067`. Buying MERCH_M2 (a mechanic-right node) therefore changes no pool membership in live run v3. Pending diff does not set v3=true in build_unlocks (`pending/review_fixes.diff:1175-1191`), so not fixed pending.
4. Visual: N/A; gating bug, not a VFX size issue. Visitor creation would be via `_arrive` at `game/scripts/bazaar_v3.gd:1079-1081`.
5. Verdict: NO-EFFECT — set `u.v3 = true` in faith `build_unlocks` so packer membership actually depends on this mechanic.

### MERCH_K3
1. Claim: Champions leave +1 chest. Data: stat `showcase_extra`, kind flat, per_rank 1, ranks 1, no filter.
2. Wiring: Flat entry value 1 via `game/scripts/meta/faith_tree.gd:145`. Reader: bazaar `on_champion_killed` at `game/scripts/bazaar_v3.gd:1094-1098` loops `for i in 1 + maxi(0, _flat("showcase_extra"))`, calling `_add_chest` per iteration at `game/scripts/bazaar_v3.gd:1108`, appending to the showcase list exposed by `showcase()` at `game/scripts/bazaar_v3.gd:57-64`.
3. Gameplay: Core claim works: 1 + 1 = 2 chests per champion kill, each with its own rolled kind/size and serial. Edge bug in ./game: when the archetype size is "mega" (fortress, `game/data/merchants_v3.json:241-246`) and the rolled kind downgrades to small but is still not `pack_open`, the fallback sets `kind = "rune"` and `chosen_size = size` ("mega") at `game/scripts/bazaar_v3.gd:1105-1108`. Rune packs have no mega (`game/scripts/bazaar_v3.gd:314-316`: "rune chests have no mega"), so that chest can be created unbuyable (`_open_v3_pack` returns {} on an empty pack def at `game/scripts/bazaar_v3.gd:139-142`). The pending diff fixes exactly this fallback line to downgrade mega to large at `pending/review_fixes.diff:210-211`.
4. Visual: Extra chest is a showcase UI entry (appended at `game/scripts/bazaar_v3.gd:1112-1115`), not a combat VFX size effect; the count shown matches the loop count except in the mega-fallback edge above.
5. Verdict: FIXED-PENDING — core +1 works in ./game, but apply the pending mega->large fallback fix so the extra (and base) fortress chest is never an unbuyable rune/mega.

REPORT COMPLETE
