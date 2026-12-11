# RuneCraft — Polish Batch 4 (dead runtime code), re-verified implementation plan

## Summary table

| Order | ID | Verdict today | Change (short) | Risk | Primary test after |
|---:|---|---|---|---|---|
| 1 | B4-01 / LC-01 | Still true, line unchanged | Delete `data/prop_meta.json`; drop hash entry in `tools/graft_control.gd` | Low | `--only decor`, `verify_layout.py`, `code_map.py` |
| 2 | B4-02 / LC-02 | Still true, no `.uid` in text copy | Delete `shaders/vfx/vfx_area_relief.gdshader` | Low | `--only vfx_system`, layout, code_map |
| 3 | B4-03 / LC-04 | Still true | Delete 5 zero-caller APIs + `res_exists` (test first) + 2 dead preloads in `style_v8.gd` | Low | `--only zz_runtime_assets`, `--only merchant_pools`, `--only artifacts` |
| 4 | B4-04 / N1 (missed) | New find, same pattern as LC-04 | Delete `Events.reset_data`, `BazaarV3.reset_cfg` | Low | `--only events_v3`, `--only bazaar_v3` |
| 5 | B4-05 / LC-16 | Still true | Delete `ui/stone_decor.gd` + `panel13_seams.json` + moss test block | Low | `--only d3_tooltips`, `--only v8` |
| 6 | B4-06 / LC-15 | Still true, lines +2 | Remove `Bodies.legacy_body_hit` + 3 reads; keep `Bodies.damage()`/`instant` | Low | `--only vn3_bodies`, `--only crit_v3` |
| 7 | B4-07 / LC-03 | **Stale/wrong as written** — `cb.v2` is live-read | Make `CombatPropagators.sub()` unconditionally defer; then delete `v2`/`gen_limit`/`no_spread_gen` (Godot only) | Low | `--only mechanics_v2`, `--only review_fixes`, python suite |
| 8 | B4-08 / LC-23 | Still true + 1 missed caller | `game.gd` constants → `WorldBuilder.TILE/LEVEL_H`; fix `probe.gd` `game.LEVEL_H` | Low | `--only camera`, `--only terrain_gpu` |
| 9 | B4-09 / N2 (missed) | New find | Delete `PlanarShadowNode.set_ground()` | Low | `--only vfx_system`, layout |
| 10 | B4-10 / N3 (missed) | New find | Delete `MaterialKeep.count()` | Low | `--only world_v4`, layout |
| 11 | B4-11 / N4 (missed) | New find | Delete `SupportData.describe()` | Low | `--only support_system` |
| 12 | B4-12 / N5 (missed) | New find, trivial | Delete `Visibility.VISIBLE` const (keep reserved-layer comment) | Low | `--only world_v4`, `--only save` |
| 13 | B4-13 / N6 (missed) | New find | Delete test-only `portal_close` chain | Low | `--only enemy_fx`, `--only vfx_system` |
| 14 | B4-14 / N7a (missed) | New find | Delete `MerchantSkin.section`, `hudv3_parts.lintel`, `hud_widgets.chip` | Low | `--only v8`, layout |
| 15 | B4-15 / N7b (missed) | New find | Delete `rune_ui.skin_speed_button`, `wrap_lines`, `oct_points` wrapper | Low | `--only v8`, `--only d3_tooltips` |
| 16 | B4-16 / N8 (missed) | New find, test-only | Delete `Tokens.px`, `Style.family_tint` + their sole test lines | Low | `--only f2d_tokens`, `--only extensibility` |
| 17 | B4-17 / N9 (missed) | New find, always-off branch | Delete unreachable scale-pop branch in `ui_motion.pop()` (keep compat consts) | Low | `--only ui_motion`, `--only v8` |
| 18 | B4-18 / LC-07A | **Plan partly wrong** (traps/_fire/sandbox) | Migrate `configure()` callers; delete shape dispatch; **keep** neutral single-shot `_fire`, `traps`, `class_def()` | Medium | `--only towers`, `--only save`, sandbox smoke (below) |
| 19 | B4-19 / LC-07B | Gated — **NEEDS-CLAUDE** | Delete `_fire/_bolt` + neutral delivery only after UT06/UT10 decision (port to Bodies or retire nodes) | Medium-High | `--only delivery_scheduler`, `--only meta_targeting` (rewritten) |
| 20 | B4-20 / LC-17 | Gate still closed — **NEEDS-CLAUDE, do not delete now** | No change until approved audio replaces sine cues | Medium (UX/audio) | `--only audio_director`, `--only v8` when gate opens |
| 21 | B4-21 / LC-26 | DROP stands | Do not rename `*_v8` files | None | `--only v8` (sanity only, no change) |
| 22 | B4-22 / N10 (missed) | Test-only files, documented — **NEEDS-CLAUDE** | `ResponsiveRoot`/`AutoFitGridContainer`: wire in or delete with tests+doc | Low-Medium | `--only f2d_responsive_root`, `--only f2d_auto_fit_grid` if kept |

Everyday commands from the game root (`game/`): `bash tests/run.sh -- --only <name>`, `bash tests/python/run.sh`,
`python3 tools/verify_layout.py`, `python3 tools/code_map.py`. Long Godot runs go through the shared lock
(`game/CLAUDE.md:20-22`): `flock work/locks/godot.lock timeout 1200 nice -n 10 …`.

Read-only re-verification of `inputs/REFACTOR_PLAN.md` Batch 4 (`inputs/REFACTOR_PLAN.md:113-126`) against the
current text copy in `./game`, with background from `inputs/refactor_code__muse.md`. The game was not modified.
All tests below are commands for the implementer; **none were run in this audit** (no Godot/python execution in
this read-only pass — every “green” claim is therefore UNVERIFIED until the implementer runs the listed command).

Rules used here: `game/AGENTS.md:3-6` (DECISIONS wins), `game/CLAUDE.md:53-55` (saves regenerate the map from
seed + `campaign.run.modifiers`; generator changes must be opt-in flags), `game/docs/DECISIONS.md:5-7`
(authoritative over older documents).

Method / search scope: every “unused / dead” claim below names the exact grep pattern and directories searched.
Searches were scoped to `game/scripts`, `game/ui`, `game/tests`, `game/tools`, `game/data`, `game/shaders`,
`game/rules`, `game/production` as stated per item. `game/.agent-cache/` (stale generated indexes) and
`game/docs/CODEMAP.md` (generated by `python3 tools/code_map.py`, `game/tools/code_map.py:16-28`) were excluded
from dead-code searches except where the generated entry itself is the reference to regenerate. Two merged
bug-fix patches after the plan (`tests/test_effect_fixes.gd:2-3`, `tests/test_review_fixes.gd:15-26`) and the
deletion of 78 old work copies (`inventory/work_copies_now.txt:1-31` is the current 31-entry state; no B4 item
references a deleted work copy — the one tool caller, `tools/vn3/recovered_build_probe.gd`, still exists in the
game tree) moved some line numbers and added one live reader the plan missed (`cb.v2`, see B4-07).

Global guard list (never delete in this batch — save compatibility): layout generations and `roads_rev`,
`v3_map.gen` 1/2, classic `map_gen.gd`, `Towers.is_passive/passive_ok` and legacy `body_ok`
(`scripts/towers.gd:52-62`, `scripts/towers.gd:112-131`), `Codec.legacy_body` / `Codec.passive_refund`
(`scripts/save_codec.gd:651-658`), `migrate_bodies_v12` (`scripts/save_system.gd:667-696`), merchants V1/V2 and
bazaar legacy migration (`scripts/bazaar_v3.gd:15` `LEGACY_TYPES`). Map/seed generation is untouched by this
batch; no item changes a save blob shape except B4-18/19 notes, which explicitly preserve it.

---

## B4-01 / LC-01 — Delete `data/prop_meta.json`

- **Re-verification:** Still true. File exists, 214 lines, every entry `{"cx": 0.0, "cz": 0.0}` —
  `data/prop_meta.json:1-214` (read in full). Line number in the plan (`tools/graft_control.gd:157`) is unchanged.
- **Search run:** pattern `prop_meta` in `game/scripts` → no matches; `game/ui` → no matches; `game/tests` → no
  matches; `game/tools` → 1 match (`tools/graft_control.gd:157`, hash list only); `game/data` → no matches
  (outside the file itself); `game/production` → no matches; `game/rules` → no matches. Whole-tree search also
  hits only generated `docs/CODEMAP.md:1023` and `.agent-cache` (excluded).
- **Exact change:**
  1. Delete `data/prop_meta.json`.
  2. In `tools/graft_control.gd:157`, remove the exact substring `"res://data/prop_meta.json", ` from the
     `_hashes()` path list (line read at `tools/graft_control.gd:155-159`). Do not touch any other entry.
  3. Regenerate `docs/CODEMAP.md` (removes the `data/prop_meta.json` entry at `docs/CODEMAP.md:1023`).
- **References to update:** only the hash entry above + CODEMAP regen. No loader, no test.
- **Save compatibility:** none. The file is never loaded; saves do not embed it.
- **Risk:** Low. Only risk is an external tool outside this tree reading it — none found by the searches above.
- **Test after:** `bash tests/run.sh -- --only decor` ; `bash tests/run.sh -- --only world_v4` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py` (then `git diff docs/CODEMAP.md` shows only the
  prop_meta line removed).

## B4-02 / LC-02 — Delete `shaders/vfx/vfx_area_relief.gdshader`

- **Re-verification:** Still true. File exists, 55 lines — `shaders/vfx/vfx_area_relief.gdshader:1-55` (read in
  full). Live area shaders are the different files preloaded at `scripts/vfx/vfx_kit.gd:38-39`
  (`AREA_SCULPT`, `AREA_SURFACE`); relief is not in `UBER_SHADERS` (`scripts/vfx/vfx_kit.gd:51`) either.
  Glob `game/shaders/vfx/vfx_area_relief*` → only the `.gdshader` (no `.uid` sidecar in this text copy).
- **Search run:** pattern `area_relief` in `game/scripts` → no matches; `game/ui` → no matches; `game/tests` →
  no matches; `game/tools` → no matches; `game/shaders` → no matches. Pattern `vfx_area_relief` in
  `inventory/assets_files.txt` → no matches (no scene/asset reference in the inventory). Whole-tree search hits
  only generated `docs/CODEMAP.md:448` and `.agent-cache` (excluded).
- **Exact change:**
  1. Step 0 on the real tree: check for a sidecar that this text copy does not carry —
     `ls shaders/vfx/vfx_area_relief.gdshader.uid` — and re-run `area_relief` in `assets/` (binary-tree scenes
     are inventory-only here; UNVERIFIED for `.tscn` contents beyond the inventory check above).
  2. Delete `shaders/vfx/vfx_area_relief.gdshader` (and the `.uid` if step 0 found one).
  3. Regenerate `docs/CODEMAP.md` (removes entry at `docs/CODEMAP.md:448`).
- **Save compatibility:** none (view-only shader, never saved).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only vfx_system` ; `bash tools/import_check.sh` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-03 / LC-04 — Delete zero-caller APIs (bundle, each verified separately)

All six sub-items are still present at (nearly) the planned lines. Delete in one commit only after the test
edit in (6); each deletion is independent.

1. **`Unlocks.cap_item`** — `scripts/unlocks.gd:248-253` (comment at :248, func :249-253; opened).
   Search `cap_item` in `game/scripts` → definition only (:249); `game/tests` → no matches; `game/tools` → no
   matches; `game/ui` → no matches. **Keep** `cap_rune`/`cap_body` (`scripts/unlocks.gd:240-245`): live callers
   include `scripts/packs.gd:45`, `scripts/bazaar_v3.gd:1328`, `scripts/artifacts.gd:523`,
   `scripts/merchant_pools.gd:97` (grep `\.cap_rune\(|\.cap_body\(` in `game/scripts`).
   Change: delete lines 248-253.
2. **`Artifacts.reset_catalog`** — `scripts/artifacts.gd:34-35` (opened). Search `reset_catalog` in
   `game/scripts` → definition only; `game/tests` → no matches; `game/tools` → no matches; `game/ui` → no
   matches. **Keep** `catalog()` (`scripts/artifacts.gd:31-32`): live at `scripts/structures.gd:1357` and
   `scripts/structures.gd:1380`.
   Change: delete lines 34-35.
3. **Godot `CampThreat.threat_of_army`** — `scripts/camp_threat.gd:103-107` (opened).
   Search `threat_of_army` in `game/scripts` → definition only (:103); `game/tools` → no matches.
   The other hits are the **Python** module, untouched: `rules/python/camp_threat.py:80` and its sole caller
   `tests/python/test_enemies_v3.py:415` (one argument, different signature).
   Change: delete `scripts/camp_threat.gd:103-107` only.
4. **`UISkin.load_png`** — `ui/skin.gd:24-25` (opened). Search `load_png` in `game/ui` → definition only;
   `game/tests` → no matches; `game/tools` → no matches. The `game/scripts` hit is unrelated:
   `scripts/runtime_assets.gd:22` (`Image.load_png_from_buffer`).
   Change: delete `ui/skin.gd:24-25`.
5. **`UISkin.button`** — `ui/skin.gd:154-173` (comment :154, func :155-173 to end of file; opened).
   Search `Skin\.button|UISkin\.button|skin\.button` in `game/` (scripts/ui/tests/tools) → no code matches
   (only a historical `TODO.md` mention). Search `\.button\(` in `game/ui` hits only the different
   `Parts.button`/`V3.button` builders (e.g. `ui/hud_pages.gd:146`), never `UISkin.button(b:Button…)`.
   Scene check: `skin|style_v8` in `game/main.tscn` → no matches; in `game/ui/meta_menu.tscn` → no matches.
   Change: delete `ui/skin.gd:154-173`. Keep the `Assets` preload (`ui/skin.gd:6`) — still used by `tex()`/`box()`.
6. **`UISkin.res_exists` (test-only)** — `ui/skin.gd:20-21` (opened). Search `res_exists` in `game/ui` →
   definition only; `game/scripts` → no matches; `game/tools` → no matches; `game/tests` → 1 match:
   `tests/test_zz_runtime_assets.gd:34` (read in full).
   Change **first**: in `tests/test_zz_runtime_assets.gd:34` replace
   `t.check(Assets.exists(dest) and UISkin.res_exists(dest), "virtual path exists: " + dest)` with
   `t.check(Assets.exists(dest), "virtual path exists: " + dest)`.
   Keep `const UISkin` at `tests/test_zz_runtime_assets.gd:7` (still used at :40-42). Then delete
   `ui/skin.gd:20-21`.
7. **Dead preloads in `ui/style_v8.gd`** — lines 3 (`Assets`) and 5 (`S`) (opened `ui/style_v8.gd:1-61`).
   Search pattern `Assets\.|S\.` in `game/ui/style_v8.gd` → no matches; the file uses only `UI`
   (`ui/style_v8.gd:4`, used at :30-34).
   Change: delete lines 3 and 5 only.

- **Save compatibility:** none. None of these symbols are written to saves; `Artifacts._data` cache is rebuilt
  by `data()` (`scripts/artifacts.gd:22-28`) on next use.
- **Risk:** Low. All are static helpers; no `.tscn` references found (searches above).
- **Test after:** `bash tests/run.sh -- --only zz_runtime_assets` ; `bash tests/run.sh -- --only merchant_pools` ;
  `bash tests/run.sh -- --only artifacts` ; `bash tests/run.sh -- --only v8` ; `python3 tools/verify_layout.py` ;
  `python3 tools/code_map.py`.

## B4-04 / N1 (missed) — `Events.reset_data` and `BazaarV3.reset_cfg`

Same pattern as B4-03(2); the plan missed these two cache-reset hooks.

- `scripts/events.gd:53-54` `static func reset_data() -> void: _data = {}` (opened `scripts/events.gd:46-58`).
  Search pattern `\.reset_data` in `game/scripts`, `game/ui`, `game/tests`, `game/tools` → no matches in each.
  Search `"reset_data"|'reset_data'` in `game/scripts` and `game/tests` → no matches (no string dispatch).
  Keep `Events.data()` (`scripts/events.gd:46-50`, live).
- `scripts/bazaar_v3.gd:44-45` `static func reset_cfg() -> void: _cfg = {}` (opened
  `scripts/bazaar_v3.gd:37-45`). Search `reset_cfg` in `game/scripts` → definition only (:44);
  `game/tests` → no matches; `game/ui` → no matches; `game/tools` → no matches.
  `"reset_cfg"` string search in scripts/tests → no matches. Keep `cfg()` (`scripts/bazaar_v3.gd:37-41`) and
  the separate `_v4` cache/`config()` path (Batch 5 LC-18 owns the v3/v4 merge — do not touch here; note
  `reset_cfg` never cleared `_v4`, further evidence it is abandoned).
- **Exact change:** delete `scripts/events.gd:53-54` and `scripts/bazaar_v3.gd:44-45`.
- **Save compatibility:** none (in-memory JSON caches; next `data()`/`cfg()` reloads from disk).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only events_v3` ; `bash tests/run.sh -- --only bazaar_v3` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-05 / LC-16 — Delete `ui/stone_decor.gd` + moss test block

- **Re-verification:** Still true. `ui/stone_decor.gd:1-117` exists; header admits it —
  `ui/stone_decor.gd:3` “Runtime decoration was removed”, with the helpers retained only for invariant tests.
  `ui/panel13_seams.json:1-34` exists and is loaded only at `ui/stone_decor.gd:24`.
  Test block is still `tests/test_d3_tooltips.gd:9` (preload) and `:80-96` (moss loop, read in full :1-151);
  line numbers unchanged.
- **Search run:** pattern `stone_decor|moss_layout|StoneDecor` in `game/scripts` → no matches; `game/ui` → only
  `ui/stone_decor.gd:48` (definition) and the comment at `ui/skin.gd:145`; `game/tests` → the d3 preload/calls
  above plus the *absence* assertions that must stay: `tests/test_v8.gd:206`, `tests/test_v8.gd:208`
  (`has_node("StoneDecor")` is a node-name string, not a file reference) and the name filter at
  `tests/ui/run_ui.gd:240`; `game/tools` → no matches.
  Pattern `panel13_seams` in `game/scripts`/`game/tests`/`game/tools` → no matches; in `game/ui` → only
  `ui/stone_decor.gd:24`.
- **Exact change:**
  1. Delete `ui/stone_decor.gd` and `ui/panel13_seams.json`.
  2. In `tests/test_d3_tooltips.gd`: delete line 9 (`const Decor := preload("res://ui/stone_decor.gd")`) and
     lines 80-96 (the `for seed in range(32): … moss_layout …` loop). Keep `T.load_lang(lang)` at :79 and
     `await _layout(g, t)` at :97.
  3. In `ui/skin.gd:142-145`, rewrite the stale comment so it no longer references the deleted file. Replacement
     for lines 144-145 (keep lines 142-143):
     ```
     # moss is no longer baked into corner variants: small seam moss is laid on the real brick joints
     ```
  4. **Do not** delete/edit `tests/test_v8.gd:206,208` or `tests/ui/run_ui.gd:240` — they assert/filter by the
     node name `StoneDecor` and remain correct (and now permanently true) without the file.
  5. Regenerate CODEMAP (drops the `ui/stone_decor.gd` entry, `docs/CODEMAP.md:393-394` today).
- **Ordering note:** do this before B4-18 (LC-07), which also edits `tests/test_d3_tooltips.gd` (its
  `tower.configure(...)` call at :20). The two edits are disjoint line ranges.
- **Save compatibility:** none (UI decoration helpers, never in saves).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only d3_tooltips` ; `bash tests/run.sh -- --only v8` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-06 / LC-15 — Remove `Bodies.legacy_body_hit`

- **Re-verification:** Still true, lines moved +2 vs the plan (declaration now `scripts/bodies.gd:26-28`).
  Search `legacy_body_hit` in `game/` (scripts/ui/tests/tools) → `scripts/bodies.gd:28` (declaration),
  `:169`, `:234`, `:386` (the three reads, all opened in context), and the sole setter
  `tools/vn3/recovered_build_probe.gd:29` (`--legacy` CLI). No other setter exists; the flag is always
  `false` in play (comment at `scripts/bodies.gd:26-27`: “Never set in play”).
- **Exact change:**
  1. `scripts/bodies.gd`: delete lines 26-28 (comment + `static var legacy_body_hit := false`).
  2. `scripts/bodies.gd:169`: replace `if d.is_empty() or legacy_body_hit:` with `if d.is_empty():`
     (in `rune_mult`, opened `scripts/bodies.gd:166-173`).
  3. `scripts/bodies.gd:234`: replace
     `if not legacy_body_hit and (t.rune == null or not t.kind in ["projectile", "beam"]):` with
     `if t.rune == null or not t.kind in ["projectile", "beam"]:`
     (in `step`, opened `scripts/bodies.gd:226-245`).
  4. `scripts/bodies.gd:386-389`: delete the whole `if legacy_body_hit: … cb.deal(…)` block in `_on_land`
     (opened `scripts/bodies.gd:375-394`).
  5. `tools/vn3/recovered_build_probe.gd`: delete line 29 (`Bodies.legacy_body_hit = "--legacy" in …`).
     After this the probe’s `--legacy` argument is simply ignored (the probe parses only `--waves/--body/
     --grade/--seed` at :25-28) — note this in the commit message; the probe’s default mode is unchanged.
- **Keep (do not delete):** `Bodies.instant` (`scripts/bodies.gd:25`) — live test flag, setters/readers in
  `tests/test_vn3_bodies.gd:49,188`, `tests/test_crit_v3.gd:46-60` and others (grep `Bodies\.instant` in
  `game/tests`); and `Bodies.damage()` (`scripts/bodies.gd:156-158`) — its only runtime caller was the
  deleted legacy branch (:389), but it is directly asserted at `tests/test_vn3_bodies.gd:61`
  (`Bodies.damage("ricochet", 5)` spec example). Deleting `damage()` is **not** part of this item.
- **Save compatibility:** none (measurement flag, never persisted; `rune_mult` in play already ignores it
  because the flag is false).
- **Risk:** Low. Behaviour in play is bit-identical; only the probe’s A/B comparison mode is lost.
- **Test after:** `bash tests/run.sh -- --only vn3_bodies` ; `bash tests/run.sh -- --only crit_v3` ;
  `bash tests/run.sh -- --only tower_bodies` ; probe smoke under the lock:
  `flock work/locks/godot.lock timeout 1200 nice -n 10 godot --headless --path . --script res://tools/vn3/recovered_build_probe.gd -- --waves 1` ;
  `bash tests/python/run.sh` ; `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-07 / LC-03 — Combat `v2` / `gen_limit()` / `no_spread_gen()` (Godot only) — plan stale

- **Re-verification: the plan as written is wrong today.** The plan searched only `scripts/combat.gd` for
  `\bv2\b` and missed a live reader added/kept in `scripts/combat_propagators.gd`.
  Today: declaration `scripts/combat.gd:54` (`var v2 := true`), assignment `scripts/combat.gd:143`
  (`v2 = str(spec_dict.coefficients.get("model", "v1")) in ["v2", "vnext"]`), and the reader
  `scripts/combat_propagators.gd:613` `if cb.v2:` inside `sub()` (`scripts/combat_propagators.gd:609-616`,
  opened). Search pattern `\.v2\b|gen_limit\(|no_spread_gen` in `game/scripts` → hits: the merchants `v2`
  flag (unrelated, `scripts/game.gd:410,1666-1669`), `scripts/combat_propagators.gd:613`, and the two
  definitions `scripts/combat.gd:396,400`. In `game/tests`: only `tests/test_mechanics_v2.gd:45` for
  `gen_limit` (the other `.v2` hits are merchant-offer `o.v2` dictionaries). In `game/tools`/`game/ui`: no
  combat `v2` readers.
  The shipped spec always selects the `v2` branch: `data/rune_mechanics_v1.json:34` `"model": "vnext"`, and
  every `Combat.new` caller passes `game.spec` (grep `Combat\.new\(|combat\.gd.*new\(` in `game/tests`+
  `game/tools` — all use the shipped spec; no caller sets `model = "v1"` for a Godot combat; the only
  `"model": "v1"` hits are Python measurement fixtures/docs). Callers of `sub()` are
  `scripts/combat_propagators.gd:284` and `:605`; the deferred breadth-first order it implements is now
  explicitly tested at `tests/test_review_fixes.gd:100-103` (post-plan patch — another reason the field
  cannot simply be deleted).
- **Exact change (order matters — fix the reader first):**
  1. `scripts/combat_propagators.gd:609-616`: replace the whole `sub()` body with unconditional deferral:
     ```gdscript
     static func sub(cb, deferred: Array, ops: Array, n, c: Dictionary, event_pos = null) -> void:
     	if ops.is_empty():
     		return
     	var at: Vector2 = n.tile_pos() if event_pos == null else event_pos
     	deferred.append([ops, n, c, at])
     ```
  2. `scripts/combat.gd`: delete line 54 (`var v2 := true …`) and line 143 (the `v2 = …` assignment).
  3. `scripts/combat.gd`: delete lines 393-401 — the comment block at :393-395 plus `gen_limit()` (:396-397)
     and `no_spread_gen()` (:400-401) (opened `scripts/combat.gd:391-402`). Keep `UNLIMITED`
     (`scripts/combat.gd:29`), which is what both returned.
  4. `tests/test_mechanics_v2.gd:45`: replace
     `t.check(cb.gen_limit({"depth": 40}) >= 1 << 30, "vNext: no generation cap (lineage guards recursion)")`
     with `t.check(cb.UNLIMITED >= 1 << 30, "vNext: no generation cap (lineage guards recursion)")`
     (`cb` is bound at `tests/test_mechanics_v2.gd:44`; read in full).
- **Do not touch (Python twins stay):** `rules/python/sim.py:3471-3476` (`gen_limit`/`no_spread_gen`) and
  their Python tests (`tests/python/test_mechanics_v3.py:216,223`, `tests/python/test_crafting_v3.py:147`,
  `tests/python/test_phase2_interactions.py:79` — grep `gen_limit` in `game/tests/python`).
  Also do not touch `data/rune_mechanics_v1.json` `coefficients.model` — `RuneLib.model()` still reads the
  spec (`tests/test_mechanics_v2.gd:19`); this item removes only the Godot combat field.
- **Save compatibility:** none. No save stores `combat.v2`; the field only selected deferred vs immediate
  sub-event delivery, and the shipped model always selects deferred.
- **Risk:** Low **only with step 1 applied**. Deleting the field without step 1 breaks
  `scripts/combat_propagators.gd:613` and the breadth-first order test. The v1 immediate-delivery measurement
  mode in Godot is retired by this item (Python keeps it).
- **Test after:** `bash tests/run.sh -- --only mechanics_v2` ; `bash tests/run.sh -- --only review_fixes` ;
  `bash tests/python/run.sh` ; `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.
  Post-edit grep proof: `gen_limit\(|no_spread_gen|cb\.v2` in `game/scripts` → no matches (merchants `v2`
  flag excluded by the `cb\.` prefix).

## B4-08 / LC-23 — Game grid constants → `WorldBuilder.TILE/LEVEL_H` (+ missed probe caller)

- **Re-verification:** Still true, lines moved. Shared source `scripts/world/grid_coords.gd:6-8`
  (`TILE=2.0`, `VOX=0.04`, `LEVEL_H=0.96`, opened), re-exported by `scripts/world_builder.gd:13-15` (opened).
  Duplicates in `scripts/game.gd`: const at `:37` (opened :30-49), uses at `:798` (in `cell_height`, opened
  :797-798) and `:2322` (in `mouse_cell_at`, opened :2316-2327; comment at :2321); literals at `:739-741`
  (`_frame_camera`, opened :738-745) and `:1047` (`e.s * 2.0`, opened :1046-1048). The plan’s old lines
  (:797/:2289, :738-740, :1043) have shifted to :798/:2322, :739-741, :1047.
  **Missed caller outside `game.gd`:** `scripts/world/probe.gd:139` reads `game.LEVEL_H` (opened :137-140) —
  deleting the const without fixing this breaks the scout wisp. Search `LEVEL_H` in `game/scripts` → the
  game.gd sites above, `scripts/world_builder.gd:15`, `scripts/world/grid_coords.gd:8,26`,
  `scripts/world/terrain_view.gd:78,80` (`WB.LEVEL_H`, already correct), and `probe.gd:139`. In `game/ui`:
  only `ui/meta_backdrop.gd:41` (`WorldBuilder.LEVEL_H`, already correct). `game.LEVEL_H` search in
  `game/scripts` → only `probe.gd:139`; in `game/tests`/`game/tools` → no matches.
- **Exact change:**
  1. `scripts/game.gd`: delete line 37 (`const LEVEL_H := 0.96 …`).
  2. `scripts/game.gd:798`: `float(wb.level_of(c)) * LEVEL_H` → `float(wb.level_of(c)) * WorldBuilder.LEVEL_H`.
  3. `scripts/game.gd:2322`: `((LEVEL_H - from.y) / dir.y)` → `((WorldBuilder.LEVEL_H - from.y) / dir.y)`
     (and update the :2321 comment to say `WorldBuilder.LEVEL_H`).
  4. `scripts/game.gd:739-741`: replace with
     ```gdscript
     var w: float = map.size.x * WorldBuilder.TILE
     var h: float = map.size.y * WorldBuilder.TILE
     var centre := Vector3((map.size.x - 1) * WorldBuilder.TILE * 0.5, 0.0, -(map.size.y - 1) * WorldBuilder.TILE * 0.5)
     ```
     (`WorldBuilder` is already preloaded at `scripts/game.gd:14`.) Values are identical: `TILE=2.0`, so
     `(size-1)*TILE*0.5 == (size-1)*1.0`. **Leave** `scripts/game.gd:762` (`cam_rig.screen_up() * 1.0`) alone —
     that is a 1-world-unit nudge, not a tile.
  5. `scripts/game.gd:1047`: `e.s * 2.0` → `e.s * WorldBuilder.TILE`.
  6. `scripts/world/probe.gd`: add after line 16 (`const T = …`, opened :1-22):
     `const GridCoords := preload("res://scripts/world/grid_coords.gd")`, then replace :138
     `Vector3(pos.x * 2.0, 0.0, -pos.y * 2.0)` with `Vector3(pos.x * GridCoords.TILE, 0.0, -pos.y * GridCoords.TILE)`
     and :139 `* game.LEVEL_H` with `* GridCoords.LEVEL_H`.
- **Save compatibility:** none (pure constant substitution; values identical by construction).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only camera` ; `bash tests/run.sh -- --only terrain_gpu` ;
  `bash tests/run.sh -- --only world_v4` ; `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.
  Post-edit grep proof: `LEVEL_H` in `game/scripts/game.gd` → no matches; `\* 2\.0` in `game.gd` → only
  unrelated literals outside `_frame_camera`/leak check (re-run the B4-08 search patterns and compare).

## B4-09 / N2 (missed) — `PlanarShadowNode.set_ground()`

- Definition `scripts/planar_shadow_node.gd:46-49` (opened in full). Search `set_ground` in `game/scripts` →
  definition only (:47); `game/ui` → no matches; `game/tests` → no matches; `game/tools` → no matches.
  The creator path (`glb.gd`, per the file header at `scripts/planar_shadow_node.gd:4-5`) never calls it, and
  no `"set_ground"` string dispatch exists (substring search covers it). The `ground_y` shader parameter is
  therefore never set per instance; `material()` (:15-20) stays live.
- **Exact change:** delete `scripts/planar_shadow_node.gd:46-49` (comment + function).
- **Save compatibility:** none (view-only shadow node).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only vfx_system` ; `python3 tools/verify_layout.py` ;
  `python3 tools/code_map.py`. (No dedicated planar-shadow test file exists — glob `test_*shadow*.gd` → none;
  visual check is a rendered gate, UNVERIFIED here.)

## B4-10 / N3 (missed) — `MaterialKeep.count()`

- Definition `scripts/material_keep.gd:23-24` (opened in full). Search
  `MaterialKeep\.count|material_keep\.gd.*count|MaterialKeep\.keep` in `game/scripts` → only the live
  `keep()` caller `scripts/world_builder.gd:400` (opened :395-404); `count()` itself: no matches in
  `game/scripts` outside the definition, and `MaterialKeep\.count` in `game/tests`, `game/tools`, `game/ui`
  → no matches in each.
- **Exact change:** delete `scripts/material_keep.gd:23-24`. Keep `keep()` (:12-20) untouched.
- **Save compatibility:** none.
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only vfx_system` ; `bash tests/run.sh -- --only world_v4` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-11 / N4 (missed) — `SupportData.describe()`

- Definition `scripts/support/support_data.gd:241-249` (opened :235-249).
  Search `SupportData\.describe|SD\.describe` in `game/scripts`, `game/ui`, `game/tests`, `game/tools` →
  no matches in each. Search `"describe"|'describe'` in `game/scripts` and `game/ui` → no matches (no string
  dispatch). The `\.describe\(` hits in `game/ui` are different functions: `game.rl.describe`
  (`ui/dev_lab.gd:484`) and `RV.describe` where `RV` is `ui/rune_view.gd` (`ui/hud_craft_page.gd:13,312`).
  Live `SupportData` surface (for contrast) is in `scripts/tower.gd:269,278,292` and
  `scripts/support/support_runtime.gd` (grep `SupportData\.` in `game/scripts`) — none call `describe`.
- **Exact change:** delete `scripts/support/support_data.gd:241-249` (comment + function).
- **Save compatibility:** none (pure formatter over an in-memory program dict; never persisted).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only support_system` ; `bash tests/python/run.sh` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-12 / N5 (missed) — `Visibility.VISIBLE` constant

- Definition `scripts/world/visibility.gd:9` (`const VISIBLE := 2 # reserved, not used yet`, opened :1-60;
  reservation documented at :3-4). Search `VISIBLE` in `game/scripts` → only :3 (comment) and :9
  (definition). Nothing stores or compares it: `is_explored` uses `>= EXPLORED` at
  `scripts/world/visibility.gd:44`, `explore()` caps at `EXPLORED` (:56-58).
- **Exact change:** delete line 9 only. Keep the header comment at :3-4 (it documents the reserved
  currently-visible layer for future light-rune/probe sight work) and keep `UNEXPLORED`/`EXPLORED`/`CHUNK`/
  `FORMAT` (:7-11). A future implementation re-adds the constant with its first consumer.
- **Save compatibility:** none — serialized cell states are only 0/1 today (`serialize` writes the byte
  array; no save ever contains 2). Deleting the unused constant cannot change a regenerated map.
- **Risk:** Trivial/Low. Benefit is one line; if the team prefers keeping the placeholder as documentation,
  the alternative is to keep the const and close this item as wontfix — decide before applying.
- **Test after:** `bash tests/run.sh -- --only world_v4` ; `bash tests/run.sh -- --only save` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-13 / N6 (missed) — VFX `portal_close` chain (test-only)

- Definitions: facade `scripts/vfx.gd:239-240`, impl `scripts/vfx/enemy_fx.gd:148-152` (both opened).
  Search `portal_close` in `game/scripts` → wrapper + impl only; `game/ui` → no matches; `game/tools` → no
  matches (only `portal_pair` at `tools/vfx/enemy_fx_shot.gd:84`); `game/tests` →
  `tests/test_enemy_fx.gd:23` (API list), `:54`, `:95` (read :15-104).
  Runtime portals are opened by `enemy_v3_runtime.gd:175` via `fx.portal_pair(...)` (grep `portal_pair` in
  `game/scripts`) and auto-expire through the `_timed` end set at `scripts/vfx/enemy_fx.gd:142` — manual
  early-close is never invoked in game. `portal_pair`/`portal_jump` stay live.
- **Exact change:**
  1. Delete `scripts/vfx.gd:239-240` and `scripts/vfx/enemy_fx.gd:148-152`.
  2. In `tests/test_enemy_fx.gd`: remove `"portal_close", ` from the `require_api` list at :22-24, delete the
     call at :54, and delete the call at :95 (in the cleanup loop the portal opened at :93 then expires via
     the `_advance(v, 1.0)` at :103 — duration 0.3 s — so cleanup coverage is preserved). Keep the expiry
     assertion at :56-59 (that is the runtime path).
- **Save compatibility:** none (display-only VFX; `portal_*` ids are runtime handles, never saved).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only enemy_fx` ; `bash tests/run.sh -- --only vfx_system` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-14 / N7a (missed) — `MerchantSkin.section`, `hudv3_parts.lintel`, `hud_widgets.chip`

- `MerchantSkin.section` — `ui/merchant_skin.gd:177-181` (opened :172-181). Search `\.section\(` in
  `game/ui`, `game/scripts`, `game/tests` → no matches. (The `game/tools` hits are a Python method in
  `tools/asset_factory_2d/previews/design_sheet.py`, unrelated.)
- `hudv3_parts.lintel` — `ui/hudv3_parts.gd:273-297`: comment :273-274, `const LINTEL_H` :275,
  `static func lintel(...)` :277-297 (opened :270-307). Search `\.lintel\(|LINTEL_H` in `game/ui` → only
  `RU.lintel` callers (`ui/meta_menu.gd:193,313`; `RU.lintel` is the different live function at
  `ui/rune_ui.gd:251-274`, opened), the `structure_tag.gd` own `LINTEL_H` const (:12, unrelated), and this
  definition. In `game/scripts`/`game/tests` → no matches. `hudv3.lintel` texture key search in
  `game/ui` → only this function (:273, :282); deleting the function orphans that factory texture key —
  leave the factory asset/manifest alone (out of scope).
- `hud_widgets.chip` — `ui/hud_widgets.gd:56-60` (opened in full). Search `\.chip\(` in `game/ui`,
  `game/scripts`, `game/tests` → no matches in each. The `"chip"` texture name itself stays live via direct
  `UISkin.box("chip", …)` at `ui/dev_lab.gd:90` — deleting the wrapper does not delete the texture/NINE entry.
- **Exact change:** delete `ui/merchant_skin.gd:177-181`, `ui/hudv3_parts.gd:273-297` (keep the blank-line
  spacing before `set_title_gap` at :301), and `ui/hud_widgets.gd:56-60`.
- **Save compatibility:** none (UI builders).
- **Risk:** Low. Name-collision warning: do **not** delete `RU.lintel` (`ui/rune_ui.gd:251`) or
  `structure_tag.gd`’s `LINTEL_H` — different symbols that a naive name grep conflates.
- **Test after:** `bash tests/run.sh -- --only v8` ; `bash tests/run.sh -- --only merchant_pools` ;
  `bash tests/run.sh -- --only d3_tooltips` ; `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-15 / N7b (missed) — `rune_ui` dead wrappers: `skin_speed_button`, `wrap_lines`, `oct_points`

All in `ui/rune_ui.gd` (opened in context):
- `oct_points` wrapper :74-75 delegates to `Prim.oct_points`. Search `oct_points` in `game/ui` → only the
  wrapper (:74-75) and the live implementation `ui/ui_primitives.gd:64` with its internal caller :79.
  Search `\.oct_points\(` in `game/ui` → only `Prim.oct_points` inside the wrapper. The wrapper has no
  external caller; `Prim.oct_points` itself is live — keep it.
- `wrap_lines` :116-138 (comment :116, func :117-138; opened :116-169). Search `wrap_lines` in `game/ui` →
  definition only; `game/scripts` → no matches; `game/tests` → no matches.
- `skin_speed_button` :439-456 (comment :439-441, func :442-456; opened :435-464). Search
  `skin_speed_button` in `game/ui` → definition only; `game/tests` → no matches. Search `button__speed` in
  `game/ui` → only this function (:439, :449, :451). **Keep** `attach_button_fx` wrapper
  (`ui/rune_ui.gd:378-379`, live internal caller :407) — only its use at :456 disappears with the function.
- **Exact change:** delete `ui/rune_ui.gd:74-75`, `:116-138`, and `:439-456`.
- **Save compatibility:** none.
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only v8` ; `bash tests/run.sh -- --only d3_tooltips` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-16 / N8 (missed) — Test-only `Tokens.px` and `Style.family_tint`

Same pattern as B4-03(6): the only caller is one test line each.

- `Tokens.px` — `ui/tokens.gd:21-26` (opened in full). Search `Tokens\.px|\.px\(` in `game/ui` → no matches;
  `game/scripts` → no matches; `game/tools` → no matches; `game/tests` → only
  `tests/test_f2d_tokens.gd:16` (read in full). Keep `_token_value` (:47-55, live via `color()`/`font()`).
- `Style.family_tint` — `ui/style.gd:24-25` (opened :1-54). Search `family_tint` in `game/ui` → definition
  only; `game/scripts` → no matches; `game/tests` → only `tests/test_extensibility.gd:100` (opened :95-109).
  Keep the `FAMILY_TINT` const (`ui/style.gd:18-20`) — live via `S.FAMILY_TINT.get(...)` at
  `ui/craft_ritual.gd:61` and `:331-332`.
- **Exact change:**
  1. Delete `ui/tokens.gd:21-26`; delete `tests/test_f2d_tokens.gd:16`.
  2. Delete `ui/style.gd:24-25`; delete `tests/test_extensibility.gd:100`; then delete the now-unused
     preload `const Style := preload("res://ui/style.gd")` at `tests/test_extensibility.gd:11`
     (proof it becomes unused: search `Style\.` in that file → only :100 today).
- **Save compatibility:** none.
- **Risk:** Low. The deleted test lines asserted a fallback/clamp behaviour of code with no runtime caller —
  no coverage of live behaviour is lost (the synthetic-rune colour fallback is still asserted at
  `tests/test_extensibility.gd:99` via `game.rune_colors`).
- **Test after:** `bash tests/run.sh -- --only f2d_tokens` ; `bash tests/run.sh -- --only extensibility` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-17 / N9 (missed) — `ui_motion` unreachable scale-pop branch

- `ui/ui_motion.gd:21-22`: `const SCALE_MOTION := false`, `const START_SCALE := 0.96 if SCALE_MOTION else 1.0`
  (opened :1-70). The comment at :19-21 states the 1:1 rule and that `START_SCALE` “stays for old callers”.
  External readers of the consts (search `SCALE_MOTION|START_SCALE` in `game/ui`): `ui/ui_motion.gd:54`
  (open tween scale — a no-op at 1.0), `ui/ui_primitives.gd:196` (`allow_scale and Motion.SCALE_MOTION`),
  `ui/hud.gd:905` (`Motion.START_SCALE`), plus tests `tests/test_ui_motion.gd:71,126`. In `game/scripts` →
  no matches.
- The genuinely unreachable code is only the tail of `pop()`: after the `if not SCALE_MOTION: … return`
  branch at `ui/ui_motion.gd:150-157`, lines 158-161 (scale-bump tween) can never run. (Opened :140-170.)
- **Exact change (minimal, compat-preserving):** delete `ui/ui_motion.gd:158-161` only. Keep both consts,
  the `open()` START_SCALE use, and the `ui_primitives`/`hud.gd` readers untouched. Do **not** in this item
  remove `allow_scale` from `attach_button_fx` (`ui/ui_primitives.gd:191-196`) — that is a public parameter
  with callers passing both values; UNVERIFIED-as-dead and out of scope here.
- **Save compatibility:** none (visual motion only; comment at `ui/ui_motion.gd:10-12` — no gameplay callback
  waits on these tweens).
- **Risk:** Low.
- **Test after:** `bash tests/run.sh -- --only ui_motion` ; `bash tests/run.sh -- --only v8` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-18 / LC-07A — Legacy class-tower shape engine: caller migration + dispatch deletion (plan partly wrong)

The plan’s core claim is still true (the shape engine in `scripts/tower.gd` is live-unreachable for body
towers), but **three plan instructions are wrong/stale today** and must not be followed literally:

1. **“Delete `var traps` and its cleanup” — wrong.** `tower.gd:80` `traps` is shared with the *body* trapper:
   `scripts/bodies.gd:488-501` (`_lay_trap` appends to `t.traps`), `scripts/bodies.gd:504-517`
   (`_update_traps`), the VFX monitor reads `t.traps` (`scripts/vfx/vfx_monitor.gd:641-642`), and
   `tower.gd:1101-1103` (`cleanup()`) frees trap nodes. Deleting the var breaks the live Trapper body.
   **Keep** the var and the cleanup loop; delete only the tower-local `_lay_trap`/`_update_traps` methods.
2. **“Delete `_fire` too” — wrong without a gate (see B4-19).** `_fire` is called directly by two post-plan
   test files (below) and implements the UT06/UT10 Specialization nodes.
3. **Sandbox/`balance_sims` neutral towers were missed.** The sandbox default (no `body`, no `class`) and
   `balance_sims._place` rely on body-less neutral towers firing through the legacy step block. The game
   itself documents this: “the neutral class tower stays for the balance sims … and inside old-save
   migration only” (`scripts/game.gd:2473-2476`, opened), and `data/tower_bodies_v2.json:16` sets
   `"neutral_body": ""`. A neutral tower firing once via `_fire` must therefore survive LC-07A; only the
   *shape variety* (volley/nova/splash/beam_ramp/trap shapes) is deleted here.

Current shape-engine locations in `scripts/tower.gd` (opened in full, 1139 lines):
`configure()` :407-411; legacy projectile/beam block in `step()` :644-663 (shape read :645, tracking :646-649,
`_update_traps` call :650, `_deliver` call :662); `_attack_target` :685-689; `_deliver` :692-707;
tower `_lay_trap` :710-722; tower `_update_traps` :725-739; splash injection in `_fire` :748-750.
`class_def()` :451-455, `range_tiles` legacy part :293, `attack_speed` legacy branch :466,
`power_mult` legacy branch :481, fields `tower_class`/`rarity`/`rolls` :71-73 and `passives` :74-76 all
**stay** (save carrier + neutral tower + UI legacy tip).

Every `configure(` caller today (search `\.configure\(` in `game/scripts`, `game/tests`, `game/tools`,
`game/ui` — 12 call sites; `Bodies._lay_trap`/`Bazaar._can_deliver` hits in the same search are different
functions): `scripts/save_system.gd:601`, `scripts/game.gd:3611`, `ui/dev_lab.gd:764`,
`tools/sandbox.gd:394`, `tools/vnext/balance_sims.gd:197`, `tools/vfx_bench.gd:147`,
`tests/visual/vfx_showcase.gd:599`, `tests/test_towers.gd:86,107,121,134,169`,
`tests/test_d3_tooltips.gd:20`, `tests/test_camp_spacing.gd:55`. (The plan’s `tools/vnext/balance_sims.gd:197`
line is unchanged; the plan missed `tests/test_towers.gd`’s direct `_deliver`/`_lay_trap`/`_update_traps`
calls at :103,112,116,118 and the two `_fire` test files in B4-19.)

### Step 1 — runtime callers (fields/body, save shape preserved)

a) **`scripts/save_system.gd:601`** — replace `tw.configure(str(t["class"]), str(t.rarity), t.rolls)` with
   the exact field assignments `configure()` performed, preserving the following `tw.passives = …` (:604)
   and the later `configure_body` (:606-607) / `set_rune` (:608-609):
   ```gdscript
   tw.tower_class = str(t["class"])
   tw.rarity = str(t.rarity)
   tw.rolls = t.rolls.duplicate(true)
   tw.refresh_program()
   ```
   (`t.rolls` is codec-normalized to a Dictionary for `has_tower_state` blobs; the v3/v4 fixture tests in
   B4-18’s test list are the guard.)

b) **`scripts/game.gd` legacy armory branch** — `can_use_tower_body` legacy tail :3553-3557 and
   `use_tower_body` fall-through :3606-3616 (both opened). Live producers never create legacy class items
   (`scripts/packs.gd:41-55` `roll_body`, `scripts/structures.gd:751-755` `reward_body_item` converts), and
   restore migrates armory items before the UI sees them (`scripts/save_system.gd:648`).
   Search `use_tower_body` in `game/tests` → all callers use v2 bodies (no legacy-item placement test exists).
   Change: in `can_use_tower_body`, replace :3553-3557 with `return false`; in `use_tower_body`, delete
   :3606-3616 and end the function with `return _done(false)` (`_done` at `scripts/game.gd:3254-3256`).
   The armory slot is then never consumed by a rejected legacy item (atomicity preserved).

c) **`ui/dev_lab.gd:762-764`** — replace the `else: t.configure(…)` branch with field assignments + body
   mapping via the existing migration helper `Codec.legacy_body` (`scripts/save_codec.gd:651-652`):
   ```gdscript
   else:
   	# Import legacy scenarios by retaining their original class/rarity semantics.
   	var cls_name := str(row.get("class", row.get("tower_class", "sharpshooter")))
   	var rar_name := str(row.get("rarity", "common"))
   	t.tower_class = cls_name
   	t.rarity = rar_name
   	t.rolls = (row.get("rolls", {}) as Dictionary).duplicate(true)
   	var lb: Dictionary = preload("res://scripts/save_codec.gd").legacy_body(cls_name, rar_name, Towers.data(), preload("res://scripts/bodies.gd").data().legacy_class_map)
   	t.configure_body(str(lb.tower), int(lb.grade))
   ```
   (`Towers` const already exists at `ui/dev_lab.gd:9`.)

d) **`tools/sandbox.gd:389-402`** — keep validating `class`/`rarity`, then map to a body instead of
   `configure()`; make `passives` explicitly rejected (it already effectively is: `t.passives` is empty, so
   :396 rejects any non-empty list — preserve that outcome with a clear message). Replace :389-402 with:
   ```gdscript
   if request.has("class") or request.has("rarity"):
   	var cls := str(request.get("class", "sharpshooter"))
   	var quality := str(request.get("rarity", "common"))
   	if not Towers.data().classes.has(cls) or not Towers.data().rarities.has(quality):
   		return _reject_placement(prefix + " unknown class or rarity")
   	if request.has("body"):
   		return _reject_placement(prefix + " body and class are mutually exclusive")
   	var mapped: Dictionary = preload("res://scripts/save_codec.gd").legacy_body(cls, quality, Towers.data(), Bodies.data().legacy_class_map)
   	t.tower_class = cls
   	t.rarity = quality
   	t.rolls = Towers.roll_stats(game.seed_value, t.tid, quality)
   	t.configure_body(str(mapped.tower), int(mapped.grade))
   if not request.get("passives", []).is_empty():
   	return _reject_placement(prefix + " passives are removed; use body/grade")
   ```
   (`Bodies`/`Towers` consts exist at `tools/sandbox.gd:20-22`.) No change for the neutral default
   (neither `body` nor `class`): the tower stays body-less and fires via the preserved neutral path —
   this is the documented sandbox API (`tools/sandbox.gd:10-14` examples have no body/class).
   Note the one in-tree fixture using the old keys, `docs/sandbox/meteor_chain.json:20-21`
   (`"class": "sharpshooter", "rarity": "common"` — opened), now maps to Hunter G1 instead of a neutral
   Sharpshooter; no test/tool consumer of that file was found (search `meteor_chain` in `game/scripts`,
   `game/tests`, `game/tools` → no matches), so update it to `"body": "hunter", "grade": 1` in the same
   commit to keep the example honest.

e) **`tools/vnext/balance_sims.gd:197`** — replace `t.configure("sharpshooter", "common", {})` with
   `t.refresh_program()  # neutral sim tower: place_tower defaults (sharpshooter/common/no rolls)`.
   (Defaults are set at `scripts/tower.gd:71-73`; `set_rune` at :198 refreshes anyway.) No behaviour change.

f) **`tools/vfx_bench.gd:147` and `tests/visual/vfx_showcase.gd:599`** — these towers already have a body
   from `try_build` (`scripts/game.gd:2495`), and `configure()` never cleared `body_id`, so the class label
   currently does nothing to delivery (`class_def()` returns `{}` for body towers, `scripts/tower.gd:452-453`).
   Replace with explicit fields + mapped body (rare = grade 3, `data/towers_v1.json:76-77`):
   ```gdscript
   var cls_label: String = CLASSES[built % CLASSES.size()]   # vfx_bench; showcase: the literal array at :599
   t.tower_class = cls_label; t.rarity = "rare"; t.rolls = {}
   t.configure_body(str(preload("res://scripts/bodies.gd").data().legacy_class_map.get(cls_label, "hunter")), 3)
   ```
   (showcase variant: `game.towers.back()` instead of `t`.) Visuals legitimately change (mapped G3 body
   models instead of the try_build Hunter G1) — rendered capture diff is expected, not a regression.

### Step 2 — test callers

g) **`tests/test_camp_spacing.gd:55`** — replace
   `g.towers.back().configure("sharpshooter", "rare", preload("res://scripts/towers.gd").roll_stats(3, g.towers.back().tid, "rare"))`
   with field assignments + refresh (preserves the v10 save-fixture blob the test then round-trips):
   ```gdscript
   g.towers.back().tower_class = "sharpshooter"
   g.towers.back().rarity = "rare"
   g.towers.back().rolls = preload("res://scripts/towers.gd").roll_stats(3, g.towers.back().tid, "rare")
   g.towers.back().refresh_program()
   ```

h) **`tests/test_d3_tooltips.gd:19-20`** — keep `tower.body_id = ""`, replace the `configure(...)` line with:
   ```gdscript
   tower.tower_class = cls; tower.rarity = item.rarity; tower.rolls = item.rolls.duplicate(true); tower.refresh_program()
   ```
   This preserves the legacy-item tip assertions at :21-27 (`ui/hud_tower_card.gd:399` legacy branch and
   `ui/merchant_skin.gd:128-137` non-v2 `body_tip` stay live for body-less towers — do not delete them here).

i) **`tests/test_towers.gd`** (read in full): keep `_data` (:29-50, incl. `Towers.roll_stats` at :37 — that
   function stays until Batch 5 LC-08 removes its last runtime caller `game.build_range`,
   `scripts/game.gd:2382-2383`; deleting `roll_stats` in B4 would break `build_range` and this test) and
   keep the neutral-default checks at :80-84. Replace the shape-delivery blocks:
   - Delete the class loop at :85-106 (incl. direct `tower._deliver(es[9])` at :103), the trapper block at
     :107-119 (incl. `tower._lay_trap` :112, `tower._update_traps` :116,118), and the `configure("nova", …)`
     setup at :121.
   - Keep the summon/meteor native-delivery check (:120-124) but drop the class multiplier: after
     `tower.set_rune(…)`, assert `tower.kind == rid and tower.summon != null` and
     `is_equal_approx(float(tower.root_ctx().power), g.pace("hit_damage"))` (neutral root power — the same
     expectation already asserted for the default tower at :83).
   - `_items` :134 and `_saves` :169: replace `tower.configure(…)` with the field assignments from (g)
     (class/rarity/rolls + `refresh_program()`). The save assertions at :212 (`tower_class`/`rarity`/`rolls`
     persist), :211 (siege/legendary → Sentinel G5 migration) and :232-233 (v3 neutral defaults) must pass
     unchanged — they guard the save-carrier fields that stay.
   - Body-delivery equivalents for the deleted shape checks already exist: prism split
     (`tests/test_vn3_bodies.gd:112`), body trapper cap (`tests/test_vn3_bodies.gd:180-183`), body
     place/merge/swap (`tests/test_tower_bodies.gd:25-52`). No new coverage is lost.

### Step 3 — `scripts/tower.gd` deletions (after Steps 1-2, same commit is fine)

j) Delete `configure()` :407-411.
k) In `step()`, replace the legacy block :644-663 with the neutral single-shot (body towers already returned
   at :639-640 for projectile/beam; summon/meteor fall-through at :667+ is untouched):
   ```gdscript
   	if kind in ["projectile", "beam"]:
   		if timer <= 0.0:
   			var t = pick()
   			if t != null:
   				_begin_attack()
   				timer = period() + carry(timer, attack_dt)
   				_fire(t)
   		return
   ```
l) Delete `_attack_target` :685-689, `_deliver` :692-707, tower `_lay_trap` :710-722, tower
   `_update_traps` :725-739.
m) In `_fire`, delete only the splash injection :748-750 (`var d := class_def()` + splash `AreaImpact`
   append), leaving `var ops := hit_ops` followed by the existing UT10/beam/`_bolt` logic (:751-766).
   **Keep** `_fire`, `_bolt` (:781-800), `_flight_s` (:770-771), `_in_range_at_impact` (:774-777) — gated
   by B4-19. **Keep** `traps` var (:80), `cleanup()` trap loop (:1101-1103), `class_def()` (:451-455),
   `range_tiles`/`attack_speed`/`power_mult` legacy branches (:293, :466, :481) for neutral towers.
   Note the two VFX shape readers become permanently-uniform for body towers (already true today):
   `scripts/vfx.gd:618-620` (beam_ramp) and `scripts/vfx/vfx_monitor.gd:638-639` (nova) keep working via
   `has_method("class_def")` and the `{}` return — do not delete them in LC-07A (see B4-19 for the optional
   follow-up). `tools/balance_dump.gd:49` also reads `t.class_def()` — another reason `class_def()` stays.

- **Save compatibility:** blob shape unchanged — `serialize` still writes `class`/`rarity`/`rolls`/`passives`
  (`scripts/save_system.gd:41-44`), restore still assigns them (Step 1a), `migrate_bodies_v12` still converts
  class→body and refunds passives (`scripts/save_system.gd:667-696`), generator flags untouched. The only
  behavioural exclusions are (i) legacy class *items* can no longer be placed via `use_tower_body`
  (no live producer creates them; restore migrates first), and (ii) explicit class shapes
  (volley/nova/splash/beam_ramp/trap) no longer alter delivery for neutral towers — body mechanics now
  provide the equivalents.
- **Risk:** Medium. Delicate points: field-assignment order in Step 1a (must match `configure()` exactly:
  fields → `refresh_program()`), sandbox neutral default (Step 1d/e), and the visual bench body-model change
  (Step 1f). UNVERIFIED until the tests below run.
- **Test after (all, in order):**
  `bash tests/run.sh -- --only towers` ; `bash tests/run.sh -- --only tower_bodies` ;
  `bash tests/run.sh -- --only vn3_bodies` ; `bash tests/run.sh -- --only save` ;
  `bash tests/run.sh -- --only d3_tooltips` ; `bash tests/run.sh -- --only camp_spacing` ;
  `bash tests/run.sh -- --only delivery_scheduler` ; `bash tests/run.sh -- --only meta_targeting` ;
  `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` (neutral sandbox
  tower must still deal damage — check the JSON `damage` is non-zero, not just exit 0);
  `bash tests/python/run.sh` ; `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.
  Post-edit grep proof: `\.configure\(` in `game/scripts`+`game/tests`+`game/tools`+`game/ui` → no matches
  (`configure_body` excluded by the `(` immediately after `configure`); `_deliver\(|_attack_target` in
  `game/scripts/tower.gd` → no matches.

## B4-19 / LC-07B — `_fire/_bolt` + neutral retirement — NEEDS-CLAUDE gate, do not do in B4-18

- **Why gated:** `Tower._fire`/`_bolt` are the *only* implementation of two owned Specialization effects:
  `tower.long_aim` (UT06, retarget mid-flight) and `tower.no_empty_shot` (UT10, impact prediction) —
  defined at `scripts/tower.gd:759-766` and `:797`, data at `data/meta/spec_v3.json:1726,1765`, locale text
  at `scripts/locale/en.json:2386-2387`. Body towers do **not** go through `_fire`
  (`scripts/bodies.gd:360-372` schedules `_on_land` with an alive-check and no retarget/prediction), so
  today UT06/UT10 are unreachable in live play and only exercised by direct test calls:
  `tests/test_delivery_scheduler.gd:34,36,49` (`tower._fire`, `tower._flight_s`) and
  `tests/test_meta_targeting.gd:174,179,186,188,193` (`_fire`, `_in_range_at_impact`) — both on body towers
  from `t.build(g)` (`tests/run_all.gd:174-199` → `try_build` → `configure_body`,
  `scripts/game.gd:2495`). Search `_fire\(|_bolt\(` in `game/scripts` → only `_deliver` callers (deleted in
  B4-18) plus the `vfx.gd`/`pierce_bolt` name neighbours; in `game/ui` → no matches. Deleting `_fire` in
  B4-18 would silently delete the nodes’ only implementation and their tests. **Claude must choose:**
  - **Option P (port, recommended if the nodes stay):** implement UT06/UT10 in the body projectile path
    (`scripts/bodies.gd:360-372`, reusing the `_flight_s`/`_in_range_at_impact` math from
    `scripts/tower.gd:770-777` as a `Bodies` helper), rewrite the two test files above to drive a body
    tower through `Bodies.step`/`tower.step` instead of `_fire`, then delete `_fire` (:746-766),
    `_flight_s` (:770-771), `_in_range_at_impact` (:774-777), `_bolt` (:781-800) and the neutral block
    from B4-18(k) — and migrate the sandbox/balance neutral defaults (B4-18 d/e) to an explicit body
    (Hunter G1; note `rune_mult` Hunter G1 = 1.5 from `data/tower_bodies_v2.json:25-38` rune_power +
    hunter damage 9 — balance baselines will move; record new baselines in the same commit).
  - **Option R (retire):** remove the two nodes from `data/meta/spec_v3.json`, `data/meta/meta_registry_v1.json`
    (grep `tower.long_aim` in `game/data` today: `spec_v3.json:1726`, `meta_rules_v1.json:246-247`,
    `meta_registry_v1.json:5049,5141`), both locales, and the Python flag list
    (`tests/python/test_trees_v3.py:57`), then delete the same tower functions and rewrite/delete the two
    test files’ UT06/UT10 sections. Save impact of Option R: existing accounts’ frozen spec builds listing
    these effect ids must still validate — the tree validator’s handling of unknown effect ids is
    UNVERIFIED here and must be checked before choosing R.
- Optional same-gate cleanup once delivery is body-only: the `beam_ramp` reader
  (`scripts/vfx.gd:618-620`), the `nova` reader (`scripts/vfx/vfx_monitor.gd:638-639`), and
  `tools/balance_dump.gd:49`’s `special: t.class_def()` field — delete only with B4-19, with
  `--only vfx_system` re-run. (`class_def()` itself stays as long as neutral/save fields stay.)
- **Save compatibility:** Option P: none (nodes keep working, now on body towers). Option R: UNVERIFIED
  (see above) — do not choose R without the validator check. Full neutral retirement also changes sandbox/
  balance numbers (see Option P note) but no save shape.
- **Risk:** Medium-High (gameplay-affecting either way). **Not part of the B4-18 commit.**
- **Test after (when gate opens):** `bash tests/run.sh -- --only delivery_scheduler` ;
  `bash tests/run.sh -- --only meta_targeting` ; `bash tests/run.sh -- --only vn3_bodies` ;
  `bash tests/run.sh -- --only trees_v3` ; `bash tests/python/run.sh` ;
  `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` ;
  `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.

## B4-20 / LC-17 — `ui/ritual_audio_v8.gd` — gate still closed, NEEDS-CLAUDE, no deletion now

- **Re-verification:** Still live on both call paths. `ui/ritual_audio_v8.gd:6-30` (`cue`), `:32-50` (`play`)
  (opened in full). Callers (search `ritual_audio|RitualAudio`): `ui/craft_ritual.gd:4` (preload) with the
  fallback at `ui/craft_ritual.gd:52` (opened), `ui/reward_fly.gd:766` direct `play(self, q)` (opened
  :755-766), and the test at `tests/test_v8.gd:102-106` (opened). No other ui/scripts callers.
- **Why the gate is still closed (updated evidence):** the approved registry row still has no files —
  `data/audio/audio_events_v1.json:560-579` (`"status": "designed"` :571, `"files": []` :577, opened).
  Candidate files now exist in the *dev candidates* manifest
  (`data/audio/audio_candidates_dev.json:669-673`, opened) with oggs listed in
  `inventory/assets_files.txt:2035,2073-2074`, and `AudioDirector` defaults candidates on
  (`scripts/audio/audio_director.gd:6`, `:113`; `_clip` candidate selection :163-168; fallback only when the
  pool is empty :290-294, :334). But `docs/DECISIONS.md:2624-2625` (opened) says only user-approved sounds
  play in game and candidates play only via Dev Audio Lab / the `audio_candidates` setting, and that the
  sine cues leave “when approved counterparts arrive”. Whether the candidates-on default or the DECISIONS
  text is the intended shipping behaviour is **UNVERIFIED** — Claude must decide. Independently, the sine
  cues are still directly audible through `reward_fly.gd:766` (no registry event exists for it: search
  `reward\.land` in `game/data` → no matches), so deleting the file today silences reward landings and the
  candidates-off craft ritual fallback.
- **Exact change when (and only when) Claude opens the gate:**
  1. Promote approved files into `data/audio/audio_events_v1.json` for `craft.ritual` (non-empty `files` at
     :577, status no longer `designed`) — or record an explicit “silence by design” decision in DECISIONS.
  2. Add a `reward.land` registry row cloned from the `craft.ritual` shape (:560-579) in
     `data/audio/audio_events_v1.json` (and the candidates manifest if candidates remain a thing).
  3. `ui/reward_fly.gd:766`: replace `preload("res://ui/ritual_audio_v8.gd").play(self, q)` with
     `AudioDirector.emit_at(self, "reward.land", Vector3.INF, {"quality": q})` (keep the throttle/quality
     logic at :758-765; check `AudioDirector` preload/availability in that file first).
  4. `ui/craft_ritual.gd:52`: drop the `"fallback": func(): return RitualAudio.cue("common")` option and
     delete the preload at :4.
  5. Delete `ui/ritual_audio_v8.gd`.
  6. `tests/test_v8.gd:101-106`: replace the `RitualAudio.cue` loop with assertions that `craft.ritual` and
     `reward.land` resolve to non-empty streams through `AudioDirector` (or silence, per the decision in 1).
- **Save compatibility:** none (audio is presentation-only; `scripts/audio/audio_director.gd:1-2`).
- **Risk:** Medium (audio is host-verified only; `scripts/audio/audio_director.gd:69-76` mutes script runs).
  Headless tests cannot prove audibility — a host listening check is required and must be marked
  UNVERIFIED in the PR if skipped.
- **Test after (when gate opens):** `bash tests/run.sh -- --only audio_director` ;
  `bash tests/run.sh -- --only v8` ; `bash tests/python/run.sh` ; `python3 tools/verify_layout.py` ;
  `python3 tools/code_map.py` ; plus rendered/host audio check (`bash tests/rendered.sh` on a GPU host — a
  missing GPU is a host gate, not a pass). **Until then: no change in this batch.**

## B4-21 / LC-26 — Do not rename `*_v8` UI files (DROP stands)

- **Re-verification:** The five files are live (glob `game/ui/*v8*.gd` → `style_v8.gd`, `rune_offer_v8.gd`,
  `ritual_audio_v8.gd`, `card_v8.gd`, `arena_slot_v8.gd`). Search
  `style_v8\.gd|card_v8\.gd|arena_slot_v8\.gd|rune_offer_v8\.gd|ritual_audio_v8\.gd` in `game/ui` → 47
  matches (preload sites across the HUD — e.g. `ui/hud.gd:24`, `ui/craft_table.gd:12,14`,
  `ui/merchant_panel.gd:876,1468`). Renaming is pure churn with `.uid`-sidecar and missed-string-preload risk
  for zero behaviour gain, exactly as the plan judged.
- **Exact change:** none. Keep filenames and the `V8` local aliases.
- **Save compatibility / risk:** none / none.
- **Test after:** no change to test; optional sanity `bash tests/run.sh -- --only v8` ;
  `python3 tools/verify_layout.py`.

## B4-22 / N10 (missed, gated) — `ResponsiveRoot` / `AutoFitGridContainer` test-only containers

- Definitions: `ui/containers/responsive_root.gd:1-52` (`class_name ResponsiveRoot`, opened in full) and
  `ui/containers/auto_fit_grid.gd:1-57` (`class_name AutoFitGridContainer extends even_grid.gd`, opened).
  Search `ResponsiveRoot|responsive_root\.gd`: `game/ui` → definition only (:1); `game/scripts` → no matches;
  `game/tests` → only `tests/test_f2d_responsive_root.gd:3` (opened); `game/tools` → only the design doc
  `tools/asset_factory_2d/design_system/DESIGN_SYSTEM.md:73`. Same pattern for
  `AutoFitGridContainer|auto_fit_grid\.gd`: tests → only `tests/test_f2d_auto_fit_grid.gd:3` (opened).
  Scene check: `ResponsiveRoot|AutoFitGridContainer` in `game/main.tscn` and `game/ui/meta_menu.tscn` →
  no matches in each. The parent `EvenGrid` (`ui/even_grid.gd`) **is** live (`ui/hud_armory.gd:13,32,59,107`,
  `ui/hud_craft_page.gd:111`, `ui/merchant_panel.gd:323`) — only the subclass is unused.
  Counter-evidence to simple deletion: `DESIGN_SYSTEM.md:71-74` (opened) lists both as the runtime
  responsive containers under the adaptation order the `ResponsiveRoot` header repeats
  (`ui/containers/responsive_root.gd:3-4`). They read as built-for-future UI infrastructure with tests.
- **Exact change — only if Claude retires the responsive-container direction:**
  delete `ui/containers/responsive_root.gd`, `ui/containers/auto_fit_grid.gd`,
  `tests/test_f2d_responsive_root.gd`, `tests/test_f2d_auto_fit_grid.gd`; remove the “Runtime containers: …”
  sentence at `tools/asset_factory_2d/design_system/DESIGN_SYSTEM.md:73`; regenerate CODEMAP (the
  `ui/containers/` subdir is not in the `code_map.py` SECTIONS globs, `game/tools/code_map.py:22`, so expect
  no CODEMAP diff — verify with `git diff`). If Claude keeps the direction, the item closes as wontfix and
  the files stay with their tests.
- **Save compatibility:** none.
- **Risk:** Low if deleted with tests+doc together; Medium if deleted while a screen migration to these
  containers is planned (UNVERIFIED plan state — hence the gate).
- **Test after (only if gate opens):** `python3 tools/verify_layout.py` ; `python3 tools/code_map.py` ;
  `bash tests/run.sh -- --only v8` (responsive-root test file gone — confirm the runner no longer discovers
  it via `--only f2d_responsive_root` returning no tests, and record that explicitly rather than claiming a pass).

---

## Checked and deliberately NOT deleted (evidence for the implementer)

- **`Unlocks.filter`** (`scripts/unlocks.gd:279-292`) — live, despite a first-pass name search suggesting
  test-only. Search `unlocks\.filter` in `game/` → runtime callers at `scripts/packs.gd:43`,
  `scripts/bazaar_v3.gd:940,946,1308`, `scripts/structures.gd:717`, `scripts/artifacts.gd:518,555`,
  `scripts/merchants.gd:384,399,473,493`, `scripts/merchant_pools.gd:96`. Keep.
- **`SupportData.validate`** (`scripts/support/support_data.gd:146-169`, opened) — test-only
  (`tests/test_support_system.gd:162,187`) but it is the data-integrity oracle for every rune’s ally/enemy
  projection; deleting it deletes coverage, not runtime cost. Keep (or move the checks into the test if a
  future batch wants the runtime file leaner — not B4).
- **`StatusSkin.badges_of`** (`scripts/vfx/status_skin.gd:193-196`, opened; comment “tests / showcase”) —
  test-only accessor with 9 test calls (grep `badges_of` in `game/tests`). Keep as a test hook.
- **`EnemyLanes.motion_observer`** (`scripts/enemy_lanes.gd:34-35`, opened; “dormant during gameplay and CPU
  measurements”) — setter only in tests, no match in `game/ui`. Intentional invariant hook. Keep.
- **`Slots.allow_in_script`/`set_allow_in_script`** (`scripts/meta/slots.gd:14-24`, opened) — test-harness
  flag so script processes can exercise profile slots; no match in `game/ui`. Keep.
- **`Combat.intent_measure`** (`scripts/combat.gd:58`, opened) and **`audit_conv`/`conv_audit`**
  (`scripts/combat.gd:50-51`, opened) — always-false in shipped play but **tool-live**: setters in
  `tools/sandbox.gd:116` (audit) and the balance probes (grep `intent_measure` in `game/tools`), assertions
  in `tests/test_vn3_damage_ledger.gd` / `tests/test_artifacts_combat.gd:324,329`. Deleting either breaks
  the balance/sandbox tooling (Batch 3 territory). Keep in B4.
- **Extensibility registries** (`Combat.register_*` `scripts/combat.gd:105-118`;
  `Bodies.register_body/mechanic` `scripts/bodies.gd:119-136` per CODEMAP) — no runtime registrations
  (grep `register_payload|register_propagator|register_body|register_mechanic` in `game/scripts` → no
  registrations), but they are the tested plugin API (`tests/test_extensibility.gd` header :2-5) and
  Batch 5 LC-25 restructures the family registry around them. UNVERIFIED intent (plugin API vs dead weight)
  — keep in B4; LC-25 owns the decision.
- **`meta_trees_view` + non-v3 menu branches** (`ui/meta_menu.gd:198` TreesView selection, opened;
  `scripts/game.gd:225` `new_runs_v3` static, grep hit) — not dead: the fallback is the account tree for
  non-v3/script contexts (`tests/run_all.gd:80` sets `new_runs_v3 = fresh_run_v3`, default false under
  `--script`), and `ui/meta_trees_view.gd` is directly tested
  (`tests/test_ui_text_audit.gd:167-184` grep hits). This is Batch 5 LC-13’s territory (choose by save, not
  process static). Keep in B4.
- **Terrain legacy rebuild** (`scripts/world/terrain_view.gd:17-22` test flags, opened) — already Batch 5
  LC-14 (`inputs/REFACTOR_PLAN.md:142`). Not duplicated here.
- **`data/vfx_coverage_v1.json`** — no runtime loader (search `vfx_coverage` in `game/scripts`/`game/ui` →
  none), but it is a live test oracle (`tests/test_vfx_system.gd:32`) and doc source
  (`tools/vfx_coverage_matrix.py:44` grep hits). Keep.
- **Uber shader variants** (`uber_particle_mv.gdshader`, `uber_particle_mv_apb_depth.gdshader`, preloaded at
  `scripts/vfx/vfx_kit.gd:44,47`, selection at :1003-1009 opened) — **UNVERIFIED**: whether any recipe in
  `data/vfx_styles_v1.json` selects the mv/no-depth/non-apb or mv/depth/apb combos was not exhaustively
  counted in this audit. Do not delete either shader without first counting combos over
  `data/vfx_styles_v1.json` with a script (e.g. a `python3 -c` counter over every layer’s
  `shader`/`blend`/`depth_fade` triple) and recording the counts in the commit.
- **VFX `kit == null` legacy fallbacks** in `scripts/vfx.gd` — **UNVERIFIED**: `setup()` installs the kit
  unconditionally in game flow, but not every test/tool `VFX.new()` call site was audited for a missing
  `setup()`. Keep in B4.

## Final verification gates (whole batch, after B4-18; B4-19/20/22 only if their gates open)

From the game root:
`bash tests/run.sh` ; `bash tests/python/run.sh` ; `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` ;
`bash tools/import_check.sh` ; `python3 tools/verify_layout.py` ; `python3 tools/code_map.py`.
`bash tests/rendered.sh` (GPU suites) is a host gate — if no GPU is available, record NOT TESTED, never PASS.
Report exact totals from the last `N/M checks passed` line of each run’s own log (`game/CLAUDE.md:24-25`).

REPORT COMPLETE
