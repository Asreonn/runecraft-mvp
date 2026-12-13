# Duet hand-off: open requests + 13 Dec playtest list (2026-12-13)

Branch `duet-requests-2026-12-13`, cut from `design-decisions-2026-12-11` (merge 91872ae2), re-merged with it at
ec9ec0af (merge c012e1f2), so it merges back with no conflicts. **Start with `DUET_APPLY_GUIDE_2026-12-13.md`**: the
map of every Duet delivery, what is already in the game and how to wire the rest.
Covers every Duet-addressed item in `production/duet/DUET_REQUESTS.md` (requests 3-25) and
`production/duet/TODO_DUET.md` (13 Dec playtest redraws). **Game code is untouched**: wiring,
portrait renders and video capture stay with the Claude/Codex integration loop.

All 2D parts are factory outputs: `assets/ui/f2d/<id>/<state>.png` + `@2x`, entries in
`assets/ui/f2d/manifest.json` (`size`, `content_rect`, `sha256`, and `margins` for nine-slices).
Existing manifest ids are byte-identical to the base (checked: 0 changed ids). Generators:
`tools/asset_factory_2d/exporters/duet_sizes.py` (native seat sizes from existing art) and
`exporters/duet_parts.py` (parametric SVG parts), both called from `exporters/runtime.py publish()`.
Previews and mockups: `docs/reports/duet_requests_2026-12-13/previews/`.

## Conventions for wiring

- **Glyph states** (`icon.*`, `glyph.*`, tree glyphs) are cropped tight to the ink; centre them in the seat.
- **Render states** (`render.*`) keep the whole source canvas, so they drop into the same rect the code
  draws the 256/112/160 px source into today. Card renders (`render.chest_card`, `render.structure_card`)
  are the sampled rect at 1:1 for the measured seat.
- A state named `default_<N>` is the same art at N px; `default` is the most used seat.
- Nine-slices carry `margins` (l,t,r,b) and the content inset in the table below.

## DUET_REQUESTS.md

| # | Request | Delivered |
|---|---|---|
| 1, 2 | resolved / superseded earlier | nothing to do |
| 3 | price/cost glyphs 15/16/18/40 | `glyph.mana`, `glyph.mana_stone`, … `default_15/16/40` (default 18) |
| 4 | rune renders 48 | `render.rune48` `<family>_g<1-5>` (whole canvas) |
| 5 | grade strips 44×21 … 89×43 | `hudv3.grade_strip` `g<1-5>` (44×21) and `g<1-5>_<57|72|79|89>`; replaces `rune/card__grade-beads__g*` |
| 6 | structure stage 210 | `render.structure210` one state per structure kind |
| 7 | run-end / account resource glyphs 18-72 | `glyph.krp`, `glyph.enemy`, resource glyph sizes, `render.krp72`, faith sigil seats |
| 8 | drag-hint chip | `hudv3.chip` `ok`/`bad`, 48×27 nine-slice, margins (10,9,10,9) |
| 9 | hammer/scales/skull/castle 22 | `icon.ui.{hammer,scales,skull}` `default_22`, `icon.ui.castle` `default_18` (the castle-HP seat measured in code is 18 px, not 22) |
| 10 | runestone resources 84 | `render.resource84` |
| 11 | KRP medallion 64 | `render.krp64` `medallion` |
| 12 | play/gear 18 | `icon.ui.{play,gear}` `default_18` |
| 13 | meta emblem 132 | `render.emblem132` (+ `render.emblem54`, `render.emblem26`) |
| 14 | number box | `hudv3.number_box` `accent/neutral/muted`, 64×64 nine-slice, margins 16 |
| 15 | supporter glyph sources | 14 specs `tools/asset_factory_2d/icons/ui/tw_support_*.json`, published 48 + seats |
| 16 | caravan chest cards | `render.chest_card` `supply/merchant/sealed` at 114 px high |
| 17 | structure choice cards | `render.structure_card` `cave/altar/caravan/tribe/seraph` |
| 18 | orphan one-x ability glyphs | `icon.ability.{backflow,push,wave}` removed |
| 19 | 96 px portrait twins have no caller | **open: asrin decides keep or drop** (nothing deleted) |
| 20 | account plaque / wordmark | verified earlier, nothing to do |
| 21 | ability glyphs for craft pips | `icon.ability.*` `default_10/9/8` (16/14/12 px seats) |
| 22 | corner socket rune + plus | `icon.ui.plus` whole-canvas 36, rune seats in `render.rune*` |
| 23 | Grace / Spec stone glyphs | tree glyph states 10/12/16/22 + `render.emblem26` centre |
| 24 | craft arena backing | closed: the graft view no longer draws `craft_circle` |
| 25 | compact craft socket frames + seated runes | `hudv3.craft_socket` `host_70`, `open_44/46`, `locked_42`; `render.rune44/28/27` |

## TODO_DUET.md (13 Dec playtest)

**"Bir kamp düştü" panel (v2, 13 Dec after playtest note "güzel değil sıkıntılı").** Supersedes the first
pass (`hudv3.rarity_mark` stays published but is no longer used here: it still had a stud row). Mockups
`duet_requests_2026-12-13/relic_v2/relic_v2_camp.png` (camp: common / epic selected / rare, belt 3/5) and
`relic_v2_fortress.png` (fortress: rare / legendary hovered / epic, belt 5/5 with `artifact_slots_full`), drawn by
`relic_v2/relic_screen.py` from the real relic names, texts and icons. New parts:

- `hudv3.title_plate` `victory` / `danger`: 360×64 nine-slice, margins (72,16,72,16), content (76,10,76,10).
  The end caps sit inside the margins, so the plate grows with the title and never squashes them (replaces the
  squashed `meta__title-banner`). Title: `director_camp_fell`, Nunito 900 30 px, ink #1C1C20.
- `hudv3.relic_card` `common/rare/epic/legendary`: 120×168 nine-slice, margins 22 all round, content 16. Rim and
  corner keystones in the rarity colour, body warms to the rarity at the top. Proposed card size 268×392
  (today 212×330); the replace step keeps 150×236. Replaces `rune/panel__card__normal`.
- `hudv3.relic_card` `selected`: same nine-slice, laid 8 px outside the card (cyan outline + soft glow). Hover = the
  same at half alpha. The selected card lifts 14 px; the other two drop to 62 % brightness.
- `hudv3.relic_crest` `<rarity>`: 96×40, centred on the top rim (top at card y −34 at 1.5×). Rank shows in its
  shape, not in dots: plain gem, short wings (rare), long wings + glow (epic), crown + glow (legendary).
- `hudv3.relic_socket` `<rarity>`: 128×128 pointy-top hexagon, drawn at 150 px, top 36 px into the card; the icon
  (`icon.artifact.<id>` @2x, tinted bone #F4ECDC, 84 px, soft shadow) sits on top. Replaces `relic_socket.gd` +
  the `card__grade-beads` row (both go).
- Card layout top to bottom: crest, socket, name (uppercase, Nunito 900 21, rarity colour mixed 35 % toward ink;
  common = ink), description in `hudv3.well` (keyword_text colours, numbers #F2C14E, 17 px shrinking to 12),
  hotkey cap `hudv3.key` 34×32 at the bottom rim (`active` when selected) with 1-3.
- Behind each card `hudv3.loot_glow` `card_<rarity>`: none for common, stronger by rank and when selected.
- Under the cards: `hudv3.button` primary (Take, dimmed until a card is picked) and secondary (Leave), 176×48,
  a key hint line, then the relic belt row (`hudv3.relic_slot` r_<rarity> / default at 52 px with icons, "n / 5",
  red + `artifact_slots_full` when full). The belt row is a proposal: today the Craft panel opens beside the screen
  for it.
- Polish pass (13 Dec, "Eser seçimi bir tık daha iyi olabilir"), mockups redrawn:
  - `hudv3.relic_halo` `<rarity>`: 220×220, engraved hex rings + spokes + soft radial light, drawn at 236 px
    centred behind the socket. Gives the socket a setting instead of floating on the card.
  - `hudv3.relic_rule` `<rarity>`: 160×12 tapered rule with a centre gem, drawn 170×13 under the name; the
    description well starts 21 px below it. Description text now 18 px.
  - Selected card: scale 1.05 and lift 18 px (was lift 14), inner rarity light behind the icon, icon pure white.
    Hovered: lift 8 px. The other cards: scale 0.97 and dimmed. Each card gets a soft floor shadow.
  - Icon 88 px, tinted bone moved 14 % toward the rarity colour (white when selected).
  - Subtitle flanked by thin gold lines with diamond ends.
  - Belt row: the next empty slot shows a ghost of the picked relic (rarity slot + glow + icon at 60 %), so the
    player sees where it goes before pressing Take.
- The world behind stays visible: blur + #0A0B12 at 80 % + vignette.
- Strings: the subtitle is new (proposed `relic_reward_line` = "{archetype} yenildi · bir eser seç ya da ayrıl").
  The boss screen today shows `artifact_offer_line`, which names "Bırak" while the button says "Ayrıl".

**Loading screen (v2, 13 Dec after playtest note "looks unrelated to the game").** Scene
`production/duet/loading/loading_diorama.blend` (script `diorama.py`) is now built only from assets the game
already loads, seen the way the game sees them: orthographic camera, pitch 45°, yaw 45° (camera index 0), the
game's sun direction/colour and blue ambient, filmic. A cloud-edged island (the game's flat fog slab, top
1.35, with border cubes) holds `props/v2/castle5` on the right, the `camp4_*` camp on camp_ground tiles on the
left, the road with a river and bridge between them, `deco_tree_*` / rocks / bushes, five tower bodies at
VIEW_SCALE 0.72 and a wave of enemies on the road at the game's unit scale. The camera pans ±1.2 m along
screen-right over frames 1-240 (sine), so the clip loops ping-pong. Still `assets/ui/loading/loading_bg_1920x1080.png`
(frame 120, 64 samples). UI on top: `hudv3.load_plate` (760×200 nine-slice, margins 40,36,40,36), `hudv3.load_title`
(640×120 wordmark, Cinzel), `hudv3.load_bar` `track`/`fill` (320×22 nine-slice, margins 11,10,11,10) and
`glint` (48×22, slides along the fill). Render the video from the .blend (Cycles, 1920×1080, frames 1-240).
Mockup `previews/mock_loading.png`.

**Castle letter icons.** Glyphs `icon.ui.letter_{city,trade,military,rune,temple,mine,blood,merchants}`
(`default_18/22`) and the row badge `hudv3.letter_badge` `<group>_ordinary` (parchment, ink glyph) /
`<group>_risky` (red wax seal, bone glyph), 30×30.

**Next-wave enemies.** `render.enemy32` (21 kinds, whole canvas, same framing as enemy 44/72) in `hudv3.cell`,
with `hudv3.count_badge` `default/elite/boss` (22×16 nine-slice, margins 7,6,7,6) at the bottom-right.
Mockup `previews/mock_hud.png`.

**Faith tree.** `hudv3.faith_node` `<shape>_<state>`: shapes small 50, notable 62, mechanic 62, keystone 78,
trunk 104 (canvas = side + 2·glow margin: 6, keystone 13, trunk 10); states locked/available/owned/maxed.
`hudv3.faith_edge` locked/available/owned (32×12, tile along Line2D, `TEXTURE_MODE_TILE`),
`hudv3.faith_rank` empty/filled/max (10×10), `hudv3.faith_bg` 1280×720. Mockup `previews/mock_faith.png`.
Redrawn 13 Dec in the approved Dec 11 tree look (round 9, `duet_ui_polish_2026-12-11/mock9_skill_tree.png`):
octagon stones with a dark groove, pale collar (#C9C3D0, #35394E when locked) and inner well #232534; inner
rim gold #F2C14E when owned, cyan #7FE3F0 when available; keystone ring #C9A35A; maxed adds a second gold line;
mechanic stones carry a cyan gem on the collar. Edges are grooved strips, gold / cyan / #363B52. The background
is the round 9 well (#14151E, cool glow above, warm glow below). Ids, sizes and states are unchanged.

**Faith tree, whole (13 Dec, "treenin kendisini yap dosyalardan okuyup").** `duet_requests_2026-12-13/faith_tree/`:
`faith_tree_full.py` reads `data/meta/faith_tree_v1.json` (154 stones, their positions, edges, ranks, costs, effects,
icons), `tr.json` (`ft_<ID>`, `ft_<ID>_desc`, `ft_*`) and the published parts, and draws the tree with
`faith_tree_view.gd`'s own geometry: world positions, SIDE per shape (trunk 104, rune root 84, rune mechanic 72,
keystone 78, notable/mechanic 62, small 50) × k = clamp(zoom·2, 0.42, 1.35), `_bezier` branches with the
16→5 depth taper, `fit_view()` zoom (0.239 at 1920×1080), soil line y 70. Look = round 9 (grooved gold / cyan /
slate branches with a soft gold glow, `hudv3.faith_node` stones, rank pips from `hudv3.faith_rank` on an arc,
icons tinted as the game tints them, names only where they fit, category plates at arm tips).
Outputs: `faith_tree_fit.png` (default whole view with the top bar), `faith_tree_zoom.png` (zoom 0.62, hover on
FIRE_K1 with the real `tooltip.rich` text: desc, Derece 3/5 · now/next, cost), `faith_tree_atlas.png` and
`faith_tree_atlas.svg` (every stone named; the SVG links the repo PNGs by relative path). Player state is an
example build. Category plate names with no string yet, proposed as `ft_arm_<arm>`: craft_left "Rün Zanaatı",
craft_right "Aşı ve Gövde", tw_marksman "Nişancı", tw_multi "Çoklu Hedef", tw_siege "Kuşatma", tw_special
"Özel Kuleler", tw_support "Destek" (family, axis, merchant and event plates reuse existing `ft_*` names).
`ui/faith_tree_view.gd` is not changed on this branch: porting is the integration loop's call; the script is the
reference for every colour and size.

**End-run button.** `hudv3.button_end_run` default/hover/pressed/disabled, 200×48 nine-slice, margins
(18,14,18,14), content (46,6,16,8); the left notch takes `icon.ui.end_run` `default_22`.

**Roads (all biomes).** New `path_*`, `path_straight_specks`, `river_*` and `bridge_crossing` GLBs for meadow
(`assets/tiles/`) and mountain/glacier/canyon/volcanic (`assets/tiles/biomes/<biome>/`), overwriting the old
files as drop-ins: same 2×2 m, 0.04 m voxels, heights (path -1, bank -1, water -3), openings on columns
12-37, same canonical masks and rotations, node name = tile name, material `vcol_matte`. Seam check
(`production/duet/roads/seams.py`) 0 problems. The bright yellow/blue edge lines came from light bank
bands and a light path rim; banks and verges are now darker and walls are shaded ×0.78. Water colours stay
inside the shader's own detection bands (checked per biome). New `TEXCOORD_0` for flow: U = metres along
the flow (straight toward +X; corner N edge → E edge; t/cross along N-S; branches from their edge inward;
end from S inward), V = 0..1 across. Generator `production/duet/roads/roadgen.py`.

**Enemy camp ground.** New `camp_ground_{inner,edge,corner,inner_corner}.glb` per biome, same tile format,
top at 0: `edge` has grass on S, `corner` grass on S and W (rounded), `inner_corner` a grass notch at SW.
Rotate like other tiles (CCW quarter turns). Per-structure plinths are for the integration loop to remove.

**Enemy path marker + camp exit.** `world.path_arrow` chevron/chevron_double/dot (64×64, white, points +X:
tint and rotate in code); `hudv3.camp_exit_badge` next/later/boss (40×48 pin, anchor = tip) with
`icon.ui.camp_exit` / `icon.ui.path_marker` glyphs (`default_18/24`).

**Skull overlap note.** Nothing to deliver: removing the old icon is code-side; `icon.ui.skull` 22 exists.

## Notes

- 8 factory tests (`test_batch_d` sigil sets, `test_batch_e` preview subtests) also fail on base 91872ae2.
- resvg and shapely are used by the factory build (resvg approved on Dec 11).
- TILE = 2.0 vs Duet 1-unit cells is still open; the road and camp tiles here use the game's own 2 m format.

## Appendix: every id/state added on this branch

| id | states | 1× size |
|---|---|---|
| `glyph.enemy` | 2: default, default_36 | 20×20, 36×36 |
| `glyph.krp` | 4: default, default_20, default_22, default_24 | 18×18, 20×20, 22×22, 24×24 |
| `glyph.mana` | 4: default, default_15, default_16, default_40 | 15×15, 16×16, 18×18, 40×40 |
| `glyph.mana_stone` | 4: default, default_15, default_16, default_40 | 15×15, 16×16, 18×18, 40×40 |
| `glyph.relic` | 1: default | 20×20 |
| `glyph.wave` | 2: default, default_22 | 20×20, 22×22 |
| `hudv3.button_end_run` | 4: default, disabled, hover, pressed | 200×48 |
| `hudv3.camp_exit_badge` | 3: boss, later, next | 40×48 |
| `hudv3.chip` | 2: bad, ok | 48×27 |
| `hudv3.count_badge` | 3: boss, default, elite | 22×16 |
| `hudv3.craft_socket` | 4: host_70, locked_42, open_44, open_46 | 42×42, 44×44, 46×46, 70×70 |
| `hudv3.faith_bg` | 1: default | 1280×720 |
| `hudv3.faith_edge` | 3: available, locked, owned | 32×12 |
| `hudv3.faith_node` | 20: keystone_available, keystone_locked, keystone_maxed, keystone_owned, mechanic_available, mechanic_locked, mechanic_maxed, mechanic_owned … (+12) | 62×62, 74×74, 104×104, 124×124 |
| `hudv3.faith_rank` | 3: empty, filled, max | 10×10 |
| `hudv3.grade_strip` | 25: g1, g1_57, g1_72, g1_79, g1_89, g2, g2_57, g2_72 … (+17) | 44×21, 57×27, 72×34, 79×38, 89×43 |
| `hudv3.letter_badge` | 16: blood_ordinary, blood_risky, city_ordinary, city_risky, merchants_ordinary, merchants_risky, military_ordinary, military_risky … (+8) | 30×30 |
| `hudv3.load_bar` | 3: fill, glint, track | 48×22, 320×22 |
| `hudv3.load_plate` | 1: default | 760×200 |
| `hudv3.load_title` | 1: default | 640×120 |
| `hudv3.number_box` | 3: accent, muted, neutral | 64×64 |
| `hudv3.rarity_mark` | 8: common, common_89, epic, epic_89, legendary, legendary_89, rare, rare_89 | 72×34, 89×43 |
| `icon.ability.aftershock` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.armor_shred` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.arterial_link` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.beetle_bite` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.bleed` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.brood` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.burn` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.chain` | 6: default_10, default_12, default_16, default_22, default_8, default_9 | 8×8, 9×9, 10×10, 12×12, 16×16, 22×22 |
| `icon.ability.chill` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.concussion` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.conductive` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.confluence` | 6: default_10, default_12, default_16, default_22, default_8, default_9 | 8×8, 9×9, 10×10, 12×12, 16×16, 22×22 |
| `icon.ability.contagion` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.corrosion` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.countercurrent` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.crystallize` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.dazzle` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.decompression` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.electric_hit` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.ember_splash` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.fire_hit` | 6: default_10, default_12, default_16, default_22, default_8, default_9 | 8×8, 9×9, 10×10, 12×12, 16×16, 22×22 |
| `icon.ability.fire_trail` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.fork_arc` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.fracture_line` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.fragments` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.freeze` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.frost_nova` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.golem_punch` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.ground_slam` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.harvest` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.heat_wave` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.heating_crater` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.hydrostatic_head` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.ice_hit` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.ice_shards` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.illuminate` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.intensity` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.intercept` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.lava_blob` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.lava_pool` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.light_beam` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.mana_echo` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.mana_mark` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.mana_siphon` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.meteor_area` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.meteor_fragments` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.meteor_shower` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.meteor_strike` | 6: default_10, default_12, default_16, default_22, default_8, default_9 | 8×8, 9×9, 10×10, 12×12, 16×16, 22×22 |
| `icon.ability.mother_hive` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.open_wound` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.overload` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.pierce` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.poison_tick` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.pressure_wave` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.prism` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.quake_step` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.resistant_toxin` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.rupture` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.splash` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.stone_hit` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.stone_skin` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.swarm_focus` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.swarm_relay` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.toxic_stack` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.vortex` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.water_hit` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.wet` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.wide_eruption` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.wind_hit` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.ability.wind_tunnel` | 3: default_10, default_8, default_9 | 8×8, 9×9, 10×10 |
| `icon.artifact.s01` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.camp_exit` | 3: default, default_18, default_24 | 18×18, 24×24, 48×48 |
| `icon.ui.castle` | 1: default_18 | 18×18 |
| `icon.ui.cl_sharpshooter` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.end_run` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.faith` | 2: default_18, default_52 | 18×18, 52×52 |
| `icon.ui.gear` | 5: default_10, default_12, default_16, default_18, default_22 | 10×10, 12×12, 16×16, 18×18, 22×22 |
| `icon.ui.hammer` | 1: default_22 | 22×22 |
| `icon.ui.letter_blood` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_city` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_merchants` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_military` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_mine` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_rune` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_temple` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.letter_trade` | 3: default, default_18, default_22 | 18×18, 22×22, 48×48 |
| `icon.ui.mana` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.path_marker` | 3: default, default_18, default_24 | 18×18, 24×24, 48×48 |
| `icon.ui.play` | 5: default_10, default_12, default_16, default_18, default_22 | 10×10, 12×12, 16×16, 18×18, 22×22 |
| `icon.ui.plus` | 1: default_36 | 36×36 |
| `icon.ui.scales` | 1: default_22 | 22×22 |
| `icon.ui.shop` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.skull` | 1: default_22 | 22×22 |
| `icon.ui.st_burn` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.st_slow` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tower` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_bell` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_current` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_disruptor` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_executioner` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_harvest` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_hunter` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_marker` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_piercer` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_prism` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_resonance` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_rhythm` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_ricochet` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_sentinel` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `icon.ui.tw_support_accumulator` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_annulus` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_constellation` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_core` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_crossing` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_director` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_horizon` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_pulse` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_resonator` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_sacrifice` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_threshold` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_tracker` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_twins` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_support_weaver` | 5: default, default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22, 48×48 |
| `icon.ui.tw_trapper` | 4: default_10, default_12, default_16, default_22 | 10×10, 12×12, 16×16, 22×22 |
| `render.chest_card` | 3: merchant, sealed, supply | 113×114, 115×114 |
| `render.emblem132` | 1: default | 132×132 |
| `render.emblem26` | 1: default | 26×26 |
| `render.emblem54` | 1: default | 54×54 |
| `render.enemy32` | 21: armadillo, boss, boss_escorted, boss_light, boss_normal, boss_warlord, brute, clockwright … (+13) | 32×32 |
| `render.krp64` | 1: medallion | 64×64 |
| `render.krp72` | 1: medallion | 72×72 |
| `render.resource84` | 2: mana, mana_stone | 84×84 |
| `render.rune10` | 14: blood_g1, electric_g1, fire_g1, golem_g1, hive_g1, ice_g1, light_g1, mana_g1 … (+6) | 10×10 |
| `render.rune12` | 14: blood_g1, electric_g1, fire_g1, golem_g1, hive_g1, ice_g1, light_g1, mana_g1 … (+6) | 12×12 |
| `render.rune16` | 14: blood_g1, electric_g1, fire_g1, golem_g1, hive_g1, ice_g1, light_g1, mana_g1 … (+6) | 16×16 |
| `render.rune22` | 14: blood_g1, electric_g1, fire_g1, golem_g1, hive_g1, ice_g1, light_g1, mana_g1 … (+6) | 22×22 |
| `render.rune27` | 70: blood_g1, blood_g2, blood_g3, blood_g4, blood_g5, electric_g1, electric_g2, electric_g3 … (+62) | 27×27 |
| `render.rune28` | 70: blood_g1, blood_g2, blood_g3, blood_g4, blood_g5, electric_g1, electric_g2, electric_g3 … (+62) | 28×28 |
| `render.rune34` | 70: blood_g1, blood_g2, blood_g3, blood_g4, blood_g5, electric_g1, electric_g2, electric_g3 … (+62) | 34×34 |
| `render.rune44` | 70: blood_g1, blood_g2, blood_g3, blood_g4, blood_g5, electric_g1, electric_g2, electric_g3 … (+62) | 44×44 |
| `render.rune48` | 70: blood_g1, blood_g2, blood_g3, blood_g4, blood_g5, electric_g1, electric_g2, electric_g3 … (+62) | 48×48 |
| `render.structure210` | 11: altar, caravan, cave, runestone, seraph, stall_castle, stall_gambler, stall_relic_dealer … (+3) | 210×210 |
| `render.structure_card` | 5: altar, caravan, cave, seraph, tribe | 153×175, 158×102, 159×125, 160×135, 162×147 |
| `world.path_arrow` | 3: chevron, chevron_double, dot | 64×64 |
| `hudv3.relic_card` | 5: common, epic, legendary, rare, selected | 120×168 |
| `hudv3.relic_crest` | 4: common, epic, legendary, rare | 96×40 |
| `hudv3.relic_halo` | 4: common, epic, legendary, rare | 220×220 |
| `hudv3.relic_rule` | 4: common, epic, legendary, rare | 160×12 |
| `hudv3.relic_socket` | 4: common, epic, legendary, rare | 128×128 |
| `hudv3.title_plate` | 2: danger, victory | 360×64 |
