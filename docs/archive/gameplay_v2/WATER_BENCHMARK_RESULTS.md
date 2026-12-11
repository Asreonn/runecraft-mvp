> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/WATER_BENCHMARK_RESULTS.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Stage F — Water Rework Benchmark Results (2026-12-02)

`python3 tools/water_rework_bench.py` runs the standalone Python candidate model using the current mechanics spec. The stress test delivers 500 equal root hits into 300 fixed, high-HP enemies through the same damage function. Secondary damage inside that function runs when eligible. Setup, status ticks and legacy attack extras (push, AreaImpact, and replay scheduling) are outside the timed loop. Raw JSON is written to `tests/artifacts/water_bench/results.json`.

## 1. Head-to-Head Summary Across All 5 Roles

| Candidate | Native G3 Mean (Boss / Swarm) | Native G5 Mean (Boss / Swarm) | Host+Poison G3 Mean (Boss) | Host+Fire G3 Mean (Douse) | Supporter+Poison Carry Mean |
|---|---:|---:|---:|---:|---:|
| **Current Water Baseline** | **19.92** (18.2 / 22.71) | **76.34** (109.6 / 49.13) | 26.49 (32.08) | 24.9 (resets=0) | 29.14 |
| **Candidate E: Hydrostatic Head** | **21.33** (22.12 / 22.3) | **66.8** (117.33 / 49.13) | 26.78 (36.0) | 24.2 (resets=74) | 29.11 |
| **Candidate B: Fixed Waterlog (<= base_dur)** | **19.55** (18.2 / 22.3) | **62.17** (84.4 / 49.13) | 26.97 (35.0) | 24.2 (resets=0) | 28.79 |
| **Candidate A: Fixed-Budget Basin Share** | **20.13** (18.2 / 23.71) | **62.09** (76.0 / 49.13) | 26.74 (32.08) | 24.8 (resets=0) | 27.51 |

## 2. Native G5 Per-Profile Real DPS Breakdown

| Candidate | Swarm | Raiders | Armored | Distributed | Shielded | Healers | Boss | Total Kills |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Current Water Baseline | 49.13 | 48.8 | 77.11 | 60.88 | 98.71 | 90.14 | 109.6 | 66 |
| Candidate E: Hydrostatic Head | 49.13 | 48.8 | 62.36 | 55.78 | 67.84 | 66.36 | 117.33 | 57 |
| Candidate B: Fixed Waterlog (<= base_dur) | 49.13 | 48.8 | 62.63 | 55.84 | 67.84 | 66.54 | 84.4 | 58 |
| Candidate A: Fixed-Budget Basin Share | 49.13 | 48.8 | 64.95 | 52.87 | 74.14 | 68.76 | 76.0 | 58 |

## 3. Damage Stress

| Candidate | Wall time (ms) | Damage calls | Damage | Decompressions | Cascade decompressions |
|---|---:|---:|---:|---:|---:|
| Current Water Baseline | 0.15 | 500 | 4400.0 | 0 | 0 |
| Candidate E: Hydrostatic Head | 38.51 | 75447 | 507810.59 | 500 | 0 |
| Candidate B: Fixed Waterlog (<= base_dur) | 0.21 | 500 | 5280.0 | 0 | 0 |
| Candidate A: Fixed-Budget Basin Share | 43.55 | 6500 | 5561.6 | 0 | 0 |

## 4. Candidate E Results

- Native G3 averages **21.33 DPS** versus **19.92** for legacy Water. Native G5 averages **66.80** versus **76.34**. At G5, boss rises by 7.73 DPS, swarm and raiders tie, and armored, distributed, shielded and healers fall by 14.75, 5.10, 30.87 and 23.78 DPS respectively. The model records 57 kills for Candidate E and 66 for legacy Water.
- The G3 supporter and Poison carry average **29.11 DPS** versus **29.14** for legacy Water. Hydrostatic Head affects direct damage, and the Fire graft records **74** douse resets.
- Candidate E delivers 74,947 secondary hits in the deliberately capped stress case, with 500 Decompressions and zero splash-triggered Decompressions. Each trigger scans the enemy list in order. Work scales with the enemies checked and the damage events that land.

## 5. Godot Capped-Head Stress

The supplied `water_stress.gd` probe deals 500 root hits against 300 live enemies in each layout. Every target starts at cap in the two head-enabled arms. Each timing is the median of three headless repeats on the same machine.

| Layout | Arm | Before (ms) | After (ms) |
|---|---|---:|---:|
| Dense | Head off | 5.996 | 5.982 |
| Dense | Head only | 6.112 | 6.086 |
| Dense | Decompression | 1187.489 | 1095.480 |
| Sparse | Head off | 6.147 | 6.191 |
| Sparse | Head only | 6.343 | 6.412 |
| Sparse | Decompression | 51.603 | 53.832 |

Both Decompression arms registered 500 triggers per repeat. The dense probe delivered 78,758 splash hits before and 75,233 after. Its median wall time fell by 7.7%. Sparse targets received zero splash hits in both versions and the median rose by 4.3%. The dense probe starts every neighbour at cap, so the revised head-spread counter records zero actual increases.

## 6. Live Godot Water Builds

`tools/build_bench.gd -- --water` runs four builds in the live engine on the same seven profiles. Each cell shows real DPS before → after the Stage F correction.

| Build | Mean | Swarm | Raiders | Armored | Distributed | Shielded | Healers | Boss |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `bare_water3` | 22.8 → 22.8 | 23.2 → 23.2 | 25.4 → 25.4 | 19.6 → 19.6 | 22.2 → 22.2 | 24.0 → 24.0 | 19.5 → 19.5 | 25.5 → 25.5 |
| `tidal_conduit` | 10.9 → 10.9 | 12.1 → 12.1 | 12.4 → 12.4 | 8.3 → 8.3 | 11.3 → 11.3 | 11.6 → 11.6 | 10.2 → 10.2 | 10.5 → 10.5 |
| `bare_water4` | 68.3 → 64.9 | 55.7 → 55.1 | 56.7 → 56.7 | 73.0 → 69.1 | 71.9 → 58.6 | 62.3 → 62.3 | 67.3 → 62.5 | 91.3 → 89.9 |
| `bare_water5` | 126.3 → 119.3 | 94.6 → 94.6 | 77.8 → 77.8 | 174.0 → 143.3 | 122.9 → 118.2 | 154.3 → 145.4 | 132.3 → 127.8 | 128.0 → 128.0 |

Bare Water G3 averages 22.8 DPS, above the historical live baseline of 20.1. Bare Water G5 loses the most damage in the armored profile and ties on swarm, raiders, and boss. Tidal Conduit and Bare Water G3 match the pre-correction run across all seven profiles.

### Dense G5 wave

One G1 Hunter body with Water G5 fights 100 live enemies over 20 simulated seconds at 60 Hz. The bench admits one enemy every 0.2 s, cycling brute, normal, brute and support. Combat frame time covers the headless simulation step and dead-enemy cleanup, including enemy movement and status ticks.

| Metric | Before | After |
|---|---:|---:|
| Decompressions | 204 | 172 |
| Decompressions / simulated s | 10.20 | 8.60 |
| Mean combat ms / frame | 4.829 | 8.109 |
| Peak enemy count | 43 | 61 |
| Kills | 59 | 40 |
| Leaks | 0 | 0 |
| Real DPS | 1020.5 | 750.9 |

The revised fight triggers fewer Decompressions and kills fewer enemies during the measurement window. More enemies survive concurrently and the full combat frame costs more in this run. The capped-hit probe above holds enemy occupancy fixed.
