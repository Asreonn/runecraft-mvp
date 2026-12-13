# RuneCraft headless invariant suite

Copy this `tests/` directory into the game project. The suite changes no gameplay
source and requires Godot 4.7.2, Bash and `awk`. No display, imported editor cache,
Python test framework, network connection or user command-line seed is required.

```sh
bash tests/run.sh
```

Set `GODOT_BIN` to use a different Godot executable. The wrapper redirects XDG
runtime data/config/cache and Godot logs into `tests/artifacts/`, preserving the
player's normal `user://` saves and settings. Do not pass demo, screenshot or
automatic-quit flags. The equivalent direct command is:

```sh
# Use a project-local XDG_DATA_HOME if invoking Godot directly.
godot --headless --path . --script res://tests/run_all.gd
```

Every assertion prints `PASS name` or `FAIL name: detail`. Each test file has a
`FILE_RESULT` line; the last assertion summary is `N/M checks passed`. Assertion
failures return status 1. Parse errors, missing APIs and aborted test functions
also fail. A 180-second watchdog bounds waits. The wrapper additionally rejects
script errors and unexpected engine errors even if Godot exits zero.

The ordinary unmodified headless game also emits `RasterizerSceneDummy` allocator
and RID-allocation leak diagnostics at shutdown. The wrapper leaves these in the
log but excludes only those two exact diagnostic families from its additional
engine-error gate. These messages are independent of the assertion result.

## Coverage

Perf v2 also checks revision routing (`test_perf_v2.gd`): every successful rune
writer, failed moves, money-only updates, shop prices, selection, wave/save state,
in-place tooltips and restoration. `test_perf_vfx.gd` checks idle/dormant VFX,
pause/resume, ribbon cleanup and pending damage-number timers.

The additional CPU-only world regression runs separately (no GPU required):

```sh
XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" \
XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config" \
XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache" \
godot --headless --path . --log-file "$PWD/tests/artifacts/world-pool-engine.log" \
  --script res://tests/world/world_pool_regression.gd
```

It verifies terrain/fog node and MultiMesh identity, exact transform buffers,
independent dirty consumers, small-prop removal, zoom, repeated setup and
hide/restore cycles. This is separate from rendered UI/world acceptance.

| File | Checks |
| --- | --- |
| `test_api.gd` | Required methods and `SAVE_VERSION`; exact top-level ownership census across inventory holes, craft base, pending donors on multiple abilities, output and a tower; duplicates count, nested donors do not count separately. |
| `test_inventory.gd` | Empty/full inventory variants of insertion, empty socket, inventory swap, output socket and swap, unsocket, sale with/without rune, taking output; canonical-recipe conservation, wallet, free slots and released build cells. |
| `test_craft.gd` | Empty/full inventory variants of replacing an existing base, clearing several donors on several abilities, removing a pending donor, splitting a nested graft, combining two grafted runes, adding a donor and crafting; exact-capacity and one-slot-short return boundaries. |
| `test_failures.gd` | Atomic rejection of invalid/same/max-grade/underfunded combines, empty or absent socket sources, absent base, locked graft ability, occupied output, underfunded/empty craft, empty output, invalid/occupied/underfunded building. |
| `test_shop.gd` | All 13 rune IDs, three purchases each: exact quoted charge, exactly one G1 added and increasing price. Full/underfunded purchase rejection. Four buy/sell cycles and an oldest-first sale of five towers check quoted tower cost, increasing next price, original paid-price refund bounds and pricing floor. |
| `test_summons.gd` | Real volcano/golem/hive spawn paths with a real nearby enemy, including hive beetles. Replacement, clearing and sale check group/owner metadata, entity/beetle reset, group cleanup and actual node destruction observed through weak references within a bounded wall-clock window. |
| `test_save.gd` | Fresh-scene JSON serialize/restore and disk save/load; inventory/craft/tower placements, all-items multiset, mana tolerance, stones, castle HP, all rune prices and tower price. Spawning/fighting saves replay the interrupted wave. Corrupt JSON, wrong version and missing file fail without changing snapshot or serialized state. |

`fixtures/validate_recipes.gd` is an optional standalone fixture audit: it verifies
the chosen nested and multi-ability grafts against the existing rune compiler.
It is not discovered as an invariant test.

## Runner design and contract assumptions

- Each `test_*.gd` extends `RefCounted` and exposes `func run(game, t) -> void`.
  The runner discovers every matching file directly under `tests/`, sorts names,
  instantiates `main.tscn`, waits a process frame after `_ready`, and finds the root
  child whose script is `res://scripts/game.gd`. Every file and every stateful
  scenario gets a fresh scene. Finish a test with `t.finish()` so early aborts are
  detectable. Assertion failures do not short-circuit later checks.
- Helpers live in `run_all.gd`; tests use `t.check(condition, name, optional_detail)`.
  `t.invoke` guards method existence and accepted argument count before `callv`.
  Return values must be actual booleans; `void`/null fails the contract.
- Global RNG is reset with `seed(3)` before instantiation. No map coordinate is
  assumed: buildable cells are sorted from `game.wb.buildable`. The suite does
  not use `OS.get_cmdline_user_args` or depend on `game.seed_value`. Mana and stones
  are provisioned directly. Game simulation stays paused except explicit wave
  starts and direct tower spawn steps; real-time cleanup tweens still run.
- `all_items()` is compared against an independent census of every storage
  location. Conservation uses sorted recipe multisets, preserving multiplicity.
  If `all_items()` is missing/wrong-type, that is a **failure**, and a diagnostic
  census fallback lets the remaining behavioral checks expose baseline defects.
  A missing API can never make the suite pass. Missing save methods/signatures
  fail explicitly and their dependent scenarios are not run.
- Atomic-failure snapshots include complete inventory/craft trees, tower
  cell/recipe placements, mana, stones, castle HP, wave state, all prices,
  buildable cells and tower ID counter. They exclude user-facing notification
  text and animation state. Save rejection additionally compares `serialize()`.
- The contract explicitly requires a full-inventory **swap** to fail, even when
  the source inventory slot could hold the old rune. Empty-tower socketing may
  succeed when inventory is full. Replacing a craft base may reuse the slot
  released by its incoming rune; exact-capacity tests require that success.
- Rune-price growth is checked over the first three purchases, below any cap
  documented in the inspected main (there is currently no documented cap).
  No specific multiplier is assumed because the contract provides none.
- Serialization is expected to store `version == SAVE_VERSION`. Explicit
  `save_game(path)` / `load_game(path)` paths point to `res://tests/fixtures/`.
  Round trips run on fresh scenes. At a build screen `wave` counts completed
  waves: an interrupted wave N restores to N-1, so the next start plays N again.
- Summon setup uses current private `_spawn` and tower `step` paths, guarded
  before use. Metadata is never injected by tests. Weak references catch visual
  orphans even when a node lacks its required group or owner metadata.

Generated logs, caches and fixture saves stay in `tests/artifacts/` and
`tests/fixtures/`. A clean copy only needs the `.gd` files, `run.sh` and this
README; fixture directories are created by the runner. Keep raw results when
comparing author changes with the baseline.


## Main-project acceptance entry points

From the game root: `bash tests/python/run.sh` (scenarios, monotonicity, compiler parity), `bash tests/rendered.sh` (gamescope UI/world at six sizes), `bash tools/import_check.sh`, `python3 tools/verify_layout.py`. Outputs stay in `tests/artifacts/`. The migration report records sandbox/host gates and known pre-existing dummy-renderer shutdown leaks; a passing assertion count does not override a failing shell exit.


## AN9–AN10: camp chain, continuous army and contact VFX

`test_enemy_camps.gd` checks one route-nearest camp, five-wave reserves, permanent
front-camp destruction, the final camp's five-wave refill, fog selection, EN/TR
inspector content and v7 save/load both within and across camp boundaries.
`test_army_waves.gd` compares 35 real admitted waves with the measured AM9 baseline
in `fixtures/camp_wave_baseline.json`. It checks counts/kinds, HP, speed and stones,
one source camp, at most three groups (gap >0.6 s), and maximum gap X=0.75 s at
1/60 s on seed 3 without tower-imposed blockages. Frozen/blocked lanes intentionally
wait rather than creating overlapping models.

`test_vfx_sizes.gd` measures all 32 effect profiles on four enemy bodies. Mesh
bounds, maximum pop/sprite/shell expansion, whole-life particle travel, transverse
beam/arc/trail bounds and actual trail length are included. The body radii are
AM9's conservative model footprints converted from tiles to world units. Cosmetic
radius must fit body radius +0.03 world units; true gameplay-area indicators are
reported separately and keep their radius. The particle envelope conservatively
uses full velocity in the horizontal direction plus the mesh bounding sphere;
gravity is vertical. This CPU bound does not prove brightness/readability on a GPU.

`tools/camp_wave_measure.gd` and `tools/vfx_size_measure.gd` emit the same JSON tables
without the suite. Their optional user argument labels output `before` or `after`;
the latter tool accepts a second, read-only script path for a prior VFX source.
`tools/camp_balance_sandbox.gd` inherits the existing combat sandbox, with optional
`--vfx-baseline PATH` to compare cosmetics using identical combat input. The fixture
is `fixtures/camp_vfx_combat.json`. All direct Godot calls must use project-local
XDG directories, the shared lock and timeout required by `work/locks/COMMON.md`.
The normal `tests/run.sh` wrapper already configures XDG.


Kalıcı oyuncu taşıma kabulü (başsız, ortak kilidi araç kendisi yönetir):

```sh
bash tools/bg.sh start player-server-check 1250 -- timeout 1200 nice -n 10 python3 tests/player_server.py --crash --out tests/artifacts/player-server-check
bash tools/bg.sh wait player-server-check 60
```

Altı dalgada bütün gözlem alanlarını eski tekrar oynatma yolu ile karşılaştırır;
boşta kilit, aynı süreç, gerçek çökme, eksik onay, ret, bozuk dosya ve istemci
zaman aşımı kontrollerini de çalıştırır. Çıktı dizini yeni olmalıdır.
Seed 3 ölçümü için `--benchmark --waves 25` eklenir; önce sunucu oturumu
biter, sonra aynı girdiler eski yolda ölçülür. Böylece eski yolun beklemesi
kalıcı sürecin ömür sınırını tüketmez. Her Godot çağrısının kendi sert sınırı
vardır; bu uzun ölçümün dış `bg.sh`/`timeout` sınırını da yeterince büyük tut.

### AP12 headless CPU and outcome regression

`test_crowd_cpu.gd` compares route positions and clearance at corner/bucket
boundaries with the frozen pre-AP12 scanner. Its independent whole-army
swept-core scan uses the current geometric contract on each pre-move snapshot.
Current steering, forced movement, rank rules and conservative saturated cells
have separate invariants. The 900-actor local-candidate guard is independent of
host timing. The timing benchmark reports five samples and their maximum,
including index rebuild, without a wall-clock pass threshold.

The complete 120-row replay uses the live campaign ramp and fixed 50 ms simulation
steps at both speeds. Run it under the shared Godot lock, `nice` and a hard timeout:

```bash
bash tools/bg.sh start crowd-regression 1800 -- flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 1200 nice -n 10 env RUNE_CROWD_EXPECT=tests/fixtures/crowd_cpu_outcomes.json bash tools/crowd_cpu_probe.sh tests/artifacts/cpu_crowd/regression.json
bash tools/bg.sh wait crowd-regression 1750
```

The checked-in outcome fixture was regenerated on 2026-11-05 (BA8) after cooldowns started
carrying their step overshoot and the structures (BB) were merged. The lane speedups of the
same change were checked against the previous fixture first (120/120 rows equal). Totals vs
the previous fixture over the ten builds: kills 6,626 → 6,664, CPU budgets unchanged. It records all event
counters, real damage, kills/leaks, membership observations, step count and a
SHA256 of every step's actors/events. Equality is exact. The additional CPU guard
uses p95 <= 50 ms / max <= 150 ms after the map's first step. The product target
(p95 <= 14 ms / max <= 33 ms at 3x) is reported separately in
`tests/artifacts/cpu_crowd/equality.json`. This is process wall time, including
manual VFX callbacks and HUD work, with no rendered/GPU acceptance.

`RUNE_CROWD_BUILD` / `RUNE_CROWD_WAVE` select diagnostic subsets;
`RUNE_CROWD_RESUME=1` resumes completed rows, and `RUNE_CROWD_SCAN=1` selects
the frozen scanner for baseline diagnostics. The normal equality command requires
all 120 rows. Never refresh the outcome fixture merely to hide a regression;
intentional balance changes need their own reviewed baseline update.

## Balance measurement toolkit (Phase 1)

Headless, serialized, read-only experiments: see [balance_v1/TOOLS.md](../docs/research/balance_v1/TOOLS.md).
Run `bash tools/balance_suite.sh --quick --out tests/artifacts/balance_v1/candidate`;
use `--override FILE.json` for an in-memory candidate and `--full` for the broader sampled grid.
Do not wrap the suite in an outer Godot lock: each engine stage owns that same lock.

`test_ui_inspect.gd` exercises the shared bottom-left camp/enemy/tower card,
visible actor picking, live effective stats/status expiry and death/leak/free/load
selection cleanup in EN/TR. `test_ui_inspect_layout.gd` measures all 12 structure
decision modes in EN/TR at the same six viewports as `rendered.sh`, including
long altar/receipt lists, clipped scrolling and the shared inspector frame.
Its 156 decision measurements (including a single artifact offer) go to `tests/artifacts/ui-inspect/geometry.json`.
These are headless Control geometry tests; GPU appearance remains a host gate.

## Visual v1 coverage and comparisons

`rendered.sh` now runs **24 serial runs**: UI and world, EN/TR, at all six sizes (1920×1080, 1280×720, 1440×1080, 2560×1080, 2560×1440, 1080×1920).
It requires the shared external Godot lock. Output is under
`tests/artifacts/visual_v1/{ui,world}-SIZE-LANG/`; the wrapper returns **77 / HOST_GATE**
when no DRM render device exists, and never substitutes dummy-renderer screenshots.

UI captures use `fixtures/visual_scenarios.gd`: tower → clicked camp → clicked enemy
in a real lane-admitted W25 army (at least 36 actors, live burn/HP), inspector scroll
ends, cave/altar/caravan/runestone/tribe, Seraph, receipt/long receipt, reveal,
three-artifact/single-artifact offers, eight-slot replacement and Artifact Keeper.
Every new view checks frame/action bounds, complete wrapped label lines and scroll
reachability before saving. Camera-effects-off settings are also captured.
`test_visual_coverage.gd` exercises the same scenarios without claiming rendered QA.
`test_visual_v1.gd` checks impulse bounds/settling/settings and bounded cosmetic pools,
including exactly-once projectile delivery under saturated cosmetic admission.
`test_visual_qa.gd` runs the shared world capture assertions at all five actual
viewport aspects, including the portrait castle near view. It also checks that
`fresh_game(true)` freezes simulation before its first awaited engine frame.

World captures use `fixtures/visual_world.gd`: seed/camera-matched castle and camp
contexts at size 14/30 (`*_near_before/after`, `*_far_before/after`), scale 1.5/1.6/1.8,
element/freeze comparisons (`*_effects_before/after`) and calm/impulse/recovered
camera frames. Before-VFX source is retained in
`tests/artifacts/visual_v1/baseline/vfx.gd`; preserve that task artifact for host QA.
`scale-en.json` / `scale-tr.json` report conservative world AABB overlaps and
projected sizes in the real W25 inspector fixture. An AABB overlap is a diagnostic,
not proof that visible voxel geometry intersects or that the art is readable.

For serial GPU timing **after** rendered acceptance, run `bash tools/visual_v1_perf.sh`
under the same lock. It measures the real W25 replay before/after (120 warmup + 780
measured frames each), records wall frame time separately from CPU time, adapter,
peak crowd and exact outcome hashes in `visual_v1/render-perf.json`. Run separately
on iGPU and dGPU, retaining both files. There are no measured GPU numbers on a
host without DRM. Ordinary CPU replay data must never be presented as GPU FPS.

The replay precompiles baseline VFX before creating either scene, seeds before
setup, then freezes the scene before engine frames can advance simulation.
On a host without DRM, the same 900-step loop can verify exact before/after
simulation traces under the shared lock, timeout and `nice`:

```bash
flock /home/asreonn/uwu/Scripts/games/godot/project-TD/work/locks/godot.lock timeout 270 nice -n 10 \
  env XDG_DATA_HOME="$PWD/tests/artifacts/xdg-data" \
  XDG_CONFIG_HOME="$PWD/tests/artifacts/xdg-config" \
  XDG_CACHE_HOME="$PWD/tests/artifacts/xdg-cache" \
  godot --headless --path . --log-file "$PWD/tests/artifacts/visual_v1/replay-engine.log" \
  --script res://tools/visual_v1_perf.gd -- --verify-only --seed 3
```

This writes `visual_v1/perf-replay-verification.json`, with no FPS/frame-time
claims, and preserves the separate host GPU measurement file.
