# Duet — UI polish prompt (live components only)

> **Open requests (13 Dec 2026):** `production/duet/TODO_DUET.md` (user playtest: redraws) and
> `production/duet/DUET_REQUESTS.md` (assets missing from earlier Duet pushes). Do these first.

Claude, 11 December 2026. Reason: Duet was polishing UI pieces the game no longer shows. On 11 Dec the old UI was
removed from the repo (static reachability `tools/ui_reachability.py`, Muse audits rounds 7–8, Claude review): 127 old
asset files and the test-only UI scripts are gone. Paste everything below the line into Duet.

---

**Repo:** `https://github.com/Asreonn/runecraft-mvp`, branch **`design-decisions-2026-12-11`** (pull it fresh; do not
work from an older checkout or the `main` you cloned before 11 Dec). Godot 4.7, GL Compatibility.

**Task:** polish the UI components the player **actually sees in a run v3 game**. Polish only; no new screens, no
layout redesign, no mechanics. Read first, in this order: `docs/UI_RULES.md` (binding), the end of `docs/DECISIONS.md`
(newest sections last; binding), `docs/prompts/UI_COMPONENT_PROMPTS.md` (measured sizes, shared brief, states),
`tools/asset_factory_2d/design_system/tokens/*.tokens.json`, `assets/ui/f2d/manifest.json`.

**How art is made:** every UI texture comes from the RuneCraft 2D Factory (`tools/asset_factory_2d/`, JSON specs →
PNG, published into `assets/ui/f2d/<id>/` and listed in the manifest). Change the spec, rebuild, publish. Never draw
one-off art in GDScript or Python per screen, never add files under `assets/ui/` outside `f2d/`, never edit Penpot
exports. 1:1 pixels at 1080p; nine-slice with tiled centre/edges is the only resizing; no scale tweens.

**What is live — polish these (and only these):**

1. *Factory kit `hudv3.*`* (`assets/ui/f2d/hudv3.*`, built by `ui/hudv3_parts.gd`): `slab`, `well`, `band`, `lintel`,
   `keystone`, `awning`, `channel`, `button`, `key` (tabs), `tile` (98×134 card face), `card_back`, `cell`, `stage`,
   `portrait`, `beads`, `gem`, `price`, `threat`, `toast`, `sweep`, `switch`, `slider_track/fill/knob`,
   `medallion_castle/level/wave`, `boss_banner`, `boss_banner_compact`.
2. *Other factory families:* `icon.*` (monochrome glyphs, tinted in game), `bar.boss/castle/xp`, `badge.level`,
   `banner.wave`, `button.icon`, `button.start_wave`, `card.tower`, `chip.enemy_count`, `chip.label`, `plaque.*`,
   `portrait.*`, `render.*`, `row.*`, `stage.*`, `toast.*`, `tooltip.*`, `merchant.*`, `intro.*`, `coach.*`,
   `control.*`.
3. *Screens that show them (to capture and judge):* HUD core (`ui/hud.gd`, `hud_status.gd` top bars and boss
   banner, `hud_run_meta.gd` faith plaque, `hud_tower_card.gd` + `camp_inspector.gd` bottom-left card,
   `castle_bar.gd`), damage panel/report, tower Details modal, pause menu + settings, tooltips (`hud_tooltip.gd`,
   `keyword_text.gd`); craft (`hud_craft_page.gd`, `craft_table.gd` wheel, `arena_slot_v8.gd`, `graft_ring.gd`,
   `craft_graph_expanded.gd`, `craft_ritual.gd`, `slot.gd`); shop/rewards (`merchant_panel.gd` v3 bazaar,
   `offer_card.gd`, `rune_offer_v8.gd`, `card_v8.gd`, `pack_stage.gd`); structures (`structure_decision.gd`,
   `relic_reward.gd`, `reward_fly.gd`, `intro_card.gd`, `structure_tag.gd`, `rune_inspector.gd`); menus
   (`meta_menu.gd` v3 branch, `meta_keeper.gd`, `faith_tree_view.gd`); tutorial coach. File names with `_v8` are
   historical — their content is the current kit.

**Grade marks — the current ones (do not bring back any other):**
- Slots and sockets: the dark chamfered tab with Roman numeral I–V on the slot's lower lip, plus per-grade frame
  caps/rivets — `RuneIcon.draw_grade_beads` + `draw_grade_trim` in `ui/rune_icon.gd` (the function name is old; it
  draws the tab, approved by the user 9 Dec).
- Tower card portrait: factory `hudv3.beads` G1–G5 (`ui/hud_tower_card.gd`).
- Faith tree: rank beads around each knot (`ui/faith_tree_view.gd` `_draw_rank_beads`).

**Old — do not polish, restore, reference or recreate:**
- Deleted 11 Dec: `moss13–16_*`, `btn13_*`, `coin_*`, `gem15_*`, `medallion15_*`, `chest16_*`, `altar16`,
  `card13_backlight`, `merchant_sign`, old `slot*`/`rune/slot__*` frames, `passive*`, `rune/pack__*`, `rune/panel__*`,
  `seat*`, `ui/stone_decor.gd`, `ui/panel13_seams.json`, `ui/containers/auto_fit_grid.gd`, `responsive_root.gd`.
- Still in the repo but on their way out (leave them alone; Claude migrates them): Penpot bead strips
  `rune/card__grade-beads__g1..g5` (castle rune cards, relic/replace cards, boss relic cards), `body_like(UISkin.box…)`
  margin shims, the hidden `StructureAPI` container and `ui/rune_tree.gd`, `ui/meta_trees_view.gd` and the
  static-flag old menu branches, Penpot `assets/ui/*.png` loaded through `ui/skin.gd`.
- Classic/old-save paths (kept only so old saves load, not part of run v3): `ui/loading_screen.gd`, the classic half of
  `merchant_panel.gd` (old stock, `mint_offer.gd`, `pack_view.gd` tablets), `run_end.gd` HRP sections, face-down relic
  deal, receipt fallback in `structure_decision.gd`, `hud_status.gd` boss pip/skull, `hud_towers.open_bodies()`.
If a component you want to touch is not in the live list above, it is old: skip it and list it in your report.

**Rules that keep biting:** no helper sub-lines or advice text; selection is a border light, no yellow frame; no
keycap numbers 1-2-3; content ≥12 px inside borders, badges ≥10 px; nothing overlaps; Eczar only for titles
(≤22 px), Nunito for the rest; no drawn grid lines in gameplay; colours from the tokens only.

**Design authority:** Claude decides the look. Implement what `UI_COMPONENT_PROMPTS.md` and the tokens specify; where
they leave a visual question open, do not decide it — write it in the report with two options and a capture.

**Deliver:** a branch `duet-ui-polish-<date>` off `design-decisions-2026-12-11` (no push to `main`); per component a
before/after capture at 1920×1080 in the real game screen (not a contact sheet alone), the changed factory specs and
published PNGs + manifest, and `docs/reports/DUET_UI_POLISH_<date>.md` (component → what changed → capture path; open
visual questions; skipped old components). Checks that must stay green: `bash tests/run.sh -- --only f2d`
(manifest: every listed file exists), `python3 tools/verify_layout.py` (0 errors), `bash tools/import_check.sh`.
Do not touch gameplay code, data balance, saves or `TODO.md`.
