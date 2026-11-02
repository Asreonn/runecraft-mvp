---
name: rune-voxel-factory
description: Produce clean low-detail 3D voxel tower-defense assets with Goxel-MCP. Apply whenever creating, refining, reviewing, exporting, or batch-producing voxel towers, runes, tiles, walls, trees, enemies, or props.
---

# Rune Voxel Factory

Use the **goxel** MCP server for deterministic volumetric creation and edits. Read `production/specs/art_direction.md` and `production/specs/voxel_scale.json` as the source of truth. If a reference image is given in chat, inspect its form and palette visually; **do not treat the image as an automatic image-to-voxel model input**—convert the visual features into geometry operations.

## Workflow
1. Call `goxel_info` and verify file mode or live mode, workspace, and exporters. If unavailable, report the exact connection failure; do not pretend an asset was created.
2. Identify object category, dimensions, grid footprint, palette, silhouette and symmetry preference from the request. Symmetry is opt-in (`none` by default). The same rules apply to non-symmetric natural props.
3. Plan a small number of LARGE volumes. Start from occupancy and silhouette using boxes, cylinders, hollow forms and ellipsoids; then boolean removal and finally broad color regions. Prefer `goxel_draw_primitive` with grouped operations to thousands of individual `goxel_add_voxels` calls. The agent must never write thousands of single-block tool calls just to approximate primitives.
4. Respect a short, stable palette. For game assets, avoid tiny noisy details and repeated random speckles. Isolate functional elements on separate layers: body, socket, rune core, supports (if the editor capabilities permit).
5. Save the editable source (`.gox`) and a `.vox` copy where supported. Render top, front, side, and game-camera (fixed high-angle orthographic) PNG previews; inspect them yourself and iterate on a genuine geometric issue before finishing.
6. Run checks: world dimensions, visible silhouette at ~128px, socket size, pivot, adjacency, palette size, stray voxel components, touching/overlapping support parts. Do not assert pass without inspection. Different from image generation, output must be a real editable voxel model.
7. Export OBJ/MTL via file mode, or use `production/tools/export/vox_to_glb.py` for validated GLB conversion. Record actual available export formats from `goxel_info`; do not invent export success.
8. Deliver exact saved paths and note any unverified behavior.

## Game style
- Cute, clean, minimal stylized voxel fantasy, not photoreal or detailed Minecraft texture spam.
- Large readable geometries, clear silhouette, muted lavender-gray stone plus vivid rune accent colors.
- No baked ground / background in tower and rune assets.
- Tower uses a 1x1 tile footprint on the 50x50-voxel grid (the approved 40x40-voxel tower leaves five voxels of clearance per side), hollow center socket, side surfaces readable from a 60-70° downward game camera. Keep all rune cores and orbiting support stones separate for 3D animation.
- Rune core is a true 3D cubic/chamfered or faceted form with distinct symbols. Support runes smaller and attachable to orbit pivots. Avoid tiny details that vanish at game scale.
- If symmetric requested, generate 1/2 or 1/4, mirror mathematically and validate. Else allow controlled asymmetry without random noise.
- Tiles must respect edge connectivity; validate straight, corner, T-junction and 4-way versions visually and by neighbor matching.

## Provenance and safety
- Goxel-MCP is a local executable that can write workspace files. Keep experimental Goxel outputs confined to `production/goxel/`; publish reviewed sources under `production/vox/ai/`; do not overwrite approved sources without user instruction.
- Do not use paid APIs unless user explicitly authorizes them.
- Version accepted assets; track source parameters/seed to reproduce variations.

## Parallel ownership
Claude reviews and merges bounded agent work from `work/<task>/`; no exclusive production ownership remains. The MagicaVoxel preserving adapter is color-only, not a general geometry writer. Final assets require explicit approval recorded in the manifest. `production/skills/rune-voxel-factory/SKILL.md` is canonical; Claude and Cursor reference it by symlink.
