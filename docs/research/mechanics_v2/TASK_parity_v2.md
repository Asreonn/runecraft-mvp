# Task (Codex c2): parity re-run for Rune Mechanics v2 + Godot-side old/new measurement

You own `docs/research/parity/` (your harness) and may write in `docs/research/mechanics_v2/`
(except `repo/`, which is read-only input). Never edit anything under `production/tileset/`.
No commits/pushes anywhere except inside your own parity clone if your harness requires a pinned commit.

## Input
New snapshot: `docs/research/mechanics_v2/repo`, local commit **ebacc10** (on top of public 1dbdc64).
It changes (read `data/rune_mechanics_v1.json` → `coefficients.model/width_*`, `budgets.note_v2`):
1. **Depth** ×0.72 per graft level (was 0.7) on damage-class numbers.
2. **Width**: in every op list (one event / one sub-event slot), grafted ops of one effect family are ranked strongest
   first and scaled by 0.75^rank (`resolver._widen`, `rune_lib._widen`). Old `sibling_same_damage` (v1) no longer used.
3. **Generations**: a propagator of recipe depth d runs while `gen < max_generation + max(0, d-1)` (hard cap 8);
   propagation stops when the root budget is spent; later status ticks use a no-spread generation (8).
4. **Deferred sub-events**: every target of a propagator gets the carried payload before any of their nested
   sub-events run (`sim.propagate` / `combat.propagate` `_sub`).
`coefficients.model = "v1"` restores the old model in BOTH engines (for measurement).
Large world / fog files are also new in the snapshot but are outside combat parity.

## Do
1. Re-run your parity pipeline against ebacc10 (Python reference, grid, replay; your 147 cases, isolation suite,
   supplemental probes). Keep 20e959d baselines immutable; add results_ebacc10/, REPORT_ebacc10 /
   RERUN_SUMMARY_ebacc10.md. Classify every change vs 20e959d as: (a) expected from the v2 rule change (same in all
   engines), (b) documented intentional grid/continuous difference (already known), (c) a real Godot↔Python
   divergence introduced by the port (bug) — give a minimal repro and both source locations for (c).
2. Python tests: `python3 rules/python/test_mechanics.py` (expect 136/136) and
   `test_monotone_v2.py` (expect 0 drops). Godot suite: `bash tests/run.sh` in a copy (expect 1475/1475).
3. Godot-side old vs new measurement with the real combat runtime (your grid/replay adapters): the recipes of
   `rules/python/measure_v2.py` (WIDTH_CASES with n = 1,2,4,8,16,32,64 and DEPTH_CASES with
   d = 1..8), each under model v1 and v2: damage/DPS, applications, budget rejections, hops/propagator activations
   per recipe depth, statuses, Mana (raw and after caps) per hit. Report where Godot and Python agree/disagree.
4. Write `docs/research/mechanics_v2/MEASURE_GODOT_v2.md` (tables + short conclusions) and update the parity
   README/REPORT. Final message: the key numbers, (c)-class bugs if any, file paths.
