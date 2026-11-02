# Task C2-v3 — map generator v3: natural river meanders, one tree per tile with forest depth, one deco per tile

You are a worker. Write ONLY inside `docs/research/map_gen_v3/` (create it). Start from a copy of YOUR OWN
`docs/research/map_gen_v2/` (map_gen.gd, tests, ascii preview) and keep every v2 rule and output key unless
changed below. Do not read, list or write `production/tileset/` and do not touch other project files.
Godot `/usr/bin/godot` 4.7.2. Pure data, single seeded RandomNumberGenerator, deterministic.

## Changes requested by the user (who looked at in-game screenshots)
1. **River looks too straight.** Make it meander naturally: a smooth random walk from the north edge to the
   south edge with 3..6 sideways bends (lateral swings of 1..3 cells, alternating left/right tendency, using
   seeded 1-D value noise along y so consecutive bends feel like a real river, not a staircase). The river may
   drift across a horizontal span of up to ~8 columns over the map. Keep every v2 hard rule: straight/corner
   tiles only (no two non-consecutive river cells 4-adjacent), exactly one bridge in an E–W straight path run
   with straight N–S river cells directly north and south of the bridge, no other contact with path/blocked,
   off-map N/S bits, apron continuation. In the APRON the river should also keep meandering (continue the same
   noise) instead of being a straight line; it must still exit at the apron's outer N and S edges.
2. **One tree per tile.** Forest cells hold exactly ONE tree, centred in the tile (anchor = (50 - foot) / 2,
   integer division) with random rot. Forest structure via noise: compute for every forest cell its depth =
   Chebyshev (or BFS) distance to the nearest non-forest cell (edge of the forest = depth 1). Tree size by depth
   (with a little seeded randomness, never a big tree on depth 1):
   - depth 1 (forest edge): small — `deco_tree_box_small`, `deco_tree_cubes_c`
   - depth 2: medium — `deco_tree_cubes_a`, `deco_tree_cubes_b`, `deco_tree_box_tall`
   - depth ≥ 3 (core): big — `deco_tree_box_big`, `deco_tree_round`, `deco_tree_box_side`
   Variants `""`, `""`, `_warm`, `_cool` as before. Forest shapes should be organic noise blobs (value noise
   threshold, 2 octaves) so maps get several forests with dense cores that thin out toward their edges; on the
   apron make forests larger/denser so the frame reads as deep woods. Optional: 1..3 isolated single small trees
   in open fields.
3. **One decoration per tile.** Every other decorated cell gets at most ONE prop, centred on the tile
   (anchor = (50 - foot) / 2), random rot: rocks, bushes, flowers, grass tufts, reeds (reeds: keep the v2 bank-band
   rule, but one per river cell, centred along the band). Mountain cells keep exactly one centred mountain prop
   (drop the extra outcrop). Open buildable cells: ~35% get one SMALL or TINY prop (removed when a tower is built).
   Rocky area: cells around the mountain cluster prefer rock props (one each).
4. Keep `foot`/`anchor`/`level`/`large` semantics, `buildable` rules (grass cells 8-adjacent to the path stay
   buildable, no forest there), ≥ 40 buildable cells, plateaus/stairs/mountains rules, apron coverage.

## Deliverables
- `map_gen.gd`, `test_map_gen.gd` (all v2 checks still pass + new: one prop per cell (except none), all
  props centred, forest depth→size tier rule, river has ≥ 3 bends inside the map and is not a straight line,
  apron river also bends), `ascii_preview.gd` (forest glyphs by size: `t` small `T` medium `#`→use `B` big),
  `previews/seed_{1,2,3}.txt`, `README.md`, `project.godot`.
- Run `godot --headless --path docs/research/map_gen_v3 --script test_map_gen.gd` until 300/300 pass; report
  generate() time (< 150 ms). Short summary at the end.
