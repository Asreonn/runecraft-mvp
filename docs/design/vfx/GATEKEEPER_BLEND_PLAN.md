# VFX blend with Gatekeeper assets (Claude plan, 2026-12-03)
> **SUPERSEDED — 13 Aralık 2026: VFX V4** (`docs/design/vfx/VFX_V4.md`, Astra). Bu belgedeki sprite/flipbook, paket (Binbun, Vefects, Gatekeeper), `vfx_styles_v1`, packfx ve uber parçacık hattı oyundan kaldırıldı; yalnız tarih için duruyor.

> **SUPERSEDED IN PART:** Executed via `VFX_V3_3D.md` (phases 1–3 below are the plan that was carried out; see the VFX phase reports). The C2 per-ability pass was rejected as 2D-in-3D; Fire was approved (DECISIONS, Gatekeeper rebuild section). Keep as the licence/asset-boundary record.

User (2026-12-03): a friend allowed us to use the VFX of his game Gatekeeper (`~/Downloads/Gatekeeper.Oyunindir vip/
Gatekeeper_Export`, AssetRipper export, guide `VFX_REHBERI.md`): take shaders, VFX, animations, sprites, concepts;
blend them with ours; develop, polish, raise quality; assets may be used directly, code combined and improved.

## Licence boundary (Claude)
- Use: the friend's own work — textures under `Assets/Pictures/Sprites/Particles/` (Noises, HPNoises, Masks, FlamesMV,
  Embers, Flares, Dots), ramps (`Addressables/Shared Textures/Environment/Ramps`, `RampsGenerated`,
  `Resources/vfxtextures/{ramps,matcaps}`), own VFX meshes (`Assets/Mesh/VFX*`, `FakeTrail_02`, `Echo_Pulse_Mesh`),
  and the design of his `GL_*` shaders (parameter names only; AssetRipper exported no shader code).
- Do not ship: anything from purchased Asset Store packages (`Assets/_AssetStore/`, Cartoon FX `cfxr *`, Epic Toon FX,
  Vefects, VFX_Klaus/Kyeoms, SineVFX, KriptoFX, Nokdef, GAPH, Feel) — their licences cover only the buyer, and our repo
  is public. Their techniques (screen distortion ring, force-field hit wave) are re-implemented from scratch.
- Every imported file gets a provenance receipt (source path, sha256, "Gatekeeper — friend's permission via the user,
  2026-12-03") in `docs/asset_factory/LICENSE_MANIFEST.md` style.

## Phase 1 — import (Neon, no game changes)
Copy the allowed textures into `production/vfx_sources/gatekeeper/` (+ receipts, contact sheets), and write a converter
`tools/vfx/unity_mesh_to_obj.py` for Unity YAML mesh `.asset` files → OBJ/GLB for the listed VFX meshes.

## Phase 2 — engine (Claude design → Codex)
One spatial "uber" particle shader in `shaders/vfx/` with Gatekeeper's parameter language (main mask × dissolve noise,
lifetime → `INSTANCE_CUSTOM`, 1D ramp colour, HDR power, additive + alpha-blend "apb" variants, optional flipbook /
motion-vector flipbook, depth fade), mesh-particle kit (shock ring, ICO sphere, cone, ground circles, curve), and an
ember layer standard — all inside the existing pooled batches of `scripts/vfx/` and `data/vfx_styles_v1.json`
(VFX stays display-only; per-element styles keep our palette; ramps replace flat colours).

## Phase 3 — effects (Claude design, measured at game zoom 24/8)
Upgrade per element: hit (normal vs crit: more layers + white core), projectile (flight + sub-emitter impact + landing
telegraph for area runes), explosion/nova (shock ring + screen distortion ring, levelled by grade: G1 few layers → G5
full stack), status auras, death (cheap 2-layer finish for normals, dissolve cloud for champions), enemy spawn /
camp appear, tower placement, rarity reward pickups (LVL1–5 = grade/rarity). Toon style, packs as backbone, size
floors not caps (existing VFX rules), budget per frame unchanged or better.
