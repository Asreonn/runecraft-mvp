# Effects audit — chunk 04 (run v3 artifacts + faith tree)

| id | verdict | one-line reason |
|---|---|---|
| V3_SPOILS | OK | Champion mana and stones both multiplied by money_mult × 2.0 |
| ROOT | OK | Start-open cap G3 + graft depth 1 applied by build_unlocks (same as starting defaults) |
| CRAFT_L1 | OK | v3_combine_fee inc scales combine_fee_mult; −4%/rank, −20% at rank 5 (rounding on small fees) |
| CRAFT_L2 | OK | max_rune_grade 4 enforced in combine, tower-combine and shop cap |
| CRAFT_L3 | OK | v3_graft_fee inc scales fee_mult in craft_fee_for; −3%/rank, −15% at rank 5 |
| CRAFT_R1 | OK | max_graft_depth 2 enforced by graft_check on the actual craft path |
| CRAFT_R2 | OK | v3_body_combine_fee inc scales body_combine_fee_mult in armory combine |
| CRAFT_R3 | FIXED-PENDING | Starting body grade is already 3, so the G3 mechanic adds nothing; pending diff sets base to 2 |
| CRAFT_R4 | OK | max_graft_depth 3 enforced by graft_check |
| FIRE_ROOT | OK | Start-open rune_family fire; bazaar castle/merchant pools draw from open families |
| FIRE_K1 | OK | damage inc filtered dot+burn applied once to every burn tick |
| FIRE_K2 | OK | dot_duration inc filtered burn multiplies dur at application |
| FIRE_K3 | OK | dot_max_stacks flat raises per-record burn cap (1 → up to 3) |
| FIRE_N1 | VFX-MISMATCH | Splash fires but lands only 1 stack without FIRE_K3/FIRE_KEY cap help, and has no splash VFX call |
| FIRE_KEY | OK | Cap forced to 1 stack and damage more ×2.5 on burn ticks |
| ICE_ROOT | OK | Start-open rune_family ice; same open-family pools as fire |
| ICE_K1 | OK | v3_slow_potency inc multiplies slow pct, clamped 0.95, read by speed_factor |
| ICE_K2 | OK | v3_freeze_duration inc (element ice) scales freeze dur before frozen_until is set |
| ICE_K3 | OK | v3_cold_stacks_per_hit flat raises cold per_hit 1 → 2 |

Common wiring (all faith items): owned nodes become entries in `scripts/meta/faith_tree.gd:145`, flags converted to flat 1 with params kept at `scripts/meta/faith_tree.gd:147`; entries merge only in run v3 at `scripts/game.gd:2148`; unlocks merge only on the run-v3 start path at `scripts/game.gd:398`. Filter matching requires every filter key present in the caller context (`scripts/meta/build_mods.gd:59`) — each section below checks that context.

### V3_SPOILS
1. **Claim:** Champion money rewards ×2 (mana and stones).
2. **Wiring:** Data `mult: 2.0` at `data/artifacts_v3.json:598`. `spoils_mult` returns that param only if `V3_SPOILS` is in owned ids, else 1.0 (`scripts/v3_artifacts.gd:148`, owned list at `scripts/v3_artifacts.gd:66`). Sole caller multiplies champion payout (`scripts/enemy_camps.gd:405`).
3. **Gameplay:** `mm = money_mult(tier) × spoils_mult`, then mana `ch.mana × mm` and stones `roundi(ch.stones × mm)` (`scripts/enemy_camps.gd:406`). Exactly ×2 relative to the no-artifact payout; stones rounding only.
4. **Visual:** Amounts reach the float-text calls with the doubled values: `add_mana` shows `+%d` of the passed total (`scripts/game.gd:2194`), `add_stones` shows `+%d ◆` (`scripts/game.gd:2203`). No size to mismatch.
5. **Verdict:** OK.

### ROOT
1. **Claim:** Runes combine up to G3, graft depth 1; tree root.
2. **Wiring:** Node data cap `{max_rune_grade: 3, max_graft_depth: 1}`, `start_open: true` (`data/meta/faith_tree_v1.json:27`). `rank()` returns 1 for start_open regardless of purchase (`scripts/meta/faith_tree.gd:48`). Cap unlocks applied in `build_unlocks` (`scripts/meta/faith_tree.gd:175`), granting via maxi (`scripts/unlocks.gd:309`).
3. **Gameplay:** Grade cap blocks combining at grade ≥ cap (`scripts/rune_store.gd:291`, tower path `scripts/rune_store.gd:337`); graft depth blocks donors deeper than the limit in `graft_check` (`scripts/game.gd:3394`). Note the same values are already the starting defaults (`data/unlocks_v1.json:19`, `data/unlocks_v1.json:28`), so the root is structural — it is free/start-open, not a wasted purchase.
4. **Visual:** No world VFX expected; caps surface as `grade_locked` / `graft_depth_locked` refusals (`scripts/rune_store.gd:292`, `scripts/game.gd:3394`).
5. **Verdict:** OK.

### CRAFT_L1
1. **Claim:** Rune combine fee −4% per rank (5 ranks, −20% total).
2. **Wiring:** Stat `v3_combine_fee`, kind inc, per_rank −0.04, no filter (`data/meta/faith_tree_v1.json:58`). Read with empty context in `combine_fee_mult` (`scripts/v3_artifacts.gd:130`); a no-filter entry matches any context (`scripts/meta/build_mods.gd:59`).
3. **Gameplay:** BuildMods computes `(1.0) × (1 + inc)` (`scripts/meta/build_mods.gd:102`), so rank r gives ×(1 − 0.04r). Applied in `combine_fee` (`scripts/game.gd:3292`) and actually deducted in inventory/tower combine (`scripts/rune_store.gd:300`). Caveat: base fee is 10×grade (`data/rune_mechanics_v1.json:567`), so rank 1 on a 10-mana fee rounds 9.6 → 10 and is invisible; larger fees show it.
4. **Visual:** No VFX; the deducted/displayed fee is the scaled integer from `combine_fee` above.
5. **Verdict:** OK.

### CRAFT_L2
1. **Claim:** Runes combine up to G4 (mechanic).
2. **Wiring:** Cap unlock `max_rune_grade: 4` (`data/meta/faith_tree_v1.json:85`); applied at `scripts/meta/faith_tree.gd:175`, stored by maxi-grant (`scripts/unlocks.gd:309`), queried by `rune_grade_cap` (`scripts/unlocks.gd:232`).
3. **Gameplay:** Combine refused when current grade ≥ cap (`scripts/rune_store.gd:291`), so G3→G4 passes and G4→G5 is blocked; tower combine same check (`scripts/rune_store.gd:337`); castle shop sells at most the cap (`scripts/game.gd:3288`); pack/merchant rolls clamp via `cap_rune` (`scripts/unlocks.gd:240`).
4. **Visual:** None expected; refusal uses `grade_locked` notify (`scripts/rune_store.gd:292`).
5. **Verdict:** OK.

### CRAFT_L3
1. **Claim:** Graft fee −3% per rank (5 ranks, −15% total).
2. **Wiring:** Stat `v3_graft_fee`, kind inc, per_rank −0.03, no filter (`data/meta/faith_tree_v1.json:117`). Read with empty context in `fee_mult` (`scripts/v3_artifacts.gd:121`).
3. **Gameplay:** ×(1 − 0.03r) multiplies the summed graft fees in `craft_fee_for` (`scripts/game.gd:3452`), and that same `craft_fee()` value is deducted on commit (`scripts/rune_store.gd:690`). Caveat: with artifact R01, `graft_price` floors at its min fee (`scripts/artifacts.gd:450`), which can swallow the reduction on tiny fees only.
4. **Visual:** No VFX; HUD/craft quote and deduction both use `craft_fee()` above.
5. **Verdict:** OK.

### CRAFT_L4
1. **Claim:** Runes combine up to G5 (mechanic).
2. **Wiring:** Cap unlock `max_rune_grade: 5` (`data/meta/faith_tree_v1.json:144`); same cap chain as CRAFT_L2 (`scripts/meta/faith_tree.gd:175`, `scripts/unlocks.gd:309`).
3. **Gameplay:** With cap 5, G4→G5 combine passes (`scripts/rune_store.gd:291` blocks only at grade ≥ 5, and grade 5 is also the hard stop at `scripts/rune_store.gd:288`); shop cap becomes 5 (`scripts/game.gd:3288`).
4. **Visual:** None expected.
5. **Verdict:** OK.

### CRAFT_R1
1. **Claim:** Graft depth 2 (mechanic).
2. **Wiring:** Cap unlock `max_graft_depth: 2` (`data/meta/faith_tree_v1.json:169`); applied at `scripts/meta/faith_tree.gd:175`; limit queried by `graft_depth_limit` (`scripts/unlocks.gd:270`).
3. **Gameplay:** `graft_check` refuses a donor whose `node_depth` exceeds limit + Deep-Root bonus (`scripts/game.gd:3394`), and the commit path re-runs that check via `add_pending` (`scripts/rune_store.gd:514`), so depth-2 donors are accepted only with this node (limit 2 vs starting 1 at `data/unlocks_v1.json:19`). The Deep Root artifact can add +1 on top (`scripts/v3_artifacts.gd:182`) — extra, not negating.
4. **Visual:** None expected; refusal reason `graft_depth_locked` (`scripts/game.gd:3395`).
5. **Verdict:** OK.

### CRAFT_R2
1. **Claim:** Tower body combine fee −4% per rank (5 ranks, −20% total).
2. **Wiring:** Stat `v3_body_combine_fee`, kind inc, per_rank −0.04, no filter (`data/meta/faith_tree_v1.json:201`). Read with empty context in `body_combine_fee_mult` (`scripts/v3_artifacts.gd:139`).
3. **Gameplay:** `body_combine_fee` is run-v3-only and returns `roundi(10×grade × mult)` (`scripts/rune_store.gd:155`); `combine_armory` deducts it (`scripts/rune_store.gd:176`). Same small-fee rounding caveat as CRAFT_L1 at grade 1 (10 → 9.6 → 10 at rank 1).
4. **Visual:** No VFX; fee is the deducted amount.
5. **Verdict:** OK.

### CRAFT_R3
1. **Claim:** Tower bodies combine up to G3 (mechanic, cost 300 faith + 1 mechanic right).
2. **Wiring:** Cap unlock `max_body_grade: 3`, kind mechanic (`data/meta/faith_tree_v1.json:214`, `data/meta/faith_tree_v1.json:237`). Applied through the same cap chain (`scripts/meta/faith_tree.gd:175`, `scripts/unlocks.gd:309`), enforced at armory combine (`scripts/rune_store.gd:173`) and pack rolls (`scripts/packs.gd:45`).
3. **Gameplay:** Broken in `./game`: `build_unlocks` starts from `starting()` (`scripts/meta/faith_tree.gd:164`), whose body grade cap is already 3 (`data/unlocks_v1.json:29`). The grant is maxi, so buying this mechanic changes the cap from 3 to 3 — no gameplay change for a 300-faith mechanic.
4. **Visual:** None diegetic; the cap simply never binds.
5. **Verdict:** FIXED-PENDING. Fix: apply the pending diff, which sets base `max_body_grade = 2` in `build_unlocks` (`pending/review_fixes.diff:1178`) so G3 is genuinely unlocked by this node (pending test asserts start cap 2, earned cap 3 at `pending/review_fixes.diff:2160`).

### CRAFT_R4
1. **Claim:** Graft depth 3 (mechanic).
2. **Wiring:** Cap unlock `max_graft_depth: 3` (`data/meta/faith_tree_v1.json:253`); same chain as CRAFT_R1 (`scripts/unlocks.gd:270`).
3. **Gameplay:** `graft_check` limit becomes 3 (`scripts/game.gd:3394`), enforced again on commit (`scripts/rune_store.gd:514`). Grant is maxi, so it raises the limit above CRAFT_R1's 2 as claimed.
4. **Visual:** None expected.
5. **Verdict:** OK.

### FIRE_ROOT
1. **Claim:** Unlocks the Fire rune: sold at the stall, usable in crafting.
2. **Wiring:** `rune_family: fire`, `start_open: true` (`data/meta/faith_tree_v1.json:279`, `data/meta/faith_tree_v1.json:283`); applied at `scripts/meta/faith_tree.gd:171` into `rune_families` (`scripts/unlocks.gd:124`). Sale pools filter through `rune_open` (`scripts/unlocks.gd:181`): bazaar castle picks (`scripts/bazaar_v3.gd:661`) and merchant instance pools draw from `_open_rune_families` = `unlocks.filter("rune", …)` (`scripts/bazaar_v3.gd:939`).
3. **Gameplay:** Fire enters both castle-stall and travelling rune-merchant pools (the latter excludes already-castle families, `scripts/bazaar_v3.gd:962`). Crafting never re-checks family for owned runes — locks only stop new content (`scripts/unlocks.gd:7`). As with ROOT, fire is also in the starting families (`data/unlocks_v1.json:6`); the node is the start-open tree anchor, it is not a paid purchase.
4. **Visual:** No VFX; availability is the effect.
5. **Verdict:** OK.

### FIRE_K1
1. **Claim:** Burn tick damage +6% per rank (5 ranks, +30% total).
2. **Wiring:** Stat `damage`, kind inc, per_rank 0.06, filter `{dot: true, status: burn}` (`data/meta/faith_tree_v1.json:309`). Caller `mods_damage` builds context via `op_ctx(op, ctx, dot=true)` (`scripts/combat.gd:262`, context builder `scripts/meta/build_mods.gd:169`): for a burn tick the op params carry `status: burn` (`data/rune_mechanics_v1.json:815`), so the filter matches. Direct hits pass dot=false/status="" and correctly miss.
3. **Gameplay:** Tick damage `dmg ×= mods_damage(op, root, true)` once, at `scripts/combat_statuses.gd:723`, before `deal` (`scripts/combat_statuses.gd:728`); `deal` does not re-apply mods_damage. Factor is ×(1 + 0.06r) under the damage cap [0.1, 5.0] (`data/meta/progression_v1.json:149`). Grafted ember/heat burst damage is not a DoT tick and is untouched, matching the claim wording.
4. **Visual:** Damage numbers show the scaled amount (`scripts/combat.gd:1094`); the tick puff itself (`scripts/combat_statuses.gd:741`) takes no size argument, but no size change is promised.
5. **Verdict:** OK.

### FIRE_K2
1. **Claim:** Burn duration +6% per rank (5 ranks, +30% total).
2. **Wiring:** Stat `dot_duration`, kind inc, per_rank 0.06, filter `{status: burn}` (`data/meta/faith_tree_v1.json:345`). Caller is the DoT branch of `mods_status_params`, whose context carries `status: s` from the status params (`scripts/combat.gd:278`); called for every status application (`scripts/combat_statuses.gd:23`).
3. **Gameplay:** `q.dur ×= value(dot_duration, 1.0, c)` (`scripts/combat.gd:282`) on a duplicate, so the shared op is not mutated; new stack timers are seeded with the scaled `dur` (`scripts/combat_statuses.gd:289`) and refreshes keep the max (`scripts/combat_statuses.gd:342`). ×(1 + 0.06r), inside the dot_duration cap [0.5, 3.0] (`data/meta/progression_v1.json:137`). Already-running stacks are not retro-extended (application-time patch, as designed).
4. **Visual:** Badge ring total is driven by live remaining duration (`scripts/vfx/status_skin.gd:231`), so the ring visibly lasts the scaled time; inspector shows the scaled seconds (`ui/camp_inspector.gd:247`).
5. **Verdict:** OK.

### FIRE_K3
1. **Claim:** Burn max stacks +1 per rank (2 ranks, cap 1 → 3 per record).
2. **Wiring:** Stat `dot_max_stacks`, kind flat, per_rank 1, filter `{status: burn}` (`data/meta/faith_tree_v1.json:377`). Read via `flat(dot_max_stacks, c)` in the DoT branch (`scripts/combat.gd:283`), context `status: burn` as above.
3. **Gameplay:** Extra stacks stored as `extra_max_stacks` on the application params; `dot_max_stacks(p) = max_stacks + extra` (`scripts/combat_statuses.gd:382`); new records cap at that (`scripts/combat_statuses.gd:286`) and existing records append while below it (`scripts/combat_statuses.gd:335`). Base fire burn cap is 1 (`data/rune_mechanics_v1.json:819`), so ranks genuinely add stacks. Per-tower records remain separate (keyed per tower), unchanged.
4. **Visual:** No stack-count sprite in-world (one burn badge, `scripts/vfx/status_skin.gd:167` comment); the inspector sums live stacks across records and shows `×n` (`ui/camp_inspector.gd:261`, `ui/camp_inspector.gd:249`), and tick damage scales with stack count (`scripts/combat_statuses.gd:718`).
5. **Verdict:** OK.

### FIRE_N1
1. **Claim:** A burning enemy that dies spreads 2 Burn stacks to enemies within 1 tile.
2. **Wiring:** Flag `v3_burn_death_splash`, filter `{status: burn}`, params `{radius_tiles: 1.0, stacks: 2}` (`data/meta/faith_tree_v1.json:404`). Flag→flat conversion keeps params (`scripts/meta/faith_tree.gd:147`), so `has_entry(..., {status: burn})` (`scripts/meta/build_mods.gd:129`) and `entry_params` (`scripts/meta/build_mods.gd:141`) work. Caller runs on every death, outside the spec check (`scripts/combat.gd:1227`); radius/stacks read at `scripts/v3_artifacts.gd:493`, targets selected by tile distance ≤ r at `scripts/v3_artifacts.gd:499`, applied at `scripts/v3_artifacts.gd:500`.
3. **Gameplay:** It fires and spreads the strongest burn op — but the promised 2 stacks only land when the burn cap allows: a fresh target's cap is the op's `max_stacks: 1` (`data/rune_mechanics_v1.json:819`) + FIRE_K3 extra (`scripts/combat.gd:283`), and new records take `mini(max_st, add)` (`scripts/combat_statuses.gd:286`). FIRE_N1 is reachable via FIRE_K1 without FIRE_K3 (`data/meta/faith_tree_v1.json:397`), so in that legal build (and with FIRE_KEY, cap forced 1 at `scripts/combat_statuses.gd:280`) the splash delivers 1 stack, not 2.
4. **Visual:** VFX-MISMATCH — `on_burn_death_splash` makes no `vfx.*` call at all (`scripts/v3_artifacts.gd:481`): no area/link burst at the claimed 1-tile radius, unlike the analogous poison contagion which draws a link (`scripts/combat_statuses.gd:767`). Targets do ignite visibly via the burn badge afterward, but the splash moment/radius is never shown.
5. **Verdict:** VFX-MISMATCH. Fix: draw `vfx.area`/link with the splash radius at the death position, and let the splash application exceed the per-record cap (or state 1 stack) so 2 stacks actually land without FIRE_K3.

### FIRE_KEY
1. **Claim:** Burn no longer stacks: a single stack deals ×2.5 damage.
2. **Wiring:** Two entries: flag `v3_burn_single_stack` params `{max_stacks: 1}` (`data/meta/faith_tree_v1.json:439`) and `damage` kind more per_rank 1.5 filter `{dot: true, status: burn}` (`data/meta/faith_tree_v1.json:450`). More semantics: `more *= 1 + value` (`scripts/meta/build_mods.gd:100`) → ×2.5 at rank 1.
3. **Gameplay:** Cap enforced at application (new `scripts/combat_statuses.gd:280`, existing-record slice `scripts/combat_statuses.gd:328`) and at tick (`scripts/combat_statuses.gd:715`), overriding any FIRE_K3 extra. Tick damage is `dps × stacks × mods_damage` (`scripts/combat_statuses.gd:718`), applied once (`scripts/combat_statuses.gd:723`); ×2.5 is inside the damage cap [0.1, 5.0] (`data/meta/progression_v1.json:149`) unless stacked with other damage mods. Note "single stack" is per tower record (records are per-tower by design), so multiple towers still tick independently.
4. **Visual:** Damage numbers show the ×2.5 tick amount (`scripts/combat.gd:1094`); inspector stack count stays ×1 (`ui/camp_inspector.gd:249`).
5. **Verdict:** OK.

### ICE_ROOT
1. **Claim:** Unlocks the Ice rune: sold at the stall, usable in crafting.
2. **Wiring:** `rune_family: ice`, `start_open: true` (`data/meta/faith_tree_v1.json:479`, `data/meta/faith_tree_v1.json:483`); same chain as FIRE_ROOT (`scripts/meta/faith_tree.gd:171`, `scripts/unlocks.gd:181`, `scripts/bazaar_v3.gd:939`).
3. **Gameplay:** Ice enters castle-stall and rune-merchant pools when open; crafting with owned ice runes is never family-gated (`scripts/unlocks.gd:7`). Ice is also a starting family (`data/unlocks_v1.json:10`); node is the free tree anchor.
4. **Visual:** None expected.
5. **Verdict:** OK.

### ICE_K1
1. **Claim:** Slow strength +3% per rank (5 ranks, +15% total).
2. **Wiring:** Stat `v3_slow_potency`, kind inc, per_rank 0.03, filter `{status: slow}` (`data/meta/faith_tree_v1.json:509`). Caller context is built in `mods_status_params` with `status: s` (`scripts/combat.gd:278`), slow branch at `scripts/combat.gd:292`; the `slow_pct` variant also reads it with `{status: slow}` (`scripts/combat.gd:304`).
3. **Gameplay:** Potency is relative: `sp ×= (1 + 0.03r)` on the op's pct (0.3–0.5 for ice, `data/rune_mechanics_v1.json:1171`), clamped to 0.95 (`scripts/combat.gd:296`). Enemy movement reads the record's pct every frame (`scripts/enemy.gd:739`) and applies it after control resist (`scripts/enemy.gd:742`), so the stronger slow is real (resist still reduces it, by design).
4. **Visual:** No magnitude-encoded VFX (slow shares the cold skin mode); the visible effect is the genuinely slower movement (`scripts/enemy.gd:742`) plus the badge ring (`scripts/vfx/status_skin.gd:231`). Not a size mismatch — potency has no size to draw.
5. **Verdict:** OK.

### ICE_K2
1. **Claim:** Ice hits' freeze duration +8% per rank (5 ranks, +40% total).
2. **Wiring:** Stat `v3_freeze_duration`, kind inc, per_rank 0.08, filter `{element: ice}` (`data/meta/faith_tree_v1.json:544`). Caller `freeze()` builds `{element: fel, …}` where a cold-status op falls back to element ice (`scripts/combat_statuses.gd:507`), so ice cold-threshold freezes (`scripts/combat_statuses.gd:128`, incl. nova at `scripts/combat_statuses.gd:134`) match; non-ice freezes correctly miss.
3. **Gameplay:** `dur ×= (1 + 0.08r)` with no entry in the caps table (uncapped), then normal duration/control-resist processing (`scripts/combat_statuses.gd:511`), then `frozen_until = max(now + dur)` (`scripts/combat_statuses.gd:522`). Scale preserved multiplicatively.
4. **Visual:** `vfx.freeze(e, dur)` receives the scaled dur (`scripts/combat_statuses.gd:527`) but ignores it (`scripts/vfx.gd:963`); the shell's life is tied to `e.frozen_until` and removed when it passes (`scripts/vfx.gd:2160`), so the ice shell visibly persists for the scaled duration. Match, via game state rather than the passed argument.
5. **Verdict:** OK.

### ICE_K3
1. **Claim:** Each ice hit adds +1 Cold stack (1 rank).
2. **Wiring:** Stat `v3_cold_stacks_per_hit`, kind flat, per_rank 1, filter `{status: cold}` (`data/meta/faith_tree_v1.json:575`). Caller: cold branch of `mods_status_params` (`scripts/combat.gd:306`), `flat` matching at `scripts/meta/build_mods.gd:111`.
3. **Gameplay:** `per_hit = base_per + 1` (`scripts/combat.gd:311`); cold application adds `per_hit` stacks (`scripts/combat_statuses.gd:123`) against the unchanged threshold (`scripts/combat_statuses.gd:126`). So a G3 ice hit (threshold 2, `data/rune_mechanics_v1.json:1143`) freezes on the first hit instead of the second — exactly the claimed +1. At G5 (threshold 1) it is moot since one hit already froze. Threshold reduction from other nodes still uses the pre-bonus per-hit (`scripts/combat.gd:308`), so it cannot make a 1-hit freeze impossible — no conflict.
4. **Visual:** Freeze arrives one hit earlier and the ice shell appears via the normal freeze path (`scripts/combat_statuses.gd:527`); cold stack count itself is only in the inspector (`ui/camp_inspector.gd:263`), one badge icon in-world — acceptable, no promised size.
5. **Verdict:** OK.

REPORT COMPLETE
