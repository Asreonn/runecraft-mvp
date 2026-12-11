# Code review 2 — review_fixes_part2.diff (merged)

## Summary table

| ID | Severity | Location (in ./game) | Finding | Concrete scenario | Suggested fix |
|---|---|---|---|---|---|
| F-01 | P1 | scripts/game.gd:1563 | Seal-preview extra can expire between the player's pick and `v3_pick_seal()`, silently changing the applied seal | Entry at `maps_left=1`: offers show the extra seal, player picks it, `events.on_map_end()` at scripts/game.gd:1345 drops the entry, offers regenerate smaller at scripts/game.gd:1357 and the index is clamped at scripts/game.gd:1574 to a different seal | Snapshot the chosen seal (or consume `seal_preview` via `ledger_take` when offers are generated) and pick from the snapshot; do not regenerate offers in `v3_pick_seal()` |
| F-02 | P2 | scripts/merchants.gd:1010 | Pack stake is allocated over `kept`, not over the picks actually confirmed; partial or non-body picks burn their share | Keep button is enabled with 1 of 2 picks (ui/pack_stage.gd:784); the kept body receives only its half share at scripts/merchants.gd:1010, so salvage basis is not conserved (contrast tests/test_review_fixes.gd:169) | Divide by the number of delivered body picks, or explicitly document and test the forfeit rule |
| F-03 | P2 | scripts/merchants.gd:1004 | Pre-patch pending packs without `paid` fall back to `_offer(...)`, which returns `{}` for inactive/invisible merchants, giving `paid=0` | Old save with a paid travelling pack; merchant departed or cell not visible at confirm time (scripts/merchants.gd:341, scripts/merchants.gd:585) → delivered bodies get `paid=0` | Fall back to a stored offer tombstone search without the `active()` gate, or to `Packs.price()` for the pending pack |
| F-04 | P2 | scripts/game.gd:2107 | `spawn_wave` half-applied: legacy campaign HP multiplier and entry use the global `wave`, not `spawn_wave` | Direct `_spawn(..., spawn_wave)` in non-roads mode scales HP by `wave_hp(spawn_wave)` at scripts/game.gd:2094 but by `campaign.multiplier(wave, ...)` at scripts/game.gd:2107; entry at scripts/game.gd:2118 also uses `wave` (UNVERIFIED reachability in live directed play) | Use `spawn_wave` at both sites |
| F-05 | P2 | scripts/enemy_info.gd:19 | New `game.camps.roads_v1` dereferences without a null check (also scripts/enemy_info.gd:28) | `rebuild_map()` sets `camps = null` at scripts/game.gd:1658; any `info()` call in that window (e.g. a signal callback during `_build_world`) crashes on `null.roads_v1` (UNVERIFIED reachability) | Guard with `game.get("camps") != null` |
| F-06 | P2 | scripts/game.gd:3079 | Final-run load guard dereferences `account` and `account.data.progress.runs[...]` without type guards | Corrupt/hand-edited account where `progress` is not a Dictionary (scripts/meta/account.gd:289 does not validate `progress`), or `account == null`, crashes `load_game()` instead of rejecting the save; `Progression._progress` at scripts/meta/progression.gd:75 shows the guarded pattern | Reuse a guarded progress lookup (`account != null`, `is Dictionary` checks) |
| F-07 | P2 | scripts/meta/spec_combat.gd:19 | `fxp()` prefers raw `mods.flags` params over the merged SpecEffects params and falls back to the call-site default, bypassing registry params; Python merges with opposite precedence | Effect present in both `mods.flags` (partial params) and the registry (scripts/meta/spec_effects.gd:51 merges registry+mods): Godot returns the caller default for keys missing from `mods.flags`, Python sim.py:333 keeps `spec_fx` params entirely. UNVERIFIED live divergence: current registry params mirror the call-site defaults checked (e.g. scripts/meta/spec_combat.gd:48 vs data/meta/meta_registry_v1.json:3056) | Fall back to `spec_fx.p(...)` before the caller default, and align the precedence with rules/python/sim.py:333 |
| F-08 | P2 | rules/python/enemy_support.py:19 | Python heal-suppression parity is half-done: readers added for `body_heal_cut`/`sup_heal`/`support_params` have no Python producers, and `regenerate()` never passes `now` | Godot sets the cut at scripts/bodies.gd:420 and `sup_heal` at scripts/support/support_runtime.gd:395 and stores riders at scripts/combat_statuses.gd:280; Python `_apply_dot` stores no `support_params` (rules/python/sim_statuses.py:234) and rules/python/enemy_v3.py:162 calls `heal_suppression(enemy)` without `now`, so the body cut is ignored. Same gap for tier armor: scripts/game.gd:2111 vs rules/python/enemy_scaling.py:19 (no tier input) | Pass world time in `regenerate()`, store riders in `_apply_dot`, and either model tier armor or document it as a Godot-only layer |
| F-09 | P2 | tests/test_review_fixes.gd:228 | Regression test cannot fail for the tier-armor change | `a.armor > RunV3.armor_add(tier)`: tier is 3 in the fixture (biome base 1 at data/run_v3.json:59 plus `start_tier=2` at tests/test_review_fixes.gd:211), so `armor_add` is 0.04 (data/run_v3.json:66), while a normal enemy's base armor alone is 0.10 (scripts/enemy.gd:16) — the check passes with scripts/game.gd:2111 deleted | Assert `a.armor == minf(base + armor_add, cap)` against an unmodified scaled-stat baseline |
| F-10 | P2 | tests/test_qol.gd:81 | Pack-stake tests cannot fail for the remainder/partial-pick paths | Diff tests use only even stakes (80 with kept 1/2 at tests/test_qol.gd:71), and the conservation check at tests/test_review_fixes.gd:169 asserts only the sum (11), which passes for any distribution including 11/0 | Add odd-stake (e.g. 11 over 2) distribution assertions and a partial-pick case |
| F-11 | P2 | tests/test_v3_artifacts.gd:19 | New R02 legacy check is near-tautological; Python cap test oracle is circular | Line 19 compares `param()` against the same underlying data dictionary it reads (scripts/artifacts.gd:92), with no numeric anchor (contrast the literal 1.5 at tests/test_v3_artifacts.gd:22); tests/python/test_v3_stats.py:26 derives `bounds` from `_cap` itself and asserts `mods.value(...) == bounds` at line 34 | Anchor to literal values (base 1.2, cap bounds) so data/function changes can fail the tests |
| F-12 | P2 | scripts/game.gd:2212 | `stones_per_kill_scale` (0.5) is nullified for 1-stone kills by per-kill `roundi` (UNVERIFIED rounding of 0.5 in situ) | Normal enemy `stones=1` (scripts/enemy.gd:16) at data/run_v3.json:284 scale 0.5 → `roundi(1 * 1.0 * 0.5)` still yields 1 stone per kill, so the v3 halving never applies to the common case | Accumulate fractional stones, or round the wave total instead of each kill |
| F-13 | P2 | scripts/game.gd:2221 | `add_mana`/`add_stones` ledger centralisation is bypassed by direct payout sites (UNVERIFIED intent) | Salvage at scripts/game.gd:1630, sell refund at scripts/game.gd:2858 and old-loop regen at scripts/game.gd:987 credit mana/stones directly, so `mana_gain`/`stones_gain` apply to kill/wave payouts but not to these | Route payouts through `add_mana`/`add_stones` or document the exclusions in DECISIONS |
| F-14 | P2 | scripts/game.gd:930 | Closed-Bazaar block is incomplete/unclear at the edges (UNVERIFIED intent) | Notification shows only the seal title `Closed Bazaar` (scripts/locale/en.json:3183) instead of the explanatory description key; and the dismantle decision path bypasses the gate (`decision=true` skips `_allowed()` at scripts/bazaar_v3.gd:791, restricted to kind `dismantle` at scripts/bazaar_v3.gd:798) | Show the description text, and confirm whether dismantle should stay available under the seal |

Scope: read-only static review of `inputs/review_fixes_part2.diff` against the live tree in `./game`. Every
citation below is a `file:line` in `./game` that was opened during this review. No Godot/Python execution was
performed in this environment, so runtime-only behaviour is marked UNVERIFIED where noted. Binding design
record consulted: `game/docs/DECISIONS.md` (status stacking/credit, economy, save rules, Godot-only runtime
layers). Severity: P0 = crash / softlock / save loss, P1 = wrong gameplay, P2 = minor.

## Detailed findings

### F-01 (P1) — Seal-preview expiry changes the chosen seal
- Where: scripts/game.gd:1556 (`v3_seal_offers`), scripts/game.gd:1345 and scripts/game.gd:1357 (`_next_map`), scripts/game.gd:1574 (`v3_pick_seal`), scripts/events.gd:388, scripts/events.gd:762.
- Scenario: A `seal_preview` ledger entry is created with `maps_left=2` (scripts/events.gd:762). Offers are generated for the seal decision while the entry has `maps_left=1` (its second map). The player picks the extra seal (index 2). Then `_next_map()` calls `events.on_map_end()` (scripts/game.gd:1345), which decrements `maps_left` to 0 and drops the entry (scripts/events.gd:388). `v3_pick_seal()` (scripts/game.gd:1357) calls `v3_seal_offers()` again; `extra` is now 0, the stored offers no longer match the `extra` check at scripts/game.gd:1563, offers regenerate with 2 entries, and the stored pick index 2 is clamped to index 1 at scripts/game.gd:1574 — a different seal than the player chose. Symmetric case: an entry gained on map N is shown again for map N+1's decision (double preview), then lost at the pick.
- Fix: consume `seal_preview` entries via `ledger_take("seal_preview")` (scripts/events.gd:357) when offers are generated, or store the picked seal dictionary itself in `v3_state` at choice time; never regenerate offers between choice and pick.

### F-02 (P2) — Pack stake forfeited on partial/non-body picks
- Where: scripts/merchants.gd:1003, scripts/merchants.gd:1010, ui/pack_stage.gd:784.
- Scenario: A mega pack (`kept=2`, price 80). The Keep button enables with a single selection (ui/pack_stage.gd:784), and `_select` allows fewer than `kept` (ui/pack_stage.gd:752). `confirm_pack` divides by `kept` (scripts/merchants.gd:1010), so the one delivered body gets 40 of stake and the other 40 vanish; rune/artifact/passive picks likewise consume a share (scripts/merchants.gd:1014, scripts/merchants.gd:1023, scripts/merchants.gd:1026, each `continue` after the share counter advanced). Total salvage basis is then not conserved, unlike the full-pick expectation at tests/test_review_fixes.gd:169.
- Fix: divide the stake by the number of body picks actually delivered, or rely on the current behaviour only if the forfeit rule is documented and tested (UNVERIFIED intent).

### F-03 (P2) — Old-save pack fallback can yield paid=0
- Where: scripts/merchants.gd:1004, scripts/merchants.gd:619, scripts/merchants.gd:584, scripts/merchants.gd:341.
- Scenario: A save written before the patch has `merchants.pending` without `paid`. After loading, the player confirms the pack. If the buying merchant is no longer `active()` (departed keeper, expired traveller, or unexplored cell at scripts/merchants.gd:350), `offers_for()` returns `[]` (scripts/merchants.gd:585) and `_offer()` returns `{}` (scripts/merchants.gd:622), so `paid_price = 0` and every delivered body gets `paid=0`, losing its salvage/refund basis.
- Fix: search stored offers/tombstones without the `active()` gate, or derive the price from the pending pack via `Packs.price` (scripts/packs.gd:87).

### F-04 (P2) — spawn_wave not threaded through legacy spawn paths
- Where: scripts/game.gd:2094, scripts/game.gd:2107, scripts/game.gd:2118.
- Scenario: The patch threads `spawn_wave` into `wave_hp()` and `Enemy.setup()`, but the non-roads branch still multiplies by `campaign.multiplier(wave, ...)` and the default entry still uses `world_rt.entry_s(wave)`. Any caller passing an explicit `spawn_wave != wave` outside roads mode (fixtures/tools; UNVERIFIED for live directed play, where the roads branch is taken) gets mixed-wave scaling.
- Fix: replace `wave` with `spawn_wave` at scripts/game.gd:2107 and scripts/game.gd:2118.

### F-05 (P2) — enemy_info null-camps dereference
- Where: scripts/enemy_info.gd:19, scripts/enemy_info.gd:28, scripts/game.gd:1658.
- Scenario: `info()` now reads `game.camps.roads_v1` whenever `campaign != null`. During `rebuild_map()` the game holds `camps = null` (scripts/game.gd:1658) while `_build_world` runs; a signal callback that refreshes enemy tips in that window dereferences null. Reachability UNVERIFIED (no await was traced between scripts/game.gd:1658 and the camps recreation at scripts/game.gd:1661, but the hazard is new).
- Fix: `var camps = game.get("camps")` and require `camps != null and camps.roads_v1`.

### F-06 (P2) — load_game final-run guard can crash on malformed account data
- Where: scripts/game.gd:3079, scripts/meta/account.gd:289, scripts/meta/progression.gd:75.
- Scenario: `account.data.get("progress", {}).get("runs", {}).get(saved_id, {}).get("final", false)` assumes every level is a Dictionary and that `account` is non-null. `check_blob` does not validate `progress` (scripts/meta/account.gd:289), and `Progression._progress` exists precisely to guard/repair this shape (scripts/meta/progression.gd:75). A damaged account therefore crashes the load path instead of rejecting the save.
- Fix: guard each level (`account != null`, `is Dictionary`) or add a `run_is_final(account, run_id)` helper next to `_progress`.

### F-07 (P2) — spec_combat precedence diverges from Python (latent)
- Where: scripts/meta/spec_combat.gd:19, scripts/meta/spec_effects.gd:51, rules/python/sim.py:333.
- Scenario: Godot `fxp()` returns `mods.flags` params first, then the caller default — never the SpecEffects value. But SpecEffects already merges registry defaults under `mods.flags` (scripts/meta/spec_effects.gd:51), so a key present only in the registry is lost in Godot while Python keeps `spec_fx` params when merging `mods.flags` (rules/python/sim.py:333). With current data the registry values mirror the call-site defaults, so no live divergence was verified; any future registry-only key will diverge silently.
- Fix: fall back `mods.flags → spec_fx.p(...) → default`, and make Python apply the same order.

### F-08 (P2) — Python parity for heal suppression and tier armor is half-done
- Where: rules/python/enemy_support.py:10, rules/python/enemy_v3.py:162, rules/python/sim_statuses.py:234, scripts/game.gd:2111, rules/python/enemy_scaling.py:19.
- Scenario: The patch adds Python readers for `support_params`, `body_heal_cut` and `sup_heal`, but no Python code writes them: `_apply_dot` never stores `support_params` (Godot does at scripts/combat_statuses.gd:280), and `regenerate()` calls `heal_suppression(enemy)` without `now` (rules/python/enemy_v3.py:162), so the body cut (`until > now` at rules/python/enemy_support.py:21) is always skipped there. Likewise tier armor (scripts/game.gd:2111) has no counterpart in `scaled_stats` (rules/python/enemy_scaling.py:19). Whether these are deliberately Godot-only layers is UNVERIFIED in DECISIONS.
- Fix: store riders in `_apply_dot`, pass world time in `regenerate()`, and either model `armor_add(k)` in Python or record it as a deliberate runtime-only difference.

### F-09 (P2) — Tier-armor regression check cannot fail
- Where: tests/test_review_fixes.gd:228, tests/test_review_fixes.gd:211, scripts/enemy.gd:16, data/run_v3.json:59.
- Scenario: The fixture sets `start_tier=2` (tests/test_review_fixes.gd:211) on map 1 (biome base 1, data/run_v3.json:59), so tier=3 and `armor_add=0.04`. The assertion `a.armor > armor_add` compares against a normal enemy whose base armor is 0.10 (scripts/enemy.gd:16) even before any tier bonus, so deleting the armor line at scripts/game.gd:2111 leaves the test green.
- Fix: assert equality against the scaled baseline plus `armor_add`, capped.

### F-10 (P2) — Pack-stake tests miss remainder and partial picks
- Where: tests/test_qol.gd:71, tests/test_qol.gd:81, tests/test_review_fixes.gd:164.
- Scenario: The diff tests divide 80 by kept=1 or 2 (tests/test_qol.gd:71), never exercising the remainder branch at scripts/merchants.gd:1011; the conservation check at tests/test_review_fixes.gd:169 asserts only that the two shares sum to 11, which also passes for 11/0 or 10/1.
- Fix: assert the exact per-pick distribution for an odd stake (11 → 6/5) and add a partial-pick case matching the chosen F-02 semantics.

### F-11 (P2) — Weak oracles in the R02 and Python cap tests
- Where: tests/test_v3_artifacts.gd:19, tests/python/test_v3_stats.py:25, scripts/artifacts.gd:92, rules/python/v3_mods.py:13.
- Scenario: The R02 check compares `param()` to the same catalogue dictionary `param()` reads (scripts/artifacts.gd:92), so changing the base value in data moves both sides together; only an override/scale leak can fail it (the next line at tests/test_v3_artifacts.gd:22 correctly anchors a literal). The Python test derives `bounds` from `_cap` itself (tests/python/test_v3_stats.py:26) and asserts `mods.value(...) == bounds` (line 34) — both sides are the same function, so only outright removal of the cap fails `assertLess` at line 27.
- Fix: anchor both tests to literal expected numbers.

### F-12 (P2) — Per-kill rounding nullifies the stones scale (UNVERIFIED)
- Where: scripts/game.gd:2212, data/run_v3.json:284, scripts/enemy.gd:16.
- Scenario: `stones_per_kill_scale=0.5` is applied per kill inside `roundi(int(e.stones) * reward_mult * stone_scale)`. The common enemy has `stones=1`, so the intended halving depends entirely on how 0.5 rounds in situ; if it rounds up, almost every kill still pays 1 stone and the v3 scale only ever bites on brutes/bosses.
- Fix: accumulate fractional stones across kills (or apply the scale to a wave total), after confirming the intended rounding.

### F-13 (P2) — Direct payouts bypass the new ledger centralisation (UNVERIFIED intent)
- Where: scripts/game.gd:2221, scripts/game.gd:1630, scripts/game.gd:2858, scripts/game.gd:987.
- Scenario: `add_mana`/`add_stones` now apply `mana_gain`/`stones_gain`, but salvage (scripts/game.gd:1630), sell refunds (scripts/game.gd:2858) and passive regen (scripts/game.gd:987) credit the wallet directly. Under an active `stones_gain` reduction, kill stones shrink while sell refunds do not — an inconsistency that may be intended for refunds, but is undocumented.
- Fix: route gains through `add_mana`/`add_stones`, or list the exclusions in DECISIONS.

### F-14 (P2) — Closed-Bazaar edges (UNVERIFIED intent)
- Where: scripts/game.gd:929, scripts/bazaar_v3.gd:790, scripts/locale/en.json:3183.
- Scenario: The block covers `shop`/`merchant`/`buy_body`/`buy_rune`, and the bazaar purchase paths gate on `merchant` — but the dismantle decision (`buy_once(..., decision=true)`) deliberately skips `_allowed()` (scripts/bazaar_v3.gd:791) and remains available to a resident blacksmith while the seal says the castle stall is closed. The refusal message is only the seal title (scripts/locale/en.json:3183), not the explanatory description.
- Fix: decide and document whether dismantle stays open; show the description key in the notice.

## Hunks checked and found correct

- scripts/game.gd:597 flush on exit — `flush_faith()` is guarded by dirty/persistent checks (scripts/meta/account.gd:119) and clears the flag only after a successful save (scripts/meta/account.gd:284).
- scripts/game.gd:1278 flush at directed-wave resolve — safe because `claim_faith_kill` credits only new kill ordinals (scripts/run_v3.gd:282), so a replayed wave cannot repay Faith.
- scripts/game.gd:929 bazaar-closed gate — covers entrance and transactions through `gate("merchant")` callers (scripts/merchants.gd:875, scripts/bazaar_v3.gd:70), with the dismantle caveat in F-14.
- scripts/game.gd:1110 champion leak — `ledger_delta("champion_leak_base")` feeds the `base_add` parameter (scripts/run_v3.gd:103) once, with the minimum-1 floor intact.
- scripts/game.gd:1224 illegal escort conversion — mutates only `troops[head]`, preserving the release/paid/gap slots consumed at scripts/game.gd:1249.
- scripts/game.gd:1248 spawn-wave threading for directed streams — `stream.wave` is written by `begin_directed` (scripts/enemy_camps.gd:206).
- scripts/game.gd:1393 `on_map_start` after `rebuild_map` — wet-ground fields dedupe per cell (scripts/v3_artifacts.gd:313) and the meteor grant is flag-guarded (scripts/v3_artifacts.gd:330), and `artifacts.on_new_map()` resets `map_state` first (scripts/artifacts.gd:485).
- scripts/game.gd:1496 elite quota key — keyed by map index and spawn wave, so double-wave streams keep independent quotas.
- scripts/game.gd:1565 seal generation — deterministic append of `roll_seals(...)[1]` per extra choice (scripts/run_v3.gd:303); the defect is expiry timing (F-01), not generation.
- scripts/game.gd:1628 salvage tier — `v3_tier()` (scripts/game.gd:1461) still holds the finished map's seal step because salvage runs before `v3_apply_seal` (scripts/game.gd:1353, scripts/game.gd:1361).
- scripts/game.gd:1685 wave-clear formula — v3 branch matches `RunV3.wave_clear_mana` (scripts/run_v3.gd:89) and the v3 data table (data/run_v3.json:285); the folded regen term is intentionally absent in v3.
- scripts/game.gd:1690 wave-clear ledger — `ledger_mult` skips `starts_next_map` entries (scripts/events.gd:340), so the new factor applies once and only when active.
- scripts/game.gd:2043 `_special_spawn_cap` extraction — semantics preserved, including the active-camp default (scripts/game.gd:2063) and the template fallback (scripts/game.gd:2052).
- scripts/game.gd:2111 tier armor (Godot side) — capped by `armor_cap` set in `Enemy.setup` (scripts/enemy.gd:396) and mirrored by the preview at scripts/enemy_info.gd:32; Python gap is F-08.
- scripts/game.gd:2141 offspring spawn — parent `spawn_wave` meta is written for every spawn (scripts/game.gd:2110) and `allow_elite=false` keeps offspring out of the elite quota (scripts/game.gd:2113).
- scripts/game.gd:2208 kill mana — v3 flat `kill_mana` (scripts/run_v3.gd:94) replaces the per-kind reward only when v3 is active.
- scripts/game.gd:2221 add_mana/add_stones guards — non-positive amounts bypass the ledger factors, so costs and negative event amounts are unaffected.
- scripts/game.gd:2418 body price — `mods.value("tower_cost")` is applied once here because `economy.tower_cost` itself does not apply mods (scripts/economy.gd:158), matching `game.tower_cost()` (scripts/game.gd:2305); the bazaar's own price path (scripts/bazaar_v3.gd:896) never calls `body_price`.
- scripts/game.gd:3079 final-run guard (intent) — matches the settlement semantics in `Progression.settle` (scripts/meta/progression.gd:100); robustness is F-06.
- scripts/game.gd:3497 craft fee — the ledger factor enters the single `craft_fee_for` used both for display and the actual charge (scripts/rune_store.gd:690).
- scripts/game.gd:3534 `bazaar_closed()` — null-safe through `RunV3.active` (scripts/run_v3.gd:20), and `seal_mods` is overwritten per map by `v3_apply_seal` (scripts/game.gd:1582), so no cross-map leak.
- scripts/merchants.gd:891 body-single purchase — cost is computed before `put_armory` but charged only after it succeeds (scripts/merchants.gd:903), preserving atomicity, and `paid` records the discounted quote actually charged.
- scripts/merchants.gd:912 and scripts/merchants.gd:946 pack escrow `paid` — both the legacy and v2 pack paths now store the charged cost.
- scripts/merchants.gd:1010 share remainder — for full body picks the floor-plus-remainder split conserves the stake exactly.
- scripts/merchants.gd:1303 paid validation — `_integer` (scripts/merchants.gd:1337) rejects negative/fractional stakes in saved pending packs.
- scripts/merchants.gd:1313 v3 artifact-pack validation — `known_ids()` includes merged v3 rows (scripts/artifacts.gd:25, scripts/artifacts.gd:37), fixing rejection of saved artifact packs generated at scripts/bazaar_v3.gd:215.
- scripts/save_codec.gd:134 roads detection for v3 — v3 saves are treated as roads/director saves even without the `roads_v1` flag, matching the artifact check at scripts/save_codec.gd:99.
- scripts/save_codec.gd:169 curse-replace bound — `maxi(ids, curses)` matches the replace-count rule (scripts/structures.gd:674), and `check_blob` guarantees `structure_run.curses` is an Array before this point for v>=9 (scripts/structures.gd:1642); older versions short-circuit on the empty decision.
- scripts/save_codec.gd:522 pending `paid` schema — integer normalisation (scripts/save_codec.gd:557) converts JSON floats, and old saves without the key are unaffected because `ints()` only copies present keys (scripts/save_codec.gd:539).
- scripts/save_codec.gd:601 recent-wave relaxation — matches the writer, which pushes one `recent` entry per directed resolve (scripts/enemy_camps.gd:427), i.e. one entry per two waves for double waves.
- scripts/locale/en.json:1611 (and 1616, 1697) short-roads strings — TR has the same keys (scripts/locale/tr.json:1611) and every placeholder is produced by `Artifacts.text` (scripts/artifacts.gd:583) from existing params (data/artifacts_v1.json:49, data/artifacts_v1.json:68, data/artifacts_v1.json:511).
- scripts/enemy_support.gd:68 heal suppression (Godot side) — kinds, `support_params` fallback, body cut and `sup_heal` all match their producers (scripts/combat_statuses.gd:280, scripts/bodies.gd:420, scripts/support/support_runtime.gd:395); Python gap is F-08.
- scripts/enemy_info.gd:24 actor stats and boss factor — actor branch reads the live `max_hp`/`armor`/`max_shield` already including elite/champion/tier adjustments, and the preview branch applies the champion factor (scripts/enemy_camps.gd:350) once.
- scripts/meta/spec_combat.gd:13 null guards — `fx`/`fxp` are crash-safe when `game` or `spec_fx` is null (scripts/meta/spec_combat.gd:15, scripts/meta/spec_combat.gd:24); precedence is F-07.
- ui/graft_ring.gd:305 preview text — removing the duplicate `ability_short` line loses no gameplay information; name, badge, conversion, fee and return lists remain (ui/graft_ring.gd:289, ui/graft_ring.gd:320).
- tests/test_qol.gd:63, tests/test_qol.gd:81 and tests/test_ui_motion.gd:201 paid assertions — each can fail on a missing/wrong `paid`, within the even-stake limits noted in F-10.
- tests/test_v3_artifacts.gd:18 R02 check — can fail if the v3 override leaks into a legacy run, within the limits noted in F-11.
- tests/python/test_v3_stats.py:25 cap/list test — can fail if the cap entry disappears or list dedup breaks, within the limits noted in F-11.
- tests/test_run_v3_live.gd:21 `live.wave = 0` — mirrors the production flow, which zeroes the wave before `rebuild_map` (scripts/game.gd:1391).

REPORT COMPLETE
