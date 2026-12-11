> SUPERSEDED SOURCE NOTE 2026-12-11: v8 Penpot layout record (2026-11-03). Penpot was retired 2026-11-29; for new UI art binding is tools/asset_factory_2d/ + docs/UI_RULES.md. Keep in place: cited as decision source in docs/DECISIONS.md (UI v8).

Current playtest repair (2026-11-03, TODO AJ): the existing full-screen slab exports
have a clipped lower lip caused by SVG bounds alignment. Resizable surfaces now use
Penpot `panel9_v2` with 36px source margins and separate content padding. Buttons use
`btn9_<stone|gold|danger>_<normal|hover|pressed|focus|disabled>`; corners stay fixed and
stone detail repeats at native scale. Export source: `penpot_repair9.js`; receipts:
`repair9_media.receipt.json`. No hand-drawn replacement images.
Craft names are full-height labels beside the host sockets, without black strips.
Leaf donors stay in the large socket; only donors with grafts get an expanded small
circle. The old round magic artwork stays. Tooltips lead with actual effects and
contextual passive changes; they do not repeat the merchant card image.

# RuneCraft UI v8 — style sheet and layout spec (1920×1080)

Latest override (user, 2026-11-03, open Claude session): restore the earlier **round**
Penpot `craft_circle`, square sockets and successively smaller nested donor circles.
The octagon/diamond arena specification below is historical for the arena only.
Current arena: 552×400, host centre (276, 220), disc 230, socket radius 88,
square sockets 50. Main interaction targets stay fixed. Decorative donor branches
shrink recursively and fit within the well; full deep details stay in the inspector.
Full screen art is pulled directly from Penpot image fills via
`pull_penpot_exports.sh --manifest production/ui_design/hud8_media.json`:
resources 196×104, tower inspector 332×182, wave 462×84, Craft 604×953,
Merchant 604×964, traveling Merchant 604×577, hotkey badge 20×18.
The matching plate is used on each surface. Shared fallback `panel8` edges repeat
at native design size; full screen plates avoid the former 160×160 art stretch.
Resource rows share one plate. The compact tower card has its socket/name left,
stats/DPS centre, two passive slots vertically right. Tab icons and C/B badges
come from Penpot; dark ink remains readable on both light tab states.

Source of truth:
- the Penpot file: pages "01 Foundations", "03 Components" (Kit v8 · merchant cards), "05 Screens" (S1–S5);
- the generator `production/ui_design/penpot_v8_kit.js`.

The game uses Penpot exports only: the `kit8a`–`kit8e` sheets, pulled with `production/ui_design/pull_penpot_sheets.sh <kit>`.

Previews:
- `v8_s1_play.png`
- `v8_s2_craft.png`
- `v8_s3_merchant.png`
- `v8_s4_traveling.png`
- `v8_s5_ritual.png`

## 1. Decisions (user, 2026-11-02/03)

1. **World first.** The play area stays free.
   - The HUD is a few floating stone plaques. There is no outer frame, no bottom dock and no always-open panel.
   - A side panel opens from the tabs at the top right.
2. **Light stone frames, dark faces.**
   - Every panel has a light stone frame (blocks, a little moss) around a dark charcoal face (#3B3842 → #2B2930) with light text.
   - Never a dark neon skin, never cream faces.
3. **Rarity shows only by colour:**
   - the gem on the card;
   - the rim line inside the window;
   - the plaque line;
   - metal corner plates on epic / legendary.

   Never write "Common", "base tower" and the like on a card.
4. **Every card carries its price** in a carved seat at the bottom, with a mana or mana-stone icon.
5. **No helper subtitles.** Section heads are a title, plus a count at most. No "mana stone · goes to the armory".
6. **Selection is a border highlight.** The card outline lights up in bone (`Overlay / Selected`). There is never a separate yellow frame.
7. **Rare light is subtle.** The legendary light is a few soft wedges fading outward (`vfx8_rays`), slowly rotating. No hard yellow stripes.
8. **The craft arena is engraved magic, not stone and not neon:**
   - angular geometry: an octagonal double band, an octagram, an inner octagon, a diamond plinth;
   - lines carved as a dark groove plus aged-gold ink (#D6C9A0), with no glow halo;
   - runes follow the octagon edges and every rune faces the centre;
   - key runes sit in diamonds at the band corners; the diamonds point at the centre too.
9. **Animated arena** (layers rotate independently): band slow, octagram counter-rotating, inner octagon at its own speed, plinth static. Key runes swap letters while idle (32-letter alphabet, `runekey_0..31`).
10. **Shapes are stone, not round:** chamfered corners, block construction, faceted gems in stone settings. The tower card has a battlement top.
11. **Craft and Inventory are one tab** ("Craft"): the workbench on top, the inventory below. "Merchant" is the second tab. The menu is a button plus a centred modal.
12. **Tower actions live on the bottom-left tower card** (user, 2026-11-04): Remove rune and Sell (+refund) in its title row; nothing floats in the world under the tower except its open passive slots.
13. **Start wave** sits under the wave bar, only between waves.
14. **Everything fits without scrolling at 1080p.** A panel may be wide when needed.
15. **Penpot discipline:** small exports (PC stability), generators kept in project files, obsolete boards archived.
16. **Frames (user, 2026-11-04):** every HUD panel (resources, wave bar, tower card, side panel, tooltips) uses `panel13_thin`: 8 px stone band, 14 px corner stones, muted stone tones, one flat face colour #3B3842 everywhere (no gradient or grain, so the nine-slice centre matches the edge), a little moss on the top band; nine-slice margins 24. Frames must not draw attention.

## 2. Tokens (Penpot token set `rc.v8`, categorized)

| Category | Tokens |
|---|---|
| Surface | `v8.slab.face` #3B3842 (panel face), `v8.slab.face-deep` #2B2930, `v8.well` #2A2830 (carved wells / slots), `v8.scrim` #1A1820 (modal dim) |
| Ink | `v8.ink.base` #ECE6D6 (text on dark), `v8.ink.dim` #B9B2C4, `v8.ink.muted` #8C8590; on stone buttons #2B2730 |
| Accent | `v8.gold.base` #F2C14E (primary action / value), `v8.gold.deep` #B07F22, `v8.gold.ink` #3A2A0A (text on gold) |
| Rarity | `rarity.common` #8B909C, `rarity.uncommon` #58C153, `rarity.rare` #3B95EA, `rarity.epic` #A35EE9, `rarity.legendary` #E9A12B (`rc.core`) |
| Currency | mana #5CB9FF (text #9FD6FF), mana stone #C69CFF (text #E2C8FF) |
| Magic ink | arena ink #D6C9A0, graft link #E2B26A, family tint for the host core (`rune.*`) |
| Type | `font.family.display` = Cinzel 700–900 (titles, names, wave); body = Noto Sans 400–800 |
| Type sizes | display 22–34, title 15–18, body 13–16, label 11–12, caption 9–10 |
| Space | `v8.space.4/8/12/16/24/32/48`; container inner padding = frame + 12; screen edge 24 |
| Size | slot 58 (inventory) / 54; tab 156×46; button height 44–52; icon 20–24 (UI), 30–46 (cards) |

## 3. Components (Penpot "03 Components" › "Kit v8 · merchant cards")

| Component | Variants | Editable layers |
|---|---|---|
| Card / Tower | Rarity × 5 (176×202) | icon (class emblem tinted by rarity), stats (3 rows label / value), name, price |
| Card / Passive | Tier I–V (150×228) | icon (passive), tier, effects (3 rows label / value, unused rows hidden), name, price |
| Pack | Quality × 5 (129×196) | icon (pack kind, tinted by quality), shown, kept, name, price |
| Card / Rune | — (64×88) | rune image, price |
| Overlay / Sold | — | stamp (`stamp8_sold`) + "SOLD", 55% dim |
| Overlay / Too expensive | — | lock icon + reason ("need 4 more", "armory full"), 45% dim |
| Overlay / Selected | — | border highlight following the card outline |

## 4. Texture sheets `kit8a`–`kit8e`

Each sheet is drawn by `penpot_v8_kit.js` as ONE SVG, exported once and uploaded once (light on the PC). Pull with `pull_penpot_sheets.sh kit8a` … `kit8e`; sizes are at 1×, the textures are 2×.

Sheet contents:
- kit8a: tower and passive cards;
- kit8b: packs, rune tile, stamp, highlights, badge, seat;
- kit8c: panel, tabs, buttons, sockets, seal, key runes, spark, trail;
- kit8d: arena layers;
- kit8e: rays.

| Group | Pieces | Notes |
|---|---|---|
| panel | `panel8` 160×160 | 9-slice margins 24, content inset 24–26 |
| tabs | `tab8_off`, `tab8_on` 156×46 | |
| buttons | `btn8_{gold,stone}_{normal,hover,pressed}`, `btn8_danger_normal`, `btn8_disabled` 120×48 | 9-slice margins 14 |
| badges | `badge8` 64×26, `seat8` 68×22 | |
| cards | `card8_tower_<rarity>` 176×202, `card8_passive_<1..5>` 150×228, `pack8_<quality>` 129×196, `rune8_tile` 64×88, `stamp8_sold` 156×64, `card8_highlight_{tower,passive,pack,rune}` | |
| arena | `arena8_well` 552×400, `arena8_band` 336×336, `arena8_star` 268×268, `arena8_inner` 195×195, `arena8_plinth` 120×120, `socket8_{normal,valid,locked}` 64×64, `seal8` 64×64, `runekey_0..31` 24×24 | R = 128, centre (276, 212) in the well (16 px low, so the donor circles above the top socket fit) |
| vfx | `vfx8_spark` 16×16, `vfx8_trail` 64×12, `vfx8_rays` 512×512 | |

### Card layer coordinates (1×, origin = card top-left; the textures are the empty frames)

The coordinates are authoritative; the preview PNGs may lag behind.

**Tower** `card8_tower_<rarity>`, 176×202. Window y 29–140, plaque y 146–168, seat y 172–194.
| Layer | Position / size | Style |
|---|---|---|
| Class emblem | 40 at (68, 34) | tinted by rarity |
| Stats | 3 rows from (20, 82), each 136×15 | label Noto 600 10 #B9B2C4 left, value Noto 800 10 #ECE6D6 right |
| Name | centred in the plaque, y 149 | Cinzel 800 13 |
| Price | seat (54, 172) 68×22 | icon 14 + value Noto 800 13 |

**Passive** `card8_passive_<tier>`, 150×228. The medallion icon well is centred at (75, 42).
| Layer | Position / size | Style |
|---|---|---|
| Icon | 30 at (60, 27) | bone #ECE6D6 |
| "Tier N" | centred, y 88 | Cinzel 800 11, rarity colour |
| Effect rows | up to 3 from (17, 108), each 116×15 | label / value as above |
| Name | centred, y 175 | |
| Price | seat (45, 198) 60×22 | |

**Cards v13 (user, 2026-11-04: "add the new stone style to the tower and rune cards too"; "still cramped").** One language for every card: the tower cards' light stone blocks as a thin frame (8; rune tile 5), ONE continuous dark interior (no boxes inside boxes), the price centred in a bottom stone band (icon + number centred as a group), the name on a plaque inside the interior. Effects: `card13_backlight` (rarity colour, additive, 1.5× behind; rare+ breathe; brighter on hover), selected = `card13_rim_<kind>` full, hover = same rim faint + 1.03× lift.
- **Tower** `card13_tower_<rarity>` 176×202: merlons y 0–14 (gem (88, 8)), interior y 22–172; emblem 36 at (70, 32); stats y 80 / 96 / 112 (x 22, w 132); divider y 128; plaque y 136–158; band y 172–202; seat (54, 176) 68×22.
- **Passive** `card13_passive_<tier>` 150×228: interior y 8–198; sigil (75, 50) stone ring r 23–32, icon 30 at (60, 35); tier gem (75, 84); stats y 102 + 16 i (x 22, w 106); divider y 152; plaque y 160–182; seat (45, 202) 60×22.
- **Rune tile** `rune13_tile` 64×88: interior (5, 5) 54×57; grade light 46 at (9, 10); rune 42 at (11, 12); seat (6, 67) 52×18.

**Pack** `pack13_<quality>` (supersedes `pack12_*`, user 2026-11-04: "cramped and suffocating, gaps at the corners, white outer frame"), 129×196: calm rune seal, one chamfered silhouette (12) with everything masked to it, dark slate face, one inner line in the quality colour. Sigil centre (64.5, 62): dark disc r 34, rune ring r 40.5–51.5; kind icon 40×40 at (44.5, 42); seal gem (64.5, 110); "Pick K of N" line y 120–136 (one line, dim ink); plaque y 140–162; seat (34, 167) 60×22. No moss on the seal.
| Layer | Position / size | Style |
|---|---|---|
| Kind icon | 40 at (44, 30) | tinted by quality |
| "show N" | (14, 96) | Noto 800 9 #ECE6D6 |
| "keep N" | right-aligned at x 115, y 96 | gold |
| Name | centred in the plaque, y 135 | Cinzel 800 12 |
| Price | seat (34, 167) 60×22 | |

**Rune** `rune8_tile`, 64×88.
| Layer | Position / size |
|---|---|
| Rune icon | 42 at (11, 9) |
| Price seat | (6, 64) 52×18: icon 12 + value 12 |

**Overlays**
- Sold: 55% dim plus `stamp8_sold` centred, with "SOLD" (Cinzel 900 16, #7A2A30, rotated −12°).
- Blocked: 45% dim, a lock (26) and the reason (Noto 800 11 #FFB3B8), centred.
- Selected: `card8_highlight_<type>` over the frame (passive: from y 44).

## 5. Layout (1920×1080, canvas_items stretch)

| Element | Position / size |
|---|---|
| Resources plaque | top-left (24, 24): mana value + rate, mana-stone value |
| Wave bar | top centre, y = 24: "Wave N", enemy count, timer, pause / 1× / 2× / 3× (40×40 stone buttons) |
| Start wave | gold 196×48, centred under the wave bar (8 px gap), between waves only |
| Tabs | Craft (C), Merchant (B): 156×46, gap 6, y = 24. With a panel open they start at the panel's left edge; the menu button (46×46) sits alone at x = 1850 |
| Side panel | `panel8`, width 604, x = 1292, y = 76, height = content (≤ 980); no scrolling |
| Tower card | bottom-left (24, bottom 24) when a tower is selected: class emblem tinted by rarity (no rarity word, decision 3), name, rune socket 72 + "Fire G3", stats (attack speed ×, damage ×, range tiles), DPS in gold, 2 passive slots |
| Tower actions | under the tower in screen space: remove rune, add passive, sell (danger + refund badge); 48×48 stone buttons, gap 10 |

**Craft tab** (padding 26, gap 16):
1. Arena 552×400, built from layers (well, band, star, inner, plinth):
   - the 5 ability sockets are **squares** 56×56 (`slot5_*`, user 2026-11-03: "the earlier squares were good") at radius 100 (inside the octagon; the band outline stays whole), angles −90 / −18 / 54 / 126 / 198;
   - every grafted socket shows its newest donor as a **nested small rune circle** (the earlier table, user 2026-11-03) at radius 158: abilities as square boxes, the picked one lit, its own grafts as smaller circles further out; the socket badge keeps the total;
   - the host rune is 64 px on the plinth;
   - ability icons are 24 px in the family tint, with small dark name tags inward (side sockets: under the socket);
   - grafts: the nested donor circle above, linked to its socket by a 2 px #E2B26A line over a dark groove;
   - while dragging, valid sockets use `socket8_valid` and locked ones use `socket8_locked`.
2. Recipe line: coloured keywords.
3. Craft (gold, with mana fee) 384 + Cancel (stone) 156, gap 12.
4. Runes: 8×3 slots of 58, gap 8.
5. Armory: "4 / 12" plus two labelled rows, Towers and Passives (6 slots each).

**Merchant tab** (castle; padding 26, gap 14):
1. Header: shop icon, merchant name, restock note.
2. Towers: 3×2 `Card / Tower`, gap 12.
3. Packs: 4 × `Pack`.
4. Runes: 13 × `Card / Rune` in rows of 7.

**Traveling merchant:**
- header "leaves in N waves";
- tower contracts (epic / legendary with rolled stats);
- packs (large / mega);
- footnote.

**Pack ritual:**
- dim 72%;
- title "<Kind> Pack" plus "<Quality> · <Size> · choose N of M";
- the opened pack with a broken seal;
- cards ×1.3 in a row, gap 44, each with a "fits …" line;
- the selected card gets `Overlay / Selected`;
- legendary: `vfx8_rays` behind it, slowly rotating;
- Keep <name> (gold) and Keep nothing (stone).

## 6. Motion

| Moment | Motion |
|---|---|
| Ritual | seal cracks 0.3 s; cards rise one by one, 0.12 s apart; flips: common tap, rare chime, epic hum, legendary tremble 0.2 s + gold dust + slow bell + rays |
| Arena idle | band 1 turn / 120 s, octagram −1 turn / 90 s, inner 1 turn / 60 s; key runes cross-fade to a new letter every 4–7 s, staggered |
| Graft link | `vfx8_spark` travels along the link, 0.8 s, repeating while the graft is fresh |
| Craft | donor runes pulled to the centre (0.35 s, ease-in) + `vfx8_spark` burst |
| Purchase | `vfx8_spark` flies with a short `vfx8_trail` to the target slot or tab (0.45 s) |
