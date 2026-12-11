# RuneCraft — Codebase Refactoring Audit & Architecture Report
> Historical audit (2026-11-21): dated snapshot; current architecture/tests in `docs/CODEMAP.md` and `docs/DECISIONS.md`. Kept in place because review tooling cites it (`tools/game_review.py`, `tools/muse_jobs.py`).

Date: 2026-11-21
Scope: Runtime game (`scripts/`, `ui/`), extensibility architecture, test verification, and evidence-based repository cleanup.
Constraint compliance: Zero intentional gameplay, balance, save-format, or visual regressions; all pre-existing user work and unmerged `work/*` task copies preserved.

---

## 1. Executive Metrics (Before vs After)

| Metric | Before | After | Delta |
|---|---:|---:|---:|
| Circular runtime dependency cycles (`scripts/` + `ui/`) | 11 | **0** | **-11 (100% eliminated)** |
| Runtime `.gd` files (`scripts/` + `ui/`) | 124 | 130 | +6 focused leaf/subsystem modules |
| `scripts/combat.gd` lines | 2,456 | 1,643 | **-813 (-33.1%)** |
| `scripts/rune_lib.gd` lines | 1,722 | 1,221 | **-501 (-29.1%)** |
| `ui/rune_ui.gd` lines | 759 | 560 | **-199 (-26.2%)** |
| `ui/tower_details.gd` lines | 549 | 381 | **-168 (-30.6%)** |
| Verified dead functions removed (0 repo callers) | 18 | 0 | **-18** |
| Hardcoded body IDs inside `scripts/bodies.gd` mechanics | 24 | **0** | **-24 (100% data-driven)** |
| Disk space reclaimed (`_base/` + stale `tests/artifacts/`) | — | **5,719.4 MB (~5.6 GB)** | 394 obsolete artifact entries + empty `_base/` |
| Deterministic sandbox baseline (`user_combo.json`) | 57.46 DPS / 35.52 real / 2,987.7 dmg / 60 kills | **57.46 DPS / 35.52 real / 2,987.7 dmg / 60 kills** | **Exact match** |

---

## 2. Dependency Map & Circular Dependency Elimination (11 → 0)

All 130 runtime GDScript files across `scripts/` and `ui/` now form a **strict directed acyclic graph (0 circular SCCs)** verified by Tarjan SCC analysis.

| # | Former Cycle | Resolution |
|---|---|---|
| 1–5 | `ui/skin.gd` ↔ `ui/tex_box.gd` ↔ `ui/rune_ui.gd` ↔ `ui/style_v8.gd` ↔ `ui/stone_decor.gd` | Extracted zero-dependency leaf `ui/ui_primitives.gd` (sigils, octagons, button FX, soft glow, `reduced_motion`). `tex_box.gd` and `style_v8.gd` now depend only on `ui_primitives.gd`; `rune_ui.gd` delegates cleanly. |
| 6–7 | `ui/i18n.gd` ↔ `scripts/artifacts.gd` ↔ `scripts/meta/spec_artifacts.gd` | `ui/i18n.gd` now reads `res://data/artifacts_v1.json` directly via `DataOverride.load_json` with a local `_fmt_param()` helper instead of loading `scripts/artifacts.gd`. |
| 8–9 | `scripts/meta/account.gd` ↔ `scripts/meta/spec_web.gd` ↔ `scripts/meta/grace_tree.gd` ↔ `scripts/unlocks.gd` | `scripts/meta/account.gd` caches oath origins from `res://data/meta/specialization_v1.json` and starting rune families from `res://data/unlocks_v1.json` directly instead of preloading `spec_web.gd` or `unlocks.gd`. |
| 10 | `scripts/world_builder.gd` ↔ `scripts/world/terrain_view.gd` | Extracted pure coordinate/prop-transform leaf `scripts/world/grid_coords.gd`. Both scripts depend on `grid_coords.gd`; `world_builder.gd` preserves its public static API. |
| 11 | `ui/hud_towers.gd` ↔ `ui/merchant_skin.gd` | `ui/merchant_skin.gd` queries `Bodies.def(id)` directly instead of preloading `ui/hud_towers.gd`. |

All four newly extracted combat/rune subsystems (`scripts/rune_describe.gd`, `scripts/combat_fields.gd`, `scripts/combat_propagators.gd`, `scripts/meta/spec_combat.gd`) are implemented as **stateless `static func` modules**, guaranteeing zero `preload` cycles AND zero `RefCounted` memory-reference cycles at shutdown.

---

## 3. Evidence-Based Technical Debt Classification

### `SAFE_TO_REMOVE` (Executed)
- **Dead runtime functions (0 callers across `scripts/`, `ui/`, `tests/`, `tools/`):**
  - `ui/tower_details.gd`: `_bar`, `_ibar`, `_cc_icon_key`, `_cc_name`, `_cc_row`, `_fam_cc`, `_ability_parts`, `_branch_name` (~168 lines of legacy layout/CC helpers).
  - `ui/merchant_skin.gd`: `type_colour`, `offer_box`, `header_box`.
  - `ui/merchant_panel.gd`: `open_panel`, `close_panel`.
  - `ui/hud.gd`: `_shop_entry_page`.
  - `ui/hud_pages.gd`: `_shop_page`.
  - `ui/hud_towers.gd`: `card_line`.
  - `scripts/vfx.gd`: `cell_flash`.
  - `scripts/minis.gd`: `repeats_in_attack`.
  - `scripts/rune_lib.gd`: `grade_unlock_text`, `picked_slot`.
- **Empty legacy directory:** `_base/` (`_base/ui/`, 0 files, 0 references).
- **Accumulated obsolete historical test/probe artifacts in `tests/artifacts/`:** 394 stale historical output directories/files from Nov 2–20 (`balance_p2/`, `tower_body_shot/`, stale `balance_v15/` runs outside `ttk-smoke/`, `graft_v4_raw/`, `balance_bd3/`, `balance_bd_task/`, `lookdev_vn2/`, `craft_target/`, `ui_repair/`, `identity/`, `q1/`, `vfx_showcase/`, `map_overview/`, `vfx_bench/`, `model_sheet/`, `verify_v2_raw/`, `verify_v3_raw/`, `argon_ui/`, `craft_fx/`, `w4/`, `hud_shots/`, `crafting_v3_codex/`, `vn3_ui_shot2/`, `vn3_ui_shot3/`, `penpot_audit/`, `ui-badges/`, `ui-icons/`, `poi_game_shot/`, etc.) — **5,719.4 MB reclaimed**.

### `SAFE_TO_CONSOLIDATE` (Executed)
- Deduplicated `graft.delayed_warning` logic between `_late_graft` and `_meteor_fall` into `SpecCombat.late_graft()`.
- Unified shared UI sigil/octagon/glow/button-FX primitives in `ui/ui_primitives.gd`.
- Unified tile-to-world and prop-transform math in `scripts/world/grid_coords.gd`.

### `REFACTOR_RECOMMENDED` (Executed)
- **Decomposed `scripts/combat.gd` (2,456 → 1,643 lines):**
  - `scripts/combat_fields.gd` (137 lines): ground-field cell placement, merging, expiry, and ticking (operates on `cb.fields` directly).
  - `scripts/meta/spec_combat.gd` (296 lines): F7 Specialization fire/poison/craft/chain/tower combat modifiers (matches existing `spec_towers.gd` / `spec_artifacts.gd` convention).
  - `scripts/combat_propagators.gd` (534 lines): split the 270-line `propagate()` monolith into 13 focused per-family handlers plus runtime extension hook `register_propagator()`.
- **Decomposed `scripts/rune_lib.gd` (1,722 → 1,221 lines):**
  - `scripts/rune_describe.gd` (612 lines): player-facing op/status/transform formatting, graft-tree storytelling, tooltips, and export previews; `rune_lib.gd` stays focused on parsing, validation, vNext pressure math, compilation, and event-phase planning.
- **Removed hardcoded tower body IDs in `scripts/bodies.gd`:**
  - Replaced all 24 hardcoded body IDs (`"hunter"`, `"bell"`, `"ricochet"`, `"prism"`, `"piercer"`, `"executioner"`, `"sentinel"`, `"marker"`, `"current"`, `"disruptor"`, `"trapper"`, `"harvest"`, `"resonance"`) inside mechanic handlers with `t.body_id` / `o.body_id` and `mechanic(id)` dispatch.
  - Updated `scripts/combat.gd` Marker support attribution from `uid == "body.marker"` to `uid.begins_with("body.")`.

### `KEEP_INTENTIONALLY` (Preserved with Justification)
- **All 124 original runtime `.gd` files:** Every file in `scripts/` and `ui/` is actively referenced at runtime (0 dead runtime files).
- **Planned / unimplemented future meta progression data (`data/meta/grace_tree_v1.json`, `data/meta/specialization_v1.json`, `data/meta/meta_registry_v1.json`):** Intentionally preserved and gated via `playable_statuses` / `effect_ready` / development waiver policy; verified by `tests/test_extensibility.gd`.
- **Legacy save & parity compatibility hooks:** `combat.no_spread_gen()` and `camp_threat.threat_of_army()` (Python parity); `unlocks.cap_item()`, `artifacts.reset_catalog()`, `packs.reset_data()` (public API); `game.gd` pre-VN3 save migration keys (`passive_pack_serial`, `armory` overflow).
- **Active test/rendered inputs in `tests/artifacts/`:** `.gdignore`, `visual_v1/` (including `visual_v1/baseline/vfx.gd` read by `tests/fixtures/visual_world.gd`), `balance_v15/ttk-smoke/` (read by `tests/python/test_phase15_metrics.py`), `inventory_grades/`, `rune_icons/`, `craft_fixtures/`, `neon_ui_shots/`, `refactor_audit/`, `xdg-*`, `fixtures/`, and acceptance logs.
- **Preserved `work/*` directories (per `AGENTS.md` and `TODO.md`):**
  - `work/.gdignore`, `work/locks/` (required infrastructure).
  - `work/balance_final/` (explicit user request `"şimdilik silme"`, `TODO.md:813`).
  - `work/vn3_ui_polish/` (unmerged approved UI polish awaiting user review, `TODO.md:1115`).
  - `work/vn3_ui_redesign/` (Penpot kit7 / Argon handoff sources).
  - `work/vn3_damage_audit/`, `work/vn3_mech_research/` (historical research reports + probe scripts preserved; their untouched duplicate `repo_base/` copies represent ~550 MB reclaimable if user chooses to archive/delete them later).
- **Pre-existing root summary:** `TOWER_REDESIGN_SUMMARY.md` (user-session document; preserved).

### `OUT_OF_SCOPE`
- `scripts/game.gd` (2,147 lines) and `scripts/vfx.gd` (1,405 lines): Further splitting `game.gd` scene-root orchestration or `vfx.gd` procedural 3D meshes carries high scene-wiring risk relative to benefit without changing gameplay; both remain well-organized with clear section headers and zero circular dependencies.
- `rules/python/`: Unchanged to preserve 100% compiler and simulation parity with `data/rune_mechanics_v1.json`.
- `production/` visual assets, Penpot sources, and balance numbers: Untouched by design.

---

## 4. Extensibility Architecture (Adding Future Content)

Adding future content no longer requires editing central switch blocks or hardcoded ID tables:

1. **New Runes (`data/rune_mechanics_v1.json` + runtime `rl.register_rune(id, def, locale)`):**
   - `RuneLib.validate_spec()` / `validate_rune_def()` validates schema completeness (element, kind, grades, ops, abilities, carriers, op refs).
   - `game.gd` (`color_id`, `rune_colors`, `element_color`) and `Style.family_tint()` gracefully read optional per-rune data colors or fall back cleanly without touching hardcoded lookup tables.
2. **New Payload & Propagator Op Families:**
   - `Combat.register_payload(family, Callable(cb, e, op, ctx, event_pos))` plugs new payload ops directly into `run_event()` and `apply_payload()` (including propagator carry, shield gating, and graft triggering).
   - `Combat.register_propagator(family, Callable(cb, p, carry, target, pos, ctx, deferred, visited, natives, subs, el, scale))` plugs new propagators into `CombatPropagators.propagate()` with automatic `every_due`, lineage loop protection, and ledger attribution.
3. **New Tower Bodies & Mechanics (`data/tower_bodies_v2.json` + runtime `Bodies.register_body()` / `Bodies.register_mechanic()`):**
   - Any new tower body reusing an existing mechanic (`focus`, `rhythm`, `bounce`, `split`, `pierce`, `echo`, `execute`, `proximity`, `mark`, `slow_tile`, `disrupt`, `aura`, `death_wave`, `traps`) works with **zero GDScript changes**, reading its own `values` table and optional `idle` animation array in `BodyView`.
   - Novel mechanics register hooks (`step`, `attack`, `hit_mult`, `on_hit`, `on_death`) via `Bodies.register_mechanic()`.
4. **Automated Proof (`tests/test_extensibility.gd`):**
   - Exercises all of the above end-to-end (35/35 assertions, wired automatically into `tests/run.sh`) and cleanly restores all runtime registries on exit.
