# Second opinion — ok_group_2 re-trace (25 items)

Scope: read-only re-trace of every item in `inputs/ok_group_2.md` through
`game/scripts/v3_artifacts.gd`, `artifact_effects.gd`, `meta/faith_tree.gd`,
`meta/build_mods.gd`, `combat*.gd`, `support/` (via status patching), `bodies.gd` /
`tower.gd`, `minis.gd`, `bazaar_v3.gd`, `golem_defense.gd`, `enemy_camps.gd`,
`game.gd`, `rune_store.gd`, `unlocks.gd` and the data files. Live run v3 gating
was checked at `game/scripts/game.gd:2174` (`sync_build` adds faith + v3 artifact
mods only when `RunV3.active(self)`) and `game/scripts/game.gd:398`
(v3 unlocks are the faith-tree `build_unlocks`).

| id | verdict | reason |
|---|---|---|
| V3_FLOOD_BED | CONFIRMED-OK | `status_duration` more 1.0 filtered `status=wet` doubles wet `dur` at the status call site; cap 2.5 not hit alone. |
| V3_STEAM | CONFIRMED-OK | Fire-hit-on-wet gate consumes wet, deals the hit again in 1 tile + 1 burn; same radius reaches `vfx.area`. |
| V3_STORM_CLOUD | CONFIRMED-OK | Wind PathGather applies conductive (+wet) for `s`=2 s to actually moved enemies. |
| V3_ECHO_ARC | CONFIRMED-OK | After the chain loop, one extra hop from last target back to first, with echo link VFX. |
| V3_STAR_RAIN | PROBLEM (WEAK) | ×1.33 attack speed only matches native meteor hosts; grafted meteor minis keep host cadence. |
| V3_BOILING_LAVA | CONFIRMED-OK | `field_duration` more 0.5 filtered `rune=volcano` matches lava-pool ops (incl. grafted) and extends `left/dur`. |
| V3_STONE_GIANT | CONFIRMED-OK | HP ×1.5 in `golem_defense.start` (native + mini); punch ×1.25 via `damage` mod on golem ops. |
| V3_QUEEN_BEE | CONFIRMED-OK | +2 added to hive cap and initial count in native tower and mini hive; real beetle nodes spawn. |
| V3_ROCK_BREAKER | CONFIRMED-OK | `status_power` more 0.5 filtered `status=shred` multiplies shred `pct` ×1.5, no clamp on shred. |
| V3_MASTER_GRAFTER | CONFIRMED-OK | ×0.7 in graft, rune-combine and body-combine fee multipliers at all three fee call sites. |
| V3_SPOILS | CONFIRMED-OK | Champion mana and stones both ×2 in the run-v3 camp-destruction branch. |
| ROOT | PROBLEM (WEAK) | Caps G3/depth 1 are already the `starting()` defaults; the start-open root payload restates them (no-op grant). |
| CRAFT_L1 | CONFIRMED-OK | Rank-scaled inc −0.04/rank → combine fee ×0.8 at rank 5 via `combine_fee_mult`. |
| CRAFT_L2 | CONFIRMED-OK | Mechanic raises `max_rune_grade` to 4; combine refusal and shop/bazaar caps read it. |
| CRAFT_L3 | CONFIRMED-OK | Rank-scaled inc −0.03/rank → graft fee ×0.85 at rank 5 via `fee_mult`. |
| CRAFT_L4 | CONFIRMED-OK | Mechanic raises `max_rune_grade` to 5 (the hard top); combine gate opens G5. |
| CRAFT_R1 | CONFIRMED-OK | Mechanic raises `max_graft_depth` to 2; `graft_check` refuses only beyond the limit. |
| CRAFT_R2 | CONFIRMED-OK | Rank-scaled inc −0.04/rank → body combine fee ×0.8 at rank 5 (v3-only fee path). |
| CRAFT_R4 | CONFIRMED-OK | Mechanic raises `max_graft_depth` to 3 through the CRAFT_R3 chain; same graft gate. |
| FIRE_ROOT | PROBLEM (WEAK) | Fire is already in the `starting()` family set used by `build_unlocks`; the root grant is a duplicate. |
| FIRE_K1 | CONFIRMED-OK | Burn ticks pass `dot=true, status=burn` into `mods_damage`; inc +6%/rank scales. |
| FIRE_K2 | CONFIRMED-OK | Burn DoT `dur` multiplied by `dot_duration` inc +6%/rank at status application. |
| FIRE_K3 | CONFIRMED-OK | Flat +1/rank feeds `extra_max_stacks` → `dot_max_stacks`; rank 2 = +2 stacks. |
| FIRE_KEY | CONFIRMED-OK | Flag caps burn stacks to 1 in application and tick; `damage` more 1.5 gives ×2.5 per stack. |
| ICE_ROOT | PROBLEM (WEAK) | Ice is already in the `starting()` family set used by `build_unlocks`; the root grant is a duplicate. |

### V3_FLOOD_BED

Verdict: **CONFIRMED-OK**.
Evidence: data `game/data/artifacts_v3.json:280` (`status_duration`, `more` 1.0,
filter `status=wet`). Owned v3 artifact mods enter the run build only in run v3
(`game/scripts/game.gd:2177`, `game/scripts/v3_artifacts.gd:58`).
`apply_status` patches params through `mods_status_params`
(`game/scripts/combat_statuses.gd:23`); for non-DoT statuses with `dur` it sets
`f = m.value("status_duration", 1.0, c)` with `c.status` taken from the status
being applied (`game/scripts/combat.gd:282`, `game/scripts/combat.gd:290`), so
the `wet` filter really matches at the call site and `q.dur` is doubled.
`value()` computes `(base + flat) × (1 + inc) × Π(1 + more)` then caps
(`game/scripts/meta/build_mods.gd:102`); the `status_duration` cap is
`[0.5, 2.5]` (`game/data/meta/progression_v1.json:141`), so 2.0 stands.
The longer `left` is what the status skin/VFX monitor displays, so the effect
is visible for twice as long.
Fix: none.

### V3_STEAM

Verdict: **CONFIRMED-OK**.
Evidence: data radius 1.0 (`game/data/artifacts_v3.json:303`). The direct-hit
branch captures `was_wet_for_steam` only for `element == "fire"` on a wet enemy
holding the artifact (`game/scripts/combat.gd:646`) and calls
`on_fire_hit_wet` after the hit (`game/scripts/combat.gd:648`). That hook
erases every `wet|` record (`game/scripts/v3_artifacts.gd:457`), reads
`radius` from params (optionally scaled by `area_radius`, same variable used
for damage and VFX, `game/scripts/v3_artifacts.gd:462`), builds a 1-stack burn
op (`game/scripts/v3_artifacts.gd:469`), plays `vfx.area(..., r, "fire", ...)`
plus a puff (`game/scripts/v3_artifacts.gd:472`), then deals the original hit
amount and applies the burn to every living enemy within `r`
(`game/scripts/v3_artifacts.gd:478`). Numbers match the text: 1 tile, ×1 hit,
1 burn; the burst flag prevents recursion (`game/scripts/v3_artifacts.gd:476`).
Fix: none.

### V3_STORM_CLOUD

Verdict: **CONFIRMED-OK**.
Evidence: data `s: 2.0` (`game/data/artifacts_v3.json:320`). In the wind
PathGather handler, after a move actually happened (`actual > EPS`,
`game/scripts/combat_routes.gd:238`), holding the artifact applies
`conductive` and `wet` statuses for `sc_s` seconds from params
(`game/scripts/combat_routes.gd:249`). Unmoved enemies are skipped earlier
(`game/scripts/combat_routes.gd:229`), which matches "gathered by wind".
Conductive is then preferred by chain target picking
(`game/scripts/combat_propagators.gd:255`) and shown by the status skin.
Note: wet is applied as well although the text only claims conductive — an
extra effect, not a shortfall.
Fix: none (optionally mention the wet rider in the text).

### V3_ECHO_ARC

Verdict: **CONFIRMED-OK**.
Evidence: data hook with no params (`game/data/artifacts_v3.json:382`).
After the normal chain loop, if there was a hop, the artifact is held, and the
first target is alive and not leaked and differs from the last hop target, the
code computes the next hop decay and transfers the jump payload to the first
target (`game/scripts/combat_propagators.gd:230`). The echo is drawn with
`vfx.link(..., "yankı")` (`game/scripts/combat_propagators.gd:240`), so the
changed bounce reaches a visible call with the returning target.
Fix: none.

### V3_STAR_RAIN

Verdict: **PROBLEM (WEAK)**.
Evidence: data `attack_speed` more 0.33, filter `rune=meteor`
(`game/data/artifacts_v3.json:397`). Tower attack speed reads build mods with
context `rune = host rune` (`game/scripts/tower.gd:489`,
`game/scripts/tower.gd:460`), and the native meteor timer divides the period
by `attack_speed()` (`game/scripts/tower.gd:675`), so a native meteor tower
gets period ×1/1.33 ≈ ×0.75 — the text holds there. But a meteor grafted onto
another rune arrives as a mini: its fall is scheduled with the fixed
`P.delay` (`game/scripts/minis.gd:126`) on host events, and the host's
`attack_speed` context carries the host rune, not `meteor`, so grafted
meteors are not sped up. The text says "Meteors fall…" without the
native-only restriction.
Fix: apply the period multiplier where the mini meteor cadence is gated
(minis spawn gate keyed on the summon op's rune), or amend the text to
"meteor towers attack ×1.33 faster".

### V3_BOILING_LAVA

Verdict: **CONFIRMED-OK**.
Evidence: data `field_duration` more 0.5, filter `rune=volcano`
(`game/data/artifacts_v3.json:420`). Lava pools are `CreateGroundField` ops
with `kind: "lava_pool"` (`game/data/rune_mechanics_v1.json:3578`) and no
`route_flow`, so they take the normal field path where
`fc = {rune: o.rune, kind: p.kind}` and `fdur *= bm.value("field_duration", …)`
(`game/scripts/combat_fields.gd:151`). Compiled ops carry the authoring node's
rune (`game/scripts/rune_lib.gd:683`), so grafted volcano pools match too.
Result ×1.5 is inside the `field_duration` cap `[0.5, 3.0]`
(`game/data/meta/progression_v1.json:133`); merged refreshes keep
`left = max(left, f.left)` (`game/scripts/combat_fields.gd:196`), and the
field decal lifetime follows `left/dur`, so the longer pool is visible.
Fix: none.

### V3_STONE_GIANT

Verdict: **CONFIRMED-OK**.
Evidence: data damage more 0.25 filter `rune=golem` plus `hp_mult: 1.5`
(`game/data/artifacts_v3.json:443`). HP: `golem_hp_mult` multiplies by the
param when held (`game/scripts/v3_artifacts.gd:220`) and is applied in
`GolemDefense.start` (`game/scripts/golem_defense.gd:26`), reached from both
the native tower golem (`game/scripts/tower.gd:939`) and the mini golem
(`game/scripts/minis.gd:139`); the health bar follows `hp/max_hp`
(`game/scripts/golem_defense.gd:42`). Punch: golem strikes run through the
Damage handler's `mods_damage(o, ctx, false)`
(`game/scripts/combat.gd:619`) with `op_ctx` rune = op rune
(`game/scripts/meta/build_mods.gd:169`); native hit ops and mini attack ops
carry `rune=golem`, including ground-slam ops delivered via `run_event`
(`game/scripts/summon_runtime.gd:130`, `game/scripts/minis.gd:353`). ×1.25 is
inside the damage cap `[0.1, 5.0]` (`game/data/meta/progression_v1.json:149`).
Fix: none.

### V3_QUEEN_BEE

Verdict: **CONFIRMED-OK**.
Evidence: data `add: 2` (`game/data/artifacts_v3.json:470`);
`hive_beetle_bonus` adds that param (`game/scripts/v3_artifacts.gd:209`).
Native hive: cap and initial count both include the bonus
(`game/scripts/tower.gd:1014`, `game/scripts/tower.gd:1015`) and respawns stop
at the raised cap (`game/scripts/tower.gd:1023`). Grafted mini hive:
`total_b = P.beetles + hive_beetle_bonus` with real beetle nodes added
(`game/scripts/minis.gd:156`). The +2 therefore reaches visible beetle models,
not just a counter. (The giant-beetle keystone branch deliberately overrides
the bonus — an interaction, not this item failing alone.)
Fix: none.

### V3_ROCK_BREAKER

Verdict: **CONFIRMED-OK**.
Evidence: data `status_power` more 0.5, filter `status=shred`
(`game/data/artifacts_v3.json:487`). In `mods_status_params`, the shred branch
applies `m.value("status_power", sp2, c)` with `c.status == "shred"`
(`game/scripts/combat.gd:282`, `game/scripts/combat.gd:301`); unlike slow
(line 300) the shred result is not clamped to 0.95, and `status_power` has no
entry in the mods caps table (`game/data/meta/progression_v1.json:112`), so
`pct` really scales ×1.5. The strengthened shred is visible via the status
skin/inspector and through reduced effective armor.
Fix: none.

### V3_MASTER_GRAFTER

Verdict: **CONFIRMED-OK**.
Evidence: data `mult: 0.7`
(`game/data/artifacts_v3.json:581`, as listed in the input).
`fee_mult`, `combine_fee_mult` and `body_combine_fee_mult` each start from
that 0.7 when held (`game/scripts/v3_artifacts.gd:121`,
`game/scripts/v3_artifacts.gd:130`, `game/scripts/v3_artifacts.gd:139`).
Call sites: graft price in `craft_fee_for`
(`game/scripts/game.gd:3497`), rune combine fee in `combine_fee`
(`game/scripts/game.gd:3336`), body combine fee in `body_combine_fee`
(`game/scripts/rune_store.gd:155`). All three round to nearest mana, so −30%
survives except for sub-2-mana rounding residue. The body-combine discount is
extra beyond the text.
Fix: none.

### V3_SPOILS

Verdict: **CONFIRMED-OK**.
Evidence: data `mult: 2.0` (`game/data/artifacts_v3.json:598`, as listed in
the input); `spoils_mult` returns it when held
(`game/scripts/v3_artifacts.gd:148`). In the run-v3 camp-destruction branch,
`mm` includes `spoils_mult` and multiplies both champion mana and stones
(`game/scripts/enemy_camps.gd:406`), with floating reward pickups at the camp
position — the doubled reward is visible.
Fix: none.

### ROOT

Verdict: **PROBLEM (WEAK)**.
Evidence: node is start-open with unlock caps G3/depth 1
(`game/data/meta/faith_tree_v1.json:17`, `game/data/meta/faith_tree_v1.json:34`);
`rank()` returns 1 for start-open nodes (`game/scripts/meta/faith_tree.gd:51`)
and `build_unlocks` applies the unlock (`game/scripts/meta/faith_tree.gd:178`).
However `build_unlocks` starts from `starting()`
(`game/scripts/meta/faith_tree.gd:165`), whose defaults are already
`max_rune_grade: 3` and `max_graft_depth: 1`
(`game/data/unlocks_v1.json:19`, `game/data/unlocks_v1.json:28`), and grants
only ever raise caps (`game/scripts/unlocks.gd:312`). The claimed starting
state is true in play, but this node's payload changes nothing.
Fix: keep ROOT as a structural anchor but drop the redundant payload (or
remove the defaults from the v3 base in `build_unlocks` so the root actually
grants them); adjust text if the payload is removed.

### CRAFT_L1

Verdict: **CONFIRMED-OK**.
Evidence: node data inc −0.04/rank, 5 ranks
(`game/data/meta/faith_tree_v1.json:41`). Faith entries scale by rank
(`game/scripts/meta/faith_tree.gd:145`) and enter only in run v3
(`game/scripts/game.gd:2178`). `combine_fee_mult` multiplies by
`bm.value("v3_combine_fee", 1.0)` (`game/scripts/v3_artifacts.gd:133`), used by
`game.combine_fee` (`game/scripts/game.gd:3336`). Rank 5: `(1 + Σinc) = 0.8`,
i.e. −4% per rank, −20% total; `v3_combine_fee` has no cap entry, so nothing
clamps it.
Fix: none.

### CRAFT_L2

Verdict: **CONFIRMED-OK**.
Evidence: mechanic node unlocks `max_rune_grade: 4`
(`game/data/meta/faith_tree_v1.json:73`); `build_unlocks` forwards cap unlocks
(`game/scripts/meta/faith_tree.gd:178`) and grants raise the cap
(`game/scripts/unlocks.gd:309`). The cap is enforced at combine
(`game/scripts/rune_store.gd:291`), the shop grade cap
(`game/scripts/game.gd:3332`) and the bazaar grade cap
(`game/scripts/bazaar_v3.gd:363`). Buying the mechanic therefore really
allows G4 combines (still also costing the faith mechanic right,
`game/scripts/meta/faith_tree.gd:84`).
Fix: none.

### CRAFT_L3

Verdict: **CONFIRMED-OK**.
Evidence: node data inc −0.03/rank, 5 ranks
(`game/data/meta/faith_tree_v1.json:99`). Same rank scaling path as CRAFT_L1
(`game/scripts/meta/faith_tree.gd:145`); `fee_mult` multiplies by
`bm.value("v3_graft_fee", 1.0)` (`game/scripts/v3_artifacts.gd:124`) and
`craft_fee_for` applies it (`game/scripts/game.gd:3497`). Rank 5 gives ×0.85.
One caveat: if the classic R01 relic is also held, `graft_price` applies its
`min_fee` floor after rounding (`game/scripts/artifacts.gd:453`), which can
only bite on very small fees; the −3%/rank itself is correctly delivered.
Fix: none.

### CRAFT_L4

Verdict: **CONFIRMED-OK**.
Evidence: mechanic node unlocks `max_rune_grade: 5`
(`game/data/meta/faith_tree_v1.json:131`), forwarded like CRAFT_L2
(`game/scripts/meta/faith_tree.gd:178`). Grants clamp at the hard top 5
(`game/scripts/unlocks.gd:311`), and the combine gate at
`game/scripts/rune_store.gd:291` compares against `rune_grade_cap()` (5 when
unlocked, `game/scripts/unlocks.gd:232`), so G5 combines open exactly as
claimed.
Fix: none.

### CRAFT_R1

Verdict: **CONFIRMED-OK**.
Evidence: mechanic node unlocks `max_graft_depth: 2`
(`game/data/meta/faith_tree_v1.json:157`), forwarded by `build_unlocks`
(`game/scripts/meta/faith_tree.gd:178`) into the raised cap
(`game/scripts/unlocks.gd:309`). New grafts are refused only when donor depth
exceeds `graft_depth_limit() + graft_depth_bonus`
(`game/scripts/game.gd:3439`, `game/scripts/unlocks.gd:270`), so depth 2
becomes legal after purchase.
Fix: none.

### CRAFT_R2

Verdict: **CONFIRMED-OK**.
Evidence: node data inc −0.04/rank, 5 ranks
(`game/data/meta/faith_tree_v1.json:183`), ranked-scaled like CRAFT_L1
(`game/scripts/meta/faith_tree.gd:145`). `body_combine_fee_mult` reads
`v3_body_combine_fee` (`game/scripts/v3_artifacts.gd:142`) and
`body_combine_fee` applies it (`game/scripts/rune_store.gd:159`); that fee is
0 outside run v3 (`game/scripts/rune_store.gd:156`), consistent with this
being a v3 faith node. Rank 5: ×0.8.
Fix: none.

### CRAFT_R4

Verdict: **CONFIRMED-OK**.
Evidence: mechanic node unlocks `max_graft_depth: 3`
(`game/data/meta/faith_tree_v1.json:241`), reachable through CRAFT_R1 → R2 →
R3 (`game/data/meta/faith_tree_v1.json:162`,
`game/data/meta/faith_tree_v1.json:194`,
`game/data/meta/faith_tree_v1.json:219`). The grant raises the cap to 3
(`game/scripts/unlocks.gd:312`) and the same `graft_check` gate admits donor
depth 3 (`game/scripts/game.gd:3439`).
Fix: none.

### FIRE_ROOT

Verdict: **PROBLEM (WEAK)**.
Evidence: node is start-open and unlocks family `fire`
(`game/data/meta/faith_tree_v1.json:267`, `game/data/meta/faith_tree_v1.json:283`).
`build_unlocks` applies it (`game/scripts/meta/faith_tree.gd:174`), and the
bazaar stall pools come from `unlocks.filter("rune", …)`
(`game/scripts/bazaar_v3.gd:943`), so fire runes are sold and usable in run v3.
But `build_unlocks` bases the snapshot on `starting()`
(`game/scripts/meta/faith_tree.gd:165`), which already contains `fire`
(`game/data/unlocks_v1.json:6`); the grant returns false as a duplicate
(`game/scripts/unlocks.gd:301`). The promised state holds from run start, but
this node itself grants nothing.
Fix: remove `fire` from the v3 base set in `build_unlocks` and let FIRE_ROOT
grant it, or reword the node as a start family anchor with no purchase effect.

### FIRE_K1

Verdict: **CONFIRMED-OK**.
Evidence: node data `damage` inc 0.06/rank, filter `{dot: true, status: burn}`
(`game/data/meta/faith_tree_v1.json:290`). Burn ticks call
`mods_damage(op, root, true)` (`game/scripts/combat_statuses.gd:734`; bleed
ticks likewise at `game/scripts/combat.gd:1485`), and `op_ctx` with
`dot=true` sets `status` from the op params (`game/scripts/meta/build_mods.gd:171`),
so the filter matches exactly at the tick call site. Rank scaling is
`per_rank × rank` (`game/scripts/meta/faith_tree.gd:145`): rank 5 = +30%
tick damage, inside the damage cap.
Fix: none.

### FIRE_K2

Verdict: **CONFIRMED-OK**.
Evidence: node data `dot_duration` inc 0.06/rank, filter `{status: burn}`
(`game/data/meta/faith_tree_v1.json:326`). At application,
`q.dur *= m.value("dot_duration", 1.0, c)` for DoT statuses with `c.status`
from the applied status (`game/scripts/combat.gd:282`,
`game/scripts/combat.gd:286`), reached via `apply_status`
(`game/scripts/combat_statuses.gd:23`). Rank 5: ×1.3, inside the
`dot_duration` cap `[0.5, 3.0]` (`game/data/meta/progression_v1.json:137`);
the burn status skin burns for the longer duration.
Fix: none.

### FIRE_K3

Verdict: **CONFIRMED-OK**.
Evidence: node data `dot_max_stacks` flat +1/rank, filter `{status: burn}`,
2 ranks (`game/data/meta/faith_tree_v1.json:361`). Application adds
`extra_max_stacks` from the flat total (`game/scripts/combat.gd:287`), and
`dot_max_stacks` returns `max_stacks + extra_max_stacks`
(`game/scripts/combat_statuses.gd:391`). Stacks are capped there and in the
tick path (`game/scripts/combat_statuses.gd:724`), so +1/rank really raises
the burn ceiling (+2 at rank 2), visible as extra burn stacks.
Fix: none.

### FIRE_KEY

Verdict: **CONFIRMED-OK**.
Evidence: node data flag `v3_burn_single_stack` with `max_stacks: 1` plus
`damage` more 1.5 filtered `{dot: true, status: burn}`
(`game/data/meta/faith_tree_v1.json:426`). Faith flags convert to flat 1
entries keeping filter and params (`game/scripts/meta/faith_tree.gd:148`).
Application caps `max_st` to the param (`game/scripts/combat_statuses.gd:285`)
and truncates existing stacks on reapplication
(`game/scripts/combat_statuses.gd:337`); the tick path caps again
(`game/scripts/combat_statuses.gd:726`). Damage: burn ticks go through
`mods_damage(..., true)` (`game/scripts/combat_statuses.gd:734`), giving
×(1+1.5) = ×2.5 on the single stack, inside the damage cap.
Fix: none.

### ICE_ROOT

Verdict: **PROBLEM (WEAK)**.
Evidence: node is start-open and unlocks family `ice`
(`game/data/meta/faith_tree_v1.json:467`, `game/data/meta/faith_tree_v1.json:483`),
applied in `build_unlocks` (`game/scripts/meta/faith_tree.gd:174`) and read by
the bazaar pool filter (`game/scripts/bazaar_v3.gd:943`). As with FIRE_ROOT,
`starting()` already contains `ice` (`game/data/unlocks_v1.json:10`) and
`build_unlocks` starts from it (`game/scripts/meta/faith_tree.gd:165`), so the
grant is a duplicate no-op (`game/scripts/unlocks.gd:301`). Ice is available
from run start as claimed, but not because of this node.
Fix: same as FIRE_ROOT — let the root grant `ice` against a v3 base set that
excludes it, or reword as a start-family anchor.

REPORT COMPLETE
