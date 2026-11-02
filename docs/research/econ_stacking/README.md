# RuneCraft economy/stacking measurements

Read [REPORT.md](REPORT.md). The checkout is pinned to `5065a12c7e3afd63c90af3e1e395711dc87101c0`.
All scripts, generated data, logs, caches and user settings stay inside this directory.
No tracked game source/spec was modified; no push or commit was made.

## Prerequisites and bootstrap

Requires Python 3 (stdlib only), Git, and `godot` 4.7; measured with Godot 4.7.2
(`4.7.2.stable.arch_linux.ed1daf0bf`). No package installation is needed.

From the parent project:

```bash
cd /home/asreonn/uwu/Scripts/games/godot/project-TD/docs/research/econ_stacking
```

The requested clone already exists at `repo/`. To reconstruct in a fresh directory
with the same layout, clone it there and pin the commit **only in that fresh clone**:

```bash
git clone https://github.com/Asreonn/runecraft-mvp repo
git -C repo checkout --detach 5065a12c7e3afd63c90af3e1e395711dc87101c0
```

Use persistent project-local process directories before importing or invoking Godot:

```bash
mkdir -p results/logs results/xdg-data results/xdg-config results/xdg-cache results/scratch
export XDG_DATA_HOME="$PWD/results/xdg-data"
export XDG_CONFIG_HOME="$PWD/results/xdg-config"
export XDG_CACHE_HOME="$PWD/results/xdg-cache"
export TMPDIR="$PWD/results/scratch"
export PYTHONDONTWRITEBYTECODE=1
export GODOT_SILENCE_ROOT_WARNING=1
godot --headless --path "$PWD/repo" --editor --import --quit \
  --log-file "$PWD/results/logs/import.engine.log" > results/logs/import.log 2>&1
```

Import produces `.godot/` caches and untracked `.uid`/`.import` metadata inside the
clone. These are not rule edits. Do not delete original/user files to clean them.

## Complete reproduction

```bash
python3 probes/reproduce.py --jobs 3 --force
python3 probes/summarize.py
```

`--force` reruns all 108 wave cases and replaces this measurement's generated output.
Without it, existing A/B JSON files are reused. Reproduction then always reruns
micro/status/shop, caps/attribution/width, controlled density, built-in calibration,
and the Python checks. `summarize.py` rebuilds the report/tables and checks completeness,
credit sums and total mana against the raw files. The reproduction wrapper verifies
that all 341 tracked files match before/after and that `git diff HEAD` is empty;
it never changes the checkout or edits tracked source.

A full rerun took about 5 minutes with three Godot processes on this machine;
CPU scheduling affects wall time, not the fixed simulation step. Each A/B case's
exact argument array and elapsed time are in `results/logs/*.execution.json`.

## Individual probes

Run a single wave case using the recorded config (the engine uses the final
`--seed 3`; the external runner's first user argument is the config file):

```bash
godot --headless --fixed-fps 60 --path "$PWD/repo" \
  --log-file "$PWD/results/logs/A_s3_front_mana3.engine.log" \
  --script "$PWD/probes/waves.gd" -- \
  "$PWD/results/configs/A_s3_front_mana3.json" --seed 3
```

Or filter the matrix (empty filter matches all):

```bash
python3 probes/run_all.py --jobs 3 --filter B_s17 --force
```

Isolated production-handler status and shop probes:

```bash
godot --headless --fixed-fps 60 --path "$PWD/repo" \
  --log-file "$PWD/results/logs/micro.engine.log" \
  --script "$PWD/probes/micro.gd" -- --seed 3 > results/logs/micro.log 2>&1
```

Additional cap/credit/recipe-width probes:

```bash
godot --headless --fixed-fps 60 --path "$PWD/repo" \
  --log-file "$PWD/results/logs/extra.engine.log" \
  --script "$PWD/probes/extra.gd" -- --seed 3 > results/logs/extra.log 2>&1
```

Controlled density fixture, manually stepping original game and VFX at dt=.05:

```bash
godot --headless --fixed-fps 60 --path "$PWD/repo" \
  --log-file "$PWD/results/logs/density.engine.log" \
  --script "$PWD/probes/density.gd" -- --seed 3 > results/logs/density.log 2>&1
```

Original historical economy probe, including its original tower placement:

```bash
godot --headless --fixed-fps 60 --path "$PWD/repo" \
  --log-file "$PWD/results/logs/builtin_mana3.engine.log" -- \
  --econ mana3 --front --seed 3 --waves 8 > results/logs/builtin_mana3.log 2>&1
```

Reference suite, analytical independent stacking, integrity and report validation:

```bash
python3 repo/rules/python/test_mechanics.py > results/logs/python_tests.log 2>&1
python3 probes/second_opinion.py > results/logs/second_opinion.log 2>&1
python3 probes/reproduce.py --only integrity
python3 probes/summarize.py
```

## Data and definitions

- `results/A_s{3,17,42}_{front,middle,back}_{none,mana1,mana3,mana5}.json`:
  36 full game runs; actual cells, compiled recipes, eight per-wave records and final totals.
- `results/B_s{seed}_{mana3,two_donors,nested_chain,fire_trail,volcano,hive}_n{1,2,4,6}.json`:
  72 full game runs. `income_by_tower` and `income_by_source` are cumulative, not
  the HUD's rolling windows. Every wave also has per-tower income.
- `summary.json`: seed-level A/B numbers, per-wave records and A's matched-none percentages.
- `micro.json`: 126 status runs, exact applications/snapshots/tick events,
  reversed/simultaneous controls, cold thresholds, credit repros, shop measurements,
  unknown-ability errors and assertion failures (empty).
- `status_summary.json`: compact D comparison, retained strength/duration/owner,
  plus the analytical independent-stacking result. Every pair also has A/B singles in `micro.json`.
- `density.json`: 96 controlled enemy-density inputs, E=1/4/16/64,
  N=1/2/4/6, six recipes, 20 simulated seconds; actual per-tower credit and four
  5-second windows. Fixture HP/speed are specified here and are not game-rule changes.
- `extra.json`: cap reset/sharing checks; 1/2/4/6/16/32/64 donor-width results;
  poison/freeze ownership bugs with Mana grafts.
- `second_opinion.json`: Python comparisons and independent-stack analytics.
  Python has a fixed .1 reference armor; comparable damage is normalized to the
  zero-armor Godot fixture. Shred is intentionally not claimed as numerical parity.
- `builtin_calibration.json`: original probe output, rounded to one decimal by the game.
- `source_integrity.json`: pinned commit, SHA-256 for 341 tracked files, clean tracked diff,
  and generated untracked metadata status.
- `run_audit.json`: completeness, source/tower credit sums and diagnostic classification.
- `artifact_manifest.json`: SHA-256 of saved probes, reports, raw JSON and logs.
- `logs/`: stdout/stderr and explicit Godot engine logs; `configs/`: every wave input.
  `combat_reference.gd` and `game_reference.gd` are source snapshots fetched from
  the pinned commit while the clone downloaded; they are not used by any probe.

`rune_mana` excludes passive/kill income and G5 **stone** crystals. `total_mana`
includes regeneration, kill payments and early calls. No mana is spent during waves.
All damage comparisons use `damage_real` (HP removed), with nominal overkill retained
separately. Raw values have full engine precision; report tables are rounded means.

## Diagnostics and limitations

The wrapper requires completion markers and JSON output and rejects script/parse
errors even if Godot exits 0. It retains and classifies two production diagnostic
families: freed target lambda captures from `vfx.gd:510`, and headless dummy-renderer
shutdown allocator/RID errors. They are visible in the logs and report; measurements
are not claimed to be error-free display runs. New error families fail the wrapper.

The requested `burning_ground`, `lava_shot`, and `heat` do not exist in this commit;
`fire_trail`, `lava_blob`, and the additional `lit` status are clearly labeled
alternatives/extras, not silently substituted implementations. Report limits distinguish
real eight-wave results, controlled input fixtures, analytical hypotheses and source-only
observations. No long-horizon economic ROI or real graphical rendering was measured.
