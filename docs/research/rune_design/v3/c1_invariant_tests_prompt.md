# Task C1-tests — headless invariant tests for RuneCraft inventory / craft / summons / save / shop

You are a worker. Write ONLY inside `docs/research/invariant_tests/` (create it). Do not read, list or write
`production/tileset/`; do not touch other project files. Network is allowed for git.

1. `git clone https://github.com/Asreonn/runecraft-mvp docs/research/invariant_tests/repo` (public repo,
   Godot 4.7 project; `/usr/bin/godot` 4.7.2). Read `docs/PROJECT_OVERVIEW.md`, `scripts/game.gd`, `scripts/tower.gd`,
   `ui/hud.gd`. The game runs headless (`godot --headless --path repo -- --seed 3 --quit-after 3`).
2. Write a headless test suite in `repo/tests/` that the game author will copy into the real project:
   `tests/run_all.gd` (`extends SceneTree`): instantiates `res://main.tscn`, waits for `_ready`, gets the game
   node (root child with script `res://scripts/game.gd`), runs every test file in `tests/test_*.gd` (each a
   RefCounted with `func run(game, t) -> void` using helper `t.check(cond, name)`), resets state between tests by
   reloading the scene (or a fresh instance), prints `PASS name` / `FAIL name: detail`, a final
   `N/M checks passed`, and exits with code 1 on any failure. Must not need a display (`--headless`).

The game author is changing the code IN PARALLEL to this API CONTRACT. Write tests against the contract; where
the current `main` does not have an API yet, the test must FAIL cleanly (not crash the runner) — use
`has_method` / `get()` guards and report "missing API". Produce `RESULTS_on_main.md` with the results of the
suite on the current `main` (expected: several failures — that is the "before" picture).

## API contract (all on the game node unless noted)
Items are rune node Dictionaries `{rune, grade, grafts: {ability_id: [node...]}}`; compare them by
`game.recipe(node)` (canonical string).
- `all_items() -> Array`: every top-level rune node the player owns: inventory slots, `craft.base`,
  every `craft.pending[ability][i]`, `craft.output`, every tower's `t.rune`.
- `inv_free_slots() -> int`; `inv_put(node) -> bool` (false when full, nothing stored).
- Every operation returns `bool` success and on failure leaves ALL state unchanged (items, mana, stones):
  `buy_rune(rid)`, `combine(a, b)`, `socket(t, idx)`, `socket_output(t)`, `unsocket(t)`, `sell_tower(t)`,
  `craft_set_base(idx)`, `craft_add(ability, idx)`, `craft_remove_pending(ability, i)`, `craft_ungraft(ability, i)`,
  `craft_clear()`, `do_craft()`, `take_output()`, `try_build(cell)`.
- Conservation (check with a multiset of recipes over `all_items()`): no operation may lose or duplicate a rune.
  Allowed changes: `buy_rune` +1 G1; `combine` 2 equal → 1 of grade+1 with merged grafts; `do_craft` base + all
  pending → 1 output (output == base with pending donors appended under their abilities); `craft_ungraft`
  splits one donor subtree out of base into inventory; `sell_tower` returns the tower rune to inventory (if
  inventory is full the sale fails); swapping in `socket`/`socket_output` returns the old tower rune to inventory
  (if full, the swap fails and nothing changes).
- Scenarios to cover (each with a FULL inventory variant): socket into empty tower, swap socket, socket_output
  swap, unsocket, sell with/without rune, craft_set_base when a base already exists (old base + its pending donors
  go back), craft_clear with several pending donors on several abilities and nested-graft donors, take_output,
  craft_ungraft of a nested donor, combine of runes that both carry grafts.
- Shop (multiplicative pricing): `rune_cost(rid) -> int` is the exact price `buy_rune` charges; after a purchase,
  `rune_cost(rid)` for that rune is strictly greater (until a documented cap) and other runes' prices may stay;
  `tower_cost() -> int` is exactly what `try_build` charges; building increases `tower_cost()`; selling a tower
  must not make towers cheaper than before buying it minus nothing — i.e. no buy/sell loop that gains stones
  (sell refund < price paid). Prices survive save/load (below).
- Summons: summon nodes (volcano, golem, hive, beetles) are in group `"summons"` with meta `"summon_owner"` =
  tower `tid`. After `t.set_rune(other)` / `t.set_rune(null)` / `sell_tower(t)` (let them be spawned first by
  running frames with enemies near — use `game.start_wave()` and step time, or call the tower's spawn path),
  no node in group `"summons"` with that owner remains (allow queue_free to flush: await 2 process frames
  + the unsummon tween ~0.3 s), and `t.entity == null`, `t.beetles.is_empty()`.
- Save: `serialize() -> Dictionary`, `restore(d: Dictionary) -> bool` (applied on a freshly reloaded scene),
  `save_game(path := "user://…") -> bool`, `load_game(path := "user://…") -> bool`, `SAVE_VERSION` constant.
  Round trip (JSON stringify/parse in between): equal `all_items()` multiset, mana (±0.01), stones, castle_hp,
  towers (cell + rune recipe), `rune_cost` for every rune, `tower_cost()`. Saving during a wave and restoring
  puts the game in `wave_state == "build"` with `wave` set so that the interrupted wave is played again (no
  skipped wave). Corrupt JSON / wrong version / missing file → `load_game` returns false and changes nothing.
3. Keep tests deterministic (`--seed` fixed via `OS.get_cmdline_user_args` is not available in the runner, so set
   `game.seed_value`-independent cells: pick buildable cells from `game.wb.buildable`). Give enough mana/stones
   directly (`game.mana = 99999`).
4. Also deliver `README.md` (how to run, what each test covers) and the `RESULTS_on_main.md` above.
Do not modify any non-test file of the clone. Finish with a short summary.
