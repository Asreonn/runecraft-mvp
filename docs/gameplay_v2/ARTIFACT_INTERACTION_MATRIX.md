# Artifact Interaction & Anti-Exploit Matrix (2026-12-02)

Cross-system verification contract for all V2 artifacts, merchants, structures, and currency sinks. Every row maps to an automated regression test in Stage E.

---

## 1. Currency & Arbitrage Invariant Matrix

**Master Invariant:** No sequence of buy, convert, discount, combine, graft, melt, sell, or equip/unequip operations may ever produce strictly positive net mana OR net stones (`net_mana <= 0` and `net_stones <= 0` unless an explicit combat/exploration reward occurs).

| Potential Loop | Involved Systems | Guard Rail | Verified Rule |
|---|---|---|---|
| **Mint → Money Changer & Discounted Money Changer Arbitrage** | `N10` Mint Licence (`14–17 mana → 1 stone`) + Money Changer + `C02`/`N11`/`N24` discounts | **Structural rule (critique fix 2026-12-02):** (1) Traveling discounts (`C02`, `N11`, `N24`) **NEVER** apply to Money Changer currency exchange rates; (2) Money Changer stone buyback is structurally `max(5, floor(0.75 × min(current_sell_price, min_mint_rate)))` (`<= 8 mana/stone`), strictly below both its own buy price and Mint's rate. | Both `Money Changer buy → sellback` AND `Mint → Money Changer sellback` are always negative EV (`-3` to `-6` mana/stone). |
| **Discounted Mint** | `C02` Trader's Seal (`−20 %`) / `N11` Haggler's Tongue (`−30 %`) + `N10` Mint Licence | Traveling discounts apply **only** to `traveling_price`; castle shop & Mint Licence are strictly excluded. | Discount multiplier on castle/mint = `1.0` always. |
| **Mint Quota Reset** | `N10` Mint Licence unequip → re-equip same wave | `mint_used_wave` keyed to `completed_wave` in run state, never cleared on unequip. | Re-equipping shows `0/4` remaining until next wave clear. |
| **Body Buy → Forge Melt** | Castle/Traveling body buy + `C02`/`N11` (`−30 %` max) + Abandoned Forge melt | Forge melt pays `<= 65 %` of **actual `paid` stone value** (not nominal price!). Even at `−30 %` purchase discount, `0.65 × paid < paid`. | Always strictly `< 100 %` of actual stones paid (`<= 65 %`). |
| **Ancient Foundation Resale** | `N22` Ancient Foundation combine (`A G2 + B G2 → A G3`) → sell/melt | Combined body `paid` = `min(target.paid + donor.paid, standard_cost(g+1))`; refund/melt uses `paid`. | Combined resale never exceeds input cost. |
| **Merchant Kingdom Reroll** | `N23` Merchant Kingdom unequip → re-equip to fish for Royal Offers | Royal Offer seeded deterministically by `hash(run_seed, map_index, merchant_id, stock_epoch, "royal")`; `royal_purchased` persisted per `(merchant_id, stock_epoch)`. | Identical offer (or sold) on every re-equip. |
| **Roadside Fortune Revisit** | `N24` Roadside Fortune + revisiting POIs/merchants | Permanent `fortune_credited_ids` & `fortune_used_merchants` sets; unequip clears unspent stacks. | Zero farming via re-entry or equip toggling. |
| **Altar Curse→Cleanse Loop** | `N15` Cursed Coin + `N16` Penitent's Chain + `N08` Living Map + Altar | `N16` capped **once per map** (same rarity tier as curse, not ratcheting up); Altar cleanse scales run-wide (`30 + 15 × run_cleanses` stones). | Bounded to 1 relic/map at escalating stone cost. |
| **Elemental Covenant G1 Spam** | `N25` Elemental Covenant + cheap 40-mana G1 grafts | Requires **donor grade ≥ 2** and distinct `node.rune` families (cap 3 = `+36 %`). | G1 spam contributes `0 %`. |
| **Runestone + Living Map G5 Factory** | Runestone attune + `N08` Living Map | Runestone `per_map: 1`; attune free for G1–G3 only, G4→G5 charges 50 % combine cost; Living Map excluded from giving a 2nd free G4→G5 attune (`max 1 attune/map`). | Cannot print free G5 runes. |

---

## 2. Lifecycle & Ownership Behavior Matrix

| Artifact | On Equip Mid-Map | On Unequip / Replace | On Map Transition | On Save / Load |
|---|---|---|---|---|
| `N10` Mint Licence | Appends `mint_exchange` to Castle Merchant immediately. | Hides `mint_exchange`; keeps `mint_used_wave`. | Resets `mint_used_wave = 0`. | Persists `mint_used_wave`, `mint_last_wave`. |
| `N22` Ancient Foundation | Enables cross-type same-grade armory combine immediately. | Disables cross-type combine; upgraded bodies stay intact. | No change. | Belt ownership only; bodies use v2 item schema. |
| `N23` Merchant Kingdom | Appends deterministic Royal Offer to all active/discovered/recruited merchants without touching normal stock. | Hides unpurchased Royal Offers; keeps `royal_purchased`. | New map = new `stock_epoch` → fresh Royal Offers for recruited/new merchants. | Persists `royal_purchased` + `stock_epoch` per merchant ID. |
| `N24` Roadside Fortune | Starts crediting future first-time discoveries (does not retroactively pay for already-discovered POIs). | Clears current `fortune_stacks`; keeps `fortune_credited_ids`. | Carries `fortune_stacks` (cap 4); resets map POI set. | Persists `fortune_stacks`, `fortune_credited_ids`, `fortune_used_merchants`. |
| `N25` Elemental Covenant | Recompiles all towers immediately. | Recompiles all towers immediately (removes bonus). | Recompiles carried towers. | Derived on load (zero extra fields). |
| `N04` War Banner | Begins tracking champion damage. | Existing `tower.banner_stacks` remain on towers; stops new gains. | Carried towers keep stacks. | Persists `tower.banner_stacks`. |
| `N19` Old Guard | Immediately grants `+1` range to towers with `waves_lived >= 6`. | Immediately removes `+1` range; keeps `waves_lived`. | `waves_lived` resets when map clears (new towers built). | Persists `tower.waves_lived`. |

---

## 3. Interaction Pair Highlights (Intentional Synergies vs Guards)

- **`N10` Mint Licence + `N12` Siphon Ledger + Mana Runes:** Core Economy Specialist triad — Mana runes generate mana + periodic stones, surplus mana converts into 4 stones/wave at the castle, fueling wide multi-front defenses or G3 bodies.
- **`N22` Ancient Foundation + Abandoned Forge (Tower Dismantle):** Recover an early placed G2 body into the armory, combine it cross-type into your late-game G3 carry body without wasting the original investment.
- **`N23` Merchant Kingdom + `N24` Roadside Fortune + `C02` Trader's Seal:** Core Explorer/Commercial triad — explore to stack Fortune, visit merchants for discounted upgraded slots + extra Royal Offers, recruit favorites across maps.
- **`N25` Elemental Covenant + `N17` Grafter's Insight + Curated Build Discoveries:** Core Mechanic Crafter triad — discovered multi-family runes immediately trigger Covenant bonuses and scale cheaply with flat 20-mana graft fees.
- **`N21` Mirror Gate + Champion Retry Rule:** Mirror Gate explicitly **ignores champions** so a player cannot abuse reflection to stall or manipulate champion retry/rout mechanics.
