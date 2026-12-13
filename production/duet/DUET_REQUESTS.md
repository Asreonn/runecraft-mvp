# Requests for Duet

Deliver these assets in a `duet-*` push. Sizes are 1× display pixels. Include matching 2× variants and publish the manifest entries with their dimensions and digests.

1. **Resolved in round 3 — `icon.ui.key`.** Both 48×48 and 96×96 PNGs are tracked. The manifest test verifies their sizes and digests.
2. **Superseded in round 3 — `hudv3.beads`.** Duet round 12 delivered `hudv3.portrait_grade` g2–g5 at 80×80 with no g1 plate. No bead-ring delivery is needed for the tower card. Item 5 covers the separate shop and relic strips.
3. **Price/cost glyphs at 15, 16, 18 and 40 px** — the mana and mana-stone resource icons are legacy 112×112 PNGs
   drawn shrunk in every price well. Publish factory glyphs (one id per currency, size variants like the slot
   exporter convention — `state` / `state_<size>`) at exactly:
   - 18×18: `ui/card_v8.gd` price well (`currency_icon.size = Vector2(18, 18)`, texture `rune/resource__icon__mana[-stone]` 112×112);
     `ui/rune_ui.gd:392` cost-pill icon (`make_cost_pill`, also the HUD drag-hint pill in `ui/hud.gd:628` and the resource counters in `ui/hud_status.gd:75–76`);
     `ui/structure_decision.gd` `_semantic_icon_control` default 18.
   - 15×15: `ui/structure_decision.gd` `_price_pill` and `_cta_cost_pill` (Cave, Tribe and Keeper).
   - 16×16: `ui/structure_decision.gd` event-card cost lines and `_bag_counter` (Cave).
   - 40×40: `ui/card_v8.gd` `_exchange` tile (`ExchangeIcon` 40×40 from the same 112×112 legacy texture).
4. **Rune renders at 48×48** — publish `render.rune48` with one state per rune family × grade
   (`fire_g1` … every family in `data/`), rendered from the approved voxel runes at exactly 48×48.
   Evidence: `ui/card_v8.gd:340` draws `rune_<family>_g<grade>` (legacy 256×256) at 48×48 `KEEP_ASPECT_CENTERED`
   on every shop/ritual rune tile (`03_castle_switcher.png`, `04_shop.png`, and `17_v8_merchant.png` record 256→48).
5. **Grade-bead strips at 44×21, 57×27, 79×38, 72×34 and 89×43** — the legacy `rune/card__grade-beads__g1..g5` plates are
   176×84 and are resampled in shop, decision and reward cards. Publish one factory strip id with size variants
   (g1–g5 at each size):
   - 44×21: `ui/card_v8.gd:259` (`_add_grade_beads`, merchant/ritual rune tiles).
   - 79×38: `ui/structure_decision.gd:1453-1456` (`_relic_card`, socket 92 → beads 79.12×37.76).
   - 57×27: `ui/structure_decision.gd` (`_relic_replace_card`, socket 66 → beads 56.76×27.1).
   - 72×34 and 89×43: `ui/relic_reward.gd:431–442` uses 84 and 104 px sockets with bitmap controls of
     72.24×34.48 and 89.44×42.69. Use these integer display variants if the bitmap stays in the approved layout.
   - Round 3 evidence for decision cards is in `35_decision_artifact_three.png`, `36_decision_artifact_single.png`,
     `37_decision_replace.png` and `38_decision_keeper.png`.
6. **Structure stage renders at 210×210** — publish `render.structure210` (one state per structure kind:
   altar, caravan, cave, runestone, tribe, seraph and the five stalls) rendered at exactly 210×210.
   Evidence: `ui/structure_decision.gd:240-242,573` draws legacy `structure_<kind>.png` (256×256) at 210×210
   inside the native 300×172 `hudv3.stage` diorama; sizing the control to 256 would push the render into the
   banner below and the top HUD above, so the 210 variant is the asset that fits (`26_decision_cave.png` through `33_decision_long_receipt.png`). The delivered `render.structure72` states serve a separate size. The loop generates portraits from new Duet models only through the hand-off.
7. **Run-end / account resource glyphs at 18, 20, 22, 24, 36, 52 and 72 px** — legacy resource icons (112×112, KRP 160×160
   and 80×80) are drawn shrunk on the run-end screen; the faith sigil is drawn at 52 and 18 from its 48 px
   tight crop. Publish factory variants at exactly:
   - 18×18 and 24×24: HUD run ledger and account top bar KRP (`ui/hud_run_meta.gd:70`, `ui/meta_menu.gd:239`).
   - 22×22: wave pill + balance KRP (`ui/run_end.gd:102,165`, textures 112×112 / 80×80).
   - 20×20: breakdown rows (`ui/run_end.gd:312`, enemy/relic 112×112) and account rows
     (`ui/meta_menu.gd:857` 80 px KRP, enemy and wave in the account stats).
   - 36×36: defeated-camp badge glyph (`ui/run_end.gd:202`, enemy 112×112).
   - 72×72: KRP medallion (`ui/run_end.gd:133`, `resource__icon__krp-64` is 160×160).
   - 52×52 and 18×18: faith sigil (`ui/meta_menu.gd:1051-1056` medallion, `:1217-1222` slot row;
     `icon.ui.faith` tight crop is resampled to 52 and 18). The 18 px variant also serves `ui/meta_keeper.gd:44`.
   - See `40_run_end.png`, `41_meta_menu_account.png` and their round 3 scale entries.
8. **Drag-hint chip box** — the HUD drag hint still uses the legacy Penpot `chip_rune`/`chip_bad` TexBox
   (`ui/hud.gd:614`, flagged LEGACY_BOX in the scale audit) because the chip auto-sizes to its text, so no
   fixed-size factory plate fits. Publish a nine-slice (tiled centre/edges, like `hudv3.toast` but without the
   fixed 160×52 size) chip box in ok/bad states that the auto-sized chip can wear at any width.
   Round 3 records 200×27 and 205×27 in `10_drag_locked.png` and `11_portrait_g1.png`.

9. **`icon.ui.hammer`, `icon.ui.scales`, `icon.ui.skull`, `icon.ui.castle`** — publish 22×22 display variants
   for hammer, scales and skull, and an 18×18 display variant for the castle HP glyph. The existing tight
   crops are 34×34, 42×42, 38×38 and 38×38 respectively. The tab glyphs would reach the caption at native
   sizes in `ui/hud.gd` and the boss skull would reach the number in `ui/hud_status.gd`. The castle glyph
   in `ui/castle_bar.gd` must retain space for HP text. Evidence in `01_v8_craft.png` and
   `scale_audit.txt` for captures 01–35. Preserve the carved-shade style.
10. **Runestone resource renders at 84×84** — `ui/structure_decision.gd` uses the 112×112 mana and
    mana-stone renders in 84 px controls in `29_decision_runestone.png`. Publish both resources at 84×84
    for the current native card geometry. The price glyph sizes in request 3 are separate.
11. **Account KRP medallion at 64×64** — the account dashboard downsamples the legacy 160×160
    `resource__icon__krp-64` in `ui/meta_menu.gd`. Evidence in `41_meta_menu_account.png` and its scale
    audit. Publish a native 64×64 variant for this medallion in addition to the 72×72 run-end variant.

12. **`icon.ui.play`, `icon.ui.gear`** — publish native 18×18 carved-shade variants for the sidebar. The
    48×48 sources are cropped to 40×40 by `ui/skin.gd` and stretched to 22×18 in the wells
    (`ui/meta_menu.gd:382–397`, `ui/hud_widgets.gd:20`). Evidence is the `Nav_continue`, `Nav_tutorial`
    and `Nav_settings` entries for `41_meta_menu_account.png`. The code should center the 18 px square.
13. **`rune/meta__emblem`** — publish a 132×132 factory equivalent for the sidebar emblem. The
    legacy 352×352 input is downsampled by `ui/meta_menu.gd:300` in `41_meta_menu_account.png`.
14. **`rune/data__number-box__{accent,neutral,muted}`** — publish a tiled nine-slice factory equivalent
    in the three tones. The legacy 328×208 plates use a Penpot TexBox with only horizontal rim tiling
    in `ui/rune_ui.gd:258`. The part should fit 124×136 and 124×184 Cave depth boxes
    (`26_decision_cave.png`, `ui/structure_decision.gd`) and wallet boxes at 148×96 after layout
    (`41_meta_menu_account.png`, `ui/meta_menu.gd`).

15. **`icon.ui.tw_support_*`** — deliver the same 48×48 carved-shade source format as the 14 published
    attacker `icon.ui.tw_*` glyphs for `core`, `horizon`, `director`, `pulse`, `resonator`, `annulus`,
    `twins`, `accumulator`, `crossing`, `tracker`, `weaver`, `sacrifice`, `threshold` **and `constellation`
    (14 glyphs, one per supporter body)**.
    These supporter glyphs are missing from the manifest and the legacy PNGs. Round 3's
    `tests.log` warns for the `icon_tw_support_*` names, and `42_meta_menu_grace.png` shows empty
    nodes. `ui/meta_trees_view.gd:971` calls `UISkin.tex`, whose `icon_tw_` redirect already accepts
    matching published IDs. Claude owns the display size and zoom treatment.
    Round 4 correction: `constellation` was omitted from the earlier list. `data/supporter_bodies_v1.json`
    defines 14 supporter bodies (`support_core` … `support_constellation`, lines 7–104), and
    `data/meta/grace_v3.json:2093` maps its Grace node with `"icon": "body:support_constellation"`;
    `scripts/meta/tree_text.gd:145-146` turns that into `icon_tw_support_constellation`, which
    `ui/skin.gd:71` redirects to the missing `icon.ui.tw_support_constellation`. Deliver it with the other 13.

16. **Caravan chest card renders, `chest_{supply,merchant,sealed}`.** `28_decision_caravan.png`
    uses legacy chest art in `ui/structure_decision.gd` (`ChestDiorama`). Round 4 headless
    `DIORAMA_DRAW` reports 113.49×114, 114.52×114 and 113.48×114 px sampled rectangles
    at about 0.51–0.52×. The visible content bounds are approximately 107–108×108 px.
    Deliver native-size factory states for all three chests with the same visible framing,
    on canvases that fit the 114 px height available to the art. Confirm both loop viewports
    before finalizing widths. The delivered `render.chest128` serves the ritual and has a
    separate seat.

17. **Structure choice card renders, `structure_{cave,altar,caravan,tribe,seraph}`.**
    `30_decision_tribe.png`, `31_decision_seraph.png` and `34_decision_reveal.png` use
    manually resampled legacy textures in `ui/structure_decision.gd`. Round 4 headless
    `DIORAMA_DRAW` measures about 162×135, 163×147, 162×125, 163×102 and 153×177 px of
    visible art respectively. Deliver native-size choice-card states with transparent
    padding matched to the final seats after Claude chooses the reveal badge and Seraph
    framing. Confirm both loop viewports before publishing. Request 6 covers the separate
    210×210 stage layer.

**Closed by Claude decision 15.** Keep `render.enemy44/<kind>` at native 44×44 in the
64 px well in `ui/camp_inspector.gd`. Evidence is in `22_inspect_enemy_crowd.png` and
`24_inspect_enemy_damaged.png`.

The delivered 64 px shop rune well, 48 px cave reward well and `render.enemy44` are wired.

18. **Orphan one-x glyphs `icon.ability.backflow`, `icon.ability.push`, `icon.ability.wave`.**
    Each has only a 1x 48x48 PNG (`assets/ui/f2d/icon.ability.<name>/default.png`,
    `asset_index.txt:1431,1536,1559`), no `@2x` sibling and no manifest entry (the other
    347 ids all carry 1x+2x). Runtime never requests them: `ui/skin.gd:68-69` redirects
    `icon_ab_backflow→ability.decompression`, `icon_ab_push→ability.hydrostatic_head`,
    `icon_ab_wave→ability.pressure_wave`, and none of the three names exists as an ability
    id in `data/rune_mechanics_v1.json`. Either publish them completely (48x48 + 96x96 +
    manifest entry) if retention is intended, or remove the three PNGs from the factory
    output so the published tree matches the manifest.

19. **96px portrait twins have no runtime caller.** `portrait.body` and `portrait.body_mask`
    (28 bodies x grades 1–5, 96x96) are generated by
    `tools/asset_factory_2d/exporters/runtime.py:233-236` alongside the used sizes, but no
    GDScript request exists for them (grep: no `"portrait.body"` / `"portrait.body_mask"`
    literal in `ui/`, `scripts/`, `tests/`). The tower card and intro use only the 72px pair
    (`ui/hud_tower_card.gd:256,258`, `ui/intro_card.gd:116`). Confirm the intended consumer or
    retention policy. The existing handoff calls for both 96 px IDs, so any retirement
    requires a handoff update.

20. **Legacy Account plaque and wordmark, verified at 1920×1080 TR under decision 20.**
    The pre-patch `41_meta_menu_account.png` logs `hud8_resources` at 540×46 and the
    menu/Account lintels at 340×44 and 384×44. `ui/meta_menu.gd` now uses the published
    tiled `hudv3.band` and its shared Eczar title treatment, seen in the round 8 capture.
    The separate wallet boxes still require request 14.

## Round 6 evidence update

Muse's round 6 list repeats requests 3–19 and 20. The 347-ID manifest has no new delivery.

- Requests 3–5 and 9 still apply to `01_v8_craft.png`, `03_castle_switcher.png`,
  `04_shop.png` and `17_v8_merchant.png`. The asset sizes above still fit the intended seats.
- Requests 6, 10, 16 and 17 remain open. `26_decision_cave.png` through
  `33_decision_long_receipt.png` all use 256→210 px stage sampling. The native 210 px
  variant should preserve the transparent crop and visible framing inside the 300×172
  stage. `28_decision_caravan.png` records three chest draws of about 113–115×114 px.
  `30_decision_tribe.png`, `31_decision_seraph.png` and `34_decision_reveal.png`
  still log resampled choice art. Use the post-review footer capture to confirm choice-card delivery dimensions.
- Requests 7–8 and 11–14 still cover the resized glyphs, medallions, stretched navigation
  icons and legacy wells in `10_drag_locked.png`, `26_decision_cave.png`,
  `40_run_end.png` and `41_meta_menu_account.png`.
- `42_meta_menu_grace.png` still shows blank supporter stones (request 15). Requests 18–19
  retain their inventory dispositions and the 96 px portrait pair remains in the handoff.

## Round 8 evidence update

Merged Muse's round 8 request list by ID. Requests 3–19 remain open and their delivery specs above still apply. The audit found 347 manifest IDs, zero missing published files and zero 1× size mismatches. No new Duet delivery landed.

- **3–5 and 9.** `01_v8_craft.png`, `03_castle_switcher.png`, `04_shop.png` and `17_v8_merchant.png` still show scaled tab, price and resource glyphs. The three shop views record 256→48 px rune renders and 176×84→44×20 px strips. `35_decision_artifact_three.png` through `38_decision_keeper.png` confirm the smaller decision strips. Publish the native variants above.
- **6, 10, 16 and 17.** `26_decision_cave.png` through `33_decision_long_receipt.png` still use 256→210 px stage portraits. `29_decision_runestone.png` records 112→84 px resources. `28_decision_caravan.png` measures the chest draws at 113.49×114, 114.52×114 and 113.48×114 px. `30_decision_tribe.png`, `31_decision_seraph.png` and `34_decision_reveal.png` still sample legacy choice art. Match the stage and agreed card seats when delivering those states.
- **7–8 and 11–14.** `10_drag_locked.png` records the legacy drag chip. `26_decision_cave.png` and `41_meta_menu_account.png` retain the old number boxes. `40_run_end.png` and `41_meta_menu_account.png` still use scaled glyphs and medallions. The pre-review Account frame draws the 40×40 tight crops at 22×18. The sidebar code now centres an 18×18 draw. Deliver the native 18×18 glyphs to remove the remaining downsample, and the tiled boxes listed above.
- **15.** The missing `icon.ui.tw_support_*` entries remain absent, including Constellation. `42_meta_menu_grace.png` and the missing-texture warnings in the tests remain the evidence. Deliver the 14 carved-shade glyphs, one per supporter body.
- **18–19.** The three orphan 48 px PNGs still have only `default.png` and no manifest entry. Each 96 px portrait ID still has 140 states without a runtime caller, and both remain in the handoff. Confirm retention or provide the requested publish/cleanup decision.
- **20. Verified at 1920×1080 TR.** `41_meta_menu_account.png` shows the shared band and in-frame Account and wordmark title treatment. Wallet boxes are covered by request 14. The enemy portrait stays closed under decision 15.

## Round 9 evidence and new requests

Merged Muse's list by ID. Requests 3–19 retain the delivery specifications above. The supplied audit
had 347 IDs. The later Duet merge has 346 IDs after retiring `hudv3.portrait_grade`. All 1,368
published states have both files at their declared dimensions. The delivered `hudv3.tower_slot`
`default_92` and `g1_92`–`g5_92` states now serve the portrait frame at 92×92. This supersedes
the 80 px trim mentioned in request 2.

- **3–5 and 9.** `01_v8_craft.png`, `03_castle_switcher.png`, `04_shop.png` and
  `17_v8_merchant.png` still show reduced HUD and shop glyphs. The three shop views record
  256→48 px rune renders and 176×84→44×20 px strips. The decision strips appear in
  `35_decision_artifact_three.png`, `37_decision_replace.png` and `38_decision_keeper.png`.
- **6, 10, 16 and 17.** `26_decision_cave.png` through `33_decision_long_receipt.png` still
  sample 256→210 px stage renders. `28_decision_caravan.png` has 114 px-high chest art,
  `29_decision_runestone.png` has 112→84 px resources, and `30_decision_tribe.png`,
  `31_decision_seraph.png` and `34_decision_reveal.png` have scaled choice art.
- **7–8 and 11–14.** `10_drag_locked.png` has the old chip, `26_decision_cave.png` and
  `41_meta_menu_account.png` show legacy boxes, and the Run End and Account frames have reduced
  glyphs and medallions. The three Account sidebar glyphs now use square seats. The audit records
  40→18 px on all three.
- **15.** `42_meta_menu_grace.png` and the locked headless warnings still show missing supporter
  glyphs. The delivery still includes all 14 IDs, including Constellation.
- **18–19.** The three orphan 1× files and both unused 96 px portrait IDs retain their dispositions.
- **20. Closed at 1920×1080 TR.** `41_meta_menu_account.png` shows the shared band, title and
  wordmark. The wallet boxes are tracked in request 14.

21. **`icon.ability.*` for compact Craft pips.** Round 15 `ui/craft_table.gd` samples tight crops
    of the 48 px factory glyphs into 10–17 px root and 8–9 px nested draws. The Duet mock is
    `docs/reports/duet_ui_polish_2026-12-11/craft15_graft_pips.png`. Publish native 1× and 2×
    carved-shade states for the final square seats after Claude confirms the root and nested
    sizes. Preserve the ability IDs and tinting contract.
22. **Corner socket rune and plus glyph.** `ui/hud_tower_card.gd` `CornerSocket._draw` samples
    the 256 px rune renders at 34×34 and `icon.ui.plus/default` at 36×36 inside the 40 px
    badge. The baseline shows filled and empty sockets in `11_portrait_g1.png` and
    `19_inspect_1_tower.png`. Deliver native 34×34 rune family/grade renders and a native
    36×36 plus state with their 2× twins. The 48 px shop rune portraits remain request 4.

## Round 10 evidence update

The audited push still has 346 manifest IDs, with every listed file present and no 1× dimension mismatch.
Muse rechecked requests 3–17 and found no deliveries. The 43 captures still show 406 scaled texture draws and five legacy boxes. All 42 unequal-axis scale records are the 176×84 grade beads drawn at 44×20 in `03_castle_switcher.png`, `04_shop.png` and `17_v8_merchant.png` (request 5).

- **18.** `asset_index.txt:1437,1542,1565` still shows the three orphan 48×48 states. Their manifest entries and 2× variants are still absent. Publish complete pairs or remove the orphan output.
- **19.** The 96×96 `portrait.body` and `portrait.body_mask` IDs remain in the handoff. The game requests the 72×72 pair. Confirm a consumer or retention policy for the 96×96 sizes.
- **21.** Root pip seats now use one size per ring based on the tightest branch. The 48×48 source is still sampled at 10–17 px on root pips and 8–9 px on nested ones. Publish the 1×/2× carved-shade states for Claude's confirmed seats.
- **22.** The corner-socket seats remain 34×34 for the rune and 36×36 for the plus. The manifest has neither `render.rune*` states nor a 36×36 plus. Deliver the matching native sizes and 2× twins.

23. **Native Grace and Specialization stone glyphs.** `42_meta_menu_grace.png` and `43_meta_menu_spec.png` show glyphs drawn inside zoomable stones. `ui/meta_trees_view.gd` samples the legacy and factory textures into zoom-dependent seats below zoom 1 and caps the draw above it. Deliver native 1× and 2× states for the glyphs and centre emblem once Claude confirms the fixed seats. The missing supporter source set stays under request 15.
24. **Native Craft arena backing for `craft_circle`.** `01_v8_craft.png`, `06_tempo_rail.png` and `10_drag_locked.png` show the arena backing at different footprints. `ui/craft_table.gd` `_draw` resamples the 600×600 `craft_circle.png` to the current radius, with up to 1.06× horizontal stretch from the compact layout. If Claude retains the backing, deliver manifest-backed 1× and 2× states at the approved draw dimensions, including any deliberately wider footprint. Keep the existing glyph and arc assets separate.

## Round 11 evidence update

Merged Muse's round 11 items by ID. The manifest still has 346 IDs and 1,368
states. No new Duet delivery landed. Request 20 remains closed. The delivery
specifications for requests 3–19 above still apply.

- **3–5, 9.** `05_castle_switcher.png`, `06_shop.png` and `22_v8_merchant.png`
  account for all 42 unequal-axis grade strips (176×84 → 44×20). Their rune
  renders still draw at 48 px from 256 px. `08_tempo_rail.png` and the shop
  frames retain the downsampled 18/22 px HUD glyphs and price glyphs. Publish
  the native states listed above.
- **6, 10, 16–17.** `31_decision_cave.png`–`37_decision_receipt.png` still
  sample 256 px stage art at 210 px. `33_decision_caravan.png` has three
  114 px-high chest renders, `34_decision_runestone.png` samples 112 px
  resources at 84 px, and `35_decision_tribe.png`, `36_decision_seraph.png`
  and `40_decision_reveal.png` still sample the legacy choice-card renders.
  Deliver native stage and card states with the same visible framing.
- **7–8, 11–15.** `15_drag_locked.png` has the legacy drag chip,
  `31_decision_cave.png` and `47_meta_menu_account.png` have legacy boxes,
  and `46_run_end.png` and `47_meta_menu_account.png` retain scaled glyphs,
  medallions, and sidebar art. `48_meta_menu_grace.png` and 13 missing-texture
  warnings in the round log corroborate the supporter gap. Deliver all 14
  supporter names in request 15, including Constellation, and the native
  variants and tiled boxes at the seats listed above.
- **18–19.** The 48 px `icon.ability.backflow`, `icon.ability.push` and
  `icon.ability.wave` still have only a 1× file each and are shadowed by the
  redirects. Complete the manifest/2× pairs or retire the orphan outputs.
  Both 96 px portrait IDs still have 140 states each without a runtime
  caller. Confirm retention or update the portrait handoff.
- **21.** The root pip seat still varies from 16–26 px per recipe. Nested
  seats are 14/12 px and glyphs currently draw at rounded 0.64× seat size.
  `01_craft_pip_nested.png` and `02_v8_craft.png` show the tight clearances,
  while the current `icon.ability.*` source states remain 48 px. Publish
  the native carved-shade **glyph** sizes once Claude confirms the fixed
  root and nested seats.
- **22.** `16_portrait_g1.png`, `17_portrait_g5.png` and
  `24_inspect_1_tower.png` show the filled/empty corner socket. Deliver
  grade/family rune renders at 34×34 and a plus at 36×36. The existing
  `icon.ui.plus` is 48×48.
- **23.** `48_meta_menu_grace.png` and `49_meta_menu_spec.png` show
  zoom-dependent glyph seats. Deliver native 1×/2× glyph states once Claude
  confirms the fixed per-tier sizes. Request 15 covers the supporter source set.
- **24.** The widened footprint now omits the bitmap and retains the arcs.
  `08_tempo_rail.png`, `11_craft_pip_open.png` and `15_drag_locked.png`
  still show the pre-review resampled 600 px `craft_circle`. If the round
  backing is retained, deliver a manifest-backed state at each approved
  round draw diameter. The widened footprint needs no backing delivery.

## Round 12 evidence and delivery sizes

No new delivery. The audited manifest has 346 IDs with no missing files or 1× size mismatches. Requests 3–19 remain open and 20 stays closed.

- **3–5, 9.** `05_castle_switcher.png`, `06_shop.png` and `22_v8_merchant.png` account for all 42 unequal-axis texture draws (176×84 → 44×20 grade strips). These screens also draw 256 px rune art at 48 px and downsample the price and HUD glyphs. `08_tempo_rail.png` retains the common HUD glyphs; `31_decision_cave.png`, `35_decision_tribe.png` and `44_decision_keeper.png` show the smaller cost wells. Deliver the native states above.
- **6, 10, 16–17.** `31_decision_cave.png`–`37_decision_receipt.png` still sample 256 px stage renders at 210 px. In `33_decision_caravan.png` the three chest draws are 113.49, 114.52 and 113.48 px wide at 114 px high. `34_decision_runestone.png` uses 112→84 px resources. `35_decision_tribe.png`, `36_decision_seraph.png` and `40_decision_reveal.png` use scaled legacy choice renders. Deliver native art for each approved seat and retain the visible framing. Seraph's top stage shows its triggering Caravan POI by design. Its separate trial card is the Seraph Standard.
- **7–8, 11–15.** `15_drag_locked.png` uses the legacy chip. `31_decision_cave.png` and `47_meta_menu_account.png` account for the five legacy boxes. `46_run_end.png` and `47_meta_menu_account.png` retain the smaller resource glyphs and medallions. The Account nav draws 40→18 px square. `48_meta_menu_grace.png` still shows blank stones and the tests name 13 missing supporter textures. Deliver the full 14-glyph set, including Constellation, and the other native variants above.
- **18–19.** The orphan 48 px files for `icon.ability.backflow`, `push` and `wave` still have no 2× or manifest entry and are shadowed by redirects. Deliver complete pairs or retire the orphans. Both 96 px portrait IDs remain in the handoff with no runtime caller. Confirm the intended consumer or retention policy.
- **21.** Publish native carved-shade `icon.ability.*` at 10×10, 9×9 and 8×8 with 20×20, 18×18 and 16×16 twins, respectively. These are the actual glyph draws inside the approved 16/14/12 px Craft seats. Include every ability ID with the existing tinting behavior. `ui/craft_table.gd` currently draws the 48 px exports into these seats. Compare `01_craft_pip_nested.png`, `11_craft_pip_open.png`, `13_craft_pip_filled.png`, `14_craft_pip_locked.png` and `15_drag_locked.png`.
- **22.** The 40 px corner socket takes a 34×34 rune and 36×36 plus in `ui/hud_tower_card.gd`. `16_portrait_g1.png`, `17_portrait_g5.png` and `24_inspect_1_tower.png` show the filled/empty states. Deliver native family/grade `render.rune34` states (or equivalent) and a 36×36 `icon.ui.plus` state with their 2× twins. Source art is currently 256 px and 48 px respectively. The separate 92 px frame and 72 px portrait are already native.
- **23.** Deliver native 10×10 small, 16×16 notable, 22×22 keystone, 12×12 Grace glyphs and the shared 26×26 centre emblem, each with its 2× twin. These are the constant seats in `ui/meta_trees_view.gd` and fit the 0.62 half-open stones. Include each ability, body, rune-tag or branch glyph actually drawn. The shared centre is drawn once (`s:S00`). `48_meta_menu_grace.png` and `49_meta_menu_spec.png` show the previous sampling. Supporter originals remain request 15.
- **24. Closed by decision 36.** Compact Craft omits the bitmap in round and widened layouts. No replacement backing is needed. `08_tempo_rail.png`, `11_craft_pip_open.png` and `15_drag_locked.png` are pre-patch examples.

25. **Compact Craft socket frames and seated rune renders.** `01_craft_pip_nested.png`, `02_v8_craft.png`, `11_craft_pip_open.png` and `13_craft_pip_filled.png` show the legacy `rune/slot__armory__empty` 184×192 texture sampled into smaller canvases by `ui/arena_slot_v8.gd` and `ui/rune_icon.gd`. Provide manifest-backed frame states for the existing logical faces (70 px host, 44/46 px open and 42 px locked) with the correct lip and padding. Craft also samples 256 px `rune_<family>_g<grade>` renders into the host and donor wells. Deliver separate 1×/2× rune states for these seats (approximately 44 px host and 27/28 px root donors). Measure the visible satellite faces and art seats in both loop viewports before publishing their variants. Request 21 covers the separate mechanic glyphs.

## Round 13 evidence update

Merged Muse's round 13 delta by request ID. No delivery landed. The manifest still has 346 IDs with zero missing files or 1× size mismatches. Requests 3–19, 21–23 and 25 remain open. Requests 20 and 24 stay closed.

- **3–5, 9.** `05_castle_switcher.png`, `06_shop.png` and `22_v8_merchant.png` contain 42 unequal-axis 176×84 → 44×20 grade strips. These captures also show 256→48 px rune renders and reduced resource, price and HUD glyphs. Deliver the native variants listed above.
- **6, 10, 16–17.** `31_decision_cave.png`–`37_decision_receipt.png` still use 256→210 px stage renders. `33_decision_caravan.png` shows 114 px-high resampled chests, `34_decision_runestone.png` shows 112→84 px resources, and `35_decision_tribe.png`, `36_decision_seraph.png` and `40_decision_reveal.png` show resampled choice dioramas. Deliver the native seat sizes with the same visible framing.
- **7–8, 11–15.** `15_drag_locked.png` has a 200×27 legacy chip. `31_decision_cave.png` and `47_meta_menu_account.png` show legacy number boxes. `46_run_end.png` and `47_meta_menu_account.png` resample their glyphs, medallions and sidebar art. `48_meta_menu_grace.png` shows empty supporter stones. Deliver the tiled boxes and native states above, including all 14 `icon.ui.tw_support_*` sources.
- **18–19.** `icon.ability.backflow`, `icon.ability.push` and `icon.ability.wave` remain 48 px 1×-only orphans (`asset_index.txt:1437,1542,1565`), shadowed by the redirects. Publish complete pairs or remove the orphan outputs. The 96×96 `portrait.body` and `portrait.body_mask` IDs still have 140 states each with no runtime caller. Confirm a consumer or retention policy, or update the handoff if retiring them.
- **21.** `01_craft_pip_nested.png`, `11_craft_pip_open.png`, `13_craft_pip_filled.png` and `14_craft_pip_locked.png` exercise the 16/14/12 px seats. `ui/craft_table.gd` still samples the 48 px source glyphs. Deliver native 10×10, 9×9 and 8×8 carved-shade states with 20×20, 18×18 and 16×16 twins.
- **22.** `16_portrait_g1.png`, `17_portrait_g5.png` and `24_inspect_1_tower.png` exercise the 40 px corner socket. Deliver the native 34×34 rune and 36×36 plus states with 2× twins. The 92 px frame and 72 px body portrait already draw natively.
- **23.** `48_meta_menu_grace.png` and `49_meta_menu_spec.png` show legacy sampling inside the stones. The fixed native seats remain 10/16/22/12 px and 26 px for the shared centre emblem. Deliver these and their 2× twins. Decision 37 keeps the seats and introduces a 0.55 zoom floor.
- **25.** `01_craft_pip_nested.png`, `02_v8_craft.png` and `13_craft_pip_filled.png` use 184×192 legacy frames and 256 px rune sources in compact sockets. Deliver the 70 px host, 44/46 px open and 42 px locked frame states and the native seated rune variants above, with their 2× twins.
