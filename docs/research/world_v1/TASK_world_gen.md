# Task: large deterministic world generator (Godot 4.7 GDScript, pure data)

Repo: this git checkout (RuneCraft MVP). Do NOT edit existing files except where stated. Create:

1. `scripts/world/world_gen.gd` — `extends RefCounted`, static API:
   `static func generate(seed: int, w: int = 64, h: int = 64, apron: int = 6) -> Dictionary`
2. `tests/world/validate_worlds.gd` — `extends SceneTree` headless validator (see below).

Run with: `godot --headless --path . --script res://tests/world/validate_worlds.gd -- --seeds 300`
(Godot binary: `/usr/bin/godot`, 4.7.) It must print `WORLD_VALIDATION n/n seeds ok` and exit 0, and write
`tests/world/validation_report.json`.

## Output dictionary — SAME schema as `scripts/map_gen.gd` `generate()` so `scripts/world_builder.gd` can build it

Read `scripts/map_gen.gd` and `scripts/world_builder.gd` first. Keys that must exist with the same meaning/types:
`size` (Vector2i), `apron` (int), `spawn` (Vector2i = path[0]), `castle` (Vector2i = path[-1]), `path`
(Array[Vector2i], ordered from the FAR start to the castle, 4-connected steps), `path_world` (Array[Vector3]
`Vector3(x*2, 0, -y*2)`), `river` (Array[Vector2i] all river cells inside the map), `bridge` (Vector2i, first
bridge), `plateaus` (Array of `{rect: Rect2i, stairs: Vector2i, stairs_rot: int}`), `mountains` (Array[Vector2i]),
`tiles` (Array of `{cell, id, rot, mask, water, level}` for every cell inside the map), `buildable`
(Array[Vector2i]), `blocked` (Array[Vector2i], cells next to the castle), `props` (Array of
`{cell,id,rot,anchor,foot,level,large}`), `apron_tiles`, `apron_props` (same shapes, cells outside the map in
the apron ring).

New keys:
- `bridges`: Array[Vector2i] (all bridge cells).
- `castle_edge`: String, one of `"east","west","north","south"` — the map edge the castle is near.
- `path_len`: int = path.size().
- `regions`: Array of `{id: String, kind: "side", center: Vector2i, cells: Array[Vector2i]}` — 4..10 explorable
  side regions: connected groups of open (non-path, non-water) cells whose every cell is ≥ 4 tiles (Chebyshev)
  away from any path cell. Ids `"reg_%d" % i` in a deterministic order.
- `pois`: Array of `{id: String, kind: "merchant"|"chest"|"event", cell: Vector2i, region: String}` — future
  content anchors (no gameplay). 6..14 per world, at least one of each kind, mostly inside side regions, each on
  a distinct open land cell that is NOT path, water, stairs, blocked, mountain or a large prop cell, and not
  buildable (remove it from `buildable`). Ids must be stable and unique: `"poi_%d_%d" % [seed, i]`.

## Layout rules

- Coordinates: cell (x, y) with y = NORTH (+y). Map cells 0..w-1, 0..h-1.
- **Castle near one edge**: pick the edge from the seed; the castle cell is 3 tiles in from that edge
  (e.g. east → x = w-3), with its perpendicular coordinate in the middle 50 % of the edge. Keep the 2×3
  `blocked` block behind the castle like map_gen does (cells beyond the castle, away from the path), inside the map.
- **Main path**: one single route (NO branches — there are no T or cross path tiles) from a far start to the
  castle. The start is on or near the opposite half of the map (Euclidean distance from the castle ≥ 0.6 × w).
  Length between 2.6·w and 4.2·w cells. It meanders through the whole map (use runs of 3..8 straight cells with
  turns; random-walk/maze with backtracking is fine) and must keep the map_gen rule: a path cell is never
  4-adjacent to a non-consecutive path cell (no touching loops). The path should not run along the outer border:
  keep it ≥ 2 cells from every map edge except where it must reach the castle. The path start (`spawn`) is an
  interior cell; `path[0]` gets the `path_end`-style mask (only its single neighbour) — exactly as map_gen
  gives `path[0]` an extra W bit? NO: here the start is inside the map, so leave `path[0]` with only its one
  neighbour bit (tile `path_end`).
- Available tile ids (no others exist): `grass, path_straight, path_straight_specks, path_corner, path_end,
  bridge_crossing, river_straight, river_corner, plateau_grass_l1, stairs_stone` (+ the `_b` checkerboard
  variant that `map_gen._tile_v2` adds). There is NO path_t/path_cross and NO river_t. Reuse
  `preload("res://scripts/map_gen.gd")` static helpers (`_tile_v2`, `_route_masks`, `_place`, `_forest`,
  `forest_depths`, `_noise_grid`, `_value_noise`, `_rank`, `_near`, `_cell_set`, `_rect_cells`,
  `_stairs_options`, `rotate_mask`) instead of copying them.
- **Rivers**: 1 or 2 rivers, each a 4-connected route that crosses the whole map N→S (or meanders similarly,
  extended into the apron at both ends like map_gen's `full_river`). A river crosses the path ONLY at bridge
  cells, where the path runs straight E-W through the bridge (path mask E|W, its two E/W path neighbours also
  E|W) and the river runs straight N-S through it (tile `bridge_crossing` rot 1 — see `_tile_v2`). Each river
  must cross the path at least once (every crossing is a bridge). Rivers never touch each other, never touch
  the path except at bridges, never enter the blocked/castle cells. No river cell may be 4-adjacent to a
  non-consecutive cell of the same river.
- **Plateaus**: 4..9 plateau rects (2..5 × 2..4), each with one stairs cell, same rules as map_gen `_plateau_ok`
  / `_stairs_options` (not touching path/river/each other). Do NOT enumerate all w·h origins for each plateau
  with full checks if that is slow; random sampling with a bounded number of tries is fine.
- **Mountains**: 3..7 clusters of 2..5 cells (rock mountain props, like map_gen), not near path/river.
- **Forests and props**: same approach as map_gen v3 (noise-ranked forest cells with depth-sized trees, small
  props, reeds on straight river cells, rocks near mountains). Forest coverage ~35–45 % of eligible inside
  cells. Apron: mostly forest like map_gen, plus river continuation; the apron must NOT show a path
  continuation (the path starts inside the map now).
- Everything deterministic from `seed` (use one RandomNumberGenerator seeded with it). Generating twice with the
  same seed must produce identical dictionaries (compare `var_to_str`).
- Speed: one 64×64 world with apron 6 must generate in < 400 ms on a desktop (headless). Report average/max.

## Validator (`tests/world/validate_worlds.gd`)

For seeds 1..N (default 300, `--seeds N`, also accept `--w`, `--h`), check and count failures per rule:
path 4-connected, starts at spawn, ends at castle, no touching loops, no repeated cell, length range, start
distance from castle; every path tile's mask matches its neighbours; castle near its edge; rivers only meet the
path at bridges and every bridge is a valid E-W straight crossing; at least one bridge per river; tiles cover
every map cell exactly once; tile ids exist as `res://assets/tiles/<id>.glb`; prop ids exist as
`res://assets/props/<id>.glb`; buildable cells are non-path, non-water, non-stairs, non-blocked; POIs valid,
unique ids, at least one per kind, not buildable; regions satisfy the distance rule; determinism (generate seed
twice); the walking route from spawn to castle along `path` exists (it is the enemy route); timing. Also run
`MapGen.generate(seed, 22, 14)` for 20 seeds to prove the old generator is untouched.
Write `tests/world/validation_report.json` with per-rule failure counts, avg/max ms, path length stats, and
print one summary line.

## Acceptance
- `godot --headless --path . --script res://tests/world/validate_worlds.gd -- --seeds 300` → 300/300, exit 0,
  no SCRIPT ERROR in the output.
- `bash tests/run.sh` still prints `1462/1462 checks passed` (you must not break existing code; you should not
  need to touch it).
- No edits to existing files. Only the two new files (+ the generated report).
