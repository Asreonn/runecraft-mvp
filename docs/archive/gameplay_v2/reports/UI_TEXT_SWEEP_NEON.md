> ARCHIVED 2026-12-11: moved from `docs/gameplay_v2/reports/UI_TEXT_SWEEP_NEON.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# UI-TEXT-SWEEP — Changes & Audit Classification

## 1. Audit Calibration & Headless Test

- **`tools/ui_text_audit.gd`** (calibrated):
  - Computes real glyph ink bounds (`_glyph_band`) from `Font.get_ascent`, `Font.get_descent`, `Font.get_height`, character descenders/diacritics, and horizontal/vertical alignment rather than raw control boxes.
  - Respects `clip_contents` / `ScrollContainer` ancestor clip rects (eliminating scrolled-out false positives).
  - Skips `ui_motion_exit` fade-out echoes and ancestor `modulate.a < 0.05`.
  - `_visible_frame()` ignores invisible `StyleBoxEmpty` or transparent zero-border containers (`MerchantHeaderWell`, `PackOption0`, locked craft labels).
  - Clamps wrapped `RichTextLabel` and `Label` widths to available width and checks unscrollable vertical clipping (`get_content_height() > avail_h`).
  - Checks button text against inner stylebox content rect, checks `OUT_OF_PANEL` for buttons overflowing their bar (`TreesView` `FIT`), and checks sibling button frame overlaps (`RemoveRuneBtn × TowerSellBtn`).
  - Skips tooltip-vs-HUD pairs (while keeping **tooltip-vs-tooltip** pairs to catch nested keyword collisions), skips different-`CanvasLayer` / behind-modal pairs, and skips intentional drop-shadow duplicate labels (`<= 3.5 px` offset).
- **`tests/test_ui_text_audit.gd`** (new, 36/36 checks):
  - Audits main HUD states headlessly in both `en` and `tr`: Craft + Tower Card + Wave Medallion (wave 25/30) + Resources Plaque (`100 064` / `99 992`), craft graph label collision audit, Merchant tab, Settings/Menu modal, Graft Choice Ring, Locked Drag Hint + Tooltip bounds/non-overlap, Combine Drag Hint `CostPill`, 3-level Nested Alt Keyword Tooltips, and `TreesView` at `1080×1920`.
  - Includes a detector self-test proving `TEXT_OVERFLOW`, `OUT_OF_PANEL`, `TEXT_TIGHT`, and `TEXT_OVERLAP` are all actively caught.

---

## 2. Findings Classification (`finding → real / false → fix`)

### Real Bugs Fixed

| # | Finding | Screenshots | Classification | Fix |
|---|---|---|---|---|
| 1 | Tower name crammed into bottom of silver plate (`IŞIKBOYNUZ`, `BRIGHTHORN`, `FIRTINAYURT`, `GÜNEŞSIRT`) | `ui-1920x1080-tr/01_v8_craft.png`, `09_tower_card_world.png`, `14_v8_ritual.png`, `ui-1920x1080-en/01_v8_craft.png` | **REAL** | `ui/hud_tower_card.gd`: reparented `class_label` inside `_lintel` (`36 px` tall), centered horizontally/vertically with `-2 px` Eczar baseline lift, `18 px` side padding, auto-fit `18→12 px`. |
| 2 | `RemoveRuneBtn` (`"Remove rune"`) overlaps `TowerSellBtn` (`"Sell · 3"`) in EN | `ui-1920x1080-en/01_v8_craft.png` | **REAL** | `ui/hud_tower_card.gd`: replaced hardcoded button rects with `TowerActionsRow` `HBoxContainer` (`16..344`, `y=229`, `h=39`, `separation=6`), balanced stretch ratios, `10 px` button horizontal margins, auto-fit `14→12 px`, localized refresh on `details_btn`/`remove_btn`. |
| 3 | `TowerStats2Col` stat value boxes (`"0"`, `"1.15"`, `"4.0"`) overlap row stride (`28 px > 26 px`) | `01_v8_craft.png` (EN/TR) | **REAL** (box crowding) | `ui/hud_tower_card.gd`: set `key` `font_size=16`, `value` `font_size=18` (`min_h <= 26 px`) vertically centered cleanly in each `26 px` row. |
| 4 | Wave medallion `"25"` overlaps / crowds `"/ 30"` | `ui-1440x1080-tr/19_inspect_enemy_crowd_end.png`, `ui-1920x1080-tr/22_decision_cave.png` | **REAL** | `ui/hud_status.gd`: shifted `wave_lbl` to `y=12, font_size=30` and `wave_total` to `y=61, h=18, font_size=13` with vertical centering for crisp separation inside the octagon. |
| 5 | Resource plaque numbers (`"99 999"`, `"100 064"`, `"99 992"`) exceed `24 px` well height (`26 > 24`) and mana box (`30..150`) overlaps rate box (`130..212`) | `01_v8_craft.png`, `19_inspect_enemy_crowd_end.png` | **REAL** | `ui/hud_status.gd`: set counter `font_size=16` (`<= 24 px` well), `rate` `font_size=13`, disjoint rects (`mana` `28..136`, `rate` `138..212`). |
| 6 | Top-right tab hotkey badges (`C` / `B`) had inverted colors (pale-on-gold `C`, dark-on-dark `B`) and `TabCaption` (`40..150`) overlapped `HotkeyBadge` (`140..166`) | `01_v8_craft.png`, `03_shop.png` (all captures) | **REAL** | `ui/hud.gd`: fixed `set_panel_collapsed()` line 558 to use `color.ink.800` on active gold and `color.stone.300` on dark stone; set disjoint rects (`TabCaption` `38..142`, `HotkeyBadge` `144..168`). |
| 7 | Red `"Kilitli — G4 seviyesinde açılır"` drag-hint caption ran out of craft panel and sat underneath the tooltip | `ui-1920x1080-tr/08_drag_locked.png` | **REAL** | Moved hint rendering out of layer-0 `ui/drag_preview.gd` into `DragHintChip` (`PanelContainer`) on `hud.tip_layer` (`z_index=20`), clamped inside `RightPanel` (and viewport) and nudged clear of `hud.tip`. Also marked `RightPanel` with `tip_anchor=true` and aligned `hud_tooltip.gd` Y to the hovered slot while placing X beside `RightPanel` (also fixes `02_tooltip.png` and `07_graft_ring.png` tooltips covering the craft altar). |
| 8 | Combine / craft mana fee display unobvious or low contrast (`CRAFT` disabled pill `#3A3640` on `#67626D`; combine drag hint had plain text with no mana icon/pill; graft ring fee muted grey) | `01_v8_craft.png`, `07_graft_ring.png`, `08_drag_locked.png` | **REAL** | `ui/rune_ui.gd`: extracted shared `make_cost_pill` / `style_cost_pill` (`28 px` tall, `Vector4(10,3,10,3)` padding, clear high-contrast gold / dark-slate / unaffordable crimson tones). `ui/craft_table.gd` & `ui/craft_graph_expanded.gd`: pass unaffordable state; show projected graft fee while `GraftRing` is open. `ui/graft_ring.gd`: highlight `pick_fee` in bright mana blue and update craft button `CostPill` on hover/select. `ui/hud.gd`, `ui/slot.gd`, `ui/hud_craft_page.gd`: combine drag-hint embeds the real `CostPill` with mana icon + fee (red if unaffordable); click-to-combine hover tooltip also displays bold mana fee. |
| 9 | Craft altar ability label `"Ateş İzi"` / `"Fire Trail"` covered on the left by locked `G4` hex socket (`"teş İzi"` / `"e Trail"`); tight chip padding on ability plates and `ExpandDepthBadge` | `ui-1920x1080-tr/01_v8_craft.png`, `ui-1920x1080-en/01_v8_craft.png` | **REAL** | `ui/craft_graph_layout.gd`: expanded obstacle-avoiding candidate set (tangential + 8-way offsets + edge fallbacks) and raised collision penalty so labels find zero-overlap positions. `ui/craft_table.gd`: raised all ability label plates above all ability sockets in Z-order; increased plate padding (`Vector4(9,3,9,3)`, `h=24`) and `_expand_badge` padding (`Vector4(7,3,7,3)`). |
| 10 | Graft ring 2-line status caption (`RecipeV8`) vertically clipped (`need_h=36, have_h=24`) | Caught by calibrated audit on `07_graft_ring` state | **REAL** | `ui/craft_table.gd`: increased `status` height from `24 px` to `38 px` (`y = ROW_Y - 42`). |
| 11 | Nested Alt keyword popups ping-ponged right onto parent `"Yanma"` tooltip (two texts rendered over each other) | `ui-1920x1080-tr/06_alt_nested_keywords.png` | **REAL** | `ui/hud_tooltip.gd`: `_place_nested()` now checks all previously placed panels (`[hud.tip] + nested[0..index-1]`), continues in the parent's direction (preferring left from right-half tips), and selects the minimum-overlap (0-overlap) candidate. Named `TooltipLayer`, `TooltipPanel`, `TooltipNested_*`. |
| 12 | `TreesView` top bar `FIT` button clipped half off the right edge at `1080×1920` | `ui-1080x1920-en/38_meta_menu_grace.png` | **REAL** | `ui/meta_trees_view.gd`: added responsive `_layout_top()` compacting bar separation, XP bar width, fonts, and button min widths below `1280 px` (and guarded `_titles()` / `_layout_top()` against tiny/out-of-tree rects). |
| 13 | Artifact replace card description (`Founding Hammer`: `"First tower on each map attacks ×1.1 as fast"`) clipped bottom line `"fast"` | `ui-1440x1080-en/35_decision_replace_end.png` | **REAL** | `ui/structure_decision.gd`: `_desc_well()` now shrinks down to `9 px`, adds BBCode/RichTextLabel height slack (`+4 px`), and allocates full inner well height before centering. |
| 14 | `PackFrame` title (`Eczar 30` in `44 px` box) overlapped subtitle box (`counter` at `y=66`) | `ui-1920x1080-tr/14_v8_ritual.png` | **REAL** (box overlap) | `ui/pack_stage.gd`: tuned `title_label` (`font_size=26`, `y=18..60`) and `counter` (`font_size=18`, `y=64..92`) with vertical centering. |
| 15 | Live bottom toast stayed wide when right panel opened/closed | Caught by calibrated audit in `test_ui_text_audit.gd` | **REAL** | `ui/hud.gd`: refit `status._fit_toast_width()` whenever `_fit_panel()` or `set_panel_collapsed()` changes right-panel state. |

### False Positives Resolved by Audit Calibration

| Finding in raw `text_audit.txt` | Screenshots Verified | Why False Positive |
|---|---|---|
| `OUT_OF_PANEL` / `TEXT_OVERLAP` on wrapped `RichTextLabel` (`9772×1016`, `DecisionOption0..7`, `Plaque/@RichTextLabel`) | `02_tooltip.png`, `10_inspector.png`, `33_decision_replace.png`, `34_decision_keeper.png` | Old `_text_width()` did not clamp width when `RichTextLabel.autowrap_mode != AUTOWRAP_OFF`. |
| `TEXT_TIGHT` on `MerchantHeaderWell` (`TitleSlide`, `MerchantTimer`, `gap=0`) | `03_shop.png`, `13_v8_merchant.png` | `MerchantHeaderWell` uses `StyleBoxEmpty` (invisible container); title and timer have clean visual breathing room. |
| `TEXT_TIGHT` on `Tab_craft`/`Tab_shop` `TabCaption` (`gap=3`) | `01_v8_craft.png`, `03_shop.png` | Measured full Eczar line box (`38 px` inside `44 px` key) instead of real glyph cap height (`~15 px`, `~14 px` visual clearance). |
| `TEXT_TIGHT` on craft locked `G4`/`G5` labels (`StyleBoxEmpty`) | `01_v8_craft.png` | Locked labels have `StyleBoxEmpty` (no drawn box). Also gave `24 px` height and clean spacing in `craft_table.gd`. |
| `OUT_OF_PANEL` on `PackOption0..3/Fits` (`"fits any rune"`) | `14_v8_ritual.png` | `PackOption0..3` buttons use `StyleBoxEmpty`; `Fits` is intentionally positioned below the tile inside `PackFrame`. |
| `OUT_OF_PANEL` on `RUNECRAFT` (`47 > 44`) and `TEXT_TIGHT` on `ACCOUNT & PROFILE` | `37_meta_menu_account.png` | Eczar all-caps glyph ink fits comfortably inside the `44 px` lintel with zero clipping. |
| `TEXT_TIGHT` on small decision pills (`+0`, `16`, `160`, `300`, `FREE`, `1 RANDOM CURSE`) | `22_decision_cave.png`, `23_decision_altar.png`, `26_decision_tribe.png`, `30_decision_reveal.png`, `34_decision_keeper.png` | Line box headroom made `gap=2..4` on `24–28 px` pills where actual glyph ink has `6–8 px` visual clearance. |
| `TEXT_OVERLAP` on scrolled-out `ScrollContainer` children (`InspectorBody "2160 / 3000" × "Brute"`, `DecisionStory` / `IncomingRelic` vs `PanelTitle` / `WaveMedallion`) | `19_inspect_enemy_crowd_end.png`, `24_decision_altar_end.png`, `35_decision_replace_end.png` | Old audit ignored `ScrollContainer` / `clip_contents` clipping. |
| `TEXT_OVERLAP` on `MenuModal` / `SettingsWell` over `CastleBar "20"` | `04_menu.png`, `05_menu_modal.png` | Modal lives on `menu_layer` (layer 80) with scrim over the HUD layer (layer 10). |

---

## 3. Open Design Decision Reported for Claude

- **Top HUD horizontal budget at `1440×1080` and `1080×1920` (portrait)** (`ui-1440x1080-tr/19_inspect_enemy_crowd_end.png`, `ui-1080x1920-tr/01_v8_craft.png`):
  - Because `UI_RULES.md §1` enforces 1:1 scale at viewport height `>= 1080`, the three fixed-width top bands (`ResourcesPlaqueV8` ending at `x=352`, `WavePlaque` `700 px` wide, and `TopKeys` `472 px + 24 px` right margin = `496 px`) require `352 + 700 + 496 = 1,548 px` minimum width.
  - At `1440×1080`, `WavePlaque` overlaps the left edge of `TopKeys` by `~126 px`. At `1080×1920`, `WavePlaque` overlaps both `ResourcesPlaqueV8` (clipping `"99 999"` and covering `"+2,0/sn"`) and `TopKeys`, and `Start wave` is clipped by `RightPanel`.
  - Fixing this requires a design decision (e.g. a compact WavePlaque band variant from the 2D factory, or a two-row top HUD layout below `1580 px` width), which belongs to Claude per `AGENTS.md` / `TASK.md`. Left untouched rather than inventing layout/art.

---

## 4. Verification & Acceptance Totals

All headless tests ran inside `work/ui_text_sweep/repo/` under `flock .../work/locks/godot.lock timeout 1200 nice -n 10`:

- **Headless Godot test suite (`tests/run.sh`)** across all **193** `tests/test_*.gd` files (split into 3 batches because `test_crafting_v4_130_matrix.gd` alone takes `529 s`):
  - Batch 1 (`test_altar_blessing.gd` .. `test_grace_slots.gd`, 67 files): **13,049 / 13,049 passed** (0 failures, 0 script errors).
  - Batch 2 (`test_graft_everywhere.gd` .. `test_skill_tree_layout.gd`, 63 files): **9,312 / 9,312 passed** (0 failures; fixed `!is_inside_tree()` error in `meta_trees_view.gd` caught in log and re-verified cleanly; 1 pre-existing `%` format log in untouched `test_skill_tree_layout.gd:57`).
  - Batch 3 (`test_spawn_mix.gd` .. `test_world_render_audit.gd`, 63 files): **11,575 / 11,588 passed** — the 12 failures are pre-existing `original VFX source retained for before frame` checks in `tests/fixtures/visual_world.gd:31` because `production/` is not copied into `work/ui_text_sweep/repo/`, plus 1 self-test check in `test_ui_text_audit.gd` immediately fixed and re-verified below.
  - Final targeted verification (`test_meta_account`, `test_meta_level_ui`, `test_meta_unlocks`, `test_run_meta_ui`, `test_ui_text_audit`): **327 / 327 passed**, exit code `0`, 0 errors (`test_ui_text_audit.gd`: **36 / 36 passed**).
  - **Total non-`production/` checks passed: 33,937 / 33,937 (0 regressions).**
- **Layout check (`tools/verify_layout.py`)**:
  - Direct run stops at `production/specs/asset_manifest.json` (`FileNotFoundError`) because `production/` is excluded from the `work/ui_text_sweep/repo/` work copy.
  - Code-level checks verified directly against `repo/`: **0 missing `res://` references**, **0 stale old layout paths**.
- **GPU suite (`tests/rendered.sh`)**: not run (headless-only environment per `TASK.md`; ready for Claude's GPU re-run and visual review).