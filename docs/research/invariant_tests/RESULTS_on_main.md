# C1 baseline on main

**703/1,134 checks passed; 431 failed; process exit code 1.**

Both complete final runs produced identical PASS/FAIL, per-file and total
transcripts. All seven test files loaded and reached `t.finish()`. There were
**zero GDScript parse errors or runtime script errors**. The check count includes
setup, repeated API guards and state assertions; 431 failures are not 431
independent defects.

- Repository: `https://github.com/Asreonn/runecraft-mvp`
- Branch checked out: `main`
- Commit: `6c65ef4814973b294aadecee5bd44d404d3f1c74`
- Engine: `/usr/bin/godot`, `4.7.2.stable.arch_linux.ed1daf0bf`
- Run date: 2026-10-31
- Command from the assignment's project root:

```sh
bash docs/research/invariant_tests/repo/tests/run.sh
```

See [complete transcript](RESULTS_on_main.log), [repeat transcript](RESULTS_repeat.log)
and [determinism comparison](determinism_check.json). Both exit codes were 1,
matching `SUITE_EXIT_CODE=1` in the runner output.

| Test file | Passed / checks | Main result |
| --- | ---: | --- |
| `test_api.gd` | 28 / 36 | Required inventory/save APIs and save version are absent. |
| `test_craft.gd` | 92 / 155 | Full or insufficient-capacity returns lose runes; grafted combine and craft transformations otherwise match the expected recipes. |
| `test_failures.gd` | 99 / 146 | Existing safe rejections retain state; many return void instead of false and ownership API is absent. |
| `test_inventory.gd` | 136 / 227 | Output swaps lose the old tower rune when full; inventory swaps violate the explicit full-swap rejection rule. |
| `test_save.gd` | 4 / 9 | Five clean API/signature failures; dependent save scenarios cannot run yet. |
| `test_shop.gd` | 213 / 391 | Flat rune prices, void purchase/sale results and over-refund on oldest-first tower sales. |
| `test_summons.gd` | 130 / 169 | Missing summon group/owner metadata, orphaned nodes on rune changes and uncleared sale state. |
| Runner discovery | 1 / 1 | All `tests/test_*.gd` files discovered. |

## Exercised behavioral failures

1. **Full inventory can lose owned runes.** `craft_set_base` with an existing
   base and three pending donors drops the old inputs when they cannot return.
   `craft_clear` has the same loss. `craft_remove_pending` removes a nested donor
   before discovering there is no inventory slot. Snapshots and recipe
   multisets both expose these changes.
2. **Capacity boundaries are not transactional.** Clearing or replacing with
   space for only part of the return mutates state and drops the remainder.
   Replacing with exactly enough total capacity still loses one donor because
   the incoming source slot is released after returning the old inputs.
3. **Full output swap loses the previous socketed rune.** `socket_output`
   replaces the tower rune, clears output, then fails to store the old rune.
   The `water2` recipe disappears from the ownership multiset.
4. **A full inventory swap proceeds.** `socket` reuses the incoming inventory
   slot and preserves items, but the supplied contract explicitly requires a
   full-inventory swap to return false without changing state. This is reported
   as a contract/atomicity failure separately from rune loss.
5. **Rune prices remain flat.** All 13 rune types were purchased three times.
   Charges match the quoted price and each purchase adds one G1, but all 39
   next-price growth assertions fail (for example Fire stays 40 → 40).
6. **Tower refunds can exceed the original price paid.** After buying five
   towers, the oldest tower cost 4 stones but refunds 6. The price-floor check
   also fails for later original purchase prices after other towers are sold.
   Four simple one-tower buy/sell cycles do spend stones; those refund bounds
   pass. The five-tower scenario exposes the sale-order problem.
7. **Summons are orphaned by rune changes.** Volcano, golem and hive entities
   actually spawn, including hive beetles, but none carry the required
   `summons` group / `summon_owner` metadata. Replacing or clearing a rune leaves
   the spawned nodes alive after two frames plus 0.4 seconds. Independent weak
   references detect these nodes even though the required group is missing.
   Sale does free the visual summons after their tween, but `cleanup()` leaves
   `entity` non-null and the hive's `beetles` nonempty before tower destruction.
8. **Boolean return contract is incomplete.** Existing `buy_rune`, socket,
   unsocket, sale, craft movement, craft execution and output-taking paths
   generally return void/null. Assertions test their actual behavior as well
   as requiring a true boolean result. `combine`, `inv_put` and `try_build`
   already have boolean returns on the exercised paths.

## API gaps and unexercised save scenarios

`all_items()` and `inv_free_slots()` are missing. Every attempted use reports
`missing API`. Ownership checks then use an explicitly diagnostic independent
storage census, allowing existing conservation bugs to be measured. The suite
cannot pass using this fallback.

`serialize()`, `restore(Dictionary)` and `SAVE_VERSION` are absent.
`save_game()` and `load_game()` exist with zero accepted arguments, so calling
the contracted explicit-path versions is rejected by the harness before
`callv`. No unsupported save call, default player save or scene reload is
attempted.

Consequently, **JSON/disk round trips, price persistence, interrupted-wave replay,
corrupt/wrong-version/missing-file rejection are implemented but unexercised on
this baseline**. They are not counted as passing behavior. Their test script
parses and its API guards finish normally. Rerun unchanged after the author
lands these APIs to obtain runtime evidence for those scenarios.

## Verification and limitations

- `fixtures/validate_recipes.gd` independently accepted all six graft combinations
  used by the nested/multi-ability fixtures. See [fixture validation log](fixture_validation.log).
- An ordinary `godot --headless --path repo -- --seed 3 --quit-after 3` run also
  exits 0 and emits dummy-renderer allocator/RID leak diagnostics at shutdown.
  See [ordinary baseline log](baseline_console.log). The invariant runs preserve
  those diagnostics. The wrapper exempts only those exact two shutdown-message
  families from its additional engine-error gate; assertion failures remain
  failures. No display, framebuffer or visual quality was tested.
- Simulation is paused for deterministic state assertions. Summons use real
  nearby enemies and the real tower spawn paths; cleanup runs on actual process
  frames and real-time tweens. This is not a long combat/playthrough test.
- `git diff --exit-code` is clean. The only untracked clone directory is `tests/`;
  no non-test gameplay/configuration file was modified, no `.godot` cache was
  created and no commit was made. All fixtures, logs and runtime XDG directories
  remain persistently inside this assignment directory.
