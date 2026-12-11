# RuneCraft audit — castle letters (sealed letters), map seals, and the castle court

| id | type | severity | title | file:line |
|---|---|---|---|---|
| L-01 | BUG | P1 | `artifact_offer` letter effects grant no artifact (signal with no live listener) | scripts/events.gd:853 |
| L-02 | BUG | P1 | `pack` letter effects are ledger-only; the pack is never delivered | scripts/events.gd:774 |
| L-03 | BUG | P1 | Most `map_buff`/`faith`/`next_map_mult` axes have no live consumer | scripts/events.gd:774 |
| L-04 | BUG | P1 | `seal_preview` (+1 seal choice) is never consumed; seal offers are always 2 | scripts/events.gd:751 |
| L-05 | BUG | P1 | `castle_max_hp_run` and temp castle max are wiped by artifact castle sync | scripts/events.gd:699 |
| L-06 | BUG | P1 | `merchant_chest` letters promise a free chest; the bazaar charges the showcase price | scripts/bazaar_v3.gd:1110 |
| L-07 | BUG | P1 | `merchant_visit` with a named profession always substitutes a different profession | scripts/bazaar_v3.gd:1060 |
| L-08 | BUG | P1 | Letter/pack curses are mostly dead (delta curses ignored, unread mult axes) | scripts/events.gd:334 |
| L-09 | BUG | P1 | "Pick one of N" body/rune choices are not choosable in the UI; a seeded first candidate is granted | scripts/events.gd:829 |
| L-10 | BUG | P1 | Artifact sacrifice auto-sacrifices the first owned artifact; the player cannot choose | scripts/events.gd:634 |
| L-11 | BUG | P2 | Unstable-rune upgrade targets the first tower rune, not the "bag" rune of its story | scripts/events.gd:1306 |
| L-12 | BUG | P2 | Graft coupons ignore `starts_next_map`, `family` and `tag` | scripts/game.gd:1568 |
| L-13 | BUG | P2 | Card application is non-atomic: failed effects are ignored, cost kept, letter resolved | scripts/events.gd:492 |
| L-14 | SPEC | P1 | The `bazaar_closed` seal modifier has no consumer; the bazaar stays open | data/run_v3.json:365 |
| L-15 | EXPLAIN | P2 | Seal panel "enemy tier" double-counts the current map's seal tier step | scripts/structures.gd:281 |
| L-16 | EXPLAIN | P1 | Seal reward text promises +% mana, stones and Faith; code pays Faith +%reward and mana/stones only via tier | scripts/structures.gd:291 |
| L-17 | SPEC | P2 | Seal choice lacks the planned preview (shape/terrain/elements/new enemy, power gauge) | scripts/structures.gd:267 |
| L-18 | SPEC | P2 | Profession letters use one `merchants` group, not one group per profession as designed | data/events_v1.json:54 |
| L-19 | SPEC | P2 | The run-start rune-category letter can silently expire and is never re-offered; the extra-choice card can bypass it | scripts/bazaar_v3.gd:1071 |
| L-20 | BUG | P2 | Court lamps ignore the usable-slot rule; the wing may claim decor cells it does not build on | scripts/castle_court.gd:128 |
| L-21 | BUG | P2 | Court booths silently truncate at the number of valid lots (max 4); 7 professions share 4 models | scripts/castle_court.gd:173 |
| L-22 | EXPLAIN | P2 | Tree texts for EV_M2/EV_M4 never mention the castle wings those nodes also build | scripts/locale/en.json:3674 |
| L-23 | EXPLAIN | P2 | HUD letter shows only the first pending letter: no count, no map-end deadline | ui/hud_status.gd:431 |
| L-24 | EXPLAIN | P2 | Category/fees/terrain texts are vague or incomplete (4+4 rule, signed exchange delta, no_terrain, fast_swarm) | scripts/locale/en.json:3856 |
| L-25 | TANGLE | P1 | The documented event generator `tools/events_v2_build.py` would delete the merchants letters and revert v4 fixes if re-run | tools/events_v2_build.py:317 |
| L-26 | TANGLE | P2 | Duplicated ledger logic and dead entries: bazaar `_ledger_mult` copy, unused `LEDGER_ONLY_TYPES`, dead effect types and dead config values | scripts/bazaar_v3.gd:535 |
| L-27 | TANGLE | P2 | Three curse systems/tables coexist (events ledger, pack curses, legacy structure curses) with fallback mixing | scripts/events.gd:917 |
| L-28 | TANGLE | P2 | Two player views of a letter (`view()` and `panel_view()`) plus a duplicated fallback in structures; seal logic split across four files | scripts/events.gd:139 |
| TG-01 | TESTGAP | — | Tests assert ledger entries/signals instead of live letter outcomes (pack, seal_preview, wave/map_element, faith/kill axes) | tests/test_events_v3.gd:239 |
| TG-02 | TESTGAP | — | No live-path test for `artifact_offer` opening the artifact pick panel or granting an artifact | tests/test_events_v3.gd:189 |
| TG-03 | TESTGAP | — | No test for seal reward payout, seal tier display, `bazaar_closed`, `night`, or `castle15` in the seal panel | tests/test_v3_seals.gd:13 |
| TG-04 | TESTGAP | — | No test for merchant-letter arrivals naming a resident profession, or for `merchant_chest` being free | tests/test_bazaar_v3.gd:332 |
| TG-05 | TESTGAP | — | Court tests cover `earned()` and file existence only — no placement, slot rejection, booth overflow, or seen-rising persistence | tests/test_castle_court.gd:9 |
| TG-06 | TESTGAP | — | No test that `castle_max_hp_run`/temp max survive an artifact add, a map transition, or a save load | tests/test_events_v3.gd:181 |
| TG-07 | TESTGAP | — | No Python twin/tests for the letters/seals engine (only the faith-tree group unlock cross-check) | tests/python/test_faith_tree.py:198 |

Scope: `scripts/events.gd`, `scripts/castle_court.gd`, `scripts/bazaar_v3.gd` and
`scripts/structures.gd` where they meet letters/seals, plus `scripts/run_v3.gd` (seal
rolling), `scripts/game.gd` (wiring), the faith-tree event nodes, `data/events_v1.json`,
`data/run_v3.json`, `data/merchants_v4.json`, the letter/seal UI, and the tests named for
these systems. Method: read-only code-path audit against `docs/DECISIONS.md` (binding),
`docs/design/run_v3/EVENTS.md` / `EVENTS_V2.md`, `docs/design/RUN_V3_MASTER_PLAN.md` §10 and
`docs/design/MERCHANTS_V4.md`. No code was run; statements about test pass/fail are therefore
marked UNVERIFIED, and the `.glb` assets under `assets/` are not present in this text copy
(the folder does not exist here), so model existence/appearance is UNVERIFIED.

No P0 (crash / softlock / save-file loss) was verified in this area. The dominant problem is
P1 "honest-card" failure: many letter cards charge a cost, resolve, and then do nothing live,
because their effect was parked in the run ledger for a consumer that was never built
(`scripts/events.gd:3-5` states this design openly).

## 1. HOW IT WORKS NOW

Terminology first — the game uses "seal" for two unrelated things:

- **Sealed castle letters** (Turkish: mektup / mühürlü mektup): the run-v3 castle events in
  `scripts/events.gd` + `data/events_v1.json`. A letter is one event instance with story text
  and 2–3 choice cards.
- **Map seals** (Mühür): difficulty modifiers chosen for the *next* map at a map transition
  (`scripts/run_v3.gd:282-342`, `scripts/game.gd:1542-1564`, panel in
  `scripts/structures.gd:260-302`). Only the letter effect `seal_preview` connects the two
  systems — and that connection is dead (L-04).

### 1.1 Letters: arrival, opening, resolution

1. **Scheduling (earned).** At map start (new run or `_next_map`),
   `game.gd:446` / `game.gd:1359` calls `events.schedule(kind, map_index, seed)`.
   `events.gd:70-90` rolls the schedule table from `data/events_v1.json:4-21`: normal maps
   always at wave 2, wave 3 with chance 0.6 (seeded); boss maps at wave 3 only — matching
   `docs/design/run_v3/EVENTS.md:12-13`. `game.gd:1170` (legacy wave path) and
   `game.gd:1276` (directed path, once per cleared wave, twice for a double wave) call
   `events.on_wave_cleared(wave)`, which ticks delayed/follow-up timers first
   (`events.gd:94-95`), then `pick()`s one event for a scheduled wave (`events.gd:100-112`).
2. **Picking.** `pick()` (`events.gd:216-253`) excludes seen/pending/resolved events
   (no repeats in a run), closed groups, unmet conditions and `weight <= 0` (the 5 follow-up
   stages and `castle_rune_category` are therefore never randomly drawn), multiplies weight
   by `build_fit_mult` = 2.0 (`data/events_v1.json:22-24`) when the event's `fit`
   families/axes match the player's runes/artifacts, and rolls seeded by run seed + map +
   wave + pick serial.
3. **Groups (what each letter group unlocks).** `data/events_v1.json:25-58` defines 8 groups:

   | group | start_open | events (random pool) | unlocked by |
   |---|---|---|---|
   | `city` | true | 6 (market_fire, refugees, thief, festival, stonemasons, crowded_square) | — |
   | `trade` | true | 6 (smuggler, guild_offer, caravan, tribe_envoy, alchemist, loan) | — |
   | `military` | true | 4 (scout_report, deserter, wall_repair, armory_cache) | — |
   | `rune` | true | 3 (rune_master, forgotten_recipe, unstable_rune) | — |
   | `temple` | false | 5 (offering, prophecy, sacred_flame, purification, prayer) | faith node `EV_M2` |
   | `mine` | false | 3 (deep_rift, crystal_vein, cave_in) | faith node `EV_M4` |
   | `blood` | false | 3 (blood_price, cursed_treasure, blood_rite) | faith node `EV_M4` (same node) |
   | `merchants` | true | 14 profession events (2 per profession), each gated by a `resident` condition | a resident merchant of that profession living in the castle |
   | (special) | — | `castle_rune_category`, weight 0, offered only by code at run start | >8 open rune families (`scripts/bazaar_v3.gd:1071-1073`) |

   Plus 5 follow-up **stages** (`weight: 0, stage: true`): refugees_gift, thief_debt,
   smuggler_raid, tribe_warband, deserter_secret (`data/events_v1.json:1714-1928`).
   Total catalogue: 45 non-stage + 5 stages = 50 entries (asserted in
   `tests/test_events_v3.gd:42-43`).

   Group gating has three layers in `events.gd:1037-1052` (`_group_open`): the data
   `start_open` flag; the run-start snapshot `v3.unlocked_event_groups` written by
   `game.gd:400` from `FT.open_list(account, "event_group")`
   (`scripts/meta/faith_tree.gd:183-190`); and legacy unlocks flags (dead in run v3, see L-28).
   The tree nodes are `EV_M2` (`data/meta/faith_tree_v1.json:4403-4424`: mechanic, 300 faith +
   1 mechanic right, unlock `event_group: "temple"`) and `EV_M4`
   (`data/meta/faith_tree_v1.json:4510-4534`: mechanic, 300 + 1 right, edges `[EV_K4]`, unlock
   `["mine", "blood"]`). `EV_K4` (`faith_tree_v1.json:4427-4452`) is a 25-faith small node
   granting `v3_event_extra_choice` +1. Mechanic purchase rules (one new mechanic between
   runs, run-locked tree) are in `scripts/meta/faith_tree.gd:84-86` and `:79`.
   The neighbouring `EV_M1/M3/M5` nodes are **map elements**, not letters
   (`faith_tree_v1.json:4347-4371`, `:4455-4479`, `:4563-4587`).
4. **HUD notice.** `ui/hud_status.gd:431-442`: while any letter is pending, a button under the
   resource plaque shows `Castle letter — {title of first pending}` (title from the legacy
   `events.view()`), dims outside the build phase, and opens `pending()[0]` on click
   (`ui/hud_status.gd:238-240`). Only the first pending letter is ever named (L-23).
5. **Opening/resolving (spent).** `structures.open_event()` (`scripts/structures.gd:305-310`)
   refuses unless no decision is open, the event is pending, and `events.can_open()` —
   build phase only (`events.gd:130-134`). The panel is the structures decision panel in
   `"event"` mode; `events.panel_view()` (`events.gd:1406-1460`) renders story, optional
   silence footer, and per-card cost lines + outcome lines generated from the effect data by
   `effect_lines()` (`events.gd:1529-1645`). Cards render in
   `ui/structure_decision.gd:1111-1257` (`_event_card`). Choosing goes
   `structures.gd:919-941` → `events.choose()` → `_apply_card()` (`events.gd:474-536`):
   block-reason pre-check (phase, card conditions, mana/stones/castle_hp/artifact
   affordability, inventory/armory slots, curse/artifact presence — `events.gd:539-590`),
   `_pay_cost()` (`events.gd:606-656`), then each effect via `apply_effect()`
   (`events.gd:661-783`), then an optional weighted gamble roll with weights stripped from
   the view (`events.gd:496-515`, `:149-160`). Closing with X/Esc cancels and keeps the
   letter pending (`structures.gd:1253-1255`).
6. **Expiry.** At map end `game.gd:1333-1335` calls `expire_all()` then `on_map_end()`.
   v2 events apply their `silence` effects (if any) and are marked resolved
   (`events.gd:187-212`); only some events carry `silence` (market_fire, wall_repair,
   offering, cave_in, smuggler_raid). This matches DECISIONS (`docs/DECISIONS.md:3039-3041`).
7. **Delayed and follow-up effects.** `delayed` effects and `followup` stage letters are
   timers in `campaign.run.v3.ev_timers` (`events.gd:1348-1395`), ticked once per cleared
   wave in `on_wave_cleared` across maps; due follow-ups are appended to `_pending` if not
   already pending/resolved (`events.gd:1374-1378`).
8. **Extra choice.** If the player owns `EV_K4`, `panel_view()` appends a free
   "Gather resources" card granting `round(30 × money_mult(tier))` mana and
   `max(1, round(2 × money_mult))` stones (`events.gd:1451-1459`); choosing it resolves the
   letter via a blob rewrite in `structures.gd:922-937` (duplicated in the fallback view at
   `structures.gd:346-354`, see L-28).
9. **Persistence.** `save_system.gd:745-749` writes `events.to_blob()` into
   `campaign.run.v3.events` on every run save; `game.gd:442-446` restores it (or schedules
   fresh on a new run). Blob round-trip is tested (`tests/test_events_v3.gd:427-453`).

### 1.2 What a letter card actually does (effect audit)

Immediate/live effects: `mana`, `stones`, `castle_hp` (clamped at ≥1,
`events.gd:684-698`), `rune` (inventory/an upgrade, `events.gd:786-826`), `body` (armory,
`events.gd:829-850`), `castle_max_hp_run` (immediately, but see L-05), `curse_remove` (from
the ledger, `events.gd:893-926`), merchant effects routed to the bazaar (`events.gd:739-745`
→ `bazaar_v3.gd:1116-1145`: `merchant_visit`, `resident_restock`, `exchange_rate`,
`priest_heal`, `free_dismantle`, `merchant_chest`), `rune_category`
(`events.gd:744-745`), `delayed`, `followup`, and `resident_capacity` (read live by
`bazaar_v3.gd:695-697`).

Ledger-only effects (`events.gd:15-28`, `:732-779`): `pack`, `map_buff`, `next_map_mult`,
`faith`, `seal_preview`, `graft_coupon`, `wave_preview`, `map_element`, `catalogue_line`,
`catalogue_capacity`, `curse`. Of these, only three axes have live readers:
`shop_price` and `traveling_merchant_price` via the bazaar's duplicate `_ledger_mult`
(`bazaar_v3.gd:447-455`, `:535-546`), and `graft_coupon` via `game.v3_coupon_mult()`
(`game.gd:1568-1584`, with the defects in L-12). Everything else in this list is written and
never read in live play (L-01…L-04, L-08). The header at `events.gd:3-5` describes exactly
this arrangement ("for later systems to query via `ledger_mult` / `ledger_take`").

### 1.3 Map seals (the other "seal")

- **Earned:** by finishing a map. `complete_map()` (`game.gd:1322-1323`) opens the seal
  panel before travel unless `seal_chosen_for` already names the next map.
- **Rolled:** `RunV3.roll_seals(seed, next_index)` (`scripts/run_v3.gd:286-313`) returns
  exactly two offers, seeded per run+map: offer 1 always plain (`tier_add 0`, no mods);
  offer 2 draws `tier_add` weighted 0:3 / 1:2 / 2:1 (`data/run_v3.json:327-331`) and
  0–3 mods (at least 1 if `tier_add == 0`, `run_v3.gd:308`). Reward =
  tier-add reward (0 / 0.3 / 0.7) + sum of mod rewards (`run_v3.gd:316-320`,
  `data/run_v3.json:332-376`). Offers are cached in `v3_state().seal_offers` keyed by the
  next map index (`game.gd:1544-1549`), so they survive reloads.
- **Chosen/applied:** `structures.gd:914-918` stores `seal_pick`/`seal_chosen_for`;
  `_next_map` reads the pick (`game.gd:1347`, default plain if none) and
  `v3_apply_seal()` (`game.gd:1559-1564`) sets `seal_add`, `seal_mods`,
  `seal_mult = 1 + reward`, and recomputes castle max. Tier formula:
  biome base + boss step + seal `tier_add` + start tier (`run_v3.gd:38-43`).
- **Live mod consumers:** `hp30` → `game.hp_curve` (`game.gd:1962`); `fast_swarm`,
  `shield_escort`, `double_champion` → army building (`enemy_camps.gd:229-256`, tested in
  `tests/test_v3_seals.gd:124-308`); `two_entries`, `no_terrain` → strip generator
  (`strip_gen.gd:62-66`, tested `tests/test_v3_seals.gd:56-98`); `castle15` →
  `v3_artifacts.castle_max_hp` (`v3_artifacts.gd:162`); `night` → tower range
  (`v3_terrain.gd:79-82`). `bazaar_closed` has **no** consumer (L-14). `seal_mult` is read
  only for Faith (`enemy_camps.gd:366-367`) — see L-16.
- **Panel:** `structures._seal_view()` (`structures.gd:267-302`) + `_seal_card`
  (`ui/structure_decision.gd:1262-…`): map kind + camp count, enemy-tier line, one line per
  mod, reward line. It does not show the planned map preview (L-17).

### 1.4 Castle court (wings and booths)

`scripts/castle_court.gd` is view/click only, created per map by
`game._setup_court()` (`game.gd:3472-3481`, only for active run-v3 strip maps, not tutorial).

- **Wings.** `ANNEXES` (`castle_court.gd:23-27`) maps faith nodes to models:
  `EV_M2 → castle5_temple` on the +s flank, `EV_M4 → castle5_mine` on the −s flank
  (`castle_court.gd:114-133`). There is **no separate blood wing and no bazaar wing**:
  EV_M4 unlocks mine *and* blood letters but builds only the mine wing; the bazaar is the
  merchant booths below. Ownership is checked live against the account
  (`castle_court.gd:89-101`), not against the run-start event-group snapshot (L-28).
  A fixed street (cells `(2, ±1..3)`), a lamp pair at `(1, ±3)` and a house behind each wing
  are placed with it (`castle_court.gd:124-133`). First placement per account animates the
  wing rising once and notifies `court_annex` (`castle_court.gd:134-141`, `:242-259`);
  `annex_seen` is persisted on the account (`castle_court.gd:104-108`).
- **Booths (the bazaar street).** `arrive()` (`castle_court.gd:166-188`) places booths for
  `game.merchants.v3_merchants()` (residents + visitors, `bazaar_v3.gd:736`) on up to four
  fixed lots `BOOTH_SLOTS` (`castle_court.gd:28`, `:57-59`), rising from the ground when
  `animate` is set; clicking a booth opens that merchant (`game.gd:2847-2848` via
  `caravan_at_screen`, `castle_court.gd:191-212`). Profession→model mapping
  (`castle_court.gd:36-38`) collapses 7 professions onto 4 booth models (L-21).
- **Where letters meet the bazaar.** `bazaar_v3.gd:1116-1145` implements the six merchant
  letter effects; `capacity()` (`bazaar_v3.gd:691-700`) is the one place a letter effect
  (`guild_offer` → `resident_capacity`) permanently changes bazaar capacity, on top of the
  tree's `resident_capacity` ranks (e.g. `MERCH_M1`… nodes such as
  `data/meta/faith_tree_v1.json:3034-3039`) and the Trader's Friend artifact (+1,
  `bazaar_v3.gd:698-699`). Profession events become eligible only while that profession is a
  resident (`events.gd:459-461` → `merchants.gd:1488-1489` → `bazaar_v3.gd:707-708`).

## 2. SPEC vs IMPLEMENTATION

Binding text is quoted from `docs/DECISIONS.md`; older design lines are used only where
DECISIONS does not supersede them.

1. **DECISIONS letters v2** — *"kısa hikâye, 'Yok say' kartı yok (X erteler), her olayda en az
   2 gerçek seçim, sonuç satırları veriden …, gecikmeli etkiler ve devam aşamaları, bazı
   olaylarda 'cevapsız kalırsa' sonucu"* (`docs/DECISIONS.md:3039-3041`).
   Mostly implemented (story keys, no ignore cards in v2 data — asserted
   `tests/test_events_v3.gd:50-57`; silence footer `events.gd:1414-1420`). Violations:
   "sonuç satırları veriden / a card never promises something the engine does not do"
   (`docs/design/run_v3/EVENTS_V2.md:12-13`) is broken by L-01, L-02, L-03, L-04, L-06,
   L-07, L-09: the lines are generated from effect data, but several effect types do not do
   what their generated line says.
2. **DECISIONS castle court** — *"kaleye yalnız kale mektubu grupları kanat ekler (EV_M2
   tapınak → castle5_temple, EV_M4 maden/kan → castle5_mine); dünyadaki yapılar … kaleye
   monte edilmez"* and *"Uymayan yuva (yamaç, su, başka seviye) boş kalır, yerine başka
   hücre aranmaz"* (`docs/DECISIONS.md:3060-3066`).
   Wing gating matches (`castle_court.gd:23-27`, `:89-101`). The unsuitable-slot rule is
   violated for lamps, which are placed with no `_ok()` check at all
   (`castle_court.gd:128-130`, contrast street/house at `:124-133`) — L-20.
3. **DECISIONS merchants v4 (category letter)** — *"8'den fazla rün açıksa mektupla kategori
   seçilir: element ya da çağrı"* (`docs/DECISIONS.md:3086`); design:
   *"The choice is a run-start decision … Store it in `campaign.run.v3`"*
   (`docs/design/MERCHANTS_V4.md:29-30`).
   Implemented as a normal pending letter offered at map-1 start
   (`bazaar_v3.gd:1071-1073`), not as a blocking run-start decision: it can be postponed by
   closing the panel and silently expires unresolved at map end (`events.gd:187-200` applies
   its empty silence list; the event has no `silence` field,
   `data/events_v1.json:2549-2586`), after which the seeded random castle runes stand
   (`bazaar_v3.gd:678`, `:661-671`) and the letter is never re-offered (map-1-only gate,
   `bazaar_v3.gd:1071`). It can also be consumed by the EV_K4 extra-choice card without
   choosing (L-19).
4. **DECISIONS merchants v4 (residents)** — *"Kalede 1 yer var; Kale Konağı düğümleri ve
   Tüccar Dostu eseri yer ekler"* (`docs/DECISIONS.md:3095`); letter effect delivery is in
   `docs/design/MERCHANTS_V4.md:52` (*"A castle letter can also bring one (effect
   `merchant_visit`, with an optional type)"*) and `:91` (*"`merchant_visit` (`type`
   optional) | an extra visitor next map"*).
   Capacity matches (`bazaar_v3.gd:691-700`). The named-type promise does not: profession
   letters require a resident of that exact profession
   (e.g. `data/events_v1.json:1935-1937` condition `resident: tower_merchant` with the
   `merchant_visit: tower_merchant` card at `:1965`), but arrival processing excludes
   resident professions from the available pool and substitutes the first available type
   (`bazaar_v3.gd:1056-1065`) — L-07. The card text names the profession
   (`events.gd:1582-1584`).
5. **DECISIONS merchants v4 (events)** — *"olay grubu `merchants`, koşulu `resident`"*
   (`docs/DECISIONS.md:3103`). Implemented exactly so (single group,
   `data/events_v1.json:54-57`, per-event `resident` conditions). This *supersedes* the
   per-profession group list in `docs/design/MERCHANTS_V4.md:82-85`
   (*"one group per profession: `merchant_tower`, …"*) — recorded here as an older-design
   divergence, not a DECISIONS violation (L-18).
6. **Master plan seals** — *"Geçiş paneli: 2 Mühür. Biri her zaman değiştiricisiz. Her biri
   sonraki haritanın önizlemesini gösterir: şekil, arazi, öğeler, kamp türleri, varsa yeni
   düşman"* (`docs/design/RUN_V3_MASTER_PLAN.md:121-122`) and *"Güç göstergesi: geçiş
   panelinde 'önerilen güç' ile 'senin gücün' yan yana"* (`:342-343`).
   `_seal_view()` (`structures.gd:284-293`) shows only kind, camp count, tier, mod lines and
   reward — no shape/terrain/elements/enemy preview and no power gauge (L-17).
7. **Master plan seal modifiers** — the modifier list includes *"Çarşı kapalı"*
   (`RUN_V3_MASTER_PLAN.md:337`). The data carries `bazaar_closed` with reward 0.2
   (`data/run_v3.json:365-368`), the panel and keyword text describe closing the bazaar
   (`scripts/locale/en.json:3731`, `ui/keyword_text.gd:151-164`), but no script reads the
   flag — L-14.
8. **EVENTS.md engine contract** — *"`artifact_sacrifice` (oyuncu seçer)"* (the player
   chooses) (`docs/design/run_v3/EVENTS.md:45`); catalogue: *"Bir eser feda et → 3 nadir /
   destansı eserden biri"* (`:98`), *"Gövde satın al … 3 gövdeden biri"* (`:83`),
   *"Kale − 3 can → G3 rün (açık aileden, seçilir)"* (`:121`).
   The UI has no sub-choice for any of these: `structures.gd:919-941` calls
   `events.choose(event, card_idx)` with no `extra`, so sacrifice takes `ids()[0]`
   (`events.gd:634-645`, L-10), body picks take the seeded first candidate
   (`events.gd:836-845`, L-09), and rune picks roll a random open family
   (`events.gd:1168-1181`, L-09). The generated texts still promise choices
   (`scripts/locale/en.json:3431-3435`).
9. **EVENTS.md effect list** — `map_element` *"(bu haritaya öğe ekle)"* (add an element to
   this map) (`EVENTS.md:53`), `wave_preview` *"(sonraki 2 dalga)"* (`:55`),
   `seal_preview` under "Sonraki harita" (`:54`).
   Letters arrive mid-map, after the map was generated at map start (`game.gd:1369-1374`
   generation precedes play), and no consumer exists for any of the three (L-03, L-04).
10. **DECISIONS Koşu v3 scope** — *"Kale olayları (mektup) ve çarşı (8 → 16 satır) + gezgin
    tüccar"* (`docs/DECISIONS.md:3010`) is the old §6 model, explicitly replaced by the
    merchants-v4 section (`docs/DECISIONS.md:3082-3084`). Not counted as a violation; noted
    because the ledger still contains the old catalogue model (`catalogue_line`,
    `catalogue_capacity`, L-26) and the stale generator still emits it (L-25).

## 3. BUGS / BROKEN / FRAGILE

### L-01 — `artifact_offer` grants nothing live (P1)
Scenario: play **thief** → "Punish him" (3 common artifacts), or **offering** → sacrifice an
artifact for 3 rare/epic, or **blood_rite** → pay −4 castle max for 3 epic offers. The cost
is paid and the letter resolves, but no artifact is ever offered.
`_apply_artifact_offer` (`events.gd:853-868`) only appends a ledger entry and emits
`game.artifacts.offer(ids, …)`. That function's own contract is *"a signal only. Task C owns
the player-facing choice flow"* (`artifacts.gd:190-192`), and no live code connects to
`offer_requested` (only tests do: `tests/test_events_v3.gd:192`). The real player flow is
`structures._open_artifact()` (`structures.gd:428-437`), which the events engine explicitly
does not call (`events.gd:857-859`). The ledger entry also expires after 1 map
(`events.gd:860-864`, `on_map_end` decrement `:373-385`). Affected cards include thief c0,
offering c0, caravan gamble rare outcome, deep_rift c2, cursed_treasure, blood_rite,
thief_debt stage. The test only asserts the ledger entry and the signal
(`tests/test_events_v3.gd:189-196`).

### L-02 — `pack` effects are ledger-only (P1)
Scenario: **smuggler** → pay 12 stones for the mega chest (20% cursed card promised in the
outcome line, `events.gd:1598-1604`). `apply_effect` for `pack` only writes a ledger entry
(`events.gd:774-779`); nothing in `scripts/` takes a `pack` ledger entry (verified by
searching `ledger_take` — only tests call it, e.g. `tests/test_events_v3.gd:154-155`).
Affected: market_fire c1, smuggler c0/c1, cave_in c0, rm_rare_ink c0, pk_bulk c1,
bs_spare_parts c1 (`data/events_v1.json:151`, `:436-458`, `:1390-1394`, `:2080-2084`,
`:2274-2278`, `:2495-2499`). The player pays stones, the letter resolves, no chest appears
in the bazaar showcase or inventory.

### L-03 — Most `map_buff` / `faith` / `next_map_mult` axes do nothing (P1)
`apply_effect` parks these in the ledger (`events.gd:746-754`, `:774-779`) and
`effect_lines` renders confident outcome lines (`events.gd:1605-1618`). Live readers exist
only for `shop_price` / `traveling_merchant_price` (`bazaar_v3.gd:447-455`). Unread axes
include: festival `kill_mana ×1.3` (kill mana is computed from build mods + terrain at
`game.gd:2176`, never the ledger); crowded_square `tower_price_growth ×0.92` (castle tower
price is `base × growth^tower_buys` at `bazaar_v3.gd:868-874`, no ledger term); offering
`rune_power ×1.1` (tower power reads build mods via `tower.gd:484-488`); sacred_flame
`burn_damage ×1.2`; scout_report/deserter `next_champion_hp`; prayer/prophecy `faith_gain`
(Faith is earned only in `enemy_camps.gd:366-369`, which reads tier and `seal_mult`, not the
ledger); unstable_rune `upgraded_rune_tower_speed ×0.85`; market_fire/cave_in
`next_map_mult mana_gain/stones_gain` silence and card effects; alchemist
`alchemy_exchange` (the castle exchange no longer exists in v4 — it lives on the money
changer at their own rolled rate, `bazaar_v3.gd:850-853`). Also unread:
`wave_preview` (scout_report c0, incl. its `double_wave_bonus_add`, while the real double
bonus is the constant `game.gd:1498-1501`) and `map_element` (crystal_vein c0;
`elements_open` for generation comes only from the tree at `game.gd:1415`).

### L-04 — `seal_preview` never extends the seal choice (P1)
Scenario: temple letters open, play **prophecy** → pay 20 mana, card promises
"+1 choice at the next Seal" (`scripts/locale/en.json:3442`, generated at
`events.gd:1619-1620`). The effect writes a ledger entry (`events.gd:751-754`). The seal
panel iterates `game.v3_seal_offers()` (`structures.gd:278`), which always returns
`RunV3.roll_seals(...)` — hardcoded to exactly 2 offers (`run_v3.gd:290-312`,
`game.gd:1544-1549`). No code reads a `seal_preview` ledger entry. The test asserts only
that the entry can be taken from the ledger (`tests/test_events_v3.gd:245-247`).

### L-05 — Castle-max letters are wiped by the artifact castle sync (P1)
Scenario A: play **stonemasons** (+3 castle max, whole run) or **pr_blessing** (+2), then
gain any champion artifact. `artifacts.add()` calls `_sync_castle()`
(`artifacts.gd:144-148`), which recomputes
`castle_max = castle_max_hp(game) × structures.modifier("castle") + bonus`
(`artifacts.gd:306-310`). `castle_max_hp()` (`v3_artifacts.gd:159-167`) sums seal + Blood
Oath + tree bonus only — it never reads the `castle_max_hp_run` ledger delta written at
`events.gd:699-707`. The +3/+2 (or blood_rite's −4, in the player's favour) silently
reverts, and the ledger entry (permanent, `maps_left -1`, `events.gd:701`) is never
re-applied — including at save load and at the next map (`game.gd:1564` recomputes from
the same function).
Scenario B (temp max): **refugees**/**wall_repair** temp +4/+5 (`events.gd:689-692`) is
lost the moment any artifact is added mid-map by the same sync; at map end
`on_map_end()` then subtracts the temp delta *again* from whatever `castle_max` currently
is (`events.gd:384-390`), because the revert is booked from the ledger entry, not from
what sync left behind. The next map's seal application resets the base
(`game.gd:1564`), which bounds the damage, but within the map the promised HP is gone.

### L-06 — Free merchant chests are charged (P1)
Scenario: packer resident, play **pk_lost_cargo** → either card grants a
`merchant_chest` (`data/events_v1.json:2214-2238`); card line says "Free {what}"
(`events.gd:1594-1595`, `scripts/locale/en.json:3797` / TR `Bedava …`).
`apply_event` adds a showcase chest with `free: true` (`bazaar_v3.gd:1110-1113`, `:1140-1141`),
but `buy_showcase()` always computes `_showcase_price()` and spends stones
(`bazaar_v3.gd:81-92`, price at `:1319-1320`); the `free` flag is written and persisted
(`:1165`) but never read anywhere. gb_double/gb_rigged cards that already cost
stones/mana up front pay twice.

### L-07 — Named `merchant_visit` arrivals are substituted (P1)
As in §2 item 4: the letter that requires e.g. a tower_merchant resident
(`data/events_v1.json:1935-1937`) offers "Invite the caravan" → `merchant_visit:
tower_merchant` (`:1961-1968`), whose line names that merchant
(`events.gd:1582-1584`). At the next map start, `_arrivals` are honoured only if the type
is in `available`, which excludes resident professions (`bazaar_v3.gd:1056`); otherwise
`type = available.front()` (`bazaar_v3.gd:1060-1065`). Since the event could only be drawn
while that profession *is* resident, the substitution fires every time for typed cards
(tm/rm cards). Untyped `merchant_visit` (market_fire) works as "some merchant", which is
what its text promises.

### L-08 — Curses are mostly inert (P1)
Curse definitions (`data/events_v1.json:59-116`, duplicated in the pack table
`data/merchants_v3.json:255-296`) carry either `mult` or `delta`. Both ledger readers
(`events.gd:334-345` and its bazaar copy `bazaar_v3.gd:535-546`) multiply only `mult`
entries and ignore `delta`. Live: only `greed` (`shop_price ×1.2`, read at
`bazaar_v3.gd:448`). Dead on arrival: `heavy_magic` (`graft_fee ×1.25` — graft price at
`game.gd:3447` never reads the ledger), `dry_spring` (wave-clear mana), `hungry_crown`
(champion reward), and all four delta curses (`fragile_throne` castle max −4,
`thin_stock` catalogue lines −2, `night_blindness` range −0.5, `bloody_road` leak +1).
Pack curses take the same path (`bazaar_v3.gd:103-128`, applied on delivery at
`merchants.gd:1006-1010`), so a "cursed" card's visible curse usually does nothing while
its upgrade applies. **purification** can thus be played (40 mana or 2 castle HP,
`data/events_v1.json:1134-1158`) to remove a curse that never did anything.

### L-09 — "Pick one" effects grant a predetermined item (P1)
Body cards with `choices: 3` (crowded_square, tribe_envoy, armory_cache, tm_caravan,
tribe_warband, bs_forge_fire `choices: 2`) render "Pick one of {n} … bodies"
(`scripts/locale/en.json:3433`, `events.gd:1552-1557`) and the view even resolves the
candidate ids (`events.gd:953-956`). But `_apply_body_effect` grants
`candidates[i % size]` — for the usual `count: 1`, candidates[0] of a seeded shuffle
(`events.gd:836-848`, `:1216-1235`) — and the UI never passes a `body_id` selection
(`structures.gd:939` calls `choose` with no extra). Same shape for runes:
`blood_price` cards carry `selectable: true` (`data/events_v1.json:1573`, `:1588`) and the
line "rune of your chosen family" (`events.gd:1550-1551`), but `_pick_rune_family`
(`events.gd:1168-1181`) rolls a random open family unless an `extra.rune_family` is
supplied, which the UI never does. Deterministic-by-seed is not the same as seen-by-player:
the card is presented as a choice that does not exist.

### L-10 — Sacrifice chooses the first artifact for the player (P1)
**offering** c0 costs `{artifact_sacrifice: 1}` (`data/events_v1.json:968-980`). The cost
line renders "Sacrifice 1 artifact" (`events.gd:1429-1431`). `_pay_cost` takes
`extra.artifact_id` if given, else `artifacts.ids()[0]` (`events.gd:634-645`); the UI
passes no extra (`structures.gd:939`). The sacrificed artifact — potentially the player's
strongest — is therefore arbitrary from the player's seat, contrary to
`EVENTS.md:45` ("oyuncu seçer"). The same first-item fallback applies to
`artifact_swap` (`events.gd:877-879`, currently unused in data) and `curse_remove`
(first ledger curse, `events.gd:907-912`).

### L-11 — Unstable rune upgrades a tower rune first (P2)
**unstable_rune**'s story is about a rune *"in your bag"*
(`scripts/locale/en.json:3500`). `_find_upgradable_rune` searches towers first, then
inventory (`events.gd:1306-1312`), and the UI supplies no `inv_slot`/`tower_index`
(`events.gd:1294-1305` are only reachable via test `extra`). With any tower socketed below
the grade cap, the bag rune the story describes is never the target; the tower whose rune
happens to be first in `game.towers` is upgraded instead, and its (dead, L-03) speed
debuff is recorded against no specific tower.

### L-12 — Graft coupons ignore their own restrictions (P2)
`game.v3_coupon_mult()` (`game.gd:1568-1572`) returns `1 - discount` for the first
`graft_coupon` ledger entry, regardless of `starts_next_map`, `family`, or `tag`.
Consequences: **forgotten_recipe** c0 (`discount 1.0, count 2, starts_next_map: true`,
`data/events_v1.json:1482-1487`) is spendable *this* map, although its line says
"(next map)" (`events.gd:1621-1623`); **sacred_flame** c0 (`family: fire, tag: burn`,
`data/events_v1.json:1078-1080`, card-gated on having fire) discounts *any* paid graft
(consumed at `rune_store.gd:696` whenever the fee is > 0), not a fire/burn graft.
Both are free grafts (`discount 1.0` → multiplier 0), which the texts do say
(`scripts/locale/en.json:3443-3444`); the scope words are wrong.

### L-13 — Card application is not atomic (P2)
`_apply_card` ignores `apply_effect` return values (`events.gd:492-508`), then erases the
letter, marks it seen+resolved and returns true (`events.gd:523-536`) even if an effect
failed (empty body candidates `events.gd:837-838`, a `store.put` failure on the second
rune of a multi-rune card `events.gd:823-824`). `_pay_cost` likewise deducts currencies
sequentially and can return false after a partial deduction (`events.gd:609-656`); the
pre-check in `_card_block_reason` (`events.gd:539-590`) makes this unlikely on the UI path
but does not make it impossible (state can change between check and apply within the same
call only via the effects themselves, e.g. sibling effects consuming slots). Test coverage
asserts atomicity only for the pre-check refusals (`tests/test_events_v3.gd:137-141`,
`:216-220`).

### L-20 — Court lamps ignore the slot rule (P2)
The annex, street and house are `_ok()`-gated (`castle_court.gd:116-133`), but the lamp
pair is placed unconditionally at computed positions on a (possibly reused) cell with
`claim=false` (`castle_court.gd:128-130`). DECISIONS requires an unsuitable slot to stay
empty (`docs/DECISIONS.md:3065`); a lamp can therefore float on water/a cliff edge/the road
where the wing itself was correctly refused. Relatedly, `_piece(claim=true)` clears decor
in a 3×3 neighbourhood but only claims/erases buildability for the centre cell
(`castle_court.gd:154-159`) — whether the wing footprint visually covers still-buildable
neighbour cells is UNVERIFIED (models absent in this copy; no placement test, TG-05).
`_seen()` also returns a detached `[]` when `account.data.v3` is not yet a Dictionary
(`castle_court.gd:104-108`), so `annex_seen` writes can be lost and the rising animation
replayed — fragile, P2.

### L-21 — Court booths truncate and share models (P2)
`arrive()` iterates `mini(ms.size(), lot.size())` (`castle_court.gd:173`): residents +
visitors beyond the valid lots (≤4, `castle_court.gd:28`) get no booth and no indication;
the merchants remain reachable from the HUD panel, so this is visual/click completeness,
not a progression block. All of gambler/money_changer/priest share the `keeper` booth
(`castle_court.gd:36-38`); a booth's identity is only discoverable by clicking it
(`game.gd:2847-2848`). Whether >4 simultaneous merchants is reachable depends on
tree `extra_merchant` counts — UNVERIFIED in this audit; the truncation itself is certain
code behaviour.

## 4. EXPLANATIONS (player-facing text)

EN/TR parity: for every key sampled (seal names/descriptions, curse names/effects, EV node
names/descriptions, `ev3_fx_*`, `court_*`, profession event titles/stories), the EN and TR
files carry the same keys at the same lines with matching numbers — e.g. seals
`scripts/locale/en.json:3718-3733` vs `scripts/locale/tr.json:3718-3733`, curses
`en.json:3226-3241` vs `tr.json:3226-3241`. A full mechanical parity diff was not run
(UNVERIFIED beyond sampling); `tests/test_events_v3.gd:58-73` asserts title/story/label
presence in both languages for all events. The problems below are semantic, identical in
both languages unless noted.

1. **Wrong numbers — seal tier (L-15).** `_seal_view` computes
   `total_tier = RunV3.tier(next_idx, cur_add + t_add, start_tier)` where `cur_add` is the
   *current* map's seal_add (`structures.gd:274-281`). Applying the chosen seal sets
   `seal_add = t_add` only (`game.gd:1561`). Example: map 2 was sealed at +2; at its end
   the map-3 panel advertises tier `base + 2 + t_add`, but map 3 actually runs at
   `base + t_add`. The player chooses difficulty from an inflated number whenever the
   previous seal had `tier_add > 0`.
2. **Wrong promise — seal reward (L-16).** The reward line is
   `"Reward: +%d%% mana, stones and Faith"` (`en.json:3724`) fed by
   `reward_pct = seal.reward × 100` (`structures.gd:291-293`). `seal_mult = 1 + reward`
   (`game.gd:1563`) is read only for Faith (`enemy_camps.gd:366-367`). Mana/stones scale
   only through `money_mult(tier) = 1 + 0.15×(tier−1)` (`run_v3.gd:63-64`,
   `data/run_v3.json:69`), applied e.g. to champion money (`enemy_camps.gd:405-407`).
   A tier_add-0 seal with `hp30` (reward 0.25) therefore pays +25% Faith and +0% mana/
   stones from the seal, while the card says +25% to all three.
3. **Wrong promise — closed bazaar (L-14).** Seal description and keyword definition say
   the castle stall and travelling merchants close (`en.json:3731`,
   `keyword_text.gd:151-164`); nothing closes them.
4. **Wrong promises — letter outcome lines.** Generated from data, hence wrong wherever
   L-01/L-02/L-03/L-04/L-06/L-07/L-08 apply: "Pick one of {n} … artifacts/bodies"
   (`en.json:3433-3435`), "rune of your chosen family" (`:3431`), "+{n} choice at the next
   Seal" (`:3442`), "Free {what}" (`:3797`), named `merchant_visit`
   (`events.gd:1582-1584`), the curse effect texts (`en.json:3227-3241`), the map_buff axis
   lines (`en.json:3451-3460`), "The next {n} waves are revealed" (`:3445`), "A {what} is
   added to the map" (`:3447`), pack size lines (`:3403-3407` + cursed-card suffix).
5. **Missing — wings are never explained.** `ft_EV_M2_desc` / `ft_EV_M4_desc` say only that
   letters "start to arrive" (`en.json:3674`, `:3678`; generated in
   `tools/faith_tree_text_v3.py:184-187`). Neither the tree tooltip nor any other text says
   EV_M2 also builds the temple wing, EV_M4 the mine wing, or that blood letters have no
   wing of their own. The player learns from the one-time notification after the fact
   (`castle_court.gd:254`, `en.json:3756-3758`).
6. **Missing — letter deadline and queue.** The HUD button names only the first pending
   letter (`hud_status.gd:431-442`); with two letters pending (normal map W2+W3) the second
   is invisible until the first resolves. No text states letters expire at map end; the
   "If left unanswered: …" footer appears only for events that *have* a silence effect
   (`events.gd:1414-1420`), implying — wrongly — that the others are consequence-free to
   ignore past the map boundary (they silently resolve, `events.gd:192-199`).
7. **Vague — category letter.** Cards read "Element runes" / "Summon runes" with a story
   that the merchant "asks which runes to bring" (`en.json:3855-3858`). Neither card says
   the outcome is *8* castle runes (4 from the category + 4 from the rest,
   `bazaar_v3.gd:661-671`, `data/merchants_v4.json:6-8`), that other runes then come only
   from a rune merchant, or what happens if the letter is ignored (L-19).
8. **Unclear — signed exchange delta.** `ev3_fx_exchange_rate` is
   `"Money changer rate {n} mana"` fed with a *signed delta* (`events.gd:1587-1589`), so a
   −2 improvement renders as "rate −2 mana" in both languages (`en.json:3793`,
   `tr.json:3793`) — readable as the new rate, meant as the change.
9. **Incomplete — seal descriptions vs data.** `no_terrain` is described as removing only
   "high ground or water" (`en.json:3733`), but the generator also removes forest-edge/
   crystal bonuses and all map elements (asserted `tests/test_v3_seals.gd:322-325`).
   `fast_swarm` mentions only opening waves (`en.json:3726`), while the seal also doubles
   the `fast` weight from wave 3 on (`enemy_camps.gd:233`, `:248-249`). `hp30`'s "+30%"
   matches `hp_mult 1.3` (`data/run_v3.json:339-342`) — that one is exact.

## 5. TANGLED CODE

1. **The ledger is a write-only graveyard (L-25/L-26 context).** `events.gd:3-5` frames the
   ledger as an API for "later systems"; the later systems for pack/map_buff/faith/
   seal_preview/wave_preview/map_element/catalogue were never built, but the cards, texts
   and tests were shipped against the ledger entries instead (TG-01). `LEDGER_ONLY_TYPES`
   (`events.gd:15-28`) is defined and never referenced anywhere else.
2. **Duplicated ledger rule.** `events.gd:325-345` (`ledger()`, `ledger_mult()`) and
   `bazaar_v3.gd:524-546` (`_ledger()`, `_ledger_mult()`) are identical implementations
   reading the same array; `capacity()` and `_extra_merchant_count()`
   (`bazaar_v3.gd:593-609`, `:691-700`) add a third and fourth hand-rolled reader, the
   latter matching ledger types (`extra_merchant`, `travelling_merchant`, `old_friend`)
   that no current effect ever writes. Fixing delta-curse handling (L-08) in one copy
   would silently diverge from the other.
3. **Dead effect types still fully wired.** `catalogue_line`/`catalogue_capacity`
   (`events.gd:732-735`, texts `en.json:3439-3440`) and `artifact_swap`
   (`events.gd:871-890`) have no occurrences in the current `data/events_v1.json`
   catalogue, but keep engine code, icons, texts and tests. Similarly dead config:
   `merchants_v4.json:4` `rune_price_decay_keep: 1.0` is never read (run v3 skips decay by
   early return at `economy.gd:93-94`, which is the correct behaviour — the config is a
   decoy), and `run_v3.json:326` `seals.count: 2` is ignored by the hardcoded 2-offer roll
   (`run_v3.gd:290-312`).
4. **Three curse systems.** (a) event curses in `data/events_v1.json:59-116`; (b) an
   identical-axis copy for packs in `data/merchants_v3.json:255-296` with DV names reused
   via `ev3_curse_<id>_*` keys (`bazaar_v3.gd:421-427`); (c) legacy structure curses read
   through `structures.modifier()` from `game.structure_run.curses`
   (`structures.gd:614-619`). The events engine mixes (a) and (c): `has_curse` and
   `curse_remove` fall back to the legacy store (`events.gd:456`, `:576`, `:917-922`), and
   removing a legacy curse triggers `artifacts.on_curses_changed()` → castle sync
   (`artifacts.gd:186-188`), which interacts with L-05.
5. **Castle max HP has three writers.** Events mutate `game.castle_max` directly
   (`events.gd:689-707`, revert `:388-390`); `v3_artifacts.castle_max_hp()` recomputes it
   from seal/tree/artifact sources only (`v3_artifacts.gd:159-167`); `artifacts._sync_castle()`
   recomputes it again on every artifact add/remove/restore
   (`artifacts.gd:306-310`, callers `:148`, `:162`, `:182`, `:187`). L-05 is the observable
   consequence; any fix must pick one authority (see §6, R-2).
6. **Two renderers for one letter.** `events.view()` (`events.gd:139-177`, legacy shape,
   still used for the HUD title at `hud_status.gd:435` and by tests) and
   `events.panel_view()` (`events.gd:1406-1460`) independently resolve effects
   (`_resolve_effects_for_view` `:931-958` vs `effect_lines` `:1529-1645`). `structures._event_view`
   then duplicates the extra-choice construction a third time in its fallback
   (`structures.gd:346-354` vs `events.gd:1451-1459`), unreachable while `panel_view`
   returns a value (`structures.gd:315-318`). Seal logic is likewise split: roll in
   `run_v3.gd`, offer cache/pick/apply in `game.gd:1544-1564`, panel in `structures.gd`,
   preview effect (dead) in `events.gd`.
7. **Group-open truth is triple-sourced.** Data `start_open`, the run-start snapshot
   (`game.gd:400`), and legacy unlock flags (`events.gd:1047-1052`) — with a permissive
   fallback returning true when unlocks are absent (`events.gd:1044-1045`). Run-v3 faith
   unlocks deliberately do not carry `event_group` on the unlocks object
   (`faith_tree.gd:178-179` passes), so the legacy branches are dead in real runs yet load-
   bearing in tests. The court reads a fourth source: live tree ranks
   (`castle_court.gd:89-93`), so a dev/all-unlocked run (`game.gd:396-397`) gets all letter
   groups but no wings unless the tree nodes are actually owned.
8. **Stale generator vs data (L-25).** `tools/events_v2_build.py:317` replaces
   `data["events"]` wholesale with its own 35 entries. It still emits `catalogue_line`
   for market_fire (`:41`) and `catalogue_capacity delta 2` for guild_offer (`:86-87`),
   where the live data has `merchant_visit` (`data/events_v1.json:139`) and
   `resident_capacity delta 1` (`:502`, `:513`); and it knows nothing of the 14 profession
   events or `castle_rune_category` (`data/events_v1.json:1929-2586`, no matches in
   `tools/`). Re-running the documented source of truth would delete 15 letters and
   resurrect two dead effects. The data file's own header still points at this script
   (`data/events_v1.json:3`).

## 6. REFACTOR OPTIONS

| id | proposal | benefit | risk | size |
|---|---|---|---|---|
| R-1 | Wire the dead effects or retire them: `artifact_offer` → deferred structures artifact panel (reuse `_open_artifact`, `structures.gd:428-437`, and the deferred-decision queue); `pack` → free showcase chest via bazaar `_add_chest` or a pending pack; `seal_preview` → `roll_seals` gains `extra_choices` (honour `data/run_v3.json:326` count too); `map_element` → next-map `elements_open` bonus; `wave_preview` → reveal next-wave preview data or drop the card. Delete cards whose effect stays unwired. | Letters tell the truth; removes the largest class of P1s (L-01…L-04) | Deterministic seeds/replay expectations change; balance of free packs/artifacts needs playtest | L |
| R-2 | Make `v3_artifacts.castle_max_hp()` the single authority: base(seal/blood oath) + tree + Σ ledger `castle_max_hp_run` deltas + current-map temp entries; `artifacts._sync_castle()` calls it for run v3 without direct mutation in events; `on_map_end` only expires ledger entries. | Fixes L-05 both directions; one writer | Existing saves carry ledger deltas that were never applied — applying them on load changes castle HP for those saves (arguably a fix); needs a migration note | M |
| R-3 | Implement real sub-choices for letter cards (body pick, rune family pick, artifact pick, sacrifice target, upgrade target) reusing existing pick panels, passing `extra` through `structures.choose` (`structures.gd:939`); until then, change texts/data to "random" wording. | Matches EVENTS.md contract and generated texts (L-09, L-10, L-11) | New UI states in the decision panel; deferred-decision interplay with pack/artifact panels | L (UI) / S (honest-text fallback) |
| R-4 | One ledger reader: move `_ledger_mult` into events (or a small ledger helper), support `delta` axes, and implement each curse axis at its site (graft fee `game.gd:3447`, wave-clear mana, champion reward `enemy_camps.gd:406-407`, tower range, champion leak, castle max via R-2); delete the dead `thin_stock` axis or repoint it. | Curses/pack curses become real (L-08); single rule to test | Balance: several curses becoming live at once is a difficulty step | M–L |
| R-5 | Seal truth pack: fix `_seal_view` tier to `tier(next, t_add, start)` (S); implement `bazaar_closed` as a bazaar/court gate with closed-panel text (S); either apply `seal_mult` to mana/stones at the champion/wave sites or rewrite the reward line to "Faith +N%" plus the tier money note (S). | L-14, L-15, L-16 closed | `bazaar_closed` players lose a shop they may have planned around — intended by design | S |
| R-6 | Merchant-letter fixes: honour named `merchant_visit` by allowing a second visitor of a resident profession (or reword to a generic arrival); make `merchant_chest` actually free in `buy_showcase` and expose `free` in `_showcase_view`. | L-06, L-07 closed with small, local changes | Arrival substitution may currently be load-bearing for test `test_bazaar_v3.gd:334` expectations — re-derive expectations | S |
| R-7 | Graft coupon honesty: `v3_coupon_mult` skips `starts_next_map` entries and matches `family`/`tag` when present; consume only on a matching paid graft. | L-12 closed; texts become accurate | Coupons may expire unused more often (balance) | S |
| R-8 | Court hardening: gate lamps with `_ok()`; extend booth lots or add a HUD-only fallback notice when merchants exceed lots; attach/create the account `v3` dict in `_seen()`; load court pieces with `GLB.instance(..., optional=true)` semantics or an existence check so a missing model does not claim cells for an invisible wing (`castle_court.gd:145-160`, `glb.gd:19-27`). | DECISIONS slot rule honoured everywhere; no invisible claims (L-20, L-21) | Visual only; low | S |
| R-9 | Regenerate from one source: fold the 14 profession events + category event into the generator (or a second checked-in builder), update market_fire/guild_offer mappings, and add a freshness test (build output == committed data). | L-25 hazard removed; future event edits safe | Locale put-locking workflow (`tools/locale_put.py`) must be preserved | M |
| R-10 | Explanation pass: tree descriptions for EV_M2/EV_M4 mention the wings; HUD letter shows pending count and a map-end hint; category cards state the 4+4 outcome; `exchange_rate` line uses "rate changes by {n}"; correct `no_terrain`/`fast_swarm` seal lines. | L-22, L-23, L-24 closed | Text-only; locale parity must be maintained EN/TR | S |
| R-11 | Atomic card application: validate *all* effects (slots, candidates, pack-open, artifact availability) in `_card_block_reason`, make `_pay_cost` check-then-pay, and abort without resolving if any effect fails; roll back a sacrificed artifact on failure. | L-13 closed; no paid-for-nothing resolutions | Duplicates some apply logic in validation; must keep seeded outcomes identical | M |

## 7. TEST GAPS

Existing coverage is broad for the *engine mechanics* (schedule, pick/no-repeat, costs,
gamble determinism, blob round-trip, seal-mod army/map effects) — see
`tests/test_events_v3.gd:33-526`, `tests/test_v3_seals.gd:29-333`,
`tests/test_bazaar_v3.gd:317-359`, `tests/test_castle_court.gd:9-26`. The gaps are almost
all at the letter→live-game seam:

- **TG-01 Ledger-as-assertion.** `test_events_v3.gd:239-256` verifies `pack`, `seal_preview`,
  `graft_coupon`, `wave_preview`, `map_element` and the `kill_mana`/`faith_gain` axes only
  by taking ledger entries; `:154-155` (pack), `:229` (tower-speed debuff) likewise. No
  assertion touches mana income, champion HP, seal offers, the generated map, or the next
  wave preview. These tests would pass with the effects deleted from the game.
- **TG-02 Artifact offers.** `:189-196` asserts the ledger entry and the `offer_requested`
  signal. Nothing asserts a player can pick an artifact from a letter, that the structures
  artifact panel opens after the letter resolves, or that a sacrifice is returned on
  failure. There is no live listener to test against (L-01) — the gap and the bug are the
  same fact.
- **TG-03 Seal panel truth.** `test_run_v3_flow.gd:62-78` checks roll shape (2 offers,
  first plain, seeded) and that choosing stores a pick — not the displayed tier value
  (L-15), not reward payout in mana/stones/Faith (L-16), and not `bazaar_closed`/`night`
  panel behaviour. `test_v3_seals.gd:29-53` covers rolling exposure for
  fast/shield/double/two/no_terrain; `bazaar_closed` appears in no seal test (by grep).
  `castle15` is covered only as a direct `v3_apply_seal` call (`test_run_v3_flow.gd:67-71`).
- **TG-04 Merchant letters.** `test_bazaar_v3.gd:317-334` covers the `resident` condition,
  immediate `priest_heal`, and a `merchant_visit` for a *non-resident* gambler. No test
  draws a profession event through `pick()` with a resident present, none checks that a
  typed visit brings that profession when it is resident (L-07), and none checks that a
  `merchant_chest` letter chest is free to buy (L-06).
- **TG-05 Court placement.** `test_castle_court.gd:9-26` asserts `earned()` mapping and
  that model files exist (asset presence UNVERIFIED in this text copy — the check cannot
  pass here because `assets/` is absent). Nothing tests `_place_annexes` on a rejected
  slot, lamp gating (L-20), booth lot exhaustion (L-21), `arrive()` click routing, or
  `annex_seen` persistence across maps/saves.
- **TG-06 Castle-max persistence.** `test_events_v3.gd:181-187` checks immediate
  `castle_max_hp_run` values and ledger permanence only. Nothing adds/removes an artifact
  afterwards, crosses a map end, or round-trips a save — the three paths that lose the
  delta (L-05).
- **TG-07 Python/reference parity.** `rules/python/` contains no letters/seals engine (by
  search for `events_v1|roll_seals|seal_reward|EV_M2`: no matches); the only Python check
  is the faith-tree unlock cross-reference (`tests/python/test_faith_tree.py:198-210`).
  Whether letters/seals require a Python twin is UNVERIFIED against project rules (the
  parity rule in `game/CLAUDE.md:47-48` is stated for rune mechanics); if required, this is
  a full gap, and if not, it should be documented as Godot-only like the court.
- **Smaller missing cases:** category letter expiry/re-offer and its interaction with the
  EV_K4 extra card (L-19); extra-choice resolution via the blob rewrite
  (`structures.gd:922-937`) has no direct test; coupon `starts_next_map`/family/tag
  behaviour (L-12); sacrifice target selection (L-10); generator freshness (L-25) — no test
  compares `tools/events_v2_build.py` output with committed `data/events_v1.json`.

REPORT COMPLETE
