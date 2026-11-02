# Task C1-cleanup — clean the RuneCraft MVP GDScript code (no behaviour change) before a GitHub release

You are a worker. Write ONLY inside `docs/research/cleanup_code/` (create it). Do not read, list or write
`production/tileset/` and do not touch any other project file. Godot `/usr/bin/godot` 4.7.2, GDScript 2.0.

`<stdin>` holds every script of the game, separated by `=== FILE: <res-relative path> ===` lines (scripts/*.gd and
ui/*.gd). Recreate them under `cleanup_code/src/<same path>` and clean them:

1. Remove dead code: unused functions, variables, constants, preloads and parameters that nothing references
   (search across ALL files; signals/callables/`call_deferred`/`connect` by name, `has_method`, string-based calls,
   and functions called from other scripts count as used). Known candidates to verify: procedural drawing helpers
   superseded by Penpot textures (`ui/rune_icon.gd` `_face_inset`, `ui/style.gd` `draw_slab`/`stone_tex`/`uvs_for`/
   `stone_box`/`box`/`button`, `ui/stone_box.gd`, `ui/frame.gd`, `ui/glyph.gd`, `craft_table.gd` `glyphs`) — delete a
   whole file only if no file preloads/loads it.
2. Fix obvious leftovers: stale comments that describe removed behaviour, Turkish UI strings that slipped through
   (the game UI is English now; `scripts/rune_lib.gd` and `scripts/locale/*` are localisation and stay as they are;
   VFX verb keys compared in `scripts/vfx.gd` are data keys from the spec — keep them), duplicated helpers.
3. Do NOT change gameplay numbers, behaviour, public method names used across files, node names, file paths
   (`res://…`), or the visuals. Keep the existing code style (tabs, `##` doc comments, comment density). No reformatting
   of untouched lines.
4. Verify: build a minimal Godot project in `cleanup_code/check/` containing the cleaned scripts (plus empty stubs
   only if a preload target is missing) and run `godot --headless --path docs/research/cleanup_code/check --quit`
   plus a script that `load()`s every cleaned script and reports parse/compile errors; must be 0 errors and no new
   warnings. Also produce `cleanup_code/CHANGES.md`: per file, what was removed/changed and why, and a list of
   anything you were unsure about and left in place.
Finish with a short summary.
