# RuneCraft — shared project rules

This folder is the main Godot 4.7 game, using GL Compatibility. Read
`docs/DECISIONS.md` first: it overrides older design documents and reports.
Log every user request and its status in **Turkish** in `TODO.md` (`[ ]`, `[~]`,
`[x]`, `[!]`). Keep decisions distinct from proposals and measured results.

## Where work belongs

- `scripts/`, `ui/`, `shaders/`, `data/`, `fonts/`, `assets/`: runtime game.
  Preserve the `res://` layout; GLBs, textures and fonts are loaded at runtime.
- `tests/`: Godot invariants, `ui/`, `world/`, `fixtures/`, Python tests in
  `python/`; generated logs/captures go in `tests/artifacts/`.
- `tools/`: reusable game, sandbox, performance, economy, fog, stress and
  rendering probes. Research tools belong here, results in `docs/research/`.
- `rules/python/`: deterministic rune resolver/compiler/simulator/reference.
- `docs/`: current design, overview, `reports/` and historical `research/`.
  Retain an image only when a document or test uses it.
- `production/`: editable assets, specs, tileset/rune/unit pipelines,
  `ui_design/` legacy UI glyph sources and asset receipts, `mesh_originals/`, exports,
  voxel tools, fixtures and the canonical `skills/rune-voxel-factory/`.
- `work/<task>/`: disposable agent work copies; ignored by Git and Godot.
  Delete a task copy after Claude reviews and merges it.
- `_build/`: migration/sync receipts and handoff evidence, ignored by Git/Godot.

Save every project artifact **inside this project**. Never use `/tmp`,
`/var/tmp`, external tool defaults or external output directories. Use relative
paths or derive the project root from the script, never the staging folder name.
Keep `.gdignore` on production, docs, rules, work, artifacts, assets and fonts.

## Data, visual and source contracts

`data/rune_mechanics_v1.json` is the **one mechanics spec**; Python reads this
same file. Change applicable rules in Godot **and** Python together. Keep tests
green and compiler parity; implement generic event/family/carrier behavior,
never rune-pair-specific code. Document deliberate runtime/reference differences
(cell targeting and runtime scale) in `docs/DECISIONS.md`.

**UI design rules live in `docs/UI_RULES.md`** (1:1 scale, no overlaps, one material / type system / component set,
layout, audit). Every UI change follows them; agents audit captures against them.

UI artwork comes **only from the RuneCraft 2D Factory** (`tools/asset_factory_2d/`, JSON
specifications; see `docs/asset_factory/`). Penpot is retired (2026-11-29, archive in
`production/archive/penpot_2026-11-29/`); legacy exports in `assets/ui/` stay until replaced.
Rune icons may render the approved game voxels using `tools/render_rune_icons.gd`.
Do not draw ad-hoc UI art outside the factory (no one-off Python/GDScript drawing per screen). No drawn grid lines
in gameplay. Camera pitch stays **45°**, diagonal yaw 45° + k·90°; Q/E turns
smoothly between corners.

Read `production/specs/voxel_scale.json`: 50×50 voxels = one 2-unit tile,
0.04 unit/voxel, ground thickness 4 voxels. Source Z is up; Godot Y is up.
Never overwrite user sources (`production/vox/user/`) or approved sources
(`production/vox/final/`, `production/approved_models/`). The approved tower is
`standartTower.vox`, not a historical variant. Generate versioned copies with
hash/provenance receipts. Approval requires user evidence, never a filename.
The MagicaVoxel adapter is color-only and refuses geometry edits/multi-model
flattening. Preserve upstream voxel tools and their local patch.

## Agents and Git

Claude reviews and merges agent work. **Design is Claude's alone** (user, 2026-11-29): Claude makes every visual/UX design decision (layouts, materials, motion, component looks, sheet presentation); Codex/other agents only implement an approved Claude design exactly and report open visual questions instead of deciding them. Use Codex **gpt-6.1-sol** for complex code,
**gpt-6-luna** for research/simple jobs, accounts **c1 / c2** in parallel for
bounded tasks with acceptance criteria. Work copies go only in `work/<task>/`;
do not edit another active task copy. No autonomous loops. Preserve other work;
never reset, clean or stash. Commit/push **only when the user asks**.
Public repository: `https://github.com/Asreonn/runecraft-mvp.git`;
identity **Asreonn <230037290+Asreonn@users.noreply.github.com>**.
There is one working tree and no release-mirroring step.

## Long-running commands

Run anything long (GPU suites, bots, probes, agents) with a hard timeout and track the concrete process:
`tools/bg.sh start NAME SECONDS -- CMD…`, then `tools/bg.sh wait NAME MAX`. Never wait on `pgrep -f`
patterns: they match the waiting shell itself (a two-hour stall on 2026-11-02).

## Acceptance before calling work done

From the project root (all outputs remain in `tests/artifacts/`):

```bash
bash tests/run.sh
bash tests/python/run.sh
bash tests/rendered.sh
bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json
bash tools/import_check.sh
python3 tools/verify_layout.py
```

`tests/rendered.sh` invokes gamescope UI and world suites at six viewport sizes (including 2560×1440);
see `tests/README.md` for direct commands. Python includes mechanics scenarios,
monotonicity and compiler parity. Sandbox success requires a real result,
not just exit code zero. Report exact totals, errors and limitations. A missing
GPU or sandbox-blocked editor socket leaves a host verification gate; it never
counts as a pass. Before the folder swap Claude must stop old writers, run
`bash _build/sync_latest.sh`, repeat acceptance, and follow `_build/REPORT.md`.
