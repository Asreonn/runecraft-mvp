# Code review — `inputs/review_fixes_part1.diff` merged into `./game`

Scope: every hunk in the diff traced in the live tree (Godot runtime, `rules/python`, `tools/balance_calc`, tests, locale). Only lines actually opened are cited. UNVERIFIED marks runtime semantics I could not trace to a definite outcome.

## Summary

| ID | Severity | Location | Title |
|---|---|---|---|
| F-01 | P1 | `game/ui/meta_menu.gd:1393` | Continue crashes `_enter_game` on a malformed `run`/`v3` field (old code was guarded) |
| F-02 | P1 | `game/scripts/combat_propagators.gd:59` | Conditional supporter transform eligibility frozen at the first target, applied to all landing targets |
| F-03 | P2 | `game/scripts/combat_propagators.gd:59` | ChainTransfer evaluates (and counts) supporter transforms twice per event |
| F-04 | P2 | `game/ui/structure_decision.gd:2370` | Receipt outcome toast fires before the receipt advance succeeds; repeats on blocked retry |
| F-05 | P2 | `game/scripts/locale/en.json:1620` | `artifact_C04_short_roads` missing in EN+TR — same half-done class the patch fixed for C02/C03/S05 |
| F-06 | P2 | `game/tools/balance_calc/model.py:99` | `pre-fix` variant drops tier armor, conflating the exponent comparison it is meant to isolate |
| F-07 | P2 | `game/tests/test_review_fixes.gd:228` | E04 tier-armor check cannot fail (base armor alone exceeds the asserted bound) |
| F-08 | P2 | `game/tests/test_review_fixes.gd:169` | Paid-pack conservation tested only at full pick; denominator regression passes |
| F-09 | P2 | `game/tests/test_review_fixes.gd:172` | `_player_defaults` flag restore is not crash-safe; player-mode flags can leak into later test files |
| F-10 | P2 | `game/tests/test_crit_v3.gd:160` | Cold delivery unasserted when slow is present (only the slow-empty branch checks cold) |
| F-11 | P2 | `game/scripts/meta/faith_tree.gd:169` | New `legacy_caps` field consumed without a type guard (UNVERIFIED beyond corrupt-account scenario) |

No P0 (app crash / save loss on legitimately written saves) was found in the part-1 hunks.

## Findings

### F-01 | P1 | `game/ui/meta_menu.gd:1393` (+ `game/scripts/run_v3.gd:24`)
- **Where:** `game/ui/meta_menu.gd:1402` typed `run_d: Dictionary = pending_load.get("run", {})`, `game/ui/meta_menu.gd:1409` `run_d.get("v3", {}).get(...)`, `game/scripts/run_v3.gd:25` `run.get("modifiers", {}).get(...)` behind `enabled(run: Dictionary)`.
- **Scenario:** A save file with top-level `seed`+`version` (passes `_read_blob`, `game/ui/meta_menu.gd:536`) but `"run": [...]` or `"run": {"v3": "x", ...}` passes `_run_playable` (`game/ui/meta_menu.gd:545`, which only reads `run_id` defensively and never sanitizes the blob) and `_start(true)` sets `pending_load` with no codec validation (`game/ui/meta_menu.gd:561`). Clicking Continue then hits a typed-Dictionary assignment / `.get` on a non-Dictionary in `_enter_game`; the GDScript runtime error aborts the function, so no scene change and no transition happens — every Continue attempt on that slot dies the same way. The pre-patch code guarded exactly this (`run_d is Dictionary`, `v3d is Dictionary` checks in the old `_enter_game`).
- **Fix:** Sanitize in `uses_v3_transition` (`if not saved.get("run", {}) is Dictionary: return false`, same for `modifiers`) and guard `run_d`/`v3` with `is Dictionary` checks before `.get`, restoring the old guards. Ideally validate the resume blob with the save codec in `_start(true)` before setting `pending_load`.

### F-02 | P1 | `game/scripts/combat_propagators.gd:59`
- **Where:** `transform_ops(p, ctx, target)` is computed once at `game/scripts/combat_propagators.gd:59` (and `:159` for chains) and baked into the pierce/impact/gather/pass/attack/mini slot at `:62`, delivered to every landing target by `game/scripts/combat_geometry.gd:213`+`:244`, `game/scripts/combat_propagators.gd:491`+`:542`, `game/scripts/combat_routes.gd:232`+`:330`. Conditional rows are per-enemy by design: `game/scripts/support/support_runtime.gd:494` (`_ally_for` filters by `_cond_ok`) and `:403` (`hp_below` against the queried enemy).
- **Scenario:** Threshold-clock supporter (conditional `hp_below`) deep-grafting a Pierce/Chain/Meteor/PathStream: eligibility is decided by the *initial* target only. If that target is at ≤40% HP, the transform lands on every subsequent full-HP pierce/chain/stream target; if the initial target is full-HP, an eligible low-HP later target never receives it. For MeteorFall the impact victim is re-picked at landing (`cb.nearest(at, ...)`), so it need not be the target the eligibility was checked against at all. Single-target families are unaffected.
- **Fix:** Re-evaluate `transform_ops` per landing target inside the slot handlers (pierce_v4, _chain_transfer hop loop, routes gather/deliver, _meteor_fall impact, _multi_impact), or filter the baked tx op at delivery time against the landing enemy's `_cond_ok`.

### F-03 | P2 | `game/scripts/combat_propagators.gd:59`
- **Where:** `game/scripts/combat_propagators.gd:59` computes `tx` (counting `support.transform` at `game/scripts/support/support_runtime.gd:586`), discards it for ChainTransfer (`:68` guard), and `_chain_transfer` recomputes it at `:159`.
- **Scenario:** Every chain event double-counts the `support.transform` stat and double-evaluates `_best_offers`. Gameplay is unaffected (the first result is discarded; the chain handler's own `jump + tx` at `:199` is the one applied), so this is stats/waste only.
- **Fix:** Skip the `transform_ops` call in `propagate()` when `p.family == "ChainTransfer"` (the handler computes it), or pass the computed `tx` down.

### F-04 | P2 | `game/ui/structure_decision.gd:2370`
- **Where:** `game.notify(outcome)` at `game/ui/structure_decision.gd:2371` runs before `game.structures.choose(0)` at `:2373` whose return value is ignored; `choose()` can refuse at the guide gate (`game/scripts/structures.gd:899`) before the receipt branch (`:967`).
- **Scenario:** In a tutorial-gated context the first `choose` commits the structure action and opens the receipt; the auto-advance `choose(0)` is then refused by `guide_gate("structure_reward")`. The outcome toast has already been shown for an advance that did not happen, and every retry click re-notifies.
- **Fix:** Capture `outcome`, call `choose(0)` first, and `notify` only if it returned true.

### F-05 | P2 | `game/scripts/locale/en.json:1620` (+ `game/scripts/locale/tr.json:1620`)
- **Where:** Roads effects differ for C04 (`game/scripts/artifacts.gd:497` pays `stones_per_attack × attacks` on roads vs `boss_stones` otherwise), and `text(id, "short")` only switches to the roads variant when `artifact_C04_short_roads` exists (`game/scripts/artifacts.gd:586`). Both locales have `artifact_C04_desc_roads` but no `short_roads` key (generic `artifact_C04_short` at en/tr `:1621`).
- **Scenario:** On a roads map, C04's reward-card short text still reads "+{boss_stones} Mana Stones per camp boss" — the wrong effect. The patch added exactly this key for C02/C03/S05 and missed C04, the remaining artifact with a `_desc_roads` variant.
- **Fix:** Add `artifact_C04_short_roads` to both `en.json` and `tr.json` using `{stones_per_attack}`.

### F-06 | P2 | `game/tools/balance_calc/model.py:99`
- **Where:** Tier armor is gated on `variant == "actual"` (`game/tools/balance_calc/model.py:99`), while the README defines `pre-fix` as only the removed per-type map exponent (`game/tools/balance_calc/README.md:18`); the live game applies tier armor unconditionally in v3 (`game/scripts/game.gd:2111`).
- **Scenario:** `--variant both` on maps 3–6 (biome base tier ≥3): the actual-vs-pre-fix EHP gap now mixes the exponent change with the armor add, so the comparison no longer isolates the variable it documents.
- **Fix:** Apply tier armor regardless of variant (keep the exponent difference in the `scaled_stats` call), or rename/re-document the variant as a pre-armor-fix baseline.

### F-07 | P2 | `game/tests/test_review_fixes.gd:228`
- **Where:** `a.armor > RunV3.armor_add(boss_tier)` with `start_tier = 2` (`:211`, tier 3, add = 0.02×2 à `game/scripts/run_v3.gd:57`), while the spawned kind is `normal` whose base armor is 0.1 (`game/data/rune_mechanics_v1.json:5739`).
- **Scenario:** Base armor 0.1 alone exceeds the 0.04 bound, so the check passes even if the live tier-armor application at `game/scripts/game.gd:2111` is deleted. It cannot catch the E04 regression it names.
- **Fix:** Assert exact equality against `scaled_stats(...).armor + armor_add` capped by `armor_cap` (mirroring the HP check at `:218`), or spawn a 0-armor kind.

### F-08 | P2 | `game/tests/test_review_fixes.gd:169`
- **Where:** The test keeps 2 of `kept: 2` and asserts paid sum = 11 (`:166`); the allocation denominates by `kept`, not by picks taken (`game/scripts/merchants.gd:1006`, shares at `:1010`, written at `:1029`).
- **Scenario:** A regression changing the denominator from `kept` to `indices.size()` passes this test unchanged (identical at full pick), and the partial-pick case (keep 1 of 2, where delivered basis sums to less than the stake) is never pinned.
- **Fix:** Add a partial-pick case asserting the intended per-body `paid` under the `kept` denominator, and rename the message to state the full-pick scope.

### F-09 | P2 | `game/tests/test_review_fixes.gd:172`
- **Where:** `_player_defaults` sets 14 `fresh_*` flags, awaits `fresh_game`, then restores hardcoded defaults (`:188`); `game/tests/run_all.gd:80` consumes them per `fresh_game`, and the runner creates a fresh game per file (`game/tests/run_all.gd:372`).
- **Scenario:** A runtime error aborting `_player_defaults`/`fresh_game` before the restore block leaves player-mode flags set (`fresh_run_v3`, roads/layouts, crit, supporters, compact, `fresh_all_unlocked = false`) for every later test file in the same process — frozen fixtures are poisoned and failures cascade far from the cause. GDScript has no try/finally, and the restore currently lives in the caller, not in `fresh_game`.
- **Fix:** Snapshot and restore the `fresh_*` flags inside `fresh_game` itself (`game/tests/run_all.gd:73`) after the scene is ready, so no caller-side restore can be skipped.

### F-10 | P2 | `game/tests/test_crit_v3.gd:160`
- **Where:** When both slows are present, only the slow-duration ratio is asserted (`:161`); the cold check at `:164` is guarded by `not cold_n.is_empty() and not cold_c.is_empty()` and records nothing when cold is absent on both sides.
- **Scenario:** A regression that stops ice2 delivering cold entirely (slow kept) passes this test: slow branch green, cold branch skipped, freeze check green.
- **Fix:** Assert cold is non-empty on both sides unconditionally (outside the slow if/else), as the else-branch at `:163` already does for the slow-empty case.

### F-11 | P2 | `game/scripts/meta/faith_tree.gd:169` — UNVERIFIED (corrupt-account only)
- **Where:** `for cap in state(account).get("legacy_caps", {}): u.apply_unlock(..., state(account).legacy_caps[cap])` (`:169`) assumes a Dictionary; `check_blob` never validates `v3.tree` (`game/scripts/meta/account.gd:289` covers wallet/ledger/claims/stats only). Game-written accounts always store a Dictionary (`game/scripts/meta/faith_tree.gd:223`), and a missing key correctly defaults to `{}`.
- **Scenario:** A hand-edited/corrupt account with `v3.tree.legacy_caps` as an Array/String makes iteration/indexing raise inside `build_unlocks`, aborting new-v3-run setup at `game/scripts/game.gd:399`. Exact abort surface UNVERIFIED (no corrupt fixture was run).
- **Fix:** Guard with `if caps is Dictionary` in `build_unlocks` (and validate the field shape in `check_blob`).

## Hunks checked and found correct

- `tools/balance_calc/model.py` `enemy_stats` tier armor (actual variant): mirrors live `minf(armor_cap, armor + armor_add(tier))` (`game/scripts/game.gd:2111`, `game/scripts/run_v3.gd:57`) and the `@cache` key now includes `tier`.
- `tools/balance_calc/model.py` `wave_demand` v3 income: kill mana / wave-clear use `money_mult` exactly as `game/scripts/run_v3.gd:67`+`:89`; stones use per-kill `roundi(stones × scale)` as `game/scripts/game.gd:2212`; `legacy_income=True` preserves the old spec-income path.
- `game/scripts/meta/faith_tree.gd` `build_unlocks` caps/legendary: legacy caps apply through grant-max (`game/scripts/unlocks.gd:309`), CRAFT_R3's cap node lifts the new default 2 to 3, and legendary rarity plus body-id gating (`game/scripts/unlocks.gd:221`) matches the load-time grant for v3 saves (`game/scripts/save_system.gd:619`).
- `game/scripts/meta/faith_tree.gd` `migrate`: faith credit only on first migration; pre-patch accounts (migrated, no `legacy_caps`) re-run without re-crediting faith and without re-charging owned mechanics (`:235` not-owned guard, `:238` charges only newly granted); profession mapping verified against grace/faith data (`rune_trader→rune_merchant`, `tower_architect→tower_merchant`, `relic_dealer→packer`).
- `game/scripts/locale/tr.json` `*_short_roads` for C02/C03/S05: EN parity exists (`game/scripts/locale/en.json:1611`, `:1616`, `:1697`) and placeholders match the param expansion in `game/scripts/artifacts.gd:600`.
- `game/ui/meta_menu.gd` `uses_v3_transition` direction logic: saved mode wins in both directions, `null`→new-run flag, tutorial→false (`:1393`); map/biome now read from the save's top-level `run` (written at `game/scripts/save_system.gd:51`) instead of the old always-missing nested `campaign.run` path. (Well-formed-save behaviour only; see F-01.)
- `game/scripts/combat_propagators.gd` slot mapping: all six slot names verified against their consuming handlers (pierce `game/scripts/combat_geometry.gd:213`, impact `:491`, gather `game/scripts/combat_routes.gd:232`, pass `:330`, attack `:443`, mini `:321`); the shallow duplicate at `:63` does not mutate the compiled op's slots; unmapped families still receive `subs += tx` and ChainTransfer is correctly excluded at `:68` because its handler adds tx to `jump` (`:199`). (Per-target eligibility is F-02.)
- `game/scripts/combat_propagators.gd` `transform_ops(..., target)` argument: conditional ally rows are now evaluated against a real enemy instead of `null` (`game/scripts/support/support_runtime.gd:494`, `:403`); the `target = null` default keeps the signature compatible, and both call sites were updated. No Python twin exists for the supporter runtime (no supporter code under `game/rules/python`), so this is not a parity break.
- `game/scripts/rune_describe.gd` contagion 100%: runtime copies full remaining stacks/duration on contagion (`game/scripts/combat_statuses.gd:815`, `:847`), so the hardcoded pct now matches behaviour; the residual spec `contagion_frac` has no consumer in Godot/Python runtime code (display-data drift only, no gameplay effect).
- `game/scripts/rune_describe.gd` acid_shred host value: transform merge is `max` (`game/data/rune_mechanics_v1.json:6359`, applied at `game/scripts/rune_modes.gd:262`), so the host's final value is the effective one — the same value Python prints from host params (`game/rules/python/resolver.py:1257`).
- `game/tests/test_curses.gd` cave expectations: descent bags the curse without applying it (`:182`), leaving settles it exactly once (`:184`), the cache path does not double-settle (`:188`); the fixture resets POI state via content erase (`:205`, recreation at `game/scripts/structures.gd:164`).
- `game/tests/test_events_v3.gd` smuggler pack: `run_v3` is set before `choose` so the pack gate passes (`game/scripts/events.gd:583`); the letter chest is `free` → price 0 (`game/scripts/bazaar_v3.gd:1161`, `:1339`), opens through the normal escrow (`:67`), stones unchanged asserted, modifier erased after (`:160`).
- `game/tests/test_crit_v3.gd` else-branch: replaces the vacuous `stat >= 0.0` check with slow-symmetry + cold-presence assertions for the slow-empty case (`:163`). (Slow-present cold gap is F-10.)
- `game/tests/run_all.gd` `fresh_run_v3`: declared (`:58`) and assigned before the scene instantiate (`:80`, `:93`), so the `_ready` modifier block sees it (`game/scripts/game.gd:346`); default false matches the `--script` test context (`game/scripts/game.gd:225`).
- `game/rules/python/camp_threat.py` zero-cap escort skip (`:151`): mirrors Godot exactly (`game/scripts/camp_threat.gd:171`); budget refill afterwards is unchanged on both sides.
- `game/ui/pack_stage.gd` die-card flip: mirrors the non-die branch (`:282`); `_charge_flip` guards revealed/charging/pending (`:576`), the discard-question branch still takes precedence (`:275`), and reduced-motion cards are pre-revealed (`:291`).
- `game/tests/test_review_fixes.gd` codec/continue, abort, breadth, support, faith-dirty and live-run tier/elite/preview/plague/seal/castle checks: spot-traced as able to fail — codec rejects negative waves (`game/scripts/save_codec.gd:67`), abort is single-emit via the `holding()` guard (`game/scripts/intro_director.gd:229`), breadth ordering relies on deferred subs + `v2` mode (`game/scripts/combat_propagators.gd:605`, `game/scripts/combat.gd:143`), support riders/speed/control read the retained records (`game/scripts/combat_statuses.gd:280`, `game/scripts/enemy_support.gd:77`, `game/scripts/tower.gd:462`, `game/scripts/combat_statuses.gd:548`), faith claims/dirty flush (`game/scripts/run_v3.gd:282`, `game/scripts/meta/account.gd:119`). Weak sub-assertions are F-07/F-08/F-09.

REPORT COMPLETE
