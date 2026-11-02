# Task C1-i18n — make the RuneCraft rune library localizable; ship Turkish (exact) + English locales

You are a worker. Write ONLY inside `docs/research/rune_lib_i18n/` (create it). Do not read, list or write
`production/tileset/` (owned by another agent) and do not touch any other project file. You may read your
own earlier `docs/research/rune_lib/`. Godot `/usr/bin/godot` 4.7.2, GDScript 2.0.

`<stdin>` holds two files separated by `=== FILE: <name> ===` lines: the CURRENT `rune_lib.gd` (as used by the game;
start from THIS version) and the CURRENT `rune_mechanics_v1.json` spec. Save both into `rune_lib_i18n/data/`
(the spec unchanged) and work on a copy `rune_lib_i18n/rune_lib.gd`.

## Goal
All human-readable text that rune_lib produces (describe(), op_text(), check_graft() reasons, parse/compile error
messages, compile notes and rejection reasons, cost().note, gde()) must come from a locale table instead of
hard-coded Turkish strings or the spec's Turkish fields (`tr`, `identity_tr`, `desc_tr`, `chain_verb`,
`family_tr`, `element_tr`, `carriers.*.tr`, `statuses.*.tr` …). The spec file itself stays unchanged (ids, `verb`
values in ops etc. keep their current values — the game uses them as keys).

1. `rune_lib.gd` (no class_name, same constructor `new(spec_path)`): add
   - `set_locale(path: String)` (loads a locale JSON) and `locale_id` ("tr" / "en"). Default: Turkish behaviour.
   - accessors the UI will use: `rune_name(rune_id)`, `rune_identity(rune_id)`, `ability_name(rune_id, ability_id)`,
     `ability_desc(rune_id, ability_id, grade)` (template filled like describe does), `carrier_name(carrier_id)`,
     `element_name(element)`, `status_name(status)`, `grade_unlock_text(grade)` ("G3'te" / "at G3").
   - every formatted sentence as a named template in the locale (`templates` section, Python-style `{name}`
     placeholders or %-style — your choice, documented), number formatting rule per locale (`decimal`: "," for tr,
     "." for en; integers stay integers like today).
2. `locale/tr.json` — generated so that with Turkish the output is BYTE-IDENTICAL to the current library for every
   function above. `locale/en.json` — natural, concise English game text (tower-defense tooltip style: "12 ice
   damage", "burn 3/s × 3 s, leaves a fire trail 1/s (2 s)", "Freeze: every hit adds 1 cold; at 3 cold it
   freezes for 1 s", "🔒 Ice Shards (unlocks at G4)", "↳ Electric G2 — on burn tick: …", "✗ Push not carried: …").
   Rune names: Fire, Ice, Electric, Poison, Water, Stone, Light, Blood, Meteor, Volcano, Golem, Hive, Mana.
   Mana stone = "mana stone". Keep the same glyphs/prefixes (•, ↳, ✗, 🔒, ◇) and line structure so the UI colouring
   by prefix keeps working. Every `desc` template must keep exactly the same `{placeholders}` as the Turkish one.
3. Tests (`test_i18n.gd`, `extends SceneTree`, headless):
   - Turkish parity: for every rune × grade 1..5 (plain), every sample recipe in your earlier
     `rune_lib/data/c1_samples.json` (describe, check_graft reasons, errors), plus ≥ 40 random valid nested recipes
     (seeded, up to depth 3, built only from open abilities), the new library with tr.json returns exactly what the
     ORIGINAL stdin `rune_lib.gd` returns (load both scripts side by side).
   - English: same coverage; no output contains Turkish letters (çğıöşüÇĞİÖŞÜ) or Turkish words like "hasar",
     "açılır", "yavaşlat", "aşı"; no "{" or "?" placeholder leaks; every locale key used exists in BOTH locales
     (and no unused keys).
   - compile_recipe ops / to_json are unchanged by locale (numbers, ids, verbs).
   Print `N/M passed`, exit 1 on failure. Iterate until 100%.
4. `README.md`: locale format, how to add a language, the accessor API, and a list of every user-visible string
   source that was moved. Also save `samples_en.txt` with English describe() output for every rune at G1, G3, G5
   and 10 nested recipes, so a human can proofread.
Finish with a short summary.
