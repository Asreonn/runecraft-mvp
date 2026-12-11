<!-- openrouter/openrouter/free -->
**Critique of `MERCHANTS_V2.md`**

The design proposes seven travelling‑merchant specialisations.  It reads the economy anchors (base graft fee = 20 mana, tower‑cost base = 8 stones, rune‑G1 = 40 mana, etc.) from `data/rune_mechanics_v1.json` and `data/structures_v1.json` and respects the “discounts never touch castle shop” rule (D21).  However, several numbers are off‑spec, a few mechanics duplicate or conflict with existing systems, and two merchants overlap heavily.  Below are the concrete issues followed by the five best / five worst individual ideas.

---

### 1.  Numbers that disagree with the source data
| Anchor | Spec value (`rune_mechanics_v1.json` / `structures_v1.json`) | Design value | Impact |
|--------|-------------------------------------------------------------|--------------|--------|
| Mana regen/s | 2.0 | 2.5 | Broker’s “mana dump when capped” threshold is mis‑estimated. |
| Mana / kill (normal) | 6 | 8 | Broker’s income assumptions inflated. |
| Wave‑clear mana (wave 10) | 65 + 7×10 = 135 | 120 | Minor, but changes how many stones a player can afford per wave. |
| `dry_spring` curse axis | `mana_regen ×0.8` | used as “better buy rate” (8 mana/stone) + `greed` (+20 %) | The curse only reduces passive regen; it does **not** give a merchant a better conversion rate.  The design invents a new interaction. |
| `altar.cleanse_stones` | 30 (fixed) | 20–40 depending on curse | Hollow’s cleanse prices are a new scale; altar remains 30 stones.  Not a conflict but a divergence. |

---

### 2.  Mechanics that duplicate or conflict with existing systems
| Mechanic | Existing equivalent | Conflict |
|----------|--------------------|----------|
| **Rune Fence** sells *pre‑grafted runes* and *graft‑fee vouchers* | Castle shop already sells unlocked grades directly (D21); normal graft fees are paid in mana at the craft table. | Vouchers priced in **stones** while graft fees are in **mana** → creates a cross‑currency arbitrage with the Broker’s variable rate. |
| **Grafter** performs grafts *for stones* (service fee = graft‑fee × 1.25 @ 12:1) | Same graft fees exist at the craft table (mana). | Fixed 12:1 conversion contradicts Broker’s drifting rate; insurance is trivial because preview already shows exact outcome. |
| **Broker’s lock‑fee reduction via R01** | `R01` (`graft_discount_per_boss` = 2 % per boss) reduces **graft fees in mana** (see `scripts/artifacts.gd:291‑293`). | Design applies it to a **stone** lock fee (0.5 stones/boss) – wrong unit and wrong system. |
| **Clean‑host prices (Grafter)** | No current “clean host” purchase; runes are bought by grade at castle shop (mana). | Prices quoted as 60/90/150 mana ≈ 5/7.5/12.5 stones at fixed 12:1 – far cheaper than a tower body (8 stones base).  Inconsistent with stone economy. |

---

### 3.  Exploitable / unimplementable as a generic rule
| Risk | Merchants affected | Why it’s a problem |
|------|-------------------|---------------------|
| **Voucher + Broker stone arbitrage** | Fence, Broker | Fence vouchers cost 15–55 stones; Broker’s buyback is capped at 0.7×sell, but a player could buy stones cheap from Broker (dry_spring → 8 mana/stone), spend them on vouchers, then graft for mana‑value exceeding the stone cost. |
| **Path Guarantee (Cartographer)** | Cartographer | One‑per‑map guarantee of a chosen specialisation from 3 options lets the player force e.g. Body Smith every run, trivialising the weighted spawn table. |
| **Curse Investment (Hollow)** | Hollow | “Hold a curse 3 waves → 5 stones/wave + upgraded curse” is free stones if the curse is negligible; mitigation (“upgraded curse always meaningful”) is a content promise, not a code rule. |
| **Graft Insurance (Grafter)** | Grafter | Preview already shows exact output (no RNG); “cancel” is pure buyer’s remorse. Insurance just refunds the fee – no risk transferred. |
| **Body Forge looping** | Body Smith | Design forbids same‑class combine, but cross‑class combine (e.g. Common A + Common B → Uncommon A) still lets a player ladder rarities cheaply if they accumulate multiple classes. |

---

### 4.  Ideas that don’t change a player decision
| Idea | Why it’s weak |
|------|---------------|
| **Fence’s “Donor buy price = graft_fee × 1.5 mana”** | Identical to selling a donor at the craft table (graft removal returns donor + subtree, fee burns).  No new choice. |
| **Grafter’s “Clean host runes”** | Castle shop already sells any unlocked grade directly (D21).  Buying a clean G1–G3 host is just a subset of that. |
| **Alembic’s “Status Catalysts” (one‑time screen‑wide status)** | Equivalent to a high‑grade rune ability (e.g. Water G5 tide, Fire G5 heat wave) but consumable.  Doesn’t open a new build path. |

---

## 5 Best Ideas (specific mechanics)

1. **Curse Investment (Hollow)** – Turn a dead‑weight curse into a timed stone income with a guaranteed upgrade.  Creates a genuine risk/reward: keep a harmful curse for 3 waves to fund a power spike, then face a stronger version.  No other system lets curses be *invested*.

2. **Scout Contract (Cartographer)** – Pay 40 mana to fully reveal the next two camps (structures, paths, enemy types).  Directly leverages the hidden‑camp design (D16) and lets the player adapt tower placement / rune choice *before* the wave starts.

3. **Body Forge (Body Smith)** – Combine two bodies of **different** classes → one body +1 rarity at 60 % of the higher cost.  Uses the existing `tower_cost_base`/`growth` anchors, respects class diversity, and gives a deterministic upgrade path without RNG.

4. **Essence Vials (Alembic)** – Three same‑element essences → a vial granting **+1 grade to that element’s towers for 3 waves**.  Temporary, element‑specific power spike that synergises with boss‑wave planning; vials don’t stack, preventing snowball.

5. **Mana↔Stone Conversion with Rate Lock (Broker)** – Introduces the missing economy lever between the two currencies.  A drifting rate (12 mana/stone ± 5 %/wave) plus a 3‑wave lock for 3 stones forces a timing decision: lock now or gamble on a better rate later.

---

## 5 Worst Ideas (specific mechanics)

1. **Graft‑Fee Vouchers (Rune Fence)** – Priced in stones (15/30/55) while the underlying graft fees are in mana (20/26/…); the 12:1 fixed conversion used elsewhere clashes with Broker’s variable rate, opening a cross‑merchant arbitrage loop.  No clear player‑facing benefit over just paying mana at the craft table.

2. **Graft Insurance (Grafter)** – Preview already shows the exact graft result (no RNG).  “Insurance” only refunds the fee if the player cancels – it insures against *buyer’s remorse*, not risk.  Adds UI clutter for zero gameplay depth.

3. **R01 applied to Broker’s lock fee** – `R01` (`graft_discount_per_boss`) is defined in `artifacts_v1.json` and implemented in `scripts/artifacts.gd` to reduce **graft fees in mana**.  The design repurposes it to shave **0.5 stones per boss** off a **stone‑denominated** lock fee – wrong unit, wrong system, and would require a special‑case in the artifact code.

4. **Clean‑Host pricing in Stones (Grafter)** – 60/90/150 mana ≡ 5/7.5/12.5 stones at fixed 12:1.  A G1 clean host costs **5 stones**, while the cheapest tower body (Common) costs **8 stones** (base).  A clean host is a rune, not a body; pricing it in stones at a fixed rate that contradicts Broker’s drifting rate makes the merchant’s economy incoherent.

5. **Path Guarantee (Cartographer)** – 15 stones to force the next travelling merchant to be one of three chosen specialisations (once per map).  This single purchase removes the core randomness of the weighted spawn table (Broker 20 %, Fence 15 %, …) and lets a player guarantee e.g. Body Smith or Hollow every run.  The “one per map” cap is insufficient; the mechanic should either be removed or made a rare, high‑cost map‑wide reward.

---

### Bottom line
The seven specialisations cover distinct niches (currency conversion, grafts, bodies, info, curses, elements) which is good, but **Fence** and **Grafter** overlap heavily and both misuse the stone/mana conversion.  **Broker** misapplies `R01`.  **Cartographer’s** Path Guarantee and **Hollow’s** Curse Investment need hard caps expressed in code, not just design promises.  The five best ideas above are ready to implement; the five worst should be re‑worked or cut before coding starts.
