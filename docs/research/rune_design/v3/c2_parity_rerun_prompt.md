# Task C2-parity-rerun — re-run your Godot/Python parity harness on the new commit and verify the fixes

You are a worker. Write ONLY inside `docs/research/parity/` (your own directory). Do not read, list or write
`production/tileset/`; do not touch other project files. Network is allowed for git.

1. `git -C docs/research/parity/repo fetch && git -C docs/research/parity/repo checkout origin/main`
   (new commit `94a1c1a` on https://github.com/Asreonn/runecraft-mvp). Keep the old results: copy
   `results/` to `results_6c65ef4/` and `REPORT.md` to `REPORT_6c65ef4.md` first.
2. The game changed since your first run (see the commit message and `design/DECISIONS.md`):
   `scripts/economy.gd` (mana income soft cap per Mana node, overkill excluded), `scripts/rune_store.gd`,
   `scripts/save_system.gd`, combat changes (`damage_real`, `e.sync_position()` after forced moves, field `fid`,
   snapped first trail `last_drop`, single crystal per enemy), tower summon group/meta and `rune_gen`. The Python
   reference `sim.py` was changed the same way (lethal-hit siphon, overkill-free siphon/mark, `mana_income` cap,
   single crystal). Update ONLY your harness stubs/adapters as needed (e.g. a stub `game.economy` that loads the
   real `scripts/economy.gd`, `sync_position` on your enemy adapter) — never patch game or reference logic.
3. Re-run everything. Deliver `REPORT.md` (same structure) plus a short `RERUN_SUMMARY.md`:
   - status of B1 (forced-move stale transform), B2 (first trail drop), B3 (Python lethal siphon): fixed / not fixed,
     with the exact probe numbers before → after;
   - every metric/case that changed between the two commits and why (expected from the economy rules, or new
     difference / regression);
   - any NEW bug with file:line and a minimal reproduction; prioritised.
   Verification counts as before. Finish with a short summary.
