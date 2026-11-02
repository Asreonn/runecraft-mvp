# Task C2-parity — Godot combat vs Python reference simulation: parity harness and report

You are a worker. Write ONLY inside `docs/research/parity/` (create it). Do not read, list or write
`production/tileset/`; do not touch other project files. Network is allowed for git.

1. `git clone https://github.com/Asreonn/runecraft-mvp docs/research/parity/repo`. Read
   `docs/PROJECT_OVERVIEW.md`, `design/RUNE_MECHANICS.md` (Turkish), `rules/python/{resolver,sim,
   balance,test_mechanics}.py`, `rules/python/scenarios.json`, `data/rune_mechanics_v1.json`,
   and the Godot runtime `scripts/combat.gd`, `scripts/tower.gd`, `scripts/enemy.gd`, `scripts/rune_lib.gd`.
   Python tests: `python3 rules/python/test_mechanics.py` (121/121 expected).
2. Build a deterministic headless GDScript harness (`parity/harness/`, its own minimal Godot project that loads
   the clone's `scripts/combat.gd`, `scripts/rune_lib.gd`, `data/*.json` by copying them in — do not edit them)
   that reproduces the Python `sim.py` reference setup as closely as the Godot code allows: same lane, enemy count,
   HP, spacing, speed, attack period per rune, duration; stub out VFX and the game node (`now`, `enemies`,
   `vfx` with no-op methods, `spec`, `rl`, `record_damage`, `add_mana`, `add_stones`, `cell_height` …) without
   changing combat logic. Note: the Godot game targets enemies by grid cell and fields are one cell; reproduce the
   Python geometry by mapping its 1-D positions onto a straight row of cells.
3. For every scenario in `scenarios.json` that has a recipe, plus every rune at G1/G3/G5 plain, run both
   implementations and compare: total damage, damage by element, kills, mana gained, mana stones, statuses applied
   (counts), freezes, chains/hops, max status-spread generation, applications per root event (budget 16), and
   whether the run stayed finite (no runaway chains). Also add targeted probes: graft order independence (shuffle
   sibling donors → identical result), deep recipes (depth 3–4), grade locks (locked ability grafts rejected),
   two towers applying the same status to one enemy, forced move + bleed, frozen death shards, summon attack
   loops (volcano / golem / hive), mana siphon and mana mark economics.
4. Deliver `parity/REPORT.md`: method, a table per scenario with Python vs Godot numbers and relative difference,
   classification of each difference (expected structural difference / tolerance / BUG with file:line and a
   minimal reproduction), and a prioritised bug list. Deliver the harness so it can be re-run with one command
   (`godot --headless --path docs/research/parity/harness --script run_parity.gd`), plus the Python side
   runner. Do not fix the game code; only report. Finish with a short summary.
