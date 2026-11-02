# RuneCraft towers and passive runes — implementation report

Implemented in `repo/`, against the supplied `repo_base/`. No commits were made. No approved art or Python
reference was changed. The compiler and mechanics JSON remain byte-identical; their hashes are recorded in
[evidence/protected-files.sha256](evidence/protected-files.sha256). All non-`ui` locale sections are unchanged.

## Files and behavior

| Files | Result |
|---|---|
| `data/towers_v1.json`, `scripts/towers.gd` | Six classes, five rarities, slot counts, both pack-weight tables, ten passives with five fixed tiers, prices; independent seeded rarity/stat/pack streams; pure deep-copy modifiers, nested slot traversal, highest-tier selection and no-effect detection. |
| `scripts/tower.gd` | Single, volley, splash, nova, focus ramp and path-trap handlers; native summon/meteor delivery retained; class/rarity multipliers, Echo attack counting, Momentum and persistent Blood Oath. Traps expire and are cleaned up on rune removal/sale. |
| `scripts/combat.gd`, `scripts/minis.gd` | Echo repeats graft subtrees; kill ownership drives Blood Oath and Harvest; live Swift Decay clocks for existing statuses; expanded fields/trails; threshold-one events and threshold damage; class multipliers on mini attacks. |
| `scripts/rune_store.gd`, `scripts/game.gd` | Transactional passive equip/swap/remove/combine, pack purchase, selected-class builds with seeded rarity, matching build-range preview, capacity-checked sale returning the rune and all passives. Cross-type socket/graft operations are rejected. |
| `ui/hud_towers.gd`, `ui/hud_pages.gd`, `ui/hud_tower_card.gd` | Six class buttons with the selected class highlighted and named, passive-pack purchase, compact class/rarity/roll line and native-delivery explanation. New UI stays outside `hud.gd`, whose line count remains 468. |
| `ui/tower_ring.gd`, `ui/slot.gd`, `ui/rune_icon.gd`, `ui/hud_tooltip.gd` | Rarity-sized passive drop slots and drag-out, class/rarity plate, invalid rim and explanatory no-effect tooltip, tier light plus dark square and localized abbreviation. Only existing Penpot textures/fonts are reused. |
| `ui/hud_craft_page.gd`, `ui/craft_table.gd`, `ui/world_input.gd`, `ui/hud.gd` | Passive selection/details and drag-combine; passive items cannot become a rune, craft base or graft. |
| `scripts/locale/en.json`, `scripts/locale/tr.json` | New strings exclusively in `ui`; existing rune and ability names are unchanged. |
| `scripts/save_system.gd` | Save v4; validation of class, rarity, exact bounded rolls, passive ids/integer tiers, slot counts, serials and Blood Oath; v3 neutral migration; saved recovery items and future purchase/build streams. |
| `tools/sandbox.gd`, `docs/SANDBOX.md` | Experiment class/rarity/passive inputs, validation and per-tower report fields. |
| `tests/test_towers.gd`, `tests/ui/run_ui.gd` | Determinism, bounds, classes, nested modifiers, no-effect detection, runtime counters/clocks, combining and transactional failures, v4/v3 saves; actual viewport drag into/out of the ring. |
| `tests/world/run_world.gd` | Existing world-save assertion now checks the current save version rather than hardcoding v3; no other world-test logic changed. |
| `docs/PROJECT_OVERVIEW.md`, `docs/TOWERS_AND_PASSIVES.md` | Updated architecture/file map and implementation decisions. |

The complete changed-file list is [evidence/changed-files.txt](evidence/changed-files.txt): **28 source/doc files**.

## Decisions

- Neutral default/old towers have `rolls: {}` and retain their historical behavior. Explicit new builds use the
  selected class's authored bonuses and seeded rarity/stat rolls. This resolves the contract's neutral-default
  requirement alongside Sharpshooter's listed attack/range bonuses.
- Provisional data-driven prices: passive pack **40 mana**; combines **4/8/12/16 mana** for source tiers 1–4.
- Bleed already uses movement distance rather than a timed tick. Swift Decay accelerates both its damage and
  move-graft distance clock; burn/poison use shorter time intervals. Durations stay unchanged. Default clocks keep
  their original one-tick-per-step behavior. Global hit power retains the existing root-event semantics.
- Echo repeats each graft subtree once, including its descendants, instead of doubling again at every nesting
  level. It shares the original event budget and respects existing mini/off-carrier cooldowns. Volley/nova count
  once per attack. Echo and target ramps reset on load; Blood Oath persists.
- Removing Blood Oath preserves earned progress, while the equipped tier limits its active bonus. Harvest adds
  income to the ordinary kill reward. Soul Tether extends mini cooldowns along with lifespan to avoid self-overlap.
- A v4 tower entry missing *all* new tower fields is accepted as a neutral legacy entry, preserving the existing
  robustness fixture. Partial v4 tower state and unknown ids/bad tiers are rejected before mutation.

## Tests and exact results

Godot: `v4.7.2.stable.arch_linux.ed1daf0bf`.

`bash repo/tests/run.sh` — final log: [evidence/invariants.log](evidence/invariants.log).

```text
FILE_RESULT test_towers.gd 953/953
2563/2563 checks passed
SUITE_EXIT_CODE=0
```

All original 1,610 checks pass, plus 953 checks in the new test file. The shell command returns **1** after
shutdown diagnostics, including the following; no script errors or failed assertions occur in this final run.
The harness was not weakened or modified.

```text
ERROR: Pages in use exist at exit in PagedAllocator: N20RasterizerSceneDummy21GeometryInstanceDummyE
ERROR: 2 resources still in use at exit (run with --verbose for details).
HARNESS_ERROR: script or unexpected engine error found in results.log
```

Both requested gamescope commands were attempted (UI and world). They exit **1 before Godot starts**:

```text
failed to find physical device
Failed to create backend.
```

See [evidence/ui-en.log](evidence/ui-en.log) and [evidence/world-gamescope.log](evidence/world-gamescope.log).
There is no usable Vulkan device or installed software Vulkan ICD here. The software-ICD attempt also failed.

Headless input/layout fallback, EN and TR, with an explicitly set 1920×1080 viewport:
[evidence/ui-layout-en.log](evidence/ui-layout-en.log), [evidence/ui-layout-tr.log](evidence/ui-layout-tr.log).
The reproducible wrapper is [evidence/headless_ui.gd](evidence/headless_ui.gd).

```text
UI canvas (1920.0, 1080.0)  window (0, 0)
PASS ui[0x0 en]: shop page: nothing overflows
PASS ui[0x0 en]: drag passive inventory → ring slot
PASS ui[0x0 en]: no-effect tooltip explains the mismatch
PASS ui[0x0 en]: drag passive ring slot → inventory
82/83 checks passed
FAIL ui[0x0 en]: drag inventory → tower in the world sockets the rune: condition was false
PASS ui[0x0 tr]: drag passive inventory → ring slot
PASS ui[0x0 tr]: drag passive ring slot → inventory
82/83 checks passed
```

All six added passive UI assertions pass in both languages, including the slot count, tooltip, invalid rim and
both drag directions. Craft, tower-card, Shop and Menu overflow checks pass. These runs have no script errors.
An untouched baseline copied into `/tmp` also fails the existing world-drop check under the dummy display
(`71/74 checks passed`; [evidence/baseline-ui-headless.log](evidence/baseline-ui-headless.log)).

World fallback: both the implementation and untouched baseline report `41/45 checks passed`; their four failures
are the same two fog/ground renderer assertions, each checked twice. See
[evidence/world-headless.log](evidence/world-headless.log) and
[evidence/baseline-world-headless.log](evidence/baseline-world-headless.log). The supplemental explicit-aspect
wrapper reports `39/45 checks passed`, adding mouse mapping/wisp click failures under the 0×0 dummy display;
see [evidence/world-layout.log](evidence/world-layout.log). These are not renderer acceptance results.

A real 24-second simulation exercised all six classes with rarity/passives:
[evidence/sandbox-classes.json](evidence/sandbox-classes.json),
[evidence/sandbox-classes-report.json](evidence/sandbox-classes-report.json).

```text
SANDBOX kills=18 leaked=0 real_dps=153.5 alive=93.8 gap=0.12 neighbours=24.83 freeze=36 kill_frozen=0 shards=0 chain_hits=150
```

Its per-tower report contains all six class ids, seeded rolls and equipped passives. No sandbox script errors.

## Review patch

[towers_v1.diff](towers_v1.diff) is the unified source diff from `repo_base/` to `repo/`. Generated editor metadata,
caches and test outputs were removed; generated save fixtures were restored to their original baseline bytes.
Evidence remains outside `repo/`. The baseline itself was not modified.

Apply from the target repository root with `patch -p1 < /path/to/towers_v1.diff`.
A dry run and actual application to a temporary baseline copy both succeeded; all 28 changed files then matched
`repo/` byte for byte:

```text
PATCH_DRY_RUN_EXIT=0
PATCH_APPLY_EXIT=0
PATCH_BYTES_MATCH=28/28
```

See [evidence/patch-dry-run.log](evidence/patch-dry-run.log) and
[evidence/patch-apply.log](evidence/patch-apply.log).

## Known gaps

- The requested **real-renderer UI 83/83 and world 45/45 acceptance remains unverified**, because gamescope cannot
  create its backend in this environment. No screenshots or visual acceptance are claimed.
- Godot's dummy renderer still emits shutdown resource diagnostics; the invariant wrapper therefore exits 1
  despite every invariant assertion passing.
- The pack/combine prices are provisional choices, not balance-tuned values. The simulation is evidence of
  working integration, not a balance assessment.
