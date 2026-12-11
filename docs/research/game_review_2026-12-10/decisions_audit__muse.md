# DECISIONS vs implementation audit — RuneCraft (last ~40 sections, DECISIONS.md:2239–3116)

Scope: `game/docs/DECISIONS.md` read from line 2239 (enemy-feel decision) to EOF (3116),
i.e. the last 41 headings, walked newest-first. This is a text-only copy: `game/` contains
no `assets/` or `production/` directory (directory listing, 13 entries), so every GLB/model
claim below is **UNVERIFIED** here and rests on code/data references only. Newer DECISIONS
entries override older ones per `game/CLAUDE.md:9-10`; several "contradictions" are
in-range supersessions whose older text was never struck — they are flagged as stale-spec
where the code follows the later decision.

## Summary table

| id | type | severity | title | file:line |
|---|---|---|---|---|
| BUG-1 | BUG | P1 | Castle-tower displayed price ≠ charged price (maps >1) | `game/scripts/bazaar_v3.gd:715-725,868-874,890-893` vs `game/scripts/game.gd:2372-2381,2401-2404` |
| BUG-2 | BUG | P1 | Champion-chest fallback can add a permanently unbuyable rune/mega chest | `game/scripts/bazaar_v3.gd:1101-1106,314-316,1252-1253` |
| BUG-3 | BUG | P2 | Money-changer exchange bypasses map price scale and resets every wave; visitor `exchange_bought` never set | `game/scripts/bazaar_v3.gd:840-842,851-853,1087-1089` |
| SPEC-1 | SPEC | P2 | `new_runs_v3` "closed until playable, `--run_v3` opens it" is stale; v3 is ON for real play | `game/docs/DECISIONS.md:3016` vs `game/scripts/game.gd:222-225,346-347` |
| SPEC-2 | SPEC | P2 | Intro decision "×0.12 speed, ≤4 s, input ignored" superseded by full pause (`HOLD 0`) | `game/docs/DECISIONS.md:2828-2854` vs `game/scripts/intro_director.gd:3-5,10` |
| SPEC-3 | SPEC | P2 | Castle4 decision applies only to non-v3 road maps; v3 (default) uses castle5 | `game/docs/DECISIONS.md:2896-2902` vs `game/scripts/world_builder.gd:229-237` |
| SPEC-4 | SPEC | P2 | World-spread spacing "×1.5" contradicted by `SCALE := 1.15` (deliberate shrink, DECISIONS not updated) | `game/docs/DECISIONS.md:2983-2985` vs `game/scripts/world/world_spread.gd:5-8` |
| SPEC-5 | SPEC | P2 | Supporter speed 0.90 in data vs 0.95 in DECISIONS speed table | `game/docs/DECISIONS.md:2255-2256` vs `game/data/rune_mechanics_v1.json:5845` |
| SPEC-6 | SPEC | P2 | Compact 52×52 is no longer the default new-run world (roads_v1/run_v3 bypass it) | `game/docs/DECISIONS.md:2261-2264` vs `game/scripts/game.gd:354-362` |
| SPEC-7 | SPEC | P2 | "Every panel closes with X + Esc only" contradicted for pack/chest panels (Esc consumed, X prompts discard) | `game/docs/DECISIONS.md:3036` vs `game/ui/hud.gd:1034-1040`, `game/ui/pack_stage.gd:831-833` |
| SPEC-8 | SPEC | P2 | Banner heights 64/88 px superseded twice (44 → 36); stale 88 px comments remain | `game/docs/DECISIONS.md:2323-2325,2481-2482,2523` vs `game/ui/rune_ui.gd:279`, `game/ui/structure_decision.gd:45` |
| SPEC-9 | SPEC | P2 | Loot-feel v1 "3.2 s idle auto-open" and "best card pre-selected" superseded 9 Dec; dead code remains | `game/docs/DECISIONS.md:2934-2936` vs `game/ui/pack_stage.gd:28,489-490,766-782` |
| SPEC-10 | SPEC | P2 | Run-v3 "wave budgets ×1.6" has no multiplier in code; budgets are absolute (baseline UNVERIFIED) | `game/docs/DECISIONS.md:3013` vs `game/scripts/run_v3.gd:79-82`, `game/data/run_v3.json:116-132` |
| SPEC-11 | SPEC | P2 | "Numbers = single file `run_v3.json`" false; v3 reads biomes/merchants/artifacts/events/faith files too | `game/docs/DECISIONS.md:3015` vs `game/scripts/run_v3.gd:6-7`, `game/scripts/bazaar_v3.gd:4-5` |
| SPEC-12 | SPEC | P2 | Biomes "deferred (K45)" — implemented | `game/docs/DECISIONS.md:3014` vs `game/scripts/run_v3.gd:365-422`, `game/scripts/game.gd:348-352` |
| SPEC-13 | SPEC | P2 | Combine-on-tower requires *canonical-identical* tree, stricter than "same rune + grade" | `game/docs/DECISIONS.md:3059` vs `game/scripts/rune_store.gd:327-341` |
| SPEC-14 | SPEC | P2 | Audio "only approved sounds play" superseded in-effect by candidates-default-on (same-section later bullet) | `game/docs/DECISIONS.md:2624-2625,2656-2657` vs `game/scripts/audio/audio_director.gd:6,113` |
| SPEC-15 | SPEC | P2 | Damage-panel hover "gold voxel diamond + body pulse" reduced to a 1.06 scale tween | `game/docs/DECISIONS.md:2343-2344` vs `game/scripts/tower.gd:233-241` |
| EXPL-1 | EXPL | P2 | Level-curve `measured` block still describes the old 37.63 curve (total 134340 XP) while live curve is 35·L^0.25 (7,165 XP note) | `game/data/meta/progression_v1.json:8-18` |
| EXPL-2 | EXPL | P2 | No-scrollbars rule vs visible styled craft-inventory scrollbar | `game/docs/DECISIONS.md:2390-2396` vs `game/ui/hud_craft_page.gd:61-73` |
| EXPL-3 | EXPL | P2 | Badge-inset ≥10 px rule vs stack badges flush to slot edge (`size.x-1`) | `game/docs/DECISIONS.md:2320-2322` vs `game/ui/slot.gd:210,234,236`, `game/ui/widgets.gd:12` |
| EXPL-4 | EXPL | P2 | 14 supporter glyphs never landed; runtime data still borrows attacker icons ("placeholder") | `game/docs/DECISIONS.md:2350-2352` vs `game/data/supporter_bodies_v1.json:5,8` |
| EXPL-5 | EXPL | P2 | Dead showcase chest fails with misleading `merchant_full` reason, no notify | `game/scripts/bazaar_v3.gd:83-84,1252-1253` |
| EXPL-6 | EXPL | P2 | Spec `economy.currencies` prose still describes passive mana income that Gameplay V2 disabled (player visibility UNVERIFIED) | `game/data/rune_mechanics_v1.json:558` vs `:595` (`passive_mana:false`) |
| TANG-1 | TANGLED | — | Two full merchant systems live side-by-side (classic `merchants.gd` vs v3 `bazaar_v3.gd`), gated by `run_v3` | `game/scripts/bazaar_v3.gd:514-515`, `game/scripts/run_v3.gd:20-21` |
| TANG-2 | TANGLED | — | Identical rarity/grade price tables duplicated in code and data (drift risk; also enables BUG-1) | `game/scripts/game.gd:2367-2368` vs `game/data/merchants_v3.json:28-41` |
| TANG-3 | TANGLED | P2 | Dead loot-v1 code in pack stage (`AUTO_REVEAL_S`, `_preselected`, unused rarity `order`) | `game/ui/pack_stage.gd:28,51,485-486` |
| TANG-4 | TANGLED | P2 | Sine-ritual audio (`ritual_audio_v8`) still live; DECISIONS said it goes when approved counterparts arrive | `game/docs/DECISIONS.md:2625` vs `game/ui/ritual_audio_v8.gd:21`, `game/ui/reward_fly.gd:766` |
| TANG-5 | TANGLED | P2 | Perf tool still reads removed `enemy.stun_icd` field | `game/tools/perf_v2_sandbox_trace.gd:50` (no `stun_icd` in `game/scripts/enemy.gd`) |
| TANG-6 | TANGLED | — | Legacy body-pack path still caps grade via unlocks while bazaar band path deliberately bypasses the cap | `game/scripts/packs.gd:41-55` vs `game/scripts/bazaar_v3.gd:254-257` |
| TANG-7 | TANGLED | — | Dead v3 data keys (`catalogue`, `include_exchange`) never read by bazaar | `game/data/merchants_v3.json:18` (grep: no reader in `bazaar_v3.gd`) |
| TEST-1 | TESTGAP | — | No price-parity test (displayed vs charged castle-tower price); only free-supporter case checked | `game/tests/test_v3_stats.gd:929-933` |
| TEST-2 | TESTGAP | — | No champion-chest test with an empty rarity band at all sizes | `game/tests/test_bazaar_v3.gd:59-98` (happy path only) |

No P0 (crash/softlock/save-loss) was verified in the audited range. Save publication is
implemented as decided (encode → loader `check()` → `.tmp` → read-back compare → rename,
rejected candidate preserved): `game/scripts/save_system.gd:286-310`.

---

## 1. HOW IT WORKS NOW

**Run-kind gating is the master switch.** `RunV3.active(game)` is exactly "the run carries
the `run_v3` modifier" (`game/scripts/run_v3.gd:20-21`). New real-play runs set it
(`game/scripts/game.gd:346-347`, because `new_runs_v3 := not --script` at
`game/scripts/game.gd:225`); script/test processes therefore default to the classic flow.
Roads_v1 and the compact 52 world are then skipped by construction
(`game/scripts/game.gd:354-362`). Almost every audited decision is implemented as
"v3 branch first, classic branch untouched", which is why superseded-looking code paths
remain live (TANG-1).

**Enemy HP (newest decision, DECISIONS:3106-3116).** `game.enemy_map_index()` returns 1
for v3, killing the classic per-type `map^(map-1)` exponent (`game/scripts/game.gd:1937-1940`);
the v3 wave-HP curve is `RunV3.hp_mult(tier, wave)` × seal HP (`game/scripts/game.gd:1961-1962`,
`game/scripts/run_v3.gd:47-50`). Classic runs keep the stacking. The `hp_growth 1.35`
proposal is correctly **not** applied: `game/data/run_v3.json:65` still reads 1.55.

**Merchants v4 / chests / poison (DECISIONS:3068-3104).** Two data files are active at once:
`bazaar_v3.gd` loads `merchants_v3.json` for prices/packs/bands and `merchants_v4.json` for
castle/professions/capacity (`game/scripts/bazaar_v3.gd:4-5,612-615`). Castle towers start
at 4 and gain 1/map to max 8 (`game/scripts/bazaar_v3.gd:682,1044-1048`;
`game/data/merchants_v4.json:8-9`); castle runes are 8 with a one-time category letter when
more than 8 families are open (`game/scripts/bazaar_v3.gd:622-626,661-671,1070-1073`).
Prices scale ×(1+0.12·(map−1)) in `_price` (`game/scripts/bazaar_v3.gd:890-893`) and purchase
counters reset at map start (`game/scripts/bazaar_v3.gd:1049-1051`), with intra-map rune
decay hard-skipped for v3 (`game/scripts/economy.gd:92-94`). Chest rarity bands and grade
tables are data (`game/data/merchants_v3.json:52-106,164-211`), rolled band-first in
`game/scripts/bazaar_v3.gd:242-258`; a pack whose band has no open item is not offered
(`pack_open`, `game/scripts/bazaar_v3.gd:314-323`). Poison: `heal_supp` 0.20→0.40 by grade
is on the native op (`game/data/rune_mechanics_v1.json:1755-1803`); corrosion `acid_shred`
0.02/0.025/0.03 (`:1769,1777,1785`) is read per-stack in `effective_armor`
(`game/scripts/enemy.gd:709-721`); `heal_suppression→corrosion` migrates saves
(`game/data/rune_mechanics_v1.json:6407-6409`, `game/scripts/rune_slot_migrations.gd:25-35`).

**Map transition / double wave / castle court.** Towers/inventory/armory dissolve at 60 %
salvage plus map bonus (`game/scripts/game.gd:1589-1612`), counters reset, artifacts carry
(`game/scripts/game.gd:1343-1360`). Double wave is allowed only on normal maps with disjoint
non-final camp plans (`game/scripts/game.gd:1508-1520`) at ×1.25 (`:1498-1501`). Castle
wings/booths are a fixed axis plan; unusable slots stay empty (`game/scripts/castle_court.gd:24-28,76-80`),
world POIs are never mounted (`game/scripts/castle_court.gd:2-13`).

**Events/faith/profiles.** v2 letters: story + outcome lines from data, delayed/follow-up/
silence effects, hidden chances (`game/scripts/events.gd:1403-1443,1529-1644` — grep-verified
ranges); merchant events require the profession to be resident
(`game/scripts/events.gd:459-461`). Faith-tree edits are locked mid-run
(`game/scripts/meta/faith_tree.gd:79,95-96,116`) and mechanics are gated to ≤1 between runs
(`game/scripts/meta/faith_tree.gd:84-86`, `game/data/run_v3.json:319`). A profile is a whole
save slot, first slot = legacy root files, script processes blind
(`game/scripts/meta/slots.gd:2-7,23-24,76-79`). V3 camp bosses grant 0 HRP
(`game/scripts/meta/meta_rewards.gd:76-82`).

## 2. SPEC vs IMPLEMENTATION (per-decision status, newest first)

Implemented as written (evidence in §1 or cited inline): single HP scale
(3106); merchants v4 castle/professions/residents/champion kinds/price formula/count
resets (3082-3104, exceptions BUG-3 and the rune-merchant additions below); chest bands,
grade gamble, no-sale-if-empty, artifact-chest pricing (3075-3079, exception BUG-2);
poison/water (3068-3073); profile slots, no-KRP-in-v3, keeper band, tree beads/names,
castle court (3050-3066, exception SPEC-13); events v2, single-stone tree + run-lock,
difficulty numbers, Poison-Trail recursion fix (3034-3048:
`game/data/run_v3.json:65,68,73`; `game/scripts/v3_artifacts.gd:417-435`);
faith-tree v2 axes + v3 HUD placements (3025-3032); double wave (3019-3022);
run-v3 scope items 6 maps/carry/salvage/no-exploration/artifacts-all-slots/faith+level
(3002-3013 partial — see SPEC-10/11/12); summon decay stretch 1.6 + 1.5 s respawn
(2997-3000: `game/data/rune_mechanics_v1.json:6411-6414`, `game/scripts/tower.gd:923,970`);
enemies-v3 kinds and 2-tile auras (2990-2995, data-side verified; models UNVERIFIED);
curses v1 (2721-2729: `game/data/structures_v1.json:239-293` per sub-audit, belt logic
`game/scripts/artifacts.gd:46-61` verified); Model A/no tactical pause/manual start/
no passive mana/combat lock/direct-grade shop (2737-2759:
`game/data/rune_mechanics_v1.json:595,5370-5371`, `game/scripts/game.gd:896-913`);
roads r5/reveal 10.5/champion rout zero-reward
(`game/data/world_v1.json` values and `game/scripts/world/wave_director.gd:31-41` per
sub-audit; castle damage 4/6/8/10 verified at `game/data/camps_v2.json:263-291`,
reader `game/scripts/enemy_camps.gd:354-360`); water Candidate E + migrations
(2773/2833: `game/data/rune_mechanics_v1.json:2048-2054,2076-2078,6401-6405`);
tower-price model (2811-2816: `game/data/camps_v2.json:303-309`,
`game/scripts/economy.gd:116-149`); tutorial separate-run/no-autosave (2824-2831);
castle approaches `roads_rev=3` (2888-2893); front-marker ranks R0-R4
(`game/scripts/world/front_markers.gd:8-13,64`); QOL-N numbers 0.85/12/0.5-decay/push 0.6
(`game/data/rune_mechanics_v1.json:550-556,630-632`); 6 base slots + GA_first 0-cost +
GA_slot7/8 prerequisite chain (2278-2294/2336-2338:
`game/data/meta/grace_v3.json:2104-2133,2164-2211`, `game/scripts/meta/tree_engine.gd:258-261`);
charm bag S02 (2267-2275: `game/scripts/artifacts.gd:514-529`, full-bag 40 mana at
`game/data/rune_mechanics_v1.json` artifact params per sub-audit);
build blocks 6³/1.5 s (`game/scripts/vfx/voxel_build.gd:12-13`);
mix_release meet band [0.2, 0.95] (`game/data/rune_mechanics_v1.json:5234-5242`);
E02 dead-code removal (2310-2311: zero `stun_icd` in `scripts/`/`rules/` — exception TANG-5).

Partial / contradicted / stale (details in summary table):

- **SPEC-1** — Quote: "`game.gd new_runs_v3` iş paketleri oynanabilir olana kadar kapalıdır;
  `--run_v3` ile açılır" (DECISIONS:3016). Code: ON for real play since 2026-12-08,
  scripts off (`game/scripts/game.gd:222-225`).
- **SPEC-2** — Quote: intros run at "mevcut hızın 0,12 katı… en çok 3,7 saniye", explicitly
  "not a tactical pause" (DECISIONS:2828-2854). Code: `HOLD := 0.0` full pause until key/click
  (`game/scripts/intro_director.gd:3-5,10`), sim multiplier 0 while holding
  (`game/scripts/game.gd:890`). The later line "enemy / tower intros pause and wait for input"
  (DECISIONS:2988) is what the code does; the 2-Dec rationale is dead text.
- **SPEC-4** — Quote: "spacing ×1.5" (DECISIONS:2983). Code comment admits the shrink:
  "was ×1.5, which pushed seed 3 to 86×86", `SCALE := 1.15`
  (`game/scripts/world/world_spread.gd:5-8`). Gameplay-relevant doc drift.
- **SPEC-5** — Quote: "`mage`/`support` **0,95**" (DECISIONS:2255-2256). Mage is 0.95
  (`game/data/rune_mechanics_v1.json:5901`) but support is 0.9 (`:5845`). All other table
  values match (`:5738,5764,5791,5818,5942`).
- **SPEC-7** — Quote: "her panel/sayfa yalnız sağ üst X + Esc ile kapanır" (DECISIONS:3036).
  Pack panels consume Esc and cannot close from outside (`game/ui/hud.gd:1034-1040`); the X
  only opens a discard question (`game/ui/pack_stage.gd:831-833`). This follows the later
  user rule recorded in `game/TODO.md:15`, but DECISIONS was never amended.
- **SPEC-9** — Quote: "3.2 s idle opens them… best card pre-selected" (DECISIONS:2934-2936).
  Code: "Nothing turns by itself" (`game/ui/pack_stage.gd:489-490`); nothing is chosen for
  the player, Keep disabled until a pick (`:766-782`). Correct per later user decision;
  DECISIONS loot section is stale.
- **SPEC-13** — Quote: "Kuleye aynı rün bırakılırsa yerinde birleşir (aynı rün + derece)"
  (DECISIONS:3059). Code additionally requires the *identical graft tree* (canonical equal)
  and rejects the combine otherwise, falling back to replacement
  (`game/scripts/rune_store.gd:327-341`). Same root+grade with different grafts does not combine.
- **Castle-rune cap (partial)** — Quote: "8 kale rünü satar" (DECISIONS:3086). Base set is 8,
  but `castle_runes()` appends resident rune-merchant additions, so the sellable set can
  exceed 8 (`game/scripts/bazaar_v3.gd:647-651,776-779`).
- **Artifact-chest card count (partial)** — Quote: "2 / 3 / 4 kart" (DECISIONS:3079). Pricing
  factors exist by shown count (`game/data/merchants_v3.json:200-211`) and the packer draws
  shown from 2-4 (sub-audit `game/scripts/bazaar_v3.gd:1034-1035`), but the static
  `artifact_packs.*.shown` values are all 3 (`game/data/merchants_v3.json:167,178,189`) —
  any other creation path that relies on the table shows 3. UNVERIFIED which paths do.
- **Opening scale (partial)** — Quote: "ölçek hiçbir zaman 1'i aşmaz" (DECISIONS:3080).
  Cards comply (flip `scale:x → 1.0`, `game/ui/pack_stage.gd:567-569`), but the 3D chest
  rig squashes to `Vector3(1.07, 0.9, 1.07)` (`game/ui/pack_stage.gd:466`). Cosmetic.

UNVERIFIED in this copy (code refs exist, assets/tools absent): castle4/castle5/summon-variant/
enemy-model GLB presence; 2D-Factory token counts and the `APPROVED` gate marker
(DECISIONS:2377); HUD nine-slice "tile" publication fix (DECISIONS:2478-2480); voxel-build
shader constants behind `voxel_build.gdshaderinc`.

## 3. BUGS / BROKEN / FRAGILE

**BUG-1 (P1) Castle-tower price shown ≠ price charged.**
Scenario: any run-v3 map 2-6, buy a castle tower. The panel price comes from bazaar
`castle_body_price` → `_price("body", castle=true)`: base 6 (`game/data/run_v3.json:295-298`)
× growth^n × rarity/grade × `income_scale(map)` × shop mult
(`game/scripts/bazaar_v3.gd:715-725,868-874,890-893`;
`income_scale`, `:618-619`). The charge path is `buy_line → game.buy_body →
game.castle_body_price → body_price`, i.e. classic `tower_cost` on the camps_v2 model
(base 7, growth 1.18 split, ×0.85) with **no income scale anywhere**
(`game/scripts/bazaar_v3.gd:728-729`; `game/scripts/game.gd:2372-2381,2401-2404`;
`game/scripts/economy.gd:158-167`; models at `game/data/camps_v2.json:300-309`).
Rarity/grade tables are identical in both paths
(`game/scripts/game.gd:2367-2368` = `game/data/merchants_v3.json:28-41`), so on map 1 a
common G1 body coincidentally rounds to the same 6 stones, but by map 6 the displayed
price carries ×1.6 that is never charged (exact final stones also depend on
`artifacts.merchant_price`, hence "≠" is structural, the precise delta UNVERIFIED).
Affordability is checked against the *charged* price (`game/scripts/game.gd:2389`), so the
panel can show an unaffordable-looking price that succeeds, or vice versa after discounts.

**BUG-2 (P1) Champion chest can be created dead.**
Scenario: late v3 run; player owns every unowned-pool common artifact, kills a fortress
champion. `on_champion_killed` rolls kind×size, downgrades mega→large→small while
`pack_open` fails, and if small still fails it falls back to `kind="rune"`,
`chosen_size = size` — restoring the *original* size (`game/scripts/bazaar_v3.gd:1101-1106`).
Rune packs have no mega (`game/scripts/bazaar_v3.gd:314-316`), so a fortress (mega,
`game/data/run_v3.json:275`) yields a rune/mega showcase entry that `pack_open` rejects
forever: `_can_deliver` returns false with **no notify** (`:1252-1253`), `buy_showcase`
reports the misleading `merchant_full` and never spends or opens (`:83-90`). The chest
sits listed (creation at `:1110-1113`) until map end clears the showcase (`:1052,1083-1084`).
No stones are lost; the champion reward is silently lost for that map.

**BUG-3 (P2) Exchange line ignores the map price scale and its counter resets per wave.**
Exchange price is computed outside `_price`'s income scaling
(`game/scripts/bazaar_v3.gd:851-853` vs `:890`), and `on_wave_cleared` zeroes
`exchange_used` for visitors and residents alike (`:1087-1089`), while the visitor
once-only flag `exchange_bought` is only ever reset to false (`:986`), never set true
(grep: two hits total). Against "sayaçlar harita başında sıfırlanır… Harita içinde düşüş
yok" (DECISIONS:3097) the exchange rate premium therefore drops every wave. Whether
"Ziyaretçi bir kez satar" (DECISIONS:3092) was meant to cover the exchange line is
UNVERIFIED; the code facts are as stated.

Fragile (no live failure verified): the legacy body-pack roll still caps grades through
unlocks (`game/scripts/packs.gd:44-45`) while the bazaar band path bypasses the cap on
purpose (`game/scripts/bazaar_v3.gd:254-257`); today every live body pack has
`rarity_weights`, so the legacy branch (`game/scripts/bazaar_v3.gd:259-268`) is unreachable —
but adding a pack without the key would silently re-impose the tree cap (TANG-6).

## 4. EXPLANATIONS (player-facing text)

- **EXPL-1 (P2)** `game/data/meta/progression_v1.json:8-18`: live curve comment says whole
  tree 7,165 XP at a=35/p=0.25, but the adjacent `measured` block still reports
  `total_xp: 134340`, `max_level: 85` from the old curve. Any surface reading `measured`
  (balance tooling at minimum) shows numbers that differ from the running game
  (`game/scripts/meta/progression.gd:42-44`). Player visibility of this block: UNVERIFIED.
- **EXPL-2 (P2)** No-scrollbars rule (DECISIONS:2390-2396) vs the craft inventory, which is
  deliberately `SCROLL_MODE_AUTO` with a styled visible `VScrollBar` "scrollbar
  affordance on shorter screens" (`game/ui/hud_craft_page.gd:61-73`). At 1080p it fits; on
  shorter windows the game shows exactly what the decision forbids. The code comment owns
  the exception; DECISIONS does not.
- **EXPL-3 (P2)** Badge rule "≥10 px inside" (DECISIONS:2320-2322) vs stack badges drawn
  with their right edge at `size.x-1` (`game/ui/slot.gd:210,234,236`;
  `game/ui/widgets.gd:12`). Quantity badges on rune/tower slots touch the frame.
- **EXPL-4 (P2)** "14 yeni Rün Dili glifi" for supporters (DECISIONS:2350-2352) never
  reached runtime data: the file itself says "Icon: a placeholder existing glyph"
  (`game/data/supporter_bodies_v1.json:5`) and bodies still point at `icon_tw_*` attacker
  icons (`:8,15,22,…`). Players cannot tell supporter bodies apart by glyph.
- **EXPL-5 (P2)** BUG-2's failure surfaces as `merchant_full` (`game/scripts/bazaar_v3.gd:83-84`)
  although the bag is not full — `_can_deliver` returns false silently for closed packs
  (`:1252-1253`).
- **EXPL-6 (P2)** `economy.currencies` prose in the mechanics spec still promises passive
  mana income ("Savaşta +2,5/sn…") (`game/data/rune_mechanics_v1.json:558`) while
  `passive_mana: false` (`:595`). No script reader of `currencies` was found, so player
  visibility is UNVERIFIED; as data documentation it is wrong.
- Poison/water/chest numbers in EN/TR locale were spot-checked and match the data
  (heal/acid params are `{param}`-driven: `game/scripts/locale/en.json:191-194`;
  water pressure radius/percent params at `:227-235`; TR parity at
  `game/scripts/locale/tr.json:191-235`). No numeric mismatch verified there. The old term
  "Hidrostatik" has no hits in either locale (grep, 0 matches).

## 5. TANGLED CODE

- **TANG-1** Classic and v3 merchant engines coexist behind `RunV3.active`:
  `game/scripts/bazaar_v3.gd:514-515` vs the whole classic `merchants.gd` surface.
  Every merchants decision must now be checked in two places (BUG-1 is exactly this seam:
  display in bazaar, charge in classic `game.gd`/`economy.gd`).
- **TANG-2** Rarity/grade price tables exist twice with identical values
  (`game/scripts/game.gd:2367-2368`, `game/data/merchants_v3.json:28-41`). Nothing enforces
  the equality; BUG-1's map-1 coincidence depends on it.
- **TANG-3** Dead loot-v1 remains in `pack_stage.gd`: `AUTO_REVEAL_S` (`:28`, no readers),
  `_preselected` (`:51,206`, only ever reset), and the computed-but-unused rarity `order`
  (`:485-486`). The live rule is documented at `:489-490`.
- **TANG-4** `ui/ritual_audio_v8.gd:21` still synthesizes sine tones and is still played on
  reward landing (`game/ui/reward_fly.gd:766`); DECISIONS:2625 conditioned its removal on
  approved counterparts, which have not replaced it.
- **TANG-5** `game/tools/perf_v2_sandbox_trace.gd:50` reads `enemy.stun_icd`, a field
  deleted from both runtimes per DECISIONS:2310-2311 (zero hits in `enemy.gd` today).
  The tool will error if run.
- **TANG-6** Two grade-cap philosophies in pack rolling (legacy caps, bazaar bypasses) —
  see §3 fragile note.
- **TANG-7** `merchants_v3.json` carries dead legacy keys (`include_exchange`,
  `game/data/merchants_v3.json:18`; legacy catalogue/types per sub-audit) that no v3 code
  reads, while the same file's live `prices` block is load-bearing. Readers must guess
  which half is real.
- Events engine keeps a v1 "ignore card" fallback (`game/scripts/events.gd:185-211`,
  grep-verified) although shipped data is version 2 (`game/data/events_v1.json:2`) and the
  v2 path skips ignore cards (`game/scripts/events.gd:1424`). Harmless but live legacy.

## 6. REFACTOR OPTIONS

1. **Single castle-body price function.** Make `game.buy_body` charge exactly
   `bazaar_v3.castle_body_price` (or have the bazaar display call `game.castle_body_price`
   after applying the v3 scale in one place), and delete the duplicated rarity/grade
   constants in favour of the data table. Benefit: kills BUG-1 and TANG-2; displayed =
   charged by construction. Risk: balance shift on maps 2-6 (prices rise to the displayed
   values) — needs a playtest pass; `paid` stamp on bought bodies changes salvage values.
   Size: small (one call-site change + const removal + parity test).
2. **Fix champion-chest fallback to re-resolve through `pack_open`.** Loop kinds
   (rolled → rune → body) × sizes (rolled → large → small) accepting the first
   `pack_open` pair; add the empty-band test (TEST-2). Benefit: BUG-2 gone, reward never
   silently lost. Risk: minimal; only showcase creation changes. Size: tiny.
3. **Amend DECISIONS with a supersession addendum instead of editing history.** One dated
   block listing SPEC-1/2/4/5/7/9/10/11/12/14 as superseded-by-X with pointers. Benefit:
   future audits stop re-deriving intent; the file's own "newer overrides older" rule
   becomes usable. Risk: none (docs). Size: tiny.
4. **Delete dead surfaces:** pack-stage loot-v1 remnants (TANG-3), `stun_icd` tool line
   (TANG-5), dead `merchants_v3.json` legacy keys (TANG-7), v1 ignore-card fallback once
   save-compat is checked (events). Benefit: fewer live-looking lies. Risk: low; the
   events fallback touches save-old-data paths — keep behind a version check. Size: small.
5. **Re-decide supporter glyphs through the 2D Factory** (the Penpot route in
   DECISIONS:2350-2352 was retired at :2366). Either publish 14 factory glyphs and point
   `supporter_bodies_v1.json` at them, or record a decision that borrowed icons are the
   intended look and delete the stale data note. Benefit: EXPL-4 resolved either way.
   Risk: art task, not code. Size: medium (art) / tiny (decision note).
6. **Unify exchange pricing into `_price`** (apply `income_scale`, set `exchange_bought`
   on visitor purchase, decide per-wave vs per-map reset explicitly in data). Benefit:
   BUG-3 gone and the cadence becomes a data choice. Risk: money-changer economy shifts;
   needs the balance calculator re-run. Size: small.

## 7. TEST GAPS

- **TEST-1** No test asserts displayed castle-tower price == charged price for a normal
  body on maps 1-6; the only parity check covers the free-supporter artifact returning 0
  on both paths (`game/tests/test_v3_stats.gd:929-933`). BUG-1 survives precisely here.
- **TEST-2** Champion-chest tests exercise the happy path with all bands open
  (`game/tests/test_bazaar_v3.gd:59-98`); no case owns all artifacts of a band, so the
  BUG-2 fallback is untested. Also untested: `_roll_artifact_pack_options` returning fewer
  cards than `shown` when the unowned pool is smaller than the draw.
- **TEST-3** No test pins the documented pack-panel close behaviour (Esc consumed, X =
  discard prompt) against DECISIONS:3036, and none asserts `AUTO_REVEAL_S` non-use — the
  SPEC-7/SPEC-9 drift is invisible to the suite. (Absence verified by grep over `tests/`
  for the cited symbols; a full-suite reading was not done — UNVERIFIED beyond grep.)
- **TEST-4** GLB-dependent decisions (castle4/castle5 branches, summon variants, enemy
  model casts) cannot be exercised in this text copy at all; in the full tree they need
  the GPU suites. Their in-tree status here is UNVERIFIED, not passing.
- **TEST-5** No data-consistency test ties `progression_v1.json`'s `measured` block to the
  live curve (EXPL-1), nor the support-speed row to DECISIONS' table (SPEC-5) — both drifted
  silently. A cheap JSON-vs-curve recompute test would catch the class.

REPORT COMPLETE
