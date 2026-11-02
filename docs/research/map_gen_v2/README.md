# C2-v2 map generator

Standalone Godot **4.7.2**, GDScript 2.0, pure data. All files, runtime data,
ASCII previews and validation reports stay in this directory. No scene, mesh,
asset-loading, parent-project integration, global RNG or retained generator state.

```gdscript
const MapGen = preload("res://docs/research/map_gen_v2/map_gen.gd")
var map: Dictionary = MapGen.generate(1, 22, 14, 8)
```

`static generate(seed: int, w: int = 22, h: int = 14, apron: int = 8) -> Dictionary`
returns exactly:

```
size, apron, spawn, castle, path, path_world, river, bridge, plateaus,
mountains, tiles, buildable, blocked, props, apron_tiles, apron_props
```

`path`, `river`, `mountains`, `blocked` and `buildable` are `Array[Vector2i]`;
`path_world` is `Array[Vector3]`. `tiles` and `apron_tiles` contain
`{cell: Vector2i, id: String, rot: int, mask: int, water: int, level: int}`.
`plateaus` contains `{rect: Rect2i, stairs: Vector2i, stairs_rot: int}`.
Each prop is `{cell: Vector2i, id: String, rot: int, anchor: Vector2i,
foot: Vector2i, level: int, large: bool}`. There are no float offsets.

Grid north is +cell.y. Cell centres map to `(2*x, 0, -2*y)`. The existing
scale contract is unchanged: 50x50 voxels per 2-unit tile, one voxel is 0.04
unit. Prop `anchor` is the minimum corner in tile-local voxels (east, north),
and `foot` is the footprint **after** rotation. Level is semantic data; a
renderer supplies the actual plateau height. This module supplies no geometry.
Masks are N=1, E=2, S=4, W=8; CCW rotation cycles E -> N -> W -> S.
Checkerboard `_b` uses `posmod(x+y, 2)`, including negative apron coordinates.

## Layout

The v1 route sampler, validation, deterministic fallback and value-noise
interpolator were copied from the earlier module. Routes still progress east,
use 2..5-step horizontal and vertical runs, never self-touch, span at least
`h-5` rows, and contain `ceil(1.7*w)..floor(2.6*w)` cells. Spawn is at x=0,
castle at x=w-3, both y values are in 2..h-3. The six-cell east-side castle
reservation remains blocked and receives no props. Straight land pieces have
approximately 25% speckles. Spawn now has W|E and connects to the west apron.

A complete layout is selected in at most 512 seeded route attempts, followed
by the v1 fallback. Every successful result has a north-to-south river,
exactly one bridge in a three-cell E-W straight run, one or two plateau
rectangles with stairs, and one connected 2..4-cell mountain cluster (border
seeds preferred). Jogs shift the river sideways by 1..3 cells, at most twice,
and avoid the bridge row and its two neighbouring rows. Off-map river bits
remain set on the north/south boundary cells. The bridge is always CCW rot 1:
land N|S -> E|W, water E|W -> N|S. Plateau stairs rotate canonical N toward
their own region. At least one plateau lies within Chebyshev 2 of the path.

The river clearance wording needs one unavoidable topological exception:
the two river cells directly north/south of the bridge are allowed to touch
**the bridge path cell**. Otherwise no river cell may equal or be 4-adjacent
to any path cell. Without that exception a connected crossing is impossible.
The implementation and independent tests enforce exactly this interpretation.

Maps smaller than 12x9, negative aprons, and infeasible layouts return `{}`
with an error instead of returning partial terrain. Default 22x14 is the
300-seed acceptance target; alternate sizes and apron 0/1/3/4 are also tested.
No silent resizing or seed changes occur.

## Props and building

Trees use the requested weighted ID list and seasonal suffix draws. Forest
cells get 3..5 trees. Initial random packing gets six candidate trees, each
with up to 24 anchor attempts. If fewer than three fit, the cell is repacked
with one centred weighted tree and small trees in separated corner slots.
This bounded fallback preserves density, in-tile footprints and trunk spacing.
Trees reserve 16x16 integer core rectangles around their footprint centre
(integer half-foot rounding); canopies can overlap. Other props reserve their
footprint grown by two voxels. New reservations may not intersect existing
reservations. Small/tiny and non-tree large props retain 1/2-voxel edge margins;
trees and centred mountains have zero margin.

The optional mountain outcrop gets a 50% **placement attempt**. A centred
42/44-voxel mountain leaves no room for a 22-voxel outcrop under the required
reservation rule, so that outcrop is skipped after 24 failed anchors. Extra
rocks are concentrated in nearby eligible cells instead. This preserves the
explicit skip-on-no-fit and non-overlap rules rather than overlapping models.

Main-map forest ranks a smooth four-cell value-noise lattice with border bias,
targeting 24% of eligible cells. Forests stay Chebyshev >=2 from path, river
and stairs. Plateau forests are allowed, with at least half of each region
left tree-free. Open cells have a 40% small-prop chance and 0..2 tiny attempts;
cosmetic props inherit the plateau's level and remain removable/buildable.
Rare large props near forests and increased rock chances around mountains
block their cells. A budget protects at least 40 buildable cells. Grass and
plateau cells 8-adjacent to land path remain buildable unless they are stairs,
water, or castle-reserved cells. No props occupy path, bridge, stairs or blocked
cells. Straight river cells have a 30% reeds chance, wholly within a 12-voxel
bank band. River corners have no props.

The apron covers every cell in the expanded rectangle outside the map, even
when apron=0. Land continues west from spawn, and water north/south from the
river endpoints, retaining outbound bits at the apron perimeter. Apron forest
targets 72% of eligible cells, exceeding the 60% requirement. Elsewhere it has
0..2 tiny props; straight apron river cells can receive reeds. Optional apron
mountains/plateaus are not generated.

## Run

From the parent project root, set project-local Godot runtime directories:

```bash
map_gen_v2_root="$PWD/docs/research/map_gen_v2"
export XDG_DATA_HOME="$map_gen_v2_root/.runtime/data"
export XDG_CONFIG_HOME="$map_gen_v2_root/.runtime/config"
export XDG_CACHE_HOME="$map_gen_v2_root/.runtime/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

/usr/bin/godot --headless --path docs/research/map_gen_v2 --script test_map_gen.gd
/usr/bin/godot --headless --path docs/research/map_gen_v2 --script ascii_preview.gd -- --seed 1
/usr/bin/godot --headless --path docs/research/map_gen_v2 --script ascii_preview.gd -- --seed 2
/usr/bin/godot --headless --path docs/research/map_gen_v2 --script ascii_preview.gd -- --seed 3
```

The test runner validates seeds 1..300 twice for full-output determinism, all
v1 route conventions, independent canonical rotations, reciprocal land/water
connections, bridge/jog/boundary rules, plateau/stair clearance and facing,
mountain connectivity, footprints and margins, pairwise reserved rectangles,
reeds bank bands, exact buildable coverage and apron coverage/continuations.
It checks aggregate speckle/small-prop/reeds rates, route diversity, forest
border bias, seasonal tree variety, signed/extreme seeds, alternative sizes,
zero-width aprons, v1 fallback, and all 16 rotation masks including negative
turns. It prints `N/300 passed` and exits 1 on **any** failure, including an
auxiliary check or single-call timing >=150 ms. Persistent results are saved
in `validation/test_results.txt`.

ASCII previews print and save `previews/seed_N.txt`. North is up; S=spawn,
C=castle, #=path, ~=river, ==bridge, ^=plateau, /=stairs, M=mountain,
T=forest, R=large rock/bush, comma=cosmetic, dot=open. Apron letters are lower
case and side bars mark the map boundary. Forest glyphs take precedence over
plateau glyphs. These are data previews; no rendered-game evidence is claimed.

## Verified result

Godot 4.7.2 headless: **300/300 passed**, exit code **0**, with all auxiliary
checks passing. The sweep produced 300 unique paths, 24.87% straight speckles,
39.84% small props on buildable cells, 30.43% reeds on eligible straight river
cells, 133 jogged rivers, 153 maps with two plateaus, and all 24 distinct
shape/season tree IDs. One complete `generate(1, 22, 14, 8)` call measured
**90.283 ms**, below 150 ms (engine startup excluded). Timings vary by host
load. The exact report is `validation/test_results.txt`; requested previews
are `previews/seed_1.txt`, `seed_2.txt`, and `seed_3.txt`.

`validation/source_hashes.sha256` binds the delivered source, project config,
README and requested previews to this final validation. All verification was
headless pure-data verification and saved ASCII inspection.
