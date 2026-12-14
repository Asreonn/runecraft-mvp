# Merchants v4 — design (Claude, 9 Dec 2026)

> **Updated 13 Dec 2026 (user playtest).** Every merchant restocks on each map; a merchant type the faith tree has not
> opened never appears (the tower merchant too: it needs `MERCHANT_ROOT`); a merchant with nothing to sell is not shown;
> base `resident_capacity` is 0 (§2). The "Closed Bazaar" seal is gone (SEALS_V2: "Expensive Bazaar", prices ×1.6).

The user's request, 9 Dec 2026, summarised (their words are logged in TODO.md, P4 "merchant system v4"):
- The castle merchant starts with 4 towers and 8 runes. Other merchants sell the other unlocked towers and runes.
- A merchant you meet can be used for one-time buys, or added to the castle so it stays. The skill tree sets how many
  merchants the castle can hold.
- Price rises must not decay inside a map ("I'll wait and buy cheap next wave" must not pay off). Prices follow
  income.
- Professions: tower merchant, rune merchant, money changer, packer, gambler, priest, blacksmith. The keeper (relic
  merchant) is removed; artifacts come from bosses and the packer.
- Every profession brings its own events. Its event pool joins the castle letters while it lives in the castle.
- Fix skill-tree texts and other mechanics that contradict this.

This replaces `docs/design/RUN_V3_MASTER_PLAN.md` §6 where they disagree. Everything below applies to run v3 only
(`RunV3.active(game)`). Older merchant modes stay untouched.

## 1. Castle merchant (always there)

**Runes: the castle runes.**
- The castle merchant sells exactly the run's *castle runes* (at most 8), G1, for mana. Price is
  `economy.rune_cost`, see §5.
- With 8 or fewer unlocked runes, every unlocked rune is a castle rune and there is no choice.
- With more than 8 unlocked runes, the run start asks the player to pick a **category**. Categories are data in
  `merchants_v4.json`:
  - `elements`: fire, ice, electric, poison, water, stone, light, blood, mana, wind
  - `summons`: meteor, volcano, golem, hive
- The castle runes are then 4 random unlocked runes from the chosen category, plus 4 random from the remaining unlocked
  runes. If the category has fewer than 4 unlocked runes, take them all and fill up from the rest.
- The choice is a run-start decision (same flow as the other run-start picks). Store it in `campaign.run.v3`. Saves
  without it take 8 random unlocked runes, seeded.
- Every other unlocked rune can be bought only from a rune merchant (§2).

**Towers: the castle towers.**
- At run start: 4 random unlocked tower bodies, G1, for stones. Keep at least one supporter among them when one is
  unlocked.
- There are 4 more tower places. At the start of each new map (map 2, 3, 4 and 5), one new tower comes from the
  castle pool (unlocked bodies not yet in the castle) until all 8 places are full.
- The castle towers are **not rows** with stock. Shown like the rune list, they are a sales area: unlimited buys, price
  per §5.

**Chests: the champion chests.**
- Champions (bosses) leave a chest in the castle chest compartment, as now (`showcase`).
- ~~New: the chest kind is rolled, tower / rune / artifact = 45 / 35 / 20, weights in data. The size is by camp tier, as now. The price stays at the showcase rate (×0.8).~~ (9 Ara akşamı değiştirildi.)
- Current (9 Dec evening, `DECISIONS.md` merchant v4 section): narrow rarity band per chest size; artifact chest priced as a fraction of the band's artifact price; grades may exceed the tree cap. Band tables: `data/merchants_v3.json`, `data/merchants_v4.json`.

**The castle no longer has the mana→stone exchange.** It moves to the money changer.

## 2. Professions (travelling merchants)

- **Arrival.** At each map start, `merchant.base_count` (1) merchant comes to the castle gate. The skill tree adds
  more (`extra_merchant`). A castle letter can also bring one (effect `merchant_visit`, with an optional type).
- **Type.** Rolled among the *open* professions (§4), excluding professions already living in the castle.
- **Instance.** A visitor is a merchant *instance* with its own rolled traits: its pool, its exchange rate, its heal
  amount.
- **Buying.** "Buy" buys one product once, at ×1.25 (`buy_once_mult`). The visitor leaves when the map ends.
- **Adding to the castle.** "Add to castle" makes the instance a **resident**, for a one-time stone cost per
  profession (data `resident_cost`, reduced by the tree's `trade_open_price`). A resident:
  - stays for the whole run;
  - restocks at every map start;
  - sells at ×1.0;
  - activates its event pool (§3).
  - The castle holds `resident_capacity` residents: **0 base** plus the tree (`MERCH_K1/K4/K6`). Changed 13 Dec 2026
    (user playtest: "add to castle only after the skill tree opens a place, and only if there is room"): with no room
    the "Add to castle" button is hidden, when full it is disabled; there is no replace prompt any more.

| Profession (id) | Name TR / EN | Instance traits | What it sells (each map for a resident, once for a visitor) |
|---|---|---|---|
| `tower_merchant` | Kule Tüccarı / Tower Merchant | pool: 6 unlocked bodies not among the castle towers (fewer if not available) | 4 random bodies from its pool, G1 (10% chance each of G2); stones, tower price §5 |
| `rune_merchant` | Rün Tüccarı / Rune Merchant | pool: up to 4 unlocked runes that are not castle runes | its pool's runes, G1, mana. A resident adds its runes to the castle rune list for good |
| `money_changer` | Dövizci / Money Changer | rate: mana per stone rolled in [10, 18] (data); lower is better | the exchange: N mana → 1 stone, at most 4 per wave, +1 mana per use in a wave (as the old exchange). A resident keeps its rolled rate; a cheap changer is worth adding |
| `packer` | Paketçi / Packer | — | 3 random chests each map: tower or rune chests, small / large / mega by weight; artifact chests rarer (data `artifact_chance` 0.15) |
| `gambler` | Kumarbaz / Gambler | — | 2 *gambler chests* (new pack kind `gamble`): each option is rolled with no rules: any of body / rune / artifact, any rarity, any grade G1–G5. One chest can hold a legendary G5 and a common G1 together |
| `priest` | Rahip / Priest | heal: castle HP rolled in [3, 8] (data) | a service, once per map: pay mana (data, scaled §5) to restore that much castle HP (capped at max). Priests differ in heal amount; keep the best one |
| `blacksmith` | Demirci / Blacksmith | — | a service, once per map, expensive (stones, data): **dismantle** one placed tower; its body (same grade) and its rune go back to the inventory, nothing is lost. Unlike selling, which refunds stones and loses the body |

- **The keeper is removed** from types, products, tree and texts. Saves holding a keeper visitor or resident convert
  it to a packer.
- **Artifacts come from:** champion chests (artifact kind), the packer's artifact chests, the gambler.

## 3. Profession events

- `data/events_v1.json` gets one group per profession: `merchant_tower`, `merchant_rune`, `merchant_money`,
  `merchant_packer`, `merchant_gambler`, `merchant_priest`, `merchant_blacksmith`.
- Each group has **two** events. A group is eligible only while a resident of that profession lives in the castle
  (new condition `resident: "<type>"`).
- Event cards use the existing effect types plus the new ones below. Write the stories and cards in EN and TR, short,
  in the tone of the existing events.

| Effect | What it does |
|---|---|
| `merchant_visit` (`type` optional) | an extra visitor next map |
| `resident_restock` | the residents roll their stock again now |
| `exchange_rate` (`delta`) | the money changer's rate changes |
| `priest_heal` (`amount`) | a free heal now |

- Examples:
  - **Priest, "A pilgrim's offering":** pay mana for a free heal next map, or take stones and lose 2 castle HP.
  - **Blacksmith, "Spare parts":** one free dismantle this map, or a small tower chest.

## 4. Skill tree (faith tree, merchant region)

| Node | Becomes |
|---|---|
| `MERCHANT_ROOT` | opens `tower_merchant` (was smith) |
| `MERCH_M1` | opens `rune_merchant` (was runesmith) |
| `MERCH_M2` | opens `packer` |
| `MERCH_M3` | opens `money_changer` (was keeper) |
| `MERCH_K1`, `MERCH_K4`, `MERCH_K6` | **resident_capacity +1** each, at max rank (was catalogue_capacity); one rank each |
| `MERCH_K3` | champion chests +1 option (was showcase_extra); keep it if that is the current meaning |
| `MERCH_K2`, `MERCH_K5`, `MERCH_N1` | unchanged: trade_open_price, shop_price, extra_merchant |

- **New mechanic nodes:**
  - `MERCH_M4` opens `gambler`
  - `MERCH_M5` opens `priest`
  - `MERCH_M6` opens `blacksmith`
- Place the new nodes in the merchant region, following the tree's layout rules and tests. Write the node texts in EN
  and TR.
- Fix every tree text, tooltip and locale string that still describes the old model: catalogue lines, keeper,
  exchange in the castle, stall capacity.

## 5. Prices

- **No decay inside a map.** `rune_price_decay_keep` becomes 1.0: a rune's purchase counter never drops during a map.
  At map start every counter resets to 0, because towers and runes dissolve at map end (K13).
- **Tower price:** unchanged. 6 × 1.18^(bought this map), reset each map, × the body's rarity and grade multipliers.
- **Income scaling.**
  - All merchant prices are multiplied by `income_scale(map) = 1 + price_scale_per_map × (map − 1)`, data, start
    0.12. This covers rune, tower, chest, service and resident costs.
  - The exchange rate does **not** scale: it is a price in mana per stone, and mana income grows too.
  - Measure with the existing economy probes that expected mana/stone income per map grows at least as fast as
    `income_scale`. Report the numbers; tune `price_scale_per_map` down if not.
- **Unchanged** skill-tree and artifact price modifiers: `shop_price`, curses, `merchant_price`.

## 6. Data, saves, UI

- **Data.** New `data/merchants_v4.json`: professions, traits, rune categories, resident costs and capacity,
  price_scale_per_map, chest kind weights, gamble pack. Keep `merchants_v3.json` for packs and price tables that stay;
  remove only what v4 replaces.
- **Code.** Grow `scripts/bazaar_v3.gd` (or add `scripts/bazaar_v4.gd` used by it) with:
  - residents, instances with traits;
  - the castle runes and castle towers;
  - the services: exchange, heal, dismantle;
  - the gamble pack.
  - All public views stay plain dictionaries for the UI.
- **Saves.**
  - `to_blob`/`from_blob` carry residents, the castle runes and towers, and the per-map service uses.
  - Old v3 saves convert: catalogue body lines become castle towers (max 8); keeper becomes packer; the exchange line
    is dropped.
- **UI.**
  - `ui/merchant_panel.gd` must keep working with the new views: the castle tab shows runes, towers and chests; the
    visitor and resident cards show the profession's products and services.
  - Reuse the existing card kinds (body, rune, pack, artifact) and buttons. Profession names come from locale; their
    stall models are `props/v2/stall_<type>.glb` (Claude installs the new models later; fall back to an existing stall
    when a file is missing).
  - The run-start rune category pick uses the existing decision UI.
  - No new art. Open visual questions go into the report; Claude decides them.
- **Tests.** Update the bazaar, merchant and playtest tests to v4, and add tests for:
  - the castle runes (≤ 8, the category rule);
  - the castle towers (4 + one per map up to 8);
  - residents (capacity, replace, restock each map);
  - every profession's products and services;
  - no price decay within a map, and the reset at map start;
  - income scaling;
  - the gamble pack (any kind, rarity and grade);
  - profession events eligible only with a resident;
  - old-save conversion.
  - Python economy probes updated if they model the merchant.
