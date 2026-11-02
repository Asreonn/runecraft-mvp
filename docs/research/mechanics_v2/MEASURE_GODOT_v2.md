# Rune Mechanics v2 — Godot old/new measurement

Input ebacc10. Same WIDTH_CASES / DEPTH_CASES and 14 s, dt=.05 scenarios as measure_v2.py, with d=7 added to cover 1..8. 226 model/recipe/size combinations; native Godot grid and Python-root replay, plus observed Python reference. Python values are independently checked against measure_v2.run. No runtime balance edits.

## Conclusions

C1: wide Water donor payloads expose an older Godot unstable-sort bug: a single hit with five Water3 donors retains 3 statuses vs Python 6. Both v1/v2 and the old 20e959d runtime reproduce it. See ../parity/REPORT_ebacc10.md for exact source sites and diagnostic stable-sort control. No v2-introduced bug was isolated.

Field-producing Fire roots keep grid/continuous trail and field differences even under root replay. D-damage matches damage in all 16 model/depth combinations per Godot mode. D-contagion damage matches 16/16 in replay; native grid differs due to host selection/exposure. Other depth branches can encounter the 16-application budget before reaching the leaf; extra authored depth does not guarantee leaf activation or Mana.

W-damage at n=64: Godot grid DPS v1 44.1643 → v2 25.2257; replay 43.9714 → 25.0329. Width now approaches a geometric family total (factor below 4 of its strongest graft), rather than retaining the old sibling floor. W-mana n=64 raw siphon income across the window falls 18779.04 → 634.5216 in both Godot modes. These are measured runtime values, not compiler estimates.

## Definitions

`damage` is nominal damage, including overkill; DPS = damage / actual elapsed seconds. `mana` includes kill rewards, siphon and marks, excludes starting mana/regen. `mana_rune_raw` and `mana_rune_after_caps` include both siphon and marks, excluding kill rewards; their per-hit columns give the full rune income comparison. `mana_mark_raw` isolates marks. The legacy `mana_raw` follows measure_v2: raw siphon only; `mana_siphon` is that same channel after per-node caps. Marks and kill rewards are reported separately. Per-hit denominator is actual root host_attacks (one root event, not target applications); per-reference-attack columns reproduce upstream round(14/attack_period), which does not include a three-tower multiplier. Zero-hit cases divide by 1. The raw JSON also includes mana_raw_all from Godot economy for auditing.

`prop_*` dictionaries use authored recipe depth as keys. prop_targets counts generated target contexts, exactly like Python nxt(); one AreaImpact context can serve multiple recipients. Blocked counters are observations of native run_event gate decisions; generation-8 later-tick sentinel is excluded from max_gen. statuses count applications, not retained instances; retained status differences for C1 are in stationary controls.

## Agreement with Python

| Recipe | Grid damage equal / configs | Replay damage equal / configs | Grid all prop diagnostics equal | Replay all prop diagnostics equal |
|---|---:|---:|---:|---:|
| W-damage | 0/14 | 0/14 | 14/14 | 14/14 |
| W-mana | 0/14 | 0/14 | 14/14 | 14/14 |
| W-dot | 0/14 | 0/14 | 14/14 | 14/14 |
| W-chain | 0/14 | 0/14 | 14/14 | 14/14 |
| W-slow | 0/14 | 0/14 | 14/14 | 14/14 |
| W-burntick | 0/14 | 0/14 | 14/14 | 14/14 |
| W-push | 0/14 | 0/14 | 14/14 | 14/14 |
| D-damage | 16/16 | 16/16 | 16/16 | 16/16 |
| D-chain | 0/16 | 0/16 | 16/16 | 14/16 |
| D-pierce | 15/16 | 15/16 | 15/16 | 15/16 |
| D-fragments | 2/16 | 4/16 | 14/16 | 15/16 |
| D-burnchain | 0/16 | 0/16 | 16/16 | 16/16 |
| D-contagion | 0/16 | 16/16 | 16/16 | 16/16 |
| D-shards | 0/16 | 0/16 | 16/16 | 16/16 |
| D-mana | 0/16 | 0/16 | 16/16 | 16/16 |

Every differing metric, including statuses and Mana, is listed in ../parity/results_ebacc10/measurement-mismatches.json. Dictionary comparisons treat missing keys as zero; numeric tolerance matches parity. Compiler outputs match for all 226 configurations in each Godot mode.

## Metric agreement across all 226 configurations

| Metric | Grid equals Python | Replay equals Python |
|---|---:|---:|
| mana_rune_raw | 203/226 | 203/226 |
| mana_rune_after_caps | 203/226 | 203/226 |
| mana_mark_raw | 203/226 | 203/226 |
| mana_rune_raw_per_hit | 203/226 | 203/226 |
| mana_rune_after_caps_per_hit | 203/226 | 203/226 |
| damage | 33/226 | 51/226 |
| dps | 33/226 | 51/226 |
| applications | 47/226 | 62/226 |
| rejected_events | 226/226 | 226/226 |
| hops | 208/226 | 207/226 |
| max_gen | 222/226 | 222/226 |
| statuses | 206/226 | 207/226 |
| frozen | 210/226 | 211/226 |
| shards | 218/226 | 218/226 |
| contagion | 226/226 | 226/226 |
| mana | 203/226 | 203/226 |
| mana_siphon | 210/226 | 210/226 |
| mana_mark | 203/226 | 203/226 |
| mana_raw | 226/226 | 226/226 |
| mana_raw_per_hit | 226/226 | 226/226 |
| mana_after_caps_per_hit | 210/226 | 210/226 |
| prop_run | 223/226 | 222/226 |
| prop_targets | 223/226 | 222/226 |
| prop_blocked_gen | 226/226 | 226/226 |
| prop_blocked_budget | 226/226 | 226/226 |
| host_attacks | 226/226 | 226/226 |
| seconds | 226/226 | 226/226 |
| mana_raw_per_reference_attack | 226/226 | 226/226 |
| mana_after_caps_per_reference_attack | 210/226 | 210/226 |

## W-damage

Recipe at n=2: `fire3{fire_hit:[fire1,fire1]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 208.8 | 234 | 252.9 | 278.1 | 328.5 | 429.3 | 630.9 |
| damage | Python/v2 | 210.24 | 249.12 | 300.15 | 345.000586 | 363.681715 | 365.73917 | 365.759998 |
| damage | grid/v1 | 196.2 | 221.4 | 240.3 | 265.5 | 315.9 | 416.7 | 618.3 |
| damage | grid/v2 | 197.64 | 236.52 | 287.55 | 332.400586 | 351.081715 | 353.13917 | 353.159998 |
| damage | replay/v1 | 193.5 | 218.7 | 237.6 | 262.8 | 313.2 | 414 | 615.6 |
| damage | replay/v2 | 194.94 | 233.82 | 284.85 | 329.700586 | 348.381715 | 350.43917 | 350.459998 |
| dps | Python/v1 | 14.914286 | 16.714286 | 18.064286 | 19.864286 | 23.464286 | 30.664286 | 45.064286 |
| dps | Python/v2 | 15.017143 | 17.794286 | 21.439286 | 24.642899 | 25.977265 | 26.124226 | 26.125714 |
| dps | grid/v1 | 14.014286 | 15.814286 | 17.164286 | 18.964286 | 22.564286 | 29.764286 | 44.164286 |
| dps | grid/v2 | 14.117143 | 16.894286 | 20.539286 | 23.742899 | 25.077265 | 25.224226 | 25.225714 |
| dps | replay/v1 | 13.821429 | 15.621429 | 16.971429 | 18.771429 | 22.371429 | 29.571429 | 43.971429 |
| dps | replay/v2 | 13.924286 | 16.701429 | 20.346429 | 23.550042 | 24.884408 | 25.031369 | 25.032857 |
| applications | Python/v1 | 60 | 60 | 60 | 60 | 60 | 60 | 60 |
| applications | Python/v2 | 60 | 60 | 60 | 60 | 60 | 60 | 60 |
| applications | grid/v1 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | grid/v2 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | replay/v1 | 43 | 43 | 43 | 43 | 43 | 43 | 43 |
| applications | replay/v2 | 43 | 43 | 43 | 43 | 43 | 43 | 43 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | Python/v2 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | grid/v1 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | grid/v2 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | replay/v1 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | replay/v2 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## W-mana

Recipe at n=2: `fire3{fire_hit:[mana3,mana3]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 93.87 | 194.355 | 405.79875 | 893.73375 | 2187.12375 | 6043.98375 | 18838.02375 |
| mana_rune_raw | Python/v2 | 97.4592 | 193.6872 | 367.779234 | 565.584608 | 660.337297 | 671.217398 | 671.327989 |
| mana_rune_raw | grid/v1 | 92.106 | 192.591 | 404.03475 | 891.96975 | 2185.35975 | 6042.21975 | 18836.25975 |
| mana_rune_raw | grid/v2 | 95.6448 | 191.8728 | 365.964834 | 563.770208 | 658.522897 | 669.402998 | 669.513589 |
| mana_rune_raw | replay/v1 | 91.728 | 192.213 | 403.65675 | 891.59175 | 2184.98175 | 6041.84175 | 18835.88175 |
| mana_rune_raw | replay/v2 | 95.256 | 191.484 | 365.576034 | 563.381408 | 658.134097 | 669.014198 | 669.124789 |
| mana_rune_after_caps | Python/v1 | 62.208 | 123.32925 | 248.190187 | 514.173937 | 1125.521438 | 2665.736438 | 7016.246438 |
| mana_rune_after_caps | Python/v2 | 63.1836 | 123.2406 | 238.763609 | 383.873048 | 455.299453 | 463.498553 | 463.582004 |
| mana_rune_after_caps | grid/v1 | 61.389 | 122.51025 | 247.371187 | 513.354937 | 1124.702437 | 2664.917438 | 7015.427438 |
| mana_rune_after_caps | grid/v2 | 62.3412 | 122.3982 | 237.921209 | 398.153274 | 454.457053 | 481.420202 | 486.504644 |
| mana_rune_after_caps | replay/v1 | 61.011 | 122.13225 | 246.993188 | 512.976937 | 1124.324437 | 2664.539438 | 7015.049438 |
| mana_rune_after_caps | replay/v2 | 61.9524 | 122.0094 | 237.532409 | 397.764474 | 454.068253 | 481.031402 | 486.115844 |
| mana_mark_raw | Python/v1 | 22.05 | 24.255 | 25.90875 | 28.11375 | 32.52375 | 41.34375 | 58.98375 |
| mana_mark_raw | Python/v2 | 22.8096 | 26.3088 | 30.9015 | 34.938053 | 36.619354 | 36.804525 | 36.8064 |
| mana_mark_raw | grid/v1 | 20.286 | 22.491 | 24.14475 | 26.34975 | 30.75975 | 39.57975 | 57.21975 |
| mana_mark_raw | grid/v2 | 20.9952 | 24.4944 | 29.0871 | 33.123653 | 34.804954 | 34.990125 | 34.992 |
| mana_mark_raw | replay/v1 | 19.908 | 22.113 | 23.76675 | 25.97175 | 30.38175 | 39.20175 | 56.84175 |
| mana_mark_raw | replay/v2 | 20.6064 | 24.1056 | 28.6983 | 32.734853 | 34.416154 | 34.601325 | 34.6032 |
| mana_rune_raw_per_hit | Python/v1 | 11.73375 | 24.294375 | 50.724844 | 111.716719 | 273.390469 | 755.497969 | 2354.752969 |
| mana_rune_raw_per_hit | Python/v2 | 12.1824 | 24.2109 | 45.972404 | 70.698076 | 82.542162 | 83.902175 | 83.915999 |
| mana_rune_raw_per_hit | grid/v1 | 11.51325 | 24.073875 | 50.504344 | 111.496219 | 273.169969 | 755.277469 | 2354.532469 |
| mana_rune_raw_per_hit | grid/v2 | 11.9556 | 23.9841 | 45.745604 | 70.471276 | 82.315362 | 83.675375 | 83.689199 |
| mana_rune_raw_per_hit | replay/v1 | 11.466 | 24.026625 | 50.457094 | 111.448969 | 273.122719 | 755.230219 | 2354.485219 |
| mana_rune_raw_per_hit | replay/v2 | 11.907 | 23.9355 | 45.697004 | 70.422676 | 82.266762 | 83.626775 | 83.640599 |
| mana_rune_after_caps_per_hit | Python/v1 | 7.776 | 15.416156 | 31.023773 | 64.271742 | 140.69018 | 333.217055 | 877.030805 |
| mana_rune_after_caps_per_hit | Python/v2 | 7.89795 | 15.405075 | 29.845451 | 47.984131 | 56.912432 | 57.937319 | 57.947751 |
| mana_rune_after_caps_per_hit | grid/v1 | 7.673625 | 15.313781 | 30.921398 | 64.169367 | 140.587805 | 333.11468 | 876.92843 |
| mana_rune_after_caps_per_hit | grid/v2 | 7.79265 | 15.299775 | 29.740151 | 49.769159 | 56.807132 | 60.177525 | 60.81308 |
| mana_rune_after_caps_per_hit | replay/v1 | 7.626375 | 15.266531 | 30.874148 | 64.122117 | 140.540555 | 333.06743 | 876.88118 |
| mana_rune_after_caps_per_hit | replay/v2 | 7.74405 | 15.251175 | 29.691551 | 49.720559 | 56.758532 | 60.128925 | 60.76448 |
| damage | Python/v1 | 208.8 | 234 | 252.9 | 278.1 | 328.5 | 429.3 | 630.9 |
| damage | Python/v2 | 210.24 | 249.12 | 300.15 | 345.000586 | 363.681715 | 365.73917 | 365.759998 |
| damage | grid/v1 | 196.2 | 221.4 | 240.3 | 265.5 | 315.9 | 416.7 | 618.3 |
| damage | grid/v2 | 197.64 | 236.52 | 287.55 | 332.400586 | 351.081715 | 353.13917 | 353.159998 |
| damage | replay/v1 | 193.5 | 218.7 | 237.6 | 262.8 | 313.2 | 414 | 615.6 |
| damage | replay/v2 | 194.94 | 233.82 | 284.85 | 329.700586 | 348.381715 | 350.43917 | 350.459998 |
| dps | Python/v1 | 14.914286 | 16.714286 | 18.064286 | 19.864286 | 23.464286 | 30.664286 | 45.064286 |
| dps | Python/v2 | 15.017143 | 17.794286 | 21.439286 | 24.642899 | 25.977265 | 26.124226 | 26.125714 |
| dps | grid/v1 | 14.014286 | 15.814286 | 17.164286 | 18.964286 | 22.564286 | 29.764286 | 44.164286 |
| dps | grid/v2 | 14.117143 | 16.894286 | 20.539286 | 23.742899 | 25.077265 | 25.224226 | 25.225714 |
| dps | replay/v1 | 13.821429 | 15.621429 | 16.971429 | 18.771429 | 22.371429 | 29.571429 | 43.971429 |
| dps | replay/v2 | 13.924286 | 16.701429 | 20.346429 | 23.550042 | 24.884408 | 25.031369 | 25.032857 |
| applications | Python/v1 | 60 | 60 | 60 | 60 | 60 | 60 | 60 |
| applications | Python/v2 | 60 | 60 | 60 | 60 | 60 | 60 | 60 |
| applications | grid/v1 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | grid/v2 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | replay/v1 | 43 | 43 | 43 | 43 | 43 | 43 | 43 |
| applications | replay/v2 | 43 | 43 | 43 | 43 | 43 | 43 | 43 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | burn:8, mana_mark:8 | burn:8, mana_mark:16 | burn:8, mana_mark:32 | burn:8, mana_mark:64 | burn:8, mana_mark:128 | burn:8, mana_mark:256 | burn:8, mana_mark:512 |
| statuses | Python/v2 | burn:8, mana_mark:8 | burn:8, mana_mark:16 | burn:8, mana_mark:32 | burn:8, mana_mark:64 | burn:8, mana_mark:128 | burn:8, mana_mark:256 | burn:8, mana_mark:512 |
| statuses | grid/v1 | burn:8, mana_mark:8 | burn:8, mana_mark:16 | burn:8, mana_mark:32 | burn:8, mana_mark:64 | burn:8, mana_mark:128 | burn:8, mana_mark:256 | burn:8, mana_mark:512 |
| statuses | grid/v2 | burn:8, mana_mark:8 | burn:8, mana_mark:16 | burn:8, mana_mark:32 | burn:8, mana_mark:64 | burn:8, mana_mark:128 | burn:8, mana_mark:256 | burn:8, mana_mark:512 |
| statuses | replay/v1 | burn:8, mana_mark:8 | burn:8, mana_mark:16 | burn:8, mana_mark:32 | burn:8, mana_mark:64 | burn:8, mana_mark:128 | burn:8, mana_mark:256 | burn:8, mana_mark:512 |
| statuses | replay/v2 | burn:8, mana_mark:8 | burn:8, mana_mark:16 | burn:8, mana_mark:32 | burn:8, mana_mark:64 | burn:8, mana_mark:128 | burn:8, mana_mark:256 | burn:8, mana_mark:512 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 62.208 | 123.32925 | 248.190187 | 514.173937 | 1125.521437 | 2665.736438 | 7016.246438 |
| mana | Python/v2 | 63.1836 | 123.2406 | 238.763609 | 383.873048 | 455.299453 | 463.498553 | 463.582004 |
| mana | grid/v1 | 61.389 | 122.51025 | 247.371187 | 513.354937 | 1124.702438 | 2664.917437 | 7015.427438 |
| mana | grid/v2 | 62.3412 | 122.3982 | 237.921209 | 398.153274 | 454.457053 | 481.420202 | 486.504644 |
| mana | replay/v1 | 61.011 | 122.13225 | 246.993188 | 512.976937 | 1124.324437 | 2664.539438 | 7015.049438 |
| mana | replay/v2 | 61.9524 | 122.0094 | 237.532409 | 397.764474 | 454.068253 | 481.031402 | 486.115844 |
| mana_siphon | Python/v1 | 42.8985 | 101.81475 | 225.021937 | 488.800687 | 1095.738188 | 2629.026 | 6975.126 |
| mana_siphon | Python/v2 | 43.1928 | 99.7506 | 210.680909 | 351.753795 | 421.498899 | 429.512828 | 429.594404 |
| mana_siphon | grid/v1 | 42.804 | 101.72025 | 224.927437 | 488.706187 | 1095.643687 | 2629.3095 | 6975.4095 |
| mana_siphon | grid/v2 | 43.0956 | 99.6534 | 210.583709 | 365.807221 | 421.401699 | 447.207677 | 451.561604 |
| mana_siphon | replay/v1 | 43.56 | 102.47625 | 225.683437 | 489.462187 | 1096.399688 | 2629.3095 | 6975.4095 |
| mana_siphon | replay/v2 | 43.8732 | 100.431 | 211.361309 | 366.584821 | 422.179299 | 447.985277 | 451.561604 |
| mana_mark | Python/v1 | 19.3095 | 21.5145 | 23.16825 | 25.37325 | 29.78325 | 36.710438 | 41.120438 |
| mana_mark | Python/v2 | 19.9908 | 23.49 | 28.0827 | 32.119253 | 33.800554 | 33.985725 | 33.9876 |
| mana_mark | grid/v1 | 18.585 | 20.79 | 22.44375 | 24.64875 | 29.05875 | 35.607938 | 40.017938 |
| mana_mark | grid/v2 | 19.2456 | 22.7448 | 27.3375 | 32.346053 | 33.055354 | 34.212525 | 34.943039 |
| mana_mark | replay/v1 | 17.451 | 19.656 | 21.30975 | 23.51475 | 27.92475 | 35.229938 | 39.639938 |
| mana_mark | replay/v2 | 18.0792 | 21.5784 | 26.1711 | 31.179653 | 31.888954 | 33.046125 | 34.554239 |
| mana_raw | Python/v1 | 71.82 | 170.1 | 379.89 | 865.62 | 2154.6 | 6002.64 | 18779.04 |
| mana_raw | Python/v2 | 74.6496 | 167.3784 | 336.877734 | 530.646555 | 623.717942 | 634.412873 | 634.521589 |
| mana_raw | grid/v1 | 71.82 | 170.1 | 379.89 | 865.62 | 2154.6 | 6002.64 | 18779.04 |
| mana_raw | grid/v2 | 74.6496 | 167.3784 | 336.877734 | 530.646555 | 623.717942 | 634.412873 | 634.521589 |
| mana_raw | replay/v1 | 71.82 | 170.1 | 379.89 | 865.62 | 2154.6 | 6002.64 | 18779.04 |
| mana_raw | replay/v2 | 74.6496 | 167.3784 | 336.877734 | 530.646555 | 623.717942 | 634.412873 | 634.521589 |
| mana_raw_per_hit | Python/v1 | 8.9775 | 21.2625 | 47.48625 | 108.2025 | 269.325 | 750.33 | 2347.38 |
| mana_raw_per_hit | Python/v2 | 9.3312 | 20.9223 | 42.109717 | 66.330819 | 77.964743 | 79.301609 | 79.315199 |
| mana_raw_per_hit | grid/v1 | 8.9775 | 21.2625 | 47.48625 | 108.2025 | 269.325 | 750.33 | 2347.38 |
| mana_raw_per_hit | grid/v2 | 9.3312 | 20.9223 | 42.109717 | 66.330819 | 77.964743 | 79.301609 | 79.315199 |
| mana_raw_per_hit | replay/v1 | 8.9775 | 21.2625 | 47.48625 | 108.2025 | 269.325 | 750.33 | 2347.38 |
| mana_raw_per_hit | replay/v2 | 9.3312 | 20.9223 | 42.109717 | 66.330819 | 77.964743 | 79.301609 | 79.315199 |
| mana_after_caps_per_hit | Python/v1 | 5.362312 | 12.726844 | 28.127742 | 61.100086 | 136.967273 | 328.62825 | 871.89075 |
| mana_after_caps_per_hit | Python/v2 | 5.3991 | 12.468825 | 26.335114 | 43.969224 | 52.687362 | 53.689104 | 53.699301 |
| mana_after_caps_per_hit | grid/v1 | 5.3505 | 12.715031 | 28.11593 | 61.088273 | 136.955461 | 328.663688 | 871.926188 |
| mana_after_caps_per_hit | grid/v2 | 5.38695 | 12.456675 | 26.322964 | 45.725903 | 52.675212 | 55.90096 | 56.445201 |
| mana_after_caps_per_hit | replay/v1 | 5.445 | 12.809531 | 28.21043 | 61.182773 | 137.049961 | 328.663688 | 871.926188 |
| mana_after_caps_per_hit | replay/v2 | 5.48415 | 12.553875 | 26.420164 | 45.823103 | 52.772412 | 55.99816 | 56.445201 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 7.98 | 18.9 | 42.21 | 96.18 | 239.4 | 666.96 | 2086.56 |
| mana_raw_per_reference_attack | Python/v2 | 8.2944 | 18.5976 | 37.430859 | 58.960728 | 69.301994 | 70.490319 | 70.502399 |
| mana_raw_per_reference_attack | grid/v1 | 7.98 | 18.9 | 42.21 | 96.18 | 239.4 | 666.96 | 2086.56 |
| mana_raw_per_reference_attack | grid/v2 | 8.2944 | 18.5976 | 37.430859 | 58.960728 | 69.301994 | 70.490319 | 70.502399 |
| mana_raw_per_reference_attack | replay/v1 | 7.98 | 18.9 | 42.21 | 96.18 | 239.4 | 666.96 | 2086.56 |
| mana_raw_per_reference_attack | replay/v2 | 8.2944 | 18.5976 | 37.430859 | 58.960728 | 69.301994 | 70.490319 | 70.502399 |
| mana_after_caps_per_reference_attack | Python/v1 | 4.7665 | 11.31275 | 25.002437 | 54.311187 | 121.748688 | 292.114 | 775.014 |
| mana_after_caps_per_reference_attack | Python/v2 | 4.7992 | 11.0834 | 23.40899 | 39.083755 | 46.833211 | 47.723648 | 47.732712 |
| mana_after_caps_per_reference_attack | grid/v1 | 4.756 | 11.30225 | 24.991937 | 54.300687 | 121.738187 | 292.1455 | 775.0455 |
| mana_after_caps_per_reference_attack | grid/v2 | 4.7884 | 11.0726 | 23.39819 | 40.645247 | 46.822411 | 49.689742 | 50.173512 |
| mana_after_caps_per_reference_attack | replay/v1 | 4.84 | 11.38625 | 25.075937 | 54.384687 | 121.822187 | 292.1455 | 775.0455 |
| mana_after_caps_per_reference_attack | replay/v2 | 4.8748 | 11.159 | 23.48459 | 40.731647 | 46.908811 | 49.776142 | 50.173512 |

## W-dot

Recipe at n=2: `fire3{fire_hit:[poison3,poison3]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 259.83 | 361.26 | 564.12 | 969.84 | 1781.28 | 3404.16 | 6649.92 |
| damage | Python/v2 | 262.728 | 340.974 | 443.671875 | 533.933679 | 571.529451 | 575.67008 | 575.711996 |
| damage | grid/v1 | 256.05 | 366.3 | 586.8 | 1027.8 | 1909.8 | 3673.8 | 7201.8 |
| damage | grid/v2 | 259.2 | 344.25 | 455.878125 | 553.988782 | 594.853751 | 599.354435 | 599.399995 |
| damage | replay/v1 | 244.53 | 345.96 | 548.82 | 954.54 | 1765.98 | 3388.86 | 6634.62 |
| damage | replay/v2 | 247.428 | 325.674 | 428.371875 | 518.633679 | 556.229451 | 560.37008 | 560.411996 |
| dps | Python/v1 | 18.559286 | 25.804286 | 40.294286 | 69.274286 | 127.234286 | 243.154286 | 474.994286 |
| dps | Python/v2 | 18.766286 | 24.355286 | 31.690848 | 38.13812 | 40.823532 | 41.119291 | 41.122285 |
| dps | grid/v1 | 18.289286 | 26.164286 | 41.914286 | 73.414286 | 136.414286 | 262.414286 | 514.414286 |
| dps | grid/v2 | 18.514286 | 24.589286 | 32.562723 | 39.570627 | 42.489554 | 42.811031 | 42.814285 |
| dps | replay/v1 | 17.466429 | 24.711429 | 39.201429 | 68.181429 | 126.141429 | 242.061429 | 473.901429 |
| dps | replay/v2 | 17.673429 | 23.262429 | 30.597991 | 37.045263 | 39.730675 | 40.026434 | 40.029428 |
| applications | Python/v1 | 75 | 90 | 120 | 180 | 300 | 540 | 1020 |
| applications | Python/v2 | 75 | 90 | 120 | 180 | 300 | 540 | 1020 |
| applications | grid/v1 | 61 | 78 | 112 | 180 | 316 | 588 | 1132 |
| applications | grid/v2 | 61 | 78 | 112 | 180 | 316 | 588 | 1132 |
| applications | replay/v1 | 58 | 73 | 103 | 163 | 283 | 523 | 1003 |
| applications | replay/v2 | 58 | 73 | 103 | 163 | 283 | 523 | 1003 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | burn:8, poison:8 | burn:8, poison:16 | burn:8, poison:32 | burn:8, poison:64 | burn:8, poison:128 | burn:8, poison:256 | burn:8, poison:512 |
| statuses | Python/v2 | burn:8, poison:8 | burn:8, poison:16 | burn:8, poison:32 | burn:8, poison:64 | burn:8, poison:128 | burn:8, poison:256 | burn:8, poison:512 |
| statuses | grid/v1 | burn:8, poison:8 | burn:8, poison:16 | burn:8, poison:32 | burn:8, poison:64 | burn:8, poison:128 | burn:8, poison:256 | burn:8, poison:512 |
| statuses | grid/v2 | burn:8, poison:8 | burn:8, poison:16 | burn:8, poison:32 | burn:8, poison:64 | burn:8, poison:128 | burn:8, poison:256 | burn:8, poison:512 |
| statuses | replay/v1 | burn:8, poison:8 | burn:8, poison:16 | burn:8, poison:32 | burn:8, poison:64 | burn:8, poison:128 | burn:8, poison:256 | burn:8, poison:512 |
| statuses | replay/v2 | burn:8, poison:8 | burn:8, poison:16 | burn:8, poison:32 | burn:8, poison:64 | burn:8, poison:128 | burn:8, poison:256 | burn:8, poison:512 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## W-chain

Recipe at n=2: `fire3{fire_hit:[electric3,electric3]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 409.16502 | 558.2961 | 841.74129 | 933.67341 | 1117.53765 | 1485.26613 | 2220.72309 |
| damage | Python/v2 | 415.014198 | 564.596172 | 804.693905 | 927.144733 | 837.105983 | 821.239568 | 821.284908 |
| damage | grid/v1 | 373.16502 | 522.2961 | 805.74129 | 897.67341 | 1081.53765 | 1449.26613 | 2184.72309 |
| damage | grid/v2 | 379.014198 | 528.596172 | 768.693905 | 891.144733 | 801.105983 | 785.239568 | 785.284908 |
| damage | replay/v1 | 369.56502 | 518.6961 | 802.14129 | 894.07341 | 1077.93765 | 1445.66613 | 2181.12309 |
| damage | replay/v2 | 375.414198 | 524.996172 | 765.093905 | 887.544733 | 797.505983 | 781.639568 | 781.684908 |
| dps | Python/v1 | 29.226073 | 39.878293 | 60.124378 | 66.690958 | 79.824118 | 106.090438 | 158.623078 |
| dps | Python/v2 | 29.643871 | 40.328298 | 57.478136 | 66.224624 | 59.793285 | 58.659969 | 58.663208 |
| dps | grid/v1 | 26.654644 | 37.306864 | 57.552949 | 64.119529 | 77.252689 | 103.519009 | 156.051649 |
| dps | grid/v2 | 27.072443 | 37.756869 | 54.906707 | 63.653195 | 57.221856 | 56.088541 | 56.091779 |
| dps | replay/v1 | 26.397501 | 37.049721 | 57.295806 | 63.862386 | 76.995546 | 103.261866 | 155.794506 |
| dps | replay/v2 | 26.8153 | 37.499727 | 54.649565 | 63.396052 | 56.964713 | 55.831398 | 55.834636 |
| applications | Python/v1 | 172 | 204 | 260 | 260 | 260 | 260 | 260 |
| applications | Python/v2 | 172 | 204 | 260 | 260 | 260 | 260 | 260 |
| applications | grid/v1 | 124 | 156 | 212 | 212 | 212 | 212 | 212 |
| applications | grid/v2 | 124 | 156 | 212 | 212 | 212 | 212 | 212 |
| applications | replay/v1 | 122 | 154 | 210 | 210 | 210 | 210 | 210 |
| applications | replay/v2 | 122 | 154 | 210 | 210 | 210 | 210 | 210 |
| rejected_events | Python/v1 | 0 | 0 | 8 | 136 | 392 | 904 | 1928 |
| rejected_events | Python/v2 | 0 | 0 | 8 | 8 | 8 | 8 | 8 |
| rejected_events | grid/v1 | 0 | 0 | 8 | 136 | 392 | 904 | 1928 |
| rejected_events | grid/v2 | 0 | 0 | 8 | 8 | 8 | 8 | 8 |
| rejected_events | replay/v1 | 0 | 0 | 8 | 136 | 392 | 904 | 1928 |
| rejected_events | replay/v2 | 0 | 0 | 8 | 8 | 8 | 8 | 8 |
| hops | Python/v1 | 16 | 32 | 64 | 128 | 256 | 512 | 1024 |
| hops | Python/v2 | 16 | 32 | 64 | 64 | 64 | 64 | 64 |
| hops | grid/v1 | 16 | 32 | 64 | 128 | 256 | 512 | 1024 |
| hops | grid/v2 | 16 | 32 | 64 | 64 | 64 | 64 | 64 |
| hops | replay/v1 | 16 | 32 | 64 | 128 | 256 | 512 | 1024 |
| hops | replay/v2 | 16 | 32 | 64 | 64 | 64 | 64 | 64 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| statuses | Python/v1 | burn:24 | burn:40 | burn:72 | burn:72 | burn:72 | burn:72 | burn:72 |
| statuses | Python/v2 | burn:24 | burn:40 | burn:72 | burn:72 | burn:72 | burn:72 | burn:72 |
| statuses | grid/v1 | burn:24 | burn:40 | burn:72 | burn:72 | burn:72 | burn:72 | burn:72 |
| statuses | grid/v2 | burn:24 | burn:40 | burn:72 | burn:72 | burn:72 | burn:72 | burn:72 |
| statuses | replay/v1 | burn:24 | burn:40 | burn:72 | burn:72 | burn:72 | burn:72 | burn:72 |
| statuses | replay/v2 | burn:24 | burn:40 | burn:72 | burn:72 | burn:72 | burn:72 | burn:72 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 1:8 | 1:16 | 1:32 | 1:64 | 1:128 | 1:256 | 1:512 |
| prop_run | Python/v2 | 1:8 | 1:16 | 1:32 | 1:32 | 1:32 | 1:32 | 1:32 |
| prop_run | grid/v1 | 1:8 | 1:16 | 1:32 | 1:64 | 1:128 | 1:256 | 1:512 |
| prop_run | grid/v2 | 1:8 | 1:16 | 1:32 | 1:32 | 1:32 | 1:32 | 1:32 |
| prop_run | replay/v1 | 1:8 | 1:16 | 1:32 | 1:64 | 1:128 | 1:256 | 1:512 |
| prop_run | replay/v2 | 1:8 | 1:16 | 1:32 | 1:32 | 1:32 | 1:32 | 1:32 |
| prop_targets | Python/v1 | 1:16 | 1:32 | 1:64 | 1:128 | 1:256 | 1:512 | 1:1024 |
| prop_targets | Python/v2 | 1:16 | 1:32 | 1:64 | 1:64 | 1:64 | 1:64 | 1:64 |
| prop_targets | grid/v1 | 1:16 | 1:32 | 1:64 | 1:128 | 1:256 | 1:512 | 1:1024 |
| prop_targets | grid/v2 | 1:16 | 1:32 | 1:64 | 1:64 | 1:64 | 1:64 | 1:64 |
| prop_targets | replay/v1 | 1:16 | 1:32 | 1:64 | 1:128 | 1:256 | 1:512 | 1:1024 |
| prop_targets | replay/v2 | 1:16 | 1:32 | 1:64 | 1:64 | 1:64 | 1:64 | 1:64 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 1:32 | 1:96 | 1:224 | 1:480 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 1:32 | 1:96 | 1:224 | 1:480 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 1:32 | 1:96 | 1:224 | 1:480 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 1:32 | 1:96 | 1:224 | 1:480 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 1:32 | 1:96 | 1:224 | 1:480 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 1:32 | 1:96 | 1:224 | 1:480 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## W-slow

Recipe at n=2: `fire3{fire_hit:[ice2,ice2]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 192.96 | 215.64 | 232.65 | 255.33 | 300.69 | 391.41 | 572.85 |
| damage | Python/v2 | 194.256 | 229.248 | 275.175 | 315.540527 | 332.353543 | 334.205253 | 334.223998 |
| damage | grid/v1 | 188.46 | 211.14 | 228.15 | 250.83 | 296.19 | 386.91 | 568.35 |
| damage | grid/v2 | 189.756 | 224.748 | 270.675 | 311.040527 | 327.853543 | 329.705253 | 329.723998 |
| damage | replay/v1 | 185.76 | 208.44 | 225.45 | 248.13 | 293.49 | 384.21 | 565.65 |
| damage | replay/v2 | 187.056 | 222.048 | 267.975 | 308.340527 | 325.153543 | 327.005253 | 327.023998 |
| dps | Python/v1 | 13.782857 | 15.402857 | 16.617857 | 18.237857 | 21.477857 | 27.957857 | 40.917857 |
| dps | Python/v2 | 13.875429 | 16.374857 | 19.655357 | 22.538609 | 23.739539 | 23.871804 | 23.873143 |
| dps | grid/v1 | 13.461429 | 15.081429 | 16.296429 | 17.916429 | 21.156429 | 27.636429 | 40.596429 |
| dps | grid/v2 | 13.554 | 16.053429 | 19.333929 | 22.217181 | 23.41811 | 23.550375 | 23.551714 |
| dps | replay/v1 | 13.268571 | 14.888571 | 16.103571 | 17.723571 | 20.963571 | 27.443571 | 40.403571 |
| dps | replay/v2 | 13.361143 | 15.860571 | 19.141071 | 22.024323 | 23.225253 | 23.357518 | 23.358857 |
| applications | Python/v1 | 52 | 52 | 52 | 52 | 52 | 52 | 52 |
| applications | Python/v2 | 52 | 52 | 52 | 52 | 52 | 52 | 52 |
| applications | grid/v1 | 45 | 45 | 45 | 45 | 45 | 45 | 45 |
| applications | grid/v2 | 45 | 45 | 45 | 45 | 45 | 45 | 45 |
| applications | replay/v1 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | replay/v2 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | burn:8, slow:8 | burn:8, slow:16 | burn:8, slow:32 | burn:8, slow:64 | burn:8, slow:128 | burn:8, slow:256 | burn:8, slow:512 |
| statuses | Python/v2 | burn:8, slow:8 | burn:8, slow:16 | burn:8, slow:32 | burn:8, slow:64 | burn:8, slow:128 | burn:8, slow:256 | burn:8, slow:512 |
| statuses | grid/v1 | burn:8, slow:8 | burn:8, slow:16 | burn:8, slow:32 | burn:8, slow:64 | burn:8, slow:128 | burn:8, slow:256 | burn:8, slow:512 |
| statuses | grid/v2 | burn:8, slow:8 | burn:8, slow:16 | burn:8, slow:32 | burn:8, slow:64 | burn:8, slow:128 | burn:8, slow:256 | burn:8, slow:512 |
| statuses | replay/v1 | burn:8, slow:8 | burn:8, slow:16 | burn:8, slow:32 | burn:8, slow:64 | burn:8, slow:128 | burn:8, slow:256 | burn:8, slow:512 |
| statuses | replay/v2 | burn:8, slow:8 | burn:8, slow:16 | burn:8, slow:32 | burn:8, slow:64 | burn:8, slow:128 | burn:8, slow:256 | burn:8, slow:512 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## W-burntick

Recipe at n=2: `fire3{burn:[electric1,electric1]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 186.183 | 200.0745 | 210.493125 | 224.384625 | 252.167625 | 307.733625 | 418.865625 |
| damage | Python/v2 | 186.9768 | 208.4094 | 236.539688 | 261.263573 | 271.561545 | 272.695718 | 272.707199 |
| damage | grid/v1 | 175.5675 | 190.45125 | 201.614062 | 216.497813 | 246.265313 | 305.800313 | 424.870313 |
| damage | grid/v2 | 176.418 | 199.3815 | 229.521094 | 256.010971 | 267.044513 | 268.259697 | 268.271999 |
| damage | replay/v1 | 170.883 | 184.7745 | 195.193125 | 209.084625 | 236.867625 | 292.433625 | 403.565625 |
| damage | replay/v2 | 171.6768 | 193.1094 | 221.239688 | 245.963573 | 256.261545 | 257.395718 | 257.407199 |
| dps | Python/v1 | 13.298786 | 14.291036 | 15.035223 | 16.027473 | 18.011973 | 21.980973 | 29.918973 |
| dps | Python/v2 | 13.355486 | 14.886386 | 16.895692 | 18.661684 | 19.397253 | 19.478266 | 19.479086 |
| dps | grid/v1 | 12.540536 | 13.603661 | 14.401004 | 15.464129 | 17.590379 | 21.842879 | 30.347879 |
| dps | grid/v2 | 12.601286 | 14.241536 | 16.394364 | 18.286498 | 19.074608 | 19.161407 | 19.162286 |
| dps | replay/v1 | 12.205929 | 13.198179 | 13.942366 | 14.934616 | 16.919116 | 20.888116 | 28.826116 |
| dps | replay/v2 | 12.262629 | 13.793529 | 15.802835 | 17.568827 | 18.304396 | 18.385408 | 18.386228 |
| applications | Python/v1 | 60 | 60 | 60 | 60 | 60 | 60 | 60 |
| applications | Python/v2 | 60 | 60 | 60 | 60 | 60 | 60 | 60 |
| applications | grid/v1 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | grid/v2 | 44 | 44 | 44 | 44 | 44 | 44 | 44 |
| applications | replay/v1 | 43 | 43 | 43 | 43 | 43 | 43 | 43 |
| applications | replay/v2 | 43 | 43 | 43 | 43 | 43 | 43 | 43 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | Python/v2 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | grid/v1 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | grid/v2 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | replay/v1 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| statuses | replay/v2 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 | burn:8 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## W-push

Recipe at n=2: `fire3{fire_hit:[water3,water3]}`

| Metric | Engine/model | 1 | 2 | 4 | 8 | 16 | 32 | 64 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 210.42 | 220.68 | 256.95 | 303.21 | 390.33 | 521.37 | 784.35 |
| damage | Python/v2 | 212.292 | 250.236 | 303.075 | 384.780762 | 400.966229 | 403.640921 | 403.667997 |
| damage | grid/v1 | 216.72 | 235.98 | 276.75 | 288.81 | 348.03 | 479.07 | 741.15 |
| damage | grid/v2 | 218.592 | 258.336 | 317.475 | 372.180762 | 403.666229 | 407.240921 | 407.267997 |
| damage | replay/v1 | 214.02 | 231.48 | 274.05 | 286.11 | 345.33 | 476.37 | 738.45 |
| damage | replay/v2 | 215.892 | 251.136 | 315.675 | 371.280762 | 403.666229 | 406.340921 | 406.367997 |
| dps | Python/v1 | 15.03 | 15.762857 | 18.353571 | 21.657857 | 27.880714 | 37.240714 | 56.025 |
| dps | Python/v2 | 15.163714 | 17.874 | 21.648214 | 27.48434 | 28.640445 | 28.831494 | 28.833428 |
| dps | grid/v1 | 15.48 | 16.855714 | 19.767857 | 20.629286 | 24.859286 | 34.219286 | 52.939286 |
| dps | grid/v2 | 15.613714 | 18.452571 | 22.676786 | 26.58434 | 28.833302 | 29.088637 | 29.090571 |
| dps | replay/v1 | 15.287143 | 16.534286 | 19.575 | 20.436429 | 24.666429 | 34.026429 | 52.746429 |
| dps | replay/v2 | 15.420857 | 17.938286 | 22.548214 | 26.520054 | 28.833302 | 29.024352 | 29.026286 |
| applications | Python/v1 | 57 | 32 | 39 | 46 | 60 | 60 | 61 |
| applications | Python/v2 | 57 | 43 | 28 | 50 | 39 | 39 | 39 |
| applications | grid/v1 | 62 | 47 | 59 | 44 | 37 | 37 | 37 |
| applications | grid/v2 | 62 | 50 | 42 | 40 | 48 | 49 | 49 |
| applications | replay/v1 | 61 | 44 | 58 | 43 | 36 | 36 | 36 |
| applications | replay/v2 | 61 | 44 | 42 | 41 | 50 | 50 | 50 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 2 | 2 | 2 | 0 | 0 | 0 | 0 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 2 | 2 | 2 | 0 | 0 | 0 | 0 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | burn:8, wet:8 | burn:8, wet:16 | burn:8, wet:32 | burn:8, wet:64 | burn:8, wet:128 | burn:8, wet:256 | burn:8, wet:512 |
| statuses | Python/v2 | burn:8, wet:8 | burn:8, wet:16 | burn:8, wet:32 | burn:8, wet:64 | burn:8, wet:128 | burn:8, wet:256 | burn:8, wet:512 |
| statuses | grid/v1 | burn:8, wet:8 | burn:8, wet:16 | burn:8, wet:32 | burn:8, wet:64 | burn:8, wet:128 | burn:8, wet:256 | burn:8, wet:512 |
| statuses | grid/v2 | burn:8, wet:8 | burn:8, wet:16 | burn:8, wet:32 | burn:8, wet:64 | burn:8, wet:128 | burn:8, wet:256 | burn:8, wet:512 |
| statuses | replay/v1 | burn:8, wet:8 | burn:8, wet:16 | burn:8, wet:32 | burn:8, wet:64 | burn:8, wet:128 | burn:8, wet:256 | burn:8, wet:512 |
| statuses | replay/v2 | burn:8, wet:8 | burn:8, wet:16 | burn:8, wet:32 | burn:8, wet:64 | burn:8, wet:128 | burn:8, wet:256 | burn:8, wet:512 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-damage

Recipe at d=2: `fire1{fire_hit:[fire1{fire_hit:[fire1]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 122.4 | 157.68 | 182.376 | 199.6632 | 211.76424 | 220.234968 | 226.164478 | 230.315134 |
| damage | Python/v2 | 123.84 | 151.8336 | 166.950144 | 175.113078 | 179.521062 | 181.901373 | 183.186742 | 183.880841 |
| damage | grid/v1 | 122.4 | 157.68 | 182.376 | 199.6632 | 211.76424 | 220.234968 | 226.164478 | 230.315134 |
| damage | grid/v2 | 123.84 | 151.8336 | 166.950144 | 175.113078 | 179.521062 | 181.901373 | 183.186742 | 183.880841 |
| damage | replay/v1 | 122.4 | 157.68 | 182.376 | 199.6632 | 211.76424 | 220.234968 | 226.164478 | 230.315134 |
| damage | replay/v2 | 123.84 | 151.8336 | 166.950144 | 175.113078 | 179.521062 | 181.901373 | 183.186742 | 183.880841 |
| dps | Python/v1 | 8.742857 | 11.262857 | 13.026857 | 14.261657 | 15.126017 | 15.731069 | 16.154606 | 16.451081 |
| dps | Python/v2 | 8.845714 | 10.845257 | 11.92501 | 12.508077 | 12.822933 | 12.992955 | 13.084767 | 13.134346 |
| dps | grid/v1 | 8.742857 | 11.262857 | 13.026857 | 14.261657 | 15.126017 | 15.731069 | 16.154606 | 16.451081 |
| dps | grid/v2 | 8.845714 | 10.845257 | 11.92501 | 12.508077 | 12.822933 | 12.992955 | 13.084767 | 13.134346 |
| dps | replay/v1 | 8.742857 | 11.262857 | 13.026857 | 14.261657 | 15.126017 | 15.731069 | 16.154606 | 16.451081 |
| dps | replay/v2 | 8.845714 | 10.845257 | 11.92501 | 12.508077 | 12.822933 | 12.992955 | 13.084767 | 13.134346 |
| applications | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| applications | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| applications | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| applications | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| applications | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| applications | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| statuses | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-chain

Recipe at d=2: `fire3{fire_hit:[electric3{chain:[ice2]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 192.96 | 416.980217 | 390.545496 | 433.183203 | 433.183203 | 433.183203 | 433.183203 | 433.183203 |
| damage | Python/v2 | 194.256 | 423.358756 | 398.816744 | 401.105184 | 416.246908 | 424.22959 | 434.130096 | 434.130096 |
| damage | grid/v1 | 188.46 | 382.780217 | 370.745496 | 397.183203 | 397.183203 | 397.183203 | 397.183203 | 397.183203 |
| damage | grid/v2 | 189.756 | 389.158756 | 379.016744 | 393.005184 | 401.846908 | 393.62959 | 398.130096 | 398.130096 |
| damage | replay/v1 | 185.76 | 369.280217 | 382.371256 | 393.583203 | 393.583203 | 393.583203 | 393.583203 | 393.583203 |
| damage | replay/v2 | 187.056 | 375.658756 | 391.422872 | 384.905184 | 395.546908 | 396.32959 | 394.530096 | 394.530096 |
| dps | Python/v1 | 13.782857 | 29.784301 | 27.896107 | 30.941657 | 30.941657 | 30.941657 | 30.941657 | 30.941657 |
| dps | Python/v2 | 13.875429 | 30.239911 | 28.48691 | 28.65037 | 29.731922 | 30.302114 | 31.009293 | 31.009293 |
| dps | grid/v1 | 13.461429 | 27.341444 | 26.481821 | 28.370229 | 28.370229 | 28.370229 | 28.370229 | 28.370229 |
| dps | grid/v2 | 13.554 | 27.797054 | 27.072625 | 28.071799 | 28.703351 | 28.116399 | 28.437864 | 28.437864 |
| dps | replay/v1 | 13.268571 | 26.377158 | 27.312233 | 28.113086 | 28.113086 | 28.113086 | 28.113086 | 28.113086 |
| dps | replay/v2 | 13.361143 | 26.832768 | 27.958777 | 27.493227 | 28.253351 | 28.309256 | 28.180721 | 28.180721 |
| applications | Python/v1 | 52 | 175 | 191 | 236 | 236 | 236 | 236 | 236 |
| applications | Python/v2 | 52 | 175 | 191 | 224 | 234 | 249 | 260 | 260 |
| applications | grid/v1 | 45 | 127 | 165 | 188 | 188 | 188 | 188 | 188 |
| applications | grid/v2 | 45 | 127 | 165 | 207 | 212 | 207 | 212 | 212 |
| applications | replay/v1 | 44 | 122 | 180 | 186 | 186 | 186 | 186 | 186 |
| applications | replay/v2 | 44 | 122 | 180 | 206 | 211 | 212 | 210 | 210 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 8 | 40 | 40 | 40 | 40 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 8 | 40 | 40 | 40 | 40 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 8 | 40 | 40 | 40 | 40 |
| hops | Python/v1 | 0 | 14 | 42 | 48 | 48 | 48 | 48 | 48 |
| hops | Python/v2 | 0 | 14 | 42 | 64 | 80 | 80 | 80 | 80 |
| hops | grid/v1 | 0 | 14 | 42 | 48 | 48 | 48 | 48 | 48 |
| hops | grid/v2 | 0 | 14 | 42 | 64 | 80 | 80 | 80 | 80 |
| hops | replay/v1 | 0 | 14 | 48 | 48 | 48 | 48 | 48 | 48 |
| hops | replay/v2 | 0 | 14 | 48 | 64 | 80 | 80 | 80 | 80 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 1 | 2 | 3 | 4 | 5 | 5 | 5 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 1 | 2 | 3 | 4 | 5 | 5 | 5 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 1 | 2 | 3 | 4 | 5 | 5 | 5 |
| statuses | Python/v1 | burn:8, slow:8 | burn:22, slow:14 | burn:22, slow:28 | burn:24 | burn:24 | burn:24 | burn:24 | burn:24 |
| statuses | Python/v2 | burn:8, slow:8 | burn:22, slow:14 | burn:22, slow:28 | burn:24, slow:32 | burn:24, slow:16 | burn:24, slow:8 | burn:24 | burn:24 |
| statuses | grid/v1 | burn:8, slow:8 | burn:22, slow:14 | burn:22, slow:28 | burn:24 | burn:24 | burn:24 | burn:24 | burn:24 |
| statuses | grid/v2 | burn:8, slow:8 | burn:22, slow:14 | burn:22, slow:28 | burn:24, slow:32 | burn:24, slow:16 | burn:24, slow:8 | burn:24 | burn:24 |
| statuses | replay/v1 | burn:8, slow:8 | burn:22, slow:14 | burn:24, slow:32 | burn:24 | burn:24 | burn:24 | burn:24 | burn:24 |
| statuses | replay/v2 | burn:8, slow:8 | burn:22, slow:14 | burn:24, slow:32 | burn:24, slow:32 | burn:24, slow:16 | burn:24, slow:8 | burn:24 | burn:24 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 1:8 | 1:8, 2:14 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 |
| prop_run | Python/v2 | 0 | 1:8 | 1:8, 2:14 | 1:8, 2:8, 3:16 | 1:8, 2:8, 3:8, 4:16 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 |
| prop_run | grid/v1 | 0 | 1:8 | 1:8, 2:14 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 |
| prop_run | grid/v2 | 0 | 1:8 | 1:8, 2:14 | 1:8, 2:8, 3:16 | 1:8, 2:8, 3:8, 4:16 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 |
| prop_run | replay/v1 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 |
| prop_run | replay/v2 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:8, 3:16 | 1:8, 2:8, 3:8, 4:16 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 |
| prop_targets | Python/v1 | 0 | 1:14 | 1:14, 2:28 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 |
| prop_targets | Python/v2 | 0 | 1:14 | 1:14, 2:28 | 1:16, 2:16, 3:32 | 1:16, 2:16, 3:16, 4:32 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 |
| prop_targets | grid/v1 | 0 | 1:14 | 1:14, 2:28 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 |
| prop_targets | grid/v2 | 0 | 1:14 | 1:14, 2:28 | 1:16, 2:16, 3:32 | 1:16, 2:16, 3:16, 4:32 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 |
| prop_targets | replay/v1 | 0 | 1:14 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 |
| prop_targets | replay/v2 | 0 | 1:14 | 1:16, 2:32 | 1:16, 2:16, 3:32 | 1:16, 2:16, 3:16, 4:32 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 3:32 | 3:32 | 3:32 | 3:32 | 3:32 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 3:32 | 3:32 | 3:32 | 3:32 | 3:32 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 3:32 | 3:32 | 3:32 | 3:32 | 3:32 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 2:8 | 2:8, 3:8 | 2:8, 3:8, 4:8, 5:8 | 2:8, 3:8, 4:8, 5:8, 6:16 | 2:8, 3:8, 4:8, 5:8, 6:16 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 2:8 | 2:8, 3:8 | 2:8, 3:8, 4:8, 5:8 | 2:8, 3:8, 4:8, 5:8, 6:16 | 2:8, 3:8, 4:8, 5:8, 6:16 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 2:8 | 2:8, 3:8 | 2:8, 3:8, 4:8, 5:8 | 2:8, 3:8, 4:8, 5:8, 6:16 | 2:8, 3:8, 4:8, 5:8, 6:16 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-pierce

Recipe at d=2: `light3{pierce:[electric3{chain:[ice2]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 171.3672 | 234.354005 | 235.405036 | 235.405036 | 235.405036 | 235.405036 | 235.405036 | 235.405036 |
| damage | Python/v2 | 171.71712 | 236.940324 | 194.796841 | 241.6476 | 240.884491 | 240.887363 | 240.887363 | 240.887363 |
| damage | grid/v1 | 171.3672 | 234.354005 | 235.405036 | 235.405036 | 235.405036 | 235.405036 | 235.405036 | 235.405036 |
| damage | grid/v2 | 171.71712 | 236.940324 | 207.762981 | 241.6476 | 240.884491 | 240.887363 | 240.887363 | 240.887363 |
| damage | replay/v1 | 171.3672 | 234.354005 | 235.405036 | 235.405036 | 235.405036 | 235.405036 | 235.405036 | 235.405036 |
| damage | replay/v2 | 171.71712 | 236.940324 | 220.729121 | 241.6476 | 240.884491 | 240.887363 | 240.887363 | 240.887363 |
| dps | Python/v1 | 12.240514 | 16.739572 | 16.814645 | 16.814645 | 16.814645 | 16.814645 | 16.814645 | 16.814645 |
| dps | Python/v2 | 12.265509 | 16.924309 | 13.91406 | 17.260543 | 17.206035 | 17.20624 | 17.20624 | 17.20624 |
| dps | grid/v1 | 12.240514 | 16.739572 | 16.814645 | 16.814645 | 16.814645 | 16.814645 | 16.814645 | 16.814645 |
| dps | grid/v2 | 12.265509 | 16.924309 | 14.840213 | 17.260543 | 17.206035 | 17.20624 | 17.20624 | 17.20624 |
| dps | replay/v1 | 12.240514 | 16.739572 | 16.814645 | 16.814645 | 16.814645 | 16.814645 | 16.814645 | 16.814645 |
| dps | replay/v2 | 12.265509 | 16.924309 | 15.766366 | 17.260543 | 17.206035 | 17.20624 | 17.20624 | 17.20624 |
| applications | Python/v1 | 22 | 70 | 70 | 70 | 70 | 70 | 70 | 70 |
| applications | Python/v2 | 22 | 70 | 94 | 160 | 160 | 160 | 160 | 160 |
| applications | grid/v1 | 22 | 70 | 70 | 70 | 70 | 70 | 70 | 70 |
| applications | grid/v2 | 22 | 70 | 108 | 160 | 160 | 160 | 160 | 160 |
| applications | replay/v1 | 22 | 70 | 70 | 70 | 70 | 70 | 70 | 70 |
| applications | replay/v2 | 22 | 70 | 122 | 160 | 160 | 160 | 160 | 160 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 30 | 30 | 70 | 70 | 70 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 30 | 30 | 70 | 70 | 70 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 30 | 30 | 70 | 70 | 70 |
| hops | Python/v1 | 6 | 30 | 30 | 30 | 30 | 30 | 30 | 30 |
| hops | Python/v2 | 6 | 30 | 42 | 90 | 90 | 110 | 110 | 110 |
| hops | grid/v1 | 6 | 30 | 30 | 30 | 30 | 30 | 30 | 30 |
| hops | grid/v2 | 6 | 30 | 49 | 90 | 90 | 110 | 110 | 110 |
| hops | replay/v1 | 6 | 30 | 30 | 30 | 30 | 30 | 30 | 30 |
| hops | replay/v2 | 6 | 30 | 56 | 90 | 90 | 110 | 110 | 110 |
| max_gen | Python/v1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 1 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| max_gen | grid/v1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 1 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| max_gen | replay/v1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 1 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| statuses | Python/v1 | blind:16, slow:6 | blind:20, slow:20 | blind:20 | blind:20 | blind:20 | blind:20 | blind:20 | blind:20 |
| statuses | Python/v2 | blind:16, slow:6 | blind:20, slow:20 | blind:16, slow:24 | blind:20, slow:20 | blind:20, slow:20 | blind:20 | blind:20 | blind:20 |
| statuses | grid/v1 | blind:16, slow:6 | blind:20, slow:20 | blind:20 | blind:20 | blind:20 | blind:20 | blind:20 | blind:20 |
| statuses | grid/v2 | blind:16, slow:6 | blind:20, slow:20 | blind:17, slow:28 | blind:20, slow:20 | blind:20, slow:20 | blind:20 | blind:20 | blind:20 |
| statuses | replay/v1 | blind:16, slow:6 | blind:20, slow:20 | blind:20 | blind:20 | blind:20 | blind:20 | blind:20 | blind:20 |
| statuses | replay/v2 | blind:16, slow:6 | blind:20, slow:20 | blind:18, slow:32 | blind:20, slow:20 | blind:20, slow:20 | blind:20 | blind:20 | blind:20 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 |
| prop_run | Python/v2 | 0:10 | 0:10, 1:10 | 0:10, 1:6, 2:12 | 0:10, 1:10, 2:10, 3:20 | 0:10, 1:10, 2:10, 3:10, 4:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 |
| prop_run | grid/v1 | 0:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 |
| prop_run | grid/v2 | 0:10 | 0:10, 1:10 | 0:10, 1:7, 2:14 | 0:10, 1:10, 2:10, 3:20 | 0:10, 1:10, 2:10, 3:10, 4:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 |
| prop_run | replay/v1 | 0:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 | 0:10, 1:10 |
| prop_run | replay/v2 | 0:10 | 0:10, 1:10 | 0:10, 1:8, 2:16 | 0:10, 1:10, 2:10, 3:20 | 0:10, 1:10, 2:10, 3:10, 4:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 | 0:10, 1:10, 2:10, 3:10, 4:10, 5:10 |
| prop_targets | Python/v1 | 0:6 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 |
| prop_targets | Python/v2 | 0:6 | 0:10, 1:20 | 0:6, 1:12, 2:24 | 0:10, 1:20, 2:20, 3:40 | 0:10, 1:20, 2:20, 3:20, 4:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 |
| prop_targets | grid/v1 | 0:6 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 |
| prop_targets | grid/v2 | 0:6 | 0:10, 1:20 | 0:7, 1:14, 2:28 | 0:10, 1:20, 2:20, 3:40 | 0:10, 1:20, 2:20, 3:20, 4:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 |
| prop_targets | replay/v1 | 0:6 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 | 0:10, 1:20 |
| prop_targets | replay/v2 | 0:6 | 0:10, 1:20 | 0:8, 1:16, 2:32 | 0:10, 1:20, 2:20, 3:40 | 0:10, 1:20, 2:20, 3:20, 4:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 | 0:10, 1:20, 2:20, 3:20, 4:20, 5:20 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 2:20 | 2:20 | 2:20 | 2:20 | 2:20 | 2:20 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 2:20 | 2:20 | 2:20 | 2:20 | 2:20 | 2:20 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 2:20 | 2:20 | 2:20 | 2:20 | 2:20 | 2:20 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 2:10 | 2:10, 3:10, 4:10 | 2:10, 3:10, 4:10, 5:10 | 2:10, 3:10, 4:10, 5:10, 6:20 | 2:10, 3:10, 4:10, 5:10, 6:20 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 2:10 | 2:10, 3:10, 4:10 | 2:10, 3:10, 4:10, 5:10 | 2:10, 3:10, 4:10, 5:10, 6:20 | 2:10, 3:10, 4:10, 5:10, 6:20 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 2:10 | 2:10, 3:10, 4:10 | 2:10, 3:10, 4:10, 5:10 | 2:10, 3:10, 4:10, 5:10, 6:20 | 2:10, 3:10, 4:10, 5:10, 6:20 |
| host_attacks | Python/v1 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| host_attacks | Python/v2 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| host_attacks | grid/v1 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| host_attacks | grid/v2 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| host_attacks | replay/v1 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| host_attacks | replay/v2 | 10 | 10 | 10 | 10 | 10 | 10 | 10 | 10 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-fragments

Recipe at d=2: `stone3{fragments:[electric3{chain:[ice2]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 198.34 | 244.377093 | 228.06229 | 228.06229 | 228.06229 | 228.06229 | 228.06229 | 228.06229 |
| damage | Python/v2 | 198.664 | 246.388264 | 240.89641 | 227.803764 | 226.566844 | 226.846429 | 226.846429 | 226.846429 |
| damage | grid/v1 | 198.34 | 258.402577 | 228.549595 | 228.549595 | 228.549595 | 228.549595 | 228.549595 | 228.549595 |
| damage | grid/v2 | 198.664 | 260.89385 | 240.935956 | 227.921809 | 226.741767 | 227.41771 | 227.41771 | 227.41771 |
| damage | replay/v1 | 198.34 | 244.377093 | 228.71203 | 228.71203 | 228.71203 | 228.71203 | 228.71203 | 228.71203 |
| damage | replay/v2 | 198.664 | 246.388264 | 222.551757 | 227.923603 | 226.741767 | 227.59064 | 227.59064 | 227.59064 |
| dps | Python/v1 | 14.167143 | 17.455507 | 16.290164 | 16.290164 | 16.290164 | 16.290164 | 16.290164 | 16.290164 |
| dps | Python/v2 | 14.190286 | 17.599162 | 17.206886 | 16.271697 | 16.183346 | 16.203316 | 16.203316 | 16.203316 |
| dps | grid/v1 | 14.167143 | 18.457327 | 16.324971 | 16.324971 | 16.324971 | 16.324971 | 16.324971 | 16.324971 |
| dps | grid/v2 | 14.190286 | 18.635275 | 17.209711 | 16.280129 | 16.195841 | 16.244122 | 16.244122 | 16.244122 |
| dps | replay/v1 | 14.167143 | 17.455507 | 16.336574 | 16.336574 | 16.336574 | 16.336574 | 16.336574 | 16.336574 |
| dps | replay/v2 | 14.190286 | 17.599162 | 15.896554 | 16.280257 | 16.195841 | 16.256474 | 16.256474 | 16.256474 |
| applications | Python/v1 | 18 | 54 | 48 | 48 | 48 | 48 | 48 | 48 |
| applications | Python/v2 | 18 | 54 | 92 | 96 | 96 | 96 | 96 | 96 |
| applications | grid/v1 | 18 | 60 | 48 | 48 | 48 | 48 | 48 | 48 |
| applications | grid/v2 | 18 | 60 | 92 | 96 | 96 | 96 | 96 | 96 |
| applications | replay/v1 | 18 | 54 | 48 | 48 | 48 | 48 | 48 | 48 |
| applications | replay/v2 | 18 | 54 | 78 | 96 | 96 | 96 | 96 | 96 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 2 | 20 | 20 | 40 | 40 | 40 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 2 | 20 | 20 | 40 | 40 | 40 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 2 | 20 | 20 | 40 | 40 | 40 |
| hops | Python/v1 | 6 | 24 | 21 | 21 | 21 | 21 | 21 | 21 |
| hops | Python/v2 | 6 | 24 | 44 | 55 | 55 | 65 | 65 | 65 |
| hops | grid/v1 | 6 | 27 | 21 | 21 | 21 | 21 | 21 | 21 |
| hops | grid/v2 | 6 | 27 | 44 | 55 | 55 | 65 | 65 | 65 |
| hops | replay/v1 | 6 | 24 | 21 | 21 | 21 | 21 | 21 | 21 |
| hops | replay/v2 | 6 | 24 | 37 | 55 | 55 | 65 | 65 | 65 |
| max_gen | Python/v1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 1 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| max_gen | grid/v1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 1 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| max_gen | replay/v1 | 1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 1 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| statuses | Python/v1 | shred:12, slow:6 | shred:14, slow:16 | shred:13 | shred:13 | shred:13 | shred:13 | shred:13 | shred:13 |
| statuses | Python/v2 | shred:12, slow:6 | shred:14, slow:16 | shred:14, slow:24 | shred:13, slow:12 | shred:13, slow:11 | shred:13 | shred:13 | shred:13 |
| statuses | grid/v1 | shred:12, slow:6 | shred:15, slow:18 | shred:13 | shred:13 | shred:13 | shred:13 | shred:13 | shred:13 |
| statuses | grid/v2 | shred:12, slow:6 | shred:15, slow:18 | shred:14, slow:24 | shred:13, slow:12 | shred:13, slow:11 | shred:13 | shred:13 | shred:13 |
| statuses | replay/v1 | shred:12, slow:6 | shred:14, slow:16 | shred:13 | shred:13 | shred:13 | shred:13 | shred:13 | shred:13 |
| statuses | replay/v2 | shred:12, slow:6 | shred:14, slow:16 | shred:13, slow:20 | shred:13, slow:12 | shred:13, slow:11 | shred:13 | shred:13 | shred:13 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0:6 | 0:6, 1:8 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 |
| prop_run | Python/v2 | 0:6 | 0:6, 1:8 | 0:6, 1:6, 2:12 | 0:6, 1:6, 2:6, 3:12 | 0:6, 1:6, 2:6, 3:6, 4:6 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 |
| prop_run | grid/v1 | 0:6 | 0:6, 1:9 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 |
| prop_run | grid/v2 | 0:6 | 0:6, 1:9 | 0:6, 1:6, 2:12 | 0:6, 1:6, 2:6, 3:12 | 0:6, 1:6, 2:6, 3:6, 4:6 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 |
| prop_run | replay/v1 | 0:6 | 0:6, 1:8 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 | 0:6, 1:7 |
| prop_run | replay/v2 | 0:6 | 0:6, 1:8 | 0:6, 1:5, 2:10 | 0:6, 1:6, 2:6, 3:12 | 0:6, 1:6, 2:6, 3:6, 4:6 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 | 0:6, 1:6, 2:6, 3:6, 4:6, 5:5 |
| prop_targets | Python/v1 | 0:6 | 0:8, 1:16 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 |
| prop_targets | Python/v2 | 0:6 | 0:8, 1:16 | 0:8, 1:12, 2:24 | 0:7, 1:12, 2:12, 3:24 | 0:7, 1:12, 2:12, 3:12, 4:12 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 |
| prop_targets | grid/v1 | 0:6 | 0:9, 1:18 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 |
| prop_targets | grid/v2 | 0:6 | 0:9, 1:18 | 0:8, 1:12, 2:24 | 0:7, 1:12, 2:12, 3:24 | 0:7, 1:12, 2:12, 3:12, 4:12 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 |
| prop_targets | replay/v1 | 0:6 | 0:8, 1:16 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 | 0:7, 1:14 |
| prop_targets | replay/v2 | 0:6 | 0:8, 1:16 | 0:7, 1:10, 2:20 | 0:7, 1:12, 2:12, 3:24 | 0:7, 1:12, 2:12, 3:12, 4:12 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 | 0:7, 1:12, 2:12, 3:12, 4:12, 5:10 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 2:14 | 2:14 | 2:14 | 2:14 | 2:14 | 2:14 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 2:14 | 2:14 | 2:14 | 2:14 | 2:14 | 2:14 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 2:14 | 2:14 | 2:14 | 2:14 | 2:14 | 2:14 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 1:2 | 1:1, 2:6 | 1:1, 2:6, 3:6, 4:6 | 1:1, 2:6, 3:6, 4:6, 5:7 | 1:1, 2:6, 3:6, 4:6, 5:7, 6:10 | 1:1, 2:6, 3:6, 4:6, 5:7, 6:10 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 1:2 | 1:1, 2:6 | 1:1, 2:6, 3:6, 4:6 | 1:1, 2:6, 3:6, 4:6, 5:7 | 1:1, 2:6, 3:6, 4:6, 5:7, 6:10 | 1:1, 2:6, 3:6, 4:6, 5:7, 6:10 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 1:2 | 1:1, 2:6 | 1:1, 2:6, 3:6, 4:6 | 1:1, 2:6, 3:6, 4:6, 5:7 | 1:1, 2:6, 3:6, 4:6, 5:7, 6:10 | 1:1, 2:6, 3:6, 4:6, 5:7, 6:10 |
| host_attacks | Python/v1 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| host_attacks | Python/v2 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| host_attacks | grid/v1 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| host_attacks | grid/v2 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| host_attacks | replay/v1 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| host_attacks | replay/v2 | 6 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-burnchain

Recipe at d=2: `fire3{burn:[electric3{chain:[poison1]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 199.35 | 417.707651 | 416.999315 | 385.102052 | 385.102052 | 385.102052 | 385.102052 | 385.102052 |
| damage | Python/v2 | 200.52 | 424.217704 | 442.503023 | 431.54829 | 409.891166 | 401.070694 | 389.792578 | 389.792578 |
| damage | grid/v1 | 189.9 | 376.307651 | 381.773315 | 343.702052 | 343.702052 | 343.702052 | 343.702052 | 343.702052 |
| damage | grid/v2 | 191.16 | 382.817704 | 422.938031 | 393.776261 | 376.327583 | 359.670694 | 348.392578 | 348.392578 |
| damage | replay/v1 | 184.05 | 376.307651 | 378.686315 | 343.702052 | 343.702052 | 343.702052 | 343.702052 | 343.702052 |
| damage | replay/v2 | 185.22 | 382.817704 | 421.258415 | 393.776261 | 368.491166 | 359.670694 | 348.392578 | 348.392578 |
| dps | Python/v1 | 14.239286 | 29.836261 | 29.785665 | 27.507289 | 27.507289 | 27.507289 | 27.507289 | 27.507289 |
| dps | Python/v2 | 14.322857 | 30.301265 | 31.607359 | 30.824878 | 29.27794 | 28.647907 | 27.842327 | 27.842327 |
| dps | grid/v1 | 13.564286 | 26.879118 | 27.269522 | 24.550147 | 24.550147 | 24.550147 | 24.550147 | 24.550147 |
| dps | grid/v2 | 13.654286 | 27.344122 | 30.209859 | 28.126876 | 26.880542 | 25.690764 | 24.885184 | 24.885184 |
| dps | replay/v1 | 13.146429 | 26.879118 | 27.049022 | 24.550147 | 24.550147 | 24.550147 | 24.550147 | 24.550147 |
| dps | replay/v2 | 13.23 | 27.344122 | 30.089887 | 28.126876 | 26.320798 | 25.690764 | 24.885184 | 24.885184 |
| applications | Python/v1 | 73 | 199 | 228 | 206 | 206 | 206 | 206 | 206 |
| applications | Python/v2 | 73 | 199 | 283 | 318 | 307 | 302 | 284 | 284 |
| applications | grid/v1 | 58 | 153 | 186 | 160 | 160 | 160 | 160 | 160 |
| applications | grid/v2 | 58 | 153 | 250 | 275 | 270 | 256 | 238 | 238 |
| applications | replay/v1 | 56 | 153 | 184 | 160 | 160 | 160 | 160 | 160 |
| applications | replay/v2 | 56 | 153 | 249 | 275 | 261 | 256 | 238 | 238 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 10 | 50 | 50 | 50 | 50 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 10 | 50 | 50 | 50 | 50 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 10 | 50 | 50 | 50 | 50 |
| hops | Python/v1 | 0 | 20 | 36 | 36 | 36 | 36 | 36 | 36 |
| hops | Python/v2 | 0 | 20 | 60 | 80 | 100 | 100 | 100 | 100 |
| hops | grid/v1 | 0 | 20 | 36 | 36 | 36 | 36 | 36 | 36 |
| hops | grid/v2 | 0 | 20 | 60 | 80 | 100 | 100 | 100 | 100 |
| hops | replay/v1 | 0 | 20 | 36 | 36 | 36 | 36 | 36 | 36 |
| hops | replay/v2 | 0 | 20 | 60 | 80 | 100 | 100 | 100 | 100 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 2 | 3 | 4 | 5 | 6 | 6 | 6 |
| statuses | Python/v1 | burn:8, poison:14 | burn:28, poison:20 | burn:28, poison:16 | burn:28 | burn:28 | burn:28 | burn:28 | burn:28 |
| statuses | Python/v2 | burn:8, poison:14 | burn:28, poison:20 | burn:28, poison:40 | burn:28, poison:40 | burn:28, poison:20 | burn:28, poison:10 | burn:28 | burn:28 |
| statuses | grid/v1 | burn:8, poison:15 | burn:28, poison:20 | burn:28, poison:16 | burn:28 | burn:28 | burn:28 | burn:28 | burn:28 |
| statuses | grid/v2 | burn:8, poison:15 | burn:28, poison:20 | burn:28, poison:40 | burn:28, poison:40 | burn:28, poison:20 | burn:28, poison:10 | burn:28 | burn:28 |
| statuses | replay/v1 | burn:8, poison:14 | burn:28, poison:20 | burn:28, poison:16 | burn:28 | burn:28 | burn:28 | burn:28 | burn:28 |
| statuses | replay/v2 | burn:8, poison:14 | burn:28, poison:20 | burn:28, poison:40 | burn:28, poison:40 | burn:28, poison:20 | burn:28, poison:10 | burn:28 | burn:28 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 1:10 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 |
| prop_run | Python/v2 | 0 | 1:10 | 1:10, 2:20 | 1:10, 2:10, 3:20 | 1:10, 2:10, 3:10, 4:20 | 1:10, 2:10, 3:10, 4:10, 5:10 | 1:10, 2:10, 3:10, 4:10, 5:10 | 1:10, 2:10, 3:10, 4:10, 5:10 |
| prop_run | grid/v1 | 0 | 1:10 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 |
| prop_run | grid/v2 | 0 | 1:10 | 1:10, 2:20 | 1:10, 2:10, 3:20 | 1:10, 2:10, 3:10, 4:20 | 1:10, 2:10, 3:10, 4:10, 5:10 | 1:10, 2:10, 3:10, 4:10, 5:10 | 1:10, 2:10, 3:10, 4:10, 5:10 |
| prop_run | replay/v1 | 0 | 1:10 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 | 1:10, 2:8 |
| prop_run | replay/v2 | 0 | 1:10 | 1:10, 2:20 | 1:10, 2:10, 3:20 | 1:10, 2:10, 3:10, 4:20 | 1:10, 2:10, 3:10, 4:10, 5:10 | 1:10, 2:10, 3:10, 4:10, 5:10 | 1:10, 2:10, 3:10, 4:10, 5:10 |
| prop_targets | Python/v1 | 0 | 1:20 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 |
| prop_targets | Python/v2 | 0 | 1:20 | 1:20, 2:40 | 1:20, 2:20, 3:40 | 1:20, 2:20, 3:20, 4:40 | 1:20, 2:20, 3:20, 4:20, 5:20 | 1:20, 2:20, 3:20, 4:20, 5:20 | 1:20, 2:20, 3:20, 4:20, 5:20 |
| prop_targets | grid/v1 | 0 | 1:20 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 |
| prop_targets | grid/v2 | 0 | 1:20 | 1:20, 2:40 | 1:20, 2:20, 3:40 | 1:20, 2:20, 3:20, 4:40 | 1:20, 2:20, 3:20, 4:20, 5:20 | 1:20, 2:20, 3:20, 4:20, 5:20 | 1:20, 2:20, 3:20, 4:20, 5:20 |
| prop_targets | replay/v1 | 0 | 1:20 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 | 1:20, 2:16 |
| prop_targets | replay/v2 | 0 | 1:20 | 1:20, 2:40 | 1:20, 2:20, 3:40 | 1:20, 2:20, 3:20, 4:40 | 1:20, 2:20, 3:20, 4:20, 5:20 | 1:20, 2:20, 3:20, 4:20, 5:20 | 1:20, 2:20, 3:20, 4:20, 5:20 |
| prop_blocked_gen | Python/v1 | 0 | 1:27 | 1:27, 2:12 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 |
| prop_blocked_gen | Python/v2 | 0 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 |
| prop_blocked_gen | grid/v1 | 0 | 1:27 | 1:27, 2:12 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 |
| prop_blocked_gen | grid/v2 | 0 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 |
| prop_blocked_gen | replay/v1 | 0 | 1:27 | 1:27, 2:12 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 | 1:27, 2:12, 3:16 |
| prop_blocked_gen | replay/v2 | 0 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 | 1:27 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 2:10 | 2:10, 3:10 | 2:10, 3:10, 4:10, 5:10 | 2:10, 3:10, 4:10, 5:10, 6:20 | 2:10, 3:10, 4:10, 5:10, 6:20 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 2:10 | 2:10, 3:10 | 2:10, 3:10, 4:10, 5:10 | 2:10, 3:10, 4:10, 5:10, 6:20 | 2:10, 3:10, 4:10, 5:10, 6:20 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 2:10 | 2:10, 3:10 | 2:10, 3:10, 4:10, 5:10 | 2:10, 3:10, 4:10, 5:10, 6:20 | 2:10, 3:10, 4:10, 5:10, 6:20 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-contagion

Recipe at d=2: `poison4{contagion:[poison4{contagion:[poison4]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 195.12 | 207.54 | 210.0096 | 210.0096 | 210.0096 | 210.0096 | 210.0096 | 210.0096 |
| damage | Python/v2 | 196.272 | 201.4272 | 204.114586 | 204.114586 | 204.114586 | 204.114586 | 204.114586 | 204.114586 |
| damage | grid/v1 | 202.32 | 214.74 | 217.2096 | 217.2096 | 217.2096 | 217.2096 | 217.2096 | 217.2096 |
| damage | grid/v2 | 203.472 | 208.6272 | 211.314586 | 211.314586 | 211.314586 | 211.314586 | 211.314586 | 211.314586 |
| damage | replay/v1 | 195.12 | 207.54 | 210.0096 | 210.0096 | 210.0096 | 210.0096 | 210.0096 | 210.0096 |
| damage | replay/v2 | 196.272 | 201.4272 | 204.114586 | 204.114586 | 204.114586 | 204.114586 | 204.114586 | 204.114586 |
| dps | Python/v1 | 13.937143 | 14.824286 | 15.000686 | 15.000686 | 15.000686 | 15.000686 | 15.000686 | 15.000686 |
| dps | Python/v2 | 14.019429 | 14.387657 | 14.579613 | 14.579613 | 14.579613 | 14.579613 | 14.579613 | 14.579613 |
| dps | grid/v1 | 14.451429 | 15.338571 | 15.514971 | 15.514971 | 15.514971 | 15.514971 | 15.514971 | 15.514971 |
| dps | grid/v2 | 14.533714 | 14.901943 | 15.093899 | 15.093899 | 15.093899 | 15.093899 | 15.093899 | 15.093899 |
| dps | replay/v1 | 13.937143 | 14.824286 | 15.000686 | 15.000686 | 15.000686 | 15.000686 | 15.000686 | 15.000686 |
| dps | replay/v2 | 14.019429 | 14.387657 | 14.579613 | 14.579613 | 14.579613 | 14.579613 | 14.579613 | 14.579613 |
| applications | Python/v1 | 29 | 34 | 36 | 36 | 36 | 36 | 36 | 36 |
| applications | Python/v2 | 29 | 33 | 35 | 35 | 35 | 35 | 35 | 35 |
| applications | grid/v1 | 30 | 35 | 37 | 37 | 37 | 37 | 37 | 37 |
| applications | grid/v2 | 30 | 34 | 36 | 36 | 36 | 36 | 36 | 36 |
| applications | replay/v1 | 29 | 34 | 36 | 36 | 36 | 36 | 36 | 36 |
| applications | replay/v2 | 29 | 33 | 35 | 35 | 35 | 35 | 35 | 35 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| statuses | Python/v1 | poison:16 | poison:24 | poison:27 | poison:28 | poison:28 | poison:28 | poison:28 | poison:28 |
| statuses | Python/v2 | poison:16 | poison:24 | poison:27 | poison:28 | poison:28 | poison:28 | poison:28 | poison:28 |
| statuses | grid/v1 | poison:16 | poison:24 | poison:27 | poison:28 | poison:28 | poison:28 | poison:28 | poison:28 |
| statuses | grid/v2 | poison:16 | poison:24 | poison:27 | poison:28 | poison:28 | poison:28 | poison:28 | poison:28 |
| statuses | replay/v1 | poison:16 | poison:24 | poison:27 | poison:28 | poison:28 | poison:28 | poison:28 | poison:28 |
| statuses | replay/v2 | poison:16 | poison:24 | poison:27 | poison:28 | poison:28 | poison:28 | poison:28 | poison:28 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 5 | 9 | 10 | 10 | 10 | 10 | 10 | 10 |
| contagion | Python/v2 | 5 | 9 | 10 | 10 | 10 | 10 | 10 | 10 |
| contagion | grid/v1 | 5 | 9 | 10 | 10 | 10 | 10 | 10 | 10 |
| contagion | grid/v2 | 5 | 9 | 10 | 10 | 10 | 10 | 10 | 10 |
| contagion | replay/v1 | 5 | 9 | 10 | 10 | 10 | 10 | 10 | 10 |
| contagion | replay/v2 | 5 | 9 | 10 | 10 | 10 | 10 | 10 | 10 |
| mana | Python/v1 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| mana | Python/v2 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| mana | grid/v1 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| mana | grid/v2 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| mana | replay/v1 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| mana | replay/v2 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-shards

Recipe at d=2: `fire3{fire_hit:[ice5{ice_shards:[ice5]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| damage | Python/v1 | 762.57 | 736.9488 | 736.9488 | 736.9488 | 736.9488 | 736.9488 | 736.9488 | 736.9488 |
| damage | Python/v2 | 750.6 | 733.339008 | 733.339008 | 733.339008 | 733.339008 | 733.339008 | 733.339008 | 733.339008 |
| damage | grid/v1 | 760.77 | 737.928 | 737.928 | 737.928 | 737.928 | 737.928 | 737.928 | 737.928 |
| damage | grid/v2 | 759.816 | 774.620352 | 774.620352 | 774.620352 | 774.620352 | 774.620352 | 774.620352 | 774.620352 |
| damage | replay/v1 | 749.97 | 745.7184 | 745.7184 | 745.7184 | 745.7184 | 745.7184 | 745.7184 | 745.7184 |
| damage | replay/v2 | 760.032 | 744.97968 | 744.97968 | 744.97968 | 744.97968 | 744.97968 | 744.97968 | 744.97968 |
| dps | Python/v1 | 54.469286 | 52.6392 | 52.6392 | 52.6392 | 52.6392 | 52.6392 | 52.6392 | 52.6392 |
| dps | Python/v2 | 53.614286 | 52.381358 | 52.381358 | 52.381358 | 52.381358 | 52.381358 | 52.381358 | 52.381358 |
| dps | grid/v1 | 54.340714 | 52.709143 | 52.709143 | 52.709143 | 52.709143 | 52.709143 | 52.709143 | 52.709143 |
| dps | grid/v2 | 54.272571 | 55.330025 | 55.330025 | 55.330025 | 55.330025 | 55.330025 | 55.330025 | 55.330025 |
| dps | replay/v1 | 53.569286 | 53.2656 | 53.2656 | 53.2656 | 53.2656 | 53.2656 | 53.2656 | 53.2656 |
| dps | replay/v2 | 54.288 | 53.212834 | 53.212834 | 53.212834 | 53.212834 | 53.212834 | 53.212834 | 53.212834 |
| applications | Python/v1 | 68 | 97 | 97 | 97 | 97 | 97 | 97 | 97 |
| applications | Python/v2 | 64 | 75 | 75 | 75 | 75 | 75 | 75 | 75 |
| applications | grid/v1 | 60 | 62 | 62 | 62 | 62 | 62 | 62 | 62 |
| applications | grid/v2 | 58 | 66 | 66 | 66 | 66 | 66 | 66 | 66 |
| applications | replay/v1 | 52 | 65 | 65 | 65 | 65 | 65 | 65 | 65 |
| applications | replay/v2 | 51 | 58 | 58 | 58 | 58 | 58 | 58 | 58 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| hops | Python/v1 | 5 | 3 | 3 | 3 | 3 | 3 | 3 | 3 |
| hops | Python/v2 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 |
| hops | grid/v1 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 |
| hops | grid/v2 | 4 | 7 | 7 | 7 | 7 | 7 | 7 | 7 |
| hops | replay/v1 | 5 | 4 | 4 | 4 | 4 | 4 | 4 | 4 |
| hops | replay/v2 | 5 | 5 | 5 | 5 | 5 | 5 | 5 | 5 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| statuses | Python/v1 | burn:19, cold:19, slow:19 | burn:17, cold:20, slow:20 | burn:17, cold:20, slow:20 | burn:17, cold:20, slow:20 | burn:17, cold:20, slow:20 | burn:17, cold:20, slow:20 | burn:17, cold:20, slow:20 | burn:17, cold:20, slow:20 |
| statuses | Python/v2 | burn:20, cold:20, slow:20 | burn:19, cold:22, slow:22 | burn:19, cold:22, slow:22 | burn:19, cold:22, slow:22 | burn:19, cold:22, slow:22 | burn:19, cold:22, slow:22 | burn:19, cold:22, slow:22 | burn:19, cold:22, slow:22 |
| statuses | grid/v1 | burn:19, cold:19, slow:19 | burn:18, cold:23, slow:23 | burn:18, cold:23, slow:23 | burn:18, cold:23, slow:23 | burn:18, cold:23, slow:23 | burn:18, cold:23, slow:23 | burn:18, cold:23, slow:23 | burn:18, cold:23, slow:23 |
| statuses | grid/v2 | burn:19, cold:19, slow:19 | burn:18, cold:25, slow:25 | burn:18, cold:25, slow:25 | burn:18, cold:25, slow:25 | burn:18, cold:25, slow:25 | burn:18, cold:25, slow:25 | burn:18, cold:25, slow:25 | burn:18, cold:25, slow:25 |
| statuses | replay/v1 | burn:19, cold:19, slow:19 | burn:18, cold:22, slow:22 | burn:18, cold:22, slow:22 | burn:18, cold:22, slow:22 | burn:18, cold:22, slow:22 | burn:18, cold:22, slow:22 | burn:18, cold:22, slow:22 | burn:18, cold:22, slow:22 |
| statuses | replay/v2 | burn:19, cold:19, slow:19 | burn:19, cold:24, slow:24 | burn:19, cold:24, slow:24 | burn:19, cold:24, slow:24 | burn:19, cold:24, slow:24 | burn:19, cold:24, slow:24 | burn:19, cold:24, slow:24 | burn:19, cold:24, slow:24 |
| frozen | Python/v1 | 5 | 3 | 3 | 3 | 3 | 3 | 3 | 3 |
| frozen | Python/v2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | 9 |
| frozen | grid/v1 | 6 | 5 | 5 | 5 | 5 | 5 | 5 | 5 |
| frozen | grid/v2 | 6 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| frozen | replay/v1 | 5 | 6 | 6 | 6 | 6 | 6 | 6 | 6 |
| frozen | replay/v2 | 5 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| shards | Python/v1 | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| shards | Python/v2 | 3 | 3 | 3 | 3 | 3 | 3 | 3 | 3 |
| shards | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| shards | grid/v2 | 2 | 3 | 3 | 3 | 3 | 3 | 3 | 3 |
| shards | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| shards | replay/v2 | 2 | 3 | 3 | 3 | 3 | 3 | 3 | 3 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_siphon | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_run | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_targets | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| host_attacks | Python/v1 | 24 | 23 | 23 | 23 | 23 | 23 | 23 | 23 |
| host_attacks | Python/v2 | 24 | 23 | 23 | 23 | 23 | 23 | 23 | 23 |
| host_attacks | grid/v1 | 24 | 23 | 23 | 23 | 23 | 23 | 23 | 23 |
| host_attacks | grid/v2 | 24 | 23 | 23 | 23 | 23 | 23 | 23 | 23 |
| host_attacks | replay/v1 | 24 | 23 | 23 | 23 | 23 | 23 | 23 | 23 |
| host_attacks | replay/v2 | 24 | 23 | 23 | 23 | 23 | 23 | 23 | 23 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## D-mana

Recipe at d=2: `fire3{fire_hit:[electric3{chain:[mana3]}]}`

| Metric | Engine/model | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| mana_rune_raw | Python/v1 | 93.87 | 41.156222 | 28.86601 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | Python/v2 | 97.4592 | 44.30846 | 31.988869 | 20.033999 | 12.623664 | 8.690448 | 0 | 0 |
| mana_rune_raw | grid/v1 | 92.106 | 37.492206 | 25.821471 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | grid/v2 | 95.6448 | 40.399945 | 28.640648 | 19.903407 | 13.127261 | 8.547101 | 0 | 0 |
| mana_rune_raw | replay/v1 | 91.728 | 39.304022 | 26.190843 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw | replay/v2 | 95.256 | 41.975169 | 29.073403 | 19.009778 | 11.383557 | 8.830584 | 0 | 0 |
| mana_rune_after_caps | Python/v1 | 62.208 | 41.156222 | 28.86601 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | Python/v2 | 63.1836 | 44.30846 | 31.988869 | 20.033999 | 12.623664 | 8.690448 | 0 | 0 |
| mana_rune_after_caps | grid/v1 | 61.389 | 37.492206 | 25.821471 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | grid/v2 | 62.3412 | 40.399945 | 28.640648 | 19.903407 | 13.127261 | 8.547101 | 0 | 0 |
| mana_rune_after_caps | replay/v1 | 61.011 | 39.304022 | 26.190843 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps | replay/v2 | 61.9524 | 41.975169 | 29.073403 | 19.009778 | 11.383557 | 8.830584 | 0 | 0 |
| mana_mark_raw | Python/v1 | 22.05 | 36.006171 | 27.806275 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | Python/v2 | 22.8096 | 38.326453 | 30.59183 | 19.88527 | 12.614141 | 8.689919 | 0 | 0 |
| mana_mark_raw | grid/v1 | 20.286 | 32.342155 | 24.761736 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | grid/v2 | 20.9952 | 34.417938 | 27.243609 | 19.754679 | 13.117738 | 8.546573 | 0 | 0 |
| mana_mark_raw | replay/v1 | 19.908 | 34.153971 | 25.131108 | 0 | 0 | 0 | 0 | 0 |
| mana_mark_raw | replay/v2 | 20.6064 | 35.993162 | 27.676363 | 18.86105 | 11.374034 | 8.830056 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v1 | 11.73375 | 5.144528 | 3.608251 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | Python/v2 | 12.1824 | 5.538557 | 3.998609 | 2.50425 | 1.577958 | 1.086306 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v1 | 11.51325 | 4.686526 | 3.227684 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | grid/v2 | 11.9556 | 5.049993 | 3.580081 | 2.487926 | 1.640908 | 1.068388 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v1 | 11.466 | 4.913003 | 3.273855 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_raw_per_hit | replay/v2 | 11.907 | 5.246896 | 3.634175 | 2.376222 | 1.422945 | 1.103823 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v1 | 7.776 | 5.144528 | 3.608251 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | Python/v2 | 7.89795 | 5.538557 | 3.998609 | 2.50425 | 1.577958 | 1.086306 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v1 | 7.673625 | 4.686526 | 3.227684 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | grid/v2 | 7.79265 | 5.049993 | 3.580081 | 2.487926 | 1.640908 | 1.068388 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v1 | 7.626375 | 4.913003 | 3.273855 | 0 | 0 | 0 | 0 | 0 |
| mana_rune_after_caps_per_hit | replay/v2 | 7.74405 | 5.246896 | 3.634175 | 2.376222 | 1.422945 | 1.103823 | 0 | 0 |
| damage | Python/v1 | 208.8 | 423.178765 | 433.183203 | 433.183203 | 433.183203 | 433.183203 | 433.183203 | 433.183203 |
| damage | Python/v2 | 210.24 | 430.400018 | 442.321928 | 435.378975 | 434.25347 | 434.130096 | 434.130096 | 434.130096 |
| damage | grid/v1 | 196.2 | 387.178765 | 397.183203 | 397.183203 | 397.183203 | 397.183203 | 397.183203 | 397.183203 |
| damage | grid/v2 | 197.64 | 394.400018 | 406.321928 | 399.378975 | 398.25347 | 398.130096 | 398.130096 | 398.130096 |
| damage | replay/v1 | 193.5 | 383.578765 | 393.583203 | 393.583203 | 393.583203 | 393.583203 | 393.583203 | 393.583203 |
| damage | replay/v2 | 194.94 | 390.800018 | 402.721928 | 395.778975 | 394.65347 | 394.530096 | 394.530096 | 394.530096 |
| dps | Python/v1 | 14.914286 | 30.227055 | 30.941657 | 30.941657 | 30.941657 | 30.941657 | 30.941657 | 30.941657 |
| dps | Python/v2 | 15.017143 | 30.742858 | 31.594423 | 31.098498 | 31.018105 | 31.009293 | 31.009293 | 31.009293 |
| dps | grid/v1 | 14.014286 | 27.655626 | 28.370229 | 28.370229 | 28.370229 | 28.370229 | 28.370229 | 28.370229 |
| dps | grid/v2 | 14.117143 | 28.17143 | 29.022995 | 28.52707 | 28.446676 | 28.437864 | 28.437864 | 28.437864 |
| dps | replay/v1 | 13.821429 | 27.398483 | 28.113086 | 28.113086 | 28.113086 | 28.113086 | 28.113086 | 28.113086 |
| dps | replay/v2 | 13.924286 | 27.914287 | 28.765852 | 28.269927 | 28.189534 | 28.180721 | 28.180721 | 28.180721 |
| applications | Python/v1 | 60 | 172 | 236 | 236 | 236 | 236 | 236 | 236 |
| applications | Python/v2 | 60 | 172 | 236 | 260 | 260 | 260 | 260 | 260 |
| applications | grid/v1 | 44 | 124 | 188 | 188 | 188 | 188 | 188 | 188 |
| applications | grid/v2 | 44 | 124 | 188 | 212 | 212 | 212 | 212 | 212 |
| applications | replay/v1 | 43 | 122 | 186 | 186 | 186 | 186 | 186 | 186 |
| applications | replay/v2 | 43 | 122 | 186 | 210 | 210 | 210 | 210 | 210 |
| rejected_events | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | Python/v2 | 0 | 0 | 0 | 8 | 40 | 40 | 40 | 40 |
| rejected_events | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | grid/v2 | 0 | 0 | 0 | 8 | 40 | 40 | 40 | 40 |
| rejected_events | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| rejected_events | replay/v2 | 0 | 0 | 0 | 8 | 40 | 40 | 40 | 40 |
| hops | Python/v1 | 0 | 16 | 48 | 48 | 48 | 48 | 48 | 48 |
| hops | Python/v2 | 0 | 16 | 48 | 64 | 80 | 80 | 80 | 80 |
| hops | grid/v1 | 0 | 16 | 48 | 48 | 48 | 48 | 48 | 48 |
| hops | grid/v2 | 0 | 16 | 48 | 64 | 80 | 80 | 80 | 80 |
| hops | replay/v1 | 0 | 16 | 48 | 48 | 48 | 48 | 48 | 48 |
| hops | replay/v2 | 0 | 16 | 48 | 64 | 80 | 80 | 80 | 80 |
| max_gen | Python/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | Python/v2 | 0 | 1 | 2 | 3 | 4 | 5 | 5 | 5 |
| max_gen | grid/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | grid/v2 | 0 | 1 | 2 | 3 | 4 | 5 | 5 | 5 |
| max_gen | replay/v1 | 2 | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| max_gen | replay/v2 | 0 | 1 | 2 | 3 | 4 | 5 | 5 | 5 |
| statuses | Python/v1 | burn:8, mana_mark:8 | burn:24, mana_mark:16 | burn:24, mana_mark:32 | burn:24 | burn:24 | burn:24 | burn:24 | burn:24 |
| statuses | Python/v2 | burn:8, mana_mark:8 | burn:24, mana_mark:16 | burn:24, mana_mark:32 | burn:24, mana_mark:32 | burn:24, mana_mark:16 | burn:24, mana_mark:8 | burn:24 | burn:24 |
| statuses | grid/v1 | burn:8, mana_mark:8 | burn:24, mana_mark:16 | burn:24, mana_mark:32 | burn:24 | burn:24 | burn:24 | burn:24 | burn:24 |
| statuses | grid/v2 | burn:8, mana_mark:8 | burn:24, mana_mark:16 | burn:24, mana_mark:32 | burn:24, mana_mark:32 | burn:24, mana_mark:16 | burn:24, mana_mark:8 | burn:24 | burn:24 |
| statuses | replay/v1 | burn:8, mana_mark:8 | burn:24, mana_mark:16 | burn:24, mana_mark:32 | burn:24 | burn:24 | burn:24 | burn:24 | burn:24 |
| statuses | replay/v2 | burn:8, mana_mark:8 | burn:24, mana_mark:16 | burn:24, mana_mark:32 | burn:24, mana_mark:32 | burn:24, mana_mark:16 | burn:24, mana_mark:8 | burn:24 | burn:24 |
| frozen | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| frozen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| shards | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| contagion | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v1 | 62.208 | 41.156222 | 28.86601 | 0 | 0 | 0 | 0 | 0 |
| mana | Python/v2 | 63.1836 | 44.30846 | 31.988869 | 20.033999 | 12.623664 | 8.690448 | 0 | 0 |
| mana | grid/v1 | 61.389 | 37.492206 | 25.821471 | 0 | 0 | 0 | 0 | 0 |
| mana | grid/v2 | 62.3412 | 40.399945 | 28.640648 | 19.903407 | 13.127261 | 8.547101 | 0 | 0 |
| mana | replay/v1 | 61.011 | 39.304022 | 26.190843 | 0 | 0 | 0 | 0 | 0 |
| mana | replay/v2 | 61.9524 | 41.975169 | 29.073403 | 19.009778 | 11.383557 | 8.830584 | 0 | 0 |
| mana_siphon | Python/v1 | 42.8985 | 5.150051 | 1.059735 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | Python/v2 | 43.1928 | 5.982007 | 1.397039 | 0.148728 | 0.009523 | 0.000529 | 0 | 0 |
| mana_siphon | grid/v1 | 42.804 | 5.150051 | 1.059735 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | grid/v2 | 43.0956 | 5.982007 | 1.397039 | 0.148728 | 0.009523 | 0.000529 | 0 | 0 |
| mana_siphon | replay/v1 | 43.56 | 5.150051 | 1.059735 | 0 | 0 | 0 | 0 | 0 |
| mana_siphon | replay/v2 | 43.8732 | 5.982007 | 1.397039 | 0.148728 | 0.009523 | 0.000529 | 0 | 0 |
| mana_mark | Python/v1 | 19.3095 | 36.006171 | 27.806275 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | Python/v2 | 19.9908 | 38.326453 | 30.59183 | 19.88527 | 12.614141 | 8.689919 | 0 | 0 |
| mana_mark | grid/v1 | 18.585 | 32.342155 | 24.761736 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | grid/v2 | 19.2456 | 34.417938 | 27.243609 | 19.754679 | 13.117738 | 8.546573 | 0 | 0 |
| mana_mark | replay/v1 | 17.451 | 34.153971 | 25.131108 | 0 | 0 | 0 | 0 | 0 |
| mana_mark | replay/v2 | 18.0792 | 35.993162 | 27.676363 | 18.86105 | 11.374034 | 8.830056 | 0 | 0 |
| mana_raw | Python/v1 | 71.82 | 5.150051 | 1.059735 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | Python/v2 | 74.6496 | 5.982007 | 1.397039 | 0.148728 | 0.009523 | 0.000529 | 0 | 0 |
| mana_raw | grid/v1 | 71.82 | 5.150051 | 1.059735 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | grid/v2 | 74.6496 | 5.982007 | 1.397039 | 0.148728 | 0.009523 | 0.000529 | 0 | 0 |
| mana_raw | replay/v1 | 71.82 | 5.150051 | 1.059735 | 0 | 0 | 0 | 0 | 0 |
| mana_raw | replay/v2 | 74.6496 | 5.982007 | 1.397039 | 0.148728 | 0.009523 | 0.000529 | 0 | 0 |
| mana_raw_per_hit | Python/v1 | 8.9775 | 0.643756 | 0.132467 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | Python/v2 | 9.3312 | 0.747751 | 0.17463 | 0.018591 | 0.00119 | 0.000066 | 0 | 0 |
| mana_raw_per_hit | grid/v1 | 8.9775 | 0.643756 | 0.132467 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | grid/v2 | 9.3312 | 0.747751 | 0.17463 | 0.018591 | 0.00119 | 0.000066 | 0 | 0 |
| mana_raw_per_hit | replay/v1 | 8.9775 | 0.643756 | 0.132467 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_hit | replay/v2 | 9.3312 | 0.747751 | 0.17463 | 0.018591 | 0.00119 | 0.000066 | 0 | 0 |
| mana_after_caps_per_hit | Python/v1 | 5.362312 | 0.643756 | 0.132467 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | Python/v2 | 5.3991 | 0.747751 | 0.17463 | 0.018591 | 0.00119 | 0.000066 | 0 | 0 |
| mana_after_caps_per_hit | grid/v1 | 5.3505 | 0.643756 | 0.132467 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | grid/v2 | 5.38695 | 0.747751 | 0.17463 | 0.018591 | 0.00119 | 0.000066 | 0 | 0 |
| mana_after_caps_per_hit | replay/v1 | 5.445 | 0.643756 | 0.132467 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_hit | replay/v2 | 5.48415 | 0.747751 | 0.17463 | 0.018591 | 0.00119 | 0.000066 | 0 | 0 |
| prop_run | Python/v1 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 |
| prop_run | Python/v2 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:8, 3:16 | 1:8, 2:8, 3:8, 4:16 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 |
| prop_run | grid/v1 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 |
| prop_run | grid/v2 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:8, 3:16 | 1:8, 2:8, 3:8, 4:16 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 |
| prop_run | replay/v1 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 | 1:8, 2:16 |
| prop_run | replay/v2 | 0 | 1:8 | 1:8, 2:16 | 1:8, 2:8, 3:16 | 1:8, 2:8, 3:8, 4:16 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 | 1:8, 2:8, 3:8, 4:8, 5:8 |
| prop_targets | Python/v1 | 0 | 1:16 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 |
| prop_targets | Python/v2 | 0 | 1:16 | 1:16, 2:32 | 1:16, 2:16, 3:32 | 1:16, 2:16, 3:16, 4:32 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 |
| prop_targets | grid/v1 | 0 | 1:16 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 |
| prop_targets | grid/v2 | 0 | 1:16 | 1:16, 2:32 | 1:16, 2:16, 3:32 | 1:16, 2:16, 3:16, 4:32 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 |
| prop_targets | replay/v1 | 0 | 1:16 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 | 1:16, 2:32 |
| prop_targets | replay/v2 | 0 | 1:16 | 1:16, 2:32 | 1:16, 2:16, 3:32 | 1:16, 2:16, 3:16, 4:32 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 | 1:16, 2:16, 3:16, 4:16, 5:16 |
| prop_blocked_gen | Python/v1 | 0 | 0 | 0 | 3:32 | 3:32 | 3:32 | 3:32 | 3:32 |
| prop_blocked_gen | Python/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | grid/v1 | 0 | 0 | 0 | 3:32 | 3:32 | 3:32 | 3:32 | 3:32 |
| prop_blocked_gen | grid/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_gen | replay/v1 | 0 | 0 | 0 | 3:32 | 3:32 | 3:32 | 3:32 | 3:32 |
| prop_blocked_gen | replay/v2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | Python/v2 | 0 | 0 | 0 | 2:8 | 2:8, 3:8 | 2:8, 3:8, 4:8, 5:8 | 2:8, 3:8, 4:8, 5:8, 6:16 | 2:8, 3:8, 4:8, 5:8, 6:16 |
| prop_blocked_budget | grid/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | grid/v2 | 0 | 0 | 0 | 2:8 | 2:8, 3:8 | 2:8, 3:8, 4:8, 5:8 | 2:8, 3:8, 4:8, 5:8, 6:16 | 2:8, 3:8, 4:8, 5:8, 6:16 |
| prop_blocked_budget | replay/v1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| prop_blocked_budget | replay/v2 | 0 | 0 | 0 | 2:8 | 2:8, 3:8 | 2:8, 3:8, 4:8, 5:8 | 2:8, 3:8, 4:8, 5:8, 6:16 | 2:8, 3:8, 4:8, 5:8, 6:16 |
| host_attacks | Python/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | Python/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | grid/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v1 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| host_attacks | replay/v2 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| seconds | Python/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | Python/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | grid/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v1 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| seconds | replay/v2 | 14 | 14 | 14 | 14 | 14 | 14 | 14 | 14 |
| mana_raw_per_reference_attack | Python/v1 | 7.98 | 0.572228 | 0.117748 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | Python/v2 | 8.2944 | 0.664667 | 0.155227 | 0.016525 | 0.001058 | 0.000059 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v1 | 7.98 | 0.572228 | 0.117748 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | grid/v2 | 8.2944 | 0.664667 | 0.155227 | 0.016525 | 0.001058 | 0.000059 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v1 | 7.98 | 0.572228 | 0.117748 | 0 | 0 | 0 | 0 | 0 |
| mana_raw_per_reference_attack | replay/v2 | 8.2944 | 0.664667 | 0.155227 | 0.016525 | 0.001058 | 0.000059 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v1 | 4.7665 | 0.572228 | 0.117748 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | Python/v2 | 4.7992 | 0.664667 | 0.155227 | 0.016525 | 0.001058 | 0.000059 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v1 | 4.756 | 0.572228 | 0.117748 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | grid/v2 | 4.7884 | 0.664667 | 0.155227 | 0.016525 | 0.001058 | 0.000059 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v1 | 4.84 | 0.572228 | 0.117748 | 0 | 0 | 0 | 0 | 0 |
| mana_after_caps_per_reference_attack | replay/v2 | 4.8748 | 0.664667 | 0.155227 | 0.016525 | 0.001058 | 0.000059 | 0 | 0 |
