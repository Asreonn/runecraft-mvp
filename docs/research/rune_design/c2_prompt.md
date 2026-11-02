# Task C2 — deterministic random map generator for a tower-defense MVP (Godot 4.7.2, GDScript)

You are a worker. Write ONLY inside `docs/research/map_gen/` (create it). Do not read, list or write
`production/tileset/` (owned by another agent) and do not touch any other project file.
Godot: `/usr/bin/godot` 4.7.2, GDScript 2.0. No plugins. Pure data — no scene/mesh code.

## Grid conventions (must follow exactly)
- Grid cell `Vector2i(x, y)`, x = east (0..W-1), y = NORTH (0..H-1). World position of a cell centre:
  `Vector3(x * 2.0, 0, -y * 2.0)` (1 tile = 2 units). (Return cells; the game converts.)
- Connection bitmask: N=1, E=2, S=4, W=8. Step vectors: N=(0,+1), E=(+1,0), S=(0,-1), W=(-1,0).
- Tiles and their CANONICAL land masks (at rotation 0):
  `grass`=0, `path_straight`=5 (N+S), `path_corner`=3 (N+E), `path_t`=7, `path_cross`=15, `path_end`=4 (S only).
- Rotation `rot` = number of 90° counter-clockwise quarter turns (Godot rotation_degrees.y = rot*90).
  `rotate_mask(mask, k)`: CCW order is [E, N, W, S]; each set bit moves k steps forward in that order
  (E->N->W->S->E). Pick the smallest k with rotate_mask(canonical, k) == wanted mask.
- Checkerboard tone: if (x + y) % 2 == 1 use the `_b` variant id (e.g. `grass_b`, `path_corner_b`), else the plain id.
  `path_straight` may randomly (seeded, ~25%) use `path_straight_specks` / `path_straight_specks_b` instead.

## generate(seed:int, w:int = 22, h:int = 14) -> Dictionary
Use ONLY a `RandomNumberGenerator` seeded with `seed` (never global randomness) so the same seed gives the same map.
Returns:
- `size`: Vector2i(w, h)
- `spawn`: Vector2i — first path cell, on the WEST edge (x == 0), y in [2, h-3].
- `castle`: Vector2i — last path cell, at x == w-3, y in [2, h-3]. The castle (a 2x2-ish structure) is drawn by the
  game around this cell; reserve cells x >= w-3 within distance 1 of it as `blocked` (not buildable, no props).
- `path`: Array[Vector2i] spawn..castle, 4-adjacent steps, no repeated cell, and NO two non-consecutive path cells
  may be 4-adjacent (so only straight/corner tiles are ever needed; the spawn cell uses `path_end` pointing east-in).
  Shape: a readable meandering route — runs of 2..6 cells, turns, it should wander north/south across the map
  (use most of the height) and move generally east; total length between 1.7*w and 2.6*w. Retry with the rng until
  valid (bounded attempts, then a fallback simple S-curve).
- `tiles`: Array of `{cell: Vector2i, id: String, rot: int, mask: int}` for EVERY cell (grass or path), mask = the
  wanted land mask (grass 0). The path's last cell (castle) uses the straight/corner/end tile that matches its mask.
- `buildable`: Array[Vector2i] — grass cells not blocked, not on the path, not under a large prop. Bias: keep every
  grass cell that is 4- or 8-adjacent to the path buildable (no large props there).
- `props`: Array of `{cell, id, rot, offset: Vector2 (in tile units, -0.3..0.3), large: bool}`.
  Large prop ids (block building): `deco_tree_pine`, `deco_tree_pine_small`, `deco_tree_round`, `deco_boulder_large`,
  `deco_bush_cluster`, `deco_bush_stack`, `deco_log_short`, `deco_crate`, `deco_fence`, `deco_wood_marker`.
  Small prop ids (cosmetic, removed when a tower is built there; allowed on buildable cells): `deco_flower_pair`,
  `deco_flower_single`, `deco_grass_cube`, `deco_bush_single`, `deco_stone_cube`, `deco_stone_pair`, `deco_reeds`.
  Large props: clustered forests/rock groups using seeded value noise, only on cells with Chebyshev distance >= 2
  from the path and not blocked; target ~20–28% of such cells. Small props: ~12% of buildable cells.
  Map border (x==0 or y==0 or y==h-1 or x==w-1), except path cells, should lean to forest to frame the map.
- `path_world`: Array[Vector3] — cell centres of `path` in world units (convenience).

## Also deliver
- `map_gen.gd` (`extends RefCounted`, no class_name; static or instance `generate`).
- `test_map_gen.gd` (`extends SceneTree`): for seeds 1..300 assert: determinism (generate twice → identical,
  compare via var_to_str), path rules above, every path tile's rotate_mask(canonical(id), rot) == its mask and
  masks of neighbours agree (if cell A has bit E then the east neighbour has bit W, etc.), spawn/castle positions,
  length bounds, buildable/blocked/props disjointness rules, at least 40 buildable cells. Print `N/M passed`,
  exit 1 on failure.
- `ascii_preview.gd` (`extends SceneTree`): prints the map for a seed given as `-- --seed N` (`#` path, `T` large prop,
  `.` buildable, `,` small prop, `C` castle, `S` spawn) — save outputs for seeds 1, 2, 3 to `previews/seed_N.txt`.
- minimal `project.godot` (config_version=5, GL Compatibility) and `README.md`.
Run `godot --headless --path docs/research/map_gen --script test_map_gen.gd` until 100% pass.
Finish with a short summary.
