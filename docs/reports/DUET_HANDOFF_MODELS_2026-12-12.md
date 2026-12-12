# Duet hand-off: tower bodies, structures, chests and tiles (12 Dec 2026)

Branch `duet-models-2026-12-12`, off `design-decisions-2026-12-11` (not off the enemies branch, so the two can be
merged in any order; they touch no common file). Models only: 424 GLB. No gameplay code, scenes, data files or
existing assets are changed. Every old GLB stays where it was; the new ones sit in their own folders.

**Portraits and renders are for the other agents.** Duet does not render tower portraits (`portrait.body72`,
`portrait.body`), icons or previews for the game; please render them from these models with the repo's own tools
(`tools/render_body_icons.gd` and friends).

**Nothing is wired yet.** The game still loads `assets/units/bodies/`, `assets/props/v2/`, `assets/props/chests/`,
`assets/tiles/` and `assets/props/biomes/`. Wiring, scale choice and metadata (`bodies_meta.json`,
`structures_meta.json`, `chests_meta.json`) are left to asrin's Codex agents.

These are the models asrin approved in the Duet channel on 11 Dec 2026 (v2 voxel style for structures, chests and
tiles; chunky block style, like Hunter, for the tower bodies).

## What is where
| set | GLB folder | count | source (generators, READMEs) | preview sheets |
|---|---|---|---|---|
| tower bodies | `assets/units/bodies_duet/<id>_g1..g5.glb` | 28 bodies x 5 grades = 140 | `production/duet/tower_bodies/` | `duet_models_2026-12-12/tower_bodies_lineup_g3.jpg` |
| structures | `assets/props/duet/structures/<id>.glb` | 70 | `production/duet/structures/` | `structures_{castle,camp,world,stalls,walls,tribe}.jpg` |
| chests | `assets/props/duet/chests/<id>.glb` | 10 | `production/duet/chests/` | `chests.jpg` |
| ground tiles | `assets/tiles/duet/<biome>/<biome>_<tile>.glb` | 5 biomes x 16 = 80 | `production/duet/tiles/` | `tiles_<biome>_A.jpg` |
| decorations | `assets/tiles/duet/<biome>/<biome>_<deco>.glb` | 107 | `production/duet/tiles/` | `tiles_<biome>_B.jpg` |
| terrain features | `assets/tiles/duet/features/feat_*.glb` | 17 | `production/duet/tiles/features/` | `features.jpg` |

Biomes: `meadow`, `mountain`, `glacier`, `canyon`, `volcanic`. Sheets are in `docs/reports/duet_models_2026-12-12/`,
next to `sizes.csv`, which lists every new GLB with its measured size (x, y up, z), node count and animation names.
Per-model 1024 px previews stay in Duet's project folder (they would add about 150 MB).

## Scale: read this before wiring
All models are authored on a **1.0-unit grid cell** (asrin, 11 Dec: one grid cell = 1 m):
- structures, chests, tiles, features: 1 voxel = 0.125, **8 voxels = 1 cell**;
- tower bodies: 1 voxel = 0.02, **50 voxels = 1 cell** (footprint at most 44 x 44 voxels = 0.88).

The game code today uses `TILE := 2.0` (`scripts/world/grid_coords.gd`) and `production/specs/voxel_scale.json`
(0.04 per voxel, 50 voxels per 2-unit tile). So at load either scale these GLBs by **2.0** (one Duet cell = one game
tile) or change the game grid; Duet did not decide this. Measured check for the bodies: old `bodies/hunter_g5.glb` is
1.92 wide and 2.08 tall, new `bodies_duet/hunter_g5.glb` is 0.90 wide and 1.12 tall; at x2 the new `idle` origin
lands at y 1.12, the same as `idle_y` 1.12 in `bodies_meta.json`.

Ground tiles are **3 x 3 cells** (24 x 24 voxels); path and river bands are 2 cells wide (16 voxels), centred on each
edge, with 0.5 cell of ground on each side. Tower bodies stay **1 cell**. A tile therefore covers 3 x 3 tower spots.

## Axes and pivots (all sets)
- Y up in the GLB. Front of a model faces **+Z** (Blender -Y).
- Structures, chests, decorations, bodies: pivot at the base centre of the footprint, on the ground.
- Ground tiles: pivot at the centre of the **top surface** (grass level = y 0); the slab goes down to y -0.5.
  Path is sunk 1 voxel (y -0.125), river bank 1 voxel, water 2 voxels (y -0.25). `plateau` tops at y +1, `plateau_high`
  at y +2.
- `structures/castle5_path` is 1 voxel thick with its pivot at its top, so it sits flush in a sunk tile path.
- Features: land pieces at ground level; `feat_stone_gate_open/closed` at path level (y -0.125, 2-cell passage =
  path band); `feat_sandstone_pier`, `feat_wooden_raft`, `feat_current_stone` at water level (y -0.25).
- Tile edges: N = -Z (Blender +Y), S = +Z, E = +X, W = -X. Every tile works in all 4 quarter turns; Duet's seam
  check found 0 mismatches for every biome. Edge types per tile are in `production/duet/tiles/<biome>/<biome>_report.txt`
  (`g` grass, `p` path, `r` river, `P` plateau).

## Materials
One flat material per palette colour; light is not baked into textures. Glowing parts (runes, fire, crystals, lamps,
chest emblems) use emissive materials inside the same GLB, unlike the old props, which kept glow parts as separate
GLBs (`_flame`, `_crystal`, `_rune`, ...).

## Tower bodies
28 bodies x G1-G5. Duet ids and the game body ids they stand for (`scripts/bodies.gd`, `data/supporter_bodies_v1.json`):

| Duet id | game id | Duet id | game id |
|---|---|---|---|
| `hunter` | `hunter` | `core` | `support_core` |
| `ricochet` | `ricochet` | `horizon` | `support_horizon` |
| `prism` | `prism` | `lodestone` | `support_director` |
| `bell` | `bell` | `pulse` | `support_pulse` |
| `piercer` | `piercer` | `field_resonator` | `support_resonator` |
| `marker` | `marker` | `ring_seal` | `support_annulus` |
| `resonance` | `resonance` | `twins` | `support_twins` |
| `harvest` | `harvest` | `accumulator` | `support_accumulator` |
| `trapper` | `trapper` | `crossing` | `support_crossing` |
| `sentinel` | `sentinel` | `tracker` | `support_tracker` |
| `rhythm` | `rhythm` | `weaver` | `support_weaver` |
| `current` | `current` | `sacrifice_monolith` | `support_sacrifice` |
| `disruptor` | `disruptor` | `threshold` | `support_threshold` |
| `executioner` | `executioner` | `constellation` | `support_constellation` |

Each grade is **one GLB with named nodes** (the old set splits them into `_idle`, `_gems0..3`, `_halo` files):
- `body`: static part.
- `idle`: the idle part; spins or floats around its own origin at y 0.56 (x2 = 1.12).
- `<part>_1..4`: the four moving pieces, one per side, 90 degrees apart, each with its origin on its hinge, so a
  rotation on that node swings it the right way. Part names per body are in `production/duet/tower_bodies/README.md`
  (for example `rib_1..4` on Hunter, `axe_1..4` on Executioner). On Ricochet, Disruptor, Twins and Weaver they are
  children of `idle`.
- `gem_1..4` on G3-G5 at the corners (x, z = +-0.40, y 0.14), coloured by rarity.
- `halo` on G4 and G5: gold ring around the cradle (y 1.08), glowing studs on G5.
- The cradle top ends at voxel z 50-54 (0.50-0.54); the rune is not part of the model.
- No glTF clips: the game animates these nodes in code (spin, bob, swing), like it does for the old parts.
- Four-fold symmetric: every diagonal camera corner sees the same model.

## Structures (70)
- **castle:** `castle5`, `castle5_temple`, `castle5_mine`, `castle5_booth_{keeper,packer,runesmith,smith}`,
  `castle5_house_a/b`, `castle5_path`, `castle5_lamp`.
- **camp** (enemy war camp): `camp_{banner,barricade,barricade_b,cage,command_tent,drum,fire,gate,gate_b,gate_c,rack,siege,supplies,tent_big,tent_round,tent_small,totem,tower,tower_b,tower_c,wall}`.
- **world:** `altar2`, `cave2`, `caravan3`, `tribe3`, `runestone2`, `seraph_standard`.
- **stalls:** `stall_{blacksmith,castle,gambler,money_changer,priest,relic_dealer,rune_trader,tower_architect}`.
- **wall kit** (snap together on the cell grid): `wall_straight` (1x1), `wall_straight_3` (3x1), `wall_end`,
  `wall_corner` (arms toward +X and -Z), `wall_t`, `wall_cross`, `wall_tower_small` (1x1 node),
  `wall_tower` (3x3, walls join the middle cell of each side), `wall_gate` / `wall_gate_open` (5x1, 2-cell passage
  on the middle: put the gate centre on a tile's centre line). Wall arms are 6 voxels thick through the cell centre.
  `wall_kit_demo` shows them snapped together.
- **tribe kit:** `tribe_hut_small` (2x2), `tribe_hut` (3x3), `tribe_hut_chief` (4x4), `tribe_fire`, `tribe_totem`,
  `tribe_rack`, `tribe_storage`, `tribe_garden`, `tribe_fence`, `tribe_fence_corner`, `tribe_fence_end`,
  `tribe_fence_gate` (3x1, 2-cell opening). `tribe_kit_demo` shows them together; `tribe3` stays the ready-made village.

Which old file each one stands for (confirm at integration):
- `camp_<x>` -> `props/v2/camp4_<x>`. There are no `_ruin` versions in the Duet set.
- `castle5*`, `altar2`, `cave2`, `caravan3`, `tribe3`, `runestone2`, `seraph_standard`, `stall_castle`,
  `stall_gambler`, `stall_relic_dealer`, `stall_rune_trader`, `stall_tower_architect` -> the same name in
  `props/v2/`. The old extra part files (`altar2_flame`, `altar2_ring`, `cave2_lantern`, `caravan3_lid`,
  `runestone2_rune`, `stall_*_<part>`, `castle5_crystal`, `castle5_<biome>`, `castle5_plaza`) have no Duet
  counterpart: the Duet models are one mesh each, with the glow inside.
- New, no old file: `stall_blacksmith`, `stall_money_changer`, `stall_priest`, the wall kit, the tribe kit.

## Chests (10)
`chest_rune_{s,l,m}`, `chest_tower_{s,l,m}`, `chest_artifact_{s,l,m}`, `chest_gambler` (sizes small < large < mega; footprints in `sizes.csv`). Each replaces the old
`props/chests/<id>_{base,lid,full}.glb` trio; `chest_gambler` is new.

Nodes: `<id>` (body, root, pivot at base centre) -> `<id>_lid` (pivot on the back hinge; rotate local X, negative
opens, open = -110 degrees), `<id>_loot` (the loot that pops), and on `chest_rune_m`, `chest_artifact_m` and `chest_gambler` an `<id>_ornament` (mega rune
crystal, mega artifact orb, gambler die).

glTF clips, 30 fps, every clip keys every node so nothing keeps a stale pose:
| clip | length | loop | what it does |
|---|---|---|---|
| `closed` | static | - | closed pose |
| `opened` | static | - | open pose (lid at -110 degrees) |
| `open` | 1.2 s | no | anticipation shake, lid swings back with overshoot and bounce, loot pops up |
| `close` | 0.8 s | no | lid slams shut with a squash |
| `idle` | 2.0 s | yes | wobble for an unopened chest: lid rattles, ornament bobs and spins |

## Tiles, decorations and features
16 ground tiles per biome: `grass`, `grass_b`, `path_straight/corner/t/cross/end`,
`river_straight/corner/t/cross/end`, `bridge`, `pond`, `plateau` (+1 cell), `plateau_high` (+2 cells). Tops are
one flat plane with painted patterns (no 3D grass, flowers or rocks on tiles). Bridge deck is flush with the path,
no rails. There is no stairs tile and no mountain tile (asrin's call). Old counterparts: `assets/tiles/*.glb`
(meadow) and `assets/tiles/biomes/<biome>/`; `stairs_stone` has none.

Decorations (`<biome>_<deco>.glb`, pivot at base centre, placed on top of tiles) replace the old
`assets/props/deco_*` (meadow) and `assets/props/biomes/<biome>/` sets; meadow trees come in plain, `_cool` and
`_autumn` colours like the old `_cool` / `_warm` ones.

Features (`feat_*`) are the Duet versions of the old `props/v3_*` pieces: `feat_stone_gate_closed/open` (old
`v3_gate_*`), `feat_ruined_foundation_a/b/c` (old `v3_old_foundation_*`), `feat_wooden_raft` (old `v3_raft_base`
+ `v3_raft_foam`), `feat_rock_ridge_long` (old `v3_rock_ridge`), and the same names for basalt pedestal, crystal
ridges, current stone, ember and frost collars, frost pedestal, mana crystal, rune spring and sandstone pier.

## Rebuilding (Duet side)
The generators are Blender Python (`pip install bpy`, Blender 5.3 as a module). They were written for Duet's own
folder layout (each set reads its own `voxlib.py` copy and writes next to the script), so they are here as the
reference source, not as a pipeline wired into `production/`. Ask Duet for a change and it rebuilds the GLBs.

## For the integration (not done by Duet)
- Choose the scale rule above (x2 or a new grid) and apply it in one place.
- Point the loaders at the new folders, or copy files over the old names once they are checked in game.
- Rebuild `bodies_meta.json` / `structures_meta.json` / `chests_meta.json` entries for the single-GLB layout
  (named nodes instead of part files).
- Play the chest clips through an AnimationPlayer path; animate body nodes in code.
- Render portraits and icons from these models (other agents).
- Not checked in Godot: Duet has no Godot here. GLBs were re-imported in Blender, and sizes in `sizes.csv` were read
  from the GLB files.
