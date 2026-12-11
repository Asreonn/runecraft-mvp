> ARCHIVED 2026-12-11: moved from `docs/design/MERCHANTS_V2.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Traveling Merchants V2 — revised design

**Status:** decided (replaces the 2026-12-01 draft; all numbers anchored to `rune_mechanics_v1.json` economy, `structures_v1.json`, `artifacts_v1.json`, `GAMEPLAY_V2_DESIGN.md` D21).

---

## 1. Anchor numbers (single source of truth)

| Variable | Value | Source |
|----------|-------|--------|
| `mana_regen_per_s` | 2.0 | `economy.mana_regen_per_s` |
| `mana_per_kill` (normal) | 6 | `economy.mana_per_kill` |
| `wave_clear_mana` | 65 + 7 × wave | `economy.wave_clear_mana` / AQ3 |
| `stones_per_kill` | normal/fast 1, brute 3, boss 10 | `economy.stones_per_kill` |
| `mana_per_stone` (baseline) | 12 | `economy.mana_per_stone` |
| `graft_fee_base` | 20 mana | `economy.graft_fee.base_mana` |
| `graft_fee_growth` | 1.3^(N−2) | `economy.graft_fee.growth` |
| `rune_buy_g1_mana` | 40 (summon 60) | `economy.rune_buy_g1_mana` |
| `combine_fee_per_grade` | 10 mana | `economy.combine.fee_mana_per_target_grade_minus_1` |
| `tower_cost_base` | 8 stones | `economy.shop.tower_cost_base` |
| `tower_cost_growth` | 1.5^owned, cap ×5 | `economy.shop.tower_cost_growth` / `tower_price_max_mult` |
| `merchant_premium` | 1.25 | `economy.merchant_premium` |
| `altar.cleanse_stones` | 30 (scaled by progression) | `structures_v1.json → altar.cleanse_stones` |
| `greed` curse | merchant price ×1.2 | `structures_v1.json → curses.greed.multiplier` |
| `heavy_magic` curse | graft fee ×1.25 | `structures_v1.json → curses.heavy_magic.multiplier` |
| `dry_spring` curse | mana_regen ×0.8 | `structures_v1.json → curses.dry_spring.multiplier` |
| `thin_stock` curse | merchant_stock −1 | `structures_v1.json → curses.thin_stock.offset` |
| `R01` artifact | graft_discount_per_boss 2% (mana fees) | `artifacts_v1.json → R01.params` |
| Castle shop | sells any unlocked grade directly, no discount (D21) | `GAMEPLAY_V2_DESIGN.md` D21 |

**Rule:** Traveling-merchant discounts **never** touch the castle shop (D21). All prices below are *in addition* to the castle shop, not replacements.

---

## 2. Spawn & lifetime (shared)

- **When:** every 2–4 waves (weighted random), starting wave 3.
- **Where:** on road cells (principal or side), not on camp/structure cells.
- **Lifetime:** 3 waves (arrives wave *w*, leaves at start of wave *w*+3).
- **Pool:** weighted, no duplicate specialisation on the same map.
- **Weights (start):** Broker 20%, Hollow 15%, Pathfinder 15%, Framewalker 15%, Alembic 15%, Scrapcode 20%.
- **Stock generation:** each merchant draws from its own loot table (see below) at spawn; stock is **fixed for the visit** (no restock).
- **Joining castle:** costs 12 stones (AQ8), unlocked after first visit. Joined merchants keep their specialisation pool; castle shop remains separate.

---

## 3. The six specialisations

### 3.1 Mana Stone Broker — *The Argent*
**Core hook:** two-way Mana ⇄ Stone conversion at a drifting rate; optional 3-wave rate lock.

| Transaction | Formula / Price |
|-------------|-----------------|
| **Sell stones** (player → broker) | `stones × current_rate × 0.7` (buyback cap) |
| **Buy stones** (broker → player) | `stones × current_rate × 1.15` (spread) |
| **Lock rate** (3 waves) | 3 stones, paid upfront |
| **Rate drift** | ±5% per wave, clamped 10–15 mana/stone; new rate rolled at wave start |

**Why detour:** Mana-heavy builds (Mana rune, siphon/mark grafts) drown in mana mid-game; stone-heavy builds (many towers, artefacts) starve. The lock lets a player secure a favourable rate before a big stone purchase wave.

**Artifact interactions**
| Artifact | Effect |
|----------|--------|
| `greed` curse | **no effect on rate** (curse only raises shop prices; broker uses its own rate) |
| `dry_spring` curse | **no effect on rate** (curse only reduces passive regen 2.0→1.6) |
| R01 | **no effect** (R01 reduces graft fees in *mana*, not stone prices) |

**Exploit risks & mitigations**
- **Buyback arbitrage:** buyback at 0.7×sell prevents round-tripping.
- **Lock sniping:** lock costs 3 stones (≈36–45 mana), drift is only ±5%/wave → locking is a timing decision, not free money.
- **Stock limit:** broker carries max 12 stones per visit (≈1/3 of a mid-game tower).

---

### 3.2 Curse Buyer — *The Hollow*
**Core hook:** buys curses for stones; sells cleanse, curse transfer, and Curse Investment.

| Transaction | Price |
|-------------|-------|
| **Buy curse** (player → Hollow) | 10 stones × curse tier (all curses tier 1 = 10 stones) |
| **Cleanse one curse** | `altar.cleanse_stones` (30, progression-scaled) — same as altar, no discount |
| **Transfer curse** (move curse to a new slot, freeing original) | 15 stones |
| **Curse Investment** | Pay 5 stones/wave × 3 waves (15 total upfront). The held curse **upgrades** (see table). Player keeps the upgraded curse; slot stays occupied. One per visit. |
| **Amalgamation** (2 curses → 1 stronger curse, random) | 25 stones + both curses consumed |

**Curse Investment upgrade table** (deterministic, not random)
| Base curse | Upgraded curse | Effect change |
|------------|----------------|---------------|
| greed | heavy_magic | merchant ×1.2 → graft ×1.25 |
| heavy_magic | greed | graft ×1.25 → merchant ×1.2 |
| sealed_bag | fragile_throne | inventory −4 → castle HP ×0.8 |
| fragile_throne | sealed_bag | castle HP ×0.8 → inventory −4 |
| dry_spring | short_fuse | mana_regen ×0.8 → countdown ×0.75 |
| short_fuse | dry_spring | countdown ×0.75 → mana_regen ×0.8 |
| hungry_crown | thin_stock | boss_reward ×0.5 → merchant_stock −1 |
| thin_stock | hungry_crown | merchant_stock −1 → boss_reward ×0.5 |

**Why detour:** A run with a harmless curse (e.g. `thin_stock` on a low-merchant map) converts it into 15 stones + a different curse the player can manage. Amalgamation lets two curses become one, freeing a belt slot.

**Artifact interactions**
| Artifact | Effect |
|----------|--------|
| R05 (tower_sell_refund 0.7) | **no effect** (Hollow deals in curses, not towers) |
| R06 (castle_heal 2) | **no effect** |
| `fragile_throne` curse | Cleanse restores max HP immediately (not current HP) |

**Exploit risks & mitigations**
- **Free stones from negligible curse:** Investment always returns an *upgraded* curse (table above), never the same curse. The new curse is mechanically distinct and always meaningful.
- **Amalgamation loop:** consumes two curses → one; belt slots decrease. Cannot be repeated infinitely.
- **Cleanse price parity:** matches altar exactly; no arbitrage.

---

### 3.3 Cartographer — *The Pathfinder*
**Core hook:** sells information about undiscovered camps and roads.

| Transaction | Price |
|-------------|-------|
| **Camp Intel** (reveal one undiscovered camp: archetype, composition, attacks left, threat class) | 25 mana |
| **Road Forecast** (show next 3 waves' front gates + threat budget split) | 40 mana |
| **Scout Contract** (fully reveal next 2 camps on a chosen road: structures, paths, enemy types, champion) | 40 mana |
| **Fog Scroll** (explore a 5×5 area around any discovered cell) | 15 mana |
| **Map Fragment** (reveal one structure location + type) | 20 mana |

**Why detour:** Directly leverages hidden-camp design (D16). Scout Contract lets the player adapt tower placement / rune choice *before* the wave starts. Road Forecast informs mana/stone allocation across fronts.

**Artifact interactions**
| Artifact | Effect |
|----------|--------|
| R08 (extra_options +1) | **adds one extra Camp Intel / Map Fragment to stock** (does not reduce price) |
| `thin_stock` curse | reduces stock size by 1 (applies to this merchant's offer count) |

**Exploit risks & mitigations**
- **No Path Guarantee** (removed: the previous design's "force next merchant specialisation" trivialised the weighted spawn table).
- **Info is perishable:** camps attack within 1–3 waves; bought intel expires when the camp is destroyed or attacks.
- **Stock limit:** max 2 Scout Contracts, 3 Camp Intel, 2 Road Forecasts per visit.

---

### 3.4 Body Smith — *The Framewalker*
**Core hook:** targeted tower bodies, Body Forge (cross-class combine), Shape Transplant.

| Transaction | Price |
|-------------|-------|
| **Specific body** (player chooses class + rarity) | `tower_cost_base × rarity_mult × merchant_premium` |
| &nbsp;&nbsp;Common | 8 × 1.0 × 1.25 = **10 stones** |
| &nbsp;&nbsp;Uncommon | 8 × 1.5 × 1.25 = **15 stones** |
| &nbsp;&nbsp;Rare | 8 × 2.25 × 1.25 = **23 stones** |
| &nbsp;&nbsp;Epic | 8 × 3.375 × 1.25 = **34 stones** |
| &nbsp;&nbsp;Legendary | 8 × 5.0625 × 1.25 = **51 stones** |
| **Body Forge** (2 bodies of **different classes** → 1 body of either input class, +1 rarity) | 60% of higher input's stone cost (rounded up) |
| **Shape Transplant** (move grafts + socketed rune from body A to body B, both same class) | 25 stones |

*Rarity multipliers match shop growth: 1.0 / 1.5 / 2.25 / 3.375 / 5.0625 (1.5^n, cap ×5).*

**Why detour:** Castle shop sells random bodies; Framewalker lets the player *choose* the class they need for a specific front. Forge gives a deterministic upgrade path without RNG. Transplant preserves a crafted rune tree when upgrading chassis.

**Artifact interactions**
| Artifact | Effect |
|----------|--------|
| R05 (tower_sell_refund 0.7) | **no effect** (Forge is a combine, not a sell) |
| S01 (armory_kind tower, unlock_slots 4) | **increases armory capacity** → more bodies can be held for Forge |
| `sealed_bag` curse | Forge/Transplant still work (they don't use inventory slots) |

**Exploit risks & mitigations**
- **Forge laddering:** requires **different classes** → player must collect multiple classes. Cannot combine Common A + Common A.
- **Cost scaling:** 60% of higher cost means Forge is cheaper than buying the higher rarity outright, but requires two inputs.
- **Transplant class lock:** only same-class bodies → prevents moving a summon rune tree onto a projectile chassis.

---

### 3.5 Essence Distiller — *The Alembic*
**Core hook:** element essences, Essence Vials (temporary grade boost), element converter.

| Transaction | Price |
|-------------|-------|
| **Element Essence** (fire/ice/electric/poison/water/stone/light/blood/lava/mana) | 8 stones each |
| **Essence Vial** (3 same essences → vial; grants **+1 effective grade to that element's towers for 3 waves**, non-stacking) | Crafted from 3 essences (no extra cost) |
| **Status Catalyst** (one-time screen-wide status application: burn/cold/charge/poison/wet/shred/blind) | 12 stones each |
| **Element Swap** (change a tower's rune element, grafts preserved, host grade unchanged) | 30 stones |

*Essence sources (not sold by Alembic): camp rewards, cave `stones_quote` tier 3+, boss drops, rune recycling (see Scrapcode).*

**Why detour:** Vials give a **plannable power spike** for boss waves (e.g. three Fire Vials before a fire-weak champion). Element Swap lets a player pivot a tower's element without regrafting. Catalysts are emergency screen-clears.

**Artifact interactions**
| Artifact | Effect |
|----------|--------|
| L01 (poison_chill, poison_cap_bonus, freeze_threshold_bonus) | **Vials respect modified caps/thresholds** (the +1 grade applies post-artifact) |
| R02 (status_duration_mult 1.2) | **extends Catalyst durations** |
| `heavy_magic` curse | **no effect** (Alembic prices in stones, not mana) |

**Exploit risks & mitigations**
- **Vial stacking:** explicitly **non-stacking** (only highest grade bonus applies per element).
- **Vial duration:** 3 waves → roughly one camp cycle; cannot be hoarded for final boss.
- **Element Swap cost:** 30 stones ≈ 1 Uncommon body; grafts preserved but host grade unchanged → a G5 rune on a Common body stays G5.

---

### 3.6 Rune Recycler — *The Scrapcode*
**Core hook:** breaks down runes into essences/fragments; sells Rune Fragments (partial grade progress); buys unwanted runes.

| Transaction | Price / Yield |
|-------------|---------------|
| **Recycle rune** (player → Scrapcode) | Returns **Essences = grade** (G1→1, G2→2…G5→5) of that rune's element + **1 Rune Fragment** of that family |
| **Buy Rune Fragment** (Scrapcode → player) | 6 stones each |
| **Rune Fragment** (consumable): apply to a rune of same family → **+1 grade worth of purchase counter progress** (does not grant the grade, only advances the counter toward next G1-equivalent purchase) | — |
| **Buy specific rune (G1, no grafts)** | `rune_buy_g1_mana × merchant_premium` = 50 mana (summon 75) — **mana only, not stones** |
| **Graft Removal** (return donor + subtree, fee burns) | Free (same as craft table), but **returns 1 extra Fragment** of donor's family |

*Rune Fragments are a new item type (inventory, stackable). They do **not** grant stats; they only advance the castle shop's purchase counter for that family, making the next G1 cheaper (price decay: `rune_price_decay_keep` 0.5 per wave).*

**Why detour:** Converts dead-end runes (wrong element, low grade with bad grafts) into progress toward desired runes. Fragments let a player "save up" for a specific family without buying intermediate G1s. Graft Removal bonus makes the Recycler the best place to clean up grafted runes.

**Artifact interactions**
| Artifact | Effect |
|----------|--------|
| R01 (graft_discount_per_boss 2%) | **reduces graft removal fee** (mana) — *this is the only correct R01 interaction* |
| `heavy_magic` curse | **increases graft removal fee** ×1.25 (fee burns anyway) |
| C02 (merchant_discount 5%) | **does not apply** (Recycler prices in stones/mana, not merchant_discount) |

**Exploit risks & mitigations**
- **Fragment → free grades:** Fragments only advance the *purchase counter*; the player still pays full price for the next G1 (counter advances, price growth applies). No free grades.
- **Recycle loop:** recycle G1 → 1 essence + 1 fragment; buy G1 for 50 mana → net loss (essences worth ~8 stones each, fragment 6 stones, G1 costs 50 mana ≈ 4–5 stones at broker rate). Negative EV.
- **Essence arbitrage:** essences only usable at Alembic (Vials) or future recipes; no direct stone conversion.

---

## 4. Artifact interaction summary (all merchants)

| Artifact | Broker | Hollow | Pathfinder | Framewalker | Alembic | Scrapcode |
|----------|--------|--------|------------|-------------|---------|-----------|
| R01 (graft discount) | — | — | — | — | — | ✓ removal fee |
| R05 (tower sell refund) | — | — | — | — | — | — |
| R06 (castle heal) | — | — | — | — | — | — |
| R08 (extra options) | — | — | ✓ stock +1 | — | — | — |
| C02 (merchant discount) | — | — | — | — | — | — |
| S01 (armory slots) | — | — | — | ✓ capacity | — | — |
| L01 (poison/chill mods) | — | — | — | — | ✓ vial respects | — |
| `greed` curse | — | — | — | — | — | — |
| `heavy_magic` curse | — | — | — | — | — | ✓ removal fee |
| `dry_spring` curse | — | — | — | — | — | — |
| `thin_stock` curse | — | — | ✓ stock −1 | — | — | — |
| `fragile_throne` curse | — | ✓ cleanse restores max | — | — | — | — |
| `sealed_bag` curse | — | — | — | ✓ forge works | — | — |

**Legend:** ✓ = meaningful interaction; — = no interaction.

---

## 5. Discount isolation (D21 compliance)

| Merchant | Currency | Castle shop affected? |
|----------|----------|----------------------|
| Broker | Mana ⇄ Stones | **No** (own rate) |
| Hollow | Stones | **No** (cleanse = altar price) |
| Pathfinder | Mana | **No** |
| Framewalker | Stones | **No** (targeted bodies, premium price) |
| Alembic | Stones | **No** |
| Scrapcode | Mana (runes) / Stones (fragments) | **No** (mana price includes premium) |

**Rule:** No artifact, curse, or merchant perk modifies castle shop prices. Castle shop remains the fixed baseline (D21).

---

## 6. Spawn weights & map distribution (start)

| Merchant | Weight | Min per map | Max per map |
|----------|--------|-------------|-------------|
| Broker | 20% | 1 | 2 |
| Hollow | 15% | 0 | 1 |
| Pathfinder | 15% | 1 | 2 |
| Framewalker | 15% | 0 | 1 |
| Alembic | 15% | 0 | 1 |
| Scrapcode | 20% | 1 | 2 |

*No duplicate specialisation on the same map.* Weighted random per spawn event; if a specialisation already spawned this map, it is skipped and weight redistributed.

---

## 7. Removed / changed from v1 draft

| v1 idea | Disposition | Reason |
|---------|-------------|--------|
| Rune Fence (pre-grafted runes, graft-fee vouchers) | **Removed** | Duplicated castle shop (D21) + voucher/mana arbitrage with Broker |
| Grafter (graft service for stones, insurance, clean hosts) | **Removed** | Duplicate of craft table; insurance useless (preview shows exact outcome); clean hosts cheaper than tower bodies |
| Path Guarantee (force next merchant type) | **Removed** | Trivialised weighted spawn table |
| Graft Insurance | **Removed** | Insured against buyer's remorse, not risk |
| R01 applied to Broker lock fee | **Fixed** | R01 only reduces graft fees in mana |
| `dry_spring` giving better broker rate | **Fixed** | Curse only reduces passive regen |
| Clean-host pricing in stones | **Removed** | Castle shop sells unlocked grades directly (D21) |
| Voucher pricing in stones | **Removed** | Cross-currency arbitrage with Broker |

---

## 8. Acceptance checklist

- [ ] All six merchants spawn, show correct stock, transact at listed prices.
- [ ] Broker rate drifts ±5%/wave; lock works for 3 waves; buyback capped at 0.7×.
- [ ] Hollow buys curses at 10 stones; Investment returns upgraded curse per table; Amalgamation consumes 2→1.
- [ ] Pathfinder Scout Contract reveals 2 camps fully; info expires on camp destruction/attack.
- [ ] Framewalker Forge requires different classes; Transplant requires same class; prices match formula.
- [ ] Alembic Vials grant +1 effective grade for 3 waves, non-stacking; Element Swap preserves grafts.
- [ ] Scrapcode recycles runes → essences + fragments; Fragments advance purchase counter only.
- [ ] No merchant discount touches castle shop (verify C02, R01, curses).
- [ ] Artifact interactions match table in §4.
- [ ] Spawn weights respected; no duplicate specialisation per map.
- [ ] Joined merchants (12 stones) keep specialisation pool; castle shop unchanged.
