# RuneCraft structures

Each model is in `<id>/` as `<id>.glb` (game mesh), `<id>.png` (1024 px iso preview) and `<id>.py` (source).
Rebuild with `python3 build.py <ids>` (needs `pip install bpy`); `--preview` gives quick 512 px renders.
Contact sheets: `python3 sheet.py castle|camp|world|stalls|walls|tribe` -> `sheet_<section>.png`.

Shared rules
- Voxel 0.125 m, 8 voxels = 1 m grid cell. Pivot at the base centre of the footprint, front = Blender -Y (glTF/Godot +Z).
- One material per palette colour (voxlib.py); glowing parts use emissive materials.
- Ground tiles are 3x3 m with a 2 m path centred on each edge, recessed 1 voxel.

Sections
- castle: castle5 family (castle, temple, mine, 4 booths, 2 houses, path tile, lamp).
- camp: enemy war camp modules with b/c variants.
- world: altar2, cave2, caravan3, tribe3, runestone2, seraph_standard.
- stalls: 8 merchant stalls.
- walls (surlib.py): modular castle wall kit. Wall arms are 6 voxels thick through the cell centre and run to the
  cell edge, body top z=14, merlons to z=17, merlon period 4. Pieces: straight (1x1), straight_3 (3x1), end, corner
  (+x/+y), t (-x/+x/+y), cross, tower_small (1x1 node), tower (3x3, walls join the middle cell of each side),
  gate / gate_open (5x1, 2 m passage on the middle cell: put the gate centre on a tile's centre line).
  wall_kit_demo shows them snapped together.
- tribe (tribelib.py): neutral tribe village modules (huts 2x2/3x3/4x4, fire, totem, rack, storage, garden,
  fence straight/corner/end, fence gate 3x1 with a 2 m opening). tribe_kit_demo shows them together; tribe3 stays
  as the ready-made village.
- castle5_path: 1 voxel thick, pivot at its top surface, so it sits flush in the recessed tile path.
