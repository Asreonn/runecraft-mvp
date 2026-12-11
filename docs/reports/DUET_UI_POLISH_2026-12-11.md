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
