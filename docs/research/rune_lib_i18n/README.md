# C1-i18n: RuneCraft rune library

Self-contained worker delivery for Godot 4.7.2 / GDScript 2.0. All delivery,
generation and validation files are contained in this directory. No integration
into the shared game has been performed.

`data/rune_lib.gd` is the frozen, current input library used as the differential
oracle. `data/rune_mechanics_v1.json` is the unchanged input specification.
`data/c1_samples.json` is a preserved copy of the earlier sample corpus.
SHA-256 identities are recorded in `validation/hashes.json`; the test runner
also asserts the frozen input hashes before running Godot.

## Use

```gdscript
const RuneLibrary = preload("res://path/to/rune_lib_i18n/rune_lib.gd")

# No class_name; original constructor and mechanics API remain available.
var library = RuneLibrary.new("res://path/to/rune_mechanics_v1.json")
# Turkish is loaded by default from locale/tr.json beside the script.
var result: Error = library.set_locale("res://path/to/rune_lib_i18n/locale/en.json")
assert(result == OK)
print(library.locale_id) # en
print(library.describe("ice3"))
```

The constructor with no argument loads `data/rune_mechanics_v1.json` beside the
script. Keep `locale/tr.json` beside the script even if using another language;
it supplies the default locale and the expected translation schema.
`set_locale(path: String) -> Error` accepts a JSON path, updates `locale_id`,
and returns `OK`, `ERR_PARSE_ERROR`, or `ERR_INVALID_DATA`. Invalid replacement
files preserve the active locale. Loader diagnostics use the active locale.

The locale applies to subsequent calls. Compiled results contain human-readable
notes/rejections in the language used during compilation. Recompile a stored
recipe/root after switching language, before displaying or serializing its
notes/rejections. `op_text()` translates the stored opaque verb keys using the
current locale without modifying any ops.

## UI accessor API

All identifiers are unchanged spec IDs. Pass grades from 1 through 5.

| Call | Returns |
| --- | --- |
| `rune_name(rune_id)` | Rune display name; EN names are Fire, Ice, Electric, Poison, Water, Stone, Light, Blood, Meteor, Volcano, Golem, Hive, Mana |
| `rune_identity(rune_id)` | Theme/progression summary |
| `ability_name(rune_id, ability_id)` | Ability display name |
| `ability_desc(rune_id, ability_id, grade)` | Description filled with cumulative grade stats and localized numbers |
| `carrier_name(carrier_id)` | Trigger/carrier display phrase |
| `element_name(element)` | Damage element display name |
| `status_name(status)` | Status display name |
| `family_name(family)` | Effect-family display name (additional convenience accessor) |
| `grade_unlock_text(grade)` | `G1'de`, `G3'te`, or `at G1`, `at G3` |
| `gde(grade)` | Existing API, same output as `grade_unlock_text()` |

As with the original description formatter, an ability description should be
requested at its unlock grade or above. Stats for a locked ability may not yet
exist; direct formatting then retains the original `?` behavior. `describe()`
always uses the localized lock line instead of formatting locked descriptions.
Invalid accessor IDs are programming errors, rather than silently falling back
to Turkish. Parser input, error codes, technical IDs, canonical recipes and
Python-style diagnostic representations remain opaque data, not translation
entries. Quoted invalid recipe input can itself contain braces or question
marks; these are distinct from unresolved translation placeholders.

## Locale format

UTF-8 JSON, with these sections (275 string leaves per language):

| Section | Contents |
| --- | --- |
| `locale_id` | Language identifier (`tr`, `en`, or a new language ID) |
| `decimal` | Numeric decimal separator: `,` in Turkish, `.` in English |
| `runes.<id>.name`, `.identity` | Rune labels and theme summaries |
| `runes.<id>.abilities.<id>.name`, `.desc` | Ability labels and descriptions |
| `carriers` | Carrier ID to trigger phrase |
| `elements`, `statuses`, `families` | Display labels keyed by existing spec IDs |
| `never_exported` | Non-exportable-family rejection explanations |
| `verbs` | Display phrases keyed by `carrier.<id>`, `ability.<rune>.<ability>`, or `default` |
| `family_ops`, `status_ops` | Known fallback op text; TR deliberately retains the original raw-ID spelling |
| `templates` | Named sentences, lines, suffixes and fragments |

Templates use Python-style **named `{field}` placeholders**, replaced in a
single pass. For example:

```json
{"op_damage": "{amount} {element} damage"}
```

There are no format specifiers, positional substitutions, pluralization syntax
or brace escaping rules. A literal `%` is written once. Numeric values supplied
to templates have already been formatted. Preserve all placeholder names and
their multiplicities, including every ability `desc` placeholder. Reordering
fields to suit the language is supported. Insertion values are not interpreted
again, so quoted input cannot inject a formatting field.

Integers stay integers. Other display numbers retain the original one-decimal,
binary64 rounding rules; only the decimal separator changes. Percentages use
the same formatter after multiplication by 100. Serialization retains the
original separate three-decimal rounding and never uses locale punctuation.

`•`, `↳`, `✗`, `🔒`, indentation and line boundaries are preserved. No new glyphs
are introduced; the original does not currently emit `◇`. Code retains canonical
recipe syntax and technical op formatting separately from localized prose.

## Add a language

1. Copy `locale/en.json` to a new file beside it; set `locale_id` and `decimal`.
2. Translate values only, retaining every key and every placeholder exactly.
   Keep line glyphs/indentation intact. Use the localized equivalent of
   **mana stone** for the tower-building currency.
3. Load the file with `set_locale()`. The packaged Turkish schema rejects
   missing/extra keys and changed placeholder names or multiplicities.
4. Add the language to the test instance setup and repeat the accessor, op,
   diagnostic and nested-recipe checks. Review generated description samples.

There is no runtime dependency on the Python generation helper. The delivered
JSON and GDScript are the runtime assets. `validation/build_i18n.py` and
`validation/locale_api.gd.inc` reproduce the delivered copy from the frozen
input and translation definitions; if editing generated files directly, also
update the helper before regenerating them.

## Moved user-visible string sources

- `runes.*.tr` and `identity_tr`: rune names and identities.
- `runes.*.abilities.*.tr` and `desc_tr`: ability names and all 47 descriptions.
- `carriers.*.tr`: trigger/carrier labels used by nested descriptions and
  incompatibility explanations.
- `carriers.*.chain_verb` and ability `chain_verb` display text: translated
  through semantic locale keys. The spec values remain untouched as **opaque
  compiler keys**, including `ops[].verb` and `slot_meta.*.verb`.
- `element_tr`, `family_tr`, `statuses.*.tr`: element, family and status labels.
- `never_exported.*`: summon/meteor export rejection explanations.
- Parser diagnostic sentences: unparsable input, trailing tokens, expected
  token/position/recipe and expected rune/grade.
- Validation diagnostics: unknown ability and locked receiver ability.
- Error-envelope formatting, spec/locale loading and invalid-locale diagnostics.
- Compile notes for the next locked donor ability, donor display labels, and
  incompatible carrier/family rejection text.
- `check_graft()` unknown/locked ability messages, incompatible prefix, reason
  assembly and empty-contribution fallback.
- All `op_text()` sentences and conditional fragments: damage; burn/trail;
  slow; cold/freeze/shards/nova; charge/discharge; poison stacks/healing
  suppression/contagion; wet; shred; blind; illumination; mana mark/crystals;
  stun; bleed/intensity/rupture; push; siphon; bounce; pierce; area; fragments;
  small meteors; ground fields/lava-pool naming; golem armor; and known
  fallback family/status op labels.
- `describe()` title, graft count/depth suffix, locked ability lines, ability
  lines, nested donor lines, no-contribution fallback, rejection lines and
  nested ability headings.
- `cost().note`, `gde()` suffixes and the display decimal separator.

The unchanged spec also contains design-document prose (principles, balance,
economy explanations and interaction notes). The library does not emit that
prose; it is not part of this runtime locale schema.

## Verification

From the project root:

```bash
python3 docs/research/rune_lib_i18n/validation/run_tests.py
```

This runs `/usr/bin/godot --headless --path <this-directory> --script
res://test_i18n.gd`. The runner explicitly redirects Godot data/config/cache and
logs into `validation/`. A minimal independent `project.godot` isolates these
tests from the shared game. Tests print `N/M passed` and exit 1 on failure;
the runner also rejects Godot error/warning output or a changed frozen input.

Latest verified result: **70,738/70,738 passed** on Godot 4.7.2; static lint
reported zero errors and zero warnings.

Coverage:

- All 13 runes × grades 1–5, every original sample (including graft calls and
  error cases), and 64 deterministic valid nested recipes (seed 193).
  Random recipes use only open abilities and at most three graft edges per
  path, matching compiler depths 0–3; the first 16 reach depth 3.
- 1,222 further recipes: every receiver ability at unlock grade × all 13
  donors at G1 and G5. Graft acceptance/reasons additionally cover every
  receiver grade, including locked abilities, plus every nested edge.
- TR byte comparisons for descriptions and individual op text; full compiler,
  JSON, parser, cost and graft-result equality against the frozen script loaded
  side by side. Accessors are checked against original spec values/formatting.
- EN checks over the same outputs for Turkish characters/words and unresolved
  placeholders. Every known fallback family/status and every opaque verb has
  an op fixture. Glyph/indentation/line shapes match Turkish.
- A poisoned-spec fixture proves output ignores spec display prose. An
  effectless-ability fixture exercises empty compilation and incompatibility
  fallback branches without editing any source spec.
- Identical locale schemas and exact placeholder multiplicities; all 275 keys
  consumed in both languages, plus static use checks for every named template.
  Missing keys, extra keys and wrong description placeholders are rejected by
  the schema validator. Failure-only loader text has direct formatting tests.
- Locale switching back and forth and independent per-instance locales.

`compile_recipe().ops` is fully identical across languages, including numeric
values, IDs, raw verbs, UIDs and slot metadata. `to_json()` preserves its schema,
canonical recipe and mechanical op data. Its existing `notes[].text`,
`rejected[].donor`, `rejected[].reason` and error `message` are **localized prose**
and therefore necessarily change language; comparisons exclude only these
leaves when checking locale independence. TR still matches the original full
JSON exactly. No added localization metadata changes serialized mechanics.

`samples_en.txt` contains all 39 plain G1/G3/G5 descriptions and ten nested
recipes for proofreading. `validation/report.json`, `test_stdout.log`,
`tests.log`, `lint.json`, `hashes.json` and `random_recipes.json` preserve the
verification evidence. Headless library behavior is tested here; shared game
integration and rendered UI are outside this worker's write scope.
