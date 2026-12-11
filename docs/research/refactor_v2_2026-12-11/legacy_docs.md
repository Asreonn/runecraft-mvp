# Legacy documents vs DECISIONS.md — RuneCraft audit

## Summary table

| ID | Doc / finding | Action (keep / migrate / delete) | Risk if ignored |
|---|---|---|---|
| LD-01 | `docs/design/RUN_V3_MASTER_PLAN.md` — merchants, events, numbers, HUD, tree superseded in parts | **keep + banner** | High — read as current v3 contract |
| LD-02 | `docs/design/run_v3/BALANCE.md` — boss map, tier scale, economy, castle repair | **keep + banner, update numbers** | High — wrong balance numbers |
| LD-03 | `docs/design/run_v3/TREE.md`, `ARTIFACTS.md` — keeper merchant, bazaar rows/slots, left-panel belt | **keep + banner** | Medium |
| LD-04 | `docs/design/run_v3/EVENTS.md`, `MAPS.md` — no-story/Ignore rule, 1-camp boss, loading screen | **keep + banner** (EVENTS), **update** (MAPS boss table) | Medium |
| LD-05 | `docs/design/run_v3/PLAYTEST_2026-12-09.md` — daytime merchant UI + `hp_growth` 1.55 | **update in place** | Medium |
| LD-06 | `docs/design/MERCHANTS_V2.md` (roads six merchants) — no code, superseded numbers | **migrate** to archive + stub | High — invents a merchant system that does not exist |
| LD-07 | `docs/design/MERCHANTS_V4.md` §1 chests — 45/35/20 + ×0.8 | **update in place** | Medium |
| LD-08 | `docs/design/skill_tree_v2.md` — 23-node Spec v2 | **migrate** to archive + stub | High |
| LD-09 | `docs/design/SKILL_TREE_V4.md` §§1–5 + `skill_trees_v3_nodes.md` GA slot series | **keep + banner**, regenerate node list | Medium |
| LD-10 | `docs/design/vn3/VN3_PLAN.md`, `RuneCraft_Kule_Govdeleri_Kodeksi_V2.md` — K1 body basic shot | **keep + banner** | High — reverses current no-basic-attack rule |
| LD-11 | `docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md`, `VN3_BACKLOG.md` — visible risk %, G5 gamble, run-end/Grace proposals | **keep + banner** | Medium |
| LD-12 | `docs/design/crafting_v4/*` — "not implemented" status, K-V4-09 element rule, poison rows | **keep + banner**, update K-V4-09 + poison rows | High |
| LD-13 | `docs/design/supporter/*_Uygulama_Plani.md`, `SUPPORTER_MATRIX.md` — plan status, Jolt save, corrosion/water rows | **keep + banner**, regenerate matrix | Medium |
| LD-14 | `docs/design/TUTORIAL_V1.md` — structure intro format, ≤4 s, model portraits | **update in place** | Medium |
| LD-15 | `docs/design/CURSES_V1.md` — dry_spring/short_fuse axes, belt/inventory in v3 | **keep + banner** (roads overrides) | Medium |
| LD-16 | `docs/design/ENEMIES_V3.md` timing, `STRUCTURE_DIRECTION.md` scope | **keep + banner** (scope) | Low |
| LD-17 | `docs/design/wind_rune.md` — "design only, not implemented" | **keep + banner** | Low |
| LD-18 | `docs/design/meta/GDD_Lutuf_Uzmanlik_v1.md`, `LUTUF_UZMANLIK_PLAN.md` — 143/202 nodes, cap 48, KRP economy | **migrate** to archive + stub | High |
| LD-19 | `docs/design/KENNEY_REMAKE_MAP.md` — rebuild all models from Kenney | **migrate** to archive + stub | Medium |
| LD-20 | VFX design cluster (`VFX_PER_ABILITY_V1`, `GATEKEEPER_BLEND_PLAN`, `VFX_V3_3D` §3, `vfx_pack_map`) | **keep + banner / move per file** (see LD-20) | Medium |
| LD-21 | `docs/design/LOOT_FEEL_V1.md` rule 4 — best card pre-selected | **update in place** | Low |
| LD-22 | `docs/PROJECT_OVERVIEW.md` — classes/passives/save v4/GL/64×64/broken commands | **migrate**: rewrite as short current stub, old text to history | High — first doc a reviewer opens |
| LD-23 | `docs/RUNE_MECHANICS.md` — v1/v2 numbers, reject-incompatible, old economy | **keep + banner** | High |
| LD-24 | `docs/MECHANICS_V2.md`, `docs/ECONOMY_STACKING.md` — dated measurements presented as rules | **keep + banner** | Low |
| LD-25 | `docs/CRAFTING_V3.md` — 0.72/budget/off-carrier/mini caps, save v5 | **keep + banner**, update rule 4 | Medium |
| LD-26 | `docs/TOWERS_AND_PASSIVES.md` — six classes, passive slots/tiers | **keep + banner** | Medium |
| LD-27 | `docs/PACKS.md` — passive pack kinds/themes | **keep + banner** | Medium |
| LD-28 | `docs/WORLD_FOG.md` — fixed entry stages, 64×64, save v3 | **keep + banner** | Low |
| LD-29 | `docs/ASSET_WORKFLOW.md` UI section — "UI art only from Penpot" | **update in place** | High — operational how-to |
| LD-30 | `docs/UI_OVERHAUL.md`, `docs/UI_REVIEW.md` — Penpot plan/review, Space pause | **keep + banner** | Low |
| LD-31 | VFX top docs (`VFX_ARCHITECTURE` head, `VFX_VISUAL_GUIDE`, `VFX_IMPLEMENTATION_REPORT`, `VFX_COVERAGE_MATRIX`) | **keep + banner**, regenerate matrix | Medium |
| LD-32 | `docs/SANDBOX.md` — 13 runes, ×0.72/off-carrier, class/rarity/passive schema | **update in place** | Medium |
| LD-33 | Generated snapshots (`RUNES_REPORT`, `RUNE_VNEXT_IMPLEMENTATION_REPORT`, `RUNE_VNEXT_DEV_MODE_GUIDE`) | **keep + banner**, regenerate reports | Medium |
| LD-34 | `docs/RuneCraft_Gameplay_Overhaul_v1/v2.md`, `PLAN_BALANCE_V1.md` — proposals incl. "Wind cancelled" | **keep + banner** | Low |
| LD-35 | `docs/PERF.md`, `docs/CODE_REVIEW_2026-11-01.md` — dated GL-era measurements | **keep + banner** | Low |
| LD-36 | `README.md` — GL Compatibility, passive runes, B builds, speeds, no audio, broken images, Penpot link | **update in place** | High — user-facing |
| LD-37 | `docs/CODEMAP.md` + `tools/code_map.py` — missing dirs/files/data, stale counts | **update generator + regenerate** | Medium |
| LD-38 | CODEMAP/source headers — "Penpot is the design source" | **update headers + regenerate** | Low |
| LD-39 | `docs/DECISIONS.md` itself — header date, `new_runs_v3`, layout_v5 spacing, table navigation | **update in place** | Medium — binding doc must not lag |
| LD-40 | `TODO.md` Dec 10–11 parents `[~]` whose sub-bullets/code are done | **update statuses** (flip parents) | Medium |
| LD-41 | `TODO.md` truly-open items (trail_fixes, EV_M5, dynamic measurement, acceptance) | **keep status**, add blocker note | Low |
| LD-42 | `TODO.md` older duplicates still `[ ]` (pack polish, N12, arcs, Kenney, desc scan, Penpot icons) | **update statuses** (close as duplicates) | Medium |
| LD-43 | `TODO.md:692` supporter next steps — part done, part open by decision | **split/update** | Low |
| LD-44 | `TODO.md` reverse drift — `[x]` items later reversed/partial (Penpot-only, graft badges, old-model fallbacks, "10/10") | **annotate superseded/partial** | Medium |
| LD-45 | `TODO.md` structure — triage annotations on `[x]`, header date, `work/` + `docs/research/` references absent in text copy | **update** (status semantics + header) | Medium |
| LD-46 | `session-*.md` transcript in game root | **delete** (or move to `_build/`) | Low |

Action key: **keep** = file stays at its current path (banners added where stated; no gameplay code, data, or save-format change); **migrate** = move the text to an archive/history path and leave a one-line stub at the old path so existing links keep resolving, *or* rewrite the named section in place where the finding says "update"; **delete** = remove the file/row after the stated migration. House policy is DECISIONS precedence with superseded text marked, not deleted (`docs/DECISIONS.md:5-7`, opened), so banner-in-place is the default; physical moves are recommended only where a reader cannot tell the doc is dead without opening it.

## Scope and method

- Read-only audit of `./game`. Nothing in `./game` was modified; this report is the only file written.
- Authority order used: `game/AGENTS.md:3-6` and `game/docs/DECISIONS.md:5-7` (DECISIONS wins; older text is marked superseded). `game/docs/DECISIONS.md` was read in full (3164 lines, including the dated sections that supersede its own decision table, e.g. Rune Kit vNext at `docs/DECISIONS.md:1308-1310`).
- Inventories opened: `docs/*.md` (33 files, glob), `docs/design/**/*.md` (41 files, glob), `game/README.md`, `game/docs/CODEMAP.md` (1041 lines), `game/TODO.md` (2236 lines; status counts by grep `^- \[ \]` → 29, `^- \[~\]` → 97, `^- \[!\]` → 29 top-level bullets, my own searches).
- Every `file:line` below was opened in this audit (read or grep snippet). "UNVERIFIED" = could not be proven from the text copy (no `work/` copies, no `docs/research/` directory — `read game/docs` shows no `research/` entry — no binary assets, no runtime/GPU runs).
- Save constraint honoured in every recommendation: saves regenerate maps from seed + `campaign.run.modifiers` (`game/CLAUDE.md:53-55`, opened), so no finding recommends deleting a generator flag, a legacy save branch, or a doc that is the only explanation of a legacy path (passive refunds, pickless graft bundles). Doc moves keep a stub for the same reason: source headers cite design docs by path (e.g. `scripts/bodies.gd:2` cites `VN3_PLAN.md` K1–K4 — opened).
- DECISIONS internal supersessions matter for banner wording: later dated sections explicitly replace earlier ones (AP numbers replace decisions 12/17 at `docs/DECISIONS.md:692-695`; BA18 depth at `:951-954`; Rune Kit vNext override at `:1308-1310`). Banners below cite the *latest* governing section, not the first contradiction found.
- Standard banner template (exact text per finding fills the placeholders):

  ```markdown
  > **SUPERSEDED IN PART — <date>.** <claim> below is replaced by <DECISIONS.md section, file:line>.
  > Current rule: <one line>. This file is kept as history; do not implement from the marked text.
  > Legacy note: <what must stay for old saves / why the file is kept>.
  ```

---

## Design documents (`docs/design/`)

### LD-01 — RUN_V3_MASTER_PLAN: five superseded blocks in the "approved" plan

- **what:** The 7 Dec master plan (status "approved, implementation started", `docs/design/RUN_V3_MASTER_PLAN.md:3`) is contradicted by 9–10 Dec decisions in its merchant (§6), event (§7), wave (§4), artifact-HUD (§8) and tree (§9) sections.
- **where:** No-story rule `RUN_V3_MASTER_PLAN.md:96`; boss schedule/tier `×1.40`, count `×1.06`, double-wave "boss W6 closed" `:161-181`; bazaar 8→16 rows `:206`, keeper merchant `:243`, "trade-open permanent row" `:247-249`; letter "unanswered = ignore" `:272-273`; artifacts "left panel below, 8 slots" `:304`; tree ≈131 nodes `:315-321`.
- **evidence (search):** Superseding DECISIONS sections opened: events v2/no-story replaced (`docs/DECISIONS.md:3039-3041`); double-wave rule + boss 2 camps + tier HP (→1.35 on 10 Dec) (`:3019-3022`, `:3047`, `:3114-3117`); MERCHANTS_V4 replaces §6, keeper removed, whole-merchant resident with 1 base place (`:3084-3095`); v3 artifacts in right panel, no left belt (`:3030-3031`); tree v2/v3 view (`:3026-3029`, `:3042-3046`). Code/data spot-checks (own searches): `hp_growth` in `data/run_v3.json` → `:65` `1.35` (opened `:60-77`); `resident_capacity` in `data/merchants_v4.json` → `:38` `1` (grep, 1 match).
- **keep / migrate / delete:** **keep + banner** at top of file.
- **exact change:** Add banner: merchants §6 → MERCHANTS_V4 (`DECISIONS.md:3082-3104`); events §7 → EVENTS_V2 (`:3039-3041`); wave/tier §4 numbers → playtest + 10 Dec single-scale (`:3047-3048`, `:3106-3117`) and `data/run_v3.json` as the only number source; artifact HUD §8 → right panel (`:3030-3031`); tree §9 shape → tree v2/v3 views (`:3026-3029`, `:3042-3046`). Do not edit the historical K-table (§0); mark K8/K20/K42 rows "superseded — see banner".
- **risk:** High if unbannered (implementers follow §6/§4 numbers); banner-only risk Low. No save impact (doc only).
- **tests:** Link/grep check that no source header cites §6 numbers (grep `RUN_V3_MASTER_PLAN` in `scripts/` — UNVERIFIED count in this audit; run before editing); `python3 tools/verify_layout.py` does not check md links (UNVERIFIED) — manual grep is the test.

### LD-02 — run_v3/BALANCE.md numbers replaced twice

- **what:** Boss map = 1 fortress/6 waves, tier HP ×1.40, count ×1.06, kill 6 mana, wave-clear 60+12, bazaar castle-repair row — all superseded.
- **where:** `docs/design/run_v3/BALANCE.md:42` (boss), `:89-94` (tier scale, in-map ×1.10), `:132-133` (economy), `:156` (castle repair +3 for 30 mana), `:157` (castle exchange row).
- **evidence (search):** DECISIONS playtest difficulty (`docs/DECISIONS.md:3047-3048`: tier HP ×1.55→later 1.35, count ×1.10, in-map ×1.14, boss 2 camps, economy cut) and 10 Dec correction (`:3114-3117`). Data (opened): `data/run_v3.json:65` `hp_growth 1.35`, `:68` `count_growth 1.1`, `:73` `hp_growth_in_map 1.14`. Castle repair removed from catalogue (`:3038`); priest is a separate v4 profession (`:3090`) — the BALANCE row is not that service.
- **keep / migrate / delete:** **keep + banner; update** the §3.3/§4/§5 tables in place (this file is the numbers catalogue other v3 docs point to, `RUN_V3_MASTER_PLAN.md:9`).
- **exact change:** Banner citing DECISIONS `:3047-3048` + `:3114-3117`; replace tier table with data values (1.35 / 1.1 / 1.14, read from `data/run_v3.json` — do not hand-copy in future, point to the JSON); replace boss-map row with 2-camp (front camp + fortress, `data/run_v3.json:17-20` per sub-audit grep — treat boss-camp list as UNVERIFIED here, I opened `:60-77` only); delete castle-repair/exchange bazaar rows (§5.3) with a "removed Dec 9" note.
- **risk:** Medium — stale numbers have already been re-decided twice (1.40→1.55→1.35); editing numbers in md without pointing at JSON recreates the drift.
- **tests:** `bash tests/run.sh -- --only run_v3_flow,v3_stats` (names from `game/CLAUDE.md:24-25` pattern); grep `1,55|1,40` in `docs/design/run_v3/` must return only historical/banner lines after the change.

### LD-03 — run_v3/TREE.md + ARTIFACTS.md: keeper, bazaar rows, belt position, tree shape

- **what:** Merchant column still builds bazaar capacity and the relic-dealer node; artifacts still live "under the left panel"; tree axis/shape rules predate tree v2/v3 views.
- **where:** `docs/design/run_v3/TREE.md:45-48` (axis neighbours), `:112-124` (merchant column, keeper at `:119`); `docs/design/run_v3/ARTIFACTS.md:17` (keeper source), `:20-22` (8 slots, left panel groups).
- **evidence (search):** DECISIONS: keeper removed, `MERCH_M4–M6`, K1/K4/K6 now `resident_capacity` (`docs/DECISIONS.md:3090`, `:3104`); artifacts right panel (`:3030-3031`); tree v2 edges/positions + v3 single-stone view (`:3026-3029`, `:3042-3046`). Own search: `resident_capacity` in `data/merchants_v4.json` → 1 match at `:38`.
- **keep / migrate / delete:** **keep + banner** both files (node ids/costs in TREE.md are still the catalogue; only merchant-column semantics and view shape lag).
- **exact change:** Banner on TREE.md merchant column ("capacity now resident places; keeper gone — MERCHANTS_V4"); banner on ARTIFACTS.md sources/display; add cross-link to `tools/faith_tree_build.py` as layout source (already the generator per DECISIONS `:3029`).
- **risk:** Low-Medium (docs only; data files are authoritative).
- **tests:** `bash tests/run.sh -- --only faith_tree_v3` (file exists in `tests/` listing, opened); grep `Eser bekçisi|relic_dealer` in `docs/design/run_v3/` after banner must show only banner/historical lines.

### LD-04 — run_v3/EVENTS.md superseded by EVENTS_V2; MAPS.md boss/loading rows

- **what:** EVENTS.md mandates an Ignore card on every event and "no story line"; MAPS.md boss map is a single U around the castle and still plans to move the old loading screen.
- **where:** `docs/design/run_v3/EVENTS.md:26` (Ignore), `:36` (no story); `docs/design/run_v3/MAPS.md:33` (boss "Tek giriş, kaleyi saran U … Kale").
- **evidence (search):** DECISIONS events v2 (`docs/DECISIONS.md:3039-3041`: short story, no Ignore card, ≥2 real choices, replaces the no-story rule). EVENTS_V2 itself opened (`docs/design/run_v3/EVENTS_V2.md:3-17`: previous version's timing/engine carried over, story replaces one-liner). DECISIONS boss 2 camps (`:3047`); loading adoption (`:3034-3035` adopts PLAYTEST doc; unified `v3_transition` — full claim UNVERIFIED here, no PLAYTEST loading lines opened).
- **keep / migrate / delete:** **keep + banner** EVENTS.md (its timing/groups/engine parts carry into v2 per `EVENTS_V2.md:3`); **update** MAPS.md boss row in place.
- **exact change:** EVENTS.md banner: "§1 flow superseded by EVENTS_V2 (DECISIONS 9 Dec); §2 engine/types still describe `scripts/events.gd` — verify against EVENTS_V2 before use." MAPS.md: replace boss row with 2-camp form and link to `data/run_v3.json` camps.
- **risk:** Low (EVENTS_V2 is the current doc and says so in its header).
- **tests:** `bash tests/run.sh -- --only events_v3` (exists in tests listing); grep `yok say` in `docs/design/run_v3/EVENTS.md` should hit only the banner after the change.

### LD-05 — PLAYTEST_2026-12-09 merchant UI superseded same evening; hp_growth already re-decided

- **what:** The playtest doc (day) designs per-card "Add to stall" and a castle-page exchange row; that evening's MERCHANTS_V4 replaces both. Its tier numbers (1.55) were replaced next day (1.35).
- **where:** `docs/design/run_v3/PLAYTEST_2026-12-09.md:67` (visitor two buttons), `:71-72` (exchange row), `:131-132` (seal text ×1,55), `:204` (`tier.hp_growth` 1,55).
- **evidence (search):** DECISIONS merchants v4 (`docs/DECISIONS.md:3084-3095`: visitor buys once ×1.25 or whole merchant resides; no castle exchange `:3089`); hp_growth 1.35 (`:3114-3117`, data opened `data/run_v3.json:65`). Own grep `resident_capacity` → `data/merchants_v4.json:38`.
- **keep / migrate / delete:** **update in place** (this is the dated playtest record other v3 docs cite; rewriting history would be wrong — add a dated supersession note instead).
- **exact change:** Add top note: "Merchant D3 and B2 numbers superseded same-evening (MERCHANTS_V4) and 10 Dec (hp_growth 1.35); H1–H25 findings otherwise stand." Update the two numeric lines (131-132, 204) with strikethrough + new value, not silent replacement.
- **risk:** Low.
- **tests:** grep `1,55` in `docs/design/run_v3/PLAYTEST_2026-12-09.md` after edit (banner/strikethrough only); `bash tests/run.sh -- --only playtest_1209` (exists in tests listing, opened).

### LD-06 — MERCHANTS_V2.md (roads six merchants): a merchant system that was never built

- **what:** Six road merchants (Broker/Hollow/Pathfinder/Framewalker/Alembic/Scrapcode) with drifting-rate exchange, rate locks and 12-stone joining; anchor numbers include passive mana regen 2.0/s and tower growth 1.5^owned.
- **where:** `docs/design/MERCHANTS_V2.md:11` (mana_regen 2.0), `:20-21` (tower 8 stones, growth 1.5), `:37-43` (spawn/lifetime/join 12 stones), `:41` (six weights), `:49-59` (Broker).
- **evidence (search):** DECISIONS: passive mana off (`docs/DECISIONS.md:2743-2744`); tower price `8 × min(1.2^owned,5)` and joining 24 stones "was 12" (`:83-86`); run-v3 removes structures/road discovery (`:3009`); v4 professions are a different set of seven (`:3090`). **Own searches:** `Broker|Scrapcode|Framewalker` in `game/scripts/` → 1 unrelated hit (`scripts/locale/meta_en.json:94` "Legendary Broker"); in `game/data/` → 0 hits (sub-audit search, re-run pattern quoted here as the search to repeat — my own run was scripts/ only). Data confirmations opened: `data/rune_mechanics_v1.json:594-597` (`mana_regen_per_s 2.0` exists but `passive_mana:false`).
- **keep / migrate / delete:** **migrate** to archive (e.g. `docs/design/archive/MERCHANTS_V2_roads_proposal.md`) + one-line stub at old path.
- **exact change:** Stub text: "Superseded proposal (Dec 1 draft replacement, never implemented). Current: non-v3 merchants = `scripts/merchants.gd` V1/V2; run-v3 = MERCHANTS_V4. Numbers in the archived text are void (passive mana off, tower growth 1.2, joining 24)." Do not renumber the archived file.
- **risk:** Medium-High if left in `docs/design/` root — it reads as the live merchant spec and shares the "V2" name with the VN3 merchant spec (LD-11), guaranteeing implementer confusion.
- **tests:** After move: grep `MERCHANTS_V2` in `game/scripts/`, `game/ui/`, `game/tools/` (any header link must be updated to the stub); `python3 tools/code_map.py` is **not** affected (docs not indexed).

### LD-07 — MERCHANTS_V4 §1 champion chests replaced by rarity-band chests

- **what:** Chest kind roll 45/35/20 with showcase price ×0.8; later decision: narrow rarity band per chest size, artifact chest priced as fraction of band artifact price, grades may exceed tree cap.
- **where:** `docs/design/MERCHANTS_V4.md:41-45` (opened).
- **evidence (search):** DECISIONS chests (`docs/DECISIONS.md:3075-3080`); data note `data/merchants_v3.json:298` narrow-band text (sub-audit grep — UNVERIFIED here, file not opened; DECISIONS section alone suffices).
- **keep / migrate / delete:** **keep + update §1 chests in place** (rest of MERCHANTS_V4 is current per DECISIONS `:3084-3104`).
- **exact change:** Replace §1 "Chests" bullets with band table pointer (`data/merchants_v3.json`, `data/merchants_v4.json`) + DECISIONS 9 Dec evening date; keep the 45/35/20 line struck through with date.
- **risk:** Low-Medium.
- **tests:** `bash tests/run.sh -- --only bazaar_v3,pack_bands` (both test files exist in tests listing, opened).

### LD-08 — skill_tree_v2.md: the 23-node tree ST3 replaced

- **what:** "Implemented" 23-node, 4-branch Spec v2 (37 points, cap 48), Grace 143 unchanged.
- **where:** `docs/design/skill_tree_v2.md:14-27`, `:33` (file read in full, 33 lines).
- **evidence (search):** DECISIONS ST3 (`docs/DECISIONS.md:1821-1828`: "v2'nin yerini alır" — Grace 61 nodes/73 pts, Spec 82 nodes/142 pts, cap 60; supporter pass later raised Grace to 90 pts, `:2205-2206`).
- **keep / migrate / delete:** **migrate** to archive + stub (same pattern as LD-06).
- **exact change:** Stub: "Superseded 23 Nov by ST3 (DECISIONS 'İki skill tree v3'). Current trees: `data/meta/grace_v3.json`, `data/meta/spec_v3.json`, layout `docs/design/SKILL_TREE_V4.md` §6 / DECISIONS 3 Dec V7."
- **risk:** High if left — file says "Uygulanan" (implemented) in its own header.
- **tests:** grep `skill_tree_v2` in `game/scripts/`, `game/ui/`, `game/tools/`, `game/tests/` before moving (update any live pointer to the stub).

### LD-09 — SKILL_TREE_V4 §§1–5 and skill_trees_v3_nodes slot series

- **what:** SKILL_TREE_V4 proposes orbit-cluster layout keeping the two ST3 trees; its own later section abandons it for V7 trunk/crown layout. The node catalogue still lists GA_first giving slots and GA_slot3–8.
- **where:** `docs/design/SKILL_TREE_V4.md:1-40` (§1 two trees, §2 orbit clusters); `docs/design/skill_trees_v3_nodes.md:181-187` (GA_first "Eser yuvası: 2", slot3–8).
- **evidence (search):** DECISIONS: base slots 6 open from start, GA_first grants no slot, GA_slot3..6 deleted (`docs/DECISIONS.md:2278-2289`); V7 implemented, positions only (`:2908-2909`). **Own search:** `GA_slot3|GA_slot6` in `data/meta/grace_v3.json` → **0 matches**.
- **keep / migrate / delete:** **keep + banner** SKILL_TREE_V4 (mark §§1–5 superseded by its §6/V7); **update** (regenerate) the node list — it is a generated catalogue, hand edits will re-drift.
- **exact change:** Banner on SKILL_TREE_V4 §§1–5. For the node list: regenerate from `data/meta/grace_v3.json` (generator UNVERIFIED here — locate via `tools/meta/` listing before editing; do not hand-patch rows).
- **risk:** Medium (slot economy is player-visible).
- **tests:** `bash tests/run.sh -- --only trees_v3,relic_capacity` (exist); grep `GA_slot` in `data/meta/grace_v3.json` must stay 0.

### LD-10 — VN3_PLAN + Kodeksi: K1 basic-shot rule reversed

- **what:** Body basic attack as a separate payload; runeless tower fires the body shot; plan merges passives-live inventory and all-stone merchants as current-future.
- **where:** `docs/design/vn3/VN3_PLAN.md:11` (table), `:22-28` (K1), `:49-50` (K8); `docs/design/vn3/RuneCraft_Kule_Govdeleri_Kodeksi_V2.md:2` ("not yet implemented"), `:9` ("Kulelerin temel atışı vardır").
- **evidence (search):** DECISIONS reversal (`docs/DECISIONS.md:1413-1419`: "VN3 K1'i değiştirir" — no own hit, `rune_mult` formula, runeless tower does not attack); passives refunded at v12 (`:1387`); merchants V2 new-runs-only, V1 rune singles stay mana (`:1400-1404`). Code (opened): `scripts/bodies.gd:2-8` header states the no-basic-attack rule and cites VN3_PLAN K1–K4 — the citation itself now needs the banner context.
- **keep / migrate / delete:** **keep + banner** both (they are the VN3 design record; bodies.gd header links VN3_PLAN).
- **exact change:** Banner: "K1 superseded 19 Nov (DECISIONS): tower has no basic attack; body damage is `rune_mult`. K8 currency: V1 rune singles stay mana; V2 singles are stones with the N8 rate (DECISIONS QOL-N)." Update `scripts/bodies.gd:2` header reference to "K1–K4 as amended 19 Nov" in the same commit (header-only change, then regenerate CODEMAP per LD-37).
- **risk:** High — K1 is the single most-cited VN3 rule (CODEMAP bodies entry reproduces it).
- **tests:** `bash tests/run.sh -- --only vn3_bodies,vn3_graft_mechanics` (exist); grep `basic attack|temel atış` in the two docs after banner (historical lines only).

### LD-11 — vn3 Tuccar Ekonomi V2 + VN3_BACKLOG: proposals recorded since as decisions

- **what:** Gambler blank-risk % shown before payment; gambler never rolls G5; backlog items (run-end summary, Grace economy "not designed") presented as open proposals.
- **where:** `docs/design/vn3/RuneCraft_Tuccar_Ekonomi_Tasarimi_V2.md:165` (player sees blank rate), `:167` (no G5 from gambler), `:181` (net risk % visible); `docs/design/vn3/VN3_BACKLOG.md:3`, `:10-17`.
- **evidence (search):** DECISIONS: risk % deliberately hidden, permanent user preference overrides spec (`docs/DECISIONS.md:1562-1563`); v3 chests/gamble may roll G5 above tree cap (`:3077-3078`); account/KRP + prerequisite rule implemented F2/F3 (`:1435-1447`); run-end panel implemented F5 (`:1462-1464`).
- **keep / migrate / delete:** **keep + banner** both.
- **exact change:** Banner listing the three reversals (hidden odds, G5 gamble in v3 scope, F2/F3/F5 done) with DECISIONS lines above. VN3_BACKLOG: add per-item status column (done / still backlog / dropped) instead of deleting items — remaining items UNVERIFIED here (not individually traced).
- **risk:** Medium (visible-odds rule is a user-facing trust decision).
- **tests:** grep `riskin net yüzdesi|G5 çıkmaz` in the Tuccar doc after banner; `bash tests/run.sh -- --only vn3_merchants_v2,meta_run_end` (exist).

### LD-12 — crafting_v4 folder: status lines describe a pre-implementation tree

- **what:** GAP_ANALYSIS says implementation P0→P8 "not yet started" and Mode B/C absent; architecture/QA docs say "not coded/verified in game"; K-V4-09 element rule later amended for status ops; QA tables still name Poison G3 `heal_suppression`.
- **where:** `docs/design/crafting_v4/GAP_ANALYSIS_AND_DECISIONS.md:4`, `:86` (K-V4-09), `:98` (P3 future); `RuneCraft_Crafting_Engine_V4_Uygulama_Mimarisi.md:6` (opened).
- **evidence (search):** Code (opened): `scripts/rune_modes.gd:5-9` mode constants, `:30-39` `resolve_craft_mode` — V4 modes exist in live code. DECISIONS: V4 contract (`docs/DECISIONS.md:1620-1637`); 24 Nov amendment — Mode-A **status** ops keep donor element, other payloads host element (`:2228-2230`); Poison G3 is now corrosion, `heal_suppression` migrated (`:3068-3072`). Data (own grep): `data/rune_mechanics_v1.json` → `:1898` `"id": "corrosion"`, `:6408` `"heal_suppression": "corrosion"`.
- **keep / migrate / delete:** **keep + banner** folder-wide (one banner per file header); **update** GAP_ANALYSIS K-V4-09 row and any `heal_suppression` ability rows in the QA/architecture docs (or banner those rows — regenerating the 130-scenario QA corpus is out of scope here; its historical rows must not be silently rewritten).
- **exact change:** Per-file banner: "Status superseded: V4 modes implemented (`scripts/rune_modes.gd`); K-V4-09 amended 24 Nov for status ops (DECISIONS). Poison G3 rows renamed to corrosion 9 Dec." GAP `:86` row: append amendment pointer, do not rewrite the decided text.
- **risk:** High — implementers re-building Mode B/C from these docs would duplicate live code.
- **tests:** `bash tests/run.sh -- --only crafting_v4` + `bash tests/python/run.sh` (parity; AGENTS acceptance `game/AGENTS.md:81-82`); grep `henüz başlatılmadı|kodlanmış` in `docs/design/crafting_v4/` after banner (only inside banner/history).

### LD-13 — Supporter plan + matrix: plan tense, Jolt save claim, renamed slots

- **what:** Implementation plan written as future task (files `support_selector/compiler/stack` proposed); Jolt remaining time must persist in save; matrix rows still name `heal_suppression` and Water `push/backflow/wave`.
- **where:** `docs/design/supporter/RuneCraft_Supporter_Sistemi_14_Kule_Uygulama_Plani.md:4-5`; `docs/design/supporter/SUPPORTER_MATRIX.md:48` (poison G3), `:53-55` (water slots).
- **evidence (search):** DECISIONS supporter v1 implemented (`docs/DECISIONS.md:2169-2172`); Python does not model Supporter (`:2211-2212`); Jolt/supporter state is **not** saved (`:2216`). Glob (own): `scripts/support/**` → `support_data.gd`, `support_coverage.gd`, `support_runtime.gd` only (no selector/compiler/stack files). Water slot migration (`:2834-2838`); corrosion (`:3068-3072`, data grep in LD-12).
- **keep / migrate / delete:** **keep + banner** plan (history; SUPPORTER_V1.md is the implementation report); **regenerate** matrix via its generator (header of `SUPPORTER_V1.md:6-7` names `tools/support_report.py` — opened).
- **exact change:** Plan banner with the three supersessions above. Matrix: regenerate; if generator cannot emit corrosion/water rows, banner the affected rows until it can (UNVERIFIED whether generator emits them today — not run, would write).
- **risk:** Medium.
- **tests:** `bash tests/run.sh -- --only support_system` (exists); grep `heal_suppression` in `docs/design/supporter/SUPPORTER_MATRIX.md` after regen (0 expected).

### LD-14 — TUTORIAL_V1: intro presentation and duration superseded in details

- **what:** Structure introductions designed as letterbox cards with per-structure renders; intro cap "≤4 s"; seen-set description predates run-v3 bestiary handling.
- **where:** `docs/design/TUTORIAL_V1.md:52-62` (card/portraits), `:68-72` (seen sets), `:78-80` (×0.12, ≤4 s).
- **evidence (search):** DECISIONS: structure intros are world-anchored panels; enemy/tower intros pause and wait (`docs/DECISIONS.md:2988`); intro max 3.7 s, skippable (`:2853-2854`); watchtower/forge have no own models, portraits match world stand-ins (`:2866-2868`).
- **keep / migrate / delete:** **update in place** §1.5 (structure branch) and §2 duration — this doc is still the tutorial contract (its own §2 already carries a 2 Dec review revision at `:74-77`, opened).
- **exact change:** §1.5: split structure intros to world-anchored panel (`ui/structure_tag.gd` per DECISIONS `:2988` — file existence UNVERIFIED here); portrait note for watchtower/forge. §2 step 2: "≤4 s" → "≤3.7 s, skippable".
- **risk:** Low-Medium.
- **tests:** `bash tests/run.sh -- --only tutorial_v1,intro_director` (exist).

### LD-15 — CURSES_V1: roads axes replace two curse definitions; v3 scoping unstated

- **what:** dry_spring = passive mana ×0.8 and short_fuse = countdown ×0.75 as universal effects; belt/inventory-lock framing without the run-v3 exception.
- **where:** `docs/design/CURSES_V1.md:8-15` (belt), `:25-26` (the two new curses), `:49-57` (cleanse/full belt).
- **evidence (search):** DECISIONS: passive mana off under Gameplay V2 (`docs/DECISIONS.md:2743-2744`); roads_v1 rebinds dry_spring → wave-clear reward ×0.70 and short_fuse → enemy speed ×1.10 (`:2772`). **Own search to repeat:** `roads_axis` in `data/structures_v1.json` (sub-audit found `:260-272`; not re-opened here — treat exact data lines as UNVERIFIED until checked).
- **keep / migrate / delete:** **keep + banner** (classic/non-roads definitions remain the base layer; roads overrides are additive).
- **exact change:** Banner: "On roads_v1 runs dry_spring/short_fuse use roads axes (DECISIONS Stage E); in run_v3, inventory-lock effects do not apply (all slots open, `docs/DECISIONS.md:3011`)."
- **risk:** Medium (curse effects are economy-visible).
- **tests:** `bash tests/run.sh -- --only curses,gameplay_v2_stage_e` (exist); grep `passive mana|mana_regen` in CURSES_V1 after banner.

### LD-16 — ENEMIES_V3 timing + STRUCTURE_DIRECTION scope (minor)

- **what:** ENEMIES_V3 schedules necromancer/clockwright first appearances in biome 2; STRUCTURE_DIRECTION briefs world structures without noting run-v3 removes world structures.
- **where:** `docs/design/ENEMIES_V3.md:21`; `docs/design/STRUCTURE_DIRECTION.md:1-29` (read; rules themselves are model-quality rules, still usable for classic structures and castle pieces).
- **evidence (search):** DECISIONS: enemies v3 implemented with data-keyed behaviours (`docs/DECISIONS.md:2991-2995`); run-v3 scope removes structures (`:3009`); castle-court scope (only letter-wings mount, world structures do not) (`:3060-3066`). Run-v3 first-appearance biomes differ (sub-audit cites `run_v3/BALANCE.md:66-67` — UNVERIFIED here, lines not opened).
- **keep / migrate / delete:** **keep + banner** (scope note only; no rule text contradicts a DECISIONS line that I opened).
- **exact change:** One-line banners: ENEMIES_V3 "first-appearance timing governed by run_v3 BALANCE/data; classic design implemented Dec 4"; STRUCTURE_DIRECTION "applies to classic structures and castle pieces; run-v3 has no world structures."
- **risk:** Low.
- **tests:** None (doc-only); link check by grep.

### LD-17 — wind_rune.md: "design proposal; not implemented" is stale

- **what:** Header says design-only, nothing produced/run; body correctly warns that RUNE_MECHANICS/CRAFTING_V3 are historical (good practice to copy).
- **where:** `docs/design/wind_rune.md:3-7`, `:11-17`.
- **evidence (search):** DECISIONS wind implementation candidate, 14 families/70 abilities (`docs/DECISIONS.md:1762-1768`). Data (own grep): `data/rune_mechanics_v1.json` → `:4832` `"wind":`, `:4955` `"id": "wind_hit"`.
- **keep / migrate / delete:** **keep + banner**.
- **exact change:** Banner: "Implemented as provisional candidate (DECISIONS Wind section, 22 Nov; numbers unapproved). §1 '13 runes' snapshot is dated 22 Nov."
- **risk:** Low.
- **tests:** `bash tests/run.sh -- --only wind_rune` (exists).

### LD-18 — meta GDD + LUTUF plan: the pre-ST3 economy in full

- **what:** 143-node Grace / 202-node Spec, cap 48, 1 KRP = +1 spec capacity, 226 KRP total, Crafting-V3-only framing, "game code not written yet" status.
- **where:** `docs/design/meta/GDD_Lutuf_Uzmanlik_v1.md:8`, `:27`, `:30`; `docs/design/meta/LUTUF_UZMANLIK_PLAN.md:19-24`.
- **evidence (search):** DECISIONS ST3 replaces both trees and the capacity economy (`docs/DECISIONS.md:1821-1835`); supporter pass changes Grace totals (`:2205-2206`); Crafting V4 three modes replace Crafting-V3-only (`:1624-1627`); run-v3 hides old Spec profiles (`:3053`).
- **keep / migrate / delete:** **migrate** both to archive + stub (they are the largest superseded-design surfaces; stubs must keep the F2/F3-era account-migration rationale pointer for save work — DECISIONS ST3 account migration paragraph is the current summary).
- **exact change:** Stub: "Superseded by ST3 (23 Nov) and run-v3 Faith Tree (6 Dec). Current: `data/meta/grace_v3.json`, `spec_v3.json`, `faith_tree_v1.json`; DECISIONS ST3 + Koşu v3 sections. Kept for account-migration history (v1→v2) — see DECISIONS ST3."
- **risk:** High if unmoved (two full "approved design" documents describe a dead economy).
- **tests:** grep `LUTUF_UZMANLIK|GDD_Lutuf` in `game/scripts/`, `game/tools/`, `game/tests/` before moving; `bash tests/run.sh -- --only trees_v3` after stub (doc-only, should be unaffected).

### LD-19 — KENNEY_REMAKE_MAP: stopped programme still presented as the plan

- **what:** "Rebuild every game model from Kenney from scratch; retire voxel pipelines" proposal with open decisions.
- **where:** `docs/design/KENNEY_REMAKE_MAP.md:3-10`, `:26-29`.
- **evidence (search):** Programme stopped by user decision recorded in TODO (`game/TODO.md:618`: Kenney remake "DURDU", voxel system continues — opened). Voxel pipelines continued after that date (DECISIONS castle/summon/enemy builds: `:2897-2907`, `:2969-2971`). **Own search:** `kenney` (case-insensitive pattern used: `kenney`) in `game/scripts/` → **0 matches** (grep returned no matches). No explicit "Kenney rejected" line in DECISIONS was found by the sub-audit — mark that specific claim UNVERIFIED; the TODO:618 user decision + continued voxel work is the proof.
- **keep / migrate / delete:** **migrate** to archive + stub.
- **exact change:** Stub: "Stopped by user decision (TODO Kenney section, `TODO.md:618`). Voxel forge pipelines continued. Mapping tables kept as archive only."
- **risk:** Medium (asset producers could restart a dead pipeline).
- **tests:** grep `KENNEY_REMAKE` in `game/production/`, `game/tools/` before moving (update pointers to stub).

### LD-20 — VFX design cluster: executed/rejected passes still read as plans

- **what:** (a) Per-ability pass designed as the real pass; (b) Gatekeeper blend plan phases 1–3 as future work; (c) VFX_V3_3D process section still stops at "Fire first, write REVIEW_FIRE and stop"; (d) pack map presented as pure runtime map.
- **where:** `docs/design/vfx/VFX_PER_ABILITY_V1.md:3-8`, `:22-26`; `docs/design/vfx/GATEKEEPER_BLEND_PLAN.md:18-34`; `docs/design/vfx/VFX_V3_3D.md:55-58`, poison row `:43` (`heal_suppression`); `docs/design/vfx_pack_map.md:1-13`.
- **evidence (search):** DECISIONS: C2 per-ability pass rejected as 2D-in-3D, Gatekeeper rebuild, Fire approved (`docs/DECISIONS.md:2928-2932`); corrosion rename (`:3068-3072`, data grep LD-12). VFX_V3_3D itself opened (its §0 budgets are explicitly carried forward at `:34-35`, so the design rules survive — only the process status lags).
- **keep / migrate / delete:** **keep + banner** GATEKEEPER_BLEND_PLAN ("executed via VFX_V3_3D; see phase reports") and vfx_pack_map (add date + "pack layer only; ability shapes governed by VFX_V3_3D"); **move** VFX_PER_ABILITY_V1 to archive with stub (its §0 budgets remain cited by V3_3D — stub must point to §0); **update** VFX_V3_3D §3 status line + poison row name.
- **exact change:** As above, per file. Do not delete §0 of PER_ABILITY (V3_3D:34-35 depends on it).
- **risk:** Medium (VFX acceptance gates in TODO still reference ≥9/10 scores — doc banners must not imply those gates closed).
- **tests:** `bash tests/run.sh -- --only vfx_v3_all,vfx_system` (exist); grep `REVIEW_FIRE` in VFX_V3_3D after update.

### LD-21 — LOOT_FEEL_V1 rule 4 (pre-selection) reversed 9 Dec

- **what:** "Best card is pre-selected in keep-one packs" — later user decision: no auto-selection, player clicks.
- **where:** `docs/design/LOOT_FEEL_V1.md:23-24`.
- **evidence (search):** TODO Dec 9 P4 (opened, `game/TODO.md:80`: no auto-selection, all cards closed, click selects + Tut takes). Code (own grep): `_preselected` in `game/ui/` → only `ui/pack_stage.gd:51` declaration and `:206` reset to `false` (opened `:195-224`) — never set true, never read elsewhere in `ui/`.
- **keep / migrate / delete:** **update in place** rule 4 (stricken + dated note). Note DECISIONS loot section (`docs/DECISIONS.md:2935-2936`) still states pre-selection — flag for the DECISIONS owner under LD-39 rather than silently diverging here.
- **exact change:** Rule 4 → "No pre-selection (user, 9 Dec P4): cards arrive closed; click selects, Tut confirms. Supersedes the Dec 3 pre-select rule."
- **risk:** Low.
- **tests:** `bash tests/run.sh -- --only pack` — no single pack test file confirmed; use `bash tests/run.sh -- --only v8` (exists) + UI suite `tests/rendered.sh` GPU gate UNVERIFIED in this text copy.

---

## Top-level docs (`docs/*.md`)

### LD-22 — PROJECT_OVERVIEW: index doc describing the Nov 1 game

- **what:** GL Compatibility renderer; classes/rarity/passive slots as core idea; save format v4; `--auto` auto-starts waves; 64×64 default large world; six classes/passive rolls/blood-oath architecture; commands pointing at missing files (`rules/python/test_mechanics.py`, `docs/research/parity/REPORT_ebacc10.md`).
- **where:** `docs/PROJECT_OVERVIEW.md:3-8`, `:13-19`, `:28-31`, `:52-54`, `:68-70`, `:83-87` (opened `:1-90`).
- **evidence (search):** Renderer: `project.godot:22` `forward_plus` (opened). Passives: `scripts/towers.gd:3-5` removed from live play (opened). Manual start/no passive mana: `data/rune_mechanics_v1.json:595` `passive_mana:false`, `:5370` `manual_start:true` (grep + opened `:590-604`). Save version: `scripts/save_codec.gd:52` `VERSION := 14` (opened). Missing paths (own globs): `rules/python/test_mechanics.py` → no files; `docs/research/parity/*` → no files (correct path `docs/reports/parity/PARITY_REPORT.md` exists, glob opened). Compact world: DECISIONS `:2261-2264`.
- **keep / migrate / delete:** **migrate**: move current text to `docs/reports/2026-11-01/PROJECT_OVERVIEW.md` (history) and replace the top-level file with a short current stub (below). A banner alone is insufficient — the Running/flags/architecture sections are operational and wrong.
- **exact change:** New stub (≤40 lines): game one-liner, "DECISIONS.md is binding; CODEMAP.md is the file index; README for controls", current defaults (run_v3 on for real play, Forward+ desktop/GL mobile, bodies+supporters, no passives in live play, manual wave start), and the three acceptance commands from `game/AGENTS.md:80-87`. Keep the old file's dated measurements only in the archived copy.
- **risk:** High — this is the doc reviewers/planning agents are sent to first (`:1`), and its own "further reading" list points at dead paths.
- **tests:** After stub: glob every path named in the stub; `bash tests/run.sh`, `bash tests/python/run.sh` per AGENTS acceptance (not run in this doc audit).
- **Save note:** none (doc only; legacy save readers are code, untouched).

### LD-23 — RUNE_MECHANICS.md: v1/v2 spec whose numbers and rejections were each replaced

- **what:** Depth ×0.72/width/budget rules; incompatible grafts rejected; Mana mark radius collection; pre-v2 economy; 13-rune catalogue without Wind; Poison G3 heal-suppression, Water push/wave slots.
- **where:** `docs/RUNE_MECHANICS.md:1-16` (status/date/test claims), `:52-53` (rejection), `:68-69` (catalogue rows) (opened `:1-70`; §5/§8 lines per sub-audit — treat deeper line numbers UNVERIFIED here).
- **evidence (search):** DECISIONS: every graft works (`docs/DECISIONS.md:39`); width/Mana resolution (`:169`); vNext pressure model + removed caps (`:1321-1332`); BA18 depth (`:951-954`); victim-only strongest converter (`:100-106`); corrosion (`:3068-3072`); water slots (`:2834-2838`); Wind catalogue (`:1762-1768`, data grep LD-17). Missing test file: `rules/python/test_mechanics.py` glob → no files (LD-22).
- **keep / migrate / delete:** **keep + banner** (DECISIONS precedence already states older docs are kept marked superseded, `docs/DECISIONS.md:5-7`). Do not delete: its §1 event model is still the mental model graft semantics (pickless legacy) refer to.
- **exact change:** Banner listing supersessions in order: decision 16 (no rejection) → economy v2 → BA18/RuneKit numbers → V4 modes → corrosion/water migrations → Wind. Fix the two dead paths in its header (`:14-15`) to `tests/python/run.sh` and `docs/reports/parity/PARITY_REPORT.md`.
- **risk:** High if unbannered (it calls itself the working spec at `:1-6`).
- **tests:** `bash tests/python/run.sh` (compiler parity suite per AGENTS:90-91); grep `test_mechanics.py` in `docs/` after fix.

### LD-24 — MECHANICS_V2 + ECONOMY_STACKING: dated measurements, live-sounding rules

- **what:** MECHANICS_V2 presents ×0.72/×0.75/generation/budget rules as current and `model="v1"` as the restore switch; ECONOMY_STACKING (31 Oct) recommends a per-tower Mana cap and lists the ×3 shop cap.
- **where:** `docs/MECHANICS_V2.md:6-7`, `:13-20`; `docs/ECONOMY_STACKING.md:1-6`, `:36-49` (both opened).
- **evidence (search):** DECISIONS: width×Mana resolved by decision 12 (`docs/DECISIONS.md:169`) — ECONOMY_STACKING's open risk is closed there; RuneKit model replaces v2 coefficients (`:1312-1314` model `vnext`); BE all-payload carriers (`:1274-1282`); economy v2 shop (`:83-94`).
- **keep / migrate / delete:** **keep + banner** both; optional **move** to `docs/reports/` in a later docs tidy (not required for correctness once bannered — moving breaks links from PROJECT_OVERVIEW:15,17 and DECISIONS `:162`).
- **exact change:** Banner: "Measurements of 2026-11-01/10-31 under model v1/v2. Current coefficients: Rune Kit vNext + BA18 (DECISIONS). Do not implement from the tables."
- **risk:** Low (both are dated in their titles).
- **tests:** None (doc-only).

### LD-25 — CRAFTING_V3: pick semantics live, everything around them replaced

- **what:** "Keep 0.72 depth and event budget; off-carrier ×0.5/ICD; mini summons decision 16; save v5" as the unchanged frame.
- **where:** `docs/CRAFTING_V3.md:6-8`, `:23-26`, `:48`, `:52` (opened `:1-60`).
- **evidence (search):** DECISIONS: pick/legacy semantics still binding (`docs/DECISIONS.md:44`, `:187-204`); RuneKit removes off-carrier ICD/×0.5, mini caps, budgets (`:1327-1332`); BA18 depth (`:951-954`); save v14 (`scripts/save_codec.gd:52`, opened); corrosion/water migrations (`:3068-3072`, `:2834-2838` — table rows for those abilities lag).
- **keep / migrate / delete:** **keep + banner; update rule 4** (the "unchanged" list) in place. **Do not delete** — pickless-node legacy semantics are load-bearing for old saves (DECISIONS `:44`).
- **exact change:** Banner + replace rule 4 with pointer: "Depth/power: BA18 + RuneKit pressure (DECISIONS). Caps listed here were removed 9 Nov. Save: v14 writer, v5 nodes load as legacy."
- **risk:** Medium.
- **tests:** `bash tests/run.sh -- --only crafting_v3` (exists: `test_crafting_v3_*.gd` in tests listing); Python parity via `bash tests/python/run.sh`.

### LD-26 — TOWERS_AND_PASSIVES: the passive contract

- **what:** Six classes, rarity passive slots, 10 passive runes with tiers, `towers.gd apply()` transform as implementation contract.
- **where:** `docs/TOWERS_AND_PASSIVES.md:1-22`, `:46-58`, `:60-73` (opened `:1-80`).
- **evidence (search):** `scripts/towers.gd:3-5`: passive system removed from live play, predicates remain only for pre-v12 save migration (opened). DECISIONS: bodies V2 (`docs/DECISIONS.md:1377-1378`); v12 migration refunds passives (`:1387`); Breaking Point threshold-only amendment to its Poison-cap claim (`:43` decision 20 — sub-audit cites doc `:187-189`, not opened here, UNVERIFIED line).
- **keep / migrate / delete:** **keep + banner**. Explicitly **do not delete**: it is the only readable spec of what pre-v12 passive items were, which the save migration must keep validating.
- **exact change:** Banner: "Superseded by VN3 bodies (18 Nov) and VN3-2b passive removal. Kept solely to explain pre-v12 save validation/refund (`scripts/towers.gd:52-62` predicates). No live producer may create passives."
- **risk:** Medium.
- **tests:** `bash tests/run.sh -- --only towers,save` (exist); grep `passive_ok` in `scripts/` must still resolve (code untouched by doc change).

### LD-27 — PACKS.md: passive pack kinds removed

- **what:** Six passive pack themes + tower-by-class packs as the shop design.
- **where:** `docs/PACKS.md:17-32`, `:46-50`, `:54` (opened `:1-60`).
- **evidence (search):** Code (opened): `scripts/packs.gd:3-4` passive pack kinds removed with the passive system; `:15-18` `removed_kinds()` is save-migration surface only.
- **keep / migrate / delete:** **keep + banner**.
- **exact change:** Banner: "Passive packs removed VN3-2b; live packs roll v2 bodies (packs.gd). Saved passive-pack escrows still validate/settle via removed_kinds — do not delete that reader."
- **risk:** Medium.
- **tests:** `bash tests/run.sh -- --only packs` (exists).

### LD-28 — WORLD_FOG.md: entry stages and world size are the Nov 1 map

- **what:** Fixed entry distances 24/34/46/60/76/96, 64×64 world, save v3, "content points: data only, no gameplay yet".
- **where:** `docs/WORLD_FOG.md:3-5`, `:10`, `:23`, `:30-32`, `:38-40` (opened `:1-50`).
- **evidence (search):** DECISIONS: BD/D1 six permanent camps replace the fixed schedule, exploration never moves entries (`docs/DECISIONS.md:37`); compact 52 (`:2261-2264`); roads_v1 content is live gameplay (`:2751-2757`); save v14 (`scripts/save_codec.gd:52`).
- **keep / migrate / delete:** **keep + banner**.
- **exact change:** Banner with the three replacements; update the `:38-40` schedule line to struck-through historical with pointer to decision 14.
- **risk:** Low.
- **tests:** `bash tests/run.sh -- --only roads_v1,layout_v2` (exist) — doc-only change, listed for the implementer.

### LD-29 — ASSET_WORKFLOW.md UI section: operational how-to for a retired tool

- **what:** "UI art comes only from Penpot" + pull scripts requiring a running Penpot Docker stack; "No abandoned Python UI generators are retained."
- **where:** `docs/ASSET_WORKFLOW.md:27-37` (opened `:1-50`; voxel sections `:3-25` are current).
- **evidence (search):** DECISIONS: factory is the sole source for new 2D assets, Penpot "completely removed, never used again" 29 Nov (`docs/DECISIONS.md:2354-2367`); AGENTS (`game/AGENTS.md:42-44`, opened). **Own globs:** `production/ui_design/pull_penpot*` → no files; `tools/asset_factory_2d/*` → `cli.py`, `preview_*.py`, `motion.py`, `bench.py` present. `production/archive/penpot_2026-11-29/*` glob → no files in this text copy (archive presence UNVERIFIED here; DECISIONS/AGENTS still name it).
- **keep / migrate / delete:** **update in place** (this is a working instruction, not history — banner alone would leave broken commands).
- **exact change:** Replace `:27-37` with: factory pointer (`tools/asset_factory_2d/`, `docs/asset_factory/`), legacy `assets/ui/` exports stay until replaced by factory publications, archive location for Penpot tooling. Keep voxel sections unchanged. The "latest terrain export" line (`:21-22`) is UNVERIFIED — check `production/exports/` before touching it.
- **risk:** High (an agent following this today tries to start a retired Docker stack).
- **tests:** After edit: every command in the file must glob-exist; `python3 tools/verify_layout.py` per AGENTS acceptance (content UNVERIFIED for md commands).

### LD-30 — UI_OVERHAUL + UI_REVIEW: Penpot-era plan and pause behaviour

- **what:** UI_OVERHAUL is a Penpot-only plan "awaiting approval"; UI_REVIEW documents Space/1/2/3 inspector hotkeys and "game keeps running" inspector pause.
- **where:** `docs/UI_OVERHAUL.md:1-8`; `docs/UI_REVIEW.md:3-5`, `:37-38` (opened).
- **evidence (search):** DECISIONS: factory gate passed, implementation started (`docs/DECISIONS.md:2376-2379`); Model A removes tactical pause, Esc menu locks actions (`:2737-2742`); fixed diagonal camera (`:25` decision 2).
- **keep / migrate / delete:** **keep + banner** both (historical plan/review; UI_RULES.md is the current contract — opened `:1-30`, factory/1:1 rules current).
- **exact change:** Banner each: UI_OVERHAUL → "Penpot retired 29 Nov; current rules UI_RULES.md + 2D Factory"; UI_REVIEW → "pause/hotkey behaviour superseded by Model A; grade-light/craft-order observations kept as history".
- **risk:** Low.
- **tests:** None (doc-only).

### LD-31 — VFX top docs: heads and generated matrix lag the Nov 22–Dec 3 rebuilds

- **what:** VFX_ARCHITECTURE head ("work copy, awaiting approval", 8 Nov); VISUAL_GUIDE element table without Wind and depth×0.72 fading rule; IMPLEMENTATION_REPORT counts (13 runes/47 abilities/7 enemies/6 classes); COVERAGE_MATRIX totals (47/15/7/6) with crafting-v3 composition rule.
- **where:** `docs/VFX_ARCHITECTURE.md:1-5`; `docs/VFX_VISUAL_GUIDE.md:19-41`; `docs/VFX_IMPLEMENTATION_REPORT.md:15-17`, `:35-36`; `docs/VFX_COVERAGE_MATRIX.md:3-9`, `:171`, `:179` (opened).
- **evidence (search):** DECISIONS: user-pack VFX rebuild 22 Nov (`docs/DECISIONS.md:1649-1655`); VFX v3 Gatekeeper rebuild (`:2928-2932`); Wind 14th family (data grep LD-17). MATRIX is generated (`:3` names its generator) — regeneration UNVERIFIED (not run; it writes the file).
- **keep / migrate / delete:** **keep + banner** ARCHITECTURE head + VISUAL_GUIDE (update element table by adding Wind row from `data/vfx_styles_v1.json` — values UNVERIFIED here, read the JSON first); **regenerate** COVERAGE_MATRIX; IMPLEMENTATION_REPORT keep+banner as dated report.
- **exact change:** As above. Status-priority order claims (VISUAL_GUIDE `:38-39`) UNVERIFIED against current `data/vfx_styles_v1.json` — do not restate without opening that file.
- **risk:** Medium (VFX size/acceptance rules are referenced by tests; banner must not claim gates closed).
- **tests:** Regenerate matrix, then `bash tests/run.sh -- --only vfx_system,visual_coverage` (exist).

### LD-32 — SANDBOX.md: schema for a tower model that no longer exists

- **what:** 13 rune ids (no wind); depth ×0.72, siblings ×0.75, off-carrier ×0.5/2 s rules; tower JSON with `class/rarity/passives` as the live schema; large = 64×64; HP curve 1.22/wave.
- **where:** `docs/SANDBOX.md:31-39`, `:54`, `:67-68`, `:77-93` (opened `:1-100`).
- **evidence (search):** Data (own grep): wind family `:4832`. DECISIONS RuneKit removals (`docs/DECISIONS.md:1327-1332`). Code (own grep): `tools/sandbox.gd:389-402` still parses legacy `class/rarity/passives` — so the doc accurately describes vestigial parsing, but presents it as the tower model; live towers are bodies (`scripts/towers.gd:3-5` passive removal, opened). Sandbox liveness of those fields UNVERIFIED (not run).
- **keep / migrate / delete:** **update in place** (sandbox is a daily tool; `docs/sandbox/*.json` fixtures glob-confirmed present).
- **exact change:** Rune list += wind; rules bullets → pointer to DECISIONS RuneKit/BA18; towers section: mark class/rarity/passives "legacy parsing, retained for old experiment files; new experiments use body fields" — only after confirming which body field the sandbox accepts today (open `tools/sandbox.gd` tower-placement code first; UNVERIFIED here).
- **risk:** Medium (wrong experiment schema wastes balance time, not saves).
- **tests:** `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` (AGENTS acceptance, `game/AGENTS.md:84`).

### LD-33 — Generated rune reports: snapshots regenerated never, templates stale

- **what:** RUNES_REPORT generated from spec but predates Wind and carries the old "package of all open abilities" model sentence; VNEXT report is the 9 Nov snapshot (13×5, save v11, Penpot glyph fallback); DEV_MODE_GUIDE lists Grant-passive and "all 13 runes".
- **where:** `docs/RUNES_REPORT.md:3`, `:12`; `docs/RUNE_VNEXT_IMPLEMENTATION_REPORT.md:3`, `:7-9`, `:31`; `docs/RUNE_VNEXT_DEV_MODE_GUIDE.md:29`, `:58-59` (all opened).
- **evidence (search):** Template source (own grep): `tools/rune_report.py:92-93` contains the stale model sentence — fix the generator, not only the output. Wind grep in RUNES_REPORT (own): pattern `wind|Wind|Rüzgâr` → only the `window_s` false hit at `:51` (no Wind section). Save v14 (`scripts/save_codec.gd:52`). Penpot retired (`docs/DECISIONS.md:2366-2367`).
- **keep / migrate / delete:** **keep + banner** all three as dated snapshots; **regenerate** RUNES_REPORT after fixing `tools/rune_report.py:92-93` (regeneration outcome UNVERIFIED — not run in this read-only audit).
- **exact change:** Generator template: replace package sentence with picked-mechanic sentence matching DECISIONS `:1315-1320`. DEV_MODE_GUIDE: remove Grant-passive row, 13→14 runes, Penpot glyph paragraph → factory icon pointer.
- **risk:** Medium (these are the docs a balance session actually opens).
- **tests:** Regenerate + diff (Wind section appears, no hand numbers); `bash tests/run.sh -- --only dev_mode,descriptions_current` (exist).

### LD-34 — Gameplay Overhaul v1/v2 + PLAN_BALANCE_V1: proposals the V2 rewrite overtook

- **what:** Both overhauls self-label as design-not-code proposals preserving six classes/passives/Crafting-v3; v2 additionally cancels the Wind rune and targets 11 classes/47 abilities; PLAN_BALANCE_V1 (5 Nov) sequences phases around passives and placeholder structure numbers.
- **where:** `docs/RuneCraft_Gameplay_Overhaul_v1.md:5-7`, `:28`; `docs/RuneCraft_Gameplay_Overhaul_v2.md:5-9`, `:30`, `:517` (grep hit, opened via grep + header read); `docs/PLAN_BALANCE_V1.md:1-7` (opened `:1-30`; deeper phase lines UNVERIFIED here).
- **evidence (search):** DECISIONS: gameplay_v2 contracts supersede overhaul v1/v2 where they conflict (`docs/DECISIONS.md:2749-2750`); Model A (`:2758-2760`); Wind implemented (data grep LD-17); bodies+supporters 14+14 (`:2175-2177`).
- **keep / migrate / delete:** **keep + banner** all three (they are the recorded proposals Gameplay V2 reacted to; DECISIONS already names the supersession at `:2749-2750` — banners should cite it verbatim).
- **exact change:** Banner: "Proposal, superseded where conflicting by docs/gameplay_v2/ contracts + DECISIONS 1–2 Dec (Model A). Wind was not cancelled in the shipped design (14th family, provisional)."
- **risk:** Low (self-labelled proposals), except the Wind line which reads as a decision.
- **tests:** None (doc-only).

### LD-35 — PERF.md + CODE_REVIEW_2026-11-01: dated, correctly dated

- **what:** PERF measures GL Compatibility iGPU (1 Nov); CODE_REVIEW is the v3-save era review. Neither claims to be current except by omission of a banner.
- **where:** `docs/PERF.md:1-5`; `docs/CODE_REVIEW_2026-11-01.md` (not opened beyond sub-audit citation — treat its internal lines UNVERIFIED here).
- **evidence (search):** Renderer switch to Forward+ desktop (`docs/DECISIONS.md:1130-1137`, opened; `project.godot:22-23`).
- **keep / migrate / delete:** **keep + banner** (one line each: "measurements under GL Compatibility, pre-Forward+ (8 Nov); historical").
- **risk:** Low.
- **tests:** None.

Checked with **no material contradiction** (opened headers): `docs/UI_RULES.md:7-18` (1:1/factory rules match DECISIONS `:2471-2477`); `docs/PLAYER_GUIDE.md:63-64` (VN3-2b passive removal correctly stated); `docs/design/run_v3/EVENTS_V2.md:3-17` (self-identifies as the successor); `docs/design/REWORK_PLAN_2026-12-06.md:3` (already bannered as replaced — the model for LD-01/06/08/18 banners). `docs/NAMES_PROPOSALS_gpt6luna.md` and `docs/tartisma.md` were **not** opened in this audit — no verdict (UNVERIFIED).

---

## README / CODEMAP / DECISIONS header

### LD-36 — README.md: six stale claims in the front door doc

- **what:** (a) "default renderer is GL Compatibility"; (b) "passive runes" in the feature list; (c) controls: "B builds", speeds 1/2/3 only, no rebinding/Craft/Tab/Home; (d) "Current limits include no audio"; (e) four screenshot images that do not exist; (f) asset-workflow link described as explaining Penpot.
- **where:** `game/README.md:3-4`, `:15-21`, `:23-27`, `:40`, `:51-52` (read in full).
- **evidence (search):** (a) `project.godot:22` `forward_plus`, `:23` mobile `gl_compatibility` (opened); DECISIONS BD/D8 (`docs/DECISIONS.md:1133-1134`). (b) `scripts/towers.gd:3-5` (opened). (c) `scripts/keybinds.gd:17-24` defaults: N start, 1/2/3/**5** speeds, C craft, B **shop**, Tab panel (opened); rebinding via Settings (`:2-6`); build-mode removal (DECISIONS `:255-259`). (d) `scripts/audio/audio_director.gd:1-6` (opened) + DECISIONS audio merged, candidates default-on for testing (`:2653-2658`); inventory grep `assets/audio.*\.ogg` → 100+ hits (truncated at limit, `inventory/assets_files.txt`). (e) **Own searches:** glob `docs/images/**` → no files; grep `docs/images` in `inventory/assets_files.txt` → 0 matches. Whether the public GitHub repo renders them from another branch is UNVERIFIED. (f) LD-29.
- **keep / migrate / delete:** **update in place** (README is user-facing; banner-only is not acceptable).
- **exact change:** (a) "Desktop renderer is Forward+; mobile is GL Compatibility (`project.godot`)." (b) Delete "passive runes", add "tower bodies & supporters". (c) Rewrite controls paragraph from keybinds.gd defaults + "keys are rebindable in Settings → Controls". (d) Replace with approval rule: candidate audio plays by default in the test setting; only approved audio ships (DECISIONS `:2624-2625`). (e) Recapture screenshots into `docs/images/readme/` or delete the image block. (f) Link text → factory workflow (LD-29).
- **risk:** High (new contributors set compatibility features / look for passives/audio that contradict the build).
- **tests:** Glob every README path/link target; `bash run.sh` smoke is a host/GPU gate (UNVERIFIED here); grep `GL Compatibility|passive|no audio` in README after edit → 0 live claims.

### LD-37 — CODEMAP: generator blind spots + output regenerated before the Dec 9–10 additions

- **what:** Whole directories missing from the map (audio, dev, tutorial/containers UI, balance_calc, meta/audio data, merchants_v4 data) and individual Dec 9–10 files missing (round_tiles, chest3d, effect/work_gate/muse tools), plus stale line counts.
- **where:** Claim `docs/CODEMAP.md:3`; generator sections `tools/code_map.py:16-28`, data glob `:96-103`; missing-file examples below.
- **evidence (search):** **Own greps in `docs/CODEMAP.md`:** `scripts/dev/|scripts/world/round_tiles|scripts/audio/` → **0 matches**; `narrator_panel|coach_overlay|hud_anchors|responsive_root|auto_fit_grid|chest3d` → **0**; `balance_calc|effect_items|effect_review|muse_jobs|work_gate` → **0**. Files exist (own globs/reads): `scripts/world/round_tiles.gd:2-8` header dated 10 Dec; `ui/chest3d.gd:2` dated 9 Dec; `scripts/audio/audio_director.gd` + `audio_labels.gd`; `scripts/dev/*.gd` (5 files, glob); `ui/tutorial/*.gd`, `ui/containers/*.gd` (glob); `tools/balance_calc/*.py` (5 files, glob); `tools/effect_items.py`, `effect_review.py`, `muse_jobs.py`, `work_gate.py` (globs); `data/merchants_v4.json` (glob) absent from CODEMAP data list (`docs/CODEMAP.md:1011-1040`); `data/meta/*.json` (6 files) and `data/audio/*.json` (2 files) excluded by the `data/*.json` glob at `tools/code_map.py:97`. Stale counts: CODEMAP claims `ui/merchant_panel.gd` (1764) at `:341` but the file continues past `:1774` (opened); `scripts/game.gd` (3627) at `:69` but continues past `:3634` (opened). CLAUDE instruction to regenerate exists (`game/CLAUDE.md:14-16`, opened).
- **keep / migrate / delete:** **update generator + regenerate** (never hand-edit CODEMAP.md).
- **exact change:** In `tools/code_map.py:16-28` add sections/globs: `scripts/audio/*.gd`, `scripts/dev/*.gd`, `ui/tutorial/*.gd`, `ui/containers/*.gd`, `tools/balance_calc/*.py`, `tools/*/*.py` is too broad (research probes) — enumerate `tools/meta/*.py` etc. explicitly or document the exclusion in CODEMAP header; extend Data section to `data/meta/*.json` + `data/audio/*.json`. Regenerate: `python3 tools/code_map.py`. Add the header caveat if any subtree stays excluded.
- **risk:** Medium — agents trust CODEMAP as complete (`CLAUDE.md:14` "Start here instead of re-reading the tree").
- **tests:** Regenerate twice (idempotent diff empty second time); spot-glob: every file in LD-37 evidence list appears in regenerated CODEMAP; `bash tests/run.sh -- --only v8` sanity (CODEMAP list includes test harness files).

### LD-38 — CODEMAP inherits stale source headers ("Penpot is the design source")

- **what:** CODEMAP reproduces headers that present Penpot as the living source (skin/hud and similar), while the factory is the sole source for new art and Penpot exports are legacy-until-replaced.
- **where:** `docs/CODEMAP.md:389` (skin), `:309` (hud); sources `ui/skin.gd:2-3`, `ui/hud.gd:5` (opened).
- **evidence (search):** DECISIONS factory/Penpot-retired (`docs/DECISIONS.md:2354-2367`, opened); AGENTS legacy-stays rule (`game/AGENTS.md:42-44`, opened). Nuance: the legacy textures themselves are still loaded (migration is gradual, DECISIONS `:2358-2359`) — headers must say "legacy Penpot export", not pretend the files are gone, and not present Penpot as the design source.
- **keep / migrate / delete:** **update source headers + regenerate CODEMAP** (LD-37). Fix only headers I verified: `ui/skin.gd:2-3`, `ui/hud.gd:5`. Other Penpot mentions in CODEMAP (bar, camp_inspector, rune_ui, etc.) were **not** individually opened — UNVERIFIED per file; triage before editing.
- **exact change:** skin.gd header → "Legacy Penpot-exported HUD textures (retired as design source 29 Nov 2026; new art only from the 2D Factory). Loaded until each piece is replaced." hud.gd similarly.
- **risk:** Low (comment-only), but header edits must not touch code.
- **tests:** Regenerate CODEMAP; `bash tests/run.sh -- --only v8,ui` equivalents exist (v8 test file listed); grep `Penpot is the design source` in `ui/` → 0 after fix.

### LD-39 — DECISIONS.md itself lags in four places

- **what:** (a) Header "Last update: 2026-11-04" over content through 11 Dec; (b) run-v3 flag note says `new_runs_v3` closed until playable; (c) layout_v5 spacing "×1.5"; (d) decision table (rows 1–21) has no navigation to the later sections that replace its numbers.
- **where:** `docs/DECISIONS.md:3`, `:24-44` (table), `:2983` (×1.5 — line opened in full read), `:3016` (flag note).
- **evidence (search):** (a) Latest section opened: `:3147-3164` dated 11 Dec 2026. (b) Code (opened): `scripts/game.gd:222-225` "ON for real play since 2026-12-08", default `not --script`. (c) Code (opened): `scripts/world/world_spread.gd:5-8` SCALE 1.15, was 1.5. (d) Supersessions inside the file itself: AP (`:692-695`), BA18 (`:951-954`), RuneKit (`:1308-1310`).
- **keep / migrate / delete:** **update in place** (binding doc; highest doc-edit priority after LD-29/LD-36).
- **exact change:** (a) Header date → 2026-12-11 (or drop the date, keep "append-only dated sections"). (b) Replace `:3016` sentence with the game.gd:222-225 fact. (c) `×1.5` → `×1.15 (spacing rules, not map growth)`. (d) Add a 3-line navigation note under the table: "Numbers in rows 1–21 are amended by dated sections below (AP, BA18, RuneKit vNext, VN3, Gameplay V2/Model A, Run v3) — latest section wins."
- **risk:** Medium — every other banner cites this file; its own stale lines undermine them.
- **tests:** Grep the four corrected strings; no code tests (doc-only). Cross-check LD-37 regeneration after any CODEMAP-cited DECISIONS lines move (they do not move in this edit).

---

## TODO.md

Status semantics (opened): `[ ]` to do · `[~]` in progress · `[x]` done (verified) · `[!]` problem/decision pending (`game/TODO.md:4`); header date `2026-12-10` (`:5`) while Dec 11 work is appended at `:11-31`. Mechanism of most drift below: closure is recorded in a sub-bullet or tail sentence ("bitti", "[x] …") without flipping the parent — visible repeatedly at `:11-16`, `:22-31`, `:37-39`, `:145-152`.

### LD-40 — Dec 10–11 parents still `[~]` over done sub-bullets/code

- **what:** review_fixes batch, work-gate deletions, Muse second round, effect-audit umbrella, Muse round 3, castle-3D parent, and the "verified open findings" list `[ ]` at line 66.
- **where:** `game/TODO.md:11`, `:14`, `:18`, `:22`, `:30`, `:37`, `:66` (all opened `:1-149`).
- **evidence (search):** Sub-bullets in the same file: `:12` review_fixes merged (55 files) `[x]`; `:15` 78 copies deleted `[x]`; `:25-26` effect audit 215/215 + Claude fixes `[x]`; `:31` Muse round 3 "11/11 bitti" `[x]`; `:39`, `:49-62` castle/model work `[x]`. Code spot-checks (own): `tests/test_review_fixes.gd:15-26` runs escort/curse/abort/faith/live suites, `:38-49` A-01/E01 checks (opened); `ui/merchant_panel.gd:848` `stock == 0` (grep, 1 hit); `scripts/world_builder.gd:229-242` v3→castle5, roads→castle4, classic→castle2 scale 1.18 (opened) — contradicts `:37` "castle drawn with old castle2, wings not built" as a present-tense claim. Host-only residues (work copies, GPU shots) remain UNVERIFIED in this text copy (`glob work/**` → no files, sub-audit search; `docs/research/` absent per LD-45).
- **keep / migrate / delete:** **update statuses only** (no text deletion): flip `:11`, `:14`, `:18`, `:22`, `:30` parents to `[x]` with "(residue: <host item>)" where a host-only remainder exists; `:37` → `[!]` or `[x]`+residue note (visual acceptance is the residue, UNVERIFIED); `:66` → split: 7 of 8 items done per test_review_fixes (above), 8th ("saved maps regenerate from current template") UNVERIFIED — keep that one `[ ]`.
- **exact change:** One-line status flips + residue parentheticals; do not delete the dated sub-bullets (they are the evidence trail).
- **risk:** Medium — flipping without the host residue note would hide genuinely unfinished GPU/work-copy tails (see LD-41).
- **tests:** After edit: recount `^- \[~\]` (97 before, own grep) and diff the flipped lines; `bash tests/run.sh -- --only review_fixes` (exists).

### LD-41 — Correctly open: do not flip these with the LD-40 batch

- **what:** trail_fixes (93 findings), Codex effect_fixes remainder, optional dynamic measurement, full acceptance gate.
- **where:** `game/TODO.md:16`, `:27`, `:29`, `:74` (opened).
- **evidence (search):** trail_fixes: no merged test/DECISIONS entry found (sub-audit grep `trail_fixes` in game → TODO + `tools/work_gate.py:16` protected list; my own verification limited to TODO/DECISIONS reads — treat global absence as UNVERIFIED until re-grepped). EV_M5 remainder (own evidence): `data/meta/faith_tree_v1.json:4576-4581` still unlocks `ash_ground` + `elemental_terrain` (opened), vs DECISIONS "only Ash Soil" (`docs/DECISIONS.md:3162-3163`, opened). Acceptance `:74` needs runtime/GPU — no DECISIONS acceptance section for Dec 10–11 found (sub-audit grep, UNVERIFIED here).
- **keep / migrate / delete:** **keep status**; add blocker/residue notes only.
- **exact change:** `:27` append "(EV_M5 data still unlocks elemental_terrain — data/meta/faith_tree_v1.json:4579-4580)". `:74` append host/GPU gate wording (already present) + pointer that duplicates exist at `:295`, `:1885` (sub-audit lines — UNVERIFIED here, verify before citing in TODO).
- **risk:** Low.
- **tests:** None (status hygiene).

### LD-42 — Older `[ ]` duplicates closed by later `[x]` work

- **what:** Pack-opening polish (29 Nov), rune-inspector arcs (×2), N12 map-like inspector, Kenney production, description scan, Penpot-icon blocker `[!]`.
- **where:** `game/TODO.md:442` (pack polish), `:453` + `:461` (arcs), `:496` (N12), `:518` (Penpot icons `[!]`), `:593` (world/v10 install), `:616` (Kenney production), `:676` (description scan) — all opened in this audit (`:440-509`, `:510-534`, `:590-629`, `:670-709`).
- **evidence (search):** Later closures in the same file: pack polish `:79-80` `[x]` (opened `:76-149` read); arcs `:473` `[x]`; description scan merged `:204` `[x]` (opened `:200-214`); Kenney stopped `:618` `[!]` (opened) contradicting `:616`; Penpot archived `:479` `[x]` vs `:518` still "Penpot gerekir" (needed). Code (own greps): `ui/rune_inspector_graph.gd:219` `zoom_at`, `:262` wheel zoom (N12 done); `scripts/world_builder.gd:242` castle scale 1.18 (vs `:593` 1.05→~1.2 pending; newer install `:552` `[x]` opened). DECISIONS N12 (`docs/DECISIONS.md:2943-2944`) and Penpot removal (`:2366-2367`).
- **keep / migrate / delete:** **update statuses**: flip `:442`, `:453`, `:461`, `:496`, `:676` to `[x]` with "(done: TODO:<line> / DECISIONS <section>)"; `:616` → `[!]` cancelled pointer to `:618` (do not mark `[x]` — it was stopped, not completed); `:593` → `[x]` superseded pointer to `:552`; `:518` → `[!]`→ closed-as-obsolete note (final icon set UNVERIFIED — assets absent in text copy).
- **exact change:** Status flips + one-line pointers only; keep original request text (audit trail + AGENTS logging rule `game/AGENTS.md:5-6`).
- **risk:** Low-Medium (flipping Kenney/desc-scan wrongly would reopen settled work — pointers prevent that).
- **tests:** Recount `^- \[ \]` (29 before) after flips; `bash tests/run.sh -- --only rune_inspector_graph,desc` equivalents exist (`test_rune_inspector_graph.gd`, `test_descriptions_current.gd` in tests listing).

### LD-43 — Supporter next steps `[ ]`: half done, half open-by-decision

- **what:** "Coverage preview + aura/Jolt VFX, body silhouettes, castle-shelf categories, card texts, Python reference, balance measurement" as one open bundle.
- **where:** `game/TODO.md:692` (opened `:681-693`).
- **evidence (search):** Coverage preview done in code (own grep + opened): `scripts/tower.gd:290-292` supporter range shows coverage reach; `scripts/game.gd:2387` build-preview branch (grep hit). Python supporter modelling is **excluded by decision** (DECISIONS `:2211-2212`, opened) — that sub-item should not be tracked as ordinary open work. Remaining sub-items (VFX, silhouettes, balance) UNVERIFIED here.
- **keep / migrate / delete:** **split/update**: mark coverage-preview done; move Python item to a "by decision, not modelled" note; keep VFX/silhouette/balance `[ ]`.
- **exact change:** Replace the single `[ ]` line with sub-bullets as above.
- **risk:** Low.
- **tests:** `bash tests/run.sh -- --only support_system` (exists).

### LD-44 — Reverse drift: `[x]` items that were later reversed or only partially verified

- **what:** Four patterns: (a) Penpot-only UI production `[x]`; (b) graft badges `[x]` later removed `[x]`; (c) old-model fallback code `[x]` deleted same-day `[x]`; (d) effect_fixes "10/10" claim vs 4 checks in its test file.
- **where:** `game/TODO.md:725` (opened `:720-734`); `:1082` vs `:1202` (opened `:1075-1089`, `:1195-1209`); `:38` vs `:46` (opened `:33-49`); `:26` vs `tests/test_effect_fixes.gd` (opened in full).
- **evidence (search):** (a) DECISIONS Penpot removed (`docs/DECISIONS.md:2366`); TODO archive `:479`. (b) `:1202` AF1 removes `ui/graft_badges.gd` ("gerek yok"); glob `**/graft_badges*` → no files (sub-audit search — repeat before acting). (c) `:46` says the fallback code was deleted in the cleanup. (d) Own grep `t\.check\(` in `tests/test_effect_fixes.gd` → **4 matches** (`:39`, `:42`, `:60`, `:76`); header `:3` claims "One check per fixed item" while TODO `:26` lists seven fixes — beetle/ember/hunt/ice-shard fixes have no check in that file (own grep `beetle|hive|ember|hunt|shard` → only `hunter` at `:52`).
- **keep / migrate / delete:** **annotate, do not unflip history**: append "(superseded …)" / "(partially verified: test has 4 checks)" to `:725`, `:1082`, `:38`, `:26`. For `:26`, either add the missing regression checks or downgrade the claim to "fixes in code (DECISIONS effect-audit section), test coverage 4 checks" — choosing is a code task, not a doc task (recommend: add checks under LD-44 tests).
- **risk:** Medium — `[x]` is defined as verified (`TODO.md:4`); unverified `[x]` erodes every other status.
- **tests:** `bash tests/run.sh -- --only effect_fixes` (must pass with however many checks exist); after adding checks, grep count must match the TODO claim or the claim text changes.

### LD-45 — TODO structure: triage annotations, header date, unverifiable references

- **what:** (a) 100+ `[x]` lines carry a 22 Nov triage suffix ("eskidi/yerini yeni işe bıraktı" = stale/replaced, or "tamamlanmış — kanıt …") while `[x]` means done-verified; (b) header says updated 2026-12-10 with Dec 11 content appended above it; (c) hundreds of `work/<task>/…` and `docs/research/…` references that do not exist in this text copy.
- **where:** `game/TODO.md:4-5`, `:11-31`; triage examples `:715`, `:734`, `:737`, `:934` (grep hits).
- **evidence (search):** **Own grep:** pattern `eskidi|yerini yeni işe|22 Kas triyaj` in `game/TODO.md` → "Found 100 matches" (truncated at the tool limit — so *at least* 100, exact total UNVERIFIED here). Both suffix kinds appear on `[x]` lines (examples opened via grep: `:734` eskidi, `:715` tamamlanmış). References: `read game/docs` → no `research/` entry (40 entries, opened); `glob work/**` → no files (sub-audit search). Tools named in TODO do exist (e.g. `tools/work_gate.py` per LD-40 sub-bullets) — only the work-copy/report paths are unverifiable from this copy.
- **keep / migrate / delete:** **update**: (a) for "eskidi" lines, change `[x]` → `[!]`? No — AGENTS fixes the four statuses (`game/AGENTS.md:5-6`); instead append "(superseded by <newer TODO line/DECISIONS section>)" and keep `[x]` only where the work itself was completed before being replaced. This is a sweep task; do it section by section, not by global regex. (b) Bump header date on edit. (c) Do **not** delete work/research references (they are valid on the host tree) — add one header note: "work/ and docs/research/ paths refer to the host tree; absent in text copies".
- **exact change:** As above. Exact triage total: re-run the grep with a higher limit in the sweep commit and record the count in TODO header.
- **risk:** Medium (status semantics drive agent assignment; a global regex flip would corrupt completed history).
- **tests:** Recounts before/after (`^- \[ \]` 29, `^- \[~\]` 97, `^- \[!\]` 29 at audit time); sample 10 flipped lines re-read in context.

### LD-46 — Stray session transcript in the game root

- **what:** `game/session-288590ed-88a2-477c-8e45-0a2b766d691e.md` — a full agent session transcript (user/assistant/tool log) sitting in the project root.
- **where:** `game/session-288590ed-88a2-477c-8e45-0a2b766d691e.md:1-11` (opened).
- **evidence (search):** Header shows Session ID/dates (`:3-5`); content is a working session about castle/merchant/map-generator (the Dec 10–11 work now in TODO/DECISIONS). Project rules put disposable work in `work/<task>/` and receipts in `_build/` (`game/AGENTS.md:22-24`, opened).
- **keep / migrate / delete:** **delete** from the game root after confirming nothing links to it (grep the filename in `game/` first — UNVERIFIED here, not run). If the user wants it kept, move to `_build/` (ignored) instead.
- **exact change:** `grep` filename → 0 live links → delete file (or `git mv` equivalent per repo practice). No code references a session transcript.
- **risk:** Low (doc-only; but check `.godot` import side-effects — a root .md is ignored by the game, UNVERIFIED for editor import).
- **tests:** `python3 tools/verify_layout.py` (AGENTS acceptance) after removal.

---

## Appendix — checked, no change recommended

- `docs/design/REWORK_PLAN_2026-12-06.md:3` — already bannered ("Yerini aldı (7 Ara)… geçmiş olarak kalır"). Model for LD-01/06/08/18.
- `docs/design/run_v3/EVENTS_V2.md:3-17` — self-identifies as successor to EVENTS.md; current.
- `docs/design/supporter/SUPPORTER_V1.md:1-27` — implementation report matching DECISIONS supporter section; only its matrix regenerates (LD-13).
- `docs/UI_RULES.md:7-18`, `docs/PLAYER_GUIDE.md:44-64` — current (LD-30/LD-33 cross-refs).
- `docs/design/LOOT_FEEL_V1.md` except rule 4 (LD-21); `docs/design/TOWER_BODY_STYLE.md:3-11` — 28-body brief matches DECISIONS supporter counts (`:2175-2177`); implementation of its MUST rules in assets UNVERIFIED from text copy.
- Not opened, therefore **no verdict**: `docs/NAMES_PROPOSALS_gpt6luna.md`, `docs/tartisma.md`, `docs/VFX_TOOLCHAIN.md`, `docs/VFX_PERFORMANCE.md`, `docs/REFACTORING_AUDIT.md`, `docs/CODE_REVIEW_2026-11-01.md` body, `docs/design/vfx/reports/*`, `docs/design/crafting_v4/RuneCraft_65_Yetenek_130_Fuzyon_QA_v2.md` and `RuneCraft_130_Fuzyon_Kalite_Denetimi.md` bodies (only their status lines were cited via GAP_ANALYSIS). Sub-audit claims about these files are deliberately not repeated as findings above.
- Global UNVERIFIED items: all `work/<task>/` contents and `docs/research/…` reports (absent from text copy); all GPU/rendered acceptance; screenshot regeneration for LD-36(e); whether `verify_layout.py` checks markdown links (assumed no, UNVERIFIED); exact counts where grep truncated at 100 (TODO triage pattern, audio ogg inventory pattern).

REPORT COMPLETE
