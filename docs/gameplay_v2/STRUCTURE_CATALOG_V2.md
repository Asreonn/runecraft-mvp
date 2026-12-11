# Structures & Traveling Merchants V2 (revised 2026-12-02)

Status key: `[Decided]` · `[Implemented]` · `[Proposed]` · `[Experimental]` · `[Rejected]` · `[Awaiting human playtest]`.
Supersedes the 2026-12-01 draft wherever revised by the user's 2026-12-02 Design Review (§7–§8).
Full 16-point interaction state machines, failure handling, save contracts, and exploit guards live in `STRUCTURE_INTERACTION_CONTRACTS.md`.

---

## 1. Core Principles (`[Decided]`)

1. Exploration's identity is **unique strategic opportunity**, not ordinary mana/stone payouts.
2. Every structure has a **distinct interaction model** (dive, ritual, gamble, recon, dismantle, attune, contract) — never copy-pasted 3-card screens.
3. Gambling structures (`Caravan`, `Cave`, `Gambler`) preserve **hidden odds and hidden future steps** (no explainer/probability text).
4. Information structures respect **D16**: discovering a camp reveals its archetype, location, status, **`attacks_left`**, and `seen_kinds` — never future global wave numbers, and never automatically exposes the entire surrounding map.
5. **Rejected:**
   - **Shrine of Two Roads (`[Rejected]` 2026-12-02):** 25 % cross-front power transfer is mechanically ambiguous and architecturally unsuitable. Do not force a replacement unless a genuinely strong structure emerges (one optional candidate evaluated in §4).
   - **Abandoned Forge hybrid-body fusion (`[Rejected]` 2026-12-02):** Replaced by **placed-tower dismantle & body recovery** (`Ancient Foundation` owns cross-type body combining).
   - **Watchtower / Tribe "next-wave direction" intel (`[Rejected]` 2026-12-02):** Redundant because prep already displays next-wave attack directions.

---

## 2. Existing Structures — Revised Identities

| Structure | Anchor (`data/structures_v1.json`) | Interaction Model | Unique Opportunity | Risk / Cost | Status |
|---|---|---|---|---|---|
| **Cave** | `dead_end` / `branch_end` | **Push-your-luck dive** (descend or leave; loot waits in bag, trap seals & burns bag). Deep floors raise relic rarity (`F1–2` common/rare, `F4+` epic, `F6+` legendary if Grace-unlocked). **New rare find:** **Curated Crafted Rune** (`CURATED_BUILD_POOL.md`, replaces standalone Echo Stone as primary crafting discovery). | High-tier relics, Curated Crafted Runes, G3+ runes | Escalating dive cost, bag loss on trap, curses from F3 (`CURSES_V1`) | `[Proposed]` |
| **Altar** | `junction` | **Ritual sacrifice & cleanse.** Normal blessing + curse (`CURSES_V1`); optional sacrifice (a held relic, `5` castle max HP if `max_hp > 10`, or a `G3+` rune) amplifies blessing (`×1.5 → ×2.0`). Cleanse costs `30 + 15 × run_cleanses` stones (run-wide scaling). | Rune blessings, curse synergy (`N15`/`N16`), cleansing | Curse occupying belt slot, permanent sacrifice, escalating cleanse stones | `[Proposed]` |
| **Caravan** | `roadside` on principal road | **High-roll gamble & exotic barter** (preserves existing Caravan gambling excitement!). Sealed mystery chests/crates with hidden odds + optional exotic barter (e.g. relic for runes, body for castle HP). Stays 2 cleared waves after discovery. | High-roll unexpected discoveries, exotic barter | Hidden gamble risk, short stay, non-standard currency price | `[Proposed]` |
| **Tribe** | `branch_end` | **Redesigned distinct identity — Frontier Bounty Contract** *(no longer duplicates Watchtower or sells free next-wave directions!)*. Offers a **map contract**: pick one frontier objective (e.g., *"Destroy a Town/Fortress without losing a tower on its road"*, *"Clear 3 waves with 0 leaks"*, *"Slay 2 champions"*) for a **Tribal Tribute** (guaranteed Rare+ relic, Curated Crafted Rune, or heavy stone cache) paid immediately on completion; optional one-time stone donation for instant Frontier Supply (body/rune roll). | Risk-reward mid-map tactical contract tied to combat performance | Upfront stone pledge or failed contract yields nothing | `[Proposed]` |
| **Runestone** | `junction` (`per_map: 1`) | **Arcane forge — Attune or Split.** **Attune:** insert a `G1–G3` rune (free) or `G4` rune (`50 %` combine fee); absent for 1 combat wave, returns `+1` grade (preserving grafts; if grafted, optionally duplicates 1 shallow G1–G2 donor once, bounded). Cancellable before Start (no soft-lock). **Split:** break a grafted rune tree back into its component runes without losing donors. Once per map (`Living Map` excluded from 2nd free G4→G5). | Grade/graft operations the castle shop cannot perform | Rune unavailable for 1 combat wave | `[Proposed]` |

---

## 3. New Structures — Revised Lineup

| Structure | Anchor | Interaction Model | Unique Opportunity | Risk / Limit | Status |
|---|---|---|---|---|---|
| **Watchtower Ruin** | `roadside` (`dist >= 8`, `per_map: 1–2`) | **Strategic camp reconnaissance.** Pay stones *(exp: 12 stones)* to repair/activate once: reveals **1–2 randomly selected previously undiscovered camps** (preferring camps on the **same principal road** or adjacent sector first, then map-wide). Revealed camps become **fully inspectable** (`archetype`, `location`, **`attacks_left`**, `status`, `seen_kinds`). Does **NOT** reveal future global wave schedule, does **NOT** expose the whole surrounding map, and does **NOT** automatically grant buildable cells around the camp (the camp's own node becomes inspectable/discovered on the camp layer while surrounding build tiles still require physical scouting!). If all camps are already discovered, offers a fallback modest scout-mana refund / small stone salvage so interaction never dead-ends. | Long-term strategic intel (`attacks_left` + archetypes across fronts) for multi-front investment | Stone cost; may reveal an already-routed/destroyed camp (ruins) if undiscovered; single-use per tower | `[Proposed]` |
| **Abandoned Forge** | `dead_end` (`per_map: 1`) | **Single-use tower body recovery OR inventory melt** (competing choice — picking one consumes the Forge!). **Option A — Dismantle Placed Tower:** select any placed tower (attacker or supporter), pay small dismantle fee *(exp: 4 stones or free)*, recover its **complete tower body** (`body_id`, `grade`, `rarity`, legitimate upgrades) into the armory and return its socketed rune tree atomically to the rune inventory. **Option B — Melt Armory Body:** melt 1 unplaced inventory body for **`65 %` of its actual `paid` stone value** *(exp; strictly `< 100 %` even with max merchant discounts — zero arbitrage!)*. | Rare, exploration-earned recovery of an early-invested high-grade body from a quiet/wrong front (synergizes with `Ancient Foundation`!) | Single-use per structure (Option A vs B compete); dismantling resets tower-bound wave counters (`Old Guard` `waves_lived = 0`) and returns no construction stones | `[Proposed]` |
| **Smuggler's Den** | `branch_end` (`per_map: <= 1`) | **Curse & relic black market.** Buy/sell curses (take a curse for immediate stones/mana; offload a curse for mana); once per map swap a held relic + 1 curse (or stone fee) for a random relic of the next rarity (respecting Grace unlock). | Curse-economy plays (`N15` Cursed Coin) and relic pivoting | Curse burden / stone fee / gamble outcome | `[Proposed]` |

*(Note: **Shrine of Two Roads** is formally `[Rejected]` and removed. Do not add a 4th new structure unless playtests reveal an unfilled strategic gap.)*

---

## 4. Curated Crafted-Rune Discovery System (Replaces Standalone Echo Stone)

Per §7.3, instead of generic standalone ability shards, **Cave (deep floors)**, **Tribe (bounty contracts)**, **Caravan (high-roll chest)**, and **Merchant Kingdom (Runesmith Royal Offer)** can award a **Curated Crafted Rune** drawn from a data-driven, compiler-verified pool (`CURATED_BUILD_POOL.md`, future `data/curated_builds_v1.json`).
- **Philosophy:** Low-to-mid grade (`G2–G3` hosts with `G1–G2` donors) creative, legal, mechanically distinct combinations across **all 14 rune families** (not Electric+Poison clones).
- **Progression guard:** Only draws recipes whose families and grades are currently unlocked on the player's account (`unlocks.gd`).
- **Educational value:** Inspectable immediately in the Craft / Rune Inspector tree, giving the player a build-around pivot they can upgrade and graft further.

---

## 5. Traveling Merchants V2 (`[Decided]` Preservation + Extensions)

All existing traveling merchant identities (`Alchemist`, `Gambler`, `Rune Trader`, `Tower Architect`, `Relic Dealer`) and their specialized packs / gambling mechanics are **preserved intact**.

| Archetype | Core Pool | Unique Reason to Detour | Merchant Kingdom Royal Offer (`N23`) |
|---|---|---|---|
| **Alchemist** *(existing)* | Blessings, potions, cleanse | Rune power / curse management | Curse-free Royal Blessing |
| **Gambler** *(existing)* | Sealed mystery rolls (hidden odds) | High-roll excitement | Royal Wager (Rare+ floor) |
| **Rune Trader** *(existing)* | Rare/G2–G4 runes & packs | Skip shop price spikes | Curated Crafted Rune (`CURATED_BUILD_POOL`) |
| **Tower Architect** *(existing)* | G1–G3 bodies & body packs | Upgraded/supporter chassis | Royal Chassis (G2–G3 / supporter) |
| **Relic Dealer** *(existing)* | Relics (Epic+ via Grace) | Targeted build-around relics | Extra Epic/Rare Relic Exchange |
| **Money Changer** *(new, `[Proposed]`)* | Drifting mana ↔ stones (`11–13 mana → 1 stone`; stone sellback hard-capped `<= 11 mana/stone`) | Better rate than castle Mint Licence (`14–17`) | High-cap favorable bullion lot |
| **Cartographer** *(new, `[Proposed]`)* | Reveals fog along a chosen road segment or marks nearest undiscovered structure | Rapid exploration without wisp mana drain | Full branch reveal + 1 camp intel |

**Arbitrage Guard:** Verified in `ARTIFACT_INTERACTION_MATRIX.md §1` — traveling discounts (`C02`, `N11`) never touch castle shop or Mint Licence; Money Changer stone buyback `< min(Mint rate)`; Forge melt `<= 65 %` of actual `paid` stones; Merchant Kingdom Royal Offers seeded per `(merchant_id, stock_epoch)` so equip/unequip never rerolls stock.
