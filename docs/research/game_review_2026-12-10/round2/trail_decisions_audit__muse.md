# DECISIONS vs implementation — trail follow-up audit (RuneCraft)

| id | type | severity | title | file:line |
|---|---|---|---|---|
| ND-1 | bug | P1 | Double-wave troops all spawn scaled by the second wave (HP, elite quota) | `game/scripts/game.gd:1690-1697,2067,2082` |
| ND-2 | spec mismatch | P1 | `bazaar_closed` seal has no consumer; bazaar stays open | `game/data/run_v3.json:365-368` vs `game/scripts/locale/en.json:3731` |
| ND-3 | bug | P1 | Seal reward multiplier missing from champion money and artifact rarity | `game/scripts/enemy_camps.gd:405-407`, `game/scripts/v3_artifacts.gd:741-742` |
| ND-4 | text | P2 | Seal panel shows next-map tier inflated by the current seal's tier step | `game/scripts/structures.gd:281` vs `game/scripts/game.gd:1563` |
| ND-5 | bug | P2 | Artifact pack can charge for N shown cards and deliver fewer | `game/scripts/bazaar_v3.gd:211-212,435-444,1036-1037` |
| ND-6 | spec mismatch | P2 | Castle court has 4 booth slots; late-game merchants overflow and get none | `game/scripts/castle_court.gd:28,173` vs `game/scripts/bazaar_v3.gd:698-700,738` |
| ND-7 | spec mismatch | P2 | Faith `shop_price` ("all merchant prices −2%/rank") never reaches rune prices | `game/scripts/bazaar_v3.gd:878,892`, `game/scripts/economy.gd:51-59` |
| ND-8 | tangled | P2 | Map-salvage bonus uses base tier, every other v3 money path uses full tier | `game/scripts/game.gd:1610-1613` |
| ND-9 | tangled | P2 | Events tier fallback reads dead keys (`tier`/`seal_tier_add`); latent today | `game/scripts/events.gd:1030-1034` |
| ND-10 | bug | P2 | Pack curse can land with no upgrade (artifact packs; maxed body/rune cards) | `game/scripts/bazaar_v3.gd:371-405,161-166` |
| ND-11 | test gap | — | No tests pin double-wave per-wave scaling or the seal economy edges above | `game/tests/test_run_v3_live.gd:84-93`, `game/tests/test_v3_seals.gd:29-53` |

Method: I re-opened every file the trail reviewer read or searched (DECISIONS.md newest sections first, then the `enemy_map_index`/`scaled_stats`, merchants-v4, double-wave, poison, slots, castle-court and `run_v3` threads) and verified each suspicion in code/data. Findings already in `existing/decisions_audit__muse.md` appear only as one-liners in **Overlap**; disagreements with that report are in **Disagreements**. GLB/model claims are UNVERIFIED in this text copy (no `assets/`).

## 1. Trail threads that checked out (no new finding)

- **Single enemy HP scale is complete on the live paths.** `enemy_map_index()` returns 1 in run v3 (`game/scripts/game.gd:1939-1942`), spawn passes it (`game/scripts/game.gd:2082`), enemy info (`game/scripts/enemy_info.gd:16`) and golem defence (`game/scripts/golem_defense.gd:18`) do too. The raw `map_index` the trail flagged in `enemy_camps.gd:172,178` is the *classic* branch: v3 returns earlier via `_v3_armies` (`game/scripts/enemy_camps.gd:165-167`), which passes the map's biome slot, not the map index (`game/scripts/enemy_camps.gd:275`), with biome kind-gates deliberately emptied (`game/scripts/enemy_camps.gd:255`). The remaining `scaled_stats(... map_index)` callers are classic/test/dev-lab paths (e.g. `game/scripts/dev/wave_lab.gd:49` resolves a classic campaign wave).
- **Summons wear down as decided, both runtimes.** Stretch 1.6 in data (`game/data/rune_mechanics_v1.json:6411-6414`), Godot decay (`game/scripts/summon_runtime.gd:10-18`, grafted `game/scripts/minis.gd:148-149,203-205`, native respawn `game/scripts/tower.gd:923,970`), Python twin (`game/rules/python/summon_decay.py:4-18`).
- **Poison corrosion parity holds** for DoT statuses: Godot `effective_armor` (`game/scripts/enemy.gd:718-724`) and Python (`game/rules/python/sim.py:108-114`) both sum `max(acid_shred, live mod) × stacks` over poison/burn/bleed/imprint. The Godot-only `sup_armor` term (`game/scripts/enemy.gd:724`) is the supporter aggregate; Python not modelling supporters is the documented conscious difference (`game/docs/DECISIONS.md:2211-2212`).
- **No HRP path is reachable in v3:** camp bosses grant 0 (`game/scripts/meta/meta_rewards.gd:76-82`), and strip maps spawn no POIs (`game/scripts/world/strip_gen.gd:388`), so the unguarded POI-card code in `meta_rewards.gd:143-165` has no live trigger in v3 (fragile, not a live bug).
- **Smith dismantle return path is safe in practice:** the `inv_put` result is ignored (`game/scripts/game.gd:3260`), but the preceding free-slot check (`game/scripts/game.gd:3253`) and `store.put` use the same `inventory_limit()` bound (`game/scripts/rune_store.gd:99-106`, `game/scripts/game.gd:3198-3202`), so the failure branch is unreachable barring state change between check and put.
- **Catalogue counts match the 45+16 decision:** keep+new = 45 pool ids, start = 16 (`game/data/artifacts_v3.json:4,86,616` group starts; `game/scripts/v3_artifacts.gd:29-38`); no entry carries `"impl": "pending"` any more (grep: only the doc line `:3` explains the field), and v3 slot limit is all 8 open (`game/scripts/artifacts.gd:74-76`).

## 2. New findings

### ND-1 — bug — P1 — Double-wave first wave spawns with second-wave scaling
Scenario: run v3, normal map, player starts the double wave (W1+W2). `start_wave` advances the global `wave` by 2 (`game/scripts/game.gd:1690-1691`) and launches both waves (`game/scripts/game.gd:1697`). `begin_directed` correctly builds each camp's army with its own wave number `wn` (`game/scripts/enemy_camps.gd:198-207`) but the stream dict drops `wn`, and `_spawn` scales every troop by the global `wave` (`game/scripts/game.gd:2067` HP base, `:2082` setup wave). Consequences:
- W1 (camp A) troops get `wave_hp(2)` instead of `wave_hp(1)`: in v3 that is ×1.14 HP for the whole first wave (`game/scripts/run_v3.gd:47-50` in-map growth, `game/data/run_v3.json:73`). DECISIONS:3020-3022 specifies only the +25% reward for double wave; no HP increase is decided.
- Elites: `_v3_maybe_elite` keys its quota on the global wave (`game/scripts/game.gd:1486`), so the combined launch shares one wave's quota (1 at tier ≥3, 2 at tier ≥5; `game/data/run_v3.json:162-173`) instead of the per-wave quota in BALANCE §3.2 (`game/docs/design/run_v3/BALANCE.md:70-71`), and earlier-stream (W1) spawns consume it first.
- The same global-wave read affects enemy info and golem HP scaling during a double wave (`game/scripts/enemy_info.gd:14`, `game/scripts/golem_defense.gd:17-20`).
Fix: store `wn` in each stream (`enemy_camps.gd:206`), thread it through `_spawn_rank`/`_spawn` as a wave override used for `wave_hp`, `setup` wave, and the elite quota key. Test: start W1+W2 at tier 1, assert a W1-camp enemy's `max_hp` equals the wave-1 value and a W2-camp enemy's equals wave-2 (existing test only checks counts/multiplier, `game/tests/test_run_v3_live.gd:84-93`).

### ND-2 — spec mismatch — P1 — `bazaar_closed` seal does nothing
Scenario: player picks the Closed Bazaar seal (reward +0.20, `game/data/run_v3.json:365-368`). The panel promises "castle stall and travelling merchants are closed" (`game/scripts/locale/en.json:3731`), but no script reads `bazaar_closed` (grep over `game/scripts` + `game/ui`: only the icon/text-prefix hits in `game/ui/structure_decision.gd:1056` and `game/ui/keyword_text.gd:151`). Castle stall (`buy_rune`/`buy_body`), `buy_once`, `add_to_stall`, and court booths all stay usable, so the seal is a free +20% reward with no downside. `night` and `castle15` by contrast are consumed (`game/scripts/v3_terrain.gd:79-82`, `game/scripts/v3_artifacts.gd:162`).
Fix: gate every bazaar entry point on `RunV3.seal_has(seal_mods, "bazaar_closed")` — castle runes/bodies in game.gd buy paths, `buy_once`/`add_to_stall`/`open_trade` in bazaar, and hide booths in the court — with a closed-panel text. Decide explicitly whether showcase chests count as "castle stall". (Also noted as L-14 in the letters trail report.)

### ND-3 — bug — P1 — Seal reward multiplier missing from champion money and artifact rarity
Scenario: player takes a hard seal, e.g. tier_add 2 (+70%) plus a +25% modifier → promised reward ×1.95 on "Faith, mana, stones, artifact rarity chance" (`game/docs/design/run_v3/BALANCE.md:242-243`). Kill mana/stones and Faith honour it (`game/scripts/game.gd:2178`, `game/scripts/enemy_camps.gd:366-368`), but:
- Champion money does not: `mm = money_mult(v3_tier()) × spoils_mult` only (`game/scripts/enemy_camps.gd:405-407`) — a fortress champion pays its 120 mana / 14 stones (`game/data/run_v3.json:265-276`) scaled by tier money growth, never by `seal_mult`.
- Artifact rarity does not: champion offer rarity weights are per-archetype data with no seal adjustment (`game/scripts/v3_artifacts.gd:741-742`).
- Wave-clear mana likewise multiplies only the double-wave bonus (`game/scripts/game.gd:1279-1283`); note its base reward already ignores `RunV3.wave_clear_mana` (the known AE-01 wiring gap), so fixing seal there belongs to that same repair.
Fix: multiply champion mana/stones by `seal_mult` at `enemy_camps.gd:405-407`; shift artifact rarity weights by the seal reward (e.g. scale epic/legendary weights by `seal_mult`) in `v3_artifacts.roll`; apply `seal_mult` in `_resolve_directed_wave` when the wave-clear reward is rewired to run-v3 numbers. (Reward-payout part also noted as L-16 in the letters trail.)

### ND-4 — text — P2 — Seal panel tier number is inflated by the current map's seal step
Scenario: finished map 2 under a tier_add-2 seal. The offers for map 3 display `tier(next_idx, cur_add + t_add, start_tier)` (`game/scripts/structures.gd:274,281`), i.e. current seal step is added again. Applying the pick *overwrites* `seal_add` (`game/scripts/game.gd:1563`), and the master plan defines the seal step as the next map's preview (`game/docs/design/RUN_V3_MASTER_PLAN.md:121,329`), so the panel overstates the next tier by `cur_add` (plain example: map3 normal base 3 shown as 5+start instead of 3+start; `game/scripts/run_v3.gd:39-43`).
Fix: display `RunV3.tier(next_idx, t_add, start_tier)`. Test: set `seal_add=2` on the current map, build `_seal_view`, assert the plain option's tier equals next-map base+start. (Also R-5 in the letters trail.)

### ND-5 — bug — P2 — Artifact pack can charge for 4 cards and deal fewer
Scenario: late run, few unowned artifacts left in a chest's rarity band. `_roll_artifact_pack_options` breaks out of the roll when the band pool is exhausted (`game/scripts/bazaar_v3.gd:211-212`), but price is computed from the *requested* shown count — packer rolls shown 2–4 independently of pool size (`game/scripts/bazaar_v3.gd:1036-1037`), champion/showcase uses the table's 3 (`game/data/merchants_v3.json:167,178,189`) — via the 0.6/0.75/0.9 factors (`game/scripts/bazaar_v3.gd:882`, `:435-444`, `game/data/merchants_v3.json:202-211`). `pack_open` only requires ≥1 unowned artifact in the band (`game/scripts/bazaar_v3.gd:317-319`), so a 4-card-priced (×0.9) chest delivering 1 option is sellable.
Fix: cap shown at creation to the band pool size (packer roll and showcase creation), and price on the actual option count; or refuse the sale when pool < shown (mirrors the "band empty → not sold" decision, DECISIONS:3078).

### ND-6 — spec mismatch — P2 — Court booths overflow once residents + visitors exceed 4
Scenario: account with MERCH_K1+K4+K6 bought (capacity 1+3 = 4, `game/data/meta/faith_tree_v1.json:3036,3172,3282`, base `game/data/merchants_v4.json:38`) plus the normal map-start visitor. The court lists residents before visitors (`game/scripts/bazaar_v3.gd:738`) and builds at most `lot.size()` booths (`game/scripts/castle_court.gd:173`), where the lot comes from exactly 4 fixed slots (`game/scripts/castle_court.gd:28`), fewer when a slot fails `_ok` (`game/scripts/castle_court.gd:57-59`). The 5th merchant — typically the visitor, the very merchant DECISIONS:3061-3062 says sets up a booth each map — gets no booth and no click target (panel access remains). With V3S_TRADER capacity rises to 5 residents (`game/scripts/bazaar_v3.gd:698-700`), guaranteeing overflow.
Fix: either prioritise visitors for booths and accept resident overflow visibly, extend the fixed slot list, or cap combined court merchants at the slot count — but record the choice in DECISIONS, since the fixed plan (DECISIONS:3062-3065) and the capacity nodes currently contradict each other beyond 4.

### ND-7 — spec mismatch — P2 — `shop_price` discount never applies to rune prices
Scenario: player buys MERCH_K5 ranks ("All merchant prices −2%", `game/scripts/locale/en.json:3635`; effect `game/data/meta/faith_tree_v1.json:3254`). Castle tower prices drop (bazaar `_price` applies `_shop_price_mult()` at `game/scripts/bazaar_v3.gd:892`), but every rune price path bypasses it: the bazaar rune branch returns early from `economy.rune_cost` (`game/scripts/bazaar_v3.gd:878`), and `rune_cost` itself applies only income scale/curse/artifact discounts (`game/scripts/economy.gd:51-59`) — so castle runes (via `game.castle_rune_price` → `rune_grade_cost` → `rune_cost`) and merchant/resident runes are the only merchant prices not discounted, contradicting the node text and MERCHANTS_V4 §5 ("Unchanged skill-tree … `shop_price`", `game/docs/design/MERCHANTS_V4.md:132`).
Fix: apply the shop-price multiplier in the one place both paths share — `economy.rune_cost` gated to run v3 (faith mods only exist there, `game/scripts/game.gd:2148-2149`) — mirroring `_shop_price_mult()` including its ledger half (`game/scripts/bazaar_v3.gd:447-451`). Test: buy MERCH_K5 rank 5, assert castle G1 rune price = round(base × 0.9 × scale…).

### ND-8 — tangled — P2 — Salvage/map bonus pays on base tier only
Scenario: run started at start_tier 5+ or under a tier-step seal. Every other v3 money path scales by the full tier (`faith_of`/`record_outcome` `game/scripts/enemy_camps.gd:366`, champion money `:405`), but map-end salvage computes `k = RunV3.tier(map_index)` with no seal/start step (`game/scripts/game.gd:1610`) and pays the map bonus through `money_mult(k)` (`game/scripts/game.gd:1612-1613`; `game/scripts/run_v3.gd:63-64`). Example tier 10 (base 3 + seal 2 + start 5): bonus mana 80 × 1.3 instead of × 2.35. BALANCE lists the map-victory bonus under "same scale" as tier-scaled income (`game/docs/design/run_v3/BALANCE.md:136`).
Fix: `var k := v3_tier()` in `_v3_salvage` (the seal for the *finished* map is still active at that point, `game/scripts/game.gd:1344`).

### ND-9 — tangled — P2 — Events tier fallback reads keys nothing writes (latent)
`_current_tier()` returns `int(v3.tier)` if present, else `RunV3.tier(..., int(v3.get("seal_tier_add", 0)), ...)` (`game/scripts/events.gd:1030-1034`). Nothing in `game/scripts` ever writes `tier` or `seal_tier_add` into `campaign.run.v3` (grep: only this reader); the live key is `seal_add`, set at `game/scripts/game.gd:1563` and read by `v3_tier()` (`game/scripts/game.gd:1453`). So `tier_at_least` conditions (`game/scripts/events.gd:452-454`) currently compute base+start tier, silently missing the seal step. No shipped event uses `tier_at_least` (grep over `game/data/events_v1.json`: 0 hits), so this is latent — the first tier-gated letter added will misfire on sealed maps.
Fix: `_current_tier()` should delegate to `game.v3_tier()` when available; delete the dead keys.

### ND-10 — bug — P2 — Pack curse can be applied with no upgrade
Scenario: large/mega artifact chest. Artifact pack defs carry no `curse_chance` (`game/data/merchants_v3.json:164-199`), so the code defaults them to the global 0.2 for large/mega (`game/scripts/bazaar_v3.gd:161-166`, chance/sizes `game/data/merchants_v3.json:248-253`). `_apply_curse_to_option` has body and rune branches only; an artifact option gets neither upgrade, still receives `cursed_upgrade = "grade"` (`game/scripts/bazaar_v3.gd:402-403`) and the curse (`:405`), contradicting the curse definition "stronger item (one grade or one rarity higher) + a curse" (`game/docs/design/run_v3/BALANCE.md:185-186`). The same fallback hits body/rune cards already at max grade/rarity (e.g. legendary G5 body, grade_weights `game/data/merchants_v3.json:99-105`): curse taken, no benefit. Keep-one choice limits the damage (the player can pick another card), hence P2.
Fix: pick the curse target only among options that can actually upgrade (add an artifact rarity-upgrade branch), and set `curse_chance: 0` explicitly in artifact pack defs if artifact chests are meant to be curse-free.

### ND-11 — test gap — Seal/double-wave economy edges are unpinned
Scenario: the bugs above survive because the suites assert the happy paths only. Double-wave test checks launch counts and the ×1.25 multiplier, never per-wave HP/elite (`game/tests/test_run_v3_live.gd:84-93`). Seal tests cover fast/shield/double/two/no_terrain activation (`game/tests/test_v3_seals.gd:29-53`) but never `bazaar_closed`, the panel tier number, champion `seal_mult` payout, or salvage tier — and `bazaar_closed` is pointedly absent from the active-seal list (`game/tests/test_v3_seals.gd:31,50`).
Fix: add the five assertions listed in ND-1…ND-4/ND-8 to `test_run_v3_live.gd`/`test_v3_seals.gd` (per-wave HP in double wave; panel tier with a pre-set `seal_add`; bazaar-closed buy refusal; champion mana × seal_mult; salvage bonus at start_tier > 0).

## 3. Overlap (already in existing/decisions_audit__muse.md — one line each)

- BUG-1: **fixed in this copy** — see Disagreements D1; listed here for completeness.
- BUG-2: still present — champion-chest fallback restores original size for rune kind (`game/scripts/bazaar_v3.gd:1103-1107`).
- BUG-3: visitor half still present — `exchange_bought` never set (`game/scripts/bazaar_v3.gd:815-817,844`); scale/resident-reset framing disputed in D2.
- SPEC-1: `new_runs_v3` stale text still stands (`game/docs/DECISIONS.md:3016` vs `game/scripts/game.gd:225`).
- SPEC-2: intro full-pause still contradicts the ×0.12 text (`game/scripts/intro_director.gd:3-5`).
- SPEC-3: castle4 road-map-only branch unchanged.
- SPEC-4: `SCALE := 1.15` still contradicts "spacing ×1.5" (`game/scripts/world/world_spread.gd:5-8`).
- SPEC-5: support speed 0.9 vs table 0.95 — direction disputed in D3.
- SPEC-6: compact 52 still bypassed for roads_v1/run_v3 (`game/scripts/game.gd:354-362`).
- SPEC-7: pack-panel Esc/X behaviour still contradicts DECISIONS:3036.
- SPEC-8: banner-height stale comments unchanged.
- SPEC-9: loot-v1 auto-open/pre-select still dead superseded text/code.
- SPEC-10: budgets still absolute with no ×1.6 multiplier — framing disputed in D4.
- SPEC-11: "numbers = run_v3.json only" still false (biomes/merchants/artifacts/events/faith files read).
- SPEC-12: biomes implemented despite "deferred" text (`game/scripts/run_v3.gd:402-422`).
- SPEC-13: tower combine still requires canonical-identical tree (`game/scripts/rune_store.gd:335-336`).
- SPEC-14: audio candidates still default-on (`game/scripts/audio/audio_director.gd:6,113`).
- SPEC-15: damage-panel hover still the reduced tween.
- EXPL-1: progression `measured` block still stale (`game/data/meta/progression_v1.json:14-18` vs live curve `:8-12`).
- EXPL-2: craft scrollbar still contradicts no-scrollbars rule.
- EXPL-3: slot badges still flush (`size.x-1`).
- EXPL-4: supporter glyphs still borrowed attacker icons (`game/data/supporter_bodies_v1.json:5`).
- EXPL-5: dead showcase chest still surfaces as `merchant_full` (`game/scripts/bazaar_v3.gd:83-84`).
- EXPL-6: `economy.currencies` passive-mana prose still stale vs `passive_mana:false`.
- TANG-1: classic + v3 merchant engines still coexist behind `RunV3.active`.
- TANG-2: rarity/grade price tables still duplicated (now display-side only matters — see D1).
- TANG-3: dead loot-v1 pack-stage code still present.
- TANG-4: sine ritual audio still live.
- TANG-5: perf tool still reads removed `enemy.stun_icd` (`game/tools/perf_v2_sandbox_trace.gd:50`).
- TANG-6: legacy pack grade-cap vs bazaar bypass still split.
- TANG-7: dead `merchants_v3.json` legacy keys still unread.
- TEST-1: castle-tower price parity now tested (`game/tests/test_v3_stats.gd:946`) — see D1.
- TEST-2: champion-chest empty-band case still untested (happy path only).

## 4. Disagreements

**D1 — BUG-1 (and the §1 hp_growth note) no longer reproduce in this copy; treat as fixed, not open.**
The existing report's BUG-1/TEST-1 claimed display ≠ charge for castle towers. In this copy DECISIONS records the fix (`game/docs/DECISIONS.md:3118-3122`), `game.castle_body_price` delegates to the bazaar in run v3 (`game/scripts/game.gd:2382-2384`), the bazaar price is the single source (`game/scripts/bazaar_v3.gd:723-727`), `buy_body` charges exactly that (`game/scripts/game.gd:2406-2409`), and a parity test exists (`game/tests/test_v3_stats.gd:946-949`). Likewise the report's "`hp_growth` 1.55 proposal correctly not applied" is superseded within DECISIONS itself: applied 10 Dec (`game/docs/DECISIONS.md:3114-3117`), data reads 1.35 (`game/data/run_v3.json:65`), test pins it (`game/tests/test_run_v3_flow.gd:16`). The historical findings were correct when written; carrying them as open bugs now would duplicate the fix.

**D2 — BUG-3 is half wrong: no-scale and per-wave resident reset are intentional.**
Existing BUG-3 faults the exchange line for bypassing `income_scale` and resetting per wave. The binding v4 design says the opposite on both: "All merchant prices are multiplied by income_scale… The exchange rate does **not** scale" (`game/docs/design/MERCHANTS_V4.md:127-129`), and the money changer sells "at most 4 per wave, +1 mana per use in a wave" (`game/docs/design/MERCHANTS_V4.md:70`) — a per-wave reset is the design. What survives of BUG-3 is the visitor half: the design gives a visitor one buy (`game/docs/design/MERCHANTS_V4.md:56,66`), `_available` guards on `exchange_bought` (`game/scripts/bazaar_v3.gd:844`), but `buy_once` never sets it (`game/scripts/bazaar_v3.gd:815-817`) and `on_wave_cleared` zeroes `exchange_used` for visitors too (`game/scripts/bazaar_v3.gd:1089-1091`), so a visitor changer effectively sells once *per wave*. Fix that half only: set `exchange_bought = true` on visitor exchange and don't reset visitors in `on_wave_cleared`.

**D3 — SPEC-5 direction: the data is right, DECISIONS' table is stale.**
Existing SPEC-5 presents support speed 0.9 (data, `game/data/rune_mechanics_v1.json:5845`) vs 0.95 (DECISIONS:2255-2256) neutrally. The later run-v3 design table lists support at 0.9 explicitly (`game/docs/design/run_v3/BALANCE.md:60`), matching the data. The fix is to amend the DECISIONS speed table, not the enemy data.

**D4 — SPEC-10 framing: the ×1.6 is baked into the absolute budgets, not missing from code.**
Existing SPEC-10 flags "wave budgets ×1.6 has no multiplier in code (baseline UNVERIFIED)". BALANCE §4 explains the ×1.6 was applied to the first-draft budgets to produce the shipped absolute table (`game/docs/design/run_v3/BALANCE.md:107-109`), and the 9 Dec decisions replaced the numbers again with "new budgets" (`game/docs/DECISIONS.md:3047`), which are the absolutes in `game/data/run_v3.json:116-132` read by `RunV3.budget` (`game/scripts/run_v3.gd:80-82`). So this is resolved supersession (docs hygiene), not a missing gameplay multiplier — no code change should be made for SPEC-10.

REPORT COMPLETE
