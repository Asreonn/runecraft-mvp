# RuneCraft — project overview (for reviewers and planning agents)
> HISTORICAL SNAPSHOT: dated overview, not current architecture. Binding: docs/DECISIONS.md; current file map: docs/CODEMAP.md (regenerate with python3 tools/code_map.py); current rules: AGENTS.md + CLAUDE.md. Architecture/save/Penpot/passive statements below are superseded where they conflict.

RuneCraft is a **3D voxel** tower-defense game built in Godot 4.7 (GL Compatibility renderer, GDScript only),
viewed from a high orthographic angle.
- **Core idea.** Each tower holds one **rune**, which defines its mechanics. A **class** defines delivery; rarity rolls stats and opens passive-support slots.
- **Grades.** Runes grow by **combining** two equal runes (G1 → G5).
- **Grafting.** Runes can be **grafted** into each other's abilities without limit. A rule compiler resolves every
  combination automatically; there is no pair-specific code.

Where to read further:
- [`docs/DECISIONS.md`](DECISIONS.md) — **current decisions; they override every other document.**
- [`TODO.md`](../TODO.md) — every user request and its status, in Turkish.
- [`docs/research/parity/REPORT_ebacc10.md`](research/parity/REPORT_ebacc10.md) — how the Godot runtime compares with the Python reference
  (latest re-run: [`research/parity/RERUN_SUMMARY_20e959d.md`](research/parity/RERUN_SUMMARY_20e959d.md)).
- [`docs/ECONOMY_STACKING.md`](ECONOMY_STACKING.md) — Mana economy, shop loops and status stacking measurements.
- [`docs/UI_REVIEW.md`](UI_REVIEW.md) — Craft tab / rune tree / inspector redesign, before-after captures, resolution tests.
- [`docs/MECHANICS_V2.md`](MECHANICS_V2.md) — Rune Mechanics v2 (depth ×0.72, width ×0.75^rank, generations), old vs new measurements.
- [`docs/CODE_REVIEW_2026-11-01.md`](CODE_REVIEW_2026-11-01.md) — free-model code review: what was applied, rejected (with reasons) and deferred.
- [`docs/WORLD_FOG.md`](WORLD_FOG.md) — 64×64 world, enemy entries, cubic fog of war, scout wisp, save v3, aspect and performance tests.

## Running and checking

```sh
./run.sh                                                      # play (on the NVIDIA GPU of a hybrid laptop if there is one)
godot --path .                                                # play on the default GPU
godot --path . -- --seed 42                                   # a specific random map
bash tests/run.sh                                             # headless invariant suite (includes test_towers.gd)
python3 rules/python/test_mechanics.py     # rule compiler + reference sim (158 checks)
python3 rules/python/test_monotone_v2.py   # adding a weaker donor never lowers the total (403 additions)
python3 rules/python/measure_v2.py         # v1 vs v2: 1..64 donors, depth 1..8
godot --headless --path . --script res://tests/world/validate_worlds.gd -- --seeds 300   # world generator (300 seeds)
gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
  --script res://tests/world/run_world.gd -- [--shots DIR]     # fog / exploration / entries / save / aspect (45 checks)
gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
  --script res://tools/stress_probe.gd                         # late game: explored world, 14 G5 towers, wave 14 at 3×
tools/sandbox.sh EXP.json OUT.json                            # gameplay research sandbox (docs/SANDBOX.md)
godot --headless --path . --script res://tools/optimize_meshes.gd   # greedy re-mesh of production/mesh_originals → assets (docs/PERF.md)
gamescope --backend headless -w 1920 -h 1080 -- godot --path . --resolution 1920x1080 \
  --script res://tools/perf_probe.gd -- --demo --world classic|large [--explore-all]   # old vs new world performance
gamescope --backend headless -w 1280 -h 720 -- godot --path . --resolution 1280x720 \
  --script res://tests/ui/run_ui.gd -- [--lang tr] [--shots DIR]  # UI interaction + layout (includes passive ring drag tests, real renderer)
gamescope --backend headless -w 640 -h 640 -- godot --path . --script tools/render_rune_icons.gd   # rune icon renders
godot --headless --fixed-fps 60 --path . -- --econ mana5 --seed 3 --waves 8    # economy probe
godot --headless --path . -- --demo --auto --quit-after 120   # scripted session, AUTO line per wave
```

Command-line flags (after `--`) are parsed in `scripts/game.gd` `_parse_args`:

| Flag | Effect |
|---|---|
| `--seed N` | fixed map |
| `--world classic\|large\|N` | classic 22×14 map, or the large world (default, 64×64; N = size) |
| `--demo` | scripted resources, towers and a craft |
| `--auto` | auto-starts waves |
| `--econ VARIANT` | economy probe (classic map): `none`, `mana1`, `mana3`, `mana5`, `fire3+mana5`; `--waves N` |
| `--lang en\|tr` | UI and rune text language |
| `--uishots DIR` | with `--demo`: Craft tab, rune tree, tooltip, inspector, shop and menu captures |
| `--shots DIR` | saves screenshots; add `--tabs` (every tab), `--inspect` (rune inspector), `--burst` (combat close-ups) |
| `--savetest` | save → load round trip |
| `--quit-after S` | quits after S seconds |

## Architecture (file map)

| File | Responsibility |
|---|---|
| `scripts/game.gd` | Hub: world setup, camera, waves, building, grid helpers and indicators, settings, demo/probe/capture modes. Thin public API over the three modules below. Game speed scales only the simulation (`time_mult()`). |
| `scripts/dev/session_modes.gd` | Developer / verification modes split out of the hub: `--demo`, `--shots`, `--uishots`, `--econ`, `--savetest`, `--auto`. |
| `scripts/rune_store.gd` | Every rune / passive move: inventory, craft table, combine, socket and unsocket, passive equip / remove, take output. **Transactional**: an operation completes or changes nothing; runes are never lost or duplicated. |
| `scripts/economy.gd` | Shop prices (multiplicative, provisional), tower price and refund, Mana-rune income (overkill excluded, soft cap per Mana node), income rates for the HUD. |
| `scripts/save_system.gd` | Save format v4 (tower class / rarity / rolls / passives, Blood Oath, seeded item serials; v3 world: explored cells, wisp, content state; v1 / v2 load on the classic map), validation, between-waves-only saving, restore (in place for the same map, or by scene reload for another seed). |
| `scripts/world/world_gen.gd` | Large-world generator (64×64 default): castle near an edge, one long route, rivers + bridges, plateaus, mountains, forests, side regions, content points (merchant / chest / event ids). Same schema as `map_gen.gd`. |
| `scripts/world/world_runtime.gd` | Large world at runtime: visibility, fog, scout wisp, enemy entries + rift, enemies under fog, save blob. `world_rules.gd` + `data/world_v1.json`: entry stages, sizes, wisp. |
| `scripts/world/visibility.gd` | Exploration data (unexplored / explored, "visible" reserved), dirty chunks per consumer, validated RLE save. |
| `scripts/world/terrain_view.gd`, `scripts/world/fog_view.gd`, `shaders/fog_cubes.gdshader` | Chunked MultiMesh terrain of explored cells only; the flat minimal fog with a moving border (all motion in the shader). |
| `scripts/world/probe.gd` | Scout wisp: right-click the ground (nothing selected, not building); flies over water and plateaus; explores permanently. |
| `scripts/map_gen.gd` | Pure-data deterministic map generator (classic 22×14 map). Produces a meandering river with one bridge, plateaus with stairs, rocks, forests (one tree per tile, sized by forest depth), voxel-grid props and the 8-tile apron. |
| `scripts/world_builder.gd` | Map data → 3D nodes; the apron uses MultiMesh. |
| `ui/tower_ring.gd`, `ui/fps_label.gd` | The selected tower's options around the tower in the world (screen-space tower picking: `game.tower_at_screen`); FPS readout (Settings → Show FPS; the FPS limit is `settings.max_fps`). |
| `scripts/camera_rig.gd` | Orthographic camera, fixed 45° pitch, diagonal view (yaw 45° + k·90°, never along a map axis): WASD pan, zoom at cursor, middle-drag, Q/E smooth 0.5 s turns to the next corner. Bounds keep the void out of view. |
| `scripts/rune_lib.gd` + `scripts/locale/{en,tr}.json` | Rule compiler (GDScript port of `rules/python/resolver.py`) and localised descriptions. |
| `scripts/combat.gd` | Runtime twin of `sim.py`: damage, statuses, chains, pierce, areas, fragments, forced moves (position re-synced after a push), one-cell ground fields with stable ids, mana siphon and marks, deaths. |
| `scripts/minis.gd` | Decision 16 runtime: mini summons from grafted Volcano / Golem / Hive / Meteor donors and the cooldown of off-carrier grafts (twin of `sim.World.gate / spawn_mini / update_minis`). |
| `scripts/towers.gd`, `data/towers_v1.json` | Six classes, rarity / stat / passive-pack rolls on separate seeded streams; pure deep-copy passive modifiers and no-effect detection. |
| `scripts/tower.gd` | One rune per tower; class delivery (single, volley, splash, nova, focus beam, trap), transient attack / target counters, persistent Blood Oath. Picks projectile / beam / meteor / volcano / golem / hive. Cell-based targeting. Summons are in group `summons` with meta `summon_owner`; they are removed on a rune change, unsocket or sale. In-flight lava and meteors of a replaced rune do nothing. |
| `scripts/enemy.gd`, `scripts/vfx.gd`, `scripts/grid_overlay.gd`, `scripts/glb.gd` | Enemies, effects (particles follow pause and speed), cell overlays, runtime GLB loading. |
| `ui/hud_towers.gd` | Shop class picker and passive pack; compact class / rarity / rolls line; localized passive descriptions. |
| `ui/hud.gd` | HUD: naked bars (the mana bar shows the real income rate), wave counter, tabs Craft / Shop / Menu (Menu pauses), the Craft page (**crafting → rune structure → inventory**), tower card, tooltip, banner, drag hints. Anchored to the screen edges; the panels are 9-slice. |
| `ui/hud_status.gd`, `ui/hud_pages.gd`, `ui/hud_tower_card.gd`, `ui/hud_tooltip.gd`, `ui/hud_craft_page.gd`, `ui/hud_widgets.gd` | Parts of the HUD (split by composition): top bars / wave row / banner, Shop + Menu pages, tower card, tooltip, Craft page (table, rune structure, inventory), shared widget builders. `hud.gd` keeps the public members and forwarders. |
| `ui/craft_table.gd` | Crafting area: engraved magic circle, base socket, one socket per ability (locked ones sealed with their grade), output column with the Craft button (fee) and a status line, craft animation. |
| `ui/rune_view.gd` | Data model shared by the rune tree, inspector and captions: built from the compiled program (what the tower really does), incl. per-donor contributions, uncarried effects and pending (not yet crafted) donors. |
| `ui/rune_tree.gd` | **Radial stone rune tree**: main rune in the middle, abilities on a glyph ring, donors branching outward through carved grooves, nested donors further out; rune light flows in grooves that carry something. Click = pick, hover = preview. Compact (Craft tab) or full depth (inspector). Layout relaxes overlaps. |
| `ui/rune_inspector.gd` | **Floating inspector**: centred stone panel with the full tree and a detail plaque. Opens on right-click / *Inspect* / *Details*; closes on ✕, Esc or a click outside; follows or closes when its rune changes, leaves the player or a game is loaded; blocks world input (the game is not paused). |
| `ui/i18n.gd` | UI strings from `scripts/locale/<lang>.json` → `ui` (EN / TR). |
| `ui/slot.gd`, `ui/rune_icon.gd`, `ui/drag_preview.gd`, `ui/world_input.gd` | Square stone sockets (states normal / hover / selected / drop / invalid / output / pending / locked), rune on its grade light (loot rarity colours), drag and drop with a square target light and a hint chip, drop-on-tower preview. |
| `ui/skin.gd`, `ui/tex_box.gd` | Penpot-exported @2x textures as 9-slice StyleBoxes. |
| `tools/optimize_meshes.gd`, `tools/mesh_census.gd` | Greedy re-mesh of every runtime GLB (coplanar same-colour voxel faces merge; colours and lighting unchanged) from the untouched originals in `production/mesh_originals/`; triangle census. See `docs/PERF.md`. |
| `tools/perf_ablation.gd` | Cost of each render feature (shadows, MSAA, glow, grade, fog, …): interleaved A/B medians on a frozen scene, vsync off. |
| `tools/stress_probe.gd`, `tools/minis_shot.gd` | Late-game frame-time probe; captures of mini summons in play. |
| `tools/render_rune_icons.gd` | Renders the 65 rune icons from the in-game rune GLBs (3/4 view, key / fill / rim light, bloom, carved outline). |
| `tests/` | Headless invariant suite: conservation of runes, transactional failures, shop pricing and refunds, summon cleanup, save round trip / interrupted wave / bad files, **status ownership**. `tests/ui/run_ui.gd`: UI interaction and layout checks with a real renderer. |

## Design sources

- **Rune mechanics.**
  - Design doc: `docs/RUNE_MECHANICS.md` (Turkish).
  - Reference implementation and tests: `rules/python/`.
  - Generated reports: `docs/reports/` — balance, scenario walkthroughs, rune cards.
- **GDD and briefs.** `source_package/` (historical; each file carries a status note pointing to
  `DECISIONS.md`).
- **UI.**
  - Designed **only in Penpot** (page "HUD v3 · Stone", token set `runecraft-stone`; not in this repo).
  - Boards named `rcui / <name>` are exported at 2× and pulled with `production/ui_design/pull_penpot_exports.sh`.
  - Faster path (v5+): a whole kit board is exported once with a transparent background and cut by
    `production/ui_design/pull_penpot_sheets.sh <kit>` using `production/ui_design/sheets/<kit>.json`.
  - Rune icons are renders of the 3D runes (`tools/render_rune_icons.gd`), not Penpot drawings.
  - Do not draw UI art in code.
- **Voxel art.** The repo carries **runtime GLB exports only**. The `.vox` sources and generators live in the
  parent, non-public project, so the art cannot be regenerated from this repo.

## Current state

| Area | State |
|---|---|
| Inventory / craft / socket safety | implemented; 1448/1448 invariant checks (the first release scored 703/1134 on this suite) |
| Summon cleanup | implemented; covered by tests |
| Save / load v2 | implemented; covered by tests (round trip, interrupted wave, corrupt / wrong version / missing file) |
| Multiplicative shop prices | implemented, **provisional numbers** |
| Mana rune economy | implemented, **provisional numbers**; measured in 8 real waves (`DECISIONS.md`) |
| Rune readability | radial stone tree (Craft tab + floating inspector), loot-style grade lights, rendered rune icons, short tooltips; UI tests 66 × 7 configurations |
| Status stacking | DoTs one instance per tower, utility statuses strongest-only, death effects credited to their owner (both engines, tested) |
| Camera | **fixed 45° pitch, diagonal**, Q/E turn to the next corner (decision 2) |
| Rune Mechanics v2 | depth ×0.72, width ×0.75^rank per effect family (no floor), activation ≠ power, generation allowance per depth, budget stop, deferred sub-events — both engines; compiler 142/142 identical; v1 selectable for measurements (`docs/MECHANICS_V2.md`) |
| Large world + fog | 64×64 world (300/300 seeds), fixed entries per wave, flat minimal fog with moving border, scout wisp, no content under fog drawn, save v3; checks at 9 resolutions / 5 aspects (`docs/WORLD_FOG.md`) |
| Godot ↔ Python parity | compiler identical; combat partially equal, differences classified in `docs/research/parity/REPORT_ebacc10.md`. Latest re-run on 20e959d (`docs/research/parity/RERUN_SUMMARY_20e959d.md`): N1–N3, R1–R3 pass in Python, grid and replay; status stacking / ownership probes equal; grid 55/110 damage-equal (53/110 all metrics), replay 78/110 (73/110); 136/136 Python, 1242/1242 harness, 231/231 isolation checks |
| High-ground +1 range | implemented, **kept** (decided) |

## Known gaps / limitations

- **Future features, kept in the design and not built now:**
  - enemies attacking summons (golem defence), healer enemies (poison heal suppression), light runes widening sight
    (the fog itself is built);
  - merchants, chests and events on the generated content points;
  - the roguelike layer: tower chassis, artifacts, modifiers, rewards, biomes, 3 castles, god powers, Demon God
    story.
- No audio and no title screen.
- Balance is prototype-level: shop growth ratios, Mana caps and tower price growth are provisional.
- UI text is localised (EN / TR); the language applies after a restart.
- The UI reference is 1920×1080 with an `expand` aspect. Layout is checked by `tests/ui/run_ui.gd` at 1280×720,
  1366×768, 1920×1080, 2560×1080 and 1440×1080 (EN and TR). Text at 1280×720 is scaled to 2/3 (13 px design text
  ≈ 9 px on screen).
- Mouse interaction is tested with synthetic events through Godot's real input path; feel with a physical mouse has
  not been verified by the user yet.
- ~~Recipe width × Mana siphon superlinear~~ — solved by Rune Mechanics v2 (64 Mana donors: 8.5× one donor, was 261×).
- Towers target only explored cells (awaiting the user's confirmation). World size and entry stages are first values.
- The HUD is not adapted to portrait screens (the world, fog and input mapping are).

## Open questions for planning

- **Towers and fog:** keep "towers target explored cells only", or let towers see a radius around themselves?
- **Next feature from the roguelike scope:** which one comes first?

## Tower classes and passive supports

See [`TOWERS_AND_PASSIVES.md`](TOWERS_AND_PASSIVES.md) for the contract and implementation decisions. The rune
compiler and mechanics JSON are unchanged. A tower runs `Towers.apply(compile_recipe(rune), passives, class)`
on a deep copy. Delivery shape, root power and attack/range multipliers run in `tower.gd`; summon and meteor
runes keep native delivery. Runtime support hooks sit in `tower.gd` / `combat.gd`; `minis.gd` carries class
multipliers to mini attacks without changing neutral legacy behavior.

The Shop's six class buttons select the next build. Rarity is rolled from the run seed and tower serial;
passive packs use a separate purchase serial. Save v4 retains both streams, exact rolls and Blood Oath; v3
towers migrate to neutral Sharpshooter/Common. Inventory distinguishes `{passive, tier}` from `{rune, grade,
grafts}` and rejects cross-type sockets and grafts transactionally. The world ring exposes the rarity's
passive slots with no-effect rims and explanatory tooltips. No UI art was added or generated.
