# RuneCraft — Architecture & Refactor Audit (Muse)

Scope: whole codebase (`scripts/`, `ui/`, `data/`, `rules/python/`, `tests/`, `tools/`), `game.gd` as god object,
Godot↔Python/UI duplication, legacy v1/v2/v3 paths, dead code, and a re-check of
`docs/REFACTORING_AUDIT.md` (2026-11-21) and `docs/CODE_REVIEW_2026-11-01.md`.
All paths below are relative to `game/`. Every claim cites a file:line I opened; grep-absence claims say so.
Execution was not run in this audit (read-only); anything needing a run is marked UNVERIFIED.

## Summary table

| id | type | severity | title | file:line |
|---|---|---|---|---|
| A-01 | BUG | P0 | Continuing a pre-v3 save in real play leaves the v3 transition screen up forever (softlock by inspection; execution UNVERIFIED) | ui/meta_menu.gd:1396 |
| A-02 | BUG | P1 | Event effects pack/faith/seal_preview/wave_preview/map_element and axes (mana_gain, kill_mana, rune_power, burn_damage, stones_gain, faith_gain, alchemy_exchange) only write a ledger nobody consumes, but are presented as gains | scripts/events.gd:774 |
| A-03 | BUG | P1 | Event curses mostly dead: graft_fee, castle_max_hp, wave_clear_mana, champion_reward, catalogue_lines, tower_range, champion_leak_base axes have no consumer (only shop_price does, via a duplicate reader) | data/events_v1.json:59 |
| A-04 | BUG | P1 | Menu branches on the process static `new_runs_v3`, not on the save's `run_v3` modifier | ui/meta_menu.gd:198 |
| A-05 | EXPLAIN | P2 | Body tooltip range is 3.5 tiles for every attacker; runtime range is 4.0 at level 0 | ui/merchant_skin.gd:54 |
| A-06 | EXPLAIN | P2 | Artifact descriptions show raw catalog params; runtime applies UA05 focus scaling and artifact_power | scripts/meta/spec_artifacts.gd:75 |
| A-07 | EXPLAIN | P2 | Artifact descriptions for `grants_effect` artifacts show registry defaults, not the run's effective params | ui/i18n.gd:58 |
| A-08 | EXPLAIN | P2 | Four number formatters with different precision (%.3f / %.2f / %.4f / fmt_dec) | ui/i18n.gd:24 |
| A-09 | EXPLAIN | P2 | Tower-card DPS (capped, overkill excluded) and damage-panel total (overkill included) are two different "damage" numbers | scripts/combat.gd:1090 |
| A-10 | SPEC | P2 | Spec/doc drift cluster: DECISIONS date line, v3 flag note, save-version header, Penpot headers, combat twin path, stale CODEMAP | docs/DECISIONS.md:3 |
| A-11 | BUG | P2 | Crit twin divergence: different roll hash; Python `values()` has no inc/more algebra (latent) | rules/python/crit.py:26 |
| A-12 | TANGLE | P2 | `game.gd` god object: 3,672 lines, ~190 functions, 212-line `_ready` | scripts/game.gd:267 |
| A-13 | TANGLE | P2 | Untyped `game` duck-typing with defensive `game.get(...)` throughout subsystems | scripts/combat.gd:34 |
| A-14 | TANGLE | P2 | ~12 process-static feature flags in `game.gd`, mutated by tests/tools/menu | scripts/game.gd:178 |
| A-15 | TANGLE | P2 | Four live generations in world gen (classic path, roads, layout v2–v5 cumulative, run-v3 strip) | scripts/world/world_gen.gd:14 |
| A-16 | TANGLE | P2 | Merchants: V1+V2 in `merchants.gd`, V3 bazaar behind a forwarder facade, prices still read from v3 data | scripts/merchants.gd:1375 |
| A-17 | TANGLE | P2 | Godot↔Python twin map is asymmetric: Python `sim.py` (3,838 lines) still holds field lifecycle that Godot extracted | rules/python/sim.py:2645 |
| A-18 | TANGLE | P2 | Compiler depends on runtime: `rune_lib.gd` preloads `combat.gd` to validate families | scripts/rune_lib.gd:16 |
| A-19 | TANGLE | P2 | Supporter system is Godot-only (documented deliberate exception, still a parity hole) | docs/DECISIONS.md:2211 |
| A-20 | TANGLE | P2 | Three artifact catalog loaders/caches (`artifacts.gd`, `artifact_effects.gd`, i18n via artifacts) | scripts/artifact_effects.gd:26 |
| A-21 | TANGLE | P2 | Audit's i18n↔artifacts cycle fix regressed: i18n `load()`s artifacts.gd per artifact-string call | ui/i18n.gd:54 |
| A-22 | TANGLE | P2 | Dead/compat API still live: `events.ledger_mult`/`ledger_take` (no callers), bazaar duplicate `_ledger_mult`, Godot `combat.no_spread_gen` (no Godot callers found), bazaar consumable product never created in v4 | scripts/events.gd:334 |
| A-23 | TANGLE | P2 | Save format v1–v14 all live; header in save_system still says v11 | scripts/save_codec.gd:52 |
| A-24 | AUDIT | P2 | REFACTORING_AUDIT re-check: game.gd/vfx.gd "out of scope" items regrew ~+70%; `packs.reset_data` no longer exists | docs/REFACTORING_AUDIT.md:88 |
| A-25 | AUDIT | P2 | CODE_REVIEW_2026-11-01 deferred items: core3 and ui9 still valid; core12 partially done; ui2/3 done | docs/CODE_REVIEW_2026-11-01.md:58 |
| A-26 | BUG | P2 | `_loading_warmup` restores global audio mute after several awaits; private `cam_rig._target` access (fragile, UNVERIFIED trigger) | scripts/game.gd:514 |
| A-27 | BUG | P2 | `artifacts._ctx` static WeakRef points at the last-created game; static text picks its roads wording | scripts/artifacts.gd:11 |
| A-28 | BUG | P2 | World-gen `{}` failure return is unguarded downstream (`map.size.x`) — UNVERIFIED trigger | scripts/world/world_gen.gd:28 |
| A-29 | TEST | P2 | No cross-engine combat-parity harness; compiler parity only. Crit test asserts rate, not sequence | tests/python/compiler_parity.py:58 |
| A-30 | TEST | P2 | Locale test checks key/placeholder equality only, not numeric truth | tests/test_locale.gd:48 |

Severity key: P0 = crash/softlock/save loss (by code inspection; A-01 execution UNVERIFIED), P1 = wrong gameplay,
P2 = minor/fragile. REFACTOR options R1–R9 are in §6 and are not in this table.

---

## 1. HOW IT WORKS NOW

**Boot / wiring.** `scripts/game.gd:267` `_ready()` is a 212-line constructor: settings and content
(`spec` from `data/rune_mechanics_v1.json` at `scripts/game.gd:279`, rune lib at `:281`), then store/economy/saves
(`:293-295`), campaign modifier flags for new runs (`:334-362`), artifacts (`:365`), account/unlocks/spec effects
(`:376-406`), merchants (`:409-412`), castle court + structures + HUD (`:413-419`), run-v3 events (`:442-446`),
intros (`:447-457`), and dev session modes (`:463-475`). Every subsystem is stored as an untyped member
(`scripts/game.gd:57-83`, `:139-147`) and later reached as `game.<member>` from anywhere.

**World generation (4 generations in one file).** `scripts/game.gd:630` calls `world_rt.generate(seed_value)`
(`scripts/world/world_runtime.gd:54-55`), which calls `WorldGen.generate`. That function branches:
run-v3 strip maps (`scripts/world/world_gen.gd:14-18`), the layout-v5 size-growing loop (`:19-28`), then
`_generate` with cumulative flags `v2 ⊂ v3 ⊂ v4 ⊂ v5` (`:47-50`) and either the roads generator
(`:57-119`) or the original single-path generator (`:120` else-branch). Saves regenerate the map from
seed + `campaign.run.modifiers`, which is why none of these branches can be deleted:
`CLAUDE.md:53-55` states the contract, and new-run flags are set only when `loaded == null`
(`scripts/game.gd:334-362`).

**Simulation step.** `_process` (`scripts/game.gd:938`) computes `dt = real_dt * time_mult()` (`:949`),
splits long frames only above 3× speed (`:963-969`, `MAX_SIM_DT` at `:976`), then `_sim_step` (`:979`):
waves (`_waves`, `:985`), support pulses + enemy-v3 + aura buckets (`:988-997`), mover sort (`:1000-1016`),
per-enemy `combat.tick_statuses → combat.move → refresh_visual` (`:1024-1037`), leak check (`:1042-1044`),
fields (`:1047`), scheduled events (`:1050`), minis (`:1055`), supporter runtime (`:1058`), towers (`:1061-1062`).

**Combat.** `tower.step` creates an attack context (crit snapshot rolled once per attack:
`scripts/crit.gd:56-69`), `combat.run_event` (`scripts/combat.gd:415`) splits payload vs propagators
(`PAYLOAD`/`PROPAGATORS` at `scripts/combat.gd:21-25`), `apply_payload` (`:546`) and `deal` (`:955`) resolve
damage, `kill` (`:1159`) settles death effects. The Nov-21 decomposition is real but partial: statuses delegate
to `CombatStatuses` (`scripts/combat.gd:1265-1268` forwarders), fields to `CombatFields` (`:1571-1593`),
propagators to `CombatPropagators` (`:1635`), spec-combat hooks to `SpecCombat` (`:1602-1629`). What remains in
`combat.gd` is the ordering-sensitive core: `deal()` alone applies, in code order, supporter block/amp
(`:962-967`), artifact tower mult (`:968-969`), lit (`:972-976`), prime consume (`:977`), wet conduction
(`:978-983`), v3 hunt-mark (`:984-994`), head/decompression (`:995-1008`), imprint amp (`:1010-1012`),
ash crown (`:1013-1015`). There is no table that documents this order; the code order *is* the rule.

**Python mirror.** `rules/python/sim.py` (3,838 lines, verified end at `:3838`) mirrors combat 1-D, with
satellites `sim_statuses.py`, `sim_geometry.py`, `sim_routes.py`, `summon_decay.py`, `golem_defense.py`,
`v3_mods.py` (file list and sizes in `docs/CODEMAP.md:475-520`). The split points differ from Godot:
Python still owns field creation/merging in `sim.py:2645-2847` and delegates only ticking to
`sim_routes.step_fields` (`rules/python/sim.py:1149`), while Godot extracted creation+tick to
`scripts/combat_fields.gd` (`scripts/combat_fields.gd:2-3`). Finding "the same rule" requires knowing both maps.

**Crafting/inventory.** `scripts/rune_store.gd` owns all item movement with an atomicity rule in its header
(`scripts/rune_store.gd:5-8`); UI revisions are real: `inventory_version/craft_version/armory_version`
(`scripts/rune_store.gd:12-14`) bumped in `invalidate()` (`:33-37`), consumed by `ui/hud_refresh.gd:31-38`
`needed()` — this is the CODE_REVIEW ui2/ui3 item, done (see §5). Craft fee assembly lives in
`scripts/game.gd:3438-3447` (`craft_fee_for`), including v3 coupon multiplication.

**Save/load.** `scripts/save_system.gd:36-63` `serialize()` assembles subsystem blobs (artifacts, merchants,
camps, world, damage ledger). Validation is split: stateless `scripts/save_codec.gd:57` `check()` receives
domain validators as a callback context built in `scripts/save_system.gd:67-81`, plus a generated-map check
(`scripts/save_system.gd:84-98`). Publishing is atomic with read-back verification
(`scripts/save_system.gd:280-307`: encode → check → write `.tmp` → read back → rename) — stronger than the
2026-11-01 core4 fix. Format accepts versions 1–14 (`scripts/save_codec.gd:52`, `:61`).

**Events / bazaar (run v3).** Castle letters render through the structures panel
(`scripts/structures.gd:307-315` delegates to `game.events.panel_view()`), choices call
`events.choose → apply_effect` (`scripts/events.gd:661`). Unsupported effect types fall through to a run
ledger at `campaign.run["v3"]["ledger"]` (`scripts/events.gd:4-5`, `:774-780`). The bazaar is a separate
1,501-line module (`scripts/bazaar_v3.gd`) reached through forwarder methods at the bottom of
`scripts/merchants.gd:1373-1489`; `game.merchants` remains the single object the rest of the game holds.

**VFX.** `scripts/vfx.gd` is a facade by intent (`scripts/vfx.gd:3-10`: "Every combat/tower/summon call site
keeps this exact API"), and the L4 contract holds at call sites I checked: towers/bodies/minis pass empty
callbacks and schedule gameplay damage via `combat.schedule` (`scripts/tower.gd:786`, `:832`, `:901`;
`scripts/minis.gd:125`, `:246`; `scripts/bodies.gd:369`, `:576`; the only non-empty callback found is a
`pass` noop at `scripts/combat_propagators.gd:521`). But the facade file itself (2,430 lines, verified end)
also *is* the implementation for movers, ribbons, beams, heads and route fields
(`scripts/vfx.gd:592` projectile, `:613` beam, `:1341` field volume, `:1463-1683` strip/route fields,
`:2195-2416` ribbons), alongside delegations to `vfx_kit`/`vfx_monitor`/`enemy_fx` (`:219-267`).

## 2. SPEC vs IMPLEMENTATION

**S1 — "The card never promises something the engine does not do" is violated by ledger-only effects.**
`docs/design/run_v3/EVENTS_V2.md:13`: *"Kart asla motorun yapmadığı bir şey vaat etmez."*
But `scripts/events.gd:1598-1631` `effect_lines()` renders gain lines for `pack`, `faith`/`map_buff` axes,
`seal_preview`, `wave_preview`, `map_element`, while `apply_effect` for exactly those types only appends a
ledger entry (`scripts/events.gd:774-780`). Grep over `scripts/` and `ui/` for ledger consumers found only:
bazaar curse-id dedup (`scripts/bazaar_v3.gd:413-415`), `resident_capacity` (`scripts/bazaar_v3.gd:695-697`),
extra-merchant axes (`scripts/bazaar_v3.gd:593-609`), `shop_price`/`traveling_merchant_price`
(`scripts/bazaar_v3.gd:447-455`, via its own duplicate reader at `:535-546`), and graft coupons
(`scripts/game.gd:1568-1584`). No consumer exists for ledger type `pack`, `faith`, `seal_preview`,
`wave_preview`, `map_element`, or axes `mana_gain`, `kill_mana`, `rune_power`, `burn_damage`,
`stones_gain`, `faith_gain`, `alchemy_exchange` (the similarly-named runtime paths read build mods, not the
ledger: kill mana `scripts/game.gd:2176`, rune power `scripts/tower.gd:477`). The engine header admits the
design (`scripts/events.gd:4-5` "for later systems to query"), but its own query API is dead: `ledger_mult`
(`scripts/events.gd:334`) and `ledger_take` (`:349`) have no callers in `scripts/` (grep found only the
definitions and bazaar's duplicate). Live data that reaches the player includes: pay 8 stones → small body
pack (`data/events_v1.json:145-155`), pay 50 mana → kill-mana ×1.3 (`data/events_v1.json:298-308`),
pay 60 mana → rune-power ×1.1 (`data/events_v1.json:985-994`), prophecy seal-preview + faith-gain
(`data/events_v1.json:1020-1051`). Texts: `scripts/locale/en.json:3442-3460`.

**S2 — Event curses mostly do nothing.** Curse table axes at `data/events_v1.json:59-115`
(`shop_price`, `graft_fee`, `castle_max_hp`, `wave_clear_mana`, `champion_reward`, `catalogue_lines`,
`tower_range`, `champion_leak_base`). Applied at `scripts/events.gd:720-731` as ledger entries
`{id, axis, mult/delta}`. Only `shop_price` is consumed (bazaar, above). `graft_fee` is not in
`craft_fee_for` (`scripts/game.gd:3447` multiplies artifacts × structures × v3 fee × coupon — no ledger);
`castle_max_hp` delta is not in `V3Artifacts.castle_max_hp` (`scripts/v3_artifacts.gd:159-167`: seal + Blood
Oath + build-mod flat only); no `wave_clear_mana`/`champion_reward`/`tower_range` ledger reader was found by
grep in `scripts/`. Note the name collision: `dry_spring` also exists as a *structures* curse with a roads
multiplier (`scripts/game.gd:1675-1678`) — two curse systems sharing an id.

**S3 — Run-v3 scope rule vs menu keying.** `docs/DECISIONS.md:3005`: v3 decisions apply *"yalnız
`campaign.run.modifiers.run_v3` taşıyan koşularda. Bayraksız kayıtlar ve testler eski kurallarla kalır"*
(only on runs carrying the modifier; flagless saves keep old rules). The canonical predicate is
`RunV3.active(game)` (`scripts/run_v3.gd:20-21`). But the main menu branches on the process static:
faith-tree view `ui/meta_menu.gd:198`, keeper plaque `:229-234`, and crucially the loading-screen choice in
`_enter_game` at `ui/meta_menu.gd:1396` (`GameScript.new_runs_v3 and not tutorial_requested`). In real play
that static is always true (`scripts/game.gd:225`: `not OS.get_cmdline_args().has("--script")`). See A-01.

**S4 — v3 flag note is stale.** `docs/DECISIONS.md:3016` says `new_runs_v3` stays closed until the work
packages are playable and is opened with `--run_v3`. Code says the opposite, with a dated comment:
"ON for real play since 2026-12-08" (`scripts/game.gd:222-225`). Later DECISIONS sections (Dec 8–10) treat
v3 as the live game, so the code is intentional; the `:3016` line is superseded documentation. P2 doc drift.

**S5 — Crit "same contract" twin claim vs implementation.** `scripts/crit.gd:3` and
`rules/python/crit.py:1-8` both claim the same contract. Two divergences: (a) roll hash — Godot
`hash([seed, tid, serial, "crit"]) % 1000003` (`scripts/crit.gd:62-63`) vs Python SHA-256
(`rules/python/crit.py:37-38`): per-attack outcomes differ between engines (distribution equal; the Python
test only asserts determinism + rate, `tests/python/test_crit_v3.py:41-48`); (b) modifier algebra — Godot
`values()` runs the full BuildMods pipeline (`scripts/crit.gd:48-50`, order documented at
`scripts/meta/build_mods.gd:10-11`), Python `values()` supports only flat+set (`rules/python/crit.py:26-29`,
backed by a hand-filled dict at `rules/python/sim.py:330`). Currently latent for crit stats (sampled spec
entries are `flat`/`set`: `data/meta/spec_v3.json:1253-1255`, `:1561-1563`), but a future `inc`/`more` crit
node would silently diverge. Also `scripts/crit.gd:3` cites `tests/python/test_crit.py`, which does not exist
(actual: `tests/python/test_crit_v3.py`).

**S6 — Penpot retirement vs live headers.** `CLAUDE.md:65-67` and `docs/DECISIONS.md:2366-2367`: Penpot is
retired as a source; legacy exports remain via `ui/skin.gd` until replaced. But `ui/skin.gd:2-3` still says
"Penpot is the design source", `ui/merchant_skin.gd:2` calls itself a "Merchant skin seam" over Penpot
exports, and `ui/ui_fx.gd` header (via `docs/CODEMAP.md:410`) says "Only Penpot VFX textures". P2 doc drift —
the *code* direction matches DECISIONS (factory parts are used in newer surfaces, e.g.
`ui/hudv3_parts.gd` per `docs/CODEMAP.md:331`), the headers do not.

**S7 — Documented deliberate differences (not violations, listed so they are not re-litigated).**
Runtime `scale` pace and cell targeting exist only in Godot (`docs/DECISIONS.md:40` decision 17, `:73`);
lanes/camps/traffic are Godot-only (`docs/DECISIONS.md:495-496`); supporter recipes are outside Python
parity by decision (`docs/DECISIONS.md:2211-2212`: "Python referans simülatörü Supporter'ı modellemez").
These are real parity holes for balance work, but they are decided, not bugs.

**S8 — Save version header.** `scripts/save_system.gd:12` header says "Format version 11"; the actual
format is `VERSION := 14` (`scripts/save_codec.gd:52`), accepted range 1–14 (`:61`). A migration author
trusting the header will miscount. P2.

## 3. BUGS / BROKEN / FRAGILE

**A-01 (P0 by inspection, execution UNVERIFIED) — Continue of a pre-v3 save softlocks behind the v3 transition.**
Scenario: a player with a save lacking the `run_v3` modifier (pre-Dec-8 save, or a classic-world save —
`run_v3` is only set for large worlds, `scripts/game.gd:346`) launches normally (no `--script`, so
`new_runs_v3 == true`, `scripts/game.gd:225`) and presses Continue. `ui/meta_menu.gd:1396` computes
`use_v3` from the static, opens the v3 transition root (`ui/meta_menu.gd:1409`), which is a full-rect
`MOUSE_FILTER_STOP` control on CanvasLayer 200 (`ui/v3_transition.gd:49`, `:73`, visible at `:82`).
The game scene then starts; for a non-v3 run `_loading_warmup` takes the old branch and opens/finishes the
*other* loading screen (`scripts/game.gd:489-510`, finish at `:591-594`). Nothing finishes the v3 root:
`finish()` is only called from the v3 warmup branch (`scripts/game.gd:593`), from `_next_map` under
`RunV3.active` (`scripts/game.gd:1349-1355`, `:1405-1407`), or on scene-change failure
(`ui/meta_menu.gd:1416-1418`). The v3 screen has no auto-hide (`ui/v3_transition.gd:157-165` only pulses).
Result by code reading: permanent full-screen cover with mouse stopped; force-quit required; every retry
reproduces it. I could not execute Godot in this audit, hence UNVERIFIED execution — but no close path exists
in the code I read. Fix direction: key `_enter_game` (and the menu's v3 surfaces) on the saved run's
modifier — the saved run is already read at `ui/meta_menu.gd:1400-1408` — or make `_loading_warmup`'s
non-v3 branch also finish any shared v3 root. Protect with a rendered menu→Continue test using a
pre-v3 fixture save (none exists today: script runs default `new_runs_v3=false` via `--script`,
`scripts/game.gd:225`, so the test runner can never see this path).

**A-02/A-03 (P1) — Paid event choices and event curses that do nothing.** Scenarios in S1/S2 above.
Concrete: Festival card "pay 50 mana" (`data/events_v1.json:298-308`) promises kill-mana ×1.3 this map
(text generated at `scripts/events.gd:1614-1618`); kill mana actually pays
`mods.value("kill_mana")` (`scripts/game.gd:2176`) from build mods — the ledger entry is never read, so the
player loses 50 mana for nothing. Same shape for the 8-stone pack, 60-mana rune-power, prophecy
faith/seal-preview, cave-in stones-gain silence outcome (`data/events_v1.json:1415-1421`), and the
`heavy_magic` curse (graft fees unchanged, `scripts/game.gd:3447`). This also breaks the binding design
rule at `docs/design/run_v3/EVENTS_V2.md:13`. The existing test enshrines the stub:
`tests/test_events_v3.gd:151-155` asserts "pack recorded in ledger", `:239-249` calls `ledger_take`/
`ledger_mult` directly — the same API-direct test pattern that hid CODE_REVIEW core1 in November
(`docs/CODE_REVIEW_2026-11-01.md:20`).

**A-04 (P1) — Menu v3 surfaces keyed on process static.** Same root cause as A-01, wider blast radius:
faith-tree-as-menu-view (`ui/meta_menu.gd:198`), keeper plaque (`:229`), and six more `new_runs_v3` reads in
the menu (grep: `ui/meta_menu.gd:229,310,339,663,722,950`). For an old-save player the menu shows the v3
account surfaces while the run itself plays by pre-v3 rules (`RunV3.active` false,
`scripts/run_v3.gd:20-21`); `docs/DECISIONS.md:3054` even keeps the old KRP engine alive for the old mode.
Presentation and rules can disagree in both directions (a `--script` run with `run_v3` arg gets old menu
surfaces under v3 rules).

**A-11 (P2) — Crit twin divergence.** See S5. Player-visible effect today: none (Godot is the shipped game;
Python is a measurement reference whose crit scenarios will not reproduce Godot per-hit outcomes, and would
silently ignore future inc/more crit nodes). Wrong-gameplay risk is to *balance conclusions drawn from the
reference*, not to players.

**A-26 (P2, fragile) — Loading warmup global-state restore across awaits.** `_loading_warmup`
(`scripts/game.gd:486-594`) mutes the audio bus at `:578-590` with several `await` points in between
(`:551`, `:554`, `:572`, `:586`, `:589`); if the scene is torn down mid-warmup (quit to menu, crash), the
restore at `:590` may never run — trigger UNVERIFIED (no execution). It also reaches into another object's
private field: `cam_rig._target` at `scripts/game.gd:514`. Script runs skip the whole path (`:487`), so no
headless test covers the restore.

**A-27 (P2, fragile) — Last-game-wins static context.** `scripts/artifacts.gd:11` keeps a static WeakRef to
the live game, set on every `_init` (`:80`), used by static text helpers (`:82-84`). In processes that hold
two games (dev-map parking `scripts/game.gd:305-316`, test runner creating games back-to-back
`tests/run_all.gd:72-96`), static text silently uses whichever game was constructed last. No wrong-output
scenario was demonstrated; flagged as fragile coupling, not a proven bug.

**A-28 (P2, fragile, UNVERIFIED) — Unguarded empty-map return.** `WorldGen.generate` returns `{}`
(`scripts/world/world_gen.gd:28`) if every layout-v5 size fails; `world_runtime.make_visibility` then reads
`map.size.x` unguarded (`scripts/world/world_runtime.gd:64`). Whether all sizes can fail for a real seed is
UNVERIFIED (seeds are validated 300/300 in docs, but that predates the v5 loop).

**Minor verified non-bugs (checked, do not "fix"):** VFX gameplay callbacks — all call sites pass empty/noop
callables and damage is scheduled in combat (§1), so `CLAUDE.md:63-64` "gameplay callbacks never depend on
VFX" holds. Atomic save — read-back verified (`scripts/save_system.gd:280-307`). `world_click` single owner
— `ui/world_input.gd:22` forwards to `game.world_click` and accepts the event (CODE_REVIEW core1 stays fixed).

## 4. EXPLANATIONS (player-facing text)

**E1 (P2) — Every attacker body tooltip shows range 3.5; actual range is 4.0.**
`ui/merchant_skin.gd:54-56`: if the body def has no top-level `"range"`, fall back to `3.5 + range_add`.
No attacker body in `data/tower_bodies_v2.json` has a top-level `range` (the single `"range": 1.8` at
`data/tower_bodies_v2.json:101` is ricochet's *mechanic value*, nested under `values`). Runtime range is
`tower_range(level) = spec.reference.tower_range_tiles (+1 on high ground)`
(`scripts/game.gd:822-823`; spec value 4.0 at `data/rune_mechanics_v1.json:20`), used by
`scripts/tower.gd:289-298` and the build preview (`scripts/game.gd:2353-2354`). So shop/armory tooltips
(`ui/merchant_skin.gd:125`, `ui/hud_tooltip.gd:170`) understate range by 0.5 tiles for all attackers, and
for supporters the tooltip fallback is 3.0 (`ui/merchant_skin.gd:53`) vs runtime `SupportData.reach`
(0.0 when no reach key, `scripts/support/support_data.gd:45-50`) plus possible `support_radius` mods
(`scripts/tower.gd:290-292`). The UI re-implements range instead of asking the runtime — see R4.

**E2 (P2) — Artifact numbers ignore run scaling.** Descriptions interpolate raw catalog params
(`ui/i18n.gd:52-68`), formatting each numeric param (and its `_pct` twin) straight from
`data/artifacts_v1.json`. Runtime reads the same params through `ArtifactEffects.param`
(`scripts/artifact_effects.gd:34-41`), which applies v3 overrides and `SpecArtifacts.scale`
(`scripts/meta/spec_artifacts.gd:75-82`: UA05 head ×1.2 / others ×0.95 on bonus-like params, plus ST3
`artifact_power`). Concrete: R02 "statuses last ×{status_duration_mult}" (`scripts/locale/en.json:1624`,
param 1.2 at `data/artifacts_v1.json:121`) — with artifact-focus active and R02 as head, runtime duration
mult is `1 + (1.2−1)×1.2 = 1.24` (`scripts/meta/spec_artifacts.gd:66-67`, applied at
`scripts/artifact_effects.gd:43-44`); as non-head it is 1.19. The card shows ×1.2 in both cases. The static
`T.t()` has no game context, so it *cannot* show the effective number — structural, not a typo.

**E3 (P2) — `grants_effect` artifact text uses registry defaults.** For artifacts with `grants_effect`,
i18n *replaces* catalog params with `SpecEffects.params_of_effect` registry defaults (`ui/i18n.gd:58-61`).
Runtime for an artifact-granted effect also uses registry defaults (`scripts/meta/spec_effects.gd:87-96`),
but if the same effect is also in the build, runtime uses build-merged params (`:52-54`) and the artifact
grants nothing (`:93-94`) — while the card still shows registry defaults. Mechanism verified; a concrete
mismatched card is UNVERIFIED (needs a node whose flag params differ from its registry row).

**E4 (P2) — Two different "damage" numbers for the same tower.** The tower card DPS label
(`ui/hud.gd:884`) uses `game.tower_dps` over `dmg_log`, which records shield damage + HP-removed damage,
capped — overkill excluded (`scripts/combat.gd:1043`, `:1061-1062`, `:1090`; window logic
`scripts/game.gd:2209-2225`). The damage panel/report read the ledger, whose `total` includes full rolled
amount and `real` includes shield+HP (`scripts/damage_ledger.gd:71-88`; fed at
`scripts/combat.gd:1052`, `:1071`, `:1091`). Same tower, same wave: card DPS can be lower than panel
totals imply, with no label explaining the difference (capped vs rolled). Not a bug in either number —
a missing explanation: the ledger header documents the split for developers
(`scripts/damage_ledger.gd:7-11`), no player-facing text does.

**E5 (P2) — Four number formatters, four precisions.** `ui/i18n.gd:24-26` `%.3f` trimmed;
`ui/merchant_skin.gd:31-36` `%.2f` trimmed (signed variant); `:38-42` `%.4f` trimmed;
`ui/rune_ui.gd:580-582` fixed-decimals. All handle the TR decimal comma, so EN/TR *formatting* parity is
fine and key/placeholder parity is tested (`tests/test_locale.gd:48-51`) — but the same underlying value
renders differently per surface (e.g. 1.25 vs 1.2500-style tails), which reads as inconsistency in
tooltips vs cards. Minor EN grammar: `ev3_fx_coupon` is singular "free graft" while the forgotten-recipe
effect grants count 2 (`scripts/locale/en.json:3443`, `data/events_v1.json:1482-1486`); TR is unaffected.
(Coupon *amounts* are correct, checked: event coupons `discount: 1.0` =
`data/events_v1.json:1080`, `:1484` → mult 0.0 at `scripts/game.gd:1568-1571` = free; bazaar coupon 0.5 at
`data/merchants_v3.json:143-151` matches its "−50%" name — but see A-22: the bazaar product is never created.)

## 5. TANGLED CODE

**Game god object (A-12).** `scripts/game.gd` (3,672 lines, verified end) holds wallet, waves, spawn
scheduling, map travel, v3 state/seals/coupons/salvage, economy proxies, build/ghost/indicators, input,
selection, settings, save/load entry points, dev cheats and audio beds — function list spans
`_ready` (`:267`) to `_update_audio` (`:3629`). CODE_REVIEW core3 (Nov 1) already deferred extracting a
build/indicator controller; it is still inline (`_update_indicators`, `:2649`; `_update_ghost`, `:2305`;
overlays `:168-176`; `world_click`, `:2830`). Every subsystem takes the whole `game` and reads siblings
through it (`CLAUDE.md:40-42` states this openly). Members are untyped (`var combat`, `var hud`, …,
`scripts/game.gd:59-83`), so refactors are grep-and-pray: the defensive `game.get("mods") != null` pattern
appears in hot paths (`scripts/combat.gd:1355-1362`, `scripts/bazaar_v3.gd:519-521`,
`scripts/meta/spec_combat.gd:9-10`), silently disabling features when a fixture world lacks a member —
convenient for tests, invisible in production failures.

**Static flag soup (A-14).** Twelve `static var new_runs_*` toggles (`scripts/game.gd:178-225`) are the
*only* mechanism keeping frozen test fixtures on old behavior: the runner resets twelve of them per game
(`tests/run_all.gd:58-90`) — but not `new_runs_v3`, which works only because `--script` makes its
initializer false (`scripts/game.gd:225`). Tools flip it ad hoc (`tools/v3_ui_shot.gd:24`,
`tests/v3_run_smoke.gd:97` — grep). Static means process-wide and scene-reload-persistent; menu code reads
it directly (A-04). The modifiers these flags set (`scripts/game.gd:334-362`) are then re-checked,
scattered, via `RunV3.active(game)` (grep: 15+ files in `scripts/`, plus UI) and raw
`modifiers.get(...)` reads (`scripts/bodies.gd:115`, `scripts/world/world_gen.gd:47-57`). Adding a feature
generation means touching the flag list, `_ready` modifier block, every `active()` fork, the save codec's
legacy-resolution table (`scripts/save_codec.gd:5-47`), and the test runner's reset list — five places,
none compiler-checked.

**Legacy generations still live (A-15/A-16/A-23).**
- *World:* classic single-path (`scripts/world/world_gen.gd:120` else), roads (`:64-119`), layout v2–v5
  cumulative (`:47-50`), strip/run-v3 (`:14-18`), plus `roads_rev` int versioning (`:58`,
  `scripts/save_codec.gd:10`). All are save-loadable forever (map regenerates from seed+modifiers).
- *Merchants:* V1 pools + V2 offers in `scripts/merchants.gd` (flag at `:17`, archetype remap `:18`),
  V3 bazaar behind forwarders (`:1375-1489`), and bazaar prices still read from **v3 data**
  (`scripts/bazaar_v3.gd:4`, `:862`) while professions/restock read **v4 data** (`:5`, `:614`, `:966-975`).
  Two data generations feed one shop.
- *Bodies/passives:* the passive system was removed from live play (`scripts/towers.gd:3-5`) but its
  validation/refund/migration surface is everywhere (`scripts/save_system.gd:40-44`, `:601`, `:682`;
  `scripts/structures.gd:759`, `:816`, `:1681-1687`; `scripts/merchants.gd:1147-1164`, `:1251-1253`), and
  legacy class towers remain the bot/test build path (`scripts/game.gd:2347`, `:2448-2449`;
  `scripts/tower.gd:406` `configure` beside `configure_body` at `:414`; `Towers.roll_stats` exercised by
  `tests/test_towers.gd:37-44`). `chosen_class` round-trips in saves (`scripts/save_system.gd:57`,
  `scripts/save_codec.gd:77-79`) although no live UI sets it (grep found only save/build-path uses).
- *Saves:* v1–v14 accepted (`scripts/save_codec.gd:52-63`), with a per-path legacy-default table
  (`scripts/save_codec.gd:5-47`) that grows monotonically. `passive_pack_serial` is explicitly kept with
  "no live producer" (`scripts/game.gd:136-137`).
- *Dev/test backdoors in the production root:* `_tool_freeze` behind the `paused` setter
  (`scripts/game.gd:158-164`, comment admits "no player input reaches it" — it exists for tests/bots),
  `_dev_tick` cheat (`scripts/game.gd:3603-3610`), `SessionModes` demo/econ/auto hooks
  (`scripts/game.gd:463-475`), `Bodies.instant`/`legacy_body_hit` measurement statics
  (`scripts/bodies.gd:24-28`: "Never set in play").

**Duplicated rules — Godot vs Python (A-17/A-19).** Twin pairs (headers verified): compiler
`rune_lib.gd`/`resolver.py` (protected by cross-engine parity, `tests/python/compiler_parity.py:58-60`);
combat `combat.gd`+satellites / `sim.py`+satellites (asymmetric split, §1); crit (divergent, S5);
`quality.gd`/`quality.py`; `camp_threat.gd`/`camp_threat.py` (`scripts/camp_threat.gd:103` kept for the
Python test at `tests/python/test_enemies_v3.py:415`); enemy scaling/auras/support/v3
(`enemy.gd`/`enemy_scaling.py`, `enemy_auras.gd`/`enemy_auras.py`, `enemy_support.gd`/`enemy_support.py`,
`enemy_v3_runtime.gd`/`enemy_v3.py` per `docs/CODEMAP.md:487-494`); artifacts
`artifact_effects.gd`/`artifacts.py`; modes `rune_modes.gd`/`rune_modes.py` ("Exact Python twin",
`rules/python/rune_modes.py:3` per codemap); targeting `targeting.gd`/`sim.py` Tower.pick (header claim at
`scripts/targeting.gd:5` per codemap — not re-verified line-by-line); golem/summon decay
(`golem_defense.gd`/`golem_defense.py`, `summon_runtime.gd`/`summon_decay.py` — note Godot's
`summon_runtime` is much wider than Python's 19-line decay twin: meteor lead, wards, ground slam per
`docs/CODEMAP.md:127`); build mods `build_mods.gd`/`v3_mods.py` (`rules/python/v3_mods.py:1-3`).
One-sided by decision: supporter (§2 S7), pace scale, lanes/camps, world gen, merchants, structures,
meta account/trees (level curve's twin is a *tool*, `tools/meta/level_sim.py`, per
`scripts/meta/progression.gd` header in codemap — the curve source of truth lives outside `rules/python/`).

**Compiler→runtime inversion (A-18).** `scripts/rune_lib.gd:16` preloads `combat.gd`;
`_check_families` (`scripts/rune_lib.gd:114-119`) validates spec families against `Combat.has_family`,
which consults the *static mutable* `custom_payloads` registry (`scripts/combat.gd:27`, `:101-110`).
Python validates against a static set (`rules/python/resolver.py:24-33`) with no sim import. Consequence:
the extensibility registry (test at `tests/test_extensibility.gd:54-57`) changes compiler validation
process-wide until unregistered — by design there, but it means "compiler" and "runtime" cannot be reasoned
about (or loaded) independently in Godot.

**UI vs logic duplication (E1/E2 are instances).** `ui/merchant_skin.gd` re-derives body range, supporter
reach, potency (`:111` duplicates `scripts/support/support_data.gd:53-54` usage in
`ui/hud_tooltip.gd:165`) and formats numbers three ways (§4 E5). Counter-example done right:
`scripts/meta/tree_text.gd` generates tree-node text from the same effect entries the runtime reads
(`docs/CODEMAP.md:178`), and `ui/structure_decision.gd` (2,550+ lines) really is render-only — it reads
`decision_view()` and calls `structures.choose/cancel` (`ui/structure_decision.gd:458-471`, `:2318-2428`),
matching its header claim at `:22`. The 2,550-line size is rendering breadth (dioramas, cards, relic views),
not transaction logic.

**Dead / compat code (A-22).** Verified by grep over `scripts/` (definitions only, no callers):
`events.ledger_mult` (`scripts/events.gd:334`) and `ledger_take` (`:349`) — the latter is called only by
tests (`tests/test_events_v3.gd:154`, `:246`); bazaar's private duplicate `_ledger_mult`
(`scripts/bazaar_v3.gd:535-546`) is the live one. Godot `combat.no_spread_gen` (`scripts/combat.gd:396-397`)
returns `UNLIMITED` like `gen_limit` (`:392-393`); no Godot callers found in `scripts/` or `tests/`
(Python `sim.py` keeps its own, codemap `:510`). Bazaar consumable/coupon product: defined in data
(`data/merchants_v3.json:143-151`) and referenced in migration/can-deliver
(`scripts/bazaar_v3.gd:1202-1204`, `:1270-1274`), but product creation (`_restock` match,
`scripts/bazaar_v3.gd:993-1016`) has no `consumable` branch — dead in the v4 flow (event coupons still work,
§4 E5). `ui/stone_decor.gd:3` self-describes as "retained for their invariant tests. Runtime decoration was
removed" — test-only code shipped in `ui/`. `unlocks.cap_item` (`scripts/unlocks.gd:249`) and
`artifacts.reset_catalog` (`scripts/artifacts.gd:34`) remain as public-API keepers (audit-listed,
`docs/REFACTORING_AUDIT.md:77`); callers not verified in this pass.

**REFACTORING_AUDIT.md re-check (A-24).** Still valid: dead-function removals (grep confirms
`cell_flash`, `repeats_in_attack`, `grade_unlock_text`, `picked_slot` absent from `scripts/`);
bodies hardcoded-ID removal (grep for the 13 listed ids in `scripts/bodies.gd`: no matches; dispatch is via
`mechanic(id)`, extensibility test resets registries, `tests/test_extensibility.gd:5`);
combat/rune_lib decompositions exist as described (`combat_fields.gd`, `combat_propagators.gd`,
`meta/spec_combat.gd`, `rune_describe.gd` — headers at `scripts/combat_fields.gd:2-3`,
`scripts/meta/spec_combat.gd:2-4`). Obsolete/regrown: `combat.gd` 1,643 (audit) → 1,910 now (verified end;
satellites grew too, so subsystem size grew, core regrew with V4 state at `scripts/combat.gd:87-94`);
`rune_lib.gd` 1,221 → 1,583 (codemap `:109`); audit's out-of-scope pair `game.gd` 2,147 → 3,672 and
`vfx.gd` 1,405 → 2,430 — the "well-organized, low risk" rationale (`docs/REFACTORING_AUDIT.md:88`) no longer
describes the two largest runtime files; `packs.reset_data` (audit keep-list `:77`) no longer exists in
`scripts/packs.gd` (grep: no `reset`); the i18n cycle fix (audit `:33`, "reads artifacts_v1.json directly")
has regressed to a runtime `load("res://scripts/artifacts.gd")` per artifact-string call
(`ui/i18n.gd:54`, plus `spec_effects` load at `:60`) against artifacts' preload of i18n
(`scripts/artifacts.gd:8`). The headline "11 → 0 cycles" claim is UNVERIFIED now: I did not rerun a
Tarjan pass (no execution environment in this audit), and the i18n edge above is a dynamic `load()`, which a
preload-only scan would miss either way. Disk-cleanup and sandbox-baseline lines
(`docs/REFACTORING_AUDIT.md:21-22`) are UNVERIFIED (historical; baseline predates December mechanics).

**CODE_REVIEW_2026-11-01.md re-check (A-25).** Applied items that still hold (spot-verified): core1
`world_click` single owner (`ui/world_input.gd:22`); core2 session-modes extraction
(`scripts/game.gd:463-475` — file exists, but `game.gd` regrew past its old size for other features);
core4 atomic save, strengthened (`scripts/save_system.gd:286-307`); core7 `can_place`
(`scripts/game.gd:2362-2364`); core10 dmg-log pruning (`scripts/game.gd:2214-2215`). Deferred items:
ui2/ui3 **done** (revisions, §1); ui9 **still valid** — `ui/craft_table.gd:10-22` preloads many modules but
not `hud_widgets` (grep `HW\.` in craft_table: no matches); ui11 UNVERIFIED; core3 **still valid** (above);
core12 **partially done** — `scripts/world/grid_coords.gd:6-8` is the shared TILE/VOX/LEVEL_H source used by
world_builder (`scripts/world_builder.gd:13-15`) and terrain_view, but `game.gd` keeps its own
`LEVEL_H := 0.96` (`scripts/game.gd:37`) and literal `* 2.0` conversions (`:738-739`; also
`scripts/vfx.gd:2428`); world2/4/5/8 **superseded** by `terrain_draw_cache` (`scripts/world/terrain_draw_cache.gd:2-3`
static runs, reveal selects runs). `hud.gd` split (ui1) regressed in size: 470 lines after the split
(`docs/CODE_REVIEW_2026-11-01.md:32`) → 1,256 now (verified end), though the part-files still exist
(codemap `:309-330`).

**Doc staleness cluster (A-10).** `docs/DECISIONS.md:3` "Last update: 2026-11-04" while content runs to
2026-12-10 (`:3106`) — the binding record misstates its own currency. `docs/CODEMAP.md` misses the newest
files: `scripts/world/round_tiles.gd` (exists per glob; world list at `docs/CODEMAP.md:181-224` has no entry
between road_route `:201` and strip_gen `:203`) and `ui/chest3d.gd` (UI list `:268-420` has no entry between
card_v8 `:274` and craft_graph_draw `:278`); several codemap sizes are off by tens of lines (game.gd 3,627
listed vs 3,672 actual). `scripts/combat.gd:2` cites the twin as `runes/mechanics/sim.py` (actual:
`rules/python/sim.py`). None of these change gameplay; all of them tax the next reader — this audit had to
verify sizes by reading file ends.

## 6. REFACTOR OPTIONS (prioritised)

**R1 — Make the events ledger honest (fixes A-02/A-03).** *Benefit:* paid choices and curses do what the
card says; restores `docs/design/run_v3/EVENTS_V2.md:13`. Two shapes: (a) wire consumers for the live axes
(`kill_mana`, `rune_power`, `graft_fee`, `faith_gain`, `stones_gain`, `mana_gain`, `alchemy_exchange`,
`castle_max_hp` delta…) by reading the ledger where the mods-based paths already sit
(`scripts/game.gd:2176`, `:3447`, `scripts/v3_artifacts.gd:159-167`), and deliver `pack` via the existing
bazaar chest path (`scripts/bazaar_v3.gd:1140-1141` `_add_chest` precedent); (b) where no consumer is
planned, remove the effect from `data/events_v1.json` and its `effect_lines` branch — generated data comes
from `tools/events_v2_build.py` (`data/events_v1.json:3`), so fix it there. Also delete the dead
`ledger_mult`/`ledger_take` or make bazaar use the events one (one reader implementation, not two).
*Risk:* medium — ledger entries already in saves must keep loading (they're just data in
`campaign.run["v3"]`, saved via events blob `scripts/events.gd:271`); balance shifts when curses start
biting. *Size:* M (data + ~6 consumer hooks). *Protected by:* `tests/test_events_v3.gd` (must grow
choose→outcome assertions per type; today's ledger-only asserts at `:151-155`, `:239-249` are the hole),
plus a new invariant test: every effect type in data has a consumer or an explicit stub-list entry.

**R2 — One run-mode predicate, flag object instead of statics (fixes A-01/A-04/A-14).** Replace the twelve
`static var new_runs_*` (`scripts/game.gd:178-225`) and scattered `RunV3.active` forks with a single
run-context value built in `_ready` from (args, save modifiers, test injection), passed to subsystems that
currently read statics; menu screens key off the *save's* modifier, not process state. *Benefit:* kills the
Continue-softlock class, makes test fixtures declare their mode instead of flipping globals the runner must
remember (`tests/run_all.gd:79-90` still misses `new_runs_v3` today). *Risk:* high — touches boot order,
save/restore, and every `active()` site; do it as strangler: first add `RunMode` object alongside statics,
migrate menu + events + bazaar, then world-gen flags. *Size:* L. *Protected by:* save tests
(`tests/test_save.gd`), `tests/v3_run_smoke.gd`, layout tests (`tests/test_layout_v2.gd`,
`tests/test_layout_v3.gd`), and a new rendered menu→Continue test with a pre-v3 fixture (the A-01 regression).

**R3 — Extract the build/indicator/input controller from game.gd (core3, deferred since Nov 1).**
Move `_update_indicators` (`scripts/game.gd:2649`), `_update_ghost` (`:2305`), ghost materials (`:2329`),
overlay members (`:168-176`) and `world_click` routing (`:2830`) into a controller that receives a
read-only game snapshot and emits build/select intents; `game.gd` keeps execution (`try_build`, `:2433`).
*Benefit:* `game.gd`'s input half becomes testable without a full scene; shrinks the god object where it is
most entangled with UI. *Risk:* medium — input priority (tutorial gates, `can_act`) is subtle; keep
`world_click` as the single entry (already the contract, `ui/world_input.gd:22`). *Size:* M–L.
*Protected by:* UI/world rendered suites, `tests/test_api.gd`, tutorial tests.

**R4 — One range/number display path (fixes E1/E5).** `merchant_skin.body_range_tiles`
(`ui/merchant_skin.gd:45-56`) should delegate to the same computation as `tower.range_tiles`
(`scripts/tower.gd:289-298`) for a level-0 neutral cell (spec `tower_range_tiles`, supporter `reach` +
mods excluded in shop context, documented), and the four formatters collapse to one `fmt` with explicit
decimals per call site. *Benefit:* tooltips stop lying by 0.5 tiles; EN/TR formatting stays single-sourced.
*Risk:* low (display only). *Size:* S. *Protected by:* `tests/test_descriptions_current.gd`,
`tests/test_explanations.gd` (add a range assertion: tooltip value == `game.tower_range(0)`).

**R5 — Artifact text through the effective-param path (fixes E2/E3).** Replace i18n's raw-catalog fill
(`ui/i18n.gd:52-68`) with a game-aware `artifacts.text(game, id)` that runs params through
`ArtifactEffects.param` (`scripts/artifact_effects.gd:34-41`: v3 override + UA05 scale +
`artifact_power`) and, for `grants_effect`, the run's active effect params (`scripts/meta/spec_effects.gd:99-104`
`p()`), falling back to catalog values pre-run. *Benefit:* cards show the numbers the combat actually uses.
*Risk:* medium — `T.t()` is called from statics without a game (lexicon line at
`scripts/meta/spec_artifacts.gd:92` is a precedent for passing game in). *Size:* S–M.
*Protected by:* `tests/test_artifact_texts.gd`, `tests/test_artifacts_v2.gd` (add UA05-on case: R02 card
shows ×1.24 when head).

**R6 — Restore the audit's i18n↔artifacts decoupling (fixes A-21).** i18n reads
`data/artifacts_v1.json` (+ v3 rows file) directly with a local cache and a local param formatter — exactly
the Nov-21 resolution (`docs/REFACTORING_AUDIT.md:33`) — instead of `load()`ing `artifacts.gd` per call
(`ui/i18n.gd:54`, `:60`). Also collapse the three catalog caches (A-20): `artifacts.gd` merged cache
(`scripts/artifacts.gd:22-28`) should be the only loader; `artifact_effects.gd`'s separate `_data`
(`scripts/artifact_effects.gd:26-29`) reads the same file through the same path. *Benefit:* dependency
direction matches the documented DAG; artifact strings stop triggering catalog merges as a side effect.
*Risk:* low–medium (must preserve v3-row merge and registry-default params behavior from R5).
*Size:* S. *Protected by:* `tests/test_i18n.gd`, `tests/test_artifact_texts.gd`, `tools/compile_all.gd`.

**R7 — Combat parity harness + crit algebra alignment (fixes A-11/A-29).** Extend the compiler-parity
pattern (`tests/python/compiler_parity.py:58-60` dumps Godot results and diffs in Python) to a fixed set of
sandbox scenarios: same recipes → compare `combat.stats`/`damage_real` envelopes with documented Godot-only
axes (scale, lanes, supporter) excluded or normalized. Align `crit.py:values()` with BuildMods order by
routing through the existing `v3_mods.BuildMods` twin (`rules/python/v3_mods.py:520` API list) instead of
the flat dict at `rules/python/sim.py:330`; document the hash difference (or seed both from a shared
table) in both headers. *Benefit:* balance conclusions from the reference become trustworthy for crit/mod
builds; drift like S5 becomes a red test instead of a discovery. *Risk:* medium (scenario tolerance design;
Godot cell targeting vs Python continuous radius means exact equality is impossible — compare distributions
and event counts, as `tests/test_mechanics.py:25-39` stat diffing already does per-engine).
*Size:* M. *Protected by:* the harness itself + `tests/python/test_crit_v3.py`, `tests/test_crit_v3.gd`,
sandbox smoke (`tools/sandbox.sh` per `AGENTS.md` acceptance list).

**R8 — Split vfx.gd implementation behind its facade (revisit audit out-of-scope).** Move movers
(`scripts/vfx.gd:592-721`), field volumes/strips/routes (`:1341-1712`), ribbons/links (`:2195-2416`) into
`scripts/vfx/` modules (the kit/monitor/enemy_fx precedent at `:20-23` shows the pattern works), keeping
every public call site unchanged. *Benefit:* the largest presentation file becomes navigable; field/ribbon
code stops interleaving with facade delegation. *Risk:* medium-high (rendering regressions are visual;
headless tests are blind to them). *Size:* L. *Protected by:* rendered/UI suites and vfx size/flow tests
(named in DECISIONS measurement sections, e.g. `docs/DECISIONS.md:1807-1809` counts) — run on host GPU,
not headless.

**R9 — Documentation regeneration pass (fixes A-10).** Regenerate `docs/CODEMAP.md`
(`python3 tools/code_map.py`, per `CLAUDE.md:15-16`), fix the DECISIONS date line (`docs/DECISIONS.md:3`),
save-version header (`scripts/save_system.gd:12`), twin paths (`scripts/combat.gd:2`,
`scripts/crit.gd:3`), Penpot headers (`ui/skin.gd:2-3`, `ui/merchant_skin.gd:2`), and the superseded v3-flag
note (`docs/DECISIONS.md:3016`). *Benefit:* the next audit starts from true maps. *Risk:* ~zero.
*Size:* XS. *Protected by:* none needed (docs); verify with `tools/compile_all.gd` that headers match code.

## 7. TEST GAPS (architecture area)

**TG1 — No consumer/outcome test for ledger effect types.** `tests/test_events_v3.gd:151-155` asserts a pack
is "recorded in ledger"; `:239-249` asserts `ledger_take`/`ledger_mult` return values. Nothing asserts a
player-visible outcome (pack delivered, faith gained, seal choices +1, curse applied) — because there is
none to assert (A-02/A-03). Needs: per-type choose→world-state integration tests through the real panel path
(`structures.choose`), mirroring the real-input lesson of CODE_REVIEW core1.

**TG2 — No cross-engine combat equality.** Compiler parity is genuinely cross-engine
(`tests/python/compiler_parity.py:58-60` runs Godot as subprocess). Combat parity is per-engine goldens:
Python `tests/python/test_mechanics.py:17-39` checks stats against `scenarios.json` thresholds; Godot has
its own mechanics tests (`tests/test_mechanics_v2.gd`, `tests/test_mechanics_v3.gd` in glob). Drift axes
deliberately excluded are documented (S7), but *undocumented* drift (crit hash/algebra, S5) is invisible:
`tests/python/test_crit_v3.py:41-48` asserts rate in a band, never sequence equality with Godot.

**TG3 — Locale test is semantics-blind.** `tests/test_locale.gd:47-51` asserts identical key sets and
identical placeholder *names* EN/TR. It cannot catch E1 (3.5 vs 4.0), E2 (×1.2 vs ×1.24), or formatters
differing per surface (E5) — all pass today. Needs value-level assertions joining text to runtime
(e.g. tooltip range == `tower_range(0)`; R02 card == effective param under UA05).

**TG4 — No dependency-graph regression test.** The Nov-21 audit's Tarjan verification
(`docs/REFACTORING_AUDIT.md:28`) left no test I could find in `tests/` (glob shows `test_extensibility.gd`
for registries, nothing for preload cycles — stated as "not found", not "proved absent"). The i18n
regression (A-21) is exactly the kind of edge such a test catches; a `tools/` graph checker wired into
acceptance would also catch `rune_lib → combat` inversions if policy changes.

**TG5 — Loading/warmup paths are structurally untested.** Script runs skip both loading screens
(`scripts/game.gd:487`, `ui/v3_transition.gd:43-44`, `ui/loading_screen.gd:21-22`), so the A-01/A-26 paths
(audio-mute restore, dual-screen finish ownership) only exist in real launches. A rendered test that
launches menu→Continue with a pre-v3 fixture save (real play flags, not `--script` defaults) is the only
way to cover it.

**TG6 — Static-flag reset list is hand-maintained and already incomplete.** `tests/run_all.gd:79-90` resets
12 statics per `fresh_game`; `new_runs_v3` is covered only implicitly by its `--script` initializer
(`scripts/game.gd:225`). Any new flag added to `game.gd` without a runner entry silently leaks across
tests in the same process. A startup assertion (runner resets exactly the declared flag set) or the R2
flag object closes this.

**TG7 — `effect_lines` vs `apply_effect` consistency is untested.** The panel text generator
(`scripts/events.gd:1595-1645`) and the applier (`:661-783`) are separate hand-written switches over the
same data; nothing asserts every promised line corresponds to a consuming branch (this is how A-02 shipped
with a 619-check suite, per `docs/design/run_v3/EVENTS_V2.md:39-40`). A data-driven test — for every
effect in `data/events_v1.json`, `effect_lines` non-empty ⟺ `apply_effect` changes observable game state —
would have caught it.

---

UNVERIFIED summary: A-01 execution (softlock by code inspection), A-26 trigger, A-28 trigger, E3 concrete
card, full-cycle-graph status, sandbox-baseline currency, `targeting.gd`↔`sim.py` line-level parity,
ui11. Everything else above was read at the cited lines.

REPORT COMPLETE
