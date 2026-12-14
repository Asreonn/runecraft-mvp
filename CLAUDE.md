# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# RuneCraft — Claude

@AGENTS.md

The imported file is the shared rule set. Read `docs/DECISIONS.md` and keep every
request/status in Turkish in `TODO.md`. Review and merge bounded c1/c2 work from
`work/<task>/`, then remove that copy. This project root is the game; there is no
separate MVP/release tree or exclusive Claude asset directory.

**Start here instead of re-reading the tree:** `docs/CODEMAP.md` lists every script/shader/tool with its own header
comment and public functions (regenerate with `python3 tools/code_map.py` after adding, renaming or re-heading
files). The Architecture section below is the big picture.

## Running things

All Godot runs go through the shared lock (other agents use it too; the PC has crashed under load):
`flock work/locks/godot.lock timeout 1200 nice -n 10 <cmd>`. Long jobs: `tools/bg.sh start NAME SECS -- CMD`,
then `tools/bg.sh wait NAME MAX` (never poll with `pgrep -f`).

- One Godot test file: `bash tests/run.sh -- --only <substring>` (e.g. `--only meteor_graft`); output in
  `tests/artifacts/results.log`. The real total is the last `N/M checks passed` line of the full run's own log.
- GPU suites (what `tests/rendered.sh` runs, one viewport):
  `gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tests/world/run_world.gd -- --lang tr --shots DIR`
  (UI: `tests/ui/run_ui.gd`). Export project-local `XDG_DATA_HOME/CONFIG/CACHE` under `tests/artifacts/` first.
- World generator invariants: `godot --headless --path . --script res://tests/world/validate_worlds.gd -- --seeds 300 --w 64 --h 64 --layout 2`
  (`--layout 1` for the old layout).
- Python reference alone: `python3 tests/python/test_<name>.py`.
- Map composition captures (no HUD, three zooms): `tools/map_overview_shot.gd -- --out DIR --seed N --reveal all|start`.
- Rune/graft review report from the spec: `python3 tools/rune_report.py` → `docs/RUNES_REPORT.md`.
- Delegation: Codex via `CODEX_HOME=$HOME/.codex-account{1,2} codex --no-daemon exec -C work/<task>/repo …`
  (work copy + untouched `repo_base`, task in `work/<task>/TASK.md`, shared rules `work/locks/COMMON.md`);
  agy only through `tools/agy_run.sh`.

## Architecture (big picture)

- **`scripts/game.gd`** is the single game root: wallet, waves/countdown, armory, towers, input, grid indicators,
  and it owns every subsystem (`combat`, `structures`, `merchants`, `artifacts`, `camps`, `lanes`, `campaign`,
  `world_rt`, `vfx`, `hud`, `saves`). Most systems take `game` and read each other through it.
- **Runes are data.** `data/rune_mechanics_v1.json` defines runes, abilities (each = an event/carrier), grade
  stats, graft exports, carriers/coefficients and budgets. `scripts/rune_lib.gd` parses canonical recipes
  (`electric5{chain:[meteor3:meteor_strike]}`) and compiles them to an op tree; `scripts/combat.gd` `run_event`
  executes ops by family (payload vs propagators, `PAYLOAD`/`PROPAGATORS`), `scripts/minis.gd` handles grafted
  summons and their cooldowns. `rules/python/resolver.py` + `sim.py` are the independent reference: any rule
  change goes into both, and Python tests check compiler parity on thousands of recipes. No rune-pair code.
- **World.** `scripts/world/world_gen.gd` builds a pure-data map from a seed (path, rivers, plateaus, forest,
  POIs/structures); `world_builder.gd` + `world/terrain_view.gd` draw it as chunked MultiMeshes (plus a
  view-only detail layer and baked contact shadows); `world/visibility.gd` + `world/fog_view.gd` are the fog;
  `voxel_snap.gd` keeps every placed model on the 0.04 voxel lattice with quarter turns only.
- **Saves regenerate the map from the seed** plus `campaign.run.modifiers`. Generator changes must therefore be
  opt-in flags (e.g. `layout_v2`, set for new runs in `game.gd`); flagless saves and frozen fixtures keep v1.
  The Godot test runner (`tests/run_all.gd fresh_game`) starts games on v1 for that reason; v2 has its own tests.
- **Structures / artifacts.** `scripts/structures.gd` owns POI decisions (runestone, altar, cave, caravan, tribe,
  artifact offers) and exposes `decision_view()`; `ui/structure_decision.gd` only renders it. Run v3 artifacts live in
  `data/artifacts_v3.json` (`scripts/v3_artifacts.gd`: offers only fit the runes in play, `fits`/`runes_in_play`);
  classic runs keep `data/artifacts_v1.json`. Descriptions in `scripts/locale/{en,tr}.json` with `{param}` placeholders.
- **Run v3** (the default mode): every number in `data/run_v3.json` (`scripts/run_v3.gd`): tiers, waves, economy, seals
  (`docs/design/run_v3/SEALS_V2.md`), faith (tree `data/meta/faith_tree_v1.json`, `scripts/meta/faith_tree.gd`).
  Merchants: `scripts/bazaar_v3.gd` + `data/merchants_v4.json` (`docs/design/MERCHANTS_V4.md`).
- **Tower roles.** Every body is `attacker` or `supporter` (`scripts/bodies.gd` role registry; supporters from
  `data/supporter_bodies_v1.json`). Supporters never attack: `scripts/support/` compiles their rune into a damage-free
  SupportProgram (operator table `data/support_projections_v1.json`) and `combat.support` feeds amp / extensions /
  grants / vulnerability / Jolt into the attacker's own events. See `docs/design/supporter/SUPPORTER_V1.md`.
- **VFX** is display only: `scripts/vfx.gd` facade over `scripts/vfx/` (VFX V4: solid 3D facets, `scripts/vfx/facets.gd`,
  graft colours `scripts/vfx/graft_palette.gd`; design `docs/design/vfx/VFX_V4.md`); gameplay callbacks never depend on it.
  The old sprite/flipbook pipeline (`vfx_styles_v1`, packfx, uber particles) is gone.
- **UI** art comes only from the 2D Factory (`tools/asset_factory_2d/`, JSON specs; Penpot retired 2026-11-29, legacy
  exports in `assets/ui/` via `ui/skin.gd` until replaced; what is left is listed in `production/duet/TODO_DUET.md`);
  text through `ui/i18n.gd` with EN/TR parity. **Every player-facing text** is edited through the text book
  `production/text/RUNECRAFT_TEXTS.json` (`python3 tools/text_book.py export|check|import`; glossary
  `production/text/GLOSSARY.md`); edited keys are locked against the text generators (`book_lock.json`).
- **Audio:** SFX V2 is being rebuilt from scratch (`docs/design/audio/SFX_V2.md`, Neon task `work/audio_neon/`); the
  old candidate sounds are rejected.
