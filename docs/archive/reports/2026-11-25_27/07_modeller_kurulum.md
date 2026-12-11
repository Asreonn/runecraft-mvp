> ARCHIVED 2026-12-11: moved from `docs/reports/2026-11-25_27/07_modeller_kurulum.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# 07 — Yeni modellerin kurulumu, eski modellerin kaldırılması (27 Kasım 2026, Neon)

- [x] Neon (`work/models_cleanup/CHANGES.md`): yeni nesil kuruldu — zemin karoları `world/v12` (15, ort. 1,26× üçgen, en çok 2×), dekor 53 (ort. 1,22×, en çok 2,65×), düşmanlar 7 (0,15×: patron 10 960 → 1 390), yapılar/kamplar/tüccar tezgâhları/kale `structures/v11` (48, 0,62×; kamp kodu zaten 14 varyantı istiyordu ama eskiye düşüyordu — artık hepsi yeni), kule gövdeleri `tower_forge/claude_v3` 28 gövde × G1–G5 (eskiden yalnız 14 saldırgan vardı, 14 destekçi standart kuleye düşüyordu). Şişmenin nedeni dışa aktarıcının voksel başına ±%3,5 renk titreşimi + bevel bölmesiydi; `work/models_cleanup/vox_opt.py` titreşimi temizleyip greedy birleştiriyor (bütçe ihlali 0). Kale ölçeği 1,05 → 1,18; düşman portreleri yeni modellerden yeniden render; 35 kullanılmayan eski model + eskiye düşme yolları silindi (production/ geçmişi korunuyor). GPU (1080p high): sahne primitifleri 129 762 → 117 332 (−%9,6), render CPU 0,85 → 0,67 ms, GPU 4,19 → 4,38 ms (gürültü içinde aynı). Testler: tam takım 28 811/28 814 (F114 eski; `ui_motion` ve `decor/large/7.0` Claude'un yumuşak ışık + çekiliş tohumu değişikliklerinden → test/fikstür güncellendi), validate_worlds 100/100 + eski 20/20, import_check, verify_layout, sandbox OK.

---
## Ek: Neon raporu (`work/models_cleanup/CHANGES.md`)
### models_cleanup — Changes & Verification Report

Task spec: `work/models_cleanup/TASK.md`
Inventory: `work/models_cleanup/INVENTORY.md`
Project root: `/home/asreonn/uwu/Scripts/games/godot/project-TD`

#### 1. Summary

Every model family loaded by the game now uses its newest generation from `production/exports/`, optimized to meet the hard triangle-count and GPU performance gate while preserving the `0.04` voxel lattice, quarter-turn alignment (`scripts/voxel_snap.gd`), full-width tile side-face certificates (`scripts/world/terrain_faces.gd`), and tower `#FF00FF` GLOW markers. All 3D-rendered UI icons whose source models changed (`assets/ui/enemy_*.png`) were re-rendered from the new GLBs, and all 35 unused legacy model files and fallback paths were removed from `assets/` and runtime code.

##### Totals at a Glance

| Family | Source Generation | Installed GLBs | Before Tris | After Tris | Ratio | Max Single-Model Ratio |
|---|---|---:|---:|---:|---:|---:|
| World Tiles (`assets/tiles/`) | `production/exports/world/v12/tiles` | 15 | 2,084 | 2,630 | **1.26x** | 2.00x (`stairs_stone`) |
| World Decor (`assets/props/deco_*`) | `production/exports/world/v12/props` | 53 | 6,096 | 7,446 | **1.22x** | 2.65x (`deco_tree_box_tall`) |
| Enemies (`assets/units/enemy_*`) | `production/exports/world/v12/props` | 7 | 32,568 | 4,854 | **0.15x** | 0.40x (`enemy_fast`) |
| Structures / Camps / Stalls (`assets/props/v2/`) | `production/exports/structures/v11` | 48 (33 base + 15 parts) | 144,026 | 89,974 | **0.62x** | 2.29x (`seraph_standard`) |
| Tower Bodies — Attackers (14 × G1–G5 + parts) | `production/exports/tower_forge/claude_v3` | 350 | 243,264 | 140,706 | **0.58x** | 1.22x (`resonance_g4`) |
| Tower Bodies — Supporters (14 × G1–G5 + parts) | `production/exports/tower_forge/claude_v3` | 350 | 0 *(fallback `tower.glb`)* | 101,478 | **new** | avg 1,450 tris/variant |
| Unchanged newest families (`runes`, `summons`, `vfx/meshes`, `units/tower.glb`) | already newest | 88 | — | — | 1.00x | — |

- **Performance gate**: **0 violations** — every tile is ≤ 2.00x (average 1.26x), every decor/enemy/structure/attacker tower body is ≤ 2.65x (overall matched models dropped from **428,038 → 245,610 tris, 0.57x**).
- **In-game scene primitives** (`gpu_cost_probe.gd`, 1920×1080, High): **129,762 → 117,332 (-9.6%)**; render CPU time **0.85 → 0.67 ms (-21.2%)**.
- **Final `assets/` GLB count**: 911 GLBs (`tiles`: 15, `props`: 53, `props/v2`: 48, `units`: 8, `units/bodies`: 700, `runes`: 70, `summons`: 6, `vfx/meshes`: 11). 0 orphaned `.import`/`.uid` files under `assets/`.

---

#### 2. What Was Installed & How It Was Optimized

##### Root Cause of `v12` / `v11` / `claude_v3` Raw Triangle Bloat
Raw `.vox` / `.glb` exports from `forge.bake_vox` and `sforge._tones()` applied ±3.5% per-voxel colour jitter `(0.965, 1.0, 1.035)` plus 1-voxel bevel splits, shattering flat surfaces into 1×1 checkerboards (33x–65x triangles) and preventing `terrain_faces.gd` from certifying boundary side quads for hidden-face culling.

##### Optimization Pipeline (`work/models_cleanup/vox_opt.py` + `work/models_cleanup/install_all.py`)
1. **World Tiles (`world/v12/tiles/*.vox` → `assets/tiles/*.glb`, 15 GLBs)**:
   - Mapped baked noise tones back to clean per-material colours from `sforge.MATERIALS` (`shaders/ground_tiles.gdshader` already supplies 2-voxel ground grain/bands and real-time sun/SSAO shades faces).
   - Applied `5×5` XY quantization on curved path/river boundaries (keeping exact `0.04` lattice and seamless tile-to-tile joints), flush horizontal strata on `plateau_grass_l1`, and 6 chunky sandstone steps on `stairs_stone` (`304 tris`, `2.00x`).
   - Verified full-width boundary side quad certificates on all tiles via `terrain_gpu` (70/70 PASS).
2. **World Decor (`world/v12/props/deco_*.vox` → `assets/props/deco_*.glb`, 53 GLBs)**:
   - Stripped per-voxel colour jitter while preserving cool/warm/neutral tree foliage palettes and silhouettes; clamped small decor footprints to `map_gen.gd` `FOOTPRINTS` so `test_decor.gd` has zero placement overlaps.
3. **Enemies (`world/v12/props/enemy_*.vox` → `assets/units/enemy_*.glb`, 7 GLBs)**:
   - Perceptual RGB clustering (`threshold=26`) stripped only the ±3.5% micro-noise while keeping intentional body/armor/highlight shading, followed by exact greedy face merging.
4. **Structures, Camps, Castle & Stalls (`structures/v11/*.vox` → `assets/props/v2/*.glb` + `structures_meta.json`, 48 GLBs)**:
   - Installed all 33 base structures (`castle2`, `altar2`, `cave2`, `caravan3`, `tribe3`, `runestone2`, `seraph_standard`, 5 merchant stalls, and all 21 `camp4_*` pieces) plus 15 modular animated moving parts (`_part0..N`) recorded in `assets/props/v2/structures_meta.json`.
   - Baked quarter-turn orientations and even-voxel scales directly into GLBs so runtime nodes keep `scale = Vector3.ONE` and sit cleanly on the `0.04` lattice inside 1×1 / 3×3 cell envelopes.
5. **Tower Bodies (`tower_forge/claude_v3/*.vox` → `assets/units/bodies/*.glb` + `bodies_meta.json`, 700 GLBs)**:
   - Installed **all 28 bodies** (14 Attackers + all 14 Supporters that previously fell back to `units/tower.glb`) across Grades 1–5 with their modular animated parts (`_idle`, `_gems0..3`, `_halo`, `_sparks`) and updated `assets/units/bodies/bodies_meta.json`.
   - Preserved the `#FF00FF` GLOW colour marker untouched for `shaders/tower_body.gdshader`.

---

#### 3. Code & Tool Changes Made by This Task

- `scripts/world_builder.gd`:
  - Raised castle scale `1.05 → 1.18` (as specified in `TASK.md`).
  - Stripped `_b` suffix when resolving tile GLBs in classic (non-chunk) tile loading now that obsolete checkerboard `tiles/*_b.glb` files are removed.
- `scripts/structure_dressing.gd`:
  - Upgraded `attach_idle()` to instantiate modular animated `"parts"` from `assets/props/v2/structures_meta.json` (`bob`, `beat`, `spin`, `sweep`, `swing`) with fallback to `_idle.glb` if present.
  - Switched seraph standard path from deleted `props/poi_seraph_standard.glb` to `props/v2/seraph_standard.glb`.
  - Added `legacy_fit` scaling **only** for legacy saves (`dressing_version < 2`, 2×2/2×1/1×1 camp footprints) while keeping `Vector3.ONE` for standard 3×3 camp spreads.
- `scripts/camp_dressing.gd`:
  - Removed `_pick_model()` fallback paths to old `props/camp_*` and `props/v2/camp3_*` models now that all 21 `camp4_*` models are installed.
- `scripts/merchants.gd`:
  - Wired `StructureDressing.attach_idle(n, "v2/stall_%s" % kind)` so merchant stalls load their animated v11 parts.
- `tools/render_enemy_icons.gd`:
  - Redirected contact-sheet output from `production/exports/claude_units_v2/` to `tests/artifacts/enemy_icons_sheet.png` so `production/exports/` history is never modified.
- `tools/poi_shot.gd`:
  - Updated obsolete `poi_*` asset paths to the current `props/v2/*` models.
- `tests/test_vfx_round4.gd`:
  - Updated hardcoded old `current_g1`/`prism_g1` socket-height assertions (`0.864` / `1.9008`) to read `BodyView.rune_y(body_id, 1) * tower.VIEW_SCALE` (`1.5264` / `1.6416` for `claude_v3`).
- `tests/world/validate_worlds.gd`:
  - Stripped `_b` suffix in `tile_assets` existence checks (matching `terrain_view.gd` and line 305 of `validate_worlds.gd`).

*(Unrelated pre-existing working-tree edits from other tasks — including `TODO.md`, `scripts/artifacts.gd`, `ui/ui_fx.gd`, `ui/structure_decision.gd`, etc. — were left untouched.)*

---

#### 4. UI Icons Re-rendered

- **Enemy Portraits (`assets/ui/enemy_{normal,fast,brute,boss,mage,shielded,support}.png`)**:
  - Re-rendered all 7 portraits from the new `world/v12` enemy GLBs using `tools/render_enemy_icons.gd` under gamescope GPU rendering (45° pitch, diagonal ortho camera, facing +X, dark carved outline, identical resolution and framing).
  - Contact sheet saved and visually verified at `tests/artifacts/enemy_icons_sheet.png`.
- **Other UI Icons Audited (no regeneration needed)**:
  - **Rune icons (`assets/ui/rune/*.png`)**: Source GLBs (`assets/runes/`, 70 GLBs) were already the newest generation (`claude_runes_v4` + `claude_runes_wind_v2`); unchanged.
  - **Tower/body/structure/UI icons (`icon_tw_*`, `altar16`, etc.)**: Verified as Penpot art exports (`production/ui_design/`), not 3D model renders — untouched per `AGENTS.md`.

---

#### 5. Old Models Removed from `assets/`

Deleted **35** obsolete/unreferenced files from `assets/` (plus replaced all 140 old `units/bodies/*.glb` + `design_manifest.json` and 24 old `props/v2/*.glb` including legacy `*_idle.glb`):

- **Old camp props (4)**: `assets/props/camp_fire.glb`, `assets/props/camp_gate.glb`, `assets/props/camp_tent_a.glb`, `assets/props/camp_tent_b.glb`
- **Old POI props (10)**: `assets/props/poi_altar.glb`, `assets/props/poi_camp.glb`, `assets/props/poi_caravan.glb`, `assets/props/poi_cave.glb`, `assets/props/poi_graveyard.glb`, `assets/props/poi_monolith.glb`, `assets/props/poi_ruin.glb`, `assets/props/poi_runestone.glb`, `assets/props/poi_seraph_standard.glb`, `assets/props/poi_tribe.glb`
- **Old castle & summon duplicates (2)**: `assets/units/castle.glb`, `assets/summons/meteor_rock.glb`
- **Unused tiles (4)**: `assets/tiles/bridge_crossing_posts.glb`, `assets/tiles/bridge_crossing_posts_b.glb`, `assets/tiles/river_landing.glb`, `assets/tiles/river_landing_b.glb`
- **Obsolete checkerboard tile variants (15)**: `assets/tiles/bridge_crossing_b.glb`, `assets/tiles/grass_b.glb`, `assets/tiles/path_corner_b.glb`, `assets/tiles/path_cross_b.glb`, `assets/tiles/path_end_b.glb`, `assets/tiles/path_straight_b.glb`, `assets/tiles/path_straight_specks_b.glb`, `assets/tiles/path_t_b.glb`, `assets/tiles/plateau_grass_l1_b.glb`, `assets/tiles/river_corner_b.glb`, `assets/tiles/river_cross_b.glb`, `assets/tiles/river_end_b.glb`, `assets/tiles/river_straight_b.glb`, `assets/tiles/river_t_b.glb`, `assets/tiles/stairs_stone_b.glb`

Verified:
- `production/vox/user/`, `production/vox/final/`, `production/approved_models/`, and `production/exports/` history were **not** overwritten or deleted.
- Zero `.import` or `.uid` side files left under `assets/`.
- Zero dangling asset references in `scripts/`, `ui/`, `data/`, or `tests/`.

---

#### 6. Before / After Triangle Tables

Full machine-readable breakdown is also saved in `work/models_cleanup/tris_report.json` (baseline in `work/models_cleanup/baseline_tris.json`).

##### 6.1 World Tiles (`assets/tiles/`, 15 GLBs — Total: 2,084 → 2,630, 1.26x)

| Asset | Before Tris | After Tris | Ratio |
|---|---:|---:|---:|
| `tiles/bridge_crossing.glb` | 440 | 706 | 1.60x |
| `tiles/grass.glb` | 20 | 20 | 1.00x |
| `tiles/path_corner.glb` | 68 | 102 | 1.50x |
| `tiles/path_cross.glb` | 112 | 110 | 0.98x |
| `tiles/path_end.glb` | 50 | 72 | 1.44x |
| `tiles/path_straight.glb` | 56 | 80 | 1.43x |
| `tiles/path_straight_specks.glb` | 78 | 70 | 0.90x |
| `tiles/path_t.glb` | 84 | 82 | 0.98x |
| `tiles/plateau_grass_l1.glb` | 92 | 68 | 0.74x |
| `tiles/river_corner.glb` | 168 | 236 | 1.40x |
| `tiles/river_cross.glb` | 288 | 282 | 0.98x |
| `tiles/river_end.glb` | 126 | 140 | 1.11x |
| `tiles/river_straight.glb` | 132 | 162 | 1.23x |
| `tiles/river_t.glb` | 218 | 196 | 0.90x |
| `tiles/stairs_stone.glb` | 152 | 304 | 2.00x |

##### 6.2 World Decor (`assets/props/deco_*`, 53 GLBs — Total: 6,096 → 7,446, 1.22x)

| Asset | Before Tris | After Tris | Ratio |
|---|---:|---:|---:|
| `props/deco_boulder_large.glb` | 80 | 76 | 0.95x |
| `props/deco_bush_block_a.glb` | 48 | 84 | 1.75x |
| `props/deco_bush_block_b.glb` | 64 | 100 | 1.56x |
| `props/deco_bush_block_c.glb` | 48 | 88 | 1.83x |
| `props/deco_bush_cluster.glb` | 84 | 118 | 1.40x |
| `props/deco_bush_single.glb` | 20 | 52 | 2.60x |
| `props/deco_bush_stack.glb` | 72 | 92 | 1.28x |
| `props/deco_crate.glb` | 28 | 48 | 1.71x |
| `props/deco_fence.glb` | 136 | 84 | 0.62x |
| `props/deco_flower_clover_blue.glb` | 66 | 48 | 0.73x |
| `props/deco_flower_clover_red.glb` | 66 | 48 | 0.73x |
| `props/deco_flower_clover_white.glb` | 66 | 48 | 0.73x |
| `props/deco_flower_pair.glb` | 120 | 40 | 0.33x |
| `props/deco_flower_single.glb` | 60 | 20 | 0.33x |
| `props/deco_flower_tiny_white.glb` | 52 | 40 | 0.77x |
| `props/deco_flower_tiny_yellow.glb` | 48 | 40 | 0.83x |
| `props/deco_grass_cube.glb` | 12 | 28 | 2.33x |
| `props/deco_grass_tiny.glb` | 48 | 34 | 0.71x |
| `props/deco_log_short.glb` | 44 | 40 | 0.91x |
| `props/deco_reeds.glb` | 92 | 132 | 1.43x |
| `props/deco_rock_block_a.glb` | 174 | 64 | 0.37x |
| `props/deco_rock_block_b.glb` | 204 | 44 | 0.22x |
| `props/deco_rock_block_c.glb` | 160 | 64 | 0.40x |
| `props/deco_rock_mountain_a.glb` | 114 | 108 | 0.95x |
| `props/deco_rock_mountain_b.glb` | 116 | 108 | 0.93x |
| `props/deco_rock_outcrop.glb` | 136 | 74 | 0.54x |
| `props/deco_stone_cube.glb` | 20 | 30 | 1.50x |
| `props/deco_stone_pair.glb` | 42 | 42 | 1.00x |
| `props/deco_tree_box_big.glb` | 254 | 298 | 1.17x |
| `props/deco_tree_box_big_cool.glb` | 254 | 284 | 1.12x |
| `props/deco_tree_box_big_warm.glb` | 254 | 298 | 1.17x |
| `props/deco_tree_box_side.glb` | 114 | 198 | 1.74x |
| `props/deco_tree_box_side_cool.glb` | 114 | 192 | 1.68x |
| `props/deco_tree_box_side_warm.glb` | 114 | 198 | 1.74x |
| `props/deco_tree_box_small.glb` | 80 | 130 | 1.62x |
| `props/deco_tree_box_small_cool.glb` | 80 | 118 | 1.48x |
| `props/deco_tree_box_small_warm.glb` | 80 | 130 | 1.62x |
| `props/deco_tree_box_tall.glb` | 92 | 244 | 2.65x |
| `props/deco_tree_box_tall_cool.glb` | 92 | 236 | 2.57x |
| `props/deco_tree_box_tall_warm.glb` | 92 | 244 | 2.65x |
| `props/deco_tree_cubes_a.glb` | 208 | 288 | 1.38x |
| `props/deco_tree_cubes_a_cool.glb` | 208 | 278 | 1.34x |
| `props/deco_tree_cubes_a_warm.glb` | 208 | 288 | 1.38x |
| `props/deco_tree_cubes_b.glb` | 218 | 274 | 1.26x |
| `props/deco_tree_cubes_b_cool.glb` | 218 | 262 | 1.20x |
| `props/deco_tree_cubes_b_warm.glb` | 218 | 274 | 1.26x |
| `props/deco_tree_cubes_c.glb` | 214 | 314 | 1.47x |
| `props/deco_tree_cubes_c_cool.glb` | 214 | 304 | 1.42x |
| `props/deco_tree_cubes_c_warm.glb` | 214 | 314 | 1.47x |
| `props/deco_tree_round.glb` | 100 | 152 | 1.52x |
| `props/deco_tree_round_cool.glb` | 100 | 128 | 1.28x |
| `props/deco_tree_round_warm.glb` | 100 | 152 | 1.52x |
| `props/deco_wood_marker.glb` | 36 | 54 | 1.50x |

##### 6.3 Enemies (`assets/units/enemy_*`, 7 GLBs — Total: 32,568 → 4,854, 0.15x)

| Asset | Before Tris | After Tris | Ratio |
|---|---:|---:|---:|
| `units/enemy_boss.glb` | 10,960 | 1,390 | 0.13x |
| `units/enemy_brute.glb` | 5,560 | 998 | 0.18x |
| `units/enemy_fast.glb` | 1,436 | 574 | 0.40x |
| `units/enemy_mage.glb` | 3,644 | 414 | 0.11x |
| `units/enemy_normal.glb` | 3,356 | 532 | 0.16x |
| `units/enemy_shielded.glb` | 4,388 | 464 | 0.11x |
| `units/enemy_support.glb` | 3,224 | 482 | 0.15x |

##### 6.4 Structures, Camps, Castle & Stalls (`assets/props/v2/`, 33 bases + 15 moving parts — Total: 144,026 → 89,974, 0.62x)

*(Counts combine each structure's base GLB and its animated `_part*` / `_idle` GLBs; `camp4_*` "Before" compares against the predecessor `camp3_*` / `poi_*` piece that slot previously loaded.)*

| Structure (base + animated parts) | Before Tris | After Tris | Ratio |
|---|---:|---:|---:|
| `props/v2/altar2.glb` | 5,514 | 4,054 | 0.74x |
| `props/v2/camp4_banner.glb` | 2,088 | 594 | 0.28x |
| `props/v2/camp4_barricade.glb` | 1,838 | 1,240 | 0.67x |
| `props/v2/camp4_barricade_b.glb` | 1,838 | 592 | 0.32x |
| `props/v2/camp4_cage.glb` | 1,192 | 826 | 0.69x |
| `props/v2/camp4_command_tent.glb` | 2,168 | 1,604 | 0.74x |
| `props/v2/camp4_drum.glb` | 1,192 | 532 | 0.45x |
| `props/v2/camp4_fire.glb` | 2,088 | 1,368 | 0.66x |
| `props/v2/camp4_gate.glb` | 3,808 | 1,160 | 0.30x |
| `props/v2/camp4_gate_b.glb` | 3,808 | 1,720 | 0.45x |
| `props/v2/camp4_gate_c.glb` | 3,808 | 1,782 | 0.47x |
| `props/v2/camp4_rack.glb` | 1,192 | 1,862 | 1.56x |
| `props/v2/camp4_siege.glb` | 2,168 | 1,268 | 0.58x |
| `props/v2/camp4_supplies.glb` | 1,192 | 914 | 0.77x |
| `props/v2/camp4_tent_big.glb` | 2,168 | 1,264 | 0.58x |
| `props/v2/camp4_tent_round.glb` | 2,168 | 1,430 | 0.66x |
| `props/v2/camp4_tent_small.glb` | 1,192 | 1,088 | 0.91x |
| `props/v2/camp4_totem.glb` | 2,088 | 1,138 | 0.55x |
| `props/v2/camp4_tower.glb` | 5,490 | 4,074 | 0.74x |
| `props/v2/camp4_tower_b.glb` | 5,490 | 3,644 | 0.66x |
| `props/v2/camp4_tower_c.glb` | 5,490 | 1,450 | 0.26x |
| `props/v2/camp4_wall.glb` | 2,696 | 1,174 | 0.44x |
| `props/v2/caravan3.glb` | 6,380 | 4,554 | 0.71x |
| `props/v2/castle2.glb` | 25,158 | 18,990 | 0.75x |
| `props/v2/cave2.glb` | 7,474 | 6,334 | 0.85x |
| `props/v2/runestone2.glb` | 2,450 | 2,894 | 1.18x |
| `props/v2/seraph_standard.glb` | 284 | 650 | 2.29x |
| `props/v2/stall_castle.glb` | 8,616 | 3,012 | 0.35x |
| `props/v2/stall_gambler.glb` | 6,652 | 4,262 | 0.64x |
| `props/v2/stall_relic_dealer.glb` | 6,740 | 3,552 | 0.53x |
| `props/v2/stall_rune_trader.glb` | 6,688 | 3,620 | 0.54x |
| `props/v2/stall_tower_architect.glb` | 7,140 | 3,496 | 0.49x |
| `props/v2/tribe3.glb` | 5,768 | 3,832 | 0.66x |

##### 6.5 Tower Bodies (`assets/units/bodies/`, 28 bodies × G1–G5 + modular parts = 700 GLBs)

- **14 Attackers (350 GLBs)**: **243,264 → 140,706 tris (0.58x)**; highest single-grade ratio **1.22x** (`resonance_g4`).
- **14 Supporters (350 GLBs)**: **0 → 101,478 tris** (new — previously fell back to `units/tower.glb`; average 1,450 tris/grade including all animated parts).

| Body (G1–G5 + all parts) | Before Tris | After Tris | Ratio / Notes |
|---|---:|---:|---|
| `bell` (Attacker) | 12,740 | 8,142 | 0.64x (max g2: 0.75x) |
| `current` (Attacker) | 8,972 | 9,876 | 1.10x (max g2: 1.21x) |
| `disruptor` (Attacker) | 9,428 | 7,126 | 0.76x (max g4: 0.84x) |
| `executioner` (Attacker) | 10,416 | 8,106 | 0.78x (max g2: 0.83x) |
| `harvest` (Attacker) | 9,532 | 10,126 | 1.06x (max g5: 1.14x) |
| `hunter` (Attacker) | 97,664 | 13,186 | 0.14x (max g5: 0.14x) |
| `marker` (Attacker) | 14,632 | 12,052 | 0.82x (max g2: 0.96x) |
| `piercer` (Attacker) | 12,648 | 9,744 | 0.77x (max g2: 0.86x) |
| `prism` (Attacker) | 11,416 | 9,292 | 0.81x (max g5: 0.88x) |
| `resonance` (Attacker) | 9,900 | 11,436 | 1.16x (max g4: 1.22x) |
| `rhythm` (Attacker) | 10,696 | 10,350 | 0.97x (max g4: 1.07x) |
| `ricochet` (Attacker) | 11,988 | 9,000 | 0.75x (max g2: 0.80x) |
| `sentinel` (Attacker) | 13,768 | 15,100 | 1.10x (max g4: 1.13x) |
| `trapper` (Attacker) | 9,464 | 7,170 | 0.76x (max g3: 0.89x) |
| `support_accumulator` (Supporter) | 0 | 6,744 | new (avg 1,348/grade) |
| `support_annulus` (Supporter) | 0 | 4,858 | new (avg 971/grade) |
| `support_constellation` (Supporter) | 0 | 7,110 | new (avg 1,422/grade) |
| `support_core` (Supporter) | 0 | 6,022 | new (avg 1,204/grade) |
| `support_crossing` (Supporter) | 0 | 6,526 | new (avg 1,305/grade) |
| `support_director` (Supporter) | 0 | 8,478 | new (avg 1,695/grade) |
| `support_horizon` (Supporter) | 0 | 9,144 | new (avg 1,828/grade) |
| `support_pulse` (Supporter) | 0 | 6,402 | new (avg 1,280/grade) |
| `support_resonator` (Supporter) | 0 | 7,056 | new (avg 1,411/grade) |
| `support_sacrifice` (Supporter) | 0 | 5,222 | new (avg 1,044/grade) |
| `support_threshold` (Supporter) | 0 | 9,316 | new (avg 1,863/grade) |
| `support_tracker` (Supporter) | 0 | 6,870 | new (avg 1,374/grade) |
| `support_twins` (Supporter) | 0 | 10,020 | new (avg 2,004/grade) |
| `support_weaver` (Supporter) | 0 | 7,710 | new (avg 1,542/grade) |

---

#### 7. GPU Performance Before vs After (`tools/gpu_cost_probe.gd`, 1920×1080)

Raw JSON captures: `work/models_cleanup/gpu_before.json` (GPU util 25% pre-check) and `work/models_cleanup/gpu_after.json` (GPU util 16% pre-check).

| Preset | `gpu_ms` Before | `gpu_ms` After | Delta | `gpu_p90` Before → After | `rcpu_ms` Before → After | `draws` Before → After | `prims` Before → After |
|---|---:|---:|---:|---:|---:|---:|---:|
| **`high`** | 4.19 | **4.38** | +0.19 ms | 4.37 → 4.84 | 0.85 → **0.67** (-21%) | 289 → 292 | 129,762 → **117,332** (-9.6%) |
| **`medium`** | 1.84 | **1.99** | +0.15 ms | 1.86 → 2.80 | 0.76 → **0.60** (-21%) | 289 → 292 | 129,762 → **117,332** (-9.6%) |
| `low` | 1.30 | **1.32** | +0.02 ms | 1.33 → 1.55 | 0.52 → 0.57 | 289 → 292 | 129,762 → **117,332** (-9.6%) |
| `ultra` | 4.71 | **4.36** | **-0.35 ms** | 4.99 → 5.24 | 0.75 → 0.74 | 289 → 292 | 129,762 → **117,332** (-9.6%) |
| `high_ssao_half_hq` | 5.02 | **3.80** | **-1.22 ms** | 5.30 → 4.14 | 0.86 → **0.68** | 289 → 292 | 129,768 → **117,338** (-9.6%) |
| `high_no_msaa` | 4.29 | **3.22** | **-1.07 ms** | 4.51 → 3.85 | 0.85 → 0.80 | 289 → 292 | 129,766 → **117,336** (-9.6%) |
| `high_no_sun_shadow` | 4.31 | **3.41** | **-0.90 ms** | 4.43 → 4.97 | 0.73 → **0.59** | 237 → 234 | 81,542 → **74,262** (-8.9%) |

##### In-Game GPU Captures Saved & Visually Inspected (`work/models_cleanup/shots/`)
- **Map overview (`tools/map_overview_shot.gd`)**: `work/models_cleanup/shots/map/7_far.png`, `7_mid.png`, `7_near.png` — verified `world/v12` terrain/rivers/bridges/trees/decor, `structures/v11` camps/stalls/POIs, and scaled `1.18` `castle2`.
- **Tower build sequence (`tools/tower_build_shot.gd`)**: `work/models_cleanup/shots/tower_build/build_0_015.png` through `build_7_150.png` — verified `tower_forge/claude_v3` bodies + modular parts + GLOW shader.
- **Boss relic & enemies (`tools/boss_relic_shot.gd`)**: `work/models_cleanup/shots/boss_relic/reveal_025.png` .. `reveal_260.png`, `picked.png`, `belt.png` — verified `world/v12` enemies and UI framing.
- **Enemy icon contact sheet (`tools/render_enemy_icons.gd`)**: `tests/artifacts/enemy_icons_sheet.png` — verified all 7 portraits.

---

#### 8. Verification Results

##### 8.1 Targeted Godot Suites (`bash tests/run.sh -- --only <name>`)
| Suite | Result |
|---|---|
| `terrain_gpu` | **70/70 PASS** |
| `camp_spread` | **64/64 PASS** |
| `vn3_structure_clearance` | **11/11 PASS** |
| `enemy_camps` | **245/245 PASS** |
| `merchant` | **421/421 PASS** |
| `structures` | **444/444 PASS** |
| `enemy_feel` | **131/131 PASS** |
| `voxel_build` | **22/22 PASS** |
| `world` | **615/615 PASS** |
| `vfx_` (incl. updated `vfx_round4` 124/124) | **4,900/4,900 PASS** |
| `decor` | **285/286** *(all GLB bounds/overlaps/clearance PASS; 1 pre-existing failure noted below)* |

##### 8.2 Full Suites & Tooling Checks
- **Full Godot suite (`bash tests/run.sh`, log `work/models_cleanup/full_godot.log`)**: **`28811/28814 checks passed`**. All 3 failures are pre-existing unrelated dirty-tree issues not touched by `models_cleanup`:
  1. `crafting_v4_130_matrix/F114`: `OnKill` donor mechanic check (known pre-existing issue).
  2. `decor/large/7.0`: `repo_base merchant locations, offers and state identical` hash mismatch (caused by pre-existing dirty edits to `scripts/artifacts.gd` / `data/artifacts_v1.json`).
  3. `ui_motion`: `all capped light nodes are reclaimed` (caused by pre-existing dirty edits to `ui/ui_fx.gd`).
- **World validator (`tests/world/validate_worlds.gd -- --seeds 100 --w 64 --h 64 --layout 2`)**: **`100/100 seeds ok | old 20/20 ok`** (`avg 153.81 ms max 215.51 ms | path 167..203`).
- **Import check (`bash tools/import_check.sh`)**: **PASS (exit 0)**.
- **Layout verification (`python3 tools/verify_layout.py`)**: **PASS** (`ok: true`, `errors: []`, `approved_assets_checked: 3`).
- **Sandbox smoke (`bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json`)**: **PASS — `SANDBOX_RESULT_OK`** (`killed: 60`, `leaked: 0`, `dps: 55.18`, `real_dps: 35.51`).
- **Python suite (`bash tests/python/run.sh`, log `work/models_cleanup/full_python.log`)**: 13/14 test modules passed completely (113/113 tests OK); `tests/python/test_phase2_policy.py` passed 17/18 tests with 1 error (`test_cursed_quotes_match_real_paid_native_operations`) caused by a pre-existing GDScript parse error in another task's dirty file `ui/structure_decision.gd:807` (`Cannot infer the type of "rname" variable because the value doesn't have a set type`).

---

#### 9. Left Undone & Notes

- **Pre-existing dirty-tree failures**: Did **not** modify `ui/structure_decision.gd`, `ui/ui_fx.gd`, `scripts/artifacts.gd`, or `tests/test_crafting_v4_130_matrix.gd` because those belong to other parallel tasks in the dirty tree.
- **`tests/rendered.sh`**: Not listed in `TASK.md` verification steps; GPU verification was performed via `tools/gpu_cost_probe.gd` (before/after at 1920×1080), `tools/map_overview_shot.gd`, `tools/tower_build_shot.gd`, `tools/boss_relic_shot.gd`, and `tools/render_enemy_icons.gd`.
- **Historical research/polish scripts**: `tools/model_polish_*.py` and `tools/meteor_rock_v2.py` are offline research/export utilities (not loaded at runtime) and were left intact to preserve history.
- **`TODO.md` & Git**: `TODO.md` was **not** edited, and nothing was committed or pushed, per task rules.


## Ek: Envanter (`work/models_cleanup/INVENTORY.md`)
### Model & Render Inventory — `models_cleanup` (2026-11-27)

Generated before any asset replacement or deletion. Covers every model family in `assets/`, the newest export under `production/exports/`, every UI icon/render derived from 3D models, and every unused/legacy model file still sitting in `assets/`.

---

#### 1. Active Model Families: Loaded by Game vs Newest Export

| Family | Loaded by game (`assets/...`) | Current count / tris | Newest export under `production/exports/` | Differ? | Status / Notes |
|---|---|---|---|---|---|
| **World Tiles** | `assets/tiles/<id>.glb` (15 active tile types; `terrain_view.gd` redirects `*_b.glb` → `<id>.glb`, while classic `world_builder.gd` still loads `t.id` directly when `map_gen.gd` emits `_b`) | 34 GLBs (15 base + 15 `_b` + 2 unused pairs), 5,772 tris total (2,886 for 15 base) | `production/exports/world/v12/tiles/` (15 GLBs, 206,532 raw tris) | **YES** (old tileset v13 vs new world/v12) | **Pending install** (requires perf-gate optimization ≤ 2× current tris; preserve `0.04` lattice & `terrain_faces.gd` full-width side quads). |
| **World Decor (Trees, Bushes, Flowers, Rocks, Reeds, Props)** | `assets/props/deco_*.glb` (53 GLBs loaded by `map_gen.gd`, `world_gen.gd`, `terrain_view.gd`, `world_builder.gd`) | 53 GLBs, ~6,456 tris total | `production/exports/world/v12/props/deco_*.glb` (53 base GLBs + 53 `_full` duplicates; ~330k raw tris for base) | **YES** (old decor vs new world/v12) | **Pending install** (requires perf-gate optimization ≤ 3× current tris; check bounds against `test_decor.gd`). |
| **Enemies** | `assets/units/enemy_{normal,fast,brute,boss,mage,shielded,support}.glb` (`scripts/enemy.gd`, `data/rune_mechanics_v1.json`) | 7 GLBs (from `claude_units_v2/r3`), 1,111,832 bytes | `production/exports/world/v12/props/enemy_*.glb` (7 base GLBs + 7 `_full`, 69,776 raw tris) | **YES** (old `claude_units_v2/r3` vs new `world/v12`) | **Pending install** (requires perf-gate optimization ≤ 3× current tris). **UI portraits MUST be re-rendered!** |
| **Castle** | `assets/props/v2/castle2.glb` + `castle2_idle.glb` (`scripts/world_builder.gd:207`, scale currently `1.05`) | 2 GLBs, 25,158 + idle tris | `production/exports/structures/v11/castle.glb` + `castle_crystal.glb` (or `castle_full.glb`: 301,232 raw tris) | **YES** (old `structures_v2` vs new `structures/v11`) | **Pending install** + scale `1.05 → 1.18` in `scripts/world_builder.gd` (requires perf-gate optimization ≤ 3× current tris). |
| **Discovery POIs (5 kinds + Seraph Standard)** | `assets/props/v2/{altar2,caravan3,cave2,runestone2,tribe3}.glb` (+ `*_idle.glb`), plus `assets/props/poi_seraph_standard.glb` (`scripts/structure_dressing.gd`) | 10 GLBs in `v2/` + 1 old GLB in `props/` | `production/exports/structures/v11/{altar,caravan,cave,runestone,tribe,seraph_standard}.glb` + moving parts (`altar_flame`, `altar_ring`, `caravan_lid`, `cave_lantern`, `runestone_rune`, `tribe_flame`, `seraph_standard_coin`) | **YES** | **Pending install** (requires perf-gate optimization ≤ 3× current tris; update `seraph_standard` to new generation and preserve 3×3 / 2×2 bounds & `VoxelSnap` contract). |
| **Merchant Stalls (5 kinds)** | `assets/props/v2/stall_{castle,gambler,relic_dealer,rune_trader,tower_architect}.glb` (`scripts/merchants.gd:715`) | 5 GLBs, 35,836 tris total | `production/exports/structures/v11/stall_*.glb` + moving parts (`_flag`, `_dice`, `_die2`, `_relic`, `_rune`, `_crane`) | **YES** | **Pending install** (requires perf-gate optimization ≤ 3× current tris; match front yaw & clearance). |
| **Enemy Camps (22 modular pieces)** | `assets/props/v2/camp4_{gate,wall,tower,tent_big,tent_small,fire,barricade}.glb` (+ `camp4_fire_idle.glb`). Note: `scripts/camp_dressing.gd` ALREADY references 14 additional variant GLBs (`camp4_gate_b/c`, `camp4_tower_b/c`, `camp4_tent_round`, `camp4_command_tent`, `camp4_siege`, `camp4_totem`, `camp4_rack`, `camp4_supplies`, `camp4_banner`, `camp4_cage`, `camp4_drum`, `camp4_barricade_b`) which currently fall back to the 7 old models because the new exports were never installed! | 8 GLBs installed, 19,200 tris total | `production/exports/structures/v11/camp_*.glb` (22 pieces, incl. all 3 archetypes' variants + moving parts `camp_fire_flame`, `camp_gate_b_torch`, `camp_tower_flag`, `camp_tower_c_flag`, `camp_tower_c_flame`) | **YES** | **Pending install** (all camp variants installed under perf gate ≤ 3×; remove fallback-to-old-version paths once all variants are installed; fit within 1×1 dry cells per `test_camp_spread.gd`). |
| **Tower Bodies (28 bodies × G1–G5)** | `assets/units/bodies/<body>_g<1..5>.glb` + `_idle.glb` + `bodies_meta.json` (`scripts/body_view.gd`). Currently only 14 Attacker bodies from `claude_towers_v4_towerlike`; all 14 Supporter bodies fall back to `assets/units/tower.glb`! | 140 GLBs (14 attacker × 5 × 2) | `production/exports/tower_forge/claude_v3/` (700 GLBs = 28 bodies [14 attacker + 14 supporter] × 5 grades with modular animated parts `_idle`, `_gems0..3`, `_halo`, `_sparks` + `meta.json`) | **YES** (old `claude_towers_v4_towerlike` 14 bodies vs frozen `tower_forge/claude_v3` 28 bodies) | **Pending install** (requires perf-gate optimization ≤ 3× current tris, preserving `#FF00FF` GLOW marker for `shaders/tower_body.gdshader` and `bodies_meta.json` `parts`). |
| **Standard / Legacy Tower** | `assets/units/tower.glb` (`scripts/tower.gd:79` initial/neutral legacy tower for tests/sims, `scripts/game.gd:372` placement ghost) | 1 GLB, 64,336 bytes | `production/approved_models/standartTower.glb` (approved user source `standartTower.vox`) | **NO** (approved baseline) | Keep `assets/units/tower.glb` (used by neutral legacy tower in `tower.gd` and placement ghost in `game.gd`). |
| **Runes (14 families × G1–G5)** | `assets/runes/<color>_g<1..5>.glb` (`scripts/tower.gd`, `scripts/game.gd`) | 70 GLBs | `claude_runes_v4` (base 13) + `claude_runes_wind_v2/optimized` (Wind; SHA-256 identical to `assets/runes/wind_g*.glb`) | **NO** (already newest) | Up to date. |
| **Summons & Projectiles** | `assets/summons/{bug,golem,hive,lava_blob,meteor_rock_v2,volcano}.glb` (`scripts/tower.gd`, `scripts/minis.gd`, `scripts/vfx.gd`) | 6 active GLBs (+ 1 unused `meteor_rock.glb`) | `meteor_rock_v2/optimized/summons/meteor_rock_v2.glb` (SHA-256 identical) | **NO** (active 6 are newest; `meteor_rock.glb` is superseded) | Remove superseded `assets/summons/meteor_rock.glb`. |
| **VFX Meshes** | `assets/vfx/meshes/*.glb` (`scripts/vfx/vfx_kit.gd`) | 11 GLBs | None newer | **NO** | Up to date. |

---

#### 2. UI Icons & Renders Made from 3D Models

| UI Asset(s) | Render Tool | Source Model(s) Currently Rendered From | Needs Re-render? |
|---|---|---|---|
| `assets/ui/enemy_{normal,fast,brute,boss,mage,shielded,support}.png` (7 PNGs, 256×256) | `tools/render_enemy_icons.gd` (45° pitch, diagonal yaw, ortho, 3× SS + carved outline) | **OLD** `assets/units/enemy_*.glb` (`claude_units_v2/r3`) | **YES** — must re-render from installed `world/v12` enemy GLBs! |
| `assets/ui/rune_<family>_g<1..5>.png` (70 PNGs, 256×256) + `assets/rune_renders_sheet.png` | `tools/render_rune_icons.gd` | Current `assets/runes/<color>_g<1..5>.glb` (unchanged; `wind_g*.glb` already `claude_runes_wind_v2`) | **NO** (source rune models unchanged). |
| `assets/ui/icon_tw_<body_id>.png` (14 PNGs) | Penpot export (`production/ui_design/receipts/icons_tower_runes_2026-11-22.json`) | Penpot `02 Icons / icon / tower / <id>` vector rune glyphs (NOT 3D model renders) | **NO** (Penpot-only UI art rule). |
| Structure / POI / Merchant / Card / HUD art (`altar16.png`, `chest16_*.png`, `die16.png`, `hud8_*.png`, `assets/ui/rune/*.png`, etc.) | Penpot export (`pull_penpot_exports.sh` / `pull_penpot_sheets.sh`) | Penpot vector/raster UI boards (NOT 3D model renders) | **NO** (Penpot-only UI art rule). |

---

#### 3. Unused / Legacy Model Files in `assets/` (Nothing in Game Loads Them)

Grep across `scripts/`, `ui/`, `data/` confirms the following files in `assets/` are unreferenced by the game (or become unreferenced once Step 2 completes):

##### Currently unreferenced (before Step 2)
1. **Old enemy camp models (`assets/props/`, 4 files):**
   - `assets/props/camp_fire.glb`
   - `assets/props/camp_gate.glb`
   - `assets/props/camp_tent_a.glb`
   - `assets/props/camp_tent_b.glb`
2. **Old POI models (`assets/props/`, 9 files):**
   - `assets/props/poi_altar.glb`
   - `assets/props/poi_altar_pillar_a.glb`
   - `assets/props/poi_altar_pillar_b.glb`
   - `assets/props/poi_caravan_cargo.glb`
   - `assets/props/poi_caravan_wagon.glb`
   - `assets/props/poi_cave.glb`
   - `assets/props/poi_runestone.glb`
   - `assets/props/poi_tribe_totem.glb`
   - `assets/props/poi_tribe_yurt.glb`
   *(Note: `tools/poi_shot.gd` still references these old pieces — update or retire those old paths in Step 4.)*
3. **Old castle (`assets/units/`, 1 file):**
   - `assets/units/castle.glb` (superseded by `props/v2/castle2.glb`)
4. **Old meteor rock (`assets/summons/`, 1 file):**
   - `assets/summons/meteor_rock.glb` (superseded by `summons/meteor_rock_v2.glb`)
5. **Unused tiles (`assets/tiles/`, 4 files):**
   - `assets/tiles/bridge_crossing_posts.glb` & `assets/tiles/bridge_crossing_posts_b.glb`
   - `assets/tiles/river_landing.glb` & `assets/tiles/river_landing_b.glb`
6. **Old checkerboard `_b` tiles (`assets/tiles/`, 15 files):**
   - `assets/tiles/*_b.glb` (`bridge_crossing_b`, `grass_b`, `path_*_b`, `plateau_grass_l1_b`, `river_*_b`, `stairs_stone_b`) — `terrain_view.gd` already strips `_b.glb` → `.glb` because grid checker tiles were removed; updating `world_builder.gd` (classic map) to strip `_b` too allows deleting all 15 obsolete `_b.glb` files!
7. **Old tower-body metadata file (`assets/units/bodies/`, 1 file):**
   - `assets/units/bodies/design_manifest.json` (historical `claude_towers_v4_towerlike` manifest, unreferenced by game code — verify before removal).

##### Becoming obsolete after Step 2 (once `structures/v11` is installed)
- `assets/props/poi_seraph_standard.glb` (replaced by `structures/v11` `seraph_standard` in `props/v2/`).
- Old `assets/props/v2/*_idle.glb` if replaced by `structures/v11` named moving parts (`castle_crystal`, `altar_flame`, `altar_ring`, etc.) or kept cleanly under the unified naming scheme.

##### Side files (`.import` / `.uid`) in `assets/`
- Currently **0** `.import` or `.uid` files exist under `assets/` (protected by `assets/.gdignore`). Re-verify in Step 4.

