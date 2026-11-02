# C2 parity — ebacc10

Input `ebacc101e9e423501df0da45c560c9e201460b4b`; baseline 20e959d immutable. Godot 4.7.2.stable.arch_linux.ed1daf0bf; Python 3.14.7.

**136/136 Python tests; 403 monotonic additions, 0 drops above 2% (worst 0%); 1475/1475 Godot suite; 16/16 native probes.**
Evidence verification: 4832/4832 checks. Same 147 main cases / 110 combat; 49 isolation cases per engine; 5 death-budget and 3 histogram supplements. Added 226 stationary model/recipe/size controls per engine and 48 order probes per engine.

No v2-introduced port bug was isolated. **C1 is a real pre-existing port bug**, newly exposed by wide Water controls; it reproduces in the untouched 20e959d runtime. Full parity is not claimed.

| Equality /110 combat | 20e959d | ebacc10 |
|---|---:|---:|
| grid damage | 55 | 55 |
| grid all_metrics | 53 | 53 |
| replay damage | 78 | 78 |
| replay all_metrics | 73 | 73 |

Isolation: {'grid': {'cases': 49, 'damage': 48, 'all_metrics': 43}, 'replay': {'cases': 49, 'damage': 48, 'all_metrics': 43}}. All 5 death-budget supplements match every historical compared metric. Histogram controls 0/1 match; coupled fire/field control 2 retains known differences.

## Findings

C1: pre-existing unstable payload sort, one fire3 + five water3 donors, Python 6 retained statuses / Godot 3; reproduces on 20e959d, stable tie-break diagnostic restores 6. No v2-introduced port bug isolated. Both source locations and full repro are in REPORT_ebacc10.md.

Main parity transitions: 46 newly mismatching cells, 48 repaired. All are retained with source associations. Model=v1 restores every historical metric in all three engines.

Measurement: 226 configurations per engine, widths 1/2/4/8/16/32/64 and depths 1..8, both models. See ../mechanics_v2/MEASURE_GODOT_v2.md and results_ebacc10/measurement*.json.

Baseline manifests verified; original results/harness/validation preserved. No input edits, commits or pushes. Headless evidence only.
