# Batch 7 (LS-01…LS-70) — Save-Migration Feasibility Study

## Özet Tablo / Summary Table

| # | Konu / Topic | Sonuç / Verdict | Kanıt / Evidence (opened lines only) |
|---|---|---|---|
| 1 | Hangi eski formatlar diskte olabilir? / Which old formats can still be on disk? | Run-save **v1–v13** (manual slot 1 indefinitely; autosaves only if frozen/`keep=0`); account **v1** (slot 1, unlaunched install only); bazaar blob **v1** inside a run-v3 save; unlocks snapshots absent / pre-F4 / pre-ST3; `spec_build` tree <3; absent `run_id`. Current writer emits only v14. | `game/scripts/save_codec.gd:52,57-63`; `game/scripts/save_system.gd:26,50`; `game/scripts/meta/account.gd:18,165-172,289-293`; `game/scripts/bazaar_v3.gd:1181-1182,1198-1199`; `game/ui/meta_menu.gd:503-517,564` |
| 2 | Tek seferlik dönüştürücü / One-time converter | **Rewrite-on-successful-restore inside `SaveSystem`** (not a standalone tool, not Python): backup → existing in-memory migration → commit → `publish()` v14/v15 to same path. Boot-Continue path plumbing is the only new plumbing. | `game/scripts/save_system.gd:287-311,334-363,372-381`; `game/scripts/game.gd:423-424,3068-3092` |
| 3 | Sonra silinebilecekler / Deletable after conversion | Version gates, tower legacy validation, passive surface, `migrate_singles`, bazaar `_migrate_v3`, unlocks `not v3`, spec registry fallback — **one commit each, only after a converter release has soaked**. | §3, Appendix A |
| 4 | Kalacaklar / Must stay forever | **All map generators** (`layout_v2`–`v5`, `roads_rev` 1–3 + inference until stamped, `director_interim_layout`, classic 22×14, `v3_map.gen` 1/2, compact, crit/supporters flags), pickless-graft **semantics**, slot-1 root shim, `ints()` normalization, unbuildable-cell relocation. | `game/CLAUDE.md:53-55`; `game/scripts/game.gd:334-362,1439`; `game/scripts/world/world_gen.gd:38-50`; `reports/legacy_saves.md:123-124` |
| 5 | Plana düzeltme / Correction to prior audit | **LS-26 cannot retire interim camps by stamping states**: interim = 7 camps, current director map 1 = 8; dropping the flag breaks the states-vs-generated size check. Verdict changes migrate → **keep**. Current writer also always emits `class/rarity/rolls/passives:[]`, so LS-19 is wider than stated. `Packs.removed_value` is live (structure `stones_quote`), not deletable with passives. | `game/tests/test_roads_legacy_saves.gd:105`; `game/data/camps_v2.json:318-322`; `game/scripts/save_system.gd:170-175,41-44`; `game/scripts/structures.gd:735-738` |
| 6 | Testler / Tests | Real fixtures exist only for v5, v9, v13, v14 (+ synthetic v4/v6/v7/v12 and a v1–13 synthetic matrix probe). Missing: real v1/v2 classic bytes, real v6 escrow, account-v1 file, bazaar-v1 full blob, gen1/gen2 strip saves. | `game/tests/manual/save_fixture_probe.gd:65-108,144-145`; `game/tests/fixtures/water_pre_migration_v5.json:239`; `game/tests/fixtures/curse_save_v9.json:2` |
| 7 | Çaba / Effort | Step 0 backup-on-boot 2–4 d; Step 1 converter 8–15 d; Step 2 stamp verification 3–6 d; Step 3 deletions+test rewrites 10–20 d. Total ≈25–45 person-days + one release soak. **Estimates UNVERIFIED** (no velocity data opened). | §5 |
| 8 | Öneri / Recommendation | **LATER** for Batch 7 as a package. Do only Step 0 (backup-on-boot) opportunistically, or fold the converter into the next natural save-format bump. **Never** build a map-snapshot project (Option B) just to delete generators. Delete-now: LS-33 only. | §5.3 |

## Türkçe Özet

RuneCraft kayıtları haritayı saklamaz; tohum (seed) ve `campaign.run.modifiers` ile harita yeniden üretilir
(`game/CLAUDE.md:53-55`). Bu yüzden harita üreticileri ve bayrakları Batch 7'nin konusu değildir: silinemezler,
ancak bir harita-anlık-görüntü (snapshot) projesiyle değiştirilebilirler ki bu, tek başına kod küçültmek için
gerekçelendirilemez. Eski kayıtların yüklenmesini sağlayan codec/restore dalları ise tek seferlik bir
"dönüştürme" ile emekli edilebilir.

Diskte bugün hâlâ bulunabilecek formatlar: v1–v13 arası koşu kayıtları (özellikle 1. yuvadaki elle kayıt,
üzerine yeni kayıt yazılmadığı sürece süresiz yaşar; otomatik kayıtlar yalnız dondurulmuşsa veya
`autosave_keep=0` sonrası kalır), v1 hesap dosyası (yalnız 2026-11-23 sonrası hiç açılmamış 1. yuva),
koşu v3 kayıtlarının içindeki v1 çarşı (bazaar) blob'u, kilit anlık görüntüsü olmayan / F4 öncesi / ST3 öncesi
unlocks kayıtları, ağaç sürümü 3'ten eski `spec_build` ve `run_id`'siz kayıtlar. Güncel yazar yalnız v14 yazar
(`game/scripts/save_codec.gd:52`); eski dosyalar yalnız "hayatta kalma" yoluyla var olabilir, yeni eski-sürüm
dosya üretilemez.

Önerilen dönüştürücü ayrı bir araç değil, yükleme yolunun kendisidir: mevcut yedek (`.pre_vXX`) →
bellekte zaten çalışan göç adımları → başarılı `restore` → aynı yola `publish()` ile v14 (önerim: v15) yeniden
yazma. Kritik boşluk bugün Devam Et (Continue) yoludur: açılışta yüklenen eski dosya yedeklenmez ve yeniden
yazılmaz (`game/ui/meta_menu.gd:503-517,564`; `game/scripts/game.gd:423-424`). Dönüştürücü bu boşluğu kapatır;
başarısız yeniden yazma orijinal baytları bozmaz ve oyun yine de açılır.

Bu raporun plana iki düzeltmesi vardır: (1) LS-26 ara kampları (interim camps) durum damgalayarak emekli
edilemez — ara yerleştirme 7 kamp üretirken güncel yönetmen harita 1'de 8 kamp üretir, bayrağı düşürmek bir
sonraki yüklemede kamp sayısı eşleşmesini bozar; (2) güncel yazar her kulede `class/rarity/rolls/passives:[]`
yazmaya devam ettiği için LS-19'un kapsamı rapordakinden geniştir.

**Karar: Batch 7 bütünü şimdi yapılmamalı — LATER.** Kazanç (birkaç yüz satır doğrulama/göç dalı) mütevazıdır;
risk (para taşıyan göçler, harita yeniden üretimi, yarıda kalan oyuncu kayıtları) yüksektir ve aciliyet yoktur.
Yalnızca açılışta yedekleme yapan küçük Step 0 işi, kayıt kodu zaten değişiyorsa fırsat bilinerek yapılabilir.
Harita snapshot'ı (Option B) tek başına **never**; LS-33 dışında şimdi silinecek bir şey yoktur.

---

## 0. Method, binding rules, and searches run

Read whole, in this session: `game/CLAUDE.md:1-67`, `game/AGENTS.md:1-95`,
`game/docs/CODEMAP.md:1-303,304-617` (entries for the save-relevant files),
`game/docs/DECISIONS.md:1-565,566-1213,1214-1433,1620-1649,1821-1860,2830-3164`,
`inputs/REFACTOR_PLAN_v2.md:1-555`, `reports/legacy_saves.md:1-133`.
`game/docs/DECISIONS.md:5-7` is binding over older documents. Saves regenerate maps:
`game/CLAUDE.md:53-55` and `game/scripts/save_system.gd:8-11`.

Core files opened in full or in the cited ranges: `game/scripts/save_codec.gd`,
`game/scripts/save_system.gd`, `game/scripts/meta/account.gd`,
`game/scripts/meta/slots.gd`, `game/scripts/unlocks.gd`,
`game/scripts/rune_slot_migrations.gd`, `game/scripts/towers.gd`,
`game/scripts/world/campaign.gd`, `game/scripts/packs.gd`,
`game/scripts/meta/spec_effects.gd`, `game/scripts/meta/meta_rewards.gd`,
`game/scripts/meta/progression.gd`, `game/scripts/meta/faith_tree.gd`.
Relevant ranges opened in `merchants.gd`, `bazaar_v3.gd`, `artifacts.gd`,
`game.gd`, `ui/meta_menu.gd`, `ui/hud_pages.gd`, `ui/merchant_panel.gd`,
`ui/meta_trees_view.gd`, `scripts/world/world_gen.gd`,
`scripts/world/road_net.gd`, `scripts/world/world_rules.gd`,
`scripts/world/world_runtime.gd`, `scripts/map_gen.gd`, `scripts/rune_lib.gd`,
`scripts/tower.gd`, `scripts/structures.gd`, `scripts/enemy_camps.gd`,
`scripts/dev/dev_session.gd`, plus the save/account tests and fixtures cited below.
`./game` was not modified. No test was run for this study; every "test after" is a gate for the implementer.

### Searches run (exact pattern + directories → result)

| # | Search | Result |
|---|---|---|
| S1 | `buy_spec_capacity` in `game/scripts` | 1 match: definition `game/scripts/meta/account.gd:365` only |
| S2 | `buy_spec_capacity` in `game/ui` | No matches |
| S3 | `buy_spec_capacity` in `game/tests` | 3 matches: `game/tests/test_meta_account.gd:103,111,113` |
| S4 | `buy_spec_capacity` in `game/tools` | No matches |
| S5 | `migration_report` in `game/scripts` | 5 matches: `save_system.gd:699-700`, `save_codec.gd:458,630`, comment `game.gd:123` |
| S6 | `migration_report` in `game/tools` | 2 matches, both strings in prose: `tools/vnext/write_report.py:65,117` (no call) |
| S7 | `migration_report` in `game/tests` | 1 match: `test_save_codec.gd:26` |
| S8 | `migration_report` in `game/ui` | No matches |
| S9 | `v3_remove_line` in `game/scripts` | 1 match: definition `merchants.gd:1415` |
| S10 | `v3_remove_line` in `game/ui` | 3 matches: `ui/merchant_panel.gd:975,1201,1609` |
| S11 | `v3_remove_line` in `game/tests` | No matches |
| S12 | `director_interim_layout` in `game/scripts` | 3 matches: `save_codec.gd:579`, `game.gd:1371`, `world/world_gen.gd:67` |
| S13 | `director_interim_layout` in `game/ui` | No matches |
| S14 | `director_interim_layout` in `game/tests` | 2 matches: `test_director_v1.gd:324`, `test_roads_legacy_saves.gd:105` |
| S15 | `blood_oath` in `game/scripts` | 5 matches: `save_system.gd:603` (comment), `save_codec.gd:309,342-345` (validation only) |
| S16 | `SlotMigrations\|ability_migrations` in `game/scripts` | 11 matches: `rune_lib.gd:14,290`, `save_system.gd:3,180`, `save_codec.gd:50,370,373,400,419`, `meta/account.gd:17,168` |
| S17 | `rarity_weights` in `game/data/merchants_v3.json` | 7 matches: pack defs at `:52,73,94`, artifact packs at `:172,183,194`, doc string `:298` |
| S18 | `rarity_weights` in `game/data/merchants_v4.json` | No matches |
| S19 | `traveling_discount\|merchant_discount` in `game/data/artifacts_v1.json` | 2 matches: `:50` `merchant_discount: 0.05`, `:51` `traveling_discount: 0.2` |
| S20 | `classic` in `game/scripts/structures.gd` | 1 match: `:1648` |
| S21 | `passives\|tower_class\|var rarity\|configure\(` in `game/scripts/tower.gd` | 7 matches: `:71,72,74,76,407,408,455` |
| S22 | `removed_kinds\|passive_mult` in `game/data/shop_v1.json` | 3 matches: `:4` (list), `:136` (1.0), `:137` (kept-note) |
| S23 | `has_tower_state\|legacy_body\|passive_refund\|reserve_legacy_escrow\|migrate_bodies_v12` in `game/scripts` | `save_codec.gd:211,308,651,655,662`; `save_system.gd:396,599,602,627,648,667,678,681,688,691`; comments in `towers.gd:4`, `packs.gd:61`, `tower.gd:75` |
| S24 | `removed_kinds\|kind_type\|removed_value\|is_passive\|passive_ok` in `game/scripts` | 34 matches incl. live uses outside save migration: `structures.gd:738,769,833` (`removed_value`), `structures.gd:1718` (`passive_ok` in structure check) |
| S25 | `supporters_v1\|crit_v1\|compact_world_v1\|structure_spread_v1\|director_interim_layout\|layout_v[2345]` in `game/scripts` | 52 matches: stamps `game.gd:334-362`, consumption `world_gen.gd:19,38,47-50,67,245`, `world_runtime.gd:47`, `bodies.gd:115`, `game.gd:2181` (`crit_on`) |
| S26 | `user://…` in `game/scripts` | 18 matches: settings/save/account/slots/autosave/last-run/dev-park/logs/dev-lab (see §1.4) |
| S27 | `user://…` in `game/ui` | 5 matches: `meta_menu.gd:28,30`, `hud_pages.gd:167` (comment), `meta_trees_view.gd:450,454` |
| S28 | `read_candidate\|restore_candidate\|\.read\(\|saves\.restore\|load_game\(\|autosave_entries` in `game/scripts` | `save_system.gd:200,236,316,321,369,372`; `game.gd:424,3052,3068,3074,3084`; `dev/session_modes.gd:150` |
| S29 | same pattern in `game/ui` | `hud_pages.gd:114,179,192`; `meta_menu.gd:507,523` (other `.restore(` hits are UI `Motion.restore`) |
| S30 | `"version":\s*[0-9]+` in `game/tests/fixtures` | 15 matches: run-save fixtures v4 (`world_save.json:1`, `roundtrip.json:1`, `robust_save.json:1`), v5 (`water_pre_migration_v5.json:239`), v9 (`curse_save_v9.json:2`), v13/v14 (roads, line 1), v1004 (`wrong_version.json:1`); remaining hits are non-save data files with `"version": 1` (army/pre-BA18 fixtures) |
| S31 | `\.rejected\.json\|abandoned-` in `game/scripts` | 2 matches: `save_system.gd:283` (comment), `:295` (write only) |
| S32 | `\.rejected\.json\|abandoned-` in `game/ui` | 1 match: `meta_trees_view.gd:454` (write side) |
| S33 | `last_run\|RUN_RECORD` in `game/ui` | No matches (record is write-only from scripts) |
| S34 | `merchants_v2\|fresh_merchants\|new_runs_layout` in `game/tests/run_all.gd` | `:65` `fresh_merchants_v2 := false`, `:90` applied in `fresh_game`; layout statics `:82-85` |

The current writer provably emits only the current version, without needing a search:
`game/scripts/save_system.gd:26` (`VERSION := Codec.VERSION`), `:50` (`"version": VERSION` in
`serialize()`), `game/scripts/save_codec.gd:52` (`VERSION := 14`), and
`game/scripts/meta/account.gd:18,223` (account `VERSION := 2`, migrator stamps it).

## 1. Which old formats can still exist on a player's disk

### 1.1 Where each format is read today

| Path in | Reads | Evidence |
|---|---|---|
| Boot Continue | `meta_menu._saved_run()` (manual + autosaves, newest mtime) → `pending_load = ints(d)` → `game._ready` → `saves.restore(loaded)` | `game/ui/meta_menu.gd:503-517,559-570`; `game/scripts/game.gd:302,324-328,366-367,423-424` |
| In-game Load / autosave row | `game.load_game(path)` → `saves.read_candidate(path)` → same-map `restore_candidate(candidate, path)` or backup + scene reload + `pending_load` | `game/ui/hud_pages.gd:179-192`; `game/scripts/game.gd:3068-3092` |
| Decode core | `Codec.check` + target-map generation + `Codec.ints` + `SlotMigrations.saved` | `game/scripts/save_codec.gd:57-233`; `game/scripts/save_system.gd:165-183` |
| Commit | `_prepare` (placements, serials, economy, damage) → `_commit` (wallet, armory recovery, bodies migration, merchants, camps, unlocks) | `game/scripts/save_system.gd:384-422,500-656` |
| Account | `Account.shared()` → `open(p)` → `_load()` (newest valid of file/.tmp/.bak) → `_migrate_st3()` + slot renames → save if migrated/damaged | `game/scripts/meta/account.gd:43-49,102-106,142-172` |
| Profiles/slots | `Slots.at(legacy_path)` resolves the selected slot; slot 1 = legacy root files | `game/scripts/meta/slots.gd:76-93,149-157` |
| Run snapshot unlocks | `Unlocks.restore(blob)`; absent/empty blob → `everything()` | `game/scripts/unlocks.gd:337-344`; used at `game/scripts/game.gd:392-393` |
| Dev-map parked run | `DevSession.recover_parked()` blob → same `pending_load` restore | `game/scripts/dev/dev_session.gd:65-71`; `game/scripts/game.gd:315-316` |

### 1.2 Run-save versions (current writer: v14 only)

Header map: `game/scripts/save_system.gd:12-24` (stops at v11 — see LS-70),
`game/scripts/save_codec.gd:5-44` (full path table, opened).
Dates below are the in-code/DECISIONS dates; exact ship dates are UNVERIFIED (no commit history opened).

| Ver | Shape change (where enforced/read) | Era evidence | Still producible? |
|---|---|---|---|
| v1–v2 | No `world` block → classic 22×14; no `run` block | `save_codec.gd:120-122`; `save_system.gd:158-159`; `game.gd:327`; DECISIONS #13 `game/docs/DECISIONS.md:36` | No |
| v3 | `world{kind,size,explored,…}` required for `v>=3` | `save_codec.gd:120-130` | No |
| v4 | Tower `class/rarity/rolls/passives/serial`, `next_tid`, `passive_pack_serial` | `save_codec.gd:158-163,198-217,308-348` | No |
| v5 | Rune-node `pick`; absent pick = legacy bundle (semantics, forever) | `save_codec.gd:189,218,415-421`; compiler `rune_lib.gd:410-411,850,861-865`; DECISIONS `game/docs/DECISIONS.md:44,187-196` | Pickless nodes persist inside converted trees |
| v6 | `merchants{}` blob, paid-pack escrow, body/passive items may sit in rune bag | `save_codec.gd:164-167,224-232,661-666`; DECISIONS `game/docs/DECISIONS.md:238-241` | No |
| v7 | `armory[]` split out, `base_tower_serial`; v7 settlement erases non-runes from recovery | `save_codec.gd:147-157,220-223`; DECISIONS `game/docs/DECISIONS.md:277-282` | No |
| v7-additive / v8 | Merchant `archetype/joined/…` iterated in place; `run{seed,map_index,carry}` synthesized for `v<8` | `merchants.gd:1152-1158`; `save_codec.gd:571-576`; DECISIONS `game/docs/DECISIONS.md:550-555,674-677` | Defaults stamp on next save |
| v9 | `structure_run`, structure decisions/curses/tokens; pre-v9 structure content erased on load | `save_codec.gd:103-105,633-634`; `save_system.gd:557-559`; DECISIONS `game/docs/DECISIONS.md:831-837` (no compat guarantee for old layout) | No |
| v10 | `artifacts{}` blob; `carry.artifacts == artifacts.ids` cross-check; v8–v9 non-empty carry rejected | `save_codec.gd:95-102,109`; DECISIONS `game/docs/DECISIONS.md:973-979` | No |
| v11 | Same item shape; `vnext_migration` report + notice for `v<11` | `save_codec.gd:630,638-639`; `save_system.gd:642-653`; DECISIONS `game/docs/DECISIONS.md:1343-1344` | No |
| v12 | Body items `{tower,grade}`, `policy/support_mode`; unlocks snapshot appears; `merchants.v2` flag | `save_codec.gd:204-210,336-347`; migration `save_system.gd:645-696`; DECISIONS `game/docs/DECISIONS.md:1384-1387,1400-1407` | V1 merchants only via test statics (S34), never real play |
| v13 | Crafting V4 `root_replacement` (spec `save_version:13`); pre-v14 roads get interim flag | `save_codec.gd:351-381,578-579`; `game/data/rune_mechanics_v1.json:6398`; DECISIONS `game/docs/DECISIONS.md:1637` | No |
| v14 | Director `camps{completed_wave,next_wave,states,recent}` required for roads/run-v3 saves | `save_codec.gd:137-144,583-624`; `game/docs/gameplay_v2/reports/DIRECTOR_V1_REPORT.md:11` (status lines in that report are stale; codec+tests are current) | **Yes — current** |

Nested/sub-format eras inside a v14 file (independent of file version):

- **Unlocks snapshot**: absent → all-open (`unlocks.gd:337-344`, used `game.gd:392-393`); pre-F4 caps absent → open 5/5/8 (`unlocks.gd:80-84`); pre-ST3 `v3=false` → all merchant types/groups open, legendary 99, targeting via legacy flag (`unlocks.gd:40-47,195-218`); `all_open` is persisted (`unlocks.gd:327-334,343`).
- **`spec_build`**: tree <3 ids → registry effects but **no numeric mods** (`spec_effects.gd:61-71` vs `game.gd:2176` `mods` only when `tree_version==3`).
- **`run_id` absent** → deterministic `legacy-<seed>` for HRP claims (`meta/meta_rewards.gd:36-37`); settlement of an id-less blob is a no-op (`meta/progression.gd:146-157`). Test: `test_meta_account.gd:229-239`.
- **Merchants V1 vs V2**: flagless blob stays V1 forever (`merchants.gd:15-19,1121,1134`; `game.gd:410`).
- **Bazaar blob v1→v2** (run-v3 only): `lines`→castle towers, `castle_repair` refunded, pack lines→chests, `LEGACY_TYPES` rename (`bazaar_v3.gd:1181-1254`).
- **Ability slot renames**: water `push/backflow/wave`, poison `heal_suppression→corrosion` (`data/rune_mechanics_v1.json:6401-6410`), applied at save decode, account load, recipe validate, and codec validation (S16).
- **Generator modifiers** (persisted booleans, not versions): `layout_v2`–`v5` chained (`world_gen.gd:47-50`), `roads_rev` inference for untagged saves (`save_system.gd:109-142`, proof `save_codec.gd:449-455`), `director_interim_layout` (`save_codec.gd:578-579`), `structure_spread_v1` (`world_gen.gd:245-252`), `compact_world_v1` (`world_runtime.gd:47-51`), `crit_v1` (`game.gd:2181`), `supporters_v1` (`bodies.gd:113-115`, per S25), `v3_map.gen` 1/2 vs 3 (`game.gd:1439`, `strip_gen.gd:67-73` per grep; DECISIONS `game/docs/DECISIONS.md:3127,3144-3145`).

### 1.3 Existence verdicts (can it still be on a player's disk?)

No real `user://` files are in the text copy opened here (repo root contains only
`game/ inputs/ inventory/ reports/`). Player-disk existence is therefore reasoned from code paths only;
whether any given version exists on any real disk is **UNVERIFIED** for every row.

1. **Manual slot-1 save (`user://runecraft_save.json`)**: v≤13 can sit indefinitely. It is overwritten only by a
   player save (`save_system.gd:263-277` → `publish`); Continue does **not** rewrite it (`meta_menu.gd:503-517,564`,
   boot restore `game.gd:423-424` with no path → `restore_candidate` backup only when `path != ""`,
   `save_system.gd:378-379`). This is the main survival channel and the main retirement blocker.
2. **Slots 2–6**: created empty (`slots.gd:105-117`; `test_profile_slots.gd:21-25`), so they cannot natively
   hold pre-slots (2026-12-09) saves. Hand-copied files there: **UNVERIFIED** (no evidence either way).
3. **Autosaves (`user://autosave/map<M>_wave<NNN>.json`)**: old files survive only if the install stopped
   launching, or `autosave_keep` was set to 0 afterwards (rotation runs only after a successful new autosave,
   `save_system.gd:228-237`; Off retains the list, `test_autosave_ui.gd:137-139`), or the folder was copied.
   `.pre_vXX` backups are excluded from listing/trimming (`save_system.gd:200-218` regex;
   `test_autosave_ui.gd:88-93,132-136`) and are never offered by Continue.
4. **Account v1**: slot 1 only, and only in an install not opened since ST3 (2026-11-23). On first open with
   current code it migrates **and saves** (`account.gd:165-172,183-225`), and `check_blob` accepts `version ≤ 2`
   (`account.gd:289-303`). Slots 2+ accounts are created v2 (`account.gd:82-91`).
5. **Bazaar blob v1, V1 merchants, pre-F4/ST3 unlocks, legacy `run_id`**: ride inside channels 1/3. Their
   in-memory migrations already self-stamp on the next save (see §2.2); the file stays old only until then.
6. **Dev-parked run** (`user://runecraft_dev_parked_run.json`): survives only across a crash/close on the dev
   map; deleted when recovered (`dev_session.gd:65-71`). It is a `serialize()` blob of the build that parked it.
7. **Repo fixtures are not player saves** but pin behaviour: real v13/v14 roads saves
   (`test_roads_legacy_saves.gd:32-49`), real v5 water save (`test_water_save_migration.gd:4-13`), v9 curse
   fixture (`test_curses.gd:193` per S30 grep; fixture `:2` opened), v4 world/roundtrip/robust fixtures (S30).

### 1.4 Persistent files that are **not** playable saves

| File | Written/read? | Converter scope |
|---|---|---|
| `runecraft_settings.json` | Unversioned dict merge; `ui_scale*` erased (`game.gd:2996-3003`); written on any setting change (`game.gd:3013-3015`). Shared across slots (literal path, not `Slots.at`) | **Exclude** — merge-tolerant by design |
| `runecraft_slots.json` | Unversioned index; missing/damaged → synthesizes slot 1 (`slots.gd:27-38`) | **Exclude** |
| `runecraft_account.json.tmp/.bak`, `.corrupt-<time>.json` | Newest valid by `revision` wins; damaged set aside (`account.gd:142-172`) | Handled by existing account recovery; converter must not bypass it |
| `runecraft_last_run.json` | Write-only inspectable record (`save_system.gd:240-260`); S33: no reader in `game/ui` | **Exclude.** (Hand-renaming it onto the save path is UNVERIFIED/manual.) |
| `runecraft_save.abandoned-<ts>.json` | Set aside on End Run (`meta_trees_view.gd:448-459`); S32: never read back | **Exclude** (same hand-rename caveat) |
| `<save>.pre_v13/.pre_v14.json` | Legacy backups, first-valid-wins (`save_system.gd:346-363`) | Preserve forever; converter relies on them |
| `<save>.rejected.json` | Rejected publish candidate kept for diagnosis (`save_system.gd:292-299`); S31: never read | **Exclude** |
| `runecraft_dev_parked_run.json` | Crash-recovery blob (above) | In-memory migration only; no rewrite (file is deleted on recover) |

## 2. Converter design (concrete)

### 2.1 Where it runs — rewrite-on-restore, inside `SaveSystem`

Do **not** build a standalone tool or a Python file-to-file converter. The trustworthy writer already exists:
`publish()` encodes → parse+`check()` (incl. map check) → tmp write → read-back byte compare → rename
(`save_system.gd:287-311`), and the in-memory restore already performs every era migration exactly once
(`_commit`, `save_system.gd:500-656`). A separate converter would have to re-implement merchant regen,
body/passive refunds (price-dependent), bazaar migration (stones-dependent) and map generation proof —
duplication with drift risk. The converter is therefore a **post-commit rewrite hook**:

1. `SaveSystem.restore_candidate(candidate, path)` — existing order is load-bearing and must not change:
   `_prepare` → fault gate → `backup_candidate` → `_commit` (`save_system.gd:372-381`;
   ordering proven by `test_save_transaction.gd:52-71`). After successful `_commit`, if `path != ""` and
   `int(candidate.data.version) < VERSION`: `publish(path, serialize())`. Failure of publish is **non-fatal**
   (see §2.5).
2. Boot path plumbing (the only new plumbing): `meta_menu._saved_run()` currently returns only the blob
   (`ui/meta_menu.gd:503-517`) and `_start` stores `pending_load = ints(d)` (`:564`). Return/store the winning
   path alongside (e.g. a `pending_load_path` static next to `pending_load`, `game.gd:3042`), set it in
   `load_game`'s different-map branch (`game.gd:3085-3088`, cleared on the reload-failure path `:3089`),
   and in `_ready` pass it to a path-aware restore: read raw bytes from that path for `candidate.raw`
   (`read_candidate` already retains raw bytes, `save_system.gd:321-331`). Paths must be the
   `Slots.at(...)`-resolved strings already used by the listings (`meta_menu.gd:506`;
   `save_system.gd:202`), never re-derived from the bare constants.
3. Backup-failure asymmetry (deliberate): in-game `load_game` already fails closed when backup fails
   (`game.gd:3085-3086`, `save_system.gd:378-379`) — keep. On the boot path, a failed backup must **not**
   block game start: load in memory, skip the rewrite, warn. Rationale: Continue is the rescue path for
   exactly the installs whose disks may be odd; blocking it strands the player.
4. Autosaves go through the same `load_game(path)` (`hud_pages.gd:192`), so they convert in place.
   **Mtime caveat:** `publish` renames a fresh tmp over the file, so mtime becomes conversion time and
   `_saved_run` (newest-mtime wins, `meta_menu.gd:513-516`) ordering changes. Converting the autosave the
   player just loaded is harmless (it should become newest); converting an older autosave via the HUD list
   also matches intent (they just played it). If exact preservation is wanted, restore mtime after rename —
   Godot has no `FileAccess` mtime setter in the opened code (only `get_modified_time`,
   `save_system.gd:212`); an OS `touch` helper would be platform-specific. **Decision needed; UNVERIFIED
   which the implementer will choose.** Recommended: accept the mtime change, document it, assert it in tests.
5. `--script` processes: `restore(d)` without a path never converts (no file to rewrite). Tests/bots that
   call `load_game(fixture_path)` will convert their fixture copies — that is desirable (it exercises the
   real path) and harmless because fixtures are copied under `tests/artifacts/` first
   (e.g. `test_roads_legacy_saves.gd:36`, `test_water_save_migration.gd:11`). Account/slots already refuse
   disk in script processes unless a test opts in (`account.gd:43-49`, `slots.gd:23-24`).

### 2.2 What it rewrites — mostly free via restore + `serialize()`

Because the rewrite serializes the **live, already-migrated** game, most stamps happen automatically.
Verified per era (loader synthesizes → `serialize()` persists):

| Stamp | Free via restore+serialize? | Evidence |
|---|---|---|
| `world.kind:"classic"` for v1/v2 | Yes (`world_rt` null → `{"kind":"classic"}`, `save_system.gd:63`) | `game.gd:326-328` load-side default |
| Tower serials | Yes (assigned at placement, `save_system.gd:396-400,599-601`; `next_tid` written) | `save_codec.gd:211-217` |
| Run blob for v<8 | **No — needs care:** loader synthesizes carry from the *previous* game's wallet (`save_codec.gd:571-576` via `save_system.gd:420`). Converter must stamp from the blob's own `mana/stones` (the live wallet after commit *is* the blob's, `save_system.gd:530-531`, so serializing post-commit is correct — but only because commit already installed it; do not run converter logic pre-commit) | LS-09 trap |
| `structure_run` + content drop for v<9 | Yes if converter relies on restore's erasure (`save_system.gd:557-559`) + backup as only recovery | DECISIONS `game/docs/DECISIONS.md:831-837` |
| Artifacts blob for v<10 | Yes (`artifacts.serialize()` always written, `save_system.gd:51`) | Keep the carry cross-check (`save_codec.gd:101`) — it also guards current saves |
| Armory move (v<7 mixed bag, v6 escrow slots) | Yes (recovery appends overflow, `save_system.gd:714-721`; `reserve_legacy_escrow` `save_codec.gd:662-666`) | Must reuse append, never truncate to 12 |
| Merchants blob for v<6 | Yes — restore regens stock (`merchants.gd:1138-1146`), serialize stamps it | Regen is seed+wave deterministic |
| Merchant additive fields + `migrate_singles` | Yes — restore mutates live dicts (`merchants.gd:1152-1158`), next save persists | Self-completing today |
| Passive settle/refund, class→body items | Yes — `migrate_bodies_v12` runs on every load (`save_system.gd:645-696`), serialize writes the result. **Runs exactly once per file** (single restore before rewrite guarantees this; a converter that pre-runs migration then loads again would double-refund) | `Codec.passive_refund` `save_codec.gd:655-658` |
| Slot renames (water/poison) | Yes — `_decode` applies `SlotMigrations.saved` to the data copy (`save_system.gd:180`) | Parse-time rename in `rune_lib.gd:290` still needed for hand-typed recipes (see §3.3) |
| Bazaar v1 blob → v2 | Yes — `from_blob` migrates in memory (`bazaar_v3.gd:1198-1254`), `merchants.serialize` writes blob v2 (`merchants.gd:1122-1123`, `bazaar_v3.gd:1181-1187`) | `castle_repair` refund at `bazaar_v3.gd:1223-1224` must run once |
| `roads_rev` inference | Yes — inference stamps live modifiers (`save_system.gd:140-141`), serialize persists; generator reads the stamped revision (`world_gen.gd:58,65`) | Anchor proof already in `check_map` (`save_codec.gd:449-455`) |
| Unlocks absent/pre-F4/pre-ST3 | Yes **iff all-open stamp**: absent blob restores as `everything()` (`unlocks.gd:65-69,338-344`) and `serialize()` persists it incl. `all_open` (`unlocks.gd:327-334`). Stamping `from_account` would narrow a mid-run economy — behaviour change | LS-36 decision (HD-18) |
| `run_id` absent | **No — needs a 2-line stamp:** synthesized run has no `run_id` (`save_codec.gd:574-576`); `serialize()` would write it back absent and the fallback (`meta_rewards.gd:37`) would live forever. Stamp the **same** `legacy-<seed>` string into `run.run_id` at restore. A fresh random id orphans `legacy-<seed>:…` claims and can double-pay HRP | LS-41; `test_meta_account.gd:233-239` |
| `spec_build` tree <3 | **No lossless stamp exists:** stamping `tree_version:3` with mapped ids grants numeric mods the legacy run never had (`game.gd:2176`); stamping empty loses registry effects (`spec_effects.gd:61-71`). Human decision required (HD-18) | LS-39 |
| Director interim camps (v<14 roads) | **Do not stamp-and-drop:** see §3.4. Rewrite must keep `director_interim_layout` in live modifiers (it already persists via serialize) | LS-26 correction |
| Account v1→v2 | Already one-time on open (§1.3.4); run converter need not touch it | `account.gd:183-225` |
| Faith-tree migration | Already self-stamping, but only runs at new run-v3 start (`game.gd:377-379`; `faith_tree.gd:201-240`) | Accounts that never start run-v3 keep unmigrated state; readers tolerate absence (`faith_tree.gd:40-45`) |

### 2.3 Verification (before the rewrite is trusted)

- `publish()` itself is the verifier: encode → `check()` (full codec + map check, `save_system.gd:292`) →
  tmp write → byte-identical read-back (`:307`) → rename (`:308`). A converted blob that fails `check()` is
  kept as `<path>.rejected.json` and the original file is untouched (`:293-299`).
- Add a cheap post-rename sanity gate in the converter hook: re-parse the written file, assert
  `version == VERSION`, `check() == ""`, and wallet/wave/tower-count match the pre-rewrite `serialize()`.
  Do **not** do a second full restore at runtime (double map generation); semantic equality is a test concern (§4).
- Idempotence: a v14 file must never be rewritten (gate `version < VERSION`), so a second load is byte-stable.

### 2.4 Backup rules (existing semantics — keep, with one clarification)

- Naming: `<path>.pre_v13.json` for `version < 13`, `<path>.pre_v14.json` for v13
  (`save_system.gd:347`). Keep the names: tests and players already know them
  (`test_save_transaction.gd:70-71`, `test_roads_legacy_saves.gd:44`, `test_director_v1.gd:321`).
- First-valid-backup-wins: if a backup exists and parses non-empty, it is kept byte-for-byte
  (`save_system.gd:348-351`); a truncated/corrupt backup is atomically repaired
  (`test_crafting_v4.gd:291-294`). **Clarification needed:** a valid-but-different backup (e.g. player
  hand-restored an older save over the path) is currently kept silently. Converter should keep
  first-backup-wins (never overwrite a valid backup) and log the mismatch; the in-memory migration is
  authoritative for the main file.
- Backup is written from the raw source bytes (`read_candidate` retains `raw`, `save_system.gd:330`;
  `_backup_legacy` verifies length+bytes before rename, `:358-361`) — never from a re-serialization.

### 2.5 Failed conversion handling

| Failure point | Player-visible effect | File state | Retry |
|---|---|---|---|
| `_prepare` fails / fault after preflight | Load rejected as today (`save_system.gd:374-377`); Continue/boot falls back to fresh game as today | Original untouched, **no backup** (existing semantics) | Next load |
| Backup write fails | In-game load: rejected (fail-closed, existing). Boot: game loads, conversion skipped (§2.1.3) | Original untouched | Next boot |
| `publish` encode/write/rename fails | Game already loaded and playable; conversion failure is silent to the player (push_warning + run log only — a modal error would punish a rescue load) | Original bytes intact; valid backup exists; no `.tmp` left (`save_system.gd:308-310`) | Next boot/load retries (file still old) |
| Converted blob fails `check()` (converter bug) | Same as above | Original intact, backup exists, `<path>.rejected.json` kept for diagnosis | Next boot retries — **must be loud in logs/tests**, silent retry-loop masking a bug is the risk to avoid |

Never delete the backup on failure. Never partially rewrite: `publish` is all-or-nothing by construction.

### 2.6 What the converter must NOT do

- Must not regenerate merchant stock as V2, rename merchant types, or otherwise touch saved offers
  (byte-preservation rule, `merchants.gd:1149`). V1-merchant files stay V1 (LS-43).
- Must not drop/replace `director_interim_layout` (§3.4), and must not erase any generator modifier.
- Must not stamp a new random `run_id`, must not stamp `from_account` unlocks over an old run, and must not
  stamp `tree_version:3` spec_builds without the HD-18 decision.
- Must not convert settings, slots index, last-run record, abandoned saves, or `.rejected.json` (§1.4).
- Must not run in memory-only `restore(d)` (tools/tests/sandbox blobs have no file).

### 2.7 Version number for converted files (deviation from LS-01 wording — decision for HD-18)

`inputs/REFACTOR_PLAN_v2.md:501` says "raise floor reject `<14`". Cleaner: bump `VERSION` to **15 in the
converter release** (validator still accepts 1–14 there; writer emits 15 without legacy tower keys, §3.4),
then raise the floor to 15 in a following release. Benefit: an older build opening a converted file fails
cleanly at the version check (`save_codec.gd:61-62`) instead of deep inside tower validation.
Cost: players who skip the converter release lose v<15 files at the floor raise — identical skip-risk to the
plan's wording. Either way the floor raise is a separate, later release. **UNVERIFIED:** release cadence /
how many installs a skipped release would strand — no release data was opened.

## 3. Exactly what can then be deleted, and what must stay

Verdict key: **Delete-after** = delete only after the converter release has soaked one cycle (Step 3,
one commit each, `inputs/REFACTOR_PLAN_v2.md:493`); **Keep** = required forever or until a different,
named project (map snapshot) exists; **Now** = deletable today. Counts vs the prior audit
(`reports/legacy_saves.md:29`: 26 keep / 43 migrate / 1 delete-now): this study moves **LS-26 to Keep**
(§3.4), giving **27 keep / 42 migrate-then-delete / 1 delete-now** (=70). LS-33 is already scheduled in
Batch 4 (`inputs/REFACTOR_PLAN_v2.md:299,519`).

### 3.1 Delete now (1)

| ID | Target | Proof |
|---|---|---|
| LS-33 | `buy_spec_capacity()` stub `account.gd:365-366` | S1–S4: definition + 3 test calls only, no production caller. Update tests to assert via `STree.spec_budget` (already at `test_meta_account.gd:113`). Keep the `spec_capacity` **field** (validated/persisted, `account.gd:235,302`) |

### 3.2 Delete after converter (42 migrate-then-delete, grouped)

| IDs | Delete (exact surface) | Must land together with | Source |
|---|---|---|---|
| LS-01 | Floor: `check()` minimum version (`save_codec.gd:61`) + all `v<`/`v>=` gates below | Converter release soaked (§2.7) | `reports/legacy_saves.md:47` |
| LS-03, LS-23 | `vnext_migration`/`v4_migration` gates + notify (`save_codec.gd:630,638-639`; `save_system.gd:642-653`), `migration_report` (`save_codec.gd:458-482`; wrapper `save_system.gd:699-700`) | S5–S8: no script/ui caller; tools hits are prose strings only. Test `test_save_codec.gd:26-27` must be rewritten |  |
| LS-04 | Absent-`world` classic case in `_target_map`/`is_same_map` (`save_system.gd:105,158-159`) — **not** classic mode (LS-68) | LS-01 | `reports/legacy_saves.md:50` |
| LS-05 | `placed_count` serial fallback (`save_system.gd:396`) | LS-04 |  |
| LS-07, LS-44 | `version<6` inventory-body acceptance (`save_codec.gd:224-232`); `reserve_legacy_escrow` (`save_codec.gd:662-666`, call `save_system.gd:627`); merchants `legacy` param (`merchants.gd:1138-1146`) | Converter stamps blob+escrow (§2.2) |  |
| LS-08 | v<7 armory-missing branch (`save_codec.gd:147-157,640`) | Armory-move stamp (§2.2) |  |
| LS-09, LS-67 | Synthesized run (`save_codec.gd:572-576`); pre-v8 index default (`save_system.gd:103`) | Blob-own-wallet stamp (§2.2) |  |
| LS-10 | `legacy_structure_content` flag + erasure branch (`save_codec.gd:633-634`; `save_system.gd:557-559`) | v9 stamp (§2.2) |  |
| LS-11 | `v<10` artifacts branch (`save_codec.gd:95-102,635`) — **keep** the carry cross-check itself | Artifacts stamp |  |
| LS-12, LS-17, LS-18 | `migrate_bodies_v12` (`save_system.gd:667-696`), `legacy_body`/`passive_refund` (`save_codec.gd:651-658`), `has_tower_state` legacy halves + `_tower_ok` class/rarity/rolls/passive/blood branches (`save_codec.gd:308-348`), `blood_oath` validation (S15) | **Writer change (§3.4)**: stop emitting `class/rarity/rolls/passives/blood_oath`; restore must stop calling `configure()`/`tw.passives=` (`save_system.gd:599-604`). `test_save.gd:181-272` passive/armory expectations must be rewritten |  |
| LS-14, LS-15, LS-16 | Absent-field defaults become stamps; delete `-1` `tower_buys` sentinel (`economy.gd:266-268`; inference `save_system.gd:625-626`) — **keep** `maxi(0,…)` clamps as corruption guards (`save_system.gd:610-612`) | Only with a version bump if fields become *required* (rejects hand-trimmed blobs) |  |
| LS-19 | Stop writing `"passives": []` **and** `class/rarity/rolls` (`save_system.gd:41-44`) — wider than the prior audit (§3.4) | LS-12/17/18 in same release; downgrade breakage documented (§2.7) |  |
| LS-21 | Persisted slot renames → delete `ability_migrations` data entries (`rune_mechanics_v1.json:6401-6410`) + `saved()` callers (S16) — **keep** parse-time `SlotMigrations.node` (`rune_lib.gd:290`) or explicitly accept old recipe strings breaking | Validation resolves aliases pre-migration (`save_codec.gd:370,373,400,419`) so deletion without rewrite rejects old saves |  |
| LS-24 | `roads_rev` inference (`save_system.gd:109-142`) + `roads_legacy` config merge (`world_rules.gd:15-18`; data `world_v1.json:116-120`) | Stamp-on-rewrite (§2.2); untagged fixtures become rejects (`test_roads_legacy_saves.gd:62-65` updated) |  |
| LS-30, LS-65 | Account `_migrate_st3` (`account.gd:183-225`) + lenient `check_blob` (`account.gd:289-303`) | A forced account-min-version policy (v3 account format). **Not** safe on the same schedule as LS-01: an unlaunched v1 account would load unmigrated (§1.3.4) |  |
| LS-36, LS-37, LS-38 | Absent-snapshot → `everything()` (`unlocks.gd:338-340`); pre-F4 cap defaults (`unlocks.gd:80-84`); pre-ST3 `not v3` branches (`unlocks.gd:195-218`) — **keep** `all_open` branches (developer mode is live, `unlocks.gd:64-69`) | All-open stamp (§2.2) + `feature("targeting")` fallback decision (`unlocks.gd:205`) |  |
| LS-39 | Registry fallback in `SpecEffects.from_build` (`spec_effects.gd:61-71`) + `_reg()` legacy rows | HD-18 canonical-half decision (§2.2); no stamp is lossless |  |
| LS-41 | `legacy-<seed>` fallback (`meta_rewards.gd:37`) | Same-string stamp (§2.2) |  |
| LS-45, LS-46 | `migrate_singles` (`merchant_pools.gd:156-166`) + `legacy_single` data (`merchants_v1.json:124,158`); optional merchant fields in validator (`merchants.gd:1216-1235`) | Self-stamps on resave today; delete after floor |  |
| LS-47, LS-48, LS-62 | Passive surface: `Towers.is_passive/passive_ok` (`towers.gd:52-62`), `body_ok` legacy branch (`towers.gd:112-131`), escrow/offer settle blocks (`merchants.gd:1160-1184`), `_raw_price` rolls branch (`merchants.gd:829-832`), `removed_kinds`/`kind_type` passive branch (`packs.gd:15-34`) — **but not `Packs.removed_value`** (§3.4) | LS-12 converter run exactly once; S24 lists every live guard that must be re-pointed |  |
| LS-50, LS-51 | Bazaar `_migrate_v3`/`_migrate_instances` (`bazaar_v3.gd:1212-1254`), `LEGACY_TYPES` (`bazaar_v3.gd:15,949-970`) | Blob-v2 stamp (§2.2); `_open_types` two-path logic must be collapsed carefully |  |
| LS-54 | `v3_remove_line` stub (`merchants.gd:1415-1416`) | **UI first:** S9–S11 — 3 live callers in `merchant_panel.gd:975,1201,1609` (hover minus-buttons + fallback). Deleting the stub alone breaks them; migrate/remove buttons first |  |
| LS-57, LS-58 | 2-part artifact boss keys (`artifacts.gd:649-653`); `first_placed` inference (`save_system.gd:623-624`) | Key/flag stamps (§2.2). Keeping 2-part keys costs one branch — deletion is optional |  |
| LS-63, LS-64 | Restock rank derivation (`merchants.gd:222`); `confirmed_pack` paid fallback (`merchants.gd:1003-1005`) | LS-48/45 stamps |  |
| LS-06 (part) | `allow_pick` parameter only (`save_codec.gd:351,358,379,386,416`) | Floor ≥5. **Pickless bundle semantics stay** (§3.3) | `reports/legacy_saves.md:52` |
| LS-70 | Header docs (`save_system.gd:12-24`); spec `save_version:13` naming (`rune_mechanics_v1.json:6398`) | Documentation-only, with LS-01 |  |

### 3.3 Keep forever (27) — with reasons

| IDs | Keep | Why |
|---|---|---|
| LS-06 (semantics) | Pickless node = legacy bundle | Recipe semantics, not file version: compiler runs each open ability (`rune_lib.gd:850,861-865`). Deleting nerfs every converted pre-v5 tree |
| LS-13 | Director camps shape rules (`save_codec.gd:583-624`) | v14 is current shape, not legacy |
| LS-20 | Unbuildable-cell relocation + item recovery (`save_system.gd:391-411,570-596,703-711`) | Safety net for **every** generator change; removing converts layout drift into item loss (DECISIONS `game/docs/DECISIONS.md:150-151`) |
| LS-22 | `ints()` normalization (`save_codec.gd:528-563`) | Current JSON round-trips need it; also the only type declaration for several fields |
| LS-25, LS-27, LS-28, LS-29, LS-66 | Layout v1–v5 chains, `roads_rev` 1–3, layout-v5 growth loop, compact world, all generator flags | Maps regenerate from seed+modifiers (`CLAUDE.md:53-55`); flags are cheap, branches are the cost. Retirement requires Option B snapshot — **not scheduled** (`inputs/REFACTOR_PLAN_v2.md:487,495`) |
| LS-26 | `director_interim_layout` placement (`save_codec.gd:578-579`; `world_gen.gd:67`; `road_net.gd:122-165`) | §3.4 — stamping states without the flag breaks next load |
| LS-31 (pruning) | Account profile pruning every load (`account.gd:446-473`) | Idempotent corruption guard. The `_oath_origins` table simplification to `"S00"` (`account.gd:423-443`) is behaviour-identical and allowed anytime |
| LS-32 | Account crash recovery (`.tmp/.bak/.corrupt`, `account.gd:142-172,250-285`) | Current-format corruption fallback, not legacy versioning |
| LS-34, LS-35 | Slot-1 root-file shim (`slots.gd:76-79`) + `_scripted()` bypass (`slots.gd:23-24`) | Moving root files risks stranding saves if the index write fails midway; external backups/scripts assume root = slot 1 |
| LS-40 | `all_open` persisted in snapshot (`unlocks.gd:330,343`) | Document it or strip-on-publish as a behaviour decision (HD-18) — not a migration |
| LS-42 | Faith-tree one-time migration (`faith_tree.gd:198-240`) | Self-stamping (`migrated`/`legacy_caps` + save); delete only with an account-min-version policy |
| LS-43 | Merchants V1 path (`merchants.gd:15-19,1134`; `game.gd:410`) | Converting stock to V2 destroys saved offers/prices/sold flags and paid escrows — violates byte-preservation (`merchants.gd:1149`). Test runner forcing V1 (S34) is test infra, not player compat |
| LS-49 | Saved castle-merchant cell for old saves (`merchants.gd:47-63`; preservation `save_system.gd:493-496`) | Forcing the plaza cell on old saves moves the stall onto possibly-reserved cells |
| LS-52 | Bazaar pack `out_legacy` roll (`bazaar_v3.gd:259-268`, gate `:322-323`) | Data-shape guard, not save legacy. S17: all current `prices.packs` defs in `merchants_v3.json:42-106` **do** carry `rarity_weights`, and body packs read exactly that table (`bazaar_v3.gd:184-190,37-41`) — the fallback is reachable only via a data/override shape change (`data_override.gd:13-33`, script-process only). Keep (~20 lines) or delete only with a data-contract test |
| LS-53 | `castle_repair` tombstone in `_can_deliver` (`bazaar_v3.gd:1291-1295`) | Paired with LS-50 refund; `graft_coupon` in the same function is live |
| LS-55, LS-56 | Campaign modifier typing (`campaign.gd:59-82`), boss-wave fallback (`campaign.gd:21-24`) | Live validation/fallback for current saves; only the `v>=8` gate retires (LS-09) |
| LS-59, LS-61 | Classic vs roads C03 branches (`artifacts.gd:458-483`); absent-optional-field tolerance (`artifacts.gd:664-693`) | Both map kinds live (LS-68); tolerance is additive-field design |
| LS-60 | Dual discount param names (`artifacts.gd:321`) | S19 resolves the prior UNVERIFIED: **both** keys exist with different values (`artifacts_v1.json:50-51`, 0.05 vs 0.2) — the branch is live behaviour, keep |
| LS-68, LS-69 | Classic 22×14 mode (`map_gen.gd:45`; `--world classic` `game.gd:317-323`; econ probe `game.gd:317-318`) + structures classic short-circuit (`structures.gd:1648`, opened `:1641-1649`) | Decided available mode (DECISIONS #13, `game/docs/DECISIONS.md:36`); retiring classic itself is a product decision, UNVERIFIED as desired |
| LS-02 (machinery) | Backup + transactional publish themselves | Converter infrastructure; the *absence* of rewrite on boot is the bug, not the machinery |

### 3.4 Corrections to the prior audit (load-bearing)

1. **LS-26: migrate → keep.** Prior claim (`reports/legacy_saves.md:72`): stamp camp `states`, drop the flag,
   delete interim placement. Disproof from opened code: interim placement produces a seed-dependent camp set
   (7 camps in `test_roads_legacy_saves.gd:105`); the current director produces `camps_per_map[0] = 8`
   (`camps_v2.json:318-322`, opened `:318-322`); `_decode` rejects a save whose `states.size()` differs from
   the generated camp count (`save_system.gd:170-175`). Generating without the flag after stamping therefore
   rejects the converted file, and redistributing progress onto the new camp set moves camps (cells differ),
   which is a behaviour change, not a migration. Interim placement can retire only with a persisted camp
   placement (part of Option B) — out of scope. The converter must **keep** the flag in rewritten files.
2. **LS-19 is wider than stated.** The writer emits `"class": t.tower_class, "rarity": …, "rolls": …,
   "passives": []` on **every** tower (`save_system.gd:41-44`), and `has_tower_state` is therefore always true
   for current saves (serial included, `save_codec.gd:308-309`). Deleting `_tower_ok` halves without changing
   the writer + restore (`save_system.gd:599-604` reads `t.class`/`t.passives` directly) either crashes or
   silently changes rejection behaviour. Writer, validator and restore must change in one release (§3.2).
3. **LS-47: `Packs.removed_value` is live.** Structures use it for current `stones_quote` rewards
   (`structures.gd:732-738,769,833` per S24). Delete `removed_kinds`/`kind_type` passive acceptance and the
   settle blocks, but `removed_value` stays (ideally renamed/re-documented as the stones-quote helper).
   `shop_v1.json:136-137` `passive_mult` note says the same for the refund quote — keep the price key or
   inline 1.0 with a byte-identical-quote test.
4. **LS-52 evidence updated** (was UNVERIFIED): current pack defs all carry `rarity_weights` (S17, opened
   `merchants_v3.json:42-106`). Verdict unchanged (keep as data guard), reasoning corrected.
5. **LS-69 evidence updated** (was grep-only): `structures.gd:1648` opened in context (`:1641-1649`) —
   classic worlds skip structure-content validation. Keep.

## 4. Test plan

No converter code exists yet; this is the implementer's gate list. Commands run from the game root under the
shared Godot lock (`game/CLAUDE.md:20-25`); final acceptance is `game/AGENTS.md:80-87` (opened: `run.sh`,
python suite, rendered host gate, sandbox smoke, `import_check.sh`, `verify_layout.py`).

### 4.1 Fixtures: what exists, what is missing

| Format | Existing fixture/test | Gap |
|---|---|---|
| v1/v2 classic | Synthetic only: `tests/manual/v1_save_check.gd:11-14` (hand-built v1 dict); matrix probe builds classic v1–2 by erasing (`save_fixture_probe.gd:144-145`) | **No real historical bytes.** Accept synthetic + probe, or capture a real v1 file if one still exists anywhere (UNVERIFIED) |
| v3/v4 large | `world_save.json`, `roundtrip.json`, `robust_save.json` (S30, version 4); probe matrix v3–13 (`save_fixture_probe.gd:65-108`) | Probe blobs are v14-minus-fields synthetics, not historical bytes — converter tests must say so |
| v5 (water/pick) | Real: `water_pre_migration_v5.json:239` + `test_water_save_migration.gd:1-40` (incl. resave round-trip `:31-32`) | — |
| v6 escrow | Synthetic: `save_fixture_probe.gd:92-95`; `test_save.gd:196-224` (mixed bag) | Real v6 file: missing |
| v7 armory | Synthetic: `test_save.gd:181-195` | — (synthetic is adequate: shape is erase-fields from v7) |
| v9 structures | Real: `curse_save_v9.json:2` via `test_curses.gd:193` | — |
| v10 artifacts | Synthetic erasure in probe (`:75-82`) | — |
| v11/v12 bodies/passives | Synthetic: `test_save.gd:181-272`, `test_crafting_v4.gd:284-302` (v12 + truncated-backup repair) | — |
| v13/v14 roads + interim | Real: `tests/fixtures/roads_legacy/pre-stage-e-v13.json`, `…-v14.json` (S30 line 1); hash oracles `test_roads_legacy_saves.gd:9-14` | Interim→converted reload must assert flag **kept** (§3.4.1) |
| Account v1 | **None found** (`test_meta_account.gd` uses fresh v2 + hand-edited wallets) | Craft fixture: `version:1`, `grace_owned` list, spend ledger entries, no `st3_migrated`/`progress` — from `account.gd:183-225` requirements |
| Bazaar blob v1 | Minimal synthetic `test_bazaar_v3.gd:353-359` | Full blob with `castle_repair` line + pack lines + residents (paths at `bazaar_v3.gd:1212-1254`) |
| Run-v3 gen1/gen2 | UNVERIFIED (no fixture opened) | Synthetic via `v3_map.gen` 1/2 modifiers; assert map hash unchanged after conversion |
| Unlocks/spec/run_id | Synthetic erasures: `test_vn3_unlocks.gd:59-67`, `test_meta_account.gd:229-239` | Query-equivalence matrix (§4.2) not yet written |

Recommendation: extend `save_fixture_probe._versioned` (`save_fixture_probe.gd:65-108`) into the converter
matrix generator (it already encodes per-version field erasure, incl. v6 escrow `:92-95` and v<3 world
erasure `:106-107`), and add the three missing hand-built fixtures (account-v1, bazaar-v1-full, gen1/gen2).

### 4.2 Round-trip checks (per era, after conversion)

For every fixture × path (boot-Continue, same-map `load_game`, different-map `load_game`, autosave row):

1. Load succeeds; backup bytes == original raw bytes (pattern: `test_save_transaction.gd:70-71`).
2. File on disk now passes `check()` at current version; second load does not rewrite (byte-stable).
3. Semantic equality vs pre-conversion in-memory restore: wallet (`mana/stones/castle_hp`), wave/countdown,
   tower multiset (cell, serial, paid, body/grade, rune canonical string), inventory+armory+craft placements
   (exact arrays, per `test_save.gd:80-82`), merchants (offer ids/prices/sold, pending escrow),
   camps (wave, states), world (explored, probe, content), artifacts (ids, bosses, map state).
4. Query equivalence (unlocks eras): `rune_open/body_open/artifact_group_open/merchant_open/feature/
   legendary_limit` identical before/after for absent, pre-F4, pre-ST3, and all-open snapshots.
5. Money exactly once: passive refunds (`test_save.gd:213-215` totals), bazaar `castle_repair` refund,
   HRP claims under `legacy-<seed>` (no re-pay after conversion, `test_meta_account.gd:233-239` pattern),
   account ledger invariant `earned − spent = balance` (`test_meta_account.gd:28-35`) and no double
   `refund:<txn>` on reopen (`account.gd:189`).
6. Map identity: hash oracles unchanged (`test_roads_legacy_saves.gd:80`, `EXPECTED` hashes `:9-14`);
   layout flags round-trip (`validate_worlds --layout 1/2` per `game/CLAUDE.md:29-30`).
7. Account: v1 fixture → open → `version==2`, grace legacy mapped, profiles mapped/refunded once,
   `.bak` fallback and corrupt-aside behaviour unchanged (`test_meta_account.gd:65-104` patterns).
8. Slots: slot-1 root files untouched by index synthesis (`test_profile_slots.gd:19-20`); hand-copied legacy
   file in slot 2 (manual fixture) converts via the resolved slot path.

### 4.3 Fault-injection and negative tests

- Rewrite faults: `test_fault` = `encode|write|rename|after_preflight` during converted publish →
  original bytes intact, backup present (except after_preflight: no backup, per existing semantics),
  game still loaded, next load retries and succeeds (`test_save_transaction.gd:52-71` pattern extended).
- Boot path: `pending_load` + path → file rewritten (extend `test_roads_legacy_saves.gd:66-69`, which today
  asserts only the in-memory map hash).
- Corrupt/truncated/different-valid pre-existing backup: truncated repaired byte-for-byte
  (`test_crafting_v4.gd:291-294`); different-valid kept, mismatch logged (§2.4).
- Malformed legacy blobs rejected before any backup/rewrite (`test_save_robust.gd:8-19` cases at old versions).
- Autosave: converted autosave still listed once, retention counts unchanged, mtime policy asserted
  (whichever §2.1.4 decision), `.pre_vXX` never listed (`test_autosave_ui.gd:88-93`).
- Full gates after Step 1 and after **each** Step-3 commit: targeted suites above + `bash tests/run.sh`
  + python suite + sandbox smoke + `import_check.sh` + `verify_layout.py` + `code_map.py`
  (`game/AGENTS.md:78-87`); `rendered.sh` is a host GPU gate, never a pass when absent (`game/AGENTS.md:92-94`).

## 5. Effort, risk, recommendation

### 5.1 Effort (person-days, senior engineer already fluent in the suite — UNVERIFIED estimates)

| Step | Work | Estimate |
|---|---|---|
| 0 | Backup-on-boot only (path plumbing + backup, no rewrite/floor) | 2–4 d |
| 1 | Converter hook (§2.1–2.5) + boot/load/autosave plumbing + fault tests (§4.3) | 8–15 d |
| 2 | Stamp verification (mostly free, §2.2) + `run_id` stamp + missing fixtures (§4.1) | 3–6 d |
| 3 | 42 deletions, one commit each, test rewrites (`test_save.gd` passive sections, roads interim assertions, probe matrix retirement) | 10–20 d |
| — | Release soak between Step 1 and Step 3 (calendar, not effort) | 1 release cycle, duration UNVERIFIED |

Saving when done: roughly 400–700 lines of validation/restore/merchant/bazaar branches (**UNVERIFIED**
until diffed; generators — the bulk of the legacy surface — stay regardless). Step 1 is net-negative code.

### 5.2 Risk register (top risks)

| Risk | Impact | Mitigation |
|---|---|---|
| Player skips converter release, floor rises → old save rejected outright | Save loss (total for that install) | Floor raise is a separate later release (§2.7); backups kept forever so manual rescue stays possible; release notes |
| Double-run of a money migration (passive refund, bazaar repair refund, escrow settle) creates currency | Economy break | Single restore→commit→publish (§2.1); exactly-once tests (§4.2.5); existing idempotence guards (`account.gd:189`, empty-escrow checks) |
| New random `run_id` orphans HRP claims → double-pay | Currency duplication | Same-string stamp (§2.2) |
| Interim-camp stamp-and-drop (plan as written) breaks reload | Converted roads saves unloadable | §3.4.1: keep flag; LS-26 reclassified |
| Old-build downgrade after writer stops emitting legacy keys | New saves unreadable by old build (confusing tower error) | Version bump to 15 at converter release (§2.7); document downgrades unsupported |
| Unlocks/spec stamps change mid-run economy/power | Player-perceived nerf/buff | All-open stamp only; spec_build decision gated (HD-18) |
| Autosave mtime change flips Continue choice | Player resumes a different run than expected | §2.1.4 decision + test; converting the just-played autosave is the common case |
| Converter bug masked by silent retry loop | Legacy code never actually retires; floor raise strands players | `.rejected.json` + loud logs (§2.5); Step-3 gate requires evidence conversion happened (telemetry/test assertion on rewritten version) |

### 5.3 Recommendation

**LATER — do not do Batch 7 as a package now.** Reasons: (1) no urgency found — every legacy branch is
version-guarded and the in-memory migrations are already tested (§4.1); (2) the deletable surface is small
while generators, the largest legacy cost, must stay (§3.3); (3) the converter touches every load path and
three money-moving migrations, and its benefit is only realized after a release soak that strands
skipped-release players (§5.2); (4) the plan as written contains one unsafe item (LS-26, §3.4.1) that must
be corrected first.

Split it:
- **Now/opportunistic (Step 0 only):** backup-on-boot. It closes the one real defect found — Continue-loaded
  legacy files currently get no backup, so a subsequent manual save overwrites the only pre-migration bytes
  (`meta_menu.gd:564` → `game.gd:424` → save overwrites via `publish`). Small, safe, no floor change.
- **Later (Steps 1–3):** fold the converter into the next natural save-format bump (v15), with §2.7's
  two-release floor plan and the §3.4 corrections. Re-evaluate then against actual player-save evidence
  (support reports / telemetry), which is UNVERIFIED today.
- **Never:** Option B map-snapshot project undertaken solely to delete generators (`reports/legacy_saves.md:123-124`
  recommends permanent retention; this study concurs). Snapshot only if a format bump needs it for other reasons.
- **Delete now:** LS-33 only (§3.1, Batch 4 already schedules it).

Decisions needed from Claude/user (HD-18, `inputs/REFACTOR_PLAN_v2.md:545`): converter release timing;
v15 bump vs floor-14 (§2.7); LS-36 all-open stamp confirmation; LS-39 canonical half; LS-40 `all_open`
strip-or-document; LS-21 parse-time migration keep-or-drop; autosave mtime policy (§2.1.4).

## Appendix A — LS-01…LS-70 index (verdict per ID)

Source verdicts: `reports/legacy_saves.md:47-116` (each row opened). "This study" column shows changes.

| IDs | Prior verdict | This study |
|---|---|---|
| LS-01 | migrate | Delete-after (floor; §2.7 v15 refinement) |
| LS-02 | migrate | Delete-after machinery is the converter itself; boot backup = Step 0 now |
| LS-03 | migrate | Delete-after |
| LS-04, LS-05 | migrate | Delete-after |
| LS-06 | keep semantics / migrate flag | Same (split in §3.2/§3.3) |
| LS-07, LS-08 | migrate | Delete-after |
| LS-09 | migrate | Delete-after (blob-own-wallet stamp) |
| LS-10, LS-11 | migrate | Delete-after |
| LS-12 | migrate | Delete-after (with writer change, §3.4.2) |
| LS-13 | keep | Keep |
| LS-14, LS-15, LS-16 | migrate stamp / keep clamps | Same |
| LS-17, LS-18 | migrate | Delete-after (with writer change) |
| LS-19 | migrate | Delete-after, **scope widened** (class/rarity/rolls too) |
| LS-20 | keep | Keep |
| LS-21 | migrate | Delete-after (keep parse-time or decide) |
| LS-22 | keep | Keep |
| LS-23 | migrate→delete | Delete-after |
| LS-24 | migrate | Delete-after (inference+merge) |
| LS-25 | keep rev1–3 | Keep |
| LS-26 | migrate | **Keep — corrected (§3.4.1)** |
| LS-27, LS-28, LS-29 | keep | Keep (Option A) |
| LS-30 | migrate (already one-time) | Delete-after **only** with account-min-version policy |
| LS-31 | keep pruning / migrate oath | Keep (oath→`"S00"` simplification anytime) |
| LS-32 | keep | Keep |
| LS-33 | delete | **Delete now** |
| LS-34, LS-35 | keep | Keep |
| LS-36, LS-37, LS-38 | migrate | Delete-after (all-open stamp) |
| LS-39 | migrate | Delete-after **pending HD-18 decision** (no lossless stamp) |
| LS-40 | keep (with note) | Keep + decide strip (HD-18) |
| LS-41 | migrate | Delete-after (same-string stamp) |
| LS-42 | keep | Keep |
| LS-43 | keep | Keep |
| LS-44, LS-45, LS-46 | migrate | Delete-after |
| LS-47, LS-48 | migrate | Delete-after, **except `removed_value` stays (§3.4.3)** |
| LS-49 | keep | Keep |
| LS-50, LS-51 | migrate | Delete-after |
| LS-52 | keep | Keep (evidence updated, §3.4.4) |
| LS-53 | keep | Keep |
| LS-54 | migrate | Delete-after **UI first** (S9–S11) |
| LS-55, LS-56 | keep | Keep (only `v>=8` gate retires) |
| LS-57, LS-58 | migrate | Delete-after (57 optional) |
| LS-59, LS-60, LS-61 | keep | Keep (LS-60 now evidence-backed, S19) |
| LS-62, LS-63, LS-64 | migrate | Delete-after |
| LS-65 | migrate | Delete-after only with LS-30 policy |
| LS-66 | keep umbrella | Keep |
| LS-67 | migrate | Delete-after (with LS-09) |
| LS-68, LS-69 | keep | Keep (LS-69 context now opened, §3.4.5) |
| LS-70 | migrate (docs) | Delete-after (docs only) |

## Appendix B — UNVERIFIED register (explicit)

- Whether any real player file of any version/format exists on any disk (no `user://` in the text copy).
  All existence claims in §1.3 are code-path reasoning.
- Exact ship dates for v3/v4 and for bazaar-blob-v1 / layout-v5 introduction (in-code comments only; no
  commit history opened). Dates in §1.2 are era markers, not release dates.
- Hand-copied legacy files in slots 2–6, hand-renamed last-run/abandoned files loaded as saves.
- Exact deletable LOC and all person-day estimates in §5 (no velocity or diff data opened).
- Release cadence and install base (affects skip-risk in §2.7/§5.2).
- Godot mtime-setting API for autosave preservation (§2.1.4) — no opened code proves an in-engine setter.
- `test_layout_v2.gd` / `test_crafting_v3_legacy.gd` bodies (not opened in this study; layout-v2 behaviour
  cited via `game.gd:178-180` and `run_all.gd:79-82` instead).
- Run-v3 gen1/gen2 saved-map fixtures (none opened; §4.1 gap).
- Whether `supporters_v1` has consumers beyond those cited in S25 (`bodies.gd:113-115` opened via grep line
  only — the grep result is the evidence; file range not opened). Classification as Keep does not depend on it:
  the modifier is stamped for new runs (`game.gd:344-345`, opened) and read somewhere in scripts (S25).

REPORT COMPLETE
