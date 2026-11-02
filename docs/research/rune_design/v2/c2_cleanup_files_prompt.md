# Task C2-cleanup — decide what goes into a clean private GitHub repo of the RuneCraft MVP

You are a worker. Write ONLY inside `docs/research/cleanup_files/` (create it). Do not read, list or write
`production/tileset/` and do not touch other project files.

`<stdin>` contains two parts separated by `=== PART ===` lines:
1. `files.tsv` — every file of the MVP folder (size<TAB>path, relative, `captures/` and `codex_tasks/` already excluded)
2. the game's scripts (same `=== FILE: path ===` bundle the code-cleanup worker gets) so you can see which assets,
   data files and fonts are actually referenced (GLB paths are built from ids: `tiles/<id>.glb`, `props/<id>.glb`,
   `runes/<color_id>_g<grade>.glb`, `summons/*.glb`, `units/*.glb`; UI textures `assets/ui/<name>.png` come from
   `Skin.tex("<name>")` / `UISkin.tex(...)`, `"icon_" + k`, `"rune_%s_g%d"`, `"slot_" + st`, `"bar_" + k`,
   `"tab_*"`, `"btn*_" + state`, `"coin_*"`, `"chip*"`, `"vfx_*"`; tile/prop ids come from `scripts/map_gen.gd` lists
   and tile-id construction with `_b` tone variants; rune colour ids from `COLOR_ID` in game.gd).

Deliver in `cleanup_files/`:
- `manifest.json`: `{"keep": [...], "drop": [{"path": ..., "reason": ...}], "unsure": [...]}` covering EVERY path in
  files.tsv. Drop: files never referenced at runtime (unused GLBs/textures, generated `.vox`, superseded python UI
  experiments under `production/ui_design/_superseded_python/`, `__pycache__`, `tests/` scratch, `pipeline/` generator that
  depends on code outside this folder, logs). Keep: everything the game loads, `project.godot`, `main.tscn`,
  fonts actually used + their OFL licence texts, shaders, `data/`, `scripts/locale/`, `production/ui_design/penpot_stone_v4.js`
  and `production/ui_design/pull_penpot_exports.sh` (they document the Penpot pipeline), `README.md`, `TODO.md`.
  Put anything you cannot prove either way into `unsure` with the reason.
- `.gitignore` for a Godot 4 project (`.godot/`, `*.import` only if relevant, `export_presets.cfg`, OS junk, python
  caches, `captures/`).
- `README.md` for the repository (English): what RuneCraft MVP is, how to run (`godot --path .`), controls
  (camera WASD/arrows, wheel zoom at cursor, middle-drag, Q/E rotate; Space pause; 1/2/3 speed; B build; N next wave;
  drag & drop runes; tabs Craft / Shop / Menu with save/load/settings), features (random map with river/bridge,
  plateau, rocks, forest apron; grid-based towers/ranges/fields; rune grades + event-graft craft compiler; mana &
  mana stone economy; English UI with a localisation-ready rune library), project layout, the Penpot UI pipeline
  (UI designed in Penpot page "HUD v3 · Stone", boards `rcui / *` exported @2x and pulled by
  `production/ui_design/pull_penpot_exports.sh`), credits (Noto, Cinzel — OFL; voxel assets made for this project), and status
  "private prototype — all rights reserved". Keep it concise.
- `SUMMARY.md`: totals (files/bytes kept vs dropped) and the unsure list.
Finish with a short summary.
