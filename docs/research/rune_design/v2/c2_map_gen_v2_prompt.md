# Task C2-v2 — map generator v2: river + bridge, elevation, rocky ground, voxel-grid props, outer apron

You are a worker. Write ONLY inside `docs/research/map_gen_v2/` (create it). You may READ your own earlier
work in `docs/research/map_gen/` and start from a copy of its `map_gen.gd`. Do not read, list or write
`production/tileset/` (owned by another agent) and do not touch any other project file.
Godot: `/usr/bin/godot` 4.7.2, GDScript 2.0. Pure data — no scene/mesh code. Single seeded RandomNumberGenerator.

Keep every v1 convention (cells, N=1 E=2 S=4 W=8, rotate_mask CCW order [E,N,W,S], `rot` = CCW quarter turns,
checkerboard `_b` tone on (x+y)%2==1, path rules, spawn/castle rules, `blocked` castle cells, determinism,
`path_straight_specks` ~25%). New signature: `generate(seed:int, w:int = 22, h:int = 14, apron:int = 8) -> Dictionary`.

## 1. Every map must contain all three: a river, an elevated plateau, a rocky area

### River (+ one bridge)
- Tiles (canonical WATER masks at rot 0): `river_straight` = E|W, `river_corner` = N|E, `river_t` = N|E|W,
  `river_cross` = 15, `river_end` = S. Use only straight + corner for the river route.
- `bridge_crossing` tile: canonical LAND mask N|S and WATER mask E|W. Where the path (going E–W there) crosses a
  N–S river cell, use `bridge_crossing` with the rot that maps (land N|S, water E|W) onto (path mask, river mask)
  — i.e. rot 1. Toned `_b` like everything else.
- The river runs from the NORTH edge (y = h-1) to the SOUTH edge (y = 0), crosses the path EXACTLY once, and only at
  a path cell whose path mask is exactly E|W, and whose both path neighbours (x-1,y), (x+1,y) are also E|W cells
  (so the bridge sits in a straight run). Choose the crossing column x in [4, w-6].
- Shape: mostly straight N–S, with 0..2 sideways jogs of 1..3 cells (Manhattan polyline, 4-adjacent, no repeated
  cells, no two non-consecutive river cells 4-adjacent → only straight/corner tiles). Jogs must not happen in the
  row of the bridge or the rows directly above/below it (bridge needs straight N–S river neighbours).
- No river cell except the bridge may be 4-adjacent OR equal to any path cell; river never touches `blocked`.
- Edge cells keep the off-map bit: the top river cell has N set, the bottom river cell has S set (mask must still be
  a valid straight/corner, so the edge cells are vertical).
- Each tile dict gets `water` (int mask, 0 if none) in addition to `mask` (land mask). River/bridge cells are NOT
  buildable and get no props except reeds (below).

### Elevation (plateau, level 1)
- 1 or 2 plateau regions, each an axis-aligned rectangle of 2..4 × 2..3 cells, tile id `plateau_grass_l1`
  (toned, random rot 0..3), `level` = 1. Region cells: not path, not river, not blocked, not 4-adjacent to path or
  river cells, and regions do not touch each other (Chebyshev distance ≥ 2). At least one region is at Chebyshev
  distance ≤ 2 from the path (so it is useful high ground). Plateau cells ARE buildable (towers go on top).
- For each region add exactly one `stairs_stone` tile (toned) on a level-0 cell 4-adjacent to the region, not path,
  river or blocked. Canonical stairs climb from S (low) to N (high): choose rot so that rotate_mask(N, rot) points
  from the stairs cell INTO the plateau cell. Stairs cells: not buildable, no props, `level` 0.
- Every tile dict gets `level` (0 or 1).

### Rocky area
- 1 cluster of 2..4 "mountain" cells (4-connected, level 0 grass tiles), Chebyshev distance ≥ 2 from path and river,
  not blocked, not plateau, not stairs, preferably touching the map border. Each mountain cell gets one centred
  prop `deco_rock_mountain_a` or `_b` (large) and 50% chance of an extra `deco_rock_outcrop` (large). Not buildable.
- Around the cluster (cells within Chebyshev 2 that are otherwise forest/open), raise the chance of rock props:
  `deco_rock_outcrop`, `deco_rock_block_a`, `deco_rock_block_b`, `deco_boulder_large`, `deco_stone_pair`.
- Return `mountains: Array[Vector2i]`, `plateaus: Array` of `{rect: Rect2i, stairs: Vector2i, stairs_rot: int}`,
  `river: Array[Vector2i]` (north → south), `bridge: Vector2i`.

## 2. Props snap to the 0.04-unit voxel grid (50 × 50 voxels per tile)
Every prop is now placed by voxel anchor instead of a float offset:
`{cell: Vector2i, id: String, rot: int, anchor: Vector2i, foot: Vector2i, level: int, large: bool}`
- `foot` = footprint in voxels AFTER rotation: table value [fx, fz] → `Vector2i(fx, fz)` for even rot,
  `Vector2i(fz, fx)` for odd rot. `anchor` = the footprint's minimum corner in tile-local voxel coords
  (u east 0..49, v north 0..49). The whole footprint must lie inside the tile: 0 ≤ anchor, anchor+foot ≤ 50.
- Per cell keep a list of reserved rectangles; a new prop must not overlap reserved rects. After placing a TREE,
  reserve only its centre core (16 × 16 voxels around the footprint centre — canopies may touch/overlap, like a
  forest); after any other prop reserve its footprint grown by 2 voxels. Margin from tile edge: 0 for trees and
  mountains, 2 for other large props, 1 for small/tiny props. Mountains are centred (anchor = (50-foot)/2,
  integer division). Try up to 24 random anchors per prop; skip the prop if none fits.
- Forest cells (value noise clusters as in v1, border bias, Chebyshev ≥ 2 from path/river/stairs, also allowed on
  plateau cells but leave ≥ 50% of each plateau region tree-free): 3..5 trees per forest cell, ids from TREE list
  + variant suffix from ["", "", "_warm", "_cool"]. Mark forest cells as not buildable (large).
- Open buildable cells: 40% chance one SMALL prop, plus 0..2 TINY props (all `large: false`, removed by the game
  when a tower is built). Plateau cells get these too (with `level` 1).
- Straight river cells: 30% chance of one `deco_reeds` (large: false, not buildable anyway) whose footprint lies
  entirely in the bank band: for a river flowing E–W (water mask E|W) the band is v ∈ [0, 11] or v ∈ [38, 49];
  for N–S flow the band is u ∈ [0, 11] or u ∈ [38, 49].

ID lists:
- TREE: deco_tree_cubes_a ×2, deco_tree_cubes_b ×2, deco_tree_cubes_c, deco_tree_box_big, deco_tree_box_side,
  deco_tree_box_tall, deco_tree_round, deco_tree_box_small (weights by repetition).
- LARGE (non-tree, rare on open cells near forests): deco_rock_outcrop, deco_rock_block_a, deco_rock_block_b,
  deco_bush_block_a, deco_bush_block_b, deco_log_short, deco_boulder_large.
- SMALL: deco_bush_block_c, deco_flower_clover_white, deco_flower_clover_red, deco_flower_clover_blue,
  deco_rock_block_c, deco_stone_pair, deco_bush_single.
- TINY: deco_grass_tiny ×4, deco_flower_tiny_white, deco_flower_tiny_yellow.
Footprints [fx, fz] in voxels (unrotated):
```
deco_boulder_large 18,15  deco_bush_block_a 19,16  deco_bush_block_b 24,15  deco_bush_block_c 14,14
deco_bush_single 11,11  deco_flower_clover_* 8,8  deco_flower_tiny_* 3,3  deco_grass_tiny 5,4
deco_log_short 14,5  deco_reeds 7,5  deco_rock_block_a 26,24  deco_rock_block_b 22,20  deco_rock_block_c 36,28
deco_rock_mountain_a 44,44  deco_rock_mountain_b 42,42  deco_rock_outcrop 22,22  deco_stone_pair 13,12
deco_tree_box_big* 44,36  deco_tree_box_side* 31,23  deco_tree_box_small* 13,13  deco_tree_box_tall* 21,21
deco_tree_cubes_a* 28,34  deco_tree_cubes_b* 34,32  deco_tree_cubes_c* 28,29  deco_tree_round* 42,42
```
(`*` = also the `_warm` / `_cool` variants.)

## 3. Outer apron (decorative ring so the camera never shows empty space)
- `apron_tiles`: same tile dicts for every cell with x in [-apron, w+apron-1], y in [-apron, h+apron-1] that is
  OUTSIDE the map. Grass (toned by (x+y) with posmod so negatives work), plus:
  - the path continues straight WEST from the spawn to x = -apron (path_straight E|W, specks allowed). The spawn
    cell's land mask in `tiles` now also has W set (it is a through-piece, not `path_end`).
  - the river continues straight north from its top cell to y = h+apron-1 and straight south from its bottom
    cell to y = -apron (river_straight, N|S).
  - optional: 0..2 extra mountain clusters and plateau rectangles in the apron are welcome (same rules).
- `apron_props`: same prop format. Dense forest on ≥ 60% of apron cells that are Chebyshev ≥ 2 from the apron path
  and river (3..5 trees each), rocks near apron mountains, tiny props elsewhere, reeds on apron river.
- Return `apron` (int) too.

## 4. Output summary (all keys)
`size, apron, spawn, castle, path, path_world, river, bridge, plateaus, mountains, tiles, buildable, blocked,
props, apron_tiles, apron_props`. `buildable` = cells inside the map that are grass or plateau, not path, river,
bridge, stairs, blocked, mountain or forest/large-prop cells; keep v1's rule that grass cells 8-adjacent to the
path stay buildable (no forest there). Keep ≥ 40 buildable cells.

## Deliverables (in docs/research/map_gen_v2/)
- `map_gen.gd` (`extends RefCounted`, no class_name, static `generate`), `project.godot` (config_version=5,
  GL Compatibility), `README.md`.
- `test_map_gen.gd` (`extends SceneTree`): seeds 1..300 — determinism; all v1 rules; river/bridge rules (single
  crossing, bridge rot/masks, river tiles' rotate_mask(canonical water mask, rot) == water mask, water masks of
  neighbours agree incl. through the bridge, edge bits); plateau/stairs rules (stairs rot points into its plateau);
  mountain rules; prop rules (footprint inside tile, foot matches table+rot, no overlap between non-tree props in
  a cell, tree cores do not overlap, reeds in bank band, no props on path/bridge/stairs); buildable rules; apron
  coverage (every apron cell exactly once, no overlap with map cells, path/river continuation and masks agree at
  the map edge). Print `N/300 passed`, exit 1 on failure.
- `ascii_preview.gd` — like v1 plus `~` river, `=` bridge, `^` plateau, `/` stairs, `M` mountain, `T` forest; it
  prints the apron too (lower-case letters). Save seeds 1, 2, 3 to `previews/seed_N.txt`.
Run `godot --headless --path docs/research/map_gen_v2 --script test_map_gen.gd` until 100% pass.
Also time `generate()` for one seed with apron 8 and report it (must be < 150 ms). Finish with a short summary.
