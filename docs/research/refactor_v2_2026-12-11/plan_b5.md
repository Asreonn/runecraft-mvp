# Refactor Plan — Batch 5 re-verification and implementation rewrite

Scope: every Batch 5 item of `inputs/REFACTOR_PLAN.md:128-149` (LC-05, LC-06, LC-08–LC-14, LC-18–LC-22, LC-24, LC-25),
re-verified against `./game` today, plus missed items found in Batch 5's scope (simplifications and `scripts/game.gd`
extractions, low/medium risk only, each with a protecting test). Binding rules: `game/AGENTS.md:3-6` (`docs/DECISIONS.md`
overrides older documents), `game/CLAUDE.md:53-55` (saves regenerate maps from seed + `campaign.run.modifiers`;
generator changes must be opt-in flags). This report is read-only w.r.t. `./game`; nothing was modified and no test was
run in this audit — every "green after change" statement below is a command to run, marked UNVERIFIED until run.

Staleness found up front (plan predates two merged fix rounds, visible in today's code):

- **Review-fixes round** (`game/tests/test_review_fixes.gd:38-40`, `212`): LC-13 is already implemented (see LC-13).
  `game.wave_clear_reward` now reads the current v3 tier (`game/scripts/game.gd:1685`); LC-10 must move it verbatim.
- **Effect-audit round, 11 Dec 2026** (comments at `game/scripts/game.gd:2394-2396`, `game/scripts/bazaar_v3.gd:961`):
  `body_range` now includes build-mod/terrain/ledger bonuses, and bazaar merchant-open types honour the declared
  merchant list. LC-08's replacement inherits the `body_range` bonuses for free; LC-18's data merge must keep every
  `config()` key (professions list included).
- **Line numbers moved everywhere.** `game/docs/CODEMAP.md:69` still lists `scripts/game.gd` as 3627 lines; the file
  actually ends at `game/scripts/game.gd:3726` (read to EOF). Re-grep before each step; do not trust plan line numbers.
- **78 work-copy deletions** (`inputs/decisions_01.md`–`decisions_10.md`, current state
  `inventory/work_copies_now.txt:1-31`): no Batch 5 item references `work/` paths, so nothing in Batch 5 is invalidated
  by the deletions. LC-18's old T-16 dependency note (tools importing `work/tower_forge/forge.py`) is Batch 3 scope
  (`inputs/REFACTOR_PLAN.md:97`) and is not carried into Batch 5.

Global rules for every item below: keep the saved-data shapes identical (ledger entries, `campaign.run["v3"]` keys,
settings file, merchant/offer blobs); regenerate CODEMAP after any file add/move/delete
(`python3 tools/code_map.py`); finish with `python3 tools/verify_layout.py`. GPU/rendered suites are host gates —
record NOT TESTED, never PASS, when no GPU is available (`game/AGENTS.md:92-94`).

## Summary table

| Order | ID | Title | Verdict today | Risk | Protecting tests (run after the step) |
|---:|---|---|---|---|---|
| 0 | LC-13 | Menu chooses v3 loading screen from the save | **ALREADY DONE** — no code change; verify only | — | `bash tests/run.sh -- --only review_fixes` |
| 1 | LC-05 | One ledger-multiplier reader (events + bazaar) | Still true; lines moved | Low | `--only events_v3`, `--only bazaar_v3` |
| 2 | LC-06 | Classic-wave fallback reuses `wave_gaps()` | Still true; fallback is test-selected, not dead | Low | `--only phase2_spawn`, `--only phase2_traits`, `--only waves`, `--only army_waves` |
| 3 | B5-N1 | One `ensure_v3_state(run)` helper (game/events/bazaar) — MISSED by plan | Present today (3 copies) | Low | `--only events_v3`, `--only bazaar_v3`, `--only v3_stats`, `--only save` |
| 4 | LC-20 | `merchant_pools.rune_quote` uses merged shop quote | Still true; claim in comment is false on roads maps | Medium | `--only merchant_pools`, `--only artifacts_transactions`, `--only merchant_categories`, `--only vn3_merchant_offers`, `bash tests/python/run.sh` |
| 5 | LC-08 | `build_range()` bot facade uses current body API | Still true | Medium | `--only towers`, `--only tower_bodies`, sandbox smoke |
| 6 | LC-22 | Body-range tooltip 3.5→4.0 + formatter centralisation | Still true | Low | `--only d3_tooltips`, `--only descriptions_current`, `--only locale`, `--only v8`, `--only i18n` |
| 7 | LC-19 | Delete bazaar consumable *creation* data only | Still true; deliver/migration branches must stay | Low | `--only bazaar_v3`, `--only events_v3` |
| 8 | LC-18 | Bazaar consumes one merchant data file | Still true (v3+v4 loaders) | Medium | `--only bazaar_v3`, `--only pack_bands`, `--only faith_tree_v3`, `python3 tests/python/test_faith_tree.py`, `bash tests/python/run.sh` |
| 9 | LC-21 | One artifact-catalog direction (i18n leaf) | Still true; dynamic `load()` edge regressed | Medium | `--only artifact_texts`, `--only i18n`, `--only artifacts`, `--only v3_artifacts`, `--only locale` |
| 10 | LC-25 | `rune_lib` no longer preloads `combat` (family registry leaf) | Still true | Medium | `--only extensibility`, `--only crafting_v4`, `--only rune_vnext`, `--only wind_rune`, `--only review_fixes`, `bash tests/python/run.sh` |
| 11 | LC-14 | Terrain legacy rebuild out of production `terrain_view.gd` | Still true; probe/check.sh consequences added | Medium | `--only terrain_rebuild`, `--only terrain_gpu`, `bash tools/terrain_rebuild_check.sh` |
| 12 | LC-11 | Extract run-v3 state helpers from `game.gd` | Still true; `_range_edge` excluded (display, not state) | Medium | `--only v3_stats`, `--only v3_seals`, `--only run_v3_flow`, `--only run_v3_live`, `--only bazaar_v3`, `--only events_v3`, `--only v3_terrain`, `--only review_fixes` |
| 13 | LC-12 | Dev-map setup → `DevSession`; audio beds → `AudioDirector` | Still true | Low | `--only dev_mode`, `--only audio_director`, `--only telemetry` |
| 14 | LC-09 | Extract build/ghost/indicator controller | Still true, **state-ownership correction** (vars stay on `game`) | Medium | `--only api`, `--only qol`, `--only tutorial_v1`, `--only ownership` |
| 15 | LC-10 | Extract wave planning + spawn from `game.gd` | Still true, **state-ownership correction** (vars stay on `game`; `_waves` stays) | Medium | `--only waves`, `--only army_waves`, `--only enemy_flow`, `--only phase2_spawn`, `--only economy_v2`, `--only spawn_mix`, `--only campaign`, `--only enemy_camps` |
| 16 | B5-N2 | Extract targeting-policy block from `game.gd` — MISSED | Present today (~100 lines) | Low–Medium | `--only meta_targeting`, `--only meta_poison`, `--only loop_v2`, `--only spec_v3_effects` |
| 17 | B5-N3 | Extract settings apply from `game.gd` — MISSED | Present today | Low–Medium | `--only dev_mode`, `--only ui_motion`, `--only run_log`, `--only audio_director`, `--only visual_v1` |
| 18 | B5-N4 | Extract enemy lifecycle (`_cleanup_dead`/`_leak`) — MISSED | Present today | Medium | `--only director_v1`, `--only field_events`, `--only enemy_lanes`, `--only telemetry`, `--only roads_v1`, `--only enemy_flow` |
| 19 | LC-24 | `craft_table` buttons/status via `hud_widgets` | Still true, **NEEDS-CLAUDE gate stands** (design ownership) | Low (code) / gated | `--only v8`, `--only crafting_v4`, `--only craft`, `--only qol`, `--only hud_al`; rendered UI gate UNVERIFIED |

Apply in this order, one session per row, tests after each row. LC-06 before LC-10 (same functions); B5-N1 before
LC-11 (LC-11's moved `v3_state` calls the helper); LC-19 before LC-18 (same data file); LC-22 before LC-21 is
preferred (both touch `ui/i18n.gd`, different regions); LC-24 last and only after Claude approves the component
equivalence (plan verdict NEEDS-CLAUDE, `inputs/REFACTOR_PLAN.md:148`; design is Claude's alone,
`game/AGENTS.md:61-63`).

---

## 1. LC-05 — one ledger-multiplier reader

- **Verdict:** still true, lines moved. `ledger_mult` at `game/scripts/events.gd:333-344`; duplicate `_ledger_mult`
  at `game/scripts/bazaar_v3.gd:536-547`. Both preload `run_v3.gd` already
  (`game/scripts/events.gd:10`, `game/scripts/bazaar_v3.gd:6`).
- **Searches run:** `ledger_mult|_ledger_mult|ledger_take` in `game/scripts` → definitions above plus production
  *callers* of `events.ledger_mult` (`game/scripts/combat.gd:267,269`, `game/scripts/game.gd:1690,2209,2221,2231,3497`,
  `game/scripts/enemy_camps.gd:370,409`) and bazaar-internal callers
  (`game/scripts/bazaar_v3.gd:449,456,876`). Same pattern in `game/tests` → only `game/tests/test_events_v3.gd`
  (20 hits, e.g. `:249,254,297-310,447`). No other reader exists.
- **Exact change:**
  1. In `game/scripts/run_v3.gd`, after `active()` (`:20-21`) add:
     ```gdscript
     ## Product of active ledger multipliers for `axis` over a saved ledger array (events + bazaar share this).
     static func ledger_mult_in(entries: Array, axis: String) -> float:
     	var m := 1.0
     	for raw in entries:
     		if not raw is Dictionary:
     			continue
     		var entry: Dictionary = raw
     		var params: Dictionary = entry.get("params", {}) if entry.get("params") is Dictionary else {}
     		if bool(params.get("starts_next_map", false)):
     			continue
     		if str(params.get("axis", "")) == axis and params.has("mult"):
     			m *= float(params.get("mult", 1.0))
     	return m
     ```
     (Defensive `params` read from bazaar's version; `float(params.get(...))` from events'.)
  2. `game/scripts/events.gd:333-344`: replace the body of `ledger_mult(axis)` with
     `return RunV3.ledger_mult_in(ledger(), axis)`. Keep `ledger()` (`:324-328`), `ledger_delta` (`:348-354`) and
     `ledger_take` (`:357-368`) untouched (tests use them; `ledger_take` is destructive and must not replace reads).
  3. `game/scripts/bazaar_v3.gd:536-547`: replace `_ledger_mult` body with
     `return RunV3.ledger_mult_in(_ledger(), axis)`. Keep `_ledger()` (`:525-533`) — bazaar fixtures enable v3 after
     `_ready`, so delegating to `game.events` would break them; the shared helper reads the same array instead.
- **References to update:** none (both public names keep signatures).
- **Save impact:** none. Saved ledger shape unchanged; both readers already iterate `campaign.run["v3"]["ledger"]`.
- **Risk:** Low. Pure function over the same array.
- **Verify:** `bash tests/run.sh -- --only events_v3`; `bash tests/run.sh -- --only bazaar_v3`;
  `python3 tools/verify_layout.py`. (`bash tests/python/run.sh` and `python3 tools/code_map.py` not needed: no Python
  file and no mapped file added/removed — `run_v3.gd` is mapped, but only a static is added inside an existing file;
  regenerate CODEMAP anyway if its API list changes.)

## 2. LC-06 — classic-wave fallback reuses `wave_gaps()`

- **Verdict:** still true. `wave_gaps(n,size)` at `game/scripts/game.gd:1786-1797`; the authored fallback inside
  `wave_schedule` at `game/scripts/game.gd:1914-1952` recomputes the same `minf(inner,cap)` per kind
  (`:1935-1936,1944,1948`) and appends a distinct boss gap `cap` (`:1951`).
- **Not dead (verified):** shipped spec enables templates (`game/data/rune_mechanics_v1.json:5374-5375`, both `true`),
  but `game/tests/test_phase2_spawn.gd:7` and `game/tests/test_phase2_traits.gd:33` set both flags `false`
  (grep `use_camp_templates|enemy_system_v2` in `game/tests` → those two files plus
  `game/tests/test_phase2_camp_contract.gd:23` setting it `true`, and
  `game/tests/fixtures/combo_perf_stream.json:48-49`). Do not delete the fallback or the flags.
- **Exact change** in `game/scripts/game.gd` fallback only:
  1. Delete `:1931-1936` (`rule` packs lookup, `inner`, `cap`) and the `var gaps := []` at `:1939`.
  2. Delete `gaps.append(minf(inner, cap))` at `:1944` and the whole sequence-rebuild gap block `:1947-1948`
     (`gaps.clear()` + append loop). Keep kind construction exactly: blocks loop `:1941-1943`,
     `if formation == "sequence": kinds = planned` (`:1945-1946`).
  3. Replace `:1949-1952` with:
     ```gdscript
     	var gaps := wave_gaps(n, kinds.size())
     	if campaign.boss_wave(n):
     		kinds.append("boss")
     		gaps.append(float(army.get("gap_cap", ARMY_MAX_GAP)))
     	return campaign.schedule(n, kinds, gaps)
     ```
     Boss gap stays `cap`, not `minf(inner,cap)` — `campaign.schedule`
     (`game/scripts/world/campaign.gd:38-54`) emits the boss once (UNMULT_KINDS) with `gaps[boss_index]`, so this
     preserves the trailing gap exactly. `wave_gaps` already applies `minf(inner, cap)` (`:1796`).
- **References:** none outside `wave_schedule` itself.
- **Save impact:** none — output gaps are value-identical by construction (classic saves regenerate the same
  schedule). No generator flag touched.
- **Risk:** Low. Only the boss trailing gap differs from a naive `wave_gaps` call; handled above.
- **Verify:** `bash tests/run.sh -- --only phase2_spawn`; `--only phase2_traits`; `--only waves`;
  `--only army_waves`; `--only campaign`; `python3 tools/verify_layout.py`.

## 3. B5-N1 (MISSED) — one `ensure_v3_state(run)` helper

- **Verdict:** three copies exist today. `game.v3_state()` ensures `campaign.run["v3"]` + defaults
  (`game/scripts/game.gd:1451-1458`); `events._ensure_v3_state()` ensures `v3` + `ledger` with a null-game fallback
  (`game/scripts/events.gd:992-1003`); `bazaar._ledger()` ensures `v3` + `ledger`, returning a throwaway `[]` when
  there is no campaign (`game/scripts/bazaar_v3.gd:525-533`).
- **Searches run:** `func _ensure_v3_state|_ensure_v3_state()` in `game/scripts/events.gd` → definition `:992` and
  8 internal callers (`:63,299,325,1025,1032,1041,1051,1094,1359` — grep output). `Events.new(` in
  `game/scripts` → only `game/scripts/game.gd:443` (`new(self)`), so the null-game fallback is defensive only;
  tests construct with a real game (`game/tests/test_events_v3.gd:7-11`).
- **Exact change:**
  1. Add to `game/scripts/run_v3.gd` (next to `active()`/`enabled()`, `:20-25`):
     ```gdscript
     ## The run's v3 state dict inside `run`, created on demand (one ensure path for game/events/bazaar).
     static func ensure_state(run: Dictionary, with_defaults := false) -> Dictionary:
     	if not run.get("v3") is Dictionary:
     		run["v3"] = {}
     	var v: Dictionary = run["v3"]
     	if not v.get("ledger") is Array:
     		v["ledger"] = []
     	if with_defaults:
     		for key in ["seal_add", "start_tier", "introduced"]:
     			if not v.has(key): v[key] = 0
     		if not v.get("intro") is Dictionary: v["intro"] = {}
     	return v
     ```
  2. `game/scripts/game.gd:1452-1458`: `v3_state()` becomes
     `return RunV3.ensure_state(campaign.run, true)` — identical keys created, identical mutation-on-read.
  3. `game/scripts/events.gd:992-1001`: keep the null-game guard and `_fallback_v3` (`:1003`); the happy path becomes
     `return RunV3.ensure_state(game.campaign.run)`. Guard condition (`:993`) unchanged.
  4. `game/scripts/bazaar_v3.gd:525-533`: keep both early returns (`game == null`/no campaign → `[]`); happy path
     becomes `return RunV3.ensure_state(game.campaign.run).ledger` — note: this now always creates `ledger` where
     the old code did too (`:531-532`), so no shape change. `_state()` (`:926-928`) already routes through `_ledger()`.
- **References to update:** none (signatures unchanged). `RunV3` is already preloaded by all three files.
- **Save impact:** none — same dict, same keys, same on-read creation. Old saves without `v3` still get it created
  exactly as today.
- **Risk:** Low. The only behavioural surface is which keys exist after a read; preserved above.
- **Verify:** `bash tests/run.sh -- --only events_v3`; `--only bazaar_v3`; `--only v3_stats`; `--only save`;
  `python3 tools/verify_layout.py`.

## 4. LC-20 — `merchant_pools.rune_quote` must use the merged shop quote

- **Verdict:** still true, and its comment is false on roads maps. Duplicate at
  `game/scripts/merchant_pools.gd:105-115` reads `game.spec.economy.shop` directly (`:108`), skipping the roads-v2
  merge in `Economy._shop()` (`game/scripts/economy.gd:28-38`, key list `:34`), the `game.combine_fee` multiplier
  (`game/scripts/game.gd:3336-3337`, via `v3_artifacts.combine_fee_mult`), while claiming "Exactly the native
  buy/combine quote" (`game/scripts/merchant_pools.gd:103-104`).
- **Searches run:** `rune_quote` in `game/scripts` → definition `merchant_pools.gd:105`, internal use `:99`, and
  `game/scripts/merchants.gd:841,846` (price conversion + `price_for`). In `game/tests` →
  `game/tests/test_merchant_pools.gd:23`, `game/tests/test_artifacts_transactions.gd:27`,
  `game/tests/test_vn3_merchant_offers.gd:78`. (The Python namesakes in
  `game/tools/structure_value.py:83-93` and `game/tests/python/test_structure_value.py:99-102` are a deliberately
  uncursed, stateless proxy — its docstring at `structure_value.py:96` says so — and are **not** part of this item.)
- **Exact change:**
  1. Add to `game/scripts/economy.gd` after `rune_grade_cost` (`:70-81`):
     ```gdscript
     ## Pre-discount native quote for a grade-g rune: sequential G1 prices over the merged shop (`_shop()`) plus
     ## every combine fee. Callers apply artifact/merchant discounts themselves; never mutates `rune_buys`.
     func raw_rune_grade_cost(rid: String, grade: int) -> int:
     	var s := _shop()
     	var base := float(game.spec.economy.rune_buy_g1_mana[game.spec.runes[rid].buy])
     	var k := float(rune_buys.get(rid, 0.0))
     	var copies := 1 << maxi(0, grade - 1)
     	var total := 0
     	for i in copies:
     		total += roundi(base * minf(pow(float(s.get("rune_price_growth", 1.0)), k + i), float(s.get("rune_price_max_mult", 1.0))))
     	return total + combine_fees(grade)
     ```
     `combine_fees` (`:85-89`) already routes through `game.combine_fee`; on a classic fixture (multiplier 1.0) the
     sum equals the old inline loop (`merchant_pools.gd:113-114`) — proven by `test_merchant_pools.gd:18-35`, which
     compares the quote against real buy/combine operations.
  2. `game/scripts/merchant_pools.gd:105-115`: replace the body with
     `return game.economy.raw_rune_grade_cost(str(item.rune), int(item.grade))`. Keep the doc comment, corrected to
     "pre-discount quote over the merged shop".
  3. Do **not** route through `rune_grade_cost`/`rune_cost`: those apply `artifacts.merchant_price`, structures
     modifier and run-v3 `income_scale` (`economy.gd:57-59`), which `merchants.price_for` already applies once
     (`merchants.gd:844-846`) — double-applying breaks `game/tests/test_artifacts_transactions.gd:27-29`
     (asserts the C02 discount applies exactly once on top of `rune_quote`).
- **References to update:** none (signature preserved; `merchants.gd:841,846` unchanged).
- **Save impact:** saved offer *prices* in blobs are data and are not rewritten; but `merchants.price_for` recomputes
  rune offers from `rune_quote` (`game/scripts/merchants.gd:846`), so on roads-v2 maps a restored rune offer can
  reprice to the (correct) merged-shop value. That is the bug being fixed; no blob becomes invalid.
- **Risk:** Medium. On roads maps the raw quote changes where `camps_v2.economy` overrides shop keys — intended.
  Rounding: per-copy `roundi` matches the old loop and `rune_cost`'s sequential pricing.
- **Verify:** `bash tests/run.sh -- --only merchant_pools`; `--only artifacts_transactions`;
  `--only merchant_categories`; `--only vn3_merchant_offers`; `--only loop_v2`; `bash tests/python/run.sh`;
  `python3 tools/verify_layout.py`.

## 5. LC-08 — `build_range()` bot facade points at bodies

- **Verdict:** still true. `build_range` at `game/scripts/game.gd:2382-2383` fabricates a legacy item
  (`Towers.roll_stats(seed_value, next_tid, "common")`), while `try_build` actually places the mapped G1 body
  (`game/scripts/game.gd:2495`). `body_range` (`:2386-2402`) now also applies build-mod/terrain/ledger bonuses
  (effect-audit comment `:2394-2396`), so routing through it keeps bot previews equal to placed towers.
- **Searches run:** `build_range|chosen_class` in `game/tools` → bot callers
  `game/tools/craft_value_v2.gd:119`, `game/tools/craft_target.gd:145`, `game/tools/econ_bot.gd:251`,
  `game/tools/persona_bot.gd:353`, `game/tools/profile_bot.gd:671,775` (writers of `chosen_class` at
  `craft_value_ab.gd:139`, `craft_value_v2.gd:213`, `craft_target.gd:200`, `econ_bot.gd:279`,
  `persona_bot.gd:292,360-362`, `persona_crafter_v2.gd:192,198`, `profile_bot.gd:164,700`). In `game/scripts` →
  `chosen_class` also round-trips in saves: declaration `game/scripts/game.gd:135`, write
  `game/scripts/save_system.gd:57`, restore `:546`, validation `game/scripts/save_codec.gd:77-79,159,644`.
  `roll_stats` in `game/` (scripts+tests+tools) → still has other callers
  (`game/tools/sandbox.gd:394`, `game/tests/test_towers.gd:37-38,86,107,121,134,169`,
  `game/tests/test_save.gd:171,229`, `game/tests/test_merchants.gd:171`, `game/tests/test_camp_spacing.gd:55`), so
  `Towers.roll_stats` (`game/scripts/towers.gd:38-44`) is **not** deleted here — that is Batch 4 LC-07's step 5.
- **Exact change:** replace `game/scripts/game.gd:2382-2383` with:
  ```gdscript
  func build_range(c: Vector2i) -> float:
  	return body_range({"tower": str(Bodies.data().legacy_class_map.get(chosen_class, "hunter")), "grade": 1}, c)
  ```
  The item is a v2 body (`is_v2_body`: `game/scripts/towers.gd:95-96`), so `body_range` skips the legacy rolls branch
  (`game/scripts/game.gd:2392-2393`) and returns `tower_range(level)` + the same bonuses a placed G1 body gets from
  `Tower.range_tiles` (`game/scripts/tower.gd:289-299`). Keep `chosen_class`, `try_build`, `buy_base_tower*`
  (`game/scripts/game.gd:2463-2470`) and `can_place` unchanged — they are the documented bot API and the save field.
- **References to update:** none (bots keep calling `game.build_range(cell)` / setting `game.chosen_class`).
- **Save impact:** none. `chosen_class` save key/validation untouched.
- **Risk:** Medium-low. Bot placement reach changes from legacy-rolled range to true body range (the class→body map
  is `game/data/tower_bodies_v2.json:562-569`); bot outcomes may shift — expected. Pre-placement preview still lacks
  supporter-granted `support.range_add` (`tower.gd:296-297`), which `body_range` never included; not a regression.
- **Verify:** `bash tests/run.sh -- --only towers`; `--only tower_bodies`;
  `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json`;
  `python3 tools/verify_layout.py`.

## 6. LC-22 — body range tooltip (3.5 → 4.0) + number formatters

- **Verdict:** still true. `body_range_tiles` fallback `3.5` at `game/ui/merchant_skin.gd:45-56`; runtime base range
  is `spec.reference.tower_range_tiles` (`game/scripts/game.gd:823-824`, value `4.0` at
  `game/data/rune_mechanics_v1.json:20`), used by `Tower.range_tiles` (`game/scripts/tower.gd:289-299`).
  **Searches run:** `"range"\s*:|"range_add"\s*:` in `game/data/tower_bodies_v2.json` → one hit, nested mechanic
  value at `:101` (inside `values`, not top-level `d.has("range")`); no top-level `range_add`. `"coverage"` in
  `game/data/supporter_bodies_v1.json` → all 14 supporters carry `r`/`link_r`/`partner_r` (`:9,16,23,30,37,44,51,58,65,72,79,86,93,100`),
  so `SupportData.reach` (`game/scripts/support/support_data.gd:45-50`) equals today's supporter branch; only the
  no-coverage fallback changes (3.0 → truthful 0.0). `body_range_tiles` in `game/` → definition plus callers
  `game/ui/merchant_skin.gd:125` and `game/ui/hud_tooltip.gd:170` only.
- **Exact change:**
  1. `game/ui/merchant_skin.gd:45-56`: replace with spec-sourced attacker range (static cache, loaded once):
     ```gdscript
     static var _range_tiles_cache := -1.0

     static func body_range_tiles(id: String) -> float:
     	var Bodies := preload("res://scripts/bodies.gd")
     	if Bodies.role(id) == "supporter":
     		return preload("res://scripts/support/support_data.gd").reach(id)
     	if _range_tiles_cache < 0.0:
     		var spec: Dictionary = preload("res://scripts/data_override.gd").load_json("res://data/rune_mechanics_v1.json")
     		_range_tiles_cache = float(spec.reference.tower_range_tiles)
     	return _range_tiles_cache
     ```
     (No `reference` key exists in `Bodies.data()` — grep `reference|tower_range` in
     `game/data/tower_bodies_v2.json` → no matches — so the spec file is the source. `DataOverride` keeps parity
     with `game.spec` under a balance override.)
  2. Formatters — add to `game/ui/i18n.gd` next to `_fmt_param` (`:24-26`):
     ```gdscript
     ## Trimmed decimal, TR comma when lang is tr. `signed` keeps an explicit + on positives.
     static func fmt(value: float, decimals := 3, signed := false) -> String:
     	var out := (("%+." + str(decimals) + "f") % value if signed else ("%%.%df" % decimals) % value).rstrip("0").rstrip(".")
     	if out == "" or out == "-0" or out == "+0": out = "0"
     	return out.replace(".", ",") if lang == "tr" else out


     static func fmt_fixed(value: float, decimals := 1) -> String:
     	var s := ("%%.%df" % decimals) % value
     	return s.replace(".", ",") if lang == "tr" else s
     ```
     Then: `_fmt_param` (`i18n.gd:24-26`) becomes `return fmt(value, 3)`;
     `MerchantSkin.number` (`game/ui/merchant_skin.gd:31-36`) keeps its integer fast-path (`:32-34`) and delegates
     the rest: `return T.fmt(value, 2, signed)`;
     `exact_number` (`:38-42`) becomes `return T.fmt(value, 4)`;
     `RU.fmt_dec` (`game/ui/rune_ui.gd:580-582`) becomes `return T.fmt_fixed(x, decimals)` (`T` already preloaded at
     `rune_ui.gd:10`). `fmt` is value-identical to all three trimmed formatters, including the `-0 → 0` guard
     (`merchant_skin.gd:40`) and signed rendering (`:35`).
- **References to update:** none — all four public names keep signatures (29 `fmt_dec` call sites in `game/ui`
  unchanged; grep `fmt_dec` in `game/ui` → definition `rune_ui.gd:580` + callers listed in audit).
- **Save impact:** none (display only).
- **Risk:** Low. Tooltip attacker range becomes 4.0 (intended correction; `hud_tooltip.gd:170` and
  `merchant_skin.gd:125` both read it). Formatter outputs must stay byte-identical — the listed tests cover
  EN/TR text.
- **Verify:** `bash tests/run.sh -- --only d3_tooltips`; `--only descriptions_current`; `--only locale`;
  `--only v8`; `--only i18n`; `python3 tools/verify_layout.py`.

## 7. LC-19 — delete bazaar consumable *creation* data only

- **Verdict:** still true. Creation keys: `game/data/merchants_v3.json:17` (`catalogue.start_consumables`),
  `:23` (`line_stock.consumable`), `:142-151` (`prices.consumables.graft_coupon`).
- **Searches run:** `consumable|graft_coupon` in `game/scripts` → only legacy/deliver branches
  (`game/scripts/bazaar_v3.gd:1222,1291,1295`), locale names (`game/scripts/locale/en.json:3405`,
  `tr.json:3405`), the events-ledger coupon (`game/scripts/events.gd:22,787,1499,1631`,
  `game/scripts/game.gd:1588-1604`) — no creation path. `_restock` (`game/scripts/bazaar_v3.gd:993-1034`) matches
  only body/rune/pack/gamble/exchange/heal/dismantle (`:1007-1030`); `_price` has no consumable branch
  (`:864-899`); `catalogue()` (`:717-722`) never reads the three data keys. In `game/tests` →
  only the events-ledger coupon (`game/tests/test_events_v3.gd:244,255-256`).
- **Exact change:** delete the three data keys in `game/data/merchants_v3.json` (`:17`, `:23`, and the
  `prices.consumables` block `:142-151`). **Keep in code:** `_can_deliver` consumable branch
  (`game/scripts/bazaar_v3.gd:1291-1295`), `_migrate_v3` consumable refund (`:1222-1224`), `LEGACY_TYPES` (`:15`),
  and the UI castle-repair skips (`game/ui/merchant_panel.gd:732,1357,1630`) — old bazaar blobs can still carry
  consumable lines, and `_can_deliver` is the deliverability guard for them.
- **References to update:** none (no reader of the deleted keys exists).
- **Save impact:** none for saved blobs (they carry their own lines; migration/refund paths kept). New runs simply
  never create consumable lines — they never did.
- **Risk:** Low.
- **Verify:** `bash tests/run.sh -- --only bazaar_v3`; `--only events_v3`; `python3 tools/verify_layout.py`.

## 8. LC-18 — bazaar consumes one merchant data file

- **Verdict:** still true. Two loaders: `cfg()`/`PATH` (`game/scripts/bazaar_v3.gd:4,37-41`) and
  `config()`/`V4_PATH` (`:5,614-617`), separate statics `_cfg`/`_v4` (`:17-18`).
- **Collision audit (files read in full):** `game/data/merchants_v3.json` (299 lines) vs
  `game/data/merchants_v4.json` (111 lines). Only shared top-level keys are `version` (both 1) and `merchant`.
  Inside `merchant`: shared keys `base_count` (1) and `buy_once_mult` (1.25) have **identical values** in both
  files (`merchants_v3.json:216-218`, `merchants_v4.json:37-39`); v3-only: `start_map`, `products_per_merchant`,
  `open_trade_stones`, `types`, `always_open_types`, `buy_once_only_types`; v4-only: `resident_capacity`,
  `trader_free_opens`. All other v4 top keys (`price_scale_per_map`, `rune_price_decay_keep`, `castle`,
  `professions`, `gamble`) are new. Deep-merge is therefore lossless.
- **Searches run:** `merchants_v4|merchants_v3|MERCH3|MERCH4` in `game/tools` →
  `game/tools/balance_calc/model.py:28-29` (loads both), `game/tools/balance_calc/run_calc.py:72,78,81,82`
  (reads `M.MERCH4[...]`/`M.MERCH3[...]`), `game/tools/work_gate.py:17` (name in a skip-list, not a loader).
  In `game/tests` → `game/tests/test_pack_bands.gd:3` (comment only) and
  `game/tests/python/test_faith_tree.py:190` (reads v3 `merchant.types`). In `game/docs` →
  `game/docs/DECISIONS.md:3102`, `game/docs/design/MERCHANTS_V4.md:24,136` (historical/design references).
  External `config()` caller: `game/ui/merchant_panel.gd:720`.
- **Exact change:**
  1. Merge `merchants_v4.json` into `game/data/merchants_v3.json`: add its top-level keys; deep-merge `merchant`
     (v3 keys + `resident_capacity`, `trader_free_opens`; shared keys keep their identical values). Keep the
     filename `merchants_v3.json`. Diff the merged file key-by-key against both originals before deleting anything.
  2. Delete `game/data/merchants_v4.json`.
  3. `game/scripts/bazaar_v3.gd`: delete `V4_PATH` (`:5`) and `static var _v4` (`:18`); `config()` (`:614-617`)
     becomes `return cfg()` (keeps the public name for `merchant_panel.gd:720` and all internal callers —
     zero call-site churn). `reset_cfg()` (`:44-45`) already clears only `_cfg`; now sufficient.
  4. `game/tools/balance_calc/model.py:29`: `MERCH4 = load("merchants_v4.json")` →
     `MERCH4 = load("merchants_v3.json")` (the merged file carries both key sets, so `run_calc.py:72,81,82` reads
     unchanged).
  5. Docs: update the two path mentions in `game/docs/design/MERCHANTS_V4.md:24,136` to
     `merchants_v3.json (merged from merchants_v4.json)`. Leave `game/docs/DECISIONS.md:3102` (dated record).
- **Save impact:** none. Data reloads per run; saved bazaar blobs and `_migrate_v3`/`LEGACY_TYPES` untouched.
  (V1/V2 merchants in `game/scripts/merchants.gd`/`merchant_pools.gd` are a different system and stay — the plan's
  "do not remove V1/V2 merchants" guard.)
- **Risk:** Medium. A missed colliding key silently changes prices/professions; mitigated by the key-by-key diff
  and the identical-value collisions above.
- **Verify:** `bash tests/run.sh -- --only bazaar_v3`; `--only pack_bands`; `--only faith_tree_v3`;
  `python3 tests/python/test_faith_tree.py`; `python3 tests/python/test_balance_calc.py`;
  `bash tests/python/run.sh`; `python3 tools/verify_layout.py`.

## 9. LC-21 — one artifact-catalog direction (i18n stays a leaf)

- **Verdict:** still true. Three loaders: `game/scripts/artifacts.gd:22-28` (`data()`, merges v3 rows),
  `game/scripts/artifact_effects.gd:26-29` (`data()`, base file only, `DATA_PATH` at `:3`), and per-call dynamic
  loads in `game/ui/i18n.gd:54,60-61`. Cycle edge: `artifacts.gd:8` preloads `i18n.gd`, while `i18n.gd` dynamically
  loads `artifacts.gd`/`spec_effects.gd` on every artifact-string call.
- **Searches run:** `artifacts_v1.json|artifacts_v3.json` in `game/scripts` → only the loaders above
  (`artifacts.gd:24`, `artifact_effects.gd:3`, `v3_artifacts.gd:5`). `preload("res://ui/i18n` /
  `preload("res://scripts/artifacts` in `game/scripts` → `artifacts.gd` does **not** preload
  `artifact_effects.gd` (grep `artifact_effects` in `game/scripts/artifacts.gd` → no hits; the grep output lists
  only `combat.gd:17` and `combat_statuses.gd:7` preloading it), so `artifact_effects → artifacts` creates no cycle.
  `reset_catalog|reset_cfg` in `game/tests` → no matches (no test depends on cache resets).
- **Exact change:**
  1. `game/scripts/artifact_effects.gd`: delete `DATA_PATH` (`:3`) and `_data` (`:4`); `data()` (`:26-29`) becomes
     `return preload("res://scripts/artifacts.gd").data()`. Note the one behaviour delta: `artifacts.data()` honours
     `DataOverride` (`game/scripts/data_override.gd:13-33`, headless-script-runs only) and merges v3 rows — under
     the override env the combat params now match the catalog (previously bypassed); with no env, v3-only ids still
     resolve via `param_override` in `param()` (`artifact_effects.gd:38-40`) exactly as today.
  2. `game/ui/i18n.gd`: add a process-static cache built from the JSON files directly (no script loads):
     ```gdscript
     static var _artifact_params: Dictionary = {}   # id -> params (grants_effect params already substituted)
     static var _artifact_effects: Dictionary = {}  # id -> grants_effect id

     static func _artifact_cache() -> void:
     	if not _artifact_params.is_empty():
     		return
     	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/artifacts_v1.json"))
     	for aid in base.get("artifacts", {}):
     		var row: Dictionary = base.artifacts[aid]
     		_artifact_params[aid] = (row.get("params", {}) as Dictionary).duplicate(true)
     		_artifact_effects[aid] = str(row.get("grants_effect", ""))
     	var v3: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/artifacts_v3.json"))
     	for group in ["new", "start"]:
     		for aid in v3.get(group, {}):
     			if not _artifact_params.has(aid):   # base wins, as in artifacts.gd:27 / v3_artifacts rows (new/start only)
     				_artifact_params[aid] = ((v3[group][aid] as Dictionary).get("params", {}) as Dictionary).duplicate(true)
     	var reg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/meta/meta_registry_v1.json"))
     	var by_effect := {}
     	for r in reg.get("nodes", []):
     		if str(r.get("tree", "")) == "specialization" and str(r.get("effect_id", "")) != "" and not by_effect.has(str(r.effect_id)):
     			by_effect[str(r.effect_id)] = (r.get("params", {}) as Dictionary).duplicate(true)
     	for aid in _artifact_effects:
     		var eff := _artifact_effects[aid]
     		if eff != "" and by_effect.has(eff):
     			_artifact_params[aid] = by_effect[eff]
     ```
     (Registry first-wins logic mirrors `SpecEffects._reg()` at `game/scripts/meta/spec_effects.gd:27-35`; v3 row
     groups mirror `V3Artifacts.catalogue_rows()` at `game/scripts/v3_artifacts.gd:18-26` — `keep` rows are
     intentionally excluded because kept ids exist in base.) Replace `i18n.gd:52-61`'s catalog/effect loads with
     `_artifact_cache()` + cache reads; keep `_fmt_param` delegation from LC-22 and the `%`-param fill loop
     (`:62-68`) unchanged.
- **Dependency order after:** `i18n` (data files only) ← `artifacts` ← `artifact_effects`. One direction only.
- **Save impact:** none (text/lookup only; catalog content identical).
- **Risk:** Medium. `t()` for artifact keys is called from statics without a game — cache must not depend on game
  state (it doesn't). Merge order (base wins) preserved.
- **Verify:** `bash tests/run.sh -- --only artifact_texts`; `--only i18n`; `--only artifacts`;
  `--only v3_artifacts`; `--only locale`; `bash tests/python/run.sh`; `python3 tools/verify_layout.py`.

## 10. LC-25 — family registry leaf (break `rune_lib → combat` preload)

- **Verdict:** still true. `game/scripts/rune_lib.gd:16` preloads `combat.gd`; its only use is
  `Combat.has_family` at `:118` (**search:** `Combat\.|combat\.gd` in `rune_lib.gd` → exactly those two hits).
  Family lists live at `game/scripts/combat.gd:21-25`, custom registry at `:27`, `has_family` at `:101-102`,
  dispatch reads at `:457,459,691,813`; the propagator handler table is separate
  (`game/scripts/combat_propagators.gd:13,17,21,25`, dispatch read `:125`).
- **Searches run:** `has_family|register_payload|register_propagator|unregister_*` in `game/` (scripts/tests/tools)
  → public API callers `game/tests/test_extensibility.gd:71,75,203-204`,
  `game/tests/test_wind_rune.gd:215,225`, `game/tests/test_review_fixes.gd:95,102`; definitions in `combat.gd` and
  `combat_propagators.gd`. `Combat.PAYLOAD|Combat.PROPAGATORS|custom_payloads` in `game/scripts`, `game/tests`,
  `game/tools` → no external readers of the consts/statics.
- **Exact change:**
  1. New file `game/scripts/family_registry.gd` (`extends RefCounted`, header comment required by
     `tools/code_map.py`): `PAYLOAD`/`PROPAGATORS` copied verbatim from `combat.gd:21-25`;
     `static var custom_payloads/custom_propagators: Dictionary`;
     `has_builtin(f)`, `has_custom_payload(f)`, `has_custom_propagator(f)`,
     `has_family(f) = has_builtin or has_custom_payload or has_custom_propagator`,
     `register_payload/unregister_payload`, `register_propagator/unregister_propagator` (own storage only — **no**
     preload of `combat_propagators.gd`; see step 3). Preloads nothing: a true leaf.
  2. `game/scripts/combat.gd`: delete `:21-27` consts/static; add
     `const Families := preload("res://scripts/family_registry.gd")`; replace reads at `:102`
     (`has_family` delegate: `return Families.has_family(family)`), `:457` (`o.family in Families.PAYLOAD or
     Families.custom_payloads.has(o.family)`), `:459` (`o.family in Families.PROPAGATORS or
     Families.has_custom_propagator(o.family)`), `:691` (`Families.custom_payloads.get(...)`), `:813`
     (`family in Families.PROPAGATORS or Families.has_custom_propagator(family)`);
     `register_payload/unregister_payload/register_propagator/unregister_propagator` (`:105-118`) become one-line
     delegates to `Families.*` (public API preserved for tests above).
  3. `game/scripts/combat_propagators.gd`: delete its own `custom_handlers` (`:13`) storage semantics — keep the
     public `register_propagator/unregister_propagator/has_custom` (`:16-25`) as delegates to
     `Families.register_propagator/...`, and change the single dispatch read at `:125` to
     `Families.custom_propagators.get(p.family, Callable())`. Add the `Families` preload. (This keeps exactly one
     writer per table; the source plan's "forward to CombatPropagators" variant would leave two tables — rejected.)
  4. `game/scripts/rune_lib.gd`: delete `const Combat` (`:16`), add
     `const Families := preload("res://scripts/family_registry.gd")`; `_check_families` (`:118`) becomes
     `if family not in SUMMONS and not Families.has_family(family):` (SUMMONS exemption at `:19` unchanged).
     Python twin untouched (`game/rules/python/resolver.py:28-33` sets are Python-side; parity is data-level).
- **References to update:** CODEMAP regen (new mapped file). No call-site changes.
- **Save impact:** none (family name sets identical).
- **Risk:** Medium. Failure mode is a split registry; mitigated by single-writer delegates in both combat files.
- **Verify:** `bash tests/run.sh -- --only extensibility`; `--only crafting_v4`; `--only rune_vnext`;
  `--only wind_rune`; `--only review_fixes`; `bash tests/python/run.sh`;
  `python3 tools/code_map.py` (then `git diff docs/CODEMAP.md` shows only the new file);
  `python3 tools/verify_layout.py`.

## 11. LC-14 — terrain legacy rebuild out of production

- **Verdict:** still true. Flag `test_legacy_rebuild` at `game/scripts/world/terrain_view.gd:18`; setup branches
  `:167-168` (sync) and `:202-214` (staged); dispatch `:659-660`; legacy body `_rebuild_legacy` `:672-793` (next
  function `_footprint` at `:827`; `_prop_material` in between at `:799` stays). Test toggles at
  `game/tests/test_terrain_rebuild.gd:38,40,52,62,64,105,107,113`. Probe: `game/tools/terrain_reveal_probe.gd:9,18`
  (`--legacy-terrain`), driven by `game/tools/terrain_rebuild_check.sh:15-20` (before/after modes).
- **Searches run:** `test_legacy_rebuild|_rebuild_legacy` in `game/` → only the files above (+ CODEMAP/probe docs
  and the stale `game/session-288590ed-88a2-477c-8e45-0a2b766d691e.md` dump, Batch 1 L-D1, out of scope).
- **Exact change:**
  1. Create `game/tests/fixtures/terrain_legacy_rebuild.gd`:
     `extends "res://scripts/world/terrain_view.gd"`; move `_rebuild_legacy` (`terrain_view.gd:672-793`) verbatim
     into the fixture (it uses inherited `_vis`, `_cells`, `_chunk_batches`, `_test_uploads`,
     `test_capture_uploads`, `_draw_shadows`, `_faces`, `GROUND_MAT` — all inherited, redeclare none); add
     ```gdscript
     func _rebuild(k: Vector2i) -> void:
     	var started: int = Time.get_ticks_usec() if test_measure_rebuilds else 0
     	_rebuild_legacy(k)
     	if test_measure_rebuilds: test_rebuild_us.append(Time.get_ticks_usec() - started)
     ```
     (mirrors the dispatch + timing wrapper at `terrain_view.gd:657-669`.)
  2. In `game/scripts/world/terrain_view.gd`: delete the flag (`:17-18` comment+var), delete the
     `if not test_legacy_rebuild:` guards at `:167-168` and `:202` (body unconditional), delete the dispatch at
     `:659-660` (keep timing wrapper `:657-669` minus the branch), delete `_rebuild_legacy` (`:672-793`).
     `_rebuild` keeps only the fast path (`rebuild_count`, `_pending_rebuild.erase`, `_prepare_faces`,
     draw-cache rebuild).
  3. `game/tests/test_terrain_rebuild.gd`: preload the fixture as `LegacyTerrain`; `old` (`:58`) becomes
     `LegacyTerrain.new()`; delete every `Terrain.test_legacy_rebuild` assignment (`:38,40,52,62,64,105,107,113`)
     and the flag-toggle dance in `_compare` (`:37-41`, `:52`) — fast always fast, legacy always legacy via class.
     Keep both `_compare` assertions (`:44,47`) byte-for-byte; do not weaken the equality guard in this move.
  4. **Probe consequence (plan missed this):** `game/tools/terrain_reveal_probe.gd:9` set the static flag *before*
     instantiating the main scene, so the game's own terrain ran legacy. After step 2 there is no legacy mode to
     flag. Delete the `--legacy-terrain` handling (`:9`, `:18` log field) and the header mention (`:2`); update
     `game/tools/terrain_rebuild_check.sh:15-20` to a single fast run (delete the `before` mode/`extra`).
     The equality guarantee now lives solely in the fixture test; the probe's before/after perf comparison is
     retired with the migration it measured. (Swapping the script onto the live terrain node via `set_script`
     was considered and rejected: the world is already built by then, and the equality test is the real guard.)
  5. Note the fixture subclass still runs inherited `setup()`, which now always prepares the draw cache — wasted
     work in the test only, and `_snapshot`'s shadow-upload check
     (`game/tests/test_terrain_rebuild.gd:21-24`) tolerates a non-empty cache. **UNVERIFIED** until the test runs;
     if it trips, override `setup` in the fixture to skip the prepare loop instead of touching production code.
- **References to update:** CODEMAP regen (`terrain_view.gd` shrinks; fixture is under `tests/`, unmapped section).
- **Save impact:** none (view-only; no save or generator path).
- **Risk:** Medium. Subclassing a script that preloads siblings (`terrain_view.gd:8-15`) is fine; do not redeclare
  inherited vars in the fixture.
- **Verify:** `bash tests/run.sh -- --only terrain_rebuild`; `--only terrain_gpu`;
  `bash tools/terrain_rebuild_check.sh`; `python3 tools/verify_layout.py`;
  `python3 tools/code_map.py`.

## 12. LC-11 — extract run-v3 state helpers from `game.gd`

- **Verdict:** still true, with one correction: `_range_edge` (`game/scripts/game.gd:1515-1518`) is a *display*
  helper (gold range edge, used by the LC-09 indicators at `:2719,2749`), not run-v3 state — it stays in `game.gd`
  (or moves with LC-09), not into the state module. `v3_map_modifier` now stamps `"gen": 3`
  (`game/scripts/game.gd:1439`) for new maps; saved maps keep their own gen — move verbatim, never bump.
- **Functions (current ranges):** `v3_map_modifier` `:1425-1440`, `v3_biome` `:1444-1448`,
  `v3_state` `:1452-1458` (becomes the B5-N1 helper call), `v3_tier` `:1461-1463`,
  `_v3_maybe_elite` `:1488-1502`, `v3_double_mult` `:1512-1513`, `can_double_wave` `:1520-1532`,
  `start_double_wave` `:1534-1538`, `v3_close_gate` `:1541-1551`, seal trio `:1556-1584`
  (`v3_seal_offers`/`v3_pick_seal`/`v3_apply_seal`), coupon pair `:1588-1604`
  (`v3_coupon_mult`/`v3_use_coupon`), `_v3_salvage` `:1609-1636`.
  Keep in `game.gd`: `_next_map`/`complete_map` (`:1317-1422`, scene travel), `_v3_loading`
  (`:1467-1483`, HUD/tree child), `rebuild_map` bazaar carry (`:1667`), `_range_edge` (`:1515-1518`).
- **State/ownership (verified):** `v3_double` var (`:1509`) is read externally —
  `game/tests/test_run_v3_live.gd:94` asserts `not live.v3_double` — so the var **stays on `game`**; the module
  reads/writes `game.v3_double`. All other state is `campaign.run["v3"]` keys via `v3_state()`
  (created on read — delegates must preserve that) plus `castle_max` write in `v3_apply_seal` (`:1584`) and
  `stones` debit in `v3_close_gate` (`:1547`): module accesses all through `game.*`.
  External callers are extensive through `game.*` (grep `v3_state()|v3_tier()` in `game/scripts` → events, bazaar,
  camps, structures, save_system, v3_artifacts, enemy_info, plus `game.campaign.run` writes in
  `game/scripts/game.gd:350-352,400-401` at run setup) — delegates keep every one working.
  The coupon pair reads `campaign.run.v3.ledger` directly (`:1590,1597`): keep that direct-array read in the moved
  code (a peek, not `ledger_take`'s destructive remove; bazaar fixtures have no `game.events`).
- **Exact change:** new `game/scripts/run_v3_state.gd` (`extends RefCounted`, `_init(g)`), instantiated in
  `_ready` next to `events` creation (`game/scripts/game.gd:442-446`) as `var v3run`; move the functions above
  verbatim with `game.` prefixes (`v3_state` via `RunV3.ensure_state(game.campaign.run, true)` per B5-N1);
  `game.gd` keeps one-line delegates for every moved name. `_v3_salvage` moves last within the item (it touches
  towers/inventory/armory/vfx/account, `:1613-1636`) keeping `func _v3_salvage()` as delegate (called from
  `_next_map` — grep `_v3_salvage` in `game.gd` for the call site before editing).
- **Save impact:** none — `campaign.run["v3"]` dict and every key (`seal_add`, `seal_mods`, `seal_mult`,
  `start_tier`, `gate_wave`, `biomes`, `faith_run`, `relic_serial`, …) identical; `v3_map_modifier` gen value
  untouched.
- **Risk:** Medium. `v3_state()` mutates on read; seal application writes `castle_max` — delegate must return
  after the write.
- **Verify:** `bash tests/run.sh -- --only v3_stats`; `--only v3_seals`; `--only run_v3_flow`;
  `--only run_v3_live`; `--only bazaar_v3`; `--only events_v3`; `--only v3_terrain`; `--only review_fixes`;
  `python3 tools/code_map.py`; `python3 tools/verify_layout.py`.

## 13. LC-12 — dev-map setup → `DevSession`; audio beds → `AudioDirector`

- **Verdict:** still true. `_setup_dev_map` `game/scripts/game.gd:3635-3654`, `_dev_tick` `:3657-3664`,
  `_audio_world_period` `:3681`, `_update_audio` `:3683-3726` (EOF). `DevSession.enter/leave` statics exist
  (`game/scripts/dev/dev_session.gd:24-62`); `AudioDirector.on_screen/bed/music_state` exist
  (`game/scripts/audio/audio_director.gd:203,399,412`).
- **Searches run:** `_setup_dev_map|_dev_tick|enter_dev_map|exit_dev_map|_update_audio|_audio_world_period` in
  `game/` → `_setup_dev_map` only at `game.gd:462` (call) and `:3635` (def); `_dev_tick` only at `:956,:3648,:3657`;
  `_audio_world_period` only inside `_update_audio` (`:3681,3684,3685,3687`) — safe to move into the director;
  `enter_dev_map/exit_dev_map` callers `game/ui/hud.gd:1168`, `game/ui/dev_lab.gd:204`,
  `game/tests/test_dev_mode.gd:27` (wrappers stay on `game`).
- **Exact change:**
  1. `game/scripts/dev/dev_session.gd`: add `static func setup_dev_map(game)` (verbatim body; `self`→`game` for
     `sandbox/countdown/world_rt/dev_lab/changed`; `DevSession.PRESETS/active_preset` become plain
     `PRESETS/active_preset`; `_dev_tick()` → `dev_tick(game)`; lab via
     `game.load("res://ui/dev_lab.gd").new()` + `game.add_child(dev_lab)` + `dev_lab.setup(game)`) and
     `static func dev_tick(game)` (verbatim; `game.mana/stones/wave_state/countdown/castle_hp`).
  2. `game/scripts/game.gd`: delete `_setup_dev_map`/`_dev_tick` (`:3635-3664`); `_ready:462` →
     `DevSession.setup_dev_map(self)` (local `DevSession` const already at `:304`); `_process:956` →
     `DevSession.dev_tick(self)` via a preload at the existing const site or a file-level const.
     Keep `enter_dev_map`/`exit_dev_map` (`:3667-3678`) as-is (they already delegate to `DevSession.enter/leave`).
  3. `game/scripts/audio/audio_director.gd`: add `var _world_period := 0.0` and
     `func update_world(game, real_dt)` (verbatim `_update_audio` body; `audio.*` → `self.*`;
     `wave_state/enemies/map/camps/world_rt/cam` → `game.*;` `mouse_cell_at/cell_world` → `game.*`;
     `_audio_world_period` → `_world_period`).
  4. `game/scripts/game.gd`: delete `:3681` and `:3683-3726`; `_process:951` →
     `audio.update_world(self, real_dt)`.
- **Save impact:** none (dev park blob goes through `game.serialize()` unchanged; audio is presentation-only,
  headless-silent per `game/scripts/audio/audio_director.gd:69-78`).
- **Risk:** Low. `_dev_tick` per-frame overhead is one static call; wind bed stays explicitly off (`game.gd:3701`).
- **Verify:** `bash tests/run.sh -- --only dev_mode`; `--only audio_director`; `--only telemetry`;
  `python3 tools/verify_layout.py`.

## 14. LC-09 — extract build/ghost/indicator controller (with state-ownership correction)

- **Verdict:** still true, but the source plan's "move the vars" is **wrong for today's external writers** — see
  Searches. Functions to move: `mouse_cell` `game/scripts/game.gd:2311-2312`, `mouse_cell_at` `:2316-2327`,
  `preview_body_index` `:2331-2338`, `_update_ghost` `:2341-2359`, `_ghost_materials` `:2365-2379`,
  `_update_indicators` `:2695-2775`, `_drop_ghost` `:2778-2803`,
  `tower_at_screen/tower_under/tower_at_cell` `:2809-2840`. Cover state vars `_cover_sig/_cover_circles`
  (`:2690,2692`) move with `_update_indicators`; `_cover_cells` (`:2691`) is write-only — **search:**
  `_cover_cells` in `game/scripts/game.gd` → declaration `:2691`, clear `:1651`, assignment `:2734`, no read.
  Delete it in the move (and its clear at `:1651`).
- **Searches run (state ownership):** `hovered_tower|drop_tower|range_ov|cover_ov|drop_ov|cell_ov|drop_ghost`
  in `game/ui` → `game.drop_tower` **written** by `game/ui/world_input.gd:39,60,71`;
  `\.hovered_tower|\.drop_tower|\.range_ov|…` in `game/tests` → no matches;
  `\.hovered_tower|\.drop_tower` in `game/tools` → `game/tools/army_combo_probe.gd:112-113`;
  `\.to_spawn|…|director_queue`-style grep in `game/tools` → `game.range_ov.show_circles/clear` at
  `game/tools/lookdev.gd:143,148`, `game.ghost.visible/ghost.hide` + `game._ghost_ok` + `game._update_ghost()` at
  `game/tools/ui_baseline/capture.gd:413-423`; `\.ghost|game.ghost` in `game/ui` → no matches.
  **Therefore** `hovered_tower`, `drop_tower`, `ghost` (`game.gd:143`), `range_ov` (`:168`), `_ghost_ok` (`:172`)
  stay declared on `game`; the controller reads/writes them via `game.*` (same pattern as
  `combat_fields.gd` operating on `cb.fields`, `game/docs/CODEMAP.md:29`). Only `_cover_sig/_cover_circles` and the
  overlay node references move — and since `lookdev.gd` reads `game.range_ov`, `setup()` must assign
  `game.range_ov = …` (nodes stay reachable through `game`).
- **Creation-site correction:** source plan said "append overlays to `game._world_nodes`". Today `_build_world`
  snapshots `before = get_children()` (`game/scripts/game.gd:626`), adds ghost+overlays (`:647-656`), then sets
  `_world_nodes = get_children().filter(not before)` (`:657`) — anything added during `_build_world` is captured
  automatically; `rebuild_map` frees `_world_nodes` (`:1653-1657`) before calling `_build_world` again (`:1660`).
  So: replace `:647-656` with `build_ctrl.setup()`, keep `:657` untouched, do **not** append manually.
- **Exact change:**
  1. New `game/scripts/build_controller.gd` (`extends RefCounted`, `_init(g)` stores `game`; `Overlay`/`GLB`
     preloads moved with their uses). `setup()`: verbatim `:647-656` with `game.` prefixes —
     `game.ghost = GLB.instance("units/tower.glb")`, scale via tower `VIEW_SCALE`, `_ghost_materials()` (module
     func), `game.add_child(game.ghost)`, four `Overlay.new()` assigned to `game.range_ov` etc.,
     `game.drop_ov.pulse_amp = 0.45`.
  2. Move the listed functions verbatim; self-references become `game.` (`game.wb`, `game.cam`, `game.hud`,
     `game.towers`, `game.armory`, `game.selected_body`, `game.can_use_tower_body`, `game.body_range`,
     `game._range_edge`, `game.cell_height`, `game.in_map`, `game.range_cells`, `game.spec`, `game.vfx`,
     `game.ghost`, `game.hovered_tower`, `game.drop_tower`, `game._ghost_ok`); module-internal calls stay bare.
     `_drop_ghost`'s `add_child(drop_ghost)` (`:2798`) becomes `game.add_child(...)`.
  3. In `game.gd`: delete moved bodies; keep one-line delegates `mouse_cell`, `mouse_cell_at`,
     `preview_body_index`, `_update_ghost`, `_ghost_materials`, `_update_indicators`, `_drop_ghost`,
     `tower_at_screen`, `tower_under`, `tower_at_cell` (callers: `game/ui/world_input.gd:14,31-32,38,54-55,59`,
     `game/ui/hud.gd:954`, `game/ui/dev_lab.gd:526,539,757`, `game/tools/ui_baseline/capture.gd:413,418`,
     internal `:835,952,965,976,2703,2712,2883-2904,3549,3578,3697`).
     Instantiate `build_ctrl` in `_ready` before the `_build_world()` call at `:386` (e.g. beside `:293-295`).
     `rebuild_map` (`:1647-1652`): `_drop_ghost(null)` delegate stays; `hovered_tower = null`/`drop_tower = null`
     stay (vars on `game`); `_cover_sig = -1`/`_cover_circles.clear()` route through the controller (new
     `reset_cover()` or direct `build_ctrl._cover_sig` — plain vars, either is fine); delete `_cover_cells.clear()`.
  4. Keep in `game.gd`: `can_place` (`:2406-2408`), `try_build`, `place_tower`, selection
     (`select_tower/select_camp/select_enemy` `:2651-2685`), `world_click` (`:2876-2913` approx — re-grep),
     `_unhandled_input` (`:2932-2959`) — execution and input priority stay; presentation/picking moves.
- **Save impact:** none (no saved keys; overlay/ghost nodes are rebuilt per map).
- **Risk:** Medium. Input priority (`world_click` gates) must not move; overlay lifetime rides on `:657`
  (do not disturb). `_ghost_ok` material caching moves with `_update_ghost` but the var stays on `game`.
- **Verify:** `bash tests/run.sh -- --only api`; `--only qol`; `--only tutorial_v1`; `--only ownership`;
  `python3 tools/code_map.py`; `python3 tools/verify_layout.py`. Rendered world suite (right-click scout probe
  through the real viewport) is a host GPU gate — **UNVERIFIED** here.

## 15. LC-10 — extract wave planning + spawn from `game.gd` (after LC-06)

- **Verdict:** still true, with two corrections to the source ranges: (a) `_waves` (`game/scripts/game.gd:1136-1198`)
  stays on `game` as the state-machine dispatcher (it owns build-countdown, fighting→build transitions, autosave
  and travel deferral); (b) **all wave-state vars stay on `game`** (see Searches) — the module never caches
  `camps`/`lanes`/`wb` and never owns `to_spawn`-family arrays.
- **Move (current ranges):** planning — `wave_clear_reward` `:1682-1691`, `_roads_curse_mult` `:1696-1699`
  (also called by `_sim_step:1024` — delegate covers it), `wave_plan` `:1744-1745`, `ARMY_MAX_GAP` const `:1749`,
  `army_rule` `:1751-1757`, `army_base_count` `:1759-1761`, `_wave_schedule_v2` `:1765-1771`,
  `order_wave` `:1774-1783`, `wave_gaps` `:1786-1797`, `_mix_rule` `:1811-1813`, `_fast_kind` `:1816-1818`,
  `spread_fast` `:1821-1854`, `mix_release_plan` `:1858-1883`, `mix_meet_points` `:1888-1903`,
  `wave_schedule` `:1906-1952`, `wave_hp` `:1964-1967`, `opening_hp` `:1972-1975`, `hp_curve` `:1981-2018`,
  `wave_plan_count` `:2037-2040`; spawn — `_stream_released` `:1202-1204`, `_stream_head` `:1207-1210`,
  `_spawn_rank` `:1213-1274`, `_resolve_directed_wave` `:1277-1295`, `_continue_director_resolve` `:1298-1313`,
  `_special_spawn_cap` `:2043-2057`, `special_spawn_room` `:2061-2069`, `try_spawn` `:2072-2083`,
  `_spawn` `:2087-2134`, `spawn_enemy_v3` `:2137-2153`.
  Keep on `game`: `start_wave` (`:1702-1741`), `_waves` (`:1136-1198`), `_sim_step` order (`:983-1070`),
  `pace` (`:2022-2023`, used everywhere incl. inside the module via `game.pace`), `enemy_map_index`
  (`:1958-1961`, called by module `_spawn` via `game.enemy_map_index()`),
  `remaining` (`:2026-2033`; HUD reads it per frame at `game/ui/hud.gd:842`,
  `game/ui/hud_status.gd:457`).
- **Searches run (state ownership):** `\.to_spawn|\.spawn_gaps|\.spawn_release|\.spawn_paid|\.spawn_clock|\.spawn_timer|director_queue`
  in `game/tests` → in-place `clear()`/reads in `test_enemy_flow.gd:129,133,142`,
  `test_enemy_camps.gd:108,112,116`, `test_army_ranks.gd:107,110,112`, `test_spawn_mix.gd:17,21`,
  `test_save_transaction.gd:39,57,68`, and **assignment** `game.to_spawn = []` at `test_save.gd:101`;
  in `game/tools` → `game.to_spawn.clear()`/`spawn_timer = 0.0` (`army_combo_probe.gd:128-130`),
  assignments `game.to_spawn = kinds; game.spawn_gaps = gaps` (`enemy_lane_probe.gd:49-51`).
  **Conclusion:** `to_spawn/spawn_gaps/spawn_release/spawn_paid/spawn_clock/spawn_timer/director_queue` stay on
  `game`; the module reads them fresh per call and passes the same array references into the stream dict
  (`game.gd:1153-1154` pattern) so in-place `clear()`/pop semantics are preserved.
  Planning/spawn callers (delegates preserve): `game/scripts/dev/wave_lab.gd:41,45,151`,
  `game/ui/hud.gd:842,856`, `game/ui/hud_status.gd:456`, tests `g.wave_plan/g.wave_schedule/g.wave_hp/
  g.wave_plan_count` (campaign/army_ranks/enemy_camps/phase2_*/roads_v1 — grep hits in audit),
  `g._spawn` (`test_review_fixes.gd:213-214,229`), `g.spawn_enemy_v3` (`test_review_fixes.gd:236`),
  `g.special_spawn_room` (`test_phase2_camp_contract.gd:28-32`).
- **Exact change:** new `game/scripts/wave_runtime.gd` (`extends RefCounted`, `_init(g)`), instantiated in
  `_ready` beside the other subsystems; move functions verbatim with `game.` prefixes
  (`game.spec`, `game.campaign`, `game.camps`, `game.lanes`, `game.wb`, `game.enemies`, `game.wave`,
  `game.now`, `game.next_eid`, …). Internal planning calls (`wave_schedule → _wave_schedule_v2/order_wave/
  wave_gaps/spread_fast`) become `self.` calls. `game.gd` keeps one-line delegates for every moved name
  (including `_spawn`/`try_spawn`/`spawn_enemy_v3` — test/bot API). `camps`/`lanes` are recreated in
  `rebuild_map` (`:1661-1662`) — read `game.camps`/`game.lanes` per call, never cache.
  `mix_release_plan` reads `game.wb.curve`/`RoadRoute.is_network` at call time (`:1863,1869`).
- **Save impact:** none — schedule/gap outputs identical; save blob shape unchanged (saving is between-waves
  only; `to_spawn` is drained by then); `campaign.run` untouched. `enemy_map_index`'s 10-Dec fix
  (`:1955-1961`, no double map scaling for run v3) must not regress: it stays on `game`, called by the module.
- **Risk:** Medium. Spawn *order* is gameplay: `_sim_step` calls `_waves` before auras/movers (`:989-997`);
  do not reorder. `_spawn_rank` mutates stream arrays in place (`:1227,1248-1251,1269`) — array identity is the
  contract above.
- **Verify:** `bash tests/run.sh -- --only waves`; `--only army_waves`; `--only enemy_flow`;
  `--only phase2_spawn`; `--only economy_v2`; `--only spawn_mix`; `--only campaign`; `--only enemy_camps`;
  `--only roads_v1`; `--only save`; `python3 tools/code_map.py`; `python3 tools/verify_layout.py`.

## 16. B5-N2 (MISSED) — extract targeting-policy block from `game.gd`

- **Verdict:** present today, not in any plan item. Block header at `game/scripts/game.gd:2547`;
  `policies_open` `:2550-2551`, `new_tower_policy` `:2555-2564`, `tower_policies` `:2568-2572`,
  `set_tower_policy` `:2575-2584`, `set_run_policy` `:2588-2597`, `priority_target` `:2604-2627`,
  `bulk_policy_ready` `:2631-2633`, `bulk_set_policy` `:2636-2648`. Cohesive (~100 lines), single theme
  (F7 targeting orders), reads `game.unlocks/spec_fx/campaign/towers/wave/wave_state/now`.
- **Searches run:** `policies_open|new_tower_policy|tower_policies|set_tower_policy|set_run_policy|
  priority_target|bulk_policy_ready|bulk_set_policy` in `game/` → callers
  `game/ui/hud_tower_card.gd:346,371,373,375,376,378,391`, `game/scripts/tower.gd:576` (`priority_target`,
  hot retarget path), `game.gd:2542` (`place_tower`), tests
  `game/tests/test_meta_targeting.gd:51-52,61,65,94,96,101,103,107,109-112`,
  `game/tests/test_meta_poison.gd:68-73`, `game/tests/test_loop_v2.gd:75-76`,
  `game/tests/test_spec_v3_effects.gd:247,249`; `threat_focus` in `game/` → var at `game.gd:229`, used only inside
  `priority_target` (`:2608-2615`) plus external reset `game/tools/vnext/balance_sims.gd:175`
  (`game.threat_focus = {}`); `target_default|target_bulk_wave` in `game/scripts` → only inside this block
  (`:2563,2593,2633,2645`) — both are `campaign.run` save keys.
- **Exact change:** new `game/scripts/tower_policies.gd` (`extends RefCounted`, `_init(g)`), instantiated in
  `_ready` with the other subsystems; move the eight functions verbatim with `game.` prefixes
  (`game.unlocks`, `game.spec_fx`, `game.campaign`, `game.towers`, `game.wave`, `game.wave_state`, `game.now`,
  `game.gate`, `game.combat`, `game.changed`); `threat_focus` var **stays on `game`** (module reads/writes
  `game.threat_focus`, so `balance_sims.gd:175` keeps working); `game.gd` keeps one-line delegates for all eight
  names. `Targeting` const stays accessible via game's existing preload or a module preload of
  `scripts/targeting.gd` (leaf, no cycle: `targeting.gd` preloads nothing of ours — verify by its header read
  before landing; **UNVERIFIED** preload list beyond the grep).
- **Save impact:** none — `campaign.run["target_default"]`/`["target_bulk_wave"]` keys and semantics unchanged;
  writes go through `game.campaign.run` as today.
- **Risk:** Low–Medium. `priority_target` is called on tower retargets; one delegate hop is negligible, but do
  not add per-call allocation (no new dictionaries) in the moved body.
- **Verify:** `bash tests/run.sh -- --only meta_targeting`; `--only meta_poison`; `--only loop_v2`;
  `--only spec_v3_effects`; `python3 tools/code_map.py`; `python3 tools/verify_layout.py`.

## 17. B5-N3 (MISSED) — extract settings apply from `game.gd`

- **Verdict:** present today. `_load_settings` `game/scripts/game.gd:2996-3003`, `apply_setting` `:3006-3012`,
  `_apply_settings` `:3018-3039`. State stays on `game`: `settings` dict (`:237-240`), `SETTINGS_PATH` (`:246`),
  `ui_settings_version` (`:87`, read by `game/ui/hud_refresh.gd:34,42,59`), `args` (`:177`).
- **Searches run:** `_load_settings|_apply_settings` in `game.gd` → calls at `:269` (`_ready`, before hud/audio
  exist) and `:422`, `:3010`; `apply_setting(` in `game/ui` → `game/ui/hud.gd:587,1167`,
  `game/ui/dev_lab.gd:209,798`; in `game/tests` → `test_dev_mode.gd:18,105`, `test_ui_motion.gd:12,171,192,214,224,243`,
  `test_run_log.gd:35,40`, `test_visual_v1.gd:44,49`, `test_boss_relic_reward.gd:22,231`;
  `game.settings` reads in `game/ui` → hud/hud_refresh/dev_lab/fps_label/craft_table (listed in audit) — the dict
  object identity must not change (hud writes `game.settings["panel_collapsed"]` directly at `hud.gd:227`).
- **Exact change:** new `game/scripts/settings_apply.gd` (`extends RefCounted`, `_init(g)`);
  `load_settings()` (verbatim `:2996-3003` via `game.settings`/`game.SETTINGS_PATH` — note GDScript resolves
  `game.settings.merge(...)` on the game's dict in place, preserving identity),
  `apply_setting(key, value)` (verbatim `:3006-3012`; `self._apply_settings()` internal),
  `apply_all()` (verbatim `:3018-3039` with `game.` prefixes; keep the headless guards at `:3033,3035` exactly).
  In `game.gd`: create the module at the top of `_ready` **before** `_load_settings()` (`:269`) — e.g. as a
  member-initializer `var settings_rt = preload(...).new(self)` is wrong (preload of own script is fine, but
  `self` in a member initializer runs before `_ready` vars; `settings`/`args` are member-initialized too, and
  `_load_settings` only touches `settings` + file — safe either way; prefer explicit creation as the first
  `_ready` line before `:269`). Keep `apply_setting` as a one-line public delegate (hud/tests call it);
  `_load_settings`/`_apply_settings` become delegates or their two call sites (`:269,:422,:3010`) repoint and the
  private names are deleted — **keep `_apply_settings` delegate** if any tool calls it (grep found none outside
  `game.gd`; re-grep `\.apply_setting|_apply_settings` in `game/tools` before deleting).
- **Save impact:** none — settings file path/format/keys unchanged (`ui_scale` erase at `:3001` preserved);
  this is not save data (per-user preferences).
- **Risk:** Low–Medium. `_apply_settings` touches audio/graphics/hud/camera/DisplayServer; all already
  null-guarded (`:3020-3039`) — move verbatim, keep guards. Creation-order bug is the main hazard (module must
  exist before `:269`).
- **Verify:** `bash tests/run.sh -- --only dev_mode`; `--only ui_motion`; `--only run_log`;
  `--only audio_director`; `--only visual_v1`; `python3 tools/code_map.py`; `python3 tools/verify_layout.py`.

## 18. B5-N4 (MISSED) — extract enemy lifecycle (`_cleanup_dead` / `_leak`)

- **Verdict:** present today. `_cleanup_dead` `game/scripts/game.gd:1073-1095`, `_leak` `:1098-1131`.
  Adjacent to LC-10's wave work but not in its ranges (LC-10 keeps `_sim_step` order; `_cleanup_dead` runs in
  `_process` at `:975` after the sim loop, `_leak` inside the mover loop at `:1048`).
- **Searches run:** `_leak\(|_cleanup_dead` in `game/scripts` → defs plus calls `game.gd:975,1048`
  (`run_v3.gd:103 champion_leak` is a different pure helper, stays); in `game/tests` →
  `test_director_v1.gd:305,308`, `test_field_events.gd:84`, `test_enemy_lanes.gd:135`,
  `test_trees_v3.gd:237,239`, `test_ui_inspect.gd:82`, `test_boss_rows.gd:20`, `test_telemetry.gd:36`,
  `test_roads_v1.gd:113`. State written: `selected_enemy` (`:1074-1076`), `castle_hp/castle_leak_debt/
  hurt_flash/wave_state` (`:1114-1125`) — all stay on `game`, module via `game.*`.
- **Exact change:** new `game/scripts/enemy_lifecycle.gd` (`extends RefCounted`, `_init(g)`); move both functions
  verbatim with `game.` prefixes (`game.enemies`, `game.selected_enemy`, `game.camps`, `game.combat`,
  `game.telemetry`, `game.dev_lab`, `game.vfx`, `game.cam_rig`, `game.saves`, `game.settle_run`,
  `game.notify_key`, `game.changed`); keep `_cleanup_dead()`/`_leak(e)` one-line delegates on `game`
  (tests call them directly). Do this **after** LC-10 so the wave module and lifecycle module don't churn the
  same region in one session. Preserve the loss sequence order exactly (`write_run_record` `:1127` →
  `runlog.wave_end` `:1128` → `runlog.add` `:1129` → `settle_run` `:1130` → `changed.emit` `:1131`) and the
  sandbox short-circuit (`:1104-1105`).
- **Save impact:** none — leak debt/castle HP arithmetic unchanged; saves are between-waves only.
- **Risk:** Medium. `_leak` runs inside `_sim_step`'s mover loop (`:1047-1048`, incl. the network-route margin
  at `:1046` which stays in `_sim_step`); a delegate preserves order. Castle-fall side effects are the sensitive
  part — the listed tests cover leaks, cleanup and telemetry removal.
- **Verify:** `bash tests/run.sh -- --only director_v1`; `--only field_events`; `--only enemy_lanes`;
  `--only telemetry`; `--only roads_v1`; `--only enemy_flow`; `--only boss_rows`;
  `python3 tools/code_map.py`; `python3 tools/verify_layout.py`.

## 19. LC-24 — `craft_table` via `hud_widgets` (NEEDS-CLAUDE gate stands)

- **Verdict:** still true as code, **gated as design**. Manual builds at `game/ui/craft_table.gd:116-142`
  (cancel `:116-127`, legacy-take `:129-133`, return-root `:135-142`) and status RichText setup `:148-158`;
  shared builders at `game/ui/hud_widgets.gd:26-53` (`btn`), `:65-69` (`title`). `craft_table.gd:10-22` preloads
  do not include `hud_widgets` (read in full above).
- **Searches run:** `cancel_btn|legacy_take_btn|return_root_btn|RecipeV8|ReturnStagedRoot` in `game/tests` →
  `game/tests/test_crafting_v4.gd:410,415-419,451` (incl. rect-intersection geometry `:416-417`),
  `game/tests/ui/run_ui.gd:874,897`, `game/tests/test_qol.gd:96,127`,
  `game/tests/test_v8.gd:208` (asserts `cancel_btn` texture + `size.y >= 40`); in `game/ui` → internal uses
  incl. manual layout assigning explicit rects (`game/ui/craft_table.gd:545-558`) and `move_child` (`:264`).
  `attach_button_fx` guard verified: `game/ui/ui_primitives.gd:191-194` (`btn_fx_bound` meta) — `HW.btn`'s
  attach after `skin_button`'s attach is a guarded no-op, so no double FX. Precedent in-tree:
  `game/ui/craft_graph_expanded.gd:244-254` builds its cancel button via `HW.btn` then applies font overrides.
- **Gate:** do not implement until Claude approves component equivalence (`game/AGENTS.md:61-63` design rule;
  plan verdict NEEDS-CLAUDE). When approved, the exact change is:
  1. Add `const HW := preload("res://ui/hud_widgets.gd")` to `game/ui/craft_table.gd` preloads (`:10-22`).
  2. Buttons (pass `Vector2.ZERO` size so `custom_minimum_size` stays unset — rects are assigned manually at
     `:545-558`):
     ```gdscript
     cancel_btn = HW.btn(T.t("cancel"), "btn", Vector2.ZERO, "", func():
     	if picker.visible: picker.cancel()
     	else: game.craft_clear())
     V8.skin_screen_button(cancel_btn, "cancel_penpot")   # preserves penpot_face meta (style_v8.gd:57-61)
     cancel_btn.add_theme_font_override("font", S.font("head"))
     cancel_btn.add_theme_font_size_override("font_size", 15)
     add_child(cancel_btn)

     legacy_take_btn = HW.btn(RU.upper_tr(T.t("take_back")), "btn", Vector2.ZERO, "", func(): game.take_output())
     add_child(legacy_take_btn)

     return_root_btn = HW.btn("↶ " + T.t("take_back"), "btn", Vector2.ZERO, "", func(): game.craft_remove_root_replacement())
     return_root_btn.name = "ReturnStagedRoot"
     return_root_btn.add_theme_font_size_override("font_size", 13)
     return_root_btn.hide()
     add_child(return_root_btn)
     ```
     (`HW.btn` kind `"btn"` maps to stone skin at `hud_widgets.gd:30`, matching today's
     `V8.skin_button(..., "stone")`; font overrides that `HW.btn` does not set are re-applied after, as in
     `craft_graph_expanded.gd:251-252`.)
  3. Status: add `static func rich_status() -> RichTextLabel` to `game/ui/hud_widgets.gd` copying
     `craft_table.gd:148-158` minus `bind_keywords` (needs `hud`; stays at call site) and minus name/visibility;
     call site keeps `status.name = "RecipeV8"`, `status.visible = false`,
     `hud.tips.bind_keywords(status)`.
- **Save impact:** none (UI only).
- **Risk:** Low as code (guarded FX, explicit rects preserved, `test_v8.gd:208` texture assertion still holds via
  `skin_screen_button`); gated on design approval regardless.
- **Verify (after approval):** `bash tests/run.sh -- --only v8`; `--only crafting_v4`; `--only craft`;
  `--only qol`; `--only hud_al`; rendered UI suite `bash tests/rendered.sh` — **UNVERIFIED** without host GPU;
  Claude visual check required before merge.

## 20. Considered and rejected (searched, not items)

- **Python `rune_quote` twins** (`game/tools/structure_value.py:83-93`,
  `game/tools/balance_calc/model.py:387-416`): deliberate stateless proxies/models with their own documented
  anchors (`structure_value.py:96` "Uncursed native direct-item list quote"; `model.py:39-40` derives its SHOP
  from `camps_v2.economy`). LC-20 is a Godot-runtime fix; the models keep their stated semantics. Revisit only
  if LC-20's roads-merge change is meant to move the paper models too (Claude call, not Batch 5).
- **Notification block extraction** (`game/scripts/game.gd:2266-2300`): cohesive but no protecting test asserts
  `notice_kind` (grep `notice_kind|message_kind` in `game/tests` → no matches; `test_toast.gd:15` only calls
  `notify`). Excluded per the "each with a protecting test" rule; add assertions first if wanted later.
- **Pause/speed block** (`game/scripts/game.gd:2966-2991` + `paused` getter `:162-164`): only ~25 lines and
  `time_mult` (`:888-891`) is per-frame hot; extraction benefit is small against the churn. Excluded.
- **Selection trio** (`select_tower/select_camp/select_enemy`, `game/scripts/game.gd:2651-2685`): LC-09's source
  explicitly kept selection/execution on `game`; extracting it now would fight LC-09's boundary. Excluded.
- **Craft/inventory facade block** (`game/scripts/game.gd:3180-3522`): large delegating façade over
  `rune_store`/`economy`; extraction is high-risk API churn, outside low/medium scope. Excluded.
- **`_sim_step` mover-sort extraction** (`game/scripts/game.gd:1003-1021`): perf-sensitive inline code with the
  3-Dec native-sort contract in comments; medium at best, no isolated protecting test for the sort alone.
  Excluded.

## 21. Audit search log (exact patterns + directories)

- `ledger_mult|_ledger_mult|ledger_take` — `game/scripts` (16 hits incl. callers), `game/tests` (20 hits,
  `test_events_v3.gd` only).
- `wave_gaps|build_range|chosen_class|func body_range` — `game/scripts/game.gd` (8 hits);
  `build_range|chosen_class` — `game/tools` (20 hits, bot files listed in §5).
- `rune_quote` — `game/` (truncated at 100; code hits in `scripts/merchants.gd:841,846`,
  `scripts/merchant_pools.gd:99,105`, `tools/structure_value.py:83-84`; rest were docs/cache/JSON noise);
  narrowed re-greps per directory in §4.
- `merchants_v[34]\.json|V4_PATH|func config(|func cfg(` — `game/scripts/bazaar_v3.gd` (5 hits);
  `merchants_v4|merchants_v3|MERCH3|MERCH4` — `game/tools` (12), `game/tests` (2), `game/docs` (3),
  `game/scripts` via `cfg()|config()` (bazaar-internal + `merchant_panel.gd:720`).
- `consumable|graft_coupon` — `game/scripts` (12), `game/ui` (3), `game/tests` (3);
  `line_stock|start_consumables` — `game/scripts`/`game/tests` (0 readers; `catalogue()` verified at
  `bazaar_v3.gd:717-722`).
- `test_legacy_rebuild|_rebuild_legacy|legacy.*terrain` — `game/` (28 hits; code only in terrain_view, its test,
  and the probe/check.sh).
- `roll_stats` — `game/` scripts+tests+tools (LC-08 §5 list); `chosen_class` — `game/scripts` (8 hits).
- `artifacts_v1.json|artifacts_v3.json` — `game/scripts` (7 hits); `reset_catalog|reset_cfg` — `game/tests` (0).
- `"range"\s*:|"range_add"\s*:` — `game/data/tower_bodies_v2.json` (1 nested hit `:101`);
  `"coverage"` — `game/data/supporter_bodies_v1.json` (14 hits); `reference|tower_range` — same data file (0);
  `body_range_tiles` — `game/` (4); `fmt_dec` — `game/ui` (29).
- `has_family|register_payload|…` — `game/` (52 hits incl. docs/cache; code/test hits in §10);
  `Combat\.PAYLOAD|…|custom_payloads` — `game/scripts`+`game/tests`+`game/tools` (0 external readers).
- `Combat\.|combat\.gd` — `game/scripts/rune_lib.gd` (2 hits: `:16,:118`).
- `v3_state()|v3_tier()|…` — `game/scripts` (76 hits); `v3_double` — `game/ui` (1 tooltip string),
  `game/tests` (`test_run_v3_live.gd:94`), `game/tools` (0).
- `_setup_dev_map|_dev_tick|enter_dev_map|exit_dev_map|_update_audio|_audio_world_period` — `game/` (16 hits,
  all in `game.gd` except the two wrapper callers in §13).
- `new_runs_v3|_enter_game|_saved_run|tutorial_requested|pending_load` — `game/ui/meta_menu.gd` (22),
  `game/scripts/game.gd` (11); `uses_v3_transition` — `game/` (4 hits: def, call, test x2).
- `_update_ghost|_ghost_materials|_update_indicators|mouse_cell|preview_body_index|tower_at_screen|
  tower_under|tower_at_cell|_drop_ghost|drop_ghost|hovered_tower|range_ov|cover_ov` — `game/scripts/game.gd`
  (69 hits); subset in `game/ui` (12: world_input/hud/dev_lab); `_cover_cells` — `game.gd` (3 hits, write-only).
- `hovered_tower|drop_tower|range_ov|cover_ov|drop_ov|cell_ov|drop_ghost` — `game/ui` (4 hits, all
  `world_input.gd`); `\.hovered_tower|…` — `game/tests` (0), `game/tools` (hovered/drop_tower 2);
  `\.ghost\b|game.ghost` — `game/ui` (0); `\.to_spawn|…|director_queue` — `game/tests` (16), `game/tools` (28
  incl. `range_ov`/`ghost`/`_ghost_ok` reads in lookdev/capture).
- `func (wave_clear_reward|…|spawn_enemy_v3|…)` — `game/scripts/game.gd` (32 hits, ranges in §15);
  planning callers in `game/scripts/dev/wave_lab.gd` (4), `game/ui` (4), `game/tests` (46).
- `use_camp_templates|enemy_system_v2` — `game/tests` (8 hits), `game/data/rune_mechanics_v1.json` (2 hits
  `:5374-5375`).
- `policies_open|…|bulk_set_policy` — `game/` (66 hits incl. cache; code/test hits in §16);
  `threat_focus` — `game/` (11: game.gd, sim.py twin, balance_sims reset);
  `target_default|target_bulk_wave` — `game/scripts` (4, all in the block).
- `_load_settings|_apply_settings` — `game/scripts/game.gd` (5); `apply_setting(` — `game/ui` (4+1 setup lambda),
  `game/tests` (17); `SETTINGS_PATH|var settings|ui_settings_version` — `game.gd` (7).
- `_leak\(|_cleanup_dead` — `game/scripts` (6), `game/tests` (10); `notice_kind|message_kind` — `game/tests` (0),
  `game/ui` (hud_status reads `message_kind`).
- `rune_price_growth|fee_mana_per_target|combine.*fee` — `game/tools/balance_calc` (5 hits, §20).
- `uses_v3_transition`, `body_range_tiles`, `fmt_dec` caller greps as listed in §6/§19.

All "no matches" claims above are exactly as searched (pattern + directories named). Anything not listed was read
directly (full-file reads are cited inline by line). **UNVERIFIED** items: every post-change test outcome (no test
was run in this audit), GPU/rendered suites, LC-14's draw-cache-prepare side effect on the snapshot check,
LC-09's `world_click` exact closing line (re-grep before editing), and `targeting.gd`'s preload list (§16).

REPORT COMPLETE