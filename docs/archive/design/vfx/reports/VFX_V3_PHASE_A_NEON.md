> ARCHIVED 2026-12-11: moved from `docs/design/vfx/reports/VFX_V3_PHASE_A_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX v3 — Phase A Report (Fire + Asset Import + Shaders)

**Status:** `REVIEW_FIRE` (awaiting Claude GPU review before the remaining 13 rune families).  
**Visual sheets:**
- Direct v2 vs v3 side-by-side comparison + Zoom-8 close-up of all 5 Fire abilities: `work/vfx_v3/sheets/fire_v3_vs_v2.png`
- Full 5-ability × G1/G5 × Normal/Crit × Zoom 24 & 8 matrix: `work/vfx_v3/sheets/fire_abilities_v3.png`
- Raw GPU captures (GL Compatibility, 1920×1080, gamescope headless):
  - `repo/tests/artifacts/vfx_v3/fire/` (exact v2 comparison cases at zooms 24 and 8)
  - `repo/tests/artifacts/vfx_v3_abilities/abilities/` (all 5 Fire abilities, 96 frames)

---

## 1. Gatekeeper Asset Import & GLB Conversion

Converted and imported exclusively from Gravity Lagoon's original assets in `production/vfx_sources/gatekeeper/` (zero Unity Asset Store files) via `tools/vfx/import_gatekeeper_assets.py`:

- **Destination:** `assets/vfx/gatekeeper/`
  - `meshes/`: **20 GLB meshes** converted from `production/vfx_sources/gatekeeper/meshes/*.obj` (exact aspect ratio preserved, glTF top-left V orientation fixed, uniformly normalized to horizontal unit radius `<= 1.0`):
    `Echo_Pulse_Mesh`, `FakeTrail_02`, `VFXCircle_03`, `VFXCurveCenter02`, `VFXCurveSpecial_01`, `VFXCurveSpecial_02`, `VFXMesh_04`, `VFXMesh_05`, `VFXMesh_06`, `VFXMesh_07v2`, `VFXMesh_Meteor_01v2`, `VFXOptiCircle_01..03/03v4/05/06`, `VFXRing_01`, `VFXSphereICO_02`, `VFXSphere_04add3`.
  - `textures/`: **71 original PNG textures** across 10 groups (`FlamesMV`, `Embers`, `Flares`, `Dots`, `Noises`, `HPNoises`, `Masks`, `Ramps`, `RampsVFX`, `RampsGenerated`).
  - **Provenance receipts:** `assets/vfx/gatekeeper/RECEIPTS.json` and `assets/vfx/gatekeeper/RECEIPTS.tsv` (one line per asset: `source`, `dest`, `sha256`, `"Gatekeeper — friend's permission via the user, 2026-12-03"`).
- **Shared Embers GPU MultiMesh Batch (`kit.embers`):** upgraded to Gatekeeper's `gk:Embers/BetterEmbers07` (1×4 vertical flipbook with per-particle random frame) + `gk:Noises/NoiseCell01_inverted_nomip` dissolve noise.

---

## 2. Shader Variants (`shaders/vfx/`)

Extended `shaders/vfx/uber_particle_body.gdshaderinc` (GL Compatibility & Forward+ safe, simulation-clock `vfx_time`, ≤ 4 instance uniforms) and added six compiled shader variants:

| Shader file | Defines | Gatekeeper counterpart & features |
| --- | --- | --- |
| `uber_particle.gdshader` / `_apb` / `_depth` / `_apb_depth` | base, `UBER_APB`, `UBER_DEPTH` | `GL_DissolveParticleSimple`, `Advanced`, `Depth`: main mask × scrolling dissolve noise, 1D ramp, HDR / warm `apb` contrast backing, **vertex offset noise** (`offset_noise`, `vertex_offset_power` along `NORMAL`, e.g. `NoiseICO2_02` on `VFXSphereICO_02`), **secondary mask** (`secondary_mask`), **noise UV distortion** (`uv_distort_strength`), **Fresnel rim mask** (`rim_mask_exp`, `rim_mask_strength`), **Y-axis upright billboard** (`billboard_mode = 3`), `loop_life`. |
| `uber_particle_mv.gdshader` / `_mv_apb` / `_mv_depth` / `_mv_apb_depth` | `UBER_MV` (+ `APB`/`DEPTH`) | `GL_DissolveParticleMV`: 8×8 motion-vector flipbook (`Flame12_Mask` + `Flame12_Vel`) with explicit sRGB→linear decode of RG velocity maps (`BG ~189/255 → 0.50 linear zero velocity`) for silky-smooth, zero-drift interpolated flames + dissolve + 1D ramp + depth fade. |
| `uber_particle_fb.gdshader` / `_fb_apb` | `UBER_FB` (+ `APB`) | `GL_DissolveParticleFlipBook`: per-particle / per-step hashed random atlas frame selection (`flipbook_random_frame`) + secondary mask + UV distortion + dissolve + 1D ramp (ready for Electric lightning & spark atlases in Phase B). |
| `screen_distort_ring.gdshader` | existing | Screen-space shockwave refraction (`EchoDistort`), quality-gated (`high`/`ultra` only, max 4 concurrent). |

---

## 3. Runtime & Read-Only Ability Wiring

- `scripts/vfx/vfx_styles.gd`: added `"gk:"` path resolvers for Gatekeeper meshes/textures/ramps, `abilities` table helpers (`ability`, `ability_layers`, `has_ability`), and ability-aware `crit_layers(el, ability_id)`.
- `scripts/vfx/vfx_kit.gd`: preloaded all 6 new shader variants, wired all new shader uniforms (`mv_velocity`, `offset_noise`, `secondary_mask`, `uv_distort`, `rim_exp/power`, `billboard: "upright"`), and upgraded `_uber_mesh_layer` with multi-copy volumetric placement (`n`, `ring_r`, `scatter`, `strip_len`), parabolic 3D droplet trajectories (`arc_r`, `arc_h`), 3D `tilt_deg`, vertical height interpolation (`height → end_height`), `scale_grade`, and `max_grade` (strictly honoring `CONTACT_LIMIT` and true area radius `R`).
- `scripts/vfx.gd`: added `ability_fx(ability_id, at, el, grade, is_crit, o)` (display-only, missing ability falls back to template; passes `overlay: true` for area crits so crit overlays are never merged away) and optional read-only `ability`/`grade` parameters on `damage_number`, `area`, `tick`, `hit`.
- `scripts/combat.gd`, `scripts/combat_propagators.gd`, `scripts/combat_statuses.gd`: forward read-only `op.abilities[0]` and `op.grade` to `game.vfx` (zero gameplay or RNG changes).
- `tools/vfx/vfx_v2_shot.gd`: added `--abilities` capture mode (G1/G5, normal/crit, zooms 24 & 8, 3 time ticks) and fixed stage road anchor to sit cleanly on the open road outside the castle gate archway.

---

## 4. The Five 3D Fire Abilities (`data/vfx_styles_v1.json`)

All five abilities follow Gatekeeper's warm-volcanic `apb` (`#C83B0E` / `#A62B0A` on `Ramp14` — rich burnt vermilion contrast, never black ink) paired under vibrant tangerine-gold additive fire (`#FF7E22` / `#FFB845` on `Ramp14`, avoiding green-grass yellow washout) and `dissolve_exp: 1.7–1.85` so 3D volume holds crisp through impact peak before dissolving.

| Ability | Gatekeeper Reference Prefab(s) | Layer Stack (Meshes · Textures · Shader Variant) | G1 vs G5 Visual Mass & Crit |
| --- | --- | --- | --- |
| **`fire_hit`** (`mode: target`) | G1: `(Elite) VFX - Searing_Fireball_Hit`<br>G5: `Vice_Fireball_Explosion_PS`<br>Crit: 3D `Hybrid_Bullet_Hit_Critical_PS` | **G1 (6 layers):** `gk:VFXMesh_06` (`UBER_APB_DEPTH`, `VertMask_13Clamp`, `NoiseCell01_inverted_nomip`) · `gk:VFXSphereICO_02` (`UBER_APB` + `UBER` paired boiling fireball with `NoiseICO2_01` dissolve + `NoiseICO2_02` vertex offset `0.24` + Fresnel rim) · `gk:VFXMesh_05` upward blast bowl (`UBER_DEPTH`, `VertMask_05Clamp`, `HPNoiseArt02`, UV distort) · `quad` upright MV flame plume (`UBER_MV_DEPTH`, `Flame12_Mask` + `Flame12_Vel` 8×8) · `uber_embers` (`n: 8`, `BetterEmbers07`).<br>**G5 Evo3 (+6 layers):** outer billowing `gk:VFXSphereICO_02` (`UBER_APB_DEPTH`, vertex offset `0.28`) · `gk:VFXMesh_07v2` shockwave ring (`RampMask08`, `NoiseCell02`) · tall spinning `gk:VFXRing_01` collar (`UBER_DEPTH`, `VertMask_13Clamp`, `HPNoiseStrings03`) · 3× upright MV flames (`UBER_MV_DEPTH`) · heavy golden `uber_embers` (`n: 14`) · `distort_ring` (`high`/`ultra`). | **G5/G1 recipe mass ≥ 2.4×**.<br>**Crit (5 layers, 100% 3D):** `VFXMesh_06` `apb` base · incandescent white-gold displaced `VFXSphereICO_02` (`ramp: crit`) · **5× tilted 3D `VFXCurveCenter02` fiery spikes** (`tilt_deg: 48°`) · crisp `VFXRing_01` collar (`ramp: crit`) · 16 high-HDR stretched embers. Zero 2D star/cross cards. |
| **`burn`** (`mode: target`) | `FG_torches & Capmfires` flame system | **G1 (3 layers):** 2× upright `apb` MV clinging flames (`UBER_MV_APB_DEPTH`, `Flame12_Mask/Vel`) · 2× upright additive MV licking flames (`UBER_MV_DEPTH`, `Flame12_Mask/Vel`, rising `0.58 u/s`) · rising `uber_embers` drip (`n: 7`).<br>**G5 Evo3 (+5 layers):** paired `apb` + additive `gk:VFXCurveSpecial_02` swirling 3D flame vortex funnel (`UBER_APB_DEPTH` + `UBER_DEPTH`, `VertMask_05Clamp`, `HPNoiseArt02`) · 4× spiraling `gk:VFXCurveCenter02` flame tongues (`NoiseCell02`) · 3× taller upright MV crown flames (`UBER_MV`) · dense upward ember column (`n: 14`). | **G5/G1 recipe mass ≥ 3.1×**.<br>Tall vertical clinging torch silhouette, visually distinct from `fire_hit`'s spherical explosion. |
| **`fire_trail`** (`mode: world`) | `FirePuddle (PS)` + `VFX - Enemy_FirePuddle` | **G1 (5 layers):** 3× road-aligned `gk:VFXOptiCircle_06` scorch strip (`UBER_APB`, `strip_len: 1.55`) · 2× `gk:VFXOptiCircle_05` molten glow bed (`UBER_DEPTH`, `NoiseCell01simple`) · `gk:VFXMesh_05` flared fire-puddle bowl (`UBER_DEPTH`, `VertMask_05Clamp`, `HPNoiseArt02`) · 3× road-strip upright MV flames (`UBER_MV_DEPTH`, `Flame12_Mask/Vel`) · rising `uber_embers` (`n: 8`).<br>**G5 Evo3 (+4 layers):** 4× wider `apb` MV flame strip (`strip_len: 2.4`, `UBER_MV_APB`) · 2× twin `gk:VFXMesh_05` fire bowls (`strip_len: 1.9`, `UBER_DEPTH`) · 6× roaring MV flame corridor (`strip_len: 2.6`, `UBER_MV_DEPTH`) · ember curtain (`n: 18`). | **G5/G1 recipe mass ≥ 2.9×**.<br>Elongated blazing corridor aligned to the road direction. |
| **`ember_splash`** (`mode: world`) | `Caldeon_FireballProjectile` droplets + `VFX - Caldeon_Projectile_Hit` | **G1 (6 layers):** `gk:VFXMesh_06` `apb` launch pop · 3× tilted `gk:VFXMesh_04` splash shells (`tilt_deg: 35°`) · **6× parabolic arcing 3D molten droplets** (paired `apb` + additive `gk:VFXSphereICO_02` with `NoiseICO2_01/02` vertex offset, `arc_r: 1.48`, `arc_h: 0.95`) · 4× delayed landing upright MV flame puffs (`delay: 0.15s`, `ring_r: 1.28`) · arcing ballistic `uber_embers` (`n: 12`, `gravity: -4.2`).<br>**G5 Evo3 (+4 layers):** **6× outer comet droplets** (`gk:VFXMesh_Meteor_01v2`, `arc_r: 2.05`, `arc_h: 1.35` → 12 total 3D droplets!) · 6× landing `gk:VFXOptiCircle_05` `apb` scorch pops · 6× landing `gk:VFXMesh_05` mini 3D blast bowls (`delay: 0.17s`, `ring_r: 1.75`) · heavy cluster embers (`n: 20`). | **G5/G1 recipe mass ≥ 2.4×**.<br>**Crit:** blazing white-gold `VFXSphereICO_02` launch core + 6 white-gold arcing crit droplets + 5 tilted 3D `VFXCurveCenter02` spikes + 16 embers. |
| **`heat_wave`** (`mode: area`, true `R = 2.0`) | G1: `Echo_Pulse (PS)`<br>G5: `Echo_Pulse_Evo3 (PS)` | **G1 (4 layers):** `gk:VFXMesh_07v2` warm-scorch `apb` backing ring (`RampMask08`, `NoiseCell01_inverted_nomip`) · `gk:Echo_Pulse_Mesh` 3D volumetric torus wave (`UBER_DEPTH`, `VertMask_13Clamp`, `NoiseCell02`, UV distort) · `gk:VFXMesh_07v2` hot radial shock band (`RampMask06`, `HPNoiseStrings03`) · ground-skimming radial `uber_embers` (`n: 10`).<br>**G5 Evo3 (+7 layers):** paired `apb` + additive tall `gk:VFXRing_01` 3D fire-wall collar (`UBER_APB_DEPTH` + `UBER_DEPTH`, `HPNoiseArt02`, UV distort) · inner boiling `gk:VFXSphere_04add3` torus (`NoiseICO2_01/02` vertex offset `0.18`) · delayed second `gk:VFXMesh_07v2` shockwave (`delay: 0.08s`, `RampMask11`) · 6× upright MV rim flames (`ring_r: 0.72`, `UBER_MV_DEPTH`) · outward ember surge (`n: 20`) · **`distort_ring` heat shimmer** (`strength: 0.032`, `high`/`ultra`). | **G5/G1 recipe mass ≥ 2.5×**.<br>Strictly stays `<= R` (2.0 world units, zero overshoot).<br>**Crit:** white-gold `Echo_Pulse_Mesh` pulse + `VFXSphereICO_02` core + 5 tilted 3D `VFXCurveCenter02` spikes + 16 embers. |

---

## 5. Verification Results

- **`bash tests/run.sh -- --only vfx`** (under shared Godot lock): **20 / 20 test files PASS — 5,327 / 5,327 assertions PASS**, 0 failures, 0 script errors:
  - Includes new `tests/test_vfx_v3_fire.gd` (**125/125**): Gatekeeper 20 GLBs & 71 textures + receipts (0 Asset Store), all 6 new shader variants (`UBER_MV*`, `UBER_FB*`, vertex offset, secondary mask, Fresnel rim), all 5 Fire abilities distinctness, G5 ≥ 2× G1 visual mass, zoom-24 size floors & true-radius bounds, crit 3D core & layers, missing-ability fallback, and zero global RNG consumption.
  - Existing `test_vfx_engine_v2.gd` (**292/292**), `test_vfx_sizes.gd` (**691/691**), `test_vfx_system.gd` (**79/79**), `test_vfx_pack_usage.gd` (**222/222**), and all Round 4–13 VFX suites green.
- **GPU Capture (GL Compatibility, Mesa Intel RPL-S, gamescope headless 1920×1080):**
  - 0 shader compile errors across all 10 uber shader variants.
  - Visually inspected both comparison sheets (`work/vfx_v3/sheets/fire_v3_vs_v2.png`, `work/vfx_v3/sheets/fire_abilities_v3.png`) and individual Zoom-8 raw renders.
- **Artifacts delivered in `work/vfx_v3/`:**
  - `PHASE_A.md` (this report)
  - `sheets/fire_v3_vs_v2.png` & `sheets/fire_abilities_v3.png`
  - `vfx_v3.diff` (unified text diff vs `repo_base`, excluding `.godot`, `tests/artifacts`, `__pycache__`, and binary Gatekeeper assets)
  - `vfx_v3_assets.tar.gz` (`assets/vfx/gatekeeper/` textures, GLBs, and receipts)
  - `STATUS` = `REVIEW_FIRE`
