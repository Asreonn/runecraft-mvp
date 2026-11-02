# Task C1 — port the RuneCraft rune resolver from Python to GDScript (Godot 4.7.2)

You are a worker. Write ONLY inside `docs/research/rune_lib/` (create it). Do not read, list or write
`production/tileset/` (owned by another agent) and do not touch any other project file.
Godot: `/usr/bin/godot` 4.7.2, GDScript 2.0 (static typing welcome). No plugins, no C#.

The `<stdin>` block contains three files separated by lines `=== FILE: <name> ===`:
`resolver.py` (the reference implementation), `rune_mechanics_v1.json` (the data spec it reads) and
`c1_samples.json` (reference outputs). First save the spec and samples into `docs/research/rune_lib/data/`.

## Deliverables (all in docs/research/rune_lib/)
1. `rune_lib.gd` — `extends RefCounted`, NO `class_name`. Load with `var RL = load(".../rune_lib.gd").new(spec_path)`.
   A faithful port of resolver.py's public behaviour:
   - `parse(text) -> Dictionary` node `{rune, grade, grafts:{ability_id:[node,...]}}`; on error return
     `{"error": {"code": ..., "message": ...}}` (codes exactly as Python: syntax, unknown_rune, bad_grade,
     unknown_ability, locked_on_receiver, empty). Also `validate`, `canonical(node)`, `sorted_kids`, `node_size`, `node_depth`.
   - `compile_recipe(text_or_node) -> Dictionary` `{canonical, ops:[op...], rejected:[{path,donor,family,reason}], notes:[{path,text}], root}`
     where every op is a Dictionary with keys `uid, family, params, rune, grade, depth, abilities, slots{slot:[op]},
     slot_meta{slot:{carrier,ability,verb}}, carrier, verb` — same values as Python `Op` (see `to_json`, but keep
     full float precision in params; only round in `to_json`).
   - `to_json(compiled) -> Dictionary` identical to Python `Compiled.to_json()` (floats rounded to 3 decimals).
   - `describe(text_or_compiled) -> String` byte-identical to Python `describe` (Turkish text, `,` decimal comma,
     `_f`/`_pct` formatting rules, `gde()` suffixes, emoji/arrows exactly as in Python).
   - `cost(text_or_node) -> Dictionary` identical to Python `cost` (rounded ints).
   - `rune_value(rune_id, grade)`, `graft_fee(n)`, `grade_stats(rune_id, g)`, `check_graft(host, ability, donor) -> [ok:bool, reasons:Array[String]]`.
   - `walk(ops)` generator equivalent → return a flat Array.
   Determinism: iterate dictionaries in the same order Python does (spec order / insertion order). Python sorts with
   tuples; reproduce the exact keys. Number formatting: Python `f"{x:.1f}"` rounds half-to-even on the binary value —
   emulate it (e.g. use `snapped`/`String.num` carefully, then verify against samples).
2. `cli_dump.gd` — `extends SceneTree`. Usage:
   `godot --headless --path docs/research/rune_lib --script cli_dump.gd -- --spec <spec.json> --in <recipes.json> --out <results.json>`
   where recipes.json is `{"recipes":[...], "grafts":[[host,ability,donor],...]}` and results.json is
   `{"recipes":{recipe:{canonical, describe, cost, compiled:<to_json>} or {error:{code,message}}}, "grafts":[[ok,reasons],...]}`.
   It must quit with exit code 0.
3. `test_samples.gd` — `extends SceneTree`; loads `data/c1_samples.json`, compares every field, prints
   `PASS/FAIL <recipe> <field>` and a final `N/M passed`, exits 1 on any failure. Make it pass 100%.
4. A minimal `project.godot` in rune_lib/ (config_version=5, GL Compatibility) so `--path` works.
5. `README.md` — API, how to run, known deviations (should be none).

Run `godot --headless --path docs/research/rune_lib --script test_samples.gd` until it passes.
Do not invent behaviour: when unsure, follow resolver.py literally. Keep the code readable (comments where the
Python idiom needed a non-obvious translation). Finish with a short summary of files and test result.
