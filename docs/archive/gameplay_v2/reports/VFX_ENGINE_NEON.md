> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/VFX_ENGINE_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX-ENGINE Changes (Dissolve/Ramp Uber Particle Shader, Mesh-Particle Kit, Texture/Ramp Kit, First Effect Pass)

## Summary

Implemented the procedural VFX v2 engine inside `work/vfx_engine/repo/` strictly following the licence boundary (zero copied, converted, or decompiled textures, meshes, or shaders from external builds) and preserving all existing combat mechanics, save formats, balance numbers, and existing VFX pack recipes.

## Licence & Provenance

- **100% original code and procedural assets.** No textures, meshes, materials, or shaders were copied, converted, or decompiled from Gatekeeper or any Asset Store package.
- Every mesh in `assets/vfx/mesh_kit/*.glb` is generated deterministically from scratch by `tools/vfx/mesh_kit.py` (receipts & SHA-256 hashes in `assets/vfx/mesh_kit/README.md`).
- Every noise, mask, particle shape, flipbook, and 1D element ramp in `assets/vfx/textures/` is generated deterministically from scratch by `tools/vfx/texture_kit.py` using `data/vfx_styles_v1.json` palettes (receipts, seeds & SHA-256 hashes in `assets/vfx/textures/README.md`).

## What Was Built

### 1. Shaders (`shaders/vfx/`)
- **`shaders/vfx/uber_particle_body.gdshaderinc`**, **`shaders/vfx/uber_particle.gdshader`** (additive HDR), and **`shaders/vfx/uber_particle_apb.gdshader`** (`#define UBER_APB`, alpha-blend contrast backing):
  - Main mask × scrolling dissolve noise (`main_mask`, `dissolve_noise`, `main_channel`, `noise_channel`, `main_uv_scale`, `main_scroll`, `noise_scale`, `noise_scroll`, `dissolve_noise_weight`).
  - Lifetime-driven dissolve threshold (`dissolve_amount`, `dissolve_exp`, `dissolve_softness`, `dissolve_reversed`, `edge_glow`) and 1D colour ramp shift (`ramp`, `ramp_offset`, `ramp_offset_exp`, `ramp_age_shift`, `ramp_affected_by_dynamics`, `toon_band_sharpness`).
  - Driven by simulation clock `vfx_time` (pauses and scales cleanly with 1×/3× speed; no raw wall-clock `TIME`).
  - Supports both `INSTANCE_CUSTOM` modes:
    - `particle_mode = 0` with `use_instance_custom = true` (`INSTANCE_CUSTOM.y` = lifetime age, `.x` = seed, `.z` = ramp shift) or pooled `MeshInstance3D` nodes (`instance uniform progress`, `fade`, `seed_offset`, `ramp_shift` — 4 floats total, GL Compatibility safe).
    - `particle_mode = 1` stateless GPU MultiMesh ring-buffer (`vfx_batch.gd` `Embers` batch: velocity, acceleration, drag, velocity-aligned stretch billboard, lifetime from `INSTANCE_CUSTOM`).
  - HDR `final_power` + hue preservation (`keep_hue`).
  - Optional flipbook (`flipbook_cols`, `flipbook_rows`, `flipbook_fps`, `flipbook_random_frame`).
  - Optional depth fade (`depth_fade_distance`, `depth_fade_flip`) using `OUTPUT_IS_SRGB`-aware NDC reconstruction (`INV_PROJECTION_MATRIX`) for both GL Compatibility (OpenGL `-1..1` Z) and Forward+ (Vulkan `0..1` Z).
- **`shaders/vfx/screen_distort_ring.gdshader`**:
  - GL Compatibility-safe expanding shockwave distortion ring using `hint_screen_texture, filter_linear, repeat_disable` (no mipmap dependency on OpenGL ES 3), radial UV perturbation, subtle element-tinted shock rim, and `instance uniform progress`/`fade`.

### 2. Procedural Mesh-Particle Kit (`tools/vfx/mesh_kit.py` → `assets/vfx/mesh_kit/`)
Pure-Python glTF 2.0 `.glb` generator producing 7 unit-bounded (`max_xz_radius <= 1.003`), UV-mapped meshes loaded at runtime via `scripts/glb.gd`:
- `shock_ring_band.glb` (165 verts / 256 tris)
- `thin_ring.glb` (74 verts / 72 tris)
- `ico_sphere.glb` (960 verts / 320 tris, seam-split spherical UVs)
- `cone.glb` (125 verts / 192 tris)
- `ground_disc.glb` (49 verts / 72 tris, planar UV opti-circle)
- `twisted_curve.glb` (114 verts / 108 tris, 3 helical strands)
- `fake_trail_strip.glb` (36 verts / 32 tris, crossed 2-plane tapered strip)

### 3. Procedural Texture & Ramp Kit (`tools/vfx/texture_kit.py` → `assets/vfx/textures/`)
35 deterministic PNGs generated with NumPy + Pillow (zero warnings under `python3 -W error`):
- **Seamless tileable noises (256×256):** `noise_cellular.png`, `noise_perlin.png`, `noise_smooth.png`, `noise_contrasted.png`, `noise_packed.png` (RGBA pack).
- **Masks & shapes:** `mask_radial.png`, `mask_edge.png`, `mask_ring_soft.png`, `mask_slash_arc.png`, `mask_trail.png`, `ember_stretched.png`, `glow_dot.png`, `star_core.png`, `flipbook_sparks_2x2.png`.
- **1D Colour Ramps (256×4 under `ramps/`):** 21 ramps total — all 13 `data/vfx_styles_v1.json` elements (including `physical` and `shield`), all 6 remaining rune-ID aliases (`stone`, `meteor`, `volcano`, `golem`, `hive`, `mana`) mapped from their element palettes, plus `ramp_crit.png` (white-gold core) and `ramp_luminance.png` (neutral luminance ramp for vertex-coloured GPU ember batches).

### 4. Kit Wiring & First Effect Pass
- **`scripts/vfx/vfx_batch.gd`**: added `setup_uber()` and `emit_uber()` for the 5th stateless GPU MultiMesh batch (`Embers`: velocity-stretched dissolve embers in one draw call).
- **`scripts/vfx/vfx_styles.gd`**: added `quality_rank()`, `texture_path()`, `ramp_path()`, `mesh_kit_path()`, `crit_layers()`, `death_finish()`.
- **`scripts/vfx/vfx_kit.gd`**:
  - Loads all 7 mesh-kit GLBs (`mk_*`), lazy-caches procedural textures, 1D ramps, uber materials, and distortion materials; syncs `vfx_time` on `step(dt)` and resets instance uniforms in `take()`.
  - Added 3 data-driven layer types to `play()`: `uber_mesh`, `uber_embers`, and `distort_ring` (with `min_grade`, `min_quality`, `area_merge`/`area_heavy` throttling, `MAX_DISTORT = 4` cap, and strict target `CONTACT_LIMIT = 0.9` / area `<= R` bounds clamping).
- **`scripts/vfx.gd`**, **`scripts/combat.gd`**, **`scripts/combat_propagators.gd`**, **`scripts/combat_geometry.gd`**:
  - Display-only read-only passthrough of `is_crit` (`ctx.crit.crit`) to `vfx.damage_number(..., is_crit := false)` and `grade` (`p.grade`) to `vfx.area(..., grade := 1)`. No gameplay state, RNG, or numbers changed.
  - Added `vfx.hit(at, el, is_crit, opts)` and `vfx.spawn_appear(at, el, is_boss, kind)`.
- **`data/vfx_styles_v1.json`** (all 13 elements; existing recipes preserved):
  - **Hit (normal vs crit):** normal `impact` appends bounded `uber_embers`; `events.crit_hit` adds `apb` contrast disc + bright white-gold `star_core` (`ramp_crit`) + dissolving `thin_ring` + 12 hot stretched embers.
  - **Area/explosion (G1 → G5):** G1 adds `thin_ring` shock ring; G2 adds `uber_embers`; G3 adds `apb` contrast backing + `shock_ring_band`; G4 adds element-matched 3D dissolve shell (`ico_sphere` / `cone` / `twisted_curve` / `shock_ring_band`, with `depth_fade`) + hot embers; G5 (or `big_radius >= 2.2`) adds quality-gated `distort_ring`.
  - **Death finish:** `events.death_finish` (2-layer cheap finish: `cone` dissolve flash + 6 stretched embers) for normal enemies; `deaths.boss` adds `apb` + additive `ico_sphere` dissolve clouds (`depth_fade: 0.45`) + `twisted_curve` + `shock_ring_band` + 18 embers + `distort_ring`.
  - **Enemy spawn appear:** `events.spawn` (`apb` ground disc + `thin_ring` + 5 rising embers) and `events.boss_spawn` (`shock_ring_band` + `twisted_curve` + `ico_sphere` + 14 embers + `distort_ring`).
  - **Quality scaling:** `quality.{low,medium,high,ultra}` sets `ember_capacity` (`384 / 640 / 1024 / 1536`) and `distortion` (`false / false / true / true`).

### 5. GPU Capture Tool & Tests
- **`tools/vfx/vfx_v2_shot.gd`**: standalone `--script` GPU capture tool for Claude (`--out DIR`, `--elements`, `--zooms 24,8`, `--quality`, `--dry-run`). Captures before/after (`hit_before`, `hit_after`, `crit`, `area_before`, `area_g1`, `area_g5`, `death_normal`, `death_boss`, `spawn_normal`, `spawn_boss`) at zooms 24 and 8 with `index.json`. Exits 77 (`HOST_GATE`) if run headlessly without `--dry-run`.
- **`tests/test_vfx_engine_v2.gd`**: 285 headless Godot invariant checks covering shaders, mesh kit, texture/ramp kit, `Embers` `INSTANCE_CUSTOM` batch, clock pause, crit vs normal hit, G1→G5 area scaling, normal vs boss death/spawn, and distortion quality gating/cap.
- **`tests/python/test_vfx_kits.py`** (registered in `tests/python/run.sh`): 5 Python unit tests validating glTF 2.0 binary structure & bounds, noise tiling/contrast, mask ranges, all element/rune ramps, SHA-256 receipts, and `vfx_styles_v1.json` v2 schema.

## Measurements (Headless CPU Benchmark — `tools/vfx_bench.gd --cpu-only`)

Command (identical before and after, `--presets low,high,ultra --scenarios wave,attacks30,aoe --frames 180`):

| Scenario | Preset | Before mean (ms) | After mean (ms) | Delta (ms) | Before p95 (ms) | After p95 (ms) | After Sparks | After Embers | Wave Trace SHA-256 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| `wave` | `low` | 7.250 | 6.819 | -0.431 | 9.988 | 8.616 | 33 | 316 | `dcd81b5eb6f6` (MATCH) |
| `wave` | `high` | 6.658 | 6.883 | +0.225 | 8.848 | 8.469 | 117 | 697 | `dcd81b5eb6f6` (MATCH) |
| `wave` | `ultra` | 7.120 | 6.807 | -0.313 | 9.958 | 8.404 | 172 | 936 | `dcd81b5eb6f6` (MATCH) |
| `attacks30` | `low` | 10.305 | 10.242 | -0.063 | 17.255 | 16.629 | 45 | 978 | — |
| `attacks30` | `high` | 9.749 | 10.346 | +0.597 | 16.357 | 16.275 | 721 | 2200 | — |
| `attacks30` | `ultra` | 9.534 | 10.394 | +0.860 | 15.274 | 17.830 | 1046 | 2972 | — |
| `aoe` | `low` | 3.177 | 3.206 | +0.029 | 5.447 | 4.926 | 41 | 109 | — |
| `aoe` | `high` | 3.223 | 3.281 | +0.058 | 5.781 | 5.723 | 91 | 240 | — |
| `aoe` | `ultra` | 3.360 | 3.549 | +0.189 | 6.145 | 6.412 | 123 | 326 | — |

- `wave` simulation trace hash is byte-identical (`dcd81b5eb6f6`) across before/after and across `low`/`high`/`ultra`.
- Embers scale down monotonically with quality (`low` ~45% of `high`, `ultra` ~135% of `high`), and distortion rings are disabled on `low`/`medium`.
- Note: headless `--cpu-only` measures simulation + VFX CPU cost only; real GPU frame time and GL Compatibility shader rendering remain a host GPU verification gate for Claude.

## Verification Totals & Known Host/Work-Copy Gates

### Passed (exact totals)
- **Godot VFX + visual + crit + combat suite (22/22 runnable files green, 5,005/5,005 checks):**
  - `test_vfx_engine_v2.gd`: **285/285**
  - `test_vfx_system.gd`: **79/79** (includes VFX asset loading, recipe scanner, coverage 47/47 abilities, pooling, mechanics invariance `off == low == ultra`)
  - `test_vfx_sizes.gd`: **691/691**
  - `test_vfx_area_composition.gd`: **424/424**
  - `test_vfx_element_flow.gd`: **1158/1158**
  - `test_vfx_pack_usage.gd`: **222/222**
  - `test_vfx_punch_scale.gd`: **14/14**
  - `test_vfx_status_skin.gd`: **22/22**
  - `test_perf_vfx.gd`: **10/10**
  - `test_vfx_round4..13.gd`: **123 + 152 + 200 + 64 + 1090 + 183 + 107 + 71 + 175 + 125 = 2,290/2,290**
  - `test_crit_v3.gd`: **36/36**
  - `test_artifacts_combat.gd`: **79/79**
  - `test_visual_v1.gd`: **95/95**
- **Full `bash tests/run.sh` partial run:** completed 48 files with **0 failures** before hitting the 1200 s lock timeout during `test_enemy_lanes.gd` wave 20 under `nice -n 10` CPU load.
- **GPU capture tool dry-run (`tools/vfx/vfx_v2_shot.gd --dry-run`):** **260/260** shots across all 13 elements × 2 zooms (24 & 8) × 10 effects; 0 zero-emit shots; clean before/after separation (`fire`: `hit_before=5`, `hit_after=10`, `crit=25`, `area_before=4`, `area_g1=5 (distort=false)`, `area_g5=27 (distort=true)`, `death_normal=10`, `death_boss=26 (distort=true)`, `spawn_normal=8`, `spawn_boss=20 (distort=true)`).
- **Python VFX unit tests:**
  - `tests/python/test_vfx_kits.py`: **5/5**
  - `tests/python/test_vfx_sheets.py`: **5/5**
  - `tests/python/test_vfx_status_atlas.py`: **2/2**
- **Static `res://` reference & stale-path check:** 0 missing `res://` references, 0 stale layout paths across `scripts/`, `ui/`, `shaders/`, `tests/`, `tools/`, `data/`.

### Work-Copy / Host Gates (not code failures; reported explicitly)
1. **Work-copy missing `production/` directory:** `python3 tools/verify_layout.py` and `tests/python/test_vfx_capture.py` fail immediately with `FileNotFoundError` on `production/specs/asset_manifest.json` and `production/specs/voxel_scale.json` because `production/` is not present in `work/vfx_engine/repo` (or `repo_base`). Re-run `python3 tools/verify_layout.py` after merging into the main tree.
2. **Work-copy missing `tests/artifacts/visual_v1/baseline/`:** `test_visual_coverage.gd` (257/259) and `test_visual_qa.gd` (114/124) fail only on `FileAccess.file_exists(baseline_path)` ("original VFX source retained for before frame") because that fixture directory is absent in this work copy.
3. **GPU / GL Compatibility visual verification (host gate for Claude):** Headless dummy rendering does not execute GPU fragment shaders (`uber_particle.gdshader`, `uber_particle_apb.gdshader`, `screen_distort_ring.gdshader`, `hint_depth_texture`, `hint_screen_texture`). Claude should run on host GPU:
   ```bash
   gamescope --backend headless -w 1920 -h 1080 -- godot --fixed-fps 60 --path . \
     --resolution 1920x1080 --script res://tools/vfx/vfx_v2_shot.gd -- \
     --out tests/artifacts/vfx_v2_shots
   ```
   and verify visual quality, depth fade, and distortion under GL Compatibility at zooms 24 and 8.

## Reproducibility Note for `vfx_engine.diff`

`vfx_engine.diff` contains unified text diffs for all 10 modified files and all 11 new text files (shaders, scripts, tools, tests, READMEs), plus binary-file entries for the 42 generated `.glb` and `.png` assets. When applying into the main repo, either copy `assets/vfx/mesh_kit/` and `assets/vfx/textures/` from `work/vfx_engine/repo/` or regenerate them identically via:
```bash
python3 tools/vfx/mesh_kit.py
python3 tools/vfx/texture_kit.py
```