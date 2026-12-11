# RuneCraft design system — Direction F "Elder Runestone" (PROPOSED, review gate 1)

Source of truth: `tokens/{primitive,semantic,component}.tokens.json` (DTCG) and `rules/design_rules.json` (v2, 28 rules).
The gate sheet (`docs/asset_factory/review/01_design_system/`) is generated from them by `previews/design_sheet.py`;
the game reads the resolved copy `data/ui/ui_tokens_v1.json` through `ui/tokens.gd` (`tools/factory2d tokens build`).
This file states the intent. Status: **proposed** until the user approves gate 1 (`review/01_design_system/APPROVED`).
After approval, a token or rule change needs a reason in `docs/DECISIONS.md`.

History: v1 "Rune Language" (lavender frames, brick buttons, Cinzel / Noto Sans) was rejected on 29 Nov 2026; the user
kept only the palette and the crafting area and chose direction F from six explored directions
(`docs/asset_factory/review/00_directions/`).

## 1. Identity
Ancient carved runestone in a bright voxel world. Main panels are dark speckled granite with a glowing cyan rune channel
carved along the top edge; everything else gets its **own material**, so the UI never reads as one asset repeated.
Titles are carved Eczar, everything read or counted is Nunito. Runes are the game's **3D voxel renders** (post-processed
for icon use), seated in carved octagon sockets with element-coloured light and grade beads orbiting the rim.
No ribbon tails, swallowtails or pixel-stepped corners; corners are chamfered.

## 2. Materials by role (rule `R_MATERIAL_ROLE`)
| Material (`material.*`) | Used by | Look |
|---|---|---|
| granite + channel | `panel.main`, `panel.modal` (+ lintel and four glowing keystones) | dark speckle, carved inner groove, cyan rune channel with sigils |
| granite | `panel.secondary` | same stone, no channel |
| lightstone | HUD plaques, lintels, active tab, secondary buttons | lavender-grey gradient, lit top lip, speckle, ink text |
| tablet | choice cards | raised dark gradient slab, rarity gem on the top edge |
| obsidian | tooltips | near-black glass, one glowing cyan edge |
| goldmetal | primary buttons (and Craft) | gold gradient, inset line, small diamonds |
| redstone | danger buttons | dark red stone, red inlay |
| socket | rune/tower slots, inactive tabs | carved octagon, inner bevel catch-light, element glow |

The rune channel appears **only** on main panels and modals.

## 3. Colour
The palette is unchanged from the game (user, 29 Nov). Roles: `color.text.*`, `color.surface.*`, `color.rune.cyan /
cyan_hot` (rune light), `color.element.*` (14 families), `color.rarity.*` and `color.grade.light.g1..g5` (loot light),
`color.text.mana / manastone`. Red only for risk, loss, damage and destructive actions (`R_RED_RISK`).

## 4. Typography (design px at 1920×1080)
| Role | Font | Size / weight |
|---|---|---|
| display, screen_title, panel_title, lintel, card_title, section, tab | Eczar (mixed case, never all caps) | 54 / 40 / 32 / 32 / 26 / 24 / 24 · 700 |
| button | Nunito | 19 · 900 |
| body, body_strong, secondary | Nunito | 17 · 600, 17 · 800, 18 · 700 |
| number, counter, value_large, combat | Nunito | 20 / 22 / 40 / 20 · 900 |
| caption, label_small | Nunito | 14 · 700, 13 · 800 |
Floor: 12 design px and 9 physical px at every supported resolution (`R_TEXT_MIN`). Fonts ship in `fonts/` (OFL).

## 5. Geometry
Chamfered corners: tooltip 6, bead 4, keystone 7, button 8, plaque 8, panel 12, card 14. Sockets are octagons (chamfer
0.29 of the size); artifacts pointed hexagons; structures their own render (`R_SHAPE_IDENTITY`). Rune render = 84 % of the
socket (`ratio.slot_render`). Grade beads: bone diamonds with an ink edge and soft glow, evenly spaced on the socket rim
starting at the top (G1 one bead at the top, G5 a full ring). Badges sit ≥ 10 px inside their frame.

## 6. Light and shadow
Four shadows only (`R_SHADOW`): soft panel shadow, hard raised drop, 1 px text shadow, rune glow (blur 3.2 + merge).
Glow marks the rune channel, selection, element sockets and reward rarity; at most four glow sources per view besides
sockets. UI light effects in motion blend additively (screen). No light-ray sprites.

## 7. Icons
Rune icons: `assets/ui/rune_<family>_g<grade>.png` → `postprocess/rune_icons.py` (colour grade, sharpen, top-left rim
light, ink outline, family halo; 256/128/96/64/48 px; the smallest size ≥ the display size is used). Ability and UI
sigils are chunky carved strokes on a 24-unit grid: ink groove under a coloured inlay.

## 8. Motion
Durations: press 120, hover 140, open 180, pop 220, emphasis 340, reveal 420, ritual 1000 ms; easings standard / spring
(out-back) / exit / loop. Every animation has a reduced-motion form (`duration.instant`). The craft ritual keeps the
game's timing (2.46 s: charge, pull, implode, burst, reveal, deliver); see
`docs/asset_factory/review/00_directions/craft_F/`.

## 9. Responsive
Panels and buttons export nine-slice textures (1×, 2×) with `.slice.json` and `StyleBoxTexture` `.tres`; corners,
keystones and gems never stretch, channels tile. Runtime containers: `AutoFitGridContainer`, `ResponsiveRoot`.
Adaptation order: reallocate → relayout → reflow → compact variant → scroll → bounded scale (≥ 0.85).
