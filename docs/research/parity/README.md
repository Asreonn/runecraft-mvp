# C2 parity harness

Current rerun: **ebacc10 — Rune Mechanics v2**. [Summary](RERUN_SUMMARY_ebacc10.md), [report](REPORT_ebacc10.md), [Godot old/new measurements](../mechanics_v2/MEASURE_GODOT_v2.md).

- **136/136 Python tests**, **403 monotone additions / 0 drops**, **1475/1475 Godot checks**, **16/16 native probes**.
- Original **147 cases / 110 combat**: damage equality **55/110 grid, 78/110 replay**; all metrics **53/110, 73/110**. Isolation remains **49 cases**, damage **48/49**, all metrics **43/49** per mode.
- Both models measured in Python/grid/replay: **226 configurations per engine**, widths 1/2/4/8/16/32/64 and depths 1..8. Raw metrics and per-depth propagator diagnostics: `results_ebacc10/measurement.json`.
- **C1 port bug:** five Water3 donors on Fire3 leave 3 statuses in Godot versus 6 in Python. Reproduces on 20e959d; an isolated stable-sort tie-break restores 6. No new v2 port bug isolated; no runtime fix applied.
- Model=v1 restores every historical metric in all 147 cases in all three engines. Every changed metric/raw leaf and parity transition is enumerated with classifications in `results_ebacc10/`.

Run `./run_ebacc10.sh` here. Execution uses `work_ebacc10/`, reads `../mechanics_v2/repo` at ebacc10, and runs full Godot/monotone suites in `../mechanics_v2/test_copy`. Godot runtime copies stay byte-identical; adapters add all-visible fog plumbing, sentinel-aware generation observation and measurement diagnostics. Full reproduction and limitations are in REPORT_ebacc10.md.

**20e959d is immutable:** `results_20e959d/`, `REPORT_20e959d.md`, `RERUN_SUMMARY_20e959d.md`; `baseline_20e959d_sha256.json` also guards the original `results/`, `harness/` and `validation/`. Original `run.sh` still reruns that historical clone and would overwrite historical working results; use `run_ebacc10.sh` for current work. Older versioned baselines remain preserved. No input edits, commits or pushes.

Evidence is headless combat/compiler/economy with immediate projectiles and simulated timers; rendered or full-game parity is not claimed.

<details><summary>Historical 20e959d README</summary>

# C2 parity harness

Current snapshot: **20e959d**. Read [RERUN_SUMMARY_20e959d.md](RERUN_SUMMARY_20e959d.md) and [REPORT.md](REPORT.md).

**R3 fixed:** `death-budget-2-owners` now matches in Python/grid/replay: **167.2632 damage / 16 applications / 4 rejections**. Owners retain credit: 0=44.8056, 1=32.4576, killer 9=90. A separate mixed shard + two poison owners saturation control also matches: **218.6064 / 16 / 7**.

The original **147 cases / 110 combat**, **136 Python tests**, **16 native probes**, and **49 isolation cases per engine** are unchanged. Main damage equality remains grid **55/110**, replay **78/110**; all-metric equality **53/110** and **73/110**. Isolation now has damage **48/49**, all-metric **43/49** in each Godot mode. Headless evidence only; full parity is not claimed.

Observed additional delta: `deep3`, `deep4`, `stress-24` change budget histograms (**10 grid / 9 replay cells**), creating **4 newly mismatching histogram cells** in existing divergent scenarios. Every main raw field other than root records is unchanged. Raw budget labels now register under the killer when the shared budget is created; actual damage remains credited to effect owners. Exact deltas, both engine locations, a small failing recipe, and trimmed controls are in REPORT.md and results/.

From this directory:

```sh
./run.sh
PYTHONDONTWRITEBYTECODE=1 python3 validation/death_budget_20e959d.py
XDG_DATA_HOME="$PWD/harness/userdata" XDG_CONFIG_HOME="$PWD/harness/config" XDG_CACHE_HOME="$PWD/harness/cache" godot --headless --path harness --script death_budget_20e959d.gd
PYTHONDONTWRITEBYTECODE=1 python3 validation/root_histogram_20e959d.py
XDG_DATA_HOME="$PWD/harness/userdata" XDG_CONFIG_HOME="$PWD/harness/config" XDG_CACHE_HOME="$PWD/harness/cache" godot --headless --path harness --script root_histogram_20e959d.gd
PYTHONDONTWRITEBYTECODE=1 python3 validation/verify_supplemental_20e959d.py
PYTHONDONTWRITEBYTECODE=1 python3 validation/verify_repeat.py
PYTHONDONTWRITEBYTECODE=1 python3 validation/audit_20e959d.py
```

`run.sh` keeps XDG data/config/cache inside harness/, refreshes byte-identical runtime copies, runs Python tests, native grid/replay and feature probes, then isolation/reporting. It neither fetches nor switches the clone. Exit success means invariant and targeted contract checks passed; it does not require all existing numerical-model residuals to disappear. Requirements: Godot 4.7 (tested 4.7.2), Python 3 stdlib, the supplied public clone pinned in repo/.

Repeat verification executes the full pipeline, standalone isolation, five supplemental death-budget probes and three root-histogram controls. It compares raw results/reports byte for byte, source hashes, all unchanged execution adapters, clean pinned clone and four preserved baselines. Receipts: validation/repeat-verification.json, repeat-run.log, supplemental-verification-20e959d.json and final-audit.json.

Main files:

- python_runner.py and harness/ retain unchanged execution/observation adapters. Copied gameplay/specs are in harness/scripts/ and harness/data/. results/provenance.json contains exact hashes and full commit.
- parity_report.py selects rerun_20e959d.py and audit_20e959d.py for current reporting. Previous report modules remain historical.
- results/ holds raw main results, 1242 harness checks, comparisons, classification, main/isolation metric and raw-state commit deltas, parity transitions, Python-test and engine logs.
- validation/reclassification-*.json and isolation-verification.json retain the unchanged 49-case suite (231 checks). validation/death-budget-*-20e959d.json and root-histogram-*-20e959d.json hold separate supplemental evidence without inflating historical denominators.
- validation/source-diff-20e959d.patch records the only runtime source change. validation/reporting-changes-20e959d.diff and harness-20e959d-sha256.json record the reviewable reporting/supplemental changes. No execution adapter changed since d2d3af1.

Preserved d2d3af1 baseline: **results_d2d3af1/**, **REPORT_d2d3af1.md**, RERUN_SUMMARY_d2d3af1.md and validation/harness_d2d3af1/; validation/baseline_d2d3af1_sha256.json contains 72 entries. Older 5065a12, 94a1c1a and 6c65ef4 baselines remain immutable. Archived lint is historical: no fresh lint or full-project acceptance claim is made.

Evidence covers headless combat/compiler/economy and selected native VFX field/tower callbacks, with immediate projectile stubs and simulated timers. It does not establish rendered UI, real projectile flight, whole summon lifecycle, inventory/save/load or live gameplay. Every artifact stays inside this parity directory; no game edits, commits or pushes.

</details>
