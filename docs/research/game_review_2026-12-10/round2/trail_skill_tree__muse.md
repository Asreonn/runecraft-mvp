# RuneCraft audit — Skill tree and meta progression (trail follow-up)

Scope: the trail in `trails/skill_tree_and_meta_progression.md` (session `ses_d9f9369b6ffe62cWx8dzWKx2SI`), re-verified against the current code in `game/`. The prior report is `existing/skill_tree__muse.md` (F01–F21, plus F22 in its text). Findings already in that report are listed only in "Overlap". Every claim below cites a `file:line` that was actually opened; unchecked inferences are marked UNVERIFIED.

| id | type | severity | title | file:line |
|---|---|---|---|---|
| T01 | bug | P1 | Faith `build_unlocks` never sets `v3=true`, so every merchant profession is open and MERCH_M1–M6 are no-ops | `scripts/meta/faith_tree.gd:164-180`, `scripts/unlocks.gd:196-197`, `scripts/bazaar_v3.gd:945-958` |
| T02 | bug | P1 | EV_M5 unlocks `ash_ground`/`elemental_terrain`, which do not exist as map elements | `data/meta/faith_tree_v1.json:4563-4588`, `data/map_v3.json:95-150`, `scripts/world/strip_gen.gd:1337-1352` |
| T03 | spec mismatch | P2 | Python `BuildMods.value` has no caps clamp, unlike Godot | `rules/python/v3_mods.py:114-138` vs `scripts/meta/build_mods.gd:84-107,159-163` |
| T04 | spec mismatch | P2 | Python crit never reads build/faith crit modifiers (`crit_mods` is never populated) | `rules/python/crit.py:24-30,46-48,62-66`, `rules/python/sim.py:272-277,330` |
| T05 | spec mismatch | P2 | Migration charges 2 mechanic rights for start-open Grace bodies (ricochet, prism) | `scripts/meta/faith_tree.gd:207-219`, `data/meta/grace_v3.json:884-907,935-958` |
| T06 | tangled | P2 | `policy.channel` central prerequisite rule is dead data; ST3 trees have no `implementation_status` | `data/meta/meta_rules_v1.json:9-29`, `docs/DECISIONS.md:1444-1446` |
| T07 | test gap | P2 | Faith unlock-value tests mask T01/T02: map elements checked as subset, no `merchant_open` assert on faith unlocks | `tests/python/test_faith_tree.py:212-223`, `tests/test_faith_tree_v3.gd:39-41` |
| T08 | tangled | P2 | `faith.record_bonus` (0.2) has no reader in `scripts/` | `data/run_v3.json:306` |
| T09 | bug | P2 | Slot index save failures are silent; `select()`/`create()` report success anyway | `scripts/meta/slots.gd:45-53,96-117` |

## New findings

### T01 — bug — P1 — all merchant professions open in v3; MERCH_M1–M6 buy nothing

- **Scenario:** Fresh v3 account, map 1. The bazaar visitor draw picks 1 of 7 professions (`data/merchants_v4.json:36-41` `base_count: 1`, professions at `:42-102`) including `rune_merchant`, `packer`, `money_changer`, `gambler`, `priest`, `blacksmith` — before buying any of MERCH_M1–M6 (300 faith + 1 mechanic right each: `data/meta/faith_tree_v1.json:3049-3070`, `:3105-3126`, `:3185-3206`, `:4673-4742`). Buying those mechanics changes nothing.
- **Evidence:** `FaithTree.build_unlocks` starts from `Unlocks.starting()` and sets only `bodies`/`merchants=["smith"]`, never `u.v3` (`scripts/meta/faith_tree.gd:164-180`). `starting()` therefore leaves `v3=false` (`scripts/unlocks.gd:87`, absent key defaults false). `merchant_open()` returns `all_open or not v3 or type in merchants` (`scripts/unlocks.gd:196-197`), i.e. true for every type. The bazaar's `_open_types()` admits a type if `merchant_open(type)` (`scripts/bazaar_v3.gd:945-958`), so `declared` (`open_merchants`, written at run start in `scripts/game.gd:398-401`) never gates anything, and `on_map_start` draws visitors from the full list (`scripts/bazaar_v3.gd:1058-1061`). Contrast legacy `Unlocks.from_account`, which sets `u.v3=true` (`scripts/unlocks.gd:102`) and is asserted to gate merchants (`tests/test_trees_v3.gd:83,98`); no test asserts `merchant_open` on a faith snapshot (`tests/test_faith_tree_v3.gd:39-41` checks bodies/families only).
- **Knock-on caution:** the same `v3=false` also makes `artifact_group_open()` and `legendary_limit()` (99) permissive (`scripts/unlocks.gd:209-218`); those paths are currently masked in v3 by separate systems (`slot_limit` bypass at `scripts/artifacts.gd:75`), so a fix must re-check them, not just merchants.
- **Suggested fix:** in `build_unlocks`, set `u.v3=true` and `u.merchants=[]` before applying unlocks (the MERCHANT_ROOT grant already adds `tower_merchant`, `data/meta/faith_tree_v1.json:3010-3014`), and drop the dead `"smith"` seed (`scripts/meta/faith_tree.gd:167`). Belt-and-braces: in `bazaar_v3._open_types`, when `RunV3.active()` and `open_merchants` is present in run state, gate on `declared` alone. Add the assert `not build_unlocks(fresh).merchant_open("rune_merchant")`. Existing v3 saves keep `v3=false` in their snapshot until a new run — the bazaar-side gate covers them.

### T02 — bug — P1 — EV_M5's map elements can never appear

- **Scenario:** Buy EV_M5 (300 faith + 1 mechanic right, `data/meta/faith_tree_v1.json:4563-4588`). Tooltip promises "Can appear on maps: ash ground, elemental terrain." (`scripts/locale/en.json:3680`). No map ever contains either. The next node EV_N2 (high-ground range) is still buyable behind it (`data/meta/faith_tree_v1.json:4647-4671`), so the player pays the mechanic right to reach a working notable through a dead gate.
- **Evidence:** the element registry has exactly six types — `rune_spring`, `mana_crystal`, `old_foundation`, `rock_ridge`, `gate`, `current_stone` (`data/map_v3.json:95-150`). The strip generator builds its candidate pool by intersecting `elements_open` with `cfg.elements.types` keys only (`scripts/world/strip_gen.gd:1337-1352`), and places only from that pool (`scripts/world/strip_gen.gd:1379-1392`); `elements_open` itself comes from `FaithTree.open_list(account, "map_element")` (`scripts/game.gd:1415-1428`). A grep for `ash_ground|elemental_terrain` over `game/` finds only the faith data and the text generator (`tools/faith_tree_text_v3.py:146-148`) — no runtime consumer. Design intent exists (`docs/design/run_v3/TREE.md:141`, `docs/design/run_v3/MAPS.md:114`) but was never implemented in the generator/data.
- **Suggested fix:** either implement the two elements in `map_v3.json`/strip placement (with models/effects per MAPS.md §3), or replace EV_M5's unlock with real types and regenerate text. Either way, change the coverage test to equality (T07).

### T03 — spec mismatch — P2 — Python BuildMods ignores the caps table

- **Scenario:** Python reference/bot scenario with stacked `attack_speed` (or `damage`, `dot_tick_rate`, …). Godot clamps `attack_speed` to [0.3, 3.0] (`data/meta/progression_v1.json:145-148`); Python applies no ceiling — e.g. meteor period division floors the multiplier at 0.1 but never caps it (`rules/python/sim.py:3631-3633`).
- **Evidence:** Godot `BuildMods.value()` ends in `_cap()` (`scripts/meta/build_mods.gd:84-107`), which clamps via `Progression.rules().mods.caps` (`scripts/meta/build_mods.gd:159-163`; table at `data/meta/progression_v1.json:112-189`). The Python twin `BuildMods.value` returns `(base+flat)*(1+inc)*more` (or `set`) with no clamp (`rules/python/v3_mods.py:114-138`); a grep for `caps|clamp` in that file finds nothing.
- **Suggested fix:** load `mods.caps` from `progression_v1.json` in `v3_mods.BuildMods` and clamp in `value()` exactly as Godot; add a parity test (set `attack_speed` inc +5.0 → Godot 3.0, Python 3.0). Impact on shipped gameplay: none (Godot is authoritative); balance conclusions drawn from Python bots are the risk. UNVERIFIED how many current bot scenarios actually exceed a cap.

### T04 — spec mismatch — P2 — Python crit path never sees tree crit modifiers

- **Scenario:** Python `World(crit_on=True, faith_ranks={"TW_MARK_K1": 5})`. The +0.05 crit chance (`data/meta/faith_tree_v1.json:3338-3351`, body-filtered flat) never applies; graft crits from a `graft_crit` build entry also never unlock in Python.
- **Evidence:** Godot computes crit chance/mult through `mods.value(..., {"body":…, "mechanic":…})` (`scripts/crit.gd:42-51`), graft eligibility through `mods.has_flag("graft_crit")` (`scripts/crit.gd:78`), and DoT bonus through `mods.flat("crit_dot")` (`scripts/crit.gd:99`). Python `crit.values/eligible/stack_mult` read only a hand-filled `world.crit_mods` dict (`rules/python/crit.py:24-30,46-48,62-66`). `World` builds `self.mods` from faith ranks/entries (`rules/python/sim.py:272-277`) but initializes `crit_mods = {}` (`rules/python/sim.py:330`) and nothing anywhere copies crit stats/flags from `mods` into it — the only assignments are in tests (`tests/python/test_crit_v3.py:44-58`, which also proves the disconnect by injecting the dict by hand). Note the asymmetry: `effect_flag`s *are* bridged into `spec_fx` (`rules/python/sim.py:333-335,382-384`, the bridge behind F01's Python side), but crit has no equivalent bridge.
- **Suggested fix:** derive `crit_mods` from `self.mods` in `World` (per-body values are harder: Python `crit.values(world, body_id)` would need the same `{"body": body_id}` context Godot passes at `scripts/crit.gd:45`), or make `crit.py` read `world.mods` directly. Add a parity test driving crit rolls from faith ranks, not a hand-set dict.

### T05 — spec mismatch — P2 — migration charges mechanic rights for start-open bodies

- **Scenario:** Legacy account at player level 1 (never bought anything) starts its first v3 run. Migration grants TW_MULTI_M1 (ricochet) and TW_MULTI_M2 (prism) and charges `rights_used += 2` (`scripts/meta/faith_tree.gd:207-219`). With `faith_level(total)=0`, the first usable mechanic right now needs total faith ≥ 360 (level 3) instead of ≥ 100 (level 1) — thresholds at `scripts/run_v3.gd:119-125`, `data/run_v3.json:301-305`; rights are `level − rights_used` clamped at 0 (`scripts/run_v3.gd:277-279`).
- **Evidence:** Grace `GT_ricochet`/`GT_prism` are `start_open` with cost 0 (`data/meta/grace_v3.json:884-907,935-958`); `grace_payload` includes start-open nodes (`scripts/meta/tree_engine.gd:102-111,174-187`); the faith counterparts are ordinary mechanics (`data/meta/faith_tree_v1.json:3523-3545,3547-3569`). The other start-open Grace unlocks do not overcharge: the four start rune families and hunter/sentinel map to faith *roots*, which the migration loop skips (`kind != "mechanic"` test at `scripts/meta/faith_tree.gd:212`), and `rune_trader` mismatches (already F07). The existing migration test migrates an empty account and asserts only `total >= 0` (`tests/test_faith_tree_v3.gd:48-50`), so `rights_used` is unobserved.
- **Suggested fix:** don't charge rights for grants whose Grace source was start-open (exclude start-open categories from `granted`, or subtract them), keeping the body grants themselves. UNVERIFIED whether the charge was intended accounting (buy() charges rights the same way, `scripts/meta/faith_tree.gd:106-108`); if intended, say so in the migration doc comment at `scripts/meta/faith_tree.gd:193-195`, which currently promises only that opened content "stays open".

### T06 — tangled — P2 — the central prerequisite policy (`policy.channel`) is dead

- **Scenario:** Developer flips `channel` to `release` expecting strict prerequisite checks; nothing changes, because no ST3 code reads `policy` at all.
- **Evidence:** DECISIONS binds a central rule: unready parents waived in development, strictly checked in release (`docs/DECISIONS.md:1444-1446`); the data block defining it is `policy` in `data/meta/meta_rules_v1.json:9-29`. A grep for `policy|waive|implementation_status` over `scripts/meta/` finds only an unrelated comment (`scripts/meta/account.gd:15`); neither ST3 tree file carries `implementation_status` (grep: no matches in `grace_v3.json`; in `spec_v3.json` the only `"status"` keys are effect filters). The related `ready_effects` list is still read, but only for legacy (pre-v3) builds (`scripts/meta/spec_effects.gd:63`).
- **Suggested fix:** delete the `policy` block (and the DECISIONS paragraph, or mark it superseded by ST3), or implement it in `tree_engine.grace_state`/`spec_errors`. As-is it misleads anyone auditing prerequisite behaviour.

### T07 — test gap — P2 — faith unlock-value tests cannot catch T01/T02

- **Scenario:** reintroduce EV_M5's elements or a merchant gating regression; suites stay green.
- **Evidence:** map-element coverage asserts only `map_elements.issubset(unlocked_elements)` (`tests/python/test_faith_tree.py:212-223`), while runes, bodies, merchants and event groups are asserted by equality in the same test (`tests/python/test_faith_tree.py:163-210`). Schema validation restricts unlock *types* to a whitelist but never values (`tests/python/test_faith_tree.py:98-115`). On the Godot side, `test_faith_tree_v3.gd:39-41` asserts list membership for families/bodies/map elements but never `merchant_open(...)`/the `v3` flag on the faith snapshot, whereas the legacy snapshot tests do (`tests/test_trees_v3.gd:83,98,188-190`).
- **Suggested fix:** equality for map elements (with start-open elements included in the expected set), value-existence checks against `map_v3.json` types / `merchants_v4.json` professions / `events_v1.json` groups, and one Godot assert: fresh faith snapshot opens `tower_merchant` only.

### T08 — tangled — P2 — `faith.record_bonus` has no reader

- **Scenario:** none player-facing today; a designer tuning `data/run_v3.json:306` (`"record_bonus": 0.2`) changes nothing.
- **Evidence:** grep for `record_bonus` over `game/scripts/` and `game/data/` finds only the data key itself (`data/run_v3.json:306`); no spec text for a record bonus was found in `docs/design/run_v3/BALANCE.md` (grep: no matches). UNVERIFIED whether a "new record wave" bonus was planned and dropped or lives in a design doc outside `BALANCE.md`.
- **Suggested fix:** implement it (track best wave/map in run state, pay ×1.2 faith on a new record) or delete the key.

### T09 — bug — P2 — slot index persistence failures are silent

- **Scenario:** user dir read-only / disk full. Selecting another profile returns true, the in-memory index changes, the session plays on the new slot — relaunch silently reverts to the old selected slot. Creating a profile likewise returns the slot dict regardless of whether the index reached disk.
- **Evidence:** `Slots._save()` ignores both the open failure path and the rename result (`scripts/meta/slots.gd:45-53`); `select()` returns true unconditionally after `_save()` + `reset_shared()` (`scripts/meta/slots.gd:96-102`); `create()` appends, saves, then selects, returning the slot either way (`scripts/meta/slots.gd:106-117`).
- **Suggested fix:** make `_save()` return bool (check `rename_absolute` result) and propagate: `select`/`create`/`rename`/`delete` return false and keep the old index on failure.

## Overlap with existing/skill_tree__muse.md (verified again, not re-reported)

- F01 — POISON_N1 `poison.plague` flag never reaches `spec_fx` in v3 — confirmed (`scripts/meta/faith_tree.gd:142-144`, `scripts/game.gd:2147-2149`, `scripts/meta/spec_combat.gd:128`); my exhaustive stat pass found every other faith `v3_*` stat does have a consumer, so F01 remains the sole dead faith *effect*, with T01/T02 as dead faith *unlocks*.
- F02 — legendary bodies unobtainable in v3 — confirmed (`data/unlocks_v1.json:20-29` has no legendary rarity; no rarity grant in the faith tree).
- F03 — CRAFT_R3 no-op (body grade already 3) — confirmed (`data/meta/faith_tree_v1.json:214-239` vs `data/unlocks_v1.json:29`).
- F04 — trees-view End Run slot-blind — confirmed, still only reachable outside player processes (`ui/meta_trees_view.gd:449-453`, `ui/meta_menu.gd:198`).
- F05 — faith not saved on normal quit — confirmed (`scripts/run_v3.gd:269-273` mutates memory only; `scripts/game.gd:3076-3081` saves the run, not the account).
- F06 — faith replay-farm via pause-menu autosaves + live-account `sync_build` — confirmed (`scripts/game.gd:2148-2149`).
- F07 — migration misses caps and `rune_trader` — confirmed (`scripts/meta/faith_tree.gd:207-218` category equality vs `data/meta/grace_v3.json:2600`).
- F08 — Grace purchase has no mid-run lock — confirmed (`scripts/meta/tree_engine.gd:162-170`).
- F09/F18 — tree UI keyed on process flag `new_runs_v3` — confirmed (`scripts/game.gd:225`, `ui/meta_menu.gd:198`).
- F11 — `faith_level()` linear loop — confirmed (`scripts/run_v3.gd:119-125`); still only a robustness nit at realistic totals.
- F12 — `check_blob` shape gaps — confirmed (`scripts/meta/account.gd:283-297`); `settle` still dereferences `active_run` at `scripts/meta/progression.gd:118`.
- F13 — stale `measured` block — confirmed (`data/meta/progression_v1.json:8-12` vs `:14-88`); note `tests/python/test_trees_v3.py:123` only guards the points/max-level fields, not the stale table.
- F14 — TREE.md numbers are 5-rank totals — spot-confirmed; not re-audited exhaustively.
- F15 — v3 menu can show kill-XP level notice — confirmed (`ui/meta_menu.gd:605-628` has no v3 gate).
- F16/F17 — faith respec permanence unexplained; `_value_line` first-effect only — confirmed (`ui/faith_tree_view.gd:462-479,523-552`).
- F19 — dead legacy machinery (capacity stub, `needs_review`, oath origins, `"smith"` seed) — confirmed; T06 adds the `policy` block to the dead list.
- F20 — faith view recomputes `can_buy` per node/edge per redraw — confirmed (`ui/faith_tree_view.gd:519-520`).
- F21 — test gaps (faith flag/body_open/cap/migration/persistence) — confirmed and extended by T07.
- F22 — slot-read side effects / corrupt-index orphaning — confirmed (`scripts/meta/slots.gd:31-34,150-157`; the asserting test at `tests/test_profile_slots.gd:35` checks the sandbox flag, not file writes).

Verified-healthy notes from the trail's consumer sweeps (no finding): all sampled Spec numeric stats and the 7 Spec/Grace `effect_flag` values have consumers; faith merchant values match `merchants_v4.json` professions and event-group values match `events_v1.json` groups (the failures are gating/plumbing — T01/T02 — not names); v3 camp-boss HRP is correctly suppressed (`scripts/meta/meta_rewards.gd:76-82`) and POI HRP cards are unreachable on strip maps (`"pois": []`, `scripts/world/strip_gen.gd:388`).

## Disagreements

- **F10 (won run never settles) is fixed in current code; the existing report should be closed, not carried.** `complete_map` now calls `settle_run("won")` on the last v3 map (`scripts/game.gd:1315-1321` — line 1319 is the 10 Dec 2026 fix recorded in `existing/README.md`), `"won"` is in `final_reasons` (`data/meta/progression_v1.json:92-97`), settlement clears `active_run` (`scripts/meta/progression.gd:118-119`), and a regression test exists (`tests/test_meta_account.gd:57-62`). The two residual sub-claims also collapse: direct Replay/New from the run-end screen (`scripts/game.gd:3066-3071`) needs no replaced-settle because lost/won runs are already final at the source, and the "faith tree locked after a win" corollary cannot occur once settlement clears `active_run`. One stale remnant: `tests/test_trees_v3.gd:254` still asserts "exactly one settlement call site: the castle fall" (it counts only `settle_run("lost")`, so it passes while describing a world that no longer exists), and the doc comment at `scripts/game.gd:2128` still lists only `lost | abandoned`.

REPORT COMPLETE
