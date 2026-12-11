> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/SIMULATION_RESULTS.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Gameplay V2 — simulation results (measured; every row says how it was produced)

## S0. Frozen pre-V2 baseline (`profile_bot`, `refs/checkpoints/gameplay_v2_baseline`, 2026-12-01)

Full campaign runs on the frozen copy (`work/v2_baseline/repo`), 3 profiles × 5 seeds (`3, 7, 11, 19, 23`),
`map_limit = 3`, `dt = 1/60`, `engine_timeout_seconds = 1200`. Compact results in `docs/gameplay_v2/baseline/summary.json`.

| profile | seeds | map 1 clears | median wave | mean wave (min–max) | mean mana earned (spent) | mean stones earned (spent) | fatal errors |
|---|---|---|---|---|---|---|---|
| novice | 5 | 0 / 5 | 21.0 | 18.0 (5–22) | 9,352 (8,678) | 988.4 (375.0) | 0 |
| average | 5 | 0 / 5 | 20.0 | 19.6 (17–22) | 9,847 (9,725) | 1,128.0 (1,017.2) | 0 |
| expert | 5 | 0 / 5 | 21.0 | 20.4 (17–23*) | 12,620 (12,348) | 1,395.2 (1,300.8) | 0 |

*\* `expert/19` hit the 1200 s wall-time cap at map 1 wave 22 with 6 castle HP remaining; all other 14 runs ended in `castle_lost`.*

**Reading.**
- **Steep camp 4–5 wall:** 0/15 runs clear map 1 (30 waves); all three profiles cluster tightly at waves 17–23 (median 20–21).
- **Compressed skill separation:** expert earns +35 % more mana and +41 % more stones than novice, yet median wave reached is almost identical (21 vs 21).
- **Novice stone surplus:** novice leaves ~62 % of earned stones unspent (375 / 988), whereas average/expert spend ~90–93 %.
- This is the quantitative reference before V2 loop/roads/director changes are evaluated in Stage D.

## S1. Director schedule model (pure math, `tools/director_model.py`, 2026-12-01)

Random camp layouts (≥ 3 hostile roads, base 2/2/3 + extra camps, archetype mix outpost/camp/town/fortress ≤ 1),
the CAMP_AND_WAVE_DIRECTOR §3 rules (caps 1→2 from wave 3→3 from wave 9, rear weight 0.35, repeat penalty 0.25,
idle-front bonus 0.4). 2000–3000 seeds per cell. Output JSON in `docs/gameplay_v2/sim/`.

| camps | waves | single-front | 2 fronts | 3 fronts | longest silence of a road (p95) | deadlocks |
|---|---|---|---|---|---|---|
| 7 | 17 | 84 % | 16 % | 0 % | 8 | 0 |
| 7 | 15 | 70 % | 30 % | 0 % | 7 | 0 |
| 8 | 15 | 53 % | 47 % | 0 % | 6 | 0 |
| 9 | 15 | 38 % | 62 % | 1 % | 5 | 0 |
| 10 | 15 | 30 % | 66 % | 5 % | 6 | 0 |
| 10 | 16 | 36 % | 63 % | 2 % | 6 | 0 |
| 12 | 17 | 28 % | 66 % | 6 % | 7 | 0 |

Wave 1 came from a front-rank camp in 100 % of seeds; a camp attacked twice in a row in < 0.6 % of waves.

**Reading.** The brief's minimum (7 camps) on a 17-wave map is mostly single-front — multi-front pressure needs
attacks/waves ≈ 1.6+. **Decision (D19 updated):** map 1 = 8 camps / 15 waves, map 2 = 9 / 15, map 3 = 10 / 16
*(start)* — multi-front density grows with the map, not only enemy strength. Three-front waves stay rare (< 5 %);
they are the "spike" moments. A road can stay quiet 5–7 waves at p95, which is the intended overinvestment risk
*(note: historical S1 referenced Quiet Watch, which was later rejected on 2026-12-02)*. Today's map is 30 waves; V2 maps are 15–16 waves with more enemies per wave.

What this does **not** show: whether the fights are fair or fun — that needs the runtime director + bots (Stage D)
and the user's playtest.

## S2. Castle compound radius benchmark (`tools/compound_radius_bench.gd` + GPU gallery, 2026-12-02)

50 seeds (`1..50`) on 64×64 `roads_v1` maps via `RUNECRAFT_BALANCE_OVERRIDE` (immutable `data/world_v1.json`).
Raw JSONs + GPU captures (`1_r{4,5,6,7}_far.png`, `1_r5_fog_far.png`) in `tests/artifacts/radius_study/`.

| Radius | Valid seeds | Compound tiles (size) | Avg buildable | Useful r=4 cells | Ordinary r=4 dual-road (≥3 tiles) | Long-range r=6 dual-road (≥3 tiles) | Supporter bridge cells (r=3.5, ≥2 roads) | Avg camp route tiles | Nearest camp tiles |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `r = 4` | 29 / 50 (58 %) | 81 (9×9) | 2,558 | 617 | 0.00 | 14.41 | 29.1 | 19.2 | 8.0 |
| **`r = 5`** | **50 / 50 (100 %)** | **121 (11×11)** | **2,534** | **607** | **0.00** | **1.72** | **13.8** | **18.6** | **7.1** |
| `r = 6` | 50 / 50 (100 %) | 169 (13×13) | 2,507 | 616 | 0.00 | 1.04 | 6.0 | 18.4 | 7.1 |
| `r = 7` *(current)* | 50 / 50 (100 %) | 225 (15×15) | 2,473 | 617 | 0.00 | 1.04 | 4.0 | 18.1 | 7.1 |

**Reading (`[Experimentally evaluated]`):**
- **`r = 4`** fails 42 % of seeds under current `road_net.gd` branch-width bounds (`branch_width = junction_depth - 7`).
- **`r = 5`** achieves **100 % seed validity**, keeps **0.00** ordinary `r = 4` dual-road cells, reclaims **104 tiles** of empty central grass vs `r = 7` (`121` vs `225`), lengthens enemy routes (`18.6` vs `18.1`), and increases supporter multi-front bridge positions **3.45×** (`13.8` vs `4.0`) while keeping long-range multi-front cells scarce (`1.72`).
- **Recommendation (awaiting user approval):** adopt `compound_radius = 5` (and tune `start_reveal_radius = 10–11` so the nearest outpost stays behind fog at start with only tall geometry protruding above the fog slab, verified in `1_r5_fog_far.png`).

## S3. Runtime Global Wave Director 30,000-seed verification (`tools/director_sim.gd`, Stage C, 2026-12-02)

10,000 seeds per map (30,000 total, `131.7 s`) running the real Godot `road_net.gd` + `wave_director.gd` (`data/camps_v2.json`), including 20,000 targeted champion-retry & double-leak rout cases per map. Raw data in `docs/gameplay_v2/sim/director_30k_{summary.json,histograms.csv}`.

| Map | Waves / attacks | Intentional coordinated same-road / eligible | Earliest front exhaustion (med / p10 / min) | Longest front silence (med / p95) | Min road activity | Late-3w max front share (med) | Duration w/ retries (med / p95 / max) | Deadlocks / violations |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 15 / 25 | 11,785 / 78,697 (14.98 %) | 14 / 13 / 11 | 3 / 6 | 26.67 % | 50 % | 16 / 17 / 19 | 0 / 0 |
| 2 | 15 / 28 | 14,193 / 94,805 (14.97 %) | 14 / 13 / 11 | 3 / 4 | 40.00 % | 43 % | 16 / 17 / 19 | 0 / 0 |
| 3 | 16 / 31 | 15,172 / 101,558 (14.94 %) | 15 / 15 / 12 | 3 / 4 | 37.50 % | 43 % | 17 / 18 / 20 | 0 / 0 |

**Reading (`[Verified schedule layer — combat balance awaits Stage D]`):** Zero deadlocks, zero dropped attacks, zero avoidable consecutive camp repeats, zero roads below 25 % activity, ~15 % intentional same-road coordinated pushes, and no premature front exhaustion (median wave 14–15). Does **not** prove combat fairness or champion-rout exploit resistance — those require Stage D validated strategy bots.

## S4. Stage D2 Multi-Front Economy & Difficulty Curve Calibration (`tools/strategy_bot.gd`, 2026-12-02)

Headless Model A campaigns on `roads_v1` with `compound_radius = 5`, `start_reveal_radius = 12.5`, and first-leak immediate-rout champion castle damage (`4 / 6 / 8 / 10` HP, zero camp reward). Three threat/HP curves (`power`, `bounded_exp`, `piecewise`) were benchmarked under `tests/artifacts/d2_curves/`, `tests/artifacts/d2_final/`, and `tests/artifacts/d2_verified/`.

### Curve family benchmark (`adaptive_generalist`, seed 11, pre-Stage E/F)

| Curve family | Novice wave (towers / grafts) | Competent wave (towers / grafts) | Advanced wave (towers / grafts) | Separation |
|---|---:|---:|---:|---:|
| Pre-D2 legacy compression | 4 (2 / 0) | 7 (2 / 4) | 7 (2 / 4) | 1.75× |
| `piecewise` | 4 (2 / 0) | 7 (4 / 6) | 7 (4 / 6) | 1.75× |
| `power` | 5 (2 / 0) | 9 (5 / 8) | 11 (6 / 9) | 2.20× |
| **`bounded_exp` (adopted)** | **5 (2 / 0)** | **14 (7 / 11)** | **14 (7 / 12)** | **2.80×** |

### Adopted `bounded_exp` 3-seed competence ordering (`data/camps_v2.json`, pre-Stage E/F)

- `economy` (`roads_v1`): `start_mana = 120`, `start_stones = 24`, `tower_cost_base = 7`, `tower_cost_growth = 1.26`, `tower_body_price_mult = 0.85`.
- `director`: `curve_mode = "bounded_exp"`, `threat_base = 7.2`, `threat_rate = 1.09`, `threat_cap_mult = 3.7`, `hp_curve = {mode: "bounded_exp", growth: 1.095, cap_mult: 4.0, map_mult: [1.0, 2.0, 4.0]}`.

| Tier (`adaptive_generalist`) | Seed 7 | Seed 11 | Seed 19 | Mean wave | Mean grafts / families |
|---|---:|---:|---:|---:|---:|
| `novice` | W12 (6T / 0G) | W5 (2T / 0G) | W7 (3T / 0G) | **8.0** | 0.0 / 1.0 |
| `competent` | W13 (7T / 10G) | W14 (7T / 11G) | W10 (6T / 9G) | **12.3** | 10.0 / 8.7 |
| `advanced` | W12 (6T / 10G) | W14 (7T / 12G) | W11 (5T / 11G) | **12.3** | 11.0 / 9.7 |

### All 8 strategy policies (`advanced`, seed 11, `tests/artifacts/d2_final/`)

| Policy | Wave | Towers | Grafts | Families | Strategy signature |
|---|---:|---:|---:|---:|---|
| `concentrated_builder` | 11 | 3 | 6 | 4 | Compact 3-tower core |
| `economy_specialist` | 11 | 5 | 9 | 6 | Frontline Mana + mid-wave ramp |
| `explorer` | 13 | 7 | 5 | 7 | Early scout + POI activation |
| `mechanic_crafter` | 13 | 7 | 15 | 9 | Deepest graft count (15 grafts, 9 families) |
| `support_architect` | 13 | 7 | 14 | 9 | Clustered attacker/supporter network |
| `multi_front_defender` | 14 | 7 | 8 | 6 | Multi-road coverage priority |
| `artifact_adapter` | 14 | 7 | 8 | 6 | Relic-synergy adaptation |
| `adaptive_generalist` | 14 | 7 | 8 | 6 | Balanced telemetry response |

**Reading (`[Measured pre-Stage E/F]`):** Replacing wave-25 compression and `tower_cost_growth = 1.5` with `bounded_exp` and `tower_cost_growth = 1.26` doubled survival from W7 → W14 and established clear `novice` (mean 8.0, 0 grafts) vs `competent`/`advanced` (mean 12.3, 10–11 grafts) separation, while confirming that leaking even one Warlord champion (`10/20` HP, zero reward) makes intentional boss leaking strictly destructive. Final post-Stage E/F clear rates will be re-measured in Stage G after V2 artifacts, structures, and the Water rework land.

## S5. Stage G post-merge campaign matrix (`tools/strategy_telemetry.gd`, 2026-12-02)

Post-merge headless Model A campaign runs on the merged V2 tree (`roads_rev = 2`, `start_reveal_radius = 10.5`, final Water Candidate E: decompression only at head cap 5 / +35 % / 35 % splash r 0.7–1.2 / +1 head to wet neighbours only, Mint Licence, N18 held-only counting). Executed via `tools/run_stage_g_matrix.py` under `godot.lock` (`timeout 1500 nice -n 10`, ≤ 1 concurrent Godot process, 57 / 57 runs completed in `699.1 s`, 0 fatal errors). `tools/strategy_telemetry.gd` was verified bit-for-bit identical to `tools/strategy_bot.gd` on seed 7 before batching. Raw JSONs and `summary.json` in `tests/artifacts/stage_g/`.

### Tier ladder (`adaptive_generalist`, `--maps 3 --roads 1`, 8 seeds: `1, 3, 7, 11, 19, 23, 42, 83244`)

| Tier | Map-1 clears | Median death wave (mean, min–max) | Towers bought med (min–max) | Last tower price med (min–max) | Cap `12×` bound | Grafts / families med | Champ leaks / dmg med | Mana end med (spend %) | Stones end med (spend %) | Artifacts / POIs / scouts (sum) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `novice` | 0 / 8 | 10.0 (9.38, 5–12) | 6.0 (3–8) | 19.0 (10–30) | 0 / 8 | 0.0 / 1.0 | 0 / 0.0 | 266.5 (87.6 %) | 20.0 (74.4 %) | 0 / 0 / 0 |
| `competent` | 0 / 8 | 10.5 (10.75, 9–13) | 6.5 (5–8) | 21.5 (16–30) | 0 / 8 | 10.0 / 8.5 | 1 / 4.0 | 115.8 (94.8 %) | 26.5 (78.1 %) | 0 / 3 / 0 |
| `advanced` | 0 / 8 | 12.0 (11.50, 10–13) | 7.0 (6–8) | 24.0 (19–30) | 0 / 8 | 12.0 / 9.0 | 1 / 5.0 | 204.5 (91.5 %) | 35.5 (72.8 %) | 1 / 3 / 0 |

*Direct 3-seed delta vs pre-merge S4 (`7, 11, 19`): `novice` unchanged `8.00 → 8.00`, `competent` dropped `12.33 → 10.67` (-1.67 waves), `advanced` dropped `12.33 → 11.67` (-0.67 waves).*

### Strategy spread (all 8 policies, `advanced`, `--maps 1 --roads 1`, seeds `7, 11, 19`)

| Policy | Map-1 clears | Median death wave (7 / 11 / 19) | Towers bought med | Last price med | Grafts / families med | Supporters med | Champ dmg med | Mana end med | Stones end med | Rune mana med | Scouts / POIs med |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `explorer` | 0 / 3 | **13** (10 / 13 / 13) | 8 | 30 | 15 / 10 | 0 | 4 | 181.6 | 30 | 0.0 | 9 / 1 |
| `mechanic_crafter` | 0 / 3 | **12** (12 / 13 / 11) | 7 | 24 | 16 / 10 | 0 | 4 | 102.0 | 41 | 5.4 | 0 / 0 |
| `adaptive_generalist` | 0 / 3 | **12** (12 / 12 / 11) | 7 | 24 | 12 / 9 | 0 | 6 | 195.1 | 33 | 0.0 | 0 / 0 |
| `multi_front_defender` | 0 / 3 | **12** (12 / 12 / 11) | 7 | 24 | 11 / 9 | 0 | 6 | 517.8 | 34 | 6.1 | 0 / 0 |
| `artifact_adapter`* | 0 / 3 | **12** (12 / 12 / 11) | 7 | 24 | 11 / 9 | 0 | 6 | 517.8 | 34 | 6.1 | 0 / 0 |
| `concentrated_builder` | 0 / 3 | **11** (11 / 12 / 10) | 5 | 16 | 8 / 6 | 0 | 4 | 641.8 | 61 | 21.3 | 0 / 0 |
| `economy_specialist` | 0 / 3 | **11** (11 / 11 / 9) | 7 | 24 | 14 / 9 | 0 | 4 | 223.3 | 23 | 165.6 | 0 / 0 |
| `support_architect` | 0 / 3 | **9** (9 / 12 / 9) | 6 | 19 | 13 / 9 | 2 | 0 | 138.9 | 21 | 2.9 | 0 / 0 |

*\* `artifact_adapter` received 0 artifacts on all 3 seeds and followed an identical action sequence to `multi_front_defender`.*

### Controlled `tower_price_max_mult` A/B (`advanced adaptive_generalist`, `--maps 3 --roads 1`, seeds `7, 11, 19`, via `RUNECRAFT_BALANCE_OVERRIDE`)

| Variant (`tower_price_max_mult`) | Map-1 clears | Death waves (7 / 11 / 19) | Towers bought (7 / 11 / 19) | Last tower stone price (7 / 11 / 19) | Next tower quote at death | Cap bound (buy / next) |
|---|---:|---|---|---|---|---:|
| `cap12` (`12.0`, default) | 0 / 3 | 12 / 12 / 11 | 7 / 7 / 6 | 24 / 24 / 19 | 30 / 30 / 24 | 0 / 3 (0 / 3) |
| `cap8` (`8.0`) | 0 / 3 | 12 / 12 / 11 | 7 / 7 / 6 | 24 / 24 / 19 | 30 / 30 / 24 | 0 / 3 (0 / 3) |
| `nocap` (`1e6`) | 0 / 3 | 12 / 12 / 11 | 7 / 7 / 6 | 24 / 24 / 19 | 30 / 30 / 24 | 0 / 3 (0 / 3) |

**Reading (`[Measured post-merge — no numbers changed]`):**
- **Wave 10–13 wall and 0 % Map-1 clear rate:** 0 / 48 primary runs (0 / 57 total) clear Map 1; 85.4 % (41 / 48) fall on W10–13 (max W13). In `advanced`, mean HP lost jumps from `0.75 HP/wave` (W1–4) and `1.34 HP/wave` (W5–8) to `11.62 HP/run` across W9–13 (`4.67 HP/wave` on W11, `4.20 HP/wave` on W12) as 3-front waves, champion waves, and `bounded_exp` threat × HP scaling collide. Tier separation narrowed to `10.0 / 10.5 / 12.0` median wave (`novice / competent / advanced`).
- **Champion-leak spiral & artifact desert:** Across 48 primary runs, 43 champion leaks dealt 198 nominal castle damage (38.7 % of `advanced` W9–13 HP loss; present on the lethal wave in 18 / 48 runs). Of 384 total camps, only 15 (3.9 %) were destroyed, 25 (6.5 %) routed for zero reward, and 344 (89.6 %) stayed standing — leaving **47 / 48 runs (97.9 %) with zero artifacts** (only `advanced_s23` obtained 1 relic, `XUF09`). Single-front concentration accounts for a median **60.0 %** (range 36.0–95.7 %) of total castle damage.
- **Inert tower price cap & late currency overhang:** Neither `tower_price_max_mult = 12` (binds only at 12th buy, `1.26^11 = 12.71`) nor `8` (10th buy, `1.26^9 = 8.005`) ever bound in any of the 57 runs (max buys reached = 8, max price = 30 stones); `cap12`, `cap8`, and `nocap` were 100 % identical. `advanced` bots die holding median `204.5` mana (up to `544.8`) and `35.5` stones (up to `70`), reflecting both the G3→G4 mana cliff (~555–585 mana) and shared `tower_buys` escalation across merges/supporters (`support_architect` ranked last at median W9; `economy_specialist` earned only `74–187` rune mana at median W11; `explorer` ranked first at median W13 as the only policy actively scouting under `start_reveal_radius = 10.5`).
