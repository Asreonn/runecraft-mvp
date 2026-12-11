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
