# UI overhaul in Penpot — plan (2026-11-02, awaiting the user's approval)
> SUPERSEDED 2026-12-11: Penpot plan of 2026-11-02, awaiting approval at the time. Penpot was retired 2026-11-29 (docs/DECISIONS.md, 29 Nov factory decision; AGENTS.md UI rule). Binding UI art source: tools/asset_factory_2d/ JSON specs. History only.

User request (TODO §AD): a comprehensive Penpot design overhaul for tooltips, the new merchant screens and packs.
Penpot is used regularly from now on: organised pages, many components, tokens. Loot grade / tier must feel
stronger, icons must be better and clearer, and there must be more UI VFX.

Rules: UI art comes only from Penpot (pull scripts). Penpot kit workflow: tokens → components → audit → naming.
Never one-shot. New tokens and restructuring only after approval.

## Brief as a contract

- **Context:** file "New File 2". Pages: "Page 1" and "HUD v3 · Stone". The second has 15 boards and 192
  `rcui / *` export boards. There are 2 token sets (`runecraft-hud`, `runecraft-stone`, about 90 tokens, partly
  duplicated) and only 1 component (RuneCube). The game pulls 186 textures from `rcui / <name>` boards.
- **Objective:** turn the file into a componentised, token-bound design system and design the new screens.
- **Constraints:**
  - The stone / rune style stays.
  - Export names `rcui / <name>` stay compatible: existing textures keep their names, new ones get new names.
  - 45° world and gameplay are untouched.
  - Everything sits on the 4 px grid.
  - Rune grade (G1–G5) and tower rarity / passive tier stay visually distinct concepts.
- **Acceptance criteria:**
  - Every new shape is bound to tokens: 0 hard-coded colours in components.
  - Every export board is an instance of a component.
  - Text contrast is ≥ 4.5:1.
  - Icons stay readable at 24 px (checked by export).
  - The GPU UI suite passes at 5 resolutions after integration.

## 1. Page structure

| Page | Content |
|---|---|
| 00 Guide | How the file works: token → component → export → pull script; naming |
| 01 Foundations | Token boards: palette, grade / tier ladder, type, spacing, radius, glow / shadow, motion |
| 02 Icons | Ability glyphs (47), statuses (12), passives (10), tower classes (6), currency / UI (~30) |
| 03 Components | Button, Slot, GradeLight, Tooltip, Card, Badge / Chip, PriceTag, Panel, Tab, Bar, RingChoice, PackCard, MerchantRow |
| 04 VFX | Loot glows G1–G5, light beam, sparkle, shimmer, pack burst, card flip |
| 05 Screens | Craft + ring, tooltip set, castle merchant (right sliding panel), traveling merchant, pack opening (2→1, 4→1, 4→2), tower card, inspector |
| 06 Export | Only `rcui / *` boards, all component instances (what the game pulls) |
| 99 Archive | Superseded v4 / v5 boards (not deleted, moved) |

## 2. Token proposal (needs approval)

New set `rc.core`: primitive stone palette plus semantic tokens. `runecraft-hud` and `runecraft-stone` are merged
into it; the old names are kept as references so nothing bound breaks.

| Token | Value | Source |
|---|---|---|
| `grade.1.base` / `.2` / `.3` / `.4` / `.5` | #8B909C / #58C153 / #3B95EA / #A35EE9 / #E9A12B | today's `grade_g1–g5` exports |
| `grade.N.glow` | base +35 % lighter (e.g. G5 #F6C66A) | proposal |
| `grade.N.deep` | base −45 % darker (frame inner edge) | proposal |
| `rarity.common…legendary` | `{grade.1…5.base}` (the same loot ladder) | data: rarity = grade 1–5 |
| `shadow.glow.g1…g5` | 0 0 0 / 0 0 8 / 0 0 12 / 0 0 16 + pulse / 0 0 24 + beam, in the grade colour | proposal |
| `motion.fast` / `.base` / `.slow` / `.loot` | 120 / 240 / 400 / 900 ms (number) | Motion spec board |
| `font.size.11` / `.13` | 11 / 13 | in use in code, missing from the tokens |
| `typography.title` / `.body` / `.numeric` / `.label` | Cinzel 800 / Noto Sans / Noto Sans Bold tabular / Noto Sans Bold 11 | `ui/style.gd` |

The same colour ladder is used for every loot concept, but each carries it in a different form:

| Concept | Carrier |
|---|---|
| Rune grade | Light under the rune + gem pips (●) |
| Tower rarity | Card frame + corner gem |
| Passive tier | Roman-numeral badge (I–V) |

## 3. Grade / tier feel (VFX)

| Grade | Effect |
|---|---|
| G1 | No light, matte stone |
| G2 | Soft glow |
| G3 | Glow + slow breathing |
| G4 | Glow + 2 orbiting sparkles + edge sweep |
| G5 | Glow + vertical light beam + gold shimmer + sparkle burst on arrival |

- **Pack opening (Balatro style):** the cards fan out and turn over one by one. The rarity colour bursts from each
  card; an epic or legendary card shakes and sends up a beam.
- **Purchase / graft:** sparks fly to the target and a pop plays on arrival.
- All sprites come from Penpot `04 VFX`; Godot only animates them (motion tokens).

## 4. Icons

- **Ability glyphs (47):** a pictogram on a chip in the rune colour. Examples: burn = flame, trail = flame
  footprints, freeze = snowflake in a block, chain = jagged bolt between two dots, push = wave + arrow.
  They are used on the ring, in tooltips, in the inspector and on graft badges. The ring problem today: every
  choice shows the same rune cube.
- **Statuses (12):** burn, poison, bleed, slow, cold, wet, shred, blind, lit, stun, charge, mana mark.
- **Passives (10):** one per passive; the tier is a Roman-numeral badge.
- **Readability rule:** one silhouette, at most 2 colours + an outline, checked at 24 px.

## 5. Phases and checkpoints

| # | Work | Checkpoint |
|---|---|---|
| P1 | Pages + move old boards to the archive + tokens (after approval) | Token board export |
| P2 | Icons batch 1: the 8 Fire + Ice abilities → review → the remaining 39 + statuses + passives | After batch 1 |
| P3 | Components (variants: State, Grade, Size) | Component board |
| P4 | Screens: tooltips, merchant panel, pack opening, ring | Screen by screen |
| P5 | VFX sprites | |
| P6 | Export boards → pull → Godot integration (Codex can take the integration) → GPU tests | 5-resolution GPU |
