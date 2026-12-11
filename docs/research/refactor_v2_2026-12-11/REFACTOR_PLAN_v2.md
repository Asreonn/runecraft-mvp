# RuneCraft — REFACTOR PLAN v2 (merged, implementation-ready)

## Özet (Türkçe)

Bu v2 planı, v1 plandaki (`inputs/REFACTOR_PLAN.md`) beş batch'i, `reports/plan_b1.md`…`plan_b5.md` tekrar doğrulamalarını ve `reports/legacy_*.md` bulgularını (data, docs, flags, saves, ui) tek sıralı planda birleştirir; yinelenenler tek maddeye indirildi, çakışmalarda hangi raporun izlendiği §2'de gerekçesiyle yazıldı. V1'den beri değişenler: (1) 78 iş kopyası zaten silindi (`game/TODO.md:15`, `reports/plan_b1.md:43-52`) — Batch 1'deki kalan tasarruf v1'deki 13,6–15 GB değil, kapılı silmelerle yaklaşık 3,5–4,3 GB'tır (B1-00 envanteri kesinleştirir); (2) `review_fixes` ve effect-audit yamaları ana ağaca girdi, LC-13 zaten yapıldı (B5, `game/ui/meta_menu.gd:1393`); (3) `cb.v2` canlı okuyucusu bulundu, v1'deki LC-03 olduğu gibi uygulanamaz (B4-07); (4) LC-07'deki "traps/_fire sil" bölümü yanlış çıktı (B4-18/19). Batch başına madde sayısı: Batch 0 = 1, Batch 1 = 34, Batch 2 = 48, Batch 3 = 34, Batch 4 = 124, Batch 5 = 20, Batch 6 (kapılı/insan kararlı) = 18, Batch 7 (kayıt göç programı, LS bulguları) = 69 benzersiz (+Batch 4'te yapılan LS-33). Toplam 348 benzersiz madde. İnsan kararı (Claude) gerekenler §10'da HD-01…HD-18 olarak listelidir: UT06/UT10 port/retire, ritual audio, responsive container'lar, craft_table bileşenleri, MERCHANTS_V2 ve PROJECT_OVERVIEW göç yolları, UI geçişleri (margins/RU/bar/rune_tree/meta_trees/loading), Noto fontları, layout/merchants damga göçleri, template alias'ları, forge kopyalarının Batch 3 sonrası silinmesi ve kayıt dönüştürücüsünün (LS-02) tek başına yayınlanması. Hiçbir batch, eski kayıtların seed + `campaign.run.modifiers` ile harita üretememesine yol açmaz: generator bayrakları ve save codec legacy yolları Batch 7'deki güvenli dönüştürücü olmadan silinmez.

## Summary table

| Batch | Items (unique rows in this plan) | Content | Expected disk / code saving | Human decision needed? |
|---|---:|---|---|---|
| 0 — Re-inventory & baseline | 1 (B1-00) | Live `ls`/`du`, `work_gate.py`, layout/code_map baseline; reconcile stale inventories | 0 | No |
| 1 — Leftovers, copies, `_build`, exports | 34 (B1-01…B1-34) | Already-deleted verification (78 copies), gated deletes, holds/keeps, `_build`, `production/exports`, pycache, validation dirs | ~3.5–4.3 GB if all gates pass (UNVERIFIED until Batch 0 `du`); already-banked 78-copy wave excluded | Yes for holds (HD-17, B1-25 gitignore) |
| 2 — Documentation moves, banners, statuses | 48 (B2-01…B2-11 + LD-01…LD-45 subset) | 4 moves, banners, stale-path fixes, TODO status flips; 0 code | 0 disk; ~50 banner/status edits | Yes for LD-06/LD-22 follow-ups (Batch 6) |
| 3 — Tools, tests, production pipeline | 34 (B3-01…B3-32 + FL-16 + FL-17) | Golden dumps, lock paths, standalone runner, army/probe archives, CODEMAP generator, forge vendoring, production generators/tests | ~110 files archived/deleted; disk <0.1 GB class (UNVERIFIED); LOC saving UNVERIFIED | Yes for T-10 archive dest., T-15 systemd check (HD in Batch 6 for loop archive) |
| 4 — Dead runtime, data keys, locale, assets | 124 (B4 subset 24 + LD-D subset 14 + LD-L/LV 52 + LD-A/S + LUI subset 34) | Zero-caller APIs, `prop_meta`, stone_decor, combat `v2` fix, data-key deletions, ~290 locale keys, asset families, shader, LS-33 stub | ~1,546 asset files (counted, §Batch 4D) + ~580 locale lines + ~400–500 code lines (estimates UNVERIFIED for bytes) | No for listed deletes; asset exporter changes need regen proof |
| 5 — Simplification & `game.gd` extraction | 20 (B5 orders 0–18 + FL-L20 comment) | Ledger/ensure helpers, merchant quote/merge, artifact catalog, family registry, terrain legacy move, 6 extractions from `game.gd` | 0 disk; net LOC small negative (UNVERIFIED); `merchants_v4.json` 111-line file removed by merge | No (LC-24 is Batch 6) |
| 6 — Gated / human-decision items | 18 (G-01…G-18) | UT06/UT10, ritual audio, containers, craft_table, MERCHANTS_V2/PROJECT_OVERVIEW migrations, UI migrations, stamp migrations, alias deletion, post-vendoring copy deletes | 0 until gate opens; savings counted only then | **Yes — all** |
| 7 — Save-migration programme (LS-01…LS-70) | 69 unique (+LS-33 done in Batch 4) | LS-02 converter first alone, then stamp-on-rewrite sequence, then per-item deletions; generators kept (Option A) | Negative first (converter code added); deletions later UNVERIFIED | **Yes — converter release decision (HD-18)** |
| **Total** | **348 unique rows** (Batch 4 includes LS-33; Batch 0 is B1-00, not double-counted in Batch 1) | Merges `plan_b1..b5`, `legacy_data/docs/flags/saves/ui`, and v1 structure | See per-batch rows; v1's 13.6–15.0 GB is superseded (§1) | HD register §10 |

Counting method: one row = one plan item below, except two explicitly bundled source groups counted by source IDs: LD-LV01…LV12 (12 keep items in one §4C row-group) and Batch 7 LS groups (69 unique source IDs in grouped rows). No-change/keep rows are counted because the implementer must verify them.

---

## 0. Binding guards, evidence limits, and searches run in this merge

**Binding rules (opened today).** `game/docs/DECISIONS.md:5-7` wins over older documents. `game/CLAUDE.md:53-55`: saves regenerate the map from seed + `campaign.run.modifiers`; generator changes must be opt-in flags. `game/AGENTS.md:3-6`: DECISIONS first; `game/AGENTS.md:22-24`: `work/<task>/` disposable (delete after merge), `_build/` receipts only; `game/AGENTS.md:26-28`: artifacts inside project, root derived from script path; `game/AGENTS.md:61-63`: design is Claude's alone; `game/AGENTS.md:92-94`: missing GPU = host gate, never PASS. `game/CLAUDE.md:20-21`: Godot under `flock work/locks/godot.lock timeout 1200 nice -n 10`. `game/CLAUDE.md:14-16` / `game/docs/CODEMAP.md:3`: regenerate CODEMAP after adding/renaming/re-heading mapped files.

**Never-delete guard list (all batches).** `layout_v2`–`layout_v5`, `roads_rev` 0/1/2/3 + inference, `director_interim_layout`, `structure_spread_v1`, `compact_world_v1`, `crit_v1`, `supporters_v1`, `v3_map.gen` 1/2 (stamp stays 3), classic 22×14 `map_gen.gd`, save-codec legacy validation/migration, `Towers.is_passive/passive_ok`, `Codec.legacy_body/passive_refund`, `migrate_bodies_v12`, merchants V1/V2 + bazaar legacy migration/refund, pickless-graft bundle semantics, slot-1 root-file shim. Sources: v1 guard `inputs/REFACTOR_PLAN.md:17`; `reports/legacy_flags.md:343` (no flag fully dead); `reports/legacy_saves.md:123-124` (Option A keep generators); verified today `game/scripts/save_codec.gd:52` (`VERSION := 14`), `:61` (accepts 1…14). Any removal requires the Batch 7 converter/snapshot first.

**Evidence hierarchy.** (1) Game files opened/grepped in this merge (cited as `game/...:line`). (2) Source reports opened whole in this session: `reports/plan_b1.md:1-810`, `plan_b2.md:1-752`, `plan_b3.md:1-~700`, `plan_b4.md:1-883`, `plan_b5.md:1-933`, `legacy_data.md:1-432`, `legacy_docs.md:1-563`, `legacy_flags.md:1-347`, `legacy_saves.md:1-133`, `legacy_ui.md:1-760` — cited as `plan_bX.md:line` / `legacy_*.md:line` where the merge did not re-open the game line. (3) Inventories: `inventory/work_copies_now.txt:1-31`, `inventory/dir_sizes_kb.txt:1-160+` (opened; `_build` rows :47-129), `inventory/assets_files.txt` via legacy_data. Text-copy limits (no `work/`, `_build/`, `assets/`, `fonts/`, `vfx_packs/`, `docs/research/` in `./game`) are stated per item as UNVERIFIED (host) — Batch 0 `ls` is mandatory before any host-path deletion.

**Searches run in this merge (exact pattern + directories → result).** All other "unused/dead" claims carry their pattern+result in the source report section cited per row (search logs: `plan_b2.md:703-750`, `plan_b3.md:636+` App. A, `plan_b4.md:43-51`, `plan_b5.md:876-931`, `legacy_data.md:92-108`, `legacy_flags.md:37`, `legacy_ui.md:729-758`).

| # | Search (pattern in directories) | Result today |
|---|---|---|
| S1 | `prop_meta\|vfx_area_relief\|stone_decor\|panel13_seams` in `game/scripts` | No matches |
| S2 | same in `game/ui` | `ui/stone_decor.gd:24` (own load), `ui/skin.gd:145` (comment) only |
| S3 | same in `game/tests` | `tests/test_d3_tooltips.gd:9` preload only |
| S4 | same in `game/tools` | `tools/graft_control.gd:157` hash list only |
| S5 | `cap_item\|reset_catalog\|reset_data\|reset_cfg\|threat_of_army\|legacy_body_hit` in `game/scripts` | Definitions only: `camp_threat.gd:103`, `bodies.gd:28,169,234,386`, `bazaar_v3.gd:44`, `artifacts.gd:34`, `unlocks.gd:249`, `events.gd:53` |
| S6 | `cb\.v2\|gen_limit\|no_spread_gen` in `game/scripts` | `combat.gd:393,396,400` + live reader `combat_propagators.gd:613` `if cb.v2:` |
| S7 | `uses_v3_transition` in `game/scripts` / `game/ui` | Scripts: none. UI: `meta_menu.gd:1393` (def), `:1404` (call) — LC-13 done |
| S8 | `layout_v2\|layout_v3\|layout_v4\|structure_spread_v1` in `game/scripts/game.gd` | Statics :180,183,186; stamps :334-341 (verified) |
| S9 | `merchants\.v2\|new_runs_merchants_v2` in `game/scripts` | `game.gd:197,410,1666,1669` only |
| S10 | `_rune_tab\|skin_speed_button\|penpot_face\|ResponsiveRoot\|AutoFitGridContainer` in `game/ui` / `game/scripts` / `game/tests` | UI definitions only (`responsive_root.gd:1`, `style_v8.gd:61`, `auto_fit_grid.gd:4`, `hud.gd:1248`, `rune_ui.gd:442`); scripts: none; tests: none for those names |
| S11 | `responsive_root\|auto_fit_grid` in `game/tests` | `test_f2d_responsive_root.gd:3`, `test_f2d_auto_fit_grid.gd:3` preloads only |
| S12 | `buy_spec_capacity` in `game/scripts` / `game/tests` | Def `meta/account.gd:365`; tests `test_meta_account.gd:103,111,113` only |
| S13 | `merchant_recruit_price\|summon_class_note\|class_abbr_\|grace_eff_` in `game/` | EN/TR locale lines + `test_meta_run_end.gd:10-12` only (41 matches) |
| S14 | `ft_stat_` in `game/ui` | No matches |
| S15 | `new_runs_layout_v[234]\s*=\|new_runs_supporters\s*=` in `game/tools` | Redundant `=true`: `policy_validate.gd:26,28`, `strategy_telemetry.gd:79,81`, `strategy_bot.gd:46,48`, `meta/wave_kill_probe.gd:17`; distinct conditional in `build_bench.gd:87-98` (keep) |
| S16 | `fallback_stall\|rune_price_decay_keep\|start_consumables\|graft_coupon` in `game/data` / `game/scripts` | Data: `merchants_v4.json:4,49,55,66,78,84,94,100`, `merchants_v3.json:17,143` (+live events/spec hits). Scripts: `economy.gd:34,95` (spec shop, not v4), `bazaar_v3.gd:1295`, `game.gd:1591,1599`, `events.gd:22,787,1499,1631` (live coupon) — creation keys unread |
| S17 | `craft_ui\|graft_everywhere` in `game/data/rune_mechanics_v1.json` | `:646`, `:5229` only |
| S18 | `template_aliases\|long-straight\|long_straight` in `game/data/map_v3.json` | `:27-30` block only |
| S19 | `VERSION\|check(` in `game/scripts/save_codec.gd` | `:52` VERSION 14, `:57` check, `:61` reject >14 |
| S20 | `new_runs_v3` in `game/scripts/game.gd` | `:225` default `not --script`, `:346` stamp gate |
| S21 | `hud_widgets.gd` read full (79 lines) | Size-sniff branches :42-48 verified; `chip` :56-60 verified |

No test was run in this merge audit. Every "test after" below is an implementer gate, UNVERIFIED until run.

## 1. What changed since v1 (superseded v1 claims — do not apply v1 literally)

| v1 claim (`inputs/REFACTOR_PLAN.md`) | Today | Followed |
|---|---|---|
| Batch 1: 19 copy groups + exports, ~12.5–13 GB (`:23,29`) | 78 copies already deleted; 31 remain (`inventory/work_copies_now.txt:1-31`); remaining gated saving ~3.5–4.3 GB | `plan_b1` (§Batch 1) |
| "Never delete `review_fixes`/`refactor_plan`/`balance_free`" (`:62`) | All three finished/merged (`game/TODO.md:12-15,44` via plan_b1) | `plan_b1` B1-03/06/07 gated deletes |
| LC-03 delete `Combat.v2` field as written (`:119`) | Live reader `combat_propagators.gd:613` (S6) — fix reader first | `plan_b4` B4-07 corrected version |
| LC-07 delete shape engine incl. traps (v1 `:121`) | `traps` shared with body Trapper; `_fire` owns UT06/UT10 | `plan_b4` B4-18 (keep traps/_fire) + B4-19 gated |
| LC-13 menu v3 screen by save (`:141`) | Already implemented | `plan_b5` order 0 (verify only) |
| T-26 archive save probes (`:107`) | Probes are only v1/version-matrix coverage (v14 current, `save_codec.gd:52`) | `plan_b3` Order 7 reversed (register) |
| T-23 blocked generators (`:104`) | Forge libs missing is the blocker; voxel_scale/palette now exist | `plan_b3` Order 23 merged T-16+T-23 |
| Banner text "S1/L4 done" for LD-06 doc (`:73`) | TODO records more completions | `plan_b2` B2-04 expanded banner |

## 2. Conflict resolutions (which report followed, and why)

| # | Conflict | Followed | Why / exact resolution |
|---|---|---|---|
| C-01 | `skill_tree_v2`: migrate+stub (`legacy_docs` LD-08) vs banner-keep (`plan_b2` B2-10) | **plan_b2 B2-10** | DECISIONS house policy marks superseded, not deletes (`game/docs/DECISIONS.md:5-7`); B2 verified sole citation `DECISIONS.md:1816` stays correct. Banner in place; migration deferred as optional, not scheduled. |
| C-02 | `PROJECT_OVERVIEW`: stub rewrite (`legacy_docs` LD-22) vs banner+label (`plan_b2` B2-07) | **plan_b2 B2-07 now; LD-22 stub in Batch 6 (G-06)** | Banner preserves `verify_layout.py` current-doc list and links with zero risk; stub is a Claude docs decision. Both recorded, not dropped. |
| C-03 | `MERCHANTS_V2`: migrate (`legacy_docs` LD-06) vs excluded UNVERIFIED (`plan_b2` C5) | **plan_b2 C5 → Batch 6 G-05** | B2 proved V2/V4 ambiguity is a product call; LD-06 migration text is preserved as the gated option. |
| C-04 | `ASSET_WORKFLOW` Penpot section: B2-06 rewrite vs B3 T-24 repoint | **plan_b2 B2-06** | B2 itself supersedes the T-24 slice (`plan_b2.md:418-419`); B3 Order 28 must not redo lines 27–37. |
| C-05 | Containers delete-now (`legacy_ui` LUI-17) vs gated (`plan_b4` B4-22) | **plan_b4 B4-22 → Batch 6 G-03** | `DESIGN_SYSTEM.md:73` lists them as runtime containers (plan_b4 evidence); deleting against the factory spec without Claude retiring the direction is unsafe. |
| C-06 | Ritual audio migrate-now (`legacy_ui` LUI-10) vs gate closed (`plan_b4` B4-20) | **plan_b4 B4-20 → Batch 6 G-02** | Updated evidence: registry `files:[]` + candidates default-on conflict is UNVERIFIED (`plan_b4.md:749-761`). |
| C-07 | `merchants_v3/v4` keys: LD-D02/D03 deletions vs B5 LC-18 merge / LC-19 | **plan_b5 sequencing, extended** | LC-19 (creation keys) before LC-18 (merge v4→v3); LD-D02 `catalogue/line_stock/merchant.*` (except `types`) and LD-D03 `fallback_stall`/`rune_price_decay_keep` are excluded from the merged file. One key-by-key diff proves it. |
| C-08 | `reset_cfg`: B4-04 deletes it vs B5 LC-18 assumes it exists | **plan_b4 B4-04 first (Batch 4 before Batch 5)** | LC-18 step "`reset_cfg()` already clears only `_cfg`" is moot after B4-04; do not re-add. Same for `reset_catalog` (B4-03) vs LC-21 (independent). |
| C-09 | `legacy_body_hit` setter in `recovered_build_probe.gd` (B4-06) vs archiving that probe (B3 Order 10) | **B4-06 before B3-10, or edit archived copy** | If Batch 3 runs first, B4-06 step 5 edits `tools/archive/vnext_vn3/recovered_build_probe.gd:29`. Record which path was edited; never both. |
| C-10 | Forge copy deletion (B1-15/16 KEEP) vs vendoring (B3 Orders 23/24) | **Both, sequenced** | B1 keeps copies in Batch 1; B3 vendors `forge_lib` + f2d concepts; copy deletion becomes Batch 6 G-17 only after regen/import proof. |
| C-11 | CODEMAP scope: B3 Order 15 list vs `legacy_docs` LD-37 additions | **Merged single item B3-15+LD-37** | LD-37 adds `scripts/audio`, `scripts/dev`, `ui/tutorial`, `ui/containers`, `data/meta/*.json`, `data/audio/*.json`; B3 adds tools/tests subdirs. `production/**` stays unmapped (B3 rationale). |
| C-12 | T-14 header fixes (B2-11) vs archive moves (B3 Order 19) | **plan_b2 B2-11 text, applied once** | Fix 3 docstrings in Batch 2 with `--out` diff-check; B3 archive preserves corrected lines. If B3 runs first, apply at archive path (B2 :638-640). |
| C-13 | f2d asset deletions: LD-A-G19/G20/G21 "delete via exporter" vs LUI-28 "keep until audit" | **legacy_data for G19–G21; legacy_ui LUI-28 for all other families** | G19–G21 are proven zero by scale/size greps (`ui/f2d.gd:106` scale `"1"` only, via legacy_data); other families need `RC_TEX_AUDIT` (Batch 6 G-18). |
| C-14 | Stamp suppression L01/L02/L03/L09/L14/L18 (legacy_flags "optional migrate") vs LS-66 keep | **Compatible: Batch 6 G-14/G-15 gated** | Readers/keys stay forever; only future run_v3 stamps change. Hence gated, not Batch 4 dead-code. |
| C-15 | LC-24 craft_table (B5) vs LUI-11/LUI-24 UI helpers | **plan_b5 LC-24 → Batch 6 G-04** | Design ownership (`game/AGENTS.md:61-63`) gates it regardless of code simplicity in either report. |
| C-16 | `hud_widgets` size branches: LUI-24 deletes :42-48, B4-15 deletes `skin_speed_button` only | **Both, one Batch 4 row each (merged note)** | Verified `game/ui/hud_widgets.gd:42-48` today (S21); B4-15 row covers `rune_ui.gd:439-456`. |
| C-17 | v1 savings 13.6–15 GB vs B1 recomputation | **plan_b1** | 78-copy wave already banked; Batch 0 `du` is the only trusted number. |
| C-18 | B3 Order 15 CODEMAP regen timing vs later B5 new files (`family_registry.gd`, extractions) | **plan_b3 + plan_b5** | Order 15 after B3 Orders 1–14; every later mapped add/move/delete re-runs `code_map.py` in its own item. |

## 3. Duplicate merges (single v2 home for each duplicate group)

`prop_meta` → B4-01 (=LC-01=LD-D01). `vfx_area_relief` → B4-02 (=LC-02=LD-S01). Zero-caller bundle → B4-03 (=LC-04=LUI-02+LUI-03). `stone_decor`+moss → B4-05 (=LC-16=LUI-16; moss PNGs LD-A-G8 in Batch 4D after test removal). `legacy_body_hit` → B4-06 (=LC-15). Grid constants → B4-08 (=LC-23). Session dump → B1-20 (=LD-46). `ASSET_WORKFLOW` → B2-06 (=LD-29, supersedes B3 T-24 slice). `UI_OVERHAUL` banner → B2-08 (=LD-30). `STYLE_V8` banner → B2-09. `skill_tree_v2` → B2-10 (=LD-08, C-01). `PROJECT_OVERVIEW` → B2-07 now + G-06 (=LD-22, C-02). Gameplay Overhaul move → B2-03 (=LD-34 banners). Containers → G-03 (=B4-22=LUI-17, C-05). Ritual audio → G-02 (=B4-20=LUI-10, C-06). `*_v8` rename DROP → B4-21 (=LC-26=LUI-07/08/09 keep). CODEMAP → B3-15 (=T-07+LD-37, C-11). Headers Penpot → Batch 4D LD-38 row (=LUI-27 skin.gd:2 fix). Noto fonts → G-13 (=LD-A-G1+LUI-25 overlap resolved there). `buy_spec_capacity` → Batch 4A LS-33 row (counted once). Merchant key deletions → B5 LC-19/LC-18 extended rows (=LD-D02/D03, C-07).

---

## Batch 0 — Re-inventory & baseline (gate for everything)

| ID | Exact change | References / tests | Risk · Save |
|---|---|---|---|
| B1-00 | From game root: `ls -la . work _build production/validation production/exports \| tee tests/artifacts/b1-inventory.txt`; `python3 tools/work_gate.py tests/artifacts/work_gate`; `python3 tools/verify_layout.py`; `python3 tools/code_map.py && git diff --stat docs/CODEMAP.md` (must be empty); `mkdir -p work/locks`. Reconcile every "present" path in Batch 1/4 tables against `ls`; absent = record DONE, present-but-called-gone = STOP that item. (`plan_b1.md:116-129`) | Tests: `verify_layout.py`; `bash tests/python/run.sh` baseline. Full source: `plan_b1.md:101-129` | Low · None. Expected saving: 0 |

**Batch 0 tests after:** `python3 tools/verify_layout.py`, `bash tests/python/run.sh`. **Saving:** 0. **Stop rule:** inventories disagree provably (`inventory/build_dir.txt:1-40` vs `inventory/dir_sizes_kb.txt:47-129`; validation count 5 vs 15; missing export rows — `plan_b1.md:103-115`). No `rm` before this batch.

---

## Batch 1 — Leftovers, copies, `_build`, exports (34 items: B1-01…B1-34)

Global gate per copy (from v1/B1): **R** `diff -rq --exclude=.godot work/T/repo_base work/T/repo` + per-file `diff -q work/T/repo/F F`; **D** `git apply --reverse --check work/T/T.diff`; **N** named live deliverable verified. Tool: `tools/work_gate.py:1-8`, protected set `:16-17` (`locks, review_fixes, trail_fixes, refactor_plan, muse_jobs, effect_muse, effect_audit, rejected_models_2026-12-10, struct_edit, merchants_v4, balance_free, gate_muse` — `plan_b1.md:74-87`). Never delete `work/`/`_build/` folders or `.gdignore` (`tools/verify_layout.py:26-28`).

| ID | Exact change (gated) | References · Risk/Save · Tests after item |
|---|---|---|
| B1-01 DONE | No deletion. Verify 21 names (L-W1×10, L-W3×6, L-W4×5) absent in Batch 0 `ls work/`. Their archives live in `_build/work_scripts_archive/` (B1-29 KEEP). | Decisions DELETE per name `plan_b1.md:131-154`. Save: None. Tests: `verify_layout.py`; `code_map.py` empty diff |
| B1-02 DONE | No deletion. Verify 57-copy subset absent (78 total = 96 gated − 18 present; present list `plan_b1.md:158-166`). | `game/TODO.md:15` via plan_b1. Tests: layout; `bash tests/python/run.sh`; code_map empty |
| B1-03 | Gate `work/balance_free/repo` (`git log -3`, `diff -rq …/tools/balance_calc tools/balance_calc`), then `rm -rf work/balance_free`. Any diff ⇒ STOP/keep. | Live twin `tools/balance_calc/` + `tests/python/test_balance_calc.py`. Risk Medium. Tests: `test_balance_calc.py`; python suite; layout; code_map empty |
| B1-04 | R-gate `work/effect_muse/cage` vs `scripts`+`ui` (diffs must be only TODO:26 fixes), confirm `docs/research/effect_audit_2026-12-11/` exists, then `rm -rf work/effect_muse`. | `tests/test_effect_fixes.gd` present. Risk Medium. Tests: `--only effect_fixes`; python; layout; code_map empty |
| B1-05 | Confirm `docs/research/game_review_2026-12-10/round3/` exists, cage diffs are review artifacts only, then `rm -rf work/muse_r3`. | Risk Medium. Tests: `--only effect_fixes`; layout; code_map empty |
| B1-06 | Manual gate (tool skips it): `diff -rq repo_base repo`; per changed F `diff -q …/repo/F F`; `git apply --reverse --check review_fixes.diff` MUST succeed; then `rm -rf work/review_fixes` (762M). | Merged 11 Dec, 55 files (`game/TODO.md:12` via plan_b1). Risk Medium. Tests: `--only review_fixes`; python; layout; code_map empty |
| B1-07 | `diff -q work/refactor_plan/REFACTOR_PLAN.md` vs given plan source/hash; if identical `rm -rf work/refactor_plan`, else keep+list diff. | Risk Low. Tests: layout; code_map empty |
| B1-08 | `struct_edit`: loop `cmp work/struct_edit/out/*.glb assets/props/v2/<n>` — empty output ⇒ `rm -rf work/struct_edit`. `struct_review`: **KEEP, no deletion** (live tools hardcode it). | `tools/struct_review.py:25`, `tools/struct_apply.py:27` (plan_b1). Risk Medium / High-if-deleted. Tests: `--only structures`; layout; code_map empty |
| B1-09 | Hash gate chest: `diff -rq work/chest_v3_backup/ui assets/ui`; sha256 `chests/` vs `assets/props/chests`; missing-from-live ⇒ copy live first, then `rm -rf`. | Decisions KEEP was "no hash comparison" (`plan_b1.md:300-314`). Risk Medium. Tests: `--only f2d_fonts`; layout; code_map empty |
| B1-10 | Preserve first: `mkdir -p docs/research/{vn3_damage_audit,vn3_mech_research}`; cp `AUDIT.md`/`FINDINGS.md` + `repo/tools/vn3/{audit_*,research_*}*.gd` (exact layout UNVERIFIED until Batch 0 `ls`); `work_gate.py` evidence; then `rm -rf` both. Never delete before copies land. | Live `tools/vn3/` has neither prefix (plan_b1). Risk Medium. Tests: `--only vn3_bodies`; python; layout; code_map empty |
| B1-11 HOLD | No deletion (`audio_research`, 172M). Future gate: inventory `repos/` git log/status vs pinned `.claude/skills` copies; Claude decides. | Risk Medium if deleted now. Tests: layout only |
| B1-12 HOLD | No deletion (`design_coalition`, TODO `[~]` :177 via plan_b1). Future: TODO closed + outputs in `docs/research/design_coalition_2026-12-06/` ⇒ N-gate delete. | Tests: layout only |
| B1-13 HOLD | No deletion (`summon_crowd` 1.5G, TODO `[~]`). Future: TODO closed + `git apply --reverse --check merge.diff` + R-gate. | Tests: layout only |
| B1-14 HOLD | No deletion (`vfx_abilities` 3.5G, TODO `[~]`). Future: Claude confirms C2 merged/abandoned, then R-gate. | Risk High if deleted. Tests: layout only |
| B1-15 KEEP | No deletion (`tower_forge`+`structure_forge` = live generator sources; `tools/desc_audit.py:14` imports `work/tower_forge`). Deletion only via Batch 6 G-17 after B3-23 vendoring. | Risk High if deleted. Tests: layout; python baseline |
| B1-16 KEEP | No deletion (`world_forge`+`f2d_directions`; Claude DELETE→KEEP override, sole `wforge/wcritic` + sigil generators). G-17 after B3-23/24. | Risk High. Tests: layout only |
| B1-17 HOLD | No deletion (`work/orch`, final acceptance `[ ]` TODO:1885 via plan_b1). Distinct from live `tools/agents/orch/` (Batch 3). | Tests: layout only |
| B1-18 HOLD | No deletion ×5 (`structure_ui_v3`, `world_perf`, `claude_playtest24`, `run_v3_neon_a4/a7`, all open TODO per plan_b1:437-446). Future per-copy: TODO `[x]` + N-gate. | Tests: layout only |
| B1-19 HOLD | No deletion ×5 new (`trail_fixes`, `effect_fixes`, `effect_audit`, `gate_muse` UNVERIFIED, `muse_r4` UNVERIFIED) + `muse_jobs` HOLD + `locks` NEVER. `rejected_models_2026-12-10`/`merchants_v4`: Batch 0 `ls` decides KEEP-if-present/DONE-if-absent. | Tests: layout only |
| B1-20 | `rm session-288590ed-88a2-477c-8e45-0a2b766d691e.md`. Search today (plan_b1): `288590ed` in `game/` → no matches. | Risk Low. Tests: layout; code_map empty |
| B1-21 | If Batch 0 shows them, `rm` the 7 `.orig/.bak` (list `plan_b1.md:493-501`); absent in text copy today (globs none) ⇒ record DONE. | Tests: python; `--only save`; layout; code_map empty |
| B1-22 | If present, `rm docs/research/desc_audit_run.out docs/research/desc_audit_run{2}.out`; keep `report.json` (`tools/desc_audit.py:17`). Presence UNVERIFIED in text copy. | Tests: layout; code_map empty |
| B1-23 | `rm -rf concept_tests/kenney_decor/out` only (~19.7 MB, `dir_sizes:143-146`). Keep user folder/README/script/models. | Tests: layout; code_map empty |
| B1-24 | Re-run `agent-cache` greps (tools: only `model_polish_handoff.py:21`, `vfx_delivery.py:14` exclusions; scripts/tests: none), then `rm -rf .agent-cache` (~75 MB). | Tests: layout; `import_check.sh`; code_map empty |
| B1-25 | Gitignore only (NEEDS-CLAUDE, HD): `git check-ignore .claude/skills/music-production .claude/skills/sound-effects`; if silent append both. Never delete trees; `.gitignore` presence UNVERIFIED (no `.gitignore` in text copy). | Tests: layout; `git status` clean of both |
| B1-26 | `rm -rf _build/snapshots/pre_orch_2026-11-22` (~234 MB); `rmdir snapshots` only if empty. Keep `_build/.gdignore`. | Search `pre_orch` in tools: none (plan_b1). Tests: `test ! -d …`; layout; code_map empty |
| B1-27 | `rm -rf _build/public-repo.git` (~25 MB) only. | Tests: `git status` unchanged; layout; code_map empty |
| B1-28 | Per-dir gate (`diff -rq` backup vs live; backup-only ⇒ copy live or keep), then delete: `camp4_v5_backup`, `castle4_vcol_backup`, `enemy_v12_atlas_backup`, `enemy_vcol_backup`, `pre_enemies_v3`, `vfx_merge_backup`, `stray_2026-11-21`, `summons_v1_backup` (presence UNVERIFIED — absent from both inventories; gate vs `assets/summons`+`production/exports/summons_v2`). **HOLD forever: `enemy_icons_backup`, `profile_backup_2026-12-04` (player profile, TODO:2193 via plan_b1).** | Risk Medium; profile High-if-deleted. Tests per dir: `import_check.sh`; layout; code_map empty |
| B1-29 KEEP | No deletion: `_build/{sync_latest.sh,REPORT.md,handoff/,.gdignore,vnext/,work_scripts_archive/}` + root migration receipts (list `plan_b1.md:636-648`). Only `_build/__pycache__` deletable (B1-31). `templates/` UNVERIFIED — keep if present. | Tests: layout only |
| B1-30 | `rm -rf production/validation/2026*` — **15 dirs today** (plan said 20; `plan_b1.md:653-667`). Keep `production/tools/validation/` sources. No refs in tools/scripts/tests/ui (plan_b1 searches). | Risk Low. Tests: python; layout; code_map empty |
| B1-31 | `find production rules tests tools -type d -name __pycache__ -not -path '*/.venv/*' -exec rm -rf {} +`; `rm -rf _build/__pycache__`; gitignore `__pycache__/` only if missing. Exclude `.claude/skills`, `.venv`. | 41 inventory rows (plan_b1). Tests: python; layout; code_map empty |
| B1-32 | Per-folder gated delete, largest last (table `plan_b1.md:718-736`): `claude_terrain_camp_v1`, `claude_terrain_v14_poi_b` (new), `claude_mvp_v1`*, `claude_runes_wind_v1/v2`, `claude_terrain_v13`*, `claude_runes_v4`*, `claude_towers_base_plus_top`, `claude_units_v2`†, `claude_towers_v4_towerlike`, `claude_towers_v2`, `tower_forge/claude_v1`, `…/claude_v2`, `claude_towers_v3_functional` (largest, last), `world/v1…v11` (keep `v12`). **HOLD `claude_mvp_v3`** until B3 archives `model_polish_generate.py`. `claude_runes_v6/v8`, `meteor_rock_v2`: UNVERIFIED/absent rows — if present, preserve `v8/sources/summons/meteor_rock.vox` to `production/mesh_originals/summons/` + repoint `tools/meteor_rock_v2.py:27` first. KEEP `structures/`, `tower_forge/claude_v3/`, `world/v12/`, `opt_v3_v*/`, `chests_v1/v2`, `summons_v2`, `v3_biomes_*`. *Ref-edit first: remove 3 strings from `tools/model_polish_handoff.py:40-42`. †Ref-edit: `tools/render_enemy_icons.gd:7` comment → `tests/artifacts/…`. Gate per folder: `grep -rn "<folder>" scripts ui tests tools`. | Sizes KB per folder in plan_b1 table. Risk Medium. Tests per folder + at end: `import_check.sh`; `--only v3_models`; layout; code_map empty; python after ref-edits; `rendered.sh` host-GPU gate only |
| B1-33 | Gated: `rm -rf production/kenney/render/out production/vfx/packs/removed_demo` after re-running 4 greps (tools/scripts/tests/ui → none, plan_b1). Keep `kenney/nk_iso/`, other packs. | Risk Low. Tests: layout; python; code_map empty |
| B1-34 KEEP | No action. DROP/KEEP list re-verified still-consumed (asset_factory review writers, `README.md:23,27`, `PERF.md`, `DECISIONS.md:346`, fog gif, `_superseded_assets` quarantine, `production/references/`, `kenney/` — `plan_b1.md:767-788`). Root keeps: `run.sh`, `.mcp.json`, `opencode.json`, `.cursor/mcp.json`, `.codex/`, `addons/runtime_assets/`. | Tests: none; final acceptance below |

**Batch 1 expected saving:** gated work copies ~1.9 GB + `_build` ~0.27 GB + exports ~1.5 GB + small trees ~0.12 GB ≈ **3.5–4.3 GB, UNVERIFIED until Batch 0 `du`** (`plan_b1.md:804-808`). Already-banked 78-copy wave NOT counted.
**Batch 1 tests after (final):** `bash tests/run.sh`; `bash tests/python/run.sh`; `bash tools/import_check.sh`; `python3 tools/verify_layout.py`; `python3 tools/code_map.py` (empty diff); `git status --short` vs Batch 0. `rendered.sh` = host gate NOT TESTED without GPU.

---

## Batch 2 — Documentation moves, banners, statuses (48 items)

Source: `plan_b2.md` (B2-01…B2-11, re-verified) + `legacy_docs.md` LD items mapped per §2/C-01…C-04. Global: save impact **None** for every item (`plan_b2.md:128-139`); `verify_layout.py` does not validate md links (`tools/verify_layout.py:54-64,76-92` via plan_b2 §0.3) — per-item greps are the link gate; CODEMAP diff-check via `--out` (pre-existing drift STOP rule, `plan_b2.md:99-115`); exclude `.agent-cache/ work/ _build/ .godot/` from all greps. One item = one commit (`git mv` tracked files).

### Batch 2 core (B2-01…B2-11)

| ID | Exact change | References (search) · Risk · Tests |
|---|---|---|
| B2-01 (L-D5) | `git mv docs/NAMES_PROPOSALS_gpt6luna.md docs/research/names_v1/…`; edit `docs/TOWERS_AND_PASSIVES.md:154` path token only. Gate `ls docs/research/names_v1/` (UNVERIFIED in copy). | `NAMES_PROPOSALS` scripts/tests/tools/ui → none; docs → only :154; `game/TODO.md:964` leave (plan_b2). Tests: old-path grep (only TODO:964); layout; code_map diff-check; python |
| B2-02 (L-D3) | Gate `rg -n tartisma docs/research`; `git mv docs/tartisma.md docs/research/tartisma.md`; fix root-path citation in `design_coalition…/r1_ilerleme_tasarimcisi.md` (line UNVERIFIED in copy — search content). No banner. | `tartisma` in docs/scripts/tests/tools/ui/TODO → none in copy (plan_b2 §B2-02). Tests: `docs/tartisma.md` grep empty; layout; python |
| B2-03 (L-D4) | `git mv` Overhaul v1/v2 → `docs/research/gameplay_overhaul_2026-11/`; prepend `> SUPERSEDED 2026-12-11: history only. Binding: docs/DECISIONS.md + docs/gameplay_v2/.` to each; update `DECISIONS.md:2750`, `PLAN_BALANCE_V1.md:5`, `gameplay_v2/DECISION_LOG.md:60-61` (exact old→new `plan_b2.md:289-298`). | `RuneCraft_Gameplay_Overhaul` docs → exactly 3 hits; 7 other dirs none. Tests: basename grep (only new paths); layout; code_map diff-check; python |
| B2-04 (L-D6) | Insert after `docs/reports/REFACTOR_PLAN_2026-11-29.md:3` the STATUS banner (`plan_b2.md:347`: S1/L4 + REFACTOR-LOAD + REFACTOR-EVIDENCE, dead `repo/` links). No link rewrites. Gate `git ls-files --error-unmatch`. | Basename in docs/scripts/tools/tests → none; TODO:350 cites it. Tests: `head -6`; `rg -c 'repo/'` unchanged; layout; python |
| B2-05 (M1) | Path tokens only: `PROJECT_OVERVIEW.md:105`, `SANDBOX.md:34`, `MECHANICS_V2.md:4` (`design/RUNE_MECHANICS.md`→`docs/…`); `MECHANICS_V2.md:25,90` (`runes/reports/…`→`docs/reports/…`); 3× `source_package/*.md:1-2` banners (`design/DECISIONS.md`→`docs/DECISIONS.md` etc.). Leave dated `PARITY_REPORT.md:71`. | Search `design/DECISIONS\|design/RUNE_MECHANICS` in docs → 10 hits (plan_b2 §B2-05). Tests: grep empty on listed files; layout; python |
| B2-06 (M2) | Replace `docs/ASSET_WORKFLOW.md:27-37` with factory-only text (`plan_b2.md:437`); `README.md:40` label → `…2D Factory (Penpot retired)`. Gate `ls tools/asset_factory_2d docs/asset_factory` (drop `; see…` clause if absent). Do NOT touch :20-22 terrain-export line (B1-32 territory). Supersedes B3 T-24 slice (C-04). | `pull_penpot` in docs → 11 hits, current-doc hits exactly ASSET_WORKFLOW:31-32 (plan_b2). Tests: grep empty in 2 files; layout; python |
| B2-07 (M3) | Insert HISTORICAL SNAPSHOT banner after `PROJECT_OVERVIEW.md:1` (`plan_b2.md:489`); `README.md:37` label → `[Project overview, historical]`. Body rewrite deferred to G-06 (C-02). | `PROJECT_OVERVIEW` docs/scripts/tests → none; tools → `verify_layout.py:89` only. Tests: `head -4`; layout; python |
| B2-08 (M4) | Insert SUPERSEDED banner after `UI_OVERHAUL.md:1` (`plan_b2.md:517`). No move. (=LD-30 first half) | `UI_OVERHAUL` docs/tools/scripts → none. Tests: banner grep; layout |
| B2-09 (M5) | Prepend SUPERSEDED SOURCE NOTE banner to `ui_overhaul/STYLE_V8.md` (`plan_b2.md:543`). Keep in place (DROP-delete in v1 = do-not-delete; `DECISIONS.md:346` cites it). | Tests: `head -4`; layout; python |
| B2-10 (M6) | Insert SUPERSEDED banner after `design/skill_tree_v2.md:1` (`plan_b2.md:568`). (=LD-08 banner form, C-01) | `skill_tree_v2.md` in docs → `DECISIONS.md:1816` only (leave). Tests: `head -4`; layout; python |
| B2-11 (T-14 docs) | Gate `ls` 8 research dirs (UNVERIFIED filenames in copy); move **no** reports (already there); fix 3 header lines verbatim (`plan_b2.md:627-635`: `design_debate.py:10`, `tree_debate.py:10`, `tr_loop.py:14`). Keep `coalition_debate.py:13`, `fm_*.py` as-is. Tool archiving is B3-19 (C-12). | Searches: tests/scripts/ui none; tools 7 hits; docs DECISIONS:2730 + CODEMAP (plan_b2 §B2-11). Tests: `py_compile` 3 files; dead-work-path grep empty; python; layout; code_map `--out` diff (≤3 entries or STOP drift) |

### Batch 2 legacy_docs additions (banner/update/status only; template `legacy_docs.md:64-70`)

Each row: exact banner/update per `legacy_docs.md` LD section; risk Doc-only/Low unless stated; test = listed grep/`--only` + `verify_layout.py`.

| ID | Exact change | Tests |
|---|---|---|
| LD-01 | Banner on `RUN_V3_MASTER_PLAN.md` top (§6→MERCHANTS_V4, §7→EVENTS_V2, §4 numbers→data, §8→right panel, §9→tree views; K-table rows marked). | grep `RUN_V3_MASTER_PLAN` in scripts before edit; layout |
| LD-02 | Banner + update §3.3/§4/§5 tables in `run_v3/BALANCE.md` to `data/run_v3.json` values (hp 1.35/count 1.1/in-map 1.14 — point to JSON, do not hand-copy in future); boss row→2-camp (camp list UNVERIFIED here); delete bazaar repair/exchange rows with dated note. | `--only run_v3_flow,v3_stats`; grep `1,55\|1,40` only banner/history |
| LD-03 | Banners on `run_v3/TREE.md` (keeper gone→`resident_capacity`) + `ARTIFACTS.md` (right panel); cross-link `tools/faith_tree_build.py`. | `--only faith_tree_v3`; grep keeper only banner/history |
| LD-04 | Banner `EVENTS.md` (§1→EVENTS_V2, §2 engine still describes `events.gd`); update `MAPS.md` boss row→2-camp + link data. | `--only events_v3`; grep `yok say` banner only |
| LD-05 | Top supersession note on `PLAYTEST_2026-12-09.md`; strike+replace numeric lines :131-132,:204 (1.55→1.35) dated, not silent. | grep `1,55` banner/strike only; `--only playtest_1209` |
| LD-07 | Update `MERCHANTS_V4.md` §1 chests in place → rarity-band pointer (`merchants_v3/v4.json`) + DECISIONS 9 Dec; keep 45/35/20 struck. | `--only bazaar_v3,pack_bands` |
| LD-09 | Banner `SKILL_TREE_V4.md` §§1–5 (→§6/V7); regenerate node list from `data/meta/grace_v3.json` (generator UNVERIFIED — locate in `tools/meta/` first, do not hand-patch). | `--only trees_v3,relic_capacity`; grep `GA_slot` in grace_v3 = 0 |
| LD-10 | Banners `VN3_PLAN.md` + Kodeksi (K1 no-basic-attack, K8 currency); header fix `scripts/bodies.gd:2` → "K1–K4 as amended 19 Nov" + regen CODEMAP (file in Batch 4D LD-38 batch). | `--only vn3_bodies,vn3_graft_mechanics` |
| LD-11 | Banners Tuccar V2 + VN3_BACKLOG (hidden odds, G5 gamble v3, F2/F3/F5 done); backlog per-item status column (remaining UNVERIFIED). | grep risk/G5 lines banner only; `--only vn3_merchants_v2,meta_run_end` |
| LD-12 | Per-file banners `crafting_v4/*` (implemented `rune_modes.gd:30-39`; K-V4-09 amended; Poison G3→corrosion); GAP `:86` append pointer, do not rewrite decided text; do not rewrite 130-scenario corpus history. | `--only crafting_v4`; python parity; grep stale-status banner/history only |
| LD-13 | Banner supporter plan (implemented, Jolt not saved, slot renames); regenerate `SUPPORTER_MATRIX.md` via `tools/support_report.py` (regen UNVERIFIED — banner rows if generator lags). | `--only support_system`; grep `heal_suppression` matrix = 0 after regen |
| LD-14 | Update `TUTORIAL_V1.md` §1.5 (world-anchored structure panels) + §2 (≤4s→≤3.7s skippable). `structure_tag.gd` existence UNVERIFIED in LD audit — verify before citing. | `--only tutorial_v1,intro_director` |
| LD-15 | Banner `CURSES_V1.md` (roads axes dry_spring/short_fuse; v3 inventory-lock N/A). Data lines UNVERIFIED — re-grep `roads_axis` in `structures_v1.json` first. | `--only curses,gameplay_v2_stage_e` |
| LD-16 | One-line banners `ENEMIES_V3.md` + `STRUCTURE_DIRECTION.md` (scope notes only). | grep link check; layout |
| LD-17 | Banner `wind_rune.md` (implemented provisional candidate; §1 dated). | `--only wind_rune` |
| LD-18 | Migrate `meta/GDD_Lutuf_Uzmanlik_v1.md` + `LUTUF_UZMANLIK_PLAN.md` → archive + stub (stub text `legacy_docs.md:252`). Grep live pointers first. | grep `LUTUF_UZMANLIK\|GDD_Lutuf` scripts/tools/tests; `--only trees_v3` |
| LD-19 | Migrate `KENNEY_REMAKE_MAP.md` → archive + stub (`legacy_docs.md:262`; TODO:618 stopped). Grep `KENNEY_REMAKE` production/tools first. | Pointer grep; layout |
| LD-20 | Cluster: banner `GATEKEEPER_BLEND_PLAN` + `vfx_pack_map` (date/scope); move `VFX_PER_ABILITY_V1` → archive+stub **keeping §0 pointer** (V3_3D depends on it); update `VFX_V3_3D` §3 status + poison row name. | `--only vfx_v3_all,vfx_system`; grep `REVIEW_FIRE` after |
| LD-21 | Update `LOOT_FEEL_V1.md` rule 4 in place (no pre-selection, 9 Dec P4). Flag DECISIONS loot section divergence under LD-39, do not silently diverge. | `--only v8`; rendered GPU gate UNVERIFIED |
| LD-23 | Banner `RUNE_MECHANICS.md` (supersession chain per `legacy_docs.md:307`); fix header dead paths :14-15 → `tests/python/run.sh`, `docs/reports/parity/PARITY_REPORT.md`. Keep file (§1 event model still referenced). | python parity; grep `test_mechanics.py` in docs after |
| LD-24 | Banners `MECHANICS_V2.md` + `ECONOMY_STACKING.md` (dated measurements, do not implement from tables). Optional `docs/reports/` move NOT scheduled (would break links). | layout (doc-only) |
| LD-25 | Banner `CRAFTING_V3.md` + update rule 4 → BA18/RuneKit pointer, save v14; keep pickless semantics text. | `--only crafting_v3`; python parity |
| LD-26 | Banner `TOWERS_AND_PASSIVES.md` (kept solely for pre-v12 migration spec). Do not delete. | `--only towers,save`; grep `passive_ok` resolves |
| LD-27 | Banner `PACKS.md` (passive packs removed; `removed_kinds` reader stays). | `--only packs` |
| LD-28 | Banner `WORLD_FOG.md` (BD/D1 camps, compact, save v14); strike schedule line :38-40 pointer to decision 14. | `--only roads_v1,layout_v2` |
| LD-31 | Banner heads `VFX_ARCHITECTURE` + `VISUAL_GUIDE` (add Wind row only after reading `vfx_styles_v1.json` — values UNVERIFIED); regenerate `VFX_COVERAGE_MATRIX` (UNVERIFIED until run); IMPLEMENTATION_REPORT banner as dated. | regen + `--only vfx_system,visual_coverage` |
| LD-32 | Update `SANDBOX.md` in place (wind list, RuneKit pointer, legacy class fields marked legacy — only after opening `tools/sandbox.gd:389-402` placement code; UNVERIFIED which body field it accepts today). | `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` |
| LD-33 | Fix generator `tools/rune_report.py:92-93` (picked-mechanic sentence), regen `RUNES_REPORT.md` (UNVERIFIED until run); banners on VNEXT report/guide; DEV_MODE_GUIDE edits (remove Grant-passive, 13→14, Penpot→factory). | regen diff (Wind appears); `--only dev_mode,descriptions_current` |
| LD-35 | One-line banners `PERF.md` + `CODE_REVIEW_2026-11-01.md` (GL-era historical; CODE_REVIEW body UNVERIFIED — banner only). | layout |
| LD-36 | Update `README.md` in place (a–f per `legacy_docs.md:442`: Forward+ desktop, bodies/supporters, keybinds defaults :17-24, audio approval rule, recapture-or-delete screenshots — glob `docs/images/**` none today, PUBLIC repo renders UNVERIFIED). | glob every link; grep stale claims = 0 live |
| LD-39 | Update `DECISIONS.md` in place: header date→2026-12-11, :3016 sentence→game.gd:222-225 fact, :2983 `×1.5`→`×1.15`, table navigation note (rows amended by dated sections). No rule/number changes beyond those tokens. | grep 4 corrected strings; layout |
| LD-40 | TODO status flips only (parents :11,14,18,22,30 → `[x]`+residue; :37 → `[!]`/`[x]`+GPU residue UNVERIFIED; :66 split 7 done / 1 keep `[ ]` — 8th UNVERIFIED). Do not delete sub-bullets. | recount `^- \[~\]` (97 before); `--only review_fixes` |
| LD-41 | Keep open: append blocker notes TODO:27 (EV_M5 `faith_tree_v1.json:4579-4580` still unlocks elemental_terrain) + :74 host/GPU gate. Duplicates :295/:1885 UNVERIFIED — verify before citing. | layout (status hygiene) |
| LD-42 | TODO flips: :442,453,461,496,676 → `[x]`+pointer; :616 → cancelled pointer to :618 (not `[x]`); :593 → superseded pointer :552; :518 → closed-obsolete (final icons UNVERIFIED, assets absent). | recount `^- \[ \]` (29 before); `--only rune_inspector_graph,desc` equivalents |
| LD-43 | Split TODO:692 (coverage-preview done / Python by-decision note / VFX+silhouette+balance keep `[ ]` UNVERIFIED parts). | `--only support_system` |
| LD-44 | Annotate (do not unflip): TODO:725,1082,38 superseded notes; :26 downgrade claim or add missing checks (`test_effect_fixes.gd` has 4 `t.check` — verified in LD audit) — choosing is a code task, recommend add checks. | `--only effect_fixes`; grep count vs claim |
| LD-45 | TODO sweep section-by-section (no global regex): "eskidi" `[x]` → superseded annotation (≥100 matches, exact total UNVERIFIED); bump header date; add host-tree note for `work/`+`docs/research/` refs. Do not delete those refs. | recounts before/after (29/97/29); sample 10 lines |

**Batch 2 expected saving:** 0 disk/code. **Batch 2 tests after (final):** all per-item greps empty as specified; `python3 tools/verify_layout.py`; `bash tests/python/run.sh`; `bash tests/run.sh -- --only zz_runtime_assets`; code_map `--out` diff-check (no Batch-2-caused diff except B2-11 ≤3 entries). Checked-no-change: `REFACTORING_AUDIT`/`CODE_REVIEW` (tool-prompt pointers, `plan_b2.md:663-668`), generated `RUNE_VNEXT_IMPLEMENTATION_REPORT` (fix generator in B3, `plan_b2.md:669-673`), dated root reports, `REWORK_PLAN` already bannered, dated `repo/`/`file:///` links mass-rewrite rejected (`plan_b2.md:688-701`). C5 MERCHANTS_V2 → G-05.

---

## Batch 3 — Tools, tests, production pipeline (34 items: B3-01…B3-32 + FL-16 + FL-17)

Source `plan_b3.md` Orders 1–32 renumbered B3-01…B3-32 in same order. Conventions: commands from game root; after mapped add/move/delete `python3 tools/code_map.py`; never run `orch/pipeline.sh`, `army_round2/apply_candidate.py`, `critic_r*_fixes.py` in place (`plan_b3.md:50`). Save impact None for all unless stated.

| ID (src) | Exact change | References · Risk · Tests |
|---|---|---|
| B3-01 (T-12) | Delete `tools/run_step5_single_kinds.sh`, `run_step5_matrix.sh`, `analyze_step5_results.py`. No replacement (use `tools/sandbox.sh`). | Search `step5` in tools → trio only; step0 `grep step5 tests` expected none. Tests: sandbox smoke; layout |
| B3-02 (M4) | Move `tools/vfx/{build_fire_sheets,build_family_sheet,build_phase_c_sheets}.py` → `tools/archive/vfx_sheets_2026-11/` + README; fix `VFX_V3_PHASE_B_NEON.md:18` path. Keep `author_vfx_v3.py` etc. | Searches plan_b3 Order 2. Tests: layout; `--only vfx_sizes` |
| B3-03 (T-03) | Gate keeper output vs fixture first (STOP if error-shaped/missing recipes); create `tools/merge_golden.py` verbatim (`plan_b3.md:89-111`, root from `__file__`); delete `tests/manual/{dump_golden,craft_explain_dump}.gd`, `tools/graft_golden_dump.gd`, `tests/manual/merge_golden.py` (+uids if host). Regen+merge must be `changed 0`. | Consumer `test_craft_explain.gd:41,57`. Tests: `--only craft_explain`; code_map |
| B3-04 (T-05+M10) | Replace every `/home/asreonn/uwu/…` lock path per-file table (`plan_b3.md:127-145`: 10 py + 3 sh + 3 docs; excl. B3-01/02/03/27-owned). `mkdir -p work/locks` first. Then single-source: `balance_combat.py:11` → `from balance_common import LOCK  # noqa: E402`. Do NOT merge `project_output` helpers (mkdir semantics differ). | Canonical `CLAUDE.md:21`, pattern `sandbox.sh:4,10-14`. Risk Medium. Tests: grep `uwu/Scripts` tools/tests/docs-clean (historical docs excepted); `bash -n`; AST parse; python suite |
| B3-05 (T-01) | Append to `tests/python/run.sh` after :78: `test_unity_mesh_to_obj.py`, `test_faith_tree.py` (tee logs). `test_model_audit.py` only if standalone host run passes with both inputs; else explicit `# NOT RUN: …` comment. Same gate for unity (gatekeeper `meshes/` UNVERIFIED host). | Runner :10-78 has none (plan_b3). Tests: 3 standalone record; python suite |
| B3-06 (T-02+M1) | (1) `v3_run_smoke.gd:134` → `quit(0 if run_won or waves>=cap else 1)`. (2) Guard `player_cli.sh` before :34 (exit 2 if native json missing). (3) Create `tests/standalone.sh` exact order (`plan_b3.md:191-202`: validate_worlds layout 2+1, validate_strip, strip_gen_probe `--gen 1/2/3`, fog_demo `--verify-only`, validate_recipes, world_pool_regression, player_smoke, player_cli, v3_run_smoke, Orders 7–8 marked section; `player_server.py` comment-only). (4) README standalone subsection. | Discovery `run_all.gd:341-343` top-level only. Tests: `bash tests/standalone.sh`; `--only v3` |
| B3-07 (T-26 REVERSED) | Do NOT archive. Fix `v1_save_check.gd:26-27` unconditional `quit()` → `quit(0 if not false in checks else 1)`; register both probes in standalone.sh before player_cli; README paragraph. Keep `compile_dump/graft_modes_dump` + `fixtures/*_probe.gd` untouched. | Only v1 full-shape + v1–13 matrix coverage; `save_codec.gd:52,61-63` verified (S19). Risk Medium (failure = real compat finding). Tests: `--only save`; 2 standalone lines; python |
| B3-08 (M2) | Move `tools/test_{craft_graph_fixtures,ui_boundary_audit_negative,ux_flows}.gd` → `tests/manual/` (header paths updated; preloads absolute unaffected; NOT top-level — discovery would break). Register 2 headless + GPU gamescope line (exit 77 host gate) in standalone.sh. Archive `tests/ui/capture_playtest_1209.gd` → `tests/archive/` + README; keep `spec_tree_shot.gd` + add manual command to README. | `run_all.gd:341-343,370-371`. Tests: 2 headless lines; `--only ui_text_audit`; GPU 77≠pass |
| B3-09 (T-04) | Delete wrappers `tests/manual/{crafting_v3_minis_runner,run_crafting_v3_runtime,crafting_v3_compiler}.gd`, `tests/ui/run_crafting_v3.gd` (+uids). Replacement `--only crafting_v3_*`. | Step0 grep expected none. Tests: `--only crafting_v3_minis,crafting_v3_runtime,crafting_v3_ui,crafting_v3_compiler`; code_map |
| B3-10 (T-18) | Move to `tools/archive/vnext_vn3/`: list `plan_b3.md:263` (18 files incl. `balance_sims.gd`, `odds_mc.py`). Keep `build_spec.py`, `locale_vnext.py`, `text_overrides.json`, `dump_compile.gd`, `quality_parity_fixture.py`. Root vs archive `extra_*.json`: host `diff` gate — identical⇒delete root; differing⇒replace archive then delete root (UNVERIFIED here). **Must precede B3-12** (probe loads army file). | Keepers run at `run.sh:37,52`. Tests: python; `--only vnext` |
| B3-11 (T-10) GATE | After Claude confirms dest. `tools/archive/passive/`: delete `passive_v2_acceptance.py` (writes outside project, never non-zero); archive 7 listed files; fix `TOWERS_AND_PASSIVES.md:191-192` → archive pointer. | `towers.gd:52-62` migration untouched. Risk Medium. Tests: `persona_acceptance.sh`; `--only towers` |
| B3-12 (T-08) | Step0: inline `ObservedWorld` class (`plan_b3.md:296-313` verbatim) into `test_army_feel.py`, remove ap6 import/path. Copy `army_cpu_lanes.gd`→`crowd_cpu_lanes.gd`, edit `crowd_cpu_probe.gd:48`. Delete `crowd_cpu_boot.gd` + other 28 `army_*` (list `plan_b3.md:318`). Keep crowd_cpu kit + fixtures + `econ_bot_game.gd`. Annotate `PLAN_BALANCE_V1.md:72`. **Never run** candidate scripts. | 29 files today (plan said 24). Risk Medium. Tests: `--only crowd_cpu,army`; `test_army_feel.py`; python; 1-row probe under lock |
| B3-13 (T-09) | Delete `fog_cost_probe.gd`, `perf_probe.gd`, `perf_v2_hud_probe.gd`, `perf_v2_sandbox_trace.gd`, `vfx_idle_probe.gd`. Repoint `WORLD_FOG.md:19,120`, `PERF.md:4`, `PROJECT_OVERVIEW.md:39` (last missed by v1) per `plan_b3.md:334`. Keep `perf_ablation.gd`, `fog_demo.gd`. | Tests: `--only vfx_sizes,perf`; grep historical only; layout |
| B3-14 (T-27) | Delete `hud_shot_probe`, `freeze_read_shot`, `camp_shot`, `poi_shot`, `crafting_v3_example`, `phase2_stall_probe`, `tools/meta/menu_shot.gd`. Keep `menu_shot.gd` (`--corners`), `menu_shots.gd`, Dec keepers list (`plan_b3.md:346`). `clean_world_shot` owned by B3-17 — do not double-delete. | Tests: layout; `import_check.sh`; rendered host gate |
| B3-15 (T-07+LD-37) | Replace `code_map.py:25-27` SECTIONS + preamble :73-76 with merged text (`plan_b3.md:358-366` + LD-37 additions: `scripts/audio/*.gd`, `scripts/dev/*.gd`, `ui/tutorial/*.gd`, `ui/containers/*.gd`, `data/meta/*.json`, `data/audio/*.json`). `production/**` stays unmapped. Regen; expect additions only (+`merchants_v4.json` auto). After B3-01…B3-14. | LD-37 evidence: greps zero in CODEMAP for those dirs (legacy_docs). Tests: `code_map.py` twice idempotent; layout; diff additions-only |
| B3-16 (T-06) | `compile_all.gd:6` → `["res://scripts","res://ui","res://tools","res://tests"]`, keep `--dirs`. Only after B3-08/12/14; if tests/ still fails list failures, fallback `scripts,ui,tools`. | Header :2-3. Tests: headless both forms `0 failed`; layout |
| B3-17 (T-11) | Delete `tools/verify_ui_slices.py`, `tools/clean_world_shot.gd` after host receipt-glob gate for slices inputs (UNVERIFIED host). Archive refs exempt. | Penpot retired. Tests: python; code_map; layout |
| B3-18 (T-13) | Move 11 `critic_r*_fixes.py` + `agents/vfx_critic/critic.sh` → `production/vfx/styles_history/critic_rounds_2026-11/` (inert, do not fix). Keep `validate_capture/make_sheets` + rebuild chain. | `critic_r1:4-6` mutates live styles — hazard. Tests: `rebuild_all.sh` + empty `git diff data/vfx_styles_v1.json`; `--only vfx` |
| B3-19 (T-14) | Move 6 harnesses → `tools/archive/debates/`; fix `tree_debate.py:10` header (use B2-11 corrected text if Batch 2 already applied — C-12, once). Replacement `locale_put.py`+review. | Tests: grep archive only; layout |
| B3-20 (M3) | Move `muse_jobs.py`, `muse_round3.py`, `game_review.py`, `effect_review.py`, `effect_items.py` → `tools/archive/cage_drivers_2026-12/` + README. Keep `oc_cage.sh`; keep `work_gate*.py` until Batch 1 holds resolve. | Tests: layout; grep `oc_cage` keeper |
| B3-21 (T-15) GATE | Host first: `systemctl --user list-units 'rc-*'` + grep user units (UNVERIFIED in copy). Unconditional: delete exact-duplicate `agents/.glm_ds_loop.running.sh`. Only if no unit refs: archive loops + `agents/orch/` (9 files) → `tools/archive/agents/`. **Never invoke pipeline.** | Hazard `pipeline.sh:2,8,68` auto-merge. Risk Medium/High-if-run. Tests: grep archive/history only; `--only api`; code_map if archived |
| B3-22 (M6+M7) | Move `bot_v3_delivery.py`, `model_polish_handoff.py`, `audit_graft_targeted.py`, `model_polish_generate.py` → `tools/archive/delivery_2026-11/` + README. Keep `vfx_delivery.py`, `visual_v1_receipt.py`, `model_polish_preview.py`. (`passive_v2_delivery` is B3-11.) | Note B1-32 ref-edit in `model_polish_handoff.py:40-42` must precede archiving the *live* file refs — archive carries edited text. Tests: layout; AST keepers; grep archive only |
| B3-23 (T-16+T-23) | Source hunt host in order (`_build/work_scripts_archive/`, then work forges); STOP if any of 5 missing — no stubs. Create `production/tools/forge_lib/` (`forge,sforge,kit,vox_opt,install_all` + closure, README sources+SHA256). Repoint 12 importers per table `plan_b3.md:466-479` (+ castle5_court indirect verify). Create `production/.gdignore` iff missing. Do NOT delete work copies here (G-17). Update docstring work-paths. | `vox_opt/install_all` sole home deleted (`models_cleanup`) — worse than v1. Risk Medium-High. Tests: AST all touched; import smokes/py_compile recorded; `--only vn3_bodies,v3_models`; layout |
| B3-24 (M5) | Copy `craft_variants,batch_d_fix,batch_c,screens_e` (+closure, UNVERIFIED list) `work/f2d_directions` → `tools/asset_factory_2d/concepts/` + README sources/SHA. Repoint 4 preview tuples concepts-first, work fallback kept this commit. | Tests: python (factory step `run.sh:11`); host regen smoke or record UNVERIFIED |
| B3-25 (T-17) | Delete `tools/meta/{spec_artifacts_v2,registry_src,revisions}.py`. `meta_en.json`: 5-dir grep gate — zero live readers ⇒ move to `production/archive/skill_trees_v1_v2/`, else keep+record. Keep `tr_terms.py`, `trees_v3.py` family. | Tests: `--only trees_v3`; python; `meta_en` grep recorded |
| B3-26 (T-19) | Delete `progression_queue/run_queue.sh` + `overrides_phase3.json` (after empty grep). Archive R-1 trio + `ui_texture_orphan_archive.py` → `tools/archive/ui_baseline_r1/` with `r1_hud.sh:4` depth fix `../..`→`../../..` noted. Keep `w4/`, `ui_texture_static_scan.py`. | Tests: `ui_baseline/run.sh --plan` ONLY (never full/13h); layout |
| B3-27 (T-20) | Delete 8 generators (`plan_b3.md:532` list) — **KEEP `castle4.py`** (live `world_builder.gd:232-234,312-315`; v1 WRONG-PART). Archive `anim_preview.py`+`rune_motion_v4.json` → `production/archive/rune_motion_v4/`. Fix `render_simple.py:45` root-relative + `:65` `/tmp`→`tests/artifacts/` (verify parents anchor host). Keep final-version generators untouched (UNVERIFIED which is final). | Tests: grep empty outside history; layout; `--only v3_models` |
| B3-28 (T-24) | Delete `sigils_v2_rejected.py` (greps none). Rewrite `production/ui_design/README.md:1-29` retired banner (keep audit policy as history). **Skip `ASSET_WORKFLOW:27-37` if B2-06 done (C-04).** Move `tests/fixtures/penpot/` (3 files) → host archive `…/tests/fixtures_penpot/` + README path fix. Keep both archives. Archive tree UNVERIFIED in copy. | Tests: grep archive-pointers only; python; layout |
| B3-29 (T-21) | Fix `test_validator_negative.py:1` run path; fix `wind_v2/README.md:62` pointer; append production section to `tests/python/run.sh` (3 commands verbatim `plan_b3.md:570-574`) only after each standalone host pass. Note fixture accumulation sweep = B1-30. | Inputs verified present today (plan_b3). Risk Medium (loud fail intended). Tests: 3 commands; python suite |
| B3-30 (T-22) | Host gate `ls Goxel-MCP/dist/index.js` (+`src/`): missing+unbuildable ⇒ remove goxel entries all 4 configs + archive tree; present ⇒ relative paths all 4 configs (table `plan_b3.md:587`). `magicavoxel_preserve.py:14` env override + guarded import. `check_mcp.py:13` `FINAL=ROOT` + `cwd=ROOT` at :49. Delete `probe_scene.gd`, `verify_preservation.py`. Extend `verify_layout.py` after :75 goxel-existence check (loop only, no TOML). Do NOT delete upstream/patch. | `package.json` exists (plan stale corrected). Tests: `check_mcp.py` host/UNVERIFIED; layout; ls-or-no-entry proof |
| B3-31 (T-25) | Move `rules/python/{balance,measure_v2}.py` → `rules/python/archive/` + README lines; fix `report.py:1,78,97` printed/generated paths; update `RUNE_MECHANICS.md:13,310`, `PROJECT_OVERVIEW.md:30`. Keep `report.py`, `mana_economy_report.py` live. | `--fit` spec-overwrite footgun removed. Tests: python; code_map (2 entries lost expected) |
| B3-32 (T-28) | Gate grep empty-outside-set, then ONE commit archive 7 files (`plan_b3.md:614-615`) → `tools/archive/phase2/`. **Keep-list enforced** (`:616`: craft_target/value, phase15 py, phase2 counters/model/waves, balance_model/metrics, meteor_graft_measure, fixtures). Any kept-file hit ⇒ STOP. | Test-imported bases named per file (plan_b3 :612). Risk Medium-High if piecemeal. Tests: python (phase2 steps); `--only phase2,craft`; code_map |
| FL-16 (`legacy_flags` L16) | Delete redundant `=true` lines ONLY: `meta/wave_kill_probe.gd:17`, `strategy_bot.gd:46,48`, `strategy_telemetry.gd:79,81`, `policy_validate.gd:26,28` (7 lines enumerated; source says "five" — follow lines, S15 verified). Keep `build_bench.gd:87-98` conditional. Keep all 13 statics. | Tests: tools compile (`compile_all` B3-16 order: do FL-16 before B3-16 widening); `--only api` spot |
| FL-17 (`legacy_flags` L17) | In `tests/run_all.gd` after `await test.run` (:378) insert defaults-restore block verbatim (`legacy_flags.md:277-291`). `fresh_director()` unchanged. | Leak outcome UNVERIFIED (no suite run in audit). Tests: full `bash tests/run.sh`; `--only effect_fixes,layout_v2` |

**Batch 3 expected saving:** ~110 files deleted/archived (archiving ≠ disk saving until separately pruned — state which per item in commit); disk <0.1 GB class, LOC UNVERIFIED. **Batch 3 tests after (final, B3 Order 33):** `code_map.py`; `bash tests/run.sh`; `bash tests/python/run.sh`; sandbox smoke; `import_check.sh`; `verify_layout.py`; `rendered.sh` host gate (77≠pass).

---

## Batch 4 — Dead runtime, data keys, locale, assets (124 items)

Order inside batch: 4A (code) → 4B (data) → 4C (locale) → 4D (assets/UI). B4-05 before B4-18 (disjoint edits to `test_d3_tooltips.gd`, `plan_b4.md:201-202`). B4-06 before/after B3-10 per C-09. Regenerate CODEMAP after each mapped deletion (`code_map.py`); `verify_layout.py` after each item.

### 4A — Runtime dead code (24 items)

| ID | Exact change | References · Risk/Save · Tests |
|---|---|---|
| B4-01/LC-01/LD-D01 | Delete `data/prop_meta.json` (214 lines, all-zero entries, read full); remove `"res://data/prop_meta.json", ` from `tools/graft_control.gd:157` list. Regen CODEMAP. | S1/S4 verified. Save None. Tests: `--only decor`, `--only world_v4`; layout; code_map |
| B4-02/LC-02/LD-S01 | Host step0 `ls shaders/vfx/vfx_area_relief.gdshader.uid` + grep `assets/` (UNVERIFIED `.tscn` contents); delete `.gdshader` (+uid if found). Regen. | Live siblings `vfx_kit.gd:38-39`. Tests: `--only vfx_system`; `import_check.sh`; layout; code_map |
| B4-03/LC-04/LUI-02/03 | Bundle (test edit first): (1) del `unlocks.gd:248-253` `cap_item` (keep `cap_rune/cap_body`); (2) del `artifacts.gd:34-35` `reset_catalog` (keep `catalog()`); (3) del Godot `camp_threat.gd:103-107` (Python twin untouched); (4) del `skin.gd:24-25` `load_png`; (5) del `skin.gd:154-173` `UISkin.button` (keep `Assets` preload :6); (6) `test_zz_runtime_assets.gd:34` drop `UISkin.res_exists` conjunct, then del `skin.gd:20-21`; (7) del `style_v8.gd:3,5` dead preloads. | Per-symbol searches `plan_b4.md:108-145` + S5/S10. Tests: `--only zz_runtime_assets,merchant_pools,artifacts,v8`; layout; code_map |
| B4-04/N1 | Delete `events.gd:53-54` `reset_data`, `bazaar_v3.gd:44-45` `reset_cfg` (+string-dispatch greps none). Keep `data()`/`cfg()`/v4 cache path. | `plan_b4.md:158-167`. Tests: `--only events_v3,bazaar_v3`; layout; code_map |
| B4-05/LC-16/LUI-16 | Delete `ui/stone_decor.gd` + `ui/panel13_seams.json`; delete `test_d3_tooltips.gd:9` + :80-96 moss loop (keep :79,:97); rewrite `skin.gd:144-145` comment (text `plan_b4.md:196`). Do NOT touch `test_v8.gd:206,208`, `run_ui.gd:240` (node-name asserts stay). | S2/S3. Tests: `--only d3_tooltips,v8`; layout; code_map |
| B4-06/LC-15 | Delete `bodies.gd:26-28`; :169→`if d.is_empty():`; :234 drop `not legacy_body_hit and`; delete :386-389 block. Setter: `recovered_build_probe.gd:29` delete (or archived path per C-09; `--legacy` then ignored, note in commit). Keep `Bodies.instant`, `Bodies.damage()`. | S5 + plan_b4 :211-232. Tests: `--only vn3_bodies,crit_v3,tower_bodies`; probe 1-wave under lock; python; layout; code_map |
| B4-07/LC-03 CORRECTED | First `combat_propagators.gd:609-616` `sub()` → unconditional defer (verbatim `plan_b4.md:263-268`); then delete `combat.gd:54,143` (`v2`) and :393-401 (`gen_limit/no_spread_gen`, keep `UNLIMITED:29`); `test_mechanics_v2.gd:45` → `cb.UNLIMITED` check. Python twins + `coefficients.model` untouched. | Live reader S6 — v1 text WRONG. Tests: `--only mechanics_v2,review_fixes`; python; layout; code_map; post-grep `cb\.v2` none in scripts |
| B4-08/LC-23 | Delete `game.gd:37` const; :798,:2322→`WorldBuilder.LEVEL_H` (+comment); :739-741→TILE forms (`plan_b4.md:312-316`); :1047→`e.s*TILE`. Fix missed caller: `probe.gd` add GridCoords preload after :16, :138-139→`GridCoords.TILE/LEVEL_H`. Leave `game.gd:762` literal. | Source `grid_coords.gd:6-8`, re-export `world_builder.gd:13-15`. Tests: `--only camera,terrain_gpu,world_v4`; layout; code_map |
| B4-09/N2 | Delete `planar_shadow_node.gd:46-49` `set_ground()` (comment+func). Keep `material()`. | Search `set_ground` scripts/ui/tests/tools → def only (plan_b4). Tests: `--only vfx_system`; layout; code_map (rendered UNVERIFIED, no shadow test) |
| B4-10/N3 | Delete `material_keep.gd:23-24` `count()`. Keep `keep()`. | Tests: `--only vfx_system,world_v4`; layout; code_map |
| B4-11/N4 | Delete `support/support_data.gd:241-249` `describe()`. | `\.describe\(` hits are `rl/RV.describe` (plan_b4). Tests: `--only support_system`; python; layout; code_map |
| B4-12/N5 | Delete `visibility.gd:9` `VISIBLE` const only; keep :3-4 reserved-layer comment + other consts. (Alternative wontfix — decide before applying, trivial 1-line benefit.) | Serialized states only 0/1 (plan_b4). Tests: `--only world_v4,save`; layout; code_map |
| B4-13/N6 | Delete `vfx.gd:239-240` + `vfx/enemy_fx.gd:148-152` `portal_close`; test edits :22-24 list, delete calls :54,:95 (expiry :56-59,:103 still covers). Keep `portal_pair/jump`. | Tests: `--only enemy_fx,vfx_system`; layout; code_map |
| B4-14/N7a | Delete `merchant_skin.gd:177-181` `section`, `hudv3_parts.gd:273-297` `lintel`+`LINTEL_H` (keep spacing before :301), `hud_widgets.gd:56-60` `chip`. Do NOT delete `RU.lintel` (`rune_ui.gd:251`) or `structure_tag.gd:12`. Leave factory `hudv3.lintel` asset. | Tests: `--only v8,merchant_pools,d3_tooltips`; layout; code_map |
| B4-15/N7b (+LUI-24 partial) | Delete `rune_ui.gd:74-75` `oct_points` wrapper (keep `Prim.oct_points`), `:116-138` `wrap_lines`, `:439-456` `skin_speed_button`. Keep `attach_button_fx`. | Tests: `--only v8,d3_tooltips`; layout; code_map |
| B4-16/N8 | Delete `tokens.gd:21-26` `Tokens.px` + `test_f2d_tokens.gd:16`; delete `style.gd:24-25` `family_tint` + `test_extensibility.gd:100` + now-unused preload :11. Keep `FAMILY_TINT` const. | Tests: `--only f2d_tokens,extensibility`; layout; code_map |
| B4-17/N9 | Delete ONLY `ui_motion.gd:158-161` unreachable pop tail. Keep consts :21-22 and all readers; do NOT remove `allow_scale` param. | Tests: `--only ui_motion,v8`; layout; code_map |
| B4-18/LC-07A | Migration steps a–i verbatim (`plan_b4.md:533-650`): save_system fields, game legacy-armory→false/`_done(false)`, dev_lab Codec map, sandbox class→body+passives reject (+`meteor_chain.json` body fix), balance_sims refresh, vfx_bench/showcase mapped G3, camp_spacing/d3 fields, test_towers block replacements (keep `_data`, neutral defaults, save asserts; `roll_stats` stays until B5 LC-08). Then tower.gd deletions j–m (`configure`, legacy step block→neutral single-shot, `_attack_target/_deliver/_lay_trap/_update_traps`, splash injection only). **Keep** `traps:80`, cleanup :1101-1103, `class_def()`, legacy range/speed/power branches, save-carrier fields, `_fire/_bolt` (G-01). | 12 `configure(` callers enumerated (plan_b4 :522-529). Blob shape unchanged. Risk Medium. Tests: `--only towers,tower_bodies,vn3_bodies,save,d3_tooltips,camp_spacing,delivery_scheduler,meta_targeting`; sandbox JSON damage≠0; python; layout; code_map; post-grep `\.configure\(` none |
| B4-21/LC-26/LUI-07-09 | No change. Do not rename `*_v8` (47 preload matches — churn). Keep filenames/aliases; LUI-07 header-comment fix optional separate commit. | Tests: `--only v8` sanity; layout |
| LS-33 | Delete `account.gd:365-366` `buy_spec_capacity` stub; update `test_meta_account.gd:103,111,113` to absence/`spec_budget` asserts. Keep `spec_capacity` field. | S12: no production caller. Tests: `--only meta_account`; layout; code_map. (Batch 7 row LS-33 = this item, counted here.) |
| LUI-21 | Delete `hud.gd:1247-1256` `_rune_tab()` (def at :1248 verified S10). `tab12_*`/button PNGs → G-18 audit, do not delete sight-unseen. | Tests: `--only hud_al` equivalents + UI suite; layout; code_map |
| LUI-06 (meta) | Delete `style_v8.gd:61` `set_meta("penpot_face",key)` only. Keep shim/`skin_screen_button`. | S10: setter only, no reader. Tests: `--only v8`; layout; code_map |
| LUI-24 (branch) | Delete `hud_widgets.gd:42-48` size-sniff block (verified S21); keep :30 skin call + icon handling. (`skin_speed_button` half = B4-15.) | `HW.btn(` 32 hits, none with those sizes (legacy_ui). Tests: `--only v8`; UI suite; layout; code_map |
| LD-38 | Header edits verified files only: `skin.gd:2-3`, `hud.gd:5` → legacy-Penpot wording (`legacy_docs.md:462`); `bodies.gd:2` via LD-10. Regen CODEMAP. Other Penpot headers UNVERIFIED per file — triage, do not bulk-edit. | Tests: `--only v8`; grep `Penpot is the design source` ui/ = 0; layout |

Checked-not-deleted (4A guards, from `plan_b4.md:827-874`): `Unlocks.filter`, `SupportData.validate`, `StatusSkin.badges_of`, `EnemyLanes.motion_observer`, `Slots.allow_in_script`, `Combat.intent_measure/audit_conv` (tool-live), extensibility registries (B5 LC-25 owns), `meta_trees_view` branches, terrain legacy (B5 LC-14), `vfx_coverage_v1.json` oracle, uber shader variants UNVERIFIED (count combos in `vfx_styles_v1.json` first), `kit==null` fallbacks UNVERIFIED. Do not delete any in Batch 4.

### 4B — Data keys (14 items: LD-D04…D16 + LD-D17; D01 in 4A, D02/D03 in Batch 5)

All: delete only listed keys; keep named migration surfaces. Loader evidence per file in `legacy_data.md:117-159`.

| ID | Exact deletion (file:line in legacy_data) | Keep · Tests |
|---|---|---|
| LD-D04 | `merchants_v1.json`: `consignment_stone_budget`, `recruitment.rule`, `archetypes.*.icon`, `artifact_keeper.recruitable`. Keep `recruitment.stones`, `name_key/catalogue`. | `--only merchant_pools,merchants` |
| LD-D05 | `towers_v1.json:132-139`: `passive_tier_weights`, `passive_pack_mana`. Update note :3. | Keep `passives/classes/rarities/passive_combine_mana`. Tests: towers/save/merchants |
| LD-D06 | `shop_v1.json`: `prices.passive_base/tower_base/body_mult/currency/base_tower_buys`, `inventory.size`. | **Keep `prices.passive_mult:136`** (byte-sensitive refund). Tests: packs/merchants/save; `test_balance_tools.py:102` |
| LD-D07 | `artifacts_v1.json:5-10` top `rarity_weights`. | Keep `slots`, `sources.*.weights`. Tests: relic_capacity/artifacts |
| LD-D08 | `world_v1.json:46-48` `fog` block. | Generator never reads `fog`. Tests: validate_worlds; save |
| LD-D09 | `run_v3.json:321-324` top `curses`. | Live curses in `merchants_v3.pack_curses`. Tests: run_v3_flow |
| LD-D10 | `quality_v1.json`: `ranks`, `grade_labels`, `small_merchant_markup_range`, `merchant_meta`. | Tests: vn3_quality; `test_vn3_odds.py` |
| LD-D11 | `unlocks_v1.json:34-51`: `categories`, `pool_focus`. | Tests: `--only unlock`, meta |
| LD-D12 | `meta_rules_v1.json`: `policy`, `stats` defs; `currency` migrate assertion to test or keep 5-line test-only block. | Keep `grade_gates:63+`. Tests: `test_trees_v3.py`; meta_account |
| LD-D13 | `meta_registry_v1.json`: `statuses`, `bypass_rule`; `totals` either keep or recompute in `hrp_sim.py:36,112,152` from `nodes` then remove. | Runtime reads `nodes`. Tests: `test_trees_v3.py`; spec_v3_effects |
| LD-D14 | `audio_candidates_dev.json`: duplicated `tokens` block (~:3-218). Keep `events`. | Tests: audio_director:130,144 |
| LD-D15 | `rune_mechanics_v1.json:646` `craft_ui` delete; `:5229-5232` `graft_everywhere` delete **AND** writer rewrite `tools/vnext/build_spec.py:779-781` (else regen resurrects). Verified S17. | Keep `balance:5215-5228`. Risk low (hash churn). Tests: python parity; full run |
| LD-D16 | `tower_bodies_v2.json:13-16` `combine.same_body_same_grade`+`neutral_body`; `support_projections_v1.json:5-16,21` `roles`+`default_mode`; `faith_tree_v1.json:5-14` `layout` delete-with-writer `tools/faith_tree_build.py:220` (or keep layout). | Tests: body/support; `test_faith_tree.py` |
| LD-D17 UNVERIFIED | No data deletion. Verify export: list PCK for `data/meta/*.json`. Evidence both ways: `export_presets.cfg:9` include omits `data/meta/*.json`, but `:8 export_filter="all_resources"` + `:10` exclude list (opened today) may already include them — Godot semantics UNVERIFIED from text. If absent in PCK, add `data/meta/*.json` to :9. | Tests: PCK listing; `import_check.sh`; exported-binary smoke |

### 4C — Locale keys (52 items: LD-L01…L40 deletes + LD-LV01…LV12 keeps)

Mechanism `ui/i18n.gd:29-36,47-71,74-77`; EN/TR same lines (`legacy_data.md:199-207`); paired deletion tool `tools/locale_put.py:7 --delete`. Global test every row: `test_locale.gd:48` parity + `test_i18n.gd`. Delete both files same lines; update named test/writer lines only.

| ID | Keys (en=tr lines) | Extra edit · Evidence note |
|---|---|---|
| LD-L01 | `merchant_recruit_price` :1044 | Exact locales only (S13 pattern family) |
| LD-L02 | `summon_class_note` :1191 | Locales only |
| LD-L03 | `class_abbr_*`×6 :1193-1208 | Stem = 12 hits EN/TR only (S13 verified) |
| LD-L04 | `body_use` :1254, `body_tip_inv` :1256 | `body_use` absence-assert test stays passing |
| LD-L05 | `grace_eff_*`×11 :1393-1403 | Remove strings `test_meta_run_end.gd:10-12` (S13 verified) |
| LD-L06 | `spec_*`×12 :1371-1382 (keep `mm_spec:1370`) | Locales only |
| LD-L07 | `oath_*`×5 :1383-1387 | Do NOT touch oath ids in data/code |
| LD-L08 | `spec_oath_prefix/search_*/reset_free/legend_*/tip_*/sec_*` :1931-1957,2085-2088 | Stem = EN/TR only |
| LD-L09 | `grace_unlock*`×22 :1392,1910-1930 | Remove `grace_unlock` from test KEYS :10 |
| LD-L10 | `acc_spec/buy_spec/grace/go_web/plus_one/maps_won` :1418-1420,1906,1909,3752 | Keep `acc_go_tree:1905` (used) |
| LD-L11 | `details_by_rune/branch`, `details_sources` :1846,1847,1849 | Absence test `test_vn3_damage_ui.gd:147` stays |
| LD-L12 | `dmg_panel_title/scope_wave/scope_run/tower_n` :1830-1833 | — |
| LD-L13 | `panel_expand/collapse`, `v8_wave/contracts/restock/travel_footnote/seconds/armory_page/pack_show/keep/pick/stat_mechanic` listed :1273-1302,1781 | Keep used `v8_need_more/bag_full/pack_open` |
| LD-L14 | `build,controls_help,empty_tower_hint,inventory,tab_craft,tab_menu,tab_towers` :1071-1265 | Exact `.t()` literals none |
| LD-L15 | `msg_wave_cleared` :1125 | Keep `msg_wave_cleared_reward` |
| LD-L16 | `tip_inspect/inv_actions/locked/more/shop` :1163-1167 | Keep `status_need_graft` |
| LD-L17 | `pick_confirm` :1217 | Keep `pick_defense_note` |
| LD-L18 | `camp_kind_*`×7 :997,998,1062-1066 | Stem EN/TR only |
| LD-L19 | `inspect_hp/armor/shield/speed/resist/statuses/none/support/support_buff` :1006-1022 | Keep `inspect_l_*` path |
| LD-L20 | `camp_none/wave/wave_next/waves_left/total/next/sending/exhausted`×8 :1053-1068 | Keep `camp_waiting/attacking/destroyed` |
| LD-L21 | `merchant_leaves/singles/packs/tower_packs/rune_packs/open`, `merchant_currency_mana/no_effect/mint_btn/leave` :1235-1240,1242,1264,1966,2610 | Keep `merchant_currency_stones` |
| LD-L22 | `merchant_recruit`, `merchant_restock_in` :1308,1310 | Remove `T.has` clauses `test_merchant_pools.gd:211` |
| LD-L23 | `merchant_keeper_leave` :1715 | Remove from `test_artifacts_v2.gd:138` list |
| LD-L24 | `pack_choose` :1248 | — |
| LD-L25 | `armory,armory_full,tower_single_name` :1266-1268 | Tool reason string shows raw (accepted) |
| LD-L26 | `structure_owned_stones,cancel` :1327,1337 | — |
| LD-L27 | `set_language_note` :1148, `set_dev_mode_note` :1765 | Remove from writer `locale_vnext.py:727,734` |
| LD-L28 | `body_class_stats,body_roll_stats,body_grafts,inspect_dps_help,inspect_mana_help` :1723-1728 | — |
| LD-L29 | `body_mechanic_short_*`×14 :1796-1809 | No `_short` construction |
| LD-L30 | `details_rune/dot/echo/spread,rune_strike,details_cc*`×9 :1841-1882 | Keep `details_col_*` |
| LD-L31 | `mm_back,mm_run_towers,mm_run_saved,pause_save_load` :1413,2878-2880 | — |
| LD-L32 | `role_attacker,status_jolt,status_jolt_tip,support_missing_link` :2484-2488 | Keep `role_supporter:2485` (used) |
| LD-L33 | `enemy_tip_weak/strong,support_flat/shorten` :2583-2587 | Keep `enemy_support_desc:2585` |
| LD-L34 | `ft_faith,ft_unlocks,ft_per_rank` :3163,3168,3687 | Remove writers `v3_faith_locale.py:59-60`, `faith_tree_text_v3.py:250` |
| LD-L35 | `ft_stat_*`×46 :3117-3162,3765 | Remove generation `v3_faith_locale.py:98` (+STAT). Runtime `ft_stat_` in ui = none (S14 verified) |
| LD-L36 | `ev3_ev_*_line`×30 (e.g. :3256-3385) | `line_key` in data all end `_story` (0 `_line`) |
| LD-L37 | `ev3_out_g3_rune/rare_artifact/stones_15/empty_chest/rift_*`×10 :3245-3254 | Only indexed keys exist in data |
| LD-L38 | `bz3_*`×24 :3388-3412,3699,3713 | **Keep :3403 `castle_repair_name`, :3405 `graft_coupon_name`** |
| LD-L39 | `v3_belt_start/run,double_wave,loading_plain` :3193,3194,3200,3740 | Keep `v3_double_wave_tip` |
| LD-L40 | `sell_refund,start_now` :1142,1151 | — |
| LD-LV01…V12 KEEP | No deletion (UNVERIFIED per key due to dynamic construction): V01 inspect_enemy fallback, V02 inspect_status family, V03 details_body_harvest, V04 class_desc (tool-only, delete only with tool branch), V05 st3_* families, V06 ft_* node names, V07 intro_* archetypes, V08 tut_* steps, V09 story_* moments, V10 ev3_axis_*, V11 court_annex_*, V12 curated_* (test-backed). Cross-join data ids before any per-key deletion. | Listed as one keep-row per ID in source; implementer verifies construction sites cited `legacy_data.md:281-292`, deletes nothing |

Per-row tests (§4C): parity+i18n always; named tests in source table (meta_run_end, merchant_pools, damage UI, enemy_camps, events_v3, bazaar, playtest_1209_ui, vn3_damage_ui) — full text `legacy_data.md:228-292` is the checklist; do not batch-delete a group whose named test edit is skipped.

### 4D — Assets, shaders, factory/UI leftovers (34 items)

Binary trees absent in text copy: every file-count claim is from `inventory/assets_files.txt` (5,214 lines, `legacy_data.md:73-78`); host `ls`/hash gate precedes each group. Tests for any group: `bash tests/run.sh`; `bash tests/python/run.sh`; `bash tests/rendered.sh`; `bash tools/import_check.sh`; `verify_layout.py` (pipeline groups + owning-tool rerun).

| ID | Exact change | Evidence · Risk |
|---|---|---|
| LD-A-G1 | Delete `fonts/{NotoSans-Bold,NotoSans-Medium,NotoSerifDisplay-Bold}.ttf`. **Coordinate with G-13:** factory refs (6) + `test_zz_runtime_assets.gd:25` repoint first (LUI-25). Keep Regular + OFL. | Runtime fonts Nunito/Eczar/Cinzel only |
| LD-A-G2 | Delete (or move to production) `assets/rune_renders_sheet.png`, `assets/ui/rune_wind_renders_sheet.png`. Writer `render_rune_icons.gd:14,196,198` docs only. | Regenerable |
| LD-A-G3 | Delete 6 `*_penpot.png` button faces. Optionally drop meta keys (LUI-06 row removes setter). | Loader never loads texture |
| LD-A-G4 | Delete btn13×10 + coin×3 PNGs (code half = B4-03 `UISkin.button`). `RC_TEX_AUDIT` zero-request proof first (dynamic names UNVERIFIED per-file — LUI-28). | Medium if pre-audit |
| LD-A-G5 | Delete hud8/panel×10 PNGs listed `legacy_data.md:349`. | Keys live, files superseded; fallback unreachable while rune kit exists. Risk Low |
| LD-A-G6 | Delete `slot5_*`×8 except `normal`. | Only normal referenced |
| LD-A-G7 | Delete slot15/passive15/medallion15/gem15/seat15×31; update stale allowlist `ui_texture_static_scan.py:25-30`. | Procedural socket now |
| LD-A-G8 | With B4-05: delete moss13/14/15/16×39 + stone_decor lists + test asserts together (or keep all — never split). | Test-only |
| LD-A-G9 | Delete singleton legacy×8 listed `legacy_data.md:353`. | Quoted greps 0 |
| LD-A-G10 | Delete NINE-only×7 listed; remove NINE entries `skin.gd:10-13`. | — |
| LD-A-G11 | Delete `icon_ab_{wave,push,backflow,heal_suppression}.png`. Coverage = 70-id set in `rune_mechanics_v1.json` (legacy_data). Keep all other `icon_ab/st/tw/ar/pk/pa_harvest`. | None (ids removed) |
| LD-A-G12 | Delete `icon_pa_echo.png`. | Passives removed |
| LD-A-G13 | Delete boss-variant portraits×4 (`enemy_boss_*`); **keep GLBs**. | Template fed only `kind="boss"` (legacy_data) |
| LD-A-G14 | Delete legacy chest UI×15 listed; keep `chest_supply/merchant/sealed` (feeder `structure_decision.gd:632` set). | — |
| LD-A-G15 | Delete stall portraits×5 listed; keep `structure_altar/cave/caravan/tribe/runestone/seraph`. | Live f2d stall64/72 |
| LD-A-G16 | **Migrate** body portraits g2–g5×112 + receipt → `production/` sources; update exporter glob `runtime.py:173` + `card/tower.json:109` src; keep `*_g1.png` in assets. | Risk Medium (factory regen). Tests: f2d regen byte-stability + rendered |
| LD-A-G17 | Delete rune-kit buttons/tabs/speed×62 listed (keep `button__icon-prev__*`); delete `skin_speed_button` (=B4-15); update scan patterns `ui_texture_static_scan.py:29,32,33,36`. | Template caller only icon-prev |
| LD-A-G18 | Delete rune-kit misc orphans×34 listed `legacy_data.md:362`. | Per-file pattern greps in source |
| LD-A-G19 | Exporter: scales `(1,2)→(1,)` (`runtime.py:159-167,177,215,246`), regen manifest, delete `*@2x.png` (~1,097). | Runtime scale `"1"` only (`f2d.gd:106`). Tests: f2d regen + rendered + import |
| LD-A-G20 | Exporter: sizes `((96,""),(72,"72"))→((72,"72"),)` (`runtime.py:176-179,192`), delete 280 (140 overlap G19 — count once). | Runtime 72px only |
| LD-A-G21 | Exporter: remove `84` from `RENDER_SIZES` (`runtime.py:201`), delete `render.stall84`×10. | Grep 0 in ui/scripts/tests/tools |
| LD-A-G22 | Delete gatekeeper unused textures×36 listed `legacy_data.md:366` (exact-string greps in `vfx_styles_v1.json` = 0). Keep all gatekeeper meshes. | Tests: vfx_system + rendered VFX |
| LD-A-G23 | **Migrate** v3 prop `.export.json`×18 sidecars → `production/exports/`; point `opt_v3_models.py:386-401` there. Keep GLBs. | Runtime grep 0; pipeline only. Risk Low |
| LD-A-G24 | **Migrate** receipt JSONs×5 (listed) → `production/` with owning pipelines. | No runtime readers. Risk Low |
| LD-A-G25 | **Migrate (never plain-delete)** chest `_full` GLBs×18 → `production/` render sources; update `render_structure_icons.gd:3,33-51`. ~1.4 MB shipped saving. | Runtime base/lid only. Risk Medium |
| LD-A-G26 | Delete `vfx_packs/preview.png` only (1.18 MB). Keep licences (legal). **No other pack-internal deletions** — `.tscn` contents UNVERIFIED (scene refs possible). | Mixed verdict preserved |
| LD-A-G27 KEEP | No deletion (16 audio candidates for removed abilities). Event-catalog audit required first (loader `audio_director.gd:163-173`). | UNVERIFIED |
| LD-A-G28 KEEP | No deletion (meta-driven GLB parts). Enumerate `bodies_meta/structures_meta/chests_meta parts[].file` on host before any subset. | UNVERIFIED per file |
| LD-A-G29 KEEP | No deletion (7 meadow deco, warm-only via enumeration `terrain_view.gd:985-989`). Placement decision separate. | Enumeration = used |
| LD-A-G30 KEEP | No deletion (remaining f2d 1x ~1,098). Join `manifest.json` × call sites on host first (manifest absent in copy). | UNVERIFIED |
| LD-S02 KEEP | No runtime-ref change. Verify host `vfx_packs/` present + PackFX preload resolves (`vfx_packfx.gd:14`, `vfx_kit.gd:34`). Only if genuinely absent host-wide: remove kit+packfx+registry+`test_vfx_round13.gd:32` together. | High both ways — UNVERIFIED |
| LD-S03 UNVERIFIED | Diff `production/runes/post_fx/runecraft_post.gdshader` vs runtime `shaders/runecraft_post.gdshader` (`game.gd:727`); then owner deletes production copy or documents it as source. No deletion on current evidence. | Divergence unknown |
| LD-S04 UNVERIFIED | Host sibling check: each `.uid`→sibling exists; each of 40 `.import` under `production/vfx/packs/raw/`→source exists; delete proven orphans only. | Text-copy absence ≠ host absence |
| LUI-26 | Remove `Selection("hudv3.slab")` (`exporters/runtime.py:109`) + `components/hudv3/slab.json`; republish. Factory tests may assert existence — run them. | Game grep: no ui/scripts match |

**Batch 4 expected saving:** code ~400–500 lines (B4-03/05/06/07/14/15/18 shape engine larger — LC-07A deletes ~150 lines of tower dispatch, UNVERIFIED exact until diff); data keys §4B; locale ~580 lines (290×2); assets ~1,546 files counted unique (262 non-f2d + G19 1,097 + G20-extra 140 + G21 10 + G22 36 + preview 1; G16/G23/G24/G25 are moves, disk saving only from shipped tree). Byte saving UNVERIFIED (binaries stripped). **Batch 4 tests after (final):** `bash tests/run.sh`; `bash tests/python/run.sh`; sandbox smoke (B4-18); `bash tools/import_check.sh`; `python3 tools/verify_layout.py`; `python3 tools/code_map.py`; `bash tests/rendered.sh` host gate.

---

## Batch 5 — Simplification & `game.gd` extraction (20 items)

Order constraints (`plan_b5.md:55-59`): LC-06 before LC-10; B5-N1 before LC-11; LC-19-extended before LC-18; LC-22 before LC-21. One session per row; delegates on `game.*` preserved; CODEMAP regen per extraction. Save shapes identical unless stated.

| Order ID | Exact change | Risk · Tests after row |
|---|---|---|
| 0 LC-13 VERIFY | No code change — already done: `uses_v3_transition` def `ui/meta_menu.gd:1393`, call :1404 (S7 verified); save-flag driven, statics only fallback. | Tests: `--only review_fixes` |
| 1 LC-05 | Add `RunV3.ledger_mult_in(entries,axis)` in `run_v3.gd` after `active()` (verbatim `plan_b5.md:77-88`); `events.gd:333-344` body→delegate (keep `ledger/ledger_delta/ledger_take`); `bazaar_v3.gd:536-547`→delegate via `_ledger()` (keep :525-533). | Low. Tests: `--only events_v3,bazaar_v3`; layout |
| 2 LC-06 | In `game.gd` fallback only (`wave_schedule` :1914-1952 today — re-grep): delete packs/gaps recompute (:1931-1948), replace tail with `wave_gaps(n,kinds.size())` + boss `cap` append (verbatim `plan_b5.md:122-127`). Keep flags (`test_phase2_spawn/traits` set false — fallback live). | Low, output value-identical. Tests: `--only phase2_spawn,phase2_traits,waves,army_waves,campaign`; layout |
| 3 B5-N1 | Add `RunV3.ensure_state(run,with_defaults)` (`plan_b5.md:152-162`); `game.v3_state()`→`ensure_state(…,true)`; events happy path→helper (keep null guard+fallback); bazaar `_ledger()` happy path→helper (keep early returns). | Low. Tests: `--only events_v3,bazaar_v3,v3_stats,save`; layout |
| 4 LC-20 | Add `Economy.raw_rune_grade_cost(rid,grade)` after `rune_grade_cost` (verbatim `plan_b5.md:196-204`, merged `_shop()`+`combine_fees`); `merchant_pools.gd:105-115` body→delegate, fix comment. Do NOT route via discounted `rune_cost`. Python proxies untouched (§20 rejected list). | Medium (roads repricing intended; saved blob prices not rewritten, `price_for` recomputes). Tests: `--only merchant_pools,artifacts_transactions,merchant_categories,vn3_merchant_offers,loop_v2`; python; layout |
| 5 LC-08 | `game.gd:2382-2383` `build_range` → `return body_range({"tower":str(Bodies.data().legacy_class_map.get(chosen_class,"hunter")),"grade":1},c)`. Keep `chosen_class/try_build/can_place` + save key. Do NOT delete `Towers.roll_stats` (other callers; B4-18 note). | Medium-Low (bot reach changes to true body range). Tests: `--only towers,tower_bodies`; sandbox smoke; layout |
| 6 LC-22 | `merchant_skin.gd:45-56` → spec-sourced `body_range_tiles` (verbatim `plan_b5.md:277-284`, cache+`DataOverride`); add `I18n.fmt/fmt_fixed` next to `_fmt_param` (verbatim :292-300); delegate `_fmt_param`, `MerchantSkin.number/exact_number`, `RU.fmt_dec`. All signatures kept. | Low (tooltip 3.5→4.0 intended; formatters byte-identical incl. `-0` guard). Tests: `--only d3_tooltips,descriptions_current,locale,v8,i18n`; layout |
| 7 LC-19-ext | Delete creation keys: `merchants_v3.json:17,23,142-151` (LC-19) **plus LD-D02** `catalogue,line_stock,merchant.*` except `types` and **LD-D03 preview** (exclude `fallback_stall×7`+`rune_price_decay_keep` from later merge — S16 verified; `economy.gd:34,95` reads spec shop, not v4). Keep deliver/migrate code (`bazaar_v3.gd:1222,1291-1295`, `LEGACY_TYPES:15`, UI skips). If `types` ever dropped, migrate `test_faith_tree.py:190-196` first (not in this item). | Low. Tests: `--only bazaar_v3,events_v3,test_run_v3_flow,pack_bands`; `test_faith_tree.py`; layout |
| 8 LC-18-ext | Merge v4→v3 key-by-key (collision audit `plan_b5.md:344-350`: shared keys identical values; merged file excludes LD-D03 dead keys per row 7); delete `merchants_v4.json`; `bazaar_v3.gd`: delete `V4_PATH:5`,`_v4:18`, `config():614-617`→`return cfg()` (no `reset_cfg` — deleted B4-04, C-08); `balance_calc/model.py:29` MERCH4→v3; docs `MERCHANTS_V4.md:24,136` path update (DECISIONS:3102 leave). Keep V1/V2 merchants + `_migrate_v3`. | Medium. Tests: `--only bazaar_v3,pack_bands,faith_tree_v3`; `test_faith_tree.py`,`test_balance_calc.py`; python; layout |
| 9 LC-21 | `artifact_effects.gd`: delete `DATA_PATH:3`+`_data:4`, `data()`→`Artifacts.data()` delegate (note DataOverride/v3-merge delta). `i18n.gd`: add JSON-only `_artifact_cache()` (verbatim `plan_b5.md:403-424`); replace :52-61 loads, keep fill loop. Order: i18n ← artifacts ← artifact_effects. | Medium. Tests: `--only artifact_texts,i18n,artifacts,v3_artifacts,locale`; python; layout |
| 10 LC-25 | New leaf `scripts/family_registry.gd` (verbatim consts `combat.gd:21-25` + registries, preloads nothing); combat delegates + reads :102,457,459,691,813; propagators delegates + read :125 (single-writer — "forward to CombatPropagators" variant rejected); `rune_lib.gd:16`→Families preload, :118 check. Python untouched. Regen CODEMAP (new file only). | Medium (split-registry failure mode). Tests: `--only extensibility,crafting_v4,rune_vnext,wind_rune,review_fixes`; python parity; code_map diff; layout |
| 11 LC-14 | Create `tests/fixtures/terrain_legacy_rebuild.gd` subclass + verbatim `_rebuild_legacy` + wrapper (`plan_b5.md:497-502`); delete flag/guards/dispatch/body in `terrain_view.gd` (:17-18,167-168,202,659-660,672-793; keep `_prop_material:799`); test preloads fixture, deletes toggles, keeps `_compare` asserts byte-identical. Probe consequence: delete `--legacy-terrain` (`terrain_reveal_probe.gd:9,18`, header :2) + `terrain_rebuild_check.sh:15-20`→single fast run. Snapshot side-effect UNVERIFIED — fixture `setup` override fallback noted. | Medium. Tests: `--only terrain_rebuild,terrain_gpu`; `terrain_rebuild_check.sh`; layout; code_map |
| 12 LC-11 | New `run_v3_state.gd` (`_init(g)`), instantiate beside events (`game.gd:442-446`); move functions verbatim ranges `plan_b5.md:538-543` with `game.` prefixes (`v3_state` via N1 helper); delegates for all names. **Keep on game:** `v3_double` var (:1509, test-read), `_next_map/complete_map`, `_v3_loading`, `_range_edge:1515-1518` (display, correction). Never bump `gen`. | Medium. Tests: `--only v3_stats,v3_seals,run_v3_flow,run_v3_live,bazaar_v3,events_v3,v3_terrain,review_fixes`; code_map; layout |
| 13 LC-12 | `DevSession.setup_dev_map/dev_tick(game)` statics (verbatim transforms `plan_b5.md:583-590`); delete `game.gd:3635-3664`, repoint :462,:956; keep enter/exit wrappers. `AudioDirector._world_period`+`update_world(game,real_dt)`; delete `game.gd:3681,3683-3726`, :951→`audio.update_world`. | Low. Tests: `--only dev_mode,audio_director,telemetry`; layout |
| 14 LC-09 | New `build_controller.gd`; move functions/vars per `plan_b5.md:607-613` (**vars stay on game**: `hovered_tower,drop_tower,ghost,range_ov,_ghost_ok` — external writers in `world_input/lookdev/capture`; `_cover_cells` write-only DELETE). `setup()` replaces `_build_world:647-656`, keep `:657` snapshot (no manual append). Delegates listed :642-646. Keep `can_place/try_build/place_tower/selection/world_click/_unhandled_input` on game. | Medium (input priority untouched). Tests: `--only api,qol,tutorial_v1,ownership`; code_map; layout; rendered probe UNVERIFIED host |
| 15 LC-10 | New `wave_runtime.gd`; move planning+spawn ranges `plan_b5.md:667-676` verbatim `game.` prefixes, internal `self.` calls. **Keep on game:** `_waves:1136-1198` dispatcher, all spawn-state vars/arrays (tests assign `game.to_spawn=[]` etc. — module reads fresh, same array refs), `start_wave,_sim_step,pace,enemy_map_index,remaining`. Delegates incl. `_spawn` test API. After LC-06. | Medium (spawn order/array identity). Tests: `--only waves,army_waves,enemy_flow,phase2_spawn,economy_v2,spawn_mix,campaign,enemy_camps,roads_v1,save`; code_map; layout |
| 16 B5-N2 | New `tower_policies.gd`; move 8 functions :2550-2648 verbatim; `threat_focus` stays on game (`balance_sims.gd:175` reset verified in plan_b5); delegates ×8. `targeting.gd` preload list UNVERIFIED — read header before landing. | Low-Medium. Tests: `--only meta_targeting,meta_poison,loop_v2,spec_v3_effects`; code_map; layout |
| 17 B5-N3 | New `settings_apply.gd`; move `_load_settings/apply_setting/_apply_settings` (:2996-3039) verbatim via `game.*`; create module first `_ready` line before :269; keep `apply_setting` delegate + `_apply_settings` delegate unless tools grep proves none; dict identity preserved. | Low-Medium (creation order). Tests: `--only dev_mode,ui_motion,run_log,audio_director,visual_v1`; code_map; layout |
| 18 B5-N4 | New `enemy_lifecycle.gd`; move `_cleanup_dead:1073-1095`,`_leak:1098-1131` verbatim `game.`; delegates kept (tests call directly). After LC-10. Preserve loss sequence :1127-1131 + sandbox short-circuit :1104-1105 exactly. | Medium. Tests: `--only director_v1,field_events,enemy_lanes,telemetry,roads_v1,enemy_flow,boss_rows`; code_map; layout |
| 19 FL-L20 | Comment-only at `game.gd:396` (precedence note verbatim `legacy_flags.md:329`). No behaviour change; do NOT reorder :392-403. | Tests: `--only meta_unlocks,vn3_unlocks,meta_account,meta_run_end,review_fixes` (unchanged expectations) |

Rejected in Batch 5 scope (do not schedule): Python `rune_quote` proxies, notification/pause-speed/selection/craft-facade/`_sim_step` sort extractions (`plan_b5.md:856-874` — no protecting test / high risk).

**Batch 5 expected saving:** 0 disk; `merchants_v4.json` (111 lines) removed; LC-06 ~15 lines; extractions net ≈0 + delegates (UNVERIFIED exact). **Tests after (final):** per-row suites above, then `bash tests/run.sh`, `bash tests/python/run.sh`, sandbox smoke, `import_check.sh`, `verify_layout.py`, `code_map.py`.

---

## Batch 6 — Gated / human-decision items (18 items, G-01…G-18)

No code in this batch until the named decision is recorded. Each item states exact change **when** gate opens. HD register §10 mirrors these.

| ID | Gate + exact change when opened | Risk · Tests when opened |
|---|---|---|
| G-01 B4-19/LC-07B (HD-01) | Claude chooses **P (port, recommended if nodes stay)**: UT06/UT10 into body path (`bodies.gd:360-372` reuse `tower.gd:770-777` math), rewrite `test_delivery_scheduler/meta_targeting` via `Bodies.step`, delete `_fire:746-766,_flight_s,_in_range_at_impact,_bolt:781-800` + neutral block, migrate sandbox/balance defaults to Hunter G1 (record new baselines; `rune_power` data). **R (retire)**: remove nodes from `spec_v3/meta_registry/meta_rules`, locales, `test_trees_v3.py:57`, same deletions — ONLY after validator check for frozen builds (UNVERIFIED). Optional same-gate: `vfx.gd:618-620`, `vfx_monitor.gd:638-639`, `balance_dump.gd:49` readers. | Medium-High. Tests: delivery/meta_targeting/vn3_bodies/trees_v3; python; sandbox; layout; code_map |
| G-02 B4-20/LUI-10 (HD-02) | Gate: approved `craft.ritual` files non-empty (`audio_events_v1.json:577`) or recorded silence-by-design; resolve candidates-default vs DECISIONS:2624 conflict (UNVERIFIED). Then: add `reward.land` row; `reward_fly.gd:766`→`AudioDirector.emit_at`; `craft_ritual.gd:52` drop fallback + :4 preload; delete `ritual_audio_v8.gd`; test :101-106→director asserts. | Medium (host listening check UNVERIFIED headless). Tests: audio_director/v8; python; layout; code_map; rendered host |
| G-03 B4-22/LUI-17 (HD-03) | If Claude retires responsive direction: delete `containers/{responsive_root,auto_fit_grid}.gd` + 2 tests; remove DESIGN_SYSTEM:73 sentence; code_map diff expect none (subdir unmapped :22 — verify). Else wontfix, files stay. | Low-Medium. Tests: layout; code_map; `--only f2d_responsive_root` returns no tests — record, don't claim pass |
| G-04 B5 LC-24 (HD-04) | After Claude component-equivalence approval: `HW` preload + 3 buttons + `rich_status()` verbatim (`plan_b5.md:821-848`), rects/font overrides preserved. | Low code / gated design. Tests: v8/crafting_v4/craft/qol/hud_al; rendered + Claude visual UNVERIFIED |
| G-05 LD-06 (HD-05) | Migrate `MERCHANTS_V2.md`→archive+stub (text `legacy_docs.md:132`) after pointer grep. | Medium if ignored. Tests: grep pointers; layout |
| G-06 LD-22 (HD-06) | Optional after B2-07: rewrite `PROJECT_OVERVIEW.md` ≤40-line stub, old text→`docs/reports/2026-11-01/`. | Tests: glob stub paths; full acceptance |
| G-07 LUI-05 (+LUI-12) (HD-07) | Add `V3.body_margins()`; replace 9 `body_like(UISkin.box/V8.box)` sites listed `legacy_ui.md:149-165` with effective margins (copy `skin.gd:118` adjustment); screenshot diff. Then `pack_stage.gd:111`→helper, delete `merchant_skin.panel_box()` (tools grep for `.section(` first — UNVERIFIED there). | Low-Med (margin drift). Tests: v8; run_ui geometry; UI suite |
| G-08 LUI-11 (HD-08) | Per-function RU migration: `lintel`→`V3.lintel`, `icon_button`→`V3.key`, `number_box`→factory well; each Claude-gated with captures. Facade `rune_ui.gd` stays. | Design-gated. Tests: UI suite per function |
| G-09 LUI-14 (HD-09) | Publish factory meter variants inspector/report sizes (1:1), swap 5 `Bar.new` sites preserving colors `bar.gd:7-19`, delete `bar.gd`; SegmentedBar per-site later. | Medium. Tests: UI suite all sizes |
| G-10 LUI-15 (HD-10) | Repoint `session_modes.gd:97-108` + `run_ui.gd:264` to inspector state; delete hidden container `hud_craft_page.gd:39-58`, APIs :280-345, hud members (verify lines), `rune_tree.gd`. Keep `RV.build/describe`. | Medium (dev shots). Tests: run_ui craft section; dev captures |
| G-11 LUI-18 (HD-11) | Sequence: flip `run_all.gd:58 fresh_run_v3` + fix ST3 tests (harness lines UNVERIFIED except trees_v3:251) → repoint `ui_baseline/capture:251-259` → simplify `meta_menu:198` + static branches → delete `meta_trees_view.gd`. Verify `tree_engine/build_mods` frozen-spec readers first (UNVERIFIED). | Medium-High now. Tests: faith_view/trees_v3/skill-tree; UI suite |
| G-12 LUI-23 (HD-12) | Teach `v3_transition.open_root` headerless mode; switch `meta_menu:1412-1413` + `game.gd:506-510`; keep `finish()` contract; delete `loading_screen.gd`. | Medium now (old-save Continue). Tests: UI/world rendered; `RC_FORCE_LOADING=1` manual |
| G-13 LUI-25/LD-A-G1 (HD-13) | Repoint 6 factory refs + `test_zz_runtime_assets:25` to Nunito/Eczar (other `tools/` dirs UNVERIFIED — search host), then delete Noto TTFs (keep OFLs conservatively). | Low runtime. Tests: zz_runtime; factory python |
| G-14 FL stamps (HD-14) | Optional `will_run_v3` guard: `game.gd:334-341`→suppression block (`legacy_flags.md:142-152`, crit/supporters unconditional); L18 compact guard (`:305` condition). Readers/keys unchanged. Future v3 save bytes change — approval required. | Low future / HIGH if readers deleted. Tests: layout_v2/v3/world_v4/world_spread/compact (52×52), full run |
| G-15 FL-L14 (HD-15) | `game.gd:410` merchants stamp `and not …run_v3` (exact `legacy_flags.md:229`); `test_review_fixes:206` assertion flip. Old v3 blobs keep `v2=true` harmless via restore. | Low. Tests: vn3_merchants_v2/merchants/review_fixes |
| G-16 FL-L12 (HD-16) | Aliases only: delete `template_aliases` (`map_v3.json:27-31`, S18), resolver remap `strip_gen.gd:413-416`, test replacement (`legacy_flags.md:194-198`), PLUS save_system normalization block (:199-205) in same commit. Player-disk alias UNVERIFIED. | Low with migration / Medium without. Tests: strip_gen/validate_strip; full run |
| G-17 B1 follow-ups (HD-17) | After B3-23/24 green + Batch 0 gates: delete `work/{tower_forge,structure_forge}` (unreferenced), `world_forge`/`f2d_directions` after vendoring + TODO closes, `struct_review` only if `W` moved in both tools together. Re-run R/N gates per copy. | High if early. Tests: layout; python; desc_audit/import smokes |
| G-18 LUI-01/04/28 (HD-18*) | Continuous per-family texture migration: `RC_TEX_AUDIT` both flag modes → publish replacements → archive unrequested with receipts (2026-11-22 precedent). Includes PD-A-G4 pre-audit, `tab12_`/speed PNGs from B4 rows, existence-gate families (`hud_status:547` etc.). No bulk delete. (*HD numbering in §10 aligns G-18 with texture process; converter HD is HD-18 in §10 register ordering — see §10 note.) | High if bulk. Tests: zz_runtime; headless+rendered both modes |

**Batch 6 expected saving:** 0 until gates open; then G-01 ~120 lines, G-03 2 files+tests, G-10 1 file+container, G-11 1 file, G-12 1 file, G-17 ~1.2 GB copies (UNVERIFIED). **Tests after:** per-item above only; never claim gate-open tests as Batch 6 completion.

---

## Batch 7 — Save-migration programme (LS-01…LS-70; generators KEPT)

Binding outcome (`legacy_saves.md:123-124`): **Option A — keep all layout/roads branches permanently.** No snapshot project (Option B) is scheduled; it would need oracles that do not exist today. Sequence is mandatory: **Step 1 (LS-02) ships alone first**, one release cycle, then stamps, then deletions one commit each. Until Step 1 ships, every "migrate" row below is a *future* deletion — implementer must not delete the branch.

**Step 1 — LS-02 converter (alone, HD-18):** on any successful load (boot `_ready`/`restore(d)` AND `load_game`) with `version < 14`: existing backup (`.pre_vXX`, `save_system.gd:334-363`) → in-memory restore → `publish()` rewritten v14 to same path, only after preflight (fault ordering `save_system.gd:374`). Failed rewrite leaves original bytes+backup untouched. This fixes the boot-Continue no-backup/no-rewrite gap (`game.gd:423-424`, `meta_menu.gd:503-517,564` via legacy_saves §Existence). Tests: `test_save_transaction.gd:52-71`, `test_roads_legacy_saves.gd:66-69`.

**Step 2 — stamps (values = what loader synthesizes today):** LS-04 world classic, LS-05 serials, LS-07 merchants blob+escrow reservation, LS-08 armory move (append overflow), LS-09 run from blob's own wallet (not previous game!), LS-10 structure_run+content drop, LS-11 artifacts blob (keep cross-check), LS-14/15/16 defaults+tower_buys/unlocked, LS-21 slot renames persisted, LS-24 roads_rev (generator-proven anchors first), LS-26 camp states from interim snapshot, LS-30 account v2 (already rewrites), LS-36/37/38 unlocks snapshot **all-open stamp recommended** (from_account narrows mid-run economy), LS-39 spec_build `tree_version:3` (decide effects-vs-mods canonical half), LS-41 persist **same** `legacy-<seed>` string (new random id = double HRP claims), LS-44/45 merchant stamps (45 self-stamps on resave), LS-47 passive settle once, LS-48 body items→`{tower,grade,paid}`, LS-50 bazaar v2 (run `_migrate_v3` before first v2 save), LS-51 merchant names→v4, LS-57 boss keys, LS-58 `first_placed`, LS-62/63/64 offer price/rank/paid fallbacks.

**Step 3 — deletions (one commit each, after Step 1 release):** LS-01 floor raise, LS-03 reports/gates, LS-17/18 tower legacy+`blood_oath`, LS-19 stop writing `passives:[]` (read kept until floor), LS-23 `migration_report`, LS-24 inference+`roads_legacy` merge, LS-26 interim placement, LS-38 `not v3` branches, LS-39 registry fallback, LS-45 `migrate_singles`, LS-47/48 passive surface, LS-50 `_migrate_v3`, LS-54 `v3_remove_line` after UI callers (stub has live callers — not dead), LS-67 pre-v8 index.

**Keep forever / no retirement:** LS-06 pickless bundle semantics (delete only `allow_pick` flag), LS-13 director camps shape, LS-20 unbuildable-cell relocation (safety net for every generator change), LS-22 `ints()` normalization, LS-25 rev1–3 generators, LS-27 layout_v5 loop, LS-28 Option A, LS-29 compact (unless Option B), LS-31 pruning (oath table simplify to `"S00"` constant allowed), LS-32 crash recovery, LS-34 slot-1 shim, LS-35 script bypass, LS-40 `all_open` persisted (document or strip = decision, not migration), LS-42 faith migration (self-stamping), LS-43 V1 merchants (converting stock destroys offers — keep), LS-49 merchant cell, LS-52 pack legacy roll (UNVERIFIED pack shapes — do not delete), LS-53 consumable tombstone, LS-55/56 campaign validation/fallback, LS-59/60/61 artifact branches (LS-60 UNVERIFIED data audit), LS-65 account ≤2 (tighten only with v3 format), LS-66 umbrella keep, LS-68 classic mode itself, LS-69 structures classic (UNVERIFIED beyond grep — keep).

Per-item exact rows (condensed from `legacy_saves.md:47-116`; verdict = first word there; tests column = that table's test):

| IDs | Verdict · Exact retirement change (after Steps 1–2 unless "keep") | Tests (source) |
|---|---|---|
| LS-01 | migrate: raise floor reject `<14` "too old" after converter release | save/save_codec/save_transaction |
| LS-03 | migrate: delete `<13`/`<11` gates + notify calls post-rewrite | save_codec:26-27 |
| LS-04,05,07,08,09,10,11 | migrate: stamp per Step 2, delete version gates | v1_save_check UNVERIFIED body; save:87-89,181-224; campaign:68-72,105; roads_legacy:86-90; artifacts:192 grep |
| LS-12 | migrate: delete `migrate_bodies_v12/legacy_body/passive_refund` after converter (run exactly once/file) | save:182-185,239-272; towers:174-225 grep |
| LS-14,15,16 | migrate stamp / keep clamps (`maxi(0,…)`) | save_codec:14; save:87-89,169-186 |
| LS-17,18,19,23 | migrate→delete per Step 3 (`blood_oath` strip in converter; `passives:[]` stop-write w/ downgrade note) | towers:189,225 grep; save_codec:26-27; tools callers UNVERIFIED |
| LS-21 | migrate: persist renames, delete data entries+callers; keep parse-time migration or accept old recipe strings breaking (explicit choice) | water_save_migration:21-32 (real v5) |
| LS-24,25,26,27,28 | 24 migrate (stamp after anchor proof); 25 keep rev1–3; 26 migrate (snapshot interim camps first); 27 keep; 28 **keep Option A** (B rejected: missing oracles) | roads_legacy hashes :9-14,80; validate_worlds UNVERIFIED |
| LS-29 | keep (retire only with Option B) | compact test UNVERIFIED |
| LS-30,65 | migrate: keep until min-version policy; tightening before converter locks v1 accounts | meta_account:28-36,96-98 |
| LS-31,32,34,35 | keep (31: oath table→constant `"S00"` simplification allowed, behaviour same) | meta_account:65-125; profile_slots |
| LS-36,37,38,39,40,41,42 | 36–39,41 migrate stamp (41 same-id trap); 40 keep+decide strip; 42 keep self-stamping | vn3_unlocks:53-69; meta_account:229-239; 37/38/39/42 tests UNVERIFIED in source |
| LS-43,44,45,46,47,48,49 | 43 keep V1; 44/45/46/47/48 migrate per Step 2/3; 49 keep | vn3_merchants_v2; merchant_pools:106,161-182; save:258-272 |
| LS-50,51,52,53,54 | 50/51 migrate; 52 keep UNVERIFIED shapes; 53 keep tombstone; 54 migrate UI callers then delete stub | bazaar_v3:350-359; 51/52/53/54 behaviour UNVERIFIED in source |
| LS-55,56,57,58,59,60,61 | 55/56 keep; 57/58 migrate; 59 keep; 60 keep UNVERIFIED; 61 keep | campaign:48-53,105; 57-61 tests UNVERIFIED |
| LS-62,63,64 | migrate with LS-48/45 (price/rank/paid fallbacks) | merchant_pools:106,175-176 |
| LS-66,67,68,69,70 | 66 keep umbrella; 67 migrate w/ LS-09; 68 keep classic (product decision to retire itself UNVERIFIED desired); 69 keep UNVERIFIED; 70 docs header v12–14 + spec-version rename note | campaign:105; classic test UNVERIFIED |

Counts (`legacy_saves.md:29`): 26 keep, 43 migrate-then-delete, 1 delete-now (LS-33, done Batch 4). Existence warning: old files survive only via manual slot-1 / frozen autosaves / unlaunched installs (legacy_saves §Existence:31-39); `.pre_vXX` backups persist but are not Continue-offered. No real `user://` files in repo — player-disk existence UNVERIFIED for every version.

**Batch 7 expected saving:** negative until Step 3 (converter adds code); later deletions UNVERIFIED. **Tests after Step 1:** fault-injection transaction + roads legacy + save/codec suites; after each Step 3 commit: its row tests + full `bash tests/run.sh`.

---

## 9. Final verification gates (after each batch; full set at plan end)

From game root, in order (`game/AGENTS.md:80-87`): per-item targeted tests above, then `bash tests/run.sh`, `bash tests/python/run.sh`, `bash tools/sandbox.sh docs/sandbox/user_combo.json tests/artifacts/sandbox-smoke.json` (real JSON result required), `bash tools/import_check.sh`, `python3 tools/verify_layout.py`, `python3 tools/code_map.py`. `bash tests/rendered.sh` GPU host gate (77 = NOT TESTED). Report exact last `N/M checks passed` (`game/CLAUDE.md:24-25`). Before any folder swap: stop writers, `bash _build/sync_latest.sh`, repeat, follow `_build/REPORT.md` (`game/AGENTS.md:94-95`).

## 10. Human-decision register (Claude/user)

| HD | Decision | Blocks |
|---|---|---|
| HD-01 | UT06/UT10 port (P) vs retire (R) + frozen-build validator check | G-01 |
| HD-02 | Ritual audio: approve files / silence-by-design; candidates-default vs DECISIONS:2624 | G-02 |
| HD-03 | Retire responsive containers or keep as future infra | G-03 |
| HD-04 | craft_table→hud_widgets component equivalence | G-04 |
| HD-05 | MERCHANTS_V2 archive+stub vs banner-keep | G-05 |
| HD-06 | PROJECT_OVERVIEW stub rewrite vs banner-only | G-06 |
| HD-07…HD-12 | UI migrations margins / RU / bar / rune_tree / meta_trees / loading (design + captures) | G-07…G-12 |
| HD-13 | Noto repoint+delete (factory churn) | G-13 |
| HD-14 | Layout/spread/compact stamp suppression on run_v3 (future save bytes) | G-14 |
| HD-15 | merchants.v2 stamp suppression + test flip | G-15 |
| HD-16 | Template alias deletion with save normalization | G-16 |
| HD-17 | Post-vendoring work-copy deletions; B1-25 gitignore; B3-11 archive dest.; B3-21 systemd archive | G-17, B1-25, B3-11, B3-21 |
| HD-18 | LS-02 converter release (ship alone, one cycle) and only then floor/Default decisions LS-40 strip, LS-21 parse-time keep | Batch 7 Steps 1–3 |

## 11. Source-ID → v2-ID map (nothing dropped)

v1 L-W1…W9/L-D1…D10/L-B1…B3/L-P1…P3 → Batch 1 B1-01…B1-34 (mapping `plan_b1.md:3-39`). T-01…T-28 → Batch 3 B3-05,B3-29(21),B3-03(03),B3-09(04),B3-04(05),B3-16(06),B3-15(07),B3-12(08),B3-13(09),B3-11(10),B3-17(11),B3-01(12),B3-18(13),B3-19+B2-11(14),B3-21(15),B3-23(16),B3-25(17),B3-10(18),B3-26(19),B3-27(20),B3-30(22),T-23 folded B3-23,B3-28(24),B3-31(25),B3-07(26),B3-14(27),B3-32(28). LC-01…LC-26 → B4-01(01),B4-02(02),B4-07(03),B4-03(04),Batch5-row1(05),Batch5-row2(06),B4-18/19(07),B5-5(08),B5-14(09),B5-15(10),B5-12(11),B5-13(12),B5-0(13),B5-11(14),B4-06(15),B4-05(16),G-02(17),B5-8(18),B5-7(19),B5-4(20),B5-9(21),B5-6(22),B4-08(23),G-04(24),B5-10(25),B4-21(26). plan_b5 orders → Batch 5 rows 0–18 + G-04(19). B4-01…B4-22 → Batch 4A (01–18,21), Batch 6 (19,20,22). LD-D01…D17 → B4-01, B5 rows 7–8 (D02/D03), §4B (D04–D17). LD-L01…L40/LV01…V12 → §4C. LD-A-G1…G30/LD-S01…S04 → B4-02 (S01), §4D. LD-01…LD-46 → Batch 2 additions + B2 overlaps (08→B2-10, 22→B2-07/G-06, 29→B2-06, 30→B2-08, 34→B2-03, 46→B1-20), LD-06→G-05, LD-37→B3-15, LD-38→§4A. L01…L20 (flags) → keeps in guards/Batch 7 (L05–L08,L10,L11,L13,L15,L19), G-14 (L01–03,L09,L18), G-15 (L14), FL-16 (L16), FL-17 (L17), B5 row 19 (L20), G-16 (L12), doc fixes LD-39 (L04 ×1.15, L10 :3016). LS-01…LS-70 → Batch 7 (+LS-33 Batch 4A). LUI-01…LUI-30 → B4-03 (02,03), §4A (06-meta,21,24,38), B4-05 (16), G-02 (10), G-03 (17), G-07 (05,12), G-08 (11), G-09 (14), G-10 (15), G-11 (18), G-12 (23), G-13 (25), §4D (26), G-18 (01,04,28); keeps: LUI-07/08/09 (B4-21), LUI-13/19/20/22/29/30 (no-change guards §4A/§Batch2 notes — implementer must not delete).

## 12. UNVERIFIED register (consolidated — do not treat as proven)

Host-only trees (`work/`, `_build/`, `assets/`, `fonts/`, `vfx_packs/`, `docs/research/`, `production/exports|vox|archive`, `.claude/` skills, `.gitignore` coverage) until Batch 0; every post-change test outcome; GPU/rendered/audio audibility; `docs/research/*` internal lines (B2-02/B2-11 gates search content); B3-23/24 transitive import closures + `model_loop` template roots; B3-10 extra_*.json diff case; B3-30 Goxel dist/src + vox fixture; LD-D17 exporter PCK semantics (evidence `:8 all_resources` vs `:9` include — listing decides); LD-A per-PNG usage beyond G19–G22 proofs + pack `.tscn` internals (G26) + meta parts (G28) + f2d manifest join (G30); LD-S03 copy divergence; LD-S04 sibling orphans; legacy_flags `--script` cmdline presence in all embeddings, player-disk template/gen values, menu-backdrop gen1 intent, v3_ui_shot unlock intent, FL-17 leak effect; legacy_saves player-file existence, LS-52 pack shapes, LS-60 param names, LS-69 context, `test_layout_v2/crafting_v3_legacy` bodies, tools callers of `migration_report`; legacy_ui tools-side `.section(` callers, Noto refs outside factory, tree_engine retirement, audio registry steps; B5 LC-09 `world_click` closing line (re-grep), LC-14 draw-cache snapshot side-effect, B5-N2 `targeting.gd` preload list; LD-02 boss camp list detail, LD-15 `roads_axis` data lines, LD-31 matrix regen + Wind values, LD-44/45 exact triage counts (≥100, truncated).

REPORT COMPLETE
