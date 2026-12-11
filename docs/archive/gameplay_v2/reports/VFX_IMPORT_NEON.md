> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/VFX_IMPORT_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX-IMPORT (Phase 1) — Changes & Audit Report

Date: 2026-12-03  
Plan: `docs/design/vfx/GATEKEEPER_BLEND_PLAN.md` (Phase 1 only; no runtime game files touched, no Godot runs).

## Summary of Created Files

- `production/vfx_sources/gatekeeper/textures/<group>/` — **78 textures** (**8.627 MB**, 9,046,266 bytes) across 11 groups
- `production/vfx_sources/gatekeeper/meshes/` — **20 Wavefront `.obj` meshes** (**0.452 MB**, 474,408 bytes)
- `production/vfx_sources/gatekeeper/sheets/` — **12 PNG review sheets** (**3.025 MB**): 11 texture group contact sheets + 1 mesh wireframe/UV0 sheet
- `production/vfx_sources/gatekeeper/RECEIPTS.json` — full provenance, SHA-256 checksums, sizes, pixel/geometry metrics, and skip records
- `production/vfx_sources/gatekeeper/README.md` — origin, permission, licence boundary, and folder guide
- `tools/vfx/unity_mesh_to_obj.py` — Unity YAML Mesh `.asset` → Wavefront OBJ converter (supports `m_VertexData` channels/streams, `VertexAttributeFormat` 0..11, 16/32-bit `m_IndexBuffer`, multi-submesh topologies, UV0, normals, right-handed Y-up conversion)
- `tests/python/test_unity_mesh_to_obj.py` — 5 unit/invariant tests covering synthetic single/multi-stream/multi-submesh/compressed inputs, all 20 converted Gatekeeper `.obj` meshes vs `RECEIPTS.json`, and licence-boundary filename enforcement

---

## 1. Textures Copied (78 files, 8.627 MB)

| Group | Source folder (`Assets/...`) | Files | Size (MB) | Notes |
|---|---|---:|---:|---|
| `Dots` | `Pictures/Sprites/Particles/Dots` | 2 | 0.242 | `512x512` RGBA |
| `Embers` | `Pictures/Sprites/Particles/Embers` | 1 | 0.093 | `BetterEmbers07.png` (`256x1024` 4-frame strip) |
| `FlamesMV` | `Pictures/Sprites/Particles/FlamesMV` | 2 | 1.468 | `Flame12_Mask.png` (`1024x2048`), `Flame12_Vel.png` (`512x1024`) |
| `Flares` | `Pictures/Sprites/Particles/Flares` | 1 | 0.437 | `Flare04.png` (`2048x2048`) |
| `HPNoises` | `Pictures/Sprites/Particles/HPNoises` | 1 | 0.086 | `HPNoiseStrings03.png` (`256x256`) |
| `Masks` | `Pictures/Sprites/Particles/Masks` | 3 | 0.344 | `512x512` RGBA |
| `MatCaps` | `Resources/vfxtextures/matcaps` | 7 | 2.902 | `1024x1024` RGBA |
| `Noises` | `Pictures/Sprites/Particles/Noises` | 11 | 2.985 | `512x512` / `1024x1024` RGBA (3 Asset Store files skipped) |
| `Ramps` | `Addressables/Shared Textures/Environment/Ramps` | 21 | 0.026 | `256x64` / `512x64` RGBA |
| `RampsGenerated` | `Addressables/Shared Textures/Environment/RampsGenerated` | 5 | 0.005 | `256x64` RGBA |
| `RampsVFX` | `Resources/vfxtextures/ramps` | 24 | 0.039 | `256x64` RGB |
| **Total** | | **78** | **8.627** | All `.meta` files skipped; SHA-256 verified against source |

---

## 2. What Was Skipped & Why (Licence Boundary & Duplicates)

### Skipped Textures (3 files inside `Pictures/Sprites/Particles/Noises/`)

1. **`TCP2_NoTileNoise.png`** — Excluded (**JMO Assets / Toony Colors Pro 2**). Matches `_AssetStore/JMO Assets/Toony Colors Pro/` (`TCP2_` prefix, `128x128`, also present as `Texture2D/TCP2_NoTileNoise.png`).
2. **`MMCellNoise.png`** — Excluded (**More Mountains / Feel**). Matches `_AssetStore/Feel/MMTools/Tools/MMVFX/` (`MM*` naming family alongside `MMBrush1/2/4`, `MMVoronoiNoise`, `MMFlowNoise`, `MMLogo16x16`).
3. **`MMSimplexNoise.png`** — Excluded (**More Mountains / Feel**). Same `MM*` family as above.
4. All `.meta` sidecar files were skipped as instructed.

### Skipped Meshes

1. **`Cone.asset` (`Cone_0.asset`, `Cone_1.asset`)** — Excluded (**Asset Store: VFX_Klaus / Kyeoms**). Audit via `vfx_data/vfxmap.json` proved 100% of usages pair exclusively with `Mat_fx_Shoot&Hit_set_add` / `Mat_fx_Shoot&Hit_set_apb` (`Shader Graphs/Fx_Shoot&Hit_Particle_*`). Also serialized with `m_MeshCompression: 2` / `m_IsReadable: 0` (unlike all Gravity Lagoon meshes which have `m_MeshCompression: 0` / `m_IsReadable: 1`).
2. **`Cylinder001.asset` (`Cylinder001_0..6.asset`)** — Excluded (**Asset Store: VFX_Klaus / Kyeoms**). Audit via `vfxmap.json` proved VFX variants pair exclusively with `Mat_fx_elements_set_*`, `Mat_fx_HCFX_set_apb`, and `Mat_fx_Shoot&Hit_set_*` (`Shader Graphs/Fx_dissolve_particle_apb`, `HCFX_Particle_apb`, `Fx_Shoot&Hit_Particle_*`). `Cylinder001_3.asset` is a Purgatory level column prop (`WOS_columns.prefab`), not a VFX muzzle mesh. All have `m_MeshCompression: 2`.
3. **`VFXOptiCircle_04`** — Does not exist in `Assets/Mesh/`.
4. **`cfxr *` meshes** — Excluded (Cartoon FX Remaster / JMO Assets licence boundary).
5. **`SM_VFX_*` meshes** — Excluded (not in guide §5; Unreal/Vefects naming convention).
6. **AssetRipper `*_0.asset` duplicates** — Excluded (`VFXMesh_07v2_0`, `VFXRing_01_0`, `VFXOptiCircle_02_0`, `VFXSphereICO_02_0`, `VFXMesh_04_0`, `VFXMesh_05_0`, `VFXCurveCenter02_0`, `VFXMesh_Meteor_01v2_0` are 100% byte-identical SHA-256 duplicates of the base `.asset` files).

---

## 3. Mesh Conversion Results (20 Meshes, 463.3 KB)

All 20 converted meshes were verified against `vfxmap.json` to be exclusively Gravity Lagoon (`Gravity Lagoon/*` shaders, `m_MeshCompression: 0`). Converted with `tools/vfx/unity_mesh_to_obj.py` using right-handed Y-up conversion (`--flip-x` default: X negated on positions/normals, triangle winding reversed). Every mesh has **100% outward-consistent normals (0 inverted, 0 degenerate)** and UV0 within `[0, 1]`.

| Mesh | Vertices | Triangles | SubMeshes | UV0 U Range | UV0 V Range | BBox (W×H×D) | OBJ Size |
|---|---:|---:|---:|---|---|---|---:|
| `VFXMesh_07v2` | 66 | 64 | 1 | `[0.000, 1.000]` | `[0.004, 1.000]` | `2.51 × 0.00 × 2.51` | 7.4 KB |
| `VFXRing_01` | 198 | 320 | 1 | `[0.000, 1.000]` | `[0.001, 1.000]` | `3.39 × 0.85 × 3.39` | 26.7 KB |
| `VFXCircle_03` | 170 | 128 | 1 | `[0.000, 1.000]` | `[0.002, 1.000]` | `2.00 × 0.00 × 2.00` | 17.8 KB |
| `VFXOptiCircle_01` | 32 | 32 | 1 | `[0.004, 0.996]` | `[0.004, 0.996]` | `1.99 × 0.00 × 1.99` | 3.7 KB |
| `VFXOptiCircle_02` | 32 | 32 | 1 | `[0.002, 0.998]` | `[0.002, 0.998]` | `2.00 × 0.00 × 2.00` | 3.7 KB |
| `VFXOptiCircle_03` | 32 | 32 | 1 | `[0.004, 0.996]` | `[0.004, 0.996]` | `1.99 × 0.00 × 1.99` | 3.7 KB |
| `VFXOptiCircle_03v4` | 32 | 32 | 1 | `[0.008, 0.992]` | `[0.008, 0.992]` | `1.99 × 0.00 × 1.99` | 3.7 KB |
| `VFXOptiCircle_05` | 17 | 16 | 1 | `[0.007, 0.993]` | `[0.007, 0.993]` | `1.99 × 0.00 × 1.99` | 2.0 KB |
| `VFXOptiCircle_06` | 17 | 16 | 1 | `[0.090, 0.910]` | `[0.090, 0.910]` | `1.99 × 0.00 × 1.99` | 2.0 KB |
| `VFXSphereICO_02` | 766 | 1280 | 1 | `[0.000, 1.000]` | `[0.000, 1.000]` | `2.00 × 2.00 × 2.00` | 108.3 KB |
| `VFXSphere_04add3` | 231 | 384 | 1 | `[0.000, 1.000]` | `[-0.000, 1.000]` | `2.31 × 0.50 × 2.31` | 31.7 KB |
| `VFXMesh_04` | 32 | 16 | 1 | `[0.000, 0.999]` | `[0.002, 1.000]` | `2.23 × 1.00 × 2.23` | 3.2 KB |
| `VFXMesh_05` | 128 | 64 | 1 | `[0.000, 1.000]` | `[0.004, 1.000]` | `4.27 × 1.01 × 4.27` | 12.4 KB |
| `VFXMesh_06` | 102 | 96 | 1 | `[0.000, 1.000]` | `[0.004, 1.000]` | `4.27 × 1.00 × 4.27` | 11.1 KB |
| `VFXCurveSpecial_01` | 297 | 512 | 1 | `[0.000, 1.000]` | `[0.000, 1.000]` | `1.34 × 1.44 × 1.34` | 41.5 KB |
| `VFXCurveSpecial_02` | 231 | 384 | 1 | `[0.000, 1.000]` | `[0.000, 1.000]` | `0.81 × 0.36 × 0.81` | 31.5 KB |
| `VFXCurveCenter02` | 104 | 144 | 1 | `[0.000, 1.000]` | `[0.000, 1.000]` | `3.15 × 7.42 × 3.15` | 12.8 KB |
| `FakeTrail_02` | 4 | 2 | 1 | `[0.000, 1.000]` | `[0.000, 1.000]` | `0.94 × 1.73 × 0.00` | 0.6 KB |
| `VFXMesh_Meteor_01v2` | 864 | 480 | 1 | `[0.000, 1.000]` | `[0.000, 1.000]` | `2.15 × 2.13 × 4.19` | 87.8 KB |
| `Echo_Pulse_Mesh` | 363 | 640 | 1 | `[0.000, 1.000]` | `[-0.000, 1.000]` | `4.38 × 0.36 × 4.38` | 51.8 KB |

---

## 4. Review Sheets Generated (`production/vfx_sources/gatekeeper/sheets/`)

- `textures_Dots.png`, `textures_Embers.png`, `textures_FlamesMV.png`, `textures_Flares.png`, `textures_HPNoises.png`, `textures_Masks.png`, `textures_MatCaps.png`, `textures_Noises.png`, `textures_Ramps.png`, `textures_RampsGenerated.png`, `textures_RampsVFX.png`
- `meshes_wireframe_uv.png` (4×5 grid showing 3D isometric wireframe + `[0, 1]` UV0 wireframe per mesh)

---

## 5. Verification

- `PYTHONDONTWRITEBYTECODE=1 python3 tests/python/test_unity_mesh_to_obj.py` → **5/5 tests OK**.
- Visually inspected `meshes_wireframe_uv.png`, `textures_Noises.png`, `textures_Ramps.png`, `textures_FlamesMV.png`, `textures_MatCaps.png`, and `textures_Embers.png` (caught and fixed header width clipping on 1-column sheets).

---

## 6. Notes / Open Points for Claude

1. **Source parent folder renamed mid-run:** At 02:35 local time the external folder `~/Downloads/Gatekeeper.Oyunindir vip/` was renamed to `~/Downloads/Gatekeeper./`. `RECEIPTS.json` records clean export-relative paths (`Gatekeeper_Export/ExportedProject/Assets/...`) so receipts are independent of the local `~/Downloads` folder name.
2. **Three ramp folders kept separate:** `Addressables/Shared Textures/Environment/Ramps` (`Ramps/`) and `Resources/vfxtextures/ramps` (`RampsVFX/`) share 6 filenames (`Ramp06.png`, `Ramp13.png`, `Ramp17.png`, `Ramp19.png`, `Ramp21.png`, `RampMask02.png`) with **different contents/SHA-256 hashes** (also RGBA vs RGB). Keeping them in `Ramps`, `RampsGenerated`, and `RampsVFX` prevents collisions and preserves original filenames.
3. **`HPNoiseStrings03.png` exists in two groups with different resolutions:** `HPNoises/HPNoiseStrings03.png` is `256x256` (90 KB) while `Noises/HPNoiseStrings03.png` is `512x512` (300 KB). Both are kept in their respective groups.
4. **`VFX_REHBERI.md` file counts included `.meta` files:** Guide §1 lists `Noises (28)`, `Ramps (42)`, `RampsGenerated (10)` — those are directory entry counts including `.meta` sidecars (actual image counts are 14, 21, and 5 respectively; 11 allowed noises after skipping the 3 Asset Store noises).
5. **`VFXOptiCircle_03v4.asset` included:** While `VFXOptiCircle_04` does not exist, `VFXOptiCircle_03v4.asset` does exist, is Gravity Lagoon's own (`Redao_Field`), and has distinct geometry/UV inner ring radius from `VFXOptiCircle_03`, so it was converted alongside `01/02/03/05/06`.
6. **Muzzle cone & cylinder for Phase 2:** Because `Cone` and `Cylinder001` were proven to belong to Asset Store package `VFX_Klaus`, Phase 2 should author fresh procedural/Blender cone and open-cylinder meshes for muzzle flashes.
7. **Two ramp files have identical pixel content in source:** `RampsGenerated/GeneratedRamp_8284.png` == `RampsGenerated/GeneratedRamp_Ascension.png`, and `Ramps/RampMask02.png` == `Ramps/RampMask03.png`. Both original filenames were preserved intact in Phase 1.