# RuneCraft — Artifacts, Packs and Economy audit

Read-only static audit. No files under `game/` were modified and no Godot/Python
run was executed for this report; runtime claims are code-path traces, and
items that could not be settled from the text alone are marked UNVERIFIED.
`docs/DECISIONS.md` is treated as binding over older design documents, with
its later (November–December) sections overriding earlier ones.

## Summary

| id | type | severity | title | file:line |
|---|---|---|---|---|
| AE-01 | BUG / SPEC | P1 | Run v3 wave-clear, kill mana and stone scale ignore `run_v3.json` (legacy numbers paid) | `scripts/game.gd:1662`, `scripts/game.gd:2176`, `data/run_v3.json:283` |
| AE-02 | BUG / SPEC | P1 | Seal reward +% mana/stones never applied (only Faith) | `scripts/enemy_camps.gd:405`, `scripts/game.gd:1563` |
| AE-03 | BUG | P1 | v3 mod artifacts lose their mods after save/load (`restore` never re-syncs build) | `scripts/artifacts.gd:674`, `scripts/save_system.gd:524` |
| AE-04 | BUG | P1 | Wet Ground / Meteor Caller hooks run before map rebuild and not on load | `scripts/game.gd:1363`, `scripts/game.gd:1382`, `scripts/v3_artifacts.gd:246` |
| AE-05 | BUG / SPEC | P1 | Event `pack` effects charge the player and grant nothing | `scripts/events.gd:774`, `data/events_v1.json:151` |
| AE-06 | BUG / SPEC | P1 | Event/pack curse and buff ledger axes mostly have no consumer | `scripts/events.gd:334`, `scripts/bazaar_v3.gd:535` |
| AE-07 | TEXT / BUG | P1 | Pack curses are invisible in the pack ritual (no curse on card/tip) | `scripts/bazaar_v3.gd:371`, `ui/pack_stage.gd:238` |
| AE-08 | BUG | P1 | Run v3 castle-tower displayed price ≠ charged price | `scripts/bazaar_v3.gd:723`, `scripts/game.gd:2372` |
| AE-09 | TEXT / SPEC | P1 | v3 kept-artifact texts show v1 numbers (R02/R04/R07) while code applies overrides | `scripts/artifacts.gd:584`, `data/artifacts_v3.json:33` |
| AE-10 | SPEC | P2 | v3 sell refund 0.6 in data, 0.5 paid in code | `data/run_v3.json:290`, `scripts/economy.gd:171` |
| AE-11 | BUG | P2 | Visitor money-changer `exchange_bought` never set; repeatable every wave | `scripts/bazaar_v3.gd:838`, `scripts/bazaar_v3.gd:813` |
| AE-12 | BUG | P2 | Artifact large/mega packs can roll a curse with no upgrade | `scripts/bazaar_v3.gd:163`, `scripts/bazaar_v3.gd:371` |
| AE-13 | BUG | P2 | Champion-chest fallback can create an unsellable rune-mega chest; packer fallback likewise | `scripts/bazaar_v3.gd:1101`, `scripts/bazaar_v3.gd:1029` |
| AE-14 | BUG | P2 | `confirm_pack` ignores failed artifact `add()` (paid artifact silently lost) | `scripts/merchants.gd:1011`, `scripts/artifacts.gd:144` |
| AE-15 | SPEC / BUG | P1 | R08 extra pack options dead in V2 and Run v3 packs | `scripts/merchants.gd:886`, `scripts/merchants.gd:923` |
| AE-16 | SPEC | P2 | L06 Royal Offer includes the Artifact Keeper, contrary to the recorded ruling | `scripts/merchants.gd:590`, `scripts/merchants.gd:571`, `docs/DECISIONS.md:2792` |
| AE-17 | TEXT | P1 | S05 text promises passive/early-call mana that no longer exists; C02/C03 shorts ignore roads numbers | `scripts/locale/en.json:1693`, `scripts/artifacts.gd:315` |
| AE-18 | TEXT | P2 | EN v3 artifact short texts truncated mid-number (`× 1`, `× 0`); TR correct | `scripts/locale/en.json:1478`, `scripts/locale/tr.json:1478` |
| AE-19 | TEXT | P2 | Gamble chest title is a raw locale key; chest card mislabels gamble as tower | `scripts/bazaar_v3.gd:169`, `ui/pack_stage.gd:231`, `ui/merchant_panel.gd:1014` |
| AE-20 | SPEC | P2 | `ARTIFACTS.md` v3 table numbers/directions differ from registry+code for kept effects | `docs/design/run_v3/ARTIFACTS.md:54`, `data/meta/meta_registry_v1.json:3057` |
| AE-21 | SPEC | P2 | Merchant recruit cost: DECISIONS 24, live data 48, dead quality data 150 | `docs/DECISIONS.md:84`, `data/merchants_v1.json:6`, `data/quality_v1.json:330` |
| AE-22 | SPEC | P2 | DECISIONS economy-v2 numbers (prices, siphon, caps) no longer match data | `docs/DECISIONS.md:83`, `data/rune_mechanics_v1.json:627` |
| AE-23 | BUG | P2 | Salvage: craft-table runes get 0%, graft fees excluded, mana priced at current counter | `scripts/game.gd:1593`, `scripts/run_v3.gd:145` |
| AE-24 | BUG | P2 | Wet Ground grants 8 tiles *per camp curve*, not 8 tiles total | `scripts/v3_artifacts.gd:291` |
| AE-25 | TANGLE | P2 | Three pack/price generations and duplicated price tables live simultaneously | `scripts/packs.gd:71`, `scripts/quality.gd:168`, `scripts/bazaar_v3.gd:184` |
| AE-26 | TANGLE | P2 | `merchants.gd` god-object (V1+V2+V3+Royal+Mint); duplicated ledger-multiplier code | `scripts/merchants.gd:14`, `scripts/bazaar_v3.gd:535`, `scripts/events.gd:334` |
| AE-27 | TEST | P2 | Decisive behaviours untested or tautologically tested (see §7) | `tests/test_v3_artifacts.gd:18`, `tests/test_events_v3.gd:154` |
| AE-28 | BUG | P2 | Early Master upgrade consumed even when the item is already G2+ | `scripts/tower.gd:322`, `scripts/v3_artifacts.gd:404` |
| AE-29 | SPEC | P2 | v3 body/rune packs allow duplicate cards; artifact packs do not (inconsistent) | `scripts/bazaar_v3.gd:250`, `scripts/bazaar_v3.gd:196` |
| AE-30 | SPEC | P2 | Start-artifact mastery free-choice and high-tier rarity shift not implemented | `docs/design/run_v3/ARTIFACTS.md:140`, `scripts/v3_artifacts.gd:725` |
| AE-31 | BUG | P2 | Royal crafted-rune price ignores graft-fee discounts (R01 / v3 fee mult) | `scripts/merchants.gd:368`, `scripts/rune_lib.gd:1444` |
| AE-32 | TEXT | P2 | V3S Crowded Army text (`grow ×1.08`) hides that growth *replaces* 1.18 with 1.08 | `data/artifacts_v3.json:683`, `scripts/locale/en.json:1570` |
| AE-33 | TANGLE | P2 | Dead shop data: graft-coupon bazaar line, castle-repair path, quality join cost | `data/merchants_v3.json:142`, `scripts/bazaar_v3.gd:1270` |
| AE-34 | SPEC | P2 | Boiling Lava design promise (+1 splash) missing; only duration mod exists | `docs/design/run_v3/ARTIFACTS.md:89`, `data/artifacts_v3.json:420` |
| AE-35 | TEXT | P2 | All start-artifact cards rendered as epic rarity regardless of effect | `scripts/structures.gd:248` |
| AE-36 | BUG | P1 | Won gambler die card cannot be flipped by clicking it (Space/Enter only) | `ui/pack_stage.gd:273`, `ui/pack_stage.gd:231` |

No P0 (crash / softlock / save loss) was confirmed by static trace. The
paid-pack-at-map-transition path (`scripts/game.gd:3082` clears
`merchants.pending` in `_clear_run`) looks unreachable through the normal UI
because the pack modal blocks the wave-start button; whether any keyboard or
load path can reach it is UNVERIFIED.

---

## 1. HOW IT WORKS NOW

### 1.1 Wallet, income, prices (legacy / roads)

- The wallet is two fields on the game root: float `mana` and int `stones`
  with setters that bump a UI version (`scripts/game.gd:88`). Start values
  come from `spec.economy.start` (120 mana / 20 stones / 20 castle HP,
  `data/rune_mechanics_v1.json:616`; applied at `scripts/game.gd:286`).
  Roads runs override start mana/stones from `camps_v2.economy`
  (`scripts/game.gd:428`), Run v3 from `run_v3.json` via
  `V3Artifacts.on_run_start` (`scripts/v3_artifacts.gd:234`).
- Passive mana is off in data (`passive_mana: false`,
  `data/rune_mechanics_v1.json:595`). Kills pay the enemy type's `mana_reward`
  (fallback `economy.mana_per_kill` = 6, `scripts/enemy.gd:404`) times boss /
  double-wave / mod multipliers (`scripts/game.gd:2176`), and `e.stones`
  stones (`scripts/game.gd:2179`). Wave-clear pays
  `wave_clear_reward()` = base + per_wave·n + folded regen equivalent
  (100) when passive mana is off, times S05 / Dry Spring multipliers
  (`scripts/game.gd:1662`). Early-call bonus is 0 when passive mana is off or
  manual start is on (`scripts/game.gd:3164`).
- Mana-rune income goes through `Economy.rune_income`: per-node exponential
  budget integral plus a shared global budget
  `strongest·(Σcaps/strongest)^0.7` (`scripts/economy.gd:194`), caps and
  siphon/mark percentages from the mana rune grades in
  `data/rune_mechanics_v1.json:4552`.
- Rune shop price: `rune_cost` = G1 base × min(growth^k, cap) × extras ×
  structures curse modifier, then `artifacts.merchant_price`
  (`scripts/economy.gd:51`). Buying a higher grade simulates buying
  2^(g−1) G1 copies at the live counter plus combine fees, then restores the
  counter (`scripts/economy.gd:70`). Counters decay on wave clear
  (`scripts/economy.gd:92`) except in Run v3, where they never decay in-map
  and reset at map start (`scripts/bazaar_v3.gd:1049`).
- Tower/body price: `tower_cost` uses a data price model (exp / piecewise /
  linear, shared or split counters, capped) merged from `camps_v2` on roads
  maps (`scripts/economy.gd:28`, `scripts/economy.gd:116`), times the 0.85
  body mult and merchant-price rules (`scripts/economy.gd:158`). Body item
  price multiplies rarity and grade tables (`scripts/game.gd:2372`). Sell
  refund is `floor(min(paid, rebuild) × refund_rate)` with R05 raising the
  rate (`scripts/economy.gd:171`, `scripts/artifacts.gd:455`).

### 1.2 Artifacts: ownership, numbers, effects

- One catalogue: `data/artifacts_v1.json` (68 ids: C/R/E/L/S economy+combat,
  X* `grants_effect` spec artifacts, roads-only N10/N15/N18/N25/L06), merged
  at load with the v3-only ids from `data/artifacts_v3.json`
  (`scripts/artifacts.gd:22`). Ownership is a plain id list with slot limit
  from unlocks (6 base legacy, 8 hard cap; Run v3 always 8)
  (`scripts/artifacts.gd:40`, `scripts/artifacts.gd:74`).
- Every numeric lookup funnels through `param()`, which applies the Run v3
  override table then the F7 focus scaling (`scripts/artifacts.gd:92`);
  combat code uses the twin in `artifact_effects.gd:34`. Python parity for
  the combat artifacts is in `rules/python/artifacts.py:15`.
- Combat artifacts (R02/R03/R04/R07, E01–E05, L01–L05) are implemented in
  `scripts/artifact_effects.gd`: status duration/stacks (`:43`), field
  duration/extension/echo (`:179`), shared-target hit bonus (`:118`), graft
  echo every Nth (`:130`), expiry spark (`:104`), death mirage/garden
  (`:239`), summon tripling (`:280`).
- Economy artifacts are implemented ad hoc in `scripts/artifacts.gd`:
  C01 per-map supply (`:552`), C02 merchant discount + lifetime
  (`:319`), C03 first-tower/per-road attack speed (`:458`), C04 boss stones
  (`:497`), R01 graft discount per boss (`:450`), R05 sell refund (`:455`),
  R06 castle heal (`:504`), R08 pack extra options (`:545`), S01 armory
  slots (`:296`), S02 charm-bag rune per boss (`:516`), S03 curse-lock
  relief (`scripts/structures.gd:635`), S04 castle HP (`:303`), S05 mana
  (`:312`), N10 mint (`:332`), N15 cross-type combine
  (`scripts/rune_store.gd:152`), N18 trade favours (`:351`), N25 covenant
  damage (`:429`), L06 royal offers (`scripts/merchants.gd:556`).
- X* artifacts carry no numbers in `artifacts_v1.json` (`params: {}`); their
  numbers live in `data/meta/meta_registry_v1.json` and are granted into the
  run effect set (`scripts/meta/spec_effects.gd:87`), consumed in
  `spec_combat.gd` / `spec_towers.gd`. Player text placeholders for X* ids
  are filled from that registry (`ui/i18n.gd:57`).
- Acquisition: `artifacts.roll(source)` filters by source table, rarity
  weights (by depth for bosses/caves), unlocks, legendary room, then draws
  rarity-first (`scripts/artifacts.gd:260`). Legacy boss flow is in
  `scripts/structures.gd:440`; Run v3 champion offers use
  `V3Artifacts.roll` with archetype weights (`scripts/v3_artifacts.gd:741`)
  wired in `scripts/enemy_camps.gd:403`. Run v3 start (Neow) offers are
  `V3Artifacts.start_offers` (`scripts/v3_artifacts.gd:725`) shown by
  `scripts/structures.gd:234`.
- Run v3 artifacts are three kinds: `keep` (18 old ids, optional param
  overrides and rarity overrides), `new` (27 ids with build-mod entries
  and/or combat hooks), `start` (16 ids) — `data/artifacts_v3.json:4`.
  Mod entries merge into `game.mods` in `sync_build`
  (`scripts/game.gd:2146`); hooks live in `scripts/v3_artifacts.gd` and call
  sites in combat.

### 1.3 Packs and chests

Three generations are live, selected by run flags/save version:

1. **V1 shop packs** (`scripts/packs.gd`, `data/shop_v1.json`): tower-body
   packs, size shown/kept (2/1, 4/1, 4/2), quality rarity weights,
   price = tower_cost(0) × size_mult × quality_mult (`scripts/packs.gd:87`).
   Outputs are generated at purchase into paid escrow
   (`scripts/merchants.gd:887`).
2. **V2 quality packs/dice** (`scripts/quality.gd`, `data/quality_v1.json`):
   N→K formats by merchant level, one shared quality roll, gambler blank
   chance rolled first (`scripts/quality.gd:168`), fixed die prices/blanks
   in data. Contents open from the offer's stored seed
   (`scripts/merchant_offers.gd:147`); payment is kept on a blank
   (`scripts/merchants.gd:938`).
3. **Run v3 bazaar chests** (`scripts/bazaar_v3.gd`, `data/merchants_v3.json`
   + `data/merchants_v4.json`): body/rune/artifact/gamble kinds. Body packs
   roll inside narrow rarity bands with a separate grade table
   (`scripts/bazaar_v3.gd:242`); rune packs use the rune grade table and may
   exceed the tree grade cap (`scripts/bazaar_v3.gd:356`); artifact packs
   draw unowned artifacts from one band with a uniqueness set
   (`scripts/bazaar_v3.gd:196`) priced below one artifact scaled by shown
   count (`scripts/bazaar_v3.gd:435`); gamble chests roll any
   kind/rarity/grade G1–G5 (`scripts/bazaar_v3.gd:328`). Large/mega packs
   may contain one cursed card: upgraded item + curse from
   `pack_curses` (`scripts/bazaar_v3.gd:159`, `:371`), applied to the run
   ledger only if that card is kept (`scripts/merchants.gd:1006`).
   Champion kills add showcase chests at ×0.8
   (`scripts/bazaar_v3.gd:1092`).

All generations share one opening ritual: paid escrow stays in
`merchants.pending` until the player explicitly keeps cards or confirms
keep-nothing (`ui/pack_stage.gd:166`, `scripts/merchants.gd:974`). Cards
start face-down, click to charge/flip, Space flips all, Keep button delivers
(`ui/pack_stage.gd:273`, `:755`, `:808`).

### 1.4 Merchants

- Legacy: castle merchant (packs via `_stock`, slots 0 in current data) and
  travelling POI merchants with archetype consignments
  (`scripts/merchant_pools.gd:61`), paid recruitment into the castle
  (`scripts/merchants.gd:144`), restock of unsold offers (`:199`). V2 runs
  replace travelling stock with quality merchants
  (`scripts/merchant_offers.gd:101`). The Artifact Keeper sells one of
  three epic/legendary offers then departs (`scripts/merchants.gd:129`,
  `:957`), priced from its own table, excluded from C02
  (`scripts/merchants.gd:807`).
- Run v3 (current design, `docs/design/MERCHANTS_V4.md`): castle runes
  (≤8, category pick) and castle towers (4 +1/map to 8) as unlimited lines
  (`scripts/bazaar_v3.gd:661`, `:674`); seven professions arrive as
  buy-once visitors (×1.25) or become residents (capacity from tree +
  Trader's Friend, restock each map) (`scripts/bazaar_v3.gd:755`, `:850`);
  prices scale by `income_scale(map)` with no in-map decay
  (`scripts/bazaar_v3.gd:618`, `:890`).

---

## 2. SPEC vs IMPLEMENTATION

**AE-01 — Run v3 economy numbers in `run_v3.json` are dead.**
Design/data: wave-clear `45 + 10·w` times tier money multiplier and kill
mana 5 × multiplier (`data/run_v3.json:285`, helpers at
`scripts/run_v3.gd:85`), stones-per-kill scale 0.5 (`data/run_v3.json:284`),
sell refund 0.6 (`data/run_v3.json:290`). Code: `wave_clear_reward()` always
uses the legacy spec economy (50 + 5n + 100 folded) with no RunV3 branch
(`scripts/game.gd:1662`); kill mana is the enemy type reward (fallback 6)
with no tier multiplier (`scripts/game.gd:2176`, `scripts/enemy.gd:404` —
no script reads `stones_per_kill_scale`); sell refund uses
`shop.tower_sell_refund` 0.5 (`scripts/economy.gd:171`). The RunV3 helpers
are referenced only by a unit test (`tests/test_run_v3_flow.gd:18`).
Effect at tier 1, wave 1: intended 55 mana, paid 155. `docs/DECISIONS.md`
Run v3 section says the numbers live in `data/run_v3.json` for the user to
tune (`docs/DECISIONS.md:3015`); tuning them currently does nothing.

**AE-02 — Seal reward does not pay mana/stones.**
`BALANCE.md` §8: seal reward is a +% reward multiplier and tier step
(`docs/design/run_v3/BALANCE.md:242`). `seal_mult` is stored
(`scripts/game.gd:1563`) and applied to Faith only
(`scripts/enemy_camps.gd:366`). Champion money uses tier multiplier ×
spoils only (`scripts/enemy_camps.gd:405`); wave/kill/salvage use no seal
multiplier at all.

**AE-05 — Event pack effects grant nothing.**
Seven event cards in `data/events_v1.json` (e.g. `:151`) declare
`{"type": "pack", ...}`. Applying one only writes a ledger entry
(`scripts/events.gd:774`); no consumer turns `pack` ledger entries into
chests (a repository-wide search finds only the recording test,
`tests/test_events_v3.gd:154`). The player pays the card cost and receives
no pack.

**AE-06 — Ledger buffs/curses mostly do nothing.**
`Events.ledger_mult()` is a public API "for later systems to query"
(`scripts/events.gd:5`, `:334`) but no production code calls it; bazaar has
its own duplicate (`scripts/bazaar_v3.gd:535`) used only for `shop_price`
(`:448`) and `traveling_merchant_price` (`:455`). Consequently pack-curse
axes `graft_fee`, `castle_max_hp`, `wave_clear_mana`, `champion_reward`,
`catalogue_lines`, `tower_range`, `champion_leak_base`
(`data/merchants_v3.json:248`) and event axes such as `faith_gain`,
`kill_mana`, `wave_clear_mana` are recorded and displayed but never
applied. Only Greed (`shop_price` ×1.2) works.

**AE-09 — v3 artifact texts lag v3 numbers.**
Decision/data: R02 duration ×1.5, R04 field duration ×1.6, R07 bonus 0.25
in Run v3 (`data/artifacts_v3.json:33`); code applies the overrides
(`scripts/artifacts.gd:96`, tested at `tests/test_v3_artifacts.gd:22`).
But `artifacts.text()` builds placeholder values from the v1 catalogue
params only (`scripts/artifacts.gd:591`), and `i18n.t()` does not override
already-resolved values (`ui/i18n.gd:65`). The player therefore reads
×1.2 / ×1.25 / 10% while receiving ×1.5 / ×1.6 / 25%.

**AE-15 — R08 is dead outside V1 packs.**
R08 promises +1 choice in the first pack from each merchant
(`scripts/locale/en.json:1642`). It is honoured only in the V1 pack branch
(`scripts/merchants.gd:886`). V2 packs open from format seeds with no extra
option (`scripts/merchants.gd:923`), and Run v3 packs take `shown` solely
from item/pack definition (`scripts/bazaar_v3.gd:143`). New runs default to
V2 merchants (`scripts/game.gd:197`), so R08 does nothing there.

**AE-16 — L06 Royal Offer includes the Keeper.**
DECISIONS (2026-12-02): "the Artifact Keeper is excluded on purpose"
(`docs/DECISIONS.md:2792`). `offers_for()` appends a royal offer for every
merchant including the keeper (`scripts/merchants.gd:590`), and
`_royal_offer` has a keeper case (`scripts/merchants.gd:571`). Buying it
also triggers the keeper's one-purchase departure (`scripts/merchants.gd:971`).

**AE-20 — `ARTIFACTS.md` v3 table vs shipped numbers.**
The v3 design table promises, among others: Ash Legacy first fire hit ×1.5
(`docs/design/run_v3/ARTIFACTS.md:54`) — registry/code apply ×0.8 as a
keystone drawback (`data/meta/meta_registry_v1.json:3057`);
Storm Web +4 bounces (`docs/design/run_v3/ARTIFACTS.md:79`) — registry +2
(`data/meta/meta_registry_v1.json:3620`); Mixed Defense ×1.15 within 3
tiles and Scattered Towers ×1.35 (`docs/design/run_v3/ARTIFACTS.md:104`) —
registry ×1.08/2 tiles (`data/meta/meta_registry_v1.json:5260`) and
×1.15/5 tiles (`data/meta/meta_registry_v1.json:5460`). Player texts follow
the registry/code, so the design document — not the player — is wrong here;
it should be corrected or explicitly superseded.

**AE-21 — Recruit cost three ways.**
DECISIONS economy section: joining a travelling merchant costs 24 stones
(`docs/DECISIONS.md:84`). Live data/code charge 48
(`data/merchants_v1.json:6`, `scripts/merchants.gd:144`). A third value,
150, sits unused in `data/quality_v1.json:330` (no code reads
`merchant_meta.join_cost_stones`).

**AE-22 — DECISIONS economy-v2 numbers are stale.**
The DECISIONS economy section specifies rune growth 1.08 capped ×2, tower
`round(8 × min(1.2^owned, 5))`, siphon 25–50%, mark 15–25%, per-node caps
2–7 mana/s (`docs/DECISIONS.md:83`). Current data — which the code does
apply — is growth 1.09 cap 2.5, tower base 8 growth 1.5 cap ×80
(`data/rune_mechanics_v1.json:627`), siphon .20/.23/.26/.47/.53, caps
3/5/10/21.5/26 (`data/rune_mechanics_v1.json:4552`). Later DECISIONS
entries supersede parts of this (passive mana off, start resources), but
the price/siphon numbers were never reconciled in the record.

**AE-30 — Start-artifact mastery rules absent.**
`ARTIFACTS.md` promises: start offers shift one rarity up at high start
tier, and a start relic that beats biome-1 boss becomes freely selectable
later (`docs/design/run_v3/ARTIFACTS.md:138`). `start_offers` only fits one
offer to the build axis and fills randomly (`scripts/v3_artifacts.gd:725`);
no mastery state exists anywhere in `scripts/`.

**AE-34 — Boiling Lava splash missing.**
Design: "lava pool ×1.5 duration, volcano +1 splash"
(`docs/design/run_v3/ARTIFACTS.md:89`). Data/code implement only the
duration mod (`data/artifacts_v3.json:420`, consumed at
`scripts/combat_fields.gd:150`).

**AE-10 — Sell refund (see AE-01).** `data/run_v3.json:290` says 0.6;
`BALANCE.md` §5.3 agrees (`docs/design/run_v3/BALANCE.md:151`); code pays
0.5 via `scripts/economy.gd:171`.

---

## 3. BUGS / BROKEN / FRAGILE

**AE-03 (P1) — v3 mod artifacts inactive after load.**
Scenario: own V3_BOUNCE_MASTER / V3S_THREE_OATH / V3S_ICE_HEART etc., save,
reload. `game.sync_build()` adds artifact mods from `artifacts.ids()`
(`scripts/game.gd:2146`), but in the load path it runs
(`scripts/save_system.gd:524`) *before* `artifacts.restore()`
(`scripts/save_system.gd:618`), and `restore()` itself only calls
`sync_effects()` + `_sync_castle()` (`scripts/artifacts.gd:674`) — never
the `_changed → sync_build` path (`scripts/artifacts.gd:108`). Within a
fresh process the loaded run therefore plays without any v3 artifact mods
until an unrelated artifact add/remove triggers `_changed`. Hook-based
artifacts (which check owned ids directly) keep working, masking the loss.

**AE-04 (P1) — Wet Ground / Meteor Caller break at map transitions.**
Scenario: take V3S_WET_GROUND or V3S_METEOR_CALLER, finish map 1.
`_next_map` calls `artifacts.on_new_map()` (`scripts/game.gd:1363`), which
fires the v3 map-start hooks (`scripts/artifacts.gd:485`) — *before* the new
map is generated and `rebuild_map()` runs (`scripts/game.gd:1382`).
`apply_wet_ground` therefore writes fields into the old combat state
(`scripts/v3_artifacts.gd:279`), which `_clear_run` then wipes
(`scripts/game.gd:3104`); `grant_meteor_caller` puts the rune into the old
inventory and sets its once-per-map flag (`scripts/v3_artifacts.gd:322`)
before that inventory is cleared too. On load, `rebuild_map` calls only the
bazaar's `on_map_start` (`scripts/game.gd:1653`), never the artifact hooks,
so Wet Ground is also absent after a reload. Map 1 works because
`on_run_start` runs after world build (`scripts/game.gd:427`).
Static trace; runtime execution UNVERIFIED.

**AE-08 (P1) — Castle tower price shown ≠ price charged (Run v3).**
Scenario: map 2+, castle towers section. The card price comes from the
bazaar catalogue (`scripts/bazaar_v3.gd:723` → `_price` at `:864`: base 6 ×
1.18^buys × rarity × grade × `income_scale(map)`). Clicking the card calls
`game.buy_body`, which charges `game.castle_body_price` =
`body_price` over `economy.tower_cost` (`scripts/game.gd:2372`, `:2401`):
camps_v2 base 7 with split counters and ×0.85, and *no* `income_scale`.
Consequences: the shown price grows each map while the charged price does
not; supporter purchases inflate the shown attacker price (shared counter)
but not the charged one (split counter, `scripts/economy.gd:145`); with
V3S_CROWD the shown growth becomes 1.08 (`scripts/bazaar_v3.gd:870`) while
the charged growth stays 1.18. The affordability state on the card is
computed from the shown price (`ui/merchant_panel.gd:849`), so cards can
read "poor" for a purchase the wallet actually covers, and vice versa.

**AE-36 (P1) — Won die cannot be flipped by clicking.**
Scenario: buy a V2 gambler die that wins. The single card's pressed handler
calls `_resolve_selected()` directly (`ui/pack_stage.gd:273`); that returns
immediately because nothing is selected yet (`ui/pack_stage.gd:810`), and
auto-selection only happens after the card is revealed (`:764`). Non-die
cards flip via `_charge_flip` (`:280`); the die branch bypasses it. The
only way to reveal the die is Space/Enter (`ui/pack_stage.gd:624`), which
the ritual never hints at (die counter is empty, `:775`). The card appears
dead.

**AE-07 (P1, with AE-06) — Cursed pack card is indistinguishable.**
`BALANCE.md` §6 requires the cursed card to be *visible* so taking it is a
choice (`docs/design/run_v3/BALANCE.md:185`). The curse is attached to the
option dict (`scripts/bazaar_v3.gd:404`) but neither the card face
(`ui/card_v8.gd:80` — builds kind/quality/title only) nor the pack ritual
(`ui/pack_stage.gd:238`, fits-line at `:675` prints only rune/rarity/tower)
renders it, and no tip path includes it. The player picks blind; taking
the card silently applies a (mostly dead, AE-06) curse.

**AE-11 (P2) — Visitor exchange repeats per wave.**
`_available` for a visitor requires `exchange_used < 1` *and*
`not exchange_bought` (`scripts/bazaar_v3.gd:842`), but buying only
increments `exchange_used` (`:815`) — `exchange_bought` is never set
anywhere, and `on_wave_cleared` resets the counter (`:1088`). A visitor
money-changer therefore sells one stone per wave for the whole map,
contrary to the buy-once visitor rule.

**AE-12 (P2) — Cursed artifact card, penalty without the promised upgrade.**
Artifact pack definitions have no `curse_chance` key
(`data/merchants_v3.json:164`), so `_open_v3_pack` falls back to the global
0.2 for large/mega (`scripts/bazaar_v3.gd:163`). `_apply_curse_to_option`
only upgrades body/rune options; for artifacts it falls through and still
attaches a curse (`scripts/bazaar_v3.gd:402`). Confirming applies the curse
and grants the un-upgraded artifact (`scripts/merchants.gd:1006`).

**AE-13 (P2) — Unsellable fallback chests.**
Champion chests: if the rolled artifact band is empty even at small size,
the code sets `kind = "rune"` but keeps the original size
(`scripts/bazaar_v3.gd:1103`) — a rune *mega*, which does not exist
(`data/merchants_v3.json:108` has rune small/large only), so `pack_open`
fails forever and the chest can never be bought. Same shape in the packer:
when no size is open for the rolled kind it forces `kind = "rune"` with the
full size-weight band including mega (`scripts/bazaar_v3.gd:1029`).

**AE-14 (P2) — Paid artifact can vanish at confirm.**
`confirm_pack` checks the belt is not full, clears escrow, then calls
`game.artifacts.add(...)` and ignores its result
(`scripts/merchants.gd:994`, `:1011`). `add()` can still fail (duplicate,
legendary room — `scripts/artifacts.gd:144`). Whether those preconditions
are reachable while a pack is pending is UNVERIFIED, but the delivery is
not atomic: escrow is already consumed.

**AE-23 (P2) — Salvage underpays in three ways.**
`_v3_salvage` values tower/inventory runes at *current* shop assembly cost
(`scripts/game.gd:1593`, `scripts/run_v3.gd:146`), so the counter state —
not what was paid — sets the refund; graft fees are explicitly not counted
(`scripts/run_v3.gd:145`) although `BALANCE.md` describes the refund as a
share of what was paid (`docs/design/run_v3/BALANCE.md:135`); and runes
sitting on the craft table are in neither `towers`, `inventory`, nor
`armory`, so they dissolve for 0% when the table is wiped
(`scripts/game.gd:3115`) with no warning.

**AE-24 (P2) — Wet Ground overshoots its text.**
`apply_wet_ground` resets `taken` inside the per-curve loop
(`scripts/v3_artifacts.gd:294`), granting up to 8 tiles *per camp curve*
(16 on a two-camp map) instead of the promised first 8 tiles
(`scripts/locale/en.json:1561`).

**AE-28 (P2) — Early Master wasted on high-grade items.**
`consume_early_master_*` sets its done-flag before the caller checks the
grade (`scripts/v3_artifacts.gd:393`); callers then only upgrade if grade
< 2 (`scripts/tower.gd:322`, `:415`). Socketing a G5 rune first burns the
once-per-map upgrade.

**AE-31 (P2) — Royal crafted rune overpriced vs crafting.**
`_royal_recipe_cost` adds raw `rl.cost` graft fees
(`scripts/merchants.gd:379`, `scripts/rune_lib.gd:1444`), while real
crafting applies R01 discount, v3 fee multiplier and curse modifier
(`scripts/game.gd:3447`). A run that discounted crafting pays full graft
fees on the royal offer.

**Fragile, UNVERIFIED:** R03/E03 path-extension uses the classic
`map.path` successor (`scripts/artifact_effects.gd:171`); on roads/v3
routes the field position is generally not a classic-path cell, so these
legacy artifacts likely no-op there. They are excluded from the v3 pool
(`data/artifacts_v3.json:4` has no R03/E03) and `ARTIFACTS.md` says the
idea was dropped (`docs/design/run_v3/ARTIFACTS.md:130`), but roads runs
can still obtain them and their texts promise the extension
(`scripts/locale/en.json:1627`). Runtime confirmation UNVERIFIED.

---

## 4. EXPLANATIONS (player-facing text)

**AE-17 (P1) — S05 describes a dead economy.**
EN desc: "Multiplies your passive mana income… also multiplies the mana
you get for unused preparation time" (`scripts/locale/en.json:1693`), short
"×1.1 passive mana and early-start bonus" (`:1695`). Passive mana is off
and early-call pays 0 (`data/rune_mechanics_v1.json:595`,
`scripts/game.gd:3164`); the actual current effect is ×1.25 wave-clear
mana (`scripts/artifacts.gd:315`, `scripts/game.gd:1668`), which only the
roads text variant mentions (`scripts/locale/en.json:1694`). On classic
maps the card therefore promises income that does not exist and hides the
income that does. Related: C02 short always shows the classic 5%
(`scripts/locale/en.json:1611`) while roads actually grants 20%
(`scripts/artifacts.gd:321`); C03 short always shows ×1.1 (`:1615`) while
roads grants ×1.2 (`scripts/artifacts.gd:481`).

**AE-18 (P2) — Truncated EN short texts.**
Many EN `*_short` strings end mid-number: "Every damage-over-time ticks 1"
(`scripts/locale/en.json:1478`), "Bleed damage × 1" (`:1487`), "Meteors
fall every × 0" (`:1526`), "Steam … 1-tile steam bu…" (`:1511`). The TR
shorts are complete (`scripts/locale/tr.json:1478`, `:1487`). These shorts
are exactly what reward cards display (`scripts/artifacts.gd:581`).

**AE-19 (P2) — Gamble chest naming.**
Run v3 gamble packs get pending kind `gamble_any`
(`scripts/bazaar_v3.gd:169`). The ritual title resolves
`pack_kind_gamble_any` (`ui/pack_stage.gd:231`); no such key exists in
EN/TR locale (the neighbouring key is `pack_kind_artifact_any`,
`scripts/locale/en.json:3760`), so the raw key is shown — `i18n.t` returns
the key itself for misses (`ui/i18n.gd:50`). On the merchant page the
gamble chest is additionally mapped to the tower chest name/art
(`ui/merchant_panel.gd:1014`).

**AE-35 (P2) — Start cards all epic.**
`_start_view` hard-codes `"rarity": "epic"` for every start option
(`scripts/structures.gd:248`), so common-strength start relics present
with epic framing. Also all v3 new/start descriptions are literal numbers
in both data and locale (e.g. `data/artifacts_v3.json:127`,
`scripts/locale/en.json:1483`) — retuning `params` will silently desync
the text, unlike the v1 `{param}` system.

**AE-32 (P2) — Crowded Army wording.**
EN: "Tower prices grow × 1.08" (`scripts/locale/en.json:1570`). The effect
*replaces* growth 1.18 with 1.08 (`data/artifacts_v3.json:683`,
`scripts/bazaar_v3.gd:870`) — i.e. towers get cheaper over time, which the
literal reading ("grow ×1.08") obscures.

**AE-09** (above) is likewise a text-versus-effect mismatch, the most
directly misleading of the set because the numbers are player-visible
placeholders that resolve to the wrong values.

All other v1 artifact texts checked resolve their `{param}` placeholders
from the same params the code applies (`scripts/artifacts.gd:591`,
`ui/i18n.gd:52`), and EN/TR placeholder sets are asserted equal by
`tests/test_artifact_texts.gd:45`.

---

## 5. TANGLED CODE

**AE-25 — Three pack generations, three price tables.**
V1 (`scripts/packs.gd:71`), V2 (`scripts/quality.gd:168`) and Run v3
(`scripts/bazaar_v3.gd:184`) each define size/quality/price independently;
body rarity/grade price multipliers exist in three copies
(`scripts/game.gd:2367`, `data/merchants_v3.json:28`,
`data/quality_v1.json:238` — currently equal, nothing enforces it); rune
grade pricing is implemented three times with different rules
(`scripts/economy.gd:70`, `scripts/merchant_pools.gd:105`,
`scripts/rune_lib.gd:1408`). AE-08 is a direct consequence.

**AE-26 — `merchants.gd` responsibilities.**
One 1,489-line class owns V1 pools, V2 offers, the keeper, mint, royal
offers, reroll/lock, stall visuals, save validation and the entire Run v3
delegate surface (`scripts/merchants.gd:14`, `:1373`). The v3 ledger
multiplier is duplicated verbatim in bazaar and events
(`scripts/bazaar_v3.gd:535`, `scripts/events.gd:334`) — and only the bazaar
copy is ever called, which is how AE-06 happened. Field creation is
likewise duplicated (`scripts/combat_fields.gd:148` vs
`scripts/combat.gd:1354`).

**AE-33 — Dead data paths.**
Bazaar consumable `graft_coupon` is priced in data
(`data/merchants_v3.json:142`) and deliverable in code
(`scripts/bazaar_v3.gd:1270`) but no seller ever creates the product (the
live coupon comes from event ledger entries,
`scripts/game.gd:1568`); `castle_repair` is hard-refused
(`scripts/bazaar_v3.gd:1272`) yet still migrated/refunded; quality join
cost 150 (AE-21) is unread. Legacy V1 paths (passive-pack validation,
`scripts/packs.gd:15`; old-escrow stone settle, `scripts/merchants.gd:1147`)
remain live only for old saves — correctly, but they share buy/confirm code
with current packs, which is how R08 (AE-15) and the curse handling
(AE-12) cross-contaminate generations.

**Fragile text plumbing.** `i18n.t` derives the artifact id by taking the
first `_`-separated slice (`ui/i18n.gd:53`), so for v3 ids
(`artifact_V3_FAST_TICK_desc`) it looks up id `V3` and finds no params —
harmless today only because every v3 text is literal (AE-35).

---

## 6. REFACTOR OPTIONS

**R1 — Single price service (fixes AE-08, AE-31; de-risks AE-25).**
One `Prices` module: `body_price / rune_grade_cost / pack_price /
service_price` taking the run mode; bazaar, game shop and merchants all
call it; delete the duplicated tables and `merchant_pools.rune_quote`.
Benefit: displayed = charged everywhere, one tuning point. Risk: saved
offers store absolute prices — keep stored-price behaviour for existing
blobs, only change recomputation for live quotes. Size: M.

**R2 — Wire Run v3 income through the data (fixes AE-01, AE-02, AE-10).**
Branch `wave_clear_reward` / kill rewards / sell refund on
`RunV3.active(game)` using the existing helpers (`scripts/run_v3.gd:85`),
apply `seal_mult` alongside `money_mult` in champion/wave/kill/salvage,
and either use `stones_per_kill_scale` or delete it (and any helpers left
dead). Benefit: `run_v3.json` becomes the tuning file DECISIONS says
it is. Risk: real balance shift (wave income roughly −65% at tier 1) —
needs a bot/playtest pass before shipping the numbers. Size: S–M.

**R3 — Fix sync/map-start ordering (fixes AE-03, AE-04).**
Call `game.sync_build()` at the end of `artifacts.restore()` (or after it
in save restore), and move `V3Artifacts.on_map_start` to the end of
`rebuild_map` so wet-ground/meteor hooks run against the new world;
keep the existing once-per-map flags for idempotence. Benefit: two P1s
gone. Risk: double-apply on fresh-start path — guard by flags and test
map1→map2→load. Size: S.

**R4 — One ledger, consumed (fixes AE-05, AE-06).**
Delete bazaar's duplicate `_ledger_mult`; add a small axis-consumer table
in `events.gd` applied at the existing hook points (graft fee already has
`fee_mult`, wave-clear and champion money have single call sites), and
route event `pack` effects to `bazaar._add_chest` immediately. For axes
with no planned consumer, remove the event cards instead of promising
them. Benefit: event texts become true. Risk: balance-wide; needs the
axis list decided per card. Size: M.

**R5 — Visible, priced pack curses (fixes AE-07, AE-12).**
Render curse name/effect on the card face and in `hud.tip_for` item
handling; exclude artifact packs from curse rolls (or give artifacts a
real upgrade). Benefit: restores the intended build decision. Risk: UI
space on the 98×134 tile — a corner badge + tip line is enough. Size: S–M.

**R6 — Text from the applied params (fixes AE-09, AE-17, AE-18).**
Make `artifacts.text()` resolve values through
`artifacts.param()` (overrides + focus scaling included) and give v3
texts `{param}` placeholders; add `_roads` short variants for C02/C03;
regenerate EN v3 shorts whole. Benefit: texts can never lag tuning.
Risk: golden-text tests churn. Size: S.

**R7 — Retire pack generations behind one definition (fixes AE-15, AE-29).**
Long term: one pack record `{kind, shown, kept, price, band, grade_table,
curse_chance}`; V1/V2 saves keep adapter validation only. Apply R08 in
the openers (extra `shown` draw) rather than the V1 branch. Benefit:
one ritual, one price path. Risk: highest — escrow/save compatibility.
Size: L. Do R1 first; R7 only when old-save support is dropped.

**R8 — Split `merchants.gd` (enables the rest).**
Extract Royal offers, Mint, and V2 pack opening into their own classes
behind the existing facade (the bazaar delegate at `:1373` is the pattern).
Benefit: smaller blast radius for R1/R4/R7. Risk: low if facade and blob
formats are preserved. Size: M.

---

## 7. TEST GAPS

Existing coverage is broad for *recording* (ledger, escrow, pools) and
thin for *outcomes*. Specific gaps, each tied to a finding:

1. **Live Run v3 income amounts** (AE-01/02/10): the only amount assertions
   target the dead helpers (`tests/test_run_v3_flow.gd:18`); the live-flow
   test derives its expectation from the code under test
   (`tests/test_run_v3_live.gd:90`). No test kills an enemy / clears a wave
   in Run v3 and compares mana/stones to `run_v3.json`.
2. **Displayed vs charged price** (AE-08): castle-tower test only asserts
   stones decrease (`tests/test_bazaar_v3.gd:183`). No equality check
   between `v3_catalogue()` price and the amount `buy_body` deducts, at
   maps 1–3, for attacker and supporter, with/without V3S_CROWD.
3. **Save/load mod survival** (AE-03): v3-stats tests call `sync_build()`
   manually after granting artifacts, masking the restore bug. Needs a
   serialize→restore round trip asserting `mods.any("chain_bounces")` etc.
   without manual sync, plus a wet-ground/meteor-caller assertion after
   map transition and after load (AE-04).
4. **Event pack delivery** (AE-05): the test asserts only that a pack was
   *recorded* (`tests/test_events_v3.gd:154`) — the exact assertion that
   hid the bug. Needs: choose the card, assert a chest exists / can be bought.
5. **Curse visibility and full axis** (AE-06/07/12): the cursed-pack test
   checks ledger contents and cleanup, never that the card/tip shows the
   curse (`tests/test_bazaar_v3.gd:111`), covers only showcase body packs
   (`:96`, no artifact packs), and never asserts the *effect* of any curse
   axis on prices/fees/income.
6. **Text truth** (AE-09/17/18): `test_artifact_texts` checks placeholders
   resolve and short length ≤ 70 (`tests/test_artifact_texts.gd:30`) — it
   passes the truncated EN shorts and cannot see the v3 override mismatch.
   Needs: in a Run v3 game, R02/R04/R07 texts contain 1.5 / 1.6 / 25; S05
   classic text mentions wave-clear; EN/TR shorts end with the complete
   number (compare against the TR string or the param).
7. **Tautological checks**: `tests/test_v3_artifacts.gd:18` is
   `... or true`; pack-band artifact pricing asserts only ordering, not the
   paid price end-to-end through `buy_once` (`tests/test_pack_bands.gd:51`).
8. **Die ritual** (AE-36): no UI test clicks a won die card (tests use
   `finish_ritual()` fast-forward, `ui/pack_stage.gd:640`).
9. **Python parity**: `v3_hit_mult` in Python omits High Tower / Dock
   damage (`rules/python/v3_mods.py:213` vs `scripts/v3_artifacts.gd:99`) —
   plausibly deliberate (no tower cells in 1-D), but undocumented in
   DECISIONS as a deliberate difference; no parity test pins either way.
   V3_HEAVY_HAMMER has no Python counterpart at all (bodies are
   Godot-only, which `docs/DECISIONS.md` does record for bodies generally).

Areas verified as consistent (no finding): v1 artifact param→effect
mapping for C/R/E/L/S ids against data (spot-checked every id's consumer;
R03/E03 roads behaviour UNVERIFIED above); X* registry numbers vs code
defaults and player texts; V1/V2 pack price formulas vs their data tables;
keeper one-purchase flow and C02 exclusion; Run v3 profession
products/prices/restock and resident event gating; pack escrow
no-auto-deliver and keep-nothing confirmation.

REPORT COMPLETE
