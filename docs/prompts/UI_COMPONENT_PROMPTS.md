# RuneCraft — UI component rebuild prompts (every component, measured)

Claude, 11 December 2026. User: "an MD to rebuild every needed UI component from scratch — panels, buttons, slots,
glyphs, grade indicator, enemy indicator, tooltip panels, font, the craft area … all of them, comprehensive and
measured". The **shared brief** goes before every prompt; each section is one prompt (or one family of prompts).
Every size is in screen pixels at 1080p and is the published texture size (rule: 1:1, see below).
Binding rules: `docs/UI_RULES.md`; tokens: `tools/asset_factory_2d/design_system/tokens/*.tokens.json`. Output is
produced by the RuneCraft 2D Factory (JSON specs → PNG), never by hand-drawn one-off art.

---

## Shared brief (paste before every prompt)

> **Game:** RuneCraft, a voxel tower-defence roguelite; runes (glowing cubes) are crafted and socketed into tower
> bodies. The UI is part of the game world, not a dashboard: carved soft granite, dark iron, warm gold, moss accents,
> glowing cyan rune channels. Lively colours, crisp pixel edges.
>
> **Scale (hard rule):** every texture is drawn at exactly the pixel size it is shown at, at 1080p. No stretching,
> no scaling up/down, no scale animations. The only resizing allowed is **nine-slice with tiled (repeated) centre
> and edges**; give the nine-slice margins for every resizable piece, and make tiled regions a multiple of the
> material period (granite speckle period 64 px). Larger screens get *separate larger designs*, not scaled ones.
>
> **Geometry:** 45° chamfered corners (chamfer = corner token), decor sits inside the shape it decorates and follows
> its chamfers; everything symmetric and aligned; content keeps ≥ 12 px inside any border; badges ≥ 10 px inside
> their frame; nothing overlaps another element or panel edge.
>
> **Type:** Eczar for titles and story text (titles 22 px, never larger in panels); Nunito for everything else
> (12–24 px; numbers Nunito 800). No other faces. Text never baked into textures except numerals on badges if asked.
>
> **Colour tokens:** surfaces night `#242636` / `#2D3044` / inset `#1B1D2A` / deep `#141520`; text bone `#ECE6D6`,
> secondary `#B9B2C4`, muted `#8C8590`; gold `#F2C14E` (accent, numbers), gold dark `#907430`; rune cyan `#7FE3F0`,
> hot `#5CEBFF`; danger `#F06A5A`, risk text `#FF9EA8`; mana `#9FD6FF`, mana stone `#E2C8FF`; success `#8ED45E`.
> Rarity: common `#8B909C`, uncommon `#58C153`, rare `#3B95EA`, epic `#A35EE9`, legendary `#E9A12B`.
> Elements: fire `#FF9A3C`, ice `#A6E2F7`, electric `#B79BFF`, poison `#A6E35C`, water `#5AA8F0`, stone `#C9B796`,
> light `#F6E08A`, blood `#E4505E`, meteor `#FF74DA`, volcano `#FF6A1A`, golem `#6FF0D0`, hive `#F7C452`,
> mana `#D6FFF4`, wind `#B7D9C1`.
>
> **No helper text:** panels are a title plus the decision; no sub-lines, captions, "goes to …", advice tooltips.
>
> **Deliver per component:** PNG per state at 1×, nine-slice margins (L, T, R, B) and tiled regions, a JSON spec for
> the factory (`tools/asset_factory_2d/components/<family>/<name>.json`), and a contact sheet showing all states on a
> mid-grey and on the in-game ground.

States vocabulary used below: **default · hover · pressed · selected · disabled · focus · locked · empty ·
drop-target · sold · poor (can't afford)**. Hover is a tint/light, never a scale change.

---

## 1. Panels (material family)

1.1 **Main panel** — granite, soft speckle, 12 px chamfer, 2 px gold-dark outline, inner bevel 1.5 px light.
Nine-slice 32/32/32/32, centre tiled 64 px. Padding 24. Used by the right panel (472 px wide), menus, inspectors.
1.2 **Secondary panel / well** — darker inset (`#1B1D2A`), 8 px chamfer, 1 px inner shadow; nine-slice 16 all sides.
1.3 **Modal panel** — main panel + dressing: the top *rune channel* (a carved groove with glowing cyan glyphs,
mirrored about the centre, title gap in the middle for Eczar 22), four corner studs (equal inset 10 px), side pips
at mid-height. Minimum 480 × 320; nine-slice with the channel as a non-tiled top-centre piece; modals sit below
y = 116.
1.4 **HUD bands** — top-left (resources), top-centre (wave / countdown / start), top-right (speed / menu),
bottom-left (selection): floating granite plaques 60 px tall, 8 px chamfer, nine-slice 24/12/24/12.
1.5 **Section header inside panels** — a thin carved lintel 28 px tall with the title in its gap; no hanging plates.
1.6 **Divider** — 2 px groove with 1.5 px light lip; tiled horizontally.

## 2. Buttons

2.1 **Primary (gold)**, 2.2 **Secondary (stone)**, 2.3 **Danger (red)** — height 44, min width 120, 8 px chamfer;
nine-slice 16/12/16/12, label Nunito 800 17 px; states default · hover · pressed (1 px inset, darker) · disabled ·
focus (2 px cyan outline). Variants: wide start button 196 × 48 (gold); small 36 px height for card rows.
2.4 **Icon buttons** — square 40 × 40 (speed), 46 × 46 (menu), 32 × 32 (close X — the only close control, top-right
of modals, 10 px inset); glyph 24 px centred.
2.5 **Toggle / segmented** — 2–5 segments, 36 px tall, selected segment gold, others stone.
2.6 **Slider** — track 8 px groove, thumb 20 × 24 gold keystone, value shown in a 48 px well at the end.
2.7 **Keycap** (`hudv3.key`) — 24 × 24 and 32 × 24, carved stone key with the key glyph.

## 3. Slots and sockets

3.1 **Rune slot** sizes 48 (sm) / 64 (md) / 84 (lg): octagonal carved socket, 2 px rim in the item's rarity colour,
inner well `#141520`; states empty · filled · hover · selected (rune-cyan rim light, no yellow frame) · locked
(chain glyph, dimmed) · drop-target (cyan pulse light) · disabled.
3.2 **Inventory grid** — 24 rune cells (md) in an even grid, 8 px gaps; **Armory** — 16 body cells (md). Slot counts
come from data; no scrollbars.
3.3 **Tower body slot** — octagonal stone plate 64 / 84 showing the 3D body render published at that size.
3.4 **Relic (artifact) socket** — pointy-top hexagonal reliquary medallion 64 and 84, rarity-coloured gem setting;
curse variant with a red-black rim and a small curse sigil top-left.
3.5 **Castle wing / stall booth slot** — 98 × 134 tile frame (`hudv3.tile`) states default · hover · selected · sold.
3.6 **Price well** — 64 × 24 inset with gold numerals, state poor (red numerals).

## 4. Glyphs (monochrome, tinted in game)

One-colour glyphs on a transparent background, tinted by family/element at runtime. Sizes 16, 20, 24, 32, 48, 64
(separate drawings per size ≥ 32, not scaled). 2 px minimum stroke at 24 px; chunky, carved, readable on granite.
Sets:
4.1 **Resources:** mana, mana stone, faith, castle HP, stones, seal, letter.
4.2 **Actions/UI:** close, back, menu, settings, speed 1×–5×, start wave, double wave, details, remove rune, sell,
reroll, lock, unlock, arrow, check, cross, info.
4.3 **Rune families (14):** fire, ice, electric, poison, water, stone, light, blood, meteor, volcano, golem, hive,
mana, wind — one glyph each, matching the rune's cube icon.
4.4 **Statuses (≈ 23):** burn, poison, bleed, cold, frozen, wet, charge, stun, slow, shred, armour break, mark, hunt
mark, curse, shield, heal-suppression, haste, … (one glyph per status in `scripts/locale` "statuses").
4.5 **Abilities (≈ 70):** one per rune ability (chain, pierce, fork, area, ring, wave, meteor fall, summon …).
4.6 **Tower bodies (28)** and **enemy kinds (≈ 21)** as small portraits are 3D renders, not glyphs (see 6.4).
4.7 **Artifact sigils (61+)** — the v3 artifact sigil system (`tools/v3_artifact_sigils.py`): one carved sigil per
artifact on the hex medallion.

## 5. Grade indicator

5.1 **Grade beads** — under every rune/body item: 1–5 beads, 8 × 8 each, 4 px corner, 3 px gap, centred under the
slot, 6 px below its rim; filled beads in the item's rarity colour with a 1 px light top, empty beads as dark
sockets. Variants for slot 48 / 64 / 84 (beads 6 / 8 / 10 px).
5.2 **Grade frame materials** (large views and cards): G1 plain stone, G2 rivets, G3 iron corners, G4 steel edge,
G5 silver edge + keystone; Roman numeral badge (Nunito 800 13 px) only on ≥ 84 px views.
5.3 **Combine preview** — beads lighting up one by one (light only, no scale).

## 6. Enemy indicators

6.1 **World HP bar** — above each enemy, width by size class 28 / 40 / 56 px, height 5 px (champion 7 px), 1 px dark
outline, fill gradient red → amber; armour as a grey overlay segment; shield as a cyan segment at the end.
6.2 **Status row** — up to 4 status glyphs 12 px above the bar, stack count as a 9 px numeral badge.
6.3 **Elite / champion / boss marks** — small crown glyph left of the bar (champion), boss bar instead of world bar:
top-centre, 560 × 22, Eczar 22 name above, phase ticks at 66 % and 33 %.
6.4 **Portraits** — 3D renders of each enemy kind at 48 and 64 px in a round dark socket (wave preview, inspector).
6.5 **Wave preview panel** — next wave: rows of portraits × counts (Nunito 800), route/arrival tag per road, elite
crowns; fits the top-centre band dropdown, max 420 × 220.
6.6 **Road arrival marker** (world-space, billboard 40 × 40) — arrow medallion with the camp glyph and a count.
6.7 **Camp inspector** — modal (1.3) with portraits, threat and composition; no explainer text.
6.8 **Damage numbers** — Nunito 800 14/18 px, white with dark 2 px outline; crit gold 22 px; status ticks in the
element colour 12 px.

## 7. Tooltip panels

7.1 **Tooltip** — max width 380, padding 20, 6 px chamfer, deep surface `#141520` 95 % with 1 px gold-dark outline;
header row: 24 px glyph + Nunito 800 16 px name + rarity gem; body Nunito 14 px; stat rows with a fixed label column;
keywords highlighted in element colour; nine-slice 12 all sides, centre tiled.
7.2 **Rich rune tooltip** (Alt) — header, ability list with nested grafts as indented rows with family glyphs, grade
beads under the title.
7.3 **Compact tooltip** — one line, 28 px tall, for HUD values.

## 8. Cards

8.1 **Tile card** (`hudv3.tile`) 98 × 134 — item render 64 centred, beads under it, name 13 px, price well; states
default · hover · selected · sold (diagonal SOLD seal, dimmed).
8.2 **Offer / choice card** 220 × 300 — for structure decisions, start relic, letters, seals: rarity tell along the
top edge, 84 px render/sigil, Eczar 18 name, 2–3 outcome lines with glyphs; curse variant (red-black rim, curse
sigil top-left, curse name line).
8.3 **Pack card** — back (carved rune door, rarity light leaking at the edges) and front 160 × 220; reveal is light
(flash, glow), never a flip-scale.
8.4 **Seal card** 220 × 300 — difficulty tier marks (1–3 skulls) top-left, reward gems top-right, modifiers as glyph
rows.
8.5 **Event / letter card** 520 × 360 — story text in Eczar 16 on parchment-toned inset inside the modal, options as
secondary buttons with outcome glyphs.

## 9. Bars and meters

9.1 **Castle HP bar** — 280 × 22 in the top-left band, heart glyph, segmented per 5 HP, numerals inside.
9.2 **Resource counters** — glyph 24 + Nunito 800 20 numerals in a 44 px tall well.
9.3 **Wave / countdown** — top-centre: wave n / N (Eczar 22 numerals), countdown ring 44 px around the start button.
9.4 **Progress meter** (XP, faith, accumulation) — 8 px groove + fill + end cap, tiled; segmented variant.

## 10. Craft area (right panel, 472 px wide)

10.1 **Altar** — the craft table fills the remaining height of the right panel: a carved circular altar 440 px wide
with the **root socket** (84) at the centre and **graft rings** (nested circles, depth 1–3) of 64 / 48 sockets around
it; connecting grooves light up in the donor's element colour.
10.2 **Graft ring** — ring segment art for 2–6 sockets per depth; selected donor ability highlight.
10.3 **Combine row** — two input sockets (64) + result socket (84) with grade beads; fee well.
10.4 **Ritual light** — additive light layers only (glow, rings of light, sparks) played inside the altar; grade-lit
result; no scale.
10.5 **Tabs** — craft / merchant tabs 222 × 66 at 1× (face 44 + depth 6 + padding), selected tab lit.

## 11. Notifications and small parts

11.1 **Toast** (`hudv3.toast`) 360 × 56, icon per kind (info, gain, loss, warning, letter), slides in with fade.
11.2 **Badges** — round 20 / 24 count badges (gold numerals), new-dot 8 px.
11.3 **Chips / keywords** — no text chips in panels (rule), only inline keyword colour.
11.4 **Cursor set** — default, build (valid / invalid), drag, sell — 32 × 32.

## 12. Faith tree and meta screens

12.1 **Tree nodes** — small 48, notable 64, keystone 84; states locked · available · owned (per rank pips) ·
maxed; rank pips as small beads.
12.2 **Edges** — carved branch grooves, lit when owned; never crossing nodes.
12.3 **Main menu / settings / run end** — use the same panels, buttons, tabs and cards; settings rows: label column
220 px, control column 320 px, row height 44.

## 13. Fonts (prompt for the type set)

> Prepare the two faces as game fonts: **Eczar** (SemiBold/Bold) for titles 18–22 and story text 16; **Nunito**
> (Regular, SemiBold, ExtraBold) for UI 12–24 and numerals. Provide a pixel-snapped test sheet at 12, 13, 14, 16, 17,
> 18, 20, 22, 24 px with Turkish and English glyphs (ç ğ ı İ ö ş ü, ×, ½, %, →, numbers), outline (2 px dark) and
> drop-shadow variants for world text; check legibility on granite and on bright ground.

---

## Acceptance for each component

- Pixel-exact at 1080p, nine-slice margins documented, tiled regions multiples of the period.
- All states delivered; hover/selection are light, not scale.
- Fits the 12 px inner padding and 10 px badge inset rules; symmetric decor.
- Uses only the token colours and the two faces; no baked text except numerals where stated.
- Captured in game at 1920 × 1080 and 2560 × 1440 (larger screens get larger *designs*), audited against
  `docs/UI_RULES.md`.
