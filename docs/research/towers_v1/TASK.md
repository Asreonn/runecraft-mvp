# Task: implement tower classes, tower rarity and passive runes (RuneCraft MVP, Godot 4.7, GDScript)

Read first: `repo/docs/TOWERS_AND_PASSIVES.md` — that is the contract (agreed with the user). Also read
`repo/docs/PROJECT_OVERVIEW.md` (architecture), `repo/scripts/tower.gd`, `repo/scripts/combat.gd`,
`repo/scripts/game.gd`, `repo/scripts/rune_store.gd`, `repo/scripts/save_system.gd`, `repo/ui/tower_ring.gd`,
`repo/ui/slot.gd`, `repo/tools/sandbox.gd`, `repo/docs/SANDBOX.md`.

## Scope
Implement everything in the design doc in `repo/`:
1. `data/towers_v1.json` (classes, rarity table, pack weights, passives with 5 fixed tiers, prices).
2. `scripts/towers.gd`: data access, seeded rolls, and the pure `apply(compiled, passives, cls)` function.
3. Class delivery shapes in `tower.gd` (a small handler per shape: single, volley, splash, nova, beam ramp, trap) and
   runtime passives (echo, blood_oath, momentum, harvest, swift_decay tick interval).
4. Inventory and store: passive items, combining (same id + tier → tier+1), the Shop's passive pack and the Towers
   class row (build uses the chosen class; seeded rarity).
5. UI without new art: inventory look of passive items; passive slots in the world menu (`tower_ring.gd`) as drop
   targets and drag-out; plate "Class · Rarity"; one compact class / rarity / roll line on the tower card. EN + TR
   strings in `scripts/locale/{en,tr}.json` ("ui" section; rune / ability names are not affected).
6. Save v4 (+ v3 compatibility) and validation in `save_system.gd`.
7. Sandbox: `class`, `rarity`, `passives` per tower in experiments; the report lists them. Update `docs/SANDBOX.md`.
8. Tests: a new `tests/test_towers.gd` (classes, passives incl. inside grafts, no-effect detection, determinism,
   combine, save v4 / v3) and a UI check in `tests/ui/run_ui.gd` (drag a passive into a ring slot and back out).
9. Docs: `docs/PROJECT_OVERVIEW.md` (file map, systems), a short note in `docs/TOWERS_AND_PASSIVES.md` on anything
   you had to decide.

## Hard rules
- Do NOT change `scripts/rune_lib.gd` compile output or `data/rune_mechanics_v1.json`, and do not touch the Python
  reference. The compiler stays byte-identical; classes and passives work on a deep copy of the compiled program.
- Default tower = sharpshooter / common / no passives. With defaults, the game must behave exactly as before. All
  existing tests must still pass: `bash repo/tests/run.sh` (currently 1610/1610; the process may exit 1 because of
  an engine shutdown resource warning — check the "checks passed" line), the UI test under gamescope:
  `gamescope --backend headless -w 1920 -h 1080 -- godot --path repo --resolution 1920x1080 --script res://tests/ui/run_ui.gd`
  (74/74) and the world test `.../tests/world/run_world.gd` (45/45).
- No procedural UI art. Reuse the existing Penpot textures in `assets/ui` (slot5_*, act_*, grade_g*, chip*, badge*).
- Match the surrounding code style (tabs, typed GDScript, short comments that explain why). Keep `ui/hud.gd` from
  growing: put new UI in new files (like `hud_*.gd`).
- Work only inside `docs/research/towers_v1/`. Never touch `production/tileset/`. No commits.

## Deliverable
`REPORT.md` (English): what you built (files), decisions you had to make, test results (exact lines), known gaps.
Also include `towers_v1.diff`: a unified diff of `repo/` against `repo_base/` (the untouched copy) so the change can
be reviewed and applied.
