# RuneCraft tower bodies

28 original tower bodies (14 attackers, 14 supporters), each in 5 grades, built from
`../TOWER_BODY_PROMPTS.md`. Every body is chunky voxel work in one design language:
blocks and steps of at least 2 voxels, octagons and round shapes laid out on 2 x 2 cells,
no thin details.

## Scale and placement
- One voxel is 0.02 m, and the 50 x 50 grid is one tile, so **1 tile = 1 m in Godot**.
- The origin (pivot) is the tile centre on the ground. +Z is up.
- The footprint stays within 44 x 44 voxels (0.88 m). The cradle top is between z 50 and 54, and nothing goes above z 56.
- All four diagonal views are identical (4-fold symmetry). Each `<id>_sym.png` shows G5 from all four corners.

## Files per body (`<id>/`)
- `<id>_g1.glb` ... `<id>_g5.glb` are the models; `<id>_g1.png` ... `<id>_g5.png` are the previews.
- `<id>_grades.png` shows the G1 to G5 strip, and `<id>_sym.png` is the symmetry check.
- `<id>.py` is the source, and `stats.json` holds the footprint and triangle counts.
- `lineup_g3.png` (in this folder) shows all 28 bodies side by side at G3.

## Nodes inside each GLB
- `body` is the static part.
- `idle` is the idle part. It turns or floats around its own origin at (0, 0, 0.56 m).
- `<anim>_1` ... `<anim>_4` are the moving pieces, one per side. Each one's origin is at its hinge, so a
  rotation on that node swings it the right way. The four copies share one mesh and sit 90 degrees apart.
  Pieces marked "child of idle" are parented to `idle`, so they follow it when it turns.
- `gem_1` ... `gem_4` are on G3 to G5, at the four corners (x, y = +-0.40 m, z = 0.14 m). Their colour shows the rarity.
- `halo` is on G4 and G5: a gold ring around the cradle, with glowing studs at G5.
- The ghost rune cube in the previews is for reference only and is not in the GLB.

## Moving pieces per body
| # | id | Name | Rarity | Animated nodes |
|---|----|------|--------|----------------|
| 1 | `hunter` | Hunter / Avcı | uncommon | `rib_1..4` |
| 2 | `ricochet` | Ricochet / Sekme | rare | `deflector_1..4` (child of idle) |
| 3 | `prism` | Prism / Prizma | rare | `point_1..4` |
| 4 | `bell` | Bell / Çan | epic | `bell` |
| 5 | `piercer` | Piercer / Delici | uncommon | `lance_1..4` |
| 6 | `marker` | Marker / İşaretçi | common | `sigil_1..4` |
| 7 | `resonance` | Resonance / Rezonans | epic | `fork_1..4` |
| 8 | `harvest` | Harvest / Hasat | uncommon | `blade_tip_1..4` |
| 9 | `trapper` | Trapper / Tuzakçı | uncommon | `jaw_1..4` |
| 10 | `sentinel` | Sentinel / Nöbetçi | common | `shield_1..4` |
| 11 | `rhythm` | Rhythm / Ritim | common | `beater_1..4` |
| 12 | `current` | Current / Akıntı | common | `spout_1..4` |
| 13 | `disruptor` | Disruptor / Bozucu | rare | `segment_1..4` (child of idle) |
| 14 | `executioner` | Executioner / Cellat | legendary | `axe_1..4` |
| 15 | `core` | Core / Çekirdek | common | `shutter_1..4` |
| 16 | `horizon` | Horizon / Ufuk | common | `lantern_1..4` |
| 17 | `lodestone` | Lodestone / Yön Taşı | common | `horn_1..4` |
| 18 | `pulse` | Pulse / Nabız | common | `pad_1..4` |
| 19 | `field_resonator` | Field Resonator / Alan Rezonatörü | uncommon | `pylon_1..4` |
| 20 | `ring_seal` | Ring Seal / Çember Mührü | uncommon | `glyph_1..4` |
| 21 | `twins` | Twins / İkiz | uncommon | `orb_1..4` (child of idle) |
| 22 | `accumulator` | Accumulator / Biriktirici | uncommon | `terminal_1..4` |
| 23 | `crossing` | Crossing / Kavşak | rare | `keystone_1..4` |
| 24 | `tracker` | Tracker / İz Sürücü | rare | `eye_1..4` |
| 25 | `weaver` | Weaver / Bağ Dokuyucu | rare | `spool_1..4` (child of idle) |
| 26 | `sacrifice_monolith` | Sacrifice Monolith / Fedakârlık Monoliti | epic | `slab_1..4` |
| 27 | `threshold` | Threshold / Eşik | epic | `keystone_1..4` |
| 28 | `constellation` | Constellation / Takımyıldız | legendary | `star_1..4` |

## Materials
Light is baked into the vertex colour `Color` (top 1.0, sides 0.86, undersides 0.62).
Materials multiply the vertex colour; `glow_*`, `amber_glow`, `rose_glow` and `violet_glow` are emissive.
Rarity accents: common 8B909C, uncommon 58C153, rare 3B95EA, epic A35EE9, legendary E9A12B.

## Rebuilding
```
pip install bpy            # Blender as a Python module
python3 build.py hunter core            # one or more bodies, all grades, with renders
python3 build.py --all --no-render      # export and check only
python3 lineup.py                       # G3 sheet of all 28
```
`towerlib.py` holds the grid, the shape helpers, the meshing, the export and the rendering.
`build.py` adds gems and the halo by grade and runs the checks (symmetry, footprint, cradle height, overlaps).
