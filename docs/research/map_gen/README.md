# C2 deterministic map generator

Self-contained Godot **4.7.2** / GDScript 2.0 data module, with no plugins,
scene creation, mesh code or dependency on the parent project.

```gdscript
const MapGen = preload("res://docs/research/map_gen/map_gen.gd")
var map: Dictionary = MapGen.generate(12345) # Optional width=22, height=14.
```

`generate(seed: int, w: int = 22, h: int = 14) -> Dictionary` is static.
It returns `size`, `spawn`, `castle`, typed `path`, `tiles`, typed `buildable`,
`props`, typed `path_world`, and an additional typed **`blocked`** array for
integration. Data has no object references and can be compared with `var_to_str`.
The generator does not mutate global RNG state or retain state between calls.
Identical arguments reproduce the entire dictionary on this Godot version.

Grid north is **+y**. Cell centres map to `(x * 2.0, 0, -y * 2.0)`.
Masks are N=1, E=2, S=4, W=8. `rotate_mask(mask, k)` moves E→N→W→S,
and tile rotations always use the smallest matching quarter turn, including
checkerboard and speckled variants. Spawn is a one-connection `path_end`
with mask E; the castle endpoint has mask W. No connection extends off-grid.

Routes progress east through runs of **3–6 cells including endpoints**
(2–5 steps), separated by north/south runs of the same length. Using a
two-step minimum keeps nonconsecutive route cells from touching. Rejection
checks impose `ceil(1.7*w)..floor(2.6*w)` cells, interior spawn/castle y,
and a north/south span of at least `h-5`. Up to 512 seeded candidates are
tried, followed by a deterministic simple S-curve fallback. The fallback
is tested directly. Dimensions below 8×7 or dimensions for which no valid
route is found return `{}` with an error rather than a partial/invalid map.
The MVP contract and 40-buildable-cell guarantee are verified at 22×14;
18×10, 26×16 and 30×18 are also covered. Extreme aspect ratios may be infeasible.

Castle reservation uses **Chebyshev distance ≤1** and `x >= castle.x`.
At default dimensions this reserves six cells (including the path endpoint):
`x=castle.x..castle.x+1`, `y=castle.y-1..castle.y+1`. Reserved cells get tiles
but no props and are never buildable. Nonblocked grass within Chebyshev
distance 1 of the route always remains buildable.

A smoothly interpolated value-noise lattice (four-cell spacing, filled only
from the map RNG) groups large props away from the route. The highest-scored
24% of eligible cells receive large props, rounded to the nearest cell.
A border bonus and tree-biased selection frame the map with forest.
Small cosmetic props appear independently on approximately 12% of buildable
cells; callers should remove that prop when building a tower there.
All prop offsets are in tile units, within ±0.3, and rotations are 0–3.

## Run checks and previews

From the parent project root, put Godot's runtime data inside this module
before running the commands (use the same shell):

```bash
map_gen_root="$PWD/docs/research/map_gen"
export XDG_DATA_HOME="$map_gen_root/.runtime/data"
export XDG_CONFIG_HOME="$map_gen_root/.runtime/config"
export XDG_CACHE_HOME="$map_gen_root/.runtime/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

/usr/bin/godot --headless --path docs/research/map_gen --script test_map_gen.gd
/usr/bin/godot --headless --path docs/research/map_gen --script ascii_preview.gd -- --seed 1
/usr/bin/godot --headless --path docs/research/map_gen --script ascii_preview.gd -- --seed 2
/usr/bin/godot --headless --path docs/research/map_gen --script ascii_preview.gd -- --seed 3
```

The preview script prints the map and saves `previews/seed_N.txt` itself.
North is at the top. `S`=spawn, `C`=castle, `#`=path, `T`=large prop,
`.`=buildable, `,`=cosmetic prop, and a space=castle reservation.

The test runner prints `N/300 passed` and exits 1 on **any** failure, including
auxiliary tests. Checks cover deterministic serialization, route spacing and
runs, length/height coverage, complete tile coverage, independent mask rotation,
smallest rotations, checkerboard parity, reciprocal neighbour connections,
world coordinates, castle reservation, prop whitelists/transforms, complete
buildable coverage, protected tower positions, density and forest-border bias.
It also checks signed/extreme seeds, alternate sizes, rotation cycles and
fallback routes. Saved run output is in `validation/test_results.txt`.
