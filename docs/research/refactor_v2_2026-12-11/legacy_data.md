# RuneCraft legacy data / text / asset audit

| ID | Area | Finding (short) | Verdict | Risk if deleted/applied wrongly |
|---|---|---|---|---|
| LD-D01 | data | `data/prop_meta.json` whole file, no loader | delete | none (saves never read it) |
| LD-D02 | data | `merchants_v3.json`: `catalogue`, `line_stock`, `merchant.*` except `types` | delete | none (cfg not in saves) |
| LD-D03 | data | `merchants_v4.json`: `rune_price_decay_keep`, `professions.*.fallback_stall` | delete | none |
| LD-D04 | data | `merchants_v1.json`: `consignment_stone_budget`, `recruitment.rule`, `archetypes.*.icon`, `artifact_keeper.recruitable` | delete | none |
| LD-D05 | data | `towers_v1.json`: `passive_tier_weights`, `passive_pack_mana` | delete | none; keep `passives`/`classes`/`rarities` (pre-v12 migration) |
| LD-D06 | data | `shop_v1.json`: `prices.passive_base/tower_base/body_mult/currency/base_tower_buys`, `inventory.size` | delete | none; keep `prices.passive_mult` (byte-sensitive migration) |
| LD-D07 | data | `artifacts_v1.json` top-level `rarity_weights` | delete | none |
| LD-D08 | data | `world_v1.json` `fog.towers_target_explored_only` | delete | none (generator never reads `fog`) |
| LD-D09 | data | `run_v3.json` top-level `curses` | delete | none |
| LD-D10 | data | `quality_v1.json`: `ranks`, `grade_labels`, `small_merchant_markup_range`, `merchant_meta` | delete | none |
| LD-D11 | data | `unlocks_v1.json`: `categories`, `pool_focus` | delete | none |
| LD-D12 | data | `meta/meta_rules_v1.json`: `policy`, `stats` defs; `currency` test-only | delete / migrate | none runtime |
| LD-D13 | data | `meta/meta_registry_v1.json`: `statuses`, `bypass_rule`; `totals` tool-only | delete / migrate | none for saves |
| LD-D14 | data | `audio/audio_candidates_dev.json` duplicated `tokens` block | delete | none |
| LD-D15 | data | `rune_mechanics_v1.json`: `craft_ui`; `graft_everywhere` doc-only | delete (+writer edit) | low (hash receipts churn) |
| LD-D16 | data | minor dead keys: `tower_bodies_v2.combine.*`, `neutral_body`; `support_projections.roles/default_mode`; `faith_tree_v1.layout` | delete / delete-with-tool | low |
| LD-D17 | data/export | `export_presets.cfg` include filter omits `data/meta/*.json` | UNVERIFIED — verify exporter output, do not delete data | high if filter is restrictive in real export |
| LD-L01–L40 | locale `ui` | 40 dead-key groups, ≈290 keys (`en.json` + `tr.json` same lines) | delete (both files, paired) | none per group; update named tests/writers |
| LD-LV01–V12 | locale `ui` | dynamically-built key families that exact-grep cannot prove dead | keep (UNVERIFIED per key) | deleting would break fallback/dynamic paths |
| LD-A-G1 | assets | fonts NotoSans-Medium/Bold, NotoSerifDisplay-Bold | delete | none runtime |
| LD-A-G2 | assets | `rune_renders_sheet.png`, `rune_wind_renders_sheet.png` | delete (or move to production) | none |
| LD-A-G3 | assets | 6 Penpot button faces (`*_penpot.png`) | delete | none |
| LD-A-G4 | assets | btn13 (10) + coin (3) skins, dead loader `ui/skin.gd:155-166` | delete | none |
| LD-A-G5 | assets | hud8/panel8/panel9/panel13 legacy PNGs (10), superseded by rune kit | delete | low |
| LD-A-G6 | assets | `slot5_*` states except `normal` (8) | delete | none |
| LD-A-G7 | assets | slot15/passive15/medallion15/gem15/seat15 set (31) | delete | none; update static-scan allowlist |
| LD-A-G8 | assets | moss13/14/15/16 sprites (39), test-only | delete with test, or keep together | test-only |
| LD-A-G9 | assets | singleton legacy UI (8) | delete | none |
| LD-A-G10 | assets | NINE-table-only names (7) | delete | none |
| LD-A-G11 | assets | removed-ability icons wave/push/backflow/heal_suppression (4) | delete | none (70-id set checked) |
| LD-A-G12 | assets | `icon_pa_echo.png` | delete | none |
| LD-A-G13 | assets | boss-variant enemy UI portraits (4) | delete (GLBs keep) | none |
| LD-A-G14 | assets | legacy chest UI except supply/merchant/sealed (15) | delete | none |
| LD-A-G15 | assets | legacy stall portraits (5) | delete | none |
| LD-A-G16 | assets | body portraits g2–g5 (112) + receipt, factory sources | migrate to `production/` | medium (factory regen) |
| LD-A-G17 | assets | rune-kit buttons/tabs/speed except `icon-prev` (62) | delete | none |
| LD-A-G18 | assets | rune-kit misc orphans (34) | delete | none |
| LD-A-G19 | assets | f2d `*@2x.png` (≈1,097), runtime reads scale `"1"` only | delete via exporter change | none vs current runtime |
| LD-A-G20 | assets | f2d 96px `portrait.body*` (280, overlaps G19) | delete via exporter change | none |
| LD-A-G21 | assets | f2d `render.stall84` (10) | delete via exporter change | none |
| LD-A-G22 | assets | gatekeeper unused textures (36) | delete | none |
| LD-A-G23 | assets | v3 prop `.export.json` sidecars (18) | migrate to `production/` | low |
| LD-A-G24 | assets | receipt JSONs in assets tree (5 files) | migrate to `production/` | low |
| LD-A-G25 | assets | chest `_full` GLBs (18), pipeline-only | migrate to `production/` | medium (f2d regen source — do not plain-delete) |
| LD-A-G26 | assets | `vfx_packs` non-scene: `preview.png` delete; pack-internal textures/ptex UNVERIFIED | mixed | medium if scene-internal refs exist |
| LD-A-G27 | assets | audio candidates for removed abilities (16 files) | UNVERIFIED — keep | unknown event reachability |
| LD-A-G28 | assets | meta-driven GLB parts (`_gems/_halo/_sparks/_idle`, structures/chests parts) | keep (UNVERIFIED per file) | deleting would break meta-loaded models |
| LD-A-G29 | assets | 7 meadow deco never placed but enumerated/warmed | keep (placement decision separate) | none |
| LD-A-G30 | assets | remaining f2d 1x (≈1,098) | keep (UNVERIFIED per file) | unknown |
| LD-S01 | shaders | `shaders/vfx/vfx_area_relief.gdshader` never loaded | delete | low |
| LD-S02 | shaders | `res://vfx_packs/…` PackFX references; tree absent in text copy only | UNVERIFIED — keep runtime refs, verify real tree | high if refs removed while packs exist in real tree |
| LD-S03 | shaders | `production/runes/post_fx/runecraft_post.gdshader` duplicate, never loaded by path | UNVERIFIED | low–medium (divergence unknown) |
| LD-S04 | `.uid`/`.import` | 0 `.uid` in text copy; 40 `.import` under `production/vfx/packs/raw/` with sources stripped here | UNVERIFIED — real-tree sibling check required before any deletion | deleting `.import` in real tree forces reimport churn |

## Method, scope and text-copy limits (read first)

Documents read in full at the start: `game/CLAUDE.md:1-67`, `game/AGENTS.md:1-95`,
`game/docs/CODEMAP.md:1-303` (truncated listing, used only as a map, never as
evidence of use), `game/docs/DECISIONS.md:1-565` (binding; later sections cited
only where opened by search). Binding save constraint used throughout:
saves regenerate maps from seed + `campaign.run.modifiers`
(`scripts/save_system.gd:156-162` per data audit; `game/CLAUDE.md:53-55`), so a
key is only called deletable if no generator/loader reads it on the
regeneration path. Keys that exist only to validate/migrate old saves are
**keep**, even with no live producer.

Text-copy limits that cap several verdicts (verified, not assumed):

- `game/assets/`, `game/fonts/`, `game/vfx_packs/` do not exist in this copy
  (directory reads return “File not found”); binary assets are known only from
  `inventory/assets_files.txt` (5,214 lines, last line
  `inventory/assets_files.txt:5214` — opened). Meta JSONs under `assets/`
  (`bodies_meta.json`, `chests_meta.json`, `structures_meta.json`,
  `f2d/manifest.json`) are therefore unenumerable here.
- All `.uid` files and all `.gdignore` files are stripped from this copy
  (glob `**/*.uid` → 0, also `hidden=true`; glob `**/.gdignore` → 0), yet both
  are tracked in the real tree (`inventory/git_tracked.txt:2417`
  `production/.gdignore`, `:3951+` `scripts/*.gd.uid`). “Absent here” is never
  used below as proof of absence in the real tree.
- PNG/GLB/TTF binaries are stripped everywhere, so a `.import` whose source
  PNG is missing *here* is not proven orphaned in the real tree (LD-S04).
- No shell/Python execution was available; all searches are `grep`/`glob`/`read`
  with pattern + directories + result stated per finding. A finding is
  **delete** only where (a) exact-name grep over the stated dirs returns only
  locale/data/tool/test hits named in the row, and (b) dynamic-construction
  greps show no covering site. Everything else is **UNVERIFIED/keep**.

Search universes used repeatedly below (abbreviated): `SCRIPTS` =
`game/scripts/`, `UI` = `game/ui/`, `DATA` = `game/data/`, `TESTS` =
`game/tests/`, `TOOLS` = `game/tools/`, `RULES` = `game/rules/`,
`PROD` = `game/production/**/*.py|gd`. Whole-tree greps include
`.agent-cache/` and `session-*.md` noise; those hits are discounted explicitly
where they occur and never counted as runtime use.

Loader infrastructure verified directly: `scripts/data_override.gd:13-33`
(`load_json`, overlay merge, 2-segment `data/` targets at `:29`);
`ui/i18n.gd:29-36` (`load_lang`, `_ui = data.ui`), `:47-71` (`t()`, missing →
key itself at `:50`), `:74-77` (`has()`); `game/project.godot:8` main scene
`res://ui/meta_menu.tscn`, `:19` runtime-assets plugin; `game/main.tscn:3`
only `scripts/game.gd`. Runtime data loads verified by grep
`data/[a-z_0-9/]+\.json` in `SCRIPTS` (90 matches), `UI` (4), `RULES` (15):
every `data/*.json` file from the glob `data/**/*.json` (38 files) has a
loader except `data/prop_meta.json` (LD-D01) and the test/tool-only
`data/vfx_coverage_v1.json` (kept, LD-D notes).

---

## 1. Data files and keys (`data/*.json`)

Per-file verdicts (loader evidence file:line as opened/grepped in audit;
“keep” = runtime, python, tool/test oracle or save-migration surface):

| file | loader evidence | verdict |
|---|---|---|
| `data/world_v1.json` | `scripts/world/world_rules.gd:7`; `cfg.*` in world gen/runtime | keep (except LD-D08) |
| `data/vfx_styles_v1.json` | `scripts/vfx/vfx_styles.gd:5,14`; `scripts/vfx.gd:1059` (`movers`) | keep |
| `data/vfx_packfx_v1.json` | `scripts/vfx/vfx_packfx.gd:15,33-34` (`reg = parsed.get("fx", {})`) | keep (per-id UNVERIFIED) |
| `data/vfx_flipbooks_v1.json` | `scripts/vfx/vfx_styles.gd:71-73` | keep (per-id UNVERIFIED) |
| `data/vfx_coverage_v1.json` | 0 hits in `SCRIPTS/`, `UI/`; `tests/test_vfx_system.gd:32`; `tools/vfx_coverage_matrix.py:44` | keep (test/tool oracle, not runtime) |
| `data/unlocks_v1.json` | `scripts/unlocks.gd:15`; `scripts/meta/account.gd:390` | keep (except LD-D11) |
| `data/tutorial_v1.json` | `scripts/tutorial_world.gd:3,7`; `scripts/game.gd:331,435-439`; `scripts/tutorial.gd:28` | keep |
| `data/towers_v1.json` | `scripts/towers.gd:12`; migration `scripts/towers.gd:3-5,59` | keep (except LD-D05) |
| `data/tower_bodies_v2.json` | `scripts/bodies.gd:16,33`; `legacy_class_map` `scripts/save_system.gd:670` | keep (except LD-D16) |
| `data/supporter_bodies_v1.json` | `scripts/support/support_data.gd:13,25`; `scripts/bodies.gd:42-54` | keep |
| `data/support_projections_v1.json` | `scripts/support/support_data.gd:14,31`; `rules/python/resolver.py:35` | keep (except LD-D16) |
| `data/structures_v1.json` | `scripts/structures.gd:19`; `scripts/world/world_gen.gd:1947`; `scripts/rune_lib.gd:32` | keep (generator input — save-compat) |
| `data/shop_v1.json` | `scripts/packs.gd:11`; `scripts/game.gd:48-53` | keep (except LD-D06) |
| `data/rune_mechanics_v1.json` | `scripts/game.gd:279`; `scripts/rune_lib.gd:28`; `rules/python/resolver.py:21` | keep (except LD-D15) |
| `data/rune_colors_v4.json` | `scripts/game.gd:280`; `ui/rune_icon.gd:146` | keep |
| `data/run_v3.json` | `scripts/run_v3.gd:6,12-17` | keep (except LD-D09) |
| `data/quality_v1.json` | `scripts/quality.gd:11,19`; `rules/python/quality.py:32` | keep (except LD-D10) |
| `data/prop_meta.json` | no loader (LD-D01) | **delete file** |
| `data/merchants_v4.json` | `scripts/bazaar_v3.gd:5,614-617` | keep (except LD-D03) |
| `data/merchants_v3.json` | `scripts/bazaar_v3.gd:4,37-41` | keep (except LD-D02) |
| `data/merchants_v1.json` | `scripts/merchant_pools.gd:10`; `scripts/merchants.gd:146` | keep (except LD-D04; **not superseded** — see LD-D02 note) |
| `data/map_v3.json` | `scripts/world/strip_gen.gd:10,33` | keep (v3 generator — save-compat) |
| `data/keywords_v1.json` | `ui/keyword_text.gd:198,247,276` | keep |
| `data/events_v1.json` | `scripts/events.gd:7,48` | keep |
| `data/curated_builds_v1.json` | `scripts/structures.gd:24-25` | keep |
| `data/camps_v2.json` | `scripts/world/wave_director.gd:3,8`; `scripts/camp_threat.gd:99` | keep |
| `data/biomes_v3.json` | `scripts/run_v3.gd:7,386-398` | keep |
| `data/artifacts_v1.json` | `scripts/artifacts.gd:24`; `scripts/artifact_effects.gd:3` | keep (except LD-D07) |
| `data/artifacts_v3.json` | `scripts/v3_artifacts.gd:5,10-14`; merged `scripts/artifacts.gd:25-27` | keep |
| `data/ui/ui_tokens_v1.json` | `ui/tokens.gd:5,50-55` (dynamic dotted ids) | keep (per-key UNVERIFIED) |
| `data/meta/*.json` (6 files) | `scripts/meta/tree_engine.gd:19`; `scripts/meta/progression.gd:11-12`; `scripts/meta/account.gd:20`; `scripts/meta/spec_effects.gd:17`; `scripts/meta/faith_tree.gd:8` | keep (except LD-D12/D13) |
| `data/audio/audio_events_v1.json` | `scripts/audio/audio_director.gd:4,80-82` | keep |
| `data/audio/audio_candidates_dev.json` | `scripts/audio/audio_director.gd:5,6,113,165` (default-on) | keep `events` (except LD-D14) |

Supersession check (merchants/artifacts/trees): **not superseded.**
`scripts/bazaar_v3.gd:15` `LEGACY_TYPES`, `:37-41` v3 `cfg()`, `:614-617` v4
`config()` — v3 runs load both v3 (prices) and v4 (professions/castle);
classic runs use `scripts/merchant_pools.gd:10` (v1). Deleting any of
v1/v3/v4 breaks a live path. Likewise `artifacts.gd:25-27` merges v3 rows
into the v1 catalogue, and classic grace/spec trees remain the non-v3 path
while `faith_tree` serves v3.

### Data findings

| id | what | where | evidence (exact search) | verdict | exact change | risk | tests |
|---|---|---|---|---|---|---|---|
| LD-D01 | `prop_meta.json`: 53 entries, all `{"cx":0.0,"cz":0.0}` | `data/prop_meta.json:2-213` (opened 1–214) | grep `prop_meta` → `SCRIPTS` 0, `UI` 0, `TESTS` 0, `RULES` 0, `PROD` 0; `TOOLS` 1 hit `tools/graft_control.gd:157` sha256 list (`:158` hashes it, never parses). Footprints hardcoded `scripts/map_gen.gd:25-40` (per audit). | delete | `rm data/prop_meta.json`; remove `"res://data/prop_meta.json"` from `tools/graft_control.gd:157` | none for saves (regeneration via map_gen/save_system, never this file) | `bash tests/run.sh` (world/save); `python3 tools/balance_audit.py` |
| LD-D02 | `merchants_v3`: `catalogue` (start_count/base_capacity/…), `line_stock`, `merchant.*` except `types` | `data/merchants_v3.json:4-25` (opened 1–40), `:214-238` | grep `start_count\|base_capacity\|…\|line_stock` → `SCRIPTS` 0, `UI` 0, `TOOLS` 0, `RULES` 0; `TESTS` only unrelated local (`tests/test_artifacts_v2b.gd:534`, per audit). Own check: grep `catalogue\|line_stock` in `scripts/bazaar_v3.gd` → only `catalogue()` func `:717` + comment `:725`, never `cfg().catalogue`. Live v3 keys: `prices/pack_curses/showcase` (`scripts/bazaar_v3.gd:109,161,185,320,437,1113,1342`); capacity from v4 (`:702`). | delete | Remove `catalogue`, `line_stock`, `merchant.*` except `types` from `data/merchants_v3.json`; if `types` also dropped, migrate `tests/python/test_faith_tree.py:190-196` to `LEGACY_TYPES` (`scripts/bazaar_v3.gd:15`) | none (cfg re-derived on load; prices in kept blocks + v4) | `test_run_v3_flow`, `test_pack_bands`, `tests/python/test_faith_tree.py`, `bash tests/run.sh` |
| LD-D03 | `merchants_v4`: `rune_price_decay_keep`, `professions.*.fallback_stall` ×7 | `data/merchants_v4.json:4,49,55,66,78,84,94,100` | grep `fallback_stall` → `SCRIPTS/UI/TESTS/TOOLS/RULES/PROD` 0. Own grep `fallback_stall\|rune_price_decay_keep` in `SCRIPTS` → only `scripts/economy.gd:34,95`, whose `_shop()` is `game.spec.economy.shop` merged with `camps_v2.economy` (`scripts/economy.gd:28-38`, opened) — not merchants_v4; under v3 decay is off (`scripts/economy.gd:93-94`). | delete | Remove both keys from `data/merchants_v4.json` | none | `test_run_v3_flow`, `test_v3_stats` |
| LD-D04 | `merchants_v1`: `consignment_stone_budget`, `recruitment.rule`, `archetypes.*.icon`, `artifact_keeper.recruitable` | `data/merchants_v1.json:8,5,12,40,185` | grep `recruitable\|consignment_stone_budget` → `SCRIPTS/UI/TOOLS` 0 (TESTS: frozen fixture only). `recruitment` in `SCRIPTS` = `scripts/merchants.gd:146` (`recruitment.stones` only). `.icon`/`get("icon")` on merchants/pools code = 0 (panel icon hardcoded, identity via `name_key`). | delete | Remove the four items; keep `recruitment.stones`, `archetypes.*.name_key/catalogue` | none (blob checks validate save state, not cfg) | `test_merchant_pools`, `test_merchants` |
| LD-D05 | `towers_v1`: `passive_tier_weights`, `passive_pack_mana` | `data/towers_v1.json:132-139` (opened 121–160) | grep `passive_tier_weights\|passive_pack_mana` → `SCRIPTS/UI/TESTS/TOOLS/RULES/PROD` 0. `passive_combine_mana:140` is tool-only (`tools/persona_bot.gd:432,446` per audit) — keep. `passives/classes/rarities` read by `scripts/towers.gd:59,115,124-129` (opened): pre-v12 migration + sim rolls. | delete | Remove the two keys; update note at `data/towers_v1.json:3` | none (refund uses shop prices, not these) | `test_towers`, `test_save`, `test_merchants` |
| LD-D06 | `shop_v1`: `prices.passive_base`, `prices.tower_base`, `prices.body_mult`, `prices.currency`, `prices.base_tower_buys`, `inventory.size` | `data/shop_v1.json:121-122,130-135,186` (opened 119–190) | grep `"passive_base"\|"tower_base"\|"base_tower_buys"\|prices\.body_mult` in `SCRIPTS` → only `scripts/bazaar_v3.gd:879`, where `prices` is merchants_v3 (`data/merchants_v3.json:27` `body_mult`, opened 1–40) — not shop. `prices.currency\|base_tower_buys` in `SCRIPTS` 0. Inventory size read only as `.unlocked` (`scripts/game.gd:51`); size is const 24 (`scripts/game.gd:44` per audit). | delete (keep `prices.passive_mult`) | Remove the six subkeys. **Keep** `prices.passive_mult:136` + note `:137`: byte-sensitive pre-v12 refund (`scripts/save_codec.gd:655-657`, `scripts/save_system.gd:673-688` per audit) and `tools/structure_value.py:110` indexes it directly | none for saves if `passive_mult` kept; deleting it without hardcoding 1.0 in codec+tool changes refunds | `test_packs`, `test_merchants`, `test_save`, `tests/python/test_balance_tools.py:102` |
| LD-D07 | `artifacts_v1` top-level `rarity_weights` | `data/artifacts_v1.json:5-10` | grep `data().rarity_weights\|get("rarity_weights")` in `SCRIPTS` → `scripts/towers.gd:35` (towers file) + bazaar pack defs only. Live artifact weights: `sources.*.weights/by_depth` (`scripts/artifacts.gd:198-213` per audit); `slots:4` live (`:41,628`). | delete | Remove top-level `rarity_weights` from `data/artifacts_v1.json` | none (rolls stored in save blob) | `test_relic_capacity`, artifact suites |
| LD-D08 | `world_v1` `fog.towers_target_explored_only` | `data/world_v1.json:46-48` (opened 40–59) | Own grep `towers_target_explored_only` in `SCRIPTS` → **No matches**. Audit: `UI/TOOLS/RULES/PROD` 0, TESTS frozen fixture only; behaviour hardcoded `scripts/tower.gd:564,879` (`cell_visible`). Generator reads `size/apron/entry/...`, never `fog`. | delete | Remove `fog` block from `data/world_v1.json` | none — not a generator change (CLAUDE save rule untouched) | `tests/world/validate_worlds.gd`, `test_save` |
| LD-D09 | `run_v3` top-level `curses` | `data/run_v3.json:321-324` | grep `pack_chance` → `SCRIPTS/UI/TESTS/TOOLS` 0; `cfg().curses` in `SCRIPTS` 0; `"curses"` in `RULES` 0. Live curse data: `merchants_v3.pack_curses` (`scripts/bazaar_v3.gd:161-163,110,425`). | delete | Remove top-level `curses` from `data/run_v3.json` | none (applied curses live in save ledger) | `test_run_v3_flow` |
| LD-D10 | `quality_v1`: `ranks`, `grade_labels`, `small_merchant_markup_range`, `merchant_meta` | `data/quality_v1.json:5-18` (opened 1–20), `:257-260,329-333` | grep `small_merchant_markup_range\|merchant_meta\|join_cost_stones\|max_active_merchants` → `SCRIPTS/UI/TESTS/TOOLS/RULES/PROD` 0; `grade_labels` → `SCRIPTS/UI/TOOLS` 0. Ranks hardcoded (`scripts/quality.gd:12`, `rules/python/quality.py:35` per audit). `merchant_meta.join_cost_stones=150` conflicts with live `merchants_v1.recruitment.stones=48` (`scripts/merchants.gd:146`). | delete | Remove the four keys from `data/quality_v1.json` (move doc strings to docs if wanted) | none (parity reads other keys) | `test_vn3_quality`, `tests/python/test_vn3_odds.py` |
| LD-D11 | `unlocks_v1`: `categories`, `pool_focus` | `data/unlocks_v1.json:34-51` (opened 1–53) | grep `pool_focus\|max_families\|owned_weight` → `SCRIPTS/UI/TESTS/TOOLS/RULES/PROD` 0. `scripts/unlocks.gd` reads only `data().start` (`:60,73-93` per audit). | delete | Remove `categories` + `pool_focus` from `data/unlocks_v1.json` | none (snapshots store applied fields) | `--only unlock`, meta suites |
| LD-D12 | `meta_rules_v1`: `policy`, `stats` definitions, `currency` | `data/meta/meta_rules_v1.json:4-8,9-29,30-62` | grep `playable_statuses\|waive_unready_parents\|dev_overlay_waives\|purchasable_statuses` → `SCRIPTS/TOOLS/TESTS` 0. Stat names hardcoded (`scripts/meta/account.gd:21-22,90-91` per audit); account reads only `spec/spec_capacity/profiles/rewards` (`:302,436,477-500`, `scripts/meta/meta_rewards.gd:33`). `currency.id` test-only (`tests/python/test_trees_v3.py:177`). `grade_gates:63+` is generator-only — **keep**. | delete / migrate | Remove `policy` + `stats`; migrate `currency` assertion into test or keep 5-line block test-only | none runtime | `tests/python/test_trees_v3.py`, `test_meta_account` |
| LD-D13 | `meta_registry_v1`: `statuses`, `bypass_rule`; `totals` tool-only | `data/meta/meta_registry_v1.json:4-10,11-33` | grep `bypass_rule` → `SCRIPTS/TOOLS/TESTS` 0. `totals` read only by `tools/meta/hrp_sim.py:36,112,152-153`. Runtime reads `nodes` only (`scripts/meta/spec_effects.gd:31-35`; python `rules/python/sim.py:258-262`). | delete / migrate | Remove `statuses`+`bypass_rule`; either keep `totals` or recompute it in `hrp_sim.py` from `nodes` then remove | none for saves (legacy builds read `nodes`) | `test_trees_v3.py`, `test_spec_v3_effects` |
| LD-D14 | `audio_candidates_dev`: duplicated `tokens` block | `data/audio/audio_candidates_dev.json:3-~218` | Director reads tokens only from events registry (`scripts/audio/audio_director.gd:80-82`, opened) and candidates only via `.get("events")` (`:165`). grep `audio_candidates` → `TOOLS` 0, `PROD` 0. File is default-on dev (`:6,113`) and export-excluded (`export_presets.cfg:10`, opened). | delete | Remove `tokens` block; keep `events` | none | `tests/test_audio_director.gd:130,144` |
| LD-D15 | `rune_mechanics_v1`: `craft_ui`; `graft_everywhere` doc-only | `data/rune_mechanics_v1.json:646` (own grep: 1 hit), `:5229-5232`; `balance:5215-5228` keep (python/tool live) | grep `"craft_ui"` → `SCRIPTS/UI/TOOLS/RULES` 0 (TESTS frozen fixtures). `graft_everywhere` → `SCRIPTS/RULES` 0 but `tools/vnext/build_spec.py:779-781` rewrites it unconditionally (per audit) — deletion without writer edit resurrects it. Neither key reaches compiler (`scripts/rune_lib.gd` / `rules/python/resolver.py` ignore unknown top keys). | delete (+writer) | Remove `craft_ui`; remove `graft_everywhere` **and** its rewrite in `tools/vnext/build_spec.py:779-781`, or keep as doc marker | low (spec hash in probe receipts churns; fixtures are copies) | compiler parity: `bash tests/python/run.sh`, `bash tests/run.sh` |
| LD-D16 | minor dead keys: `tower_bodies_v2.combine.same_body_same_grade`+`neutral_body`; `support_projections.roles`+`default_mode`; `faith_tree_v1.layout` | `data/tower_bodies_v2.json:13-16`; `data/support_projections_v1.json:5-16,21`; `data/meta/faith_tree_v1.json:5-14` | grep `neutral_body\|same_body_same_grade` → `SCRIPTS/TESTS/TOOLS` 0 (neutral hardcoded `""`, `scripts/bodies.gd:59` per audit). grep `default_mode\|proj().roles` → `SCRIPTS/TESTS/TOOLS` 0. grep `node_radius\|label_size\|label_gap` in `ui/faith_tree_view.gd`+`scripts/meta/faith_tree.gd` → 0; layout written by `tools/faith_tree_build.py:220`. | delete (first two); delete-with-tool (layout) | Remove first two groups; for `layout`, remove key + writer lines in `faith_tree_build.py:220` or keep | low | body/support suites, `tests/python/test_faith_tree.py` |
| LD-D17 | export include filter omits `data/meta/*.json` | `export_presets.cfg:9-10` (opened 1–17): include = `assets/*,fonts/*,data/*.json,data/ui/*.json,data/audio/audio_events_v1.json,scripts/locale/*.json,…`; exclude includes `data/audio/audio_candidates_dev.json` | No runtime grep can decide Godot filter semantics from this copy (no exporter run). `data/meta/*.json` files **are** loaded at runtime (`scripts/meta/tree_engine.gd:19`, `scripts/meta/account.gd:20`, `scripts/meta/progression.gd:11-12`, `scripts/meta/spec_effects.gd:17`, `scripts/meta/faith_tree.gd:8`). | UNVERIFIED — keep all data files | Verify on a real export: list PCK contents for `data/meta/*.json`. If absent, add `data/meta/*.json` to include_filter `:9`. Do **not** delete meta files on filter suspicion | high if filter is restrictive (missing files → null JSON → crash); none if `all_resources` already includes them | exporter PCK listing + `tools/import_check.sh` + smoke run of exported binary |

UNVERIFIED data keys (do not delete on name suspicion): `ui_tokens_v1` per-key
(dynamic dotted ids via `ui/tokens.gd:13-63`; generated by
`tools/asset_factory_2d/exporters/godot_tokens.py:44` — fix factory spec, not
the JSON); `vfx_packfx_v1`/`vfx_flipbooks_v1`/`vfx_styles_v1` per-id (ids are
string values inside recipes; collector `tests/test_vfx_pack_usage.gd:23-49`
counts referenced ids); compiler-shaped dicts in `rune_mechanics_v1`,
`support_projections.operators`, `structures_v1`, `camps_v2`, `events_v1`
(generic iteration both engines); `towers_v1.passives` rows and
`shop_v1.prices.passive_mult` (migration-only, keep — LD-D05/D06);
`data_override` external overlays (`scripts/data_override.gd:29`) not in-tree
cannot be ruled out for any top-level key.

---

## 2. Locale `ui` keys (`scripts/locale/en.json` + `tr.json`)

Mechanism (opened): `ui/i18n.gd:29-36` loads `res://scripts/locale/%s.json`
(`:30`), `_ui = data.ui` (`:32-33`); `t()` at `:47-71` returns the key itself
when missing (`:50`) and substitutes `{name}` placeholders (`:69-70`);
`has()` at `:74-77`; `artifact_*_desc/_short` params auto-filled `:52-68`.
Both files: `ui` object at `en.json:982` / `tr.json:982` through `:3862`
(opened EN 982–3863 in sections; TR spot-opened `1370-1409`, `3115-3164`,
`3855-3863` — same keys at same lines). Parity enforced by
`tests/test_locale.gd:37,48` (per audit). **No EN/TR asymmetry found.**
Paired deletion tool noted per audit: `tools/locale_put.py:7` (`--delete`).

Dynamic construction is extensive (verified sites include
`ui/camp_inspector.gd:227,247,295,366,372`, `ui/merchant_skin.gd:21,29,103,134,158,169`,
`ui/intro_card.gd:111,115,122,126,129`, `ui/hud.gd:430` `"v8_tab_"+key`,
`scripts/structures.gd:255-256,289,296,397,652,659,662,838,1358,1392-1393,1592`,
`scripts/events.gd:1441,1545,1564,1572,1594,1605,1607,1626,1641`,
`scripts/meta/tree_text.gd:19,38,61,64,67-82,98,112,114,134-137`,
`scripts/enemy_info.gd:12,81-95`, `ui/faith_tree_view.gd:532,534`,
`ui/tutorial/narrator_panel.gd:73-75`). Each delete group below was checked
against **both** an exact-string grep (whole tree) **and** the absence of a
covering dynamic site; groups a dynamic site could reach are moved to
UNVERIFIED (LD-LV01–V12) instead of being called dead.

Conventions: “where” = `en.json:N` and `tr.json:N` (same line, spot-verified;
full parity is test-enforced). “Exact grep” = quoted key over whole `game/`
tree; result “locales only” = 2 hits (EN+TR). Global test after any row:
`tests/test_locale.gd:48` parity + `tests/test_i18n.gd`.

### Locale delete groups (≈290 keys)

| id | what (keys) | where (en=json=tr) | evidence (exact search) | verdict | exact change | risk | tests |
|---|---|---|---|---|---|---|---|
| LD-L01 | `merchant_recruit_price` | 1044 | Exact: locales only. Dynamic `"merchant_recruit_"+` in `SCRIPTS/UI` 0. Recruit button uses `merchant_join` (`ui/merchant_panel.gd:347,1680` per audit). | delete | Delete line 1044 both files | none | parity |
| LD-L02 | `summon_class_note` | 1191 | Exact: locales only; no dynamic site. Own grep (batch below) confirms. | delete | Delete 1191 both | none | parity |
| LD-L03 | `class_abbr_sharpshooter/volley/siege/nova/focus/trapper` (6) | 1193,1196,1199,1202,1205,1208 | Stem `class_abbr_` whole tree: 12 hits = 6 EN + 6 TR only (own grep). `"class_"+tower` sites cannot produce `class_abbr_*`. | delete | Delete 6 lines both files | none | parity |
| LD-L04 | `body_use`, `body_tip_inv` | 1254, 1256 | `body_use`: only `tests/test_playtest_1209_ui.gd:49` absence assertion + docs note. `body_tip_inv`: locales only. No runtime `.t()`. | delete | Delete both lines both files | none (test still passes: fallback literal never in tips) | `test_playtest_1209_ui`, parity |
| LD-L05 | `grace_eff_*` (11: family/body/rune_grade/body_grade/graft_depth/body_rarity/artifacts/artifact_slots/artifact_rarity/rune_research/merchant_relic_dealer) | 1393–1403 (opened EN+TR) | Stem whole tree: locales + `tests/test_meta_run_end.gd:10-12` KEYS only (own grep). `"grace_eff_"+` in `SCRIPTS/UI` 0. | delete | Delete 1393–1403 both; remove 11 strings from `tests/test_meta_run_end.gd:10-12` | none runtime | `test_meta_run_end`, parity |
| LD-L06 | `spec_points/valid/needs_review/repair/reset/invest/remove/take`, `spec_type_road/notable/keystone/origin` (12) | 1371–1382 (opened EN+TR) | Whole tree: locales only (`mm_spec:1370` is used — keep). `"spec_"+`/`"spec_type_"+` construction in `SCRIPTS/UI` 0. | delete | Delete 1371–1382 both | none | parity |
| LD-L07 | `oath_rune/tower/merchant/explorer/artifact` (5) | 1383–1387 (opened EN+TR) | `oath` in `UI` 0. `SCRIPTS` hits are oath **ids** (`data/meta/meta_rules_v1.json:300`, `scripts/meta/account.gd:451-481` per audit), never passed to `T.t`. | delete (locale keys only) | Delete 1383–1387 both; do **not** touch oath ids in data/code | low (future `T.t(oath_id)` would show id; no current caller) | `test_meta_run_end`, parity |
| LD-L08 | `spec_oath_prefix`, `spec_search_placeholder/hits`, `spec_reset_free`, `spec_legend_*` (6), `spec_tip_*` (7), `spec_sec_4_2…4_11` (10), `spec_sec_b1…b4` | 1931–1957, 2085–2088 | Stem grep `spec_search\|spec_legend\|spec_tip\|spec_sec_\|spec_oath\|spec_reset_free` whole tree: 62 hits = EN+TR only. Current UI uses `st3_*` (`ui/meta_trees_view.gd`, `scripts/meta/tree_text.gd`). | delete | Delete both ranges both files | none | parity |
| LD-L09 | `grace_unlock`, `grace_unlocks_sec/cost_sec/prereq_sec/exp_sec/next_sec`, `grace_state_owned/buyable/krp/exp/exp_short/planned/closed`, `grace_unlock_btn`, `grace_sec_3_1…3_8` (22) | 1392, 1910–1930 | Those stems whole tree: locales only; `grace_unlock` only in `tests/test_meta_run_end.gd:10` KEYS. `"grace_state_"+`/`"grace_sec_"` 0. Current view uses `st3_owned_/st3_pv_/st3_s_` (`ui/meta_trees_view.gd:498,531,553`). | delete | Delete 1392 + 1910–1930 both; remove `grace_unlock` from test KEYS | none | `test_meta_run_end`, parity |
| LD-L10 | `acc_spec`, `acc_buy_spec`, `acc_grace`, `acc_go_web`, `acc_plus_one`, `acc_maps_won` | 1418–1420, 1906, 1909, 3752 | Exact: locales (+ `tests/test_meta_run_end.gd:8` KEYS for first three). `acc_go_tree:1905` **is** used (`ui/meta_menu.gd:794,1097`) — keep. | delete | Delete listed lines both; remove 3 strings from test KEYS | none | parity, `test_meta_run_end` |
| LD-L11 | `details_by_rune`, `details_by_branch`, `details_sources` | 1846,1847,1849 | First two locales only; `details_sources` locales + `tests/test_vn3_damage_ui.gd:147` absence assertion. Runtime uses `details_by_ability` (`ui/tower_details.gd:314`). | delete | Delete 3 lines both | none (absence test still passes) | `test_vn3_damage_ui`, parity |
| LD-L12 | `dmg_panel_title`, `dmg_scope_wave`, `dmg_scope_run`, `dmg_tower_n` | 1830–1833 | `.t("dmg_…")` in `SCRIPTS/UI`: only `dmg_none`, `dmg_report_*`, `dmg_panel_title_wave/_last/_run` (`ui/damage_panel.gd:151` per audit). | delete | Delete 1830–1833 both | none | parity, damage UI tests |
| LD-L13 | `panel_expand/collapse`, `v8_wave`, `v8_contracts`, `v8_restock`, `v8_travel_footnote`, `v8_seconds`, `v8_armory_page`, `v8_pack_show/keep/pick`, `v8_stat_mechanic` | 1273,1274,1280,1282–1284,1288–1290,1295,1302,1781 | Exact whole tree: locales only. (`v8_need_more/bag_full/pack_open` are used — keep; tabs use `"v8_tab_"+key`, `ui/hud.gd:430`.) | delete | Delete listed lines both | none | parity, v8 tests |
| LD-L14 | `build`, `controls_help`, `empty_tower_hint`, `inventory`, `tab_craft`, `tab_menu`, `tab_towers` | 1071,1074,1093,1098,1157,1158,1265 | Exact: locales + unrelated identifiers (`wave_state=="build"`, `"inventory"` field keys). `.t("…")` literal in `SCRIPTS/UI` 0; `"tab_"+` 0 (only `"v8_tab_"+`). | delete | Delete 7 lines both | none | parity |
| LD-L15 | `msg_wave_cleared` | 1125 | Exact: locales + `wave_cleared` (different, used key `ui/hud.gd:869`). Notifications use `msg_wave_cleared_reward` (`scripts/game.gd:1196,1294`). | delete | Delete 1125 both | none | parity, campaign tests |
| LD-L16 | `tip_inspect`, `tip_inv_actions`, `tip_locked`, `tip_more`, `tip_shop` | 1163–1167 | Exact: locales (+ used `status_need_graft` hits — keep that key). `.t("tip_…")` in `UI` only `tip_alt/tip_ability_events/empty/locked/base_empty`. | delete | Delete 1163–1167 both | none | parity |
| LD-L17 | `pick_confirm` | 1217 | Exact: locales + `pick_defense_note` uses (keep). No `T.t("pick_confirm")`; ring uses `pick_title/cancel/fee/locked/returns`. | delete | Delete 1217 both | none | parity |
| LD-L18 | `camp_kind_mage/shielded/support/normal/fast/brute/boss` (7) | 997,998,1062–1066 | Stem `camp_kind_` whole tree: 14 hits = EN+TR only. No `"camp_kind_"+` (only `"camp_"+status`, `ui/camp_inspector.gd:372`). | delete | Delete 7 lines both | none | parity, enemy-camp tests |
| LD-L19 | `inspect_hp/armor/shield/speed/resist`, `inspect_statuses`, `inspect_none`, `inspect_support`, `inspect_support_buff` | 1006–1010,1017,1018,1021,1022 | Exact whole tree: 26 hits = EN+TR only. Labels built via `"inspect_l_"+key` (`ui/camp_inspector.gd:295`, keys at `:197`); no `"inspect_"+` site. | delete | Delete listed lines both | none | parity, inspect tests |
| LD-L20 | `camp_none/wave/wave_next/waves_left/total/next/sending/exhausted` (8) | 1053,1054,1055,1058,1060,1061,1067,1068 | Exact: locales only (22 hits). `"camp_"+status` exists but status enum is only waiting/attacking/destroyed (`scripts/enemy_camps.gd:57,210,482-483,523,567,585` per audit) — those three keys keep; sending/exhausted/etc. unreachable. Directed uses `director_camp_*`. | delete | Delete 8 lines both (keep `camp_waiting/attacking/destroyed`) | low (enum-based; new status would show key text) | parity, `test_enemy_camps` |
| LD-L21 | `merchant_leaves/singles/packs/tower_packs/rune_packs/open`, `merchant_currency_mana`, `merchant_no_effect`, `merchant_mint_btn`, `merchant_leave` | 1235–1240,1242,1264,1966,2610 | Exact: locales (+ tool shot-name string, not a lookup). Only literal currency construction is `merchant_currency_stones` (`ui/hud_towers.gd:37`); no `"merchant_currency_"+`. Mint button uses `merchant_mint_title/exchange`. | delete | Delete listed lines both | none | parity |
| LD-L22 | `merchant_recruit`, `merchant_restock_in` | 1308,1310 | Only non-locale hits: `T.has(...)` checks `tests/test_merchant_pools.gd:211`. Runtime recruit button: `merchant_join` (`ui/merchant_panel.gd:347,1680`). | delete | Delete both lines both; remove `T.has` clauses at `tests/test_merchant_pools.gd:211` | none runtime | `test_merchant_pools`, parity |
| LD-L23 | `merchant_keeper_leave` | 1715 | Only non-locale hit: `tests/test_artifacts_v2.gd:138` resolve-loop. Runtime uses `artifact_leave/decline` (`scripts/structures.gd:1349,1354`). | delete | Delete 1715 both; remove from test list | none | `test_artifacts_v2`, parity |
| LD-L24 | `pack_choose` | 1248 | Exact: locales only (pack stage uses `pack_discard*`/`pack_continue`, `v8_pack_summary`). | delete | Delete 1248 both | none | parity |
| LD-L25 | `armory`, `armory_full`, `tower_single_name` | 1266–1268 | Exact: locales + unrelated `"armory"` identifiers + tool reason string (`tools/progression/policy.gd:136`). `.t("armory…")` in `SCRIPTS/UI` 0. Card uses `tower_single_body` (keep). | delete | Delete 1266–1268 both | low (tool output would show raw reason string) | parity |
| LD-L26 | `structure_owned_stones`, `structure_cancel` | 1327,1337 | Exact whole tree: locales only. Confirm/cancel use `structure_confirm`/`close`. | delete | Delete both lines both | none | parity, structure tests |
| LD-L27 | `set_language_note`, `set_dev_mode_note` | 1148,1765 | `set_language_note`: locales only (settings rows pass no note, `ui/settings_view.gd:217`). `set_dev_mode_note`: locales + writer `tools/vnext/locale_vnext.py:727,734` only. | delete | Delete both lines both; remove from writer dicts or regen re-adds them | none | parity |
| LD-L28 | `body_class_stats`, `body_roll_stats`, `body_grafts`, `inspect_dps_help`, `inspect_mana_help` | 1723,1724,1726,1727,1728 | Exact whole tree: 12 hits = EN+TR only. Live tip path uses `body_stats*`/`body_total_stats`/`body_mechanic_*` (`ui/merchant_skin.gd:103,112-115,134-136`). | delete | Delete 5 lines both | none | parity, tooltip tests |
| LD-L29 | `body_mechanic_short_focus/bounce/split/echo/pierce/mark/aura/death_wave/traps/proximity/rhythm/slow_tile/disrupt/execute` (14) | 1796–1809 | Stem `body_mechanic_short` whole tree: locales + docs playtest note only. Only construction is `"body_mechanic_"+mech` (`ui/merchant_skin.gd:103`) — no `_short` variant. | delete | Delete 1796–1809 both | none | parity, `test_playtest_1209_ui` |
| LD-L30 | `details_rune/dot/echo/spread`, `details_rune_strike`, `details_cc`, `details_cc_push/times/count` (9) | 1841–1844,1877,1879–1882 | Exact batch: locales only (used `details_col_*` via array `ui/tower_details.gd:320` — keep those). | delete | Delete listed lines both | none | parity, damage UI tests |
| LD-L31 | `mm_back`, `mm_run_towers`, `mm_run_saved`, `pause_save_load` | 1413,2878,2879,2880 | Exact: locales only. Back buttons use `back` (`ui/meta_menu.gd:226`). | delete | Delete 4 lines both | none | parity |
| LD-L32 | `role_attacker`, `status_jolt`, `status_jolt_tip`, `support_missing_link` | 2484,2486,2487,2488 (opened EN 2400–2599) | Exact whole tree: locales only. `role_supporter:2485` **is** used (`ui/hud_tower_card.gd:307`) — keep. `jolt`/`missing_link` in `UI` 0. | delete | Delete 4 lines both (keep `role_supporter`) | none | parity |
| LD-L33 | `enemy_tip_weak`, `enemy_tip_strong`, `enemy_support_flat`, `enemy_support_shorten` | 2583,2584,2586,2587 (opened EN) | Exact: locales only. `enemy_support_desc:2585` covered by `enemy_<kind>_` prefix (`scripts/enemy_info.gd:81-95`) — keep desc. | delete | Delete 4 lines both (keep `enemy_support_desc`) | none | parity, enemy-info tests |
| LD-L34 | `ft_faith`, `ft_unlocks`, `ft_per_rank` | 3163,3168,3687 | Exact: locales + writer tools only (`tools/v3_faith_locale.py:59-60`, `tools/faith_tree_text_v3.py:250`). Runtime uses `ft_level/rights/rank/cost/...`. | delete | Delete 3 lines both; remove from writer dicts | none | parity |
| LD-L35 | `ft_stat_*` (46 keys: damage…wind_gather_radius + `ft_stat_resident_capacity`) | 3117–3162, 3765 (opened EN+TR 3115–3164) | Stem `ft_stat_` in `SCRIPTS`: locales only. In `UI` 0 (own grep: No matches). `TOOLS`: only generator `tools/v3_faith_locale.py:98` (`add["ft_stat_"+st]`). `TESTS` 0. No runtime `"ft_stat_"+`. | delete | Delete 3117–3162 + 3765 both; remove generation at `tools/v3_faith_locale.py:98` (+STAT table) | none runtime | parity |
| LD-L36 | `ev3_ev_*_line` (30 event lines: market_fire…blood_rite) | listed in audit U-36, e.g. 3256,3261,3266…3385 (opened EN 2600–3799) | grep `"line_key": "[^"]*_line"` in `data/events_v1.json` → **0** (all 50 `line_key` end `_story`). Runtime lookup `T.t(ev.line_key)` (`scripts/events.gd:173,1420`), never builds `_line`. | delete | Delete the 30 listed lines both files | none (events render `_story` text) | parity, `test_events_v3` |
| LD-L37 | `ev3_out_g3_rune/rare_artifact/stones_15/empty_chest`, `ev3_out_rift_1/2/3_safe/hurt` (10) | 3245–3254 | `ev3_out_` in `data/events_v1.json`: only indexed keys (`ev3_out_caravan_0_*`, `alchemist_1_*`, `deep_rift_*_*`, `cursed_treasure_1_*`, `deserter_secret_0_*`) — no generic/rift keys. Exact first-five: locales only. | delete | Delete 3245–3254 both | none | parity, `test_events_v3` |
| LD-L38 | `bz3_bazaar_title/showcase_title`, `bz3_merchant_smith/runesmith/packer/keeper`, `bz3_buy_once/open_trade/remove_line/bazaar_full/buy_once_only/already_in_bazaar/out_of_stock`, `bz3_exchange_cap`, `bz3_castle_full`, `bz3_pack_small/large/mega`, `bz3_pack_rune_small/large`, `bz3_cursed_card/maps`, `bz3_stock_left`, `bz3_stall_title` (24) | 3388–3400,3402,3404,3406–3412,3699,3713 | Two exact-quote whole-tree batches: locales only for all 24. **Keep** `bz3_castle_repair_name:3403` + `bz3_graft_coupon_name:3405` (kinds exist `scripts/bazaar_v3.gd:1223,1293-1295`, built by `"bz3_%s_name"` `ui/merchant_panel.gd:1630`). | delete | Delete listed lines both (keep 3403,3405) | none | parity, bazaar tests |
| LD-L39 | `v3_belt_start`, `v3_belt_run`, `v3_double_wave`, `v3_loading_plain` | 3193,3194,3200,3740 | Exact batch: locales only (`v3_new_mechanic`, `v3_loading_stage_*` used — keep). Double-wave button uses `v3_double_wave_tip` (`ui/hud_status.gd:254`). | delete | Delete 4 lines both | none | parity |
| LD-L40 | `sell_refund`, `start_now` | 1142,1151 | Exact: locales only in `SCRIPTS/UI/TESTS` (TOOLS: unrelated dict field `tools/player_session.gd:377`). Sell button formats manually (`ui/hud_tower_card.gd:350`). | delete | Delete both lines both | none | parity |

Own spot-verification for locale evidence (this auditor): grep
`merchant_recruit_price|summon_class_note|class_abbr_|grace_eff_` over
`game/` → only EN/TR lines + `tests/test_meta_run_end.gd:10-12`; grep
`ft_stat_` in `game/ui/` → No matches; EN/TR paired reads at 1371–1403 and
3117–3163 show identical keys/lines.

### Locale UNVERIFIED / keep (dynamic families — do not delete)

| id | what | where | evidence | verdict | exact change | risk | tests |
|---|---|---|---|---|---|---|---|
| LD-LV01 | `inspect_enemy_<kind>_name` (7) | 999–1005 | Fallback construction `T.t("inspect_enemy_"+kind)` at `ui/camp_inspector.gd:227` (guarded by `enemy_%s_name` presence). All kinds currently have `enemy_*_name`, fallback appears unreachable but construction covers them. | keep — UNVERIFIED | none | deleting breaks fallback contract | `test_ui_inspect`, parity |
| LD-LV02 | `inspect_status_trailing/blessed/marching/support_buff` + word family (`burn…mana_mark` 1028–1042, `conductive` 1868, `prime/imprint/focus/harvest/guard/held/death_watch/jolt` 2527–2534) | 1023–1042,1868,2527–2534 | Construction `T.t("inspect_status_"+family)` guarded by `T.has` at `ui/camp_inspector.gd:247`. Individual families not enumerated against all status keys. | keep family — UNVERIFIED per key | none (cross-join status families before any per-key deletion) | live statuses would lose labels | inspect tests, parity |
| LD-LV03 | `details_body_harvest` | 1902 | `T.t("details_body_"+mech)` guarded at `scripts/damage_ledger.gd:227-228`; reachable only if `body.harvest` uid exists — not proven either way. | keep — UNVERIFIED | none | conditional label loss | damage UI tests |
| LD-LV04 | `class_desc_<class>` (6) | 1194,1197,1200,1203,1206,1209 | Sole construction `tools/player_session.gd:291` `"class_desc_"+tower` (legacy branch, tool-only). No `SCRIPTS/UI` runtime use found. | keep (tool-only) | Delete only together with removing that tool branch | breaks tool legacy path (fallback shows key) | tool run, parity |
| LD-LV05 | `st3_*` families (node names, `st3_s_/fx_/w_/flag_/sector_/branch_/err_/req_/un_/pv_`, `st3_x_*`) | ranges 2089–2518, 2320–2480, 2884–2953 (per audit) | Fully dynamic/data-driven: `scripts/meta/tree_text.gd:19,38,61,64,67-82,98-99,112,114,134-137`; `ui/meta_trees_view.gd:479,481,498,531,533,553,694-695`; node ids in `data/meta/grace_v3.json`/`spec_v3.json`. No whole subfamily with 0 construction found. | keep family — UNVERIFIED per key | Cross-join node ids/stats per key before any deletion | node labels vanish | meta tree tests, parity |
| LD-LV06 | `ft_*` node names/descs (`ft_ROOT…ft_EV_N2`, `ft_*_desc`, `ft_MERCH_M4-M6`) | 2966–3116, 3536–3686, 3766–3771 | `name_key` in `data/meta/faith_tree_v1.json` consumed at `ui/faith_tree_view.gd:457-458`; `"ft_%s_desc"` at `:534` (guarded `:535`); `"ft_kind_"+kind` `:532`. Per-node orphan not cross-checked. (`ft_stat_*` excluded — LD-L35.) | keep family — UNVERIFIED per node | Cross-check node ids in faith data before deletion | tree labels vanish | faith tree tests, parity |
| LD-LV07 | `intro_name_<archetype>` (9), `intro_*_line`, `intro_role_*` | 2704–2780, 2956–2965 | Construction `ui/intro_card.gd:111,115,122-129`; `scripts/intro_director.gd:117,121`. Current merchant types differ from v1 archetype names; whether v1 intros still fire not proven. | keep — UNVERIFIED per archetype | none without archetype reachability proof | intro cards lose names/text | intro tests, parity |
| LD-LV08 | `tut_<step>_title/_body` (20 steps) | 2664–2703 | Prefix `"tut_"+step.id` at `ui/tutorial/narrator_panel.gd:73-75` from tutorial config. Per-step orphan not cross-checked. Singles (`tut_menu` etc.) literal-used. | keep — UNVERIFIED per step | Cross-check step ids before deletion | tutorial text missing-key fallback | tutorial tests, parity |
| LD-LV09 | `story_seraph/altar/runestone/relic_*` | 1737–1762 | `"story_%s_%s_%d"` at `scripts/structures.gd:394-397`, caller `:401-404`. Moment reachability not exhaustively traced. | keep (dynamic) | none | story lines fallback to raw keys | structure tests, parity |
| LD-LV10 | `ev3_axis_*` (10) | 3453–3462 | `"ev3_axis_"+axis` guarded at `scripts/events.gd:1626-1627`, axis from event data. Per-axis orphan not cross-joined. | keep — UNVERIFIED per axis | Cross-join axes in `data/events_v1.json` first | axis labels fallback | `test_events_v3`, parity |
| LD-LV11 | `court_annex_temple/mine` | 3760,3761 | `"court_annex_"+r.id` at `scripts/castle_court.gd:254`; depends on runtime annex reason ids. | keep — UNVERIFIED | none | annex labels fallback | court tests, parity |
| LD-LV12 | `curated_*` (31) | 2633–2663 (opened EN 2600–2663) | `"curated_"+build.id` guarded at `scripts/structures.gd:554-556`; builds in `data/curated_builds_v1.json`; `tests/test_artifacts_v2b.gd:556` asserts all 31 have EN/TR keys. | keep (test-backed) | none | curated names missing | artifacts tests, parity |

Checked-and-used (no action, summary): `director_*`, `inspect_l_*`,
`campaign_*`, `ability_*`, `drop_*`, `msg_*` except LD-L15, `status_*` used
keys, `tip_ability_*`/`tip_alt`, `pick_*` except LD-L17, `class_*` names/
effects, `rarity_*` (dynamic), `merchant_*` reasons via
`scripts/merchants.gd:149-177`, `pack_*` except LD-L24, `body_*` except
LD-L04/L28/L29, `structure_*`/`structure_line_*`/`structure_pick_*`/
`structure_reward_*`/`structure_curse_*` (dynamic), all `artifact_<id>_*`
via `scripts/artifacts.gd:583-601` + i18n `:52-68`, `story_*` (LV09),
`dev_*`, `set_*` except LD-L27, `key_*` via `scripts/keybinds.gd:9-25`,
`dmg_*` except LD-L12, `details_*` except LD-L11/L30, `target_policy_*`/
`support_mode_*` (dynamic), `v8_*` except LD-L13, `acc_*` except LD-L10,
`stat_*`/`ledger_*` (dynamic), `ev3_*` except LD-L36/L37, `bz3_*`/`bz4_*`
except LD-L38, `v3_seal_*`/`v3_loading_*` except LD-L39, `ft_*` except
LD-L34/L35, `enemy_*`/`intro_*`/`tut_*` mechanisms (LV05–V08),
`champion_*_name` (`data/camps_v2.json:267-294` per audit).

---

## 3. Assets (`inventory/assets_files.txt`, 5,214 lines)

Inventory counted by blocks in audit (fonts 12; `assets/props` deco/v3;
`assets/runes` 70; summons/tiles; legacy `assets/ui` ≈400 + `assets/units`
enemy/tower 22; `assets/vfx` flipbooks/meshes/textures; `assets/props/v2` 97;
`assets/props/chests` 54; `assets/ui/bodies` 141; `assets/units/bodies`
700 GLB (28 bodies × 25); audio candidates ≈484; biome tiles 60;
`assets/ui/f2d` ≈2,195 (1x + `@2x` pairs); `assets/ui/rune` 135; `vfx_packs`
remainder). Spot-opened by this auditor: lines 1–1253 (partial), 4825–4839,
4930–4944, 5210–5214.

Path-template/enumeration coverage (this is what “used” means for generated
names; verified sites include `scripts/body_view.gd:12,45-47,88,92-105`
(bodies GLB + `bodies_meta.json` parts + `_idle`),
`scripts/game.gd:279-281,2796` + `scripts/tower.gd:331,343,354,718` (rune GLB
`runes/%s_g%d.glb`), `ui/skin.gd:36-62,49,88-98,105-110,137-140,155-166`
(legacy skin loader + rune panel mapping + dead `button()`),
`ui/f2d.gd:6-7,16-27,98-106` (manifest, scale `"1"` only at `:106` — opened),
`scripts/world/terrain_view.gd:983-1009` (`DirAccess.get_files_at(
"res://assets/"+folder)` for tiles+props, biome prefix — opened),
`scripts/world/strip_gen.gd:1133-1135` (tree variants), `scripts/camp_dressing.gd:540`
(`<piece>_ruin.glb`), `scripts/structure_dressing.gd:104-117` (structures
meta parts), `ui/chest3d.gd:20-22,74,83` + `ui/reward_fly.gd:131-132,198,259-260`
(chest base/lid only), `scripts/enemy.gd:16-60` (enemy GLB map),
`scripts/vfx.gd:1060,1115-1124,1267` (summons/meteor/lava),
`scripts/vfx/vfx_kit.gd:57-68,219,668,892,922` (meshes/flipbooks),
`ui/camp_inspector.gd:222,305-306,348` (enemy portraits),
`ui/graft_ring.gd:81` etc. (`icon_ab_%s`), `ui/hud_tower_card.gd:254-256`
(`icon_cl_%s`), `scripts/audio/audio_director.gd:5-6,113,163-173` (audio
candidates default-on).

| id | what | where (inventory) | evidence (exact search) | verdict | exact change | risk | tests |
|---|---|---|---|---|---|---|---|
| LD-A-G1 | `fonts/NotoSans-Bold.ttf`, `NotoSans-Medium.ttf`, `NotoSerifDisplay-Bold.ttf` | `inventory/assets_files.txt:10,11,13` | grep `NotoSans\|NotoSerif` → `SCRIPTS` 0 (own), `UI` 0, `DATA` 0, `TESTS` (full names) 0. Runtime fonts: Nunito/Eczar in `data/ui/ui_tokens_v1.json:1` (opened, single-line JSON, `family_file` entries), Cinzel via `ui/meta_menu.gd:352` (audit). `NotoSans-Regular.ttf:12` is pipeline/test-only — keep. OFL txts keep. | delete | Delete 3 TTFs | none runtime | `bash tests/run.sh`, `tools/import_check.sh` |
| LD-A-G2 | `assets/rune_renders_sheet.png`, `assets/ui/rune_wind_renders_sheet.png` | `:6`, `:559` | grep `renders_sheet` in `game/` → writer `tools/render_rune_icons.gd:14,196,198` + docs only; `SCRIPTS/UI/DATA` 0. | delete | Delete both (or move to `production/exports/`) | none (regenerable) | `tests/run.sh` |
| LD-A-G3 | Penpot button faces (6): `craft_penpot`, `cancel_penpot`, `start_penpot`, `menu_penpot`, `speed_penpot`, `speed_pressed_penpot` | `:397-399,417-419` | Callers pass keys only (`ui/craft_table.gd:118,145`, `ui/hud_widgets.gd:44-48` per audit); loader sets meta `penpot_face`, never loads texture (`ui/style_v8.gd:57-61`). grep `penpot` in `SCRIPTS` 0; TESTS `penpot_face\|_penpot` 0. | delete | Delete 6 PNGs (optionally drop meta keys) | none | `tests/rendered.sh` (UI) |
| LD-A-G4 | btn13 set (10) + `coin_active/hover/normal` (3) | `:421-438,246-248` | Only loader is dead `ui/skin.gd:155-166` (`:160` coin, `:162-164` btn13). Own grep `UISkin\.button\|skin\.button` in `UI` → no skin caller (hits are `Parts.button`/`V3.button`, hudv3). `.button(` in `SCRIPTS` 0 (that pattern); `btn13_\|coin_` in `TESTS` 0. | delete | Delete 13 PNGs (+ optionally dead `skin.button()`) | none | `tests/rendered.sh` |
| LD-A-G5 | hud8/panel PNGs (10): `hud8_craft/merchant/travel_panel`, `hud8_hotkey/resources/tower/wave`, `panel9_v2`, `panel8`, `panel13_thin` | `:392-407,415,493` | `ui/skin.gd:88-98` maps keys to `rune/panel__hud*`/`panel__plaque`; `:113-127` prefers rune texture. grep `tex\("hud8\|tex\("panel8\|tex\("panel9\|tex\("panel13_thin"` in `UI` 0. Keys stay live; files do not. | delete | Delete 10 PNGs | low (fallback `ui/skin.gd:140` unreachable while rune kit exists) | `tests/rendered.sh` |
| LD-A-G6 | `slot5_*` except `normal` (8): glow, glow_bad, hover, invalid, locked, output, pending, selected | `:294,295,312-318` | Only `slot5_normal.png:315` referenced (`ui/craft_ritual.gd:238` per audit); grep `slot5_` in `UI` = that line only, `SCRIPTS` 0. | delete | Delete 8 PNGs (keep `_normal`) | none | `tests/rendered.sh` |
| LD-A-G7 | slot15 (8) + passive15 (12) + medallion15 (5) + gem15 (5) + `seat15` (1) = 31 | `:449-488,497-501` | grep `gem15\|passive15\|medallion15\|slot15\|seat15` in `UI` 0, `SCRIPTS` 0. Socket now procedural (`ui/relic_socket.gd:39-80` per audit). `gem15_common` only fixture provenance (`tests/fixtures/penpot/provenance.json:3`). Stale allowlist `tools/ui_texture_static_scan.py:25-30` claims dynamic — update on deletion. | delete | Delete 31 PNGs + scan patterns in `tools/ui_texture_static_scan.py:25-30` | none | `tests/rendered.sh`, static scan tool |
| LD-A-G8 | moss sprites (39): moss13 (10), moss14 (8), moss15_b/h (14), moss16 (7) | `:425-448,454-464,481-504` | `ui/stone_decor.gd:3/:7-14/:90` lists exist but “Runtime decoration was removed”; grep `moss_layout` in `UI` = definition only (`:48`), `SCRIPTS` 0; sole caller `tests/test_d3_tooltips.gd:81,95-96`. | delete-with-test (or keep all) | Delete 39 + lists + test asserts, **or** keep all together | test-only | `test_d3_tooltips` if kept/removed consistently |
| LD-A-G9 | singletons (8): `altar16`, `chest16_merchant/sealed/supply`, `merchant_sign`, `vfx_puff`, `vfx8_rays`, `card13_backlight` | `:332,404,413,420,494-496,513` | Quoted-name grep in `UI`/`SCRIPTS` 0 for all 8 (live neighbours `vfx8_trail`, `vfx_burst/ring/shard` contrast). | delete | Delete 8 PNGs | none | `tests/rendered.sh` |
| LD-A-G10 | NINE-table-only (7): `plaque`, `card_tower`, `tab_active/hover/idle`, `well`, `icon_close` | `:228,230,234,319,328,329,336` | Only occurrence is margin table `ui/skin.gd:10-13`. grep `tex("tab_\|tex("card_tower\|tex("plaque"\|…` in `UI` 0; `"plaque"\|…` in `DATA` 0; `icon_close` in `UI` comment only (`ui/graft_ring.gd:8`). | delete | Delete 7 PNGs (+ NINE entries) | none | `tests/rendered.sh` |
| LD-A-G11 | removed-ability icons (4): `icon_ab_wave/push/backflow/heal_suppression` | `:365,373,524,348` | Ability ids enumerated in `data/rune_mechanics_v1.json` (70 ids; water set hit/wet/hydrostatic_head/decompression/pressure_wave `:2084-2261` per audit). grep `"id":\s*"(wave\|push\|heal_suppression\|backflow\|impact)"\|icon_ab_(…)` in `DATA` 0, `UI` 0; `SCRIPTS` comment example only (`scripts/damage_ledger.gd:29`). Loaders generated (`ui/graft_ring.gd:81` etc.) → coverage is exactly the 70-id set. All other `icon_ab_*` map to live ids — keep; `icon_st_*` (12), `icon_tw_*` (14), `icon_ar_*` (27), `icon_pk_tower_any:412`, `icon_pa_harvest` keep per audit cross-refs. | delete | Delete 4 PNGs | none | `tests/rendered.sh` |
| LD-A-G12 | `icon_pa_echo.png` | `:388` | grep `icon_pa_echo` in `DATA` 0 current (only stale `tests/fixtures/pre_ba18/merchants_v1.json:98`); passives removed (`data/merchants_v1.json:125` per audit); no `icon_pa_` template in `UI/SCRIPTS`. | delete | Delete 1 PNG | none | `tests/rendered.sh` |
| LD-A-G13 | boss-variant enemy portraits (4): `enemy_boss_escorted/light/normal/warlord.png` | `:621-624` | Template `ui/camp_inspector.gd:305-306` fed by `e.kind` (champion kind always `"boss"`, `scripts/game.gd:1950,2099-2109` per audit). grep `enemy_boss_(light\|normal\|escorted\|warlord)` in `UI` 0. GLB counterparts keep (`data/camps_v2.json:266-293`). | delete | Delete 4 PNGs (keep GLBs) | none | `tests/rendered.sh` |
| LD-A-G14 | legacy chest UI (15): `chest_rune_s/l/m`, `chest_artifact_s/l/m`, `chest_satchel/crate/tower/relic/warchest/mystery`, `chest_tower_s/l/m` | `:599-612,629,630,642-644` | Sole feeder `ui/structure_decision.gd:632` looks ∈ {supply, merchant, sealed} → keep `chest_supply:590`, `chest_merchant:591`, `chest_sealed:607`. grep literal names/`tex("chest…` in `UI/SCRIPTS` 0 for the 15. Superseded by f2d renders (audit refs). | delete | Delete 15 PNGs | none | `tests/rendered.sh` |
| LD-A-G15 | legacy stall portraits (5): `structure_stall_castle/rune_trader/tower_architect/relic_dealer/gambler` | `:631-635` | grep `structure_stall\|stall_castle` in `UI/SCRIPTS/DATA/TESTS` 0. Live path f2d `render.stall64/72` (audit). Legacy `structure_altar/cave/caravan/tribe/runestone/seraph:584-589` keep. | delete | Delete 5 PNGs | none | `tests/rendered.sh` |
| LD-A-G16 | body portraits g2–g5 (112: 28 bodies × 4) + `bodies.receipt.json` | `:951-1091` (receipt `:953`) | Runtime uses only g1 (`ui/faith_tree_view.gd:264` per audit); g1–g5 are factory inputs (`tools/asset_factory_2d/exporters/runtime.py:173`, `…/components/card/tower.json:109`). Receipt written (`tools/render_body_icons.gd:189`), no reader in `SCRIPTS`. | migrate | Move g2–g5 (+receipt) to `production/` sources; update exporter glob + `card/tower.json` src; keep `*_g1.png` in `assets/ui/bodies/` | medium (factory regen must still find sources) | f2d regen byte-stability + `tests/rendered.sh` |
| LD-A-G17 | rune-kit buttons/tabs/speed (62): `button__primary/secondary/danger__*`, `button__icon__*` (not `-next`), `button__icon-next__*`, `button__close__*`, `button__tab-craft/merchant__*`, `button__speed-*` all states | `:4938-5009,5018` (spot-opened `:4938-4944`) | Template caller has exactly one family `icon-prev` (`ui/meta_menu.gd:226`; template `ui/rune_ui.gd:395-401` per audit); `skin_speed_button` (`ui/rune_ui.gd:442-453`) zero callers (grep in `UI/SCRIPTS/TESTS` 0). Live buttons hudv3 (`ui/style_v8.gd:38-50`). Keep `button__icon-prev__*:4972-4976`. | delete | Delete 62 PNGs (+ dead `skin_speed_button`); update scan patterns `tools/ui_texture_static_scan.py:29,32,33,36` | none | `tests/rendered.sh` |
| LD-A-G18 | rune-kit misc orphans (34): `panel__card__pressed/focus` (2), `slot__rune__*` (11), `slot__inventory__focus/disabled/filled/hover/selected` (5), `slot__armory__filled/locked` (2), `slot__enemy-portrait__boss` (1), `pack__pouch__*` (5), `vfx__reveal-rays__4` (1), `meta__title-banner__defeat/victory` (2), `resource__icon__krp` (1), `slot__tower__plate__r-uncommon/rare/epic/legendary` (4) | `:4946,4948,5010,5011,5019-5038,5045-5050,5058,5059,5062-5065` | Per-file audit evidence: pattern greps in `UI/SCRIPTS` 0 or comment-only (`ui/rune_icon.gd:20`); used states/families named in audit (e.g. only `slot__inventory__empty`, only `r-common` plate drawn `ui/rune_icon.gd:305-307`). | delete | Delete 34 PNGs | none | `tests/rendered.sh` |
| LD-A-G19 | f2d `*@2x.png` (≈1,097, paired throughout) | `:2594-5214` | Sole manifest reader requests scale `"1"` only (`ui/f2d.gd:106`, opened). grep `@2x` in `SCRIPTS` 0, `UI` comments only. Exporter writes both (`tools/asset_factory_2d/exporters/runtime.py:159-167,177,215,246` per audit). | delete via exporter | Exporter scales `(1,2)→(1,)`, regen manifest, delete `*@2x.png` | none vs current runtime (already 1x-only) | f2d regen + `tests/rendered.sh` + `tools/import_check.sh` |
| LD-A-G20 | f2d 96px `portrait.body/*.png` (140) + `portrait.body_mask/*.png` (140) | `:3295-3582,3675-3946` (140 of these also in G19) | Runtime uses only 72px (`ui/hud_tower_card.gd:260-262`, `ui/intro_card.gd:116` per audit); grep `portrait\.body` in `TESTS` 0, non-72 in `UI/SCRIPTS` 0. Exporter publishes both (`runtime.py:176-179,192`). | delete via exporter | Exporter sizes `((96,""),(72,"72"))→((72,"72"),)`, delete 280 files | none | f2d regen + `tests/rendered.sh` |
| LD-A-G21 | f2d `render.stall84/*` (10, castle/gambler/relic_dealer/rune_trader/tower_architect ×1x/@2x) | `:3168,3177-3184,3186` | grep `stall84` in `UI/SCRIPTS/TESTS/TOOLS` 0 (exporter only `runtime.py:201`). Live sizes stall64/72. | delete via exporter | Remove `84` from `RENDER_SIZES` (`runtime.py:201`), delete 10 | none | f2d regen + `tests/rendered.sh` |
| LD-A-G22 | gatekeeper unused textures (36): Dot07, Flare04, Custom-noise_3, HPNoiseStrings03, RampComMask01–04+edges, RampMask01/02/03/04/16, Ramp06, GeneratedRamp_27694/90628/Ascension, RampsVFX Ramp01/03/04/05/09/13/16–21 + RampMask02/05/09/10/12 | `:4827,4833,4834,4838,4852-4867,4873-4900` (spot-opened `:4827,4833,4834,4838`) | Exact-string greps `"gk:Ramps/RampComMask0[1-4]…"`, `"gk:Ramps/RampMask…"`, `"gk:RampsGenerated/…"`, `"gk:Dots/Dot07"`, … in `data/vfx_styles_v1.json` → 0 (patterns listed in audit); stem greps in `SCRIPTS` 0. Loader templates `scripts/vfx/vfx_styles.gd:116-128`. All gatekeeper **meshes** keep (listed `scripts/vfx/vfx_kit.gd:60-67`). | delete | Delete 36 PNGs | none | `tests/rendered.sh` (VFX), `test_vfx_system` |
| LD-A-G23 | v3 prop `.export.json` sidecars (18) | `:49-61,63,65,67,156,158` | grep `\.export\.json` in `SCRIPTS` 0 (runtime never reads). Pipeline only: `tools/opt_v3_models.py:386-401`, writer `production/tools/export/vox_to_glb.py:35,161`. GLBs keep (map/biome data + `scripts/world/strip_gen.gd:13-25`). | migrate | Move sidecars to `production/exports/`, point optimizer there | low | re-run `tools/opt_v3_models.py`, `tests/run.sh` |
| LD-A-G24 | receipts in assets tree (5): `bodies.receipt.json`, `chests.receipt.json`, `structure_chest_renders.receipt.json`, gatekeeper `RECEIPTS.json/.tsv`, `assets/ui/rune/receipt.json:4931` (opened) | `:608,739,740,851,953,4931` | Filename greps in `SCRIPTS` 0. Writers/pipeline readers only (audit refs: `tools/render_structure_icons.gd:229`, `tools/vfx/import_gatekeeper_assets.py:343,362`, `production/units/pipeline/chests_v*.py`). | migrate | Move provenance files to `production/` with owning pipelines | low | owning tools re-run, `tests/run.sh` |
| LD-A-G25 | chest `_full` GLBs (18) | `:849,854,859,862,865,868,871,874,877,880,883,886,897,900,903,912,915,918` | Runtime loads only meta base/lid (`ui/chest3d.gd:74,83`, `ui/reward_fly.gd:259-260`). grep `_full\.glb` in runtime `SCRIPTS/UI` 0; sole consumer render tool list (`tools/render_structure_icons.gd:3,33-51`). | migrate (do **not** plain-delete) | Move 18 GLBs to `production/` render sources; update tool paths | medium (f2d chest render regen source; ~1.4 MB shipped saving) | re-run `render_structure_icons`, f2d regen stability |
| LD-A-G26 | `vfx_packs` non-scene files | `preview.png:253`; licences `:195,252,416,725,749-751`; leaf/placeholder/spirals/pickup icons `:1118,1119,1121,1902,4796,5156-5160` | `preview.png`: grep `preview\.png` in `SCRIPTS/DATA` 0 → delete. Licences: 0 code refs but **keep (legal)**. Pack-internal textures/ptex: 0 outside packs, but pack `.tscn` contents unavailable in this copy → scene-internal refs cannot be excluded. All other pack shaders/scripts/materials covered only via 47 registry scenes (`data/vfx_packfx_v1.json:5-511`, `scripts/vfx/vfx_packfx.gd:14-15`) — per-file mapping UNVERIFIED. | mixed | Delete `preview.png` (1.18 MB); keep licences; **no other pack-internal deletions** on this evidence | medium if scene refs exist | `test_vfx_round13`, `tests/rendered.sh` |
| LD-A-G27 | audio candidates for removed abilities (16): `ab.water.wave/push/backflow_*`, `ab.poison.heal_suppression_*` | `:2250,2275-2277,2306-2313,2350-2353` | Files listed in `data/audio/audio_candidates_dev.json:2352-2413,3770-3773` (audit); loader honours manifest when event plays (`scripts/audio/audio_director.gd:163-173`, opened read 149–185; default-on `:6,113`). Event ids absent from `data/audio/audio_events_v1.json` (quoted-id grep 0) and abilities removed (G11), but fallback mapping not fully enumerable. | UNVERIFIED — keep | none pending event-catalog audit | unknown | `test_audio_director` |
| LD-A-G28 | meta-driven GLB parts: bodies `*_gems/_halo/_sparks/_idle` subset; `props/v2` parts (`altar2_flame/ring`, crystals, lids, stall accessories, camp `*_ruin`); chest base/lid (36) | bodies `:1126-1877`; parts `:770-833,773-808`; chests `:849-918` | Loaded only via `bodies_meta.json parts[].file` (`scripts/body_view.gd:92-101`) / `_idle` fallback (`:104-105`), `structures_meta.json` (`scripts/structure_dressing.gd:104-117`), chest meta base/lid (`ui/chest3d.gd:74,83`). Meta files absent in this copy → per-file coverage unenumerable. Ruins also via template (`scripts/camp_dressing.gd:540`). Biome props/tiles via `data/biomes_v3.json` + enumeration (`scripts/world/terrain_view.gd:997-1002`, opened) — keep. | keep — UNVERIFIED per file | none (enumerate meta `parts[].file` on real tree before any subset deletion) | deleting would break meta-loaded models | `tests/rendered.sh` (world) |
| LD-A-G29 | 7 meadow deco never placed: `deco_wood_marker`, `deco_flower_pair/single`, `deco_grass_cube`, `deco_bush_cluster/stack`, `deco_fence` | `:35,68,69,72,92,94,96` | Absent from placement lists (`data/biomes_v3.json` meadow decor, `scripts/map_gen.gd:13-39`, `scripts/world/terrain_view.gd:241-242` per audit); present as `data/prop_meta.json` keys (dead file LD-D01). **But** enumeration warms all `assets/props/*.glb`: `scripts/world/terrain_view.gd:985-989` (opened) loads each via `_meshes` then skips face-profile for non-tiles. Per task rule enumeration = used. | keep (warm-only) | none for this audit; placement decision separate (add to decor lists or remove + accept warm-list change) | none | world tests if placement ever changed |
| LD-A-G30 | remaining f2d 1x (≈1,098) | `:2594-5214` minus G19–G21 | `assets/ui/f2d/manifest.json:1100` absent in this copy → published-vs-requested intersection unenumerable. Families in §3 preamble are live; only G19/G20/G21 subsets proven zero. | keep — UNVERIFIED | none (join manifest entries × `F2D.tex/box/icon` call sites on real tree first) | unknown | `tests/rendered.sh` |

Tests for any applied asset group: `bash tests/run.sh`,
`bash tests/python/run.sh`, `bash tests/rendered.sh`,
`bash tools/import_check.sh`, `python3 tools/verify_layout.py`; pipeline-move
groups (G16/G23/G24/G25) also re-run the owning tool and confirm f2d regen
byte-stability (per `game/AGENTS.md:80-87` acceptance gates).

---

## 4. Shaders, `.uid`, `.import`

Scope counted: `res://shaders/` = 51 files (11 top-level `.gdshader`, 32
`shaders/vfx/*.gdshader`, 8 `.gdshaderinc`, per glob opened at audit start).
Search universes for `.gdshader`: `SCRIPTS` 68, `UI` 1, `TESTS` 3, `TOOLS` 9,
`DATA` 1, `shaders/` 35, `project.godot` 0, `main.tscn` 0, no `.tres` loaders.
`#include` in `shaders/` = 27 matches (own grep, opened: includes into
`voxel_build`, `vfx_common`, `*_body` incs, `uber_particle_body`). No
string-built shader paths in `SCRIPTS` (audit dynamic check; own read of
`scripts/vfx/vfx_kit.gd:24-51` shows literal preloads + `UBER_SHADERS` array
`:51`, opened). All other 42 `.gdshader` + all 8 `.gdshaderinc` have a literal
preload/load or `#include` site — verified per file in audit (e.g.
`scripts/game.gd:727` post shader via `FileAccess.get_file_as_string`,
`scripts/world/terrain_view.gd:114,755,808` ground, `ui/hud_tower_card.gd:101`
`f2d_body_portrait`, `scripts/vfx/vfx_kit.gd:38-39,894,915` area sculpt/surface).

| id | what | where | evidence (exact search) | verdict | exact change | risk | tests |
|---|---|---|---|---|---|---|---|
| LD-S01 | `shaders/vfx/vfx_area_relief.gdshader` never loaded | `shaders/vfx/vfx_area_relief.gdshader:1-55` (opened) | Own greps: `vfx_area_relief` in `SCRIPTS/UI/TESTS/TOOLS/DATA` → 0 each; whole-tree → only `docs/CODEMAP.md:448` + `.agent-cache` indexes (audit). Stem `relief`: `SCRIPTS/DATA/TESTS` 0; `TOOLS` hits unrelated (`stone_relief`, local var). Used siblings `AREA_SCULPT/AREA_SURFACE` at `scripts/vfx/vfx_kit.gd:38-39` (opened), assigned `:894,915` (opened 880–939) — relief is not among them; no dynamic path construction exists. | delete | `rm shaders/vfx/vfx_area_relief.gdshader`; drop `docs/CODEMAP.md:448` entry if feature abandoned (owner may instead wire it in — CODEMAP describes an intended effect) | low (0 references; only the unshipped effect is lost) | `bash tests/run.sh`, `bash tests/rendered.sh` |
| LD-S02 | dangling-in-this-copy `res://vfx_packs/…` references (PackFX) | `scripts/vfx/vfx_packfx.gd:14` (opened: preload `res://vfx_packs/custom/fire_particle_scaled.gdshader`), `:15,304,311`; `scripts/vfx/vfx_kit.gd:34` (opened: PackFX preload in kit chain); `data/vfx_packfx_v1.json:5-511` (47 scenes) | glob `vfx_packs/**/*.gdshader` in this copy → No files (dir absent — binaries excluded wholesale, cf. `assets/`/`fonts/`). Inventory proves the files exist in the real tree: `inventory/assets_files.txt:17-18` (`vfx_packs/custom/fire_particle_scaled.gdshader(.uid)`), pack scenes throughout `:889-5214`. Runtime impact therefore **cannot** be judged from this copy. | UNVERIFIED — keep all runtime refs | Verify on real tree that `vfx_packs/` is present and PackFX preload resolves; only if genuinely absent there, either restore packs or remove `scripts/vfx/vfx_kit.gd:34` + `vfx_packfx.gd` + registry + `tests/test_vfx_round13.gd:32` together | high if refs removed while packs exist; high (parse failure risk) if preload target truly missing in real tree | `bash tests/run.sh` incl. `test_vfx_round13`, `tools/import_check.sh` |
| LD-S03 | `production/runes/post_fx/runecraft_post.gdshader` duplicate never loaded by path | `production/runes/post_fx/runecraft_post.gdshader:1-15` | grep `production/runes/post_fx` and `post_fx` in `SCRIPTS/TESTS` → 0 (audit). Runtime copy loaded at `scripts/game.gd:727` from `res://shaders/runecraft_post.gdshader`. Divergence between copies not diffed (no execution). | UNVERIFIED | Owner decision after diffing the two files: delete production copy, or keep/document as production source | low–medium (unknown divergence) | `bash tests/run.sh` |
| LD-S04 | `.uid` sidecars (0 in copy) + 40 `.import` under `production/vfx/packs/raw/` | tree-wide; `.import` groups: TinyLantern textures (12), BinbunGrass (5), shared HDR/OBJ (9), `guy.glb` (1), `preview.png` (1), leaf icons (2), placeholders (4), GodotLoot icons (6) | glob `**/*.uid` (+`hidden=true`) → 0 in copy, **but** `inventory/git_tracked.txt:18,20,2447-2457,3951+` lists tracked `.uid` files in the real tree — stripped here, so sibling/duplicate checks are impossible here. glob `**/*.import` → exactly 40, all under `production/vfx/packs/raw/`; grep `source_file=` `include=*.import` in `production/` → 40. Sibling sources (PNG/HDR/OBJ/GLB binaries) are stripped from this copy categorically, and `production/vfx/packs/raw/` is **not** in `git_tracked.txt` (own grep → 0), so “source missing here” ≠ “source missing in real tree”. Outside `production/`: 0 `.import` in copy (runtime `assets/`/`fonts/` absent here; inventory shows `assets/.gdignore:5`, `fonts/.gdignore:8` exist in real tree). | UNVERIFIED — no deletion on this evidence | On the real tree: for each `*.uid` check sibling exists (`${f%.uid}`); for each of the 40 `*.import` check sibling source exists; delete only proven orphans. Known already-deleted tracked sidecars (`inventory/git_status.txt:429` `shaders/impact_disc.gdshader.uid`, `:580` `tools/passive_v2_echo.gd.uid` marked `D`) are deletions, not present orphans | deleting a live `.import`/`.uid` in real tree forces reimport/UID churn; deleting a true orphan is harmless | `bash tools/import_check.sh` on real tree |

No other shader findings: 42/43 runtime `.gdshader` and 8/8
`.gdshaderinc` are used (literal loader or `#include` site per file, §4
preamble). `production/vfx/packs/raw/**/*.gdshader` (100 vendor files) and
vendor `.tscn/.tres` references are out of per-file scope — their only
references are inside their own vendor scenes (audit glob-wide counts), and
no never-loaded claim is made for them here.

## 5. Cross-cutting keep list (proven used — do not delete)

- All `data/*.json` files except `data/prop_meta.json` (LD-D01), including
  migration-only surfaces: `towers_v1.passives/classes/rarities`
  (`scripts/towers.gd:59,115`), `shop_v1.prices.passive_mult` + `removed_kinds`
  (`scripts/packs.gd:17-18`), `towers_v1`/`shop_v1` passive validation for
  pre-v12 saves (`scripts/save_system.gd:675-688` per audit).
- Generator-read keys in `world_v1`/`map_v3`/`structures_v1` (save
  regeneration path, `game/CLAUDE.md:53-55`) — only LD-D08's unread `fog`
  block is called dead.
- All dynamic locale families LD-LV01–V12.
- Assets covered by enumeration/templates/meta/G28–G30, licences
  (`license.txt` ×7 in packs, OFL texts in fonts), `NotoSans-Regular.ttf`
  (pipeline/test), `slot5_normal`, chest supply/merchant/sealed PNGs, g1 body
  portraits, `button__icon-prev__*`.
- 42 used shaders + 8 includes (§4); PackFX runtime references pending
  real-tree verification (LD-S02).

REPORT COMPLETE
