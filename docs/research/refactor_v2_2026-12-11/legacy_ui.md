# Legacy UI audit — RuneCraft (read-only)

## Summary table

| ID | What | Verdict | Reachable today? |
|---|---|---|---|
| LUI-01 | `ui/skin.gd` `tex()`/`box()` Penpot loader | keep, migrate gradually | Yes — everywhere (see finding) |
| LUI-02 | `ui/skin.gd` `button()` btn13 Penpot buttons | **delete function** | No callers found |
| LUI-03 | `ui/skin.gd` `load_png()` / `res_exists()` | delete / migrate-test-then-delete | `load_png` no; `res_exists` one test |
| LUI-04 | `ui/tex_box.gd` Penpot 9-slice StyleBox | keep, migrate with LUI-01 | Yes via `skin.box()` + `rune_ui` |
| LUI-05 | `V3.body_like(UISkin.box(...))` margin shims (~9 sites) | migrate to margins-only helper | Yes, Penpot texture loaded then discarded |
| LUI-06 | `ui/style_v8.gd` + `penpot_face` meta | keep shim; delete meta line | Yes (buttons already hudv3) |
| LUI-07 | `ui/card_v8.gd` | keep (rename later only) | Yes — offers/packs/loot everywhere |
| LUI-08 | `ui/arena_slot_v8.gd` | keep (rename later only) | Yes — craft wheel sockets |
| LUI-09 | `ui/rune_offer_v8.gd` | keep | Yes — castle rune shop |
| LUI-10 | `ui/ritual_audio_v8.gd` sine cues | migrate to AudioDirector, then delete | Yes — 2 call sites |
| LUI-11 | `ui/rune_ui.gd` (RU) Penpot helpers | keep facade, migrate per function | Yes — every screen |
| LUI-12 | `ui/merchant_skin.gd` | keep; delete `section()`; migrate `panel_box()` | Mostly yes (text/data seam) |
| LUI-13 | `ui/style.gd` palette/font factory | keep | Yes |
| LUI-14 | `ui/bar.gd` + `RU.SegmentedBar` | migrate to factory meter, then delete `bar.gd` | Yes — inspectors/reports |
| LUI-15 | `ui/rune_tree.gd` hidden "StructureAPI" tree | migrate to inspector/RV, then delete | Player-invisible; dev/test API only |
| LUI-16 | `ui/stone_decor.gd` + `ui/panel13_seams.json` | delete with its test checks | No runtime use; one test |
| LUI-17 | `ui/containers/auto_fit_grid.gd`, `responsive_root.gd` | **delete + their 2 tests** | Test-only |
| LUI-18 | `ui/meta_trees_view.gd` vs `ui/faith_tree_view.gd` | keep both now; migrate later | Faith: real play. Meta trees: `--script`/tests only |
| LUI-19 | Old-mode sections inside shared screens (merchant, account, run-end, relic) | keep (save-flag branches) | Yes for flagless saves |
| LUI-20 | `structure_decision.gd` legacy receipt fallback | keep | Yes — producer + save validator live |
| LUI-21 | `hud.gd` `_rune_tab()` + `tab12_*` fallback | **delete function** | No callers |
| LUI-22 | `hud.gd` `select_tab("menu")` + tab aliases | keep | Yes — dev session modes |
| LUI-23 | `ui/loading_screen.gd` vs `ui/v3_transition.gd` | keep both; unify later (design-gated) | Yes — branch on save flag |
| LUI-24 | `hud_widgets.btn` size-sniff branches; `RU.skin_speed_button` | **delete dead branches/function** | No callers found |
| LUI-25 | Themes (none as `.tres`) + fonts (Noto/Cinzel) | keep themes; migrate Noto refs, keep Cinzel | Themes live (2 `Theme.new()`), fonts below |
| LUI-26 | Factory `hudv3.slab` component | delete from factory spec/export | Published, never used by game |
| LUI-27 | `production/ui_design/` Penpot pipeline docs/receipts | keep artifacts, fix docs | Receipts are provenance for live PNGs |
| LUI-28 | `assets/ui/` Penpot PNG families | keep until per-family audit migration | Yes — dynamically named, still drawn/gating |
| LUI-29 | `ui/dev_lab.gd` (dev-only panel) | keep; migrate its `chip` box with LUI-05 | Yes via Settings → Developer Mode |
| LUI-30 | `intro_card.gd` vs `structure_tag.gd` | keep both | Yes — distinct intro roles |

---

## Scope and method

Scope: `game/ui/` (screens, panels, kits, skins), Penpot-era textures reached through
`ui/skin.gd`, old decision panels, tree views, themes/styles/fonts, and the production-side
Penpot pipeline that feeds them. Binding context: `game/docs/DECISIONS.md` (overrides older
docs), `game/docs/UI_RULES.md`, `game/AGENTS.md`, `game/CLAUDE.md`, `game/docs/CODEMAP.md`.
No file under `game/` was modified. Citations are `file:line` in `game/` unless prefixed
`inventory/`.

Entry chain (for every "reachable from where" below): main scene is
`res://ui/meta_menu.tscn` (`project.godot:8`, script `ui/meta_menu.tscn:3`), which starts
`res://main.tscn` (`main.tscn:3-6`, `scripts/game.gd`), which builds the HUD
(`scripts/game.gd:21` preloads `ui/hud.gd`). Two flags decide old-vs-new everywhere:

- **New-run default**: `static var new_runs_v3 := not OS.get_cmdline_args().has("--script")`
  (`scripts/game.gd:225`, comment `scripts/game.gd:223-224`: ON for real play since
  2026-12-08; `--script` runs keep the old flow unless they set it). Test harness forces
  `fresh_run_v3 := false` by default (`tests/run_all.gd:58,80`).
- **Per-save flag**: `RunV3.active(game)` = `campaign.run.modifiers.run_v3`
  (`scripts/run_v3.gd:20-25`). Old saves keep old rules (`DECISIONS.md:3002-3005`); saves
  regenerate maps from seed + modifiers (`CLAUDE.md:53-55`), so any branch keyed on the
  save flag is load-bearing for old saves even when new runs never take it.

Headline result: almost nothing v8/Penpot-named is dead. The v8 files were re-skinned onto
factory `hudv3.*` assets in place (buttons `ui/style_v8.gd:38-44`, cards
`ui/card_v8.gd:31-33`, panels via `V3.body_like` `ui/hudv3_parts.gd:265-270`), so the file
names lie and the contents are current. The genuinely safe deletions are small: two dead
functions (`skin.button`, `hud._rune_tab`), two dead RU/HW branches, test-only containers,
and a test-retained decor helper. Everything Penpot-textured that is still drawn must be
migrated texture-by-texture; deleting `ui/skin.gd` or `assets/ui/` today blanks most of
the UI (fallback is a 4×4 image, `ui/skin.gd:50-52`).

---

## LUI-01 — `ui/skin.gd` Penpot texture loader (`tex`/`box`)

- **Where**: `ui/skin.gd:2` (header), `ui/skin.gd:36-62` (`tex`), `ui/skin.gd:87-99`
  (`RUNE_PANEL` map), `ui/skin.gd:112-151` (`box`).
- **Evidence**: search `UISkin\.tex\(|UISkin\.box\(` in `game/ui` → 80 matches (e.g.
  `ui/rune_icon.gd:272` `UISkin.tex("rune_%s_g%d" ...)`, `ui/hud.gd:638`,
  `ui/structure_decision.gd:561`). From scripts: `scripts/merchants.gd:9`,
  `scripts/world/front_markers.gd:19`, `scripts/vfx.gd:444` preload/use `skin.gd`.
  `tex()` also resolves factory icons via the `f2d:` prefix (`ui/skin.gd:37-45`), so it is
  not Penpot-only anymore.
- **Reachable from**: every screen (HUD, craft, merchant, structures, meta menu) and VFX
  sprite loading. Missing texture → warning + 4×4 placeholder (`ui/skin.gd:50-52`).
- **Verdict**: **keep**; migrate texture-by-texture to factory assets
  (`DECISIONS.md:2358-2359` gradual migration; `DECISIONS.md:2367` legacy PNGs stay).
- **Exact change**: none now. Per family: publish factory replacement, switch call site
  (`RU.rtex` `ui/rune_ui.gd:153-154` or `F2D.tex`), run `RC_TEX_AUDIT` (hook at
  `ui/skin.gd:65-81`), then archive the PNG family.
- **Risk**: deleting now = blank UI + warnings everywhere. High.
- **Tests**: `tests/test_zz_runtime_assets.gd:34-42` (packed-PNG loading through
  `UISkin.tex`), `tests/test_v8.gd:204` (`craft_circle` Penpot export still asserted).

## LUI-02 — `ui/skin.gd` `button()` (btn13 Penpot buttons)

- **Where**: `ui/skin.gd:154-173`.
- **Evidence**: search `UISkin\.button|UI\.button` in `game/scripts` → no matches; in
  `game/tools` → no matches; in `game/ui` the pattern
  `UISkin\.button|UI\.button|\.skin_button|skin_screen_button` → 21 matches, all
  `skin_button`/`skin_screen_button`, none `UISkin.button`; in `game/tests` the same
  pattern matched only the three `UISkin` preload constants
  (`tests/test_zz_runtime_assets.gd:7`, `tests/test_tips_v2.gd:5`, `tests/test_v8.gd:204`
  line shown by grep), no `.button(` call. Live buttons route
  `HW.btn` → `V8.skin_button` → factory `hudv3.button` (`ui/hud_widgets.gd:30`,
  `ui/style_v8.gd:38-44`).
- **Reachable from**: nowhere found in ui/scripts/tests/tools.
- **Verdict**: **delete** the function.
- **Exact change**: delete `ui/skin.gd:154-173`. Delete `btn13_*`/`coin_*` PNGs only after
  an `RC_TEX_AUDIT` run shows zero requests (dynamic names — per-file deletion is
  UNVERIFIED, see LUI-28).
- **Risk**: low for code; medium for premature PNG deletion.
- **Tests**: `tests/test_v8.gd:207-208` (Craft/Cancel are `hudv3.button`), compile-all.

## LUI-03 — `ui/skin.gd` `load_png()` / `res_exists()` wrappers

- **Where**: `ui/skin.gd:20-25`.
- **Evidence**: search `res_exists|load_png` in `game/ui` → 2 matches, both definitions
  (`ui/skin.gd:20,24`); in `game/scripts` → 1 unrelated match
  (`Image.load_png_from_buffer`, `scripts/runtime_assets.gd:22`); in `game/tools` → no
  matches; in `game/tests` → 1 match: `UISkin.res_exists(dest)` asserted at
  `tests/test_zz_runtime_assets.gd:34`.
- **Reachable from**: `res_exists` — that one test only. `load_png` — nowhere found.
- **Verdict**: **delete** `load_png`; **migrate then delete** `res_exists`.
- **Exact change**: delete `load_png` (`ui/skin.gd:24-25`); in
  `tests/test_zz_runtime_assets.gd:34` drop the `UISkin.res_exists(dest)` conjunct
  (`Assets.exists(dest)` is already checked on the same line), then delete
  `ui/skin.gd:20-21`.
- **Risk**: low.
- **Tests**: `test_zz_runtime_assets` (runtime-assets context).

## LUI-04 — `ui/tex_box.gd` Penpot 9-slice StyleBox

- **Where**: `ui/tex_box.gd:2-6` (header), `ui/tex_box.gd:27-35` (`setup`), `:38-155` (draw).
- **Evidence**: preloaded by `ui/skin.gd:5` and used for every `skin.box()` result
  (`ui/skin.gd:118,147`); direct new uses in `ui/rune_ui.gd:260` (`lintel`) and
  `ui/rune_ui.gd:296` (`number_box`). Search `res://ui/` in `game/ui` (limit 500, truncated)
  surfaced both direct uses; targeted reads confirmed them.
- **Reachable from**: all Penpot panel skins (through `skin.box`) plus RU lintel/number-box.
- **Verdict**: **keep**, migrate together with LUI-01/LUI-11. Factory boxes use
  `F2D.box` (nine-slice from the factory manifest, `ui/f2d.gd:6` ROOT) instead.
- **Exact change**: none now; per call-site replacement as in LUI-05/LUI-11.
- **Risk**: high if deleted early (every `UISkin.box` caller breaks).
- **Tests**: `test_v8` arena/panel checks (`tests/test_v8.gd:206-208`), UI suite.

## LUI-05 — `V3.body_like(UISkin.box(...))` margin-only shims

- **Where**: `ui/hudv3_parts.gd:263-270` (`body_like` copies only content margins from the
  old box onto a factory `hudv3.band`); call sites include `ui/relic_reward.gd:71`,
  `ui/run_end.gd:42`, `ui/pack_stage.gd:68`, `ui/hud.gd:1120`, `ui/meta_menu.gd:158`,
  `ui/meta_menu.gd:285`, `ui/damage_report.gd:42`, `ui/craft_graph_expanded.gd:91`,
  `ui/hud_tower_card.gd:80`.
- **Evidence**: search `UISkin\.box|UI\.box|V8\.box` in `game/ui` → 34 matches; the nine
  above pass the result straight into `body_like(...)`. Reading
  `ui/hudv3_parts.gd:265-270`: the Penpot texture is never drawn — only margins survive.
  Yet `UISkin.box` still loads the PNG (`ui/skin.gd:49,113-118`).
- **Reachable from**: menu modal, run-end, relic reward, pack stage, damage report,
  expanded craft graph, tower card, meta account/nav panels — all live.
- **Verdict**: **migrate** (small, safe cleanup; kills pointless Penpot loads).
- **Exact change**: add `V3.body_margins(content: Vector4) -> StyleBox` (duplicate
  `Kit.box("hudv3.band")`, set the four content margins); replace each
  `body_like(UISkin.box(name, margins, content))` / `body_like(V8.box(name))` with
  `body_margins(content-or-defaults)`. Note `skin.box` internally adjusts content
  (`rp - Vector4(8,8,8,8)`, `ui/skin.gd:118`) — copy the *effective* margins per site,
  verified by screenshot diff.
- **Risk**: low-medium (margin drift only; no art change). Visual check required
  (Claude design gate, `AGENTS.md:61`).
- **Tests**: `tests/test_v8.gd:206-208`, `tests/ui/run_ui.gd` tower-card geometry
  (`tests/ui/run_ui.gd:291-294`), full UI suite captures.

## LUI-06 — `ui/style_v8.gd` shim + write-only `penpot_face` meta

- **Where**: `ui/style_v8.gd:2` (header), `:30-34` (`tex`/`box` pass-throughs to
  `skin.gd`), `:38-50` (`skin_button`, already factory), `:57-61`
  (`skin_screen_button` sets meta `penpot_face`).
- **Evidence**: search `penpot_face` in `game/` → 1 match, the setter
  (`ui/style_v8.gd:61`); no reader found in any directory searched (whole `game/`).
  `skin_screen_button` callers: `ui/hud_widgets.gd:44,46,48`, `ui/craft_table.gd:118,145`.
  Its button effect is just `skin_button` with a kind choice (`ui/style_v8.gd:58-59`).
- **Reachable from**: `HW.btn` and craft table buttons (live, see LUI-24).
- **Verdict**: **keep** the shim (many `V8.` callers); **delete** the meta line.
- **Exact change**: remove `button.set_meta("penpot_face", key)` (`ui/style_v8.gd:61`).
  Optional later: rename file/functions to drop "v8" (codemod over all `V8.` preloads);
  not required for correctness.
- **Risk**: low (meta write-only per search above).
- **Tests**: `test_v8` button-texture checks (`tests/test_v8.gd:207-208`).

## LUI-07 — `ui/card_v8.gd` offer/pack/loot card

- **Where**: `ui/card_v8.gd:2-6` (stale header: "100×150", "Cinzel title"),
  `:28-33` (actual: fixed 98×134 factory `hudv3.tile`), `:85-86` (`base_size`).
- **Evidence**: preloads found in `ui/offer_card.gd:6`, `ui/pack_view.gd:7`,
  `ui/rune_offer_v8.gd:3`, `ui/mint_offer.gd:4`, `ui/relic_reward.gd:25`,
  `ui/pack_stage.gd:15`, `ui/structure_decision.gd:33`, `ui/hud_tooltip.gd:138`,
  `ui/tower_details.gd:240` (grep `res://ui/` in `game/ui`). Internal `TowerOfferSlot`
  used at `ui/structure_decision.gd:1514`.
- **Reachable from**: merchant panel, castle rune shop, pack stage, relic reward,
  structure offers — all live. `DECISIONS.md:2454-2459` documents the hudv3-tile reskin.
- **Verdict**: **keep** (name only is legacy). Fix the stale header comment.
- **Exact change**: none functional. Optional rename `card_v8.gd → card.gd` with preload
  codemod; do not bundle with other changes.
- **Risk**: none if untouched; rename churn risk only.
- **Tests**: `test_v8` card checks, `test_card_slots`/`test_hud_al` named in
  `DECISIONS.md:2464-2465` (referenced, not opened here — UNVERIFIED line-level).

## LUI-08 — `ui/arena_slot_v8.gd` craft-wheel socket

- **Where**: `ui/arena_slot_v8.gd:1` (`extends "res://ui/slot.gd"`), `:36,63`
  (`UISkin.tex("rune/slot__armory__empty")`).
- **Evidence**: preloads at `ui/craft_table.gd:12`, `ui/graft_ring.gd:13`,
  `ui/craft_graph_expanded.gd:17` (grep `res://ui/` in `game/ui`).
- **Reachable from**: craft table arena, graft ring, expanded craft graph — live.
  The DECISIONS craft-arena exception also protects this area (`DECISIONS.md:2370`).
- **Verdict**: **keep**; migrate the one Penpot slot texture with LUI-28.
- **Exact change**: none now. Optional rename with LUI-07.
- **Risk**: low if untouched.
- **Tests**: `test_v8` arena checks (`tests/test_v8.gd:201-215`).

## LUI-09 — `ui/rune_offer_v8.gd` castle-shop rune button

- **Where**: `ui/rune_offer_v8.gd:2` (header), `:24-25` (wraps `Card.new()`).
- **Evidence**: single caller found: `preload("res://ui/rune_offer_v8.gd").new()` at
  `ui/hud_pages.gd:48` (grep `rune_offer_v8` in `game/ui` via the `res://ui/` sweep).
- **Reachable from**: castle rune catalogue inside the merchant panel (`ui/hud_pages.gd:30-63`),
  itself called from `ui/merchant_panel.gd:243`.
- **Verdict**: **keep** — thin live adapter, not superseded (v3 bazaar reuses the same
  catalogue visibility at `ui/merchant_panel.gd:1656-1657`).
- **Exact change**: none. Optional rename with LUI-07.
- **Risk**: none if untouched.
- **Tests**: merchant/shop tests via UI suite; grade-row behaviour at
  `ui/hud_pages.gd:68-94`.

## LUI-10 — `ui/ritual_audio_v8.gd` synthesized sine cues

- **Where**: `ui/ritual_audio_v8.gd:2` (header), `:6-30` (`cue`), `:32-50` (`play`).
- **Evidence**: search `ritual_audio` in `game/ui` → 2 matches
  (`ui/reward_fly.gd:766` `.play(self, q)`, `ui/craft_ritual.gd:4` preload); in
  `game/scripts` → no matches; in `game/tests` → 1 match (`tests/test_v8.gd:102`
  `.cue(quality)` asserted non-silent/non-clipping at `:106`). Craft path already prefers
  the AudioDirector and uses the cue only as fallback (`ui/craft_ritual.gd:52`);
  reward-fly bypasses the director entirely (no `AudioDirector` in `ui/reward_fly.gd` —
  grep `AudioDirector|emit_at` there → no matches). Binding intent:
  `DECISIONS.md:2625` (v8 sine beeps go when approved sounds land) +
  `DECISIONS.md:2653-2658` (AudioDirector in game, candidates on by default for the test).
- **Reachable from**: reward landing (`ui/reward_fly.gd:756-766`), craft ritual fallback.
- **Verdict**: **migrate, then delete**.
- **Exact change**: (1) register/point a director event for reward landing following the
  `craft.ritual` pattern (`ui/craft_ritual.gd:52`); replace `ui/reward_fly.gd:766` with
  `AudioDirector.emit_at(...)` (keep the 90 ms throttle at `:759`). (2) Remove the
  fallback lambda at `ui/craft_ritual.gd:4,52`. (3) Delete `ui/ritual_audio_v8.gd`.
  (4) Replace the cue assertions at `tests/test_v8.gd:101-106` with a director-event check
  (exact audio test harness UNVERIFIED — not opened).
- **Risk**: low (audio-only; muted/headless already guarded, `ui/ritual_audio_v8.gd:33-48`).
- **Tests**: `test_v8` (cue block), audio suites UNVERIFIED by name.

## LUI-11 — `ui/rune_ui.gd` (RU) Rune Language facade

- **Where**: `ui/rune_ui.gd:2-4` (header: 438 Penpot textures in `assets/ui/rune/`),
  `:153-154` (`rtex` → `UISkin.tex("rune/"+slug)`), `:260` (TexBox lintel), `:296`
  (TexBox number box), `:388-410` (`icon_button`, Penpot `button__<family>__*` faces),
  `:283-287` (`title_banner` already routes to `V3.title`), `:317-375` (`SegmentedBar`).
  Delegation to the zero-dependency primitives layer at `:70-146`.
- **Evidence**: preloaded as `RU` across the UI (e.g. `ui/hud.gd:25`, `ui/hud_pages.gd:9`,
  `ui/meta_menu.gd:14` — `res://ui/` sweep in `game/ui`). `title_banner` callers:
  `ui/relic_reward.gd:132`, `ui/run_end.gd:91` (grep `title_banner` in `game/ui` → 7 matches).
  `icon_button` caller: `ui/meta_menu.gd:226`.
- **Reachable from**: every screen. This is the migration facade, not a dead kit.
- **Verdict**: **keep**; migrate function-by-function (`lintel` → `V3.lintel`
  `ui/hudv3_parts.gd:277`, `icon_button` → `V3.key` `ui/hudv3_parts.gd:45`,
  `number_box` → factory well) — each is a design change, Claude-gated (`AGENTS.md:61`).
- **Exact change**: none now. Dead member found inside it is LUI-24
  (`skin_speed_button`), deleted separately.
- **Risk**: high if bulk-deleted; low per-function with captures.
- **Tests**: UI suite (`tests/ui/run_ui.gd`), `test_v8`, `test_toast` (named at
  `DECISIONS.md:2387`, not opened — UNVERIFIED line-level).

## LUI-12 — `ui/merchant_skin.gd` merchant seam

- **Where**: `ui/merchant_skin.gd:2` (header claims Penpot pictures), `:174-175`
  (`panel_box` → `V8.box("panel8",24)`), `:178-181` (`section`).
- **Evidence**: content is mostly text/data (`body_tip` `:118-137`, `body_mechanic_line`
  `:60-103`), not pictures. Search `panel_box\(\)|\.section\(|MerchantSkin\.section|M\.section`
  in `game/ui` → 2 matches: caller `ui/pack_stage.gd:111` (`M.panel_box()`) + definition.
  Search `\.section\(` in `game/scripts` → no matches; in `game/tests` → no matches.
  (`game/tools` not searched for `section(` — UNVERIFIED there.)
- **Reachable from**: merchant panel, tooltip, tower card, pack stage (live), e.g.
  `ui/hud_tooltip.gd:89,137`, `ui/hud_tower_card.gd:398-399`.
- **Verdict**: **keep** file; **delete** `section()`; **migrate** `panel_box()` with LUI-05.
- **Exact change**: delete `ui/merchant_skin.gd:177-181` (after a `tools/` grep); replace
  `ui/pack_stage.gd:111` panel box with `V3.body_margins(...)` per LUI-05, then delete
  `panel_box()` (`ui/merchant_skin.gd:173-175`).
- **Risk**: low.
- **Tests**: merchant/tooltip tests via UI suite.

## LUI-13 — `ui/style.gd` palette + font factory

- **Where**: `ui/style.gd:2` (header), `:18-21` (family tints), `:31-39` (`font()` maps old
  roles onto token fonts), `:42-52` (`label`).
- **Evidence**: preloaded as `S` across `game/ui` (e.g. `ui/hud.gd:11`,
  `ui/keyword_text.gd:4` — `res://ui/` sweep). Font mapping is current-design compliant:
  `DECISIONS.md:2553-2557` (Eczar/Nunito roles). Token loader behind it:
  `ui/tokens.gd:29-31,80-102`.
- **Reachable from**: label creation everywhere.
- **Verdict**: **keep**. (Palette constants duplicate `ui/rune_ui.gd:40-56` —
  dedupe candidate only; per-constant usage not counted, UNVERIFIED.)
- **Exact change**: none now.
- **Risk**: none if untouched.
- **Tests**: UI suite.

## LUI-14 — `ui/bar.gd` + `RU.SegmentedBar`

- **Where**: `ui/bar.gd:2` (header claims Penpot textures), `:35-62` (actual drawing is
  flat procedural rects; the `UISkin` preload at `:4` is never used in the body I read,
  `:1-62`), `:7-19` (fill colors). `SegmentedBar`: `ui/rune_ui.gd:317-375`.
- **Evidence**: search `bar\.gd|Bar\.new|SegmentedBar|segmented_bar` in `game/ui` → 29
  matches. `Bar.new` sites: `ui/camp_inspector.gd:86,88`, `ui/tower_details.gd:387`,
  `ui/damage_report.gd:217,224`, `ui/hud_craft_page.gd:108` (hidden dummy, LUI-15 area).
  `segmented_bar` sites: `ui/meta_menu.gd:263,771,786,926,1072,1094`,
  `ui/damage_panel.gd:227`, `ui/meta_trees_view.gd:129`.
- **Reachable from**: camp/enemy inspector, tower details, damage report/panel, meta menus.
- **Verdict**: **migrate then delete `bar.gd`** (keep `SegmentedBar` until then).
  Factory replacement exists but is not a drop-in: `ui/f2d_meter.gd:21-31` takes a fixed
  factory size (`Kit.size(id)`) with sleeve+clipped fill, no segments/text — used today at
  `ui/hud_status.gd:313,346`.
- **Exact change**: publish factory meter variants at the inspector/report sizes (1:1,
  `docs/UI_RULES.md:7-25`), swap the five `Bar.new` sites preserving kind colors
  (`ui/bar.gd:7-19`), then delete `ui/bar.gd`. `SegmentedBar` migration is per-site
  (XP/completion bars) — same factory-meter route.
- **Risk**: medium (layout/visual; needs captures at all UI-suite sizes).
- **Tests**: UI suite; damage/inspector layout checks in `tests/ui/run_ui.gd` (partially
  opened, `:258-297`).

## LUI-15 — `ui/rune_tree.gd` in hidden "StructureAPI" container

- **Where**: `ui/rune_tree.gd:2-7` (header: Penpot `node_*`/`groove*`/`tree_ring` art);
  hidden host at `ui/hud_craft_page.gd:39-58` (`hidden.visible=false`, comment `:39`
  "Structure API remains available to tools; the full inspector owns the expanded tree");
  API at `ui/hud_craft_page.gd:287-320` (`show_structure_of` body + `_struct_caption`).
- **Evidence**: search `struct_tree|show_structure_of|struct_cap|struct_pick` in
  `game/tests` → 1 match (`tests/ui/run_ui.gd:264` calls `hud.show_structure_of("base")`);
  in `game/tools` → no matches; in `game/scripts` → 6 matches, all in
  `scripts/dev/session_modes.gd:97-108` (drives `struct_tree.root_item/selected/picked`
  for screenshot prefixes). In `game/ui`: `hud.struct_name/details_btn/struct_act` are
  written only inside the hidden container (`ui/hud_craft_page.gd:49-58,285-320`) —
  distinct from the live tower-card `details_btn` (`ui/hud_tower_card.gd:202-206`,
  asserted at `tests/ui/run_ui.gd:293`).
- **Reachable from**: player — **no** (invisible container). Dev screenshot tool
  (`scripts/dev/session_modes.gd`) and `tests/ui/run_ui.gd:264` — yes.
- **Verdict**: **migrate, then delete**.
- **Exact change**: (1) `session_modes.gd:97-108` → drive selection through
  `hud.inspect(...)`/craft-table state (the inspector at `ui/rune_inspector.gd:68` already
  owns the full graph via `rune_inspector_graph.gd`); (2) `run_ui.gd:264` → assert craft
  table/inspector state instead; (3) delete hidden container
  (`ui/hud_craft_page.gd:39-58`), `show_structure_of`/`_struct_caption`/`_struct_action`
  (`ui/hud_craft_page.gd:280-345`), the `hud.gd` member declarations
  (`ui/hud.gd:70-72` region — verify exact lines before editing), and `ui/rune_tree.gd`.
  `RV.build/describe` (`ui/hud_craft_page.gd:293,312`) stay — they are data, not this view.
- **Risk**: medium (dev-tool screenshots + caption consumers; no player path).
- **Tests**: `tests/ui/run_ui.gd` craft section, dev session-mode captures.

## LUI-16 — `ui/stone_decor.gd` + `ui/panel13_seams.json`

- **Where**: `ui/stone_decor.gd:3` ("Runtime decoration was removed"), `:22-26` (seams
  JSON), `:48` (`moss_layout`); seam data `ui/panel13_seams.json` (read via
  `ui/stone_decor.gd:24`).
- **Evidence**: search `stone_decor|StoneDecor|moss_layout|panel13_seams` in `game/` →
  48 matches, of which runtime-relevant: definition + self-reference
  (`ui/stone_decor.gd:24,48`), comment (`ui/skin.gd:145`), `docs/CODEMAP.md:393` ("retained
  for their invariant tests. Runtime decoration was removed"), and the sole code consumer
  `tests/test_d3_tooltips.gd:9` (`const Decor`) with checks at `:81-96`. Remaining matches
  are `.agent-cache/`, `TODO.md`, docs. Corroborating: `tests/test_v8.gd:206,208` assert
  panels have **no** `StoneDecor` node.
- **Reachable from**: no runtime UI code found; one test file.
- **Verdict**: **delete** (with its test block).
- **Exact change**: delete `ui/stone_decor.gd` + `ui/panel13_seams.json`; remove
  `tests/test_d3_tooltips.gd:9` preload and the moss loop `:80-96`.
- **Risk**: low (test-only; moss PNGs in `assets/ui/` become audit candidates, LUI-28).
- **Tests**: `test_d3_tooltips` (after edit), `test_v8`.

## LUI-17 — `ui/containers/auto_fit_grid.gd` + `responsive_root.gd`

- **Where**: `ui/containers/auto_fit_grid.gd:4-5` (`class_name AutoFitGridContainer extends even_grid`),
  `ui/containers/responsive_root.gd:1-4` (`class_name ResponsiveRoot`, bounded-scale fallback `:30-31`).
- **Evidence**: search `AutoFitGridContainer|ResponsiveRoot|auto_fit_grid|responsive_root`
  in `game/ui` → 2 matches (the class definitions only); in `game/scripts` → no matches.
  In `game/tests`: `tests/test_f2d_auto_fit_grid.gd:3` and
  `tests/test_f2d_responsive_root.gd:3` preload them (both opened). Game-wide search also
  hit only those tests + `.agent-cache/` + `TODO.md:387-393` + a factory design doc.
  Superseded mechanisms: live grids use `ui/even_grid.gd`
  (`ui/hud_craft_page.gd:111`, `ui/hud_armory.gd:13`, `ui/merchant_panel.gd:323`);
  live 1:1 scaling is `hud._one_to_one` (`DECISIONS.md:2561-2563`), which contradicts
  `ResponsiveRoot.bounded_scale` (`>= 0.85`, scalar scale vs `docs/UI_RULES.md:7-25`).
  Note: only file in `ui/` with `class_name` besides `f2d.gd` and `responsive_root.gd`
  (search `class_name` in `game/ui` → 3 matches) — `.tscn` editor use would have shown in
  the game-wide name search; none found.
- **Reachable from**: tests only.
- **Verdict**: **delete** both files + both tests.
- **Exact change**: delete `ui/containers/` (both files), `tests/test_f2d_auto_fit_grid.gd`,
  `tests/test_f2d_responsive_root.gd`. If the factory design system wants containers kept
  as reference, move them under `production/` — do not keep runtime-dead `class_name`s.
- **Risk**: low.
- **Tests**: remaining `f2d_*` tests; compile-all.

## LUI-18 — `ui/meta_trees_view.gd` (ST3 Grace/Spec) vs `ui/faith_tree_view.gd` (Run v3)

- **Where**: branch at `ui/meta_menu.gd:198`
  (`faith_tree_view.new() if GameScript.new_runs_v3 else TreesView.new()`); flag default
  `scripts/game.gd:225`; test default `tests/run_all.gd:58,80`.
- **Evidence**: search `meta_trees_view|faith_tree_view` in `game/` → 111 matches
  (runtime-relevant: `ui/meta_menu.gd:24,198`, `ui/faith_tree_view.gd:4`,
  `tests/test_faith_view.gd:11`, `tests/test_trees_v3.gd:251-252` source-string checks,
  `tools/faith_tree_shot.gd:29`, `tools/ui_baseline/capture.gd:251-259` meta-tree shots;
  rest docs/cache). Old-account migration into faith exists and runs on v3 run start:
  `scripts/meta/faith_tree.gd:198-216` (`migrate`), called at `scripts/game.gd:379` —
  but only when `RunV3.active(self)` (`scripts/game.gd:377`), i.e. per-save flag.
  Related old-mode menu branches on the same static flag: keeper vs HRP plaque
  (`ui/meta_menu.gd:229-279`), wordmark vs lintel (`:310-313`), account page v3 vs old
  (`:722-724`, bodies at `:726+` and `:1018+`).
- **Reachable from**: normal launch (`--script` absent → `new_runs_v3=true`,
  `scripts/game.gd:225`) → **faith view only**; meta-trees is player-unreachable today.
  `--script` runs (tests/tools/bots) → meta-trees, plus the ST3 tests above.
  Flagless *saves* loaded in real play still hit the faith branch in the menu (branch is
  on the static, not the save) — the faith `migrate()` then runs at first v3 run start.
- **Verdict**: **keep both now**. Do not delete `meta_trees_view.gd` until the test
  harness default flips.
- **Exact change (future migration, in order)**: (1) flip `tests/run_all.gd:58`
  `fresh_run_v3` default and fix ST3-only tests (`test_trees_v3` source checks,
  `test_skill_tree_layout`, `test_grace_slots` — named by grep, lines UNVERIFIED except
  `test_trees_v3.gd:251`); (2) repoint `tools/ui_baseline/capture.gd:251-259` shots;
  (3) simplify `ui/meta_menu.gd:198` to faith-only and delete the static-flag branches
  listed above; (4) delete `ui/meta_trees_view.gd`. Keep `tree_engine.gd`/`build_mods.gd`
  (frozen `spec_build` in old saves still reads them — verify before any engine deletion;
  UNVERIFIED here).
- **Risk**: medium-high now (breaks ST3 tests/tools and script-mode menu); low after (1)-(2).
- **Tests**: `test_faith_view` (`tests/test_faith_view.gd:11-18`), `test_trees_v3`,
  skill-tree layout tests, UI suite.

## LUI-19 — Old-mode sections inside shared screens (flag-branched, not dead)

- **Where**: merchant old stock/recruit path `ui/merchant_panel.gd:1671+` vs v3 bazaar
  `:1650-1670` (gate `RunV3.active(hud.game)` at `:271-272,1650`); meta-menu old account
  body `ui/meta_menu.gd:726+` vs `_rebuild_account_body_v3` `:1018+` (gate `:722`);
  run-end HRP section `ui/run_end.gd:116+` vs `_v3_faith_section` (gate `:111`);
  relic face-down deal `ui/relic_reward.gd:143-144` (v3 deals face-up).
- **Evidence**: search `RunV3\.active|run_v3` in `game/ui` → 28 matches, including all
  gates above plus `ui/hud_run_meta.gd:109`, `ui/hud_status.gd:425`,
  `ui/meta_backdrop.gd:122`. Gate definition: `scripts/run_v3.gd:20-25` (save modifier).
  Merchant old path is the *only* path when the modifier is absent:
  `ui/merchant_panel.gd:272` falls back to `hud_towers.open_bodies`, `:1672` hides `_v3_box`.
- **Reachable from**: any flagless save (resumed run keeps its modifiers,
  `scripts/game.gd:366-367` restore path) and all `--script` fixtures
  (`tests/run_all.gd:58`).
- **Verdict**: **keep both sides**. These are the save-compatibility branches the task
  warns about; deleting the old side breaks old saves' shop/account/run-end screens.
- **Exact change**: none until a save-format migration retires flagless runs. Future:
  delete old branches site-by-site behind a `run_v3` save migration (cf. faith
  `migrate()` pattern, `scripts/meta/faith_tree.gd:201`), never by flagflip alone.
- **Risk**: high if deleted now (old-save soft-locks / missing shop).
- **Tests**: merchant tests both modes, `test_meta_run_end` (named at
  `ui/run_end.gd:371` header reference), v3 flow tests — exact files UNVERIFIED beyond
  those cited.

## LUI-20 — `ui/structure_decision.gd` legacy receipt fallback

- **Where**: `ui/structure_decision.gd:17-19` (header: live receipts go to `reward_fly`;
  direct legacy receipt views "stay cleanly supported for old saves & tests"),
  `:563-575` (fallback rendering), archetype dispatch `:621-638`.
- **Evidence**: producer is live code, not just tests: `scripts/structures.gd:794-806`
  (`_receipt` → `_settle_curses` → `_open(receipt)` / curse-replace), view mapping
  `scripts/structures.gd:1414-1422`, and save validation requires the shape:
  `scripts/structures.gd:1684` ("damaged receipt"), `:1689-1693` (curse-replace receipt).
  Test producers also exist (`tests/test_artifacts_v2.gd:176`,
  `tests/test_gameplay_feedback.gd:12,21` — grep hits, not opened in full).
  Replacement: `ui/reward_fly.gd:2-9` ("Replaces legacy receipt modals").
- **Reachable from**: cave/altar/curse flows in normal play (non-v3 and v3 alike —
  no `RunV3.active` gate in this file per the `game/ui` search above), plus any save
  resumed with an open receipt decision.
- **Verdict**: **keep**.
- **Exact change**: none now. Future retirement requires: (1) producers in
  `scripts/structures.gd:794-806` switched to reward-fly-only settlement,
  (2) a load-time migration converting open `mode:"receipt"` decisions in old saves
  (validator at `:1684,1689` must accept the migrated form), (3) then remove
  `ui/structure_decision.gd:563-575` + receipt archetype handling.
- **Risk**: high if deleted now (old saves fail validation or soft-lock on Continue).
- **Tests**: artifact/structure/curse suites (receipt checks cited above), rendered
  structure scenarios (`tests/rendered.sh:35` lists `receipt`/`long_receipt` modes — grep hit).

## LUI-21 — `hud.gd` `_rune_tab()` dead helper + `tab12_*` fallback

- **Where**: `ui/hud.gd:1247-1256`.
- **Evidence**: search `_rune_tab\(` in `game/` → 1 match (the definition). Live tabs are
  built factory-style at `ui/hud.gd:411-458` (`Kit.box("hudv3.key", ...)` `:421-423`).
  The fallback textures it would load, `tab12_*`, appear nowhere else in `game/ui`
  (grep `tab12_` in `game/ui` → only this function); the primary textures
  `rune/button__tab-craft__*`/`button__tab-merchant__*` exist in inventory
  (`inventory/assets_files.txt:4962-4969`) but are referenced only here.
- **Reachable from**: nowhere.
- **Verdict**: **delete function**.
- **Exact change**: delete `ui/hud.gd:1247-1256`. The eight `button__tab-*` PNGs then
  become audit candidates (LUI-28 process; do not delete sight-unseen).
- **Risk**: low.
- **Tests**: `test_hud_al` tab checks (named at `DECISIONS.md:2416-2417`, UNVERIFIED
  line-level), UI suite.

## LUI-22 — `hud.gd` `select_tab("menu")` forwarder + tab aliases

- **Where**: `ui/hud.gd:480-491` (comment: old "shop" id and "merchant"/"towers"/"armory"
  aliases; `"menu"` → `open_menu()`), pause-menu modal at `ui/hud.gd:1120,1226-1239`,
  content from `ui/hud_pages.gd:97-141` (called at `ui/hud.gd:1126`).
- **Evidence**: search `select_tab\("menu"\)` in `game/` → 4 matches: docs
  (`DECISIONS.md:337` compatibility note), a session transcript, and two live callers
  `scripts/dev/session_modes.gd:133,233`. The 6-Dec modal overhaul kept `_menu_page`
  (`ui/hud_pages.gd:97-99` header) — this is not the pre-modal menu tab.
- **Reachable from**: dev session modes (live); `select_tab` also used internally
  (`ui/hud.gd:226,678,931,982-996`).
- **Verdict**: **keep**.
- **Exact change**: none. Optional future: rename the dev callers to `open_menu()` and
  drop the `"menu"` alias — cosmetic, bundle only with session_modes edits.
- **Risk**: none if untouched.
- **Tests**: UI suite, dev session captures.

## LUI-23 — `ui/loading_screen.gd` vs `ui/v3_transition.gd`

- **Where**: `ui/loading_screen.gd:2-6` (factory parts, warm-up cover `:51` uses
  `intro.body`); `ui/v3_transition.gd:2-6` (unified D10 screen), `:40-59` (`open_root`,
  biome defaults `{}` `:40`); selector `ui/meta_menu.gd:1393-1413`
  (`uses_v3_transition` checks the *saved* run at `:1396`); consumers
  `scripts/game.gd:489-510` (warm-up branch), `:594` (`ls.finish()`),
  `:3106` (tutorial replay), `:3114-3115` (v3 new-run).
- **Evidence**: search `loading_screen` in `game/ui/meta_menu.gd` via grep
  `loading_screen|LoadingScreen` in `game/ui` → 5 matches (above); in
  `scripts/game.gd` → 2 matches (`:507,3106`). Menu comment states intent:
  "In Run v3 … never the old loading_screen" (`ui/meta_menu.gd:1399`).
- **Reachable from**: non-v3 saves (Continue → `uses_v3_transition` false,
  `ui/meta_menu.gd:1396`), tutorial replay (`scripts/game.gd:3102-3107`), and every
  flagless `--script`-forced real run. V3 path: `scripts/game.gd:491-505`.
- **Verdict**: **keep both**; unify later (design-gated — the v3 screen stamps map/seal/
  biome headers, `ui/v3_transition.gd:40,66`, which classic/large maps don't have).
- **Exact change (future)**: teach `open_root` a non-v3 headerless mode, switch
  `ui/meta_menu.gd:1412-1413` and `scripts/game.gd:506-510` else-branches to it, keep
  `finish()` contract (`ui/loading_screen.gd:85-91` vs v3 `finish` — caller at
  `scripts/game.gd:594` is type-agnostic), then delete `loading_screen.gd`.
- **Risk**: medium now (old-save Continue is the visible path); low after unification.
- **Tests**: UI/world rendered suites; `RC_FORCE_LOADING=1` manual check noted at
  `ui/loading_screen.gd:21`.

## LUI-24 — Dead button branches: `hud_widgets.btn` size-sniff + `RU.skin_speed_button`

- **Where**: `ui/hud_widgets.gd:42-48` (size-based `skin_screen_button` special cases
  40×40 / 46×46 / 196×48); `ui/rune_ui.gd:439-456` (`skin_speed_button`, Penpot
  `button__speed-*` faces). Live speed keys are factory `V3.key`
  (`ui/hud_status.gd:160-168`).
- **Evidence**: search `HW\.btn\(` in `game/ui` → 32 matches; none passes
  `Vector2(40, 40)`, `Vector2(46, 46)`, or `Vector2(196, 48)` (sizes in hits are e.g.
  250×48 `ui/pack_stage.gd:97`, 168×44 `ui/run_end.gd:293-295`, 36×28
  `ui/hud_pages.gd:76`). Search `skin_speed_button` in `game/ui` → definition only
  (`ui/rune_ui.gd:442`); in `game/scripts`, `game/tests`, `game/tools` → no matches each.
  `skin_screen_button` itself stays live via direct calls (`ui/craft_table.gd:118,145`
  — LUI-06).
- **Reachable from**: nowhere found.
- **Verdict**: **delete** the `hud_widgets.gd:42-48` branch block and the whole
  `skin_speed_button` function.
- **Exact change**: delete `ui/hud_widgets.gd:42-48` (keep the `skin_button` call at
  `:30` and icon handling `:31-41`); delete `ui/rune_ui.gd:439-456`. Speed PNGs become
  LUI-28 audit candidates.
- **Risk**: low. (`HW.btn` is also called with `Vector2.ZERO` at
  `ui/hud_craft_page.gd:51,57` — hidden API buttons, LUI-15 — unaffected.)
- **Tests**: `test_v8` button checks, UI suite.

## LUI-25 — Themes and fonts

- **Where**: themes — `ui/hud.gd:158-161` (`Theme.new`, default font only) and
  `ui/hud_craft_page.gd:69-74` (scrollbar `Theme` for the inventory scroll);
  fonts — `ui/tokens.gd:80-102` (token `family_file` loader), `data/ui/ui_tokens_v1.json:1`
  (single-line token file), wordmark load `ui/meta_menu.gd:352`.
- **Evidence**: glob `ui/**/*.tres` in `game/` → no files. Search `theme` in
  `game/project.godot` (pattern `main_scene|autoload|theme|fallback`) → 1 match
  (`project.godot:8` main scene only) — no project theme/fallback font. Fonts: search
  `Noto` in `data/ui/ui_tokens_v1.json` → no matches; `Cinzel` there → no matches;
  search `res://fonts/` in `game/ui` → 1 match (`ui/meta_menu.gd:352`
  `Cinzel-Variable.ttf`, the v3 wordmark at `:310-311`); in `game/scripts` → no matches.
  Token `family_file` values seen are `fonts/Nunito.ttf`/`fonts/Eczar.ttf`
  (`ui_tokens_v1.json:1` grep excerpt). Noto files exist in inventory
  (`inventory/assets_files.txt:10-13`) and are referenced by: factory tests/samples
  (search `NotoSans|NotoSerifDisplay` in `game/tools/asset_factory_2d` → 6 matches:
  `tests/test_render_pipeline.py:125,135`, `tests/fixtures/tokens/primitive.tokens.json:11`,
  `core/service.py:255`, `components/button/sample.json:11,20`) and one runtime-assets
  test packing `fonts/NotoSans-Regular.ttf` as a payload font
  (`tests/test_zz_runtime_assets.gd:25`, opened).
- **Reachable from**: both `Theme.new()` sites are live (HUD root theme inherited by
  structure panel `ui/structure_decision.gd:90`, menu modal `ui/hud.gd:1118`).
  Cinzel: live (wordmark). Noto: no game-runtime consumer found; factory/test consumers above.
- **Verdict**: **keep** both runtime themes and Cinzel. **Migrate then delete** Noto fonts.
- **Exact change**: repoint the 6 factory references + `tests/test_zz_runtime_assets.gd:25`
  to `Nunito.ttf`/`Eczar.ttf` (fixture payload only — any TTF works there), then delete
  `fonts/NotoSans-*.ttf` + `fonts/NotoSerifDisplay-Bold.ttf` (+ OFL txt if policy allows;
  keep license files conservatively). Other `tools/` dirs were not searched for Noto —
  UNVERIFIED beyond `tools/asset_factory_2d`.
- **Risk**: low runtime; medium factory-test churn.
- **Tests**: `test_zz_runtime_assets`, factory python tests (`test_render_pipeline.py`).

## LUI-26 — Factory component `hudv3.slab` (published, unused by game)

- **Where**: spec `tools/asset_factory_2d/components/hudv3/slab.json:2`; export selection
  `tools/asset_factory_2d/exporters/runtime.py:109`.
- **Evidence**: search `hudv3\.slab` in `game/` → 5 matches, all outside runtime:
  `DECISIONS.md:2518` ("exists, but the game does not use it" — opened context
  `:2516-2521`), the two factory files above, and `.agent-cache/state.json` (deleted-file
  hash records — cache noise). No `game/ui` or `game/scripts` match.
- **Reachable from**: factory publication only; published PNGs (if present in a checkout)
  are never loaded by game code per the search.
- **Verdict**: **delete from factory** (spec + export selection), separate from `ui/` work.
- **Exact change**: remove the `Selection("hudv3.slab", ...)` yield
  (`runtime.py:109`) and `components/hudv3/slab.json`; republish; confirm no manifest
  consumer breaks.
- **Risk**: low for game; factory tests may assert the component exists — UNVERIFIED
  (factory test suite not opened).
- **Tests**: factory python tests; `tools/import_check.sh` (named in `AGENTS.md:85`).

## LUI-27 — `production/ui_design/` Penpot pipeline (docs stale, artifacts are provenance)

- **Where**: `production/ui_design/README.md:1-27` (still describes Penpot as the source,
  `:9` invokes `tools/penpot_pipeline.py`); receipts/manifests: 38 entries listed in
  `production/ui_design/` (e.g. `hud8_media.json`, `tab12_media.json`, `receipts/`);
  orphan-review note `production/ui_design/_superseded_assets/ui_orphans_2026-11-22/REVIEW_NOTES.md:3-6`.
- **Evidence**: glob `tools/**/penpot*` in `game/` → no files; search `penpot_pipeline`
  in `game/tools` → no matches; glob `production/ui_design/pull_penpot*` → no files
  (the script named in `ui/skin.gd:2` does not exist in this copy). Glob
  `production/archive/penpot_2026-11-29/**` → no files, and `production/` listing has no
  `archive/` entry — contrary to `AGENTS.md:43-44` / `DECISIONS.md:2366-2367` archive path
  (UNVERIFIED whether the archive exists outside this copy). Binding decision:
  `DECISIONS.md:2354-2367` (factory is sole source; Penpot retired 2026-11-29; legacy
  exports stay in `assets/ui/`).
- **Reachable from**: nothing at runtime (`.gdignore`d production area per
  `AGENTS.md:29`); receipts are the provenance manifest for the still-loaded PNGs (LUI-28).
- **Verdict**: **keep artifacts**, **fix docs**.
- **Exact change**: rewrite `production/ui_design/README.md` header/commands to archive
  status (factory is source; pipeline retired with Penpot); fix `ui/skin.gd:2` stale
  `pull_penpot_exports.sh` reference. Do **not** delete `receipts/` or `*_media.json`
  while LUI-28 textures are live.
- **Risk**: low (docs). Deleting receipts early = provenance loss for shipped PNGs.
- **Tests**: none (docs).

## LUI-28 — `assets/ui/` Penpot PNG families (incl. dynamic-name families)

- **Where**: inventory `inventory/assets_files.txt:220+` (e.g. `rune_blood_g4.png` `:220`,
  `rune_electric_g1.png` `:222`); loader `ui/skin.gd:49` (`res://assets/ui/%s.png`);
  dynamic sites: rune renders `ui/rune_icon.gd:272` (`"rune_%s_g%d"`),
  `ui/rune_tree.gd:280`; structure renders `ui/structure_decision.gd:557-561`
  (`structure_<kind>.png`, existence-gated at `:558`); enemy cells
  `ui/hud_status.gd:546-547` (Penpot `enemy_<k>.png` existence *gates* the factory
  `render.enemy44` choice — deleting the PNG flips to the generic icon fallback);
  camp inspector `ui/camp_inspector.gd:306,311`; icon set `ui/hud_widgets.gd:21`
  (`"icon_"+name`).
- **Evidence**: search `assets/ui/` in `game/ui` → 23 matches (all sites above plus
  `ui/rune_ui.gd:150,386,439`, `ui/pack_stage.gd:326` `die16.png` gate,
  `ui/reward_fly.gd:646-650` existence fallback). Prior audit precedent:
  `REVIEW_NOTES.md:3` — a previous `RC_TEX_AUDIT` + static pass archived 584 orphan PNGs
  to `_superseded_assets/` (2026-11-22 numbers; stale for today's tree — UNVERIFIED
  current counts, and its `FAMILY_SUSPECTS_LEFT.txt` was not in the folder listing —
  only `REVIEW_NOTES.md` present). Audit hooks: `ui/skin.gd:48` (`RC_TEX_LOG`),
  `:65-81` (`RC_TEX_AUDIT` append).
- **Reachable from**: live via LUI-01 callers; several families are existence *gates*,
  not just pixels (`ui/hud_status.gd:547`, `ui/pack_stage.gd:326`,
  `ui/structure_decision.gd:558`), so "no static reference" ≠ "safe to delete".
- **Verdict**: **keep**; migrate per family with audit evidence.
- **Exact change**: per family — (1) run full UI + world suites with `RC_TEX_AUDIT=<file>`
  (plus `RC_TEX_LOG`) in both flag modes (v3 and flagless, since branches request
  different names, e.g. `ui/meta_menu.gd:238,420` old-only); (2) diff requested vs
  `inventory/assets_files.txt`; (3) publish factory replacements for requested names
  still Penpot-drawn; (4) archive unrequested files with receipts (follow the
  2026-11-22 precedent, `REVIEW_NOTES.md:3`).
- **Risk**: high if bulk-deleted (dynamic names + gates invisible to static grep).
- **Tests**: `test_zz_runtime_assets` (pack loading), full headless + rendered suites.

## LUI-29 — `ui/dev_lab.gd` Developer Lab (dev-only, still wired)

- **Where**: `ui/dev_lab.gd:2-5` (header), `:90` (`UISkin.box("chip", ...)` panel).
- **Evidence**: created only on dev map: `scripts/game.gd:3649-3652`
  (`load("res://ui/dev_lab.gd").new()` in `_setup_dev_map` `:3635`), gated by
  `dev_map` (`scripts/game.gd:305-314` DevSession pending). Player entry:
  Settings dev row `ui/settings_view.gd:281` with label supplied at `ui/hud.gd:1169`.
  No `res://ui/` preload of it was found in `game/ui` (sweep) — it is `load()`ed, hence
  the targeted script search.
- **Reachable from**: Settings → Developer Mode → Developer Test Map only. Not legacy;
  listed because it is a remaining direct `UISkin.box` caller outside the LUI-05 set.
- **Verdict**: **keep**; migrate its `chip` box when LUI-05 lands (dev-only, lowest priority).
- **Exact change**: none now; optional `V3.body_margins` swap at `ui/dev_lab.gd:90`.
- **Risk**: none if untouched.
- **Tests**: manual dev-map entry; compile-all.

## LUI-30 — `ui/intro_card.gd` vs `ui/structure_tag.gd` (both live, different jobs)

- **Where**: `scripts/intro_director.gd:6-7` preloads both; card `_ready` at
  `scripts/intro_director.gd:61` (`Card.new()`), tag at `:118` (`Tag.new()`);
  `ui/intro_card.gd:36-50` (centered enemy/tower intro, factory `intro.body` `:50`);
  `ui/structure_tag.gd:40` (world-anchored structure panel, `V3.close_button`).
  Binding split: `DECISIONS.md:2988` (structure intros are world-anchored tags;
  enemy/tower intros pause via intro director).
- **Evidence**: search `Card\.|Tag\.|intro_card|structure_tag` in
  `scripts/intro_director.gd` → 7 matches (above). Both files already use factory parts
  (`F.box("intro.body")` `ui/intro_card.gd:50`; `ui/structure_tag.gd:7-10` preloads
  f2d/hudv3) — neither is a Penpot leftover.
- **Reachable from**: first-sighting introductions (account-gated, Settings toggle per
  `DECISIONS.md:2827-2830`).
- **Verdict**: **keep both**. Recorded here because the pair *looks* like an old/new
  duplication; it is a role split.
- **Exact change**: none.
- **Risk**: none if untouched.
- **Tests**: intro/tutorial tests via headless suite (exact files UNVERIFIED).

---

## Cross-cutting notes

1. **File names lie; contents migrated.** `*v8*` files (LUI-06…09) and `style_v8` buttons
   already render factory art. Judging by name would delete live components. Conversely
   `bar.gd`'s header claims Penpot textures its body never loads (LUI-14), and
   `merchant_skin.gd`'s header claims pictures it doesn't contain (LUI-12) — headers are
   UNVERIFIED evidence; bodies were read.
2. **Save-flag branches are the compat surface.** LUI-18/19/20/23 old paths are reachable
   from flagless saves (`scripts/run_v3.gd:20-25`) and from the test harness default
   (`tests/run_all.gd:58`). Retiring any of them needs a save migration first (pattern:
   `scripts/meta/faith_tree.gd:201` + `scripts/game.gd:379`), not a flag flip.
3. **Existence gates hide usages.** Several Penpot PNGs now act as feature gates for
   factory art (`ui/hud_status.gd:547`, `ui/pack_stage.gd:326`,
   `ui/structure_decision.gd:558`). Static "no reference" searches miss these; only the
   `RC_TEX_AUDIT` runtime log (`ui/skin.gd:65-81`) proves a PNG unrequested.
   The big `res://ui/` sweep in `game/ui` was truncated at 500 matches — every
   file-level claim above was re-verified with a targeted search in the relevant
   directories (ui/scripts/tests/tools as noted per finding).

## Safe order of execution

1. **Delete now (code-only, zero runtime users found):** LUI-02 `skin.button()`,
   LUI-03 `load_png` (+`res_exists` with its one test line), LUI-21 `_rune_tab`,
   LUI-24 dead button branches, LUI-06 `penpot_face` line.
2. **Delete with their tests:** LUI-17 containers, LUI-16 stone decor.
3. **Migrate then delete:** LUI-05 margins-only helper (unlocks LUI-12 `panel_box`),
   LUI-10 ritual audio, LUI-15 hidden tree API, LUI-14 bar meter, LUI-25 Noto refs.
4. **Design-gated migrations:** LUI-11 per-function RU→hudv3, LUI-23 loading unification.
5. **Save-migration-gated retirements:** LUI-18 meta-trees, LUI-19 old sections,
   LUI-20 receipt fallback.
6. **Continuous:** LUI-01/04/28 texture families via `RC_TEX_AUDIT` (both flag modes);
   LUI-26/27 factory/docs cleanup alongside.

## UNVERIFIED (explicit)

- Per-PNG usage in `assets/ui/` today (needs `RC_TEX_AUDIT` runs; 2026-11-22 counts in
  `REVIEW_NOTES.md:3` are historical). Total PNG count not computed (inventory greps were
  capped/sampled).
- `merchant_skin.section(` callers under `game/tools/` (searched ui/scripts/tests only).
- Noto font references outside `tools/asset_factory_2d/` (other `tools/` subdirs not searched).
- Exact audio-registry steps for LUI-10 (registry files not opened) and audio test names.
- `production/archive/penpot_2026-11-29/` existence outside this copy (absent here).
- Whether `tree_engine.gd`/`build_mods.gd` can be retired with LUI-18 (frozen-spec readers
  not fully traced).
- Line-level test citations marked UNVERIFIED in-text (referenced via DECISIONS/grep, not opened).

REPORT COMPLETE
