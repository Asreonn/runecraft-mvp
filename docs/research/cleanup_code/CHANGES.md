# C1 cleanup changes

All outputs are confined to `docs/research/cleanup_code/`. Inputs came exclusively from this task's supplied stdin; live game sources and Claude terrain staging were not read. `original/` and `supplied_stdin.txt` preserve that input. `src/` is the cleaned delivery; `cleanup.patch` is the diff against the supplied originals.

24 supplied scripts become 21 retained scripts: 15 changed, 6 unchanged, and 3 unreferenced legacy files removed. No release files were installed or committed.

## Per-file changes

### `scripts/camera_rig.gd`

- Unchanged; no safe dead-code removal or stale UI text found.

### `scripts/combat.gd`

- Removed unread spec member (initialisation reads spec_dict directly), unused run_event carrier parameter, and unused VFX push-distance argument.
- Removed literal unused carrier labels at every run_event call; method name and effect execution stay unchanged.

### `scripts/enemy.gd`

- Removed unused tint_t member.

### `scripts/game.gd`

- Removed uncalled is_path_world and wave_preview, unread wave_total and its assignment; refreshed camera, ungraft and demo comments.

### `scripts/glb.gd`

- Removed uncalled preload_all cache-warming helper; instance cache behaviour is unchanged.

### `scripts/grid_overlay.gd`

- Unchanged; no safe dead-code removal or stale UI text found.

### `scripts/map_gen.gd`

- Removed unused _centred placement parameter and its explicit arguments (retained water argument); refreshed fallback comment without changing seeded generation.

### `scripts/rune_lib.gd`

- Unchanged and byte-identical: the localisation/compiler library is explicitly excluded from cleanup.

### `scripts/tower.gd`

- Removed uncalled tower tile_pos (all live tile_pos receivers are enemies), unused summon offset parameter and both literal arguments; corrected donor-model comment.
- Removed literal unused carrier labels at every run_event call; method name and effect execution stay unchanged.

### `scripts/vfx.gd`

- Removed unused push distance parameter and unreachable legacy ring update branch: ring() exclusively emits sprite-kind records. Turkish verb comparisons are retained unchanged.

### `scripts/world_builder.gd`

- Removed unread map/river_set/spawn_pos members and assignments, unused curve apron argument and parameter, and stale map-version comment.

### `ui/bar.gd`

- Removed unread kind member; constructor still selects the exact same fill texture using k.

### `ui/craft_table.gd`

- Removed unused glyph arrays and their private seeded generation loop, removed write to unused slot accent, and refreshed the Craft doc comment.

### `ui/drag_preview.gd`

- Replaced stale Turkish documentation examples with English equivalents; runtime hints were already English.

### `ui/frame.gd`

- Deleted unreferenced legacy procedural UI script; no remaining preload/load targets this path.

### `ui/glyph.gd`

- Deleted unreferenced legacy procedural UI script; no remaining preload/load targets this path.

### `ui/hud.gd`

- Removed unused drag-start parameter; updated its only caller in slot.gd.

### `ui/rune_icon.gd`

- Removed unreachable if-false reference and unused procedural face inset helper.
- Corrected the stale procedural-art doc comment.

### `ui/skin.gd`

- Unchanged; no safe dead-code removal or stale UI text found.

### `ui/slot.gd`

- Removed unread accent state and stopped passing an unused drag-start argument.

### `ui/stone_box.gd`

- Deleted unreferenced legacy procedural UI script; no remaining preload/load targets this path.

### `ui/style.gd`

- Removed the unused procedural style factory and polygon helper; live UI uses UISkin Penpot textures.
- Removed unused constants FILL_TOP, FILL_BOT, FILL, OUTER, BEVEL_LIGHT, SEAM, MOSS, MOSS_DARK, RUNE_DARK, MANA_DARK, STONE, STONE_DARK, HP_DARK, KNEE and the obsolete procedural texture cache.
- Updated documentation to describe the retained palette/font/label helpers.
- Removed remaining INSET, TRIM and HP constants after receiver-aware reference checking (same words in other scripts are unrelated).

### `ui/tex_box.gd`

- Unchanged; no safe dead-code removal or stale UI text found.

### `ui/world_input.gd`

- Unchanged; no safe dead-code removal or stale UI text found.

## Retained conservatively / uncertainties

- Engine callbacks and virtual hooks remain, including _init, _ready, _process, _notification, _unhandled_input, _gui_input, _get_drag_data, _can_drop_data, _drop_data, and StyleBox _draw. Engine callers are outside the supplied text. Required callback parameters (_p, _dbl, etc.) remain.
- Signal/callable/deferred targets remain, including camera input, crafting animation callbacks, _savetest, _auto_log, screenshot helpers, and dynamically loaded UI scripts. These are live references even without ordinary direct calls.
- All of rune_lib.gd remains, including apparently uncalled serialisation/localisation APIs (to_json, status_name, grade_unlock_text) and their supporting helpers. No locale files were supplied or edited.
- Turkish verbs in combat.gd (bulaşma, ışın deler) and vfx.gd comparisons are opaque rendering/data keys. Translating either side could alter effects, so all remain unchanged. No remaining Turkish player-facing literal was found outside localisation.
- Existing coordinate helpers, per-class animation helpers, texture caches, exported camera settings, mutable StyleBox parameters, and gameplay-scale constants remain. Similar-looking helpers differ in receiver, timing, semantics or ownership; merging them would broaden this cleanup.
- All remaining tile_pos() calls were traced to enemies. Only the unused tower implementation was removed.
- Legacy ring FX records have no producer in any supplied file: public ring() calls sprite(), which emits sprite-kind records. Only the unproducible updater branch was removed.
- Inspector/scene references cannot be inspected because scenes were not supplied. Engine-facing hooks and exported properties are preserved; deletion decisions concern the complete supplied script reference graph, including load/preload and string-based dispatch.
- Public method names used across supplied files, node names, live resource paths, numeric tuning, and active drawing operations are preserved. Removed parameters had no reads; every supplied caller was updated.

## Verification

- Engine: `4.7.2.stable.arch_linux.ed1daf0bf`.
- The minimal check project contains exact copies of all 21 cleaned scripts, an empty main scene, and load_all.gd. All preload targets exist; no stubs, gameplay assets, or modified source substitutes are used.
- Required startup and load-every-script checks pass: exit 0, 21/21 scripts loaded, 0 parse/compile errors, and no emitted errors or warnings. Final machine-readable results are in verification.json; logs are final_startup.log and final_load.log.
- Warning comparison: all 41 default-enabled GDScript warning categories were separately promoted to errors at engine startup for both snapshots. Diagnostics are compared by file/message/count, ignoring shifted line numbers. Original: 37; cleaned: 33; new: 0. Full evidence: warning_comparison.json and warning-audit/. These strict-probe logs intentionally contain pre-existing warnings promoted to errors; they are not normal validation failures.
- Remaining baseline warnings concern intentional integer division and existing variable/function shadowing or confusable declarations. They remain to preserve arithmetic, names and untouched lines; rune_lib warnings are also explicitly out of scope.
- Runtime data, configuration, cache, logs and generated check files use explicit project-local destinations. Early exploratory default-user-directory writes were denied by the sandbox; final checks use project-local XDG directories. Exploratory probe logs are kept separately in diagnostics/.
- Parsing/compilation and dependency loading are verified. Gameplay, visual rendering, asset placement and external scene compatibility were not tested: assets, fonts, specifications, locale data and game scenes were not supplied.

## Reproduce final verification

Run from the RuneCraft project root:

    python docs/research/cleanup_code/verify.py

The runner checks source hashes and src/check parity, invokes the requested headless startup, loads every cleaned script, and rejects any emitted errors or warnings. It does not run gameplay or instantiate missing assets.

The one-time clean.py, prepare_check.py and changes.json document creation of this artifact. Use verify.py for repeatable validation. To repeat the warning comparison, run audit_warnings.py; it temporarily changes only the two local check projects and restores their settings in a finally block.
