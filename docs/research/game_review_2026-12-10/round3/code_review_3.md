# Code review 3 — `inputs/review_fixes_part3.diff` (merged into `./game`)

| ID | Severity | File:line in `./game` | Finding |
|---|---|---|---|
| R3-01 | P0 crash/softlock/save loss | `scripts/structures.gd:1238`, `scripts/structures.gd:774`, `scripts/structures.gd:804` | Cave curses applied at depth receipt, stored in bag, collected again by `_carry_out` and applied twice; full belt = unresolvable `curse_replace` softlock |
| R3-02 | P1 wrong gameplay | `scripts/structures.gd:131`, `scripts/structures.gd:147` | `offer_requested` connected per `Structures` instance, never disconnected; stale handlers accumulate over rebuilds/loads |
| R3-03 | P1 wrong gameplay | `scripts/combat_statuses.gd:280`, `scripts/combat_statuses.gd:98`, `scripts/combat.gd:1254` | `crystal_chance` rider never persisted for `mana_mark`; crystal reader accumulates base op value, not merged value |
| R3-04 | P1 wrong gameplay | `scripts/combat.gd:1520`, `scripts/combat_statuses.gd:280` | `wound_ext` rider stored but sole reader uses base `op.params`; MovementRefresh patch has no effect |
| R3-05 | P2 minor | `scripts/combat_statuses.gd:814`, `scripts/combat_statuses.gd:817` | `copy_death_status` base-param stack cap; existing-record merge drops source riders/`max_st` |
| R3-06 | P2 minor | `scripts/camp_threat.gd:171`, `scripts/camp_threat.gd:320`, `rules/python/camp_threat.py:273` | Capped-escort skip undone by reinsertion loop (Godot reinserts, Python `remove()` raises); latent with shipped data |
| R3-07 | P2 minor | `scripts/enemy_camps.gd:336`, `scripts/locale/en.json:3730` | Zero-cap `shield_escort` becomes normal escorts while seal text promises shielded; `camp_threat` drops instead |
| R3-08 | P2 minor | `scripts/enemy_camps.gd:237`, `scripts/enemy_camps.gd:280` | Intro quota recorded/burned even when cap gate blocks the spawn on that map |
| R3-09 | P2 minor | `scripts/run_v3.gd:282`, `scripts/run_v3.gd:275` | Faith claim does not set `faith_dirty`; lost on restart when amount ≤ 0; empty `run_id` bypasses claim |
| R3-10 | P2 minor | `scripts/targeting.gd:33`, `scripts/combat_statuses.gd:310` | Poison targeting cap ignores record `max_st` where extra stacks now live |
| R3-11 | P2 minor | `tests/test_spec_v3_effects.gd:119` | Long Trail test bypasses volcano field execution via direct `make_field`; cannot fail on that path |
| R3-12 | P2 minor | `scripts/structures.gd:1290`, `scripts/structures.gd:1244` | Cave-leave receipt omits granted non-curse rewards; final-depth `_carry_out` return ignored |

## Findings

### R3-01 — P0 — Cave curse double application / softlock (`scripts/structures.gd:1238`, `:774`, `:804`, `:985`, `:1270`)

Depth flow stores the rolled curse in the bag (`scripts/structures.gd:1238`) and the same depth's receipt (`scripts/structures.gd:1261`) immediately applies it via `_settle_curses`. `_carry_out` later collects **all** bag curses (`scripts/structures.gd:781`) — earlier already-applied curses, and at final depth this depth's curse twice (local list `scripts/structures.gd:1237` plus bag). Callers re-receipt them (`scripts/structures.gd:1292`, `scripts/structures.gd:1261`). `apply_curse` refuses duplicates: every curse has `max_stacks: 1` (`data/structures_v1.json:243`–`data/structures_v1.json:282`, `scripts/structures.gd:671`). Belt not full: `_settle_curses` aborts at `scripts/structures.gd:804` without opening the receipt, leaving the consumed cave panel open until a second cancel. Belt full: `_settle_curses` opens `curse_replace` (`scripts/structures.gd:801`) for an already-owned curse; every choice fails `apply_curse` (`scripts/structures.gd:986`), cancel is banned (`scripts/structures.gd:1270`) — softlock (headless auto-choice at `scripts/structures.gd:815` fails identically). The guard test cannot catch this: `tests/test_review_fixes.gd:65`–`tests/test_review_fixes.gd:72` hand-seeds an unapplied bag curse and never drives descend→receipt→leave. Bag curses themselves load fine (`curse` is a valid reward kind, `data/structures_v1.json:176`; validator `scripts/structures.gd:1714`), so the bug also survives save/load. **Fix:** don't persist applied curses as bag rewards (keep `reserved` local), or filter `_carry_out` to curses not in `structure_run.curses`; make `_settle_curses` skip maxed curses (`pop_front`+continue) instead of aborting.

### R3-02 — P1 — `offer_requested` handlers accumulate (`scripts/structures.gd:131`, `:147`)

`_init` connects `game.artifacts.offer_requested` (`scripts/structures.gd:131`); `dispose()` (`scripts/structures.gd:147`) never disconnects. New instances are created on every map rebuild (`scripts/game.gd:1675`), on load (`scripts/save_system.gd:561`), and a rebuild inside load-apply creates another first (`scripts/save_system.gd:523`). Each stale instance keeps firing `_on_artifact_offer_requested` for every event artifact offer, repeatedly `_open`+`_changed` the same decision (stale classic-map handlers write their own `local_meta`, `scripts/structures.gd:152`). No crash traced: disposed dressing is inert (`scripts/structure_dressing.gd:155`, `:195` clears holders). **Fix:** disconnect in `dispose()` (guard with `is_connected`), or connect once in `setup()`.

### R3-03 — P1 — Crystal rider lost on `mana_mark`, reader uses base value (`scripts/combat_statuses.gd:280`, `:98`, `scripts/combat.gd:1227`, `:1254`)

Riders are persisted only in `apply_dot`. The `mana_mark` branch (`scripts/combat_statuses.gd:102`) stores only op/left/tower/element, dropping patched `echo_n`/`crystal_chance` (DeathMarkEcho/DeathResourceContribution target `mana_mark` via `$host_status`, `data/support_projections_v1.json:628`, `:648`). The death loop gates on merged `p` (`scripts/combat.gd:1227`) but compares and accumulates base `crystal_best.op.params.crystal_chance` (`scripts/combat.gd:1227`, `:1254`–`:1255`): rider-only chance accumulates 0 (dot-access on a missing key: behaviour **UNVERIFIED** without execution). **Fix:** persist riders for `mana_mark` (and refresh-merge like DoTs); accumulate/compare the merged value, with `.get(...,0.0)`.

### R3-04 — P1 — `wound_ext` rider has no reader (`scripts/combat_statuses.gd:280`, `scripts/combat.gd:1520`)

MovementRefresh patches `wound_ext 0.5` (`data/support_projections_v1.json:588`); the rider is stored (`scripts/combat_statuses.gd:280`) but the only consumer, move-extension in `_after_move`, reads `v.op.params.get("wound_ext",0.0)` and `v.op.params.wound_ext` (`scripts/combat.gd:1520`–`:1525`). Supporter-covered bleed therefore extends by base value only (or not at all when base lacks the key). **Fix:** read merged params at `scripts/combat.gd:1520`, as other patched readers do.

### R3-05 — P2 — `copy_death_status` drops riders into existing records (`scripts/combat_statuses.gd:814`, `:817`)

Non-fresh merge into an existing record slices stacks to base `dot_max_stacks(params)` (`scripts/combat_statuses.gd:826`, `:833`) — ignoring source `max_st` (support/build extra stacks, `scripts/combat_statuses.gd:310`) — and returns without merging source `support_params` (`scripts/combat_statuses.gd:817`–`:838`). Fresh records inherit riders via shallow duplicate (`scripts/combat_statuses.gd:842`), so only the merge path loses them. **Fix:** cap by `maxi(dot_max_stacks(merged), source.max_st)` and max-merge source riders into `current` before returning.

### R3-06 — P2 — Escort skip undone by reinsertion; Python twin raises (`scripts/camp_threat.gd:171`, `:320`, `rules/python/camp_threat.py:151`, `:273`)

The patch skips capped escorts when appending (`scripts/camp_threat.gd:171`), but the boss-front repositioning erases and reinserts **all** escorts unconditionally (`scripts/camp_threat.gd:320`–`:325`), re-adding the capped kind with threat uncounted (budget assert at `scripts/camp_threat.gd:177` ran earlier). Python already skips at `rules/python/camp_threat.py:151` but then `troops.remove(escort)` at `:273` raises `ValueError` for an absent capped escort. Latent with shipped data: the only authored champion escorts are `brute×2` (`data/camps_v2.json:280`–`data/camps_v2.json:283`) and no composition caps `brute` (`data/camps_v2.json:83`–`data/camps_v2.json:227`). **Fix:** filter `escorts` once by caps before both stages; mirror in Python (filter before `remove`/reinsert).

### R3-07 — P2 — Shield-escort substitution contradicts seal text (`scripts/enemy_camps.gd:336`, `scripts/locale/en.json:3730`)

Zero-cap seal escorts become `normal` (`scripts/enemy_camps.gd:336`) while the seal description reads "2 shielded soldiers beside each champion" (`scripts/locale/en.json:3730`); TR text likewise. Meanwhile `camp_threat` drops capped escorts (R3-06), so the two champion paths disagree. Spawn-time cap substitution (`scripts/game.gd:1224`–`scripts/game.gd:1227`) already handled illegal specials. **Fix:** pick one rule — drop (and fix text) or substitute (and fix text to say escorts) — and apply it in both paths.

### R3-08 — P2 — Intro quota burned without spawning (`scripts/enemy_camps.gd:237`, `:280`)

First `_v3_armies` call stores the intro kind and increments `introduced` (`scripts/enemy_camps.gd:238`–`scripts/enemy_camps.gd:241`) before the cap gate (`scripts/enemy_camps.gd:280`) can suppress insertion. On a map whose camp-0 composition caps the intro kind at 0, the kind never appears that map, the per-run quota (`RunV3.intro_kind`, `scripts/run_v3.gd:218`) is spent, and the kind stays `unseen` for a later retry with less quota. **Fix:** only record/increment when the gate passes (or a composition with cap > 0 exists this map).

### R3-09 — P2 — Faith claim persistence gaps (`scripts/run_v3.gd:282`, `:275`, `scripts/meta/account.gd:119`)

`claim_faith_kill` records the ordinal (`scripts/run_v3.gd:289`) without setting `faith_dirty`; `earn_faith` sets it only for amount > 0 (`scripts/run_v3.gd:275`–`scripts/run_v3.gd:278`), and `flush_faith` saves only when dirty (`scripts/meta/account.gd:119`–`scripts/meta/account.gd:120`). If `ledger_mult("faith_gain")` (`scripts/enemy_camps.gd:370`) drives `fa` to ≤ 0, claim + bestiary (`scripts/enemy_camps.gd:367`) stay unpersisted and are repaid after restart+reload. Empty `run_id` bypasses claims entirely (`scripts/run_v3.gd:284`) — legacy saves (reachability **UNVERIFIED**) can replay-pay. Ordinal order itself is correct: claim runs in `record_outcome` (`scripts/game.gd:2197`) before `kills++` (`scripts/game.gd:2211`). **Fix:** set `account.faith_dirty = true` in `claim_faith_kill` when it records a new ordinal.

### R3-10 — P2 — Poison targeting cap ignores `max_st` (`scripts/targeting.gd:33`)

`poison_state` computes cap from base `max_stacks + extra_max_stacks` (`scripts/targeting.gd:33`); build/support extra stacks are stored as record `max_st` (`scripts/combat_statuses.gd:310`, `:343`) and honoured by ticks (`scripts/combat_statuses.gd:724`). `near_threshold`/`fresh` policies therefore treat capped enemies as below cap longer than reality. **Fix:** `cap = maxi(base_cap, int(v.get("max_st", 0)))`.

### R3-11 — P2 — Long Trail test no longer exercises the volcano path (`tests/test_spec_v3_effects.gd:119`)

The patch replaces `_hit(g,"volcano4",...)` with two direct `make_field` calls on a synthetic op (`tests/test_spec_v3_effects.gd:119`–`:122`). The new assertions are genuine for the mods hook (`scripts/combat_fields.gd:150`–`:154` applies `field_duration`/`field_radius`; `add_field` merges only same-cell fields, `scripts/combat_fields.gd:189`, and positions differ) — but the test cannot fail if `CreateGroundField` execution from a real volcano hit regresses. **Fix:** restore one end-to-end volcano hit alongside the direct-field check.

### R3-12 — P2 — Cave-leave receipt/result mismatches (`scripts/structures.gd:1290`, `:1244`)

Cancel-leave grants the whole bag in `_carry_out` (`scripts/structures.gd:782`) but the receipt built at `scripts/structures.gd:1291`–`scripts/structures.gd:1292` lists only curse names/rewards; granted runes/mana/stones are silent (pre-patch cancel showed no receipt at all). At final depth the `_carry_out` return is ignored (`scripts/structures.gd:1244`): on a (currently unlikely, see R3-01) false return the bag survives ungranted while the receipt at `scripts/structures.gd:1261` presents it as delivered. **Fix:** include `_reward_name` lines for non-curse bag rewards in the cancel receipt; branch on the final-depth return.

## Hunks checked and found correct

- `scripts/structures.gd:287` seal tier display: dropping stale current-map `seal_add` is correct — `v3_apply_seal` overwrites it with the pick (`scripts/game.gd:1581`), so preview now equals `v3_tier()` (`scripts/game.gd:1463`).
- `scripts/structures.gd:435` `_open_artifact` null guard moved before the `game.artifacts.has` loop — previously a null artifacts would crash in the loop before the old null check.
- `scripts/structures.gd:131`/`134` event-offer handler + `announce=false`: single emit, no recursion; chained correctly with the `is_same` guard at `scripts/structures.gd:956` so the synchronous artifact decision is not closed by the event choose that opened it.
- `scripts/structures.gd:674`/`676`/`679` belt-full-of-curses replacement plus fallback options (`scripts/structures.gd:1324`): index spaces agree between view and `apply_curse`; `maxi(0,...)` defaults (`scripts/structures.gd:815`, `:1322`) are safe since `lowest_rarity_slot` returns −1 only when `_ids` is empty (`scripts/artifacts.gd:63`–`scripts/artifacts.gd:71`).
- `scripts/structures.gd:209` deferred-flush curse scheduling mirrors the existing restore path (`scripts/structures.gd:378`); headless-only auto-default is unchanged in kind.
- `scripts/structures.gd:1662`/`:1676`–`:1680`/`:1736` save validation: `event`/`seal`/`start_relic`/`start_tier` decisions from older saves now load, and the refs loop no longer dereferences `decision.poi` on poi-less modes.
- `scripts/combat_statuses.gd:23` passing target `e` into `mods_status_params`: conditional support rows now evaluate against the actual enemy (`scripts/support/support_runtime.gd:522`–`:535`).
- `scripts/combat_statuses.gd:280`–`:331` rider capture/refresh-merge and merged readers at `:430`, `:459`, `:469`, `:495`, `:764`, `:789`: application-time `heal_supp`/`contagion_n`/`echo_n`/`persist`/`max_int`/`rupture` now survive on the record (exceptions are R3-03–R3-05). `extra_max_stacks`/`acid_shred` correctly stay out of the rider list — handled via `max_st` (`scripts/combat_statuses.gd:310`) and `acid_shred` (`scripts/combat_statuses.gd:306`).
- `scripts/combat_statuses.gd:548` `sup_control` in `control_dur`: no double count — `control_factor()` excludes `sup_control` (`scripts/enemy.gd:727`–`scripts/enemy.gd:728`).
- `scripts/enemy_support.gd:71`/`:77` heal suppression over burn/bleed/imprint + `support_params`: now matches the Python twin (`rules/python/enemy_support.py:14`, `:18`) — parity restored, not broken. Supporter runtime itself is the documented Godot-only exception; no Python supporter twin exists to break.
- `scripts/enemy_camps.gd:206` stream `wave` field: consumed at spawn (`scripts/game.gd:1248`) so double-wave second-wave troops keep their own wave scaling/elite quota.
- `scripts/enemy_camps.gd:366`/`:370`/`:409` faith claim + `faith_gain`/`champion_reward` ledger multipliers: axes exist in data (`data/events_v1.json:90`, faith axes in ledger entries read via `scripts/events.gd:333`); no double-multiply with `mana_gain` (distinct axis, `scripts/game.gd:2221`).
- `scripts/run_v3.gd:20`–`:25` `active`/`enabled` refactor: behaviour-identical for live games; save `modifiers` is validated as a Dictionary (`scripts/world/campaign.gd:64`).
- `scripts/run_v3.gd:103` `champion_leak(base_add)`: matches its caller passing `ledger_delta("champion_leak_base")` (`scripts/game.gd:1110`); the ≥1 floor is preserved.
- `scripts/run_v3.gd:278` `earn_faith` dirty flag + `:282` claim store: old accounts load (validator at `scripts/meta/account.gd:289`–`:303` does not reject `v3` subkeys; `get_or_add` defaults).
- `scripts/save_system.gd:274` flush after publish: autosave routes through `save()` (`scripts/save_system.gd:234`), and publish-then-flush leaves no replay window (a between-waves save's kills are already claimed before the next kill's ordinal).
- `scripts/save_system.gd:619` legendary grant on v3 load: mirrors fresh-run `build_unlocks` grant (`scripts/meta/faith_tree.gd:184`); idempotent (`scripts/unlocks.gd:301`–`:303`) and serialized (`scripts/unlocks.gd:329`).
- `scripts/save_system.gd:622` `on_map_start` on load + removal from `artifacts.on_new_map` (`scripts/artifacts.gd:485`): travel still calls it (`scripts/game.gd:1393`), load re-adds wet fields after `_clear_run` cleared them (`scripts/game.gd:3152`–`scripts/game.gd:3154`); crystal/meteor guards prevent doubles (`scripts/v3_artifacts.gd:254`–`scripts/v3_artifacts.gd:261`, `:330`, `:340`).
- `scripts/artifacts.gd:591` static `text()` v3 param override: tooltip now matches runtime `param()` override (`scripts/artifacts.gd:96`–`scripts/artifacts.gd:98`); WeakRef-null safe (`scripts/artifacts.gd:80`, `scripts/run_v3.gd:20`).
- `scripts/v3_artifacts.gd:167` castle ledger deltas in `castle_max_hp`: `_sync_castle` recomputes (replaces) rather than adds (`scripts/artifacts.gd:308`–`scripts/artifacts.gd:310`), so permanent/event-curse deltas survive recompute without double-counting.
- `scripts/enemy_camps.gd:280` intro cap gate itself (aside from R3-08 quota): capped intro kinds are no longer force-swapped into a wave whose composition forbids them.
- `tools/crafting_v4/build_130_fixtures.py:40`/`:160`/`:194`: matches spec migrations (`data/rune_mechanics_v1.json:6401`–`data/rune_mechanics_v1.json:6410`) and v4 operators (`data/rune_mechanics_v1.json:2199`, `:2287`); committed fixture already carries the new values. Python `and`/`or` precedence at `:160` gives the intended `(water-donor) or (water-host)` grouping.
- `tests/test_v3_seals.gd:172`/`:204` escort expectations and `tests/test_merchants.gd:57` paid-stake assertion: exact-count/equality checks that can genuinely fail; `tests/test_tips_v2.gd:56` conversion-order assertions likewise falsifiable.

## Limits

Static review only: no Godot/Python execution (read-only task). Runtime behaviours that need execution are marked **UNVERIFIED** above (R3-03 dot-access, R3-09 legacy `run_id` reachability). All other statements trace to the cited lines.

REPORT COMPLETE
