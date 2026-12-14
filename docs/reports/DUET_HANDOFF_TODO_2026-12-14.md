# Duet hand-off: open items of TODO_DUET.md (2026-12-14)

Branch `duet-todo-2026-12-14`, cut from `design-decisions-2026-12-11` (12470169). Covers the "Açık kalan Duet işleri"
and "Hâlâ eski (Penpot dönemi) görsel kullanan yerler" lists in `production/duet/TODO_DUET.md` (section "Durum ve
kalanlar", 14 Dec). **Game code is untouched**: wiring stays with the Claude/Codex loop on the PC. Godot was not run
here (no Godot in the cloud container), so every item below still needs the in-game check.

All 2D parts are factory outputs: `assets/ui/f2d/<id>/<state>.png` + `@2x`, entries in
`assets/ui/f2d/manifest.json`. Existing manifest ids and states are byte-identical to the base (checked: only
`hudv3.count_badge` changed, and only by three added states). Generator: `tools/asset_factory_2d/exporters/duet_todo.py`
(parametric SVG), called from `exporters/runtime.py publish()` after `duet_parts`. Artifact icons are sigil specs in
`tools/asset_factory_2d/icons/sigil/artifact/v3_*.json`, auto-discovered by the registry.
Previews: `docs/reports/duet_todo_2026-12-14/previews/`; authoring scripts: `docs/reports/duet_todo_2026-12-14/scripts/`.

Same conventions as the 13 Dec hand-off: `default_<N>` is the same art at N px, `default` the most used seat; nine-
slices carry `margins` (l,t,r,b); glyph/icon states are cropped tight, render-like parts keep their whole canvas.

## 1. Craft table runic disc (request 24) — `hudv3.runic_disc`

Old `craft_circle.png` language (24 carved rune letters on a rim band, hexagram, inner ring, cyan studs), drawn at the
real seat instead of the 600 px PNG scaled down.

| State | Size | Use |
|---|---|---|
| `default` | 256 | r 128: craft wheel / `ui/rune_inspector_graph.gd:332` (it draws an ellipse of r = slot_r+10; use the 256 and the existing transform) |
| `default_220` | 220 | `ui/graft_ring.gd:416` |
| `default_250` | 250 | `ui/craft_ritual.gd:201` (stone) |
| `glyphs`, `glyphs_250` | 256, 250 | white letters + lines on transparent, for the ritual's tinted light pass (`ui/craft_ritual.gd:202` modulates it with the host colour) |

Preview: `previews/runic_disc.png` (old / new / glyph layer).

## 2. 37 rune artifact icons — `icon.artifact.v3_<id>`

Same 48-canvas sigil spec, carved-shadow style A and size range as the existing `icon.artifact.v3_*` set (lit layer +
half-opacity shade layer). Motif marks: power = burst star, range = far arrow, speed = motion strokes, area = arcs,
duration = hourglass. Ids: `v3_glacier_edge v3_tide_caller v3_deep_current v3_spring_rain v3_granite_fist v3_quarry
v3_slingstone v3_shattered_armor v3_sunstone v3_long_ray v3_glare v3_dawn_prayer v3_open_vein v3_blood_pact v3_heavy_star
v3_crater v3_far_sky v3_ember_fall v3_magma_heart v3_wide_caldera v3_restless_peak v3_scorch v3_bedrock v3_quake_line
v3_tireless v3_stinger v3_swarm_sky v3_busy_hive v3_crystal_lens v3_deep_mark v3_long_harvest v3_mana_spring
v3_wide_sight v3_gale v3_high_wind v3_eye_of_storm v3_tailwind`.

**Wiring:** data icon `"f2d:artifact.v3_<id>"` (same as e.g. `v3_fast_tick` in `data/artifacts_v3.json`).
Note: these 37 V3_* ids are **not** in `data/artifacts_v3.json` on this branch; they exist only as locale texts
(`artifact_V3_<ID>_name/_desc/_short` in `scripts/locale/{en,tr}.json`). TODO_DUET says they reuse an old icon; whoever
adds or generates their data entries sets the icon above. Preview: `previews/artifact_icons_37.png` (88 and 32 px).
Authoring: `scripts/icons14_artifact.py` (shapely; `iconlib.py` + `motifs.py` from the 11 Dec icon round).

## 3. Loading screen video loop — `assets/ui/loading/loading_loop.ogv`

1920×1080, 30 fps, 210 frames = 7.0 s, Ogg Theora q8 (12 MB), seamless (frame 211 would equal frame 1).
Camera: the diorama's game camera (orthographic, pitch 45°, ortho_scale 34) drifts on a slow ellipse in its own image
plane, 1.1 m side to side and 0.45 m up and down, one full turn per loop. Because an orthographic camera moving in its
own plane only shifts the image, one oversized plate was rendered at 2x (Cycles CPU, 96 samples, 4124×2396) and each
frame is a sub-pixel Lanczos crop of it: identical lighting in every frame, so the loop cannot flicker.
Script and settings: `production/duet/loading/loop_render.py` (`plate` mode used; `full` mode keys the camera and
renders every frame in Cycles if animated water or smoke is ever wanted). Re-encode command is in its docstring.
**Wiring** (TODO.md, Claude list): `VideoStreamPlayer` with `VideoStreamTheora`, `loop = true`, in
`ui/loading_screen.gd`, the existing `loading_bg_1920x1080.png` as the first-frame fallback. Preview:
`previews/loading_loop_f1_f105.jpg` (frames 1 and 105).

## 4. Next-wave count plate — `hudv3.count_badge` `default_tall`, `elite_tall`, `boss_tall`

22×18 (was 22×16), same look, nine-slice margins (7,7,7,7), content inset (5,2,5,2). Swap the state name where the
top bar draws the next-wave count. Preview: `previews/count_badge.png`.

## 5. Legacy Penpot art still loaded through `ui/skin.gd`

### New parts (no factory equivalent existed)

| Legacy key | New part | Size / states | Where |
|---|---|---|---|
| `tree_ring` (480) | `hudv3.tree_ring` | `default` 480, `default_320`; band centre line at 220/240 of the half size, so `rune_tree.gd:224`'s `d = rr*2*240/220` keeps working | `ui/rune_tree.gd:226` |
| `groove`, `groove_lit` (32) | `hudv3.groove` `default`, `lit` | 32×12, flat ends, stretched along the edge at 12 px tall (`margins` 4,0,4,0 if drawn as a style box) | `ui/rune_tree.gd:252` |
| `node_active/empty/locked/selected` (**never exported**: the tree draws nothing today, which explains "Rün ağacı: runik çerçeve ve mekanik ikonları görünmüyor") | `hudv3.tree_node` `empty`, `active`, `selected`, `locked` | 48 (default), `_40`, `_32`; octagon socket with a dark round well where the code draws its gem / lock | `ui/rune_tree.gd:309` (node size 24–56: pick the nearest) |
| `badge_dark`, `badge_rune`, `badge8` | `hudv3.value_badge` `dark`, `rune`, `gold` | 16×16 nine-slice, margins (5,5,5,5), content (5,2,5,2); `W.badge` draws 16 px tall | `ui/widgets.gd:9`, `ui/slot.gd:210,234,236`, `ui/rune_tree.gd:298,351`, `ui/meta_menu.gd:419` |
| `vfx_glow` (128) | `hudv3.fx_glow` | `default` 128, `default_64`; white radial, tinted by the game | `ui/hud.gd:723`, `ui/craft_ritual.gd` |
| `vfx_spark` (128), `vfx8_spark` (32) | `hudv3.fx_spark` | `default` 32, `default_16`, `default_128`; white four-point star | `ui/rune_tree.gd:261` (drawn 10 px: use `_16`), `ui/hud.gd:722`, `ui/craft_ritual.gd:278,320` |
| `rune/pack__die__idle` (224), `die16` | `hudv3.die` | `default` 60, `default_128`; bone die, four pips round the gold rune diamond | `ui/card_v8.gd:292` (60), `ui/pack_stage.gd:344` (129×134 → `default_128`) |

Preview: `previews/legacy_parts.png`.

### Already covered by existing factory parts (map only, no new art)

| Legacy key | Use instead |
|---|---|
| `rune/slot__armory__empty` | `hudv3.tower_slot` `default` (48; slots are 48×48 in `hud_armory.gd`) |
| `rune/slot__locked` | `hudv3.tower_slot` `locked` |
| `rune/slot__inventory__empty` | `hudv3.rune_slot` `default` (rune tree draws it at node size ×1.28: `default_64`/`_84` for big nodes) |
| `rune/card__grade-beads__g*` | `hudv3.grade_strip` `g1`…`g5` (+ `_57/_72/_79/_89`) |
| `rune/panel__card__selected` | `hudv3.relic_card` `selected` |
| `chip_rune`, `chip_bad` | `hudv3.chip` `ok`, `bad` |
| `structure_*` | `render.structure210` / `render.structure72` / `render.structure_card` |
| `enemy_*` | `render.enemy72` / `render.enemy44` / `render.enemy32` |
| `rune/meta__emblem` | `render.emblem132` (`ui/meta_menu.gd:301` draws 132) |
| `rune/resource__icon__mana`, `__mana-stone` | `glyph.mana`, `glyph.mana_stone` (15/16/18/40) or `render.resource84` |
| `rune/resource__icon__relic` | `glyph.relic` |
| `rune/resource__icon__krp` | `glyph.krp` / `render.krp64` |
| `hud8_meta_panel` (and the other `hud8_*`/`panel8` keys `ui/skin.gd` RUNE_PANEL sends to the Penpot `rune/panel__hud*` PNGs) | `hudv3.frame` `default`/`gold`/`rune`/`deep` (120×120 nine-slice, margins 28) with `hudv3.header` for the title strip |
| `hud8_resources`, `hud8_wave` (RUNE_PANEL → Penpot `rune/panel__plaque`) | `plaque.resource` |
| `icon_ab_*`, `icon_cl_*`, `icon_tower`, `icon_enemy`, `icon_lock`, `icon_*` | already redirected by `ui/skin.gd` LEGACY_F2D / LEGACY_PREFIX to factory sigils |

## Checks done here

- Factory publish to `tests/artifacts/duet_todo`: 4940 files; my ids copied into `assets/ui/f2d` (45 new ids, 3 new
  states, 142 files); all other existing entries unchanged.
- Every new part rendered and compared side by side with the legacy PNG it replaces (previews above).
- Loading loop: no crop runs past the plate (edge means of frames 1/53/105/158 are scene colour, no black border).

## Not done here (needs the PC)

- Godot acceptance (`bash tests/run.sh`, `tests/rendered.sh`, `tools/import_check.sh`, `tools/verify_layout.py`) and
  the in-game look of every swap. Godot import of the new `.ogv`.
- The wiring itself (skin.gd map / call sites above, loading screen player, count plate state).
