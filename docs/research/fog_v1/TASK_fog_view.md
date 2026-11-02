# Task: cubic fog-of-war renderer (Godot 4.7 GDScript, GL Compatibility renderer)

Repo: this checkout (RuneCraft MVP, voxel tower defense). Read `scripts/world/visibility.gd` (exploration
state, already written — do not change its API) and `scripts/world_builder.gd` (coordinates). Create ONLY:

1. `scripts/world/fog_view.gd` — `extends Node3D`
2. `shaders/fog_cubes.gdshader`
3. `tools/fog_demo.gd` — `extends SceneTree`, a self-contained visual demo that saves screenshots.

Do not edit any existing file.

## Coordinates
Cell (x, y), y = north → world centre `Vector3(x * 2.0, 0, -y * 2.0)`; a cell is 2×2 world units. Ground top is
y = 0; a plateau cell (level 1) top is y = 0.96. Tallest props (big trees, rock mountains) reach ≈ 2.4 units
above their ground. Camera: orthographic, pitch 30°–52° looking down, any of four 90° yaw rotations.

## API (`fog_view.gd`)
```gdscript
func setup(vis, level_of: Callable) -> void   # vis = visibility.gd instance; level_of(cell: Vector2i) -> int (0/1)
func reveal(cells: Array[Vector2i]) -> void   # cells that just became explored (nearest first): play the reveal
func process_fog(real_dt: float) -> void      # call every frame: rebuild dirty chunks, advance time uniforms
func covers(c: Vector2i) -> bool              # true while fog (static or still dissolving) is drawn on c
var instance_count: int                       # total cube instances currently drawn (for perf reports)
```
- One `MultiMeshInstance3D` per 16×16 chunk (`vis.chunks()`, `vis.chunk_rect(k)`, `vis.take_dirty_chunks()`).
  Rebuild only dirty chunks; at most 4 chunk rebuilds per `process_fog` call (queue the rest).
- NO per-cube nodes, no Tweens per cube. All motion is in the vertex shader from per-instance custom data
  (`MultiMesh.use_custom_data = true`, `INSTANCE_CUSTOM`) and one or two shader uniforms (e.g. `fog_time`) set once
  per frame on a shared ShaderMaterial.
- Reveal animation (~0.7–0.9 s): the cubes of revealed cells must not vanish at once. Move them into a small
  transient MultiMesh (or a reveal pool) whose custom data holds the reveal start time; the shader dissolves them
  (cubes shrink/break apart, drift up and fade) staggered by distance order of `cells`. Remove when done.
  `covers(c)` is true until the dissolve of c ends.

## Look (must read as a voxel world, NOT a flat black overlay)
- Unexplored cells are filled with **cubic mist masses**: columns/stacks of axis-aligned cubes (sub-cell sizes
  0.5–1.0 unit), 2×2 or more per cell, heights varied by a deterministic hash/noise of the cell so the fog top is a
  lumpy cubic cloudscape. The fog MUST fully occlude everything under an unexplored cell from any of the camera
  angles above: the solid core reaches ≥ 2.8 units above the cell's ground (level × 0.96). It must also be
  opaque enough that terrain under it is not visible (terrain there will be hidden anyway, but under the fog is an
  empty void — the dark background must not show through gaps in the interior).
- Different densities: interior cells tall and dense; a few lighter loose cubes floating above the mass.
- **Frontier fragmentation**: cells next to explored cells (`vis.explored_neighbours(c)`) are lower and broken up —
  fewer, smaller, scattered cubes that thin out towards the open area, so the open area's border looks
  fragmented, not a straight wall.
- Slow, light motion: each cube bobs/drifts a few centimetres with its own phase and period (6–12 s); no
  flicker.
- Colours: soft cool mist that fits a green/brown voxel world palette and stays readable: tops pale grey-blue
  (≈ #C9D3D9), sides darker (≈ #8E9BA6), subtle per-cube value variation; it should be lit by the scene's
  DirectionalLight like the voxel terrain (use a lit spatial shader, ALBEDO, low ROUGHNESS effects not needed).
  Optional slight emission so it is not muddy in shadow.
- Performance budget: an 80×80 cell area fully unexplored must stay ≤ ~30k cube instances in total and build
  in < 150 ms. Use one shared BoxMesh.

## Demo (`tools/fog_demo.gd`)
Builds a stand-in world without the game (a grass-coloured ground plane over a 48×48 cell area, a few green box
"trees" and a raised 3×3 "plateau" box), a DirectionalLight3D with shadows, an orthographic camera at pitch 45°,
creates a visibility.gd with rect `Rect2i(-4, -4, 48, 48)`, explores a disk of radius 6 around (12, 12), sets up
the fog, renders a few frames and saves `PNG` screenshots into the directory given by `-- --out DIR`:
`fog_45.png`, `fog_30.png` (pitch 30), `fog_rot.png` (yaw +90°), then calls `reveal()` for a disk of radius 4
around (19, 12) and saves `reveal_0.png`, `reveal_1.png`, `reveal_2.png` at 0.15 s, 0.4 s and 1.2 s, then quits.
Print `FOG_DEMO instances=<n> build_ms=<t>` to stdout.

Run it like this (a headless Wayland compositor gives a real GPU renderer):
`gamescope --backend headless -w 1280 -h 720 -- godot --path . --resolution 1280x720 --script res://tools/fog_demo.gd -- --out res://captures/fog_demo`
(`DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))` first; `get_root().get_texture().get_image().save_png(...)`
after `await process_frame` twice — RenderingServer needs the frames drawn.)

Look at your own screenshots (they are PNG files you can open) and iterate until the fog reads as cubic voxel mist
with a fragmented frontier and visible reveal dissolve. Report the instance count and build time.

## Acceptance
- The demo runs without SCRIPT ERROR and writes the six PNGs under `captures/fog_demo/`.
- `bash tests/run.sh` still prints `1462/1462 checks passed` (you should not need to touch anything it uses).
- Only the three new files (plus the captures).
