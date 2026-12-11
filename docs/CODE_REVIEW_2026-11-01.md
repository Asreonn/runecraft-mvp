# Code review by free models, applied by Claude (2026-11-01)
> Historical: GL-era review snapshot (2026-11-01, v3-save era). Kept as dated history; current decisions in DECISIONS.md.

Four free models reviewed a read-only snapshot of the code (`docs/research/review_v1/`, reports
`review_{core,combat,ui,world}.md`):

| Area | Model |
|---|---|
| Core | DeepSeek v4.1 flash (free) |
| Combat + compiler | Nemotron 3 Ultra 550B (free) |
| UI | MiMo v2.6 flash (free) |
| World, fog, tests | OpenRouter free router |

Claude checked every finding against the code before acting. Wrong findings are listed with the reason. Nothing
changes a design decision, the Godot ↔ Python rules or the save format; v3 saves stay compatible.

## Applied

| # | Finding | Change | Proof |
|---|---|---|---|
| core 1 | **Real bug.** Right-click never sent the scout wisp: the HUD's world catcher consumed the click, so the wisp branch in `game._unhandled_input` was unreachable. The test called the API directly and hid it. | One owner for world clicks, `game.world_click(button, screen_pos)`, used by `ui/world_input.gd` and `_unhandled_input` | New check in `tests/world/run_world.gd` pushes a real right-click through the viewport. It **fails without the fix** (checked) and passes with it at 720p, 1080p, 21:9 and portrait. |
| core 2 | ~270 lines of demo / capture / economy-probe / save-test code inside the game hub | Moved to `scripts/dev/session_modes.gd`; `game.gd` 1323 → 1061 lines. The demo skips its towers instead of indexing out of range when too few spots are explored. | demo, `--econ` and `--uishots` runs; economy numbers identical |
| core 4 | Saving truncated the old file before writing and ignored write errors | Atomic save: write `.tmp`, check the error, rename | `tests/test_save_robust.gd` |
| core 5 | "Valid-looking but wrong" saves passed `check()`: a tower without a cell, a v3 save without `world`, a too-large inventory, a non-dict craft table | All rejected before anything changes | 6 rejection checks |
| core 6 | A load with no buildable cell, a full inventory and a full craft table could drop a tower's rune | The rune goes to the inventory, then the craft output, then the craft base, then `unplaced_runes`, which `all_items()` and the test census count | Conservation check in `test_save_robust.gd` |
| core 7 | Buildable cells were hand-maintained in five places | `world_builder.base_buildable / release_cell / refresh_buildable`, plus one build predicate `game.can_place()` for the ghost, the preview and building | Suite |
| core 8 | With the Menu tab open, Space or 1/2/3 restarted the simulation behind the paused menu | Speed keys only change the speed while the menu owns the pause, and Space is ignored. One predicate (`time_mult()`) drives `_process`. | Suite, UI test |
| core 9 | The build-mode coverage overlay was rebuilt and serialised every frame | Cached by a tower signature; the overlay accepts a signature | UI test |
| core 10 | Every tower's damage log grew for the whole session | Pruned at the writer; removed on sale and on clear | Suite (ownership tests read it) |
| core 11 | Dead `game.describe()` and its unbounded cache | Removed | grep, suite |
| core 13 | A failed scene reload left the static `pending_load` behind for the next scene | Cleared, reported, returns false | Suite |
| combat 1, 2, 3, 6 | Hot path allocated filtered copies; every damage scanned all enemies × statuses for Mana marks | `nearest()` and the mark scan iterate in place; the mark scan is skipped while no mark exists (`marks_live`); one-pass event split; stable bucket order | Economy probe **identical** before / after (mana3, mana5, fire3+mana5, 8 waves) |
| ui 1 | `hud.gd` was 1105 lines | Split by composition: `hud_status`, `hud_pages`, `hud_tower_card`, `hud_tooltip`, `hud_craft_page`, `hud_widgets`. `hud.gd` keeps every public member and forwarders → **470 lines** | UI test 66/66 at 1280×720, 1920×1080, 2560×1080, 1440×1080 and in TR; `--uishots` captures look the same |
| ui 4, 5, 8 | Text, theme overrides and the spark layer were redone every frame | Updated only on change; `remaining()` and `wave_plan_count()` no longer allocate | UI test |
| ui 6 | The world drag hint was hard-coded English | `drop_tower_socket` / `drop_tower_swap` in EN / TR | UI test TR |
| ui 10, 12, 13, 14 | `_badge` twice; dead `_ab`, `keep_selection`, `i18n.has`, `panel_9slice` | `ui/widgets.gd badge()`; dead code removed | UI test |
| world 7, 9 | `world_gen._inside` duplicated `MapGen._inside`; terrain chunks uploaded instance by instance | Reuses `MapGen._inside`; one MultiMesh buffer upload per mesh group | 300/300 seeds; captures unchanged |

## Rejected (the finding was wrong)

- **combat 8** "use `sort_custom`, it is stable": it is not stable in Godot. That was exactly parity bug C1
  (fixed earlier today).
- **combat 11** "`e.st.keys()` is a live view, erasing while iterating is unsafe": `keys()` returns a copy.
- **combat 13** "`ceili` vs `math.ceil` parity risk": both round up identically.
- **combat 9, 10**: the "duplicated" host-op selection and the `_op_json` key sort are both needed. The sort keeps
  JSON parity with Python's sorted keys.
- **combat 1, as proposed** (cache `alive()` across a frame): tests and death effects flip `alive` within a frame,
  so the cache would go stale. The allocation-free equivalent above was used instead.
- **world 1** "replace wall-clock waits with `create_timer`": that is also wall-clock. The waits only cover
  rendering; game state in the tests is driven step by step.
- **world 6** "fog shader and script reveal time can drift": the script already sets the shader uniform from its
  constant.

## Deferred (valid, not done in this pass)

- **ui 2, 3, 7**: a rune-move revision counter so `refresh()` stops serialising the craft table on every
  `changed`. Medium risk: every rune mutation must bump it.
- **ui 9, 11**: reuse the HUD widget helpers in `craft_table.gd`, and share the RichTextLabel setup.
- **core 3**: a build / indicator controller out of `game.gd`. The predicate is shared now; the move is not done.
- **core 12**: one grid / coordinate module (`TILE`, `LEVEL_H`, cell ↔ world) instead of literals in nine files.
  Wide churn.
- **world 2, 4, 5, 8**: reuse chunk nodes and rebuild per cell instead of per chunk. Measured costs are already
  low (`docs/WORLD_FOG.md`).

## Results after the changes

- Godot suite **1495/1495**.
  - 1477 before, plus 18 new checks: semi-valid saves, atomic save, no rune lost.
- Python **136/136**.
- UI test **66/66** at four sizes and in TR.
- World **45/45** at 1920×1080 and 1080×1920, 300/300 seeds.
- Economy probe identical.
- Line counts: `game.gd` 1323 → 1061, `hud.gd` 1105 → 470. The code moved into named modules.
