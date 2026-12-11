# Asset production

`production/vox/user/` preserves editable user originals byte for byte;
`production/vox/final/standartTower.vox` is the approved first tower.
`production/approved_models/` preserves its approved mechanical derivative.
Runtime meshes remain separately in `assets/`. Never regenerate over an
approved file or substitute an older tower variant.

Read `production/specs/voxel_scale.json`: 50×50 voxels per 2-unit square tile,
0.04 unit per voxel, 4-voxel ground thickness. Preserve scene instances and empty
layers; map source Z-up to Godot Y-up with the documented pivot conversion.

```bash
python3 production/tools/voxel/vox_scene.py production/vox/user/standartTower.vox --report tests/artifacts/tower-scene.json
python3 production/tools/validation/validate_glb.py production/approved_models/standartTower.glb
python3 production/tools/validation/test_vox_export.py
python3 production/tileset/pipeline/cli.py validate --all
```

Generate new versioned outputs under `production/exports/`; the exporter refuses
overwrites. The latest terrain source export is
`production/exports/claude_terrain_v13/`. Earlier terrain exports are superseded.
`production/mesh_originals/` contains the untouched inputs used by
`tools/optimize_meshes.gd`. Rune/unit sources and their pipelines live in
`production/runes/` and `production/units/`.

UI art comes only from the RuneCraft 2D Factory (`tools/asset_factory_2d/`, JSON specifications). Penpot is retired (2026-11-29, archive in `production/archive/penpot_2026-11-29/`); legacy exports in `assets/ui/` stay until replaced by factory publications. Do not pull Penpot exports or sheets with the archived scripts for new art.

Goxel's existing code, built entry point, dependencies and local patch remain in
`production/voxel-tools/`. Project MCP/OpenCode path values point there at the
final project location. The upstream MagicaVoxel installation remains external;
`production/tools/voxel/magicavoxel_preserve.py` is a color-only adapter. It
refuses geometry edits and multi-model flattening. Its allowlisted experimental
output is `production/vox/ai/color_edits/edited.vox`, never a user/approved file.

Reusable preview scenes/scripts are tools inside this same project under
`tools/production_preview/`; no nested `project.godot` is retained. Run rendering
helpers through their production pipeline and the main project. GPU rendering
requires host verification. Historical reports keep dated measurements; current
decisions override their old visual assumptions.
