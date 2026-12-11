# Gameplay sandbox (for combo and balance research)

`tools/sandbox.gd` runs the **real game** headless and fast:
- the same scene, combat runtime, towers, summons and statuses as in play;
- an endless enemy stream;
- a castle that never falls;
- no economy: any recipe, any number of towers.

One simulated minute takes about 2 seconds.

## Commands

```sh
tools/sandbox.sh EXP.json [OUT.json]                          # run one experiment (prints a SANDBOX summary line)
godot --headless --path . --script res://tools/sandbox.gd -- --describe "ice5{ice_shards:[electric3{chain:[ice3]}]}"
godot --headless --path . --script res://tools/sandbox.gd -- --catalog --out catalog.json   # runes, grades, ability ids
```

`--describe` prints what a recipe compiles to: every ability, every donor's contribution, and what is locked at
which grade. It ends with a `COST` line: the recipe's price in mana. `docs/sandbox/catalog.json` is a ready catalogue.

## Recipes

The syntax is `rune<grade>{ability_id:[donor, donor, …], …}`. A donor is itself a recipe, so nesting has no limit.

Examples:
- `fire3`
- `ice5{freeze:[electric3]}`
- `ice5{ice_shards:[electric3{chain:[ice3]}]}`

Rune ids: `fire`, `ice`, `electric`, `poison`, `water`, `stone`, `light`, `blood`, `meteor`, `volcano`, `golem`,
`hive`, `mana`, `wind`. Ability ids and the grade that unlocks them are in the catalogue.

Rules (`docs/RUNE_MECHANICS.md` — current coefficients: DECISIONS RuneKit/BA18):
- A donor brings only the abilities it has at its own grade.
- Depth/width/budget numbers: see DECISIONS (RuneKit vNext + BA18). The old ×0.72 depth, ×0.75 sibling and off-carrier ×0.5/2 s rules below were removed 9 Nov and must not be used for new experiments.
- Summons grafted as donors become mini summons.

## Experiment file

```json
{"world": "classic", "seed": 3, "duration": 60, "warmup": 8, "speed": 3,
 "enemies": {"interval": 0.85, "kinds": ["normal"], "hp": 60, "speed_mult": 1.0, "pack": 1, "pack_gap": 0.25, "start_s": 0},
 "towers": [{"recipe": "ice5{freeze:[electric3]}", "at": 8.0}, {"recipe": "fire3", "at": 12.0, "cell": [5, 7]}],
 "spec": {"budgets.chain_range_tiles": 2.0, "runes.ice.grades.3.freeze": 1.5}}
```

**Top level**

| Key | Meaning |
|---|---|
| `world` | `classic` (22×14, short path) or `large` (64×64, everything explored) |
| `seed` | map seed |
| `duration` | simulated seconds |
| `warmup` | seconds before measuring starts |
| `speed` | simulation speed per frame. 3 is safe; higher steps get coarse. |

**`enemies`**

| Key | Meaning |
|---|---|
| `interval` | seconds between packs |
| `pack` | enemies per pack |
| `pack_gap` | seconds between enemies inside a pack. The spacing in tiles ≈ seconds × 1 tile/s × the kind's speed. |
| `kinds` | cycled: `normal`, `fast` (×0.55 HP, ×1.65 speed), `brute` (×2.6 HP, ×0.7 speed, 25 % armour), `boss` (×12 HP) |
| `hp` | base HP before the kind multiplier. Wave n in the real game has 14 × 1.22^(n−1): wave 5 ≈ 31, wave 10 ≈ 84, wave 15 ≈ 228. |
| `start_s` | path distance in tiles where enemies appear |
| `mode` | `"stream"` (default: the custom stream above) or `"waves"`: the game's real waves back to back — the same packs, kinds, HP curve and bosses as in play. Waves mode uses `from` (first wave, default 1) and `break` (seconds between waves, default 3). `hp`, if given, replaces the HP curve. |

Normal enemies have 10 % armour.

**`towers`**
- `at`: path distance in tiles; the tower goes on the nearest buildable cell beside that point.
- `cell`: an exact cell, used instead of `at`.
- `body`: a tower body id from `data/tower_bodies_v2.json` / `data/supporter_bodies_v1.json`, with `grade` (1–5, default 1). Supporter bodies also accept `mode` (`ally`/`enemy`). New experiments use body fields.
- `class` / `rarity` / `passives`: **legacy parsing, retained for old experiment files** (the sandbox still parses them; live towers are bodies). `class`: `sharpshooter`, `volley`, `siege`, `nova`, `focus`, `trapper`. `rarity`: `common`, `uncommon`, `rare`, `epic`, `legendary`; stats roll deterministically from the experiment seed
  and tower serial. Defaults to common for an explicit class. Omitting both fields keeps the neutral legacy tower.
  `passives`: `[["chain_master", 3], ["echo", 2]]`; ids and integer tiers 1–5 are validated. The list must fit the
  rarity (0 / 1 / 1 / 2 / 2 slots); null slots are filled automatically. Unknown ids / rarity / class or too many
  supports print `SANDBOX_ERROR` and exit 2.
- Base range is 4 tiles, +1 on high ground, then class and rarity modifiers apply.

Example tower:

```json
{"recipe": "electric3{chain:[ice3]}", "at": 8, "class": "volley", "rarity": "epic",
 "passives": [["chain_master", 3], ["echo", 2]]}
```

Each report tower includes `class`, `rarity`, the exact `rolls`, and `passives` (inventory-item dictionaries, with
nulls for empty slots), alongside its existing recipe / cost / damage fields.

**`spec`** overrides any number in `data/rune_mechanics_v1.json`, given as a dotted path. Both the compiler and the
runtime use the new value. Examples:
- `runes.ice.grades.4.freeze`
- `budgets.chain_range_tiles`
- `coefficients.depth_damage`
- `graft_everywhere.mini_summon.power`

## Report (OUT.json)

| Key | Contents |
|---|---|
| `enemies` | spawned, killed, leaked, alive at the end, kills per second |
| `density` | average alive enemies; average gap between consecutive enemies on the path (tiles); average **neighbours within chain range** of an enemy (chains, shards, novas and contagion need neighbours); enemies inside a tower's range |
| `damage` | total and DPS over the measured time (including overkill), and `real_total` / `real_dps`: HP actually removed — use these to judge power |
| `towers` | per tower: recipe, cell, path distance, damage, DPS; `cost_mana` (rune purchases + combines + graft fees, as a player pays) and `tower_stones` (towers get pricier one by one) |
| `events` | counters over the measured time (below) |
| `mini_summons` | mini summons spawned, by kind |

Event counters:
- `kill`, `kill_frozen` (died while frozen), `leak`;
- `freeze` and `freeze_nova`;
- `shard` and `shard_miss` (frozen-death shards that found no target);
- `prop.<Family>.run`, `prop.ChainTransfer.hit` and `prop.ChainTransfer.no_target`;
- `status.<name>` (applications);
- `push`;
- `dmg.<element>` (damage by element) and `real.<element>` (HP actually removed);
- `tower.<id>` (damage by tower).

## Limits
- The simulation is deterministic for the same file.
- Visual effects are not drawn (headless), but lava blobs, meteors and projectiles still fly in game time.
- Enemies walk one path. Density means spacing along that path.
