# RuneCraft rune resolver — Godot 4.7.2

A standalone GDScript 2.0 port of the supplied Python resolver. Runtime needs only
Godot; no plugins, C#, autoloads, registered global classes, or Python runtime.
The supplied mechanics and reference samples are saved in `data/` (JSON whitespace
is compacted; data and ordering are retained).

## API

From the main RuneCraft project:

```gdscript
var RL = load("res://docs/research/rune_lib/rune_lib.gd").new(
    "res://docs/research/rune_lib/data/rune_mechanics_v1.json")
var node: Dictionary = RL.parse("fire3{burn:[electric3{chain:[ice2]}]}")
if node.has("error"):
    print(node.error.code, ": ", node.error.message)
else:
    var compiled: Dictionary = RL.compile_recipe(node)
    print(RL.describe(compiled))
    print(RL.cost(node))
    print(JSON.stringify(RL.to_json(compiled)))
```

`new(spec_path)` reads its own spec and constructs ability indexes. With no
argument it uses `data/rune_mechanics_v1.json` beside the library script. Script
and data paths are relative to the library, so it also loads from a larger project.

| Method | Result |
| --- | --- |
| `parse(text)` | `{rune, grade, grafts}` or `{error: {code, message}}` |
| `validate(node)` | `{}` on success, otherwise the error envelope |
| `canonical(node)` | Recipe ordered by spec abilities and canonical children |
| `sorted_kids(kids)` | New, stable sorted array; nodes remain shared references |
| `node_size(node)`, `node_depth(node)` | Counts including the root |
| `compile_recipe(text_or_node)` | `{canonical, ops, rejected, notes, root}` or error envelope |
| `to_json(compiled)` | Python-compatible serialized shape, rounding floats to 3 decimals |
| `describe(text_or_compiled)` | Exact Turkish description, including spacing and newlines |
| `cost(text_or_node)` | Mana costs rounded to integers; parse errors return error envelope |
| `rune_value(rune_id, grade)` | Base/combine value |
| `graft_fee(n_after)` | `20 * 1.3 ** (n_after - 2)` |
| `grade_stats(rune_id, grade)` | Cumulative stats; also accepts a rune definition dictionary |
| `check_graft(host, ability, donor)` | `[ok, reasons]` |
| `walk(ops)` | Flat array in preorder, retaining slot insertion order |
| `gde(grade)`, `op_text(op)` | Turkish grade suffix and individual effect text |

Each raw op contains `uid`, `family`, `params`, `rune`, `grade`, `depth`,
`abilities`, `slots`, `slot_meta`, `carrier`, and `verb`. Compilation retains full
binary64 precision. `to_json` returns a separate snapshot, omits `slot_meta` and
`verb` as Python does, and sorts slot keys. It does not alter compiled ops.
`describe` reads raw ops rather than rounded JSON.

Error messages include the Python exception's `code: ` prefix. Codes are
`syntax`, `unknown_rune`, `bad_grade`, `unknown_ability`, `locked_on_receiver`,
and `empty`. Node-based compilation/cost trust the node, as Python does; call
`validate` for hand-built trees. On invalid recipe text, `describe` returns the
error message, and `check_graft` returns `[false, [message]]`.

Determinism follows spec/insertion order. Child sorting uses
`(rune.order, -grade, canonical)` with original position breaking equal keys to
preserve Python's stable sorting. Fixed decimal formatting rounds the actual
binary64 value with ties to even; multiplication followed by integer rounding
would lose information at decimal halfway boundaries.

## Run the samples

From the repository root, keep Godot user data/cache inside the delivery folder:

```bash
export XDG_DATA_HOME="$PWD/docs/research/rune_lib/validation/userdata"
export XDG_CACHE_HOME="$PWD/docs/research/rune_lib/validation/cache"
godot --headless --path docs/research/rune_lib --script test_samples.gd
```

Expected final line: `43/43 passed`, exit code 0. The test compares every sample
field recursively and compares description UTF-8 bytes exactly. A mismatch
prints `FAIL`, expected/actual values, and exits 1.

## Batch CLI

Input is `{"recipes": ["fire1", "fire3{burn:[mana1]}"], "grafts": [["fire3", "burn", "electric3"]]}`.
Either array can be empty or omitted. Paths after `--` can be absolute, `res://`,
or relative to the Godot project directory. Use absolute paths for files outside
this standalone project. From the repository root, after the exports above:

```bash
godot --headless --path docs/research/rune_lib --script cli_dump.gd -- \
  --spec data/rune_mechanics_v1.json \
  --in validation/differential_input.json \
  --out validation/cli_results.json
```

Output is `{"recipes": {recipe: {canonical, describe, cost, compiled} or {error}},
"grafts": [[ok, reasons], ...]}`. Invalid recipes are data results and do not fail
the process: a successful batch always exits 0. Bad CLI flags/files exit 1.
The writer retains insertion order and escapes JSON control characters.

## Additional validation

```bash
PYTHONDONTWRITEBYTECODE=1 python3 docs/research/rune_lib/validation/differential.py
godot --headless --path docs/research/rune_lib --script validation/test_api.gd
```

The optional Python harness uses `validation/reference_resolver.py`, a local copy
of the supplied algorithm with annotations/comments condensed and its spec path
relocated to `../data/`. It first checks the saved samples against Python, then
compares CLI output for 766 recipes and 648 graft checks. Coverage includes all
13 runes at every grade, every ability with every G5 donor, every carrier,
host-only rejection, nested events, orphaned slot contributions, sibling
attenuation, repeated abilities, permissive commas, Unicode digits/whitespace,
and syntax/error-message precedence. Deterministic nested cases use seed 31.

The API test passes 240 checks covering raw compiled ops, `slot_meta`/`verb`,
full float precision, helpers, stable ties, walking order, JSON snapshot
isolation, validation and the empty-root guard. Exact binary64 expectations are
transported as hex because Godot's JSON reader can round long decimal input by
one ULP; the Python harness independently compares full-precision raw JSON too.

Saved evidence: `validation/samples.log`, `validation/api.log`,
`validation/cli_dump.log`, `validation/differential_report.json`, and the
corresponding expected/actual JSON fixtures. All evidence and engine user data
stay within this folder.

Known deviations: none in the supplied mechanics, supported recipe grammar,
serialized results, descriptions or costs. Python exceptions use the GDScript
return conventions documented above.
