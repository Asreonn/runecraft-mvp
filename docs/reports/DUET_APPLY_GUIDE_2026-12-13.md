# Duet → game: what is what, and how to apply it (2026-12-13)

One page for the integration loop (Claude/Codex) and for asrin: every Duet delivery, where it lives, whether the
game already uses it, and the exact steps to wire what is still waiting. The detailed specs stay in the per-branch
hand-offs linked below; this guide is the map and the order of work.

## Özet (TR)

- **Oyunda zaten olanlar** (`design-decisions-2026-12-11` @ ec9ec0af, "Duet rounds 14-15 merged"): kule gövdeleri,
  düşmanlar ve boss fazları, yapılar, sandıklar, biyom döşemeleri/dekorlar (`data/duet_models.json` +
  `scripts/duet_models.gd` ile bağlı) ve 11-12 Aralık UI cilası (craft aşı görünümü dahil).
- **Henüz oyuna takılmamış olanlar**: hepsi `duet-requests-2026-12-13` dalında. Bu dal ana dalı içeriyor, yani
  `design-decisions-2026-12-11`'e **çakışmasız** birleşir. İçinde: yeni yollar/nehirler/köprü, kamp zemini,
  loading ekranı v2, inanç ağacı parçaları + ağacın tam çizimi, "Bir kamp düştü" eser seçimi v2, HUD parçaları
  (dalga sayacı, mektup rozetleri, koşuyu bitir düğmesi, yol okları, kamp çıkış iğnesi) ve 3-25 numaralı
  isteklerin doğal boyutlu parçaları. Oyun kodu bu dalda değişmedi; her parçanın nereye takılacağı aşağıda.
- **En önemli tuzak:** `data/duet_models.json` yol/nehir/köprü anahtarlarını (60 kayıt) 11 Aralık'taki eski Duet
  döşemelerine yönlendiriyor. Yeni yolların görünmesi için o 60 kaydı silmek gerekiyor (Adım A).
- **Açık kararlar:** 19. istek (96 px portre kopyaları), inanç ağacının koda taşınması, önerilen yeni metinler.

## 1. Branch map

| Branch | Head | What it holds | In `design-decisions`? |
|---|---|---|---|
| `duet-ui-polish-2026-12-11` | 6219de49 | UI polish rounds 1-21 (frames, ornaments, grade frames, tower slot portrait frame, craft graft layer `ui/craft_graft_view.gd` + SVG kit) | **Yes** (content merged by the loop; `ui/*.gd` there is the newer, reviewed version) |
| `duet-enemies-2026-12-12` | f8a16870 | 16 enemies × 3 variants, 5 bosses × 3 phases (63 GLB), `assets/units/enemies/` | **Yes** (wired, prewarm covers every variant/phase) |
| `duet-models-2026-12-12` | dea44b0a | 424 GLB: tower bodies 140, structures 70, chests 10, tiles 204; sources `production/duet/` | **Yes** (`data/duet_models.json` remaps old keys to these, with scale/turn) |
| `duet-requests-2026-12-13` | this branch | Everything in section 3 | **No**. Contains `design-decisions` @ ec9ec0af (merge c012e1f2), so it merges with no conflicts |

Hand-offs: `DUET_HANDOFF_2026-12-12.md`, `DUET_HANDOFF_CRAFT_GRAFT_2026-12-12.md`, `DUET_HANDOFF_ENEMIES_2026-12-12.md`,
`DUET_HANDOFF_MODELS_2026-12-12.md`, `DUET_HANDOFF_REQUESTS_2026-12-13.md` (all in `docs/reports/`).

## 2. Already in the game (nothing to do)

- **3D**: every Duet GLB is reached through `scripts/duet_models.gd` (`binding(key)` / `source(key)` / `prepare()`),
  keyed by the game's old asset path in `data/duet_models.json` (`file`, `mode` tile/prop/structure/chest, `scale`,
  `turn`). The old TILE 2.0 vs Duet 1-unit question is settled there by `scale`.
- **Model performance**: `bash tools/model_perf/run.sh` snapshots originals, reduces faces, bakes sun footprints.
- **Portraits** are rendered by the loop from the Duet models (Duet ships models only).
- **2D**: rounds 1-21 art is in `assets/ui/f2d/` and read through `ui/f2d.gd` (`F2D.tex(id, state)`,
  `F2D.box(id, state)` for nine-slices, `F2D.size(id, state)`).

## 3. Waiting on this branch: what each thing is and how to wire it

Merge first: `git merge origin/duet-requests-2026-12-13` into `design-decisions-2026-12-11` (fast, no conflicts;
game code on this branch equals `design-decisions`). All 2D ids below are already in `assets/ui/f2d/manifest.json`
(419 ids; every entry's sha256 matches its PNG). Draw them 1:1 at their native size (UI_RULES 1:1).

### A. Roads, rivers, bridge (all 5 biomes) — highest visual impact, smallest change

- **What**: new `path_{straight,straight_specks,corner,t,cross,end}`, `river_{straight,corner,t,cross,end}`,
  `bridge_crossing` GLBs. Meadow at `assets/tiles/*.glb`, others at `assets/tiles/biomes/<biome>/*.glb`. Same 2×2 m
  format as the game's own road tiles (heights, openings on columns 12-37, masks, rotations, node name = tile
  name, material `vcol_matte`), darker banks (no bright yellow/blue edge lines), `TEXCOORD_0` for water flow
  (U = metres along the flow, V = 0..1 across). Generator `production/duet/roads/roadgen.py`, seam check
  `production/duet/roads/seams.py` (0 problems).
- **Why they don't show yet**: `data/duet_models.json` has 60 entries for these keys (`tiles/path_*.glb`,
  `tiles/river_*.glb`, `tiles/bridge_crossing.glb`, `tiles/biomes/<biome>/{path,river,bridge}_*.glb`) that send them
  to the 11 Dec `tiles/duet/<biome>/<biome>_path_*.glb` set.
- **Steps**:
  1. Delete those 60 entries from `data/duet_models.json` (the new files are drop-ins at the original keys; they need
     no remap, scale or turn).
  2. `bash tools/model_perf/run.sh` so the new files are snapshotted to `production/model_perf/originals/` and reduced
     (stage 1 picks up changed files by sha256).
  3. Water shader: colours stay inside its detection bands; if the shader should scroll, sample `UV` (TEXCOORD_0).
  4. `scripts/map_gen.gd` needs no change (`CANONICAL` masks and the 25 % `path_straight_specks` swap still apply).
- **Check**: meadow + one other biome, a river with a bridge, corners and T joins; no seams, no light edge lines.

### B. Enemy camp ground

- **What**: `camp_ground_{inner,edge,corner,inner_corner}.glb` per biome (meadow `assets/tiles/`, others
  `assets/tiles/biomes/<biome>/`), same tile format, top at 0. `edge` = grass on S, `corner` = grass on S and W
  (rounded), `inner_corner` = grass notch at SW. Rotate with CCW quarter turns like other tiles.
- **Wire**: where the camp footprint is placed (`scripts/enemy_camps.gd`), lay these tiles under the camp area
  instead of per-structure plinths, then remove the plinths.

### C. "Bir kamp düştü" relic pick screen v2 (`ui/relic_reward.gd`)

Mockups `docs/reports/duet_requests_2026-12-13/relic_v2/relic_v2_camp.png` and `relic_v2_fortress.png`; the mock
script `relic_v2/relic_screen.py` holds every size, offset and colour. Opened from `scripts/structures.gd`
(~line 1384, boss_relic archetype).

| Today | Replace with |
|---|---|
| `meta__title-banner` (squashed) | `F2D.box("hudv3.title_plate", "victory")` 360×64 nine-slice; title `director_camp_fell` |
| `artifact_offer_line` subtitle | proposed string `relic_reward_line` = "{archetype} yenildi · bir eser seç ya da ayrıl", thin gold lines with diamonds each side |
| `rune/panel__card__normal`, card 212×330 | `F2D.box("hudv3.relic_card", <rarity>)`, card 268×392 (replace step keeps 150×236) |
| `CardV8.RarityKeystone` + `card__grade-beads` | `hudv3.relic_crest` `<rarity>` 96×40 on the top rim (rank by shape, no studs) |
| `relic_socket.gd` hex | `hudv3.relic_halo` `<rarity>` at 236 px behind `hudv3.relic_socket` `<rarity>` at 150 px; icon `icon.artifact.<id>` 88 px, bone tinted 14 % toward rarity, white when selected |
| plain name | name + `hudv3.relic_rule` `<rarity>` 170×13 under it; description in `hudv3.well`, 18 px, `Keywords.format` colours |
| selection | `hudv3.relic_card` `selected` 8 px outside the card; selected scale 1.05 + lift 18, hover lift 8, others 0.97 and dimmed; `hudv3.loot_glow` `card_<rarity>` behind; soft floor shadow |
| buttons | `hudv3.button` primary "Al" (dimmed until a pick) / secondary "Ayrıl" 176×48; `hudv3.key` 1-3 on the bottom rim |
| (none) | belt row: `hudv3.relic_slot` r_<rarity>/default 52 px, "n / 5", ghost of the picked relic in the next free slot; red + `artifact_slots_full` when full. Proposal: today the Craft panel opens beside the screen for this |

### D. Faith tree (`ui/faith_tree_view.gd`)

- **Parts** (same ids/sizes as before, redrawn in the approved Dec 11 round 9 look): `hudv3.faith_node`
  `<shape>_<state>` (small 50, notable 62, mechanic 62, keystone 78, trunk 104; locked/available/owned/maxed),
  `hudv3.faith_edge` locked/available/owned (32×12, tile along Line2D with `TEXTURE_MODE_TILE`),
  `hudv3.faith_rank` empty/filled/max, `hudv3.faith_bg` 1280×720.
- **Whole tree reference**: `duet_requests_2026-12-13/faith_tree/faith_tree_full.py` draws the tree from
  `data/meta/faith_tree_v1.json` with the view's own geometry (fit zoom 0.239 at 1920×1080). Outputs
  `faith_tree_fit.png`, `faith_tree_zoom.png` (hover tooltip), `faith_tree_atlas.png/.svg` (every stone named).
- **Wire**: swap the view's drawn stones/edges/rank pips for these parts; take branch colours and glow from the
  script. Category plates at arm tips need strings: proposed `ft_arm_craft_left` "Rün Zanaatı", `ft_arm_craft_right`
  "Aşı ve Gövde", `ft_arm_tw_marksman` "Nişancı", `ft_arm_tw_multi` "Çoklu Hedef", `ft_arm_tw_siege` "Kuşatma",
  `ft_arm_tw_special` "Özel Kuleler", `ft_arm_tw_support` "Destek".
- **Open**: asrin decides whether Duet ports the view itself (question on the task).

### E. Loading screen (`ui/loading_screen.gd`)

- **What**: still `assets/ui/loading/loading_bg_1920x1080.png`, built only from game assets in the game's camera
  (ortho, pitch 45°, yaw 45°, game sun and fog-slab island). Scene `production/duet/loading/loading_diorama.blend`
  (script `diorama.py`) loops frames 1-240 ping-pong if a video is wanted (Cycles 1920×1080).
- **UI on top**: `hudv3.load_plate` 760×200 nine-slice, `hudv3.load_title` 640×120 wordmark, `hudv3.load_bar`
  `track`/`fill` 320×22 nine-slice + `glint` 48×22 sliding along the fill. Mockup `previews/mock_loading.png`.

### F. HUD and world parts

| Part | Ids | Where it goes |
|---|---|---|
| Next-wave enemies | `render.enemy32` (21 kinds) in `hudv3.cell`, `hudv3.count_badge` default/elite/boss (22×16 nine-slice) bottom-right | wave preview in `ui/hud_status.gd` (uses `render.enemy44` today). Mockup `previews/mock_hud.png` |
| Castle letters | `icon.ui.letter_{city,trade,military,rune,temple,mine,blood,merchants}` 18/22; row badge `hudv3.letter_badge` `<group>_ordinary` / `<group>_risky` 30×30 | letter rows (`ui/hud_status.gd`, `scripts/castle_court.gd`) |
| End-run button | `hudv3.button_end_run` default/hover/pressed/disabled 200×48 nine-slice + `icon.ui.end_run` 22 in the left notch | `ui/run_end.gd` / meta trees end-run action |
| Enemy path marker | `world.path_arrow` chevron/chevron_double/dot 64×64, white, points +X (tint and rotate in code) | enemy route preview on the map |
| Camp exit pin | `hudv3.camp_exit_badge` next/later/boss 40×48 (anchor = tip) + `icon.ui.camp_exit` / `icon.ui.path_marker` 18/24 | camp exits (`scripts/world/front_markers.gd`) |
| Skull overlap | `icon.ui.skull` 22 exists | remove the old overlapping icon in code |

### G. Requests 3-25: native-size parts (stop scaling art at draw time)

Each row in `DUET_HANDOFF_REQUESTS_2026-12-13.md` § DUET_REQUESTS.md names the seat it was made for. Rule: where code
draws an existing texture at a size other than its own, switch to the state of that size (`default_<N>`), or to the
`render.*<N>` id. Highlights:

- `hudv3.grade_strip` `g1-g5` (44×21) and `g<n>_<57|72|79|89>` replace `rune/card__grade-beads__g*`
  (used in `ui/card_v8.gd`, `ui/rune_tree.gd`, `ui/craft_table.gd`, `ui/structure_decision.gd`, `ui/rune_icon.gd`).
- `render.rune48/44/28/27` `<family>_g<1-5>`, `render.structure210`, `render.resource84`, `render.krp64/72`,
  `render.emblem132/54/26`, `render.chest_card`, `render.structure_card`: whole-canvas renders that drop into the
  rect the code draws the big source into today.
- `hudv3.chip` ok/bad (drag hint), `hudv3.number_box` accent/neutral/muted, `hudv3.craft_socket` host_70 /
  open_44/46 / locked_42.
- Glyph sizes: price/mana 15/16/18/40, hammer/scales/skull 22, castle 18, play/gear 18, ability glyphs 10/9/8
  for craft pips, 14 supporter glyphs (`tools/asset_factory_2d/icons/ui/tw_support_*.json`).
- Removed orphans: `icon.ability.{backflow,push,wave}`.

## 4. Open decisions (asrin)

1. Request 19: the 96 px portrait copies have no caller. Keep or drop (nothing deleted yet).
2. Faith tree: Duet ports `ui/faith_tree_view.gd` to the new drawing, or the loop does it from the reference script.
3. New strings: `relic_reward_line`, `ft_arm_*` (Turkish proposals above).
4. Relic belt row on the pick screen (proposal) vs the Craft panel opening beside it.

## 5. After wiring

- `bash tools/model_perf/run.sh` (roads/camp ground), then the usual acceptance (import + layout, Godot suite,
  rendered runs).
- Factory: `PYTHONPATH=tools python3 -c "...runtime.publish(...)"` republishes all 2D parts; 8 factory tests
  (`test_batch_d` sigil sets, `test_batch_e` preview subtests) already failed before this branch.
- Compare in game against: `relic_v2/*.png`, `faith_tree/faith_tree_fit.png`, `previews/mock_loading.png`,
  `previews/mock_hud.png`, `previews/roads_all.png`.
