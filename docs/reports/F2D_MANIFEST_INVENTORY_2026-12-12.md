# F2D factory manifest inventory — 2026-12-12 (round 5)

Every entry of `assets/ui/f2d/manifest.json` accounted for: a runtime caller (with the
dynamic expansion that reaches it) or an explicit no-caller disposition. Sources:
`assets/ui/f2d/manifest.json` (audit round 5: **347 ids**, 0 missing files, 0 one-x size
mismatches), the round input `asset_index.txt` f2d section (lines 657–3389), and call-site tracing
in `ui/f2d.gd`, `ui/f2d_controls.gd`, `ui/skin.gd`, `ui/hudv3_parts.gd`,
`scripts/vfx/status_skin.gd` and `data/` (NEXT item 5).

## Reconciliation

- Index ids (unique directories under `assets/ui/f2d/`): **350**.
- Minus 3 one-x-only orphan PNGs with no `@2x` sibling and no manifest entry (the manifest
  test requires 1x+2x per entry and passes; the audit's no-literal list also omits them):
  `icon.ability.backflow`, `icon.ability.push`, `icon.ability.wave` (`asset_index.txt:1431,1536,1559`).
  All three are migrated names shadowed by `ui/skin.gd:68-69` redirects
  (`backflow→decompression`, `push→hydrostatic_head`, `wave→pressure_wave`). See the Duet handoff request 18.
- **Manifest ids: 347 = 284 used (incl. partial-state use) + 1 size-only (`toast`) + 62 no-caller-found.**

Dispositions below: USED = reachable at runtime from `ui/`/`scripts/`/`data/`; factory-spec,
preview, doc and test-only references do not count as used.

## The nine audit UNKNOWN strings are not factory ids

| string | verdict | evidence |
|---|---|---|
| `button.primary_text` | UI colour-token key | `ui/f2d_controls.gd:27` default arg → `Tokens.color()` `:38`; key in `data/ui/ui_tokens_v1.json` |
| `tooltip.body` | typography-token key | `Tokens.font("tooltip.body")`: `ui/hud_tooltip.gd:75,79`, `ui/structure_decision.gd:1086`, `ui/tower_details.gd:111` |
| `control.resisted` | combat-stats counter key | `scripts/combat_statuses.gd:560,575` |
| `merchant.inspect` | spec-effect id (UM02) + stat counter | `scripts/merchants.gd:653,757` |
| `merchant.narrow_specialty` | spec-effect id/params (UM14) | `scripts/merchant_offers.gd:56,59,64,84,87` |
| `merchant.offer_tag` | spec-effect id (UM06) + stat counter | `scripts/merchants.gd:732,776` |
| `merchant.price_memory` | spec-effect id/params (UM01) + stat counter | `scripts/merchants.gd:642,788,797` |
| `merchant.reroll` | combat-stats counter only | `scripts/merchants.gd:724` |
| `merchant.see_missing` | spec-effect id/params (UM10) | `scripts/merchant_offers.gd:56,63` |

None passes through `F2D.tex/box` (`ui/f2d.gd:16,30`).

## Expansion paths traced (shared by the rows below)

- `F2D.tex/box(id, state)` — `ui/f2d.gd:16,30`; `F2D.icon(set,name)` → `icon.<set>.<name>` `:53-56`; `icon_tight` `:78`.
- `UISkin.tex("f2d:<set>.<name>")` data branch — `ui/skin.gd:26-31`.
- `legacy_f2d()` — `ui/skin.gd:64-80`: fixed table (close/enemy/gear/lock/mana/play/shop/stone/tower,
  `pk_tower_any`, 4 ability renames) + prefixes `icon_ab_→ability.`, `icon_ar_→artifact.`,
  `icon_st_→ui.st_`, `icon_cl_→ui.cl_`, `icon_tw_→ui.tw_`, `icon_pa_→ui.pa_`. Only `icon_*` names reach it.
- `Parts` dynamic `"hudv3."+id` — `ui/hudv3_parts.gd:207-208` (medallions); `skin_button(id,state)` → `Kit.box`
  `ui/f2d_controls.gd:27-28`.
- Status icons: `scripts/vfx/status_skin.gd:32-34` FACTORY_ICONS → `:314` `icon_tight("ui",…)`.
- Ability icons: `data/rune_mechanics_v1.json` ability `"id"`s → `UISkin/V8.tex("icon_ab_"+id)`
  (`ui/graft_ring.gd:81`, `ui/craft_table.gd:203`, `ui/rune_inspector_graph.gd:436`, `ui/craft_graph_expanded.gd:367`).
- Artifact icons: `data/artifacts_v1.json` `"icon":"icon_ar_…"` and `data/artifacts_v3.json`
  `"icon":"f2d:artifact.…"` (merged `scripts/artifacts.gd:24-27`) → `UISkin.tex(icon)` consumers.
- Body glyphs: `"icon":"icon_tw_<body>"` in `data/tower_bodies_v2.json` + `data/supporter_bodies_v1.json`
  → `ui/rune_icon.gd:296,330`. Class glyphs: `data/towers_v1.json` class keys → `"icon_cl_"+class`
  (`ui/hud_tower_card.gd:252`, `ui/damage_report.gd:156`).

## Pre-hudv3, coach, intro, misc (per id)

| id | states (1x) | size | disposition |
|---|---|---|---|
| badge.level | default | 58×58 | NO — replaced by medallion_level + PolyProgress (`ui/hud_run_meta.gd:54-56`) |
| banner.wave | default | 252×64 | NO — wave herald is `hudv3.band` (`ui/hud_status.gd:659`) |
| bar.boss | caps,default,fill | 640×66 | USED `ui/camp_inspector.gd:56-58` via `Meter.new("bar.boss")` (`ui/f2d_meter.gd:27-30`) |
| bar.castle | default,fill | 236×34 | NO — castle HP is `hudv3.medallion_castle` (`ui/castle_bar.gd:29`) |
| bar.xp | default,fill,gain | 264×40 | NO — XP is PolyProgress on the level medallion (`ui/hud_run_meta.gd:56`) |
| button.icon | 8 states | 38×38 | NO — real buttons use hudv3.key/button |
| button.start_wave | default | 220×44 | NO — Start uses hudv3.button primary (`ui/hud_status.gd:289`) |
| card.tower | 39 states | badges 40×40, beads 122×122, default 420×316, details/sell 178×44, halo 88×88, lintel 40×44 | USED (part): `badge_<family>`/`badge_neutral` + `halo_<family>`/`halo_neutral` (`ui/hud_tower_card.gd:45,47,97,248`), `lintel` box `:146`, `details` button `:186`. NO caller for states `beads1-5`, `default`, `sell` |
| chip.enemy_count | default | 74×68 | NO — next-wave cells use `hudv3.cell` (`ui/hud_status.gd:519`) |
| chip.label | default | 112×32 | USED `ui/intro_card.gd:64` |
| coach.action/.badge/.emblem/.frame/.frame_gem/.ground/.ground_core/.ground_inner/.halo/.line/.line_inlay/.narrator/.pillar/.pip/.pointer | 1 each (pip: active/default/done) | 8–600px | USED — tutorial: `ui/tutorial/narrator_panel.gd:25,29,34,99-100`, `ui/tutorial/coach_overlay.gd:81-87,117`, `ui/meta_menu.gd:325`; world: `scripts/vfx/coach_ground.gd:21-27` |
| control.speed | 28 states | 236×46 | NO — speed UI is the hudv3 tempo rail (`ui/hud_status.gd:162`, `ui/hudv3_parts.gd:115`) |
| intro.body/.dot/.letterbox/.line/.lintel/.portrait | 1 each (lintel: default/enemy/tower) | 2–360px | USED `ui/intro_card.gd:36-37,50,59,102,187,189`; also `ui/structure_tag.gd:31,47`, `ui/loading_screen.gd:51` |
| merchant.chest | 45 states `{artifact,rune,tower}_{small,big,mega}_{5 rarities}` | 48×40/56×44/64×48 | USED (1/45 states): only `tower_small_rare` (`ui/structure_decision.gd:1036`). Chest cards now use `render.chest56`; 44 states have no runtime caller (5 appear only in tests) |
| plaque.resource, plaque.wave | default | 380×60, 440×60 | NO — only the factory exporter (`tools/asset_factory_2d/exporters/runtime.py:28-29`) |
| row.stat | default | 376×2 | USED `ui/hud_tower_card.gd:174-176` (tiled leader) |
| stage.structure | default | 300×242 | NO — live stage is `hudv3.stage` + legacy `structure_<kind>` (`ui/structure_decision.gd:240,574`) |
| toast | default | 520×48 | SIZE-ONLY — `Kit.size("toast")` (`ui/hud_status.gd:224,588,623,642,649`); texture never loaded, live box is `hudv3.toast` |
| tooltip.rich | default | 380×126 | USED `Kit.box` in `ui/hud_tooltip.gd:61`, `ui/hud_run_meta.gd:85`, `ui/faith_tree_view.gd:133` |

## hudv3.* (49 ids)

USED (32 ids): `awning` (5 stall states, `ui/merchant_panel.gd:106,148`), `band` (`ui/hudv3_parts.gd:32,378`),
`boss_banner` + `boss_banner_compact` (Meter, `ui/hud_status.gd:305,338`), `button` (10 states via
`set_button_kind`, `ui/hudv3_parts.gd:301-305`), `card_back` (`ui/pack_stage.gd:258`), `card_tell` (5 rarities,
`ui/pack_stage.gd:531`), `cell` (boss/default, `ui/hud_status.gd:178,519`),
`channel` (`ui/hudv3_parts.gd:356`), `gem` (`ui/hud_status.gd:315,409`), `key` (`ui/hudv3_parts.gd:69-71`),
`loot_glow` (15 states; `card_common` unreachable — guarded `r≥1`, `ui/pack_stage.gd:500,524,727`,
`ui/merchant_panel.gd:1161`), `medallion_castle` (`ui/castle_bar.gd:29`), `medallion_level`
(`ui/hud_run_meta.gd:54`, `ui/meta_keeper.gd:89`), `medallion_wave` (`ui/hud_status.gd:207`),
`portrait` (`ui/hud_tower_card.gd:93`), `portrait_grade` g2–g5 (`ui/hud_tower_card.gd:249`),
`price` (`ui/card_v8.gd:145,456,474,485`), `slider_fill/slider_knob/slider_track` (`ui/settings_view.gd:323-332`),
`speed_groove` (`ui/hudv3_parts.gd:121,126`), `speed_knob` (default only; hover NO, `:141`),
`speed_seg` + `speed_stop` + `speed_track` (`ui/hudv3_parts.gd:69-71,96,159-163`),
`stage` (`ui/structure_decision.gd:240`), `sweep` (`ui/pack_stage.gd:582`), `switch` (6 states used,
`ui/settings_view.gd:311-315`), `threat` r1–r4+default (`scripts/world/front_markers.gd:24,170`),
`tile` 98×134 (default/hover/selected/sold, `ui/card_v8.gd:118,423,454` et al.), `well`
(`ui/hudv3_parts.gd:41` et al.).

USED (part, state-level): `rune_slot` — only `default`/`default_64` (`ui/card_v8.gd:333,343`,
`ui/camp_inspector.gd:403`); the other 19 states (g1–g5/locked × sizes) NO.
`tower_slot` — only `default` (`ui/structure_decision.gd:1849,1852`); other 13 states NO.
`toast` — 5 of 6 states (`blocked/gain/info/spent/warning`, `ui/hud_status.gd:572,606`); `default` never requested.

NO-CALLER-FOUND (14 ids): `altar` (craft draws `craft_circle`, `ui/craft_table.gd:836`), `divider`,
`frame`, `grade_tab`, `header`, `keystone` (dress studs removed; `tex_box.gd` keystones are procedural),
`lintel`, `recipe_row`, `relic_slot` (hex socket drawn procedurally in `ui/relic_socket.gd:39+`),
`rune_tint` (procedural tint), `section`, `slab`, `slot_light`, `tab` — plus the unused states above.
No literal or dynamic producer exists in `ui/`/`scripts/`/`data/` for these ids.

## icon.ability.* (73 index ids; 70 manifest)

All 1 state (`default`), 48×48. USED 70 — every name below is an ability `"id"` in
`data/rune_mechanics_v1.json`, expanded via the ability path above:
aftershock, armor_shred, arterial_link, beetle_bite, bleed, brood, burn, chain, chill, concussion,
conductive, confluence, contagion, corrosion, countercurrent, crystallize, dazzle, decompression,
electric_hit, ember_splash, fire_hit, fire_trail, fork_arc, fracture_line, fragments, freeze,
frost_nova, golem_punch, ground_slam, harvest, heat_wave, heating_crater, hydrostatic_head, ice_hit,
ice_shards, illuminate, intensity, intercept, lava_blob, lava_pool, light_beam, mana_echo, mana_mark,
mana_siphon, meteor_area, meteor_fragments, meteor_shower, meteor_strike, mother_hive, open_wound,
overload, pierce, poison_tick, pressure_wave, prism, quake_step, resistant_toxin, rupture, splash,
stone_hit, stone_skin, swarm_focus, swarm_relay, toxic_stack, vortex, water_hit, wet, wide_eruption,
wind_hit, wind_tunnel.
NOT in manifest (orphans, see reconciliation): backflow, push, wave.

## icon.artifact.* (71 ids)

All 1 state, 48×48, USED 71. `_tower` direct (`ui/structure_decision.gd:1055`);
v1 set (c01–c04, e01–e05, l01–l05, r01–r08, s01–s05) via `data/artifacts_v1.json` `"icon":"icon_ar_…"`;
v3 set (v3_bare_target, v3_blind_aim, v3_blood_moon, v3_boiling_lava, v3_bounce_master, v3_brittle_ice,
v3_deep_wound, v3_dock_master, v3_echo_arc, v3_fast_tick, v3_flood_bed, v3_grounding, v3_growing_field,
v3_heavy_hammer, v3_high_tower, v3_hot_ground, v3_master_grafter, v3_piercing_light, v3_poison_trail,
v3_queen_bee, v3_rock_breaker, v3_spoils, v3_star_rain, v3_steam, v3_stone_giant, v3_storm_cloud,
v3_wide_rings) and v3s set (v3s_ash_rite, v3s_blood_oath, v3s_crowd, v3s_crystal_heart, v3s_deep_root,
v3s_early_master, v3s_flame_chain, v3s_heights, v3s_ice_heart, v3s_meteor_caller, v3s_poison_master,
v3s_storm_seed, v3s_support_ring, v3s_three_oath, v3s_trader, v3s_wet_ground) via
`data/artifacts_v3.json` `"icon":"f2d:artifact.…"` (43 names verified 1:1 against the data file).

## icon.ui.* (105 ids, 48×48, 1 state)

USED 71: direct/key paths — arrow, bars, blocked, castle, chev_d, chev_l, chev_r, cross, crown, enemy,
expand, eye_off, eye_on, faith, gain, gear, gem, hammer, home, info, lock, mana, menu, play, plus,
refresh, save, scales, shop, skull, skull_badge, sound, spent, stone, tower, up, warn
(callers incl. `ui/hudv3_parts.gd:56` keys, `ui/hud_status.gd:597-609` NOTICE_ICON,
`ui/structure_decision.gd:1044-1068` semantic icons, `ui/settings_view.gd:41-42,349`,
`scripts/meta/tree_text.gd:11-14`, faith-tree `ui:<name>` refs);
class glyphs cl_focus, cl_nova, cl_sharpshooter, cl_siege, cl_trapper, cl_volley (`data/towers_v1.json`);
status glyphs st_blessed, st_blind, st_burn, st_charge, st_cold, st_lit, st_mana_mark, st_marching,
st_poison, st_shred, st_slow, st_stun, st_wet, st_bleed (`scripts/vfx/status_skin.gd:32-34`);
body glyphs tw_bell, tw_current, tw_disruptor, tw_executioner, tw_harvest, tw_hunter, tw_marker,
tw_piercer, tw_prism, tw_resonance, tw_rhythm, tw_ricochet, tw_sentinel, tw_trapper
(`data/tower_bodies_v2.json` + `data/supporter_bodies_v1.json` `"icon_tw_…"`).
Note: `icon.ui.tw_support_*` (request 15) does not exist in the manifest/index — the supporter
glyphs above reach `icon.ui.tw_<attacker>` only; supporter nodes fall back via the same `icon_tw_` path.

NO-CALLER-FOUND 34: book, camera, check (drawn sigil `ui/ui_primitives.gd:37`), chest (semantic path
loads `merchant.chest`), clock (drawn hourglass), coin, collapse, door (drawn sigil), down, filter,
fit (drawn), flag, heart, help, hourglass (drawn), key, left, load, map (semantic → home), minus (drawn),
mute, pa_echo + pa_harvest (only the `ui/skin.gd:72` prefix definition; no producer),
pause, pk_tower_any (only the `ui/skin.gd:67` definition; no producer), rank, right, scroll, sort,
st_stopped + st_slowed_fire (dead constant `scripts/tower.gd:3,491-496`, tests only), star, sword,
trash (drawn).

## portrait.* and render.* (13 ids)

| id | states | size | disposition |
|---|---|---|---|
| portrait.body | 28 bodies × g1–g5 = 140 | 96×96 | NO-CALLER — no `"portrait.body"` request in `ui/`/`scripts/`; runtime uses the 72px pair only. Factory-generated twin (`tools/asset_factory_2d/exporters/runtime.py:233-236`) |
| portrait.body72 | 140 | 72×72 | USED `Kit.tex("portrait.body72","%s_g%d")` — `ui/hud_tower_card.gd:242-256`, `ui/intro_card.gd:100,113-116`. Body set = 14 attackers (`data/tower_bodies_v2.json`) + 14 supporters (`data/supporter_bodies_v1.json`), grades 1–5: exact set match, no orphans either way |
| portrait.body_mask | 140 | 96×96 | NO-CALLER — same as portrait.body; used mask is `body_mask72` (`ui/hud_tower_card.gd:258` shader param) |
| portrait.body_mask72 | 140 | 72×72 | USED `ui/hud_tower_card.gd:258` |
| render.chest128 | 18 | 128×128 | USED (16/18): `ui/pack_stage.gd:409-416`; states `relic`, `warchest` unreachable |
| render.chest56 | 18 | 56×56 | USED (9/18): `ui/merchant_panel.gd:1046-1063,1120,1522`; plain kinds never emitted there |
| render.chest72 | 18 | 72×72 | USED (6/18): `ui/card_v8.gd:295-297` (tower + CHEST_BY_QUALITY) |
| render.enemy44 | 21 | 44×44 | USED (21/21) by `ui/hud_status.gd` and `ui/camp_inspector.gd` via the champion GLB in the wave data |
| render.enemy72 | 21 | 72×72 | USED by `ui/intro_card.gd` via `actor.portrait_id()` for live enemies, with a kind fallback for previews. All 21 keys are available. An intro only plays when triggered. |
| render.stall64 | 5 | 64×64 | USED (5/5): `ui/merchant_panel.gd:84-108,159` |
| render.stall72 | 5 | 72×72 | USED (3/5 named): `ui/intro_card.gd:119-124` (rune_trader, tower_architect, relic_dealer) |
| render.stall84 | 5 | 84×84 | NO-CALLER — no `stall84` reference in `ui/`/`scripts/`/`tests/` |
| render.structure72 | 5 | 72×72 | USED (5/5): `ui/intro_card.gd:128` (watchtower→runestone, forge→caravan aliases) |

## Findings for the loop / Duet (no asset changes made here)

1. Orphan one-x glyphs `icon.ability.{backflow,push,wave}`: no `@2x`, no manifest entry,
   shadowed by redirects — publish completely or remove (request 18).
2. 62 manifest ids have no runtime caller. Several are plausibly held for approved-but-unbuilt
   layouts (e.g. `hudv3.relic_slot`, `hudv3.rune_tint`, `hudv3.slot_light`, `hudv3.recipe_row`,
   `hudv3.tab`); none was deleted here — disposition only.
3. Published states with no current caller: `merchant.chest` 44/45 states, `hudv3.rune_slot`
   19/21 states, `hudv3.tower_slot` 13/14 states, `render.chest*` plain/size states,
   `portrait.body`/`body_mask` 96px twins (280 states). The 96px pair is still part of the current Duet model handoff.
4. Round 14 resolves the four champion portraits through `scripts/enemy_art.gd`. The gameplay kind stays `boss`.
   All 21 masters use Duet models. The 44 and 72 px states have corresponding 2× exports.
5. `toast` (520×48) is size-only; if the size ever changes, `hud_status.gd` follows the manifest — correct as-is.

## Round 8 re-check (2026-12-12 audit, no new Duet push)

- Manifest unchanged at **347 ids**, with 0 missing files and 0 one-x size mismatches. The round 8
  literal-reference scan found 81 candidates, including the nine non-factory strings identified above.
  Existing caller and unused-state dispositions still apply.
- Request 18 still open: `icon.ability.backflow` / `push` / `wave` remain one-x-only orphans
  (`asset_index.txt:1431,1536,1559`: 48×48, no `@2x`, no manifest entry), shadowed by the
  `ui/skin.gd` redirects. Publish completely or remove on Duet's next push.
- Request 19 still open: no `"portrait.body"` / `"portrait.body_mask"` (96×96) literal caller in
  `ui/` — runtime uses only `portrait.body72` / `portrait.body_mask72`
  (`ui/hud_tower_card.gd:256,258`, `ui/intro_card.gd:116`). The 96px pair stays in the handoff.
- Native-size requests 3–17 are still open. The manifest omits the `tw_support_`, `rune48` and
  `structure210` entries. The round 8 capture audit records the remaining scaled draws and legacy boxes.

## Round 9 merge re-check

- Duet `57a4f4ca` removes `hudv3.portrait_grade` and its four states. The merged manifest has **346 IDs**
  and **1,368 states**. All published file paths and both scale dimensions were checked.
- `hudv3.tower_slot/default_92` and `g1_92` through `g5_92` are drawn at native 92×92 by
  `ui/hud_tower_card.gd`. `locked_92` has no caller. The six other new frame states are exercised by
  `tests/test_hud_al.gd`. The previous `hudv3.portrait` well has no remaining runtime caller.
- Duet `cbf1b932` reuses the same ability glyph lookup in the root and nested Craft pips. The published
  48 px sources still need native draws for the pip seats. Requests 3–19 remain open.

## Round 10 re-check (2026-12-12 audit, no new Duet push)

- No commits since the round 9 merge in the supplied audit; the manifest is unchanged at **346 IDs**
  (79 factory ids referenced by code, 0 missing files, 0 size mismatches at 1×). The nine UNKNOWN strings
  in the audit are token/gameplay keys, not factory ids. Godot 43853/43853 and the 1920×1080 TR GPU UI
  suite 589/589 passed; import returned 0 and `verify_layout.py` 0 errors (loop-run totals, predating the
  round 10 code changes).
- Request 18 still open: `icon.ability.backflow` / `push` / `wave` remain one-x-only orphans
  (`asset_index.txt:1437,1542,1565`: 48×48 `default.png`, no `@2x`, no manifest entry), shadowed by the
  `ui/skin.gd` redirects. Publish completely or remove on Duet's next push.
- Request 19 still open: no `"portrait.body"` / `"portrait.body_mask"` (96×96) literal caller in
  `ui/`/`scripts/`/`tests/` (only the factory exporter); runtime uses only `portrait.body72` /
  `portrait.body_mask72` (`ui/hud_tower_card.gd:270-272`). The 96 px pair stays in the handoff.
- Requests 21–22 still open (no delivery this round): no native small-size `icon.ability.*` pip states
  in the manifest (all 48×48 `default`), and no `render.rune*` 34×34 / native 36×36 `icon.ui.plus`
  variant — the corner socket seats in `ui/hud_tower_card.gd:62,66` are already 34×34 / 36×36.
- Requests 3–17 unchanged (no native glyph/render deliveries in the manifest).

## Round 11 re-check

- No new Duet push since round 10 (audit: no commits since last round). The manifest is unchanged
  at **346 IDs** with 0 missing files and 0 size mismatches at 1×; 79 factory ids are referenced
  by code. The nine audit UNKNOWN strings remain the token/gameplay keys tabulated above
  (`button.primary_text`, `tooltip.body`, `control.resisted`, `merchant.*`) — none passes
  through `F2D.tex/box`, so none is a missing manifest id.
- No new state arrived to give a caller or an unused disposition: requests 3–17, 21 (`icon.ability.*`
  native pip states), 22 (`render.rune*` 34×34 / native 36×36 plus), 23 (native tree glyph seats)
  remain open as specified in `DUET_REQUESTS.md`. Request 24 now covers the retaining round
  footprint only. Decision 33 omits the bitmap on widened footprints in `ui/craft_table.gd`.
- Request 18 still open: `icon.ability.backflow` / `push` / `wave` remain one-x-only orphans
  (`asset_index.txt:1437,1542,1565`: 48×48 `default.png`, no `@2x`, no manifest entry), shadowed
  by the `ui/skin.gd` redirects. Publish complete pairs or remove the orphan output.
- Request 19 still open: no `"portrait.body"` / `"portrait.body_mask"` (96×96) literal caller in
  `ui/`/`scripts/`/`tests/` (only the factory exporter); the tower card uses `portrait.body72` /
  `portrait.body_mask72` and the intro uses `portrait.body72`. The 96 px pair stays in the handoff.
- The delivered `hudv3.tower_slot` `default_92` / `g1_92`–`g5_92` states remain wired at native
  92×92 around the 72×72 body (`ui/hud_tower_card.gd:105,261,270`); `locked_92` has no caller.

## Round 12 re-check

- No new Duet push since round 11 (audit: no commits since last round). The manifest is unchanged
  at **346 IDs** with 0 missing files and 0 size mismatches at 1×; 79 factory ids are referenced
  by code. The nine audit UNKNOWN strings remain the token/gameplay keys tabulated above
  (`button.primary_text`, `tooltip.body`, `control.resisted`, `merchant.*`) — none passes
  through `F2D.tex/box`, so none is a missing manifest id.
- No new state arrived to give a caller or an unused disposition: requests 3–17, 21 (`icon.ability.*`
  native pip glyphs, now specified at 10/9/8 px for the fixed 16/14/12 px seats of decision 34),
  22 (`render.rune*` 34×34 / native 36×36 plus), 23 (native tree glyphs, now specified per tier at
  10/16/22/12 px plus a 26 px centre emblem for decision 35) remain open as specified in
  `DUET_REQUESTS.md`. Request 24 is closed by decision 36 (no backing anywhere in compact Craft).
- Request 25 tracks the compact arena's legacy socket frames and seated rune renders.
  `ui/arena_slot_v8.gd` and `ui/rune_icon.gd` still sample those sources into smaller seats.
- Request 18 still open: `icon.ability.backflow` / `push` / `wave` remain one-x-only orphans
  (`asset_index.txt:1437,1542,1565`: 48×48 `default.png`, no `@2x`, no manifest entry), shadowed
  by the `ui/skin.gd` redirects. Publish complete pairs or remove the orphan output.
- Request 19 still open: no `"portrait.body"` / `"portrait.body_mask"` (96×96) literal caller in
  `ui/`/`scripts/`/`tests/` (only the factory exporter); the tower card uses `portrait.body72` /
  `portrait.body_mask72` and the intro uses `portrait.body72`. The 96 px pair stays in the handoff.
- The delivered `hudv3.tower_slot` `default_92` / `g1_92`–`g5_92` states remain wired at native
  92×92 around the 72×72 body; `locked_92` has no caller. Audit totals for the round:
  Godot 44111/44111, GPU UI 599/599 at 1920×1080 TR, import rc 0, `verify_layout.py` 0 errors.

## Round 13 re-check

- No new Duet push since round 12 (audit: no commits since last round). The manifest is unchanged
  at **346 IDs** with 0 missing files and 0 size mismatches at 1×. The audit found 79 literal
  candidates, including the nine UNKNOWN token/gameplay keys tabulated above
  (`button.primary_text`, `tooltip.body`, `control.resisted`, `merchant.*`) — none passes
  through `F2D.tex/box`, so none is a missing manifest id.
- No new state arrived to give a caller or an unused disposition: requests 3–17, 21 (`icon.ability.*`
  native pip glyphs at 10/9/8 px for the fixed 16/14/12 px seats of decision 34), 22 (`render.rune*`
  34×34 / native 36×36 plus), 23 (native tree glyphs per tier at 10/16/22/12 px plus the 26 px centre
  emblem for decision 35) and 25 (compact Craft socket frames and seated rune renders) remain open as
  specified in `DUET_REQUESTS.md`. Request 24 stays closed by decision 36 (no backing anywhere in
  compact Craft; `ui/craft_table.gd` draws no `craft_circle`).
- Request 18 still open: `icon.ability.backflow` / `push` / `wave` remain one-x-only orphans
  (`asset_index.txt:1437,1542,1565`: 48×48 `default.png`, no `@2x`, no manifest entry), shadowed
  by the `ui/skin.gd` redirects. Publish complete pairs or remove the orphan output.
- Request 19 still open: no `"portrait.body"` / `"portrait.body_mask"` (96×96) literal caller in
  `ui/`/`scripts/`/`tests/` (only the factory exporter); the tower card uses `portrait.body72` /
  `portrait.body_mask72` and the intro uses `portrait.body72`. The 96 px pair stays in the handoff.
- The delivered `hudv3.tower_slot` `default_92` / `g1_92`–`g5_92` states remain wired at native
  92×92 around the 72×72 body; `locked_92` has no caller. Audit totals for the round:
  Godot 44146/44146, GPU UI 599/599 at 1920×1080 TR, import rc 0, `verify_layout.py` 0 errors.
  The supplied GPU log tail records the round-12 host diagnostics (X11 bind conflict, Wayland
  broken pipe) after the passing checks; `tests/rendered.sh` now tags those in `diagnostics.log`
  and fails a run on an invalid-UID text-path fallback or any `SKIPPED` measurement.
