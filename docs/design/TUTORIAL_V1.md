# Tutorial V1 and first-sighting introductions (Claude design, 2026-12-02)

User request (2026-12-02, TR): a Tutorial button opens a scripted map and scene with its own starting mana/stones;
the player is shown exactly what to click, with narration, step by step: how the game works, what they can do, what
to watch, what the indicators mean. The first time each enemy type appears, the camera zooms to it; whatever the
player holds goes back to its inventory, an open structure panel closes, and a cinematic name + short description
appears beside the enemy. After the scripted part the player plays the rest of a much shorter world freely. The same
cinematic introduction is used for structures and towers.

Status: **design decision** (Claude). Implementers follow it exactly and report open visual questions.
Rules that still apply: `docs/UI_RULES.md` (1:1 scale, no overlaps, one component set, Eczar titles / Nunito text,
factory art only), no screen dim behind centre panels, camera pitch 45° and diagonal yaws, no tactical pause.
The tutorial is the one place where explanatory text is wanted (the "no explainer text" rule is for normal panels).

## 1. Generic UI components (new, from the 2D Factory)

All new art is a JSON spec under `tools/asset_factory_2d/components/coach/` and `…/intro/`, rendered at native size
with the existing tokens (granite, lightstone, gold-metal, red-stone, ink, bone, cyan). Nine-slice frames are tiled,
never stretched. Motion uses `ui/ui_motion.gd` timings (no scale tweens on art; move/fade/opacity only).

### 1.1 `coach.frame` — "click here" highlight for a UI element
- Four gold-metal L-brackets (arm 18 px, thickness 4 px, ink 1 px outline) at the target rect's corners, outset 8 px.
- Between the brackets a 2 px cyan line at 55 % opacity forms the full rectangle (selection language = border
  highlight, no fill, no yellow frame).
- Motion: brackets breathe outwards 0 → 4 px and back, 1.1 s ease-in-out loop; cyan line opacity 0.35 ↔ 0.7.
- Nothing else on screen dims or changes. Only one frame at a time.

### 1.2 `coach.pointer` — the arrow
- A 36×44 gold-metal chevron arrow with an ink outline and a lightstone bevel on its upper face, pointing at the
  target; placed outside the target on the side with the most free space (prefer above, then left/right, then
  below), 10 px gap to the frame.
- Motion: bobs 6 px along its axis, 0.8 s loop.

### 1.3 `coach.ground` — world target marker
For world targets (a build cell, a road, a camp, the castle, a structure): a ground ring drawn by the VFX layer
(display only): gold ring radius = target footprint + 0.3 tile, 0.12 tile wide, plus four short cyan ticks rotating
slowly (6 s/turn). The `coach.pointer` floats 1.6 tiles above the target in screen space, pointing down.

### 1.4 `panel.narrator` — the narration panel
- Granite panel, 600×168 at 1920×1080 (native-size growth on bigger screens per UI rules), anchored bottom-centre,
  24 px above the bottom edge; it must never overlap the bottom-left tower card or other HUD groups — if the centre is
  too narrow it docks right of the tower card.
- Left: an 88 px `slot.rune` socket with the mana G5 render (the castle's voice; same emblem as the main menu).
- Right column, 12 px padding: title (Eczar 22, gold) · body (Nunito 17, bone, max 2 lines ≈ 150 characters; keywords
  through `ui/keyword_text.gd` so Mana/Stones/Wet etc. get their usual colour) · bottom row: step pips (8 px
  lightstone dots, current = gold, max 10 per chapter; a chapter label "2/5" in Nunito 14 when there are more) on
  the left, on the right `hudv3.button` secondary small "Skip tutorial" and, for info steps only, primary "Next"
  (Enter/Space also advance). Action steps show no Next button; the panel shows a small cyan "▸" before the title
  while waiting for the action.
- Motion: slides up 24 px + fades in 0.25 s on step change; the body text appears at once (no typewriter).

### 1.5 `intro.card` + letterbox — the cinematic introduction
> **Update (DECISIONS):** structure introductions use a world-anchored panel (`ui/structure_tag.gd`), not the letterbox card below; enemy/tower intros pause and wait. Watchtower/forge have no own models — portraits match the world stand-ins.
- Letterbox: two ink bars (opacity 0.92) of 64 px at 1080 p slide in from top/bottom in 0.35 s and out in 0.3 s. The
  HUD groups fade to 0 while the bars are in (they come back on exit); the narrator panel hides during an intro.
- Card (beside the subject, on the side with more screen room, vertically centred on the subject, 40 px gap):
  - lintel band 360×52: red-stone (enemies, same gradient as `lintel.defeat`), gold-metal (towers, as
    `lintel.victory`), lightstone (structures); name in Eczar 28 (bone on red/lightstone ink, ink on gold);
  - below, a granite body 360×~120: a 72 px portrait (enemy portrait frame from `card.enemy` with the enemy's
    ortho render; tower body render from `assets/ui/bodies/`; structure render) and to its right a role chip
    (`chip.label`, e.g. "Fast · Fragile", "Supporter", "Merchant") and 1–2 lines of Nunito 16 description
    (≤ 110 characters, the new `intro_<kind>_line` keys; plain verbs, what it does and what the player should do);
  - a 2 px gold leader line from the card edge to the subject's screen position, ending in a 6 px dot.
- Motion: card slides 32 px from the subject side + fades in 0.3 s after the camera arrives; leaves with a fade 0.2 s.

## 2. First-sighting introductions (normal game and tutorial)

`scripts/intro_director.gd` (display-only presentation, gameplay state untouched).
- **Enemies:** the first time an enemy kind (normal, fast, brute, mage, shielded, support, champion/boss) becomes
  visible to the player (inside revealed area) in this account → intro. **Structures:** the first discovery of each
  structure kind and of each merchant archetype → intro. **Towers:** the first placement of each tower body → intro.
- Seen sets live in the account (`account.data.seen_intros {enemies, structures, bodies}`), so each intro plays once
  per account. Settings → Gameplay: "Introductions" (default on). The tutorial always plays them (its own seen set).
- Sequence (one at a time, queued; ≥ 0.6 s gap):
  1. Return whatever the player holds (drag of a rune, body or item) to the slot it came from; close the structure
     decision, merchant, camp inspector, rune inspector and craft overlays. A pending structure decision is not lost:
     it stays pending and can be reopened by clicking the structure. A reward / reveal / receipt modal is never closed:
     the intro waits until it is closed (and never starts during camp resolution) — revised 2026-12-02 after review.
  2. Cinematic hold: the simulation runs at ×0.12 of its current speed and player input is ignored (camera included)
     until the intro ends. This is presentation, not a tactical pause: the player cannot act during it, it lasts
     ≤ 3.7 s and is skippable, and happens once per kind per account (decision recorded in DECISIONS).
  3. Camera: remember target/size/yaw; `camera_rig.focus(subject, close size ≈ 7 tiles)` with the rig's own smoothing,
     following a moving enemy; yaw does not change.
  4. Letterbox in, card in. Ends after 3.4 s, or on click / Space / Esc (any of them ends it; Esc during the tutorial
     never skips the tutorial).
  5. Letterbox and card out, camera back to the remembered target/size, speed restored, HUD back.

## 3. Tutorial mode

### 3.1 Entry and world
- Main menu nav column: **Tutorial** button (lightstone, same as New run) directly under New run. On a fresh account
  (no settled runs) it shows the `badge` dot until the tutorial was finished or skipped once.
- Starting the tutorial never touches a saved run (no overwrite prompt needed): it is a separate run kind with run id
  prefix `tutorial-`; it is not autosaved, credits no XP, does not lock the Specialization tree, and exiting returns to
  the main menu. Grace/Specialization effects of the account do NOT apply (fixed, reproducible tutorial).
- World: opt-in generator modifier `campaign.run.modifiers.tutorial = 1` (saves without it are unaffected); fixed seed
  chosen by the implementer from candidates where a runestone and a traveling merchant lie within the first scout
  radius of the castle on the tutorial road side; the seed is stored in `data/tutorial_v1.json`.
- Short campaign: one map, 6 waves, 3 camps — an outpost (2 attacks) on road A, a camp (3 attacks) on road B,
  an outpost on road C revealed later; parallel attacks only from wave 5. Normal director rules otherwise (hidden
  future schedule, next-wave direction preview, camp inspection, first-leak rout).
- Start resources: 200 mana, 30 stones (data, provisional — enough for steps 7–10 plus one spare body and rune).
  Unlocks: exactly a fresh account's starting families, grades and bodies (data copy, independent of the real account).

### 3.2 Script (`data/tutorial_v1.json`, steps in order; texts EN/TR `tut_<id>_title` / `tut_<id>_body`)
Each step: `{id, chapter, target, advance, allow}`. `target` = a UI anchor id or a world target; `advance` = `"next"`
or an event `{event, match}` taken from the run-log event stream (`scripts/run_log.gd add()` emits a signal even when
logging is off); `allow` = the actions `game.gate()` lets through during the step (everything else shows the narrator
hint "Not yet — follow the marked step" as a toast and does nothing). The wave countdown does not run during
scripted steps (manual wave start is already the rule).

| # | id | chapter | target | advance | teaches |
|---|---|---|---|---|---|
| 1 | welcome | Basics | castle (world) | next | the castle; if its HP reaches 0 the run ends |
| 2 | castle_hp | Basics | castle HP bar (UI) | next | castle HP indicator, heavy damage from champions |
| 3 | camera | Basics | — | event camera_moved + camera_zoomed | drag / scroll / Q-E |
| 4 | resources | Basics | mana + stone plaques (UI) | next | Mana buys runes, Stones buy tower bodies; mana comes from kills, no passive mana |
| 5 | next_wave | Threats | next-wave direction preview (world + UI) | next | where the next attack comes from; later waves are hidden |
| 6 | camp | Threats | the discovered camp (world) | event camp_inspected | camps, attacks left, champion on the last attack |
| 7 | buy_body | Towers | castle shop body offer (UI) | event buy_body | tower bodies cost stones; price rises per body bought |
| 8 | place | Towers | a marked build cell beside road A (world) | event build/place | placing a tower; range ring |
| 9 | buy_rune | Runes | castle shop fire rune (UI) | event buy_rune | runes cost mana |
| 10 | socket | Runes | the new tower's socket (UI) | event socket | a tower attacks with its rune |
| 11 | start_wave | Waves | start-wave button (UI) | event wave_start | waves start only when you press; combat is automatic, you watch |
| 12 | (intro: normal enemy plays here automatically) | | | | |
| 13 | wave_done | Waves | mana plaque (UI) | event wave_end | kills paid mana |
| 14 | combine | Crafting | two identical runes in the inventory (UI) | event combine | two same runes → one rune one grade higher |
| 15 | graft | Crafting | craft table host + donor (UI) | event craft | grafting adds a donor's ability to a host |
| 16 | scout | Exploring | fog edge toward the runestone (world) | event structure discovered | exploring reveals structures and merchants (intro plays) |
| 17 | structure | Exploring | the runestone (world) | event structure (decision taken) | structures offer choices |
| 18 | second_front | Threats | road B preview (world) | event build/place | several roads attack; spread or specialise |
| 19 | champion | Threats | champion portrait in the wave band (UI) | next | stop champions: a leak hits hard and the camp flees without reward |
| 20 | free_play | — | — | next | "The rest of this land is yours." — narrator hides; free play to the end of wave 6 |

During free play the narrator panel is hidden; first-sighting intros still play; the run-end screen shows a tutorial
variant (title "Tutorial complete" / defeat) with Main menu and New run buttons, no Holy Rune Pieces / XP section.

### 3.3 UI anchor registry
`ui/hud.gd` exposes `anchor_rect(id) -> Rect2` for stable ids (castle_hp, mana, stones, wave_start, wave_band,
next_wave_preview, shop_body, shop_rune, inventory_slot:<i>, tower_socket, craft_host, craft_donor, camp_inspector,
…), so steps never hard-code node paths. World targets resolve through the game (castle, camp:<id>, cell:x,y,
road:<id>, structure:<poi>).

## 4. Acceptance
Godot tests: step engine (advance on the right events only, gating, skip), intro director (holds/returns items,
closes panels without losing decisions, camera restored, speed restored, once per kind, settings toggle), tutorial
world flag (other saves unchanged, short schedule 6 waves / 3 camps), account untouched by the tutorial (no XP, no
Specialization lock, no autosave). GPU captures (Claude): every coach step, an enemy / structure / tower intro at
1920×1080 and 2560×1440, EN and TR.

## 5. Visual revision v2 (Claude, 2026-12-03, user: "more distinctive and fitting the game's UI aesthetic")

The v1 pieces were correct but read as thin, generic overlays. v2 builds every tutorial piece from the game's own
material language (granite, lightstone, gold metal, cyan rune light, keystones, rune channel) so it looks like part of
the HUD kit. Factory specs only; native pixel sizes; nine-slice tiled; no scale tweens.

### 5.1 `coach.frame` v2 — runic corner frame
- Corners: 26×26 gold-metal L pieces, 6 px thick, lightstone bevel on the outer edge (1 px highlight), ink 1 px outline,
  and a 10×10 cyan gem stud at the outer corner (the same gem as the `banner.wave` keystones).
- Edges between corners: a 3 px rune channel — ink groove with a cyan inlay whose opacity breathes 0.45 ↔ 0.9 (1.2 s),
  small carved glyph ticks every 24 px.
- A soft cyan halo 6 px outside the frame at 25 % opacity (the only glow; nothing else on screen dims).
- Motion: corners breathe outward 0 → 3 px; the four gems glint in turn (0.15 s stagger).

### 5.2 `coach.pointer` v2 — rune arrowhead
- 44×56 gold-metal arrowhead in the banner style: lightstone bevel, ink outline, a cyan rune gem inset at its base.
- Motion: bobs 6 px along its axis (0.8 s) with a short trail of 3 ghost copies at 25 / 15 / 8 % opacity.

### 5.3 `coach.ground` v2 — runic seal in the world
- A ground decal like the craft altar seal: an outer gold ring with 18 carved glyph ticks rotating slowly (8 s/turn),
  an inner thin cyan ring, and a cyan core glow pulsing (1.4 s). Radius = target footprint + 0.4 tile.
- A soft additive light pillar (cyan → transparent, 2.5 tiles tall, toon VFX style) so the target reads at far zoom.
- The `coach.pointer` floats above the pillar top, pointing down.

### 5.4 `panel.narrator` v2 — a proper modal
- Full modal dressing per UI_RULES §3: granite with the rune channel border, corner studs and side pips.
- Emblem: a gold-metal octagon medallion r 44 (same family as the wave medallion) holding the mana G5 render with a
  cyan halo, replacing the plain rune slot.
- Title Eczar 22 gold sits in the channel gap. Step progress = rune pips: small lightstone diamonds; done = gold,
  current = lit cyan gem. While waiting for the player's action, a small cyan rune glyph turns slowly beside the
  title (replaces the "▸").
- Buttons unchanged (`hudv3.button` secondary "Skip tutorial", primary "Next").

### 5.5 Intro card + letterbox
- Lintel gets the `banner.wave` keystones with cyan gems at both ends; the letterbox bars get a 2 px gold rune-channel
  line on their inner edge.
