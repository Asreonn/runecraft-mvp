> ARCHIVED 2026-12-11: moved from `docs/reports/tileset/FINAL_REPORT.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# RuneCraft terrain — production report (2026-10-30)

Workspace: `production/tileset/`. Scale contract rev 2 followed (0.04 u/voxel, 2 u/tile,
50x50 tiles). The original brief's 0.05/2.5 values were superseded by the contract.

## Direction changes during the run
1. v1 organic look (arcs, wobble, blobs) → **rejected by user** in favour of the target reference:
   strict grid, straight lines, square corners, bigger features, readable grid, palette from reference.
   v1 files kept in `generated/_superseded_v1/`, palette v1 in `design/_superseded/`.
2. Grid readability via checkerboard tone twins (`_b`), no drawn lines.
3. User asked for a lighter tower: colour-only variant `generated/towers/standartTower_light_v1.vox`
   (RGBA chunk only; 309 other chunks byte-identical; approved original hash unchanged
   `0deb8c0e…`). Before/after: `previews/comparisons/tower_colors_before_after.png`.
4. User asked for fewer/bigger cubic decorations incl. trees and a lower "mid-top" camera:
   added stepped pine, small pine, boxy round tree, large boulder, fence, crate; forest-cell placement;
   captures at 45/55/65/80°.

## Outputs
| | count |
|---|---|
| Unique tile designs | 15 (grass 1, paths 6, rivers 5, bridges/transitions 3) |
| Checkerboard tone twins | 15 (`*_b`) |
| Props | 17 |
| Asset .vox files | 47 (+ 6 assemblies + 1 tower colour variant) |
| Connectivity rotations derived (metadata, not files) | 26 |
| GLB exports | `production/exports/claude_terrain_v4/` (48 incl. tower variant) |

## Validation (real files re-read from disk)
- `cli.py validate --all`: **47/47 PASS** — dims, palette indices, duplicates/out-of-bounds (own parser),
  independent parser `production/tools/voxel/vox_scene.py` agrees on dims/voxel count/every colour, no floating
  voxels, full base layer, surface heights (grass 4, path/sand 3, water 2), canonical edge profiles
  per side vs metadata, land route on walkable surface, water route on physical z1 layer,
  water clearance z2–z4 under bridges/jetty.
- `cli.py rotations`: all 30 checks exact.
- `tests/test_validator_negative.py`: 7/7 deliberate defects detected (off-centre path, lying metadata,
  floating voxel, post in river, deck gap — this one first slipped through by walking on rails and
  led to a validator fix — dammed river, bad palette index).
- `assemble.py`: 6 maps, 0 seam mismatches (728 neighbour pairs on 24x16), 0 mask mismatches.
- GLBs: project converter + `validate_glb.py`; bridge bounds −1..1 × −0.16..0.12 as expected.

## Visual iteration log (Godot captures, inspected)
- Shared stage lighting (sun 1.15/ambient 0.65) measured ≈3x linear gain → colours clip. Calibrated a
  "balanced" preset (sun 0.42, ambient 0.26) so lit tops ≈ palette (grass 134,205,87 vs 131,201,91).
  Recommendation for Codex's `world_stage.tscn`; comparison `*_stagelight.png`.
- River corner colour seam (band thresholds on half-voxels) → fixed with integer thresholds.
- Junction rotation mismatch (non-associative smooth-min) → symmetric; later replaced by L∞ grid shapes.
- Decorations too small at game scale → scaled ~2x; trees later ~1.35x more.
- Design-sheet inset covered the asset → layout fixed.

## Camera / zoom
- 45–55° (mid-top) shows tree and tower silhouettes best and matches the second reference;
  65° is a good compromise; 80° reads routes most clearly but props flatten to dots.
- 48 px/tile: routes and towers readable, flowers become specks (fine as texture); 80 px: everything
  readable; 120 px: all detail clear. Images in `previews/gameplay/`.
- Seams: none visible; the only lines are the intentional checkerboard tones and path recess walls.

## Not done / unverified
- **No real MagicaVoxel render** of generated assets (see `reports/mv_automation/LIMITATION.md`).
  Files are not yet opened in MagicaVoxel by a human; parsers + Godot import are the evidence.
- GLBs tested only in the standalone runner (`godot_preview/`, runtime GLTFDocument), not imported
  into the main project, not in Codex scenes.
- Not published to `production/vox/ai/tileset/` / `production/previews/tileset/` yet (style still iterating);
  no shared manifest edits. Tower colour variant is a candidate only.
- MCP: none needed for production; Goxel/MagicaVoxel MCPs not used (geometry via the Python CLI).

## Candidates for user approval
`generated/{grass,paths,rivers,bridges,decorations}/*.vox`, `generated/towers/standartTower_light_v1.vox`.

## Update — v8 (same day, later iterations)
User requests applied, each regenerated, validated, exported and re-rendered in Godot:
- Tower: lighter colour variant + **structure-preserving 32^3 reduction**
  `generated/towers/standartTower_light_32_v1.vox` (per-axis feature runs kept 21/21/17, x/y symmetry kept,
  306/310 chunks byte-identical, approved original untouched). Compare `previews/comparisons/tower_40_vs_32_45deg.png`.
- Level differences: `plateau_grass_l1` (+16 voxels = 0.64 u, cliff sides with grass lip / earth / stone strata)
  and `stairs_stone`. Validator checks level heights and flat same-level seams; assembly skips intended cliff pairs.
- Removed by user: stepped pine trees, earth/stone ground, earth/stone plateaus, stone mountains
  (moved to `generated/_superseded_v4/`, `_superseded_v7/`).
- Added: box trees (tall/side/big/small) + round tree, each in base/warm/cool deep-green variants; block rocks a/b/c;
  block bushes a/b/c; clover flowers white/blue/red.
- Preview lighting: calibrated sun/ambient + warm sun, cool fill, soft shadows, blue-grey backdrop.
  Shared-stage comparison renamed `previews/comparisons/*_SHARED_STAGE_LIGHT_comparison.png`.
- Current totals: **72 assets, 72/72 PASS**, negative tests all detected, 6 maps 0 seam/mask mismatches.
  GLBs: `production/exports/claude_terrain_v8/`.

## Update — v11
- River depth: water surface at height 1 (3 voxels below grass), sand lip at grass height over a light
  bank wall, deep centre band, light rim, 2-3 soft random flow glints per tile. Bridge/jetty clearance re-validated.
- Levels: LEVEL_STEP 24 voxels (0.96 u); stairs scale with it.
- Trees 1.3x bigger; new reference-style cube-cluster trees (a/b/c); all trees in base/warm/cool greens.
  Forests: value-noise clusters, 3-5 touching trees per forest cell (only trunk cores reserved).
- Stone tiles replaced by big rock-mass decorations (stacked large blocks + moss), placed as 2x2 ranges.
- Tiny minimal grass tufts and flowers scattered sparsely on open grass.
- Totals: 87 assets, 87/87 PASS; negative tests all detected; 6 maps 0 seam/mask mismatches.
  GLBs `production/exports/claude_terrain_v11/`.

## Update — v12 (bridge)
- `bridge_crossing` rebuilt in the reference style: 3-voxel boards with thin `plank_seam` lines, side beams,
  two under-beams, bank posts, low post-and-rail railing, step ramps. `bridge_crossing_posts` = same deck, no railing.
  Jetty (`river_landing`) uses the same board language. Water clearance contract: 3 free voxels above the water.
- 87/87 PASS, negative tests detected, 6 maps clean. GLBs `production/exports/claude_terrain_v12/`.
  Close-up: `previews/assemblies/bridge_3x3_45deg_close.png`.

## Update — v13 (simpler bridge)
- `bridge_crossing`: flat plank deck (walk height 5) on stone piers over the banks, four short stone corner
  pillars, one step from the path; no railing/under-beams. `bridge_crossing_posts`: same without pillars.
  Water stays free z1..z3. Negative-test fixture updated to the new deck layer (z4); validator unchanged.
- 87/87 PASS, negative tests all detected, 6 maps clean. GLBs `production/exports/claude_terrain_v13/`.
