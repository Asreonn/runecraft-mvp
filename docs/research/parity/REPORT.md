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

## C1 — unstable payload ordering (class c, predates v2)

Minimal tested donor-count repro: one HP-10⁷ enemy at X=6, tower 0, t=0; run one event for `fire3{fire_hit:[water3,water3,water3,water3,water3]}`. No ticks, geometry boundary or fields are required. Smaller identical-donor counts 1–4 pass.

| Model | Python damage / retained statuses | Godot grid and replay |
|---|---:|---:|
| v1 | 27.18 / 6 | 27.18 / 3 |
| v2 | 36.49978125 / 6 | 36.49978125 / 3 |

Python preserves original order within the ApplyStatus priority (Burn before Wet). Godot sort_custom does not preserve equal-priority order; some Wet runs before Burn, gets erased, and shortens Burn from 3 s to 1.5 s. After two 1 s ticks, retained statuses are Python 6 / Godot 2. After three ticks, v1 damage is Python 35.28 / Godot 32.58; v2 is Python 44.59978125 / Godot 41.89978125. This is an implementation difference, not an intentional cell/radius choice.

Locations: `mechanics_v2/repo/scripts/combat.gd:97` (priority-only unstable sort), `:219–224` (Wet douses Burn and is erased); Python `mechanics_v2/repo/rules/python/sim.py:210` (stable sorted), `:328–334` (matching interaction).

The archived native 20e959d combat reproduces 27.18 / 3 under v1. A diagnostic-only copied runtime adds original payload index as the tie-break: both models restore 6 statuses and 3 s Burn. Evidence: order-*.json, order-diagnosis.log; diagnostic patch in order_stable/scripts/combat.gd. Main measurement and input runtime are untouched. No game fix, commit or push.

## Classification and temporal changes

(a) Expected v2 rule changes shared by the compilers/runtimes: 0.72 depth, strongest-first family width decay, deeper generation allowance, budget stop and deferred sub-events. Selecting model=v1 in ebacc10 recovers **every historical flat metric in all 147 cases in Python/grid/replay** (441 case-level checks). This rules out a main-suite numeric regression from the unrelated world/fog changes.

(b) Preserved grid/continuous model and observation differences: E1 grid targeting (`tower.gd:124` / `sim.py:sim.Tower`); E2 one-cell field merging and cell-crossing trails (`combat.gd:368,419,448` / `sim.py:460`, World field update); E3 Vector2 range/ties and exposure (`combat.gd:48,467` / `sim.py:511`); E4 snapped/2D meteor/summon geometry (`tower.gd` summons / `sim.py` towers); E5 nominal-vs-HP-removed diagnostics and root registration labels. These mechanisms were documented in REPORT_20e959d.md. Coupled descendant attribution is source-based, not an isolated proof for each changed scalar.

Main newly mismatching cells: grid 14, replay 32. Repaired: grid 20, replay 28. No previously damage-equal whole case loses damage equality. All new cells belong to pre-existing field/summon scenarios; they are retained, not hidden by unchanged equality totals.

`commit-deltas.json` enumerates every changed historical metric across main, isolation and both supplements with (a)/(b) labels. `raw-commit-deltas.json` retains every exact raw leaf change, including inserted/shifted arrays; these are not independent semantic events. `parity-transitions.json` enumerates every equality transition. `divergence-classification.json` records residuals and the separately demonstrated C1 bug. Tiny floating changes are retained in raw deltas; tolerance is absolute 1e-6 + relative 1e-9 for metrics. New C1 findings are not mislabelled as intentional model differences.

| Suite / stream | Changed metric cases | Metric cells | Changed raw cases | Raw leaves |
|---|---:|---:|---:|---:|
| main/Python | 50 | 320 | 50 | 1305 |
| main/grid | 50 | 335 | 51 | 2351 |
| main/replay | 50 | 344 | 51 | 2193 |
| isolation/Python | 29 | 398 | 29 | 1836 |
| isolation/grid | 29 | 398 | 29 | 2145 |
| isolation/replay | 29 | 398 | 29 | 2145 |
| death/Python | 3 | 16 | 3 | 32 |
| death/grid | 3 | 16 | 3 | 29 |
| death/replay | 3 | 16 | 3 | 29 |
| histogram/Python | 3 | 28 | 3 | 78 |
| histogram/grid | 3 | 29 | 3 | 87 |
| histogram/replay | 3 | 20 | 3 | 47 |

## Measurement and reproduction

Godot old/new measurement: `../mechanics_v2/MEASURE_GODOT_v2.md`; 226 configurations × Python/grid/replay, width n=1,2,4,8,16,32,64 and depth d=1..8. The upstream measure_v2.DEPTHS skips 7; this run explicitly includes it. Raw damage, DPS, applications, rejections, hops, statuses, Mana and diagnostics per recipe depth are retained in measurement.json.

Re-run: `bash parity/run_ebacc10.sh` from codex-mvp, or `./run_ebacc10.sh` from parity. The script uses a separate work_ebacc10 harness and the read-only snapshot. Full Godot/monotone suites run in mechanics_v2/test_copy. The 20e959d baseline lives in results_20e959d/ and REPORT_20e959d.md, with baseline_20e959d_sha256.json. Original results/, harness/, validation/ remain unchanged.

Adapter changes: the all-visible `cell_visible` hook isolates combat from fog; max_gen excludes generation-8 no-spread sentinel, matching Python. Measurement adds actual tower X positions (5/6/7 for three-tower shards) and observation-only combat/economy/VFX counters. Each override delegates unchanged arguments; copied main runtime sources are byte-identical. Per-depth target counts mirror Python nxt() calls; AreaImpact counts one context per activation, not each area recipient.

Headless evidence only: native compiler/combat/economy/towers with straight path, immediate projectile callbacks and simulated timers. No rendered gameplay acceptance. Full Godot suite logs retain allowed dummy-renderer shutdown allocation diagnostics; its runner exits successfully.

## Main scenario metrics

### v4-01

| Recipes: `fire3{burn:[electric1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 175.2768 | 159.0768 | 159.0768 | b |
| damage_capped | 175.2768 | 159.0768 | 159.0768 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 58 | 40 | 40 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 146.7 | 130.5 | 130.5 | b |
| by_element.electric | 28.5768 | 28.5768 | 28.5768 | equal |
| statuses.burn | 7 | 7 | 7 | equal |
| fields.fire_trail | 38 | 12 | 12 | b |
| roots.with_applications | 58 | 40 | 40 | b |
| roots.using_1_applications | 58 | 40 | 40 | b |

### v4-02

| Recipes: `fire3{fire_hit:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 384.062423 | 339.962423 | 338.162423 | b |
| damage_capped | 384.062423 | 339.962423 | 338.162423 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 165 | 114 | 112 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 14 | 14 | 14 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 14 | 14 | 14 | equal |
| by_element.fire | 307.539014 | 263.439014 | 261.639014 | b |
| by_element.electric | 76.523409 | 76.523409 | 76.523409 | equal |
| statuses.burn | 21 | 21 | 21 | equal |
| hops.mermi sekerek | 14 | 14 | 14 | equal |
| fields.fire_trail | 98 | 12 | 11 | b |
| roots.with_applications | 137 | 86 | 84 | b |
| roots.using_1_applications | 130 | 79 | 77 | b |
| roots.using_5_applications | 7 | 7 | 7 | equal |

### v4-03

| Recipes: `fire3{burn:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 334.845363 | 299.745363 | 299.745363 | b |
| damage_capped | 334.845363 | 299.745363 | 299.745363 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 2 | 2 | 2 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 155 | 116 | 116 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 16 | 16 | 16 | equal |
| status_instances | 4 | 3 | 4 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 16 | 16 | 16 | equal |
| by_element.fire | 243 | 207.9 | 207.9 | b |
| by_element.electric | 91.845363 | 91.845363 | 91.845363 | equal |
| statuses.burn | 23 | 23 | 23 | equal |
| hops.durum yandakine atlayarak | 16 | 16 | 16 | equal |
| fields.fire_trail | 89 | 13 | 13 | b |
| roots.with_applications | 123 | 84 | 84 | b |
| roots.using_1_applications | 115 | 76 | 76 | b |
| roots.using_5_applications | 8 | 8 | 8 | equal |

### v4-04

| Recipes: `fire3{burn:[electric3{chain:[ice2]}]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 326.192601 | 309.992601 | 309.992601 | b |
| damage_capped | 326.192601 | 309.992601 | 309.992601 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 2 | 2 | 2 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 130 | 112 | 112 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 32 | 32 | 32 | equal |
| status_instances | 7 | 6 | 7 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 16 | 16 | 16 | equal |
| by_element.fire | 220.5 | 204.3 | 204.3 | b |
| by_element.electric | 91.845363 | 91.845363 | 91.845363 | equal |
| by_element.ice | 13.847238 | 13.847238 | 13.847238 | equal |
| statuses.burn | 23 | 23 | 23 | equal |
| statuses.slow | 16 | 16 | 16 | equal |
| hops.durum yandakine atlayarak | 16 | 16 | 16 | equal |
| fields.fire_trail | 82 | 13 | 13 | b |
| roots.with_applications | 98 | 80 | 80 | b |
| roots.using_1_applications | 90 | 72 | 72 | b |
| roots.using_5_applications | 8 | 8 | 8 | equal |

### v4-05

| Recipes: `fire5{burn:[electric3,poison2,blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 636.366511 | 692.233023 | 686.273871 | b |
| damage_capped | 621.6 | 663.352746 | 667.81617 | b |
| kills | 5 | 5 | 5 | equal |
| mana | 10 | 10 | 10 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 5 | 5 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 132 | 130 | 134 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 58 | 86 | 90 | b |
| status_instances | 12 | 18 | 18 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 6 | 12 | 14 | b |
| by_element.fire | 313.2 | 292.95 | 290.7 | b |
| by_element.electric | 52.302511 | 72.853023 | 74.975871 | b |
| by_element.blood | 94.446 | 112.59 | 110.322 | b |
| by_element.poison | 176.418 | 213.84 | 210.276 | b |
| statuses.burn | 12 | 16 | 19 | b |
| statuses.poison | 27 | 39 | 40 | b |
| statuses.bleed | 27 | 39 | 40 | b |
| hops.durum yandakine atlayarak | 6 | 12 | 14 | b |
| fields.fire_trail | 56 | 9 | 10 | b |
| roots.with_applications | 120 | 106 | 106 | b |
| roots.using_1_applications | 117 | 100 | 98 | b |
| roots.using_5_applications | 3 | 6 | 6 | b |
| roots.using_3_applications | 0 | 0 | 2 | b |

### v4-06

| Recipes: `ice4{ice_shards:[electric3]}`, `stone3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 318.2 | 318.2 | 318.2 | equal |
| damage_capped | 304.2 | 304.2 | 304.2 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 1 | 1 | 1 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 30 | 30 | 30 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 9 | 9 | 9 | equal |
| status_instances | 8 | 8 | 8 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 12 | 12 | 12 | equal |
| finite | true | true | true | equal |
| hops.total | 9 | 9 | 9 | equal |
| by_element.ice | 122.4 | 122.4 | 122.4 | equal |
| by_element.physical | 195.8 | 195.8 | 195.8 | equal |
| statuses.slow | 6 | 6 | 6 | equal |
| statuses.cold | 6 | 6 | 6 | equal |
| statuses.shred | 14 | 14 | 14 | equal |
| hops.parça | 9 | 9 | 9 | equal |
| roots.with_applications | 12 | 12 | 12 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |
| roots.using_3_applications | 1 | 1 | 1 | equal |
| roots.using_5_applications | 4 | 4 | 4 | equal |

### v4-07

| Recipes: `water3{water_hit:[blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 120.132 | 120.132 | 120.132 | equal |
| damage_capped | 120 | 120 | 120 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 2.45 | 2.45 | 2.45 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 81.9 | 81.9 | 81.9 | equal |
| by_element.blood | 38.232 | 38.232 | 38.232 | equal |
| statuses.wet | 7 | 7 | 7 | equal |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### v4-08

| Recipes: `blood1{bleed:[water3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 112.1994 | 112.4244 | 112.1994 | b |
| damage_capped | 112.1994 | 112.4244 | 112.1994 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 21 | 21 | 21 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 4 | 4 | 4 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.blood | 65.025 | 65.25 | 65.025 | b |
| by_element.water | 47.1744 | 47.1744 | 47.1744 | equal |
| statuses.bleed | 7 | 7 | 7 | equal |
| statuses.wet | 14 | 14 | 14 | equal |
| roots.with_applications | 21 | 21 | 21 | equal |
| roots.using_1_applications | 21 | 21 | 21 | equal |

### v4-09

| Recipes: `fire3`, `water4{water_hit:[blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 306.207 | 298.215 | 296.253 | b |
| damage_capped | 305.925 | 297.087 | 295.125 | b |
| kills | 2 | 2 | 2 | equal |
| mana | 4 | 4 | 4 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 2 | 2 | 2 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 52 | 45 | 43 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 7 | 9 | 9 | b |
| pushed_tiles | 4.725 | 4.725 | 4.725 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 14 | 14 | 14 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 127.8 | 122.4 | 120.6 | b |
| by_element.water | 126 | 126 | 126 | equal |
| by_element.blood | 52.407 | 49.815 | 49.653 | b |
| statuses.burn | 7 | 7 | 7 | equal |
| statuses.wet | 7 | 7 | 7 | equal |
| statuses.bleed | 7 | 7 | 7 | equal |
| fields.fire_trail | 31 | 11 | 9 | b |
| roots.with_applications | 52 | 45 | 43 | b |
| roots.using_1_applications | 52 | 45 | 43 | b |

### v4-09-alone

| Recipes: `water4{water_hit:[blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 176.706 | 176.868 | 176.706 | b |
| damage_capped | 176.574 | 176.736 | 176.574 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 4 | 4 | 4 | equal |
| pushed_tiles | 3.15 | 3.15 | 3.15 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 126 | 126 | 126 | equal |
| by_element.blood | 50.706 | 50.868 | 50.706 | b |
| statuses.wet | 7 | 7 | 7 | equal |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### v4-10

| Recipes: `ice2`, `blood1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 96.13125 | 96.35625 | 96.13125 | b |
| damage_capped | 96.13125 | 96.35625 | 96.13125 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 14 | 14 | 14 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 14 | 14 | 14 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.ice | 56.7 | 56.7 | 56.7 | equal |
| by_element.blood | 39.43125 | 39.65625 | 39.43125 | b |
| statuses.slow | 7 | 7 | 7 | equal |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 14 | 14 | 14 | equal |
| roots.using_1_applications | 14 | 14 | 14 | equal |

### v4-10-alone

| Recipes: `blood1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 65.025 | 65.25 | 65.025 | b |
| damage_capped | 65.025 | 65.25 | 65.025 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.blood | 65.025 | 65.25 | 65.025 | b |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### v4-11

| Recipes: `volcano3{lava_blob:[electric3,ice2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 477.92027 | 504.95789 | 477.92027 | b |
| damage_capped | 477.92027 | 504.95789 | 477.92027 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 8 | 8 | 8 | equal |
| applications | 50 | 54 | 50 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 17 | 19 | 17 | b |
| status_instances | 5 | 4 | 5 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 15 | 16 | 15 | b |
| by_element.lava | 299.677378 | 316.631174 | 299.677378 | b |
| by_element.ice | 84.430844 | 89.207392 | 84.430844 | b |
| by_element.electric | 93.812049 | 99.119324 | 93.812049 | b |
| statuses.slow | 25 | 27 | 25 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 16 | 15 | b |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_4_applications | 1 | 0 | 1 | b |
| roots.using_6_applications | 5 | 5 | 5 | equal |
| roots.using_8_applications | 2 | 3 | 2 | b |

### v4-12

| Recipes: `volcano3{lava_blob:[electric3{chain:[fire3{burn:[ice2]}]}]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 479.635207 | 458.740957 | 493.653503 | b |
| damage_capped | 478.19445 | 458.740957 | 493.653503 | b |
| kills | 1 | 0 | 0 | b |
| mana | 2 | 0 | 0 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 0 | 0 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 8 | 6 | 8 | b |
| applications | 121 | 103 | 115 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 40 | 40 | 47 | b |
| status_instances | 4 | 6 | 6 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 15 | 16 | 16 | b |
| by_element.lava | 287.257378 | 279.371174 | 291.791174 | b |
| by_element.electric | 89.924049 | 87.455324 | 91.343324 | b |
| by_element.fire | 74.941671 | 66.518664 | 77.716104 | b |
| by_element.ice | 27.51211 | 25.395794 | 32.8029 | b |
| statuses.burn | 14 | 16 | 16 | b |
| statuses.slow | 26 | 24 | 31 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 16 | 16 | b |
| fields.fire_trail | 59 | 8 | 13 | b |
| roots.with_applications | 82 | 63 | 73 | b |
| roots.using_1_applications | 74 | 55 | 65 | b |
| roots.using_4_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 1 | 0 | 0 | b |
| roots.using_6_applications | 5 | 8 | 7 | b |
| roots.using_8_applications | 1 | 0 | 1 | b |

### v4-13

| Recipes: `meteor2{meteor_area:[poison1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 126 | 197.28 | 126 | b |
| damage_capped | 126 | 197.28 | 126 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 2 | 4 | 2 | b |
| applications | 18 | 33 | 18 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 4 | 7 | 4 | b |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 4 | 4 | 4 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.impact | 93.6 | 135.72 | 93.6 | b |
| by_element.poison | 32.4 | 61.56 | 32.4 | b |
| statuses.poison | 4 | 7 | 4 | b |
| roots.with_applications | 14 | 23 | 14 | b |
| roots.using_1_applications | 10 | 19 | 10 | b |
| roots.using_2_applications | 4 | 1 | 4 | b |
| roots.using_4_applications | 0 | 3 | 0 | b |

### v4-14

| Recipes: `meteor3{meteor_fragments:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 180.197873 | 273.196597 | 180.197873 | b |
| damage_capped | 180.197873 | 273.196597 | 180.197873 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 14 | 16 | 14 | b |
| applications | 38 | 62 | 38 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 4 | 4 | 4 | equal |
| finite | true | true | true | equal |
| hops.total | 15 | 24 | 15 | b |
| by_element.impact | 163.8 | 246.96 | 163.8 | b |
| by_element.electric | 16.397873 | 26.236597 | 16.397873 | b |
| hops.parça | 5 | 8 | 5 | b |
| hops.parça sekerek | 10 | 16 | 10 | b |
| roots.with_applications | 4 | 4 | 4 | equal |
| roots.using_8_applications | 3 | 0 | 3 | b |
| roots.using_14_applications | 1 | 1 | 1 | equal |
| roots.using_16_applications | 0 | 3 | 0 | b |

### v4-15

| Recipes: `golem3{golem_punch:[fire3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 237.096 | 183.6 | 223.488 | b |
| damage_capped | 235.308 | 179.868 | 220.404 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 49 | 26 | 31 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 14 | 12 | 14 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 138.6 | 118.8 | 138.6 | b |
| by_element.fire | 98.496 | 64.8 | 84.888 | b |
| statuses.burn | 8 | 5 | 7 | b |
| fields.fire_trail | 27 | 7 | 9 | b |
| roots.with_applications | 49 | 26 | 31 | b |
| roots.using_1_applications | 49 | 26 | 31 | b |

### v4-16

| Recipes: `golem3{ground_slam:[ice2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 186.3936 | 166.5936 | 186.3936 | b |
| damage_capped | 186.3936 | 166.5936 | 186.3936 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 16 | 14 | 16 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 3 | 0 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 16 | 14 | 16 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 158.4 | 138.6 | 158.4 | b |
| by_element.ice | 27.9936 | 27.9936 | 27.9936 | equal |
| statuses.slow | 8 | 8 | 8 | equal |
| roots.with_applications | 16 | 14 | 16 | b |
| roots.using_1_applications | 16 | 14 | 16 | b |

### v4-17

| Recipes: `hive3{beetle_bite:[blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 170.316 | 164.844 | 170.316 | b |
| damage_capped | 169.896 | 164.424 | 169.896 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 30 | 29 | 30 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 30 | 29 | 30 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 135 | 130.5 | 135 | b |
| by_element.blood | 35.316 | 34.344 | 35.316 | b |
| statuses.bleed | 29 | 28 | 29 | b |
| roots.with_applications | 30 | 29 | 30 | b |
| roots.using_1_applications | 30 | 29 | 30 | b |

### v4-18

| Recipes: `hive3{beetle_bite:[poison2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 209.844 | 198.216 | 209.844 | b |
| damage_capped | 207.012 | 195.384 | 207.012 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 40 | 38 | 40 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 30 | 29 | 30 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 135 | 130.5 | 135 | b |
| by_element.poison | 74.844 | 67.716 | 74.844 | b |
| statuses.poison | 30 | 29 | 30 | b |
| roots.with_applications | 40 | 38 | 40 | b |
| roots.using_1_applications | 40 | 38 | 40 | b |

### v4-19

| Recipes: `light3{pierce:[poison1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 213.84 | 220.32 | 217.08 | b |
| damage_capped | 213.84 | 220.32 | 217.08 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 3 | 3 | 3 | equal |
| applications | 41 | 43 | 42 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 18 | 18 | 18 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 9 | 9 | 9 | equal |
| finite | true | true | true | equal |
| hops.total | 9 | 9 | 9 | equal |
| by_element.light | 168.48 | 168.48 | 168.48 | equal |
| by_element.poison | 45.36 | 51.84 | 48.6 | b |
| statuses.blind | 18 | 18 | 18 | equal |
| statuses.poison | 9 | 9 | 9 | equal |
| hops.ışın deler | 9 | 9 | 9 | equal |
| roots.with_applications | 23 | 25 | 24 | b |
| roots.using_1_applications | 14 | 16 | 15 | b |
| roots.using_3_applications | 9 | 9 | 9 | equal |

### v4-20

| Recipes: `stone3{fragments:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 189.570242 | 189.772418 | 189.873506 | b |
| damage_capped | 189.570242 | 189.772418 | 189.873506 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 13 | 13 | 13 | equal |
| applications | 41 | 41 | 41 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 6 | 6 | 6 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 5 | 5 | 5 | equal |
| finite | true | true | true | equal |
| hops.total | 18 | 18 | 18 | equal |
| by_element.physical | 168.3 | 168.3 | 168.3 | equal |
| by_element.electric | 21.270242 | 21.472418 | 21.573506 | b |
| statuses.shred | 11 | 11 | 11 | equal |
| hops.parça | 6 | 6 | 6 | equal |
| hops.parça sekerek | 12 | 12 | 12 | equal |
| roots.with_applications | 5 | 5 | 5 | equal |
| roots.using_7_applications | 4 | 4 | 4 | equal |
| roots.using_13_applications | 1 | 1 | 1 | equal |

### v4-21

| Recipes: `fire5{fire_trail:[poison1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 402.21 | 290.7 | 286.65 | b |
| damage_capped | 402.21 | 287.94 | 283.89 | b |
| kills | 0 | 1 | 1 | b |
| mana | 0 | 2 | 2 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 1 | 1 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 129 | 74 | 73 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 6 | 9 | 9 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 308.25 | 209.7 | 205.65 | b |
| by_element.poison | 93.96 | 81 | 81 | b |
| statuses.burn | 7 | 6 | 6 | b |
| statuses.poison | 78 | 30 | 30 | b |
| fields.fire_trail | 44 | 10 | 10 | b |
| roots.with_applications | 129 | 74 | 73 | b |
| roots.using_1_applications | 129 | 74 | 73 | b |

### v4-22

| Recipes: `volcano5{lava_blob:[fire3,electric3,ice2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### v4-23

| Recipes: `water1{water_hit:[blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 84.618 | 84.78 | 84.618 | b |
| damage_capped | 84.618 | 84.78 | 84.618 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 37.8 | 37.8 | 37.8 | equal |
| by_element.blood | 46.818 | 46.98 | 46.818 | b |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### v4-24

| Recipes: `light2{dazzle:[electric1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 123.444 | 123.444 | 123.444 | equal |
| damage_capped | 123.444 | 123.444 | 123.444 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 2 | 2 | 2 | equal |
| applications | 18 | 18 | 18 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 9 | 9 | 9 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.light | 97.2 | 97.2 | 97.2 | equal |
| by_element.electric | 26.244 | 26.244 | 26.244 | equal |
| statuses.blind | 9 | 9 | 9 | equal |
| roots.with_applications | 9 | 9 | 9 | equal |
| roots.using_2_applications | 9 | 9 | 9 | equal |

### user-trail-ice

| Recipes: `fire3{fire_trail:[ice2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 129.9312 | 167.9256 | 171.2592 | b |
| damage_capped | 129.9312 | 167.9256 | 171.2592 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 29 | 48 | 49 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 7 | 7 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 120.6 | 134.1 | 138.6 | b |
| by_element.ice | 9.3312 | 33.8256 | 32.6592 | b |
| statuses.burn | 7 | 7 | 7 | equal |
| statuses.slow | 8 | 29 | 28 | b |
| fields.fire_trail | 38 | 8 | 8 | b |
| roots.with_applications | 29 | 48 | 49 | b |
| roots.using_1_applications | 29 | 48 | 49 | b |

### user-lava-hop

| Recipes: `volcano3{lava_blob:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 366.826499 | 366.826499 | 366.826499 | equal |
| damage_capped | 366.826499 | 366.826499 | 366.826499 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 6 | 6 | 6 | equal |
| applications | 48 | 48 | 48 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 16 | 16 | 16 | equal |
| by_element.lava | 279.371174 | 279.371174 | 279.371174 | equal |
| by_element.electric | 87.455324 | 87.455324 | 87.455324 | equal |
| hops.lav topu düşmandan düşmana zıplayarak | 16 | 16 | 16 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_6_applications | 8 | 8 | 8 | equal |

### mana-graft

| Recipes: `fire3{burn:[mana1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 160.9884 | 144.7884 | 144.7884 | b |
| damage_capped | 160.9884 | 144.7884 | 144.7884 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 20.894342 | 20.894342 | 20.894342 | equal |
| mana_siphon | 20.894342 | 20.894342 | 20.894342 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 58 | 40 | 40 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 146.7 | 130.5 | 130.5 | b |
| by_element.arcane | 14.2884 | 14.2884 | 14.2884 | equal |
| statuses.burn | 7 | 7 | 7 | equal |
| fields.fire_trail | 38 | 12 | 12 | b |
| roots.with_applications | 58 | 40 | 40 | b |
| roots.using_1_applications | 58 | 40 | 40 | b |

### mana-mark

| Recipes: `mana3`, `stone3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 246.3 | 246.3 | 246.3 | equal |
| damage_capped | 231.5 | 231.5 | 231.5 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 70.21 | 70.21 | 70.21 | equal |
| mana_siphon | 43.545 | 43.545 | 43.545 | equal |
| mana_mark | 24.665 | 24.665 | 24.665 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 25 | 25 | 25 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 6 | 6 | 6 | equal |
| status_instances | 7 | 7 | 7 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 13 | 13 | 13 | equal |
| finite | true | true | true | equal |
| hops.total | 6 | 6 | 6 | equal |
| by_element.arcane | 78 | 78 | 78 | equal |
| by_element.physical | 168.3 | 168.3 | 168.3 | equal |
| statuses.mana_mark | 8 | 8 | 8 | equal |
| statuses.shred | 10 | 10 | 10 | equal |
| hops.parça | 6 | 6 | 6 | equal |
| roots.with_applications | 13 | 13 | 13 | equal |
| roots.using_1_applications | 8 | 8 | 8 | equal |
| roots.using_3_applications | 4 | 4 | 4 | equal |
| roots.using_5_applications | 1 | 1 | 1 | equal |

### mana-mark-alone

| Recipes: `stone3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 168.3 | 168.3 | 168.3 | equal |
| damage_capped | 168.3 | 168.3 | 168.3 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 17 | 17 | 17 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 6 | 6 | 6 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 5 | 5 | 5 | equal |
| finite | true | true | true | equal |
| hops.total | 6 | 6 | 6 | equal |
| by_element.physical | 168.3 | 168.3 | 168.3 | equal |
| statuses.shred | 11 | 11 | 11 | equal |
| hops.parça | 6 | 6 | 6 | equal |
| roots.with_applications | 5 | 5 | 5 | equal |
| roots.using_3_applications | 4 | 4 | 4 | equal |
| roots.using_5_applications | 1 | 1 | 1 | equal |

### mana-crystal

| Recipes: `mana5`, `fire5`, `stone5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 742.2 | 699.1 | 690.6 | b |
| damage_capped | 666.4 | 641.5 | 633 | b |
| kills | 4 | 4 | 4 | equal |
| mana | 160.0875 | 157.0425 | 159.6675 | b |
| mana_siphon | 83.2 | 84.6625 | 83.65 | b |
| mana_mark | 68.8875 | 64.38 | 68.0175 | b |
| stones | 12 | 12 | 12 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 99 | 75 | 72 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 22 | 22 | 22 | equal |
| status_instances | 17 | 17 | 17 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 21 | 21 | 21 | equal |
| finite | true | true | true | equal |
| hops.total | 11 | 11 | 11 | equal |
| by_element.arcane | 173.8 | 173.8 | 173.8 | equal |
| by_element.fire | 263.9 | 220.8 | 212.3 | b |
| by_element.physical | 304.5 | 304.5 | 304.5 | equal |
| statuses.mana_mark | 8 | 8 | 8 | equal |
| statuses.burn | 8 | 8 | 8 | equal |
| statuses.shred | 12 | 12 | 12 | equal |
| statuses.stun | 12 | 12 | 12 | equal |
| hops.parça | 11 | 11 | 11 | equal |
| fields.fire_trail | 22 | 8 | 7 | b |
| roots.with_applications | 77 | 53 | 50 | b |
| roots.using_1_applications | 72 | 48 | 45 | b |
| roots.using_3_applications | 1 | 1 | 1 | equal |
| roots.using_5_applications | 2 | 2 | 2 | equal |
| roots.using_7_applications | 2 | 2 | 2 | equal |

### wet-electric

| Recipes: `water2`, `electric3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 243.27 | 243.27 | 243.27 | equal |
| damage_capped | 241.77 | 241.77 | 241.77 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 47 | 47 | 47 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 15 | 15 | 15 | equal |
| finite | true | true | true | equal |
| hops.total | 16 | 16 | 16 | equal |
| by_element.water | 56.7 | 56.7 | 56.7 | equal |
| by_element.electric | 186.57 | 186.57 | 186.57 | equal |
| statuses.wet | 7 | 7 | 7 | equal |
| hops.seker | 16 | 16 | 16 | equal |
| roots.with_applications | 15 | 15 | 15 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |
| roots.using_5_applications | 8 | 8 | 8 | equal |

### wet-electric-alone

| Recipes: `electric3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 149.22 | 149.22 | 149.22 | equal |
| damage_capped | 149.22 | 149.22 | 149.22 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 40 | 40 | 40 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 16 | 16 | 16 | equal |
| by_element.electric | 149.22 | 149.22 | 149.22 | equal |
| hops.seker | 16 | 16 | 16 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_5_applications | 8 | 8 | 8 | equal |

### rej-locked-shards

| Recipes: `ice3{ice_shards:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### rej-locked-push

| Recipes: `water2{push:[blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### rej-armor-chain

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| graft accepted | false | false | false | equal |

### rej-summon

| Recipes: `fire3{burn:[volcano3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 214.5132 | 192.0132 | 192.9132 | b |
| damage_capped | 214.482 | 188.382 | 189.282 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 57 | 35 | 36 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 146.7 | 124.2 | 125.1 | b |
| by_element.lava | 67.8132 | 67.8132 | 67.8132 | equal |
| statuses.burn | 7 | 7 | 7 | equal |
| fields.fire_trail | 38 | 12 | 12 | b |
| roots.with_applications | 57 | 35 | 36 | b |
| roots.using_1_applications | 57 | 35 | 36 | b |

### rej-pierce-tick

| Recipes: `fire3{burn:[light3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 187.9776 | 171.7776 | 171.7776 | b |
| damage_capped | 187.9776 | 171.7776 | 171.7776 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 58 | 40 | 40 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 11 | 11 | 11 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 146.7 | 130.5 | 130.5 | b |
| by_element.light | 41.2776 | 41.2776 | 41.2776 | equal |
| statuses.burn | 7 | 7 | 7 | equal |
| statuses.blind | 14 | 14 | 14 | equal |
| fields.fire_trail | 38 | 12 | 12 | b |
| roots.with_applications | 58 | 40 | 40 | b |
| roots.using_1_applications | 58 | 40 | 40 | b |

### stress-24

| Recipes: `fire5{fire_hit:[electric5{chain:[ice5{chill:[poison5,blood5]},stone3]},meteor3],burn:[electric3{chain:[ice2,water3]},poison4{poison_tick:[blood2]}],fire_trail:[ice3{freeze:[light3]},hive1,golem1,volcano2{lava_blob:[fire2,water2{wet:[electric2,poison1]}]},stone2{armor_shred:[light2]},blood1]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 765.792493 | 747.12156 | 753.165197 | b |
| damage_capped | 720 | 720 | 720 | equal |
| kills | 6 | 6 | 6 | equal |
| mana | 12 | 12 | 12 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 6 | 6 | 6 | equal |
| frozen | 4 | 3 | 3 | b |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 3 | 2 | 2 | b |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 13 | 13 | 13 | equal |
| applications | 140 | 125 | 134 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 205 | 168 | 164 | b |
| status_instances | 78 | 92 | 73 | b |
| pushed_tiles | 1.042387 | 1.042387 | 1.042387 | equal |
| seconds | 6.5 | 6.9 | 11.4 | b |
| host_attacks | 2 | 3 | 2 | b |
| finite | true | true | true | equal |
| hops.total | 26 | 25 | 24 | b |
| by_element.fire | 151.348926 | 168.331575 | 136.307447 | b |
| by_element.electric | 119.582429 | 127.372782 | 101.881211 | b |
| by_element.impact | 81.189392 | 121.424876 | 82.662841 | b |
| by_element.ice | 42.760303 | 39.290052 | 35.062794 | b |
| by_element.physical | 59.400665 | 51.375005 | 47.798095 | b |
| by_element.blood | 44.131383 | 52.309633 | 74.264954 | b |
| by_element.lava | 34.981934 | 29.018606 | 29.018606 | b |
| by_element.water | 21.817511 | 20.029347 | 20.029347 | b |
| by_element.light | 62.62272 | 47.282227 | 47.282227 | b |
| by_element.poison | 147.957229 | 90.687457 | 178.857675 | b |
| statuses.burn | 29 | 27 | 25 | b |
| statuses.charge | 9 | 10 | 8 | b |
| statuses.slow | 26 | 24 | 23 | b |
| statuses.poison | 52 | 46 | 44 | b |
| statuses.bleed | 23 | 18 | 20 | b |
| statuses.cold | 18 | 16 | 15 | b |
| statuses.shred | 18 | 15 | 14 | b |
| statuses.blind | 16 | 11 | 11 | b |
| statuses.wet | 20 | 17 | 17 | b |
| hops.mermi sekerek | 6 | 7 | 6 | b |
| hops.parça | 1 | 1 | 1 | equal |
| hops.durum yandakine geçerek | 11 | 9 | 9 | b |
| hops.durum yandakine atlayarak | 8 | 8 | 8 | equal |
| fields.fire_trail | 15 | 3 | 3 | b |
| roots.with_applications | 49 | 41 | 55 | b |
| roots.using_1_applications | 28 | 20 | 35 | b |
| roots.using_2_applications | 3 | 5 | 5 | b |
| roots.using_4_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 12 | 11 | 11 | b |
| roots.using_6_applications | 3 | 3 | 2 | b |
| roots.using_11_applications | 1 | 0 | 0 | b |
| roots.using_13_applications | 1 | 1 | 1 | equal |
| roots.using_9_applications | 0 | 1 | 1 | b |

### plain-fire1

| Recipes: `fire1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 63 | 63 | 63 | equal |
| damage_capped | 63 | 63 | 63 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 63 | 63 | 63 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-fire3

| Recipes: `fire3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 146.7 | 130.5 | 130.5 | b |
| damage_capped | 146.7 | 130.5 | 130.5 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 58 | 40 | 40 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 146.7 | 130.5 | 130.5 | b |
| statuses.burn | 7 | 7 | 7 | equal |
| fields.fire_trail | 38 | 12 | 12 | b |
| roots.with_applications | 58 | 40 | 40 | b |
| roots.using_1_applications | 58 | 40 | 40 | b |

### plain-fire5

| Recipes: `fire5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 308.25 | 221.4 | 219.15 | b |
| damage_capped | 308.25 | 219.9 | 217.65 | b |
| kills | 0 | 1 | 1 | b |
| mana | 0 | 2 | 2 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 1 | 1 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 100 | 52 | 52 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 3 | 3 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 308.25 | 221.4 | 219.15 | b |
| statuses.burn | 7 | 7 | 7 | equal |
| fields.fire_trail | 44 | 10 | 10 | b |
| roots.with_applications | 100 | 52 | 52 | b |
| roots.using_1_applications | 100 | 52 | 52 | b |

### plain-ice1

| Recipes: `ice1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 37.8 | 37.8 | 37.8 | equal |
| damage_capped | 37.8 | 37.8 | 37.8 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.ice | 37.8 | 37.8 | 37.8 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-ice3

| Recipes: `ice3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 86.4 | 86.4 | 86.4 | equal |
| damage_capped | 86.4 | 86.4 | 86.4 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 2 | 2 | 2 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 8 | 8 | 8 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.ice | 86.4 | 86.4 | 86.4 | equal |
| statuses.slow | 8 | 8 | 8 | equal |
| statuses.cold | 8 | 8 | 8 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_1_applications | 8 | 8 | 8 | equal |

### plain-ice5

| Recipes: `ice5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 163.8 | 163.8 | 163.8 | equal |
| damage_capped | 143.4 | 143.4 | 143.4 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 4 | 4 | 4 | equal |
| nova_frozen | 3 | 3 | 3 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 4 | 4 | 4 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.ice | 163.8 | 163.8 | 163.8 | equal |
| statuses.slow | 6 | 6 | 6 | equal |
| statuses.cold | 6 | 6 | 6 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-electric1

| Recipes: `electric1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 64.8 | 64.8 | 64.8 | equal |
| damage_capped | 64.8 | 64.8 | 64.8 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 8 | 8 | 8 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.electric | 64.8 | 64.8 | 64.8 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_1_applications | 8 | 8 | 8 | equal |

### plain-electric3

| Recipes: `electric3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 149.22 | 149.22 | 149.22 | equal |
| damage_capped | 149.22 | 149.22 | 149.22 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 40 | 40 | 40 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 16 | 16 | 16 | equal |
| by_element.electric | 149.22 | 149.22 | 149.22 | equal |
| hops.seker | 16 | 16 | 16 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_5_applications | 8 | 8 | 8 | equal |

### plain-electric5

| Recipes: `electric5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 322.65 | 322.65 | 322.65 | equal |
| damage_capped | 322.65 | 322.65 | 322.65 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 56 | 56 | 56 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 24 | 24 | 24 | equal |
| status_instances | 5 | 5 | 6 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 24 | 24 | 24 | equal |
| by_element.electric | 322.65 | 322.65 | 322.65 | equal |
| statuses.charge | 32 | 32 | 32 | equal |
| hops.seker | 24 | 24 | 24 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_7_applications | 8 | 8 | 8 | equal |

### plain-poison1

| Recipes: `poison1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 63 | 63 | 63 | equal |
| damage_capped | 63 | 63 | 63 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 21 | 21 | 21 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.poison | 63 | 63 | 63 | equal |
| statuses.poison | 7 | 7 | 7 | equal |
| roots.with_applications | 21 | 21 | 21 | equal |
| roots.using_1_applications | 21 | 21 | 21 | equal |

### plain-poison3

| Recipes: `poison3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 144.9 | 151.2 | 144.9 | b |
| damage_capped | 144.9 | 151.2 | 144.9 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 22 | 23 | 22 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.poison | 144.9 | 151.2 | 144.9 | b |
| statuses.poison | 7 | 7 | 7 | equal |
| roots.with_applications | 22 | 23 | 22 | b |
| roots.using_1_applications | 22 | 23 | 22 | b |

### plain-poison5

| Recipes: `poison5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 257.4 | 257.4 | 257.4 | equal |
| damage_capped | 238.8 | 238.8 | 238.8 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 20 | 20 | 20 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 1 | 1 | 1 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.poison | 257.4 | 257.4 | 257.4 | equal |
| statuses.poison | 8 | 8 | 8 | equal |
| roots.with_applications | 20 | 20 | 20 | equal |
| roots.using_1_applications | 20 | 20 | 20 | equal |

### plain-water1

| Recipes: `water1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 37.8 | 37.8 | 37.8 | equal |
| damage_capped | 37.8 | 37.8 | 37.8 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 37.8 | 37.8 | 37.8 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-water3

| Recipes: `water3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 81.9 | 81.9 | 81.9 | equal |
| damage_capped | 81.9 | 81.9 | 81.9 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 2.45 | 2.45 | 2.45 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 81.9 | 81.9 | 81.9 | equal |
| statuses.wet | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-water5

| Recipes: `water5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 188.1 | 188.1 | 188.1 | equal |
| damage_capped | 169.5 | 169.5 | 169.5 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 6 | 6 | 6 | equal |
| applications | 33 | 33 | 33 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 10 | 10 | 10 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 4.675 | 4.675 | 4.675 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 188.1 | 188.1 | 188.1 | equal |
| statuses.wet | 16 | 16 | 16 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_2_applications | 1 | 1 | 1 | equal |
| roots.using_3_applications | 1 | 1 | 1 | equal |
| roots.using_4_applications | 1 | 1 | 1 | equal |
| roots.using_6_applications | 4 | 4 | 4 | equal |

### plain-stone1

| Recipes: `stone1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 63 | 63 | 63 | equal |
| damage_capped | 63 | 63 | 63 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 5 | 5 | 5 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 5 | 5 | 5 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 63 | 63 | 63 | equal |
| roots.with_applications | 5 | 5 | 5 | equal |
| roots.using_1_applications | 5 | 5 | 5 | equal |

### plain-stone3

| Recipes: `stone3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 168.3 | 168.3 | 168.3 | equal |
| damage_capped | 168.3 | 168.3 | 168.3 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 17 | 17 | 17 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 6 | 6 | 6 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 5 | 5 | 5 | equal |
| finite | true | true | true | equal |
| hops.total | 6 | 6 | 6 | equal |
| by_element.physical | 168.3 | 168.3 | 168.3 | equal |
| statuses.shred | 11 | 11 | 11 | equal |
| hops.parça | 6 | 6 | 6 | equal |
| roots.with_applications | 5 | 5 | 5 | equal |
| roots.using_3_applications | 4 | 4 | 4 | equal |
| roots.using_5_applications | 1 | 1 | 1 | equal |

### plain-stone5

| Recipes: `stone5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 321 | 321 | 321 | equal |
| damage_capped | 321 | 321 | 321 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 29 | 29 | 29 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 24 | 24 | 24 | equal |
| status_instances | 4 | 4 | 4 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 5 | 5 | 5 | equal |
| finite | true | true | true | equal |
| hops.total | 12 | 12 | 12 | equal |
| by_element.physical | 321 | 321 | 321 | equal |
| statuses.shred | 17 | 17 | 17 | equal |
| statuses.stun | 17 | 17 | 17 | equal |
| hops.parça | 12 | 12 | 12 | equal |
| roots.with_applications | 5 | 5 | 5 | equal |
| roots.using_3_applications | 1 | 1 | 1 | equal |
| roots.using_5_applications | 1 | 1 | 1 | equal |
| roots.using_7_applications | 3 | 3 | 3 | equal |

### plain-light1

| Recipes: `light1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 64.8 | 64.8 | 64.8 | equal |
| damage_capped | 64.8 | 64.8 | 64.8 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 9 | 9 | 9 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 9 | 9 | 9 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.light | 64.8 | 64.8 | 64.8 | equal |
| roots.with_applications | 9 | 9 | 9 | equal |
| roots.using_1_applications | 9 | 9 | 9 | equal |

### plain-light3

| Recipes: `light3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 168.48 | 168.48 | 168.48 | equal |
| damage_capped | 168.48 | 168.48 | 168.48 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 3 | 3 | 3 | equal |
| applications | 27 | 27 | 27 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 9 | 9 | 9 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 9 | 9 | 9 | equal |
| finite | true | true | true | equal |
| hops.total | 9 | 9 | 9 | equal |
| by_element.light | 168.48 | 168.48 | 168.48 | equal |
| statuses.blind | 18 | 18 | 18 | equal |
| hops.ışın deler | 9 | 9 | 9 | equal |
| roots.with_applications | 9 | 9 | 9 | equal |
| roots.using_3_applications | 9 | 9 | 9 | equal |

### plain-light5

| Recipes: `light5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 307.881 | 307.881 | 307.2006 | b |
| damage_capped | 300.306 | 300.306 | 299.6256 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 5 | 5 | 5 | equal |
| applications | 29 | 29 | 29 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 20 | 20 | 20 | equal |
| status_instances | 6 | 6 | 6 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 9 | 9 | 9 | equal |
| finite | true | true | true | equal |
| hops.total | 10 | 10 | 10 | equal |
| by_element.light | 307.881 | 307.881 | 307.2006 | b |
| statuses.blind | 18 | 18 | 18 | equal |
| statuses.lit | 18 | 18 | 18 | equal |
| hops.ışın deler | 10 | 10 | 10 | equal |
| roots.with_applications | 9 | 9 | 9 | equal |
| roots.using_3_applications | 8 | 8 | 8 | equal |
| roots.using_5_applications | 1 | 1 | 1 | equal |

### plain-blood1

| Recipes: `blood1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 65.025 | 65.25 | 65.025 | b |
| damage_capped | 65.025 | 65.25 | 65.025 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.blood | 65.025 | 65.25 | 65.025 | b |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-blood3

| Recipes: `blood3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 136.85625 | 137.53125 | 136.85625 | b |
| damage_capped | 136.85625 | 137.53125 | 136.85625 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.blood | 136.85625 | 137.53125 | 136.85625 | b |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-blood5

| Recipes: `blood5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 248.04 | 249.66 | 248.04 | b |
| damage_capped | 247.98 | 249.6 | 247.98 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 7 | 7 | 7 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 7 | 7 | 7 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.blood | 248.04 | 249.66 | 248.04 | b |
| statuses.bleed | 7 | 7 | 7 | equal |
| roots.with_applications | 7 | 7 | 7 | equal |
| roots.using_1_applications | 7 | 7 | 7 | equal |

### plain-meteor1

| Recipes: `meteor1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 64.8 | 64.8 | 64.8 | equal |
| damage_capped | 64.8 | 64.8 | 64.8 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 4 | 4 | 4 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 4 | 4 | 4 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.impact | 64.8 | 64.8 | 64.8 | equal |
| roots.with_applications | 4 | 4 | 4 | equal |
| roots.using_1_applications | 4 | 4 | 4 | equal |

### plain-meteor3

| Recipes: `meteor3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 163.8 | 246.96 | 163.8 | b |
| damage_capped | 163.8 | 246.96 | 163.8 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 6 | 8 | 6 | b |
| applications | 18 | 30 | 18 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 4 | 4 | 4 | equal |
| finite | true | true | true | equal |
| hops.total | 5 | 8 | 5 | b |
| by_element.impact | 163.8 | 246.96 | 163.8 | b |
| hops.parça | 5 | 8 | 5 | b |
| roots.with_applications | 4 | 4 | 4 | equal |
| roots.using_4_applications | 3 | 0 | 3 | b |
| roots.using_6_applications | 1 | 1 | 1 | equal |
| roots.using_8_applications | 0 | 3 | 0 | b |

### plain-meteor5

| Recipes: `meteor5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 288 | 302.4 | 288 | b |
| damage_capped | 278.4 | 292.8 | 278.4 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 8 | 13 | 8 | b |
| applications | 31 | 33 | 31 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 4 | 4 | 4 | equal |
| finite | true | true | true | equal |
| hops.total | 4 | 5 | 4 | b |
| by_element.impact | 288 | 302.4 | 288 | b |
| hops.parça | 4 | 5 | 4 | b |
| roots.with_applications | 4 | 4 | 4 | equal |
| roots.using_7_applications | 1 | 0 | 1 | b |
| roots.using_8_applications | 3 | 1 | 3 | b |
| roots.using_2_applications | 0 | 1 | 0 | b |
| roots.using_10_applications | 0 | 1 | 0 | b |
| roots.using_13_applications | 0 | 1 | 0 | b |

### plain-volcano1

| Recipes: `volcano1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 61.2 | 61.2 | 61.2 | equal |
| damage_capped | 61.2 | 61.2 | 61.2 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 4 | 4 | 4 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 4 | 4 | 4 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.lava | 61.2 | 61.2 | 61.2 | equal |
| roots.with_applications | 4 | 4 | 4 | equal |
| roots.using_1_applications | 4 | 4 | 4 | equal |

### plain-volcano3

| Recipes: `volcano3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 165.6 | 165.6 | 165.6 | equal |
| damage_capped | 165.6 | 165.6 | 165.6 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 2 | 2 | 2 | equal |
| applications | 16 | 16 | 16 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.lava | 165.6 | 165.6 | 165.6 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_2_applications | 8 | 8 | 8 | equal |

### plain-volcano5

| Recipes: `volcano5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 315.45 | 328.05 | 324.9 | b |
| damage_capped | 315.45 | 328.05 | 324.9 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 2 | 2 | 2 | equal |
| applications | 27 | 31 | 30 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.lava | 315.45 | 328.05 | 324.9 | b |
| fields.lava_pool | 8 | 5 | 6 | b |
| roots.with_applications | 19 | 23 | 22 | b |
| roots.using_1_applications | 11 | 15 | 14 | b |
| roots.using_2_applications | 8 | 8 | 8 | equal |

### plain-golem1

| Recipes: `golem1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 64.8 | 57.6 | 64.8 | b |
| damage_capped | 64.8 | 57.6 | 64.8 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 9 | 8 | 9 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 9 | 8 | 9 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 64.8 | 57.6 | 64.8 | b |
| roots.with_applications | 9 | 8 | 9 | b |
| roots.using_1_applications | 9 | 8 | 9 | b |

### plain-golem3

| Recipes: `golem3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 138.6 | 118.8 | 138.6 | b |
| damage_capped | 138.6 | 118.8 | 138.6 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 14 | 12 | 14 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 14 | 12 | 14 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 138.6 | 118.8 | 138.6 | b |
| roots.with_applications | 14 | 12 | 14 | b |
| roots.using_1_applications | 14 | 12 | 14 | b |

### plain-golem5

| Recipes: `golem5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 315 | 270 | 315 | b |
| damage_capped | 285 | 255 | 285 | b |
| kills | 2 | 1 | 2 | b |
| mana | 4 | 2 | 4 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 2 | 1 | 2 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 14 | 12 | 14 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 14 | 12 | 14 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 315 | 270 | 315 | b |
| roots.with_applications | 14 | 12 | 14 | b |
| roots.using_1_applications | 14 | 12 | 14 | b |

### plain-hive1

| Recipes: `hive1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 59.85 | 59.85 | 59.85 | equal |
| damage_capped | 59.85 | 59.85 | 59.85 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 19 | 19 | 19 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 19 | 19 | 19 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 59.85 | 59.85 | 59.85 | equal |
| roots.with_applications | 19 | 19 | 19 | equal |
| roots.using_1_applications | 19 | 19 | 19 | equal |

### plain-hive3

| Recipes: `hive3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 135 | 130.5 | 135 | b |
| damage_capped | 133.5 | 129 | 133.5 | b |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 30 | 29 | 30 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 30 | 29 | 30 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 135 | 130.5 | 135 | b |
| roots.with_applications | 30 | 29 | 30 | b |
| roots.using_1_applications | 30 | 29 | 30 | b |

### plain-hive5

| Recipes: `hive5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 356.4 | 340.2 | 356.4 | b |
| damage_capped | 353.4 | 337.2 | 353.4 | b |
| kills | 2 | 2 | 2 | equal |
| mana | 4 | 4 | 4 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 2 | 2 | 2 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 44 | 42 | 44 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 45 | 43 | 45 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 356.4 | 340.2 | 356.4 | b |
| roots.with_applications | 44 | 42 | 44 | b |
| roots.using_1_applications | 44 | 42 | 44 | b |

### plain-mana1

| Recipes: `mana1`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 32.4 | 32.4 | 32.4 | equal |
| damage_capped | 32.4 | 32.4 | 32.4 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 19.44 | 19.44 | 19.44 | equal |
| mana_siphon | 19.44 | 19.44 | 19.44 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 8 | 8 | 8 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 32.4 | 32.4 | 32.4 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_1_applications | 8 | 8 | 8 | equal |

### plain-mana3

| Recipes: `mana3`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 72 | 72 | 72 | equal |
| damage_capped | 72 | 72 | 72 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 51.75 | 51.75 | 51.75 | equal |
| mana_siphon | 42.75 | 42.75 | 42.75 | equal |
| mana_mark | 9 | 9 | 9 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 8 | 8 | 8 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 72 | 72 | 72 | equal |
| statuses.mana_mark | 8 | 8 | 8 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_1_applications | 8 | 8 | 8 | equal |

### plain-mana5

| Recipes: `mana5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 158.4 | 158.4 | 158.4 | equal |
| damage_capped | 158.4 | 158.4 | 158.4 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 115.995 | 115.995 | 115.995 | equal |
| mana_siphon | 74.415 | 74.415 | 74.415 | equal |
| mana_mark | 41.58 | 41.58 | 41.58 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 8 | 8 | 8 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 14 | 14 | equal |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 158.4 | 158.4 | 158.4 | equal |
| statuses.mana_mark | 8 | 8 | 8 | equal |
| roots.with_applications | 8 | 8 | 8 | equal |
| roots.using_1_applications | 8 | 8 | 8 | equal |

### shuffle-0

| Recipes: `volcano5{lava_blob:[fire3,electric3,ice2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### shuffle-1

| Recipes: `volcano5{lava_blob:[fire3,ice2,electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### shuffle-2

| Recipes: `volcano5{lava_blob:[electric3,fire3,ice2]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### shuffle-3

| Recipes: `volcano5{lava_blob:[electric3,ice2,fire3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### shuffle-4

| Recipes: `volcano5{lava_blob:[ice2,fire3,electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### shuffle-5

| Recipes: `volcano5{lava_blob:[ice2,electric3,fire3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 777.990209 | 746.472915 | 795.445082 | b |
| damage_capped | 704.029481 | 720 | 710.419481 | b |
| kills | 5 | 6 | 5 | b |
| mana | 10 | 12 | 10 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 5 | b |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 7 | 7 | 7 | equal |
| applications | 90 | 73 | 89 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 26 | 24 | 28 | b |
| status_instances | 10 | 12 | 10 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 9.55 | 14 | b |
| host_attacks | 8 | 7 | 8 | b |
| finite | true | true | true | equal |
| hops.total | 15 | 13 | 16 | b |
| by_element.lava | 509.138597 | 489.884054 | 529.426339 | b |
| by_element.fire | 131.07856 | 116.402656 | 128.24569 | b |
| by_element.ice | 65.26092 | 66.403992 | 65.26092 | b |
| by_element.electric | 72.512133 | 73.782213 | 72.512133 | b |
| statuses.burn | 19 | 19 | 20 | b |
| statuses.slow | 19 | 19 | 20 | b |
| hops.lav topu düşmandan düşmana zıplayarak | 15 | 13 | 16 | b |
| fields.lava_pool | 6 | 4 | 5 | b |
| fields.fire_trail | 36 | 4 | 8 | b |
| roots.with_applications | 55 | 39 | 52 | b |
| roots.using_1_applications | 47 | 32 | 44 | b |
| roots.using_2_applications | 1 | 0 | 0 | b |
| roots.using_5_applications | 2 | 1 | 1 | b |
| roots.using_6_applications | 4 | 3 | 5 | b |
| roots.using_7_applications | 1 | 2 | 1 | b |
| roots.using_4_applications | 0 | 1 | 0 | b |
| roots.using_3_applications | 0 | 0 | 1 | b |

### deep3

| Recipes: `fire5{burn:[electric5{chain:[ice5{freeze:[poison4]}]}]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 720.171191 | 754.907619 | 707.106766 | b |
| damage_capped | 694.453165 | 720 | 693.373457 | b |
| kills | 5 | 6 | 4 | b |
| mana | 10 | 12 | 8 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 4 | b |
| frozen | 15 | 15 | 15 | equal |
| nova_frozen | 10 | 10 | 10 | equal |
| shards | 2 | 2 | 2 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 9 | 9 | 9 | equal |
| applications | 151 | 156 | 151 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 129 | 132 | 136 | b |
| status_instances | 23 | 21 | 23 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 13.4 | 14 | b |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 26 | 25 | 27 | b |
| by_element.fire | 346.05 | 362.25 | 329.85 | b |
| by_element.electric | 260.092849 | 277.285585 | 255.832067 | b |
| by_element.ice | 79.092329 | 79.092329 | 85.144993 | b |
| by_element.poison | 34.936013 | 36.279706 | 36.279706 | b |
| statuses.burn | 28 | 28 | 30 | b |
| statuses.charge | 59 | 61 | 60 | b |
| statuses.slow | 22 | 22 | 24 | b |
| statuses.cold | 22 | 22 | 24 | b |
| statuses.poison | 7 | 7 | 7 | equal |
| hops.durum yandakine atlayarak | 23 | 22 | 24 | b |
| hops.buz parçası düşer | 3 | 3 | 3 | equal |
| fields.fire_trail | 62 | 13 | 13 | b |
| roots.with_applications | 99 | 104 | 95 | b |
| roots.using_1_applications | 88 | 94 | 84 | b |
| roots.using_2_applications | 3 | 1 | 1 | b |
| roots.using_6_applications | 2 | 2 | 2 | equal |
| roots.using_7_applications | 4 | 4 | 4 | equal |
| roots.using_8_applications | 1 | 1 | 1 | equal |
| roots.using_9_applications | 1 | 1 | 1 | equal |
| roots.using_3_applications | 0 | 1 | 1 | b |
| roots.using_5_applications | 0 | 0 | 1 | b |

### deep4

| Recipes: `fire5{burn:[electric5{chain:[ice5{freeze:[poison4{poison_tick:[blood2]}]}]}]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 723.189871 | 743.969443 | 711.395463 | b |
| damage_capped | 694.453165 | 720 | 695.544736 | b |
| kills | 5 | 6 | 4 | b |
| mana | 10 | 12 | 8 | b |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 5 | 6 | 4 | b |
| frozen | 12 | 11 | 11 | b |
| nova_frozen | 8 | 7 | 7 | b |
| shards | 2 | 2 | 2 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 8 | 8 | 8 | equal |
| applications | 145 | 151 | 145 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 135 | 138 | 137 | b |
| status_instances | 25 | 23 | 25 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 14 | 13.4 | 14 | b |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 25 | 25 | 26 | b |
| by_element.fire | 342.45 | 356.4 | 321.75 | b |
| by_element.electric | 250.847185 | 259.011985 | 255.038449 | b |
| by_element.ice | 79.092329 | 76.969966 | 76.969966 | b |
| by_element.poison | 30.904934 | 36.279706 | 37.623398 | b |
| by_element.blood | 19.895423 | 15.307786 | 20.01365 | b |
| statuses.burn | 28 | 27 | 27 | b |
| statuses.charge | 58 | 59 | 59 | b |
| statuses.slow | 21 | 21 | 21 | equal |
| statuses.cold | 21 | 21 | 21 | equal |
| statuses.poison | 5 | 5 | 5 | equal |
| statuses.bleed | 11 | 13 | 13 | b |
| hops.durum yandakine atlayarak | 22 | 22 | 23 | b |
| hops.buz parçası düşer | 3 | 3 | 3 | equal |
| fields.fire_trail | 62 | 13 | 13 | b |
| roots.with_applications | 96 | 102 | 95 | b |
| roots.using_1_applications | 87 | 92 | 84 | b |
| roots.using_2_applications | 1 | 2 | 3 | b |
| roots.using_6_applications | 2 | 2 | 2 | equal |
| roots.using_7_applications | 4 | 5 | 5 | b |
| roots.using_8_applications | 2 | 1 | 1 | b |

### summon-loop-volcano

| Recipes: `volcano5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 315.45 | 328.05 | 324.9 | b |
| damage_capped | 315.45 | 328.05 | 324.9 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 2 | 2 | 2 | equal |
| applications | 27 | 31 | 30 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 21 | 21.05 | 21.05 | b |
| host_attacks | 8 | 8 | 8 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.lava | 315.45 | 328.05 | 324.9 | b |
| fields.lava_pool | 8 | 5 | 6 | b |
| roots.with_applications | 19 | 23 | 22 | b |
| roots.using_1_applications | 11 | 15 | 14 | b |
| roots.using_2_applications | 8 | 8 | 8 | equal |

### summon-loop-golem

| Recipes: `golem5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 405 | 382.5 | 405 | b |
| damage_capped | 405 | 382.5 | 405 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 18 | 17 | 18 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 21 | 21.05 | 21.05 | b |
| host_attacks | 18 | 17 | 18 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 405 | 382.5 | 405 | b |
| roots.with_applications | 18 | 17 | 18 | b |
| roots.using_1_applications | 18 | 17 | 18 | b |

### summon-loop-hive

| Recipes: `hive5`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 502.2 | 494.1 | 502.2 | b |
| damage_capped | 502.2 | 494.1 | 502.2 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 62 | 61 | 62 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 21 | 21.05 | 21.05 | b |
| host_attacks | 62 | 61 | 62 | b |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 502.2 | 494.1 | 502.2 | b |
| roots.with_applications | 62 | 61 | 62 | b |
| roots.using_1_applications | 62 | 61 | 62 | b |

### same-status-two-towers

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 5.4 | 5.4 | 5.4 | equal |
| damage_capped | 5.4 | 5.4 | 5.4 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 2 | 2 | 2 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 1 | 1 | 1 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 5.4 | 5.4 | 5.4 | equal |
| statuses.burn | 2 | 2 | 2 | equal |
| roots.with_applications | 2 | 2 | 2 | equal |
| roots.using_1_applications | 2 | 2 | 2 | equal |

### forced-move-bleed

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 12.834 | 12.834 | 12.834 | equal |
| damage_capped | 12.834 | 12.834 | 12.834 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 1 | 1 | 1 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0.35 | 0.35 | 0.35 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 11.7 | 11.7 | 11.7 | equal |
| by_element.blood | 1.134 | 1.134 | 1.134 | equal |
| statuses.wet | 1 | 1 | 1 | equal |
| statuses.bleed | 1 | 1 | 1 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_1_applications | 1 | 1 | 1 | equal |

### forced-move-origin

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 21.42 | 21.42 | 21.42 | equal |
| damage_capped | 21.42 | 21.42 | 21.42 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 2 | 2 | 2 | equal |
| applications | 2 | 2 | 2 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0.35 | 0.35 | 0.35 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 11.7 | 11.7 | 11.7 | equal |
| by_element.electric | 9.72 | 9.72 | 9.72 | equal |
| statuses.wet | 1 | 1 | 1 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_2_applications | 1 | 1 | 1 | equal |

### push-chain-stale-position

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 18.18 | 18.18 | 18.18 | equal |
| damage_capped | 18.18 | 18.18 | 18.18 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 1 | 1 | 1 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0.35 | 0.35 | 0.35 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.water | 11.7 | 11.7 | 11.7 | equal |
| by_element.electric | 6.48 | 6.48 | 6.48 | equal |
| statuses.wet | 1 | 1 | 1 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_1_applications | 1 | 1 | 1 | equal |

### boundary-pierce

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 18.72 | 11.7 | 11.7 | b |
| damage_capped | 18.72 | 11.7 | 11.7 | b |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 0 | 0 | b |
| max_status_gen | 1 | 0 | 0 | b |
| max_budget_used | 3 | 1 | 1 | b |
| applications | 3 | 1 | 1 | b |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 1 | 0 | 0 | b |
| status_instances | 2 | 1 | 1 | b |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 1 | 0 | 0 | b |
| by_element.light | 18.72 | 11.7 | 11.7 | b |
| statuses.blind | 2 | 1 | 1 | b |
| hops.ışın deler | 1 | 0 | 0 | b |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_3_applications | 1 | 0 | 0 | b |
| roots.using_1_applications | 0 | 1 | 1 | b |

### trail-spurious-cell-drop

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 0 | 0 | 0 | equal |
| damage_capped | 0 | 0 | 0 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| statuses.burn | 1 | 1 | 1 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |

### frozen-death-shards

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 931.118299 | 931.118299 | 931.118299 | equal |
| damage_capped | 32.118299 | 32.118299 | 32.118299 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2 | 2 | 2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 1 | 1 | 1 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 1 | 1 | 1 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 10 | 10 | 10 | equal |
| applications | 10 | 10 | 10 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 6 | 6 | 6 | equal |
| by_element.physical | 900 | 900 | 900 | equal |
| by_element.ice | 18 | 18 | 18 | equal |
| by_element.electric | 13.118299 | 13.118299 | 13.118299 | equal |
| statuses.cold | 3 | 3 | 3 | equal |
| hops.parça sekerek | 4 | 4 | 4 | equal |
| hops.buz parçası hedef arayıp seker | 2 | 2 | 2 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_10_applications | 1 | 1 | 1 | equal |

### siphon-lethal-mana1

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 4.05 | 4.05 | 4.05 | equal |
| damage_capped | 1 | 1 | 1 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2.6 | 2.6 | 2.6 | equal |
| mana_siphon | 0.6 | 0.6 | 0.6 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 1 | 1 | 1 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 4.05 | 4.05 | 4.05 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_1_applications | 1 | 1 | 1 | equal |

### siphon-lethal-mana3

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 9 | 9 | 9 | equal |
| damage_capped | 1 | 1 | 1 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2.75 | 2.75 | 2.75 | equal |
| mana_siphon | 0.75 | 0.75 | 0.75 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 1 | 1 | 1 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 1 | 1 | 1 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 9 | 9 | 9 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_1_applications | 1 | 1 | 1 | equal |

### siphon-tick

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 3.7206 | 3.7206 | 3.7206 | equal |
| damage_capped | 3.7206 | 3.7206 | 3.7206 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 1.607299 | 1.607299 | 1.607299 | equal |
| mana_siphon | 1.607299 | 1.607299 | 1.607299 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 1 | 1 | 1 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 1 | 1 | 1 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 2.7 | 2.7 | 2.7 | equal |
| by_element.arcane | 1.0206 | 1.0206 | 1.0206 | equal |
| statuses.burn | 1 | 1 | 1 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_1_applications | 1 | 1 | 1 | equal |

### mark-economics

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 39.7 | 39.7 | 39.7 | equal |
| damage_capped | 30.7 | 30.7 | 30.7 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 11.21 | 11.21 | 11.21 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 9.21 | 9.21 | 9.21 | equal |
| stones | 3 | 3 | 3 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 1 | 1 | 1 | equal |
| max_status_gen | 1 | 1 | 1 | equal |
| max_budget_used | 3 | 3 | 3 | equal |
| applications | 3 | 3 | 3 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 1 | 1 | 1 | equal |
| status_instances | 3 | 3 | 3 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 1 | 1 | 1 | equal |
| by_element.physical | 29.7 | 29.7 | 29.7 | equal |
| by_element.fire | 10 | 10 | 10 | equal |
| statuses.mana_mark | 1 | 1 | 1 | equal |
| statuses.shred | 2 | 2 | 2 | equal |
| hops.parça | 1 | 1 | 1 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_3_applications | 1 | 1 | 1 | equal |

### budget-dense-64

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 771.74407 | 771.74407 | 771.74407 | equal |
| damage_capped | 771.74407 | 771.74407 | 771.74407 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 2 | 2 | 2 | equal |
| max_status_gen | 8 | 8 | 8 | equal |
| max_budget_used | 16 | 16 | 16 | equal |
| applications | 107 | 107 | 107 | equal |
| rejected_events | 17 | 15 | 15 | b |
| spread_status | 138 | 138 | 138 | equal |
| status_instances | 21 | 21 | 21 | equal |
| pushed_tiles | 1.824178 | 1.824178 | 1.824178 | equal |
| seconds | 4 | 4 | 4 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 17 | 17 | 17 | equal |
| by_element.fire | 188.911804 | 188.911804 | 188.911804 | equal |
| by_element.electric | 131.505257 | 131.505257 | 131.505257 | equal |
| by_element.impact | 85.384067 | 85.384067 | 85.384067 | equal |
| by_element.ice | 20.095634 | 20.095634 | 20.095634 | equal |
| by_element.physical | 6.091242 | 6.091242 | 6.091242 | equal |
| by_element.water | 18.628847 | 18.628847 | 18.628847 | equal |
| by_element.blood | 9.387737 | 9.387737 | 9.387737 | equal |
| by_element.poison | 311.739482 | 311.739482 | 311.739482 | equal |
| statuses.burn | 24 | 24 | 24 | equal |
| statuses.charge | 10 | 10 | 10 | equal |
| statuses.slow | 17 | 17 | 17 | equal |
| statuses.poison | 45 | 45 | 45 | equal |
| statuses.bleed | 26 | 26 | 26 | equal |
| statuses.cold | 3 | 3 | 3 | equal |
| statuses.shred | 3 | 3 | 3 | equal |
| statuses.wet | 14 | 14 | 14 | equal |
| hops.mermi sekerek | 3 | 3 | 3 | equal |
| hops.durum yandakine atlayarak | 14 | 14 | 14 | equal |
| roots.with_applications | 64 | 64 | 64 | equal |
| roots.using_1_applications | 56 | 56 | 56 | equal |
| roots.using_5_applications | 7 | 7 | 7 | equal |
| roots.using_16_applications | 1 | 1 | 1 | equal |

### cap-same-node

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 8.1 | 8.1 | 8.1 | equal |
| damage_capped | 8.1 | 8.1 | 8.1 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 3.09 | 3.09 | 3.09 | equal |
| mana_siphon | 3.09 | 3.09 | 3.09 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 2 | 2 | 2 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 8.1 | 8.1 | 8.1 | equal |
| roots.with_applications | 2 | 2 | 2 | equal |
| roots.using_1_applications | 2 | 2 | 2 | equal |

### cap-distinct-towers

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 8.1 | 8.1 | 8.1 | equal |
| damage_capped | 8.1 | 8.1 | 8.1 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 4.86 | 4.86 | 4.86 | equal |
| mana_siphon | 4.86 | 4.86 | 4.86 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 2 | 2 | 2 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 8.1 | 8.1 | 8.1 | equal |
| roots.with_applications | 2 | 2 | 2 | equal |
| roots.using_1_applications | 2 | 2 | 2 | equal |

### cap-next-second

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 8.1 | 8.1 | 8.1 | equal |
| damage_capped | 8.1 | 8.1 | 8.1 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 4.86 | 4.86 | 4.86 | equal |
| mana_siphon | 4.86 | 4.86 | 4.86 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 2 | 2 | 2 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 1 | 1 | 1 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 8.1 | 8.1 | 8.1 | equal |
| roots.with_applications | 2 | 2 | 2 | equal |
| roots.using_1_applications | 2 | 2 | 2 | equal |

### mark-cap-distinct-towers

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 36 | 36 | 36 | equal |
| damage_capped | 36 | 36 | 36 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 7.2 | 7.2 | 7.2 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 7.2 | 7.2 | 7.2 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 36 | 36 | 36 | equal |
| statuses.mana_mark | 2 | 2 | 2 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |

### mark-cap-same-tower

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 36 | 36 | 36 | equal |
| damage_capped | 36 | 36 | 36 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 6.3 | 6.3 | 6.3 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 6.3 | 6.3 | 6.3 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 36 | 36 | 36 | equal |
| statuses.mana_mark | 2 | 2 | 2 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |

### cap-shared-node-channels

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 18 | 18 | 18 | equal |
| damage_capped | 18 | 18 | 18 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 8.325 | 8.325 | 8.325 | equal |
| mana_siphon | 7.875 | 7.875 | 7.875 | equal |
| mana_mark | 0.45 | 0.45 | 0.45 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 2 | 2 | 2 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.arcane | 18 | 18 | 18 | equal |
| statuses.mana_mark | 2 | 2 | 2 | equal |
| roots.with_applications | 2 | 2 | 2 | equal |
| roots.using_1_applications | 2 | 2 | 2 | equal |

### siphon-two-nodes

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 14.103 | 14.103 | 14.103 | equal |
| damage_capped | 14.103 | 14.103 | 14.103 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 6.415467 | 6.415467 | 6.415467 | equal |
| mana_siphon | 6.415467 | 6.415467 | 6.415467 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 1 | 1 | 1 | equal |
| applications | 1 | 1 | 1 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 0 | 0 | 0 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.fire | 9 | 9 | 9 | equal |
| by_element.arcane | 5.103 | 5.103 | 5.103 | equal |
| roots.with_applications | 1 | 1 | 1 | equal |
| roots.using_1_applications | 1 | 1 | 1 | equal |

### mark-overkill

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 900 | 900 | 900 | equal |
| damage_capped | 1 | 1 | 1 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2.3 | 2.3 | 2.3 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0.3 | 0.3 | 0.3 | equal |
| stones | 3 | 3 | 3 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 900 | 900 | 900 | equal |
| statuses.mana_mark | 1 | 1 | 1 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |

### crystal-single-mark

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 900 | 900 | 900 | equal |
| damage_capped | 1 | 1 | 1 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2.3 | 2.3 | 2.3 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0.3 | 0.3 | 0.3 | equal |
| stones | 3 | 3 | 3 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 900 | 900 | 900 | equal |
| statuses.mana_mark | 1 | 1 | 1 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |

### crystal-two-marks

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 900 | 900 | 900 | equal |
| damage_capped | 1 | 1 | 1 | equal |
| kills | 1 | 1 | 1 | equal |
| mana | 2.3 | 2.3 | 2.3 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0.3 | 0.3 | 0.3 | equal |
| stones | 3 | 3 | 3 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 2 | 2 | 2 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| by_element.physical | 900 | 900 | 900 | equal |
| statuses.mana_mark | 2 | 2 | 2 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |

### trail-real-crossing

Direct/rejection probe; exact inputs in harness/cases.json.

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| damage | 0 | 0 | 0 | equal |
| damage_capped | 0 | 0 | 0 | equal |
| kills | 0 | 0 | 0 | equal |
| mana | 0 | 0 | 0 | equal |
| mana_siphon | 0 | 0 | 0 | equal |
| mana_mark | 0 | 0 | 0 | equal |
| stones | 0 | 0 | 0 | equal |
| frozen | 0 | 0 | 0 | equal |
| nova_frozen | 0 | 0 | 0 | equal |
| shards | 0 | 0 | 0 | equal |
| max_gen | 0 | 0 | 0 | equal |
| max_status_gen | 0 | 0 | 0 | equal |
| max_budget_used | 0 | 0 | 0 | equal |
| applications | 0 | 0 | 0 | equal |
| rejected_events | 0 | 0 | 0 | equal |
| spread_status | 0 | 0 | 0 | equal |
| status_instances | 1 | 1 | 1 | equal |
| pushed_tiles | 0 | 0 | 0 | equal |
| seconds | 0 | 0 | 0 | equal |
| host_attacks | 0 | 0 | 0 | equal |
| finite | true | true | true | equal |
| hops.total | 0 | 0 | 0 | equal |
| statuses.burn | 1 | 1 | 1 | equal |
| roots.with_applications | 0 | 0 | 0 | equal |
| fields.fire_trail | 0 | 1 | 1 | b |

### lock-fire-burn

| Recipes: `fire1{burn:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-fire-fire_trail

| Recipes: `fire2{fire_trail:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-ice-chill

| Recipes: `ice1{chill:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-ice-freeze

| Recipes: `ice2{freeze:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-ice-ice_shards

| Recipes: `ice3{ice_shards:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-ice-frost_nova

| Recipes: `ice4{frost_nova:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-electric-chain

| Recipes: `electric1{chain:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-electric-overload

| Recipes: `electric3{overload:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-poison-toxic_stack

| Recipes: `poison1{toxic_stack:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-poison-heal_suppression

| Recipes: `poison2{heal_suppression:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-poison-contagion

| Recipes: `poison3{contagion:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-water-wet

| Recipes: `water1{wet:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-water-push

| Recipes: `water2{push:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-water-wave

| Recipes: `water4{wave:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-stone-armor_shred

| Recipes: `stone1{armor_shred:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-stone-fragments

| Recipes: `stone2{fragments:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-stone-concussion

| Recipes: `stone4{concussion:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-light-dazzle

| Recipes: `light1{dazzle:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-light-pierce

| Recipes: `light2{pierce:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-light-illuminate

| Recipes: `light4{illuminate:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-blood-intensity

| Recipes: `blood1{intensity:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-blood-rupture

| Recipes: `blood3{rupture:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-meteor-meteor_area

| Recipes: `meteor1{meteor_area:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-meteor-meteor_fragments

| Recipes: `meteor2{meteor_fragments:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-meteor-meteor_shower

| Recipes: `meteor4{meteor_shower:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-volcano-splash

| Recipes: `volcano1{splash:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-volcano-wide_eruption

| Recipes: `volcano2{wide_eruption:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-volcano-lava_pool

| Recipes: `volcano3{lava_pool:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-golem-stone_skin

| Recipes: `golem1{stone_skin:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-golem-ground_slam

| Recipes: `golem2{ground_slam:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-hive-brood

| Recipes: `hive1{brood:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-hive-swarm_focus

| Recipes: `hive2{swarm_focus:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-mana-mana_mark

| Recipes: `mana2{mana_mark:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

### lock-mana-crystallize

| Recipes: `mana4{crystallize:[electric3]}`

| Metric | Python | Grid | Replay | Class if different |
|---|---:|---:|---:|---|
| compile error | locked_on_receiver | locked_on_receiver | locked_on_receiver | equal |

