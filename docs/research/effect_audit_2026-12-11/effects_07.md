# Effect audit — chunk 07 (run v3 ARTIFACTS / FAITH-TREE)

Common wiring (all faith items): `game/scripts/meta/faith_tree.gd:136-151` turns node effects into build-mod entries
(rank-scaled `value = per_rank * rank` at :145, flags converted to `flat 1.0` with params at :147-150);
`game/scripts/game.gd:2148-2149` adds them to `game.mods` only when `RunV3.active(self)`; matching is
`game/scripts/meta/build_mods.gd:59-71` (every filter key must exist in ctx and match), value formula
`(base+flat)*(1+inc)*more` then cap at `game/scripts/meta/build_mods.gd:102-106`.

| id | verdict | one-line reason |
|---|---|---|
| METEOR_K1 | OK | period ×(1−0.04·rank) applied to the meteor timer, ctx rune=meteor matches |
| METEOR_K2 | WEAK | native AreaImpact/ring radii scale and VFX matches; grafted MeteorFall path discards it |
| METEOR_N1 | OK | second ring scheduled 1 s at ×0.5 with same scaled radius for damage and VFX |
| METEOR_KEY | OK | densest pick in native + graft paths, ×1.6 via more damage |
| GOLEM_M | OK | rune_family unlock enters stall pool; crafting parse accepts owned family |
| GOLEM_K1 | OK | `v3_golem_hp` value() multiplies spawn HP in golem_defense.start |
| GOLEM_K2 | OK | `damage` inc filter rune=golem hits golem punch ops via mods_damage |
| GOLEM_N1 | WEAK | slow ring works, but attacks also count as "steps", so it procs faster than every 3rd step |
| GOLEM_KEY | OK | block in combat.move, HP ×3 and damage ×0.4 via value() |
| STONE_M | OK | rune_family unlock enters stall pool; crafting parse accepts owned family |
| STONE_K1 | OK | filter {status:shred} matches the shred ctx in mods_status_params, pct feeds armor |
| STONE_K2 | OK | flat fragments added in _spawn_fragments, one shard VFX per fragment |
| STONE_N1 | OK | fracture to nearest shredded + segment, half of the actual final hit |
| STONE_KEY | FIXED-PENDING | stun works; ×0.7 attack penalty bypassed on body towers in ./game, fixed in pending diff |
| HIVE_M | OK | rune_family unlock enters stall pool; crafting parse accepts owned family |
| HIVE_K1 | OK | `damage` inc filter rune=hive hits bite ops via mods_damage |
| HIVE_K2 | OK | flat beetles added to cap/initial (tower) and total (minis), visual per beetle |
| HIVE_N1 | OK | forced shared mark in tower+minis, ×1.3 on hive Damage ops |
| HIVE_KEY | VFX-MISMATCH | HP/damage ×4 and count 1 work, but the "giant" beetle spawns at the normal 0.8 scale |
| WIND_M | OK | rune_family unlock enters stall pool; crafting parse accepts owned family |

### METEOR_K1
1. Claim: Meteor runes' strike interval −4% per rank (5 ranks, −20% max).
2. Wiring: stat `v3_summon_period`, kind inc −0.04, filter `{rune:"meteor"}`. Read at `game/scripts/tower.gd:673`
   with ctx `{"rune":"meteor"}` (matches) and applied to the timer at `game/scripts/tower.gd:674`;
   also legion path `game/scripts/tower.gd:1132-1133`. No cap for this stat in
   `game/data/meta/progression_v1.json:112-189`, so nothing clamps it away.
3. Gameplay: `value = 1*(1-0.2)=0.80` at rank 5; timer = period × 0.80 ÷ attack-speed factors — direction and
   size correct, ranks scale. No double application (legion branch returns before the normal branch).
4. Visual: no size claim; each strike still calls `game.vfx.meteor` at `game/scripts/tower.gd:832`, so frequency
   is the visible change. OK.
5. Verdict: OK.

### METEOR_K2
1. Claim: Meteor runes' area radius +5% per rank (+25% max).
2. Wiring: stat `area_radius`, inc +0.05, filter `{rune:"meteor"}` (no family key). Read in
   `game/scripts/combat.gd:320-331` `mods_area_params` with ctx `{rune:p.rune, family:p.family}` — matches for
   meteor ops; families allowed at `game/scripts/combat.gd:317`. The scaled params `P` are used by the propagator
   dispatcher `game/scripts/combat_propagators.gd:29`.
3. Gameplay: native path correct — `P.r` is the radius used for target picking
   (`game/scripts/combat_geometry.gd:159-168`, `game/scripts/combat_propagators.gd:263-268`) and the ExpandingRing
   `max_r` (`game/scripts/combat_geometry.gd:25`). Graft path broken: `_meteor_fall` is called with the original
   op, not `P` (`game/scripts/combat_propagators.gd:110-111`), re-reads `p.params` at :484, and picks victims with
   the fixed `METEOR_VICTIM_RADIUS` at :529 (`game/scripts/summon_runtime.gd:6`) — the scaled `r` is never used there.
   Cap [0.5,2.5] at `game/data/meta/progression_v1.json:125-128` does not remove the +25%.
4. Visual: native area burst gets the scaled radius — `game.vfx.area(..., r, ...)` at
   `game/scripts/combat_geometry.gd:162` and `game/scripts/combat_propagators.gd:263`. The falling-meteor telegraph
   is fixed-size (`game/scripts/vfx.gd:1085-1086`, no radius argument) but does not represent the area radius.
5. Verdict: WEAK — pass the scaled `P` into `_meteor_fall` and use `P.r` (or the impact area op's r) for victim picking.

### METEOR_N1
1. Claim: 1 s after a meteor lands, a second ring bursts for half damage.
2. Wiring: flag `v3_meteor_aftershock_ring`, filter `{rune:"meteor"}`, params delay 1.0 / dmg_mult 0.5. Read via
   `has_entry`/`entry_params` at `game/scripts/v3_artifacts.gd:624-628`; hook called from native meteor
   `game/scripts/tower.gd:840` and graft `game/scripts/combat_propagators.gd:537`, ctx rune=meteor matches both.
3. Gameplay: schedules at `delay_s` (`game/scripts/v3_artifacts.gd:641`), damage = Damage-op amount × ctx.power × 0.5
   (:631-638), dealt to enemies within `r` (:647-649); `r` comes from the AreaImpact op and is scaled by
   `area_radius` (:636-637, filter matches on rune). Note `deal` bypasses `mods_damage`/crit, so vs. a boosted main
   hit (e.g. METEOR_KEY ×1.6) the ratio is below a true half of the dealt hit. Legion mini-meteors
   (`game/scripts/minis.gd:116-131`) never call this hook.
4. Visual: `game.vfx.area(..., r, "impact", 1)` at `game/scripts/v3_artifacts.gd:645` uses the same `r` as the
   damage loop at :648. Matches.
5. Verdict: OK.

### METEOR_KEY
1. Claim: Meteors land on the densest spot and deal ×1.6 damage.
2. Wiring: flag `v3_meteor_densest_target` filter `{rune:"meteor"}` + `damage` more +0.6 filter `{rune:"meteor"}`.
   Densest read at `game/scripts/tower.gd:804` (native pick) and `game/scripts/combat_propagators.gd:493` (graft),
   both ctx `{rune:"meteor"}`. Damage read via `game/scripts/combat.gd:262-266` `mods_damage` (op_ctx rune at
   `game/scripts/meta/build_mods.gd:169-173`), multiplied into every Damage hit at `game/scripts/combat.gd:615`.
3. Gameplay: native pick counts neighbours within 1.2 tiles of each in-range candidate
   (`game/scripts/tower.gd:807-821`), graft counts within 4.0 of the event pos
   (`game/scripts/combat_propagators.gd:496-508`); the lead tile is then computed from that target
   (`game/scripts/tower.gd:827`, `game/scripts/combat_propagators.gd:509`). More 0.6 ⇒ ×1.6 exactly; damage cap
   [0.1,5.0] (`game/data/meta/progression_v1.json:149-152`) does not bind alone. Legion mini-meteors ignore the flag.
4. Visual: the meteor VFX is spawned at the (densest) lead point — `game.vfx.meteor(lead, ...)` at
   `game/scripts/tower.gd:832` and `game/scripts/combat_propagators.gd:521` — so the visual lands where the damage does.
5. Verdict: OK.

### GOLEM_M
1. Claim: Unlocks the Golem rune: sold at the stall, usable in crafting.
2. Wiring: no effects; `unlock {type:"rune_family", value:"golem"}`. `game/scripts/meta/faith_tree.gd:156-160`
   collects owned unlocks, :164-171 applies `rune_family` in `build_unlocks`; run-v3 new runs build unlocks from it
   at `game/scripts/game.gd:398-399`. Stall pool: `game/scripts/bazaar_v3.gd:939-942` filters spec families through
   `unlocks.filter("rune", ...)` (`game/scripts/unlocks.gd:181-184,279-292`); golem is in the summons category at
   `game/data/merchants_v4.json:23-28`. Castle-stall subset is picked at `game/scripts/bazaar_v3.gd:661-671`.
3. Gameplay: owned ⇒ `rune_open("golem")` true ⇒ golem enters castle/rune-merchant/gamble pools; crafting accepts
   any spec family and the parser checks only `spec.runes.has(rid)` (`game/scripts/rune_lib.gd:234-236`) — unlocks
   gate new content only (`game/scripts/unlocks.gd:7`). Takes effect from the next run (tree locked mid-run,
   `game/scripts/meta/faith_tree.gd:79,94-96`).
4. Visual: no combat effect; the stall card is the rune item rolled from the pool
   (`game/scripts/bazaar_v3.gd:367-368`). OK.
5. Verdict: OK.

### GOLEM_K1
1. Claim: Golem runes' golem HP +10% per rank (5 ranks, +50% max).
2. Wiring: stat `v3_golem_hp`, inc +0.10, filter `{rune:"golem"}`. Read at `game/scripts/v3_artifacts.gd:215-219`
   `golem_hp_mult` with ctx `{"rune":"golem"}` (matches), called by `game/scripts/golem_defense.gd:26-27` in `start()`.
3. Gameplay: spawn HP = params.hp × hp_scale × mult (:27); both delivery paths call it — tower golem
   `game/scripts/tower.gd:938`, grafted golem `game/scripts/minis.gd:139`. value = 1×(1+0.5)=1.5 at rank 5; no cap
   entry for this stat. Applied once (`start_decay` preserves the preset max_hp, `game/scripts/summon_runtime.gd:16-17`).
4. Visual: HP is numeric; the health bar is a ratio (`game.vfx.summon_health` at
   `game/scripts/golem_defense.gd:35,104`) — no size/count change promised. OK.
5. Verdict: OK.

### GOLEM_K2
1. Claim: Golem runes' damage +6% per rank (5 ranks, +30% max).
2. Wiring: stat `damage`, inc +0.06, filter `{rune:"golem"}`. Read via `mods_damage`
   (`game/scripts/combat.gd:262-266`, called at :615) with op_ctx rune = the Damage op's rune
   (`game/scripts/meta/build_mods.gd:171-173`). Golem punch ops carry rune golem (grades/ops at
   `game/data/rune_mechanics_v1.json:3873-3926`); tower attacks run them at `game/scripts/tower.gd:983-988`,
   mini golems at `game/scripts/minis.gd:349-352`.
3. Gameplay: value = 1×(1+0.06·rank) multiplies hit_amount before armor/deal — correct size/direction, ranks scale.
4. Visual: damage change only; punch VFX takes no size argument (`game.vfx.punch` at `game/scripts/tower.gd:981`).
   No mismatch claim.
5. Verdict: OK.

### GOLEM_N1
1. Claim: Every 3rd golem step Slows everything within 1.2 tiles.
2. Wiring: flag `v3_golem_quake_step`, filter `{rune:"golem"}`, params every_steps 3 / radius_tiles 1.2. Read at
   `game/scripts/v3_artifacts.gd:656-660`; callers pass ctx filter `{rune:"golem"}` — matches. Call sites: tower walk
   `game/scripts/tower.gd:959`, tower attack `game/scripts/tower.gd:980`, mini walk `game/scripts/minis.gd:312`,
   mini strike `game/scripts/minis.gd:347`.
3. Gameplay: crossing logic at `game/scripts/v3_artifacts.gd:661-665` fires every 3rd counted step, slow op
   (pct 0.3, dur 1.5) applied within r at :666-674 — but attacks also increment the counter (:980 and :347 above),
   so a stationary/adjacent golem procs roughly every 3 attacks, faster than "every 3rd step".
4. Visual: `game.vfx.area(..., r, "physical", 1)` at `game/scripts/v3_artifacts.gd:671` uses the same r=1.2 as the
   slow loop at :673. Matches.
5. Verdict: WEAK — remove the attack/strike step increments (`game/scripts/tower.gd:980`, `game/scripts/minis.gd:347`) so only walked tiles count.

### GOLEM_KEY
1. Claim: Golems block the road; HP ×3, damage ×0.4.
2. Wiring: flag `v3_golem_block_path` filter `{rune:"golem"}`; `v3_golem_hp` more +2.0 filter `{rune:"golem"}`;
   `damage` more −0.6 filter `{rune:"golem"}`. Block read at `game/scripts/combat.gd:1410`; HP via
   `game/scripts/v3_artifacts.gd:219`; damage via `mods_damage` (`game/scripts/combat.gd:615`).
3. Gameplay: non-forced enemy movement is zeroed when within contact radius (0.75 tiles from spec) of a live tower
   or mini golem (`game/scripts/combat.gd:1411-1426`) — enemies halt at the golem. HP: (1+inc)×3.0; damage:
   ×0.4 before other inc entries (e.g. GOLEM_K2 stacks multiplicatively per `game/scripts/meta/build_mods.gd:102`).
4. Visual: no size/count change promised; the blocker is the golem body itself, and enemies visibly stop at it.
   No separate ring VFX in the block code (`game/scripts/combat.gd:1410-1426`).
5. Verdict: OK.

### STONE_M
1. Claim: Unlocks the Stone rune: sold at the stall, usable in crafting.
2. Wiring: `unlock {type:"rune_family", value:"stone"}` → `game/scripts/meta/faith_tree.gd:171` in `build_unlocks`,
   taken at run start `game/scripts/game.gd:398-399`. Stall pool `game/scripts/bazaar_v3.gd:939-942` via
   `game/scripts/unlocks.gd:181-184`; stone is in the elements category (`game/data/merchants_v4.json:11-22`).
3. Gameplay: same mechanism as GOLEM_M — family enters the open pool; crafting parser accepts any spec family
   (`game/scripts/rune_lib.gd:234-236`), locks gate new content only (`game/scripts/unlocks.gd:7`).
4. Visual: rune item in the stall pool (`game/scripts/bazaar_v3.gd:367-368`); no combat VFX change. OK.
5. Verdict: OK.

### STONE_K1
1. Claim: Shred strength +8% per rank (5 ranks, +40% max).
2. Wiring: stat `v3_shred_potency`, inc +0.08, filter `{status:"shred"}` (no rune key). Read at
   `game/scripts/combat.gd:297-301` in `mods_status_params`; the ctx there includes `"status": s`
   (`game/scripts/combat.gd:278`), so the filter matches for shred applications from any source. Caller chain:
   `game/scripts/combat_statuses.gd:23` → `mods_status_params`; stone shred op carries pct
   (`game/data/rune_mechanics_v1.json:2352-2357`).
3. Gameplay: `q.pct = pct × (1+0.4)` at rank 5, stored on the status record
   (`game/scripts/combat_statuses.gd:71-79`) and read as armor reduction in
   `game/scripts/enemy.gd:711-712,724`. No cap for this stat; not clamped in the shred branch (unlike slow at
   `game/scripts/combat.gd:296`), size correct.
4. Visual: strength is a numeric armor fraction; the shred status visual is presence-based, and no size/duration
   change is promised. OK.
5. Verdict: OK.

### STONE_K2
1. Claim: Stone hits throw +1 more fragment per rank (2 ranks, +2 max).
2. Wiring: stat `v3_stone_fragments_add`, flat +1/rank, filter `{rune:"stone"}`. Read via `bm.flat(...)` at
   `game/scripts/combat_propagators.gd:287` with ctx `{rune:p.rune}` — stone SpawnFragments ops carry rune stone
   (`game/data/rune_mechanics_v1.json:2358-2362`), matches; meteor fragments carry rune meteor and are excluded.
3. Gameplay: count = P.n + flat (rank-scaled value from `game/scripts/meta/faith_tree.gd:145`), loop spawns that many
   fragments/targets at `game/scripts/combat_propagators.gd:288-299`. Flat kind sums correctly
   (`game/scripts/meta/build_mods.gd:111-118`).
4. Visual: one `game.vfx.shard` per fragment including extras — hit at
   `game/scripts/combat_propagators.gd:298`, miss at :293, index i over the enlarged count. Matches.
5. Verdict: OK.

### STONE_N1
1. Claim: Cracks open between Shredded enemies, hitting for half.
2. Wiring: flag `v3_stone_fracture_arc`, filter `{rune:"stone"}`, params hit_mult 0.5. Read at
   `game/scripts/v3_artifacts.gd:566-568` with fctx `{rune:"stone"}` (:557); hook called only for stone Damage ops
   at `game/scripts/combat.gd:646-647`.
3. Gameplay: requires the victim to have shred (:566), finds the nearest other shredded enemy within 2.5 tiles
   (:571-576), deals `hit_amount × 0.5` to it and to enemies on the segment (≤0.4) (:583-586) — hit_amount is the
   actual final hit (`game/scripts/combat.gd:641-647`), so the half is exact. Re-entry guarded by
   `v3_fracture_arc` ctx flag (:566,578-579).
4. Visual: `game.vfx.link(e.pos, best.pos, "physical", "çatlak")` at `game/scripts/v3_artifacts.gd:580` draws exactly
   the crack between the two shredded enemies. Matches.
5. Verdict: OK.

### STONE_KEY
1. Claim: Stone hits Stun for 0.4 s; stone towers attack ×0.7 as fast.
2. Wiring: flag `v3_stone_hit_stun` filter `{rune:"stone"}` params stun_s 0.4; `attack_speed` more −0.3 filter
   `{rune:"stone"}`. Stun read at `game/scripts/v3_artifacts.gd:558-565`, hook called at
   `game/scripts/combat.gd:646-647`. Attack speed read via tower `_mod("attack_speed")` at
   `game/scripts/tower.gd:457-465` (ctx rune = tower rune at :488) — but body towers do not use that function for
   cadence: `game/scripts/tower.gd:631-639` routes them to `Bodies.step`, whose period at
   `game/scripts/bodies.gd:217-220` uses `speed_mult(t)` (`game/scripts/bodies.gd:203-214`: artifacts + aura only,
   no `_mod`).
3. Gameplay: stun sets `stun_until` for `control_dur(0.4 × control_factor)` (`game/scripts/v3_artifacts.gd:560-562`;
   resist/grace handling in `game/scripts/combat_statuses.gd:538-560`) — works on all stone hits. Attack penalty:
   class (non-body) stone towers get ×0.7 via `attack_speed()`; body stone towers get no penalty in ./game.
   Fixed pending: `pending/review_fixes.diff` changes `Bodies.period` to use `t.attack_speed(target)`
   (diff lines 240-254 in the bodies.gd hunk) and `attack_speed(target)` keeps the `_mod("attack_speed")` ramp
   (diff lines 1788-1798 in the tower.gd hunk).
4. Visual: stun VFX at `game/scripts/v3_artifacts.gd:563` (`game.vfx.stun(e)`); attack-speed change has no size
   visual. Stun visual present on the working path.
5. Verdict: FIXED-PENDING — apply the pending Bodies.period/attack_speed fix so body stone towers also run ×0.7.

### HIVE_M
1. Claim: Unlocks the Hive rune: sold at the stall, usable in crafting.
2. Wiring: `unlock {type:"rune_family", value:"hive"}` → `game/scripts/meta/faith_tree.gd:171`; run-v3 snapshot at
   `game/scripts/game.gd:398-399`. Stall pool `game/scripts/bazaar_v3.gd:939-942` via
   `game/scripts/unlocks.gd:181-184`; hive is in the summons category (`game/data/merchants_v4.json:23-28`).
3. Gameplay: same mechanism as GOLEM_M — family enters the open pool; crafting parser accepts any spec family
   (`game/scripts/rune_lib.gd:234-236`).
4. Visual: rune item in the stall pool (`game/scripts/bazaar_v3.gd:367-368`); no combat VFX change. OK.
5. Verdict: OK.

### HIVE_K1
1. Claim: Hive runes' damage +6% per rank (5 ranks, +30% max).
2. Wiring: stat `damage`, inc +0.06, filter `{rune:"hive"}`. Read via `mods_damage`
   (`game/scripts/combat.gd:262-266`), op_ctx rune from the bite Damage op
   (`game/scripts/meta/build_mods.gd:171-173`; bite op at `game/data/rune_mechanics_v1.json:4270-4274`). Applied in
   tower hive at `game/scripts/tower.gd:1058-1060` and mini hive at `game/scripts/minis.gd:349-352`.
3. Gameplay: hit ×(1+0.06·rank); separate from the giant/focus multipliers in `game/scripts/combat.gd:626-632`
   (no double application of this stat).
4. Visual: damage numeric only; bite delivery has no size argument. OK.
5. Verdict: OK.

### HIVE_K2
1. Claim: Hives release +1 more beetle per rank (2 ranks, +2 max).
2. Wiring: stat `v3_hive_beetles_add`, flat +1/rank, filter `{rune:"hive"}`. Read by
   `game/scripts/v3_artifacts.gd:204-208` `hive_beetle_bonus` with ctx `{rune:"hive"}` (matches), flat-summed per
   `game/scripts/meta/build_mods.gd:111-118`.
3. Gameplay: tower hive cap and initial count include the bonus (`game/scripts/tower.gd:999,1013-1014`) and spawning
   refills to cap at :1022-1025; grafted hive spawns `beetles + bonus` total at `game/scripts/minis.gd:155-157`.
4. Visual: every extra beetle gets its own summon node — tower `game.vfx.summon(..., 0.8, ...)` at
   `game/scripts/tower.gd:1081`, minis `_node(..., 0.8*SCALE, ...)` at `game/scripts/minis.gd:186`. Count matches.
5. Verdict: OK.

### HIVE_N1
1. Claim: Beetles focus one target and deal ×1.3 damage.
2. Wiring: flag `v3_hive_swarm_focus`, filter `{rune:"hive"}`, params dmg_mult 1.3. Focus read at
   `game/scripts/tower.gd:1028` and `game/scripts/minis.gd:262`; damage read at `game/scripts/combat.gd:630-632`
   for hive Damage ops (ctx `{rune:"hive"}` matches).
3. Gameplay: tower hive forces a shared mark and assigns it to every beetle
   (`game/scripts/tower.gd:1029-1045`); mini hive does the same for mother and children
   (`game/scripts/minis.gd:263-277,284-286`). Damage: hit_amount ×1.3 in the Damage handler — alone exactly ×1.3
   (stacks multiplicatively with HIVE_K1/giant if also owned, per the separate multipliers at
   `game/scripts/combat.gd:615,627-632`).
4. Visual: focus marker drawn on the shared target — `game.vfx.focus(mark)` at `game/scripts/tower.gd:1035` and
   `game/scripts/minis.gd:269`. Matches.
5. Verdict: OK.

### HIVE_KEY
1. Claim: Hives release one giant beetle: HP and bite ×4.
2. Wiring: flag `v3_hive_giant_beetle`, filter `{rune:"hive"}`, params count 1 / hp_mult 4.0 / dmg_mult 4.0. Read at
   `game/scripts/tower.gd:997-998,1009,1013,1022`, `game/scripts/minis.gd:145-155`, damage at
   `game/scripts/combat.gd:627-629`; all ctx `{rune:"hive"}` — matches.
3. Gameplay: count forced to 1 and HP preset ×4 (preserved by `start_decay`,
   `game/scripts/summon_runtime.gd:16-17`) on both paths; bite ×4 in combat. Tower reproduction is suppressed when
   giant (`game/scripts/tower.gd:1068`), but the mini reproduction at `game/scripts/minis.gd:366-370` has no giant
   guard, so a grafted brood hive in minis can add beetles back.
4. Visual: VFX-MISMATCH — the beetle spawns at the normal scale: tower `_spawn_beetle` always passes 0.8 at
   `game/scripts/tower.gd:1081` (no hp/giant scaling), mini main bug fixed at 0.8×SCALE at
   `game/scripts/minis.gd:153`. Count (1) is visible; "giant" size is not.
5. Verdict: VFX-MISMATCH — scale the giant beetle's summon node (e.g. ×~1.6-2 with the ×4 HP) in both spawn paths, and add the giant guard to mini reproduction.

### WIND_M
1. Claim: Unlocks the Wind rune: sold at the stall, usable in crafting.
2. Wiring: `unlock {type:"rune_family", value:"wind"}` → `game/scripts/meta/faith_tree.gd:171`; run-v3 snapshot at
   `game/scripts/game.gd:398-399`. Stall pool `game/scripts/bazaar_v3.gd:939-942` via
   `game/scripts/unlocks.gd:181-184`; wind exists in the spec (`game/data/rune_mechanics_v1.json:4832`) and is in
   the elements category (`game/data/merchants_v4.json:21`).
3. Gameplay: same mechanism as GOLEM_M — family enters the open pool; crafting parser accepts any spec family
   (`game/scripts/rune_lib.gd:234-236`).
4. Visual: rune item in the stall pool (`game/scripts/bazaar_v3.gd:367-368`); no combat VFX change. OK.
5. Verdict: OK.

REPORT COMPLETE
