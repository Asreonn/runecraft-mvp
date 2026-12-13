# Duet UI polish — 11 December 2026

Branch `duet-ui-polish-2026-12-11`, off `design-decisions-2026-12-11` at `015bd4e`. Scope: the live factory kit only
(`docs/prompts/DUET_UI_POLISH_PROMPT.md`). Every texture change is a spec change, rebuilt and published by the
2D Factory (resvg 0.44.0); no art was drawn outside the factory and nothing under `assets/ui/` outside `f2d/` changed.

## Not captured in the game

Godot 4.7 is not installed in the environment this pass ran in, and downloading it was refused by that environment's
network. So this pass has **no in-game 1920×1080 captures** and did not run the Godot checks. The captures below are
the published textures at 2× zoom, before and after. To take the in-game captures on a machine with Godot:

```bash
gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 --script res://tests/ui/run_ui.gd -- --lang tr --shots tests/artifacts/duet_ui_polish_1080
```

Screens to look at: merchant bazaar and pack ritual (tile hover / selected), any modal with Craft / Cancel / Sell
(pressed buttons), top-right tab keys (`hudv3.key`).

## Components changed

| Component | What changed | Why (source) | Capture |
|---|---|---|---|
| `hudv3.tile` `selected` | The rim is now a rune-cyan 2 px border light with a soft cyan glow; it was a gold (`gold_200`) frame. | UI rule "selection is a border light, no yellow frame"; UI_COMPONENT_PROMPTS 3.1 "selected (rune-cyan rim light, no yellow frame)". | `duet_ui_polish_2026-12-11/tile_before_after.png` |
| `hudv3.tile` `hover` | Hover keeps its lighter fill (tint) and gets a brighter stone hairline (`stone_300`, 1.4 px) instead of the cyan rim, so hover and selected stay distinct now that selected is cyan. | UI_COMPONENT_PROMPTS states: "Hover is a tint/light, never a scale change". | same |
| `hudv3.button` `*_pressed` | Pressed sinks 1 px (was 2) and its shade goes from 14 % to 18 %, for primary, secondary and danger. | UI_COMPONENT_PROMPTS 2.1–2.3 "pressed (1 px inset, darker)". | `duet_ui_polish_2026-12-11/button_before_after.png` |
| `hudv3.key` (tab keys) | The four published PNG pairs are now in Git. `.gitignore` had `*.key` (for credential files), which also matched the folder `assets/ui/f2d/hudv3.key/`, so a fresh clone had the manifest entry but no files: the tab keys had no art and the f2d manifest check could not pass. A negation line keeps the credential rule and lets this folder in. The PNGs are the factory build of the unchanged spec. | Manifest check "every listed file exists". | — (art unchanged) |

Unchanged states of `hudv3.tile` (default, sold) and `hudv3.button` (default, hover, disabled) were rebuilt
pixel-identical and keep their original bytes and digests.

## Checks

| Check | Result |
|---|---|
| `bash tests/run.sh -- --only f2d` | **Not run** (no Godot). Its manifest part was repeated in Python: all 2,228 listed files exist with the listed size and SHA-256 (0 problems). Before this branch the same check found the 8 `hudv3.key` files missing. |
| `python3 tools/verify_layout.py` | 8 errors, the same 8 as on `015bd4e` before any change: missing `.gdignore` in `work/`, `_build/`, `tests/artifacts/` (Git-ignored folders absent from a fresh clone) and the `standartTower` source/manifest entries. None comes from this branch. |
| `bash tools/import_check.sh` | **Not run** (no Godot). `assets/` has `.gdignore`; f2d PNGs load at runtime and have no `.import` files, so the PNG changes add no import step. |
| Factory Python tests (`tools/asset_factory_2d/tests`) | 92 run, 8 errors, all `FileNotFoundError` on review files under `docs/asset_factory/review/00_directions/` that the 11 Dec docs reorganisation removed (seven batch-E preview screens, the ability sigil list). Not caused by this branch. |

## Open visual questions (not decided here)

**Q1 — Grade beads on the tower card portrait are cut by their canvas.** `hudv3.beads` is 76×76 and sits exactly
over the 76 px `hudv3.portrait`, but the bead decoration orbits at radius 39 (half size + `bead_offset` 1) with a
6.6 px diamond plus glow, so the top and side beads and every glow are cut off at the canvas edge (g1 shows only a
sliver). Capture: `duet_ui_polish_2026-12-11/q1_beads_clipped.png`.
- Option A: keep the 76 canvas and pull the orbit inward (radius ≈ 30) so every bead is whole; the beads then sit
  inside the well and touch the edge of the 72 px body render.
- Option B: publish the beads on a larger canvas (e.g. 92×92) at the same radius so the beads sit whole on the
  portrait rim; `ui/hud_tower_card.gd` then places it 8 px further up-left (one `_place` rect).

**Q2 — Sold tile has no seal.** UI_COMPONENT_PROMPTS 8.1 asks for "sold (diagonal SOLD seal, dimmed)"; the live
sold state is a darker face, the game writes the sold word in the price well and dims the render. Baked text is not
allowed. Capture: `tile_before_after.png` (sold).
- Option A: keep today's sold state (dark face + sold word in the price well).
- Option B: add a text-free diagonal seal band across the face in the factory sold state.

**Q3 — Speckle on light stone reads as dust.** The secondary button and `hudv3.lintel` (light stone material) carry
a sparse speckle that, on the smooth light gradient, shows as a few isolated grey pixels. Capture:
`button_before_after.png` (secondary).
- Option A: keep the speckle (same material family as the granite panels).
- Option B: drop or soften the light-stone speckle (`texture.lightstone_density` / opacity in the material).

**Q4 — Main panel corner and outline differ from the prompt.** UI_COMPONENT_PROMPTS 1.1 says the main panel has a
12 px chamfer and a 2 px gold-dark outline; the live granite (`hudv3.band`) uses a 10 px chamfer and the ink outline.
- Option A: keep the live granite as approved in the 30 Nov rounds.
- Option B: move the granite to 12 px / gold-dark per the prompt (affects every panel).

## Not published on purpose

A full factory rebuild differs from the published PNGs in components this pass did not touch: `control.speed`
(25 states, visibly different), `hudv3.beads` g3–g5, `toast`, `tooltip.rich`, `bar.castle`, `banner.wave` (the
last four by a few levels at most). Their specs changed after their last publish, or the renderer drifted. They were
left as published; only the components above were copied into `assets/ui/f2d/` and the manifest.

## Old components skipped

Nothing old was touched. Seen while reading and left alone, as the prompt asks: the Penpot bead strips
`rune/card__grade-beads__g1..g5`, Penpot `assets/ui/*.png` through `ui/skin.gd`, the `body_like(UISkin.box…)`
margin shims, `ui/rune_tree.gd` / `ui/meta_trees_view.gd`, and the classic merchant half (`mint_offer.gd`,
`pack_view.gd`).

## Round 2 (asrin, 11 Dec 16:15): critique, modular kit, inventory and craft screens

asrin asked for a UI/UX critique, more variants and components, better panels, a modular system, and in-game
looking pictures of the inventory and crafting parts. Godot still can't run here, so the screens below are
**mockups**: the map is the factory's in-game backdrop (`screens/preview/backdrops/bg_clean.png`), every UI piece is
a factory render or a published asset at 1:1, and the text is set in Eczar / Nunito. Each picture says so in its
bottom-left label.

### Critique of the live kit

1. **Two visual languages on one panel.** The craft page puts the granite `hudv3.band` around the old silver slot
   skins (`rune/slot__armory__empty`) and the flat hexagram `craft_circle.png`. They predate HUD v3 and read as
   another game. This is the biggest problem on the screen the player uses most.
2. **No panel anatomy.** There is one shell (`hudv3.band`) and nothing to build a panel from: no title plate, no
   section strip, no rule, no page tab. Every screen solves its header and grouping again in GDScript.
3. **Flat value ladder.** Panel, wells and slots all sit in night 700–900. The eye has no layer to rest on, and the
   granite speckle reads as noise more than stone.
4. **Inventory states are not designed.** Hover, selected, drop target, wrong target, new loot, locked and rarity
   are drawn ad hoc (glows, a lock icon on grey). Selected and drop target compete; locked reads as broken.
5. **Tabs are buttons.** Craft / Merchant use the key art; the active page is a gold fill, which breaks the
   "selection is a border light" rule.
6. **Craft altar has no focal point.** The root socket floats on a thin line drawing; nothing says "put the rune
   here" and nothing changes when the combination is ready.

### What was added (factory specs, all new `hudv3.*`, tokens only)

| Component | Size | States (variants) | Use |
|---|---|---|---|
| `hudv3.frame` | nine-slice, margins 28 | default, gold, rune, deep, danger | every panel and modal shell: carved stone rim, inner hairline, inner groove, corner studs |
| `hudv3.header` | nine-slice, h 40 | default, gold, rune, danger | title plate (Eczar ≤ 22 inside), accent line in the variant colour |
| `hudv3.divider` | nine-slice, h 11 | default, gold, rune | section rule with end pips |
| `hudv3.section` | nine-slice, h 24 | default, rune, gold, danger | label strip for "RUNES 15 / 24" with a colour notch |
| `hudv3.tab` | nine-slice 140×40 | default, hover, active | page tabs; active = cyan underline light, no fill change |
| `hudv3.slot` | 48 (root 84) | default, filled, hover, selected, locked, drop_ok, drop_bad, new, r_common … r_legendary; root_default/filled/selected/drop_ok | octagonal inventory and altar socket |
| `hudv3.altar` | 440 | default, charged | craft wheel ground: stone ring with 4 keystones, rune track, 6 graft marks, root seat; charged lights the track |

Colours come from a new factory-only token group `hudv3.kit.*` in `component.tokens.json` that only points at
existing primitives, so `data/ui/ui_tokens_v1.json` is unchanged. Selections are in `exporters/runtime.py`; the
76 new PNGs (1x and 2x) and their manifest entries were published; no existing file or entry changed.

The modular rule: **a panel = frame (material) + header (accent) + sections + dividers**, and the accent colour
carries meaning — rune/cyan for crafting and selection, gold for rewards and the pause menu, danger for
destructive confirms, deep for overlays.

### Pictures

- `duet_ui_polish_2026-12-11/mock_craft_today.png`: today's parts laid out like the craft page (reference).
- `duet_ui_polish_2026-12-11/mock_craft_new.png`: the same page with the new kit, a combination ready.
- `duet_ui_polish_2026-12-11/mock_inventory_new.png`: inventory states in use (selected, new loot, drop target,
  wrong target, locked), with the rich tooltip and a blocked toast.
- `duet_ui_polish_2026-12-11/mock_panels_new.png`: frame and header variants on the pause menu and a sell confirm.
- `duet_ui_polish_2026-12-11/kit2_sheet.png`: every new component and state.

### Not done in round 2, and why

- **Not wired into the game.** `ui/slot.gd`, `ui/craft_table.gd`, `ui/rune_icon.gd` and the HUD pages still draw the
  old skins. Switching them is UI code that has to be checked in the running game; without Godot here it would be
  blind. The swap is small per file (texture ids), and should be done with a capture before and after.
- **Altar size.** The spec says 440; the craft page gives the altar the free height, about 400 at 1080. The
  mockups use 400 (the `d` parameter); the published texture is 440.

### Open questions (round 2)

- **Q5. Tab look:** A) cyan underline light (published), B) granite tab with a gold notch like the section strip.
- **Q6. Locked slot:** A) dark socket with a short bar (published), B) the socket face hidden behind a stone plug.

## Round 3 (asrin, 11 Dec 16:40): original slot shapes, grade frames, the real top bar

asrin's notes: towers are octagons, runes are squares with 45-degree corners (that is the original), there were
grade-specific frames, the top-centre panel in the mockups was bad, and the left panel was missing values such
as Faith. They also asked to install and play the game for screenshots.

**Godot could not be installed here** (the download hosts are blocked in this environment), so this round reads
the game's code and the published parts; the mockups are still marked as mockups.

### What the live game does (read from the code)

| Item | Live shape | Grade / rarity frame |
|---|---|---|
| Rune slot | square with 45-degree chamfers (Penpot face, chamfer 28/152) | G1 plain, G2 light steel bands on the four corner chamfers, G3 dark iron caps, G4 steel caps + steel inner rim, G5 silver caps + rim + keystone + side studs (`rune_icon.draw_grade_trim`); I–V tab on the lower lip; the item's own light grows with the grade |
| Tower slot | octagonal stone plate | same grade trims |
| Artifact socket | pointy-top hexagon reliquary (`relic_socket.gd`) | rarity collar, cursed variant |
| Top left | keeper band 268 × 76 at x 84: Faith level in the hexagon medallion (its border fills toward the next level), mana well (value + rate), mana-stone well (+ this run's HRP) | |
| Top centre | wave crest 700 × 76: speed keys 1×/2×/3×/5×, octagon wave medallion (number, "/ last"), boss pip (waves to boss), up to three enemy cells with counts, Start wave under it | |

The round 2 mockups used the old resource and wave plaques instead of these, which is why Faith was missing and
the top centre looked wrong. The mockups now draw the live keeper band and wave crest 1:1 from the published
parts and the code's geometry.

### What changed

- `hudv3.slot` (one regular octagon for everything) is **removed**: spec, PNGs and manifest entry.
- New specs, each with a size parameter `s` and published at the sizes the game uses (suffix = px):
  - `hudv3.rune_slot`: chamfered square; `default`, `g1`–`g5`, `locked`; 48 / 64 / 84.
  - `hudv3.tower_slot`: octagon plate; `default`, `g1`–`g5`, `locked`; 48 / 64.
  - `hudv3.relic_slot`: pointy-top hexagon; `default`, `r_common`–`r_legendary`, `cursed`, `locked`; 64 / 48.
  - `hudv3.slot_light`: the light overlay per shape: `<shape>_hover`, `_selected` (cyan border light, no yellow
    frame), `_drop_ok`, `_drop_bad`, `_new`; 48 / 64 / 84. One overlay works on every grade frame.
  - `hudv3.grade_tab`: I–V tab (Nunito 11) for 64 px and larger views; 48 px slots show the grade by the frame
    trims, as the spec asks.
- The grade frames follow the game's G1–G5 materials and polish them: dark backing under each cap, a light edge,
  rivets on G3–G5, a gold point on the G5 keystone.
- Nine more `hudv3.kit` colour aliases (stone 50/200, bone 50/100/300, night 300/750, gold 100, red 500).
- 202 new PNGs (1x and 2x) and manifest entries; nothing else in the manifest changed.

### Pictures

- `duet_ui_polish_2026-12-11/kit3_slots.png`: every slot shape, grade and light state.
- `mock_craft_today.png`, `mock_craft_new.png`, `mock_inventory_new.png`, `mock_panels_new.png`: redrawn with the
  live top bar and the new slots.

### Open question (round 3)

- **Q7. Artifact socket shape:** asrin's note says artifacts are octagons too; the game draws them as pointy-top
  hexagons. A) keep the hexagon (published; artifacts read apart from towers at a glance), B) octagon like towers.

## Round 4 (asrin, 11 Dec 16:56): one design language for every panel

asrin asked for clearer G1/G2, rune wells in the rune's colour, better top panels, new headers and buttons, the
new panel shape everywhere, full-width tabs over the right panel, and a named list so nothing stays on the old
look. Godot still cannot run in this container, so the pictures are mockups built from the published PNGs with
the code's own geometry, not captures.

### How it reaches every screen

The game builds almost every panel, key and button from a handful of factory parts (`Kit.box("hudv3.band")`,
`V3.dress`, `V3.title`, `V3.button`, `V3.key`, `hudv3.well`, `hudv3.toast`). Round 4 re-skins those parts **in
place**: same ids, sizes, nine-slice margins and content margins, so every screen below changes with no code
change. Centre slices are flat (no vertical gradients), so a part drawn taller than its source does not band.

| Part | New look | Kept |
| --- | --- | --- |
| `hudv3.band` (every panel body) | round-2 frame: ink edge, stone rim, hairline, inner groove, speckled granite | 160×96, margins 16, content 12 |
| `hudv3.slab` | same frame, deep night, no speckle | 160×96, margins 16 |
| `hudv3.channel` (title rule) | engraved double rule with a teal line and a diamond cap at the title gap; meets as a centre knot when there is no title | 14 px tall; widened to 480 so it repeats less |
| `hudv3.keystone` stud / pip | stone diamond with a cyan core (frame corners) | same boxes and anchors |
| `hudv3.button` (all states) | chamfered plate: ink edge, flat face, top bevel, bottom lip, inner rim, four corner rivets; pressed drops 2 px | 160×44, margins 16/14, content 18/6, text colours |
| `hudv3.key` (tabs, speed, menu, close) | dark carved key in the frame language; gold when active | 48×44, margins 10/8 |
| `hudv3.well`, `hudv3.price` | engraved inset with top shadow and bottom lip | margins 8 |
| `hudv3.tile` | small frame; hover lighter rim; selected is a cyan border light; sold darker | 98×134, margins 14 |
| `hudv3.toast` (event letter, notices) | frame with an accent bar and two accent diamonds per state | margins 16/14, content-left 46 |
| `hudv3.cell`, medallions (level, wave, castle) | stone rim, night well, vertex rivets | sizes and radii (the Faith progress line still fits) |
| `hudv3.rune_slot`, `hudv3.tower_slot` | G1 now dark and plain; G2 bright steel corner bands with backing | sizes 48/64/84 and 48/64 |
| `hudv3.rune_tint` (new) | the rune family's colour washed into the well, one state per family (14), 48/64/84 | drawn over the slot, under the icon |

Two small code changes, not run in Godot:

- `ui/hud.gd`: the Craft / Merchant tabs fill the top-right band: 8 px inset, 194×60 each, the menu key 52×60
  at x 412; icon, caption and hotkey centre on the taller key.
- `ui/merchant_skin.gd`: `panel_box()` (the pack-stage discard question) now uses the shared band body instead
  of the old Penpot `panel8` frame, with the same 24 px padding.

### Named inventory

Moves to the new look through the re-skin (no code change):

- **Top HUD:** keeper band (Faith level hexagon, mana well, mana-stone well), wave crest (speed keys, boss cell,
  enemy cells, wave octagon, Start wave, double wave, gate button), castle medallion, TopKeys band and its tabs.
- **Right panel:** body (`PanelArt`), craft page buttons and wells, merchant page tiles, prices, wells and toasts.
- **Notices:** event letter (castle letter), toasts.
- **Structure decisions** (`structure_decision.gd`): structure, boss reveal, Seraph, artifact offers, starting
  tier ("Başlangıç Kademesi"), Mysterious Cave, Abandoned Caravan; body, title, option tiles, wells, buttons.
- **Panels:** tower card, rune inspector, tower details, damage panel, damage report, faith tree, relic reward,
  run end, settings, pause menu (menu modal), meta menu run card, pack stage and its discard question, expanded
  craft graph.
- **Every button** made through `V3.button` or `V8.skin_button`, and every key made through `V3.key`.

Still on the old look (drawn in GDScript or legacy Penpot textures; each needs a code swap and a Godot run):

- Rune and tower slots and grade trims: `slot.gd`, `rune_icon.gd` (`draw_grade_trim`), `card_v8.gd`,
  `craft_table.gd`, `rune_tree.gd`, `arena_slot_v8.gd`. The replacement parts are published: `hudv3.rune_slot`,
  `tower_slot`, `relic_slot`, `slot_light`, `grade_tab`, `rune_tint`.
- Penpot textures still loaded: `rune/slot__armory__empty`, `slot__inventory__empty`, `slot__locked`,
  `slot__tower__plate__r-common`, `panel__card__normal/hover/selected/disabled`, `card__grade-beads__g1–g5`,
  `meta__emblem`, `pack__die__idle`, VFX glyph / ring / core flash.
- Resource icons `rune/resource__icon__mana`, `mana-stone`, `krp`, `relic`, `enemy`, `wave` (about 70 uses;
  these are icons, not frames).
- Settings sliders and switch, and the structure diorama well (`hudv3.stage`), keep the round-3 look.

### Pictures

- `duet_ui_polish_2026-12-11/kit4_before.png`: the live parts before round 4.
- `kit4_parts.png`: every re-skinned part and state, plus G1–G5 and the rune colour wells.
- `mock4_hud_craft.png`: top HUD, full-width tabs, craft page, event letter, a toast.
- `mock4_inventory.png`: rune wells in the rune's colour, selected and new states, wrong-slot light.
- `mock4_decision.png`: structure decision (starting tier) and the sell confirm.
- `mock4_menus.png`: pause menu and settings in the same frame.

### Open question (round 4)

- **Q8. Tabs over the right panel:** A) keys fill the band with an 8 px inset (done; the band's rim stays
  visible), B) no band, the two tabs and the menu key run edge to edge across the 472×76 area.

## Round 5: designer pass on shapes, ornaments and shadows (asrin, 11 Dec 17:37)

asrin: the hexagons and octagons in the top bars, the panels' border decorations and the shadows under elements
look bad; look at it as a UI designer.

### Critique of round 4 (my own work)

1. **Shape soup in the top bar.** One strip mixed a hexagon (level), octagons (wave, enemy cells, castle), rectangles
   (speed keys) and, under it, hexagon artifacts. Nothing tied them together; the eye reads noise, not a system.
2. **Medallions broke the band.** The wave octagon (88 px) stuck 6 px out of the 76 px band, and the level hexagon
   hung off the band's left end. The crossing edges looked like a mistake, not a crest.
3. **Stuck-on ornaments.** Cyan corner studs, side pips, a diamond cap every 480 px on the title rule, four rivets on
   every button and diamonds on every toast. At 1:1 they are 3 to 6 px specks that compete with the content and say
   nothing about hierarchy.
4. **Muddy shadows.** Offset drop shadows under buttons, keys, tiles, toasts, cells, slots and medallions doubled the
   ink edge into a dirty smear, most visibly on the bright map. The band's soft shadow showed only in my mocks (the
   runtime PNG clips it), so the mocks also misrepresented the game.
5. **Too many concentric rims.** The band had four lines (ink edge, stone rim, hairline, inner line); it read busy.

### What changed

| Part | Round 5 |
|---|---|
| band, slab | ink edge, one stone rim, a faint top light, one inner line; no shadow |
| channel (title rule) | plain engraved line, continuous when tiled (no diamond caps) |
| button, key | flat face, 1 px top light, 3 px bottom lip; no rivets, no shadow, no inner rim |
| tile, toast, cell | ink edge + one rim; toast keeps only its 3 px accent bar; cell is now a chamfered square |
| medallion_level / wave / castle | 45-degree chamfered squares (60 / 60 / 52 px) with a dark groove for the progress track; they sit inside the band |
| rune / tower / relic slot, altar, stage, boss banner | offset shadow layer removed (shapes and grade frames unchanged) |

Code (UI only, untested here because Godot cannot run):
- `ui/hudv3_parts.gd`: `MEDALLION` specs are chamfered squares; `PolyProgress` traces a chamfered square when the spec
  has `chamfer`; `dress()` no longer adds the corner studs and side pips.
- `ui/hud_status.gd`, `ui/meta_keeper.gd`: the keeper band starts at the 24 px screen margin (x 24, w 328, wells at
  x 96) so the level square sits inside it and lines up with the letter under it; wave number and "/ N" placed
  relative to the medallion size (Eczar 26 / Nunito 12).
- `ui/castle_bar.gd`: sigil and HP number placed relative to the smaller square.

Still on the old look (unchanged from round 4's list): code-drawn slots in slot.gd and friends, Penpot slot, card and
grade-bead textures, resource icons, the slider knob's diamond, the artifact hexagon (Q7).

Pictures: `topbar5_before_after.png`, `kit5_parts.png`, `mock5_hud_craft.png`, `mock5_inventory.png`,
`mock5_decision.png`, `mock5_menus.png` (mockups from the published PNGs, not game captures).

Checks: factory unittests 92 run, same 8 baseline errors; `tools/verify_layout.py` same 8 baseline errors; manifest
288 ids, 0 missing files. `tests/run.sh` and `tools/import_check.sh` not run (no Godot).

## Round 6: better hexagon and octagons, joined speed control, craft arcs, chest opening, merchant (asrin, 11 Dec 17:51)

asrin kept the round 5 panel ornament removal, and asked to keep the top bar hexagon and octagons but draw them better, to join the 1x to 5x buttons, to drop the text under the craft circle and show grafts as arcs around the rune, and to design the chest opening and the merchant panel.

### Shipped in the game (factory parts plus code, untested in Godot)

- **Top bar medallions** (`hudv3.medallion_level`, `medallion_wave`, `medallion_castle`) and **wave cells** (`hudv3.cell`): the round 4 hexagon and octagons are back in `ui/hudv3_parts.gd` MEDALLION, and the factory redraws them with a faceted stone bezel lit from the top left, an ink edge, a carved night groove, an inverted inner lip and a radial face. Round 5's chamfered progress track is removed again; the level ring sits at r-5. `topbar6_before_after.png`.
- **Joined speed control**: new parts `hudv3.speed_track` (one recessed trough, nine-slice) and `hudv3.speed_seg` (default, hover, pressed, active; active is a rune cyan border light). `V3.segment_track()` and `V3.segment()` build it; `ui/hud_status.gd` puts Speed1/2/3/5 into one track that resizes when the 5x unlock shows. Button names, `hud.ctrl_btns` and the unlock logic are unchanged.
- **Craft circle text**: `ui/craft_table.gd` hides the status line under the circle. Its text and tooltip still update, because tests read them.
- `ui/meta_keeper.gd`, `ui/castle_bar.gd`, `ui/hud_run_meta.gd` went back to their round 4 state, because round 5 changed them only for the shapes asrin wanted kept.

### Designs only (mocks, new factory parts not yet published)

- **Craft as a sunburst** (`mock6_hud_craft.png`, `mock6_craft_drag.png`): the rune sits in the centre, each graft socket is an arc in ring 1 (r 82, 44 wide), and each graft's own sub-grafts are smaller arcs in ring 2 (r 126, 22 wide), coloured by family. Empty sockets are dim arcs with the ability icon; while dragging, the sockets that accept the rune light up. The Craft button sits right under the circle. New part: `hudv3.graft_arc` (params d, r, w, start, end; one state per family).
- **Chest opening** (`mock6_chest_storyboard.png`, steps `mock6_chest_1..4.png`): hold to open with a ring that fills around the chest, faint rays in the colour of the best card inside, a queue counter and a pity meter; then a burst with the cards fanned face down, each edge already glowing its rarity; cards turn from worst to best, so the best card is the last to flip; the reveal gets full rays, the gold title and "Keep" plus "Open next". The frame shrinks from 1100x820 to 820x620 so the chest is the stage. New parts: `hudv3.loot_rays`, `hudv3.card_tell`.
- **Merchant** (`mock6_merchant.png`): the castle market page with an awning, a joined stall switcher built from the speed control parts, a portrait with the restock wave, and four shelves (towers, runes priced in mana with sold and too-poor states, chests with their rarity edge, a mana-to-stone exchange well).

### Notes

- The renderer ignores `opacity` on a stroke (`renderer/paint.py` `_stroke`). Round 6 specs carry it as layer opacity instead. Round 4 and 5 specs still have stroke opacities that never took effect; I left them, because those looks are approved as rendered.
- Published and copied this round: `hudv3.cell`, `hudv3.medallion_castle`, `hudv3.medallion_level`, `hudv3.medallion_wave`, `hudv3.speed_seg`, `hudv3.speed_track` plus the manifest (290 ids, 0 missing files, bytes verified against the build). `graft_arc`, `loot_rays` and `card_tell` exist as specs only.
- Checks: factory unit tests 92 run, the same 8 errors as the base branch (sigil sets, preview screens); `tools/verify_layout.py` the same 8 errors as the base branch (missing `.gdignore`, standartTower sources). `tests/run.sh` and `tools/import_check.sh` need Godot, which cannot run here, so the GDScript changes are untested.
- Scripts: `duet_ui_polish_2026-12-11/scripts/gen_v6.py`, `topbar6.py`, `mocks6.py`, `chest6.py`, `merchant6.py`.

### Open question

Wiring the three designs into the game:
1. **Wire them now**: publish `graft_arc`, `loot_rays`, `card_tell`, and change `craft_table.gd`, the chest stage and the merchant panel to match the mocks. Untested here, so it needs a Godot run on your side.
2. **Design first**: keep them as mocks until the look is approved, then wire them in one pass.

## Round 7: a clean glow for chests, the old craft circle with outer arcs (asrin, 11 Dec 21:12)

asrin found the chest rays old-fashioned and asked for a proper glow instead. For craft, the circle stays as it was (the round 5 altar with the centre rune and six graft sockets), and the grafts show as arcs well outside the altar's outermost ring.

- **Chest glow**: new spec `hudv3.loot_glow` (440x440, one state per rarity) replaces `hudv3.loot_rays`, which is deleted. It is four stacked soft circles in the rarity colour with a small bone core, no rays. Used behind the chest, behind the face-down best card, behind the revealed card and on the merchant's chest tiles. `mock7_chest_storyboard.png`, `mock7_chest_1..4.png`, `mock7_merchant.png`.
- **Craft circle** (`mock7_hud_craft.png`, `mock7_craft_drag.png`): the altar and its sockets are unchanged in layout; the altar is drawn at 368 px instead of 392 so the arcs fit inside the panel with more than 12 px to spare. Band 1 (r 194, 10 wide) holds one arc per socket, coloured by the grafted rune's family and dim when empty. Band 2 (r 207, 6 wide) splits each graft's arc into that rune's own graft sockets, coloured when filled. While dragging, the target socket and its arc light up. Still no recipe line. Uses `hudv3.graft_arc` at the smaller widths.
- Still mocks only: `graft_arc`, `loot_glow` and `card_tell` are specs, not published, and no game code changed this round.
- Scripts: `scripts/gen_v7.py`, `mocks7.py`, `chest7.py`, `merchant7.py`.

## Round 8: wired into the game (asrin, 11 Dec 21:18)

asrin asked to put the new UI into the game for real, with the layout changes, not only asset swaps. Godot cannot run here, so every change below is untested and needs a run on asrin's PC.

### What changed in the game

- **Craft table** (`ui/craft_table.gd`): the circle, sockets and satellites keep their places. The layout is now computed 24 px smaller on every side and shifted back, so a band stays free outside the outermost ring. Each unlocked ability socket gets an arc on that band (8 px wide, 7 px out from the outermost collar or satellite), in the grafted rune's colour, dim when empty. Outside it, a thinner band (5 px) splits the arc into that rune's own grafts, coloured when filled. These replace the old decorative orbit arcs in the compact view; the expanded view is unchanged. The status text stays hidden.
- **Chest opening** (`ui/pack_stage.gd`): the glow under the chest, the glow behind each face-down card and the legendary halo now use the factory `hudv3.loot_glow` at 1:1 (320, 240 px). Every face-down card gets its rarity edge (`hudv3.card_tell`, 98x134) until it turns. The legendary light beam is gone; the screen wash and sparks stay.
- **Merchant** (`ui/merchant_panel.gd`, `ui/hudv3_parts.gd`): a stall switcher sits under the awning, one joined control with a segment per open stall (castle, gem, hammer, crown or scales icon, stall name as tooltip), the current stall lit. The prev and next keys only come back with more than 7 stalls; `cycle()` still works. Chest tiles of uncommon rarity and up sit in a small glow of their rarity (`hudv3.loot_glow` tile, 96 px).
- **Factory**: `hudv3.loot_glow` is now parametric (`d`), published at 320, 240 and 96 px per rarity; `hudv3.card_tell` is published. Manifest: 292 ids, 0 missing files.
- **Tests**: `tests/test_v8.gd` expects the factory glow and no beam; `tests/test_hud_al.gd` expects the stall switcher instead of the arrows with two merchants.

### Deviations and what is left

- The graft arcs are drawn in `craft_table.gd` with `draw_polyline`, because their angles come from the live recipe tree. That breaks the "no one-off art in GDScript" rule in the same way the existing connectors and orbit arcs already did. The colours come from tokens and rune colours.
- Not wired: hold-to-open ring, chest queue and pity meter (no game logic behind them), the round 5 altar art in place of `craft_circle.png` (needs sized exports), and the remaining old-look rune slots, cards and beads. These are the next pass.

### To test on asrin's PC

1. `bash tests/run.sh -- --only f2d`, then the full `bash tests/run.sh` (craft geometry, v8 ritual, hud_al merchant).
2. `bash tools/import_check.sh` for the two new texture folders.
3. In game: craft table with 0, 1 and several grafts, and with locked sockets; arcs must stay inside the panel and not touch the satellites.
4. Open a chest with a legendary inside: glow under the chest, edges on the face-down cards, no beam.
5. Merchant with 1, 2 and 3+ traveling stalls: switcher shows and lights the right stall; with 1 stall it is hidden.

Checks here: factory unit tests 92 run, the same 8 baseline errors; `tools/verify_layout.py` the same 8 baseline errors.

## Round 9: tempo rail, craft recipe readout, rune inspector, skill tree (asrin, 11 Dec 22:13)

asrin asked for a much more distinct 1x–5x control, a craft section that shows what is selected, which runes are grafted and what each brings, a capture of the rune inspector with real structure, and a mockup of the skill tree mix built from the game's data. Godot cannot run here, so the inspector and tree pictures are mockups built from the code's geometry and the game's own data files, not captures.

### 1x–5x: tempo rail (wired)

- `mock9_speed_options.png`: today's joined segments, option A (tempo rail) and option B (chevron segments), each at 1x and at 5x.
- **Option A, wired into the game** (`ui/hud_status.gd`, `ui/hudv3_parts.gd` `tempo_rail` / `layout_tempo_rail` / `set_stop`): a groove with one faceted stop per speed, 62 px apart; the groove is lit cyan from the first stop to the chosen one, and a cut cyan gem (52 px) with the number sits on the chosen stop. The stops stay Buttons named `Speed1`…`Speed5` in `hud.ctrl_btns`, so speed keys, tests and the 5x unlock work as before; the rail grows from 3 to 4 stops when 5x opens. Centred at x 142 of the WavePlaque, 12 px inside the band at top and bottom.
- New factory parts: `hudv3.speed_groove` (nine-slice, default / lit), `hudv3.speed_stop` (38 px, default / hover / pressed / passed), `hudv3.speed_knob` (52 px, default / hover). Selection is a light, not a yellow frame.
- **Open question (two options)**: A (wired) reads as a distance and is the most distinct; B keeps the joined segments and adds chevrons, closer to today's shape. Capture: `mock9_speed_options.png`. My pick is A.

### Craft: recipe readout under the circle (mock)

- `mock9_craft_info.png` (Ice Needle socket selected), `mock9_craft_info_empty.png` (empty Freeze socket selected).
- The round 7 circle stays (altar, one socket per ability, graft arcs outside). Under it, a recipe readout: the rune on the altar (Ice IV, 3 of 4 open sockets filled), then one row per ability (`hudv3.recipe_row`, new nine-slice part with default / hover / selected / locked). Each row shows the ability, its grade, and either the grafted rune with what it brings in that rune's colour (+ Fire Trail, + Chain, + Soak) and its own sockets as small diamonds, or "Empty", or a lock with the grade that opens it. The selected socket's row opens to a second line with the effect in the game's own words and numbers, for example "4 s fire trails, 2 damage/s".
- To make room, the inventory under it becomes one grid with tabs: Runes 15/24, Towers 2/8, Relics 4/8.
- Not wired yet: the readout needs `craft_table.gd` to lay out rows under the circle. This is the next pass once asrin approves the layout.

### Rune inspector (mock)

- `mock9_rune_inspector.png` (rune picked), `mock9_rune_inspector_picked.png` (Ice Needle picked).
- Same panel as `ui/rune_inspector.gd` (1060 x 670, icon 76, title, graph left, plaque 360 wide right). The graph: host in the middle, a spoke to each ability, the grafted rune past its ability, and that rune's own grafts on an arc further out.
- The plaque gets sections instead of one block of text: What it does, Abilities (grafted or open, with the lock grade), Grafted runes (each with what it adds and where), and Numbers at this grade (hit, slow, freeze, shards). With an ability picked: its effect, the rune grafted into it and what it brings, then the runes inside that rune.

### Skill tree mix (mock)

- `mock9_skill_tree.png` (fit view), `mock9_skill_tree_zoom.png` (close zoom with the node card).
- Every stone is at its real position from `data/meta/spec_v3.json` and `grace_v3.json` (x stretched 1.35 like the game), sized by tier, with the trunk, boughs and branches drawn as in `ui/meta_trees_view.gd`: gold when owned, cyan when buyable, stone otherwise. Category titles sit at the outer tips; names come from `scripts/locale/en.json`.
- Top bar: level, XP, Grace points and completion on the left; End run, HRP spent / budget, Reset all, Fit and close on the right.
- Node card: Rapid Decay (keystone, Decay & Tick, 3 HRP): what it does, what it needs, what it cannot be combined with (Heavy Decay), the build before and after, and Allocate. The selected stone shows a cyan light.
- The owned stones are an example build.

### Checks

- Factory unit tests: 92 run, the same 8 baseline errors. `tools/verify_layout.py`: the same 8 baseline errors. Manifest: 296 ids, 0 missing files.
- Not run here: `bash tests/run.sh` and `tools/import_check.sh` (Godot). The tempo rail is untested GDScript.

### To test on asrin's PC

1. `bash tests/run.sh -- --only f2d`, then the full `bash tests/run.sh`.
2. `bash tools/import_check.sh` for `hudv3.speed_groove`, `speed_stop`, `speed_knob`, `recipe_row`.
3. In game: click each speed stop and press the speed keys; the gem and the lit groove must follow. Unlock 5x and check the rail grows without touching the wave medallion.

Scripts: `scripts/gen_v9.py`, `speed9.py`, `craft9.py`, `inspector9.py`, `tree9.py`, `gdata.py`, `pub9.sh`.

## Round 10: icon redesign (all non-3D icons)

asrin (19:35Z): redesign every icon that is not a 3D render; then (19:47Z) "more icons" and "all runes' 5 mechanics each".

**Icon language.** Solid 45-degree silhouettes (octagons instead of circles), engraved cuts (evenodd holes), and a carved
shade: the shape minus itself shifted 2.2 px up-left, drawn at 50 % alpha. Icons stay white, so `F2D.icon()` tinting keeps
working and the shade survives because it lives in alpha. Geometry is authored with shapely booleans in
`scripts/icons10/` (`iconlib.py`, `motifs.py`, one generator per set) and written into the factory specs
(`version 2.0.0`, params unchanged). Style A (carved shade) is used; style B (flat) is one constant (`SHADE = 1.0`).

**What changed.**
- `icons/sigil/ability`: all 70 rune mechanics (14 runes × 5), each family sharing a motif (flame, flake, bolt, drop, wave,
  rock, star, blood drop, meteor, volcano, fist, beetle, crystal, gust). Sheet: `icons10_runes.png`.
- `icons/ui`: the 54 existing UI icons redrawn, plus 51 new ones the old PNG set had and the factory lacked: 16 status
  badges (diamond with the motif cut out, readable at 12 px), 6 class icons, 14 tower glyphs, 2 passives and nouns
  (shop, enemy, stone, tower, coin, chest, map, sword, star, heart, clock, book, scroll, flag, key, hourglass). Sheet:
  `icons10_ui.png`.
- `icons/sigil/artifact`: all 71 relics (v1, v3, v3 start oaths). Sheet: `icons10_artifact.png`.
- Published: 246 icon ids into `assets/ui/f2d/` (manifest 296 → 347 ids, 0 missing files).
- `ui/skin.gd`: `UISkin.tex()` resolves every legacy `icon_*` name (all 141 PNGs under `assets/ui/`) to its factory sigil
  (`legacy_f2d()`), falling back to the PNG if a sigil is missing. Ability migrations (push, backflow, wave,
  heal_suppression) map to their v4 ids.
- `scripts/vfx/status_skin.gd`: the enemy status-badge atlas takes all 14 badges from the factory (PNG only as fallback).
  Presentation only; no gameplay logic touched.

**Checks.** Factory unittests 92 run, 8 errors, 1 skipped (baseline). `verify_layout.py` same 8 baseline errors.
`tests/run.sh -- --only f2d` and `import_check.sh` need Godot and were not run here.

**PC test list.** Ability cards and craft arcs show the new mechanic icons; relic sockets and merchant show new relics;
skill tree branch icons (tree_text ICONS use legacy names, now redirected); enemy status badges above enemies read at far
zoom (new diamond badges, white through the badge shader); class and tower icons wherever `icon_cl_*`/`icon_tw_*` appear.

**Open question.** Icon style: A carved shade (used, my pick) or B flat silhouette (`icons10_style_ab.png`). Speed control
(round 9) is still open: tempo rail (wired, my pick) or chevron segments.

## Decisions (asrin, 2026-12-11/12)

- Icon style: A, carved shade (as published in round 10).
- Speed control: tempo rail (as wired in round 9, `V3.tempo_rail` in `hud_status.gd`). The chevron option stays mock-only.

## Round 11: fixes from the integration loop's request list (2026-12-12)

- **Grade beads (`hudv3.beads` g1–g5):** the beads sat on the 76 px canvas edge and were cut in half. The spec (`components/hudv3/beads.json`, 1.1.0) now draws on a 112 px canvas: the 76 px portrait plus 18 px bleed per side. Bead centres are unchanged relative to the portrait. `ui/hud_tower_card.gd` places the 112 px picture at (-2, -2) instead of the 76 px one at (16, 16), 1:1. Captures: `duet_ui_polish_2026-12-11/beads11_before.png`, `beads11_after.png`.
- **Key icon (`icon.ui.key`):** it was published in round 10 and listed in the manifest, but `.gitignore`'s `*.key` rule kept the folder out of git. Added `!assets/ui/f2d/icon.ui.key/` next to the existing `hudv3.key` exception; the PNGs are now committed.
- **Icons shown scaled in screenshots:** not done. The request list (`work/duet_int/DUET_REQUESTS.md`) is local to the loop and not pushed, and it has no exact ids or sizes yet.
- Tower and structure portraits (`portrait.body72`, `portrait.body`) are untouched; asrin is still choosing who renders them.
- Checks: factory unittests 92 run, 8 errors, 1 skipped (baseline); `verify_layout` 8 errors (baseline); manifest 347 entries, 0 missing files. `tests/run.sh -- --only f2d` and `import_check.sh` need Godot and were not run.

## Round 12: tower portrait grade like the runes, render hand-off (2026-12-12)

Decisions (asrin, 2026-12-12):
- **No beads on the tower card.** The tower portrait shows its grade the same way rune and tower slots do: G1 plain, G2 light steel bands on the corner chamfers, G3 dark iron caps with rivets, G4 steel caps with rivets and a steel inner rim, G5 silver caps with gold rivets, a keystone on top, studs on both sides and a silver inner rim.
- **Tower and structure portrait renders are the other agents' job**, not Duet's. Duet pushes models only. See `docs/reports/DUET_HANDOFF_2026-12-12.md`.

What changed:
- New factory part `hudv3.portrait_grade` g1–g5 (`components/hudv3/portrait_grade.json`): the tower slot's grade trim layers at 76 px on a transparent canvas, with 2 px bleed per side (80 px PNG), so the G5 studs are not cut. The inner rim sits on the portrait's own inner line (4 px in, chamfer 20). G1 has no picture (plain); the card shows nothing for G1.
- `ui/hud_tower_card.gd` draws `hudv3.portrait_grade` above the body render at (14, 14, 80, 80), 1:1.
- `hudv3.beads` is removed: spec, exporter lines, PNGs and manifest entry. Nothing in the game used it besides the tower card.
- The lower-right corner trim sits under the socket button, as the beads did before.
- Capture: `duet_ui_polish_2026-12-11/portrait_grade12.png` (portrait well + body + trim, G1–G5).

## Round 13: tower portrait uses the full rune/tower slot frame (2026-12-12)

- asrin on round 12: "the runes' one was better". The thin trim overlay is gone. The tower card portrait is now the tower slot itself (`hudv3.tower_slot`, new 92 px size): thick stone octagon with the grade baked in, exactly as rune and tower slots show it (G1 plain, G2 light steel bands, G3 dark iron caps and rivets, G4 steel caps, rivets and rim, G5 silver caps, gold rivets, keystone and side studs).
- `ui/hud_tower_card.gd`: the well picture is `hudv3.tower_slot` `g<grade>_92` (or `default_92` with no body) at (8, 8, 92, 92). The halo and the 72 px body render stay where they were, centred in the frame's well. `hudv3.portrait` is no longer used by the card.
- `hudv3.portrait_grade` (round 12) is removed: spec, exporter lines, PNGs and manifest entry.
- The socket button still covers the frame's lower-right corner, as before.
- Capture: `duet_ui_polish_2026-12-11/portrait_frame13.png`.

## Round 14 — I–V tab on the tower portrait, socket rune and satellites (asrin 12 Dec: "Ekle rune de ekle")

- `ui/hud_tower_card.gd`: new `GradeTab` control draws the same I–V tab every rune slot uses (`RuneIcon.draw_grade_beads`) on the 92 px graded frame's lower lip; hidden while no body is set. The corner socket rune now draws its own I–V tab too.
- Geometry: tab rect `Rect2(6, 8, 92, 92)` (2 px left of the frame centre), socket moved to `Rect2(71, 62, 40, 40)`: 2.7 px clear between the widest tab (IV) and the socket, 3 px to the labels, socket tab ends at y 108.9 (stats start at 110).
- `ui/arena_slot_v8.gd`: satellite rune sockets pass `show_beads = true`, so arena satellites show I–V like every other rune slot. Small craft sockets keep their existing size rule (tab only when the socket is at least 28 px).
- No new art: the tab is the existing in-game drawing; the frame is the factory `hudv3.tower_slot` `g*_92` from round 13.
- Capture (mock from published PNGs, numeral weight approximate): `duet_ui_polish_2026-12-11/grade_tab14.png`.
- Untested in Godot here (no Godot in this environment).

## Round 15 — craft circle: the graft reads from the picture, not from text (asrin 12 Dec 06:17)

asrin: no graft explanations in text; show it: the main rune in the middle, which of its mechanics the other rune sits on, and another arc out of that rune when something is grafted into it.

- `ui/craft_table.gd`:
  - The mechanic name plates around the circle are hidden (they stay in the tree only so the label audit keeps running). The round 9 recipe readout (text rows) is dropped; it was never wired.
  - Inner ring: one mechanic pip per ability of the rune on the altar (stone octagon, the ability's factory icon `icon_ab_*` in the host's colour; muted with a lock when the grade has not opened it; gold rim when selected). A short spoke in the host's colour joins the host to each pip.
  - The socket past each pip holds only the graft: "+" when open, the grafted rune when filled (the old corner badge with the mechanic icon is gone, the pip carries it). The grafted rune is joined to its pip by a short arc in its own colour that ends in a small head on the pip; a pending graft pulses.
  - Nested grafts: where an inner rune's arc leaves its parent rune, a small pip on the parent's rim shows the parent's mechanic that the inner rune is grafted onto, in the parent's colour. The arcs themselves are the existing layout edges.
  - The outer graft band (round 7) and the picked-mechanic badge (what the grafted rune brings) stay. Tooltips keep the full text on hover.
  - Ritual ghosts take the mechanic icon from the stored pip glyph.
- Mock (from factory art, numbers approximate, not a capture): `duet_ui_polish_2026-12-11/craft15_graft_pips.png` (left: today, right: round 15).
- Not changed: the expanded ritual graph still names mechanics on its own labels; it can follow the same rule next.
- Untested in Godot here.

## Round 16 — craft as rune rings (asrin, 12 Dec 10:58)

Ask: redo the craft view so every rune is a small circle; the centre rune's mechanics spread as arcs on its ring, a grafted rune sits on its mechanic's arc, and its own mechanics spread on its own small ring the same way.

- New `ui/craft_rings.gd`: pure geometry from `Layout.extract_tree`. The rune on the altar has a full ring, one arc per mechanic, first one straight up. Each grafted rune hangs off its mechanic's arc and gets a 250° ring that opens away from its parent, one arc per mechanic, recursively (sizes shrink per depth). The whole tree is scaled down to fit, with the altar rune kept in the middle.
- `ui/craft_table.gd`: root sockets are placed on the ring geometry (angles stay -90/-18/54/126/198 for 5 abilities, so `test_v8` socket checks hold); depth 2+ runes are drawn on the canvas and hit-tested through `_sat_hitboxes`. Each arc carries its mechanic's icon bead; the mechanic a grafted rune brings and arcs that carry a graft are full colour, others dim, locked ones dark. Open mechanics of the altar rune get a dim stem to their empty socket.
- Replaces round 15's inner-ring pips and round 7's outer arc band. The picked badge on sockets is gone (the lit arc says it).
- Capture: `duet_ui_polish_2026-12-11/craft16_rings.png` (Python mock of the same geometry; Godot not available here).
- Open: untested in Godot; the text audit still measures the old `graph_layout`; very wide or deep trees only shrink (no sibling collision pass); the expanded graph (`craft_graph_expanded.gd`) still shows mechanic names.
- Checks: `verify_layout.py` same 8 baseline errors (missing .gdignore ×3, standartTower ×5). `tests/run.sh` and `import_check.sh` need Godot, not run.

## Round 17 — graft rings in the original craft look (asrin, 12 Dec 11:10)

Ask: show only the mechanics that carry a graft, keep the centre rune big, and draw the extra grafts in the earlier RuneCraft craft language.

- Round 16's separate ring geometry (`ui/craft_rings.gd`) is removed. The table is back on `craft_graph_layout` positions and sizes: centre rune 70 px, root sockets with collars, spokes host → socket, curved connectors and octagon satellites, all as in the original table.
- New in `ui/craft_table.gd` (`_graft_orbits`, `_draw_graft_orbits`): every rune that carries a graft (the centre rune, a root rune, a nested rune) gets a short arc in the original orbit-arc style (ink, dark bed, rune colour) on a ring around its collar, one per grafted mechanic, pointing at the rune grafted there, with that mechanic's icon on it. Mechanics with nothing grafted show no arc. The connector to the grafted rune starts at that icon. Each ring sits between the collar and the nearest grafted rune.
- Empty root sockets show their mechanic's icon again; filled ones keep the picked-mechanic corner badge.
- `craft_graph_layout.gd` compact canonical layout: depth-2 orbit 58 → 64 px (and top reach +6) so the ring fits between socket and grafted rune.
- Capture: `duet_ui_polish_2026-12-11/craft17_graft_rings.png` (Python mock of the canonical layout; Godot not available here).
- Open: untested in Godot; in the compact adaptive layout with depth 3 the ring can still touch a grafted rune; the expanded graph still shows mechanic names.
- Checks: `verify_layout.py` same 8 baseline errors. `tests/run.sh` and `import_check.sh` need Godot, not run.

## Round 18 — craft polish (asrin, 12 Dec 11:24: "genel anlamda daha iyi olabilir, polish et")

What read weakly in round 17 and what changed (`ui/craft_table.gd` only):
- The grafted-mechanic arcs were short brackets that read as broken bits. Now every rune with a graft has a faint whole ring (ink 35 %, a 1.2 px line in its colour at 28 %) so it reads as a circle, and the grafted mechanics are longer (22–48°), bolder arcs (ink 10, bed 6, colour 3.4) with a thin light rim outside, like the factory graft arc.
- A soft glow sits under each grafted mechanic's icon in the rune's colour (no rays).
- Pending grafts breathe: their arc pulses like their connector.
- Hovering a grafted rune lights the icon it hangs from (gold rim, stronger glow), along with the gold connector chain that was already there.
- Open sockets' spokes are dimmer and thinner (cyan 40 %, 1.8 px); filled ones are 3 px in the grafted rune's colour, so what is grafted stands out.
- The altar art steps back once a rune is on it (alpha 0.86 → 0.70) so its own spokes don't compete with the real ones.
- Capture: `duet_ui_polish_2026-12-11/craft18_polish.png` (round 17 left, round 18 right; Python mock).
- Checks: `verify_layout.py` same 8 baseline errors; Godot tests not run (no Godot here).

## Round 19 — bigger mechanic icons (asrin, 12 Dec 11:27: "iconlar çok küçük kalmış")

- Mechanic icons on the graft rings: centre rune 16 → 26 px, root runes 12 → 22 px, nested runes 10 → 17 px; the icon fills 76 % of its seat (was 64 %). Rings moved out to fit (centre +17 px past the rune, root +10 past the collar).
- Picked-mechanic badge on a grafted socket: 14 → 18 px, moved onto the collar's lower-right edge so it stays clear of the I–V tab (`ui/arena_slot_v8.gd`).
- Room for them (`ui/craft_graph_layout.gd`, compact view): canonical depth-2 orbit 64 → 72 px, top reach 82 → 90; adaptive ring 2 +8 px (54 → 62, 42–54 → 50–60), ring 3 +6 px.
- Capture: `duet_ui_polish_2026-12-11/craft19_icons.png` (round 18 left, round 19 right; Python mock, not fitted to the panel like the game's layout).
- Checks: `verify_layout.py` same 8 baseline errors; Godot tests not run.

## Round 20 — centre rune's seats closer and wider (asrin, 12 Dec 11:30: "biraz daha içte olsun ve daha yayık olsun, çok sıkışık")

- The centre rune's mechanic seats moved in: ring at the rune's edge + 11 px (was + 17), seat 24 px (was 26), so they sit on the rune's rim and leave the space up to the sockets free.
- Their arcs now open across each mechanic's whole share of the ring (180° / mechanic count − 5° each side) instead of a short piece.
- Other rings: an arc never runs into its neighbour on the same ring (half-angle capped by the gap to the nearest other graft, at least 8°).
- Capture: `duet_ui_polish_2026-12-11/craft20_centre_seats.png` (round 19 left, round 20 right; Python mock).
- Checks: `verify_layout.py` same 8 baseline errors; Godot tests not run.

## Round 21: craft graft layer rebuilt from scratch (asrin 12 Dec 11:35)

asrin: "Bu yapıyı sıfırdan yaparmısın polihli halini ufak detay sorunlar görüyorum". The graft drawing moved out of
`craft_table.gd` into one new file, `ui/craft_graft_view.gd` (build geometry once, then paint it), same design language
as rounds 17-20. Capture: `duet_ui_polish_2026-12-11/craft21_rebuild.png` (left round 20, right round 21; Python mirror,
not a Godot capture).

Detail fixes:
- Seats (mechanic icons) draw last in `_draw`, after collars and satellites, so a socket frame never cuts an icon.
- Arcs draw layer by layer (ink, bed, colour) across all rings, with round caps; neighbouring arcs keep air between caps.
- Seat ring radius keeps 2.5 px clear of the rune's own frame and of the rune grafted on it; seat centres pixel-snapped.
- Centre seat ring 2 px further out (frame + 13) so it no longer touches the centre rune's frame.
- Connectors leave the seat edge and land on the grafted rune's frame with a slight outward bow.
- A soft night disc dims the altar's inner art once a rune is on the table, so its circles stop fighting the rings.
- Colours now from tokens (night.800 ink, night.700 bed, night.300 locked spoke, stone.50 rim).
- Removed `_graft_orbits` / `_draw_graft_orbits` and the old spoke and edge loops (-126 lines in craft_table.gd).

Checks: `verify_layout.py` same 8 baseline errors. Godot tests and import check not run (no Godot here); untested in game.

### Round 21b: graft parts as SVG + mockup (asrin 12 Dec 11:45)

`duet_ui_polish_2026-12-11/craft_graft_svg/`: every graft part as SVG at 1x, a full craft mockup SVG built from the
factory's own SVG parts plus the graft layer, a component sheet and README. Hand-off note:
`docs/reports/DUET_HANDOFF_CRAFT_GRAFT_2026-12-12.md` ("the game should look like this"). Code change: when a seat
can't clear both its rune's frame and the grafted rune, it now sits halfway between them.
