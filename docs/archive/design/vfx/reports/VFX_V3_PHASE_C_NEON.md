> ARCHIVED 2026-12-11: moved from `docs/design/vfx/reports/VFX_V3_PHASE_C_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# VFX v3 Phase C (Neon) — merged by Claude, 4 Dec 2026

Neon's agy quota ran out (~5 days) while its final test run was going; it left no PHASE_C.md. Claude merged the work
copy as it stood (code, shaders, style data, tests, tools; no generated artifacts).

- `scripts/vfx/uber_mesh_batch.gd` (new): pooled GPU MultiMesh ring buffer per (mesh, material) for the kit's uber mesh
  layers; all per-instance parameters packed into the 32-bit transform columns (no INSTANCE_CUSTOM — Intel/Mesa safe);
  live instances cost no per-frame CPU (the shader evaluates growth / fade / motion from the kit clock).
- `scripts/vfx/vfx_kit.gd`: batched uber materials (shared, parameters per instance), recipe cache, active-batch
  list; PerfS sections `kit_mats / kit_anims / kit_packfx / kit_uber_emit`. `scripts/vfx.gd`: PerfS sections per stage.
- `shaders/vfx/uber_particle_body.gdshaderinc`: `particle_mode 2` (batched instance decode).
- `data/vfx_styles_v1.json`: Phase B review fixes (crit hits keep the white core and tint spikes/ring with the family
  ramp; sizes/ramps per family).
- Bench (Neon, tools/vfx_bench.gd, vfx CPU ms p50 / p95, before → after): wave 0.70/1.21 → 0.47/0.88 · attacks30
  5.10/12.6 → 4.15/9.40 · statuses 3.39/4.09 → 4.19/6.26 (worse — open) · aoe 0.54/2.06 → 0.76/2.79.
- Not measured: the combo scene worst frames (target ≤ 33 ms) — the user measures at night.
- Tests on merge: `bash tests/run.sh -- --only vfx` 6198/6198.
