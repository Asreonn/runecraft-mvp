# Biome atmosphere and environment effects (2026-12-18)

Request (asrin, 18 Dec): light / post-processing polish, water and lava shaders, snowfall, desert wind and similar
effects. Status: **proposal on branch `claude/project-thread-ae1gt6`, waiting for the user's look approval**. Display
only: no gameplay code reads any of it.

## What each biome gets

| Biome | Light and grade | Ground shader | Weather particles |
|---|---|---|---|
| meadow | unchanged light | water sun glints + foam streaks, soft cloud shadows | a little floating pollen |
| mountain | crisp cool sun, cool shadows, light mist | water glints, stronger cloud shadows | snow flurries + white wind streaks |
| glacier | cold sky light + soft blue fill light, white-blue mist | ice floes drifting on the river (`water_mode` 3) | steady snowfall + spindrift along the ground |
| canyon (desert) | warm golden sun, sandy haze, warm vignette, no clouds | water glints | sand dust + sand streaks in strong gusts |
| volcanic | dim warm sun, orange fill from the lava side, stronger glow | lava: drifting basalt crust plates with glowing cracks, heat pulse, bubbles; red lava light on the banks | falling ash + embers rising off the lava |

Trees and plants sway with the biome wind (direction, strength, gusts), the same for every prop and its shadow.

## Where it lives

- Data: `data/biomes_v3.json`, per biome `atmos` (light, `fill`, `post`, `wind`, `clouds`, `weather[]`) and new keys
  in `shader` (`crust_color`, `crust_amount`, `lava_light`, `lava_light_color`, `cloud_tint`, `water_mode` 3).
- Runtime: `scripts/world/biome_atmos.gd` (created by `game.gd _setup_atmos()` after `_setup_env()`; classic maps
  without a v3 biome get nothing). Global shader uniforms in `project.godot`: `rc_wind`, `rc_cloud`, `rc_fx_detail`.
- Shaders: `shaders/ground_tiles.gdshader` (water/lava/ice, `cloud_shade`, `lava_glow`, `drift_plates`),
  `shaders/decor_wind.gdshaderinc` (world wind), `shaders/weather_particles.gdshader` (process: wrap box that follows
  the view, or emission from lava cells), `shaders/weather_draw.gdshader` (unshaded voxel cube / square / streak).
- River coordinate: `terrain_view._flow_image` is now RGF; G = the cell's index along the river, so plates and floes
  are unique along the whole river and stay seamless over tile edges.

## Weather layer keys

`id`, `mode` (`fill` box around the view, or `points` + `source: "lava"`), `amount` (at the start zoom),
`lifetime`, `mesh` (`cube`, `square`, `streak`), `size` [min, max], `velocity`, `wind_speed`, `jitter`, `sway`,
`sway_freq`, `gust`, `spin`, `colors` [a, b], `color_end`, `alpha`, `energy`, `shade`, `height`, `floor`, `fade`,
`flicker`, `spread`, `rise_from`, `zoom_size`.

## Performance and settings

`scripts/graphics.gd`: `weather` low 0 / medium 0.5 / high 1 / ultra 1 (particle count), `fx` low 0 (no cloud
shadows, glints, crust or lava light). Reduced motion halves the weather. Largest layer: glacier snow 1,500 particles.
GPU cost was not measured here (the cloud renders use a software renderer); measure on the PC with
`tools/model_perf/run.sh` / the GPU suites before merging.

## Review tool

`bash tools/duet_render/run.sh --out DIR --clip` renders every biome plus a 3.2 s river clip
(`DIR/clip/<biome>_<seed>.mp4`).
