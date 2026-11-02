# C2-v3 map generator

Standalone Godot **4.7.2**, pure deterministic GDScript data generation. Created
from the worker's v2 `map_gen.gd`, test runner and ASCII preview. The original
file hashes are recorded in `validation/v2_source_hashes.sha256`; v2 is unchanged.
All deliverables, runtime data and verification files stay in this directory.
No scene integration, asset loading, rendering, global random calls or retained
state. Each `generate()` call creates exactly one seeded RandomNumberGenerator.

```gdscript
const MapGen = preload("res://docs/research/map_gen_v3/map_gen.gd")
var map: Dictionary = MapGen.generate(1, 22, 14, 8)
```

## Data contract retained from v2

`static generate(seed: int, w: int = 22, h: int = 14, apron: int = 8) -> Dictionary`
returns exactly these 16 keys:

```
size, apron, spawn, castle, path, path_world, river, bridge, plateaus,
mountains, tiles, buildable, blocked, props, apron_tiles, apron_props
```

Cell arrays are `Array[Vector2i]`, and `path_world` is `Array[Vector3]`.
Tiles have `{cell, id, rot, mask, water, level}`. Plateaus have
`{rect, stairs, stairs_rot}`. Props retain exactly
`{cell, id, rot, anchor, foot, level, large}` and contain no float offset.
`foot` is the integer footprint after rotation; `anchor` is its minimum corner
in local tile voxels. `level` inherits the supporting tile. Trees, mountains
and other large props block building; small/tiny props are removable cosmetics.

The existing scale contract remains 50x50 voxels per 2-unit tile. North is
+cell.y, mapping cell centres to `(2*x, 0, -2*y)`. No geometry or competing
scale constants are introduced. Masks are N=1, E=2, S=4, W=8. Rotations are
CCW quarter turns, E -> N -> W -> S. `_b` checkerboard parity applies to
negative apron coordinates too. Level is semantic; a renderer supplies height.

## River

A seeded one-dimensional value-noise field spans the full expanded map and
apron. Smoothstep interpolates alternating, randomly sized extrema around a
slowly drifting centre. A bounded rasterizer samples this same field in both
the map and apron. It separates horizontal transitions by at least one full
vertical step, preventing staircase self-contact and retaining straight/corner
tiles only. There are **3..6 lateral bends**, each **1..3 cells**, inside the
map, with at least two changes of left/right tendency. Horizontal span is at
most eight cells. Candidate sampling is bounded to 48 profiles per route;
existing route selection remains bounded to 512 attempts plus the v1 fallback.

There is exactly one bridge in a three-cell E-W straight path run, with
straight N-S water immediately north and south. Bridge row and neighbouring
rows cannot bend. River cells avoid castle reservations and every other path
cell and its four-neighbours. As in v2, the two immediate bridge neighbours
necessarily touch the bridge path cell. Nonconsecutive river cells cannot be
four-adjacent. Map edge water stays N-S straight with off-map N/S bits.

The same noise profile continues beyond both map endpoints and exits at the
outer N/S apron boundaries. Both apron sides must bend when apron >=4. Aprons
0..3 retain correct continuation and exits; their short length cannot always
fit a lateral run between straight seam and outer edge tiles. No apron river
is synthesized as an unrelated straight extension. Its full ordered route is
internal only; the public `river` array still contains only map cells.

## Forests and decorations

Two octaves of seeded smooth value noise use weights 0.72/0.28 and effective
wavelengths eight/four cells. Ranked noise thresholds choose connected-looking
organic blobs rather than independent cell rolls. Main forest targets 42% of
eligible cells, with the existing edge preference and buildable-cell budget.
Apron forest targets 84%, producing larger, deeper woods and preserving the
v2 minimum of 60%. The map/apron seam shares the same noise and depth field.
Trees remain Chebyshev >=2 from paths, water and stairs; at least half of each
plateau remains tree-free. No optional isolated trees are added.

After the entire forest mask is selected, an eight-neighbour BFS computes
Chebyshev distance to non-forest cells, including outside the expanded frame.
The forest edge has depth 1. Every forest cell has exactly one centred tree:

| Depth | IDs |
| --- | --- |
| 1, small | `deco_tree_box_small`, `deco_tree_cubes_c` |
| 2, medium | `deco_tree_cubes_a`, `deco_tree_cubes_b`, `deco_tree_box_tall` |
| >=3, big | `deco_tree_box_big`, `deco_tree_round`, `deco_tree_box_side` |

ID within the tier, rotation and seasonal suffix are seeded draws. Suffix
weights remain `"", "", "_warm", "_cool"`. Small tree size does not change the
v2 `large=true` blocking semantics for forest cells.

Every cell has zero or one prop. All non-reed props use integer
`anchor = (Vector2i(50, 50) - foot) / 2`, including mountains. Mountains have
exactly one mountain model and no extra outcrop. Cells near the mountain
cluster prefer one rock; other large props retain their route clearances and
buildable-cell budget. About 35% of open buildable cells have one SMALL or
TINY cosmetic. No decorations occupy path, bridge, stairs or blocked cells.

Straight non-bridge river cells retain the 30% reeds chance. A reed is centred
along its bank, and across one of the existing 12-voxel bank bands, selected
randomly. The bank-axis anchor is `(12 - foot_axis) / 2`, plus 38 for the far
bank; the other axis uses `(50 - foot_axis) / 2`. This explicit bank-centre
exception keeps the water channel clear. Corners have no reeds.

## Other v2 rules retained

The route remains eastward, four-connected and non-self-touching, with
2..5-step runs, length `ceil(1.7*w)..floor(2.6*w)`, and vertical span >=h-5.
Spawn x=0 and castle x=w-3 have y in 2..h-3. Spawn has W|E and continues
through the west apron. The six-cell castle reservation remains unchanged.
Straight path speckles retain their 25% probability.

There are one or two non-touching 2..4 by 2..3 plateaus, correctly facing
stairs and one connected 2..4-cell mountain cluster. At least one plateau is
within Chebyshev two of the path. At least 40 cells remain buildable. Grass
and plateau ground eight-adjacent to path remains buildable, excluding stairs,
water and castle reservations. Every cell of the expanded apron is covered.

Inputs smaller than 12x9, negative aprons and infeasible layouts return `{}`
with an error; they are never silently resized or reseeded. Default 22x14 is
the 300-seed acceptance target. Larger alternate sizes, signed/extreme seeds,
and zero/small aprons are covered by the retained auxiliary tests.

## Run

From the parent project root, keep Godot runtime writes local too:

```bash
map_v3_root="$PWD/docs/research/map_gen_v3"
export XDG_DATA_HOME="$map_v3_root/.runtime/data"
export XDG_CONFIG_HOME="$map_v3_root/.runtime/config"
export XDG_CACHE_HOME="$map_v3_root/.runtime/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

/usr/bin/godot --headless --path docs/research/map_gen_v3 --script test_map_gen.gd
/usr/bin/godot --headless --path docs/research/map_gen_v3 --script ascii_preview.gd -- --seed 1
/usr/bin/godot --headless --path docs/research/map_gen_v3 --script ascii_preview.gd -- --seed 2
/usr/bin/godot --headless --path docs/research/map_gen_v3 --script ascii_preview.gd -- --seed 3
```

The independent v2 contract oracle is retained. Its superseded 0..2 river
jogs, straight apron river, 3..5 trees, random anchors, multiple tiny props and
40% small-only decoration checks are replaced with v3 rules. It independently
checks depth by expanding square rings, reconstructs the full river from
actual tiles and traverses it for connectivity/non-contact, and checks every
prop's rotated footprint, tier, centring and per-cell count. Unchanged route,
rotation, plateau, stairs, mountain, clearance, buildability, parity, coverage,
seasonal diversity and density checks remain active. Every failed check forces
exit code 1. Complete outputs are compared twice per seed for determinism.

ASCII previews are saved in `previews/seed_{1,2,3}.txt`. Forest size is always
`t` small, `T` medium, `B` big, in the map and apron. Other apron letters are
lowercase; `#` denotes path. Previews are pure-data evidence; no in-game
rendering or visual acceptance is claimed.

## Verified result

Godot **4.7.2**, headless: **300/300 passed**, exit **0**, all auxiliary checks
passed. All 300 paths were unique and all 300 rivers meandered. Speckles:
24.96%; open small/tiny props: 35.30%; eligible river reeds: 29.79%. Both
plateau counts and all 24 tree shape/season IDs were exercised.

Full `generate()` across the 300-seed sweep (engine startup excluded):
**min 32.153 ms, mean 45.160 ms, max 75.832 ms**. Separate full seed-1 call:
**40.784 ms**, below 150 ms. Host load can change timings.

`validation/test_results.txt` records the result; `validation/test_run.log`
contains the full engine transcript. `validation/source_hashes.sha256` binds
the delivered source, README, project configuration and three previews.
