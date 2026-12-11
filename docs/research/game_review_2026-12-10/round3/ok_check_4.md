| id | verdict | reason |
|---|---|---|
| POISON_M | CONFIRMED-OK | Unlock grants rune_family poison; v3 bazaar/merchant pools and rune_open read it; owned runes craft regardless. |
| POISON_K1 | CONFIRMED-OK | Damage inc, filter dot+status poison, matches op_ctx at the DoT tick (mods_damage dot=true). |
| POISON_K2 | CONFIRMED-OK | dot_max_stacks flat feeds extra_max_stacks and the live tick cap. |
| POISON_KEY | PROBLEM (WEAK) | Damage ×0.7 works, but shred is max(native, 0.02): at poison G3+ the node's shred adds nothing. |
| VOLCANO_M | CONFIRMED-OK | Same unlock chain as POISON_M for volcano. |
| VOLCANO_K1 | CONFIRMED-OK | field_duration, filter rune volcano, applied in make_field/trailing strip to the lava_pool field. |
| VOLCANO_N1 | CONFIRMED-OK | Extra blob count reaches the lava_blob VFX loop in both tower and mini volcano. |
| METEOR_M | CONFIRMED-OK | Same unlock chain for meteor. |
| METEOR_K1 | CONFIRMED-OK | v3_summon_period scales the native (and Legion) meteor timer; −4%/rank, ×0.8 at rank 5. |
| METEOR_N1 | PROBLEM (WEAK) | Native path OK, but graft path uses default 17 dmg (depth-0 gate) and the mini/Legion meteor path never calls it. |
| METEOR_KEY | PROBLEM (WEAK) | ×1.6 damage everywhere and densest on native+graft, but the mini/Legion meteor path bypasses densest targeting. |
| GOLEM_M | CONFIRMED-OK | Same unlock chain for golem. |
| GOLEM_K1 | CONFIRMED-OK | v3_golem_hp multiplies golem max HP at spawn (tower and mini), health bar follows. |
| GOLEM_K2 | CONFIRMED-OK | Damage inc, filter rune golem, matches golem Damage ops via op_ctx. |
| GOLEM_KEY | CONFIRMED-OK | Block flag stops natural movement at live golems; HP ×3 (more 2.0) and damage ×0.4 (more −0.6) compose correctly. |
| STONE_M | CONFIRMED-OK | Same unlock chain for stone. |
| STONE_K1 | CONFIRMED-OK | v3_shred_potency multiplies shred pct at status application, filter status shred matched. |
| STONE_K2 | CONFIRMED-OK | Extra fragments added to the SpawnFragments count; one shard VFX per fragment incl. misses. |
| STONE_N1 | CONFIRMED-OK | Fracture arc between shredded enemies, half of final hit, link VFX drawn. |
| HIVE_M | CONFIRMED-OK | Same unlock chain for hive. |
| HIVE_K1 | CONFIRMED-OK | Damage inc, filter rune hive, matches beetle bite Damage ops (tower and mini). |
| HIVE_K2 | CONFIRMED-OK | Bonus beetles enter cap and initial count; each spawns a summon VFX node. |
| HIVE_N1 | CONFIRMED-OK | Focus mark targeting plus ×1.3 bite multiplier on tower and mini hive paths. |
| WIND_M | CONFIRMED-OK | Same unlock chain for wind. |
| WIND_K2 | CONFIRMED-OK | Damage inc, filter rune wind, matches wind Damage ops. |

Method and limits: every item was re-traced in the text copy only (no Godot run, no files in `game/` modified): node data -> `FaithTree.mod_entries` (rank scaling, flag conversion, `game/scripts/meta/faith_tree.gd:136`) -> `game.sync_build` which adds faith entries only when `RunV3.active(self)` (`game/scripts/game.gd:2174`) -> `BuildMods.value/flat/has_entry/entry_params` with filter matching (`game/scripts/meta/build_mods.gd:84`, `game/scripts/meta/build_mods.gd:111`, `game/scripts/meta/build_mods.gd:129`) and caps (`game/scripts/meta/build_mods.gd:159`) -> the combat/tower/minis call site -> the VFX call argument. Rendered appearance itself is UNVERIFIED (calls and arguments traced, no GPU run). Common cap facts used below: `damage` is capped to [0.1, 5.0] (`game/data/meta/progression_v1.json:149`) and `field_duration` to [0.5, 3.0] (`game/data/meta/progression_v1.json:133`); custom `v3_*` stats and `dot_max_stacks` have no caps entry, so `_cap` returns the value unchanged (`game/scripts/meta/build_mods.gd:159`).

### POISON_M
- Verdict: CONFIRMED-OK
- Evidence: Node unlock `rune_family=poison` is turned into a run unlock by `build_unlocks` (`game/scripts/meta/faith_tree.gd:164`, apply at `game/scripts/meta/faith_tree.gd:174`) and fresh RunV3 runs use it (`game/scripts/game.gd:398`). `apply_unlock("rune_family")` grants into `rune_families` (`game/scripts/unlocks.gd:122`), `rune_open` checks membership (`game/scripts/unlocks.gd:181`), and `filter("rune")` is what the v3 bazaar pool uses (`game/scripts/unlocks.gd:279`, `game/scripts/bazaar_v3.gd:943`). The castle shelf is capped at 8 picks (`game/scripts/bazaar_v3.gd:663`), but families not on the shelf form the visiting rune-merchant pool (`game/scripts/bazaar_v3.gd:973`), and direct castle buying is gated by that shelf list (`game/scripts/game.gd:3283`). Crafting has no `rune_open` gate for owned runes (`game/scripts/unlocks.gd:7`, `game/scripts/rune_store.gd` has no `rune_open` use).
- Fix: none required. If "sold at the stall" is meant as a guarantee on the castle shelf specifically, the text should say so, because the shelf is intentionally capped at 8 with overflow going to visiting merchants.

### POISON_K1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `damage/inc 0.06` with filter `{dot:true, status:"poison"}`. Rank scaling multiplies `per_rank` by rank (`game/scripts/meta/faith_tree.gd:136`), so rank 5 = +30% (`(1+inc)` in `game/scripts/meta/build_mods.gd:84`), inside the damage cap [0.1, 5.0] (`game/data/meta/progression_v1.json:149`). At the tick, `dot_tick` calls `mods_damage(op, root, true)` with the stored poison op (`game/scripts/combat_statuses.gd:734`, op at `game/scripts/combat_statuses.gd:688`). `mods_damage` builds `op_ctx(op, ctx, dot=true)`, which sets `status` from the op params only for ticks (`game/scripts/meta/build_mods.gd:169`, `game/scripts/combat.gd:262`); the poison op params carry `status:"poison"` (`game/data/rune_mechanics_v1.json:1789`). The scaled amount then goes through `deal` and the tick VFX is emitted at `game/scripts/combat_statuses.gd:752`.
- Fix: none required.

### POISON_K2
- Verdict: CONFIRMED-OK
- Evidence: Entry is `dot_max_stacks/flat 1` per rank, filter `{status:"poison"}`, ranks 2. `mods_status_params` builds ctx with the status name (`game/scripts/combat.gd:282`) and adds `int(m.flat("dot_max_stacks", c))` to `extra_max_stacks` for DoT statuses (`game/scripts/combat.gd:287`), which is reached from `apply_status` (`game/scripts/combat_statuses.gd:23`). `dot_max_stacks(p)` is base + extra (`game/scripts/combat_statuses.gd:391`), is written into the record as `max_st` when it differs (`game/scripts/combat_statuses.gd:310`), and the tick cap uses `maxi(dot_max_stacks(p), v.max_st)` (`game/scripts/combat_statuses.gd:724`). No cap entry exists for `dot_max_stacks`, and `flat()` is uncapped (`game/scripts/meta/build_mods.gd:111`).
- Fix: none required.

### POISON_KEY
- Verdict: PROBLEM (WEAK) — shred component has no incremental effect at poison G3+; the ×0.7 damage penalty still applies.
- Evidence: The damage part is real: `damage/more −0.3`, filter `{dot:true, status:"poison"}`, applied at the poison tick through `mods_damage(op, root, true)` (`game/scripts/combat_statuses.gd:734`) and the `more` product (`game/scripts/meta/build_mods.gd:84`). The shred part is not additive: `_dot_acid` takes `maxf(native acid_shred, faith flat)` on poison (`game/scripts/combat_statuses.gd:250`), and `effective_armor` likewise takes `maxf(per_stack, record acid_shred)` (`game/scripts/enemy.gd:716`, summed per stack at `game/scripts/enemy.gd:718`, floor-clamped at `game/scripts/enemy.gd:724`). Native poison already shreds 0.02/stack at G3, 0.025 at G4, 0.03 at G5 (`game/data/rune_mechanics_v1.json:1764`), so at G3+ owning the keystone changes shred by exactly 0 while still applying ×0.7 damage. The G1 test in `game/tests/test_v3_stats.gd:424` does not expose this because G1/G2 have no native acid.
- Fix: Make the node additive and retitle it: in `_dot_acid` (`game/scripts/combat_statuses.gd:250`) and in `enemy.gd:721` use base + faith flat instead of max, and change the text to "+0.02 shred per stack". Alternatively keep the absolute 0.02 floor but waive the damage penalty once native acid is present; additivity is the honest reading of a bought node.

### VOLCANO_M
- Verdict: CONFIRMED-OK
- Evidence: Identical chain to POISON_M with `rune_family=volcano`: `game/scripts/meta/faith_tree.gd:174` -> `game/scripts/unlocks.gd:122` -> `game/scripts/unlocks.gd:181` -> v3 pool `game/scripts/bazaar_v3.gd:943`; castle shelf cap/overflow at `game/scripts/bazaar_v3.gd:663` and `game/scripts/bazaar_v3.gd:973`; owned runes remain craftable (`game/scripts/unlocks.gd:7`).
- Fix: none required (same shelf wording note as POISON_M).

### VOLCANO_K1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `field_duration/inc 0.06`, filter `{rune:"volcano"}`, rank 5 = ×1.30, inside the field_duration cap [0.5, 3.0] (`game/data/meta/progression_v1.json:133`). Both field entry points apply it with ctx `{rune, kind}` taken from the op: `make_field` (`game/scripts/combat_fields.gd:150`) and the trailing-strip path (`game/scripts/combat.gd:1361`); the scaled `fdur` becomes both `left` and `dur` (`game/scripts/combat_fields.gd:158`). The volcano ground field is the lava pool (`game/data/rune_mechanics_v1.json:3578`, `pool_dur` from G4 grades at `game/data/rune_mechanics_v1.json:3540`), whose op rune is volcano (compiler sets `rune` from the node, `game/scripts/rune_lib.gd:683`), so the filter matches. Field VFX strength/lifetime read `f.left/f.dur` (`game/scripts/vfx.gd:1913`), so the pool visibly lasts longer.
- Fix: none required. Note the precondition is inherent: volcano has no ground field before the G4 lava-pool ability.

### VOLCANO_N1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `v3_volcano_extra_splash/flat 1`, filter `{rune:"volcano"}` (flag converted to flat 1 at `game/scripts/meta/faith_tree.gd:148`). Tower volcano adds `bm.flat(..., {"rune":"volcano"})` to `P.blobs` (`game/scripts/tower.gd:893`) and the loop calls `vfx.lava_blob` once per blob (`game/scripts/tower.gd:898`, VFX at `game/scripts/tower.gd:902`), with extra blobs delivering `hit_ops + extra_blobs`. The mini/grafted volcano does the same (`game/scripts/minis.gd:233`, loop and `vfx.lava_blob` at `game/scripts/minis.gd:238`).
- Fix: none required.

### METEOR_M
- Verdict: CONFIRMED-OK
- Evidence: Identical unlock chain with `rune_family=meteor`: `game/scripts/meta/faith_tree.gd:174` -> `game/scripts/unlocks.gd:122` -> `game/scripts/unlocks.gd:181` -> `game/scripts/bazaar_v3.gd:943`; shelf cap/overflow `game/scripts/bazaar_v3.gd:663` / `game/scripts/bazaar_v3.gd:973`.
- Fix: none required (same shelf wording note as POISON_M).

### METEOR_K1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `v3_summon_period/inc −0.04`, filter `{rune:"meteor"}`, rank 5 = ×0.80 via `value()` (`game/scripts/meta/build_mods.gd:84`); no cap entry for this stat (`game/scripts/meta/build_mods.gd:159`). The native meteor timer multiplies the period by `mods.value("v3_summon_period", 1.0, {"rune":"meteor"})` (`game/scripts/tower.gd:674`), and the Legion path does the same (`game/scripts/tower.gd:1138`). Scope note: a grafted meteor mini has no period parameter — it is spawned by the host event and lands after `delay` (`game/scripts/minis.gd:116`) — so the node correctly scales the meteor period stat that only the native tower owns.
- Fix: none required.

### METEOR_N1
- Verdict: PROBLEM (WEAK) — native tower meteor is correct, but the grafted MeteorFall path computes the wrong damage/radius and the mini/Legion meteor path never triggers the ring.
- Evidence: `on_meteor_impact` schedules the ring after `delay_s` (default 1.0), plays `vfx.area(..., r, "impact", 1)` and deals `final_dmg` to enemies within `r` (`game/scripts/v3_artifacts.gd:634`, VFX/deal at `game/scripts/v3_artifacts.gd:653`). It is called from the native tower impact (`game/scripts/tower.gd:841`) and from the graft propagator (`game/scripts/combat_propagators.gd:543`). Two defects: (1) damage/radius extraction only accepts a depth-0 Damage op (`game/scripts/v3_artifacts.gd:643`); graft impact Damage ops inherit the donor depth (inline kids keep parent depth, `game/scripts/rune_lib.gd:690`), so grafted meteors fall back to the hardcoded `dmg=17.0, r=1.0` (`game/scripts/v3_artifacts.gd:641`) regardless of grade/scaling — not half of the actual meteor hit. (2) The mini meteor branch (`MeteorCall` via minis, used by Legion) schedules its impact without ever calling `on_meteor_impact` (`game/scripts/minis.gd:126`). The native path also computes half of base amount × ctx.power only (`game/scripts/v3_artifacts.gd:650`), ignoring the ×1.6 from METEOR_KEY/crit that the main hit received.
- Fix: In `on_meteor_impact`, take the strongest/last Damage op regardless of depth (or at the summon's depth) and use its amount; call `on_meteor_impact` from the minis meteor branch (`game/scripts/minis.gd:126`) as well; optionally scale by the same `mods_damage` factor as the main hit so "half damage" means half of the delivered hit.

### METEOR_KEY
- Verdict: PROBLEM (WEAK) — ×1.6 damage works on all paths; densest targeting works on native and graft paths but is bypassed on the mini/Legion meteor path.
- Evidence: Damage entry `damage/more +0.6`, filter `{rune:"meteor"}`, reaches every meteor Damage delivery via `mods_damage`/`op_ctx` (`game/scripts/combat.gd:619`, `game/scripts/combat.gd:262`, `game/scripts/meta/build_mods.gd:100`), inside the damage cap. Densest: native `_meteor_pick` counts alive enemies within 1.2 tiles of each in-range candidate and returns the best (`game/scripts/tower.gd:803`), which then leads the landing point and the `vfx.meteor` call (`game/scripts/tower.gd:826`); the graft propagator does the same search within 4 tiles and leads the aim (`game/scripts/combat_propagators.gd:499`). But the mini/Legion meteor branch leads the original target directly with no densest search (`game/scripts/minis.gd:120`), so with that path the meteor does not land on the densest spot.
- Fix: Extract the densest-candidate search into one helper and use it in the minis meteor branch (`game/scripts/minis.gd:116`) as well as in `tower.gd:803` and `combat_propagators.gd:499`.

### GOLEM_M
- Verdict: CONFIRMED-OK
- Evidence: Identical unlock chain with `rune_family=golem`: `game/scripts/meta/faith_tree.gd:174` -> `game/scripts/unlocks.gd:122` -> `game/scripts/unlocks.gd:181` -> `game/scripts/bazaar_v3.gd:943`; shelf cap/overflow `game/scripts/bazaar_v3.gd:663` / `game/scripts/bazaar_v3.gd:973`.
- Fix: none required (same shelf wording note as POISON_M).

### GOLEM_K1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `v3_golem_hp/inc 0.10`, filter `{rune:"golem"}`, rank 5 = ×1.5. `golem_hp_mult` evaluates it with ctx `{"rune":"golem"}` (`game/scripts/v3_artifacts.gd:220`), and `GolemDefense.start` sets `max_hp = params.hp * hp_scale * hp_mult` for both callers — tower golem (`game/scripts/tower.gd:939`) and mini golem (`game/scripts/minis.gd:139`) — via `game/scripts/golem_defense.gd:25`. The health bar VFX is fed `hp/max_hp` (`game/scripts/golem_defense.gd:35`, `game/scripts/golem_defense.gd:104`), so the ×HP is visible as a slower-depleting bar and longer life. No cap entry for `v3_golem_hp`.
- Fix: none required.

### GOLEM_K2
- Verdict: CONFIRMED-OK
- Evidence: Entry is `damage/inc 0.06`, filter `{rune:"golem"}`, rank 5 = ×1.30 within the damage cap. Golem punch is a Damage op (`game/data/rune_mechanics_v1.json:3922`) whose `rune` field is the golem node (`game/scripts/rune_lib.gd:683`), so `op_ctx` (`game/scripts/meta/build_mods.gd:169`) matches at the Damage delivery in `mods_damage` (`game/scripts/combat.gd:619`). This covers tower punches/ground slams and mini golem strikes, both of which deliver Damage ops through `run_event`.
- Fix: none required.

### GOLEM_KEY
- Verdict: CONFIRMED-OK
- Evidence: Three entries, all filter `{rune:"golem"}`: block flag (converted to flat, `game/scripts/meta/faith_tree.gd:148`) checked in `combat.move` — natural movement (`forced=false` only, `game/scripts/combat.gd:1410`) is zeroed when a live tower golem (`game/scripts/combat.gd:1417`) or mini golem (`game/scripts/combat.gd:1423`) is within contact radius, with the counter at `game/scripts/combat.gd:1428`. HP `more +2.0` = ×3.0 through the same `golem_hp_mult` value call as GOLEM_K1 (`game/scripts/v3_artifacts.gd:223`, `more` product at `game/scripts/meta/build_mods.gd:100`); combined with GOLEM_K1 it composes multiplicatively as the text's per-node numbers imply. Damage `more −0.6` = ×0.4 via `mods_damage` (`game/scripts/combat.gd:619`), above the 0.1 damage floor even combined with GOLEM_K2 (0.4 × 1.3 = 0.52).
- Fix: none required. Forced moves (push/pull) bypassing the block is the existing `forced` contract in `move`, not a silent removal.

### STONE_M
- Verdict: CONFIRMED-OK
- Evidence: Identical unlock chain with `rune_family=stone`: `game/scripts/meta/faith_tree.gd:174` -> `game/scripts/unlocks.gd:122` -> `game/scripts/unlocks.gd:181` -> `game/scripts/bazaar_v3.gd:943`; shelf cap/overflow `game/scripts/bazaar_v3.gd:663` / `game/scripts/bazaar_v3.gd:973`.
- Fix: none required (same shelf wording note as POISON_M).

### STONE_K1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `v3_shred_potency/inc 0.08`, filter `{status:"shred"}` (no rune filter, matching the unqualified "Shred strength" text), rank 5 = ×1.40. In `mods_status_params` the ctx carries the status name (`game/scripts/combat.gd:282`) and the shred branch multiplies `pct` by `m.value("v3_shred_potency", sp2, c)` (`game/scripts/combat.gd:301`). Shred applications reach it via `apply_status` (`game/scripts/combat_statuses.gd:23`) and the scaled pct is stored on the record (`game/scripts/combat_statuses.gd:71`); `effective_armor` then subtracts it (`game/scripts/enemy.gd:711`). No cap entry for `v3_shred_potency`; the only floor is armor itself clamped at 0 (`game/scripts/enemy.gd:724`).
- Fix: none required.

### STONE_K2
- Verdict: CONFIRMED-OK
- Evidence: Entry is `v3_stone_fragments_add/flat 1`, filter `{rune:"stone"}`, ranks 2 = +2. In `_spawn_fragments` the count is `int(P.n) + flat(..., {"rune": p.rune})` (`game/scripts/combat_propagators.gd:293`); stone fragment ops carry rune stone, other SpawnFragments users (e.g. meteor) correctly fail the filter. Every counted fragment emits one `vfx.shard` — on a miss with null target and on a hit with the target (`game/scripts/combat_propagators.gd:299`, `game/scripts/combat_propagators.gd:304`) — so the changed count reaches VFX. Precondition is inherent: the fragments op exists from stone G3 (`game/data/rune_mechanics_v1.json:2332`, op at `game/data/rune_mechanics_v1.json:2358`).
- Fix: none required.

### STONE_N1
- Verdict: CONFIRMED-OK
- Evidence: Flag entry (params `hit_mult 0.5`) checked in `on_stone_hit` after a stone Damage delivery (`game/scripts/combat.gd:650`, final hit passed at `game/scripts/combat.gd:647`). The hook requires the primary enemy to already have `shred` and finds the nearest other shredded enemy within 2.5 tiles (`game/scripts/v3_artifacts.gd:578`, search at `game/scripts/v3_artifacts.gd:582`), draws `vfx.link` between them (`game/scripts/v3_artifacts.gd:592`), and deals `hit_amount * mult` to the best target and enemies on the segment (`game/scripts/v3_artifacts.gd:596`). The `v3_fracture_arc` ctx flag prevents the fracture's own deal from re-entering (`game/scripts/v3_artifacts.gd:590`).
- Fix: none required. Note the text's own precondition: the fracture needs shred already present (from an earlier hit or another source), it does not fire on the very first application of shred in the same event.

### HIVE_M
- Verdict: CONFIRMED-OK
- Evidence: Identical unlock chain with `rune_family=hive`: `game/scripts/meta/faith_tree.gd:174` -> `game/scripts/unlocks.gd:122` -> `game/scripts/unlocks.gd:181` -> `game/scripts/bazaar_v3.gd:943`; shelf cap/overflow `game/scripts/bazaar_v3.gd:663` / `game/scripts/bazaar_v3.gd:973`.
- Fix: none required (same shelf wording note as POISON_M).

### HIVE_K1
- Verdict: CONFIRMED-OK
- Evidence: Entry is `damage/inc 0.06`, filter `{rune:"hive"}`, rank 5 = ×1.30 within the damage cap. The hive bite is a Damage op (`game/data/rune_mechanics_v1.json:4270`) with rune hive (`game/scripts/rune_lib.gd:683`), delivered by tower beetles (`game/scripts/tower.gd:1061`) and mini hive strikes (`game/scripts/minis.gd:353`) through `run_event`, where `mods_damage` applies the inc via `op_ctx` (`game/scripts/combat.gd:619`, `game/scripts/meta/build_mods.gd:169`).
- Fix: none required.

### HIVE_K2
- Verdict: CONFIRMED-OK
- Evidence: Entry is `v3_hive_beetles_add/flat 1`, filter `{rune:"hive"}`, ranks 2 = +2, summed in `hive_beetle_bonus` (`game/scripts/v3_artifacts.gd:208`, flat at `game/scripts/v3_artifacts.gd:213`). Tower hive adds the bonus to both the cap (`game/scripts/tower.gd:1023`) and the initial spawn count (`game/scripts/tower.gd:1014`), and each beetle is a `vfx.summon` node (`game/scripts/tower.gd:1087`). Mini hive uses the same bonus for its total beetle count (`game/scripts/minis.gd:156`) and spawns the extra beetles as nodes (`game/scripts/minis.gd:187`). The giant-beetle keystone (outside this group) intentionally overrides the bonus (`game/scripts/tower.gd:1000`).
- Fix: none required.

### HIVE_N1
- Verdict: CONFIRMED-OK
- Evidence: Flag entry with params `dmg_mult 1.3`. Damage: in the Damage delivery, hive-rune hits are multiplied by `entry_params(...).get("dmg_mult", 1.3)` (`game/scripts/combat.gd:634`), on top of HIVE_K1's inc already folded into `hit_amount` (`game/scripts/combat.gd:619`). Focus: tower hive enables the focus mark even when the rune's own `focus` stat is 0 (`game/scripts/tower.gd:1029`), picks the nearest enemy in 2.5 tiles, draws `vfx.focus` (`game/scripts/tower.gd:1036`) and targets all beetles at the mark (`game/scripts/tower.gd:1043`); the mini hive path does the same, including forcing child beetles onto the mark (`game/scripts/minis.gd:263`, VFX at `game/scripts/minis.gd:270`, children at `game/scripts/minis.gd:285`).
- Fix: none required.

### WIND_M
- Verdict: CONFIRMED-OK
- Evidence: Identical unlock chain with `rune_family=wind`: `game/scripts/meta/faith_tree.gd:174` -> `game/scripts/unlocks.gd:122` -> `game/scripts/unlocks.gd:181` -> `game/scripts/bazaar_v3.gd:943`; shelf cap/overflow `game/scripts/bazaar_v3.gd:663` / `game/scripts/bazaar_v3.gd:973`.
- Fix: none required (same shelf wording note as POISON_M).

### WIND_K2
- Verdict: CONFIRMED-OK
- Evidence: Entry is `damage/inc 0.06`, filter `{rune:"wind"}`, rank 5 = ×1.30 within the damage cap. The wind hit is a Damage op (`game/data/rune_mechanics_v1.json:4893`) with rune wind (`game/scripts/rune_lib.gd:683`), so `op_ctx` matches in `mods_damage` at delivery (`game/scripts/combat.gd:619`, `game/scripts/meta/build_mods.gd:169`). Grafted wind hits carry the wind rune and scale the same way; non-wind host damage is correctly excluded by the filter.
- Fix: none required.
REPORT COMPLETE
