# RuneCraft art and integration contract

3D voxel fantasy tower defense, fixed orthographic camera 45 degrees down, 45 degrees yaw. Large readable forms, restrained muted stone and terrain colors, vivid rune accents. No permanent visible square-grid outlines. Source voxels use Z up; Godot uses Y up.

`voxel_scale.json` is the authoritative scale: 50×50 voxels per 2-unit tile, 0.04 unit per voxel, 4-voxel ground thickness. Tile source origin is its bottom; the import pivot is at source Z=4 so the ground surface is world Y=0. Towers use bottom-center pivots, retain native resolution, and reserve one cell. Legacy 40-voxel towers are 1.6 units wide.

Land and water connectivity are separate metadata on the same square cells; colors and decoration do not infer traversability. Decorations belong under a separate scene node and remain replaceable.

## Ownership and publication

Shared production work follows root AGENTS.md. Claude reviews and merges bounded agent work from work/<task>/. Never overwrite user sources or approved assets. Generate versioned outputs with source hashes and publication receipts. Final promotion requires explicit approval and a verified source hash. Approved sources belong in `production/vox/final/`; GLB outputs in `production/approved_models/`. Unapproved export checks belong in `production/exports/`.

The historical asset_spec.json referenced by old instructions is missing. This file and voxel_scale.json replace that absent specification without inventing approval.

Scale contract revision 2: direct user instruction replaces the initial 32×32 proposal with 50×50 voxels. One cell remains 2 units, tower footprint is 1×1 cell, five voxels of clearance per side. Staging publishers must re-read this contract before publishing.
