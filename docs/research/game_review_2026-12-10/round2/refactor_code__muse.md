# RuneCraft — Legacy / Dead-Code Cleanup Plan (runtime: `scripts/`, `ui/`, `shaders/`, `data/`)

Scope note: read-only audit. No tests were executed; every green/red claim about a future run is **UNVERIFIED** until the
implementer runs the listed command. Paths are relative to `game/` unless prefixed `reports/`. Every line reference was
opened (file read or grep hit) in this audit; absence claims name the exact search and directories. `work/` agent copies
are out of scope here (`game/CLAUDE.md:10-12` assigns merge+remove to Claude); `tests/static_world_perf` artifacts and
`production/` assets are out of scope except where a runtime file must move.

Global verification commands (from `game/CLAUDE.md:24-31`): one Godot test file `bash tests/run.sh -- --only <substring>`;
Python reference `python3 tests/python/test_<name>.py` (full: `bash tests/python/run.sh`); world invariants
`godot --headless --path . --script res://tests/world/validate_worlds.gd -- --seeds 300 --w 64 --h 64 --layout 2`
(`--layout 1` for v1); rendered UI/world suites via `bash tests/rendered.sh`. Substrings below match test-file stems
(e.g. `--only terrain_rebuild` → `tests/test_terrain_rebuild.gd`).

## Summary table

| id | category | title | risk | batch |
|---|---|---|---|---|
| LC-01 | delete | `data/prop_meta.json` is unloaded, all-zero data | low | B1 |
| LC-02 | delete | `shaders/vfx/vfx_area_relief.gdshader` has no references | low | B1 |
| LC-03 | dead-code | Combat `v2` field, `gen_limit()`, `no_spread_gen()` (Godot) | low | B1 |
| LC-04 | dead-code | Zero-caller public APIs: `cap_item`, `reset_catalog`, Godot `threat_of_army`, `skin.load_png/button`, `style_v8` dead preloads | low | B1 |
| LC-16 | delete | `ui/stone_decor.gd` + moss test block (runtime decoration removed) | low | B1 |
| LC-15 | dead-code | `Bodies.legacy_body_hit` measurement flag in production combat | low | B1 |
| LC-23 | dedupe | Game grid constants duplicate `grid_coords`/`WorldBuilder` | low | B1 |
| LC-06 | dedupe | Classic wave fallback recomputes gaps already in `wave_gaps()` | low | B2 |
| LC-05 | dedupe | Two ledger-multiplier readers (`events` vs `bazaar`) | low | B2 |
| LC-20 | dedupe | `merchant_pools.rune_quote` re-implements the shop quote (without the v2 shop merge) | medium | B2 |
| LC-13 | simplify | Menu chooses the v3 loading screen from a process static, not the save | medium | B2 |
| LC-22 | dedupe | Body range tooltip (3.5) vs runtime range (4.0); four number formatters | low | B2 |
| LC-24 | merge | `craft_table` hand-builds buttons/status instead of `hud_widgets` (CODE_REVIEW ui9) | low | B2 |
| LC-21 | dedupe | Three artifact-catalog loaders; i18n↔artifacts cycle regressed | medium | B3 |
| LC-08 | simplify | `game.build_range()` + `chosen_class` bot facade uses legacy rolls | medium | B3 |
| LC-19 | delete | Bazaar consumable *creation* data never restocked (migration stays) | low | B3 |
| LC-18 | merge | Bazaar reads two merchant data generations (`merchants_v3` + `merchants_v4`) | medium | B3 |
| LC-14 | move | Terrain legacy rebuild lives in production behind a test flag | medium | B4 |
| LC-25 | move | `rune_lib` preloads `combat` to validate families | medium | B4 |
| LC-07 | delete | Legacy class-tower shape engine in `tower.gd` (validation/migration stay) | medium | B4 |
| LC-09 | move | Extract build/ghost/indicator controller from `game.gd` (CODE_REVIEW core3) | medium | B5 |
| LC-10 | move | Extract wave planning + spawn execution from `game.gd` | medium | B5 |
| LC-11 | move | Extract run-v3 state helpers from `game.gd` into a subsystem | medium | B5 |
| LC-12 | move | Move dev-map setup to `DevSession`, world-audio beds to `AudioDirector` | low | B5 |
| LC-17 | delete | `ui/ritual_audio_v8.gd` sine cues — **conditional, do not do yet** | medium | B6 (gated) |
| LC-26 | rename | Rename `*_v8` UI files — **optional, mechanical only** | medium | B6 (optional) |

Order/dependency summary: B1 items are independent deletions. LC-08 depends on LC-07's caller migration being understood
(do LC-08's `build_range` replacement first; it is independent of deleting the shape engine). LC-09/LC-10/LC-11 each keep
`game.*` delegates for the many existing callers, so they do not block each other, but do them in separate sessions.
LC-14 before any `terrain_view.gd` perf work. LC-25 before any compiler/runtime split work.

---

## Must stay for save compatibility — do not delete (guard list for every batch)

Saves regenerate the map from seed + `campaign.run.modifiers` (`game/CLAUDE.md:53-55`; modifiers are written for new
runs only at `scripts/game.gd:334-362`). Therefore:

- **Layout generations are cumulative and permanent:** `layout_v5 ⊃ layout_v4 ⊃ layout_v3 ⊃ layout_v2`
  (`scripts/world/world_gen.gd:47-50`), the size-growing loop (`scripts/world/world_gen.gd:19-28`), and `roads_rev`
  (`scripts/world/world_gen.gd:58`; validated against the three `Rules` revisions at `scripts/world/campaign.gd:70-72`).
  A flagless save must regenerate v1 forever; the test runner starts on v1 for exactly this reason
  (`game/CLAUDE.md:53-55`, `tests/run_all.gd:78-90`).
- **`v3_map.gen`:** new v3 maps get `"gen": 2` (`scripts/game.gd:1429`); saved maps keep generator 1
  (`scripts/world/strip_gen.gd:712-713`). Never bump the default for loaded runs.
- **Classic 22×14 map:** `MapGen.generate(seed, 22, 14)` (`scripts/game.gd:636`, `scripts/map_gen.gd:45`); v1/v2 saves
  load on it (`scripts/game.gd:327`), the economy probe is defined on it (`scripts/game.gd:318`), and the dev preset
  "lane" uses it (`scripts/dev/dev_session.gd:10`). `map_gen.gd` helpers (`_cell_set`, `_route_masks`, `_inside`,
  `_tile_v2`, `patch_value`, `FOREST`/`FOOTPRINTS`) are also used by the large-world and strip generators — do not
  delete `map_gen.gd` even though the classic map is old.
- **Legacy tower validation + migration (not the live shape engine):** `Towers.is_passive/passive_ok`
  (`scripts/towers.gd:52-62`), legacy branch of `body_ok` (`scripts/towers.gd:112-131`), `Codec.legacy_body`
  (`scripts/save_codec.gd:648-649`), `Codec.passive_refund` (`scripts/save_codec.gd:652-655`), and
  `migrate_bodies_v12` on every load (`scripts/save_system.gd:645`, `:664-693`). Save format accepts versions 1–14
  (`scripts/save_codec.gd:52`, `:61-62`).
- **Merchant generations:** V1/V2 merchants are live for non-v3 runs and restored saves
  (`scripts/merchants.gd:17` `v2` flag; `scripts/game.gd:410` sets it for new runs only, a save restores its own at
  `scripts/merchants.gd:1121`; run-v3 returns early at `scripts/merchants.gd:233-234`). Bazaar legacy migration
  (`LEGACY_TYPES` at `scripts/bazaar_v3.gd:15`, consumable-line refund at `:1204-1206`) stays for old bazaar blobs.
- **Already-saved ledger entries** in `campaign.run["v3"]["ledger"]` are plain save data; LC-05/LC-19 must not change
  their shape.

---

## Items

### LC-01 — Delete `data/prop_meta.json` (unloaded, all-zero)

- **Category/risk:** delete / low. **Deps:** none.
- **Files:** `data/prop_meta.json:1-214` (every entry is `{"cx": 0.0, "cz": 0.0}` — read in full).
  Footprints live in code instead: `scripts/map_gen.gd:25-40` (`FOOTPRINTS`).
- **References:** grep `prop_meta` in `scripts/`, `ui/`, `production/` → no matches. In `tools/` the only hit is a
  hash list, `tools/graft_control.gd:157` (`_hashes()`), which hashes the file but never parses it. No test hits.
- **Change:** delete `data/prop_meta.json`; remove `"res://data/prop_meta.json", ` from the hash list at
  `tools/graft_control.gd:157`. Nothing else references it.
- **Risk:** low. Only risk is an external tool outside the repo reading it — none found by the searches above.
- **Verify:** `bash tests/run.sh -- --only decor` (map/decor generation), `--only world_v4` if present in the runner;
  `python3 tools/code_map.py` is not needed (data file). UNVERIFIED until run.

### LC-02 — Delete `shaders/vfx/vfx_area_relief.gdshader`

- **Category/risk:** delete / low. **Deps:** none.
- **Files:** `shaders/vfx/vfx_area_relief.gdshader:1-55` (whole file read).
- **References:** grep `area_relief` in `scripts/`, `ui/`, `tests/`, `tools/`, `shaders/` → no matches anywhere.
  The live area shaders are preloaded at `scripts/vfx/vfx_kit.gd:38-39` (`AREA_SCULPT`, `AREA_SURFACE`, used at
  `:894`, `:915`) — relief is not among the `UBER_SHADERS` list (`scripts/vfx/vfx_kit.gd:51`) either.
- **Change:** delete the `.gdshader` file and its `.gdshader.uid` sidecar if present next to it.
- **Risk:** low; a shader with no loader cannot be reached. Verify no `.tscn`/`.tres` references it:
  grep `vfx_area_relief` in `assets/` before deleting (search was not run there — do it as step 0).
- **Verify:** `bash tests/run.sh -- --only vfx_system`; import check `bash tools/import_check.sh` (per `game/AGENTS.md`
  acceptance list). UNVERIFIED until run.

### LC-03 — Remove dead Combat v1/v2 selection surface (Godot side)

- **Category/risk:** dead-code / low. **Deps:** none. Python twins stay untouched.
- **Files:** `scripts/combat.gd:54` (`var v2 := true`), `:143` (assignment from `spec.coefficients.model`),
  `:392-393` (`gen_limit()`), `:396-397` (`no_spread_gen()`).
- **References:** grep `\bv2\b` in `scripts/combat.gd` → only `:54`, `:143`, and a comment at `:389`; grep
  `combat\.v2` in `scripts/`, `tests/`, `tools/` → no Godot readers (merchants' unrelated `v2` flag aside).
  grep `gen_limit\(` in `scripts/` → only the definition; in `tests/` one check at `tests/test_mechanics_v2.gd:45`.
  grep `no_spread_gen` in `scripts/`+`tests/`+`tools/` (Godot) → only the definition at `scripts/combat.gd:396`;
  Python keeps its own at `rules/python/sim.py:3472` (grep hit) and is not touched.
- **Change:** delete `var v2` (`:54`) and its assignment (`:143`); delete `gen_limit()` and `no_spread_gen()`
  (`:392-397`, including the comment block `:389-391`); in `tests/test_mechanics_v2.gd:45` replace the check with
  `t.check(cb.UNLIMITED >= 1 << 30, "vNext: no generation cap (lineage guards recursion)")`.
- **Risk:** low. `UNLIMITED` (`scripts/combat.gd:29`) is what both functions returned; no gameplay path calls them.
- **Verify:** `bash tests/run.sh -- --only mechanics_v2`; `bash tests/python/run.sh` (Python `gen_limit` checks at
  `tests/python/test_mechanics_v3.py:216` must stay green — separate engine).

### LC-04 — Delete zero-caller public APIs (one bundle, each verified separately)

- **Category/risk:** dead-code / low. **Deps:** none. Do all deletions in one commit; each line below is independent.
- **Files & references (searches actually run):**
  1. `scripts/unlocks.gd:249-253` `cap_item()` — grep `cap_item` in `scripts/`, `tests/`, `tools/` → definition only.
  2. `scripts/artifacts.gd:34-35` `reset_catalog()` — grep `reset_catalog` in `scripts/`, `tests/`, `tools/` →
     definition only. (Its sibling `catalog()` at `:31-32` **is** used; keep it.)
  3. `scripts/camp_threat.gd:103-107` Godot `threat_of_army(troops, threat_values)` — grep in `scripts/`, `tests/`,
     `tools/` → definition only. The similarly named Python function is a different module with a different
     signature, called at `tests/python/test_enemies_v3.py:415` (`camp_threat.threat_of_army(row["troops"])`,
     one argument) — untouched.
  4. `ui/skin.gd:24-25` `load_png()` — grep `load_png` in `ui/`, `scripts/`, `tests/`, `tools/` → definition only
     (`scripts/runtime_assets.gd:22` is `Image.load_png_from_buffer`, unrelated).
  5. `ui/skin.gd:155-173` `button()` (Penpot btn13 buttons) — grep `\.button\(` in `ui/`, `scripts/`, `tests/` →
     no skin callers; live buttons go through `V8.skin_button` (`ui/style_v8.gd:38-50`, e.g.
     `ui/craft_table.gd:117-118`, `ui/hud_widgets.gd:30`).
  6. `ui/skin.gd:20-21` `res_exists()` — test-only: single caller `tests/test_zz_runtime_assets.gd:34`.
     Replace that check's `UISkin.res_exists(dest)` with `Assets.exists(dest)` (already asserted in the same check)
     or drop the second half, then delete the function.
  7. `ui/style_v8.gd:3,5` preloads `Assets` and `S` — grep `\bS\.|Assets\.` in the file → no matches; the file
     only uses `UI` (`:31-34`), `hudv3_parts`/`Tokens`/`ui_primitives` via local preloads (`:43-50`). Delete both
     const lines. This also removes two false dependency edges (relevant to LC-25's DAG hygiene).
- **Change:** delete items 1–5 and 7 verbatim; for 6, edit the one test line first, then delete.
- **Risk:** low. All are `static func` on RefCounted helpers; no signals, no `.tscn` references (these scripts are
  preload-only — grep the basename in `*.tscn` under `ui/` as step 0).
- **Verify:** `bash tests/run.sh -- --only zz_runtime_assets`, `--only merchant_pools`, `--only artifacts`;
  `bash tests/rendered.sh` UI suite once (skin/button paths). UNVERIFIED until run.

### LC-05 — One ledger-multiplier reader (events + bazaar dedupe)

- **Category/risk:** dedupe / low. **Deps:** none.
- **Files:** `scripts/events.gd:334-345` `ledger_mult(axis)`, `:349-360` `ledger_take(type)`;
  `scripts/bazaar_v3.gd:535-546` `_ledger_mult(axis)` (byte-for-byte same logic over `_ledger()` at `:524-532`).
  Bazaar callers: `_shop_price_mult` (`scripts/bazaar_v3.gd:447-451`), `_merchant_price_mult` (`:454-455`).
  `_ledger()` itself is also an *appender* (`apply_pack_curse` at `:123`) and reader at `:413`, `:595`, `:695`, `:923`
  — keep `_ledger()`; only the multiplier logic duplicates.
- **References:** `ledger_mult`/`ledger_take` have **no production callers** — grep in `scripts/` finds only the
  definitions plus bazaar's duplicate; the tests call them heavily (`tests/test_events_v3.gd:154,159,186,195,229,244-255,292-305,403,442`).
  Bazaar fixtures enable v3 *after* `_ready` (`tests/test_bazaar_v3.gd:13-27`), so `game.events` is null there —
  delegation to `game.events` would break fixtures.
- **Change:** add `static func ledger_mult_in(entries: Array, axis: String) -> float` to `scripts/run_v3.gd`
  next to `active()` (`scripts/run_v3.gd:20-21`) — both callers already preload it
  (`scripts/events.gd:10`, `scripts/bazaar_v3.gd:6`), so no new preload edge is created. Body: verbatim loop from
  `scripts/events.gd:335-345`, reading `params` defensively as bazaar does at `scripts/bazaar_v3.gd:541`.
  `events.ledger_mult()` becomes `return RunV3.ledger_mult_in(ledger(), axis)`; bazaar `_ledger_mult` becomes
  `return RunV3.ledger_mult_in(_ledger(), axis)`. Keep `ledger_take` (tests use it).
- **Risk:** low. Pure function over the same array; fixture behaviour preserved because bazaar still reads its own
  `_ledger()` array.
- **Verify:** `bash tests/run.sh -- --only events_v3`, `--only bazaar_v3`.

### LC-06 — Classic wave fallback: reuse `wave_gaps()` instead of recomputing gaps

- **Category/risk:** dedupe / low. **Deps:** none. (The fallback itself stays — see risk.)
- **Files:** fallback gap computation `scripts/game.gd:1912-1929` duplicates `wave_gaps()` at
  `scripts/game.gd:1767-1778` (same `inner = min(cadence, gap_cap)` rule). Dispatch: roads branch `:1888-1892`,
  template branch `:1893-1894` (`_wave_schedule_v2` at `:1746-1752`), authored fallback `:1895-1933`.
- **References:** the fallback is **test-selected, not dead**: shipped spec enables templates
  (`data/rune_mechanics_v1.json:5374-5375`, both `true`), but `tests/test_phase2_spawn.gd:7` and
  `tests/test_phase2_traits.gd:33` set both flags `false` to exercise the authored `army.sequence`/`formation`
  path, and `tests/fixtures/combo_perf_stream.json:48-49` does the same. Do **not** delete the fallback or the flags
  in this item.
- **Change:** in the fallback, after kinds are built (blocks or sequence), set
  `var gaps := wave_gaps(n, kinds.size())`; drop the local `inner`/`cap` computation (`:1916-1917`) and the per-kind
  gap appends (`:1925`, `:1929`). Preserve the boss gap exactly: currently `gaps.append(cap)` (`:1932`) where
  `cap = army.gap_cap` — after the change append `float(army.get("gap_cap", ARMY_MAX_GAP))` for the boss entry only.
  Note `wave_gaps` already applies `minf(inner, cap)`, identical to the deleted code.
- **Risk:** low. Only the boss trailing gap differs from a naive `wave_gaps` call — handled above.
- **Verify:** `bash tests/run.sh -- --only phase2_spawn`, `--only phase2_traits`, `--only waves`, `--only army_waves`.

### LC-07 — Remove the legacy class-tower shape engine from `tower.gd`

- **Category/risk:** delete / medium. **Deps:** LC-08 first (same files, smaller). **Must stay:** save validation and
  migration in `towers.gd`/`save_codec.gd`/`save_system.gd` (see guard list) — this item deletes only the *live
  delivery engine* for body-less towers.
- **Files:** `scripts/tower.gd:406-410` `configure(cls, quality, rolled)`;
  legacy delivery block `:640-662` (projectile/beam branch when `body_id == ""`);
  `_attack_target` `:684-688`, `_deliver` `:691-706`, `_lay_trap` `:709-721`, `_update_traps` `:724-738`;
  splash injection in `_fire` `:748-749`. Readers of `class_def().shape` that must keep working for body towers
  (they already get `{}` from `class_def()` at `:450-454`): `scripts/vfx.gd:618-619`, `scripts/vfx/vfx_monitor.gd:638`.
  Body towers' own trap system is separate: `scripts/bodies.gd:486,502` — untouched.
  **Keep:** the fall-through at `scripts/tower.gd:631-641` for summon/meteor bodies and the native delivery match at
  `:663-681`; `class_def()`/`rolls` are still read by `range_tiles` (`:293`), `attack_speed` (`:465`), power (`:480`)
  — for body towers these return the `{}` defaults, and after migration every live tower has a body.
- **References (every `configure(` caller found by grep in `game/`):**
  `scripts/save_system.gd:600` (transient restore before migration at `:645`); `scripts/game.gd:3562` (legacy armory
  branch — unreachable after load-migration converts armory items at `scripts/save_system.gd:687-691`, but verify);
  `ui/dev_lab.gd:764` (legacy scenario import); `tools/sandbox.gd:389-394` (class/rarity request);
  `tools/vnext/balance_sims.gd:197`; `tools/vfx_bench.gd:147`; `tests/visual/vfx_showcase.gd:599`;
  `tests/test_towers.gd:86,107,121,134,169`; `tests/test_d3_tooltips.gd:20`; `tests/test_camp_spacing.gd:55`.
  Class→body mapping exists: `data/tower_bodies_v2.json:562` `legacy_class_map`, used the same way at
  `scripts/game.gd:2454` and `scripts/save_codec.gd:648-649`.
- **Change (in order):**
  1. `scripts/save_system.gd:600`: replace `tw.configure(...)` with field assignments
     (`tw.tower_class/rarity/rolls` + `tw.passives` as now, then `tw.refresh_program()`), preserving `:601-603`.
     `migrate_bodies_v12` then converts as today (`:677-679`).
  2. Each test/tool caller above: replace `configure(cls, rarity, rolls)` with
     `configure_body(str(Bodies.data().legacy_class_map.get(cls, "hunter")), grade_from_rarity)` where
     `grade_from_rarity` comes from `Towers.data().rarities[rarity].grade` (the same mapping as
     `Codec.legacy_body`, `scripts/save_codec.gd:649`). For `tools/sandbox.gd:389-402`, delete the
     class/rarity branch **and** the passive-list handling (`:395-402`) — sandbox requests are data-driven;
     reject `class`/`rarity`/`passives` request keys with the existing `_reject_placement` message style.
     For `ui/dev_lab.gd:762-764`, map legacy scenario rows through `legacy_class_map` instead of `configure`.
  3. `scripts/game.gd:3557-3567` (legacy armory branch of `use_tower_body`): after step 1–2, armory legacy items
     cannot exist post-load; replace the fall-through with the v2-only path by deleting the `else` body and letting
     non-v2 items fail `can_use_tower_body` (`:3495-3508` — delete its legacy branch `:3504-3508` too, keeping the
     `is_v2_body` gate at `:3502-3503`). **Guard:** run `test_save`/`test_towers` before this step; if a fixture
     still constructs a legacy armory item, it must go through `save_system.restore` (which migrates) instead.
  4. Delete `configure`, `_attack_target`, `_deliver`, `_lay_trap`, `_update_traps` (tower-local), the legacy block
     `:640-662`, and the splash branch `:748-749` from `_fire` (keep `_fire` itself only if a caller remains —
     grep says its only caller was `_deliver`; delete `_fire` too and confirm `Bodies` never calls it).
     Delete `var traps` (`scripts/tower.gd:80`) and its cleanup (`:1095-1097`) after the above.
  5. Delete `Towers.roll_stats` (`scripts/towers.gd:38-44`) once LC-08 lands (its last runtime caller is
     `game.build_range`, `scripts/game.gd:2350`).
- **Risk:** medium. Visual tests that built neutral towers (`vfx_showcase`, `vfx_bench`) will now render bodies —
  captures may change legitimately. The save transient (step 1) is the delicate part: field order
  (`setup` → fields → `refresh_program`) must match `configure` exactly.
- **Verify:** `bash tests/run.sh -- --only towers`, `--only tower_bodies`, `--only vn3_bodies`, `--only save`,
  `--only d3_tooltips`, `--only camp_spacing`; sandbox smoke per `game/AGENTS.md`:
  `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json`;
  `bash tests/rendered.sh` for the vfx showcase towers.

### LC-08 — `game.build_range()` / `chosen_class`: point the bot facade at bodies

- **Category/risk:** simplify / medium. **Deps:** none for the replacement itself; do before LC-07 step 5.
- **Files:** `scripts/game.gd:2349-2350` `build_range()` (rolls legacy stats via `Towers.roll_stats`),
  `:2353-2361` `body_range()`, `:135` `chosen_class`, `:2454` (`try_build` maps it to a body today),
  `:2424-2429` `buy_base_tower*` compat wrappers.
- **References:** `build_range` callers are bots only: `tools/persona_bot.gd:353`, `tools/profile_bot.gd:671,775`,
  `tools/econ_bot.gd:251`, `tools/craft_target.gd:145`, `tools/craft_value_v2.gd:119` (grep `build_range` in `tools/`).
  `chosen_class` is set by the same bots (`tools/persona_bot.gd:292`, `tools/profile_bot.gd:164,700`,
  `tools/econ_bot.gd:279`) and round-trips in saves (`scripts/save_system.gd:57,545`; validated at
  `scripts/save_codec.gd:77-79`) — **the save field stays**.
- **Change:** replace `build_range` body with
  `return body_range({"tower": str(Bodies.data().legacy_class_map.get(chosen_class, "hunter")), "grade": 1}, c)`
  (v2-item branch of `body_range` at `:2356-2357` returns `tower_range(cell_level(c))`, which is what a placed
  body tower actually uses via `range_tiles`). Keep `chosen_class`, `try_build`, and both `buy_base_tower*`
  wrappers unchanged — they are the documented bot API (`scripts/game.gd:2422-2435`).
- **Risk:** medium-low. Bot placement reach changes from legacy-rolled range to true body range; bot outcomes
  (placement choices) may shift — expected, since the old value described a tower that no longer exists.
- **Verify:** `bash tests/run.sh -- --only towers`, `--only tower_bodies`; one bot smoke:
  `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json`.

### LC-09 — Extract the build/ghost/indicator controller from `game.gd` (CODE_REVIEW core3)

- **Category/risk:** move / medium. **Deps:** none; separate session. Prior art: `CODE_REVIEW_2026-11-01.md:58`
  deferred this exact move.
- **Files (move verbatim to new `scripts/build_controller.gd`, `extends RefCounted`, `func _init(g): game = g`):**
  - vars `scripts/game.gd:168-176` (`range_ov`, `cover_ov`, `drop_ov`, `cell_ov`, `_ghost_ok`, `hovered_tower`,
    `drop_tower`, `drop_ghost`, `drop_ghost_key`) and `:2649-2651` (`_cover_sig/_cover_cells/_cover_circles`);
    **delete `_cover_cells`** here: grep `_cover_cells` in `game.gd` shows declaration `:2650`, clear `:1633`,
    assignment `:2693`, and no read anywhere.
  - `mouse_cell`/`mouse_cell_at` `:2278-2294`, `preview_body_index` `:2298-2305`, `_update_ghost` `:2308-2331`,
    `_ghost_materials` `:2332-2348`, `_update_indicators` `:2654-2734`, `_drop_ghost` `:2737-2767`,
    `tower_at_screen`/`tower_under`/`tower_at_cell` `:2768-2803`.
  - Creation site: overlays+ghost are created in `_build_world` (`scripts/game.gd:646-656`) and freed with
    `_world_nodes` on map rebuild (`:1635-1639`, call `:1629` `_drop_ghost(null)`, cover reset `:1632-1634`).
- **Change:** new `scripts/build_controller.gd` (`extends RefCounted`, `_init(g)` stores `game`):
  move the vars/functions above verbatim, replacing self-references with `game.` (`game.wb`, `game.cam`,
  `game.hud`, `game.towers`, `game.armory`, `game.selected_body`, `game.can_use_tower_body`, `game.body_range`,
  `game._range_edge`, `game.cell_height`, `game.in_map`, `game.range_cells`).
  Add `setup()` that creates the four overlays + ghost exactly as `:646-656` and appends them to
  `game._world_nodes` (critical: rebuild frees that list). In `game.gd`: delete moved bodies; keep one-line
  delegates `mouse_cell_at`, `tower_under`, `tower_at_cell`, `preview_body_index` (used by `ui/world_input.gd:14,31`,
  `scripts/game.gd:2278-2294` callers); change internal call sites `_process` (`:948`,`:961`,`:972`) and
  `rebuild_map` (`:1629-1634`) to `build_ctrl.` calls; instantiate in `_build_world` after `wb.build`.
  Keep in `game.gd`: `can_place` (`:2365-2367`), `try_build` (`:2438-2463`), `place_tower` (`:2488-2503`),
  selection (`:2610-2653`), `world_click` (`:2835-2870`), `_unhandled_input` (`:2891-2918`) — execution stays,
  presentation/picking moves (this is the CODE_REVIEW core3 split as recommended by the earlier architecture report).
- **Risk:** medium. Input priority is the danger: `world_click` gates (intros/structures/menu) must not move.
  Overlay lifetime on map travel is the second danger — the `_world_nodes` append is mandatory or overlays leak
  across maps. `_ghost_ok` material caching (`:2332-2348`) must move with `_update_ghost`.
- **Verify:** `bash tests/run.sh -- --only api`, `--only qol`, `--only tutorial_v1`, `--only ownership`;
  rendered world suite `bash tests/rendered.sh` (right-click scout probe through the real viewport).

### LC-10 — Extract wave planning + spawn execution from `game.gd`

- **Category/risk:** move / medium. **Deps:** LC-06 first (smaller, same functions). Separate session from LC-09.
- **Files:** planning `:1664-2021` (`wave_clear_reward`, `_roads_curse_mult`, `army_rule`, `army_base_count`,
  `_wave_schedule_v2`, `order_wave`, `wave_gaps`, `_mix_rule`, `_fast_kind`, `spread_fast`, `mix_release_plan`,
  `mix_meet_points`, `wave_schedule`, `wave_hp`, `opening_hp`, `hp_curve`) and spawn `:1132-1268`
  (`_waves`, `_stream_released`, `_stream_head`, `_spawn_rank`, `_resolve_directed_wave`,
  `_continue_director_resolve`) plus admission/spawn `:2025-2130` (`special_spawn_room`, `try_spawn`, `_spawn`,
  `spawn_enemy_v3`). Keep in `game.gd`: `pace` (`:2003-2004`, used everywhere), `enemy_map_index` (`:1939-1942`),
  `start_wave` (`:1683-1722`, HUD/audio/tutorial gates), `_sim_step` order (`:979-1066`), `remaining` (`:2007-2014`).
- **References:** planning is called from `_waves`, `start_wave` (`:1699`), HUD (`wave_plan_count`, `wave_plan`
  at `:1725-1726,2018-2021`), Wave Lab (`scripts/dev/wave_lab.gd:41,45,54` calls `game.wave_schedule/wave_hp`),
  and many tests (`g.wave_plan` at `tests/test_phase2_spawn.gd:8`). `_spawn` is called by tests directly
  (`tests/test_phase2_spawn.gd:14,16`). `camps`/`lanes` objects are recreated in `rebuild_map`
  (`scripts/game.gd:1643-1647`) — the new module must read `game.camps`/`game.lanes` per call, never cache them.
- **Change:** new `scripts/wave_runtime.gd` (`extends RefCounted`, `_init(g)`), move functions verbatim with
  `game.` prefixes; `game.gd` keeps one-line delegates for every moved name (planning delegates are pure
  pass-throughs; `_spawn`/`try_spawn` delegates preserve the test/bot API). Internal planning calls
  (`wave_schedule → _wave_schedule_v2/order_wave/wave_gaps`) become `self.` calls inside the module.
  `spawn_enemy_v3` keeps its `game.`-side effects (account bestiary note at `scripts/enemy_camps.gd:342` is
  camps-side, untouched).
- **Risk:** medium. Spawn *order* is gameplay: `_sim_step` calls `_waves` before auras/movers (`:984-985`);
  do not reorder. `mix_release_plan` depends on `wb.curve`/`RoadRoute.is_network` (`:1849-1851`) — read through
  `game.wb` at call time (mainly classic maps; roads maps use the director path at `:1696-1697`).
- **Verify:** `bash tests/run.sh -- --only waves`, `--only army_waves`, `--only enemy_flow`, `--only phase2_spawn`,
  `--only economy_v2` (classic econ probe numbers must match — the Nov-1 review used economy-probe identity as its
  proof, `docs/CODE_REVIEW_2026-11-01.md:31`).

### LC-11 — Extract run-v3 state helpers from `game.gd` into a subsystem

- **Category/risk:** move / medium. **Deps:** none. Separate session from LC-10.
- **Files:** `scripts/game.gd:1415-1430` `v3_map_modifier`, `:1434-1438` `v3_biome`, `:1442-1448` `v3_state`,
  `:1451-1453` `v3_tier`, `:1478-1492` `_v3_maybe_elite`, `:1502-1508` `v3_double_mult`/`_range_edge`,
  `:1510-1528` `can_double_wave`/`start_double_wave`, `:1531-1541` `v3_close_gate`, `:1546-1566` seal trio,
  `:1570-1586` coupon pair, `:1591-1618` `_v3_salvage`. Keep in `game.gd`: `_next_map`/`complete_map`
  (`:1308-1414`, scene travel), `_v3_loading` (`:1457-1473`, HUD/tree child), `rebuild_map` bazaar carry
  (`:1648-1655`).
- **References:** `v3_state()`/`v3_tier()` are read across `scripts/` (grep `v3_state()` — events, bazaar,
  camps, combat paths) always through `game.`. Pure-state helpers only touch `campaign.run["v3"]`
  (created on demand at `:1442-1448`) plus `account` in `v3_map_modifier` (`:1416`) and `RunV3` statics.
  `_v3_salvage` additionally touches towers/inventory/armory/vfx/account (`:1595-1618`) — it moves last, alone.
- **Change:** new `scripts/run_v3_state.gd` (`extends RefCounted`, `_init(g)`), instantiated in `_ready` next to
  `events` creation (`scripts/game.gd:442-446`), stored as `var v3run`. Move the pure helpers first (state/biome/
  tier/seals/coupons/double/gate/elite), keep `game.*` one-line delegates. Then move `_v3_salvage` in a second
  commit within the same item, keeping `func _v3_salvage()` as a delegate (called from `_next_map` `:1344`).
- **Risk:** medium. `v3_state()` mutates on read (creates keys `:1445-1447`) — delegates must preserve that.
  Seal application writes `castle_max` (`:1566`) — delegate must return after the write, not before.
- **Verify:** `bash tests/run.sh -- --only v3_stats`, `--only v3_seals`, `--only run_v3_flow`, `--only bazaar_v3`,
  `--only events_v3`; `bash tests/python/run.sh` (faith-tree Python twin untouched).

### LC-12 — Move dev-map setup to `DevSession`; world-audio beds to `AudioDirector`

- **Category/risk:** move / low. **Deps:** none.
- **Files:** `scripts/game.gd:3586-3605` `_setup_dev_map`, `:3608-3615` `_dev_tick`, `:3618-3629`
  `enter_dev_map`/`exit_dev_map`, `:3632-3633` `_audio_world_period`, `:3634-3677` `_update_audio`.
  `DevSession` already owns park/enter/leave statics (`scripts/dev/dev_session.gd:20-44`, `:48-62`).
  `AudioDirector` already owns `on_screen` (`scripts/audio/audio_director.gd:203`), `bed` (`:399`),
  `music_state` (`:412`).
- **References:** `enter_dev_map`/`exit_dev_map` callers: `ui/hud.gd:1168`, `ui/dev_lab.gd:204`.
  `_setup_dev_map` is called once at `scripts/game.gd:461-462`; `_dev_tick` also at `:952` (per frame on dev map);
  `_update_audio` at `:947`.
- **Change:** add `static func setup_dev_map(game)` + `static func dev_tick(game)` to `dev_session.gd`
  (verbatim bodies; the reveal loop reads `game.world_rt`, lab creation uses
  `load("res://ui/dev_lab.gd").new()` as at `scripts/game.gd:3600`); `game._setup_dev_map/_dev_tick` become
  one-line delegates (tests/bots may call them) or update the two call sites and delete. Add
  `func update_world(game, real_dt)` to `audio_director.gd` (verbatim `_update_audio` body with `game.` prefixes,
  `_world_period` as a director var); replace `scripts/game.gd:947` with `audio.update_world(self, real_dt)`;
  delete `_update_audio` and `_audio_world_period` from `game.gd`. Keep `enter_dev_map`/`exit_dev_map` wrappers
  in `game.gd` (UI calls them) — they already delegate to `DevSession.enter/leave` at `:3623,3629`.
- **Risk:** low. `_dev_tick` runs per frame while `dev_map` (`:951-955`) — delegate overhead is one call.
  Audio bed logic is display-only; the wind bed stays explicitly off (`:3652`).
- **Verify:** `bash tests/run.sh -- --only dev_mode`, `--only audio_director`, `--only telemetry`.

### LC-13 — Menu must choose the v3 loading screen from the save, not a process static

- **Category/risk:** simplify / medium. **Deps:** none. (Behaviour fix riding on the flag cleanup; the flag itself
  stays for new-run creation.)
- **Files:** `ui/meta_menu.gd:1394-1421` `_enter_game` — `use_v3` at `:1396` reads
  `GameScript.new_runs_v3` (process static, `scripts/game.gd:225`: true in real play, false under `--script`).
  The saved-run dict is already loaded at `:1400-1408` via `_saved_run()` (`ui/meta_menu.gd:503-517`) but only
  used for map index/biome. Other static reads at `:198,229,310,339,663,722,950` render *account/new-run*
  surfaces; leave those (they describe the next new run, not a loaded one).
  The in-game side already keys correctly: `_loading_warmup` branches on `RunV3.active(self)`
  (`scripts/game.gd:489-510`) and finishes its own screen (`:591-594`) — so a pre-v3 save opened through the
  v3 screen currently gets a cover nothing finishes.
- **Change:** in `_enter_game`, compute before `:1396`:
  `var saved = _saved_run()` (move the existing call up), then
  `var saved_v3 := false; if GameScript.pending_load != null and saved is Dictionary: saved_v3 = bool(saved.get("campaign",{}).get("run",{}).get("modifiers",{}).get("run_v3", false))`
  and `var use_v3 := (saved_v3 if GameScript.pending_load != null else GameScript.new_runs_v3) and not GameScript.tutorial_requested`.
  Reuse `saved` for the existing map/biome block (`:1400-1408`) instead of loading twice. Touch nothing else.
- **Risk:** medium-low. `_saved_run()` picks the newest playable blob (`:506-517`); `pending_load` is set from the
  menu's chosen path — if they ever disagree, `saved_v3` follows `_saved_run()`, matching the existing map/biome
  behaviour. Execution UNVERIFIED (paths only exist in real launches; script runs skip both screens).
- **Verify:** rendered menu flow `bash tests/rendered.sh`; manual host check: pre-v3 fixture save → Continue →
  classic loading screen finishes. Add/extend a check in `tests/test_playtest_1209_ui.gd` (already preloads
  `ui/v3_transition.gd` at `:12`) asserting `use_v3` logic via the extracted expression if the implementer
  factors it into a small static helper — do not refactor beyond the one function.

### LC-14 — Move the terrain legacy rebuild out of production into the test fixture

- **Category/risk:** move / medium. **Deps:** none; do before any `terrain_view` perf work.
- **Files:** flag `scripts/world/terrain_view.gd:18` (`test_legacy_rebuild`), branches at `:167-168`, `:202`,
  `:659-660`; legacy body `_rebuild_legacy` `:672-826` (next function `_footprint` at `:827`).
  Test: `tests/test_terrain_rebuild.gd:38,40,52,62,64,105,107,113` toggles the flag on two `Terrain` instances.
  Probe: `tools/terrain_reveal_probe.gd:9,18` (`--legacy-terrain`).
- **Change:** create `tests/fixtures/terrain_legacy_rebuild.gd`:
  `extends "res://scripts/world/terrain_view.gd"`, override `_rebuild(k)` with the verbatim legacy body
  (it uses inherited `_vis`, `_cells`, `_chunk_batches`, `_test_uploads`, `test_capture_uploads` — all inherited).
  In `terrain_view.gd`: delete the flag, the two setup branches (always prepare the draw cache), and
  `_rebuild_legacy`; `_rebuild` keeps only the fast path (`:662-668`). In the test: `old` becomes
  `Legacy.new()` (preload the fixture), delete every `test_legacy_rebuild` assignment; in the probe delete the
  `--legacy-terrain` flag handling (probe runs fast-only) and its log field.
- **Risk:** medium. GDScript subclassing a script that preloads siblings (`terrain_view.gd:8-15`) is fine, but the
  fixture must not redeclare any var it inherits. The equality test compares fast vs legacy byte-for-byte
  (`tests/test_terrain_rebuild.gd:44,47`) — it remains the guard; do not weaken it in this move.
- **Verify:** `bash tests/run.sh -- --only terrain_rebuild`, `--only terrain_gpu`.

### LC-15 — Delete `Bodies.legacy_body_hit` (measurement-only flag in production combat)

- **Category/risk:** dead-code / low. **Deps:** none.
- **Files:** `scripts/bodies.gd:26-28` (declaration + "Never set in play"), `:169` (`rune_mult` early return),
  `:234` (step gate), `:384-387` (`_on_land` body-damage branch).
- **References:** only setter is the probe: `tools/vn3/recovered_build_probe.gd:29`
  (`--legacy` CLI). Grep `legacy_body_hit` in `scripts/` → declaration + the three reads above; in `tools/` → probe only.
- **Change:** delete the flag and simplify the three reads (`rune_mult`: drop `or legacy_body_hit`;
  `step`: `if t.rune == null or not t.kind in ["projectile","beam"]: return`; delete `:384-387`).
  In the probe, delete line `:29` (the `--legacy` comparison mode goes away; the probe keeps its default mode).
- **Risk:** low. In play the flag is always false, so behaviour is identical; only the probe's A/B mode is lost.
- **Verify:** `bash tests/run.sh -- --only vn3_bodies`, `--only crit_v3` (sets `Bodies.instant`, a different flag —
  keep `instant` at `scripts/bodies.gd:25`, it is test-used and unrelated).

### LC-16 — Delete `ui/stone_decor.gd` and its moss-layout test block

- **Category/risk:** delete / low. **Deps:** none.
- **Files:** `ui/stone_decor.gd:1-117` (header `:3` admits "Runtime decoration was removed"),
  `ui/panel13_seams.json` (loaded at `ui/stone_decor.gd:24`), test block `tests/test_d3_tooltips.gd:80-96`
  (preload at `:9`).
- **References:** grep `stone_decor|moss_layout` in `scripts/` → no matches; in `tests/` → only
  `test_d3_tooltips.gd` above. `tests/test_v8.gd:206,208` asserts panels have *no* `StoneDecor` node —
  those assertions stay valid and need no file. `ui/skin.gd:145` mentions it in a comment — update the comment
  to drop the reference.
- **Change:** delete `ui/stone_decor.gd` + `ui/panel13_seams.json`; delete `tests/test_d3_tooltips.gd:9` preload
  and the moss loop `:80-96`; fix the `ui/skin.gd:145` comment.
- **Risk:** low. The layout helpers fed a decoration layer that no longer exists; the tests tested dead code.
- **Verify:** `bash tests/run.sh -- --only d3_tooltips`, `--only v8`.

### LC-17 — `ui/ritual_audio_v8.gd`: conditional deletion (do NOT do yet)

- **Category/risk:** delete (gated) / medium. **Deps:** audio assets landing. **Batch B6 gate, not B1.**
- **Files:** `ui/ritual_audio_v8.gd:6-30` (`cue`), `:32-50` (`play`); callers `ui/craft_ritual.gd:52`
  (fallback inside `AudioDirector.emit_at(..., "craft.ritual", ...)`) and `ui/reward_fly.gd:766` (direct play).
- **Gate condition (from `docs/DECISIONS.md:2625`):** sine cues leave when approved counterparts arrive.
  Today the counterpart exists only as a *designed* registry row with no files:
  `data/audio/audio_events_v1.json:560-579` (`"craft.ritual"`, `"status": "designed"`, `"files": []`).
  So the fallback is still the audible path — deleting now silences the craft ritual.
- **Change when the gate opens:** (1) give `craft.ritual` non-empty `files` (or accept silence by design);
  (2) replace `ui/reward_fly.gd:766` with `AudioDirector.emit_at(self, "reward.land", Vector3.INF, {"quality": q})`
  and add a `reward.land` registry row cloned from the `craft.ritual` shape (`data/audio/audio_events_v1.json:560-579`);
  (3) delete `ui/ritual_audio_v8.gd` and the fallback lambda at `ui/craft_ritual.gd:52`;
  (4) update `tests/test_v8.gd:102` (asserts `RitualAudio.cue` returns a stream) to assert the registry event instead.
- **Risk:** medium (audio is host-verified only; headless runs are muted, `scripts/audio/audio_director.gd:69-76`).
- **Verify:** `bash tests/run.sh -- --only audio_director`, `--only v8`; host listening check required — mark UNVERIFIED in the PR if skipped.

### LC-18 — Merge bazaar data generations: one `merchants_v3.json`

- **Category/risk:** merge / medium. **Deps:** LC-19 in the same session is fine (disjoint keys).
- **Files:** loader split in `scripts/bazaar_v3.gd:4-5` (`PATH`, `V4_PATH`), `cfg()` at `:37-41` (v3),
  `config()` at `:612-615` (v4). v3 keys in use: `pack_curses` (`:109-110,161,409`), `prices` (`:185,320,436,443,864`),
  `showcase` (`:1097,1322`). v4 keys in use: `config()` callers at `:189,619,623-626,641,662,682,700,704,843,854-858,886-890,946,968,984,1046,1060,1100,1211,1228`.
  Key collision to resolve by hand: both files have a top-level `merchant` — v3's carries `types`
  (`tests/python/test_faith_tree.py:190` reads `data/merchants_v3.json["merchant"]["types"]`), v4's carries
  `base_count/resident_capacity/buy_once_mult/trader_free_opens` (`data/merchants_v4.json:36-40`).
  Other v4-only top keys: `price_scale_per_map`, `rune_price_decay_keep`, `castle`, `professions`, `gamble`
  (`data/merchants_v4.json:1-40` head; read the whole file before merging).
- **References outside the game:** `tools/balance_calc/model.py:28-29` loads both files (`MERCH3`, `MERCH4`);
  `tests/test_pack_bands.gd:3` comment cites v3 `prices.packs` rarity weights (behaviour unchanged).
- **Change:** merge v4's top-level keys into `data/merchants_v3.json`, deep-merging `merchant` (v3 `types` +
  v4 scalars; on any other colliding leaf, v4 wins — it is the newer spec, `docs/design/MERCHANTS_V4.md`).
  Delete `data/merchants_v4.json`; in `bazaar_v3.gd` delete `V4_PATH`/`_v4` and make `config()` return `cfg()`.
  In `tools/balance_calc/model.py:28-29` point `MERCH4` at the same file (`MERCH4 = MERCH3` after load).
  Keep the filename `merchants_v3.json` to avoid touching the Python test and docs.
- **Risk:** medium. A missed colliding key silently changes prices/professions; the merge must be diffed key-by-key
  against both originals (keep copies in the commit message). No save impact (data is reloaded per run).
- **Verify:** `bash tests/run.sh -- --only bazaar_v3`, `--only pack_bands`, `--only faith_tree_v3`;
  `python3 tests/python/test_faith_tree.py`; `python3 tests/python/test_balance_calc.py` (reads the tool model).

### LC-19 — Bazaar consumable creation data is dead (keep migration + deliverability)

- **Category/risk:** delete / low. **Deps:** none.
- **Files:** `data/merchants_v3.json:142-151` (`prices.consumables.graft_coupon`), `:23` (`line_stock.consumable`),
  `:17` (`catalogue.start_consumables`).
- **References:** product creation in `_restock` (`scripts/bazaar_v3.gd:981-1022`) matches only
  body/rune/pack/gamble/exchange/heal/dismantle — no `consumable` branch (grep `consumable` in the file →
  only `:1204` and `:1272`). Event coupons are delivered by the events ledger and consumed at
  `scripts/game.gd:1570-1586`, not by a bazaar product. **Keep:** `_can_deliver` consumable branch (`:1272-1276`)
  and the legacy-line refund (`:1204-1206`) — old bazaar blobs can still carry consumable lines (save compat).
- **Change:** delete the three data keys above. If LC-18 landed first, delete them from the merged file.
- **Risk:** low. No creation path exists; deleting creation data cannot strand a live product.
- **Verify:** `bash tests/run.sh -- --only bazaar_v3`.

### LC-20 — `merchant_pools.rune_quote` must use the Economy shop (v2 merge included)

- **Category/risk:** dedupe / medium. **Deps:** none.
- **Files:** duplicate formula `scripts/merchant_pools.gd:105-115` (`rune_quote`) vs
  `scripts/economy.gd:70-81` (`rune_grade_cost`) + `:51-59` (`rune_cost`) + `_shop()` merge at `:28-38`.
  The pools version reads `game.spec.economy.shop` directly, skipping the roads-v2 shop merge (`economy.gd:30-37`),
  the structures modifier, artifacts `merchant_price`, and run-v3 `income_scale` — while its own comment claims
  "Exactly the native buy/combine quote" (`merchant_pools.gd:103-104`).
  Callers: `roll_offer` rune price (`merchant_pools.gd:99`, then `price_modifiers` applied at `:100`),
  tests at `tests/test_merchant_pools.gd:23` (asserts quote == real buys+combines on a classic fixture) and
  `tests/test_artifacts_transactions.gd:27-29` (asserts `price_for` applies the C02 discount **once** on top of
  `rune_quote` — so `rune_quote` must remain a *pre-discount* raw quote).
- **Change:** add `Economy.raw_rune_grade_cost(rid, grade)` implementing the current `rune_quote` arithmetic but
  over `_shop()` (merged) instead of `spec.economy.shop`, with combine fees from `game.combine_fee`
  (`scripts/game.gd:3291-3292`) rather than the inline spec term — then check against
  `tests/test_merchant_pools.gd:18-35` (classic fixture: no merges active, must stay byte-identical).
  Replace `merchant_pools.rune_quote` body with `return game.economy.raw_rune_grade_cost(item.rune, int(item.grade))`.
  Do **not** route through `rune_grade_cost` (that would double-apply `merchant_price` and break
  `test_artifacts_transactions.gd:29`).
- **Risk:** medium. On roads maps the raw quote changes when `camps_v2.economy` overrides shop keys
  (`scripts/economy.gd:34` key list) — that is the bug being fixed, but offer prices in affected fixtures may move.
- **Verify:** `bash tests/run.sh -- --only merchant_pools`, `--only artifacts_transactions`, `--only merchant_categories`.

### LC-21 — One artifact catalog loader; restore the i18n↔artifacts decoupling

- **Category/risk:** dedupe / medium. **Deps:** none. (Nov-21 audit claimed this done at
  `docs/REFACTORING_AUDIT.md:33`; it regressed — see re-check table.)
- **Files:** three loaders of `data/artifacts_v1.json`(+v3 rows):
  `scripts/artifacts.gd:22-28` (`data()`, merges `V3Artifacts.catalogue_rows()`),
  `scripts/artifact_effects.gd:26-29` (`data()`, base file only, `DATA_PATH` at `:3`), and the per-call loads in
  `ui/i18n.gd:54` (`load("res://scripts/artifacts.gd").data()`) and `:60` (`load spec_effects` →
  `params_of_effect`). Cycle edge: `scripts/artifacts.gd:8` preloads `ui/i18n.gd`.
  `ArtifactEffects.param` (`scripts/artifact_effects.gd:34-41`) already compensates for base-only data via
  `V3Artifacts.param_override` — after dedupe, v3-only ids resolve from the merged catalog.
- **Change:**
  1. `scripts/artifact_effects.gd`: delete `_data`/`DATA_PATH`; `data()` returns
     `preload("res://scripts/artifacts.gd").data()` (no cycle: `artifacts.gd` does not preload
     `artifact_effects.gd` — verify by grep before landing).
  2. `ui/i18n.gd`: add a static cache `_artifacts` loaded **once** (in `load_lang` or lazily) by parsing
     `res://data/artifacts_v1.json` directly and merging `res://data/artifacts_v3.json` rows whose ids are absent
     from base — same merge as `scripts/artifacts.gd:25-27`. Replace `:54` with the cache. For `grants_effect`
     params, replicate `SpecEffects._reg()` first-wins-by-effect logic locally
     (`scripts/meta/spec_effects.gd:27-41`: nodes with `tree == "specialization"`, first `effect_id` wins,
     `params` duplicated) against `res://data/meta/meta_registry_v1.json` (`:17`), cached statically.
     Keep `_fmt_param` (`ui/i18n.gd:24-26`) as is.
- **Risk:** medium. `t()` for `artifact_*_desc/_short` keys is called from statics without a game — the cache must
  not depend on game state. v3-row merge order matters (base wins on collision, per `artifacts.gd:27`).
- **Verify:** `bash tests/run.sh -- --only artifact_texts`, `--only i18n`, `--only artifacts`, `--only v3_artifacts`, `--only locale`.

### LC-22 — Body range tooltip and number formatters: delegate to the runtime

- **Category/risk:** dedupe + simplify / low (display only). **Deps:** none.
- **Files:** `ui/merchant_skin.gd:45-56` `body_range_tiles` (attacker fallback `3.5 + range_add` at `:56`;
  supporter fallback `3.0` at `:53`); runtime range is `game.tower_range()` =
  `spec.reference.tower_range_tiles` (`scripts/game.gd:822-823`, value `4.0` at `data/rune_mechanics_v1.json:20`),
  used by `Tower.range_tiles` (`scripts/tower.gd:289-298`). No body def has a top-level `range` — the only
  `"range"` in `data/tower_bodies_v2.json` is ricochet's nested mechanic value at `:101` (inside `values`),
  and no top-level `range_add` exists (grep `"range_add"` in the file → none). Supporter truth:
  `SupportData.reach` (`scripts/support/support_data.gd:45-50`, `0.0` when no coverage key).
  Formatters: `ui/i18n.gd:24-26` (`%.3f` trimmed), `ui/merchant_skin.gd:31-36` (`%.2f` trimmed/signed),
  `:38-42` (`%.4f` trimmed), `ui/rune_ui.gd:580-582` (`fmt_dec`, fixed decimals, 29 call sites in `ui/`).
- **Change:**
  1. Attacker branch: return the spec `tower_range_tiles` — load `data/rune_mechanics_v1.json` once via a static
     cache in `merchant_skin.gd` (or pass through `Bodies.data()` if a `reference` key is merged there; grep first)
     — and delete the `d.has("range")` / `3.5` fallback.
  2. Supporter branch: return `preload("res://scripts/support/support_data.gd").reach(id)`; delete the coverage-key
     loop and the `3.0` fallback (a supporter with no reach keys truthfully shows 0; check
     `data/supporter_bodies_v1.json` coverage keys before landing and list any body that changes).
  3. Formatters: add `static func fmt(value, decimals := 3, signed := false)` to `ui/i18n.gd` implementing the
     trimmed style once; make `_fmt_param` delegate (`decimals=3`), `MerchantSkin.number` delegate
     (`decimals=2`, keep its integer fast-path at `:32-34`), `exact_number` delegate (`decimals=4`).
     Leave `RU.fmt_dec` untouched (fixed-decimal callers in HUD labels) but reimplement it as a delegate to a new
     `i18n.fmt_fixed(x, decimals)` so the TR-comma rule lives in one file.
- **Risk:** low. Tooltip numbers change (range +0.5 tiles for attackers) — intended. Formatter outputs must stay
  identical for existing inputs; the integer fast-path in `number()` is load-bearing for DPS-style labels.
- **Verify:** `bash tests/run.sh -- --only d3_tooltips`, `--only descriptions_current`, `--only locale`, `--only v8`.

### LC-23 — Game grid constants: use `WorldBuilder.TILE/LEVEL_H`

- **Category/risk:** dedupe / low. **Deps:** none. (Remainder of CODE_REVIEW core12.)
- **Files:** shared source `scripts/world/grid_coords.gd:6-8` (`TILE=2.0`, `VOX=0.04`, `LEVEL_H=0.96`),
  re-exported by `scripts/world_builder.gd:13-15`. Duplicates/literals in `game.gd`:
  `LEVEL_H` const at `:37` (uses at `:797`, `:2289`), `map.size.x * 2.0` at `:738-739`,
  centre `* 1.0` magic at `:740`, `e.s * 2.0` path-length compare at `:1043`.
- **Change:** delete `scripts/game.gd:37`; replace `LEVEL_H` uses with `WorldBuilder.LEVEL_H`;
  `:738-739` → `map.size.x * WorldBuilder.TILE` (same for y); `:740` centre →
  `Vector3((map.size.x - 1) * WorldBuilder.TILE * 0.5, 0.0, -(map.size.y - 1) * WorldBuilder.TILE * 0.5)`;
  `:1043` → `e.s * WorldBuilder.TILE >= ...`. No other literals in `game.gd` (grep `LEVEL_H|\* 2\.0` after the edit → clean).
- **Risk:** low. Pure constant substitution; values identical by construction (`world_builder.gd:13-15`).
- **Verify:** `bash tests/run.sh -- --only camera`, `--only terrain_gpu`; world invariants with `--layout 1` and `--layout 2`.

### LC-24 — `craft_table` reuses `hud_widgets` builders (CODE_REVIEW ui9)

- **Category/risk:** merge / low. **Deps:** none.
- **Files:** manual button construction `ui/craft_table.gd:116-142` (cancel/legacy-take/return-root) and status
  RichTextLabel setup `:148-158`; shared builders `ui/hud_widgets.gd:26-53` (`btn`), `:65-69` (`title`),
  `:72-73` (`pop`), `:77-79` (`set_text`). `craft_table.gd:10-22` preloads many UI modules but not `hud_widgets`
  (grep `HW\.` in the file → no matches). The other RichText setup,
  `ui/hud_tooltip.gd:68-82` (`_rich_label`), differs (fit_content, token fonts) — do not merge those two.
- **Change:** preload `hud_widgets.gd` as `HW` in `craft_table.gd`. Replace the three button blocks with
  `HW.btn(text, kind, size, "", callback)` — kind `"btn"` maps to stone skin (`hud_widgets.gd:30`), matching today's
  `V8.skin_button(..., "stone")`. Preserve exactly: `cancel_btn`'s extra `V8.skin_screen_button(cancel_btn, "cancel_penpot")`
  (`:118`, sets `penpot_face` meta asserted by tools), `return_root_btn`'s font-size override (`:139`) and `hide()`
  (`:141`), `legacy_take_btn`'s `RU.upper_tr` text (`:131`). Add `HW.rich_status()` in `hud_widgets.gd` copying
  `:148-158` verbatim (bbcode on, scroll off, mouse ignore, `S.font("medium")` 12, `V8.DIM`, `hud.tips.bind_keywords`
  stays at the call site — it needs `hud`), and use it for `status`.
- **Risk:** low. `HW.btn` also attaches button FX (`hud_widgets.gd:52`) — `skin_button` already attaches the same FX
  via `ui_primitives` (`ui/style_v8.gd:50`), so no double-attach: verify `attach_button_fx` guards re-entry before
  landing (grep it in `ui/ui_primitives.gd`); if unguarded, call `HW.btn` and drop the separate `skin_button` calls
  it replaces (that is the point of the merge).
- **Verify:** `bash tests/run.sh -- --only v8` (asserts `cancel_btn` texture at `tests/test_v8.gd:208`),
  `--only craft`, `--only hud_al`; rendered UI suite.

### LC-25 — Break the `rune_lib → combat` preload inversion with a family registry leaf

- **Category/risk:** move / medium. **Deps:** none; do before any compiler/runtime split.
- **Files:** `scripts/rune_lib.gd:16` preloads `combat.gd`; validation at `:114-118` (`_check_families` →
  `Combat.has_family`); family lists at `scripts/combat.gd:21-25`, registries at `:27` (`custom_payloads`),
  `has_family` at `:101-102`, dispatch uses at `:453,455,809`. Python twin sets:
  `rules/python/resolver.py:25-33` (RUNTIME_PAYLOAD/RUNTIME_PROPAGATORS = same 15/20 names as Godot's lists).
  Extensibility contract: `tests/test_extensibility.gd:54-57` (unregistered families reject), `:71-88`
  (register then register_rune must pass), cleanup at `:203-204`.
- **Change:** new `scripts/family_registry.gd` (`extends RefCounted`): `const PAYLOAD`/`const PROPAGATORS`
  copied verbatim from `combat.gd:21-25`; `static var custom_payloads/custom_propagators: Dictionary`;
  `static func has_builtin(f)`, `static func has_custom(f)`, `static func register_payload/unregister_payload`,
  `register_propagator/unregister_propagator` (propagator registration also forwards to
  `CombatPropagators.register_propagator` — that file keeps its own dispatch table, `has_custom` there unchanged).
  In `combat.gd`: delete `:21-27` consts/statics, preload the leaf, replace uses at `:102,453,455,809`;
  `Combat.has_family/register_*/unregister_*` become one-line delegates to the leaf (public API preserved).
  In `rune_lib.gd`: delete the `Combat` preload (`:16`); `_check_families` checks
  `Families.has_builtin(family) or Families.has_custom(family)` (plus the existing `SUMMONS` exemption at `:118`).
- **Risk:** medium. The failure mode is a split registry (combat dispatches a family the compiler rejects, or
  vice versa) — mitigated by the leaf being the *only* writer; `CombatPropagators`' separate table is the one
  deliberate exception and must be written in the same `register_propagator` call.
- **Verify:** `bash tests/run.sh -- --only extensibility`, `--only crafting_v4`, `--only rune_vnext`;
  `bash tests/python/run.sh` (compiler parity unchanged — family sets are identical).

### LC-26 — Rename `*_v8` UI files (optional, mechanical)

- **Category/risk:** rename / medium (churn, not behaviour). **Deps:** none; last, only if the team wants it.
- **Files:** `ui/arena_slot_v8.gd`, `ui/card_v8.gd`, `ui/rune_offer_v8.gd`, `ui/ritual_audio_v8.gd` (unless LC-17
  already deleted it), `ui/style_v8.gd`. These are **live**, not leftovers: 30+ preload sites in `ui/`
  (e.g. `ui/craft_table.gd:12,14`, `ui/hud.gd:24`, `ui/merchant_panel.gd:10,876,1468`, `ui/pack_stage.gd:8,15`)
  plus `tests/test_v8.gd:3,5,102`. `style_v8.gd` is misnamed twice over: its header still says "Penpot texture
  skins" (`ui/style_v8.gd:2`) while `skin_button` delegates to factory parts (`:39-50`).
- **Change (only if approved):** `style_v8.gd → style_hud.gd`, `card_v8.gd → offer_card_face.gd` is taken
  (`ui/offer_card.gd` exists) — use `card_face.gd`; `arena_slot_v8.gd → arena_slot.gd`;
  `rune_offer_v8.gd → rune_offer.gd`; `ritual_audio_v8.gd → ritual_cue.gd`. Update every preload string found by
  grep for the old basenames in `ui/`, `scripts/`, `tests/`, `tools/`; update header comments that say "v8"
  (`ui/style_v8.gd:2`, `ui/craft_table.gd:12` alias `V8` may stay as a local alias — renaming the alias `V8 → HUD`
  touches ~40 files for zero gain; do not).
- **Risk:** medium-low. Pure path renames; Godot `.uid` sidecars move with the files. The only real risk is a
  missed string preload in a tool — grep after the move must return zero hits for each old basename.
- **Verify:** `bash tests/run.sh -- --only v8`; `bash tests/rendered.sh`; `python3 tools/code_map.py` regenerate
  `docs/CODEMAP.md` in the same commit.

---

## Re-check: `docs/REFACTORING_AUDIT.md` (2026-11-21)

| Audit claim | Status now | Evidence |
|---|---|---|
| 11→0 dependency cycles (§2) | **UNVERIFIED / regressed edge** | No Tarjan rerun was done here. The documented i18n fix (`REFACTORING_AUDIT.md:33`, "reads artifacts_v1.json directly") has regressed: `ui/i18n.gd:54` loads `artifacts.gd` per artifact-string call, and `scripts/artifacts.gd:8` preloads `i18n.gd` — a dynamic-load edge a preload-only scan misses. → LC-21. |
| Dead functions removed (§3 list) | **Done, still done** | Grep `cell_flash\|repeats_in_attack\|grade_unlock_text\|picked_slot\|type_colour\|offer_box\|header_box` in `scripts/` → no matches. |
| `graft.delayed_warning` dedupe → `SpecCombat.late_graft` | **Done** | `scripts/meta/spec_combat.gd:221-226`; callers `scripts/combat_propagators.gd:374,397,490`, `scripts/combat_geometry.gd:30,132`. |
| Combat decomposition (2,456→1,643) | **Done but regrew** | `scripts/combat.gd` now ends at `:1910` (halo/event-power functions `:1901-1910`); satellites exist (`combat_fields.gd`, `combat_propagators.gd`, `spec_combat.gd` headers as audited). |
| `rune_lib` decomposition (1,722→1,221) | **Done but regrew** | `docs/CODEMAP.md:109` lists `scripts/rune_lib.gd` (1583); `rune_describe.gd` exists. The `rune_lib→combat` preload was never part of the audit fix → LC-25. |
| Bodies hardcoded IDs → 0 (§3) | **Done** | Grep `"hunter"\|"bell"\|"ricochet"\|"prism"\|"piercer"\|"executioner"` in `scripts/bodies.gd` → no matches; dispatch is via `mechanic(id)` (`scripts/bodies.gd:182-183`). |
| KEEP: `combat.no_spread_gen`, `camp_threat.threat_of_army` (parity) | **Obsolete rationale** | Python keeps its own copies (`rules/python/sim.py:3472`; python `camp_threat` signature differs, see LC-04). Godot copies have zero callers → LC-03/LC-04. |
| KEEP: `unlocks.cap_item`, `artifacts.reset_catalog`, `packs.reset_data` | **Partly obsolete** | `cap_item`/`reset_catalog` still present but callerless → LC-04. `packs.reset_data` no longer exists (`scripts/packs.gd` read in full, 90 lines, no `reset_data`). |
| KEEP: planned meta data files gated | **Still valid** | e.g. `data/meta/meta_registry_v1.json` now loaded by `scripts/meta/spec_effects.gd:17`; grace/spec v3 by `scripts/meta/tree_engine.gd:19`. No deletion proposed. |
| OUT_OF_SCOPE: `game.gd` (2,147) / `vfx.gd` (1,405) split | **Obsolete numbers, valid caution** | `game.gd` now ends at `:3677`; `docs/CODEMAP.md:147` lists `vfx.gd` (2431). The "well-organized, low risk" rationale no longer describes them → LC-09/LC-10/LC-11 (incremental, delegate-preserving). |
| Disk cleanup + sandbox baseline (§1) | **UNVERIFIED** | Historical; outside runtime scope. |

## Re-check: `docs/CODE_REVIEW_2026-11-01.md`

| Item | Status now | Evidence |
|---|---|---|
| core1 world-click single owner | **Done, holds** | `ui/world_input.gd:21-23` forwards to `game.world_click` and accepts the event. |
| core2 demo/econ code → `session_modes.gd` | **Done, holds** (file regrew for other features) | Preload `scripts/game.gd:29`; setup `:463-475`. |
| core4 atomic save | **Done, strengthened** | `scripts/save_system.gd:280` documents encode→check→tmp→read-back→rename; implementation `:299-307`. |
| core7 one build predicate | **Done, holds** | `game.can_place` at `scripts/game.gd:2365-2367`. |
| core10 dmg-log pruning | **Done, holds** | Writer prunes at `scripts/game.gd:2212-2218`; erased on sell `:2825`, cleared `_clear_run` `:3122`. |
| core11 dead `game.describe()` removed | **Done** | Grep `func describe` in `scripts/game.gd` → no matches. |
| ui1 `hud.gd` split 1105→470 | **Done, regrew** | Parts exist (`ui/hud_widgets.gd:2-3` header); `docs/CODEMAP.md:309` lists `ui/hud.gd` (1255). |
| ui2/ui3 revision counters (deferred) | **Done since** | `scripts/rune_store.gd:12-14,30-37`; consumed at `ui/hud_refresh.gd:31-35`. |
| ui9 HUD widgets in `craft_table` (deferred) | **Still valid** | No `hud_widgets` preload in `ui/craft_table.gd:10-22`; manual builds at `:116-158` → LC-24. |
| ui11 shared RichTextLabel setup (deferred) | **Partly valid** | Setups differ materially (`ui/hud_tooltip.gd:68-82` vs `ui/craft_table.gd:148-158`); only the craft_table one is extracted in LC-24. |
| core3 build/indicator controller (deferred) | **Still valid** | `_update_indicators`/`_update_ghost`/`world_click` still in `game.gd` (`:2654`, `:2308`, `:2835`) → LC-09. |
| core12 one grid module (deferred) | **Partly done** | `scripts/world/grid_coords.gd:6-8` shared by `world_builder.gd:13-15`, but `game.gd` keeps its own `LEVEL_H` (`:37`) + literals (`:738-740`, `:1043`) → LC-23. |
| world2/4/5/8 chunk reuse (deferred) | **Superseded** | `scripts/world/terrain_draw_cache.gd:2-3` static runs; fast rebuild at `scripts/world/terrain_view.gd:668`. Legacy path removal → LC-14. |
| Rejected findings (combat 8/9/10/11/13, world 1/6) | **No action** | Not re-litigated; rationale in the Nov-1 doc still stands on its own terms. |

## Recommended batches (one implementer session each)

- **B1 — zero-risk deletions:** LC-01, LC-02, LC-03, LC-04, LC-16, LC-15, LC-23.
  Verify: `--only mechanics_v2`, `--only terrain_gpu`, `--only zz_runtime_assets`, `--only d3_tooltips`, `--only v8`, full `bash tests/python/run.sh`.
- **B2 — small dedupes + menu flag:** LC-06, LC-05, LC-20, LC-13, LC-22, LC-24.
  Verify per item above + `bash tests/rendered.sh` once for LC-13/LC-24.
- **B3 — data/loader merges:** LC-21, LC-08, LC-19, LC-18.
  Verify: `--only artifact_texts`, `--only bazaar_v3`, `--only merchant_pools`; Python faith-tree/balance-calc tests for LC-18.
- **B4 — legacy engine + test-only production paths:** LC-14, LC-25, LC-07 (LC-07 is the big one — alone if the session fills).
  Verify: `--only terrain_rebuild`, `--only extensibility`, `--only towers`, `--only save`; sandbox smoke.
- **B5 — `game.gd` extractions (one per session, in this order):** LC-12 (smallest), LC-11, LC-09, LC-10.
  Each keeps `game.*` delegates; run the full suite (`bash tests/run.sh`) after each, not just the listed subsets.
- **B6 — gated/optional:** LC-17 only when `craft.ritual` (or a `reward.land` successor) ships real files;
  LC-26 only with explicit team approval (pure churn).

After B5, regenerate the code map (`python3 tools/code_map.py`) and re-run the Nov-21 cycle check before quoting
any "0 cycles" number — LC-21/LC-25 remove the two known back-edges, but the claim needs the Tarjan pass re-run.

REPORT COMPLETE