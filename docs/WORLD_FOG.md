# Large world, enemy entries, cubic fog of war, scout wisp (2026-11-01)
> **SUPERSEDED IN PART:** BD/D1 six permanent camps replace the fixed entry schedule (DECISIONS decision 14); compact world size and save v14 replace the 64×64 / v3 statements below. Content points are live gameplay on roads runs. History only where it conflicts.

Decisions 13–15 in `docs/DECISIONS.md`. The UI (Craft v6, inspector, HUD) is unchanged; only the world, fog,
camera bounds, exploration and input mapping are new. The classic 22×14 map is still there: `--world classic`.

## Files

| File | Role |
|---|---|
| `scripts/world/world_gen.gd` | Deterministic 64×64 generator (Codex c2): castle near one edge, one long route, rivers + bridges, plateaus, mountains, forests, side regions, content points. Same dictionary schema as `map_gen.gd`. |
| `scripts/world/visibility.gd` | Exploration data only: unexplored / explored (state 2 "visible" reserved), per-consumer dirty chunks, RLE save blob with full validation. |
| `scripts/world/terrain_view.gd` | Terrain + props + apron as MultiMeshes per 16×16 chunk, **explored cells only**; small props hidden when zoomed far out; flat tiles cast no shadow. |
| `scripts/world/fog_view.gd` + `shaders/fog_cubes.gdshader` | The fog look (below). One MultiMesh per chunk, motion in the shader, no per-cube nodes. |
| `scripts/world/probe.gd` | Scout wisp. |
| `scripts/world/world_rules.gd` + `data/world_v1.json` | Size, apron, start reveal radius, wisp speed / sight, entry stages. |
| `scripts/world/world_runtime.gd` | Glue: builds visibility before the world, attaches fog / wisp / rift, per-frame update, enemy visibility, entries, save blob. `game.gd` only calls it. |
| `tests/world/validate_worlds.gd` | 300-seed generator validation (c2). |
| `tests/world/run_world.gd` | Exploration / fog / entry / save / aspect checks with a real renderer (+ captures). |
| `tools/fog_demo.gd`, `tools/perf_probe.gd` | Fog demo + checks; old vs new world performance. |

## World

- 64×64 cells (2 units each) + 6-cell apron; configurable (`data/world_v1.json`, `--world 80`).
- Castle 3 cells from one edge (any of four), in the middle half of that edge.
- One route from a far start (≥ 0.6 × width from the castle), 2.6–4.2 × width long (167–187 cells over 300 seeds),
  never touching itself, ≥ 2 cells from the border. No branches (no T / cross path tiles exist).
- 1–2 rivers crossing the whole map, meeting the route only at straight bridges; 4–9 plateaus with stairs; 3–7
  mountain clusters; noise-ranked forests with depth-sized trees; apron forest + river continuation and **no** path
  continuation (the route start is inside the map).
- 4–10 **side regions** (open areas ≥ 4 cells from the route) and 6–14 **content points** (`merchant`, `chest`,
  `event`; id `poi_<seed>_<n>`, stable per seed). Data only, no gameplay yet. The save has an empty
  `world.content` map keyed by those ids, so a later chest / offer can stay consumed across save / load.
- Generation: 300/300 seeds valid, **117 ms average, 156 ms max** (validator re-run after integration); the old
  generator still gives the same maps (20/20).

## Enemy entries

- ~~The whole route is precomputed (`map.path`, far start → castle). Wave n enters at a fixed distance from the
  castle: **24 tiles** (waves 1–3), 34 (4–6), 46 (7–9), 60 (10–13), 76 (14–17), 96 (18+). These are the stages in
  `data/world_v1.json` and the hook for future progression.~~ (Struck 2026-12-11: superseded by BD/D1 camps — decision 14 in DECISIONS; exploration never moves entries.)
- **Exploring never changes an entry.** The test explores the whole route and checks that the entries are unchanged.
- Enemies on unexplored cells keep walking (simulation unchanged) but are not drawn, and towers do not target them.
- When the entry cell is explored, a stone **rift** marks it and enemies rise out of it with a ring flash, instead
  of popping into view. Wave plan, timing, early call and between-waves saving are unchanged.

## Fog of war

The look was changed with the user's feedback three times. The final version is:

- **Flat, opaque, minimal.** One slab over all unexplored cells, with the same flat top everywhere and straight
  cell-aligned edges. It is opaque, so nothing below it can be seen.
- **Tile-by-tile colour.** Each cell picks a muted mist tone (cool grey, lavender, sage, warm stone) from slow world
  noise, with a small per-tile step. Neighbours stay close, so the colour transitions are soft and the slab never
  reads as one dead plane. There are no grid lines: gameplay never draws grid borders.
- **Only the border moves.** Fogged cells next to explored ground are 2×2 blocks that heave up and down out of
  step. Small cubes keep bubbling up along the edge, growing, rising and vanishing in a loop.
- **Reveal.** An explored cell's slab breaks into four blocks that shrink and lift away, nearest cells first.
- **No leaks.** Unexplored terrain, path, props, the rift and content points are not in the scene at all, so a high
  object cannot show through the fog from any camera angle or rotation.
  - Exception, at the user's request: under the moving **border** cells only the flat **ground tile** is drawn, so
    the gaps between the moving blocks show ground instead of a void. Props are never drawn there.
  - Tested: no instance of a deep-fog cell, no prop of any unexplored cell, border tiles present, and fog covering
    every unexplored cell.
- **Cost.** 80×80 cells fully fogged = 480 instances, built in 16 ms. Each chunk rebuilds only when it is dirty,
  at most 4 chunks per frame.

![](world/fog_border.gif)

In game: `world/border_ingame.gif`.

## Exploration

- At the start, a disk of radius 7.5 around the castle is explored.
- **Moving or zooming the camera never explores.** Tested by panning to every corner and to the route start.
- The **scout wisp**: right-click the ground when nothing is selected and the build mode is off. The same click
  still cancels the build mode or a selection first.
  - It flies straight to the target at 5 tiles/s in simulation time (it follows game speed and pause).
  - It crosses rivers, plateaus and forests, and explores a radius of 3.5 around itself, permanently.
  - There is no new HUD panel; the intro message explains it (EN / TR).
- Only explored cells are buildable.
- Light runes: the wisp's `sight_radius` and the reserved "visible" state are the hooks. No bonus is added yet.

## Save / load (format v3)

- `world` block: kind, size, apron, the explored RLE, the wisp position and target, and `content`.
- Exploration is restored before the towers.
- Rejected without touching the running game: corrupt exploration runs, a wrong rect and an unknown world kind
  (tested).
- **Old saves** (v1 / v2, no world block) were made on the classic map. They load on the classic map: an explicit
  migration, tested by the check.

## Screen compatibility

`tests/world/run_world.gd` runs with a real renderer at each size and checks:
- the start area and the camera never exploring;
- no terrain drawn on unexplored cells, and fog over every unexplored cell;
- screen → cell mapping for 20 cells around the castle;
- the four screen corners staying inside the world at minimum and maximum zoom;
- entries, the wisp (over water and plateaus), tower targeting, and save / load.

| Size | Aspect | Result |
|---|---|---|
| 1280×720 | 16:9 (720p) | 41/41 |
| 1920×1080 | 16:9 (1080p) | 46/46 (with the border-tile and rift / wave captures) |
| 2560×1440 | 16:9 (1440p) | 41/41 |
| 3840×2160 | 16:9 (4K) | 41/41 |
| 1080×1080 | 1:1 | 41/41 |
| 1440×1080 | 4:3 | 41/41 |
| 2560×1080 | 21:9 | 41/41 |
| 1080×1920 | portrait | 41/41 |
| 720×1280 | portrait | 41/41 |

After the border-tile change the check grew to 43; it gave 43/43 at 1280×720, 2560×1080 and 1080×1920.

The UI test (`tests/ui/run_ui.gd`) on the large world gives 66/66 at 1280×720, 1920×1080, 2560×1080 and
1440×1080. In portrait the world works but the HUD was not adapted; responsive or touch UI was out of scope.

## Performance: old vs new world

`tools/perf_probe.gd` with `--demo --seed 3`, wave 1 running, 1920×1080, GL Compatibility, Mesa Intel RPL-S iGPU
under a headless compositor. Absolute FPS is low on this machine; the comparison is what counts.

| | Classic 22×14 | Large 64×64, start | Large 64×64, everything explored |
|---|---|---|---|
| Frame time, close view (avg / p95) | 178 / 200 ms (5.6 fps) | **40 / 51 ms (25 fps)** | 94 / 117 ms (11 fps) |
| Frame time, fully zoomed out | 207 / 220 ms (4.8 fps) | **37 / 50 ms (27 fps)** | 172 / 197 ms (5.8 fps) |
| Draw calls (close / far) | 4645 / 4893 | 993 / 1007 | 1824 / 2918 |
| Primitives (close / far) | 72.6 M / 73.2 M | 4.2 M / 4.3 M | 20.5 M / 35.1 M |
| Nodes | 1702 | 499 | 1597 |
| Static memory / video memory | 68 / 166 MB | 77 / 161 MB | 87 / 166 MB |
| Scene build | 763 ms | 746 ms | 565 ms |

Why the large world is faster:
- terrain is batched per chunk (MultiMesh) instead of one node per tile;
- unexplored cells are not drawn;
- flat tiles cast no shadows;
- small props are hidden when zoomed far out;
- zoom-out is capped at an orthographic size of 40.

Even fully explored, it costs about the same as the old map. The remaining cost is the dense voxel meshes, which
the classic map has too.

## Captures

`world/castle_start.jpg`, `world/wisp_explored.jpg`, `world/rift_emerge.jpg`, `world/enemies_on_route.jpg`,
`world/overview.jpg`, `world/square_1080.jpg`, `world/wide_2560x1080.jpg`, `world/portrait_1080x1920.jpg`,
`world/fog_border.gif`.

## Open

- Towers ignore enemies on unexplored cells (Claude's choice; confirm or change).
- The world size and entry stages are first values; tune them with playtests.
- Not done: a human playtest with a physical mouse; a GPU other than this iGPU.

## Transition rings (2026-11-01, user feedback)

The moving border no longer stops at one line. The motion fades in three steps into the flat slab
(`fog_view.gd _ring`, shader `motion = 4 - kind`):

| Ring | Cell shape | Motion |
|---|---|---|
| Border (touches explored ground) | four 2×2 blocks, heave + sideways breathing (ground drawn under it) | full |
| Ring 2 | four blocks, height only | 45 %, slower |
| Ring 3 | one whole tile, height only | 18 % |
| Further | flat slab | static |

The tile-by-tile tones and the crest brightening follow the same fade. Capture: `docs/world/fog_rings.gif`.

