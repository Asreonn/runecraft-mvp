# RuneCraft ground tiles, decorations and terrain features

Voxel 0.125 m (8 per Godot grid cell of 1 m), same palette style as samples/v2.

## Ground tiles (A)
- 3 x 3 m (24 x 24 voxels), pivot at the centre of the top surface (grass level = y 0).
- Top is one flat plane. No 3D grass, flowers or rocks on tiles: patterns are painted colour only.
- Calm ground (user 14 Dec 2026): one main tone (>= 60 %, now 84-97 %), 1-2 large soft patches of a close tone,
  accents only on grass_b as one small clump. No cool grey, pink or purple on the ground.
- Raised sides use the `earth` cliff style: hanging grass fringe, darkening earth bands, roots, warm stones.
- Path and river band: 2 m wide (16 voxels), centred on each edge, 0.5 m ground on each side.
  Path is sunk 1 voxel and flat; its stone pattern is painted. River: bank 1 voxel down, water 2 voxels down.
- Bridge: flat deck flush with the path, no rails.
- High ground: plateau (+1 m) and plateau_high (+2 m). No stairs tile, no mountain tiles.
- 16 tiles per biome: grass, grass_b, path_straight/corner/t/cross/end, river_straight/corner/t/cross/end,
  bridge, pond, plateau, plateau_high. Every tile works in all 4 rotations (seam check = 0 mismatches).

## Decorations (B)
Separate GLBs per biome, pivot at base centre, placed on top of tiles.

## Terrain features (features/)
Shared across biomes. Pivots: land pieces at ground level; stone gate at path level (1 voxel below
ground, 2 m passage = path band); pier, raft and current stone at water level (2 voxels below ground).

## Folders
meadow/, mountain/, glacier/, canyon/, volcanic/: <biome>_*.glb, <biome>.py, <biome>_A_sheet.png,
<biome>_B_sheet.png, <biome>_test_map.png, <biome>_report.txt.
features/: feat_*.glb, features.py, features_sheet.png, features_demo.png.
Generators: tilegen.py (tiles, seam check, render), decolib.py (decoration builders), voxlib.py (copy).
Run any generator with `python3 <file>.py` after `python3 -m pip install bpy`; `DUET_NO_RENDER=1` skips the renders.
